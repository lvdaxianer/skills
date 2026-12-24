# Logging Boundary Principles (6 Dimensions)

> The decision matrix tells you "what level for which event". This file explains **why** and **how to judge gray areas**.

---

## Dimension 1: Layer Boundary (Where — Which Layer Logs?)

**Core principle**: **Logs follow business semantics, not code call paths.**

| Layer | Responsibility | Anti-Pattern |
|----|------|------|
| **Gateway** | Access log (method/path/status/rt) as unified entry log | Business code also logging access logs |
| **Filter (MDC injection)** | Only context injection + propagation — **no business logs** | Putting business decisions inside a Filter |
| **Controller** | ❌ **Almost never logs** (body params belong to Gateway, business semantics to Service) | Logging "entering xxx method" |
| **Service** | Business milestones (INFO) + business exception branches (WARN) | Logging all process details at INFO |
| **Repository / DAO** | ❌ **Never logs business logs** — slow SQL belongs to P6Spy / DB APM | `log.info` on every select |
| **HTTP / RPC Client** | Smart interceptor: normal DEBUG safe snapshot / exception WARN necessary context | Logging uncontrolled body on every request |
| **AOP aspect** | Generic cross-cutting: entry/exit/exception/duration | Invading business code or replacing Service milestones |
| **Global exception handler** | Final ERROR fallback + alerting | Service already logged, and this logs it again (double write) |

**Key judgment**: When a log line could appear at **multiple layers**, keep it only at the **layer with the strongest business semantics**. Example: `stock check failed` belongs in Service — not Controller, not Repository.

---

## Dimension 2: Level Boundary (How Loud — Which Level?)

**Core formula**: `level = f(business importance, frequency, exceptionality)`

- **High business importance** → at least INFO
- **High frequency (>100 QPS)** → drop to DEBUG or use Metrics
- **Exceptionality**: expected → WARN; unexpected → ERROR

### INFO / WARN / ERROR Boundaries (Most Often Confused)

| Situation | Level | Rationale |
|------|------|------|
| Parameter validation failed | **WARN** | Client-side issue, worth noting, not an attack by itself |
| Insufficient stock / balance | **WARN** | Expected business exception |
| Idempotency hit on duplicate request | **INFO** | Normal defense mechanism, not an exception |
| HTTP 4xx client error | **WARN** | Worth seeing, no page alert |
| HTTP 5xx server error | **WARN** or **ERROR** | Fallback succeeded → WARN; no fallback → ERROR |
| Database connection lost | **ERROR** | Infrastructure failure — needs alerting |
| NPE / OOM / Deadlock | **ERROR** | Code bug or severe failure |
| Message being retried | **WARN** | Expected mechanism |
| Message enters dead-letter queue | **ERROR** | Retries exhausted — needs human intervention |

### Gray-Area Decisions

**Q: Triggering a fallback / circuit breaker — WARN or ERROR?**
A: **WARN**. Fallback is **expected self-protection**, not a failure. The real ERROR is "fallback itself failed".

**Q: Duplicate requests from a user double-clicking — how to log?**
A: Idempotency hit at **INFO** — frequent occurrences signal a frontend/gateway issue worth seeing without paging on-call.

**Q: One record in a scheduled batch fails?**
A: Per-item **WARN** (aggregated/sampled); if overall failure rate exceeds threshold, emit one summary **ERROR**.

---

## Dimension 3: Trigger Boundary (When — Must Log / Forbidden?)

### Must Log (Silent invisibility of business is the biggest risk)

- ✅ Entry and exit of all **write operations** (create/update/delete)
- ✅ All **state transitions** (e.g. order moves from status A to status B)
- ✅ All **exception branches** (failure paths in if/else)
- ✅ All **fallback / circuit breaker / retry triggers**
- ✅ Failures or timeouts of **all external dependency calls**
- ✅ Start and end of **scheduled jobs / message consumption** (subject to scheduled-job default-silent rule)

### Forbidden (Noise or Risk When Logged)

- ❌ Method entry/exit boilerplate (use [`@Loggable` AOP](../scenarios/aop-loggable.md) centrally)
- ❌ Simple getter/setter / DTO conversion
- ❌ Every iteration inside loops (use summary logs instead)
- ❌ Meaningless intermediate steps like "start query" / "query done"
- ❌ Using logs instead of Metrics for QPS/RT
- ❌ Using logs instead of Trace for call-chain steps

---

## Dimension 4: Content Boundary (What — Required / Forbidden Fields?)

### 3 Mandatory Categories

1. **Context**: traceId / userId / tenantId (injected automatically via MDC)
2. **Business identifiers**: entity IDs such as orderId / skuId / msgId
3. **Decision evidence**: key fields explaining why this branch was taken (e.g. `need=5, remain=1`)

### Forbidden (At Any Level)

| Category | Examples | Handling |
|------|---------|---------|
| Auth credentials | password / token / cookie | Omit entirely or mask as `***` |
| Full personal info | Raw phone number, government ID, bank card | Enforced via masking Converter |
| Raw user input | Raw `value` on validation failure | Log field name + error code only |
| Large objects | Large req/resp bodies | INFO summary only; DEBUG still requires redaction and truncation |

### How to Write "INFO Summary or Controlled Full / DEBUG Safe Snapshot"

Whether INFO logs full content depends on proving the request DTO is safe and bounded — not blanket rules per level:

```java
// ✅ Small, safe, field-controlled, low-frequency: controlled full payload at INFO is allowed
log.info("[OrderCreate] createOrder request={}", safeLog(req));

// ✅ Cannot prove safe and bounded: INFO summary + DEBUG safe diagnostic snapshot only
log.info("[OrderCreate] createOrder start, skuId={}, qty={}", req.getSkuId(), req.getQty());
if (log.isDebugEnabled()) {
    log.debug("[OrderCreate] createOrder requestSnapshot={}", safeLog(req));
}

// ❌ Anti-pattern: bypassing safe serialization and dumping an arbitrary object
log.info("createOrder, req={}", req);
```

`safeLog` must omit or mask credentials, redact personal data uniformly, and then cap serialized length. Truncating before masking can break field structure and leak data. When field safety, size, frequency, or serialization bounds are unclear, fall back to summary mode.

**Why do this**:
- Full small safe DTOs → routine debugging doesn't have to wait for temporarily turning on DEBUG.
- Serializing uncontrolled objects directly → new fields added later may leak secrets or explode log volume.
- Summary + safe snapshot combo → stays quiet and debuggable on high-frequency or unclear-boundary endpoints.

---

## Dimension 5: Frequency Boundary (How Much — Max Logs Per Request?)

### Hard Limits

| Scenario | INFO Log Cap | Rationale |
|------|-----------------|------|
| One HTTP request | ≤ 3 (entry + exit + 1 key transition) | More means process details leaked into INFO |
| One scheduled job run | ≤ 5 (start + heartbeat + end) | Heartbeats spaced by time/progress, and only when enabled |
| One MQ message handling | ≤ 2 (in + out) | High-frequency messages drop to DEBUG |

### Correct Pattern Inside Loops

```java
// ❌ Forbidden: logging on every iteration
for (Item item : items) {
    log.info("processing item {}", item.getId());
}

// ✅ Correct: aggregated summary with capped failure samples
int success = 0, fail = 0;
List<String> failIds = new ArrayList<>(10);
for (Item item : items) {
    try {
        process(item);
        success++;
    } catch (ItemProcessingException e) {
        fail++;
        if (failIds.size() < 10) failIds.add(item.getId());   // Sample failed IDs
    }
}
log.info("[BatchProcess] batch done, total={}, success={}, fail={}, failSample={}",
         items.size(), success, fail, failIds);
```

---

## Dimension 6: Context Boundary (Context — How to Organize MDC / traceId?)

### traceId Required vs Allowed Missing

**Must be present** (inside business context):
- HTTP request handling
- MQ consumption
- RPC calls
- Scheduled jobs
- Async tasks derived from the above

**Allowed to be absent** (system-level):
- Application startup logs
- Spring / Hibernate framework initialization
- GC logs, connection pool health monitors
- Health checks

**Key point**: This boundary avoids false positives from a rigid "every log line must have traceId" rule while guaranteeing business logs are never orphans.

### Recommended MDC Keys

| Key | Value | When Set | When Cleared |
|-----|-----|-------|--------|
| `traceId` | 32-char UUID or propagated from upstream | Filter / Consumer entry | Cleared in Filter `finally` |
| `userId` | Authenticated user ID | Auth filter | Same as above |
| `tenantId` | Tenant ID in multi-tenant systems | Auth filter | Same as above |
| `bizId` | Business entity ID (order number, etc.) | Manually set entering a business method | Manually cleared before method exit |

**Taboo**: Never put bodies, tokens, or passwords into MDC — MDC is printed on every log line.

### Manually Concatenating traceId Is a Smell

```java
// ❌ Wrong: manual concatenation into the message
String traceId = MDC.get("traceId");
log.info("traceId={}, order created, id={}", traceId, orderId);

// ✅ Correct: let the Logback pattern include it automatically
log.info("[OrderCreate] order created, id={}", orderId);
// logback pattern: %X{traceId} %X{userId} - %msg
```

---

## Appendix: Cross-Language Principle Consistency

**The 5 Iron Rules and 6 boundary dimensions are language-agnostic** — only implementation details differ:

| Concern | Java/Spring | Go | Python | Node.js |
|--------|-------------|-----|--------|---------|
| Logging library | Slf4j + Logback | zerolog / zap | structlog | pino |
| Context propagation | MDC + TTL | context.Context | contextvars | AsyncLocalStorage |
| Dynamic level change | Actuator /loggers | Config center + watcher | dictConfig hot reload | pino level at runtime |
| Structured output | Logstash JsonEncoder | zerolog native JSON | structlog processors | pino native JSON |
| Redaction | Logback Converter | zerolog Hook | structlog processor | pino redact config |
| AOP / cross-cutting | Spring AOP `@Loggable` | middleware / decorator | decorator | interceptor |

See the "Multi-Language Implementations" sections in each scenario document for concrete code.
