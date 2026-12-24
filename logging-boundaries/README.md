# logging-boundaries

[English](./README.md) | [简体中文](./README.zh-CN.md)

**Boundaries and discipline for production logging** across Java, Go, Python, and Node.js. Covers *"what event logs which fields at what level"* — complementing Metrics (numbers), Trace (call chains), and audit (compliance).

## 5 Iron Rules (Violation = CRITICAL)

1. **Hot-enable DEBUG without restart**: Access-controlled Actuator `/loggers` (Java) or config-center + watcher (Go/Python), at package/class granularity.
2. **INFO summary or controlled full payload / DEBUG safe snapshot**: Small, safe, field-controlled, low-frequency DTOs may log in full at INFO after unified redaction and length caps; others use INFO summary + DEBUG safe snapshot. Never serialize uncontrolled bodies raw at any level.
3. **Business logs must carry trace context**: Validate/propagate upstream `traceId` or generate a root `traceId` at entry before business logs; include `userId`/`tenantId` when present. System-level startup/GC logs are exempt.
4. **Framework-level global redaction**: Phone, ID card, bank card, `password`, `token` masked by Logback Converter / zerolog Hook / structlog processor / pino redact — never left to manual developer discipline.
5. **Async / thread pools propagate MDC**: `@Async`, `ExecutorService`, `CompletableFuture` use TaskDecorator/TTL (Java), `context.Context` (Go), `contextvars` (Python), `AsyncLocalStorage` (Node.js).

## Also Governed

- **Exception boundary**: Frontend gets stable error code, clear message (Chinese per project convention), and `traceId` — never class names, stacks, SQL, or raw upstream bodies. Logs keep redacted context + full stack (throwable as last argument), logged once at the unified boundary (expected → WARN, unexpected → ERROR).
- **Log lifecycle gate**: `info` receives INFO/WARN/ERROR and `error` receives only ERROR; calendar-day rollover in explicit timezone; daily archive timer commits verified `yyyyMMdd.zip` (with `info.log` + `error.log`) via temp file + atomic rename; daily cleanup timer runs only after archive success with `retention-days >= 1` (deletes dates earlier than `today - (N - 1)`); distributed lock for multi-instance.
- **Default-silent scheduled jobs**, batch failure sampling, safe INFO admission rules, and AOP `@Loggable` boundaries.

## Files

- [`SKILL.md`](./SKILL.md) — 5 Iron Rules, boundaries, quick matrix, review format.
- [`references/decision-matrix.md`](./references/decision-matrix.md) — event/level/field tables and precedence order.
- [`references/principles.md`](./references/principles.md) — the 6 dimensions (layer, level, trigger, content, frequency, context).
- [`references/anti-patterns.md`](./references/anti-patterns.md) — 20 anti-patterns with wrong/right code and grep clues.
- [`references/log-rotation-retention.md`](./references/log-rotation-retention.md) — full file routing, archive, and cleanup contract.
- `scenarios/`: [`http-api.md`](./scenarios/http-api.md), [`scheduled-job.md`](./scenarios/scheduled-job.md), [`mq-consumer.md`](./scenarios/mq-consumer.md), [`aop-loggable.md`](./scenarios/aop-loggable.md), [`async-mdc.md`](./scenarios/async-mdc.md).
- [`tests/test-log-rotation-retention-contract.sh`](./tests/test-log-rotation-retention-contract.sh) — static contract test for lifecycle rules.

## Installation and Testing

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/logging-boundaries`). Run the doc contract test with:

```bash
bash <skill-root>/tests/test-log-rotation-retention-contract.sh
```

## Related Skills

- [`code-review-spec`](../code-review-spec/README.md) — code-level review rules that defer to `logging-boundaries` for logging governance.
- [`backend-reliability-guidelines`](../backend-reliability-guidelines/README.md) — backend reliability and business audit (`actor/target/action/time/result`).
