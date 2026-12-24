# Control Plane Startup and Reuse

## Preflight on Every Run

Before each run, `prodflow` ensures the local control plane is available in this fixed order:

1. Determine project root and shared knowledge root.
2. Check `/healthz` and `/readyz` at the fixed loopback address and port.
3. Read runtime metadata and verify project root, shared knowledge root, service version, PID, and port.
4. When not listening, start a controlled Node child process via `ensureControlPlane`.
5. Reuse when already bound to the same project; block without sending termination signals when bound to a different project or occupied by an unknown process.
6. Create the run and `interaction.jsonl` only after `/readyz` passes.
7. After creating the run, prepare the first RSI snapshot and write `snapshotId`, `sourceHash`, and `contentHash` into the run audit so subsequent Workers can resume from them.

## Manual Startup

Run inside the control plane directory:

```bash
node src/start.mjs \
  --host 127.0.0.1 \
  --port 43100 \
  --projectRoot /absolute/path/to/project \
  --sharedKnowledgeRoot /absolute/path/to/shared-knowledge \
  --runtimeRoot /absolute/path/to/project/.product/control-plane/run \
  --serviceVersion 0.1.0
```

`runtime.json` is written to the runtime directory. The service listens only on loopback; open the console at `http://127.0.0.1:43100/`.

## Standalone MCP Startup

MCP occupies no HTTP port and requires no overwrite of `CLAUDE.md` or `AGENTS.md`. Clients needing MCP launch a standalone stdio process:

```bash
npm run mcp --prefix prodflow/references/control-plane -- \
  --projectRoot /absolute/path/to/project \
  --sharedKnowledgeRoot /absolute/path/to/shared-knowledge
```

The client sends JSON-RPC on stdin, and stdout contains only JSON-RPC responses. `mcp.command` and `mcp.args` returned by the control plane injection API can be used directly as client config; `status=available` only means the config is usable — registration is still performed by the client.

## Post-Startup Global Governance Verification

```bash
curl --fail http://127.0.0.1:43100/healthz
curl --fail http://127.0.0.1:43100/readyz
curl --fail http://127.0.0.1:43100/api/global/sync
```

When using the global console for the first time, register the project via `POST /api/global/projects` first, then use the console or `POST /api/global/problems` to write problems. After registering two projects, use the rules diff endpoint to verify common inheritance, project overrides, and hybrid adaptations.

SQLite is not the fact source. When `sharedKnowledgeRoot/control-plane/catalog.sqlite` is deleted, corrupted, or reports `conflict`, run:

```bash
curl --fail -X POST http://127.0.0.1:43100/api/global/sync/rebuild
curl --fail http://127.0.0.1:43100/api/global/sync
```

Treat global query results as up to date only when the rebuild response has `status=synced` and sync returns `isComplete=true`. On rebuild failure, keep the old projection and enter human troubleshooting — never edit SQLite directly.

## Programmatic Orchestrator Call

Orchestrator code should pass a fixed port and runtime directory:

```js
import { ensureControlPlane } from './references/control-plane/src/ensure-control-plane.mjs';

const result = await ensureControlPlane({
  host: '127.0.0.1',
  port: 43100,
  projectRoot: '/absolute/path/to/project',
  sharedKnowledgeRoot: '/absolute/path/to/shared-knowledge',
  runtimeRoot: '/absolute/path/to/project/.product/control-plane/run',
  serviceVersion: '0.1.0'
});
```

`started` in the return means newly launched; `reused` means safely reused. Unknown port occupancy, wrong project binding, startup timeout, and unavailable directories must preserve their stable error codes and stop the current orchestration run.

## RSI Injection Timing

- Session startup or new run creation: call `POST /api/rsi/snapshots` to build the initial global, project, and current three-layer snapshot.
- Task start and Worker creation: reuse the same snapshot; when current-task facts are needed, prepare a new snapshot and write the new ID into corresponding interaction messages.
- Development, testing, and retries: when there are no new facts, restore via `GET /api/rsi/snapshots/:snapshotId`; on failures, near misses, human revisions, or new evidence, call `POST /api/rsi/feedback` first and then prepare an incremental snapshot.
- Run closeout: feedback must land in project fact sources, and common promotion remains gated by knowledge governance and human re-review — unconfirmed candidates are never injected directly into the next default context.
