# Scenario: Scheduled Jobs / Batch Processing

> `@Scheduled`, Quartz, XXL-Job, Airflow DAGs, and batch scripts share one logging rule set.

---

## Scenario-Specific Rules

1. **Silent by default**: Normal successful runs emit no fixed start/end INFO; job outcomes are carried by Metrics and execution records.
2. **Per-item business logs inside loops strictly forbidden**: Use **aggregated summary logs + failure sampling**; time- or percentage-based progress heartbeats are the controlled exception.
3. **Conditional heartbeats for long tasks**: Tasks running > 1 minute emit progress by time or percentage only when diagnostics are enabled or timeout/anomaly conditions are hit.
4. **Establish this run's traceId at job start**: Validate and reuse a valid controlled diagnostic trace context when provided; generate a root traceId when there is no upstream.
5. **Emit only under specific conditions**: Failure, timeout, state change, failure rate above threshold, or explicit human diagnostics trigger logs.
6. **Per-item failures aggregate at WARN**, **overall failure rate above threshold escalates to ERROR**.
7. **Log lifecycle maintenance must use timers**: A daily archive timer compresses the previous calendar day's closed `info`/`error` files into `yyyyMMdd.zip`; a daily cleanup timer deletes expired archives after archive success per `logging.archive.retention-days`. Neither may be manual-script-only.
8. **Archive comes before cleanup**: Raw logs must never be deleted when archiving fails, validation fails, or the maintenance lock was not acquired. Multi-instance deployments must use a distributed lock, single-instance scheduling, or equivalent mechanism.

The job entry must establish trace context for this run before anything else. When the scheduler supplies a valid traceId, validate and reuse it; when there is no inbound request or valid ID, generate a new traceId. Jobs have no inbound-header requirement — the current traceId is injected into outbound headers only when calling downstream HTTP/RPC services. Record `jobName` and the scheduler's `jobRunId` separately from traceId so job execution records map back to traces.

Default successful runs print no fixed start, end, or per-step progress logs. To troubleshoot a specific run, specify a diagnostic traceId or enable an access-controlled, time-bounded, volume-capped diagnostic switch **before execution**. Process details never emitted during execution cannot be recovered afterwards from traceId alone.

### Fixed Order for Log Maintenance Tasks

Log archiving and cleanup are infrastructure maintenance branches among scheduled tasks and must be two explicit observable stages:

```text
Archive timer: establish trace context → acquire maintenance lock → close previous day's files → temp ZIP → validate → atomic commit yyyyMMdd.zip
Cleanup timer: establish trace context → acquire maintenance lock → confirm archive success → validate path/date per retention-days → delete compliant targets
```

Prefer two distinct cron windows. If run serially from a single scheduler entry point, keep the gate "cleanup runs only after archive success" — cleanup deletes expired archives only after archive success per `retention-days`. Normal success can stay silent; lock failure, rollover failure, ZIP validation failure, or deletion failure must emit ERROR with trace context and full stack trace, preserving the scene for next-run retry.

Archive packages are strictly named `yyyyMMdd.zip` containing fixed `info.log` and `error.log`; `info` receives INFO/WARN/ERROR and `error` receives only ERROR. Full path safety, retention formula, and cross-language timer contracts live in [`../references/log-rotation-retention.md`](../references/log-rotation-retention.md).

---

## Complete Reference (Java/Spring)

```java
@Component
@Slf4j
public class OrderCleanupJob {
    private static final int FAIL_SAMPLE_LIMIT = 10;
    private static final long HEARTBEAT_INTERVAL_MS = 30_000L;
    private static final double HIGH_FAILURE_RATE = 0.05D;

    @Scheduled(cron = "0 0 2 * * ?")
    public void cleanExpiredOrders() {
        // Job is a trace root: validate scheduler context or generate this run's traceId
        String traceId = traceContext.resolveOrCreateRootTraceId();
        MDC.put("traceId", traceId);
        MDC.put("jobName", "orderCleanup");
        MDC.put("jobRunId", scheduler.currentExecutionId());
        long start = System.currentTimeMillis();
        boolean diagnostic = diagnosticPolicy.enabled("orderCleanup", traceId);

        try {
            if (diagnostic) {
                log.info("[OrderCleanup] job start, name=orderCleanup");
            }

            List<Order> expired = orderRepo.findExpired();
            BatchResult result = processBatch(expired, diagnostic);

            long cost = System.currentTimeMillis() - start;
            if (diagnostic || result.hasStateChange()) {
                log.info("[OrderCleanup] job done, name=orderCleanup, cost={}ms, total={}, success={}, fail={}, failSample={}",
                         cost, result.total(), result.success(), result.fail(), result.failSample());
            }
            if (result.fail() > 0) {
                log.warn("[OrderCleanup] job partial failure, name=orderCleanup, total={}, success={}, fail={}, failSample={}",
                         result.total(), result.success(), result.fail(), result.failSample());
            }

            // Failure rate over threshold: escalate to ERROR to trigger alerts
            if (result.failRate() > HIGH_FAILURE_RATE) {
                log.error("[OrderCleanup] job high failure rate, name=orderCleanup, failRate={}%",
                          result.failRate() * 100);
            }
        } catch (JobExecutionException e) {
            log.error("[OrderCleanup] job failed, name=orderCleanup, cost={}ms",
                      System.currentTimeMillis() - start, e);
            throw e;
        } finally {
            MDC.clear();
        }
    }

    /**
     * Batch core: aggregate + sample — never per-item logging.
     */
    private BatchResult processBatch(List<Order> orders, boolean diagnostic) {
        int success = 0, fail = 0;
        List<String> failSample = new ArrayList<>(FAIL_SAMPLE_LIMIT);
        long lastHeartbeat = System.currentTimeMillis();

        for (int i = 0; i < orders.size(); i++) {
            try {
                cleanOne(orders.get(i));
                success++;
            } catch (OrderCleanupException e) {
                fail++;
                if (failSample.size() < FAIL_SAMPLE_LIMIT) {
                    failSample.add(orders.get(i).getId() + ":" + e.getClass().getSimpleName());
                }
            }

            // Progress heartbeat: at most every 30s (only in diagnostic mode)
            if (diagnostic && System.currentTimeMillis() - lastHeartbeat > HEARTBEAT_INTERVAL_MS) {
                log.info("[OrderCleanup] job progress, name=orderCleanup, done={}/{}", i + 1, orders.size());
                lastHeartbeat = System.currentTimeMillis();
            }
        }
        return new BatchResult(orders.size(), success, fail, failSample);
    }
}
```

---

## Multi-Language Implementations

### Go (cron + zerolog)

```go
func (j *OrderCleanupJob) Run(ctx context.Context) {
    traceID := "job-" + uuid.NewString()
    logger := log.With().Str("traceId", traceID).Str("job", "orderCleanup").Logger()
    ctx = logger.WithContext(ctx)
    start := time.Now()

    diagnostic := diagnosticPolicy.Enabled("orderCleanup", traceID)
    if diagnostic {
        logger.Info().Msg("[OrderCleanup] job start")
    }
    result := j.processBatch(ctx, orders)
    cost := time.Since(start).Milliseconds()

    if diagnostic || result.StateChanged {
        logger.Info().Int("total", result.Total).Int("success", result.Success).
            Int("fail", result.Fail).Int64("cost", cost).Msg("[OrderCleanup] job done")
    }
    if result.Fail > 0 {
        logger.Warn().Int("total", result.Total).Int("success", result.Success).
            Int("fail", result.Fail).Msg("[OrderCleanup] job partial failure")
    }
    if result.FailRate > highFailureRate {
        logger.Error().Float64("failRate", result.FailRate).Msg("[OrderCleanup] job high failure rate")
    }
}
```

### Python (APScheduler + structlog)

```python
@scheduler.scheduled_job("cron", hour=2)
def cleanup_expired_orders():
    trace_id = trace_context.resolve_or_create_root_trace_id()
    structlog.contextvars.bind_contextvars(trace_id=trace_id, job="orderCleanup")
    log = structlog.get_logger()
    diagnostic = diagnostic_policy.enabled("orderCleanup", trace_id)
    start = time.time()

    try:
        if diagnostic:
            log.info("[OrderCleanup] job start")
        result = process_batch(orders, log)
        if diagnostic or result.state_changed:
            log.info("[OrderCleanup] job done", cost_ms=int((time.time()-start)*1000),
                     total=result.total, success=result.success, fail=result.fail,
                     fail_sample=result.fail_sample[:10])
        if result.fail:
            log.warning("[OrderCleanup] job partial failure", total=result.total,
                        success=result.success, fail=result.fail,
                        fail_sample=result.fail_sample[:10])
    except JobExecutionError:
        log.error("[OrderCleanup] job failed", exc_info=True)
        raise
    finally:
        structlog.contextvars.clear_contextvars()
```

---

## Checklist

- [ ] Job entry validates or generates traceId and binds to MDC / logger context
- [ ] Normal success runs emit no fixed start/end INFO by default
- [ ] Logs emit only on failure, timeout, state change, threshold alert, or human diagnostics
- [ ] Diagnostics enabled before run, bounded by target scope, time window, and log count
- [ ] Never claims unsent process logs can be recovered later via traceId
- [ ] No per-item `log.info` inside loops
- [ ] Summary logs carry total/success/fail/failSample
- [ ] Diagnostic or anomalous long tasks have controlled 30s or 10% progress heartbeats
- [ ] Overall failures have ERROR + stack
- [ ] Failure rate above threshold triggers ERROR (alertable)
- [ ] `MDC.clear()` in `finally` (or context cleanup equivalent)
- [ ] Daily archive timer exists and commits previous-day INFO/ERROR atomically to `yyyyMMdd.zip`
- [ ] Daily cleanup timer exists and cleans by `retention-days` only after archive success
- [ ] Cleanup protects today's active files, temp files, unconfirmed files, and non-target files
- [ ] Multi-instance archive/cleanup uses a maintenance lock or single-instance scheduling
