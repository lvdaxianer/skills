# Task Worktree Closure Gate and Risk Tiers

> Cleanup allowlist, closure checks, and S/M/L risk-based evidence scaling rules. Back to [SKILL.md](../SKILL.md).

## ## Task Worktree Closure Gate

Task branches eligible for this workflow's cleanup MUST match one of these local
branch namespaces:

```text
features/*
fixes/*
```

This allowlist includes names with or without the `✅` marker. These branches
are task branches, not long-lived integration branches. They MUST remain in
their dedicated worktree until the task has passed every required verification
and has been merged into the recorded `SOURCE_BRANCH`. This workflow MUST NOT
delete local branches outside these namespaces or any remote branch.

The commit gate is hard: before `git commit`, the task MUST have passed RED,
GREEN, broader verification, plan-implementation consistency audit,
`code-review-spec`, all applicable domain gates, the per-task audit, the
OpenSpec task marker, and the `project-hygiene` secret/artifact check. A task
branch MUST NOT receive a workflow commit before these conditions pass.

The closure gate is a separate hard gate. Before removing a task worktree or
branch, read `.source_branch` and verify all of the following:

```bash
SOURCE_BRANCH=$(cut -d= -f2 "$TASK_WORKTREE/.source_branch")
TASK_BRANCH=$(git -C "$TASK_WORKTREE" branch --show-current)
test -n "$SOURCE_BRANCH"
case "$TASK_BRANCH" in
  features/*|fixes/*) ;;
  *) echo "task branch is outside cleanup allowlist: $TASK_BRANCH"; exit 1 ;;
esac
test -z "$(git -C "$TASK_WORKTREE" status --porcelain)"
test -z "$(git -C "$SOURCE_CHECKOUT" status --porcelain)"
git -C "$SOURCE_CHECKOUT" merge-base --is-ancestor "$TASK_BRANCH" "$SOURCE_BRANCH"
```

Only when every check succeeds MAY the workflow run:

```bash
git worktree remove "$TASK_WORKTREE"
git branch -d "$TASK_BRANCH"
```

`git worktree remove --force`, `git branch -D`, deleting an unmerged task
branch, deleting a dirty worktree, deleting a branch outside the allowlist, or
deleting a remote branch are prohibited as task closeout actions. A successful
`git worktree remove` MUST remove both the local worktree directory and its Git
worktree registration before `git branch -d` is attempted. If any closure check
fails, report the exact failed condition and preserve the worktree and branch
until the condition is repaired or explicitly resolved.

## ## Risk-Based Standard Change Tiers

OpenSpec remains mandatory by default for every persisted change unless the user
explicitly opts out. Risk tiers only scale evidence depth; they do not remove
OpenSpec traceability, required gate order, task completion markers, commits,
final audit, or OpenSpec archive.

Classify standard changes primarily by behavior risk and secondarily by file
count or module span before implementation:

- S-tier: localized low-risk behavior changes, such as a small bug fix, a local
  validation adjustment, or a narrow test/configuration update. Keep an OpenSpec
  change by default, but use compact proposal, design, task, spec, verification,
  and review evidence. A single task is usually enough. Do not add subagent
  orchestration when the task is better handled directly; record the direct
  execution fallback reason before RED.
- M-tier: normal feature, bugfix, configuration, test, documentation, or
  refactoring changes with clear behavior risk and bounded module impact. Use
  the complete workflow with concise evidence, focused task boundaries, focused
  and broader verification commands, and canonical review. Dispatch subagents
  only when clear ownership boundaries make delegation useful and safe.
- L-tier: broad or risk-sensitive standard changes, including cross-module
  behavior, public contract changes, migrations, permissions, concurrency, data
  consistency, or architecture-boundary work. Use the fullest task breakdown,
  risk notes, verification scope, and review evidence. Prefer smaller task
  commits, reduce implementation concurrency for shared or high-risk areas, and
  run the strongest relevant broader verification.

Tiers scale evidence depth; they do not remove gate order. If the tier is
unclear, choose the higher-risk tier until evidence supports a narrower scope.
