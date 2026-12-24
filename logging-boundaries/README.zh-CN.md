# logging-boundaries

[English](./README.md) | [简体中文](./README.zh-CN.md)

跨 Java、Go、Python、Node.js 的**生产日志边界与纪律**：专管“什么事件在什么级别打什么字段”，与 Metrics（数值）、Trace（调用链）、审计（合规）互补。

## 5 条铁律（违反任一条 = CRITICAL）

1. **DEBUG 不重启热开**：受访问控制的 Actuator `/loggers`（Java）或配置中心 + 监听（Go/Python），粒度到包或类。
2. **INFO 摘要或受控全量 / DEBUG 安全快照**：小型、安全、字段受控且低频的 DTO 经统一脱敏和限长后可在 INFO 完整记录；其余 INFO 只打业务摘要，DEBUG 打脱敏限长的诊断快照。任何级别都禁止原样输出未受控 body。
3. **业务日志必须关联 trace context**：先校验/透传上游 `traceId` 或在入口生成根 `traceId` 再打业务日志；有认证/租户上下文时带 `userId`/`tenantId`。启动、GC 等系统日志豁免。
4. **日志框架层统一脱敏**：手机号、身份证、银行卡、`password`、`token` 由 Logback Converter、zerolog Hook、structlog processor、pino redact 等统一处理，不靠开发者自觉。
5. **异步/线程池透传 MDC**：`@Async`、`ExecutorService`、`CompletableFuture` 用 TaskDecorator/TTL（Java）、`context.Context`（Go）、`contextvars`（Python）、`AsyncLocalStorage`（Node.js）透传并清理。

## 其他核心边界

- **异常响应与日志边界**：前端只拿稳定错误码、明确中文提示（按项目用户提示语言约定）和 `traceId`，绝不暴露异常类名、堆栈、SQL 或未脱敏上游响应；内部日志保留脱敏上下文和完整堆栈（throwable 放最后一个参数），在统一边界只打一次（预期内 WARN、未预期 ERROR）。
- **日志文件生命周期门禁**：`info` 收 INFO/WARN/ERROR，`error` 只收 ERROR；显式时区自然日切分；每日归档定时器用临时文件 + 原子重命名提交含 `info.log`、`error.log` 的 `yyyyMMdd.zip`；每日清理定时器只在归档成功后按 `retention-days >= 1` 删除早于 `today - (N - 1)` 的归档；多实例加分布式锁。
- **定时任务默认静默成功**、批量失败采样收敛、INFO 受控全量准入条件、`@Loggable` AOP 边界。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 5 条铁律、边界规则、速查口诀与审查输出格式。
- [`references/decision-matrix.md`](./references/decision-matrix.md) — 事件/级别/字段矩阵与优先级。
- [`references/principles.md`](./references/principles.md) — 6 大边界维度（分层、级别、触发、内容、频次、上下文）。
- [`references/anti-patterns.md`](./references/anti-patterns.md) — 20 个反模式正反例与检索线索。
- [`references/log-rotation-retention.md`](./references/log-rotation-retention.md) — 文件分流、归档与清理完整契约。
- `scenarios/`：[`http-api.md`](./scenarios/http-api.md)、[`scheduled-job.md`](./scenarios/scheduled-job.md)、[`mq-consumer.md`](./scenarios/mq-consumer.md)、[`aop-loggable.md`](./scenarios/aop-loggable.md)、[`async-mdc.md`](./scenarios/async-mdc.md)。
- [`tests/test-log-rotation-retention-contract.sh`](./tests/test-log-rotation-retention-contract.sh) — 生命周期规则文档契约测试。

## 安装与测试

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/logging-boundaries`）。运行契约测试：

```bash
bash <skill-root>/tests/test-log-rotation-retention-contract.sh
```

## 相关 Skill

- [`code-review-spec`](../code-review-spec/README.md) — 代码级审查规则，日志治理领域以本 Skill 为准。
- [`backend-reliability-guidelines`](../backend-reliability-guidelines/README.md) — 后端可靠性与业务审计（`actor/target/action/time/result`）。
