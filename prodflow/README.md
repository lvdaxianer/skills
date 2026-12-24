# prodflow

[English](./README.md) | [简体中文](./README.zh-CN.md)

`prodflow` is the orchestration skill for product-to-delivery flow — **Intake routing → PRD (when needed) → development → test/acceptance → optional deployment**. It turns a one-sentence user requirement into an executable, verifiable, replayable delivery process and feeds failures, near misses, and human revisions back as RSI context for the next run.

`prodflow` is an orchestration layer, not a replacement for domain skills:
- Engineering implementation goes to `development-workflow`.
- Service deployment goes to `service-deployment` (folder [`../service-deploy`](../service-deploy/README.md)).
- Code quality, reliability, logging, frontend interaction, REST docs, etc. follow their authoritative skills.
- `prodflow` handles routing, state progression, Worker interaction, evidence gates, knowledge feedback, and handoffs.

## 1. One Complete Chain

```text
User requirement
   │
   ▼
Control Plane preflight → create run / interaction.jsonl / initial RSI snapshot
   │
   ▼
Intake routing (需求分流)
   ├── quick-action ──→ minimal task + minimal verification
   ├── content      ──→ content brief + review evidence
   ├── bugfix       ──→ Bug Record + regression tests
   ├── feature      ──→ PRD + dual-Worker review
   └── high-risk    ──→ PRD + risk gates + human decision
   │
   ▼
PRD gate (feature / high-risk only)
   ├── Main Worker generates PRD
   ├── Product review Worker (independent context)
   └── Engineering review Worker (independent context)
   │
   ▼
DEVELOPMENT_READY
   │
   ▼
development-workflow executes tasks
   │
   ▼
Independent verification and evidence saved per acceptance criterion
   │
   ▼
FINAL_AUDIT_PASSED
   │
   ▼
Ask whether to deploy
   ├── No deploy ────────→ VERIFIED_NOT_DEPLOYED
   ├── Missing inputs ───→ DEPLOYMENT_INPUT_REQUIRED
   └── Explicit approval → service-deployment → DEPLOYED / FAILED / ROLLED_BACK
```

Core principle: without evidence, never write "should succeed" as "succeeded"; without user authorization, never deploy.

## 2. When Is a PRD Needed (Intake routing)

Not every requirement needs a PRD. The entry first routes by behavior risk and scope:

| Profile | Scenarios | Full PRD? | Main Artifacts |
| --- | --- | --- | --- |
| `quick-action` | Copy tweaks, README edits, simple formatting — no behavior change | No | Minimal task, scope, verification record |
| `content` | Articles, API docs, explanation docs | No | Content brief, review log, citations |
| `bugfix` | Bug with clear reproduction path and expected behavior | Usually no | Bug Record, regression test, evidence |
| `feature` | New flow, API, data model, business rule | Yes | PRD, dual-review results, tasks, handoff |
| `high-risk` | Permissions, sensitive data, payments, migrations, production release | Yes | PRD, high-risk gates, human decision |

If the user explicitly says "no PRD" and the requirement is neither high-risk nor a new business rule, you may skip the full PRD — while still keeping task scope, verification method, and result evidence. High-risk requirements never skip gates because input is short.

When the user gives only one sentence, the Main Worker can fill in goals, roles, flows, rules, acceptance, test intent, assumptions, risks, and dependencies — each labeled by source:
- `explicit`: stated explicitly by the user.
- `inferred`: inferred from requirement and project context.
- `default`: chosen by system default behavior.
- `project-context`: from project facts or existing rules.

Inferred content must never masquerade as user-confirmed; high-risk inferences must enter blocking or human confirmation.

## 3. Responsibilities of Each Environment

Here "environment" means both a runtime stage and the execution boundary holding facts for that stage. Each environment has its own inputs, outputs, and prohibitions.

| Environment / Role | Responsible For | Inputs | Outputs / Evidence | Not Responsible For |
| --- | --- | --- | --- | --- |
| User & product input environment | Goal, background, constraints, priorities | User messages, attachments, existing project facts | Raw requirement, explicit decisions, clarifications | Does not edit code or deploy directly |
| Local Control Plane | HTTP API, run binding, fact store, SQLite projection, console | Project root, shared knowledge root, run params | `/healthz`, `/readyz`, run, interaction, API responses | Does not make hidden decisions for Workers or treat SQLite as fact source |
| Main Worker environment | Analyze requirement, generate/revise PRD, split tasks | Raw requirement, project context, bounded RSI snapshot | PRD versions, assumptions, risks, tasks, handoff | Does not read review Workers' private context |
| Product review Worker environment | Check user value, goals, scope, flows, business rules | Frozen PRD snapshot, raw requirement, product rules | Independent review result, omissions, conflicts, verdict | Does not edit Main Worker's draft or read engineering review result |
| Engineering review Worker environment | Check testability, dependencies, data, permissions, feasibility | Independent frozen snapshot of the same PRD version | Independent review result, task suggestions, blockers, verdict | Does not read product review's interim conclusions |
| Development environment | Implements tasks and writes tests via `development-workflow` | `handoff.md`, `tasks.json`, acceptance contracts, code repo | Code commits, unit/integration tests, change audits | Does not expand requirements or auto-deploy |
| Testing and acceptance environment | Collects replayable evidence per acceptance criterion | Current commit, run config, test data, browser or API | Exit codes, API summaries, URLs, screenshots, trace, log summaries | Never substitutes "service started" for business success |
| Deployment environment | Executes real release or rollback via `service-deployment` | User authorization, deploy root, service name, artifact, config, health commands | Dry-run, deploy result, health checks, rollback record | Never executes without explicit authorization or with incomplete params |
| Knowledge governance environment | Manages errors, common rules, project rules, human ownership | `.product/knowledge/`, shared Guardrails, operation audits | `unknown/project/common/hybrid` decisions, SQLite projections, lesson snapshots | Never injects unreviewed errors directly into public context |

### 3.1 Control Plane Startup Boundary

Confirm local control plane per run:

```bash
npm test --prefix prodflow/references/control-plane

node prodflow/references/control-plane/src/start.mjs \
  --host 127.0.0.1 \
  --port 43100 \
  --projectRoot /absolute/path/to/project \
  --sharedKnowledgeRoot /absolute/path/to/shared-knowledge \
  --runtimeRoot /absolute/path/to/project/.product/control-plane/run \
  --serviceVersion 0.1.0
```

Prefer `ensureControlPlane` to start or safely reuse:
1. Check `/healthz` for process liveness.
2. Check `/readyz` for matching and accessible project/shared knowledge dirs.
3. Verify project path, shared knowledge path, version, PID, and port in runtime metadata.
4. Start a controlled Node child process when nothing is listening.
5. Block and report when port is occupied by an unknown service — never kill unknown processes.
6. After service is ready, create `.product/runs/<runId>/` and the append-only ledger.

When the control plane is unavailable, the flow must stop and save a diagnosable error — never silently degrade to in-memory-only flow.

## 4. How the Three PRD Workers Collaborate

The Main Worker generates a fixed-structure PRD containing at least:
- Background and problem
- Goals and non-goals
- Roles and user stories
- Happy, exception, and boundary flows
- Business rules, permissions, and data states
- Acceptance criteria and test intent
- Task breakdown, dependencies, and handoff
- Assumptions, risks, and open items

After producing a PRD version, the Main Worker creates two independent contexts. Child Workers read only original requirement, project facts, frozen PRD, and review rules — never hidden reasoning, the other child's interim result, or unfrozen drafts.

`PRD_VERIFIED` may be written only when all hold:

```text
Product review status=succeeded and verdict=pass
Engineering review status=succeeded and verdict=pass
No high-risk block
Acceptance criteria, task dependencies, and verification plan complete
No unresolved blocked assumptions
```

If either review returns `revise` or `block`, the Main Worker must generate a new PRD version and create two fresh independent contexts. Old versions are kept, never overwritten in place.

### 4.1 Worker Interaction File

All interactions append to `.product/runs/<runId>/interaction.jsonl`. Each message includes at least:

```yaml
message_id: MSG-...
run_id: RUN-...
round: 1
from: main-worker
to: product-review-worker
kind: inform | request | response | ack | block
action: none | execute
status: pending | processing | succeeded | failed | blocked
verdict: pass | revise | block | null
correlation_id: ...
input_refs: []
output_refs: []
```

Only messages with `action=execute` and `to` targeting the current Worker enter the execution queue. `inform` only informs; status changes append new events.

## 5. When to Enter Development

`prodflow` writes `DEVELOPMENT_READY` and hands off to `development-workflow` only when:
1. Requirement profile permits development.
2. If PRD required, Main Worker and both review Workers passed the gate.
3. `prd-verified.json`, `tasks.json`, `handoff.md`, and acceptance contracts are persisted.
4. Every task has a stable ID, dependencies, done criteria, and verification method.
5. No unresolved high-risk assumptions or blockers exist.
6. The interaction ledger contains `action=execute` messages pointing at the current tasks.

Inside development, engineering implementation, branches, OpenSpec, TDD, code review, and commits belong to `development-workflow`; `prodflow` does not reimplement their details.

After development, completion is not declared directly — the run enters `TASK_VERIFIED` awaiting evidence closure per acceptance criterion.

## 6. Testing, Acceptance, and Success Evidence

Each acceptance criterion gets an independent verification contract with at least: criterion ID, verification method, expected result, actual result, evidence reference, and current commit/release binding.

| Evidence Type | Minimum Evidence |
| --- | --- |
| Command / test | Full command, exit code, key output summary |
| HTTP / API | Request, status code, response summary, business status |
| Browser | Page URL, action log, assertions, screenshot, plus trace/console/network summary when needed |
| File / data | File path, content summary, hash, or repeatable read method |
| Service runtime | Health check, ready check, business smoke result |

Only `FAILED` or `INCONCLUSIVE` applies when:
- Necessary screenshot, URL, API summary, or exit code is missing.
- Evidence binds to another commit/release.
- Page has critical console/network errors.
- Only port listening is proven, not business action success.
- Only "tool returned success" without real file, response, screenshot, or state evidence.

Only when every acceptance criterion has complete, passing, version-bound evidence can the run enter `FINAL_AUDIT_PASSED`.

## 7. Deployment Decision

Deployment is not a default stage. After final audit passes, generate dry-run first, then ask the user (`DEPLOYMENT_DECISION_REQUIRED`):
- User chooses not to deploy: record `VERIFIED_NOT_DEPLOYED` and keep dry-run and all verification evidence.
- User wants deployment but parameters incomplete: record `DEPLOYMENT_INPUT_REQUIRED` and list only missing inputs (deploy root, service name, artifact, config, health commands, migration params, etc.).
- User explicitly authorizes with complete parameters: read `service-deployment` and hand off execution, health checks, and necessary rollback to it.

`prodflow` never guesses production paths, reads/generates secrets, bypasses the deployment skill, or auto-publishes because local tests passed.

## 8. What Is RSI

RSI (Runtime Self-Improvement context) is not stuffing full history logs into prompts. It compresses governed, budget-bounded knowledge with sources and evidence into a recoverable context snapshot per run.

Goals of RSI:
1. Let new Workers read verified common rules and project rules.
2. Give Main Worker, two review Workers, dev, and test the same traceable context version.
3. Feed failures, near misses, test failures, acceptance failures, and human revisions back to the fact source.
4. Let the next run read only governed, bounded lesson snapshots — avoiding unbounded context bloat.
5. Prove "what exactly was injected back then" via `snapshotId`, `sourceHash`, `contentHash`, and audit records.

## 9. RSI Three-Layer Model and Data Boundaries

Each RSI snapshot always has three layers (`global`, `project`, `current` — or `global/project/current` conceptually):

| Layer | Content | Source | Default State |
| --- | --- | --- | --- |
| `global` | Portable common Guardrails, cross-project shared problems and solutions | Shared knowledge fact store, SQLite query projection | Read-only, passed common promotion gate |
| `project` | Current project's rules, project errors, project-specific constraints | Project `.product/knowledge/` | Read-only, valid in project scope |
| `current` | Current task, current run, current verification evidence, transient facts | Current run inputs | Valid only for this snapshot |

Fact store vs projection boundary:

```text
Common/project JSON fact source files
          │
          ├──→ SQLite catalog (deletable, rebuildable query projection)
          │
          └──→ RsiContextBuilder
                    │
                    ▼
              .product/rsi/snapshots/<snapshotId>.*
```

SQLite is never the authoritative fact source. When SQLite is deleted, corrupted, or reports `conflict`, the control plane rebuilds from file facts — never edit SQLite directly to "fix" knowledge.

Content that never enters RSI by default:
- `unknown`, `pending`, unpromoted `candidate`
- `excluded`, `deprecated`
- Public candidates without evidence or without passing human/review gates
- Full history logs, full chat transcripts, and unrelated project material

Ownership of common, project, and `hybrid` rules can be adjusted manually in the console. Auto-classification is only a suggestion; human override wins.

## 10. How RSI Snapshots Are Produced

### 10.1 Build Snapshot

The control plane exposes `POST /api/rsi/snapshots`, accepting `projectId`, `runId`, `task`, `currentFacts`, `maxItems`, `maxBytes`, and optional `sourceHash`. Success returns:

```json
{
  "snapshotId": "RSI-SNAPSHOT-...",
  "projectId": "demo-project",
  "runId": "RUN-003",
  "sourceHash": "sha256...",
  "contentHash": "sha256...",
  "layers": [
    {"name": "global", "items": []},
    {"name": "project", "items": []},
    {"name": "current", "items": []}
  ],
  "budget": {"maxItems": 20, "maxBytes": 32768, "truncated": false}
}
```

Snapshots are written atomically:

```text
.product/rsi/
├── current.json
├── current.md
├── current.manifest.json
├── snapshots/<snapshotId>.json
├── snapshots/<snapshotId>.md
├── snapshots/<snapshotId>.manifest.json
└── providers/<provider>/
```

To retry/restore: `GET /api/rsi/snapshots/:snapshotId`. Restore the original snapshot when no new facts exist; build a new snapshot on new failures, new evidence, human revisions, or project rule changes — never mutate old snapshots secretly.

### 10.2 RSI Injection Timing

| Timing | Action |
| --- | --- |
| Session start | Preflight Control Plane and build initial global/project/current snapshot |
| Task start | Write current task and constraints into current layer, build or restore snapshot |
| Worker creation | Give Main Worker and both review Workers the same snapshot ID, but independent contexts |
| Development start | Write snapshot ID, source hash, and acceptance refs into development handoff |
| Test / retry | Restore when no new facts; report feedback first then build a new snapshot on failures/new evidence |
| Run end | Write failures, near misses, pre-success revisions, and evidence back to fact sources for next-run governance |

## 11. Three Ways to Inject RSI

All three consume the same snapshot, never reclassify or rewrite facts separately, and never overwrite user-maintained `CLAUDE.md` or `AGENTS.md`.

### 11.1 File injection

Best for stable context at session start:

```http
POST /api/rsi/snapshots/:snapshotId/inject/claude
Content-Type: application/json

{"mode":"file"}
```

Adapter writes `.product/rsi/providers/claude/current.md` and `.product/rsi/providers/claude/current.manifest.json`, returning an `importSnippet` (e.g. Claude reads `.product/rsi/providers/claude/current.md`). File injection writes only provider-specific directories — never `CLAUDE.md`, `AGENTS.md`, or other host rule files.

### 11.2 Prompt injection

Best for one-off tasks or tools without stable file reading:

```http
POST /api/rsi/snapshots/:snapshotId/inject/codex
Content-Type: application/json

{"mode":"prompt","maxPromptBytes":16384}
```

Returns byte-budgeted `promptPrelude` containing `snapshotId` and `contentHash`. Callers must check:
- `status=injected`: Prompt ready.
- `status=fallback`: requested method unsupported — downgraded to Prompt.
- Whether `promptBytes` is within budget and carries current snapshot identity.

### 11.3 MCP injection

Best for on-demand reading of context, evidence, and manifest mid-run:

```http
POST /api/rsi/snapshots/:snapshotId/inject/kimi
Content-Type: application/json

{"mode":"mcp"}
```

`status=available` in response means MCP startup config is available — not that a third-party client was auto-registered. Also start standalone:

```bash
npm run mcp --prefix prodflow/references/control-plane -- \
  --projectRoot /absolute/path/to/project \
  --sharedKnowledgeRoot /absolute/path/to/shared-knowledge \
  --snapshotId RSI-SNAPSHOT-<UUID>
```

MCP uses stdio JSON-RPC:
- stdout emits only JSON-RPC responses.
- Startup errors go to stderr with non-zero exit code.
- After `initialize`, discover tools via `tools/list`.
- `rsi_get_context` reads layer content; `rsi_get_evidence` reads evidence refs; `rsi_get_manifest` reads source and hashes.
- `rsi_report_usage` reports Worker `consulted` or `applied` claims on items.
- `rsi_finalize_run` finalizes reporting and marks unresolved items `unknown`.
- Nonexistent snapshot, layer, or item returns stable errors — never fake success.

### 11.4 RSI Usage Reporting and Counting

After injection, distinguish "prepared", "read", and "actually used". Stages per item:

| Stage | Fact | Stat Meaning |
| --- | --- | --- |
| `injected` | Adapter prepared file, Prompt, or MCP config | Proves injection prepared only |
| `loaded` | MCP returned this item | Proves tool returned only, not model adoption |
| `consulted` | Worker explicitly declares it consulted | Counts as explicit use |
| `applied` | Worker explicitly declares it applied to result with evidence ref | Counts as applied use, pending acceptance evidence confirmation |
| `unknown` | Still no usage declaration after finalize | Unknown — not unused |

Control plane writes reports to two places: `.product/runs/<runId>/rsi-usage.jsonl` (append-only authoritative fact) and `.product/runs/rsi-usage.sqlite` (rebuildable query projection). Duplicate reports are idempotent on `runId + workerId + snapshotId + itemId + stage`.

### 11.5 Direct Chat vs Worker Runner Boundary

When Claude, Codex, Kimi, etc. chat directly without a Worker Runner, the system does not automatically receive model returns and cannot reliably infer RSI use from chat text. Optional reporting paths:
1. MCP: call `rsi_get_context`, then `rsi_report_usage`, finally `rsi_finalize_run`.
2. HTTP: call `POST /api/rsi/runs/{runId}/worker-result`.
3. File: save `.product/runs/<runId>/worker-result.json` and have control plane import it.

Fields and stats rules are identical across all three. Without any report the run stays incomplete; unresolved items enter `unknown` only after explicit finalize — so "no report" never means "not used".

## 12. Success Evidence for RSI Injection

Every injection attempt appends to `.product/rsi/audit.jsonl`, e.g.:

```json
{
  "eventType": "rsi_injection",
  "projectId": "demo-project",
  "runId": "RUN-003",
  "provider": "claude",
  "snapshotId": "RSI-SNAPSHOT-...",
  "injectionMethod": "file",
  "status": "injected",
  "recordedAt": "2026-11-17T00:00:00.000Z"
}
```

Statuses distinguish `injected` (file/Prompt ready), `available` (MCP config available), `fallback` (explicit downgrade happened), and `failed` (injection failed with stable error code or message).

"Directory exists", "process started", or "API returned 200" alone never prove context was correctly injected — check paths, manifest, Prompt content, MCP JSON-RPC response, and audit records.

## 13. Error and Knowledge Feedback

Errors are immediately written to project fact source `.product/knowledge/events/<eventId>.json` with initial scope `unknown`. Background classification only proposes suggestions; humans may override or exclude:

| Scope | Criterion | Location | When It Enters Context |
| --- | --- | --- | --- |
| `project` | Depends on project code, config, deployment, or flow — not reproducible outside | Project `.product/knowledge/` | `project` layer of current project snapshot |
| `common` | Reproducible cross-project, portable rule, evidence-backed and independently reviewed | Common Guardrail in shared knowledge root | `global` layer |
| `hybrid` | Common rule holds, but project needs parameterized adaptation | Common rule + project binding | Merged `global` and `project` |
| `unknown` | Not enough evidence to decide scope yet | Project event fact store | Excluded from snapshots by default |
| `excluded` | Human confirmed it should no longer be used as a rule | Raw event kept, lifecycle changed | Excluded from default snapshots |

SQLite is only a list/diff query projection. Console move, edit, publish, and exclude actions must write file facts and audit first, then sync SQLite.

## 14. Directory Structure

```text
prodflow/
├── SKILL.md                         # Orchestrator rules and stage routing
├── README.md                        # English flow overview (default)
├── README.zh-CN.md                  # 中文流程总览
├── examples/                        # Config examples
└── references/
    ├── intake-routing.md            # Intake routing
    ├── worker-protocol.md           # Worker interaction ledger
    ├── control-plane-startup.md     # Local service preflight and startup
    ├── knowledge-model.md           # Common/project knowledge governance
    ├── rsi-provider-adapters.md     # RSI Adapter rules
    ├── verification-evidence.md     # Acceptance evidence contract
    ├── development-workflow-adapter.md
    ├── service-deployment-adapter.md
    └── control-plane/
        ├── src/                     # Node control plane
        ├── test/                    # Control plane tests
        └── ui/                      # EJS-style console
```

Runtime facts live inside the consuming project:

```text
.product/
├── runs/<runId>/
│   ├── run.json
│   ├── interaction.jsonl
│   └── audit.jsonl
├── knowledge/
└── rsi/
    ├── snapshots/
    ├── providers/
    └── audit.jsonl
```

## 15. Minimal Zero-to-Running Checklist

1. Confirm project root, shared knowledge root, and local port.
2. Start or reuse `prodflow/references/control-plane`.
3. Read `/readyz` to confirm project binding is right.
4. Create run and initial RSI snapshot.
5. Route requirement; only `feature`/`high-risk` enter full PRD.
6. Complete Main Worker, Product review Worker, and Engineering review Worker gates.
7. Hand frozen tasks and acceptance contracts to `development-workflow`.
8. Run matching tests after each task and save exit codes and evidence.
9. Collect command, API, browser, or file evidence per acceptance criterion.
10. After final audit passes, ask whether to deploy — never call `service-deployment` by default.
11. At run end write failures and near misses back to knowledge fact sources for next-run RSI snapshot.

## 16. Related Protocols

- [Intake routing](./references/intake-routing.md)
- [Three-Worker protocol](./references/worker-protocol.md)
- [Control Plane startup](./references/control-plane-startup.md)
- [Knowledge model](./references/knowledge-model.md)
- [RSI Provider Adapters](./references/rsi-provider-adapters.md)
- [RSI control API](../apis/rsi-context.md)
- [Acceptance evidence](./references/verification-evidence.md)
- [Development handoff](./references/development-workflow-adapter.md)
- [Deployment handoff](./references/service-deployment-adapter.md)
- [Control Plane README](./references/control-plane/README.md)

This README explains the flow and boundaries; authoritative execution rules remain `SKILL.md`, the corresponding references, `development-workflow`, and `service-deployment`.
