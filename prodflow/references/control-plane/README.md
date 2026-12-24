# Control Plane Service

This is the local Node control plane for `prodflow`, providing health checks, run binding, file fact stores, PRD Worker orchestration, knowledge governance APIs, a global SQLite query catalog, RSI snapshots/Provider Adapters, and a human administration console.

## Runtime Constraints

- May bind only to loopback addresses: `127.0.0.1`, `::1`, or `localhost`.
- A valid project directory and shared knowledge directory must be provided before startup.
- `/healthz` only means the HTTP server process is alive.
- `/readyz` checks live whether project and shared knowledge directories are accessible.
- Failed readiness returns HTTP `503` without exposing stacks or internal exceptions.

## API

| Path | Method | Success Status | Description |
| --- | --- | --- | --- |
| `/healthz` | `GET` | `200` | Returns service liveness. |
| `/readyz` | `GET` | `200` or `503` | Returns directory dependencies and project binding readiness. |
| `/` | `GET` | `200` | Server-rendered EJS-style knowledge ownership console. |
| `/api/knowledge` | `GET` | `200` | Returns human-manageable knowledge events. |
| `/api/knowledge/:eventId` | `PATCH` | `200` | Saves human scope decision, severity, solution, and audit reason. |
| `/api/knowledge/:eventId/exclude` | `POST` | `200` | Excludes a problem while keeping original event and evidence. |
| `/api/knowledge/:eventId/publish` | `POST` | `200` or `422` | Publishes a Guardrail after passing the common promotion gate. |
| `/api/global/problems` | `GET/POST` | `200` or `201` | Queries or creates cross-project global problems; `GET` supports `limit`/`offset` pagination and returns `total`. |
| `/api/global/problems/:itemId` | `GET/PATCH/DELETE` | `200` or `404` | Queries, edits, or soft-deletes a problem. |
| `/api/global/problems/:itemId/move` | `POST` | `200` | Appends a scope-move fact. |
| `/api/global/problems/:itemId/reuse` | `POST` | `200` | Copies a common rule into a project `hybrid` adaptation. |
| `/api/global/problems/:itemId/publish` | `POST` | `200` or `422` | Publishes after passing common promotion re-review. |
| `/api/global/projects/:projectId/rules` | `GET` | `200` | Queries effective project rules and inheritance relationships. |
| `/api/global/rules/diff?projects=A,B` | `GET` | `200` | Compares rule differences across multiple projects. |
| `/api/global/sync` | `GET` | `200` | Queries checkpoint, drift, and eventual-consistency status. |
| `/api/global/sync/rebuild` | `POST` | `200` or `500` | Atomically rebuilds SQLite from file fact sources. |
| `/api/rsi/snapshots` | `POST` | `201` or `409` | Prepares a three-layer RSI snapshot and returns its manifest. |
| `/api/rsi/snapshots/:snapshotId` | `GET` | `200` or `404` | Restores a persisted RSI snapshot. |
| `/api/rsi/snapshots/:snapshotId/inject/:provider` | `POST` | `200`, `400`, or `404` | Runs File, Prompt, or MCP injection via Provider Adapters and returns manifest/audit status. |
| `/api/rsi/runs/:runId/worker-result` | `POST` | `200`, `400`, `404`, or `409` | Accepts structured RSI usage report from non-MCP Workers and writes run facts. |
| `/api/rsi/feedback` | `POST` | `201`, `200`, or `409` | Idempotently writes run feedback to project knowledge fact source. |
| Other paths | `GET` | `404` | Returns stable error code `CONTROL_PLANE_ROUTE_NOT_FOUND`. |

APIs listen only on loopback and are not exposed as external REST APIs. Request bodies for global routes must include audit `operator` and `reason`; responses return `operationId`, projection summary, and sync status. Full request/response examples live in [`apis/global-knowledge.md`](../../../apis/global-knowledge.md) and [`apis/rsi-context.md`](../../../apis/rsi-context.md).

The main console page is `ui/index.ejs`, rendered by the built-in safe template renderer handling `<%= key %>` and `<%- key %>` interpolation without executing arbitrary template JavaScript; `app.js` handles filtering, editing, and progressive enhancement (operator UI copy in the console is Chinese).

## Startup and Reuse

The orchestrator should call `ensureControlPlane` from `src/ensure-control-plane.mjs` rather than killing or replacing existing processes directly. The launcher:

1. Probes `/readyz` and runtime metadata first — returns `reused` when project, shared knowledge root, version, PID, and port all match.
2. Starts `src/start.mjs` as a child process when no usable service exists, waits for readiness, and returns `started`.
3. Throws a stable blocking error when another project or an unknown service occupies the port — never kills unknown processes.

Runtime metadata is written to `runtime.json` in the caller-supplied runtime directory, containing `projectRoot`, `sharedKnowledgeRoot`, `serviceVersion`, `pid`, `host`, `port`, `managedBy`, and `startedAt`. This file is a recovery hint, not a substitute for project file fact sources.

## File Fact Sources

`FileFactStore` writes authoritative data into project `.product/runs/<runId>/`:
- `run.json`: run snapshot and intake profile.
- `interaction.jsonl`: append-only Worker message ledger — state changes append new events, never overwrite history.
- `audit.jsonl`: human and system audit events.
- `rsi-usage.jsonl`: facts on RSI item injection, loading, explicit usage, and finalize.
- `worker-result.json`: structured Worker report importable when MCP is unavailable.
- `../rsi-usage.sqlite`: rebuildable query projection aggregated by item/stage — not a fact source.

`control-plane/cache/index.json` holds only a rebuildable index, regenerated via `rebuildIndex()` from `run.json` after deletion. After service restart or a fresh Worker context, recover runs and the target Worker's pending messages from these files.

## Global Catalog and SQLite Projection

The global problem catalog uses `registry/projects/` under the shared knowledge root to register projects, and `control-plane/catalog.sqlite` for query projections. SQLite is not a fact source and must never be edited directly: all problem CRUD, scope moves, and rule reuse write project/common JSON fact events first, and the projector updates SQLite afterward.

SQLite can be deleted or corrupted — the control plane rebuilds from registered projects' `.product/knowledge/` and shared `common/guardrails/`. Projection status records `synced`, `pending`, `error`, `conflict`, or `rebuilding` along with checkpoint, content hash, and error summary.

The console home page shows sync status and a "results may lag" banner. After write operations, inspect the returned `operationId` and confirm results via the global list or project rules view. If SQLite is deleted, call `POST /api/global/sync/rebuild` first, then `GET /api/global/sync`, and confirm `isComplete=true` before continuing governance.

## Three-Worker PRD Gate

`runPrdWorkflow()` uses a Main Worker to generate a fixed-structure PRD, then writes separate immutable snapshots for `product-review` and `engineering-review` and runs them in parallel. Snapshots do not include the other review Worker's result; only when both return `status=succeeded`, `verdict=pass` and no `blocked` assumptions exist does it write `prd-verified.json`, `tasks.json`, `handoff.json` and enter `DEVELOPMENT_READY`.

## Error and Knowledge Governance

When errors, near misses, test failures, or human revisions occur, `KnowledgeStore` immediately writes project `.product/knowledge/events/` with initial state fixed at `scope=unknown` and `classificationStatus=pending`. Background classification writes suggestions only; human decisions write versions and audits and can assign `project`, `common`, or `hybrid`.

Common Guardrails are written to the configured shared root only through the promotion gate of redaction, portability, reproduction/spec basis, and two independent reviewers. Workers read a bounded count via `createLessonSnapshot({ maxItems })` plus evidence references — never all historical events directly. `excluded` items and unpromoted candidates never enter snapshots.

RSI snapshots are written to project `.product/rsi/`. File, Prompt, and MCP Adapters are provided by `src/rsi-provider-adapter.mjs` and triggered explicitly by the control plane via `/api/rsi/snapshots/:snapshotId/inject/:provider`, appending `.product/rsi/audit.jsonl` each time. The read-only MCP stdio server is `src/rsi-mcp-server.mjs` with standalone entry `npm run mcp -- --projectRoot <projectDir> --sharedKnowledgeRoot <sharedKnowledgeDir> --workerId <workerId>`; tools are `rsi_get_context`, `rsi_get_evidence`, `rsi_get_manifest`, plus `rsi_report_usage` and `rsi_finalize_run` for reporting. Without MCP, report via `POST /api/rsi/runs/:runId/worker-result` or `worker-result.json`. Both consume only snapshots carrying `snapshotId`, `sourceHash`, and `contentHash`, and never overwrite `CLAUDE.md` or `AGENTS.md`.

Usage stages are uniformly `injected`, `loaded`, `consulted`, `applied`, `unknown`: `loaded` proves only MCP returned data; `consulted`/`applied` need explicit Worker declarations. Direct chats without MCP or structured reports cannot have usage auto-detected — absence of report is never treated as unused. `.product/runs/<runId>/rsi-usage.jsonl` is the fact source; `.product/runs/rsi-usage.sqlite` is a stats projection rebuildable from facts.

## Acceptance Evidence Gate

`VerificationStore` creates `.product/runs/<runId>/contracts.json` per acceptance criterion and appends evidence to `verification/evidence/`. Command evidence must have an exit code, API evidence must have a summary, and browser evidence must include page URL, action log, page assertions, and screenshot references. Evidence must also bind to the current commit or release.

Evaluation outcomes are only three: `FAILED` means evidence clearly fails; `INCONCLUSIVE` means evidence is missing or version mismatched; `VERIFIED` means every acceptance criterion has complete, passing evidence bound to the current version. Results are written to `verification/verification-bundle.json` with evidence refs, reasons, bindings, and SHA-256 hash — only `VERIFIED` serves as basis for downstream handoff or release decisions.

## Local Tests

```bash
npm test --prefix prodflow/references/control-plane
```
