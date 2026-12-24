# Product-Grade Implementation Workflow Reference

This workflow borrows useful mechanisms from `development-workflow` without requiring every project to run full OpenSpec, branch worktrees, sub-agent orchestration, and per-task merging.

## Stages and Gates

### 0. Startup Environment Preflight

Before any requirement discussion or project operation, read `references/environment-preflight.md` and confirm the current process uses a full JDK 21: `java` and `javac` exist, both report major version 21, and `JAVA_HOME` points to the same JDK.

If JDK 21 is missing, detect a trusted package manager for the current platform and install directly as described in that reference; keep existing JDKs and never use unknown remote install scripts. Re-verify after installation — on failure you must stop and cannot start brainstorming, project scaffolding, code edits, or TDD.

### 1. Input Analysis

Identify whether input is a text requirement, a design image, or both. Inspect the existing project, reusable components, start commands, test commands, and existing APIs. Never treat business behavior invisible in a design image as fact.

### 2. Brainstorming

Mandatory use of `superpowers:brainstorming`:
1. Read project context first.
2. Ask only one key question at a time.
3. Prioritize questions that change page scope, data boundaries, permissions, or acceptance outcomes.
4. Propose interaction and implementation scope — never re-select the fixed tech stack.
5. Form design conclusions, assumptions, and acceptance criteria.
6. Wait for the user to confirm the design before entering implementation.

While the design is unconfirmed, reading files and discussion are allowed — creating implementation code, migrations, components, or test implementations is not.

### 3. Design Mapping

Read `references/visual-and-3d.md`. Form page/route inventory, component tree, state matrices, business modules, use cases, API draft, error codes, Repository boundaries, and test scenarios. Fill in states not shown in the design image, distinguishing "confirmed" from "inferred".

Also produce the frontend directory mapping: pages in `views/<module>/`, page-specific components in the page directory, shared components in `components/`; API clients, stores, and types in their respective technical directories named by business domain; focused tests next to source and e2e tests in `tests/e2e/`. Confirm pages access the backend only through API Clients, and mocks are switched only via an Adapter of the same Client.

Design-image, screenshot, or visual-reproduction tasks must load `ui-ux-pro-max`. 3D, WebGL, Three.js, model, camera, shader, post-processing, or 3D performance tasks must load both `ui-ux-pro-max` and the relevant `threejs-*` skills. Record visual decisions, Three.js theme, Vue integration approach, fallbacks, accessibility paths, and performance verification items.

### 4. Task Breakdown

Every task must have clear boundaries: owning module, allowed files, excluded scope, dependencies, focused verification command, broader verification command, and handoff evidence. Tasks must be small enough to run RED/GREEN/REFACTOR independently.

### 5. TDD

Run for every behavior task:

```text
RED       Write a minimal failing test, run it, and confirm the failure reason
GREEN     Write minimal production code, run it, and confirm it passes
REFACTOR  Remove duplication, tidy dependencies and naming, keep tests passing
VERIFY    Run broader tests, lint, build, or user-flow checks
```

Tests must express user or business behavior. Do not enter GREEN if the test already passes or fails due to a syntax/test-authoring bug.

### 6. Domain-Specific Implementation

- New projects follow the fixed frontend directory layout; existing projects reuse equivalent directories first and fill in missing boundaries incrementally.
- Visual design, design-image parsing, visual systems, typography, motion, and visual accessibility → load `ui-ux-pro-max`.
- 3D/WebGL implementation → load matching `threejs-*` skills from `threejs-skills`; default to integrating core Three.js into Vue 3, never switching to React Three Fiber.
- Frontend → load `frontend-interaction-guidelines`, plus Vue-specific skills when needed.
- Backend → load `backend-reliability-guidelines`.
- Production logging → load `logging-boundaries`.
- All code → load `code-review-spec`.
- New public routes → load `rest-api-documentation`.
- New build manifests, tool directories, env vars, or baseline files → load `project-hygiene`.

Concrete skills' rules outrank this reference — this file governs timing only.

### 7. Review and Verification

First check implementation against the design mapping and task scope, then review with domain skills. After fixing findings, re-run focused tests and broader verification. Claim passing only with fresh command output.

3D tasks additionally verify WebGL-unavailable fallback, reduced motion, keyboard/touch alternative controls, model load failure, resource disposal, initial load time, frame rate, draw calls, and GPU/texture memory bounds.

### 8. Delivery

The delivery note must include start, test, and build commands; implemented scope; assumptions; unimplemented items; API doc location; and reusable boundaries. Explicitly report any required verification failure — never substitute "should work" for evidence.

## Change-Type Handling

- New project: generate a minimal runnable frontend and backend in the fixed layout.
- Existing project: reuse existing boundaries and components first, adding only missing capabilities; never rewrite broadly just to fit the template.
- Pure visual tweak: still verify interactions have not regressed; if behavior is unchanged, component/visual checks may replace new behavior tests, with the reason stated.
- Business behavior change: full TDD is mandatory.
