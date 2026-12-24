# Anti-Patterns Checklist (Fast Review Sweep)

> During code review, **sweep against this table row by row**. Any hit is marked `Must Fix` or `Should Fix` directly.

---

## Anti-Patterns Quick Table

| # | Anti-Pattern | Severity | Grep Clues |
|---|--------|--------|------------|
| 1 | INFO logs uncontrolled full req/resp body | 🔴 Must Fix | `log.info.*req\|log.info.*resp\|log.info.*body` — then check safe serialization, redaction, length cap, and frequency |
| 2 | Plaintext sensitive fields (phone/password/token/idCard) | 🔴 Must Fix | `phone=\|password=\|token=\|idCard=` |
| 3 | Logging on every iteration inside a loop | 🔴 Must Fix | `for.*{[\s\S]*log\.\|forEach.*log\.` |
| 4 | `log.error` without stack trace | 🔴 Must Fix | `log.error.*getMessage` |
| 5 | Logging inside try-catch and then rethrowing (double write) | 🟡 Should Fix | `catch.*log\.error[\s\S]*throw` |
| 6 | Silent failure (catch only logs info or is empty) | 🔴 Must Fix | `catch.*log.info\|catch\s*{\s*}` |
| 7 | String concatenation to build log messages | 🟡 Should Fix | `log\.\w+\(.*\+.*\)` |
| 8 | Logging method entry/exit by hand (should use AOP) | 🟢 Nice to Have | `log.info.*enter\|log.info.*entered` |
| 9 | Using logs instead of Metrics (logging QPS/RT) | 🟡 Should Fix | `log.*QPS\|log.*RT\|log.*latency` |
| 10 | Using logs instead of Trace (step1/step2) | 🟢 Nice to Have | `log.info.*step\d` |
| 11 | Manually concatenating traceId into the message | 🟢 Nice to Have | `MDC.get.*traceId.*log\.\|log.*traceId=" \+` |
| 12 | Missing traceId in business context (async/thread pool loss) | 🔴 Must Fix | Check MDC propagation near `@Async\|Executor\|CompletableFuture\|threadPool` |
| 13 | Scheduled job unconditionally logs start/end on every success | 🟡 Should Fix | Check unconditional `log.info.*start\|log.info.*done` near `@Scheduled\|cron\|scheduler` |
| 14 | Emitting business logs before trace context exists | 🔴 Must Fix | Check traceId generation/propagation and MDC/context binding before first `log.*` at entry |
| 15 | Promising to recover never-emitted logs later via traceId | 🟡 Should Fix | Check for "replay suppressed logs later" claims near `traceId` query docs |
| 16 | Missing daily archive timer | 🔴 Must Fix | Check `yyyyMMdd\.zip\|archive-cron\|archive` config/timers |
| 17 | Missing daily cleanup timer or manual-only cleanup | 🔴 Must Fix | Check `retention-days\|cleanup-cron\|cleanup` timer config |
| 18 | Deleting raw logs before archive succeeds | 🔴 Must Fix | Check `zip.*delete\|archive.*delete` for success verification and ordering |
| 19 | Cleanup deletes active/unarchived files by mistake | 🔴 Must Fix | Check `rm.*\.log\|delete.*log` for date, path, and archive confirmation checks |
| 20 | Multi-instance concurrent archive/cleanup without a lock | 🟡 Should Fix | Check maintenance lock near `@Scheduled\|cron\|leader\|lock` |

---

## Detailed Wrong vs Right Examples

### 1. INFO Logs Uncontrolled Full Body (Log Explosion + Secret Leak)

```java
// ❌ Wrong: serializes arbitrary object directly — future fields also leak
log.info("createOrder, req={}, resp={}", req, resp);

// ✅ Right A: small, safe, field-controlled, low-frequency DTO — controlled full payload
log.info("[OrderCreate] createOrder, request={}", safeLog(req));

// ✅ Right B: cannot prove safe/bounded — summary + DEBUG safe snapshot
log.info("[OrderCreate] createOrder start, skuId={}, qty={}", req.getSkuId(), req.getQty());
if (log.isDebugEnabled()) {
    log.debug("[OrderCreate] createOrder requestSnapshot={}", safeLog(req));
}
```

`safeLog` must be a project-wide safe serializer that masks before truncating. When full-payload admission conditions are unclear, treat as anti-pattern #1 — never rely on `toString()` just because current fields look few.

### 2. Plaintext Sensitive Fields

```java
// ❌ Wrong
log.info("user login, phone={}, pwd={}", phone, pwd);

// ✅ Right: password never logged; phone masked by Logback SensitiveMaskConverter
log.info("[UserLogin] user login, phone={}", phone);   // Output: phone=138****5678
```

### 3. Logging Inside Loops (N× Production Log Blowup)

```java
// ❌ Wrong
for (Item item : items) {
    log.info("processing item {}", item.getId());
}

// ✅ Right: aggregated summary + failure sampling
int success = 0, fail = 0;
List<String> failIds = new ArrayList<>(10);
for (Item item : items) {
    try {
        process(item);
        success++;
    } catch (ItemProcessingException e) {
        fail++;
        if (failIds.size() < 10) failIds.add(item.getId());
    }
}
log.info("[BatchProcess] batch done, total={}, success={}, fail={}, failSample={}",
         items.size(), success, fail, failIds);
```

### 4. `log.error` Without Stack Trace

```java
// ❌ Wrong: message only — stack lost, root cause unfindable
catch (Exception e) {
    log.error("failed: " + e.getMessage());
}

// ✅ Right: throwable passed as last argument — logging framework prints full stack
catch (Exception e) {
    log.error("[OrderCreate] createOrder failed, orderId={}", orderId, e);
}
```

### 5. try-catch Double Writing (Same Exception Logged Twice)

```java
// ❌ Wrong: logged here and logged again by upstream global exception handler
catch (Exception e) {
    log.error("something wrong", e);
    throw e;
}

// ✅ Right: either handle/swallow here, or pass straight up for unified handling
catch (Exception e) {
    throw new BizException(ErrorCode.STOCK_FAIL, e);   // Upstream logs once
}
```

**Judgment rule**: If you log and rethrow, either stop logging here (wrap into a business exception) or handle it here — do not log and rethrow to trigger a second log upstream.

### 6. Silent Failure (The Most Dangerous Anti-Pattern)

```java
// ❌ Wrong A: empty catch block
try {
    doSomething();
} catch (Exception e) {}   // Can never be diagnosed when it breaks

// ❌ Wrong B: logs info only — filtered out or looks benign
catch (Exception e) {
    log.info("ignored");
}

// ✅ Right: explicit record + proper level (expected WARN, unexpected ERROR)
catch (BusinessValidationException e) {
    log.warn("[Validation] validation skipped, cause={}", e.getMessage());   // Expected
} catch (Exception e) {
    log.error("[SystemError] unexpected error in xxx", e);                    // Unexpected
}
```

### 7. String Concatenation (Performance Trap + Hard to Read)

```java
// ❌ Wrong: concatenation runs even when DEBUG is disabled
log.debug("data=" + heavyToString() + ", userId=" + userId);

// ✅ Right: placeholder lazy rendering — zero string cost when DEBUG is off
log.debug("[Debug] data={}, userId={}", heavyToString(), userId);

// ✅ Better when argument construction itself is expensive
if (log.isDebugEnabled()) {
    log.debug("[Debug] data={}, userId={}", heavyToString(), userId);
}
```

### 8. Hand-Written "Enter / Exit Method" Logs (Use AOP)

```java
// ❌ Wrong: repeated in every method — noisy business code
public Order create(Req req) {
    log.info("enter create");
    // ...
    log.info("exit create");
    return order;
}

// ✅ Right: unified via AOP, zero intrusion in business code
@Loggable(slowThresholdMs = 500)
public Order create(Req req) {
    // Business code
    return order;
}
```

See [`scenarios/aop-loggable.md`](../scenarios/aop-loggable.md) for details.

### 9. Using Logs Instead of Metrics

```java
// ❌ Wrong: computing high-frequency numbers via log grep — expensive and inaccurate
log.info("QPS={}, RT={}ms", qps, rt);

// ✅ Right: Micrometer / Prometheus
Metrics.counter("orders.created").increment();
Metrics.timer("orders.rt").record(cost, TimeUnit.MILLISECONDS);
```

**Judgment rule**: If a field's purpose is an **alerting threshold** or **trend analysis**, it is a metric, not a log.

### 10. Using Logs Instead of Trace

```java
// ❌ Wrong: manually stitching spans via logs
log.info("step1: request received");
log.info("step2: validation passed");
log.info("step3: calling product service");

// ✅ Right: single business milestone + OpenTelemetry span
log.info("[OrderCreate] createOrder start, skuId={}", skuId);
Span span = tracer.spanBuilder("call-product-service").startSpan();
// ...
span.end();
```

### 11. Manually Concatenating traceId into Messages

```java
// ❌ Wrong
String traceId = MDC.get("traceId");
log.info("traceId={}, order created", traceId);

// ✅ Right: included automatically by the Logback pattern
log.info("[OrderCreate] order created");
// pattern: %d [%X{traceId}] [%X{userId}] %-5level %logger - %msg%n
```

### 12. Losing traceId in Async / Thread Pools (Easiest Pitfall to Miss)

```java
// ❌ Wrong: MDC is empty inside @Async
@Async
public void sendNotify(Long orderId) {
    log.info("send notify, orderId={}", orderId);   // No traceId!
}

// ✅ Right: propagate MDC via Executor TaskDecorator
@Bean
public TaskExecutor taskExecutor() {
    ThreadPoolTaskExecutor exec = new ThreadPoolTaskExecutor();
    exec.setTaskDecorator(runnable -> {
        Map<String, String> ctx = MDC.getCopyOfContextMap();
        return () -> {
            if (ctx != null) MDC.setContextMap(ctx);
            try { runnable.run(); }
            finally { MDC.clear(); }
        };
    });
    return exec;
}
```

See [`scenarios/async-mdc.md`](../scenarios/async-mdc.md) for details.

---

### 13. Scheduled Job Unconditionally Logs Start/End on Every Success (Log Spam)

```java
// ❌ Wrong: two always-on INFO lines per success — high-frequency jobs spam logs continuously
log.info("job start, name={}", jobName);
runJob();
log.info("job done, name={}, costMs={}", jobName, costMs);

// ✅ Right: normal success silent by default; emit only on diagnostic, state change, or failure
if (diagnosticEnabled || stateChanged) {
    log.info("[Job] job done, name={}, costMs={}", jobName, costMs);
}
if (failureCount > 0) {
    log.warn("[Job] job partial failure, name={}, fail={}", jobName, failureCount);
}
```

The job entry still establishes a trace context for this run: normal-success logs are silenced, trace correlation is not cancelled. Leave statistics and trends to Metrics; diagnostic switches must have access control, time windows, and volume caps.

### 14. Emitting Business Logs Before Trace Context Exists (Orphan Logs)

```java
// ❌ Wrong: MDC is still empty when the first business log fires
log.info("job started");
MDC.put("traceId", traceId);

// ✅ Right: propagate or generate first, then let the framework emit logs automatically
String traceId = traceContext.resolveOrCreateRootTraceId();
MDC.put("traceId", traceId);
try {
    log.info("[Job] job started");
} finally {
    MDC.clear();
}
```

HTTP, MQ, and RPC propagate from validated upstream headers; scheduled jobs and standalone batch jobs generate traceId when no inbound header exists. Only downstream HTTP/RPC calls inject the current traceId into outgoing headers.

### 15. Promising to Recover Unemitted Logs Later via traceId

```text
// ❌ Wrong: normal successful task emitted no logs, yet docs promise full replay by traceId
Query traceId after job finishes → expect suppressed process logs to appear

// ✅ Right: enable controlled diagnostics before execution when full tracing is needed
Enable diagnostics before run → job and downstream propagate traceId → query emitted logs
```

`traceId` can only correlate events already written to the logging system — it cannot conjure suppressed logs. Ordinary successful runs should report outcomes via job execution records and Metrics.

### 16. Missing Daily Archive Timer (Log Directory Grows Forever)

```text
// ❌ Wrong: only info/error files configured, no cross-day archive task
Produces info-20261124.log and error-20261124.log daily with no 20261124.zip

// ✅ Right: daily timer closes previous day's files and produces verified 20261124.zip
Archive succeeds → atomic commit yyyyMMdd.zip → cleanup timer allowed to run
```

Archiving cannot rely on manual scripts. The timer must obey timezone, lock, idempotency, and failure-retention rules in [`log-rotation-retention.md`](log-rotation-retention.md).

### 17. Missing Daily Cleanup Timer or Manual-Only Cleanup (Retention Config Never Takes Effect)

```text
// ❌ Wrong: retention-days=7 declared, but no task ever deletes expired archives
logging.archive.retention-days=7

// ✅ Right: daily cleanup timer runs only after archive success is confirmed
Archive succeeded → select old packages by retention-days → verify path/date → delete compliant targets
```

Retention days must be validated as `>= 1`. When the cleanup timer fails, preserve the scene and retry — never silently skip.

### 18. Deleting Raw Logs Before Archive Fails (Unrecoverable)

```text
// ❌ Wrong: delete raw files first, then attempt to build the ZIP
delete(infoFile);
createZip(infoFile, errorFile);

// ✅ Right: write temp ZIP → validate → atomic commit → only then allow raw cleanup
createTempZip();
validateZip();
atomicMoveToFinalName();
deleteOnlyConfirmedArchivedSource();
```

When ZIP creation or validation fails, raw logs must be preserved and an ERROR with full stack must be emitted.

### 19. Cleanup Deletes Active or Unarchived Files by Mistake (Data Loss)

Cleanup tasks must never delete by wildcard `*.log` or raw directory age alone. A target may be deleted only when it lies inside the configured archive directory boundary, matches the strict date filename pattern, is outside the retention window, and its corresponding `yyyyMMdd.zip` has been verified. Today's active files, temporary ZIPs, invalid names, and raw files without confirmed archives must all be skipped.

### 20. Multi-Instance Maintenance Tasks Without Locks (Duplicate Archiving and Races)

```text
// ❌ Wrong: every instance unconditionally runs the same archive and cleanup
@Scheduled(cron = "0 20 0 * * ?")
void cleanup() { deleteExpiredArchives(); }

// ✅ Right: acquire service-level maintenance lock first; instances without lock skip safely
withMaintenanceLock("log-lifecycle", () -> archiveThenCleanup());
```

A distributed lock, single-instance scheduling, or leader election must cover both archive and cleanup stages and release the lock when the task finishes.

---

## Review Output Template

```text
## Logging Governance Review

### Must Fix (CRITICAL)
- Foo.java:23  Anti-pattern #1  INFO logs uncontrolled req body: `log.info("req={}", req)`
                → Use summary or controlled full payload; mask and length-cap fields like phone
- Bar.java:45  Anti-pattern #12 @Async method logs without traceId
                → Configure a TaskDecorator to propagate MDC

### Should Fix (HIGH/MEDIUM)
- Baz.java:12  Anti-pattern #5  catch block both log.error and throws — double logs
                → Wrap and let GlobalExceptionHandler log once

### Nice to Have (LOW)
- Qux.java:8   Anti-pattern #8  Hand-written "enter xxx" log line
                → Prefer the @Loggable annotation instead
```
