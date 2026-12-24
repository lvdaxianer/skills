# development-workflow

[English](./README.md) | [简体中文](./README.zh-CN.md)

Mandatory **development workflow entry skill**: enforces a strict loop of brainstorming → user plan approval → integration branch & task worktree → OpenSpec plan → task boundaries/dispatch → TDD RED/GREEN → API doc gate (when applicable) → implementation audit & domain code review → per-task commit and merge → archive/final audit before moving to the next task.

## Explicit User Opt-Outs (Only When Stated Explicitly)

| User says | Effect |
|---|---|
| `"不要 workflow"` / `"不用 workflow"` / `"no workflow"` | Disable this workflow entirely and handle as an ordinary task |
| `"不要 OpenSpec"` / `"不用 OpenSpec"` / `"skip OpenSpec"` | Skip OpenSpec stages; keep a durable task checklist outside OpenSpec |
| `"不要分支"` / `"不要 worktree"` / `"no branch"` | Work and commit directly on the current branch/checkout — skip task branch/worktree and merge-back |
| `"不用检查"` / `"不用审计"` / `"跳过审计"` / `"no audit"` | Skip only the per-task audit gate (other gates still apply) |

Opt-outs are never assumed from silence or task size, compose except full workflow opt-out, and never relax domain skills unless those are explicitly named.

## What It Orchestrates (Domain Authority Delegation)

- Branch/worktree naming, `SOURCE_BRANCH`, original checkout protection → `git-branch-worktree-convention`
- Commit message format → `commit`
- Code-level red lines → `code-review-spec`
- Backend reliability → `backend-reliability-guidelines`
- Frontend interaction → `frontend-interaction-guidelines`
- Logging discipline → `logging-boundaries`
- Baseline files → `project-hygiene`
- REST API docs → `rest-api-documentation`
- Worktree creation mechanics → `using-git-worktrees` (external skill)

Also includes: task worktree closure gate, risk-based standard change tiers, agent dispatch boundaries, mandatory per-task loop, gate rules, and required status report format (including `Opt-outs:` line).

## Files

- [`SKILL.md`](./SKILL.md) — concise entry: opt-outs, flowchart, domain authority delegation, commit rule, status format, and reference-loading table.
- `references/sources-and-stages.md` — pointer skills, canonical rule sources, and stage boundaries.
- `references/openspec-planning.md` — OpenSpec asset layout, validation, and archive rules.
- `references/worktree-closure-and-tiers.md` — worktree closure gate and S/M/L risk tiers.
- `references/dispatch-and-task-loop.md` — task boundary fields, agent concurrency caps, and the 29-step task loop.
- `references/gate-rules.md` — complete gate checklist.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/development-workflow`) together with its companion skills in this repo. Note this skill is strict by default — use explicit opt-outs above when you want a lighter loop. For product-level orchestration with PRD gates and RSI context, see `prodflow`.

## Related Skills

- [`prodflow`](../prodflow/README.md) — higher-level product delivery orchestrator that hands off `DEVELOPMENT_READY` tasks here.
- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — branch and worktree conventions used inside the loop.
- [`commit`](../commit/README.md) — per-task commit message convention.
