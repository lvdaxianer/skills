# Design

## Context

现有规范把交付包根入口、service-root `bin/`、release 内部 `bin/` 和根级 `current` 混在同一条操作链上。新方案保留不可变 `releases/<release-id>/` 和 release 外部持久化目录，但只保留一个安装后入口层，并让 `lib` 成为唯一活动版本选择器。详见 `proposal.md` 及本 change 的四个 delta spec。

## Goals / Non-Goals

**Goals:**

- 让安装完成后的所有日常命令都从 `<service_root>/bin/` 执行。
- 让 `lib -> releases/<release-id>/lib` 成为唯一可解析的活动版本边界。
- 让 VM、Docker、Kubernetes 共享同一逻辑 service-root 目录契约，同时保留各模式的物理持久化门禁。
- 使包根只承担一次性 bootstrap，不再复制日常运维入口。
- 保持升级、回滚、保留清理、审计记录和失败保护的可验证性。

**Non-Goals:**

- 不创建或管理 Kubernetes 集群、Docker daemon 或外部数据库。
- 不把 `current` 改名后继续保留为第二个 selector；迁移后不再创建该链接。
- 不把运行数据、日志、配置或 release records 移入不可变 release 目录。
- 不在本 change 中增加新的生命周期后端或新的持久化产品。

## Decisions

### 1. Installed service root has one entry layer

`<service_root>/bin/` 固定包含九个入口：五个管理入口和四个生命周期 helper。`service.sh` 是日常 facade，`start.sh`、`stop.sh`、`status.sh`、`healthcheck.sh` 是同目录的可独立诊断/执行 helper；它们都通过共享的 root/path 解析逻辑定位活动 release。

选择同目录而不是保留 `releases/<id>/bin/` 的原因是避免 operator 在“包入口 / 稳定入口 / 版本入口”之间猜测。release 内只保留应用运行材料和 manifest，不再携带会与 service-root 入口竞争的 shell。

### 2. `lib` is the only active selector

发布准备完成后，在 `releases/` 同目录创建临时链接，再用原子 rename 替换 `lib`。目标必须精确解析为 `releases/<release-id>/lib`，并通过 realpath boundary check 防止越界。记录中用 `previous_release` 保存旧目标，失败时按同样的原子链接替换恢复旧 `lib`。

选择 `lib` 而不是 `current` 的原因是用户确认的服务结构已经把 `lib` 作为统一版本资源入口；删除 `current` 可消除两个活动版本 selector 产生的歧义。任何旧 `current`、`active-release` 或 `rollback/releases` 形态都在 package/doctor/deploy 阶段拒绝。

### 3. Package bootstrap is separate from installed operations

`deploy-package/` 根目录只保留一次性 `install.sh`。供安装后使用的九个脚本作为 `app/bin/` 中的应用材料随包交付，由安装器在完成目录确认和 preflight 后复制/安装到 `<service_root>/bin/` 并校验 executable bit、checksum 和 manifest identity。根目录不再出现五个管理脚本的重复副本，也不引入额外的 `payload/` 层。

这样包可以自包含且支持离线安装，同时明确包阶段和 service-root 阶段的边界；安装完成后即使交付包被移走，服务仍能独立运维。

### 4. Logical persistence contract is shared across modes

所有模式都以 `<service_root>/{bin,lib,releases,conf,data,logs,run,release-records}` 作为逻辑契约。VM 将这些目录落实为确认过的绝对宿主机目录；Docker 通过确认过的 host path 或 named volume 映射到相同逻辑路径；Kubernetes 通过 PVC/PV 映射到相同逻辑路径。模式选择不会改变应用看到的目录语义。

物理实现仍由各模式独立 preflight：Kubernetes 没有可用 PVC/PV 时硬失败，不使用 `hostPath` 或静默降级；Docker/VM 没有客户确认的物理路径时保持 dry-run。

### 5. Backward migration is fail-closed

安装器先读取旧目录布局并生成迁移预览：旧 `current` 的 release 被解析为候选 active release，旧 service-root 管理入口被识别为待迁移入口。只有路径、权限、checksum、持久化目录和运行身份全部通过，才会创建新 `bin/`、准备 `lib` 和写入 release record；任何失败都不停止当前服务、不删除旧 selector、不替换旧入口。

迁移成功后，先验证新 `lib` 和九个入口，再按记录执行服务切换，最后将旧 `current` 标记为禁止继续使用的 legacy artifact（不把它作为运行时 selector）。回滚只恢复到记录的旧 release，不自动猜测其他版本。

## Risks / Trade-offs

- [旧脚本或 systemd unit 仍引用 `current`] → preflight 明确报告引用路径；迁移前生成新 unit/adapter 并在 dry-run 中验证，未完成则不切换。
- [同一 service root 下的 `bin` 入口与应用 release 内容版本不一致] → 九个入口和 release manifest 使用同一 package SHA/checksum 绑定；doctor 在启动前校验绑定关系。
- [`lib` 原子替换过程中链接目标被删除] → release 在切换前完成 checksum/health validation，retention 保护当前和 previous `lib` 目标，清理使用 realpath 后再执行。
- [Docker/Kubernetes 的物理挂载遮蔽应用内容] → persistence gate 禁止挂载覆盖 `/app`、`/app/bin`、`/app/lib`、`/app/html` 或 entrypoint，并要求独立扩展点和审计 checksum。
- [用户仍从交付包目录执行日常命令] → 包 manifest 只声明 `install` 为根入口，手册、doctor 输出和 contract tests 统一给出 service-root 命令。

## Migration Plan

1. 更新 package manifest/schema、layout contract、preflight 和 retention contract，使新布局先能被测试识别。
2. 为新包生成 `app/bin/` 九个入口和一次性 `install.sh`，安装器在最终写入前完成静态与现场门禁。
3. 对已有服务执行只读迁移预览，解析旧 `current` 和持久化边界，生成 `previous_release` 与新布局记录。
4. 在确认通过后创建/校验 service-root `bin/` 和 `lib`，执行停止、原子切换、启动、健康检查；失败时保持旧运行版本。
5. 验证 VM、Docker、Kubernetes 的持久化映射、升级、回滚、卸载和保留清理，再更新手册与 skill。

## Open Questions

无。入口数量、`lib` selector、包根 bootstrap、三种模式的逻辑目录和失败保护均已由用户确认或由本 change 的规格固定。
