# Tasks

## 1. 前端发布契约与测试基线

- [x] 1.1 编写 `service-deploy/tests/test-frontend-nginx-contract.sh` 的失败测试，覆盖 `html/factory -> releases/factory/<release-id>`、版本元数据、越界/悬空链接、非法 selector、`/factory/` 前缀和危险文件；运行测试确认它因校验脚本缺失而失败
- [x] 1.2 实现 `service-deploy/scripts/frontend-nginx-contract-test.sh` 的只读校验，使用临时 fixture 验证合法 release、活动入口、manifest/checksum、静态资源引用和敏感内容拒绝；运行前端契约测试确认通过
- [x] 1.3 为前端发布 manifest 增加机器可验证 schema 或等价字段校验，验证 module、release_id、public_base_path、artifact checksum 和发布状态；运行 JSON 解析与正反例测试确认通过

## 2. Nginx 前端规范文档

- [x] 2.1 编写 `service-deploy/references/frontend-nginx-standard.md`，覆盖 `html/factory`、`html/releases/factory/<release-id>`、`/factory/` 路由、可选根路径跳转、SPA fallback、缓存、安全和 `.map` 策略；运行文档锚点检查确认每条规范可定位
- [x] 2.2 更新 `service-deploy/SKILL.md`、`references/deployment-checklist.md`、`references/deployment-handbook.md` 和相关 Docker/Nginx 引用，明确前端只管理静态资源、不管理后端 API，并保持既有后端服务目录契约不变

## 3. OpenSpec 与集成验证

- [x] 3.1 运行 `openspec validate standardize-nginx-frontend-deployment --strict`、全部 `service-deploy/tests/*.sh`、`bash -n`、JSON 解析和 `git diff --check`，修复所有失败项并完成 OpenSpec 任务审计

## Workflow follow-up

- 完成所有任务后执行代码审查、敏感信息检查和最终验证。
- 将任务分支合并回 `master`，确认 ancestry 后清理 worktree 和本地任务分支。
- 同步主规范并归档 OpenSpec 变更，然后推送 `master`。
