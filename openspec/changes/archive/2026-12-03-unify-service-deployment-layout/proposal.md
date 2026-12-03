# Proposal

## Why

当前部署标准在物理机、Docker 和 Kubernetes 之间使用不同的发布路径和入口语义，实施人员难以判断当前版本、配置位置和重启方式。需要建立一套跨运行模式一致的服务根目录与生命周期入口，同时保留不可变版本、可审计回滚和依赖健康门禁。

## What Changes

- **BREAKING** 统一服务根目录为 `/home/[xxx]/deploy/[service]/`，固定包含 `lib/`、`conf/`、`data/`、`bin/` 和 `rollback/`。
- **BREAKING** 取消 `current` 和 `active-release` 目录/文件；根目录 `lib` 必须原子链接到 `rollback/releases/<release-id>/lib`，release ID 使用时间戳、版本和三位序号。
- 将 `rollback/releases/<release-id>/` 定义为不可变版本单元，保存 `lib/`、版本 manifest 和校验文件；失败版本保留，回滚通过恢复 `lib` 链接完成。
- 强制 `bin/start.sh`、`bin/stop.sh`、`bin/restart.sh`、`bin/doctor.sh` 四个可执行入口，并让物理机、Docker、Kubernetes 和 systemd 适配器统一经过这些入口。
- systemd Unit 名称必须严格为 `<service_name>.service`；主动重启先执行依赖探针，systemd 自动启动也执行启动前探针。
- 将外部运行配置固定在 `conf/<service_name>.env`，敏感配置可拆分为 `conf/<service_name>.secret.env`；`data/` 保存日志、运行记录和审计记录，升级不得覆盖配置与业务数据。
- 更新部署布局、生命周期、Docker/Kubernetes 适配、操作手册、清单/schema 和契约测试，删除与新目录语义冲突的 `current`/全局 override 要求。

## Capabilities

### New Capabilities

无。该变更修改现有服务部署标准的行为契约。

### Modified Capabilities

- `service-deployment-standard`: 统一跨模式服务根目录、版本链接、生命周期入口、systemd 命名、外置环境文件和依赖探针规则。

## Impact

- 影响 `service-deploy/SKILL.md`、references 中的布局、生命周期、Docker/Kubernetes、部署包和操作手册文档。
- 影响 `service-deploy` 的 package/persistence schema、当前路径契约测试、预检测试和新增的入口脚本/重启探针契约测试。
- 不新增运行时依赖；仅要求 Linux shell、systemd（可选）以及服务声明的依赖探针命令。
- 现有依赖 `current`、旧 release-root 解析或非标准 systemd Unit 名称的包需要按新契约迁移。
