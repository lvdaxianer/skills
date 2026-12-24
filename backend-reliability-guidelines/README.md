# backend-reliability-guidelines

[English](./README.md) | [简体中文](./README.zh-CN.md)

System-level **backend reliability** standards for implementation and review — covering APIs, services, controllers, jobs, queues, webhooks, migrations, configuration, and everything backend behavior must survive under duplicate requests, retries, partial failure, wrong config, or production debugging pressure.

## What It Covers

- **Two modes**: `implementation mode` (build with reliability gates in mind) and `review mode` (prioritized findings in three buckets: `Must Fix`, `Should Fix`, `Nice to Have`).
- **Core reliability dimensions**: Idempotency, transactions and consistency, concurrency control, database and migrations, validation and mass-assignment prevention, authorization, stable public error contracts, business audit (`actor / target / action / time / result`), and observability (delegated to `logging-boundaries`).
- **Stable error & trace contract**: External errors return machine-readable `errorCode`, clear Chinese user-facing `message`, and `traceId` — never stack traces, SQL, or raw upstream bodies.
- **Production runtime lifecycle**: Graceful shutdown, health/readiness/liveness checks, overload protection, backoff, cache failure modes, clock/time handling, deployment compatibility, release safety and feature flags, backup/disaster recovery, multi-tenant isolation, rate limiting/abuse protection, secrets rotation, and capacity planning.
- **Import & batch ingest**: Bounded parsing and batch ingestion rules.

## Files

- [`SKILL.md`](./SKILL.md) — rules, modes, conflict resolution meta-rule, and backend non-negotiables.
- [`references/backend-checklist.md`](./references/backend-checklist.md) — full dimension-by-dimension checklist.
- `agents/` — agent interface metadata.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/backend-reliability-guidelines`). Load during backend implementation or backend review; domain authority outranks code-style-only rules in `code-review-spec`.

## Related Skills

- [`code-review-spec`](../code-review-spec/README.md) — code-level red lines that defer reliability domains to this skill.
- [`logging-boundaries`](../logging-boundaries/README.md) — log levels, traceId, MDC, and redaction authority.
- [`rest-api-documentation`](../rest-api-documentation/README.md) — documents the error contracts and idempotency headers defined here.
