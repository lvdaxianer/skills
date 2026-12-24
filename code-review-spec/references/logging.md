# Logging Standard Examples

## Unified HTTP Request Entry Audit Example

Controllers/Handlers do not log request start, end, or duration directly. A unified entry (Gateway, Filter, Middleware, or AOP) logs auditable timing fields at INFO and correlates `traceId` via MDC or equivalent context.

```java
long startTime = System.currentTimeMillis();
log.info("[HttpAudit] request-start, requestId={}, startTime={}, method={}, path={}",
        requestId, startTime, request.getMethod(), request.getRequestURI());
try {
    chain.doFilter(request, response);
} finally {
    long endTime = System.currentTimeMillis();
    long durationMs = endTime - startTime;
    log.info("[HttpAudit] request-end, requestId={}, endTime={}, durationMs={}, status={}",
            requestId, endTime, durationMs, response.getStatus());
}
```

Audit logs never record raw request bodies, response bodies, or auth credentials. When diagnostic detail is needed, use uniformly redacted, length-capped safe snapshots only.

## Business Tag Log Examples

### Java

```java
// Correct: includes a business tag
log.info("[UserLogin] login succeeded, userId={}", userId);
log.warn("[OrderProcess] insufficient stock, orderId={}", orderId);
log.error("[PaymentService] payment failed, orderId={}, error={}", orderId, e.getMessage());

// Wrong: missing business tag
log.info("Login succeeded, userId={}", userId);
log.info("Order processing completed");
```

### Go

```go
// Correct: includes a business tag and structured field
log.WithFields(log.Fields{"business": "user-login"}).Info("[UserLogin] user logged in successfully")
log.WithFields(log.Fields{"business": "order"}).Error("[OrderProcess] order processing failed")

// Wrong: missing business tag
log.Info("User logged in successfully")
```

### TypeScript

```typescript
// Correct: structured metadata and business tag
logger.info('[UserLogin] User logged in successfully', { userId });
logger.error('[PaymentService] Payment error', { orderId, error: e.message });

// Wrong: missing business tag
logger.info('User logged in successfully');
```

### Python

```python
# Correct: business tag with lazy placeholders
logger.info("[UserLogin] User logged in successfully, user_id=%s", user_id)
logger.error("[OrderProcess] Order processing failed, order_id=%s", order_id)

# Wrong: missing business tag
logger.info("User logged in successfully")
```

## Common Business Tags

| Business Scenario | Tag | Example |
|----------|----------|------|
| User login | `[UserLogin]` | `log.info("[UserLogin] User logged in successfully")` |
| User registration | `[UserRegister]` | `log.info("[UserRegister] New user registered")` |
| Order creation | `[OrderCreate]` | `log.info("[OrderCreate] Order created")` |
| Order payment | `[OrderPay]` | `log.info("[OrderPay] Payment succeeded")` |
| File upload | `[FileUpload]` | `log.info("[FileUpload] File uploaded")` |
| Data sync | `[DataSync]` | `log.info("[DataSync] Sync completed")` |
| API call | `[ApiCall]` | `log.info("[ApiCall] External API call succeeded")` |

## Placeholder Usage Examples

### Java (SLF4J)

```java
// Correct
log.info("[UserLogin] User {} logged in successfully", username);

// Wrong: string concatenation forces evaluation even when INFO is off
log.info("[UserLogin] User " + username + " logged in successfully");
```

### Go

```go
// Correct
log.Printf("[UserLogin] User %s logged in successfully", username)

// Wrong: concatenation instead of format arg
log.Printf("[UserLogin] User " + username + " logged in successfully")

// Structured logging (recommended)
log.WithFields(log.Fields{
    "business": "user-login",
    "user": username,
}).Info("[UserLogin] User logged in successfully")
```

### TypeScript / Vue

```typescript
// Correct: structured logger with business tag
logger.info(`[UserLogin] User ${username} logged in successfully`);

// Wrong: raw console.log instead of the project's logger
console.log("User " + username + " logged in successfully");

// Structured logger example for Vue projects
const logger = {
    info: (message: string, meta?: Record<string, unknown>) => {
        console.log(JSON.stringify({ level: 'info', message, ...meta }));
    }
};
```

### Python

```python
import logging

logger = logging.getLogger(__name__)

# Correct: lazy %s placeholder
logger.info("[UserLogin] User %s logged in successfully", username)

# Wrong: string concatenation
logger.info("[UserLogin] User " + username + " logged in successfully")

# Structured logging via extra (recommended)
logger.info("[UserLogin] User %s logged in successfully", username, extra={"user": username})
```
