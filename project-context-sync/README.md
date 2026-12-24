# project-context-sync

[English](./README.md) | [简体中文](./README.zh-CN.md)

Maintains a committable, portable `.project-context/` directory as the **single source of truth** for project startup facts, and idempotently projects those facts into Agent entry files such as `.claude/CLAUDE.md`, `.codex/AGENTS.md`, and `.kimi/AGENTS.md`.

## Core Behavior

- **Source of truth**: `.project-context/` holds `project.md`, `conventions.md`, `commands.md`, `architecture.md`, and `targets.json` (plus extra `.md` files if needed).
- **Managed block only**: Only the `<!-- BEGIN PROJECT-CONTEXT:managed --> ... <!-- END PROJECT-CONTEXT:managed -->` block in target files is rewritten; content outside it is untouched.
- **Deterministic CLI** (`scripts/context_sync.py`): `init` → edit `.project-context/*.md` → `preview` → `verify` → `sync`. Repeated `sync` runs produce zero extra diff.
- **Safety red lines**: Rejects absolute paths, `..` traversal, symlink escapes outside the project root, and suspected secrets (tokens, passwords, private keys). Errors report categories and relative paths without echoing secret values.

## When to Use

- Recording project conventions, tech stack decisions, or common commands the user wants remembered.
- Restoring Agent startup files after a fresh `git clone`.
- Syncing the same project facts to Claude, Codex, Kimi, or custom Agent entry files registered in `targets.json`.

## Files

- [`SKILL.md`](./SKILL.md) — workflow, file formats, and safety rules.
- [`scripts/context_sync.py`](./scripts/context_sync.py) — deterministic init/preview/verify/sync CLI.
- [`tests/test_context_sync.py`](./tests/test_context_sync.py) — regression tests for sync, traversal, symlink, and secret checks.

## Usage

```bash
# Run inside a project root (replace <skill-root> with the installed skill path)
python <skill-root>/scripts/context_sync.py init --root .
python <skill-root>/scripts/context_sync.py preview --root .
python <skill-root>/scripts/context_sync.py verify --root .
python <skill-root>/scripts/context_sync.py sync --root .
```

To install the skill itself, copy or symlink this folder into your Agent's skills directory (e.g. `~/.claude/skills/project-context-sync`).

## Related Skills

- [`project-hygiene`](../project-hygiene/README.md) — maintains `.gitignore` (can ignore `.claude/settings.local.json` while keeping shared context) and other baseline files.
- [`context-handoff`](../context-handoff/README.md) — one-off session handoff package versus long-term project facts.
