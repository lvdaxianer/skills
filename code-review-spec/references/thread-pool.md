# Java Thread Pool Standard Examples

> **Note**: `{author}` in the examples is a placeholder — resolve its value per §2 "Author Tag" in [../spec.md](../spec.md); hardcoding is forbidden.

> **Java only**: Predefined/default thread pools are forbidden — custom thread pools must be used.
> **Isolation requirement**: Different business domains must use different thread pools so order, user, messaging, and other core paths do not contend with each other.
> **Thread holding requirement**: Pool tasks must never hold threads uncontrolled for long periods — avoid saturating the pool.
> **Sync remote call requirement**: Synchronous HTTP, RPC, SDK, or other blocking remote calls on threads must use a dedicated pool isolated from the core request pool and other business pools.

## Correct Examples

```java
// Define the user-business thread pool
private static final ThreadFactory USER_THREAD_FACTORY = new ThreadFactoryBuilder()
    .setNameFormat("user-handler-%d")
    .setUncaughtExceptionHandler((t, e) -> {
        log.error("[UserHandler] thread {} uncaught exception", t.getName(), e);
    })
    .build();

private final ExecutorService userExecutor = new ThreadPoolExecutor(
    10, 20, 60L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(1000),
    USER_THREAD_FACTORY,
    new ThreadPoolExecutor.CallerRunsPolicy()
);

// Define the order-business thread pool, kept separate from user business
private static final ThreadFactory ORDER_THREAD_FACTORY = new ThreadFactoryBuilder()
    .setNameFormat("order-handler-%d")
    .setUncaughtExceptionHandler((t, e) -> {
        log.error("[OrderHandler] thread {} uncaught exception", t.getName(), e);
    })
    .build();

private final ExecutorService orderExecutor = new ThreadPoolExecutor(
    8, 16, 60L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(1000),
    ORDER_THREAD_FACTORY,
    new ThreadPoolExecutor.CallerRunsPolicy()
);

// Define a dedicated pool for report polling — long-wait tasks must be isolated
private final ExecutorService reportPollingExecutor = new ThreadPoolExecutor(
    2, 4, 30L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(100),
    new ThreadFactoryBuilder().setNameFormat("report-polling-%d").build(),
    new ThreadPoolExecutor.CallerRunsPolicy()
);

// Synchronous HTTP calls must use a dedicated pool, never core request threads
private static final int USER_HTTP_CORE_THREADS = 8;
private static final int USER_HTTP_MAX_THREADS = 16;
private static final long USER_HTTP_KEEP_ALIVE_SECONDS = 60L;
private static final int USER_HTTP_QUEUE_CAPACITY = 200;

private final ExecutorService userHttpExecutor = new ThreadPoolExecutor(
    USER_HTTP_CORE_THREADS, USER_HTTP_MAX_THREADS, USER_HTTP_KEEP_ALIVE_SECONDS, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(USER_HTTP_QUEUE_CAPACITY),
    new ThreadFactoryBuilder().setNameFormat("user-http-%d").build(),
    new ThreadPoolExecutor.AbortPolicy()
);

// HTTP clients must also set connect, read, and overall call timeouts (API depends on the client).

// Pool execution must emit business logs
public void processUserTask(User user) {
    userExecutor.execute(() -> {
        log.info("[UserHandler] start processing user: {}", user.getId());
        try {
            // Business logic
            log.info("[UserHandler] user processed successfully: {}", user.getId());
        } catch (Exception e) {
            log.error("[UserHandler] user processing failed: {}", user.getId(), e);
        }
    });
}

// Long thread-holding tasks must have timeout bounds, a dedicated pool, and logs
public void pollReportUntilReady(String reportId) {
    reportPollingExecutor.execute(() -> {
        long deadline = System.currentTimeMillis() + TimeUnit.SECONDS.toMillis(30);
        log.info("[ReportPolling] start polling report: {}", reportId);
        while (System.currentTimeMillis() < deadline) {
            if (isReportReady(reportId)) {
                log.info("[ReportPolling] report ready: {}", reportId);
                return;
            }
            sleepBriefly();
        }
        log.warn("[ReportPolling] report polling timed out: {}", reportId);
    });
}
```

## Wrong Examples

```java
// Wrong: unnamed default pool with no meaningful name
ExecutorService executor = Executors.newFixedThreadPool(10);

// Wrong: using @Async default thread pool
@Async
public void process() {
    // Threads cannot be traced to a business pool
}

// Wrong: multiple core business domains sharing one pool long-term
private final ExecutorService sharedExecutor = new ThreadPoolExecutor(
    10, 20, 60L, TimeUnit.SECONDS,
    new LinkedBlockingQueue<>(1000),
    USER_THREAD_FACTORY,
    new ThreadPoolExecutor.CallerRunsPolicy()
);

public void processOrderTask(Order order) {
    sharedExecutor.execute(() -> {
        // Order and user share a pool and can starve each other
        doOrderWork(order);
    });
}

// Wrong: unbounded thread holding with no timeout — easily saturates the pool
public void waitPartnerResult(String taskId) {
    sharedExecutor.execute(() -> {
        while (!isPartnerDone(taskId)) {
            Thread.sleep(1000);
        }
        handlePartnerResult(taskId);
    });
}

// Wrong: blocking on Future.get() without timeout and without rejection safety
public void blockOnFuture(Future<Result> future) {
    sharedExecutor.execute(() -> {
        Result result = future.get();
        handleResult(result);
    });
}

/**
 * Wrong example: sync HTTP call on a shared core pool without timeout bounds.
 *
 * @param order order to process
 * @author {author}
 * @date 2026-08-16
 */
public void callUserService(Order order) {
    sharedExecutor.execute(() -> {
        httpClient.send(buildRequest(order), BodyHandlers.ofString());
    });
}

// Wrong: missing business logs
executor.execute(() -> {
    doSomething();
});
```

## Common Business Thread Pool Names

| Business Scenario | Example Pool Names |
|----------|---------------|
| User processing | `user-handler-%d`, `user-processor-%d` |
| Order processing | `order-handler-%d`, `order-processor-%d` |
| Message sending | `msg-sender-%d`, `notification-sender-%d` |
| Data sync | `data-sync-%d`, `sync-worker-%d` |
| File processing | `file-processor-%d`, `file-handler-%d` |
| Payment processing | `payment-handler-%d`, `payment-processor-%d` |

## Long Thread-Holding Review Checkpoints

- Different businesses must use different pools — never share one work queue across multiple core businesses.
- When `Thread.sleep`, polling, blocking waits, blocking IO, or slow third-party calls exist, assess long thread-holding risk.
- Synchronous HTTP/RPC/SDK or other blocking remote calls on threads must use an isolated dedicated pool, never the core request pool.
- Sync remote calls must set connect timeout, read timeout, and overall call timeout, plus a bounded queue and rejection policy.
- Long thread-holding tasks must use a dedicated pool with explicit timeouts, sensible queue capacity, and a rejection policy.
- If tasks keep waiting on external state, prefer scheduled polling, event callbacks, task splitting, or async APIs to avoid pool exhaustion.
