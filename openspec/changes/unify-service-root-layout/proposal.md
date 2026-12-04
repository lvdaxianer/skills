# Proposal

## Why

当前规范同时维护交付包入口、service-root 管理入口、release 内部入口和 `current` 选择器，入口层级与目录层级重复，现场人员难以判断哪个脚本是真正的运维入口。需要把所有安装后的 Shell 统一收敛到 `<service_name>/bin/`，并让 `lib` 软链接成为唯一活动版本选择器，同时让 VM、Docker、Kubernetes 共享同一套逻辑服务根目录。

## What Changes

- **BREAKING**：统一使用一个 `deploy-package` 概念；交付物只保留一次性 `install.sh`，不再提供包根目录的五个日常运维脚本。
- **BREAKING**：安装后的 `<service_name>/bin/` 统一承载管理入口和生命周期脚本，包括 `doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh`、`uninstall.sh`、`start.sh`、`stop.sh`、`status.sh` 和 `healthcheck.sh`。
- **BREAKING**：活动版本由 `lib -> releases/<release-id>/lib` 唯一选择，不再创建或依赖 `current`。
- 保留 `releases/<release-id>/` 不可变版本边界；配置、数据、日志、运行状态和发布记录继续位于服务根目录外置边界。
- `service.sh` 作为统一服务操作门面，负责调用同一 `bin/` 下的生命周期脚本并执行健康门禁。
- VM、Docker 和 Kubernetes 采用同一套逻辑目录与持久化资源清单；VM 使用确认的绝对目录，Docker 使用确认的宿主机路径/volume，Kubernetes 使用现有 PVC/PV，禁止 `hostPath` 或模式静默降级。
- 更新 package/schema、布局与 current contract、持久化 contract、retention、手册、评估样例和回归测试。

## Capabilities

### New Capabilities

无。

### Modified Capabilities

- `service-deployment-standard`：修改服务根目录、入口职责、活动版本选择、生命周期和回滚契约。
- `service-deployment-persistence-gate`：统一 VM、Docker、Kubernetes 的逻辑持久化边界，并保留模式特定的物理存储门禁。
- `deployment-package-delivery`：将交付物入口收敛为一次性 `install.sh`，禁止包根目录重复提供日常运维入口。
- `deployment-operator-handbook`：统一说明安装入口与安装后 `<service_name>/bin/` 操作路径。

## Impact

- 受影响文件：`service-deploy/SKILL.md`、`service-deploy/references/` 下的布局、生命周期、持久化、交付和手册材料、manifest/schema、契约脚本和测试。
- 受影响行为：旧的 `current`、release 内 `bin`、包根五入口和 `rollback/releases` 结构不再作为 canonical 部署结构。
- Docker/Kubernetes 的镜像身份、PVC/PV、备份恢复、健康检查和安全门禁保持不变，但必须映射到统一服务根目录契约。
