# Proposal: 统一容器增量持久化目录布局

## Why

现有 Docker/Kubernetes 文档把 `lib`、`html`、`conf` 的覆盖边界描述成禁止挂载或放在额外的 `overrides/` 层级，和实际约定不一致。统一服务根目录应让 `lib`、`html`、`conf` 与 `data`、`bin`、`rollback` 同级，其中前三者都是指向当前 release 对应目录的软链接；容器只挂载 release 中的增量内容，不整体替换镜像目录。

## What Changes

- 将统一服务根目录改为同级 `lib`、`html`、`conf`、`data`、`bin`、`rollback`。
- 要求 `lib/html/conf` 三个软链接共同指向同一个 `rollback/releases/<release-id>/` 下的对应目录。
- 将 Docker/Kubernetes 的增量覆盖目录改为 release 直系子目录 `lib/`、`html/`、`conf/`，不再要求 `release/overrides/` 作为唯一布局。
- 保留镜像默认资源；外部挂载只提供增量文件，并通过 manifest、checksum 和有序 release 链加载。
- 更新 Docker/Kubernetes schema、目录契约测试、部署清单、手册和生命周期/回滚引用。

## Impact

### New Capabilities

- `container-incremental-persistence-layout`: Docker/Kubernetes 的同级软链接、release 增量目录和挂载边界。

### Modified Capabilities

- None. Existing backend lifecycle and release identity remain unchanged; this change clarifies the shared service-root layout and container override boundary.
