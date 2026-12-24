---
name: project-context-sync
description: >-
  Manage committable, portable project startup context and idempotently sync
  confirmed project facts into Agent directories such as .claude, .codex, and
  .kimi. Use when the user asks to initialize project context, record project
  conventions, restore Agent configuration after cloning, sync context across
  multiple AI tools, or mentions project context, CLAUDE.md, or AGENTS.md.
---

# Project Context Sync

## Core Principles

- `.project-context/` is the single source of truth; files under `.claude`, `.codex`, and `.kimi` are generated outputs.
- Store only stable, confirmed project facts that help future tasks — never chat transcripts or one-off state.
- All persisted paths must be relative to the project root.
- Never store absolute paths, usernames, home directories, machine-specific configuration, temporary directories, tokens, passwords, cookies, private keys, or real secrets.
- Only update the `PROJECT-CONTEXT:managed` block in target files; user content outside the block must be preserved.
- When conflicts, absolute paths, or suspected secrets are found, stop before writing and report them; never silently fix or overwrite.

## When to Use

Use this skill when:
- The user shares new project positioning, tech stack, architectural boundaries, development conventions, or common commands.
- The user asks to "remember this project rule" or "save this information to project context".
- A freshly cloned project needs its startup context restored for multiple Agents.
- `.project-context/` already has content and needs previewing, verification, or re-syncing.
- The same set of project facts needs to be projected into different Agents' startup files.

Do not save content automatically just because of casual conversation. Update the source of truth only when the user explicitly asks to save something, or when the conversation has already confirmed it as a stable project fact.

## Project Source of Truth

After initialization, the project should contain:

```text
.project-context/
├── project.md       # Project purpose, tech stack, modules, and directories
├── conventions.md   # Coding, branching, commit, and testing conventions
├── commands.md      # Install, dev, test, build, and deploy commands
├── architecture.md  # Architecture, boundaries, dependencies, and key decisions
└── targets.json     # Registry of Agent target files
```

Additional `.md` files may be added. The sync tool reads them in filename order and skips `README.md` and `targets.json`.

Use relative paths where recommended:

```text
src/main.ts
packages/api
docs/architecture.md
<project-root>/scripts/check.sh
```

Forbidden to write:

```text
<unix-absolute-project-path>/src/main.ts
<home-directory>/project/src/main.ts
<windows-absolute-project-path>\src\main.ts
```

## Workflow

### 1. Initialize

Run from the target project root:

```bash
python <path-to-project-context-sync>/scripts/context_sync.py init --root .
```

Initialization creates missing `.project-context/` starter files and the default target registry, and generates:

- `.claude/CLAUDE.md`
- `.codex/AGENTS.md`
- `.kimi/AGENTS.md`

Target file names are not a hardcoded contract; if a project uses different Agent entry files, edit `targets.json` first and then run `preview`.

### 2. Record New Information

Write user-provided or confirmed facts into the most appropriate `.project-context/*.md` file:

- Project purpose, tech stack, and modules → `project.md`
- Standards and non-negotiable conventions → `conventions.md`
- Repeatable commands → `commands.md`
- Architectural boundaries and key decisions → `architecture.md`

Merge with existing content and avoid duplicate entries. Do not convert absolute paths and write them in; use relative paths or the `<project-root>` placeholder.

### 3. Preview, Verify, Sync

```bash
python <path-to-project-context-sync>/scripts/context_sync.py preview --root .
python <path-to-project-context-sync>/scripts/context_sync.py verify --root .
python <path-to-project-context-sync>/scripts/context_sync.py sync --root .
```

Order of execution: run `preview` first, then `verify`, and run `sync` only after confirming there are no warnings. `preview` does not write files; `verify` does not write files; never continue to sync after any verification failure.

## `targets.json` Format

The config stores only project-relative target files:

```json
{
  "targets": [
    {"name": "claude", "file": ".claude/CLAUDE.md"},
    {"name": "codex", "file": ".codex/AGENTS.md"},
    {"name": "kimi", "file": ".kimi/AGENTS.md"}
  ]
}
```

Absolute paths, `..` path traversal, symlinks pointing outside the project root, and machine-specific paths are forbidden. If a target file is not applicable, edit the registry instead of modifying the sync script.

## Managed Block

Synced output uses these markers:

```markdown
<!-- BEGIN PROJECT-CONTEXT:managed -->
<!-- generated from .project-context/; edit the source instead -->
<!-- END PROJECT-CONTEXT:managed -->
```

Repeated syncs must be idempotent. Content outside the managed block belongs to the project maintainers and must never be deleted, reordered, or overwritten by the skill. If markers are incomplete or multiple blocks exist, fix the target file or remove the conflicting markers before retrying.

## Safety and Error Handling

- When reporting suspected secrets, report only the category and relative file path — never echo suspected secret values in error output.
- Explicit placeholders such as `CHANGE_ME` and `<placeholder>` are allowed; real values must be removed.
- On absolute paths, credentials, private keys, illegal targets, or symlink escapes, commands must fail without writing to any target.
- At runtime you may use an absolute local path to locate the project, but never write it into `.project-context/`, target files, or persisted config, and avoid printing it in normal summaries.
- Keep existing files intact on failure; never "fix" conflicts by deleting, resetting, or overwriting whole files.

## Completion Check

After each update, confirm:
- `.project-context/` is the authoritative content tracked in Git;
- every `file` in `targets.json` is project-relative;
- `preview` output matches expectations;
- `verify` passes with no absolute paths, secrets, illegal targets, or broken managed blocks;
- after `sync`, each target contains exactly one managed block;
- running `sync` a second time produces no extra diff;
- pre-existing non-managed content in target files is still intact.

Deterministic validation and sync logic lives in `scripts/context_sync.py` in the same directory. After modifying the script, run the tests in the same directory:

```bash
python -B -m unittest discover -s tests -p 'test_*.py'
```
