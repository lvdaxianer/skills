# Worker Interaction Protocol

## Worker Roles

| Worker | Responsibility | May Read | May Not Read |
|---|---|---|---|
| `main-prd` | Generate and revise PRD | Original requirement, project facts, rules, frozen knowledge snapshot | Other Workers' hidden reasoning |
| `product-review` | Check goals, value, scope, flows, business rules | Original requirement, current PRD, rules, frozen knowledge snapshot | `engineering-review` interim results |
| `engineering-review` | Check testability, dependencies, tasks, engineering risk | Original requirement, current PRD, rules, frozen knowledge snapshot | `product-review` interim results |
| `verification` | Execute acceptance and collect evidence | Frozen PRD, tasks, acceptance contracts, environment references | Unfrozen PRD drafts |
| `knowledge-classifier` | Propose error scope and reuse suggestions | Error events, evidence references, classification rules | Hidden reasoning and unrelated raw project materials |

## Input Snapshot

Each Worker round binds to an immutable snapshot:

```yaml
snapshot_id: SNAP-...
run_id: RUN-...
prd_version: prd-v1
source_refs: []
rule_refs: []
lesson_refs: []
context_hash: sha256:...
```

Workers may read files referenced by the snapshot, but must not modify the snapshot. After a PRD revision, create a new version and a new snapshot.

## Message Fields

```yaml
message_id: MSG-...
run_id: RUN-...
round: 1
from: main-prd
to: product-review
kind: inform | request | response | ack | block
action: none | execute
status: pending | processing | succeeded | failed | blocked
verdict: pass | revise | block | null
correlation_id: REVIEW-...
input_refs: []
output_refs: []
created_at: ...
```

`status` indicates whether the Worker's action completed; `verdict` expresses the review conclusion. When a review succeeds but finds requirement problems, `status=succeeded` with `verdict=revise` is valid.

## Routing and Barriers

- Only messages with `action=execute` and `to` equal to the current Worker enter its pending execution queue.
- `inform` only records facts and never triggers Worker actions.
- Outputs of the two PRD review Workers are invisible to each other before the round barrier closes.
- The Main Worker consumes review results only after both review results have been persisted.
- Any `block` prevents moving to the next state; `revise` produces the next PRD version.
- The message ledger is append-only; duplicate delivery must be handled idempotently via `message_id` or `correlation_id`.

## Auditable Output

Workers never write hidden chain-of-thought. They must write structured issues, evidence references, conclusions, required actions, and brief verifiable reasons. Failures, timeouts, retries, and human overrides must all be written to the ledger.
