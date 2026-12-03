# Nginx 前端发布规范实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为 Nginx 下的 `factory` 前端模块建立 `html/factory` 活动入口、`html/releases/factory/<release-id>` 不可变版本、静态验收和安全缓存契约。

**Architecture:** 前端包只包含构建后的静态资源和发布元数据。只读契约校验器解析 Nginx 根目录下的 `html/factory` 软链接，验证其指向 `html/releases/factory/<release-id>`，并检查 manifest、checksum、资源引用、`/factory/` 前缀和敏感内容。Nginx 配置保持在前端包外，发布通过原子切换入口、`nginx -t`、平滑 reload 和 HTTP 验收完成。

**Tech Stack:** Bash、Shell fixture contract tests、JSON manifest、Markdown/OpenSpec、Nginx 配置契约。

---

### Task 1: 前端目录与发布契约

**Files:**
- Create: `service-deploy/scripts/frontend-nginx-contract-test.sh`
- Create: `service-deploy/tests/test-frontend-nginx-contract.sh`
- Create: `service-deploy/references/frontend-release-manifest.schema.json`

- [ ] 写入前端契约测试 fixture，覆盖正常软链接、悬空软链接、越界软链接、`latest/current` 选择器、缺少 `index.html`、缺少 manifest/checksum、错误 `/factory/` 前缀和敏感文件。
- [ ] 运行 `bash service-deploy/tests/test-frontend-nginx-contract.sh`，确认在校验器不存在时按预期失败。
- [ ] 实现只读 `frontend-nginx-contract-test.sh`，只接受明确的 `--fixture` 或服务根参数，不执行 Nginx reload、不写入服务目录。
- [ ] 实现 manifest/checksum、release ID、目录边界和静态文件引用校验。
- [ ] 运行前端契约测试并确认全部正例通过、负例被拒绝；运行 `bash -n service-deploy/scripts/frontend-nginx-contract-test.sh service-deploy/tests/test-frontend-nginx-contract.sh`。

### Task 2: 前端 Nginx 文档契约

**Files:**
- Create: `service-deploy/references/frontend-nginx-standard.md`
- Modify: `service-deploy/SKILL.md`
- Modify: `service-deploy/references/deployment-checklist.md`
- Modify: `service-deploy/references/deployment-handbook.md`

- [ ] 编写目录、release、`/factory/`、根路径可选跳转、SPA fallback、资源 404、缓存、安全、reload、验收和回滚规范。
- [ ] 将前端规范接入 Skill 的 reference routing，并明确不负责后端 API、不规定 Nginx 根目录前缀、不覆盖 Nginx 主配置。
- [ ] 将前端发布前置检查和静态验收加入 checklist/handbook，保持现有服务部署规则不变。
- [ ] 用 `rg` 检查文档中的 `html/factory`、`html/releases/factory/<release-id>`、`/factory/`、`nginx -t` 和回滚要求均可定位。

### Task 3: 规范验证与集成审计

**Files:**
- Modify: `openspec/changes/standardize-nginx-frontend-deployment/tasks.md`

- [ ] 运行 `openspec validate standardize-nginx-frontend-deployment --strict`。
- [ ] 运行全部 `service-deploy/tests/*.sh`、Shell 语法检查、`service-deploy` JSON 解析、`git diff --check` 和敏感信息扫描。
- [ ] 对照 OpenSpec spec 逐条检查路径、版本、前缀、缓存、安全、发布、验收、回滚和记录要求，并将完成任务标记为 `[x]`。
- [ ] 完成 `code-review-spec` 审查和独立计划一致性审计后提交任务分支。

## Workflow follow-up

- 将完成的任务分支合并回 `master`，确认 ancestry 后清理 worktree 和本地任务分支。
- 将已实现的新增能力同步到主规范并归档 OpenSpec 变更。
- 在 `master` 上重新运行完整验证后推送远端。
