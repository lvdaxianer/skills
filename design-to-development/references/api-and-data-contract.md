# API and Data Contract Reference

This reference defines how a project stays frontend/backend-swappable, integratable, and reusable; full field requirements for public API docs are governed by `rest-api-documentation`.

## API Baseline

- Default base path is `/api/v1`, unless an existing project already has a stable versioning convention.
- Paths express resources; query parameters express pagination, sorting, and filtering; request bodies carry resource data only.
- Keep Request DTO, Response DTO, Domain Model, and Persistence Model separate.
- Return a consistent envelope with business code, human-readable message, data or error details, and traceId. Errors never leak stack traces, SQL, table names, keys, or sensitive data.
- Every endpoint states its caller, permissions, input constraints, success response, failure responses, pagination, and idempotency requirements.

## Lists and Async States

Lists must have explicit pagination, stable ordering, and bounded query size. List items need stable IDs; if progress or intermediate status is shown, update changed items by ID rather than refetching and replacing the entire page on every progress tick.

On search, filter, and tab switches, use a request sequence number or `AbortController` to cancel/ignore stale requests. Slow tasks return a traceable task ID and status rather than relying on transient frontend in-memory state.

## Write Operation Contracts

For save, delete, publish, batch processing, and other data mutations, define:
- Server-side validation and allowed-field whitelisting
- Authentication, resource permissions, and tenant boundaries
- Outcome of repeated requests, idempotency keys, or unique constraints
- Transaction boundaries and state transitions
- Concurrency protection, such as version numbers, conditional updates, or unique constraints
- Failure recovery, retry, and the user's next step

Frontend debounce, button `disabled`, and loading states cannot substitute for backend idempotency.

## Data Access Boundary

```text
Use Case → Repository Port → Persistence Adapter → Mapper/Database
```

- Repository Ports express only queries and writes the business needs.
- Persistence Adapters convert between Domain and database models.
- Mappers, pagination objects, SQL, database exceptions, and ORM annotations must never leak into Domain/Application.
- Mock Adapters and MyBatis-Plus Adapters obey the same Port so the frontend is never locked to temporary data shapes.

## Migrations and Environments

- H2 is the default local project runtime; test config is separated from dev config.
- MySQL uses its own Profile; dev/test configs must never point to production services.
- Migration scripts are reviewable and repeatable, considering data volume, indexes, locks, and old-code compatibility.
- When environment variables are needed, sync `.env.example` or backend config docs — never commit real secrets.

## API Documentation Gate

When public Controllers/APIs exist, maintain a `Controller/route → business module → apis/<module>.md` mapping. Maintain one document per business module. Every endpoint must cover purpose, permissions, Method/URL, params, request body, headers/cookies, success response, failure response, and runnable examples.
