---
name: design-to-development
description: "Use whenever the user wants a runnable product implementation based on a text requirement or a design image, including when they ask to reproduce a screen, turn a visual design into a frontend, build a product slice, or make an implementation closer to formal development. Generate a reusable full-stack implementation with the fixed Vue 3 + Vite + TypeScript + SCSS + Tailwind + Pinia frontend and Java 21 + Spring Boot + H2 + MyBatis-Plus backend, enforce brainstorming, TDD, frontend interaction, backend reliability, logging, and code-review gates, and load ui-ux-pro-max for visual reference plus the relevant threejs-skills for 3D implementation when applicable."
---

# Design to Development

Turn a text requirement OR a design image into a full-stack product slice that is visually close, interaction-complete, maintainable, and reusable in formal development — not a throwaway page.

## Scope and Input Rules

- Use for: product feature slices from text, screen reproduction from screenshots/mockups, visual designs wired to a backend, prototypes needing real form/list/detail/save/delete/publish/filter interactions, or reusable design implementations.
- Input can be text OR a design image independently (cross-check both when both are given; never require both).
- Reuse existing project components, stores, API clients, modules, and test infrastructure first. Fill in missing structure incrementally — never rewrite broadly just to fit the template.

## Fixed Tech Stack

Do not re-propose tech choices. Full directory trees and layer rules are in `references/architecture.md`:

- **Frontend**: Vue 3 + Vite + TypeScript + SCSS + Tailwind CSS + Pinia + Vue Router.
  - Directories (details in `references/architecture.md`): `src/{app,layouts,router,views/<module>,components/{base,business,feedback},stores,composables,api/mocks,types,utils,styles,assets,test}` and `tests/e2e/`.
  - Dependency flow: `router → views → components/composables/stores → api → transport/mock adapter`. Pages never assemble HTTP requests or import mocks directly.
- **Backend**: JDK 21 + Spring Boot + Maven + H2 + MyBatis-Plus + Flyway (or existing auditable migrations).
  - Layers: `interfaces → application → domain`, with `infrastructure` implementing domain/application ports. Domain and Application must not depend on MyBatis-Plus types.
  - H2 is default local DB; MySQL needs a separate Profile without H2-specific SQL.
- **Default NOT introduced**: microservices, MQ, Redis, Kubernetes, real payments, or real OAuth (use ports + swappable adapters if a boundary is needed).

## Mandatory Workflow (Do Not Skip Stages)

Detailed procedures are in `references/workflow.md` — read each stage's reference before executing it:

0. **JDK 21 preflight** — read `references/environment-preflight.md` and pass JDK 21 checks before requirements discussion, brainstorming, scaffolding, or coding. `java`, `javac` must be version 21 and `JAVA_HOME` must point to the same JDK. If missing, install via trusted platform package manager (never uninstall existing JDKs, never `curl | sh`), then re-verify and bind current process only. On failure, stop with evidence.
1. **Inspect context and input** — extract pages, roles, flows, data, permissions from text; layout, hierarchy, components, visible actions from images. Record unobservable image behaviors as design assumptions. Load `project-hygiene` for baseline/manifest/env changes.
2. **Brainstorming** — mandatory `superpowers:brainstorming` (or equivalent `brainstorming` skill). Clarify one question at a time (goal, scope, roles/permissions, operations, UI states, image assumptions, acceptance). Present design summary and **wait for explicit user confirmation** before writing implementation code, components, endpoints, or migrations.
3. **Design mapping** — read `references/interaction-and-state.md`, `references/api-and-data-contract.md`, and `references/visual-and-3d.md` (and `references/architecture.md`). Produce page/route list, component boundaries, state matrices, directory mapping, domain/use-case list, repository boundaries, and API/error/pagination drafts. Load `ui-ux-pro-max` for visual/design-image tasks; load both `ui-ux-pro-max` and relevant `threejs-*` for 3D/WebGL (core Three.js in Vue 3; `threejs-react-three-fiber` only on explicit user authorization of React).
4. **Verifiable task breakdown** — read `references/workflow.md` and split into small independently verifiable tasks (goal, scope, dependencies, success/failure scenarios, verification commands, evidence). For public API changes load `rest-api-documentation` and maintain one `apis/<module>.md` per module.
5. **Mandatory TDD** — load `test-driven-development` and run `RED → GREEN → REFACTOR → VERIFY` per behavior task. Cover backend success + validation/auth/duplicate/concurrency/external-failure paths and frontend visible behavior + loading/empty/error/retry/duplicate/delete/stale-response paths. Use design comparison/visual checks rather than pixel unit tests.
6. **Domain implementation and review** — load skills by trigger (see Domain Delegation below). Domain canonical rules outrank this skill on their domain.
7. **Pre-completion verification** — load `verification-before-completion`, re-read requirements/mapping/tasks, and run frontend test/lint/build, backend test/build, key user flows, API doc coverage, design comparison, and startup/seed checks. Any failed required check means report evidence — never claim done.

## Domain Delegation

- Code quality → `code-review-spec`
- Visual systems/layout/typography/color/motion/visual a11y → `ui-ux-pro-max`
- 3D/WebGL/Three.js → relevant `threejs-*` skills
- Frontend interaction behavior → `frontend-interaction-guidelines` (authoritative)
- Vue-specific implementation → corresponding Vue skills
- Backend reliability/tx/idempotency/errors → `backend-reliability-guidelines` (authoritative)
- Logging/traceId/MDC/redaction → `logging-boundaries` (authoritative)
- Complex domain modeling → `ddd`
- Public API docs → `rest-api-documentation`

## Reuse Rules

- Pages access backend only via API Clients in `api/` (never direct URLs or `api/mocks` imports). Mocks are swappable Adapters of the same Client obeying identical field/error/state contracts.
- Pages group in `views/<module>/`; single-page components stay in the page's `components/` and only cross-page reusable ones go into shared `components/`.
- API clients, stores, and types split by business name in `api/`, `stores/`, `types/`. Cross-page state in Pinia; local state in components/composables.
- Components exchange minimal stable identifiers (recipient resolves data via store/query/data layer).
- Focused tests sit next to source; cross-page e2e tests go in `tests/e2e/`.
- Controllers never return ORM Entities — separate Request, Response, Domain, and Persistence models; Repository interfaces sit in Domain (MyBatis-Plus only in Infrastructure).
- Reuse consistent loading/empty/error/success/disabled/confirmation/permission-denied/long-running state patterns; never bind pages to temporary mock-only fields.

## Output Format on Delivery

Report: project location, frontend/backend start commands & URLs, test/lint/build commands & results, API doc location (when applicable), seed data/sample accounts, implemented features, design assumptions, unimplemented/to-confirm items, reusable boundaries, and verification commands with actual results (template in `references/quality-gates.md`).

## Reference Loading Table

| Reference File | When to Read |
| --- | --- |
| `references/environment-preflight.md` | Stage 0 — always first, before brainstorming or project writes |
| `references/workflow.md` | Stages 0–8 — stage details and change-type handling |
| `references/architecture.md` | Stage 3 — full frontend/backend directory trees, layers, dependency rules |
| `references/interaction-and-state.md` | Stage 3 — design extraction, page and operation state matrices |
| `references/api-and-data-contract.md` | Stages 3–5 — API conventions, write contracts, repositories, migrations |
| `references/visual-and-3d.md` | Stage 3 — `ui-ux-pro-max` and `threejs-*` boundaries and order |
| `references/quality-gates.md` | Stage 7 — full pre-delivery gate checklists and delivery report template |

## Relation to development-workflow

`development-workflow` is inspiration for process mechanics only, not a runtime dependency of this skill. This skill does not by itself require OpenSpec, branch worktrees, sub-agent orchestration, or per-task merges (and still runs its own full TDD and verification gates).
