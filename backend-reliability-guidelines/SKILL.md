---
name: backend-reliability-guidelines
description: "Use for backend implementation and backend review: APIs, services, controllers, jobs, queues, webhooks, migrations, configuration, validation, authorization, idempotency, transactions, concurrency, error handling, observability, security, performance, testing, runtime lifecycle (graceful shutdown, health checks, overload protection, backoff, cache failure modes, clock and time handling, deployment compatibility), release safety and feature flags, backup and disaster recovery, multi-tenant isolation, rate limiting and abuse protection, secrets rotation, capacity planning, and backend behavior that must stay correct under duplicate requests, retries, partial failure, wrong environment config, or production debugging pressure."
---

# Backend Reliability Guidelines

Use this skill to make backend behavior safe, recoverable, observable, and
consistent under production failure modes. This skill complements framework and
code-review skills: it focuses on reliability, data correctness, permission
boundaries, environment safety, operational recovery, and runtime lifecycle
behavior such as graceful shutdown, overload protection, and degradation.

## Skill Conflict Resolution (Meta-Rule)

This skill must not contradict `code-review-spec`, `frontend-interaction-guidelines`,
`logging-boundaries`, or `ddd`. If a literal conflict appears, defer to the
authoritative skill for that domain and do not restate its rules here.

| Domain | Authoritative skill |
|--------|---------------------|
| Backend reliability (idempotency, transactions, concurrency, migrations, env isolation, fail-fast, business audit) | **this skill** |
| Code-level red lines (comments, naming, method length, null safety, params, duplication, magic numbers) | `code-review-spec` |
| Frontend interaction (debounce, optimistic UI, state consistency, destructive action confirmation) | `frontend-interaction-guidelines` |
| Production logging discipline (levels, traceId, masking, MDC propagation, Actuator hot-toggle) | `logging-boundaries` |
| DDD strategic/tactical design (aggregates, domain events, repository boundaries, four-layer architecture) | `ddd` |

When this skill's rules touch another domain, cite the authoritative skill
rather than duplicating its detail.

## Required Reference

Read `backend-reliability-guidelines/references/backend-checklist.md` before substantive backend
implementation or review decisions.

If the reference cannot be read, stop and report that backend reliability
guidelines are unavailable.

## Mode Selection

### Implementation mode

Use implementation mode when building or changing backend behavior.

1. Identify the backend surface: API endpoint, service method, controller, job,
   queue consumer, webhook handler, migration, configuration, or integration.
2. Identify the business action and high-risk effects: create, update, delete,
   publish, pay, refund, import, export, allocate inventory, change quota,
   change permissions, send notifications, or synchronize external state.
3. Read the checklist reference and apply the relevant dimensions.
4. Define the backend contract before finalizing behavior: inputs, outputs,
   stable errors, authorization boundary, idempotency strategy, transaction
   boundary, concurrency protection, configuration environment, observability,
   and recovery path.
5. Preserve or create consistent backend patterns for shared errors, validation,
   authorization, configuration, retries, audit logging, and job recovery across
   services.
6. Verify with realistic duplicate-request, retry, unauthorized, invalid-input,
   concurrent-write, external-failure, migration, configuration, and recovery
   scenarios when applicable.

### Review mode

Use Review mode when auditing existing backend behavior.

1. Identify the backend surface, caller, data touched, and business consequence.
2. Read the checklist reference and inspect the relevant dimensions.
3. Prioritize findings by production impact, data integrity risk, security risk,
   and recovery difficulty.
4. Report findings with this severity grouping:
   - `Must Fix`: Causes unauthorized access, data loss, duplicate payment or
     duplicate core data, production configuration risk, sensitive data leak,
     unrecoverable failure, or broken core flow.
   - `Should Fix`: Clearly harms idempotency, transaction safety, concurrency
     safety, validation, stable errors, observability, retry behavior, migration
     safety, or test confidence.
   - `Nice to Have`: Improves performance, maintainability, naming, diagnostics,
     developer experience, or operational polish.

## Stable Public Error Contract and Request Trace Context

Every externally visible backend error MUST have a stable, caller-safe
contract. The public response MUST contain a machine-readable `errorCode`, a
clear Chinese `message`, and the request `traceId`; an optional `details`
field MUST contain only explicitly safe, structured data.

- Define error types as a centralized enum or equivalent registry. At minimum,
  distinguish validation, authentication, authorization, not-found, conflict
  or idempotency, rate-limit, upstream failure, and unexpected internal errors.
  Each type MUST map to a stable error code, appropriate HTTP status, and a
  default Chinese message.
- A global exception handler MUST map known exceptions to that contract. It MUST
  never expose framework text such as `HttpServerErrorException`, exception
  class names, stack traces, database schema details, or raw upstream responses
  as the public message.
- The response MUST be safe for frontend display and branching. The original
  exception object, message, and stack are for internal diagnostics only; they
  MUST be recorded through the logging boundary after sensitive data is
  redacted, never copied directly into the public response.
- At the request boundary, accept an upstream trace ID only after validating its
  format and length; otherwise generate a new trace ID. Store it in the
  request context (Java/Spring: MDC backed by a ThreadLocal-compatible
  implementation), return the same value in the error response, and clear it in
  a `finally` block.
- Async work, thread pools, scheduled tasks, queue consumers, and RPC calls MUST
  propagate the request context explicitly and MUST clear worker context before
  the worker is reused. Do not rely on raw `ThreadLocal` inheritance for pooled
  threads; use the language/framework context-propagation mechanism.
- Error mapping, trace ID response, original-stack logging, context propagation,
  and worker cleanup MUST have focused tests. Tests MUST verify that one request's
  trace ID cannot appear in another request's response or log context.

The production logging details are governed by `logging-boundaries`; this
section defines the backend contract and recovery boundary, not log formatting.

## Import Parsing and Bounded Batch Ingestion

Import flows that parse external files, payloads, or messages and persist the
results MUST use a bounded batch-ingestion pipeline. Parsing MUST NOT write one
database row at a time directly from the parse loop.

- Separate parsing and validation from persistence. Parsed records MUST first
  enter a bounded buffer, queue, or staging area; the buffer MUST apply
  backpressure, pause, reject, or otherwise slow producers when it is full.
- Use a configurable batch window and a maximum `batchSize`. Flush when the
  window expires OR the batch reaches `batchSize`, whichever happens first.
  The window MUST be bounded and observable; a fixed blocking `sleep` is not a
  substitute for a scheduler, queue, or batch coordinator.
- Bound the buffer capacity, batch size, request duration, and transaction
  duration. Unbounded memory accumulation and one-shot full-file database
  commits are prohibited. Large imports SHOULD run as recoverable background
  work rather than blocking an interactive request.
- Each batch MUST have an explicit transaction boundary and a durable status.
  Commit progress only after the database confirms success; a failed batch MUST
  retain its input range, failure reason, retry count, and recovery or dead-letter
  path. One failed batch MUST NOT silently discard other batches.
- Import retries, job recovery, and duplicate message delivery MUST be safe.
  Use an import task ID, business unique key, idempotency key, or deduplication
  record so a batch cannot create duplicate rows after a retry.
- Batch processing MUST expose progress and a recoverable terminal state:
  queued, processing, completed, partially failed, failed, or cancelled. Tests
  MUST cover window/size flush behavior, batch transaction failure, retry,
  duplicate input, backpressure, and resume-from-failure behavior.

## Non-Negotiable Backend Rules

- Every data-changing API, service, job, webhook, and batch action must define
  authentication and authorization boundaries.
- Server-side validation is required for all client-controlled input. Frontend
  validation is user experience, not a trust boundary.
- Backend configuration must be separated by environment, for example
  `application-dev.properties`, `application-test.properties`,
  `application-staging.properties`, and `application-prod.properties` where this
  pattern applies.
- Production configuration must fail fast when required production config or
  secrets are missing; it must not silently fall back to development defaults.
- Secrets must not be committed in environment config files. Use secret
  managers, environment variables, or deployment-provided secret injection.
- Local, development, and test configuration must never point to production
  databases, queues, buckets, payment, email, SMS, webhook, or paid external
  service endpoints.
- Data-changing operations that may be retried or repeated must have backend
  idempotency. Frontend debounce, disabled buttons, or optimistic UI state do
  not replace backend idempotency.
- Money, inventory, quota, permissions, publication, deletion, and batch import
  flows must define transaction boundaries, concurrency protection, and recovery
  behavior.
- Background jobs, queue consumers, and webhook handlers must tolerate duplicate
  delivery, retry safely, and leave a recoverable failure record.
- Errors must be stable for callers, useful for recovery, and safe from leaking
  stack traces, internal schema, secrets, or sensitive data.
- Logs and metrics must let operators trace a production issue without exposing
  passwords, tokens, keys, full identity numbers, or payment details.
- Database migrations must account for production data volume, compatibility
  with currently deployed code, rollback or repair paths, and online safety.
