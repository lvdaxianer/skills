# Inter-Service Call Logging Examples

## Thread Pool Isolation Boundary

When threads make synchronous HTTP, RPC, SDK, or other blocking remote calls, those calls must run on a dedicated thread pool isolated from the core request pool and other business pools. Connect timeout, read timeout, and overall call timeout must all be configured, together with a bounded queue and an explicit rejection policy — otherwise a blocked downstream saturates core threads and queues later requests.

```java
// Correct: synchronous HTTP calls use an isolated pool with bounded queue and rejection policy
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

// The HTTP client itself must also configure connect, read, and overall call timeouts.

// Wrong: synchronous HTTP calls occupying core request pool threads
coreRequestExecutor.execute(() -> httpClient.send(request, BodyHandlers.ofString()));
```

## Java Example

```java
// Inter-service HTTP call logging example
public class HttpServiceClient {

    private static final Logger log = LoggerFactory.getLogger(HttpServiceClient.class);

    public UserResponse getUser(Long userId) {
        // Build request
        HttpRequest request = HttpRequest.newBuilder()
            .uri(URI.create("https://api.example.com/users/" + userId))
            .header("Authorization", "Bearer " + token)
            .header("Content-Type", "application/json")
            .GET()
            .build();

        // Log request (DEBUG) — redacted headers, safe snapshot only
        log.debug("[ServiceCall] REQUEST|UserService|/users/{}|GET|{}ms|headers={}",
            userId, 0, "Authorization=Bearer ***, Content-Type=application/json");

        long startTime = System.currentTimeMillis();
        try {
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            long duration = System.currentTimeMillis() - startTime;

            // Log response (DEBUG)
            log.debug("[ServiceCall] RESPONSE|UserService|/users/{}|{}|{}ms",
                userId, response.statusCode(), duration);

            // Response body snapshot only at TRACE with redaction + length cap
            if (log.isTraceEnabled()) {
                log.trace("[ServiceCall] RESPONSE_BODY|UserService|/users/{}|{}",
                    userId, redactAndTruncate(response.body()));
            }

            if (response.statusCode() >= 400) {
                log.warn("[ServiceCall] ERROR|UserService|/users/{}|{}|{}ms",
                    userId, response.statusCode(), duration);
            }

            return parseResponse(response);
        } catch (HttpServiceException e) {
            long duration = System.currentTimeMillis() - startTime;
            log.warn("[ServiceCall] EXCEPTION|UserService|/users/{}|TIMEOUT|{}ms|call failed: {}",
                userId, duration, e.getMessage(), e);
            throw e;
        }
    }

    /**
     * Redact sensitive fields and cap snapshot length.
     */
    private String redactAndTruncate(String body) {
        if (body == null) {
            return "null";
        }
        String redacted = body
            .replaceAll("\"password\"\\s*:\\s*\"[^\"]*\"", "\"password\":\"***\"")
            .replaceAll("\"token\"\\s*:\\s*\"[^\"]*\"", "\"token\":\"***\"")
            .replaceAll("\"secret\"\\s*:\\s*\"[^\"]*\"", "\"secret\":\"***\"")
            .replaceAll("\"creditCard\"\\s*:\\s*\"[^\"]*\"", "\"creditCard\":\"***\"");
        return redacted.length() > 512 ? redacted.substring(0, 512) + "..." : redacted;
    }
}
```

## TypeScript Example

```typescript
// TypeScript service call logging example
export class ApiService {
    private readonly logger: Logger;

    async getUser(userId: number): Promise<UserResponse> {
        const requestId = generateRequestId();
        const headers = {
            'Authorization': `Bearer ${this.token}`,
            'Content-Type': 'application/json',
            'X-Request-Id': requestId,
        };

        // Log request (DEBUG) — never log raw Authorization value
        this.logger.debug(`[ServiceCall] REQUEST|UserService|/users/${userId}|GET|X-Request-Id=${requestId}|Authorization=Bearer ***`);

        const startTime = Date.now();
        try {
            const response = await fetch(`https://api.example.com/users/${userId}`, {
                method: 'GET',
                headers,
            });

            const duration = Date.now() - startTime;
            const responseBody = await response.text();

            // Log response (DEBUG)
            this.logger.debug(`[ServiceCall] RESPONSE|UserService|/users/${userId}|${response.status}|${duration}ms`);

            if (this.logger.isTraceEnabled()) {
                this.logger.trace(`[ServiceCall] RESPONSE_BODY|UserService|/users/${userId}|${redactAndTruncate(responseBody)}`);
            }

            if (!response.ok) {
                this.logger.warn(`[ServiceCall] ERROR|UserService|/users/${userId}|${response.status}|${duration}ms`);
            }

            return JSON.parse(responseBody);
        } catch (error) {
            const duration = Date.now() - startTime;
            this.logger.warn(`[ServiceCall] EXCEPTION|UserService|/users/${userId}|ERROR|${duration}ms|call failed: ${(error as Error).message}`, error);
            throw error;
        }
    }
}
```

## Core Principles

- Request and normal response logs are recorded at **DEBUG** level.
- Error responses and exceptions are logged at **WARN** level with request context and stack trace.
- Sensitive data (Token, Password, CreditCard, etc.) must always be redacted before logging.
- The `Authorization` header value must be redacted (`Bearer ***`) or omitted — never log raw tokens.
- Include correlation/request IDs (and traceId via context) to support distributed tracing.
- Raw response bodies (if ever needed) belong at TRACE with redaction and length caps, never uncontrolled at INFO/DEBUG in production.
