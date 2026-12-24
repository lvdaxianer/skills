# Cross-Scenario: Async / Thread Pool MDC Propagation

> This is a **shared cross-cutting** topic: anywhere `@Async`, thread pools, or `CompletableFuture` are used under HTTP, scheduled job, or MQ consumption scenarios, MDC propagation must be verified. **This is Iron Rule #5.**

---

## Problem: Why Native MDC Loses traceId

Java's common SLF4J / Logback `MDC` is backed by `ThreadLocal` and does not reliably propagate to new threads by default. Even `InheritableThreadLocal` implementations do not re-inherit per task when threads are pooled and reused.

- ❌ **New threads**: Never rely on inheritance implementation details — copy context explicitly
- ❌ **Thread pool reuse**: A reused thread may carry **the previous task's** MDC — or be empty

Result: logs inside `@Async` methods, `ThreadPoolExecutor.submit()`, or `CompletableFuture.supplyAsync()` **either have no traceId or carry a different request's traceId** (cross-request correlation corruption — more dangerous than missing traceId).

---

## Java Solutions

### Option A: Spring `TaskDecorator` (Recommended, Simplest)

```java
@Configuration
@EnableAsync
public class AsyncConfig implements AsyncConfigurer {

    @Override
    @Bean("mdcAwareExecutor")
    public Executor getAsyncExecutor() {
        ThreadPoolTaskExecutor exec = new ThreadPoolTaskExecutor();
        exec.setCorePoolSize(10);
        exec.setMaxPoolSize(50);
        exec.setQueueCapacity(200);
        exec.setThreadNamePrefix("async-");

        // Key: TaskDecorator snapshots MDC on submission and restores on execution
        exec.setTaskDecorator(new MdcTaskDecorator());
        exec.initialize();
        return exec;
    }
}

public class MdcTaskDecorator implements TaskDecorator {
    @Override
    public Runnable decorate(Runnable runnable) {
        // Snapshot MDC on the submitting thread
        Map<String, String> ctx = MDC.getCopyOfContextMap();
        return () -> {
            // Restore MDC on the worker thread (save prior values if nesting applies)
            Map<String, String> previous = MDC.getCopyOfContextMap();
            if (ctx != null) MDC.setContextMap(ctx);
            try {
                runnable.run();
            } finally {
                // Restore or clear to prevent cross-task leakage on pool reuse
                if (previous != null) {
                    MDC.setContextMap(previous);
                } else {
                    MDC.clear();
                }
            }
        };
    }
}
```

Usage:

```java
@Async("mdcAwareExecutor")
public void sendNotify(Long orderId) {
    log.info("[AsyncNotify] send notify, orderId={}", orderId);   // ✅ traceId carried correctly
}
```

### Option B: `TransmittableThreadLocal` (Alibaba TTL — Best for Nested Pools)

Suitable for complex cases (multi-level nested thread pools, `ForkJoinPool`).

```xml
<dependency>
    <groupId>com.alibaba</groupId>
    <artifactId>transmittable-thread-local</artifactId>
    <version>2.14.5</version>
</dependency>
```

```java
// Wrap Executor with TTL — MDC propagates automatically
Executor pool = TtlExecutors.getTtlExecutor(originalPool);

// Or wrap an individual task with TtlRunnable
executor.submit(TtlRunnable.get(() -> {
    log.info("[AsyncTask] in async task");   // ✅ MDC preserved
}));
```

**Note**: TTL requires a bridge for SLF4J MDC (such as `ttl-mdc-adapter` / TTL MDC bridge) or your own MDC snapshot hook.

### `CompletableFuture` Pitfall

```java
// ❌ Wrong: uses ForkJoinPool.commonPool() by default — MDC is lost
CompletableFuture.supplyAsync(() -> queryStock());

// ✅ Right: pass the MDC-aware executor explicitly
CompletableFuture.supplyAsync(() -> queryStock(), mdcAwareExecutor);
```

---

## Go Solution: `context.Context` Is Native Propagation

Go passes context explicitly and needs no MDC. **As long as method signatures take `ctx context.Context` and pass it down every layer, loggers carry fields from it.**

```go
// At the top of the flow
ctx := log.With().Str("traceId", traceID).Logger().WithContext(baseCtx)

// Pass to goroutine
go func(ctx context.Context) {
    log.Ctx(ctx).Info().Msg("[AsyncTask] in goroutine")   // ✅ traceId attached automatically
}(ctx)
```

**Go anti-pattern**: Calling `context.Background()` inside business code or dropping `ctx` parameters = context lost. Review `go func()` closures to ensure they receive outer `ctx` rather than a fresh background context.

---

## Python Solution: `contextvars`

Python 3.7+ `contextvars` propagate automatically to `asyncio` tasks, but plain `ThreadPoolExecutor` requires explicit context copying.

```python
import contextvars
import structlog
from concurrent.futures import ThreadPoolExecutor

# Bind once at the entry boundary
structlog.contextvars.bind_contextvars(trace_id="abc123")

# asyncio tasks inherit contextvars automatically
async def handler():
    log = structlog.get_logger()
    log.info("[AsyncTask] in async")   # ✅ trace_id attached automatically

# For ThreadPoolExecutor, copy context explicitly per submission
with ThreadPoolExecutor() as pool:
    future = pool.submit(contextvars.copy_context().run, worker)  # ✅ runs in copied context
```

When submitting many tasks concurrently, call `copy_context()` separately for each task — a single `Context` object cannot be entered concurrently by multiple threads.

**Python anti-pattern**: Legacy code managing `threading.local()` by hand — same pitfalls as Java MDC; switch to `contextvars`.

---

## Node.js Solution: `AsyncLocalStorage`

`AsyncLocalStorage` (Node.js 12.17+) propagates automatically across async/Promise chains without manual passing.

```javascript
const { AsyncLocalStorage } = require('async_hooks');
const store = new AsyncLocalStorage();

// Top-level middleware setup
app.use((req, res, next) => {
    store.run({ traceId: req.headers['x-trace-id'] }, () => next());
});

// Readable anywhere inside the async chain
async function handler() {
    const ctx = store.getStore() || {};
    log.info({ traceId: ctx.traceId }, '[AsyncTask] in handler');   // ✅ traceId attached automatically
}
```

**Node.js anti-pattern**: Deep legacy callback chains can break async context propagation — prefer `async/await` + Promises and verify `AsyncLocalStorage` coverage on event emitters if used.

---

## Automatic Review Checklist

When review sees any of these patterns, **verify MDC/context propagation on the spot**:

| Language | Dangerous Pattern | Fix |
|------|---------|------|
| Java | `@Async` without specified executor | Configure `TaskDecorator` on executor |
| Java | Bare `Executors.newFixedThreadPool` | Wrap with TTL / decorator |
| Java | `CompletableFuture.xxxAsync(supplier)` with no executor | Pass MDC-aware executor explicitly |
| Java | `new Thread(runnable).start()` | Copy `MDC.getCopyOfContextMap` explicitly into worker |
| Go | goroutine does not accept ctx | Pass `ctx` into goroutine |
| Go | `context.Background()` inside business flow | Inherit from upstream `ctx` instead |
| Python | `ThreadPoolExecutor.submit(worker)` | Wrap each task with `copy_context().run` |
| Python | Using `threading.local()` | Switch to `contextvars` |
| Node.js | Deep legacy nested callbacks losing store | Use AsyncLocalStorage + async/await |

---

## Verification: One Test Case

In any language, one focused test proves propagation works:

```java
@Test
void mdcMustBePropagatedToAsync() throws Exception {
    MDC.put("traceId", "test-trace-123");
    try {
        CompletableFuture<String> future = CompletableFuture.supplyAsync(
            () -> MDC.get("traceId"),   // Read MDC on worker thread
            mdcAwareExecutor
        );
        assertEquals("test-trace-123", future.get(5, TimeUnit.SECONDS));
    } finally {
        MDC.clear();
    }
}
```

**If this test fails, production will lose traceId.** Add it to every project using a custom executor.

---

## Checklist

- [ ] Executors used by `@Async` all configure a `TaskDecorator` (or are TTL-wrapped)
- [ ] `CompletableFuture.xxxAsync` explicitly passes an MDC-aware executor
- [ ] No bare `new Thread` or raw `Executors.newXxx` in business code
- [ ] Every goroutine in Go projects receives upstream `ctx`
- [ ] Python projects use `contextvars` with explicit `copy_context` into thread pools
- [ ] Unit test exists proving MDC/context propagation
