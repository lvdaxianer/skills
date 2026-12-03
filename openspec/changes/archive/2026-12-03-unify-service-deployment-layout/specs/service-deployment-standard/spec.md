# Spec Delta

## MODIFIED Requirements

### Requirement: Deployment root and layout are configurable

部署流程 SHALL 接受绝对 `deploy_root` 和稳定的 `service_name`；`deploy_root` 是最终物理 `service_root`，不得再拼接 `service_name`。确认后的服务根目录 MUST 使用固定的 `lib/`、`conf/`、`data/`、`bin/` 和 `rollback/` 边界；根目录 `lib` MUST 是指向 `rollback/releases/<release-id>/lib` 的软链接，且不得创建或依赖 `current`、`active-release` 目录或文件。

#### Scenario: Use a custom deployment root
- **WHEN** 客户确认 `/home/deployer/deploy/order-api` 作为服务根目录
- **THEN** 物理机、Docker 和 Kubernetes 的部署材料 MUST 以该目录为唯一 service root，且不得追加 `service_name`；目录 MUST 提供 `lib`、`conf`、`data`、`bin` 和 `rollback`，活动版本通过 `lib -> rollback/releases/<release-id>/lib` 解析

#### Scenario: Use the default deployment root
- **WHEN** 用户只提供服务名和发布包而没有客户确认的绝对服务根目录
- **THEN** 流程 MAY 展示建议值，但 MUST 保持 dry-run，不得创建目录、停止服务或切换 `lib`

#### Scenario: Reject path escape
- **WHEN** 解析后的目标路径不在 service root 下，或 `lib` 软链接目标不在 `rollback/releases/<release-id>/lib` 下
- **THEN** 流程 MUST 在任何停止、容器创建或写入动作前失败

#### Scenario: Reject current-style selectors
- **WHEN** 包或现场声明 `current`、`active-release` 或按最新目录自动选择活动版本
- **THEN** 校验 MUST 失败，并要求使用根目录 `lib` 的物理目标作为唯一活动版本选择

### Requirement: Operator lifecycle actions use package entrypoints

面向实施人员的服务操作 MUST 通过服务根目录 `bin/` 下的稳定入口完成；`start.sh`、`stop.sh`、`restart.sh` 和 `doctor.sh` MUST 存在且可执行。入口 MUST 解析根目录 `lib` 的物理目标，使用精确的 release、容器或 Kubernetes workload identity，并执行相应健康检查。

#### Scenario: Restart the active release
- **WHEN** 实施人员执行 `bin/restart.sh`
- **THEN** 入口 MUST 解析根目录 `lib` 指向的 release，先执行声明的依赖探针，再重启精确目标，并重新执行 readiness、liveness 和业务 smoke check

#### Scenario: Missing lifecycle entrypoint
- **WHEN** `bin/start.sh`、`bin/stop.sh`、`bin/restart.sh` 或 `bin/doctor.sh` 任一不存在、不可执行或不在确认的 service root 下
- **THEN** 包校验 MUST 失败，且不得停止服务、切换 `lib` 或创建容器/Pod

#### Scenario: Ambiguous lifecycle target
- **WHEN** 根目录 `lib` 是悬空链接、目标越界、目标不在 `rollback/releases`，或无法从 manifest 解析唯一目标
- **THEN** 入口 MUST 停止并报告需要人工 reconcile 的证据，不得按最新目录猜测或使用宽泛匹配

### Requirement: Each release uses an immutable, sortable name

每次发布 SHALL 使用 `<service-name>-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>`；四个字段 MUST 通过格式校验，服务级序列 MUST 单调递增且永不复用。release 目录 MUST 位于 `rollback/releases/` 下。

#### Scenario: Allocate a release number concurrently
- **WHEN** 两个发布同时申请序列
- **THEN** 服务锁 MUST 使它们获得不同的三位序列，失败发布也消耗已分配序列

#### Scenario: Missing source metadata
- **WHEN** 无 Git SHA 且无有效包版本
- **THEN** version 字段 MUST 为 `manual`

#### Scenario: Release with a Git commit
- **WHEN** 发布包关联提交 `c0de7043...` 且序号为 1
- **THEN** 版本目录 MUST 类似 `rollback/releases/kbsearch-20261028100814-c0de704-001`

#### Scenario: Release without a Git commit
- **WHEN** 发布包没有提交记录但版本号为 `v1.2.3`
- **THEN** 版本字段 MUST 使用 `v1.2.3`

#### Scenario: Manual release without metadata
- **WHEN** 发布包没有提交记录和版本号
- **THEN** 版本字段 MUST 使用 `manual`

### Requirement: Runtime configuration remains outside releases

运行配置和持久化数据 MUST 留在 release 之外；全局环境文件 MUST 位于 `conf/<service_name>.env`，敏感环境变量 MAY 位于 `conf/<service_name>.secret.env`，并不得由发布包覆盖。部署包或镜像内的默认配置可以作为 fallback，但不得覆盖外置配置；Docker overlay MUST 通过显式 manifest 进入运行时，且不得遮蔽默认 `/app/lib`。

#### Scenario: Preserve existing runtime configuration
- **WHEN** 新版本发布且已有 `<service-root>/conf/` 或 `<service-root>/data/`
- **THEN** 新版本 MUST 复用这些外置输入，release 内或镜像内的默认配置只作为未覆盖项，升级不得清空或覆盖 `conf`、`data`

#### Scenario: Unsafe shell configuration
- **WHEN** env 文件包含命令替换、函数、重定向、管道或执行语句
- **THEN** Shell loader MUST 拒绝加载并在 `lib` 切换前失败

#### Scenario: Missing required key
- **WHEN** 必填 key 缺失或值为空
- **THEN** 部署 MUST 失败且不得切换 `lib`

#### Scenario: Missing required configuration or mount
- **WHEN** 必需配置、required-persistent mount 或 override manifest 不存在、不可读或校验失败
- **THEN** 发布 MUST 在 `lib` 切换或容器替换前失败，原活动版本保持不变

#### Scenario: Missing required configuration
- **WHEN** 必需配置或配置文件不可读
- **THEN** 发布 MUST 在切换 `lib` 前失败，原活动版本保持不变

#### Scenario: Default library with incremental JAR
- **WHEN** `overrides/lib/custom.jar` 校验通过
- **THEN** runtime MUST 在保留默认 `/app/lib` 的前提下优先加载该 JAR，不能把整个 override 目录挂载到 `/app/lib`

### Requirement: Lifecycle commands are service-provided

`bin/start.sh`、`bin/stop.sh`、`bin/restart.sh` 和 `bin/doctor.sh` MUST 是所有部署模式的统一生命周期适配边界。对于 `runtime_target=docker-container`，生命周期命令 MUST 使用通过 Dockerfile 标准和 egress-restricted startup gate 的镜像；这不改变 `systemd`、`manual-foreground` 和 `manual-background` 模式，但 systemd Unit 名称必须严格为 `<service_name>.service`。

#### Scenario: Start a Docker service without systemd
- **WHEN** runtime target 为 `docker-container` 且没有 systemd unit
- **THEN** `bin` 入口仍可使用 Compose 或 Docker CLI 的手动前台/后台模式，且必须执行相同的容器身份和健康门禁

#### Scenario: Test both current and release entry points
- **WHEN** 服务包进入任一 host-process、Docker 或 Kubernetes 模式
- **THEN** 包 MUST 从 `<service-root>/bin/` 调用四个标准脚本，并不得要求 `/service-root/current/bin` 或 release 内另一个生命周期入口

#### Scenario: Start with service scripts
- **WHEN** 服务提供根目录 `bin/stop.sh`、`bin/start.sh` 和 `bin/doctor.sh`
- **THEN** 部署流程 MUST 使用这些脚本完成停止、启动、重启前依赖检查和状态/健康检查

#### Scenario: Start without systemd
- **WHEN** 用户选择手动模式且没有 systemd unit
- **THEN** 部署仍可完成，且 systemd 不得成为硬性前置条件

#### Scenario: Use manual foreground mode
- **WHEN** 用户选择 `manual-foreground`
- **THEN** `bin/start.sh` MUST 输出或执行前台启动命令，并由用户通过 `Ctrl+C` 停止，流程不得要求 PID 文件或 systemd

#### Scenario: Use manual background mode
- **WHEN** 用户选择 `manual-background`
- **THEN** `bin/start.sh` MUST 使用声明的后台启动命令，`bin/stop.sh` MUST 使用精确、可审计的停止命令或进程身份校验，禁止使用宽泛的 `killall java`

#### Scenario: Use systemd mode
- **WHEN** 用户选择 `systemd`
- **THEN** 流程 MUST 使用 `/etc/systemd/system/<service_name>.service`，并由该 Unit 调用确认 service root 下的 `bin/start.sh` 和 `bin/stop.sh`；Unit 名称、FragmentPath 和目标服务名 MUST 完全匹配

#### Scenario: Systemd restart uses the service unit
- **WHEN** systemd 管理的服务执行 `bin/restart.sh`
- **THEN** 脚本 MUST 先执行重启前依赖探针，再调用 `systemctl restart <service_name>.service`，不得直接启动或杀掉底层进程

#### Scenario: Manual background identity is insufficient
- **WHEN** 只有 PID 文件而没有用户、完整 cmdline、release `lib` 路径、启动时间和端口归属校验
- **THEN** stop 或 rollback MUST 停止并报告，不得继续切换

#### Scenario: Use systemd for a Docker service
- **WHEN** runtime target 为 `docker-container` 且 lifecycle mode 为 `systemd`
- **THEN** `<service_name>.service` 只管理声明的 Docker/Compose adapter，adapter 必须使用根目录 `lib` 解析出的 release manifest、精确 project/container identity 和外置配置

#### Scenario: Preserve host lifecycle modes
- **WHEN** runtime target 为 `host-process`
- **THEN** 既有 systemd、manual-foreground、manual-background 行为和根目录 `bin` 的物理路径 contract test MUST 保持不变

#### Scenario: Runtime startup is self-contained
- **WHEN** the image starts with registry, package, code and model repositories blocked and only declared business dependencies reachable
- **THEN** startup, readiness, liveness and smoke checks may proceed

#### Scenario: Runtime download is detected
- **WHEN** startup logs、command lines、filesystem changes or network evidence show an undeclared download or installation
- **THEN** deployment MUST fail，preserve the failed release and leave the previous `lib` target unchanged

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

流程 MUST 在 `prepared` 和 `validated` 后停止服务、以同目录临时软链接原子替换根目录 `lib`、启动并验证；任何失败 MUST 保留 failed release，并按记录的旧 `lib` 物理目标回滚。不得创建或依赖 `current` 或 `active-release`。

#### Scenario: Rollback health fails
- **WHEN** 新版本失败且旧 `lib` 目标的 status 或 health 也失败
- **THEN** 流程 MUST 停止、记录 incident 和 rollback health failure，不得猜测或切换第三个版本

#### Scenario: Successful switch
- **WHEN** 目标版本校验和健康检查均通过
- **THEN** 根目录 `lib` MUST 指向目标 `rollback/releases/<release-id>/lib`，并记录旧 `lib` 目标作为回滚目标

#### Scenario: Failed health check
- **WHEN** 新版本启动后健康检查失败
- **THEN** 根目录 `lib` MUST 恢复到旧物理目标，服务恢复到旧版本状态，新版本目录保留用于排查

### Requirement: Retention cleanup protects rollback safety

流程 SHALL 提供 `retention preview` 和显式 `retention apply`；默认保留五个 verified release，保护根目录 `lib` 的物理目标、记录的旧回滚目标、active、failed、unverified，并且删除集合 MUST 在解析后逐项确认位于 `rollback/releases` 目录。

#### Scenario: Preview before apply
- **WHEN** operator 执行 retention preview
- **THEN** 只输出或记录精确 deleted release IDs，不删除任何目录

#### Scenario: Unsafe deletion candidate
- **WHEN** 候选路径为 `rollback/releases` 之外、损坏目录、未知目录或根目录 `lib` 的目标
- **THEN** apply MUST 拒绝该项并保留现场

#### Scenario: More than five verified releases
- **WHEN** 服务已有超过 5 个已验证版本且新发布成功
- **THEN** 仅清理超出保留策略且不受保护的最旧版本

#### Scenario: Failed release is retained
- **WHEN** 新版本发布或健康检查失败
- **THEN** 该版本不得被同一轮清理删除，并保留失败记录

## ADDED Requirements

### Requirement: Dependency probes gate restart

服务包 MUST 在 manifest 中声明重启前需要探测的依赖、探测命令或协议、超时、重试次数和 required/optional 策略。`doctor.sh` MUST 只读执行探针并脱敏输出；required 依赖失败时，主动重启 MUST 在停止当前服务前中止。

#### Scenario: Required Elasticsearch probe fails
- **WHEN** Elasticsearch 是 required 依赖且重启前连接或只读健康探针失败
- **THEN** `bin/restart.sh` MUST 不调用 systemd、Docker 或 Kubernetes 的重启动作，保持当前服务运行并输出修复证据

#### Scenario: Optional dependency probe fails
- **WHEN** optional 依赖探针失败但所有 required 依赖通过
- **THEN** `doctor.sh` MUST 标记告警，`bin/restart.sh` MAY 继续重启，但健康报告必须包含该告警

#### Scenario: Post-restart dependency recovery fails
- **WHEN** 重启后服务自身或 required 依赖健康检查失败
- **THEN** 流程 MUST 保留失败证据，并按已记录的旧版本/运行身份执行可验证的恢复或回滚，不得选择未知版本

### Requirement: Release metadata is stored with the rollback unit

每个 `rollback/releases/<release-id>/` MUST 包含版本 manifest 和文件校验清单，记录 release ID、应用版本、来源提交或 `manual`、构建时间、部署模式、artifact checksum、前一版本引用和 `lib` 目标。记录不得包含密码、Token、私钥或完整敏感连接串。

#### Scenario: Inspect active release through lib
- **WHEN** `doctor.sh` 解析根目录 `lib`
- **THEN** 它 MUST 解析到一个 `rollback/releases/<release-id>/lib`，读取同一 release 单元的 manifest 并校验路径、版本和 checksum 一致

#### Scenario: Missing release metadata
- **WHEN** `lib` 目标缺少 manifest、校验清单或内容校验失败
- **THEN** `doctor.sh` 和部署流程 MUST 失败，且不得启动、重启或切换该版本
