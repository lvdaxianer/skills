# Design

## Context

当前 `service-deploy` 已经具备不可变 release、预检、持久化资源、Docker/Kubernetes 和回滚契约，但布局仍以 `releases/` 与 `current` 为主，生命周期入口也允许多种位置。此次设计以 proposal 和 delta spec 为边界，把服务根目录收敛为客户确认的单一物理根，并把版本选择收敛为根目录 `lib` 的物理软链接。

## Goals / Non-Goals

**Goals:**

- 为 host-process、Docker 和 Kubernetes 提供相同的根目录语义和四个生命周期入口。
- 让版本切换只发生在 `lib` 软链接上，并保留 immutable release、失败版本、回滚目标和审计证据。
- 让 systemd 使用可预测的 `<service_name>.service`，同时保证主动重启先通过依赖探针。
- 让 `conf/` 和 `data/` 成为跨版本的外置边界，并在契约测试中验证路径、权限、校验和及敏感信息边界。

**Non-Goals:**

- 不实现具体业务服务的 Elasticsearch、数据库或其他依赖客户端；依赖探针由服务 manifest 声明并由统一入口调度。
- 不安装或配置 Docker、Kubernetes、systemd 或集群；只校验已声明且可用的运行环境。
- 不把宿主机 `lib` 整体挂载覆盖 Docker/Kubernetes 镜像内的 `/app/lib`。
- 不迁移现有客户机器上的目录或数据；迁移只提供契约和 dry-run 检查，实际迁移由实施人员按记录执行。

## Decisions

### 1. 固定五目录，版本单元位于 rollback/releases

服务根目录固定为：

```text
<service-root>/
├── lib -> rollback/releases/<release-id>/lib
├── conf/
├── data/
├── bin/
└── rollback/
    └── releases/<release-id>/
        ├── lib/
        ├── release-manifest.json
        └── checksums.sha256
```

`conf/`、`data/` 和稳定入口在 release 外；版本内容和版本证明在 `rollback/releases/<release-id>` 内。`logs/`、`records/` 和需要持久化的运行资料放入 `data/` 的声明子目录，临时运行状态不作为业务数据或回滚输入。

选择这一布局而不是继续使用根目录 `releases/` 的原因是让实施人员只需要记住服务根下的五个边界；选择 `rollback/releases` 而不是把旧版本压缩包散放在 `data/` 的原因是保留可校验、可保留和可审计的 release 单元。

### 2. 用 lib 软链接作为唯一活动版本选择

发布器在服务锁内创建完整的新 release，校验 manifest、文件 checksum、权限和依赖材料，然后在同一目录创建临时软链接并用原子重命名替换 `<service-root>/lib`。它不会创建 `current` 或 `active-release`，也不会按目录排序猜测版本。

所有入口首先解析 `$0` 得到物理 service root，再使用 `readlink -f <service-root>/lib`。解析结果必须是 `rollback/releases/<release-id>/lib` 的直接 release 子路径，并且必须与同一 release 单元的 manifest 一致。切换失败时保留新 release，恢复旧的 lib 链接并重新执行健康检查。

选择软链接而不是复制目录，是为了避免半复制状态、减少回滚成本，并让旧版本保留为可直接验证的物理目录。选择根目录链接而不是 `current` 链接，是为了让“服务正在使用的库”成为唯一、直观的操作入口。

### 3. bin 是稳定的生命周期适配层

根目录 `bin/` 强制提供四个可执行脚本：`start.sh`、`stop.sh`、`restart.sh`、`doctor.sh`。脚本负责解析活动 lib、加载外部配置、校验目标身份和调用模式适配器：

- host-process 调用声明的进程命令和精确身份检查；
- Docker 调用渲染到物理 release 路径的 Compose/CLI manifest；
- Kubernetes 调用已确认 Namespace、PVC/PV 和 workload identity；
- systemd 由 `<service_name>.service` 调用 `start.sh`/`stop.sh`，而操作员的 `restart.sh` 调用同名 Unit。

入口层不使用宽泛的 `killall`、模糊容器匹配或“最新版本”猜测。`doctor.sh` 通过阶段参数复用同一份只读检查逻辑，至少支持部署前检查、重启前依赖检查和启动后健康检查。

### 4. systemd 命名和重启路径固定

systemd Unit 只允许 `/etc/systemd/system/<service_name>.service`。Unit 的 `ExecStart` 和 `ExecStop` 指向 service root 的稳定脚本，`EnvironmentFile` 指向确认后的 `conf/<service_name>.env`；敏感配置文件按同一 loader 的受限语法单独声明。

主动重启不直接操作进程：`restart.sh` 先运行 required 依赖探针，全部通过后执行 `systemctl restart <service_name>.service`，然后运行 readiness、liveness、依赖和业务 smoke。Unit 可以使用 `Restart=on-failure` 做进程故障恢复，但启动前仍必须执行 `ExecStartPre` 依赖检查。这样主动重启不会在关键依赖不可用时先停止当前实例。

### 5. 配置与依赖探针由 manifest 声明

`conf/<service_name>.env` 是跨模式的逻辑配置源，发布包不能复制或覆盖它。Shell loader 只接受受限的 `KEY=value`，systemd 使用相同语义的 EnvironmentFile 校验；Docker/Kubernetes 适配器根据 manifest 生成 env_file、ConfigMap 或 Secret 引用，但不把秘密写入镜像、报告或日志。

依赖探针包括名称、类型、required/optional、协议或命令、超时和重试策略。`doctor.sh` 只读执行并输出脱敏摘要。required 探针失败时主动重启在停止旧实例前返回失败；optional 探针失败只产生告警。启动后的健康矩阵仍然必须通过，不能以重启前探针替代服务健康验证。

### 6. 保留旧标准的安全门禁

目录变化不放宽原有 package SHA、三层 preflight、客户确认目录、PVC/PV、端口冲突、权限、迁移、健康、回滚和 retention 要求。所有删除候选都解析到 `rollback/releases` 下的精确 release；根目录 `lib` 目标、失败版本、未验证版本和记录的回滚目标受保护。Docker 的 override chain 继续使用物理 release 路径，不能指向根目录软链接或全局 override。

## Risks / Trade-offs

- [旧包仍依赖 `current`] → 静态 package validator 和 contract test 明确拒绝 `current`/`active-release` 入口，并输出迁移提示；不自动改写客户现场。
- [软链接被越界或替换为普通目录] → `doctor.sh`、部署 gate 和每个生命周期入口都用物理解析验证 direct-child 边界、manifest 和 checksum。
- [配置文件语法被不同运行时解释不一致] → 使用受限 KEY=value 子集，systemd、Shell、Docker 和 Kubernetes 适配器共用同一份语法校验，不把变量值写入证据。
- [重启前依赖探针通过但启动后依赖立即故障] → 依赖探针只作为 restart gate；启动后继续执行完整 readiness、liveness、dependency 和 smoke，失败则按记录的旧 lib 目标恢复。
- [把 data/run 当成业务数据保留] → 将临时运行状态标记为可重建，不作为 release 输入；只有 logs/records 和服务声明的数据进入持久化清单。
- [同一秒发布冲突] → release ID 保持 service name、14 位时间戳、版本/short SHA 和三位单调序号，序号在 `rollback/deploy.lock` 内分配且失败不复用。

## Migration Plan

1. `doctor.sh` 只读识别旧 `current`/旧根目录布局，解析现有活动版本、配置、数据和 systemd Unit，不自动停止或覆盖。
2. 实施人员确认新的 service root、owner/group、权限、备份和数据保留策略；将可验证的旧 release 复制或重新打包为新的 `rollback/releases/<release-id>`，生成 manifest/checksum。
3. 在 dry-run 中验证四个 `bin` 脚本、`conf` loader、依赖探针、systemd Unit 名称、容器/Pod manifest 和回滚预留空间。
4. 通过安装预览后停止当前目标，原子创建新的 `lib` 链接，使用 `<service_name>.service` 或选定模式启动，并执行完整健康矩阵。
5. 成功后记录新 release 和旧 lib 目标；失败则保留新 release，恢复旧链接并验证旧服务。任何旧 `current` 目录仅在确认不再被保护链引用后由 retention preview/apply 处理。

## Open Questions

无。服务依赖名称、探针方式和 required/optional 状态由各发布包 manifest 声明，不改变本次目录与生命周期设计。
