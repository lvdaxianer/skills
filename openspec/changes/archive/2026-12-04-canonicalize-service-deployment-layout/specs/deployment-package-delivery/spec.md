# Spec Delta

## MODIFIED Requirements

### Requirement: Package exposes stable operator entrypoints

交付包根目录 MUST 提供可复制执行的 `doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh` 和 `uninstall.sh`，覆盖构包交付前检查、首次部署/升级、诊断、日常服务操作、回滚和卸载；这些脚本不得被误认为安装后 service root 的运行目录。安装完成后，日常操作 MUST 使用 `<service_root>/bin/` 的同名稳定入口。

#### Scenario: Build a deployment package
- **WHEN** 构建交付包
- **THEN** `deploy-package/` 根目录 MUST 包含 5 个固定入口、`package-manifest.json`、`checksums.sha256`、`docs/`、模式材料和应用材料，且每个入口可执行并被 manifest 记录

#### Scenario: Install from a deployment package
- **WHEN** 实施人员从 `deploy-package/` 执行首次部署或升级
- **THEN** 包入口 MUST 校验包和现场事实、创建或更新客户确认的 service root，并在安装后验证 `<service_root>/bin/` 的 5 个入口

#### Scenario: Operate an installed service
- **WHEN** 服务已安装完成
- **THEN** 手册和诊断输出 MUST 指向 `<service_root>/bin/doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh` 和 `uninstall.sh`，不得要求现场人员继续进入交付包目录执行日常操作

#### Scenario: Reject a package with misplaced entrypoints
- **WHEN** 5 个交付入口缺失、不可执行、被放在 `app/`/`modes/`/`releases/` 中，或安装后 service root 缺少对应 `bin/` 入口
- **THEN** 包契约校验或 doctor MUST 失败，deploy MUST 保持 dry-run

#### Scenario: Restart a deployed service
- **WHEN** 实施人员执行已安装服务的服务运维入口并选择重启
- **THEN** `<service_root>/bin/service.sh` MUST 调用当前部署方式的精确生命周期操作，执行状态和健康检查，并显示成功或失败原因

#### Scenario: Operator uses a copied command
- **WHEN** 实施人员从部署手册复制一个入口命令
- **THEN** 命令 MUST 明确它属于交付包阶段或已安装 service-root 阶段，并使用当前包声明的版本、部署目录和运行身份，不依赖研发机器的绝对路径
