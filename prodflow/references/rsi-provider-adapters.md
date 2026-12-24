# RSI Context Injection and Provider Adapters

## Fact Sources and Derived Artifacts

RSI's fact sources remain common-knowledge and project-knowledge files; SQLite is only a query projection. The snapshot builder merges verified global, project, and current facts into one `schemaVersion=1` snapshot, recording `snapshotId`, `sourceHash`, `contentHash`, source evidence, and budget.

Derived artifacts live only under project `.product/rsi/`:

```text
.product/rsi/
├── current.json
├── current.md
├── current.manifest.json
├── snapshots/<snapshotId>.json
├── snapshots/<snapshotId>.md
├── providers/<provider>/current.md
├── providers/<provider>/current.manifest.json
└── audit.jsonl
```

Run-level RSI usage facts are written separately to:

```text
.product/runs/<runId>/
├── rsi-usage.jsonl       # Authoritative append-only facts
└── worker-result.json    # Structured fallback report when no MCP (optional)
.product/runs/rsi-usage.sqlite  # Rebuildable stats projection
```

`CLAUDE.md`, `AGENTS.md`, and project rule files belong to the user's maintenance scope. Adapters only return import snippets or a Prompt prelude and never overwrite those files.

## Three Access Methods

| Method | Target Tools | Behavior | Result Evidence |
| --- | --- | --- | --- |
| File import | Claude, Codex, Kimi, Cursor, etc. (file-reading tools) | Writes `.product/rsi/providers/<provider>/current.md` and returns an import snippet | Provider manifest, file path, snapshotId, contentHash |
| Prompt prelude | Tools without file import or needing ephemeral sessions | Returns byte-budget-capped text with snapshotId/hash | `promptBytes`, `truncated`, manifest |
| MCP stdio | MCP-capable tools | Read-only queries of snapshot layers, evidence, and manifest | JSON-RPC response, snapshotId, stable error codes |

All three consume the same snapshot and never reclassify or rewrite facts on their own. MCP queries do not write knowledge facts by default; usage is received explicitly by the control plane and written to run facts. SQLite is only a rebuildable stats projection — JSONL is the authoritative fact source.

## Usage Reporting and Stages

Every injected RSI item is tracked under the same `runId`, `snapshotId`, `workerId` through these stages:

| Stage | Meaning | Produced By | Counts as Semantic Use? |
| --- | --- | --- | --- |
| `injected` | Provider prepared file, Prompt, or MCP config | Adapter | No — proves preparation only |
| `loaded` | Worker received this item via `rsi_get_context` | MCP Server | No — proves tool return only |
| `consulted` | Worker declared it consulted the item during analysis | Worker report | Yes — explicit declaration |
| `applied` | Worker declared it applied the item to the result with evidence refs | Worker report / later acceptance | Yes — still subject to evidence gates |
| `unknown` | Still no `consulted`/`applied` report at run end | `rsi_finalize_run` | No — means unknown, not unused |

`loaded` proves only that MCP returned content — not that the model understood or adopted it. `consulted` and `applied` must be declared by the Worker via MCP, HTTP, or file reporting; the system cannot reliably infer implicit use from plain chat text. Without a report, the run stays incomplete, and only explicit finalize marks unresolved items as `unknown`.

The control plane writes usage facts to both `.product/runs/<runId>/rsi-usage.jsonl` and `.product/runs/rsi-usage.sqlite`; duplicate reports with identical identity and stage are idempotent.

## Provider Snippets

The File Adapter result returns a provider-specific import snippet:
- Claude: `@.product/rsi/providers/claude/current.md`
- Codex (literal snippet emitted by the adapter): `请先读取 .product/rsi/providers/codex/current.md，再回答当前任务。`
- Kimi (literal snippet emitted by the adapter): `请先读取 .product/rsi/providers/kimi/current.md，再回答当前任务。`
- Other tools: reading prompt from the generic Adapter, or Prompt prelude.

These snippets are entry hints passed to the target tool — not a new fact source.

## MCP Tools

The MCP Server uses stdio JSON-RPC and is not exposed over the control plane's HTTP port:
- `rsi_get_context`: read global, project, and current layers by `snapshotId`.
- `rsi_get_evidence`: read an item's evidence references and source scope.
- `rsi_get_manifest`: read source hash, content hash, and provider-agnostic manifest.
- `rsi_report_usage`: report this Worker's `consulted` or `applied` declaration for RSI items with evidence refs.
- `rsi_finalize_run`: declare this Worker has finished reporting; only unresolved injected items then move to `unknown`.

Tools read only persisted snapshots. When `snapshotId` does not exist, a layer name is invalid, or an item is missing, they return `isError=true` with a stable error code — never fake success.

When a Worker calls `rsi_get_context`, the response's `usageProtocol` provides this run's `runId`, `snapshotId`, `workerId`, report tool name, and finalize tool name. The Worker must echo these identities verbatim when reporting back — never rewrite item identity.

## Injection Timing

1. Session start: control plane builds an initial snapshot for the current project and prepares File Adapter or MCP query entry.
2. Task start: append current-task facts to the current layer and record the same `snapshotId` and manifest.
3. Worker creation: Main Worker and the two independent review Workers each read the same snapshot content while keeping their own context boundaries.
4. Development, testing, and retries: restore original snapshot when no new facts exist; regenerate an incremental snapshot on new verification, failures, or human edits.
5. Closeout and feedback: hand pre-success near misses, failures, revisions, and evidence to the control plane to write back to project fact sources; the next run admits them through governance gates.

File suits stable startup import, Prompt suits one-off tasks, and MCP suits on-demand evidence lookups mid-run. All three may be enabled together, but must show the same `snapshotId` and `contentHash`.

## Control Plane Invocation

After snapshot preparation, the control plane triggers injection explicitly:

```bash
curl --request POST \
  'http://127.0.0.1:<port>/api/rsi/snapshots/RSI-SNAPSHOT-<UUID>/inject/claude' \
  --header 'Content-Type: application/json' \
  --data '{"mode":"file","runId":"RUN-003","workerId":"main-worker"}'
```

Request `mode` can be `file`, `prompt`, or `mcp`. Always inspect returned `status`: `injected` means file or Prompt is ready, `available` means MCP startup config is available, and `fallback` means a downgrade happened. On failure, HTTP responds with a stable error code and audit records `failed`.

Every invocation appends a JSON record to `.product/rsi/audit.jsonl`. That file holds run evidence only and is never read as knowledge context; common or project knowledge still enters future RSI snapshots only through governance gates.

## Standalone MCP Command

```bash
npm run mcp --prefix prodflow/references/control-plane -- \
  --projectRoot /absolute/path/to/project \
  --sharedKnowledgeRoot /absolute/path/to/shared-knowledge \
  --workerId main-worker
```

MCP clients speak JSON-RPC over stdin/stdout. stdout carries no logs, startup errors go to stderr, and the process exits cleanly after the client closes stdin. MCP reads snapshots only — it never auto-writes feedback or knowledge facts.

## Worker Reporting Methods

### MCP Reporting (Preferred)

Worker reads context first, then reports actual usage, then finalizes:

```json
{
  "runId": "RUN-003",
  "workerId": "main-worker",
  "snapshotId": "RSI-SNAPSHOT-<UUID>",
  "usages": [
    {
      "itemId": "guardrail-api-error",
      "stage": "consulted",
      "evidenceRefs": ["handoff.md#acceptance-1"]
    },
    {
      "itemId": "lesson-browser-retry",
      "stage": "applied",
      "evidenceRefs": ["verification/evidence/browser-001.json"]
    }
  ]
}
```

Then call `rsi_finalize_run`. Report tools are handled by the Control Plane: append JSONL facts first, then update SQLite stats; duplicate reports with the same identity and stage are idempotent.

### HTTP Reporting

When MCP is unavailable but the Worker Runner can send HTTP, call:

```http
POST /api/rsi/runs/RUN-003/worker-result
Content-Type: application/json

{
  "workerId": "main-worker",
  "snapshotId": "RSI-SNAPSHOT-<UUID>",
  "complete": true,
  "rsiUsage": [
    {"itemId":"guardrail-api-error","stage":"consulted","evidenceRefs":["handoff.md#acceptance-1"]}
  ]
}
```

### File Reporting

Direct chats usually bypass the Worker Runner, so the system cannot automatically receive model returns. If the host tool can save structured results, write `.product/runs/<runId>/worker-result.json` with the same `workerId`, `snapshotId`, `complete`, and `rsiUsage` fields shown in the HTTP example, and have the control plane import it. When neither MCP nor structured file/HTTP reporting exists, keep the run incomplete until imported by a human or subsequent Worker — never interpret "no report seen" as "unused".

## Usage Boundaries

- `unknown`, `pending`, `candidate`, `excluded`, and `deprecated` never enter the default executable context.
- Project layer may override the common layer, but must retain `conflictRefs` and both sides' sources.
- Snapshots are bounded by both item count and byte size; truncation returns `omittedItems` and `omittedByLayer`.
- On Adapter failure, it returns `fallback` or a stable error; callers must decide on retry based on `status` and never treat failure as injected.
