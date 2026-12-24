# development-workflow Handoff Protocol

## Handoff Preconditions

The product orchestrator may hand off only when run state is `DEVELOPMENT_READY`. The handoff adapter re-reads the project fact store and confirms:
- `prd/prd-verified.json` is structurally complete and its version matches both the run record and `handoff.json`.
- `tasks.json` is non-empty and each task has a stable ID, acceptance link, and verification plan.
- Every PRD acceptance criterion is covered by tasks and `handoff.json` has complete acceptance references.
- Both product review and engineering review are referenced, and no `blocked` assumptions remain.

If any condition fails, return `DEVELOPMENT_HANDOFF_BLOCKED`, do not write a development execute message, and never fake `DEVELOPMENT_RUNNING`.

## Automatic Handoff

After gates pass, the adapter generates `handoff.md` in the project fact store and appends one message to `development-workflow`:

```yaml
kind: request
action: execute
status: pending
from: prodflow
to: development-workflow
input_refs:
  - .product/runs/<runId>/handoff.md
  - .product/runs/<runId>/prd/prd-verified.json
  - .product/runs/<runId>/tasks.json
```

Only messages targeting `development-workflow`, with action `execute` and status `pending`/`processing`, enter the engineering skill's execution queue. The adapter also updates run state to `DEVELOPMENT_RUNNING` and appends an audit event; repeated calls return the existing request without re-sending.

## Engineering Skill Authority Boundary

The handoff adapter neither copies nor replaces `development-workflow` rules. The engineering skill continues to own user plan confirmation, task worktrees, OpenSpec, TDD RED/GREEN, domain reviews, per-task commits, merges, and final audit. The product orchestrator supplies only frozen inputs and replayable references.

After development completes, the engineering side must write back test, acceptance, and audit evidence before the product orchestrator enters `TASK_VERIFIED` and the final deployment decision — deployment is always handed to `service-deployment` only after final explicit user authorization.
