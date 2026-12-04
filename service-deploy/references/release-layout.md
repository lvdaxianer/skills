# Canonical Service Layout and Physical Path Contract

## Path model

DEPLOY_ROOT is the customer-confirmed absolute final service root. service_name is
metadata only and MUST NOT be appended to DEPLOY_ROOT.

    <service_root>/
    ├── bin/                         # 唯一安装后运维入口
    │   ├── doctor.sh
    │   ├── deploy.sh
    │   ├── service.sh
    │   ├── rollback.sh
    │   ├── uninstall.sh
    │   ├── start.sh
    │   ├── stop.sh
    │   ├── status.sh
    │   └── healthcheck.sh
    ├── releases/<release-id>/       # 不可变版本单元
    │   ├── lib/
    │   ├── html/
    │   ├── conf/
    │   ├── overrides/
    │   ├── release-manifest.json
    │   └── container/
    ├── lib -> releases/<release-id>/lib
    ├── conf/
    ├── data/
    ├── logs/
    ├── run/
    └── release-records/

lib 是唯一活动版本 selector；current、active-release、rollback/releases 和
service root 根目录入口均被禁止。运行配置、日志、运行状态、操作记录和不可重建
数据不得只存在于 release 或容器可写层。

## Package and service boundary

统一交付包根目录只承担一次性 bootstrap：

    deploy-package/
    ├── install.sh                  # 唯一包根入口
    ├── package-manifest.json
    ├── checksums.sha256
    ├── docs/
    ├── modes/
    └── app/
        └── bin/                    # 安装到 service_root/bin 的九个脚本

安装完成后，所有日常操作都从 service_root/bin 执行；不得返回交付包目录，也不得
直接调用 release 内部 shell。

## Entrypoint responsibilities

- doctor.sh：只读现场检查、布局和包报告校验，不安装、不修复。
- deploy.sh：只接受绑定当前包和物理目录的新鲜 doctor 报告，执行部署/升级门禁。
- service.sh：统一 facade，提供 start、stop、restart、status、logs 等日常操作。
- start.sh、stop.sh、status.sh、healthcheck.sh：同目录生命周期 helper，解析 lib
  后调用精确运行身份。
- rollback.sh：只回到 release record 记录的 previous_release。
- uninstall.sh：卸载程序；数据默认保留并按确认表处理。

## Physical resolution contract

每个稳定脚本 MUST 从自身物理路径解析 service root，再解析 lib：

    SCRIPT_PHYSICAL_DIR=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd -P)
    SERVICE_ROOT=$(CDPATH= cd -- "$SCRIPT_PHYSICAL_DIR/.." && pwd -P)
    LIB_PHYSICAL=$(readlink -f -- "$SERVICE_ROOT/lib")
    RELEASES_PHYSICAL=$(CDPATH= cd -- "$SERVICE_ROOT/releases" && pwd -P)
    case "$LIB_PHYSICAL" in
      "$RELEASES_PHYSICAL"/*/lib) : ;;
      *) echo 'lib escapes releases' >&2; exit 64 ;;
    esac

contract test MUST 验证九个 service-root 入口、lib 的精确 release/lib 目标、release
目录不含 bin/，并拒绝 root 重复入口、悬空/越界 lib 和任何 legacy selector。

## Atomic lib switch

准备和校验完成后，在 service_root 同一目录创建临时链接并 rename：

    ln -s -- "$service_root/releases/$release_id/lib" "$service_root/.lib.$release_id.tmp"
    mv -Tf -- "$service_root/.lib.$release_id.tmp" "$service_root/lib"
    test "$(readlink -f -- "$service_root/lib")" = \
      "$(readlink -f -- "$service_root/releases/$release_id/lib")"

失败时按记录的 previous_release 原子恢复旧 lib，重启精确旧身份并复验状态、健康和
业务 smoke；不得猜测第三个版本。
