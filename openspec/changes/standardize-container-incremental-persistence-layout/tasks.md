# Tasks

## 1. 根目录契约与测试

- [x] 1.1 先扩展 `test-layout-contract.sh`，要求 `lib/html/conf` 三个同 release 软链接并观察旧实现失败
- [x] 1.2 扩展 `current-contract-test.sh`，校验三链接、同 release、manifest、checksum 和越界/悬空/普通目录边界

## 2. Docker/Kubernetes 规范

- [x] 2.1 更新统一目录、Docker 增量覆盖和 Compose 模板，使用 release 直系 `lib/html/conf` 目录
- [x] 2.2 更新 Kubernetes 持久化文档和 schema，允许代码/配置增量 extension point，同时保留 PVC/PV 和 no-hostPath 门禁
- [x] 2.3 更新 SKILL、部署包、preflight、checklist、生命周期和回滚引用，消除整目录禁止挂载与旧 `overrides/` 唯一布局冲突

## 3. 集成验证

- [x] 3.1 运行全部测试、Shell 语法、JSON 解析、OpenSpec strict、敏感信息扫描和 `git diff --check`

## Workflow follow-up

- 完成后提交、合并 `master`、归档 OpenSpec、推送并清理任务 worktree。
