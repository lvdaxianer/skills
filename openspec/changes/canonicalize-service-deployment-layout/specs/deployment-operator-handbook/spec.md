# Spec Delta

## MODIFIED Requirements

### Requirement: Handbook starts with a zero-experience quick path

部署手册 MUST 在开头说明适用包版本、支持范围、权限、部署方式选择和预计耗时，并明确区分交付包阶段入口与安装后 service-root 阶段入口。首次部署/升级从交付包执行；安装完成后的诊断、服务操作、日志、回滚和卸载统一从 `<service_root>/bin/` 执行。

#### Scenario: First-time operator follows quick path
- **WHEN** 实施人员尚未安装服务，只阅读手册的快速开始章节
- **THEN** 手册 MUST 指向 `deploy-package/doctor.sh` 和 `deploy-package/deploy.sh`，并说明它们会创建或更新客户确认的 service root；安装完成后 MUST 切换到 `<service_root>/bin/`

#### Scenario: Operator needs a restart
- **WHEN** 实施人员需要重启已安装服务
- **THEN** 手册 MUST 只推荐 `<service_root>/bin/service.sh`，并给出预期输出、完成标志和失败后的诊断信息；不得要求其进入 `releases/<release-id>/bin/` 或返回交付包目录
