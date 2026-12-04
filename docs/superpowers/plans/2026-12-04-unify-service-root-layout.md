# 统一服务根目录与持久化布局实施计划

> **执行规则：** 每个任务先补/改测试并确认失败，再实现最小代码，随后运行该任务的验证命令。所有修改在独立 worktree `features/✅CHG-002-T1--统一服务目录持久化` 完成。

## 1. 固化 canonical service-root 与 `lib` selector

- [ ] 1.1 更新 `service-deploy/scripts/current-contract-test.sh` 的 fixture 和校验逻辑：要求 `<service_root>/bin/` 存在九个入口、`releases/<id>/bin/` 不存在运行入口、`lib` 是唯一 selector、禁止 `current`/`active-release`/`rollback` 选择器；先运行 `bash service-deploy/tests/test-layout-contract.sh`，确认旧 fixture 失败，再实现并确认输出包含新布局成功和旧布局拒绝场景。
- [ ] 1.2 更新 `service-deploy/tests/test-layout-contract.sh`，覆盖同目录九入口、`lib` 越界/悬空、release 内脚本、根级重复脚本和 legacy selector；验证 `bash service-deploy/tests/test-layout-contract.sh` 通过。
- [ ] 1.3 更新 `service-deploy/references/release-layout.md`、`service-deploy/references/release-naming-and-retention.md`、`service-deploy/references/rollback-state-machine.md`，删除 `current` 作为运行时 selector 的描述，写明 `lib` 原子切换和 `previous_release`；验证 `rg -n "current|releases/<release-id>/bin"` 只命中迁移/拒绝说明而非 canonical 正向说明。

## 2. 收敛部署包与安装后入口

- [ ] 2.1 先扩展 `service-deploy/tests/test-foolproof-delivery.sh` 和 `service-deploy/scripts/package-contract-test.sh` 的 fixture/断言，要求包根仅有 `install.sh`，九个安装后脚本位于 `app/bin/`；运行测试确认旧五入口包契约失败。
- [ ] 2.2 修改 `service-deploy/references/deployment-package-manifest.schema.json` 与 `service-deploy/references/deployment-package.md`：将 package entrypoint 收敛为 `install`，声明 `app/bin`、九个 service entrypoints 和新的 `lib`/layout 字段；验证 JSON 可解析且 package contract 通过。
- [ ] 2.3 修改 `service-deploy/scripts/package-contract-test.sh`，实现包根入口拒绝、`app/bin` 九入口、manifest checksum 和 service layout 校验；运行 `bash service-deploy/tests/test-foolproof-delivery.sh` 与 package contract fixture，确认错误信息不泄露敏感内容。
- [ ] 2.4 更新 `service-deploy/SKILL.md`、`service-deploy/references/deployment-handbook.md`、`deployment-checklist.md`、`deployment-preflight-matrix.md`：说明 `install.sh` 只执行一次，安装后只使用 `<service_root>/bin/`；验证文档包含可复制命令和 dry-run/停止边界。

## 3. 实现同目录生命周期 facade 与原子发布切换

- [ ] 3.1 先改 `service-deploy/tests/test-restart-gate.sh`，把活动目标和重启验证从 `current` 改为 `lib`，新增 service facade 调用同目录 helper 的断言；运行确认旧实现失败。
- [ ] 3.2 更新 `service-deploy/references/lifecycle-modes.md`、`service-deploy/scripts/current-contract-test.sh` 及相关 fixture，定义 `service.sh start|stop|restart|status|logs` 与 `start.sh`/`stop.sh`/`status.sh`/`healthcheck.sh` 的职责、精确身份和环境加载；运行 restart gate、layout contract。
- [ ] 3.3 修改发布/回滚相关脚本与契约（包含 `service-deploy/references/rollback-state-machine.md`、release record schema 和引用 `current` 的实现），以同目录临时链接 + rename 切换 `lib`，失败按 `previous_release` 恢复；验证失败健康检查不改变旧 `lib`。
- [ ] 3.4 更新 `service-deploy/references/release-record.schema.json`、`deployment-preflight-matrix.md` 和 `artifact-and-config-security.md`，让记录字段使用旧/新 `lib` 物理目标并校验九个入口；验证 schema JSON 与 preflight contract 通过。

## 4. 统一 VM/Docker/Kubernetes 持久化目录契约

- [ ] 4.1 先更新 `service-deploy/tests/test-persistence-hard-gate.sh` 及 persistence fixtures，要求三种模式都声明 `bin/lib/releases/conf/data/logs/run/release-records` 逻辑路径，运行确认旧清单失败。
- [ ] 4.2 修改 `service-deploy/scripts/persistence-contract-test.sh`、`service-deploy/references/docker-persistence-manifest.schema.json`、`kubernetes-persistence-manifest.schema.json` 和相关文档：VM 用绝对路径，Docker 用 host path/volume，K8s 用绑定 PVC/PV，拒绝 `hostPath`/静默回退/根遮蔽；验证 `bash service-deploy/tests/test-persistence-hard-gate.sh` 通过。
- [ ] 4.3 更新 `service-deploy/references/docker-compose.template.yaml`、`docker-deployment.md`、`kubernetes-persistence.md`、`stack-and-recoverability.md`，将物理挂载映射到共同逻辑目录并保持 image defaults；验证 YAML/JSON 解析和前端 nginx contract 不回退。

## 5. 更新保留清理、验收评估与规格同步

- [ ] 5.1 先更新 `service-deploy/tests/test-retention-layout.sh`，移除 `current` fixture，增加 `lib` 当前目标、previous、failed、unverified 保护和安全删除场景；运行确认旧 retention 实现失败。
- [ ] 5.2 修改 `service-deploy/scripts/retention.sh` 与 `service-deploy/references/release-naming-and-retention.md`，保护 `lib` 解析目标并拒绝 legacy selector；验证 `bash service-deploy/tests/test-retention-layout.sh` 通过且只删除 `releases/` 安全候选。
- [ ] 5.3 更新 `service-deploy/evals/evals.json` 以及所有仍描述旧入口的引用，加入包根/安装后边界、`lib` 原子切换、三模式逻辑持久化和 K8s fail-closed 评估；运行 `rg -n "current|release.*/bin|deploy-package/(doctor|deploy|service|rollback|uninstall)" service-deploy`，逐项确认只保留迁移/拒绝说明。
- [ ] 5.4 更新 `service-deploy/SKILL.md` 的 canonical 结构、脚本职责和输出脱敏规则，并同步 `openspec/changes/unify-service-root-layout` 的 design/spec/task 状态；验证 skill 文档、schema、脚本和 eval 使用同一目录命名。

## 6. 集成验证与交付

- [ ] 6.1 运行全部回归测试：`for t in service-deploy/tests/test-*.sh; do bash "$t"; done`，预期所有测试通过。
- [ ] 6.2 运行静态验证：`bash -n service-deploy/scripts/*.sh service-deploy/tests/*.sh`、逐个 `python3 -m json.tool` 校验 JSON、`openspec validate unify-service-root-layout --strict`；预期全部成功。
- [ ] 6.3 执行 per-task audit、代码审查和工作区卫生检查，确认无未授权文件、无敏感值、无错误的旧 canonical 描述；记录审查结论。
- [ ] 6.4 按项目提交规范提交变更，合并到 `master`，在主分支重跑完整测试，归档 OpenSpec change 并验证归档结果。

## Workflow follow-up

- 在实现、测试和代码审查通过后，再执行 commit、merge、`openspec archive unify-service-root-layout` 和最终主分支验证。
