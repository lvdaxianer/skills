# Proposal

## Why

当前部署规范同时描述了旧的 `lib -> rollback/releases` 布局、v2 的
`current -> releases/<release-id>` 布局，以及交付包根目录和安装后服务根目录的
两套入口，导致实施人员无法判断命令应该从哪里执行。现在需要把交付包、已安装
服务和版本运行层明确分开，并把错误层级变成机器可验证的硬失败。

## What Changes

- **BREAKING**：将安装后的唯一服务根目录结构固定为 `<service_root>/bin/`、
  `releases/<release-id>/bin/`、`current -> releases/<release-id>` 以及外置的
  `conf/`、`data/`、`logs/`、`run/`、`release-records/`。
- **BREAKING**：日常部署、升级、诊断、服务操作、回滚和卸载只能从
  `<service_root>/bin/` 的稳定入口执行；服务根目录本身不得再放这 5 个脚本。
- 将 `releases/<release-id>/bin/` 限定为版本内部运行脚本，不得放置部署包入口或
  日常运维入口。
- 将 `deploy-package/` 定义为构建/交付阶段的临时包根目录，保留 5 个交付入口、
  `package-manifest.json`、校验和、文档、模式材料和应用材料。
- 更新服务部署技能、目录布局、交付包、运维手册、manifest/schema、契约测试和
  OpenSpec 规范，拒绝旧的 `lib/rollback` 结构、根目录入口、全局 override 输入和
  未声明的运行脚本层。
- **BREAKING**：入口职责和路径不匹配、`current` 越界、版本运行层混入运维入口、
  或交付包缺少固定入口时，校验必须失败并保持 dry-run。

## Capabilities

### New Capabilities

无。该变更统一并收紧现有部署能力，不引入新的独立能力。

### Modified Capabilities

- `service-deployment-standard`：将服务根目录、release 选择器和生命周期入口改为
  当前 canonical 结构，并增加入口职责的硬门禁。
- `deployment-package-delivery`：明确交付包根目录与安装后服务根目录的边界，保留
  交付包入口但禁止将其误认为运行目录入口。
- `deployment-operator-handbook`：将安装后的日常操作路径统一为
  `<service_root>/bin/`，并要求手册区分构包阶段和部署后阶段。

## Impact

- 受影响文件：`service-deploy/SKILL.md`、`service-deploy/references/` 下的布局、
  交付包和手册文档、相关 manifest/schema、契约测试与评估样例。
- 受影响规范：现有使用 `lib`、`rollback`、根目录入口或 `current` 选择器的部署包
  需要迁移到新结构；不兼容结构不得继续部署。
- 不改变 Docker/Kubernetes 的持久化确认、镜像身份、健康检查和回滚安全门禁，
  但这些门禁必须读取新的物理 service root 和 release 路径。
