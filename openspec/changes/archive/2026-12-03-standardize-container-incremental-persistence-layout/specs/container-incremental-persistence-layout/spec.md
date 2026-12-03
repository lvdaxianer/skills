# container-incremental-persistence-layout Specification

## Purpose

为 Docker 和 Kubernetes 部署定义同级服务根目录、精确 release 软链接和镜像默认资源之上的增量覆盖契约。

## ADDED Requirements

### Requirement: Service root uses same-level selectors

服务根目录 MUST 直接包含 `lib`、`html`、`conf`、`data`、`bin` 和 `rollback`。`lib`、`html`、`conf` MUST 是软链接，并分别指向同一个 `rollback/releases/<release-id>/lib`、`html`、`conf`。

#### Scenario: Validate active release selectors
- **WHEN** 校验服务根目录
- **THEN** 三个链接 MUST 存在、可解析、未越界、未悬空、不是普通目录，并且解析出的 release ID 完全一致

#### Scenario: Reject mixed release selectors
- **WHEN** `lib`、`html` 或 `conf` 指向不同 release
- **THEN** 校验 MUST 失败，不能启动、创建容器或创建 Pod

### Requirement: Release stores incremental resource directories

每个 release MUST 直接包含 `lib/`、`html/`、`conf/`、`release-manifest.json` 和 checksum。`lib/html/conf` 目录只允许保存本次增量文件，不得复制镜像默认资源树或使用未绑定的全局覆盖目录。

#### Scenario: Load image defaults plus delta
- **WHEN** release 只包含部分 `lib`、`html` 或 `conf` 文件
- **THEN** runtime MUST 按声明的 release chain 加载增量文件，并对未覆盖文件继续使用镜像默认值

#### Scenario: Validate delta files
- **WHEN** 发布增量 release
- **THEN** 每个增量文件 MUST 在 manifest 中有路径、模式、原因、兼容性和 SHA-256，且 MUST 是声明 extension point 内的普通文件

### Requirement: Docker mounts release deltas without hiding image defaults

Docker MUST 使用客户确认的 release 物理路径只读挂载增量 `lib/html/conf`，挂载目标 MUST 是声明的 override extension point，不得整体覆盖 `/app`、`/app/bin`、镜像默认目录或 entrypoint。

#### Scenario: Render Docker release mounts
- **WHEN** 渲染 Compose 或 CLI manifest
- **THEN** 每个 override chain layer MUST 使用精确物理路径并绑定到独立 extension point，不能使用根软链接作为隐式挂载源

### Requirement: Kubernetes uses existing persistent resources

Kubernetes MUST 使用客户确认的现有 PVC/PV 保存 release 增量和必要持久化数据，禁止 `hostPath`、匿名卷和 Pod writable layer 作为唯一来源。代码/配置增量 MUST 只读挂载并保留镜像默认值。

#### Scenario: Validate Kubernetes persistence
- **WHEN** 创建或更新 workload
- **THEN** 每个 `lib/html/conf` 增量资源 MUST 绑定已存在且已确认的 PVC/PV 或明确的 ConfigMap/Secret extension point，并记录 Namespace、容量、访问模式、备份和恢复证据

### Requirement: Atomic switch and rollback cover all selectors

发布和回滚 MUST 在锁内原子切换 `lib/html/conf` 三个链接，记录精确 release ID、manifest、checksum、override chain 和 workload/container identity。

#### Scenario: Roll back a container release
- **WHEN** 新 release 健康或挂载校验失败
- **THEN** 系统 MUST 恢复记录的上一 release 的三个链接、增量链和运行身份，不得选择最新目录或第三个版本
