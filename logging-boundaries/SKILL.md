---
name: logging-boundaries
description: "Use when writing or reviewing backend production logs for HTTP handlers, services, scheduled jobs, MQ consumers, RPC clients, AOP, or async tasks; when code uses log levels, MDC, traceId, Actuator loggers, Logback, Slf4j, Zap, Zerolog, structlog, pino, or winston; or when diagnosing log volume, hot DEBUG, sensitive-data leakage, redaction, and production debuggability."
---

# logging-boundaries

**Boundaries and discipline** for production logging. Applies across backend languages (Java/Go/Python/Node).

> **One-line positioning**: Metrics owns numbers, Trace owns call chains, audit owns compliance, and this skill owns **"what event logs which fields at what level"**.

---

## Triggers

Automatically use this skill in any of these situations:
- Adding or modifying a Controller / Service / `@Scheduled` job / MQ Consumer / RPC Client.
- Code contains `log.info` / `log.warn` / `log.error` / `log.debug` / `logger.` / `MDC.` / `traceId`.
- Logging libraries appear: `Slf4j`, `Logback`, `zap`, `zerolog`, `structlog`, `pino`, `winston`, etc.
- User mentions logs, logging, observability, production debugging, hot DEBUG, log explosion, traceId, or redaction (脱敏).
- Code review spots these anti-patterns (details in [`references/anti-patterns.md`](references/anti-patterns.md)):
  - `log.info(req)` / `log.info(resp)` dumping an entire body without safe serialization
  - Logging on every iteration inside a loop
  - `log.error("failed: " + e.getMessage())` with no stack trace
  - Plaintext sensitive fields (phone / password / token / idCard)
  - Business-context logs missing traceId

---

## 5 Iron Rules (Violating Any One = CRITICAL)

Whenever writing or reviewing logs, check every rule in this table:

| # | Iron Rule | Criteria |
|---|-----------|----------|
| 1 | **DEBUG must support hot-enabling without restart** | Project must enable access-controlled Actuator `/loggers` (Java) or an equivalent mechanism (Go/Python: config center + watcher), at package or class granularity |
| 2 | **INFO summary or controlled full payload / DEBUG safe snapshot** | Small, safe, field-controlled, low-frequency request DTOs may be logged in full at INFO after unified redaction and length capping. Other requests log business summary only at INFO; DEBUG logs redacted, length-capped diagnostic snapshots. Raw serialization of uncontrolled bodies is forbidden at every level |
| 3 | **Business logs must carry trace context** | HTTP requests, MQ consumers, scheduled jobs, RPC calls — the entry point must first validate and propagate upstream trace context or generate a valid root `traceId` before emitting business logs; include `userId` / `tenantId` when auth or tenant context exists. System-level logs (startup, GC, framework init) are exempt |
| 4 | **Global redaction of sensitive fields** | Phone numbers, government IDs, bank cards, `password`, `token` must be redacted uniformly at the logging framework layer (Logback Converter / zerolog Hook / structlog processor), never relying on developers remembering |
| 5 | **Async / thread pools must propagate MDC** | `@Async`, `ExecutorService`, `CompletableFuture` always require verified MDC propagation (Java: TTL or TaskDecorator; Go: context; Python: contextvars; Node.js: AsyncLocalStorage) |

**The 5 Iron Rules are not "best-practice suggestions" — they are hard red lines.** Mark any violation in review as `Must Fix (CRITICAL)`.

---

## Exception Response vs Raw Error Log Boundary

Backend exceptions must satisfy two boundaries at once — "understandable to the frontend" and "diagnosable internally": the frontend receives only a stable error code, a clear user-facing message (in Chinese per the project's user-facing message convention), and `traceId`; logs keep redacted raw exception context and full stack traces. Never return framework default text (such as `HttpServerErrorException` messages), exception class names, stack traces, database structure, or unredacted upstream responses to the frontend.

- Global exception handlers map error type enums to stable `errorCode`, HTTP status, and user-facing `message`, and return the same `traceId` read from MDC/ThreadLocal. Business layers must not build their own error strings or return `Exception#getMessage()` directly.
- Expected business/validation exceptions log at `WARN`, unexpected exceptions at `ERROR`. Pass the original throwable as the last log argument to preserve the stack — never log only `getMessage()`. Log the same exception only once at the unified handling boundary to avoid double logging across catch-and-rethrow.
- "Raw error details" belong only in internal logs, after redaction and length capping. Passwords, tokens, keys, full government/bank card numbers, raw user input values, and uncontrolled bodies are forbidden in plaintext at any log level.
- Business entry points must generate or validate and propagate `traceId` into MDC/ThreadLocal-compatible context, and clear it in `finally` when the request or task ends. The logging framework pattern must emit traceId automatically — never manually concatenate `traceId` into each message. Scheduled jobs, standalone batch jobs, and scripts with no upstream request are trace roots: generate this execution's `traceId` first, then decide whether to log; they do not need to fake an inbound header.
- `@Async`, thread pools, `CompletableFuture`, scheduled jobs, MQ, and RPC-derived tasks must propagate context explicitly and clear it after the worker finishes so thread reuse never leaks the previous request's traceId. Use Java TaskDecorator/TTL, Go `context.Context`, Python `contextvars`, and Node.js `AsyncLocalStorage`.

The `traceId` given to the frontend is only for support correlation — it never replaces a safe error code, and raw internal exceptions are never user-facing messages.

## Business Log and Trace Output Boundary

`traceId` is a correlation key across service logs — not a magic switch that materializes logs that were suppressed. HTTP, MQ, RPC, and derived async calls must propagate the same `traceId`; key business logs in each service carry that ID automatically via the logging framework, and the log platform can query emitted cross-service logs by `traceId`.

Scheduled jobs may specify a diagnostic `traceId` before execution, or generate this run's `traceId` at the job entry. Ordinary successful runs emit no fixed INFO logs by default; logs are emitted on failure, timeout, state change, threshold alert, or explicit diagnostic runs. If no logs were emitted during a run, you cannot recover process logs after the fact from `traceId` alone — provide results via job execution records and Metrics instead.

## Import Batch Log Boundary

Import parsing and batch persistence must aggregate logs per batch rather than emitting one log per row inside parsing or DB-write loops. Each import job and batch correlates via auto-injected `traceId` and a stable `batchId`.

- At batch start/queue time, log `batchId`, input range/source summary, and planned count. At batch end, log total, success count, failure count, duration, and a bounded sample of failures.
- Batch failures use `WARN` or `ERROR` (distinguished by expected vs unexpected and recoverable vs non-recoverable), preserving exception stack, retry count, and recovery status. Never print only a bare error string or silently swallow failed records.
- Failure samples must be capped in count, redacted, and free of full raw rows, passwords, tokens, keys, or unbounded bodies. Large volumes of per-row errors belong in structured failure records, dead-letter queues, or an import result file — never flood application logs.
- Prefer Metrics for throughput, backlog, success rate, failure rate, retry count, and duration. Keep only batch-correlation summaries in logs.

## Decision Matrix (Quick Reference)

**What level for what event** — open [`references/decision-matrix.md`](references/decision-matrix.md) for the full tables. Core cheat sheet:

```text
Business milestones → INFO summary or controlled full payload (always on)
Exception branches  → WARN + safe context (always on)
Unexpected errors   → ERROR + stack (always on)
Process details     → DEBUG safe diagnostic snapshots (off by default, hot-enabled)
Normal job success  → Silent by default; emit only on exception/diagnostic/state change
High-frequency numbers → No logs — use Metrics
```

**3-step level decision**:
1. Does this log **affect business judgment or alerting**?
   - Yes → INFO or above
   - No → DEBUG
2. Does it represent an **exception or noteworthy branch**?
   - Expected business exception (validation failure, insufficient stock, idempotent hit) → WARN
   - Unexpected exception (NPE, timeout, OOM) → ERROR
   - Normal business flow → INFO
3. **Will it explode in production?**
   - High frequency (>100 QPS) → drop to DEBUG or use Metrics
   - Low-frequency critical → keep INFO

## Log File Lifecycle Gate

Beyond level, trace context, and redaction rules, production logging MUST obey the file lifecycle gate:

- The `info` log accepts INFO, WARN, and ERROR; the `error` log accepts only ERROR, and ERROR must never be dropped from `info`.
- Logs roll over at calendar-day boundaries in an explicit configured timezone — never keep writing to yesterday's active file after midnight.
- The system MUST provide a daily archive timer that compresses the previous day's closed `info` and `error` streams into a strictly named `yyyyMMdd.zip` archive; the ZIP always contains `info.log` and `error.log`.
- The system MUST provide a daily cleanup timer that, only after archive success, deletes expired archives and confirmed-archived old raw logs per `logging.archive.retention-days`. Active files, unfinished archives, and unconfirmed archived files must never be deleted.
- `retention-days` MUST be an integer greater than or equal to 1. When its value is N, delete compliant archives older than `today - (N - 1)`.
- Archiving must write to a temporary file, verify, and commit via atomic rename, with idempotent behavior. On failure, keep raw logs and emit an ERROR with full stack trace.
- Multi-instance services must use a distributed lock, single-instance scheduling, or an equivalent mechanism to prevent concurrent archiving and cleanup.

Full config, archive ordering, deletion formula, path safety, and cross-language timer contracts live in [`references/log-rotation-retention.md`](references/log-rotation-retention.md).

---

## Scenario Guides

Load only the scenario documents relevant to the task (**do not load all scenarios at once**):

- [`scenarios/http-api.md`](scenarios/http-api.md) — Controller / Service / HTTP Client interceptor
- [`scenarios/scheduled-job.md`](scenarios/scheduled-job.md) — scheduled jobs / batch processing / loop aggregation
- [`scenarios/mq-consumer.md`](scenarios/mq-consumer.md) — Kafka / RocketMQ / RabbitMQ consumers
- [`scenarios/aop-loggable.md`](scenarios/aop-loggable.md) — `@Loggable` general-purpose aspect, zero business intrusion
- [`scenarios/async-mdc.md`](scenarios/async-mdc.md) — async / thread pool MDC propagation (cross-scenario shared)

---

## Review Output Format

In review mode, output in this format:

```text
## Logging Governance Review

### Must Fix (CRITICAL)
- [file:line] Violates Iron Rule #X: <specific issue>
  Fix: <suggested code snippet>

### Should Fix (HIGH/MEDIUM)
- [file:line] <scenario mismatch / wrong level / missing field>

### Nice to Have (LOW)
- <readability / format consistency / richer MDC context>

### Iron Rule Summary
- Rule 1 (Hot DEBUG):            PASS / FAIL
- Rule 2 (INFO/DEBUG layering):  PASS / FAIL
- Rule 3 (traceId coverage):     PASS / FAIL
- Rule 4 (Sensitive redaction):  PASS / FAIL
- Rule 5 (Async MDC propagation): PASS / FAIL
```

---

## Outside This Skill's Scope

Explicitly outside scope — when review finds issues in these areas, **point the user to the right tool** rather than pushing them into logs:

| Domain | What to Use | Common Misuse |
|------|---------|---------|
| High-frequency numeric stats (QPS, latency distribution) | Prometheus / Micrometer | `log.info("QPS={}", qps)` |
| Cross-service distributed tracing | OpenTelemetry / SkyWalking | `log.info("step1")` `log.info("step2")` stitched by hand |
| Compliance audit (who did what) | Dedicated audit log table / audit pipeline | Writing into app logs that get deleted by rotation policy |
| Frontend error reporting | Sentry / frontend observability | Using backend `log` to catch frontend errors |

---

## Multi-Language Backend Support

**The 5 Iron Rules are language-agnostic.** Code examples are split by language:
- Java/Spring: Slf4j + Logback + Actuator + `@Loggable` AOP
- Go: zerolog / zap + middleware + context
- Python: structlog + FastAPI middleware + contextvars
- Node.js: pino + async_hooks / AsyncLocalStorage

Load only the examples matching the project's actual stack — see the "Multi-Language Implementations" sections in each `scenarios/*.md`.
