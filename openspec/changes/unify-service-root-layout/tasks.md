# Tasks

## 1. 固化 service-root 与 `lib` selector

- [x] 1.1 更新 `service-deploy/scripts/current-contract-test.sh` 的 fixture 和校验逻辑，要求 `<service_root>/bin/` 九个入口、`lib` 唯一 selector、禁止 `current`/`active-release`/`rollback`；先运行 `bash service-deploy/tests/test-layout-contract.sh` 确认旧实现失败，再确认新场景通过。
- [x] 1.2 更新 `service-deploy/tests/test-layout-contract.sh`，覆盖九入口、`lib` 越界/悬空、release 内脚本、根级重复脚本和 legacy selector；验证该测试通过。
- [x] 1.3 更新 `service-deploy/references/release-layout.md`、`release-naming-and-retention.md`、`rollback-state-machine.md`，说明 `lib` 原子切换和 `previous_release`；用 `rg` 检查 canonical 正向说明不再把 `current` 当 selector。

## 2. 收敛部署包与安装后入口

- [x] 2.1 扩展 `test-foolproof-delivery.sh`、`package-contract-test.sh` 的 fixture/断言，要求包根仅有 `install.sh`，九个安装后脚本位于 `app/bin/`；验证旧五入口包契约失败。
- [x] 2.2 修改 `deployment-package-manifest.schema.json` 与 `deployment-package.md`，将根入口收敛为 `install`，声明 `app/bin`、九个 service entrypoints 和 `lib` layout；验证 JSON 可解析。
- [x] 2.3 修改 `package-contract-test.sh` 实现包根入口拒绝、`app/bin` 九入口、checksum 和 layout 校验；运行 package/foolproof tests 通过。
- [x] 2.4 更新 `SKILL.md`、`deployment-handbook.md`、`deployment-checklist.md`、`deployment-preflight-matrix.md`，明确 `install.sh` 一次性使用和 service-root 日常入口；验证文档命令可复制且保留 dry-run 边界。

## 3. 实现生命周期 facade 与原子发布切换

- [x] 3.1 先改 `test-restart-gate.sh`，活动目标从 `current` 改为 `lib`，增加 service facade 同目录 helper 断言；运行确认旧实现失败。
- [x] 3.2 更新 `lifecycle-modes.md`、contract fixtures 和相关脚本，定义 `service.sh` 与四个 helper 的职责、精确身份和环境加载；运行 restart/layout tests 通过。
- [x] 3.3 修改发布/回滚引用和 release record contract，以同目录临时链接 + rename 切换 `lib`，失败按 `previous_release` 恢复；验证失败健康检查不改变旧 `lib`。
- [x] 3.4 更新 `release-record.schema.json`、`deployment-preflight-matrix.md` 和安全边界文档，记录旧/新 `lib` 物理目标并校验九入口；验证 JSON/preflight contract 通过。

## 4. 统一三种模式的持久化契约

- [x] 4.1 更新 `test-persistence-hard-gate.sh` fixtures，要求 VM/Docker/K8s 共同声明 `bin/lib/releases/conf/data/logs/run/release-records` 逻辑路径；运行确认旧清单失败。
- [x] 4.2 修改 `persistence-contract-test.sh`、Docker/Kubernetes persistence schemas 和文档：VM 用绝对路径，Docker 用 host path/volume，K8s 用绑定 PVC/PV，拒绝 `hostPath`/静默回退/根遮蔽；验证 hard-gate 通过。
- [x] 4.3 更新 Compose template、Docker/K8s deployment docs 和 recoverability 文档，将物理挂载映射到共同逻辑目录并保留 image defaults；验证 YAML/JSON 和 frontend contract 通过。

## 5. 更新 retention、评估与规格同步

- [x] 5.1 更新 `test-retention-layout.sh`，移除 `current` fixture，增加 `lib` 当前目标、previous、failed、unverified 保护和安全删除场景；运行确认旧实现失败。
- [x] 5.2 修改 `retention.sh` 与 retention 文档，保护 `lib` 解析目标并拒绝 legacy selector；验证 retention test 通过且只删除 `releases/` 安全候选。
- [x] 5.3 更新 `evals.json` 及所有旧入口引用，加入包根/安装后边界、`lib` 原子切换、三模式逻辑持久化和 K8s fail-closed 评估；用 `rg` 逐项检查剩余旧描述仅出现在迁移/拒绝说明。
- [x] 5.4 更新 `SKILL.md` canonical 结构、脚本职责和脱敏规则，并同步 OpenSpec；验证 skill、schema、脚本和 eval 使用同一目录命名。

## 6. 集成验证与交付

- [x] 6.1 运行 `for t in service-deploy/tests/test-*.sh; do bash "$t"; done`，预期全部通过。
- [x] 6.2 运行 `bash -n service-deploy/scripts/*.sh service-deploy/tests/*.sh`、JSON 解析和 `openspec validate unify-service-root-layout --strict`，预期全部成功。
- [x] 6.3 执行 per-task audit、代码审查和工作区卫生检查，确认无未授权文件、敏感值或错误旧 canonical 描述。
- [x] 6.4 按项目提交规范提交、合并到 `master`，主分支重跑测试，归档 OpenSpec change 并验证归档结果。

## Workflow follow-up

- 实现、测试和代码审查通过后，执行 commit、merge、OpenSpec archive 和最终主分支验证。
