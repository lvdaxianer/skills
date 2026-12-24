---
name: git-branch-worktree-convention
description: Project-level task branch and worktree convention. Use whenever creating or validating task branches, selecting a change integration branch, recording SOURCE_BRANCH, merging a completed task, or protecting the original checkout.
---

# Git Branch and Worktree Convention

Use one confirmed integration branch for a change, then create every task
branch from that branch and merge every completed task back into it. `dev` is
only an example: the integration branch is the branch the user confirms when
the first task begins.

This skill defines branch names, source-branch traceability, and integration
rules. `using-git-worktrees` owns safe worktree creation mechanics;
`development-workflow` owns when each gate occurs; and `commit` owns commit
message format.

## Model

```text
confirmed integration branch (for example: dev)
  ├─ task 1 branch -> verify -> merge back into dev
  ├─ task 2 branch -> verify -> merge back into dev
  └─ task N branch -> verify -> merge back into dev

end state: remain on dev, which contains every merged task
```

There is no parent/change branch. Do not create a branch merely to aggregate
task branches. The integration branch is the only aggregation point.

## Authority and Conflicts

| Concern | Authoritative source |
| --- | --- |
| Task branch name, integration source, `SOURCE_BRANCH`, merge target, original-checkout protection | This skill |
| Worktree creation safety and baseline verification | `using-git-worktrees` |
| Workflow timing, task gates, and final integration | `development-workflow` |
| Commit message format | `commit` |
| Force-push, reset, hook skipping, and destructive Git operations | Project/global Git rules |

Follow the more specific authority when instructions overlap. Do not duplicate
or weaken another skill's safety rules.

## Integration Branch

### Select it once

At the first task of a change:

1. Read the checked-out branch with `git branch --show-current`.
2. Stop if Git reports a detached `HEAD`.
3. Ask the user: `Current branch is <branch> — should we use it as the integration branch for this change?`
4. After confirmation, record that exact branch name as `INTEGRATION_BRANCH`
   in the current change/task context.

The confirmed branch can be `dev`, `release/*`, `main`, or another valid
working branch. Never assume that a branch literally named `dev` exists.

### Keep it fixed for the change

- Every task branch for the change starts from `INTEGRATION_BRANCH`.
- Every completed task merges back into that same branch.
- Before starting the next task, switch to `INTEGRATION_BRANCH`; it now
  includes the preceding task's merge.
- Do not replace the integration branch because the operator happens to switch
  branches mid-change. Ask before changing it; changing it starts a new
  integration boundary.

## Task Branch Naming

Use one task branch per OpenSpec task or other independently verifiable task.

```text
features/✅<change-id>-T<task-num>--<task中文名>
fixes/✅<change-id>-T<task-num>--<子问题中文名>
```

Examples:

```text
features/✅CHG-001-T1--支付模块改造
features/✅CHG-001-T2--库存扣减逻辑
fixes/✅BUG-055-T1--添加乐观锁
```

Rules:

- `✅` (U+2705) identifies a task branch.
- `<change-id>` is uppercase letters, a hyphen, then digits, such as
  `CHG-001` or `BUG-055`.
- `-T<task-num>` identifies the task number.
- The Chinese task description contains at least three Chinese characters and
  has no spaces or shell-special characters.
- All tasks belonging to the same change use the same `<change-id>` and the
  same `INTEGRATION_BRANCH`.
- Do not use `📦` parent branches.

Validation regex:

```regex
^(features|fixes)/✅[A-Z]+-[0-9]+-T[0-9]+--[一-龥]{3,}$
```

Before creating a task branch, confirm it matches the regex and that no local
branch or worktree already uses the name.

## Worktree and Source Recording

All task worktrees live under:

```text
.claude/worktrees/<full-task-branch-name>/
```

The worktree root must be ignored by Git before creation. Use the safety and
directory checks from `using-git-worktrees` before running the commands below.

Record the merge target before any task-owned work begins. In the task
worktree, create `.source_branch` containing exactly:

```text
SOURCE_BRANCH=<INTEGRATION_BRANCH>
```

For example, a task created from `dev` contains:

```text
SOURCE_BRANCH=dev
```

`.source_branch` is local worktree metadata. It tells the completion step the
only branch that may receive this task's merge.

## Procedures and Checklists

Execute the step-by-step shell procedures from `references/procedures.md` (create branch/worktree, write `.source_branch` and git exclude, verify setup, merge `--no-ff` with ancestry check, remove worktree and local branch non-forcibly, and start the next task from the updated integration branch).

Validation checklists live in `references/procedures.md` under "Validation Checklists" — run them before the first task, before each task, and before task cleanup.

Core procedure reminders (full commands in `references/procedures.md`):
- Create worktrees under `.claude/worktrees/<full-task-branch-name>/` only after confirming `.claude/worktrees/` is gitignored.
- Write `SOURCE_BRANCH=<INTEGRATION_BRANCH>` into `<task-worktree>/.source_branch` and exclude `.source_branch` via the worktree git dir `info/exclude` before any task-owned edits.
- Merge only with `git merge --no-ff` from a clean integration checkout after gates pass, then confirm `git merge-base --is-ancestor` before non-forced `git worktree remove` and `git branch -d`.
- Never use `git worktree remove --force` or `git branch -D` to bypass a failed gate.

## Non-Negotiable Rules

- Use a task branch and dedicated worktree for every independently verifiable
  implementation task.
- Confirm the integration branch once at the beginning of a change; do not
  silently change it later.
- Create every task branch from the confirmed integration branch.
- Merge every task only into the `SOURCE_BRANCH` recorded in its worktree.
- Start each later task from the integration branch after prior task merges.
- Do not create or use parent aggregation branches.
- Do not edit task files or create task commits from the original checkout.
- Do not delete a task worktree or branch until its merge is verified by the
  ancestry check.
