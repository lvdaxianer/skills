# Scenario: HTTP Synchronous Endpoints

> End-to-end logging constraints across Controller → Service → HTTP Client. Applies to REST/GraphQL synchronous requests.

---

## Scenario-Specific Rules (Differences from Other Scenarios)

1. **Layer responsibilities must stay strictly separated**: Gateway logs access, Service logs business milestones, Client logs dependency calls
2. **HTTP Client interceptors must classify intelligently**: Normal → DEBUG / slow or failed → WARN safe snapshot
3. **Controller layer forbidden from business logs**: Only forwards requests — leave logs to Service (and unified entry audit)
4. **Max 3 INFO logs per HTTP request** (entry + exit + at most 1 key transition)
5. **Small safe request DTOs may log full payload at INFO in a controlled way**: Field-controlled and low-frequency, with unified redaction and length caps; otherwise summary only

---

## Complete Reference Implementation (Java/Spring)

### 1. TraceFilter: MDC Injection (Installed at the Start of Every Request)

```java
@Component
public class TraceFilter extends OncePerRequestFilter {
    private static final String HEADER = "X-Trace-Id";

    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse resp,
                                    FilterChain chain) throws IOException, ServletException {
        String traceId = Optional.ofNullable(req.getHeader(HEADER))
                                 .filter(s -> !s.isEmpty())
                                 .orElse(UUID.randomUUID().toString().replace("-", ""));
        MDC.put("traceId", traceId);
        try {
            chain.doFilter(req, resp);
        } finally {
            MDC.clear();
        }
    }
}
```

### 2. Controller: Zero Log Noise

```java
@RestController
@RequestMapping("/api/orders")
public class OrderController {
    // ✅ No manual request-start/end logs here; unified filter/gateway and Service cover entry/milestones
    @PostMapping
    public Result<OrderVO> create(@Valid @RequestBody CreateOrderReq req) {
        return Result.ok(orderService.create(req));
    }
}
```

### 3. Service: Milestones + Exception Evidence

```java
@Slf4j
public class OrderService {
    public OrderVO create(CreateOrderReq req) {
        // CreateOrderReq is small and field-controlled; safeLog redacts uniformly and caps length
        log.info("[OrderCreate] createOrder request={}", safeLog(req));

        ProductDTO product = productClient.get(req.getSkuId());
        if (product.getStock() < req.getQty()) {
            log.warn("[OrderCreate] stock not enough, skuId={}, need={}, remain={}",
                     req.getSkuId(), req.getQty(), product.getStock());
            throw new BizException(ErrorCode.STOCK_NOT_ENOUGH);
        }

        Order order = orderRepo.save(build(req, product));
        log.info("[OrderCreate] createOrder done, orderId={}, amount={}", order.getId(), order.getAmount());
        return OrderVO.from(order);
    }
}
```

### 4. SmartHttpLogInterceptor: Intelligent Level Routing (Killer Feature of This Scenario)

```java
@Slf4j
public class SmartHttpLogInterceptor implements ClientHttpRequestInterceptor {
    private static final int SLOW_MS = 500;
    private static final int BODY_MAX = 2048;

    @Override
    public ClientHttpResponse intercept(HttpRequest req, byte[] body,
                                        ClientHttpRequestExecution exec) throws IOException {
        long start = System.currentTimeMillis();
        ClientHttpResponse resp = exec.execute(req, body);
        long cost = System.currentTimeMillis() - start;
        BufferedResponse buf = new BufferedResponse(resp);

        boolean abnormal = buf.getStatusCode().isError() || cost > SLOW_MS;
        if (abnormal) {
            log.warn("[HttpClient] HTTP {} {} status={} cost={}ms reqBody={} respBody={}",
                     req.getMethod(), req.getURI(), buf.getStatusCode().value(), cost,
                     truncate(mask(new String(body, StandardCharsets.UTF_8)), BODY_MAX),
                     truncate(mask(buf.bodyAsString()), BODY_MAX));
        } else if (log.isDebugEnabled()) {
            log.debug("[HttpClient] HTTP {} {} status={} cost={}ms",
                      req.getMethod(), req.getURI(), buf.getStatusCode().value(), cost);
        }
        return buf;
    }
}
```

---

## Multi-Language Implementations

### Go (gin + zerolog)

```go
func TraceMiddleware() gin.HandlerFunc {
    return func(c *gin.Context) {
        traceID := c.GetHeader("X-Trace-Id")
        if traceID == "" {
            traceID = uuid.NewString()
        }
        ctx := log.With().Str("traceId", traceID).Logger().WithContext(c.Request.Context())
        c.Request = c.Request.WithContext(ctx)
        c.Next()
    }
}

// Service layer
func (s *OrderService) Create(ctx context.Context, req CreateReq) (*Order, error) {
    log.Ctx(ctx).Info().Str("skuId", req.SkuID).Int("qty", req.Qty).Msg("[OrderCreate] createOrder start")
    // ...
}
```

### Python (FastAPI + structlog)

```python
@app.middleware("http")
async def trace_middleware(request: Request, call_next):
    trace_id = request.headers.get("x-trace-id") or uuid4().hex
    structlog.contextvars.bind_contextvars(trace_id=trace_id)
    try:
        return await call_next(request)
    finally:
        structlog.contextvars.clear_contextvars()

# Service layer
def create_order(req: CreateOrderReq):
    log = structlog.get_logger()
    log.info("[OrderCreate] createOrder start", sku_id=req.sku_id, qty=req.qty)
```

### Node.js (Express + pino + AsyncLocalStorage)

```javascript
const store = new AsyncLocalStorage();
app.use((req, res, next) => {
    const traceId = req.headers['x-trace-id'] || crypto.randomUUID();
    store.run({ traceId, userId: req.user?.id }, () => next());
});
const log = pino({ mixin: () => store.getStore() || {} });
```

---

## Checklist

Check item by item when reviewing HTTP endpoints:

- [ ] Entry Filter injects MDC (traceId / userId where applicable)
- [ ] Controller has no duplicate request start/end business logs (only forwarding)
- [ ] Each Service flow emits ≤ 3 INFO logs
- [ ] Full payload at INFO meets field-controlled, low-frequency, uniform redaction, and length-cap criteria; otherwise summary mode
- [ ] Exception branches carry enough decision fields to reproduce
- [ ] HTTP Client uses a smart interceptor (slow/failure auto-WARN)
- [ ] Client logs redact before truncating
- [ ] `log.error` passes the exception object as last arg (not just `getMessage()`)
- [ ] `@Async` or thread pool calls propagate MDC (verify in [`async-mdc.md`](async-mdc.md))
