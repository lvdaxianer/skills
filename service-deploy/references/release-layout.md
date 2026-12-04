# Canonical Service Layout and Physical Path Contract

## Path model

\`DEPLOY_ROOT\` is the customer-confirmed absolute final service root.
\`service_name\` is metadata for release IDs, image names, labels and records only.
Never append \`service_name\` to \`DEPLOY_ROOT\`.

\`\`\`text
<service_root>/
├── bin/                         # 唯一日常运维入口
│   ├── doctor.sh
│   ├── deploy.sh
│   ├── service.sh
│   ├── rollback.sh
│   └── uninstall.sh
├── releases/<release-id>/       # 不可变版本单元
│   ├── bin/                     # 版本内部运行脚本
│   │   ├── start.sh
│   │   ├── stop.sh
│   │   ├── status.sh
│   │   └── healthcheck.sh
│   ├── lib/                     # 应用与依赖
│   ├── html/                    # 静态资源（适用时）
│   ├── conf/                    # 静态、非敏感默认配置
│   ├── overrides/               # 该 release 的不可变增量层
│   ├── release-manifest.json
│   └── container/               # Docker 描述和身份材料（适用时）
├── current -> releases/<release-id>
├── conf/                        # 外置运行配置和 secrets
├── data/                        # 业务数据
├── logs/                        # 运行日志
├── run/                         # lock、state 和可选 PID 元数据
└── release-records/             # record 和 sequence.state
\`\`\`

\`current\`、\`releases\` 和外置 \`conf\` 边界是强制的。运行配置、日志、运行状态、
操作记录和不可重建数据不得只存在于 release 或容器可写层。service root 根目录不得
放置 5 个日常运维脚本；版本 release 的 \`bin/\` 不得放置交付包或日常运维入口。

## Two-stage package and service boundary

构建/交付阶段使用独立的临时包根目录：

\`\`\`text
deploy-package/
├── doctor.sh
├── deploy.sh
├── service.sh
├── rollback.sh
├── uninstall.sh
├── package-manifest.json
├── checksums.sha256
├── docs/
├── modes/
└── app/
\`\`\`

交付包入口只负责包校验、首次部署、升级引导和交付阶段编排。安装完成后，手册和
现场人员必须使用 \`<service_root>/bin/\` 的同名稳定入口；不得返回交付包目录执行
日常服务操作，也不得直接调用 \`releases/<release-id>/bin/\`。

## Entrypoint responsibilities

- \`<service_root>/bin/doctor.sh\`：只读现场检查和布局/包报告校验，不安装、不修复。
- \`<service_root>/bin/deploy.sh\`：只接受新鲜、绑定当前包和物理目录的 doctor 报告，然后执行部署/升级门禁。
- \`<service_root>/bin/service.sh\`：启动、停止、重启、状态和日志等日常服务操作。
- \`<service_root>/bin/rollback.sh\`：只回到 release record 记录的 \`previous_release\`。
- \`<service_root>/bin/uninstall.sh\`：卸载程序；数据默认保留并按确认表处理。
- \`releases/<release-id>/bin/*.sh\`：只提供该版本的内部启动、停止、状态和健康能力，不能选择 release、改变 \`current\` 或执行卸载。

## Physical resolution contract

Every stable service-root script MUST resolve its own physical directory before
using relative paths:

\`\`\`sh
SCRIPT_PHYSICAL_DIR=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd -P)
SERVICE_ROOT=$(CDPATH= cd -- "$SCRIPT_PHYSICAL_DIR/.." && pwd -P)
CURRENT_PHYSICAL=$(readlink -f -- "$SERVICE_ROOT/current")
RELEASES_PHYSICAL=$(CDPATH= cd -- "$SERVICE_ROOT/releases" && pwd -P)
case "$CURRENT_PHYSICAL" in
  "$RELEASES_PHYSICAL"/*) : ;;
  *) echo 'current escapes releases' >&2; exit 64 ;;
esac
\`\`\`

For a version-local script under \`releases/<release-id>/bin\`, three parents reach
the service root:

\`\`\`sh
SCRIPT_PHYSICAL_DIR=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd -P)
SERVICE_ROOT=$(CDPATH= cd -- "$SCRIPT_PHYSICAL_DIR/../../.." && pwd -P)
\`\`\`

On hosts without GNU \`readlink -f\`, use an equivalent \`realpath\`/physical-path
implementation and record the host-specific command. Never use \`dirname "$0"\` as
the final service root when \`$0\` traverses \`current\`.

The contract test MUST call both a stable service-root path and a physical release path:

\`\`\`text
/service-root/bin/service.sh
/service-root/current/bin/start.sh
/service-root/releases/<release-id>/bin/start.sh
\`\`\`

It MUST assert identical physical service root and release target values, and reject
a root-level operator script, a missing or misplaced service-root entrypoint, a release
admin entrypoint, a regular \`current\` directory, a dangling link, and a link escaping
the releases boundary.

## Atomic current switch

After staging and validation, create the temporary link in the same directory and rename it:

\`\`\`sh
ln -s -- "$service_root/releases/$release_id" \
  "$service_root/.current.$release_id.tmp"
mv -Tf -- "$service_root/.current.$release_id.tmp" "$service_root/current"
test "$(readlink -f -- "$service_root/current")" = \
  "$(readlink -f -- "$service_root/releases/$release_id")"
\`\`\`

If same-filesystem atomic replacement is unavailable, stop and report. Never switch to a
staging directory, a regular directory, or a path outside \`releases/\`. On failure, restore
the recorded \`previous_release\`, restart its exact identity and rerun status/health.

## Configuration and mount boundary

Tar extraction MUST target only a staging directory below \`releases/\` and MUST reject
entries named \`conf\`, \`logs\`, \`run\`, \`release-records\`, or their absolute/relative
variants when they target the live service root. The live file
\`<service_root>/conf/<name>\` remains untouched during release promotion.

Docker host paths MUST be checked manifest inputs. \`conf\`, \`data\`, \`logs\` and
\`release-records\` are cross-release durable boundaries; release-bound \`overrides/\`
are immutable inputs and must resolve to physical paths under release directories.
Never mount a global \`<service-root>/overrides\`, \`/var/run/docker.sock\`, the host root,
or a release directory as writable application data.
