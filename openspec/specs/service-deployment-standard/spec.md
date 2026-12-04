# Service Deployment Standard

## Purpose

为不同服务提供一致、可配置、可回滚的版本化部署行为，确保发布版本、运行配置、生命周期操作和保留清理彼此隔离且可审计。

## Requirements

### Requirement: Deployment root and layout are configurable

部署流程 SHALL 接受绝对 `deploy_root` 和稳定的 `service_name`；`deploy_root` 是最终物理 `service_root`，不得再拼接 `service_name`。确认后的服务根目录 MUST 遵循新的 canonical 目录树：`bin/` 是唯一日常运维入口，`releases/<release-id>/` 是不可变版本，`lib` 是唯一活动版本选择器并链接到 `releases/<release-id>/lib`，`conf/`、`data/`、`logs/`、`run/` 和 `release-records/` 位于 release 外部；不得创建或依赖根级 `current`。

#### Scenario: Use a custom deployment root
- **WHEN** 客户确认 `/home/deployer/deploy/order-api` 作为服务根目录
- **THEN** 物理机、Docker 和 Kubernetes 的部署材料 MUST 以该目录为唯一 service root，且不得追加 `service_name`；目录 MUST 提供 `bin/`、`releases/`、`lib`、外置运行目录和 release records，并且 `lib` MUST 指向 `releases/<release-id>/lib`

#### Scenario: Use the default deployment root
- **WHEN** 用户只提供服务名和发布包而没有客户确认的绝对服务根目录
- **THEN** 流程 MAY 展示建议值，但 MUST 保持 dry-run，不得创建目录、停止服务或切换 `lib`

#### Scenario: Reject path escape
- **WHEN** 解析后的目标路径不在 service root 下，或 `lib` 不是 `releases/<release-id>/lib` 下的物理目录
- **THEN** 流程 MUST 在任何停止、容器创建或写入动作前失败

#### Scenario: Reject current-style selectors
- **WHEN** 包或现场声明 `current`、`rollback/releases`、`active-release`，或把运维入口放在 service root 根目录或 release 内部
- **THEN** 校验 MUST 失败，并要求迁移到 service root 的 `bin/`、`releases/` 和 `lib` canonical 结构

### Requirement: Deployment mode is selected before preflight

部署流程 MUST 在任何写入或停止动作前要求实施人员明确选择 `host-process`、`docker-container` 或已有 Kubernetes 集群部署，并只执行所选模式的环境检测、材料校验和生命周期操作。

#### Scenario: Select host-process mode
- **WHEN** 实施人员选择本机直接运行
- **THEN** 流程 MUST 检查支持的系统、架构、权限、磁盘、端口、生命周期能力和包内运行时，并不得读取 Docker 或 Kubernetes 材料作为替代

#### Scenario: Select Docker mode
- **WHEN** 实施人员选择 Docker
- **THEN** 流程 MUST 检查 Docker daemon、Compose/CLI、架构、存储、端口、挂载权限和镜像传输材料，并在不满足时停止

#### Scenario: Select Kubernetes mode without a usable cluster
- **WHEN** 实施人员选择 Kubernetes 且 `kubectl`、kubeconfig、集群连接、目标命名空间或必要权限任一项不满足
- **THEN** 流程 MUST 立即停止，不得安装 Kubernetes、创建本地替代运行时或继续写入应用资源

### Requirement: Environment preflight is a hard gate

安装器 MUST 提供只读的 `doctor` 或等价环境检测，并在安装、升级、容器替换、`lib` 切换或服务停止前展示通过项、失败项、修复建议和诊断证据位置；任何必需项失败都 MUST 保持原运行版本不变。

#### Scenario: Required preflight item fails
- **WHEN** 权限、磁盘、端口、运行时、依赖、持久化目录、包校验或集群检查不通过
- **THEN** 流程 MUST 停止并要求补齐现场条件，不得进入安装或升级阶段

#### Scenario: Preflight passes
- **WHEN** 所选模式的所有必需检测、包校验和客户目录确认均通过
- **THEN** 流程 MAY 展示安装预览并等待实施人员的明确确认

### Requirement: Operator lifecycle actions use package entrypoints

面向实施人员的服务操作 MUST 通过 `<service_root>/bin/` 下稳定且可执行的 `doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh`、`uninstall.sh`、`start.sh`、`stop.sh`、`status.sh` 和 `healthcheck.sh` 完成；`releases/<release-id>/bin/` 不得提供运行入口或同名运维入口；安装后的入口不得要求返回部署包目录。

#### Scenario: Restart the active release
- **WHEN** 实施人员执行 `<service_root>/bin/service.sh restart`
- **THEN** 入口 MUST 解析 `lib` 指向的精确 release，先执行声明的依赖探针，再调用同一 `bin/` 下的停止/启动 helper，并重新执行 readiness、liveness 和业务 smoke check

#### Scenario: Missing lifecycle entrypoint
- **WHEN** service-root `bin/doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh`、`uninstall.sh`、`start.sh`、`stop.sh`、`status.sh` 或 `healthcheck.sh` 任一不存在、不可执行或不在确认的 service root 下
- **THEN** 包校验 MUST 失败，且不得停止服务、切换 `lib` 或创建容器/Pod

#### Scenario: Ambiguous lifecycle target
- **WHEN** `lib` 是悬空链接、目标越界、目标不在 `releases/`，或 release 内脚本被当作稳定运维入口
- **THEN** 入口 MUST 停止并报告需要人工 reconcile 的证据，不得按最新目录猜测或使用宽泛匹配

### Requirement: Each release uses an immutable, sortable name

每次发布 SHALL 使用 `<service-name>-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>`；release 目录 MUST 位于 `releases/` 下，服务级序列 MUST 单调递增且永不复用。

#### Scenario: Allocate a release number concurrently
- **WHEN** 两个发布同时申请序列
- **THEN** 服务锁 MUST 使它们获得不同的三位序列，失败发布也消耗已分配序列

#### Scenario: Missing source metadata
- **WHEN** 无 Git SHA 且无有效包版本，或 release 试图写入 `rollback/releases/`
- **THEN** version MUST 为 `manual`，且旧 release 位置 MUST 被拒绝

#### Scenario: Release with a Git commit
- **WHEN** 发布包关联提交 `c0de7043...` 且序号为 1
- **THEN** 版本目录 MUST 类似 `releases/kbsearch-20261028100814-c0de704-001`

#### Scenario: Release without a Git commit
- **WHEN** 发布包没有提交记录但版本号为 `v1.2.3`
- **THEN** 版本字段 MUST 使用 `v1.2.3`，且目录仍 MUST 位于 `releases/`

#### Scenario: Manual release without metadata
- **WHEN** 发布包没有提交记录和版本号
- **THEN** 版本字段 MUST 使用 `manual`，且不得使用 `lib` 软链接猜测活动版本

### Requirement: Runtime configuration remains outside releases

运行配置和持久化数据 MUST 留在 release 之外；外置配置位于 `<service_root>/conf/`，数据、日志、运行状态和 release records 分别位于声明的外置目录。升级不得覆盖这些边界；Docker overlay MUST 通过显式 release manifest 进入运行时。

#### Scenario: Preserve existing runtime configuration
- **WHEN** 新版本发布且已有 `<service_root>/conf/` 或 `<service_root>/data/`
- **THEN** 新版本 MUST 复用这些外置输入，升级不得清空或覆盖它们；缺少必需配置、mount 或 override manifest 时 MUST 在 `current` 切换或容器替换前失败

#### Scenario: Unsafe shell configuration
- **WHEN** env 文件包含命令替换、函数、重定向、管道或执行语句
- **THEN** Shell loader MUST 拒绝加载并在 `current` 切换前失败

#### Scenario: Missing required key
- **WHEN** 必填 key 缺失或值为空
- **THEN** 部署 MUST 失败且不得切换 `current`

#### Scenario: Missing required configuration or mount
- **WHEN** 必需配置、required-persistent mount 或 override manifest 不存在、不可读或校验失败
- **THEN** 发布 MUST 在 `current` 切换或容器替换前失败，原活动版本保持不变

#### Scenario: Missing required configuration
- **WHEN** 必需配置或配置文件不可读
- **THEN** 部署 MUST 在切换 `current` 前失败，原活动版本保持不变

#### Scenario: Default library with incremental JAR
- **WHEN** `overrides/lib/custom.jar` 校验通过
- **THEN** runtime MUST 在保留默认 `/app/lib` 的前提下优先加载该 JAR，不能把整个 override 目录挂载到 `/app/lib`

### Requirement: Lifecycle commands are service-provided

稳定的 service-root `bin/` 入口 MUST 适配所有部署模式；`start.sh`、`stop.sh`、`status.sh` 和 `healthcheck.sh` 位于同一 `bin/`，由它们解析 `lib` 的精确 release 并调用版本内部运行逻辑；release 目录不得再承载生命周期脚本。

#### Scenario: Start a Docker service without systemd
- **WHEN** runtime target 为 `docker-container` 且没有 systemd unit
- **THEN** `<service_root>/bin/service.sh` 和同目录 helper 仍可使用 Compose 或 Docker CLI 的声明模式，且必须执行相同的容器身份和健康门禁

#### Scenario: Test both current and release entry points
- **WHEN** 服务包进入任一 host-process、Docker 或 Kubernetes 模式
- **THEN** contract test MUST 验证全部九个 `<service_root>/bin/` 入口存在且可执行、`lib` 解析到精确 release，并验证 `releases/<release-id>/bin/` 不存在职责重复入口

#### Scenario: Start with service scripts
- **WHEN** 服务提供同一 service-root `bin/` 下的 service facade 和 lifecycle helpers
- **THEN** 部署流程 MUST 使用这些入口完成停止、启动、重启前依赖检查和状态/健康检查

#### Scenario: Start without systemd
- **WHEN** 用户选择手动模式且没有 systemd unit
- **THEN** 部署仍可完成，且 systemd 不得成为硬性前置条件

#### Scenario: Use manual foreground mode
- **WHEN** 用户选择 `manual-foreground`
- **THEN** service-root `bin/start.sh` MUST 解析 `lib` 并调用目标 release 的前台运行逻辑，由用户通过 `Ctrl+C` 停止，流程不得要求 PID 文件或 systemd

#### Scenario: Use manual background mode
- **WHEN** 用户选择 `manual-background`
- **THEN** service-root `bin/start.sh` MUST 使用目标 release 的声明后台命令和精确进程身份校验，禁止使用宽泛的 `killall java`

#### Scenario: Use systemd mode
- **WHEN** 用户选择 `systemd`
- **THEN** systemd Unit MUST 调用确认 service root 下的稳定入口，并由入口解析 `lib` 的物理目标

#### Scenario: Systemd restart uses the service unit
- **WHEN** systemd 管理的服务执行 `<service_root>/bin/service.sh restart`
- **THEN** 脚本 MUST 先执行重启前依赖探针，再调用 `systemctl restart <service_name>.service`，不得直接启动或杀掉底层进程

#### Scenario: Use systemd for a Docker service
- **WHEN** runtime target 为 `docker-container` 且 lifecycle mode 为 `systemd`
- **THEN** `<service_name>.service` 只管理声明的 Docker/Compose adapter，adapter 必须使用 `lib` 解析出的 release manifest、精确 project/container identity 和外置配置

#### Scenario: Manual background identity is insufficient
- **WHEN** 只有 PID 文件而没有用户、完整 cmdline、release 路径、启动时间和端口归属校验
- **THEN** stop 或 rollback MUST 停止并报告，不得继续切换

#### Scenario: Preserve host lifecycle modes
- **WHEN** runtime target 为 `host-process`
- **THEN** systemd、manual-foreground、manual-background 行为和 `lib`/release 内部脚本的物理路径 contract test MUST 保持不变

#### Scenario: Runtime startup is self-contained
- **WHEN** image starts with registry、package、code 和 model repositories blocked and only declared business dependencies reachable
- **THEN** startup、readiness、liveness 和 smoke checks MAY proceed；检测到未声明下载或安装时 MUST 失败、保留 failed release 且不改变旧 `lib` 目标

### Requirement: Environment loading follows lifecycle mode

外置环境文件 MUST 根据生命周期模式加载：systemd 模式由 `<service_name>.service` 的 `EnvironmentFile` 加载，Shell 模式由 `bin` 启动命令显式加载；默认配置路径为 `<service-root>/conf/<service_name>.env`，敏感文件可为 `<service-root>/conf/<service_name>.secret.env`。Skill MUST 在报告中说明加载方式，且不得输出变量值。

#### Scenario: Load environment through systemd
- **WHEN** 生命周期模式为 `systemd`
- **THEN** `/etc/systemd/system/<service_name>.service` MUST 声明确认过的绝对 `EnvironmentFile` 路径，部署流程只检查文件存在、权限和受限语法，不记录变量值

#### Scenario: Load environment in manual foreground mode
- **WHEN** 生命周期模式为 `manual-foreground`
- **THEN** `bin/start.sh` 在执行主进程前 MUST 显式加载 `conf/<service_name>.env` 和声明的敏感配置文件，然后使用 `exec` 保持前台进程可由 `Ctrl+C` 停止

#### Scenario: Missing environment loader in manual mode
- **WHEN** 手动启动命令未加载声明的外置环境文件
- **THEN** `doctor.sh` MUST 在启动前报告配置加载缺口，不得宣称服务已按标准启动

### Requirement: Release switching is atomic and rollbackable

流程 MUST 在 `prepared` 和 `validated` 后停止服务，以同目录临时软链接原子替换 `lib`，启动并验证；任何失败 MUST 保留 failed release，并按记录的 `previous_release` 恢复。不得创建或依赖 `current`、`active-release` 或其他第二个活动版本选择器。

#### Scenario: Successful switch
- **WHEN** 目标版本校验和与健康检查均通过
- **THEN** `lib` MUST 原子指向目标 `releases/<release-id>/lib`，并记录旧的 `previous_release`

#### Scenario: Failed health check
- **WHEN** 新版本启动后健康检查失败
- **THEN** `lib` MUST 恢复到记录的 `previous_release` 的 `lib` 目标，新版本目录保留用于排查；若回滚健康检查也失败，流程 MUST 记录 incident，不得猜测或切换第三个版本

### Requirement: Retention cleanup protects rollback safety

流程 SHALL 提供 `retention preview` 和显式 `retention apply`；默认保留五个 verified release，保护 `lib` 当前目标、`previous_release`、active、failed、unverified 以及被 override chain 引用的 release，删除集合 MUST 逐项解析并位于 `releases/` 内。

#### Scenario: Preview before apply
- **WHEN** operator 执行 retention preview
- **THEN** 只输出或记录精确 deleted release IDs，不删除任何目录

#### Scenario: Unsafe deletion candidate
- **WHEN** 候选路径位于 `releases/` 之外、是未知目录或被保护 release 引用
- **THEN** apply MUST 拒绝该项并保留现场

#### Scenario: More than five verified releases
- **WHEN** 服务已有超过 5 个已验证版本且新发布成功
- **THEN** 仅清理超出保留策略且不受保护的 `releases/` 下最旧版本

#### Scenario: Failed release is retained
- **WHEN** 新版本发布或健康检查失败
- **THEN** 该版本不得被同一轮清理删除，并保留失败记录

### Requirement: Dependency probes gate restart

服务包 MUST 在 manifest 中声明重启前需要探测的依赖、探测命令或协议、超时、重试次数和 required/optional 策略。`doctor.sh` MUST 只读执行探针并脱敏输出；required 依赖失败时，主动重启 MUST 在停止当前服务前中止。

#### Scenario: Required dependency fails
- **WHEN** Elasticsearch 等 required 依赖的连接或只读健康探针失败
- **THEN** `<service_root>/bin/service.sh restart` MUST 不调用 systemd、Docker 或 Kubernetes 的重启动作，保持当前服务运行并输出修复证据

#### Scenario: Optional dependency fails
- **WHEN** optional 依赖探针失败但所有 required 依赖通过
- **THEN** `doctor.sh` MUST 标记告警，`<service_root>/bin/service.sh restart` MAY 继续重启，但健康报告必须包含该告警

#### Scenario: Post-restart recovery fails
- **WHEN** 重启后服务自身或 required 依赖健康检查失败
- **THEN** 流程 MUST 保留失败证据，并按已记录的旧版本/运行身份执行可验证的恢复或回滚，不得选择未知版本

### Requirement: Release metadata is stored with the rollback unit

每个 `releases/<release-id>/` MUST 包含版本 manifest 和文件校验清单，记录 release ID、应用版本、来源提交或 `manual`、构建时间、部署模式、artifact checksum 和 `previous_release`。记录不得包含密码、Token、私钥或完整敏感连接串。

#### Scenario: Inspect active release through lib
- **WHEN** `doctor.sh` 解析 `lib`
- **THEN** 它 MUST 解析到一个 `releases/<release-id>/lib`，读取同一 release 单元的 manifest 并校验路径、版本和 checksum 一致，不得依赖根级 `current`

#### Scenario: Missing release metadata
- **WHEN** `lib` 目标缺少 manifest、校验清单或内容校验失败
- **THEN** `doctor.sh` 和部署流程 MUST 失败，且不得启动、重启或切换该版本

### Requirement: Deployment produces an auditable release record

每次部署 MUST 产生可审计的 release record，记录 package SHA、service root、部署模式、目标 release、旧 `lib` 物理目标、当前状态、失败阶段、回滚结果和证据路径，且不得记录密码、Token、私钥或完整敏感连接串。Docker record 还 MUST 包含 `image_transport`、镜像 repository、可选 Registry、不可变 release tag、Registry digest 或 local image ID、identity kind 和 latest alias status；`registry` 在 `local-daemon` 或 `archive` 模式下 MUST 可为 null。

#### Scenario: Record a failed rollback
- **WHEN** 发布失败且回滚健康检查失败
- **THEN** record MUST 包含 `failed_phase`、旧 `lib` 目标、`rollback_target`、`rollback_result` 和失败证据路径

#### Scenario: Record path is reported
- **WHEN** 发布记录写入成功
- **THEN** report MUST 返回 record path，且 schema 校验通过

#### Scenario: Successful release record
- **WHEN** 发布完成且健康检查通过
- **THEN** 记录状态为 `verified`，并包含目标版本和旧版本信息

#### Scenario: Record latest alias failure
- **WHEN** Docker 服务健康但所选 alias 更新或校验失败
- **THEN** record MUST 标记 alias status `failed`，保留运行中的 identity-pinned 服务，并要求 operator 重试

### Requirement: Preflight validates port, storage and permission boundaries

所选部署模式的 doctor MUST 只读检查 service root、九个稳定入口、`lib` 边界、release 路径、端口、存储、owner/group 和运行用户读写执行能力；未知占用者或任一必需项失败 MUST 阻止部署。

#### Scenario: Port is occupied by an unrelated identity
- **WHEN** 声明端口已被无法证明属于当前 `lib` 目标的进程、容器或 workload 使用
- **THEN** doctor MUST 标记失败、报告非敏感身份摘要并阻止停止/写入/替换

#### Scenario: Upgrade sees the current service port
- **WHEN** 声明端口由 `lib` 目标对应的 release 或精确 Docker/Kubernetes identity 使用
- **THEN** doctor MAY 将该项标记为通过，但 MUST 保留身份证据并继续执行其他检查

#### Scenario: Storage or permission is insufficient
- **WHEN** 任一目标文件系统低于 manifest 预留的字节/inode，或运行用户无法满足声明的 owner/group/读写执行能力
- **THEN** doctor MUST 失败并保持原运行版本不变

### Requirement: Preflight covers mode-specific operational readiness

除端口、空间和权限外，doctor MUST 按模式检查平台/架构、运行时或 Docker/Kubernetes 工具、资源限制、配置、依赖、持久化、生命周期、进程身份、日志和回滚所需空间；不适用项 MUST 有清晰的 `not_applicable` 记录。任一模式前置材料缺失时 MUST 失败，不得安装替代运行时或静默切换模式。

#### Scenario: Required mode prerequisite is absent
- **WHEN** VM runtime、Docker daemon/Compose、Kubernetes context/Namespace/RBAC/PVC 或其他所选模式必需材料缺失
- **THEN** doctor MUST 失败并列出补齐清单，不得安装替代运行时或静默切换模式

#### Scenario: All required checks pass
- **WHEN** 所选模式的 package、目录、资源、依赖、配置和身份检查均通过
- **THEN** doctor MUST 生成绑定 package、mode、物理目录、canonical layout 和时间的可审计通过报告，部署才可继续

### Requirement: Deployment consumes a fresh redacted preflight report

部署流程 MUST 在任何停止、写入、容器/Pod 创建或 `current` 切换前验证 doctor 报告的 package SHA、部署模式、物理目录、canonical layout、检查状态和有效期；报告缺失、过期、跨包或包含敏感内容时 MUST 保持 dry-run。

#### Scenario: Report is stale or mismatched
- **WHEN** doctor 报告与当前 package、mode、物理目录、入口布局或有效期不匹配
- **THEN** deploy MUST 拒绝继续并要求重新运行 doctor

#### Scenario: Report contains sensitive values
- **WHEN** 诊断报告包含密码、Token、私钥、环境值或完整敏感连接串
- **THEN** 报告生成/校验 MUST 失败并在错误中仅保留脱敏字段名和证据路径

### Requirement: Mixed directory layers are a hard gate

任何同时混用交付包入口、service-root 运维入口、release 内部运行脚本或旧目录选择器的布局 MUST 在 package、doctor 或 deploy 阶段被拒绝。

#### Scenario: Service root contains mixed entrypoints
- **WHEN** service root 根目录、`service_root/bin/` 和 `releases/<release-id>/bin/` 同时出现职责重复、旧 `current` 选择器或未声明的入口
- **THEN** 校验 MUST 失败并保持 dry-run，不得继续到停止、写入或 `lib` 切换
