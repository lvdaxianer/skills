# Log Decision Matrix

> Quick reference: **what event → what level → which fields**. Check this table before writing logs and sweep it first during reviews.

---

## 1. Overview: Positioning of the 4 Main Levels

| Level | Role | Always On in Prod? | Full Body Allowed? | Typical Content |
|------|------|-------------|---------------|---------|
| **DEBUG** | Diagnostic "camera" for troubleshooting | ❌ Off by default, **must support hot enable** | ✅ Safe diagnostic snapshots only (redacted + truncated) | HTTP flow details, SQL params, intermediate steps |
| **INFO** | Business milestones / key system events | ✅ Always on | ⚠️ Controlled full payload only for small safe DTOs | Request milestones, transactions, state transitions |
| **WARN** | Noteworthy, non-blocking | ✅ Always on + safe context | ⚠️ Necessary redacted, length-capped snapshots only | Validation failures, low stock, slow requests, external call failures, retries |
| **ERROR** | Unexpected exception / needs alerting | ✅ Always on + stack | ⚠️ Necessary redacted, length-capped snapshots only | NPE, timeouts, OOM, DLQ, whole-job failures |

**Key understanding**:
- INFO chooses either business summary or controlled full payload as its always-on view; DEBUG supplements with redacted, length-capped diagnostic detail and must never bypass sensitive-field rules.
- WARN is "exceptional but expected"; ERROR is "exceptional and unexpected". Validation failure is WARN (expected business outcome); NPE is ERROR (code bug).

---

## 2. General Event Decision Table

| Event Type | Must Log? | Level | Always On in Prod? | Required Fields | Typical Example |
|---------|------|------|----------|---------|---------|
| **Core business entry** | ✅ | INFO | ✅ | traceId, userId, key business fields | `createOrder start, skuId=X, qty=2` |
| **Core business exit (success)** | ✅ | INFO | ✅ | Business ID, result | `createOrder done, orderId=O001, amount=199` |
| **State transition** | ✅ | INFO | ✅ | Business ID, old→new, trigger source | `order state, id=O001, PAID→SHIPPED, by=system` |
| **Parameter validation failure** | ✅ | WARN | ✅ | Field name + error code (**no raw value**) | `validation failed, field=phone, code=INVALID` |
| **Expected business exception** | ✅ | WARN | ✅ | Decision fields (need/remain) | `stock not enough, need=5, remain=1` |
| **Idempotency hit (duplicate request)** | ✅ | INFO | ✅ | idempotentKey, returnCached | `idempotent hit, key=xxx, returnCached=true` |
| **Slow external call (over threshold)** | ✅ | WARN | ✅ | URL, cost, redacted summary | `HTTP slow, GET /product cost=1203ms` |
| **External call failure (4xx/5xx)** | ✅ | WARN | ✅ | URL, status, redacted summary | `HTTP fail, status=500, body=***` |
| **Fallback / circuit breaker triggered** | ✅ | WARN | ✅ | Service name, cause, fallback | `fallback triggered, service=stock, cause=timeout` |
| **Unexpected exception** | ✅ | ERROR | ✅ | Full stack + context | `unexpected error, orderId=O001 \n <stack>` |
| **Full HTTP request lifecycle details** | ❌ | DEBUG | ❌ Hot-enabled | URL, safe headers, diagnostic snapshot | `HTTP GET /x status=200 cost=45ms ...` |
| **SQL / parameter details** | ❌ | DEBUG | ❌ Hot-enabled | SQL, params | Handled via P6Spy / MyBatis logging |
| **DAO CRUD operations** | ❌ | — | — | — | **No business logs in DAO layer** — use slow-SQL monitoring |
| **Simple DTO conversion** | ❌ | — | — | — | Do not log |
| **Method entry/exit boilerplate** | ❌ | — | — | — | Use unified [`@Loggable` aspect](../scenarios/aop-loggable.md) |
| **Every iteration inside a loop** | ❌❌ | — | — | — | **Strictly forbidden** — aggregate into summary logs |
| **Numeric stats (QPS/RT/success rate)** | ❌❌ | — | — | — | Use Metrics, not logs |

## 2.1 Log File Lifecycle Decision Table

| Maintenance Event | Required | Timer | Success Behavior | Failure Behavior |
|---------|---------|--------|---------|---------|
| Calendar-day rollover | ✅ | Logging framework rollover | New events go to the new date's file | Keep raw files and emit ERROR + stack |
| Previous-day archive | ✅ | Daily archive timer | Produces `yyyyMMdd.zip` containing `info.log` and `error.log` | Do not delete raw logs; retry on next run |
| Expired log cleanup | ✅ | Daily cleanup timer | After archive success, delete per `retention-days` | Protect unconfirmed archive files and emit ERROR |
| Duplicate archive run | ✅ | Task idempotency | Verified complete archive is not overwritten or appended | Corrupted package must never count as success |

File routing, archive order, path validation, locks, and retention formula are governed by [`log-rotation-retention.md`](log-rotation-retention.md). `info` receives INFO/WARN/ERROR; `error` receives only ERROR and never replaces the complete `info` view.

---

## 3. Scheduled Job Event Table

> Scheduled jobs default to "silent on normal success, emit on exceptions and diagnostic conditions". The job entry must still establish a trace context for this run — generating traceId itself does not mean logging is mandatory. Only logs actually emitted can be queried by traceId later; suppressed process logs can never be recovered after the fact.

| Event | Must Log? | Level | Always On? | Required Fields |
|------|------|------|------|---------|
| Job start (diagnostic run) | Conditional | INFO | ❌ Diagnostic switch | jobName, jobRunId, traceId, params summary |
| Job end (normal success) | ❌ | — | — | Outcome goes to Metrics / execution records |
| Job end (diagnostic or state change) | Conditional | INFO | ❌ Diagnostic/state change | jobName, jobRunId, traceId, cost, processed, success, fail |
| Job partial failure (summary) | ✅ | WARN | ✅ | jobName, jobRunId, traceId, fail, bounded failure samples |
| Job failure (overall) | ✅ | ERROR | ✅ | jobName, jobRunId, traceId, cost, stack |
| Single item success | ❌ | DEBUG | ❌ Hot-enabled | itemId |
| Single item failure | ⚠️ Aggregated | WARN | ✅ | Counter aggregation, bounded failure samples at the end |
| Progress heartbeat (diagnostic / long task) | Conditional | INFO | ❌ Diagnostic or anomalous | traceId, progress once every N seconds or M% |

See [`scenarios/scheduled-job.md`](../scenarios/scheduled-job.md) for details.

---

## 4. Cross-Service traceId Query Boundary

HTTP/RPC/MQ calls derived from the same request, message, or task MUST propagate the same `traceId`, and participating services' key business logs MUST carry that ID automatically. When the log platform queries by `traceId`, it aggregates cross-service logs that were actually emitted. If a service emitted no normal-success logs under its default-silent policy, queries will not conjure process logs for that service. Full call topology and latency still belong to trace systems like OpenTelemetry or SkyWalking — logs carry event summaries and exception context.

---

## 5. MQ Consumer Event Table

| Event | Must Log? | Level | Always On? | Required Fields |
|------|------|------|------|---------|
| Message received (low-frequency critical) | ✅ | INFO | ✅ | msgId, topic, key |
| Message received (high-frequency) | ❌ | DEBUG | ❌ Hot-enabled | msgId |
| Handled successfully (high-frequency) | ❌ | DEBUG | ❌ Hot-enabled | msgId, cost |
| Handling failed (retryable) | ✅ | WARN | ✅ | msgId, retryCount, cause |
| Message enters DLQ | ✅ | ERROR | ✅ | msgId, fully redacted payload snapshot |
| Idempotency hit (duplicate message) | ✅ | INFO | ✅ | msgId, idempotentKey |
| Consumer rebalance | ✅ | INFO | ✅ | groupId, partitions |

**Key rule**: MQ success log level **depends on frequency** — critical low-frequency (payment callback) → INFO; high-frequency (tracking events, heartbeats) → DEBUG.

See [`scenarios/mq-consumer.md`](../scenarios/mq-consumer.md) for details.

---

## 6. 3-Step Level Decision

When unsure of the level, ask 3 questions in order (apply scheduled-job default-silent rules first for jobs):

```text
Q1: Does this log affect business judgment or alerting?
    ├─ Yes → at least INFO
    └─ No → drop to DEBUG

Q2: Does it represent an exception or noteworthy branch?
    ├─ Expected business exception (validation fail / low stock / idempotent hit / slow call) → WARN
    ├─ Unexpected exception (NPE / timeout / OOM / framework error) → ERROR
    └─ Normal business flow → INFO

Q3: Will it explode in production?
    ├─ High frequency (>100 QPS) → drop to DEBUG or switch to Metrics
    ├─ Inside a loop → never per-item; aggregate into summary
    └─ Low-frequency critical → keep INFO
```

---

## 7. Field Checklist: Required vs Forbidden

### Required (All Logs in Business Context)

| Field | Source | Propagation |
|------|------|------|
| `traceId` | Generated or propagated by Gateway / Filter; generated/reused at job trace roots | Auto via MDC / context |
| `userId` / `tenantId` | Written after authentication | Auto via MDC |
| Business entity ID (orderId / skuId, etc.) | Explicitly passed by business code | Explicit argument |

### Admission Criteria for Controlled Full Payload at INFO

A request DTO may be logged in full at INFO only when all of these hold:
- Field set is small and controlled — no files, binaries, unbounded collections, or free-form text blobs.
- Serialized length has a clear upper cap; without a project cap, use summary mode.
- Serialized via unified safe serialization: global redaction before truncation — never raw `toString()` on arbitrary objects.
- Endpoint frequency and log cost are controllable; high-frequency endpoints still use summary or DEBUG safe snapshots.
- Credential fields are omitted or masked entirely; personal data is redacted per global rules.

When any criterion cannot be confirmed, log only a business summary at INFO. Do not emit both an equivalent INFO summary and an INFO full payload for the same request.

### Forbidden (No Plaintext at Any Level)

| Field Category | Examples | Handling |
|--------|------|------|
| Auth credentials | password, token, apiKey, sessionId | Omit completely or mask all as `***` |
| Personal data | Phone (except first 3 / last 4), government ID, bank card | Forced via masking Converter |
| Raw user input | Raw `value` on validation failure | Field name + error code only |
| Large objects | Large request/response body | INFO summary only; DEBUG still redacted + truncated |

---

## 8. Precedence Order

When multiple rules conflict, resolve in this order:

```text
1. Iron Rules (the 5 in SKILL.md) have highest priority
2. Redaction rules > content detail
3. Frequency control > information completeness (high QPS scenarios)
4. Scenario guides (scenarios/*.md) > general matrix
5. Project CLAUDE.md > this skill
```
