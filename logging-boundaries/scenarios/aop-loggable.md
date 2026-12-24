# Scenario: AOP Aspect Logging (`@Loggable`)

> Generic cross-cutting: automatic method entry/exit/exception/duration logging with zero business code intrusion. Ideal for teams wanting "configure once, apply everywhere".

---

## Scenario-Specific Rules

1. **`logArgs / logResult` default to false**: Explicit opt-in required — prevents accidental sensitive-field leaks or dumping large objects
2. **Aspect logs never replace Service milestones**: Aspect logs "method entry/exit + duration"; Service logs "business decisions". Both coexist without duplicating the same line.
3. **Forbidden on DAO / Repository layers**: Even if annotated with `@Loggable`, exclude them in the aspect pointcut configuration.
4. **Auto-escalate to WARN over threshold**: Slow methods automatically log WARN — business code does not need explicit timing checks.
5. **Granularity control required**: Package-level, class-level, and method-level declarations all work, with finer scope taking precedence.

---

## `@Loggable` Annotation Definition

```java
/**
 * Generic logging aspect annotation.
 * Applicable to classes or methods; on a class it enables all methods.
 */
@Target({ElementType.TYPE, ElementType.METHOD})
@Retention(RetentionPolicy.RUNTIME)
public @interface Loggable {
    /** Normal log level */
    LogLevel level() default LogLevel.DEBUG;

    /** Exception log level */
    LogLevel errorLevel() default LogLevel.WARN;

    /** Whether to log arguments (default off to prevent sensitive leaks) */
    boolean logArgs() default false;

    /** Whether to log return value (default off to avoid large payloads) */
    boolean logResult() default false;

    /** Slow-method threshold (ms) — exceeding it logs WARN automatically */
    long slowThresholdMs() default 500;
}
```

## Aspect Implementation

```java
@Slf4j
@Aspect
@Component
public class LoggableAspect {

    @Around("@annotation(loggable) || @within(loggable)")
    public Object around(ProceedingJoinPoint pjp, Loggable loggable) throws Throwable {
        String method = pjp.getSignature().toShortString();
        long start = System.currentTimeMillis();

        // Entry log: method name only by default, no args
        logEntry(method, loggable, pjp.getArgs());

        try {
            Object result = pjp.proceed();
            long cost = System.currentTimeMillis() - start;

            // Exit: slow method escalates to WARN
            if (cost > loggable.slowThresholdMs()) {
                log.warn("[MethodCall] {} slow, cost={}ms", method, cost);
            } else {
                logExit(method, loggable, result, cost);
            }
            return result;

        } catch (Throwable e) {
            long cost = System.currentTimeMillis() - start;
            // Exception: logged per errorLevel (default WARN) by configured handler — no silent swallow
            logException(method, loggable, pjp.getArgs(), cost, e);
            throw e;
        }
    }

    private void logEntry(String method, Loggable ann, Object[] args) {
        if (ann.logArgs()) {
            log.info("[MethodCall] {} enter, args={}", method, truncate(mask(Arrays.toString(args)), 512));
        } else {
            log.debug("[MethodCall] {} enter", method);   // DEBUG by default so it stays off in production
        }
    }

    private void logExit(String method, Loggable ann, Object result, long cost) {
        if (ann.logResult()) {
            log.info("[MethodCall] {} exit, cost={}ms, result={}", method, cost,
                     truncate(mask(String.valueOf(result)), 512));
        } else {
            log.debug("[MethodCall] {} exit, cost={}ms", method, cost);
        }
    }

    private void logException(String method, Loggable ann, Object[] args, long cost, Throwable e) {
        log.warn("[MethodCall] {} threw {} after {}ms, argsSummary={}",
                 method, e.getClass().getSimpleName(), cost,
                 truncate(mask(Arrays.toString(args)), 256));
    }
}
```

## Usage Examples

```java
// Form 1: on a method
@Loggable(slowThresholdMs = 300)
public OrderVO create(CreateOrderReq req) {
    // ...
}

// Form 2: on a class — enabled for all methods by default
@Loggable
@Service
public class OrderService {
    public OrderVO create(...) { }
    public void cancel(...) { }
}

// Form 3: explicitly enable args/results when needed (use caution — verify masking)
@Loggable(logArgs = true, logResult = true)
public InternalReport buildReport(ReportQuery q) { }
```

---

## Aspect vs Service Logs: How to Avoid Duplication

**Aspect owns**:
- Method entry/exit (DEBUG, hot-enabled)
- Duration (DEBUG normally, automatic WARN when slow)
- Exception propagation (WARN + method name)

**Service owns** (what an aspect cannot replace):
- Business milestones (`createOrder start/done`)
- Business decision reasons (`stock not enough, need=5, remain=1`)
- Business entity IDs (`orderId=O001`)

**Judgment rule**: If a log only makes sense for **this specific business method**, write it in Service; if it applies to **any method**, leave it to the aspect.

---

## Multi-Language Implementations

### Python (decorator)

```python
def loggable(slow_ms=500, log_args=False):
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            log = structlog.get_logger()
            start = time.time()
            if log_args:
                log.debug("[MethodCall] enter", func=func.__name__, args=mask(str(args))[:512])
            try:
                result = func(*args, **kwargs)
                cost = (time.time() - start) * 1000
                if cost > slow_ms:
                    log.warning("[MethodCall] slow", func=func.__name__, cost_ms=cost)
                return result
            except Exception as e:
                log.warning("[MethodCall] throw", func=func.__name__, exc=type(e).__name__)
                raise
        return wrapper
    return decorator

@loggable(slow_ms=300)
def create_order(req): ...
```

### Go (middleware / handler wrapper)

Go has no decorator syntax; similar behavior is implemented via middleware or function wrappers, typically at the HTTP handler layer.

---

## Checklist

- [ ] `@Loggable` defaults to `logArgs=false` and `logResult=false`
- [ ] DAO / Repository layers excluded from the aspect pointcut
- [ ] Slow threshold has a sensible default (recommended 500ms)
- [ ] Exception branches never swallow errors (log then `throw`)
- [ ] Logged args/results pass through `mask` + `truncate` (redact before truncate)
- [ ] Aspect logs and Service milestones do not duplicate each other
- [ ] Project docs explicitly state: **Service milestones are still written manually — aspects do not replace them**
