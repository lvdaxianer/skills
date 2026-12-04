# Spec Delta

## MODIFIED Requirements

### Requirement: Handbook starts with a zero-experience quick path

部署手册 MUST 在开头说明适用包版本、支持范围、权限、部署方式选择和预计耗时，并明确一次性 `deploy-package/install.sh` 阶段与安装后 service-root 阶段。首次部署/升级从 `install.sh` 执行；安装完成后的诊断、部署、服务操作、日志、回滚和卸载统一从 `<service_root>/bin/` 执行，且不得要求进入 release 内部目录。

#### Scenario: First-time operator follows quick path
- **WHEN** 实施人员尚未安装服务，只阅读手册的快速开始章节
- **THEN** 手册 MUST 指向 `deploy-package/install.sh`，并说明它会创建或更新客户确认的 service root；安装完成后 MUST 切换到 `<service_root>/bin/`

#### Scenario: Operator needs a restart
- **WHEN** 实施人员需要重启已安装服务
- **THEN** 手册 MUST 只推荐 `<service_root>/bin/service.sh restart`，并给出预期输出、完成标志和失败后的诊断信息；不得要求其进入 `releases/<release-id>/bin/` 或返回交付包目录

### Requirement: Handbook explains each deployment mode separately

手册 MUST 分别说明本机直接运行、Docker 和已有 Kubernetes 集群的前置条件、检测项、安装材料、成功判断、日常运维和失败处理；三种模式 MUST 说明相同的逻辑 service-root 目录契约及各自物理持久化方式；Kubernetes 章节 MUST 明确不负责创建集群。

#### Scenario: Docker deployment handbook
- **WHEN** 现场选择 Docker
- **THEN** 手册 MUST 说明 Docker 状态、离线镜像导入或仓库使用、逻辑服务目录到宿主机路径/volume 的挂载、端口、容器恢复、日志、升级和回滚

#### Scenario: Kubernetes is unavailable
- **WHEN** 现场没有可用 Kubernetes 集群
- **THEN** 手册 MUST 指示停止并列出需要平台管理员提供的集群、命名空间、权限、镜像和 PVC/PV 存储材料

### Requirement: Handbook records customer-confirmed directories

手册 MUST 提供客户服务根目录确认表，至少包含 `<service_root>/bin`、`lib`、`releases`、`conf`、`data`、`logs`、`run` 和 `release-records` 的逻辑用途、对应物理目录或持久化载体、运行账号、端口、磁盘空间和数据是否独立存储；安装前的预览必须与确认表一致。

#### Scenario: Directory preview differs from confirmation
- **WHEN** 安装器显示的物理目录或持久化载体与客户确认表不一致
- **THEN** 实施人员 MUST 停止并重新确认，不得继续安装或自行修改路径

### Requirement: Handbook exposes layered preflight gates

零经验手册 MUST 明确包静态校验、`install.sh` 一次性引导、`<service_root>/bin/doctor.sh` 只读现场检查和 `<service_root>/bin/deploy.sh` 强制门禁的顺序，并列出端口、空间/inode、权限、运行环境、资源、依赖、配置、进程身份、持久化、日志和回滚空间检查。

#### Scenario: Doctor reports a required failure
- **WHEN** 任一必需 preflight 项为“不通过”或“待客户确认”
- **THEN** 手册 MUST 要求停止，不执行 `<service_root>/bin/deploy.sh`，保留脱敏诊断证据并交接给指定联系人

#### Scenario: Doctor passes
- **WHEN** 所选模式的 package、目录确认、端口、空间、权限和其他必需检查均通过
- **THEN** 手册 MUST 说明安装预览、最终确认和成功报告中应出现的版本、目录、端口和诊断记录
