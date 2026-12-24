# Log Routing, Daily Archiving, and Retention Gate

> This file is the runtime file lifecycle contract of `logging-boundaries`. It specifies what **must** be achieved without binding to Logback, zap, structlog, pino, or any specific scheduling framework.

## 1. Mandatory File Routing

Production applications MUST configure at least two log output views:

| File View | Must Receive | Purpose |
|---------|---------|------|
| `info` | INFO, WARN, ERROR | Complete always-on business log view |
| `error` | ERROR | Error-focused search and alerting view |

The same ERROR event is written to both `info` and `error` — never exclude an event from `info` just because it was already written to `error`. WARN is expected business exceptions worth noting and must stay in `info`.

DEBUG must never bypass hot-enable, access-control, redaction, time-limit, and volume-limit rules. By default DEBUG does not enter `info`/`error` daily archives. If a project explicitly needs persisted DEBUG logs, declare a separate `debug` view with capacity and retention limits — never silently mix DEBUG into `info`.

All file views inherit the unified log governance boundaries: business logs establish valid trace context first, sensitive fields are redacted by the logging framework layer, raw exceptions keep stack traces, and uncontrolled bodies are never emitted.

## 2. Calendar-Day Rollover

Logs MUST roll over in an explicitly configured timezone — never rely on each machine's OS default timezone. Recommended active file naming:

```text
<log-directory>/info-yyyyMMdd.log
<log-directory>/error-yyyyMMdd.log
```

At day boundary, new events must go into the new date's file. The previous day's files must first be rolled/closed by the logging framework before entering the archive flow. Archive tasks must never copy active files still being written. If a day had no ERROR events, the archive ZIP must still contain an empty `error.log` entry to keep package structure stable.

## 3. Daily Archive Timer (Mandatory)

The system MUST provide a controlled daily archive timer — manual-only scripts or waiting until disk full are not acceptable. At the start of a new calendar day, the timer processes the previous day's closed `info-yyyyMMdd.log` and `error-yyyyMMdd.log` and compresses them into a strictly named:

```text
<archive-directory>/yyyyMMdd.zip
```

For example, November 24, 2026 archives to `20261124.zip`. The ZIP internal structure is fixed:

```text
info.log
error.log
```

Internal entry names must not contain absolute paths, `..` path traversal, or host directory information. Dates, entry names, and target directory boundaries must be validated before and after archiving.

The archive timer must execute in this exact order:

1. Resolve maintenance timezone and previous calendar date; confirm the target is not today's active file.
2. Acquire a service-level maintenance lock — multi-instance deployments use a distributed lock, leader election, or equivalent single-instance scheduling.
3. Trigger or confirm previous-day log rollover and wait until both log streams are closed and readable.
4. Write a temporary ZIP inside the archive directory — its temporary filename must not match the final `yyyyMMdd.zip` pattern.
5. Verify the ZIP is readable and contains both `info.log` and `error.log`, then commit to the final name via an **atomic rename** on the same filesystem.
6. Record archive outcome summary (date, package name, size, duration, entry validation result) — normal success does not need to spam fixed business INFO by default.
7. Release the maintenance lock and clean up this task's MDC/context.

When the final package already exists and passes validation, repeated runs must be idempotent: never overwrite a complete package, never append duplicate entries, and never delete its raw source files prematurely. When the package is missing, corrupted, or fails validation, raw logs must be preserved and the cleanup timer must not treat it as a successful archive.

Archive failure, rollover failure, lock acquisition failure, or validation failure counts as a maintenance job failure: emit ERROR with trace context and full stack trace, keeping raw files and temporary scene needed for retry. Never delete raw logs just to free disk space when archiving failed.

## 4. Daily Cleanup Timer (Mandatory)

The system MUST provide a daily cleanup timer, and cleanup must run **after** archive success is verified. Prefer scheduling cleanup in a separate window after archiving; even when sharing one scheduler entry point, the "archive success → cleanup" order boundary must be preserved. Cleanup cannot rely on manual runs.

Provide at least this configuration:

```yaml
logging:
  archive:
    directory: /var/lib/example/log-archive
    time-zone: Asia/Shanghai
    archive-cron: "0 5 0 * * *"
    cleanup-cron: "0 20 0 * * *"
    retention-days: 7
```

Configuration requirements:
- `retention-days` MUST be an integer greater than or equal to 1 — missing, zero, negative, or non-integer values must be rejected at startup or config refresh.
- `retention-days=N` keeps the most recent N calendar days and deletes archives dated earlier than `today - (N - 1)`; e.g. when today is `20261125` and N is 7, the oldest retained date is `20261119`.
- `archive-cron` and `cleanup-cron` MUST be controlled timer configs — config refreshes still pass through access control and audit.
- Log directory, archive directory, and lock resource names must be explicit application configuration — never assembled from unvalidated request parameters.

The cleanup timer may delete only targets satisfying all of these conditions:
1. Target is inside the configured archive directory — not the directory itself and not outside it.
2. Filename strictly matches `^\d{8}\.zip$`, parses as `yyyyMMdd`, and is not a future date.
3. ZIP has finished and passed entry validation — temporary ZIPs, corrupted ZIPs, and unknown extensions are never deleted.
4. If deleting rolled raw `info`/`error` files, first confirm the ZIP for the same date exists and passes verification.
5. Today's active files, unfinished archives, unconfirmed raw files, audit logs, and other non-target files are never deleted.

Cleanup results should expose Metrics or structured summaries including deleted count, deleted date range, freed bytes, skipped count, and failed count. Deletion failures must not block retries in the next run; failures and exceptions must emit ERROR + stack.

## 5. Cross-Language Timer Contracts

Specific frameworks may differ, but behavior must be identical:

| Language / Framework | Archive Timer | Cleanup Timer | Must Also Provide |
|----------|------------|------------|---------|
| Java/Spring | `@Scheduled`, Quartz, or platform scheduler | Separate `@Scheduled` or cleanup phase after archive | Distributed lock, MDC setup/cleanup, atomic ZIP commit |
| Go | `cron`, platform CronJob, or equivalent | Separate cron or cleanup phase after archive | `context.Context`, lock, error stack/structured fields |
| Python | APScheduler, Celery Beat, or platform scheduler | Separate job or cleanup phase after archive | `contextvars`, lock, exception stack, and path validation |
| Node.js | `node-cron`, queue scheduler, or platform CronJob | Separate job or cleanup phase after archive | `AsyncLocalStorage`, lock, atomic rename, boundary checks |

The maintenance job itself must establish trace context for this execution: generate a root traceId when there is no upstream request and clear worker context in `finally` or an equivalent cleanup hook. Normal maintenance success may be silent; failures, timeouts, state changes, skips, or threshold alerts emit controlled logs.

## 6. Review Gate

Verify every item when reviewing logging implementations:

- [ ] `info` receives INFO/WARN/ERROR and `error` receives only ERROR, with ERROR never missing from `info`.
- [ ] Logs roll over on calendar days in an explicit timezone without cross-day mixing.
- [ ] A daily archive timer exists producing strict `yyyyMMdd.zip` containing fixed `info.log` and `error.log`.
- [ ] A daily cleanup timer exists and runs only after archive success.
- [ ] `retention-days` is configurable and validated as `>= 1`, with tests or verification evidence for deletion formula and boundaries.
- [ ] Archiving uses temp file, validation, and atomic commit, and repeated runs are idempotent.
- [ ] Raw logs are preserved on archive failure, and cleanup never deletes active or unconfirmed files.
- [ ] Multi-instance deployments use locks or single-instance scheduling, and maintenance tasks propagate and clean trace context.
- [ ] Paths, ZIP entries, and date filenames pass safety validation — no path traversal or out-of-bounds deletion possible.
