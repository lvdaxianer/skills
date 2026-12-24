# Fixed Architecture Reference

This reference defines fixed engineering boundaries for product implementation. Specific reliability, interaction, logging, and code-quality rules are owned by their authoritative skills — this file only specifies how to place them into one reusable structure.

## Project Layout

```text
project/
├── frontend/
│   ├── src/
│   │   ├── main.ts           # Single application entry
│   │   ├── app/              # Root App component, global providers, error boundary
│   │   ├── layouts/          # Page shells, no business requests
│   │   ├── router/           # Route definitions, guards, and permission redirects
│   │   ├── views/            # Pages grouped by business module
│   │   │   └── <module>/
│   │   │       ├── <Page>.vue
│   │   │       ├── components/ # Page-specific components
│   │   │       └── __tests__/  # Page behavior tests
│   │   ├── components/       # Cross-page shared UI components
│   │   │   ├── base/         # Base UI primitives
│   │   │   ├── business/     # Cross-page business components
│   │   │   └── feedback/     # Loading, Empty, Error, Retry, etc.
│   │   ├── stores/           # Pinia cross-page state, named by business domain
│   │   ├── composables/      # Reusable interaction and async logic
│   │   ├── api/              # API clients, named by business domain
│   │   │   ├── http.ts       # Request infrastructure and error normalization
│   │   │   └── mocks/        # Swappable Mock Adapters
│   │   ├── types/            # API DTOs, page models, and shared types
│   │   ├── utils/            # General utilities with no business side effects
│   │   ├── styles/           # SCSS tokens, global styles, and Tailwind entry
│   │   ├── assets/           # Vite-processed assets
│   │   └── test/             # Test setup and shared fixtures
│   ├── public/               # Static files not processed by the build
│   └── tests/e2e/            # Cross-page end-to-end tests
└── backend/
    ├── src/main/java/.../
    │   ├── interfaces/       # Controllers, Request/Response DTOs
    │   ├── application/      # Use cases, transaction boundaries, permission coordination
    │   ├── domain/           # Business rules, entities, value objects, Repository interfaces
    │   └── infrastructure/   # MyBatis-Plus, H2/MySQL, external service adapters
    ├── src/main/resources/
    │   ├── application.yml
    │   ├── application-dev.yml
    │   ├── application-test.yml
    │   ├── application-mysql.yml
    │   └── db/migration/
    └── src/test/
```

If an existing project's directories differ, preserve its stable conventions first — but keep the same dependency directions and responsibility boundaries.

New projects MUST use the directories above; existing projects fill in boundaries incrementally only where a new capability touches them. Group pages in `views/<module>/`, keep page-specific components in the page directory, and put cross-page stably reused components in shared `components/`. API clients, stores, and types stay in their respective technical directories, split into files named by business domain.

## Dependency Direction

```text
interfaces → application → domain
infrastructure → application/domain ports
```

Frontend dependency direction:

```text
router → views
views → components / composables / stores
stores / composables → api
api → transport / mock adapter
```

Components never make backend requests directly; pages never assemble request details or import mocks directly. Mocks exist only as swappable adapters of an API Client. Tests for pages, components, stores, composables, and API clients sit next to source; end-to-end tests all live in `frontend/tests/e2e/`.

- Controllers only convert protocols and invoke use cases — never hold business rules.
- Application Services orchestrate a single business use case and define transaction boundaries.
- Domain never depends on Spring, MyBatis-Plus, or HTTP frameworks; even simple CRUD keeps at least a Repository interface boundary.
- Infrastructure implements Repository, external service, and config adapters.
- Keep API DTO, Persistence Model, and Domain Model separate; never return an ORM Entity directly as an API response.

## Persistence Replacement Boundary

```java
public interface DemoRepository {
    Optional<Product> findById(ProductId id);

    Product save(Product product);
}
```

The interface example expresses only capabilities the business needs. MyBatis-Plus Mappers, DOs, pagination objects, and database exceptions may appear only inside Infrastructure; Application and Domain must never receive those types.

## Database Constraints

- Run projects on H2 by default, with test data created explicitly via migrations and seeds.
- Provide a separate Profile when MySQL compatibility is needed; do not rely on H2-specific syntax or implicit type conversions.
- Migration scripts must be reviewable, repeatable, and consider short-term coexistence of old and new code.
- List queries must have explicit pagination, stable ordering, and an upper limit.
- Multi-table writes, state transitions, and consistency-critical operations must have transaction boundaries defined by the Application layer.
- ID, time, status, and soft-delete policies are made explicit by the business module — ORM default behavior must not become an implicit contract.

## Frontend Reuse Boundaries

- Pages only compose page structure and task paths.
- Components receive only the minimal stable identifier needed to complete a task; fetch full data from a store or query layer when needed.
- Pinia holds cross-page shared state; local inputs, dialog open state, and transient loading stay in components or composables.
- API Client handles base URL, traceId, error structure, and request cancellation centrally.
- Tailwind handles layout, spacing, and standard variants; SCSS handles theme tokens, complex local styles, and genuinely necessary animations.
- Prefer the project's existing component library for UI primitives; compose or add custom components only when no suitable capability exists.

## Explicitly Not Introduced by Default

Projects do not introduce microservices, message queues, Redis, Kubernetes, real payments, or real OAuth by default. When such capabilities must be demonstrated, establish ports and failure boundaries first, then use swappable Adapters.
