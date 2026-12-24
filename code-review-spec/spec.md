---
name: code-review-spec
description: Use when performing or requesting code review, code formatting, or code edits in any language (Java, Python, Go, TypeScript, Vue, etc.). Enforces code specifications, comments, naming, security, exception handling, logging, database/API rules, git commit format, dependency management, complexity limits, null safety, parameter limits, duplication, constants, collection capacity, string concatenation, and equals/hashCode. Trigger automatically when code is modified or formatted.
---

# code-review-spec.md

## Role Definition

> You are an experienced software architect reviewing code quality from a holistic perspective, focusing on maintainability, extensibility, and performance.

---

## 0. Skill Conflict Resolution Principle (Meta-Rule)

> **Principle**: This skill must **never conflict** with `backend-reliability-guidelines`, `frontend-interaction-guidelines`, `logging-boundaries`, `ddd`, or other skills. When literal conflicts arise, locate the authoritative skill in the table below; this skill stops constraining that domain.

| Domain | Authoritative Skill |
|------|------------|
| Backend reliability (idempotency, transactions, concurrency, migrations, env isolation, fail-fast, business audit) | `backend-reliability-guidelines` |
| Frontend interaction (duplicate prevention, optimistic updates, state consistency, destructive action confirmation) | `frontend-interaction-guidelines` |
| Production log governance (levels, traceId, redaction, MDC propagation, Actuator hot config) | `logging-boundaries` |
| DDD tactical/strategic design (aggregates, domain events, Repository boundaries, four-layer architecture) | `ddd` |
| Code-level red lines (comments, naming, method length, null safety, params, duplication, magic numbers, etc.) | **This skill** |

**Conflict Resolution Flow**:

1. When a rule in this skill is hit and also belongs to another skill's authoritative domain, defer to the other skill.
2. Related clauses in this skill must explicitly reference the other skill instead of restating its details.
3. If a boundary case is covered by neither skill, treat it as open to discussion and mark "undefined across skills" in the code review report.

---

# Part 1: Specification Rules (Mandatory Baselines)

> **Especially important**: The rules below are language-agnostic and apply to Java, Python, Go, TypeScript, Vue, etc. They constrain behavior and format, not syntax; choose comment syntax per language convention. New or modified code comments must be written in Chinese.

## 1. Code Modification Scope

> In projects with git, run `git diff` and optimize only the changed parts; in projects without git, modify globally.

## 2. Author Tag

Only **newly added methods or classes** need an `@author` tag, and **hardcoding any fixed author is forbidden**. Resolve the author tag in this priority order:

1. **Explicit user specification**: Author given by the user in the current session or requirement (highest priority)
2. **Default author**: When the user says "default" or asks to use the default value, use `lvdaxianer@yeah.net`
3. **Existing project convention**: `@author` value used in existing code of the repo (dominant or most recently used)
4. **Git config**: `git config user.email` (or `user.name`)
5. **Ask to confirm**: When none of the above channels can determine it, **you must ask the user who to put as author and continue only after receiving an answer** — never fill one in on your own

> Existing methods or classes do not need their original `@author` changed.

## 3. Code Standards

### 3.1. Method Comment Standard

Every method must have a complete documentation comment, in the style native to the language.

> **Code examples**: See [references/method-comments.md](references/method-comments.md)

### 3.1.1. JSDoc Multi-Line Formatting Standard (Mandatory)

JSDoc must use multi-line format. `/**` and `*/` must each be on their own line; the method description and each `@` doc tag must each be on their own line. Never generate or keep single-line JSDoc, even if it contains all required tags.

### 3.2. Class Comment Standard

Every class must have a complete documentation comment.

> **Code examples**: See [references/class-comments.md](references/class-comments.md)

### 3.3. Conditional Branch Comment Standard

Every if-else branch must include a clear comment.

> **Code examples**: See [references/if-else-comments.md](references/if-else-comments.md)

**Note**: Prefer if-else over switch-case; if switch-case must be used, every case must have a default (or a default branch).

### 3.3.1. If-Else Branch Handling Standard (Mandatory)

> **Mandatory**: An if statement must cover all branches that need handling; an else branch must be written when it has clear handling logic. Else may be omitted only when it genuinely has no executable logic, needs no default/fallback value, and creates no risk of uninitialized values, null values, inconsistent state, resource leaks, or missing critical logs.

**Core principles**:
- When an if branch has corresponding error, default, fallback, state-setting, or logging handling, else must be written.
- If the if branch **sets a value**, else must set a **reasonable value**: initial, default, null/empty, alternative, or fallback value, etc.
- If an else branch has no real business meaning — only an empty block, duplicate comment, or placeholder statement — it may be omitted.
- This rule exists to ensure every branch path is handled properly and improve robustness.

> **Code examples (correct/wrong examples and reasonable-value table)**: See [references/if-else-pairing.md](references/if-else-pairing.md)

### 3.4. Code Comment Ratio Requirement

Comment lines should be about **60%** of total lines in a code file, and never below **40%** (40%–60% are all acceptable).

### 3.5. Method Length Limit

Each method must not exceed **20 lines**. Exceeding this requires immediate refactoring to extract complex logic into dedicated private methods.

**Refactoring principle**: Each method does one thing only, and its name clearly expresses that function.

### 3.6. Batch Processing Standard

> In scenarios where batch processing applies, processing one item at a time in a for loop is forbidden.

Advantages of batch processing:
- Fewer database/network round trips
- Higher system throughput
- Lower resource usage

> **Code examples (Java/Python/TypeScript)**: See [references/batch-processing.md](references/batch-processing.md)

### 3.7. No Remote Service or DB Calls Inside Loops

> Directly calling remote services or connecting to a database inside loop structures such as `for`, `map`, `forEach`, or `filter` is forbidden.

**Core harms**:
- **Performance collapse**: Remote calls form O(n) network overhead, with response time growing linearly with data size
- **Resource exhaustion**: Rapidly drains database connection pools, causing timeouts or crashes
- **Service avalanche**: Downstream services face massive concurrent requests, easily triggering rate limits or circuit breakers
- **Transaction risk**: DB operations inside loops can cause long transactions and lock contention

> **Code examples (correct/wrong and sliding-window batching)**: See [references/loop-remote-calls.md](references/loop-remote-calls.md)

**Correct approaches**:
1. **Batch APIs**: Provide batch query APIs such as `findAllById(ids)`, `getUsersByIds(ids)`
2. **In-memory operations**: Loops only do in-memory data transformation, aggregation, and other side-effect-free operations
3. **Async/batched chunks**: When batching is unavoidable, use a sliding window or concurrent batching (e.g. 100 items per batch)
4. **Cache warm-up**: Preload hot data into cache to reduce in-loop remote calls

**Exemption clause**: Reliability judgment for remote/DB calls inside loops is governed by `backend-reliability-guidelines` (across the five dimensions `Idempotency`, `Concurrency control`, `Transactions and consistency`, `Performance and scalability`, and `Background jobs and queues`). When that skill judges the pattern as passing, this rule is waived — but the exemption reason must still be documented in code or the OpenSpec change. When not covered by or failing that skill, this mandatory rule still applies.

### 3.8. Java Thread Pool Standards

> **Java only**: Using default/pre-defined pools (such as `Executors.newFixedThreadPool` / `ExecutorService` defaults, or `@Async` default pool) is forbidden; custom thread pools must be used.
> **Isolation requirement**: Different business domains must use different thread pools — multiple core business domains must never share one thread pool long-term.

#### 3.8.1. Thread Pool Definition Requirements

- Must define a meaningful `threadName` via a `ThreadFactory`
- Must use meaningful business log identifiers
- Thread pool name should reflect business purpose
- Different businesses must use separate pools to avoid resource contention causing queuing, timeouts, or avalanches
- Pool queue, rejection policy, and timeout control must match business throughput

> **Code examples (correct/wrong and naming table)**: See [references/thread-pool.md](references/thread-pool.md)

#### 3.8.2. Thread Holding Risk Standard (Mandatory)

> **Mandatory**: Thread pool tasks must not hold threads uncontrolled for long periods — avoid saturating the pool.

Behaviors requiring close review:
- Active waits: `Thread.sleep`, scheduled waits, retry backoff sleeps
- Polling status, blocking lock acquisition, blocking on async results (`Future.get` without timeout)
- Blocking IO, slow third-party API calls, long transactions, or long DB operations
- Synchronously calling HTTP, RPC, SDK, or other blocking remote services on worker threads

If business genuinely requires long thread holding, it must have a dedicated business thread pool, explicit timeout control, appropriate queue capacity, a rejection policy, and monitoring logs — and prefer task splitting, scheduled triggers, or async alternatives first. When synchronously calling HTTP, RPC, SDK, or other blocking remote services on threads, the dedicated pool must be isolated from the core request pool and other business pools, and configure connect timeout, read timeout, and overall call timeout together — otherwise a blocked downstream can exhaust core threads and block subsequent requests. Async non-blocking clients may use an event loop, but must provide equivalent evidence of concurrency limits and timeout control.

### 3.9. Null Safety Standard

> **Mandatory**: Directly returning `null` is forbidden — use the language's null-safe mechanisms.

**Core principles**:
- When a return value may not exist, declare explicitly with `Optional`, `T | undefined`, `T | None`, etc.
- Callers must handle absence, providing a default value or raising a clear exception
- Do not wrap method parameters in Optional — pass the object directly and handle inside the method

> **Code examples (Java/TypeScript/Python/Go standards and tables)**: See [references/null-safety.md](references/null-safety.md)

### 3.10. Function Parameter Count Limit

> **Mandatory**: Function parameter counts are strictly controlled — exceeding limits requires refactoring.

| Parameter Count | Handling |
|----------|----------|
| 1–3 | Pass directly — clear and concise |
| 4–5 | Use a config object / struct / dict |
| 6+ | **Must refactor**: split function or introduce a parameter class |

> **Code examples (per-language correct/wrong and parameter object principles)**: See [references/function-parameters.md](references/function-parameters.md)

### 3.11. Code Duplication Detection

> **Mandatory**: When identical or similar code appears multiple times, extract it into a shared method/function.

| Duplication Level | Requirement |
|----------|----------|
| Identical code block ≥ 3 places | **Must** extract into a shared method |
| Similar code block ≥ 2 places | **Should** extract, distinguishing differences via parameters |
| Similar structure, different logic | Consider template method pattern |

> **Code examples (extraction, template method, detection across languages)**: See [references/code-duplication.md](references/code-duplication.md)

### 3.12. Constants and Magic Numbers Standard

> **Mandatory**: Using magic numbers or magic strings directly is forbidden — define constants or enums.

**Magic number definition**: Numbers or strings appearing directly in code with unclear meaning.

**Constant definition principles**:
- Use `UPPER_SNAKE_CASE` naming (CamelCase acceptable in Go)
- Organize constants grouped by business domain
- Prefer enums for fixed option sets; use constants for single-value thresholds

> **Code examples (constant/enum examples, naming, organization)**: See [references/magic-numbers.md](references/magic-numbers.md)

### 3.13. Collection Initial Capacity Standard

> **Mandatory**: Specify a sensible initial capacity when creating collections to avoid unnecessary resizing.

**Resizing impact**:
- Every resize allocates a new backing array and copies old data
- Repeated resizes bring extra memory allocation and CPU cost
- HashMap capacity must account for `loadFactor` (default 0.75)

> **Code examples (per-language capacity rules, default table, sizing formula)**: See [references/collection-capacity.md](references/collection-capacity.md)

### 3.14. String Concatenation Standard

> **Mandatory**: Using `+` or `concat` to concatenate strings inside loops is forbidden — use StringBuilder/StringBuffer or the language's string-joining mechanism.

**Performance impact**:
- Strings are immutable; each concatenation creates a new object
- In-loop concatenation degrades performance to O(n²)
- Mass temporary objects increase GC pressure

> **Code examples (per-language correct/wrong, selection guide, benchmarks)**: See [references/string-concatenation.md](references/string-concatenation.md)

### 3.15. equals/hashCode Standard

> **Mandatory**: When overriding `equals` you **must** also override `hashCode`, otherwise Map/Set behavior breaks.

**Contract relationship**:
- Equal objects must have the same hash code
- Equal hash codes do not imply equal objects (hash collision)
- Multiple calls to hashCode must return the same value

> **Code examples (correct per-language implementations, IDE/Lombok, checklist)**: See [references/equals-hashcode.md](references/equals-hashcode.md)

## 4. Naming Standards

### 4.1. File Naming
- Class files use PascalCase, e.g. `UserService.java`, `UserService.ts`
- Vue component files use PascalCase or kebab-case, e.g. `UserCard.vue`
- Variables and methods use camelCase
- Config files use kebab-case
- Constants use UPPER_SNAKE_CASE
- Python files use snake_case, e.g. `user_service.py`

### 4.2. Variable Naming
- Boolean variables use `is`, `has`, `can`, `should` prefixes
- Collection variables use plural forms
- Avoid single-letter names (except loop variables)

### 4.3. Method Naming
- `get`/`set`: property access
- `find`/`search`: queries
- `create`/`update`/`delete`: create/update/delete operations
- `validate`/`check`: validation
- `handle`/`process`: processing logic

## 5. Security Standards

- Do not hardcode passwords, keys, or tokens
- Manage secrets via environment variables or a config center
- Never log sensitive information
- Validate all external input
- Use parameterized SQL queries
- Filter and sanitize against XSS

> **Deep reference**: This section lists only code-level red lines. The following belong to `backend-reliability-guidelines` and are not restated here:
>
> - Input validation type/length/enum/format/monetary precision/allowed-field whitelist (anti mass assignment) → `Validation`
> - Command injection / path traversal / SSRF / deserialization risks → `Security`
> - Secret manager enforcement, full enumeration of sensitive fields like government/bank card IDs → `Security`
> - Log redaction field list and implementation layers → `logging-boundaries`

## 6. Exception Handling Standards (Extended)

### 6.1. OAuth2 Auth Login Exception Logging Standard (Mandatory)

> **Applies to**: OAuth2, JWT, SSO, and similar authentication login flows.

**Mandatory**: In authentication/login flows, all exception conditions and every if branch that can cause authentication exit **must log at WARN level**.

| Scenario | Log Level | Example Message |
|------|----------|------|
| Token expired/invalid | WARN | `[OAuth2] Token invalid or expired, tokenId={}` |
| Signature verification failed | WARN | `[OAuth2] Token signature verification failed, error={}` |
| Missing credentials | WARN | `[OAuth2] Authentication info missing, missingField={}` |
| Insufficient permission / access denied | WARN | `[OAuth2] Insufficient permission, userId={}, requiredRole={}` |
| Auth service unavailable | WARN | `[OAuth2] Auth service call failed, error={}` |
| Token revoked | WARN | `[OAuth2] Token revoked, tokenId={}` |
| Third-party auth failed | WARN | `[OAuth2] Third-party auth failed, provider={}, error={}` |
| Session invalid/expired | WARN | `[OAuth2] Session invalid or expired, sessionId={}` |

> **Code examples**: See [references/oauth2-auth-logging.md](references/oauth2-auth-logging.md)

### 6.2. Exception Type Selection & Throwing Principles
- **RuntimeException / Error**: Programmer mistakes (logic bugs)
- **CheckedException / IOError**: External dependency failures (IO, network)
- **Custom exceptions**: Business errors

Throwing principles:
- Never catch and do nothing — log at minimum
- Never catch broad `Throwable` / `Exception` / `Error`
- Never throw exceptions inside a `finally` block

> **Code examples (Java/Go/TypeScript/Python)**: See [references/exception-handling.md](references/exception-handling.md)

**Exemption — global exception boundary**: Catching `Throwable`/`Exception`/`Error` is allowed in these scenarios as the **single** outermost fallback layer, provided it converts to a stable error contract before returning and never swallows silently:

- Spring `@ControllerAdvice` + `@ExceptionHandler(Exception.class)` global handler
- Node/Express `app.use((err, req, res, next) => …)` error-handling middleware
- Python FastAPI/Django `exception_handler` or global middleware
- Go `defer recover()` at the outermost HTTP handler boundary
- Outermost catch of MQ consumers, scheduled jobs, and thread pool tasks (to prevent thread death + route to dead-letter/retry records)

> Fields, status codes, redaction, and recoverability of stable error contracts are defined by `backend-reliability-guidelines`'s `Error handling` dimension and are not restated here.

## 7. Logging Standards

### 7.1. Unified HTTP Request Entry Audit Log Standard (Mandatory)

> **Applies to**: Controllers, Handlers, REST/GraphQL endpoints, and their unified request entries such as Gateway, Filter, Middleware, or AOP.

**Mandatory**: Every HTTP request must be covered by one unified entry audit mechanism. That mechanism logs request ID, start time, end time, total duration (ms), final result status, and traceId at INFO level. Controllers/Handlers only forward requests and must not duplicate request audit logs once covered.

| Audit Stage | Log Level | Required Content |
|----------|----------|----------------|
| Request start | INFO | Request ID, start time, HTTP method, path, traceId |
| Request end | INFO | Request ID, end time, total duration (`durationMs`), final result status, traceId |

If request/response details are necessary, log only uniformly redacted, length-capped safe snapshots; never dump unbounded bodies, passwords, tokens, cookies, or API keys raw.

> **Code examples**: See [references/logging.md](references/logging.md)

**Layering clarification — this rule constrains only the HTTP request layer**:
- It covers only the entry audit of "one HTTP request entering and leaving" (start/end/duration). "Do not duplicate" constrains **duplicate instrumentation at the same layer** (e.g. Filter logs start/end and Controller logs it again).
- Service/Domain business audit logs for **key business operations** (money, inventory, quota, permissions, publish, delete, bulk import, etc., with `actor / target / action / time / result`) are not constrained by this rule — they belong to `backend-reliability-guidelines`'s `Observability` dimension, and the two **must coexist**.
- Log levels, traceId propagation, MDC propagation, and redaction details are governed by `logging-boundaries` and not restated here.

### 7.2. Inter-Service Call Logging Standard (Mandatory)

> **Applies to**: HTTP/REST, gRPC, GraphQL, and other inter-service calls.

**Mandatory**: When calling other services, log call target, response status, and duration. Request params, headers, and response bodies may only be logged as uniformly redacted, length-capped safe snapshots.

| Call Stage | Log Level | Required Content |
|----------|----------|----------------|
| Request sent | DEBUG | Request URL, HTTP method, start time, Headers (redacted), safe request snapshot |
| Response received | DEBUG | Response status code, end time, response duration, controlled safe response snapshot |
| Call failed | WARN | Error message, exception stack trace, request context |

**Log format convention**:

```text
[ServiceCall] stage|serviceName|endpoint|statusCode|durationMs
[ServiceCall] stage|serviceName|endpoint|statusCode|durationMs|details(JSON)
```

> **Code examples (Java / TypeScript)**: See [references/service-call-logging.md](references/service-call-logging.md)

### 7.3. Log Levels
| Level | Usage Scenario |
|------|----------|
| ERROR | System-level errors needing immediate action |
| WARN | Potential issues that do not stop execution |
| INFO | Key milestones in business flows |
| DEBUG | Development and diagnostic details |

### 7.4. Log Format
```text
timestamp [thread-name] level class-name:line-number - message
```

### 7.5. Log Output Rules
- Never use direct output such as `System.out.println`, `print`, or `fmt.Println`
- Use placeholders for log arguments
- Log files must configure rotation policies
- **Always include a business tag**, format: `[BusinessTag] message content`

> **Code examples (business tag logs, common tag table, placeholders)**: See [references/logging.md](references/logging.md)

### 7.6. Third-Party API Call Logging Standard (Mandatory)

> **Applies to**: Calling external third-party HTTP/REST APIs, including GET, POST, PUT, DELETE, PATCH, etc.

**Mandatory**: For normal third-party calls, log call target, start time, end time, and duration at DEBUG. If method, URL, request params, necessary headers, or return values are logged, they may only be uniform, redacted, length-capped safe snapshots.

**Request parameter scope** (including but not limited to):
- URL path variables
- URL query strings / request params
- Request body
- Necessary headers (headers needed for integration debugging, reproduction, or tracing)

| Call Stage | Log Level | Required Content |
|----------|----------|----------------|
| Request sent | DEBUG | Request method, request URL, start time, necessary headers, safe request snapshot |
| Response received | DEBUG | Response status code, end time, duration, controlled safe response snapshot, return-value summary |
| Call exception | WARN | Exception message, request method, request URL, request param snapshot, necessary headers, response content (if any) |

> **Code examples**: See [references/third-party-api-logging.md](references/third-party-api-logging.md)

## 8. Database Standards

- Use parameterized queries — never concatenate strings into SQL
- Uppercase SQL keywords; every query must use LIMIT
- Keep transaction scopes as small as possible — avoid long transactions
- Avoid full-table scans; cap indexed columns (≤ 5)

> **Code examples (SQL queries, Git commit format)**: See [references/database-and-git.md](references/database-and-git.md)

> **Deep reference**: This section lists only code-level red lines. The following belong to `backend-reliability-guidelines` and are not restated here:
>
> - Transaction boundaries excluding slow external calls, legal state-machine transitions, compensation paths → `Transactions and consistency`
> - Migration lock-table assessment, large backfills, rollout coexistence compatibility, soft-delete strategy, data repair audit → `Database and migrations`
> - Optimistic/pessimistic locking, CAS, version columns, ordered workers, etc. → `Concurrency control`
> - Idempotency key design and dedup records → `Idempotency`

## 9. RESTful API Design Standard (Mandatory)

> **Mandatory**: Public HTTP endpoints written in backend code must follow RESTful conventions — paths express resources, HTTP methods express actions.

### 9.1. Resource Naming and Paths

- URLs must use **plural nouns** for resources, lowercase, hyphenated multi-word names like `/users`, `/order-items`
- **No verbs in URLs** — actions are expressed by HTTP methods. RPC-style paths like `/getUser`, `/user/create`, `/deleteOrder` are forbidden
- Resource identifiers (like `id`) **must be in the path**, e.g. `GET /users/{id}`, `DELETE /orders/{orderId}` — never pass resource identifiers via query (`?id=1`) or body
- Hierarchical relationships use nested paths like `GET /users/{userId}/orders`; nesting should not exceed two levels

### 9.2. HTTP Method Semantics

| Method | Semantics | Constraints |
|------|------|------|
| GET | Query single resource or collection | Side-effect free; body forbidden |
| POST | Create resource | Resource data in body |
| PUT | Full update of resource | Identifier in path, full resource data in body |
| PATCH | Partial update of resource | Identifier in path, changed fields in body |
| DELETE | Delete resource | Identifier in path; body forbidden |

### 9.3. Parameter Placement Rules

- **Path parameters (path)**: Resource identifiers like `id`, `userId`, `orderId`
- **Query parameters (query params)**: Metadata such as pagination (`pageNum`/`pageSize`, consistent with project convention), sorting (`sort`), filtering, and keyword search **must be passed as query params** — never in body
- **Request body (body)**: Carries only resource data for POST/PUT/PATCH — must not mix in pagination, sorting, or other metadata

### 9.4. Exceptions

Deviation is allowed only **when unavoidable**, and the rationale must be documented in the API docs:

- When query conditions are too many/long (exceeding URL length limits) or contain array/nested structures that cannot reasonably fit in query params, allow `POST /resources/search` with conditions in body.
- When batch operations (like batch delete) carry many resource identifiers, allow `POST /resources/batch-delete` with the ID list in body.
- Exceptions outside GET/DELETE must still preserve method semantics (never use GET for writes).

> **Code examples (Spring Boot / Express correct and wrong)**: See [references/restful-api-design.md](references/restful-api-design.md)

## 12. Code Complexity Limits

| Type | Limit |
|------|------|
| Regular class / module | ≤ 350 lines |
| Controller / Handler | ≤ 100 lines |
| Service / Service layer | ≤ 300 lines |
| Single file | ≤ 350 lines |
| Method / function lines | ≤ 20 lines |
| Method cyclomatic complexity | ≤ 10 |

### 12.1. Strategy Pattern Instead of Multiple Equality if Branches

> **Mandatory**: When code contains multiple `if` branches using **equality checks** (e.g. `if (type == "A")`, `if (status === 1)`), the **strategy pattern** must be used instead.

**Core principles**:
- Multi-branch equality if-else raises complexity and hurts maintainability
- Strategy pattern encapsulates each branch into a dedicated strategy class (single responsibility)
- Adding a branch only requires adding a strategy class without editing existing code (open/closed principle)

> **Code examples (correct/wrong, applicability table, implementation options)**: See [references/strategy-pattern.md](references/strategy-pattern.md)

## 13. Code Review Checklist

> **Mandatory**: All items below are mandatory — the AI must check and report each item during review; **failing any single item makes the overall review result FAIL.**
>
> **Scope confirmation**: Before every code review, confirm the review scope with the user (all files / specific files / changed parts only).

### 13.1. Comments and Documentation (Mandatory)

- [✅/❌/N/A] **Author tag**: `@author` on **newly added** methods/classes resolved in the order in §2 (user-specified → default `lvdaxianer@yeah.net` → project convention → git config → ask user); hardcoding forbidden (existing methods/classes need no change)
- [✅/❌/N/A] **Method comments**: All methods have complete comments (`@param`, `@return`, `@author`, `@date` or language equivalent)
- [✅/❌/N/A] **JSDoc formatting**: Multi-line JSDoc with `/**`, `*/`, description, and each `@` tag on its own line; no single-line JSDoc
- [✅/❌/N/A] **Class comments**: All classes have Javadoc-style doc comments
- [✅/❌/N/A] **Branch comments**: All if-else branches have explanatory condition comments
- [✅/❌/N/A] **Comment ratio**: Comment lines are about **60%** of total lines, never below **40%** (40%–60% acceptable)

### 13.2. Code Quality (Mandatory)

- [✅/❌/N/A] **Method length**: Each method ≤ **20 lines**
- [✅/❌/N/A] **Single responsibility**: Each method does one thing only; doing multiple things requires splitting
- [✅/❌/N/A] **Class line limit**: Each class ≤ **350 lines**; exceeding requires splitting
- [✅/❌/N/A] **File line limit**: Each file ≤ **350 lines**; exceeding requires splitting
- [✅/❌/N/A] **Naming rules**: camelCase for variables/methods, UPPER_SNAKE_CASE for constants
- [✅/❌/N/A] **No hardcoding**: No hardcoded passwords, keys, tokens, or magic numbers
- [✅/❌/N/A] **Boolean naming**: Booleans use `is`, `has`, `can`, `should` prefixes
- [✅/❌/N/A] **Strategy pattern**: **4+** equality-check if branches must use strategy pattern instead
- [✅/❌/N/A] **Null safety**: No direct `null` returns — use `Optional`/`T | undefined`/`T | None` etc.
- [✅/❌/N/A] **Parameter count**: ≤3 params direct, 4–5 in a config object, 6+ must refactor
- [✅/❌/N/A] **Code duplication**: Identical blocks in ≥3 places extracted; similar blocks in ≥2 places considered for extraction
- [✅/❌/N/A] **Magic numbers**: No direct magic numbers/strings — define constants or enums
- [✅/❌/N/A] **Collection capacity**: Collections created with sensible initial capacity
- [✅/❌/N/A] **String concatenation**: No `+` concatenation in loops — use StringBuilder/join etc.
- [✅/❌/N/A] **equals/hashCode**: Overriding equals also overrides hashCode consistently
- [✅/❌/N/A] **No unused imports**: Every import is used; no redundant imports
- [✅/❌/N/A] **No unused variables**: All local and member variables are used; no redundant declarations

### 13.3. Batch Processing (Mandatory)

- [✅/❌/N/A] **No item-by-item for loops**: Where batch APIs apply (`saveAll()`, `findAllById()`), batch APIs are used instead of per-item loops
- [✅/❌/N/A] **Batch queries**: Multiple DB queries combined into batch queries
- [✅/❌/N/A] **No remote/DB calls in loops**: Never call remote services or DB directly inside `for`, `map`, `forEach`, `filter` loops

### 13.4. Java Thread Pools (Mandatory, Java Only)

- [✅/❌/N/A] **Custom thread pools**: No default `ExecutorService`/`Executors` or default `@Async` pools — custom pools required
- [✅/❌/N/A] **Meaningful names**: Pool defines a meaningful `threadName` (e.g. `user-handler-%d`)
- [✅/❌/N/A] **Thread logs**: Pool tasks log business context including start/success/failure status
- [✅/❌/N/A] **Pool isolation**: Different businesses use different pools — core businesses never share one pool long-term
- [✅/❌/N/A] **Thread holding risk**: Tasks never hold threads uncontrolled for long; sleep, polling, blocking waits, or slow external calls have timeout, bounded queue, and rejection policy to avoid pool exhaustion
- [✅/❌/N/A] **Sync HTTP call isolation**: Synchronous HTTP/RPC/SDK/blocking remote calls on threads use a dedicated pool isolated from core request and other business pools
- [✅/❌/N/A] **Remote timeout bounds**: Sync blocking remote calls configure connect, read, and overall call timeouts, with a bounded queue and explicit rejection policy

### 13.5. Logging Standards (Mandatory)

- [✅/❌/N/A] **Business tag**: All logs carry a business tag formatted `[BusinessTag] message`
- [✅/❌/N/A] **Placeholders**: Logs use `{}` or `%s` placeholders — never string concatenation
- [✅/❌/N/A] **No direct stdout**: Never use `System.out.println`, `print`, `fmt.Println`
- [✅/❌/N/A] **No sensitive data**: Never log passwords, keys, tokens, or other secrets
- [✅/❌/N/A] **Unified entry audit**: Controller/Handler requests covered by unified entry (Gateway, Filter, Middleware, AOP) logging request ID, start/end time, duration, result status, and traceId at INFO
- [✅/❌/N/A] **Endpoint log deduplication**: When unified entry audits requests, Controllers/Handlers do not re-log start, end, and duration

### 13.6. Exception Handling (Mandatory)

- [✅/❌/N/A] **Specific exceptions**: Catch specific types — no `Throwable`/`Exception` catch (global boundary exemption in §6.2 applies)
- [✅/❌/N/A] **Exception chain**: Rethrown/wrapped exceptions preserve the original cause
- [✅/❌/N/A] **Logging on catch**: Exceptions are at least logged when caught — never silently swallowed
- [✅/❌/N/A] **Global fallback stable contract**: Global handlers (`@ControllerAdvice`, error middleware, `recover()`, outermost MQ/job catch) convert to the stable error contract defined by `backend-reliability-guidelines`

### 13.6.1. OAuth2 Auth Login Logging (Mandatory)

- [✅/❌/N/A] **Auth exception WARN**: OAuth2/JWT auth flows log WARN on token expired, invalid, bad signature, insufficient permission, etc.
- [✅/❌/N/A] **Auth exit branch logs**: Every if branch that can exit authentication has complete WARN logs
- [✅/❌/N/A] **Auth log context**: Auth logs include sufficient context (tokenId, userId, error, expiry time, etc.)

### 13.6.2. Inter-Service Call Logging (Mandatory)

- [✅/❌/N/A] **Request param logs**: Outbound service calls log URL, method, headers, params/request body at DEBUG
- [✅/❌/N/A] **Response logs**: Log response status, duration, and response body at DEBUG
- [✅/❌/N/A] **Error logs**: On call failure log error message, stack trace, and request context at WARN
- [✅/❌/N/A] **Redaction**: Token, Password, CreditCard, and other sensitive fields in logs are redacted

### 13.6.3. Third-Party API Call Logging (Mandatory)

- [✅/❌/N/A] **Complete request info**: Third-party calls log method, URL, params (body, params, path), and necessary headers at DEBUG
- [✅/❌/N/A] **Call duration**: Normal third-party calls log target, start time, end time, and duration at DEBUG
- [✅/❌/N/A] **Return value**: DEBUG logs response status, duration, controlled safe response snapshot, and return summary
- [✅/❌/N/A] **Exception records**: Failures log exception message, method, URL, param snapshot, necessary headers, and response content (if any) at WARN

### 13.7. Database Standards (Mandatory)

- [✅/❌/N/A] **Parameterized queries**: Parameterized queries only — no string-concatenated SQL
- [✅/❌/N/A] **LIMIT**: All queries use LIMIT
- [✅/❌/N/A] **Transaction scope**: Keep transaction scope as small as possible; avoid long transactions

### 13.8. Security Standards (Mandatory)

- [✅/❌/N/A] **Input validation**: All external input validated
- [✅/❌/N/A] **SQL injection**: Parameterized queries prevent injection
- [✅/❌/N/A] **XSS**: User input filtered or escaped

### 13.9. If-Else Branch Handling Standard (Mandatory)

- [✅/❌/N/A] **Else necessity**: If statements cover all branches needing handling; else omitted only when it has no real logic and no risk
- [✅/❌/N/A] **Reasonable value**: When if sets a value, else sets a reasonable value (initial, default, empty/null, alternative, fallback)

### 13.10. Unused Imports and Variables Cleanup (Mandatory)

- [✅/❌/N/A] **No unused imports**: Every import statement is used; no redundant imports exist
- [✅/❌/N/A] **No unused variables**: All local and member variables are used; no redundant declarations

> **Code examples (correct/wrong)**: See [references/unused-imports-variables.md](references/unused-imports-variables.md)

### 13.11. RESTful API Design Standard (Mandatory)

- [✅/❌/N/A] **Resource naming**: URLs use plural nouns without verbs — no RPC-style `/getUser` or `/create`
- [✅/❌/N/A] **Path params**: Resource IDs in path (`/users/{id}`), not query or body
- [✅/❌/N/A] **Query params**: Pagination, sorting, filtering metadata via query params, not mixed into body
- [✅/❌/N/A] **Method semantics**: GET side-effect free with no body, POST create, PUT full update, PATCH partial update, DELETE delete
- [✅/❌/N/A] **Body limits**: Body carries only POST/PUT/PATCH resource data; non-RESTful exceptions (like `POST /resources/search`) document their rationale

---

### Review Report Format

When performing code review, output in this format, giving a clear result for every item (write the report in the user's language — English by default):

```text
## Code Review Report

### Review Scope
[User-confirmed review scope: all files / specific files / changed parts only]

### 13.1 Comments and Documentation
- [✅/❌/N/A] Author tag: newly added methods/classes resolve `@author` per §2 (no hardcoding; ask user when undetermined)
- [✅/❌/N/A] Method comments: details
- [✅/❌/N/A] Class comments: details
- [✅/❌/N/A] Branch comments: details
- [✅/❌/N/A] Comment ratio: details (~60%, minimum 40%, 40%–60% acceptable)

### 13.2 Code Quality
- [✅/❌/N/A] Method length: details
- [✅/❌/N/A] Single responsibility: details
- [✅/❌/N/A] Class line limit: details (≤ 350 lines)
- [✅/❌/N/A] File line limit: details (≤ 350 lines)
- [✅/❌/N/A] Naming rules: details
- [✅/❌/N/A] No hardcoding: details
- [✅/❌/N/A] Boolean naming: details
- [✅/❌/N/A] Strategy pattern: details (4+ equality if branches using strategy pattern?)
- [✅/❌/N/A] Null safety: details (null-safe return mechanism used?)
- [✅/❌/N/A] Parameter count: details (any param count over limit?)
- [✅/❌/N/A] Code duplication: details (unextracted duplicate code?)
- [✅/❌/N/A] Magic numbers: details (magic numbers without constants?)
- [✅/❌/N/A] Collection capacity: details (initial capacity specified?)
- [✅/❌/N/A] String concatenation: details (proper concatenation inside loops?)
- [✅/❌/N/A] equals/hashCode: details (both overridden?)

### 13.9 If-Else Branch Handling
- [✅/❌/N/A] Else necessity: details
- [✅/❌/N/A] Reasonable value setting: details

### Overall Result
[PASS / FAIL]

### Issues to Fix
1. ...
2. ...
```

**Failing any single check makes the overall review result FAIL.**
