# Quality Gates and Delivery Reference

Use this reference to collect evidence before delivery. Specific rules remain governed by each domain skill's canonical file.

## Mandatory Gates

### Startup Environment Preflight

- [ ] Read `references/environment-preflight.md`
- [ ] `java` and `javac` exist and both report major version 21
- [ ] `JAVA_HOME` points to the same complete JDK 21 and resolved command paths are checked
- [ ] If JDK was missing, installed directly via a trusted platform package manager without uninstalling existing JDKs
- [ ] No unknown remote install scripts run; stopped subsequent work on install failure or version mismatch

### Requirements and Design

- [ ] Input is a text requirement or design image, and the other input type is not required as a precondition
- [ ] Used `superpowers:brainstorming`
- [ ] Confirmed pages, flows, data, permissions, states, and acceptance criteria
- [ ] Recorded inferences and items to confirm from design images or requirements
- [ ] Implementation started only after user confirmed the design

### Architecture and Reuse

- [ ] Fixed frontend and backend tech stacks used
- [ ] Clear frontend/backend directory and module boundaries
- [ ] Separation of Controller, Application, Domain, and Infrastructure responsibilities
- [ ] Repository Port has no dependency on MyBatis-Plus
- [ ] DTO, Domain Model, and Persistence Model are not mixed
- [ ] Reused existing components, stores, API clients, and test facilities first

### TDD

- [ ] Every behavior task has a focused test that failed first
- [ ] RED failed specifically because the target behavior was missing
- [ ] GREEN is the minimal implementation making the test pass
- [ ] Focused tests still pass after REFACTOR
- [ ] Broader tests, lint, or build have been run
- [ ] Both success and critical failure paths are tested

### Frontend

- [ ] Loaded `frontend-interaction-guidelines`
- [ ] New projects use fixed frontend directories: `app`, `layouts`, `router`, `views`, `components`, `stores`, `composables`, `api`, `types`, `utils`, `styles`, `assets`, and `test`
- [ ] Pages grouped in `views/<module>/`; page-specific components stay in the page directory and only shared ones go into `components/`
- [ ] API clients, Pinia stores, and type definitions live in `api/`, `stores/`, and `types/` split by business naming
- [ ] Pages and components never call the backend directly; mocks plug in through API Client Adapters obeying the real API contract
- [ ] Unit/component tests sit next to source; end-to-end tests live in `tests/e2e/`
- [ ] loading, empty, error, disabled, success, permission-denied, and long-running states are defined
- [ ] Save, delete, publish, upload, and batch actions prevent duplicate triggers
- [ ] Delete actions have explicit confirmation and destructive styling
- [ ] Lists are paginated, and stale responses cannot overwrite newer state
- [ ] Optimistic updates have rollback or recovery paths
- [ ] Keyboard, responsive, and accessibility paths work

### Visual and 3D

- [ ] Loaded `ui-ux-pro-max` for design images, visual reproduction, or visual decisions
- [ ] 3D/WebGL tasks loaded both `ui-ux-pro-max` and relevant `threejs-*` skills
- [ ] Recorded visual facts, design assumptions, and Three.js implementation theme
- [ ] Default frontend remains Vue 3 — did not switch to React because of React Three Fiber examples
- [ ] Fallback paths exist for WebGL unavailable, model load failure, and low-end devices
- [ ] `prefers-reduced-motion`, keyboard/touch alternative controls, and accessibility paths verified
- [ ] Evidence for 3D initial load, frame rate, draw calls, GPU/texture memory, and resource disposal

### Backend and Logging

- [ ] Loaded `backend-reliability-guidelines`
- [ ] Client input has server-side validation and allowed-field whitelisting
- [ ] Write operations define permissions, idempotency, transactions, concurrency, and failure recovery
- [ ] Environment configs are isolated — production never silently falls back to dev defaults when required config is missing
- [ ] Error contracts are stable and do not leak internal details
- [ ] Loaded `logging-boundaries`
- [ ] Evidence for traceId, sensitive-field redaction, log levels, hot-enabled DEBUG, and async MDC propagation

### API and Documentation

- [ ] Public Controllers mapped to business modules
- [ ] Each affected module has a single `apis/<module>.md`
- [ ] Docs include requests, responses, errors, permissions, pagination, idempotency, and examples
- [ ] Docs are consistent with implementation, tests, and config

### Code Review and Completion Verification

- [ ] Loaded `code-review-spec` and reviewed the full change scope
- [ ] Fixed must-fix review findings and re-verified
- [ ] Executed `verification-before-completion`
- [ ] Did not substitute stale logs, partial commands, or subjective judgment for fresh verification evidence

## Delivery Report Template

```text
Project location:
Frontend start command:
Backend start command:
Test commands and results:
Lint/Build commands and results:
API documentation:
Seed data / sample accounts:
Implemented:
Design assumptions:
Unimplemented or to be confirmed:
Reusable boundaries:
```

When any gate fails, report actual status and blockers — never use "done", "passed", or synonyms.
