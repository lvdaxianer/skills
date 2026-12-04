# Spec Delta

## MODIFIED Requirements

### Requirement: Package exposes stable operator entrypoints

统一部署包 MUST 使用一个 `deploy-package/` 根目录；根目录只提供一次性 `install.sh`，以及清单、校验和、文档、模式材料和 `app/` 应用材料。安装完成后，面向实施人员的全部日常操作 MUST 使用 `<service_root>/bin/` 下的九个稳定入口：`doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh`、`uninstall.sh`、`start.sh`、`stop.sh`、`status.sh` 和 `healthcheck.sh`。交付包根目录不得复制这九个日常入口，也不得成为安装后的操作目录。

#### Scenario: Build a deployment package
- **WHEN** 构建交付包
- **THEN** `deploy-package/` 根目录 MUST 包含唯一固定入口 `install.sh`、`package-manifest.json`、`checksums.sha256`、`docs/`、模式材料和 `app/`，并且 `install.sh` 可执行且被 manifest 记录

#### Scenario: Install from a deployment package
- **WHEN** 实施人员从 `deploy-package/install.sh` 执行首次部署或升级
- **THEN** 安装器 MUST 校验包和现场事实、创建或更新客户确认的 service root，并在安装后验证 `<service_root>/bin/` 的九个稳定入口和 `lib -> releases/<release-id>/lib`

#### Scenario: Operate an installed service
- **WHEN** 服务已安装完成
- **THEN** 手册和诊断输出 MUST 指向 `<service_root>/bin/` 的对应入口，且不得要求现场人员继续进入交付包目录或 `releases/<release-id>/bin/`

#### Scenario: Reject a package with misplaced entrypoints
- **WHEN** `install.sh` 缺失、不可执行、未被 manifest 记录，或交付包根目录出现 `doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh`、`uninstall.sh` 这些重复日常入口
- **THEN** 包契约校验 MUST 失败，deploy MUST 保持 dry-run

#### Scenario: Restart a deployed service
- **WHEN** 实施人员执行已安装服务的服务运维入口并选择重启
- **THEN** `<service_root>/bin/service.sh` MUST 调用当前部署方式的精确生命周期操作，执行状态和健康检查，并显示成功或失败原因

#### Scenario: Operator uses a copied command
- **WHEN** 实施人员从部署手册复制一个入口命令
- **THEN** 命令 MUST 明确它属于一次性 `deploy-package/install.sh` 阶段或已安装 service-root 阶段，并使用当前包声明的版本、部署目录和运行身份，不依赖研发机器的绝对路径
