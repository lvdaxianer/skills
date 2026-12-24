# backend-reliability-guidelines

[English](./README.md) | [简体中文](./README.zh-CN.md)

系统级**后端可靠性**实现与审查规范 —— 覆盖 API、Service、Controller、定时任务、队列、Webhook、数据库迁移、配置以及后端在重复请求、重试、局部失败、配置错误和生产排障压力下必须保持正确的行为。

## 覆盖范围

- **两种模式**：`Implementation mode`（实现时内建可靠性门禁）与 `Review mode`（按 `Must Fix` / `Should Fix` / `Nice to Have` 三档输出优先级排序的问题）。
- **核心可靠性维度**：幂等、事务与一致性、并发控制、数据库与迁移、输入校验与防 mass assignment、权限、稳定公共错误契约、业务审计（`actor / target / action / time / result`）与可观测性（日志部分交给 `logging-boundaries`）。
- **稳定错误与 trace 契约**：对外错误返回机器可读 `errorCode`、明确的中文用户提示 `message` 和 `traceId`，绝不暴露堆栈、SQL 或原始上游响应体。
- **运行时生命周期**：优雅停机、readiness/liveness 健康检查、过载保护、退避重试、缓存失效场景、时钟与时间处理、部署兼容、特性开关、备份与灾难恢复、多租户隔离、限流防滥用、密钥轮换与容量规划。
- **导入与批量入库**：有界解析与批量写入约束。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 规则、模式、冲突处理元规则与后端硬性要求。
- [`references/backend-checklist.md`](./references/backend-checklist.md) — 按维度拆分的完整检查清单。
- `agents/` — Agent 界面元数据。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/backend-reliability-guidelines`）。在后端实现或后端审查时加载；在本 Skill 的权威领域内，其规则优先于 `code-review-spec` 的纯代码风格条款。

## 相关 Skill

- [`code-review-spec`](../code-review-spec/README.md) — 代码级红线（可靠性领域让位于本 Skill）。
- [`logging-boundaries`](../logging-boundaries/README.md) — 日志级别、traceId、MDC 与脱敏权威 Skill。
- [`rest-api-documentation`](../rest-api-documentation/README.md) — 将这里定义的错误契约与幂等 Header 写入接口文档。
