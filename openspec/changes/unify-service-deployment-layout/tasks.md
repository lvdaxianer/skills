# Tasks

## 1. 统一目录与生命周期规范

- [x] 1.1 更新 `service-deploy/SKILL.md`、`release-layout.md`、`lifecycle-modes.md` 和相关部署手册，统一 `/home/[xxx]/deploy/[service]/` 五目录、`lib -> rollback/releases/<release-id>/lib`、四个 `bin` 脚本、`<service_name>.service` 和 `conf/<service_name>.env` 规则；通过 `rg` 检查活动规范不再把 `current`/`active-release` 作为活动选择器
- [x] 1.2 更新 deployment package、Docker、Kubernetes、rollback/retention、release record 和 manifest schema 的路径/入口字段，保留原有持久化、镜像身份、健康和敏感信息门禁；通过 JSON 解析、`openspec validate unify-service-deployment-layout --strict` 验证结构

## 2. 契约脚本与测试

- [x] 2.1 扩展 `current-contract-test.sh` 或新增等价只读契约检查，验证根目录 `lib` 软链接边界、release manifest/checksum、四个必需脚本和 systemd Unit 精确命名；用临时 fixture 覆盖正常、越界、悬空和普通目录场景
- [x] 2.2 新增依赖探针与 systemd 重启门禁契约测试，验证 required 依赖失败时不执行 restart、通过后调用 `<service_name>.service`，并验证 Shell/systemd 外置 env 的受限语法与脱敏边界；运行新增焦点测试和现有 `service-deploy/tests/*.sh`

## 3. 集成验证与审计

- [ ] 3.1 执行 OpenSpec 严格校验、全部 service-deploy 测试、脚本 shellcheck/语法检查和敏感信息扫描；审计实现与 proposal/spec/design 一致，确认没有遗留 `current` 活动选择语义或自动重启绕过依赖探针

## Workflow follow-up

- 完成每个任务的 review、TDD、验证和 per-task audit 后逐项标记。
- 所有任务完成后执行最终审计并归档 OpenSpec change。
