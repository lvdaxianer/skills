---
name: prodflow
description: "Product-to-delivery orchestration controller: routes tasks by complexity, generates and double-reviews PRDs with two independent Workers when needed, and coordinates development, verification, knowledge feedback, and optional deployment."
---

# prodflow

The master orchestration skill for taking a product requirement to engineering delivery. It decides how heavy a workflow a task needs, maintains recoverable run state, coordinates other skills and Workers, and requires replayable evidence behind every success claim.

It does not duplicate domain standards: engineering implementation, TDD, code review, frontend/backend reliability, logging, REST API documentation, project hygiene, and deployment rules are each governed by the invoked authoritative skill.

## General Principles

- All newly generated documents, protocols, status descriptions, and operator-facing prompts produced by prodflow use Chinese (operator-facing convention).
- Simple content edits and clear-cut bugs do not require a full PRD; new features and high-risk changes must pass the PRD gate.
- Low-risk uncertainty may use sensible defaults, recorded in assumptions; high-risk ambiguity must pause.
- The Main Worker may generate and revise PRDs; the two review Workers must run in independent contexts.
- Workers read only target messages and frozen input snapshots — never hidden chain-of-thought or another review Worker's interim conclusions.
- Every Worker input reference, output, status, decision, and piece of evidence is appended to the interaction ledger.
- Raw errors land in the project knowledge base first; promotion to common knowledge requires redaction, abstraction, and review.
- Never mark `VERIFIED` or `DEPLOYED` without observable evidence.
- Deployment is not a default step: `service-deployment` may be invoked only when the user explicitly authorizes it after development, testing, and final audit are all complete.

## Control Plane Preflight on Every Run

At the start of the orchestration flow, read `references/control-plane-startup.md` and execute in this order:

1. Determine the project root and shared knowledge root.
2. Check the configured local `127.0.0.1:<port>/healthz`.
3. Check that the service instance's project root, service version, and runtime metadata match.
4. If not listening, start the Node service in `references/control-plane/`.
5. Verify `/healthz` and `/readyz`; never kill a process when the port is occupied by an unknown process.
6. After readiness passes, create this `run` and append-only `interaction.jsonl`.

When the control plane is unavailable, save a diagnosable error and stop the orchestration run — never silently fall back to unrecoverable in-memory state.

## Intake Router

First read `references/intake-routing.md` and route the input into one profile:

| Profile | Typical Input | Artifacts |
|---|---|---|
| `quick-action` | Simple formatting, local wording, behavior-preserving tweaks | Minimal task record and verification evidence |
| `content` | Articles, READMEs, API docs | Content brief, scope, and review evidence |
| `bugfix` | Reproducible, clear-expected, bounded-impact bug | Bug Record, regression test, and evidence |
| `feature` | New flow, API, data model, or business rule | Full PRD, tasks, and development handoff |
| `high-risk` | Permissions, sensitive data, payments, migrations, production release | Full PRD, high-risk gates, and human decision |

A human may override the profile in the console, but the original judgment, override value, operator, reason, and timestamp must be recorded.

## Full Feature Flow

`feature` and `high-risk` progress through these states:

```text
INTAKE
  → PRD_DRAFT
  → PRD_REVIEWING
  → PRD_VERIFIED
  → DEVELOPMENT_READY
  → DEVELOPMENT_RUNNING
  → TASK_VERIFIED
  → FINAL_AUDIT_PASSED
  → DEPLOYMENT_DECISION_REQUIRED
  → VERIFIED_NOT_DEPLOYED | DEPLOYED | ROLLED_BACK | FAILED
```

Every state transition is written to the interaction ledger with references to corresponding PRD, task, test, or deployment evidence.

## Three-Worker PRD Gate

The Main Worker generates a PRD with a fixed structure: background, goals, roles, user stories, happy/exception flows, business rules, data and states, permissions, scope/non-goals, acceptance criteria, test intent, assumptions, risks, and dependencies.

Every requirement, user story, rule, acceptance criterion, and test intent has a stable ID and source tag: `explicit`, `inferred`, `default`, or `project-context`.

After the Main Worker produces a PRD version, schedule two independent contexts:
- Product review Worker (`product-review`): checks goals, value, scope, flows, business rules, omissions, and conflicts.
- Engineering review Worker (`engineering-review`): checks testability, task breakdown, dependencies, permissions, data, failure paths, and engineering feasibility.

The two child Workers may read only: the original requirement, project facts, the current PRD version, and review rules. They must not read the Main Worker's hidden reasoning, the other child's result, or unfrozen historical drafts.

`PRD_VERIFIED` may be written only when all of these hold simultaneously:

```text
Both Workers status=succeeded
+ Both Workers verdict=pass
+ No high-risk block
+ Acceptance criteria, task dependencies, and verification plan complete
+ No unresolved blocked assumptions
```

If either Worker returns `revise` or `block`, the Main Worker must produce a new PRD version and create two fresh independent contexts. Review results are never visible to each other.

## Worker Interaction Ledger

Each message includes at least:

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

Only messages with `action=execute` and `to` pointing to the current Worker enter its execution queue. `inform` only records facts and never triggers execution. The ledger is append-only and never overwrites historical rounds.

## Knowledge and Error Feedback Loop

All Worker failures, test failures, acceptance failures, deployment failures, human revisions, retries, and near misses are immediately appended as error events. A background classification Worker proposes `common`, `project`, or `hybrid` scope; human overrides outrank automatic suggestions.

Read boundaries, promotion criteria, and directory conventions for common and project knowledge follow `references/knowledge-model.md`. Each Worker reads only a size-bounded published `lesson-snapshot` — never all historical logs stuffed into context. Timing for session, task, Worker, development, test, retry, and closeout follows `references/control-plane-startup.md` and `references/rsi-provider-adapters.md`.

Fact sources, File/Prompt/MCP Adapters, injection timing, and the rule of never overwriting user rule files for RSI context injection follow `references/rsi-provider-adapters.md`.

## RSI Usage Reporting Protocol

Every Worker given an RSI snapshot must retain `runId`, `snapshotId`, `workerId`, and itemIds — never rename items in natural language. When MCP is available, the Worker must call `rsi_get_context`, call `rsi_report_usage` as actually applicable, and finish with `rsi_finalize_run`. `loaded` only means MCP returned the item; only explicit Worker-reported `consulted` or `applied` counts toward usage stats.

Without MCP, the Worker Runner calls `/api/rsi/runs/:runId/worker-result` or writes `.product/runs/<runId>/worker-result.json` for import by the control plane. For direct chats in Claude, Codex, Kimi, etc. without MCP, HTTP, or structured file reporting, the system cannot automatically receive model returns or reliably infer whether an item was used; the run stays incomplete until explicit finalize, after which unresolved items become `unknown` — absence of reporting is never interpreted as "unused".

## Verification and Success Evidence

Every acceptance criterion binds verification method, expected result, actual result, and evidence references. For pages, verification prefers browser automation and saves actions, assertions, URL, screenshots, trace, console/network summaries, and download checksums; backend also saves API, business state, and health/smoke evidence.

When required evidence is missing, evidence does not match the current commit/release, or critical console/network errors exist, mark only `FAILED` or `INCONCLUSIVE`.

## Handoffs to Downstream Skills

- After `DEVELOPMENT_READY`, hand `handoff.md` and frozen task/acceptance references to `development-workflow`. The engineering skill continues to own branches, OpenSpec, TDD, domain reviews, commits, and merges.
- After all tasks, verification, and final audit complete, enter `DEPLOYMENT_DECISION_REQUIRED`.
- When the user explicitly chooses not to deploy, mark `VERIFIED_NOT_DEPLOYED`.
- When the user explicitly chooses to deploy and provides required parameters, read and invoke `service-deployment`; when parameters are missing, generate only a dry-run report — never guess paths, health commands, migration safety, or secrets.

## Required Reference Files

Read by current stage — never copy reference content into a competing rule set:

- `references/intake-routing.md`
- `references/worker-protocol.md`
- `references/control-plane-startup.md`
- `references/knowledge-model.md`
- `references/rsi-provider-adapters.md`
- `references/verification-evidence.md`
- `references/development-workflow-adapter.md`
- `references/service-deployment-adapter.md`

## Progress Report

Use this format during orchestration runs:

```markdown
Current task: <current task>
Gate: <current gate>
Opt-outs: <none | no OpenSpec | no branch | ...>
Evidence: <commands, files, run, or evidence references>
```
