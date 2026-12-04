# Tasks

## 1. 锁定 canonical 目录契约

- [x] 1.1 先新增并运行失败的目录布局契约测试，覆盖 `deploy-package/`、`<service_root>/bin/`、`releases/<release-id>/bin/`、`current` 和外置目录边界；验证旧 `lib/rollback`、service-root 根目录入口和 release 内运维入口均被拒绝
- [x] 1.2 更新 `service-deploy/references/release-layout.md`、`service-deploy/SKILL.md` 和相关路径变量说明；验证文档中的 canonical 目录树、入口职责和禁止项没有互相矛盾

## 2. 实现包与已安装服务的硬门禁

- [x] 2.1 在 `package-contract-test.sh` 中实现交付包根目录的 5 个固定入口、模式材料和路径层级校验；验证错位入口、缺失入口和不可执行入口失败且不产生安装写入
- [x] 2.2 在 layout/current contract 与 preflight 相关检查中实现 service-root `bin/`、release `bin/` 和 `current` 的物理路径校验；验证越界、普通目录、悬空链接和混合旧布局保持 dry-run
- [x] 2.3 更新 manifest/schema 与 release/record 文档，使 `releases/<release-id>`、`current`、service-root 入口和外置目录成为可验证字段；验证 schema 和包契约测试同时通过

## 3. 同步运维手册与评估材料

+ [x] 3.1 更新 `deployment-package.md`、`deployment-handbook.md`、`deployment-checklist.md` 和模式材料，明确构包阶段与安装后阶段的命令路径；验证手册中的每个日常操作都指向 `<service_root>/bin/`
+ [x] 3.2 更新 service-deploy 评估样例和相关引用，删除或改写 `lib/rollback`、根目录脚本和 release 内运维入口的旧示例；验证全仓库检索不再把旧结构描述为可部署结构

## 4. 完整验证与交付审计

+ [x] 4.1 运行 `openspec validate canonicalize-service-deployment-layout --strict` 并修复所有规范问题
+ [x] 4.2 运行全部 `service-deploy/tests/test-*.sh` 与新增布局测试，验证硬门禁、保留原有 Docker/Kubernetes/持久化/retention 回归结果
+ [x] 4.3 执行计划-实现一致性审计、代码规范审查和最终 requirement-by-requirement 检查，确认没有未完成任务或未验证的入口边界

## Workflow follow-up

- 通过所有任务门禁后，将任务分支合并回 `master`，验证 ancestry 和干净工作树。
- 按项目 OpenSpec 流程归档已完成的 change，并复核归档后的规范内容。
