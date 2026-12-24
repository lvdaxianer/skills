# git-branch-worktree-convention

[English](./README.md) | [简体中文](./README.zh-CN.md)

Project-level **Git branch and worktree convention**: pick one confirmed integration branch for a change, create every task branch from that branch, and merge every completed task back into it — protecting the original checkout throughout. `dev` is only an example of an integration branch.

## What It Defines

- **Integration branch model**: Selected once (confirmed with the user when the first task begins) and fixed for the whole change. No extra "parent/change aggregation branch" — the integration branch itself is the only aggregation point. End state: remain on the integration branch containing all merged tasks.
- **Task branch naming**: `features/✅<change-id>-T<task-num>--<task中文名>` and `fixes/✅<change-id>-T<task-num>--<子问题中文名>` (emoji ✅ prefix + Chinese task name by convention), with exact regex validation.
- **`SOURCE_BRANCH` traceability**: Recorded in worktree metadata (e.g. `.source_branch`) so completed tasks merge back to the confirmed integration branch — also used by `task-closeout-audit` to find merge targets safely.
- **Worktree creation, merge-back, next-task start, and original checkout protection**: Original checkout stays clean/unmodified for hand work; merges run from the clean checkout/worktree holding the integration branch.
- **Validation checklists**: Before first task, before each task, before task cleanup, and non-negotiable rules (including never using force-push/reset/hook-skipping shortcuts without authorization).

## Authority Boundaries

| Concern | Owner |
| --- | --- |
| Branch name, integration source, `SOURCE_BRANCH`, merge target, original checkout protection | **This skill** |
| Safe worktree creation mechanics | `using-git-worktrees` (external skill) |
| Workflow timing and task gates | `development-workflow` |
| Commit message format | `commit` |

## Files

- [`SKILL.md`](./SKILL.md) — model, authority boundaries, integration/naming/source rules, core reminders, and non-negotiable rules.
- [`references/procedures.md`](./references/procedures.md) — copy-ready branch/worktree creation, `.source_branch` recording, merge/cleanup, next-task, checkout protection commands, and validation checklists.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/git-branch-worktree-convention`). Used whenever creating/validating task branches or worktrees, merging a completed task, or running `task-closeout-audit`.

## Related Skills

- [`development-workflow`](../development-workflow/README.md) — invokes these branch/worktree gates in its mandatory loop.
- [`task-closeout-audit`](../task-closeout-audit/README.md) — relies on `SOURCE_BRANCH` metadata and integration evidence at closeout.
- [`project-hygiene`](../project-hygiene/README.md) — keeps `.claude/worktrees/` properly gitignored.
