# task-closeout-audit

[English](./README.md) | [简体中文](./README.zh-CN.md)

Audits task branches and worktrees in a Git repository and safely integrates or cleans up eligible resources. **Invoked only explicitly via `/task-closeout-audit`** — and **always answers the user in Chinese** (the skill instructions are in English, but the user-facing report contract mandates Chinese).

## What It Does

1. Runs [`scripts/audit_task_closeout.sh`](./scripts/audit_task_closeout.sh) to produce machine-readable `TASK|...`, `ORPHAN_WORKTREE|...`, `evidence:`, `cleanup:`, and `SUMMARY|...` records.
2. Automatically integrates tasks that still have pending content (unmerged commits or local changes) when `.source_branch` points to an existing local source branch and all safety checks pass.
3. Cleans up worktrees and local branches that have no pending content once path, current-worktree, lock, and branch-deletion checks pass — even when merge evidence is unmerged/unknown.
4. Formats the final answer as a Chinese report with a fixed Chinese table and summary counts.

## Safety Boundaries

- Never guesses merge targets when source metadata is missing or the source branch is gone.
- Never touches current, locked, out-of-scope, dirty-source, or conflicted resources.
- Never deletes remote branches, never cleans orphan worktrees, never resets user changes in a source worktree.
- If worktree removal fails, it never proceeds to delete the associated branch.
- Deleting local branches removes local evidence of history — the report explicitly notes this limitation.

## Files

- [`SKILL.md`](./SKILL.md) — workflow, safety boundaries, and status-to-Chinese mapping.
- [`scripts/audit_task_closeout.sh`](./scripts/audit_task_closeout.sh) — deterministic audit and cleanup script (Bash + Git only).
- [`tests/test_audit_task_closeout.sh`](./tests/test_audit_task_closeout.sh) — temporary-repo regression tests.
- [`evals/evals.json`](./evals/evals.json) — evaluation prompts for explicit invocation, safety, and Chinese output.

## Usage and Testing

Invoke `/task-closeout-audit` inside a Git repository. To run tests manually:

```bash
bash <skill-root>/tests/test_audit_task_closeout.sh
```

## Related Skills

- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — branch naming and integration conventions that this audit relies on.
- [`context-handoff`](../context-handoff/README.md) — session handoff package for unfinished work.
