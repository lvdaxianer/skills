# Branch and Worktree Step-by-Step Procedures

> Copy-ready creation, merge, next-task, and checkout-protection procedures plus validation checklists. Back to [SKILL.md](../SKILL.md).

## ## Create a Task Branch and Worktree

`git worktree add -b` creates and checks out the branch in one operation. It
is the worktree-safe equivalent of `git checkout -b <task-branch>`.

Run these commands from the clean checkout of the confirmed integration branch:

```bash
INTEGRATION_BRANCH=$(git branch --show-current)
TASK_BRANCH='features/✅CHG-001-T1--支付模块改造'
TASK_WORKTREE=".claude/worktrees/$TASK_BRANCH"

# Confirm INTEGRATION_BRANCH with the user before the first task.
test -n "$INTEGRATION_BRANCH" || { echo 'detached HEAD'; exit 1; }
test -z "$(git status --porcelain)" || { echo 'integration checkout is dirty'; exit 1; }
git show-ref --verify "refs/heads/$INTEGRATION_BRANCH"
if git show-ref --verify --quiet "refs/heads/$TASK_BRANCH"; then
  echo "task branch already exists: $TASK_BRANCH"
  exit 1
fi
test ! -e "$TASK_WORKTREE" || exit 1

git worktree add "$TASK_WORKTREE" -b "$TASK_BRANCH" "$INTEGRATION_BRANCH"
```

Then, before the first edit or commit, write the source record in the new
worktree:

```bash
TASK_GIT_DIR=$(git -C "$TASK_WORKTREE" rev-parse --git-dir)
mkdir -p "$TASK_GIT_DIR/info"
printf '.source_branch\n' >> "$TASK_GIT_DIR/info/exclude"
printf 'SOURCE_BRANCH=%s\n' "$INTEGRATION_BRANCH" > "$TASK_WORKTREE/.source_branch"
```

Verify the setup:

```bash
git worktree list --porcelain
git -C "$TASK_WORKTREE" branch --show-current
git -C "$TASK_WORKTREE" status --short
cat "$TASK_WORKTREE/.source_branch"
```

All task edits, tests, and commits occur inside `TASK_WORKTREE`.

## ## Merge a Completed Task

Merge only after the task's required tests, review, and workflow gates pass.
Read `.source_branch` from the task worktree instead of guessing the target.

```bash
TASK_WORKTREE='.claude/worktrees/features/✅CHG-001-T1--支付模块改造'
TASK_BRANCH=$(git -C "$TASK_WORKTREE" branch --show-current)
INTEGRATION_BRANCH=$(cut -d= -f2 "$TASK_WORKTREE/.source_branch")

# Use the clean checkout/worktree where the integration branch is checked out.
git switch "$INTEGRATION_BRANCH"
test -z "$(git status --porcelain)" || { echo 'integration checkout is dirty'; exit 1; }
git show-ref --verify "refs/heads/$INTEGRATION_BRANCH"
git merge --no-ff "$TASK_BRANCH"
git merge-base --is-ancestor "$TASK_BRANCH" "$INTEGRATION_BRANCH"
```

If the integration checkout has unrelated uncommitted changes or the merge
conflicts, stop. Preserve those changes and resolve the issue before claiming
the task integrated.

Only after the ancestry check succeeds and the task worktree is clean:

```bash
test -z "$(git -C "$TASK_WORKTREE" status --porcelain)" || {
  echo 'task worktree is dirty'
  exit 1
}
git worktree remove "$TASK_WORKTREE"
git branch -d "$TASK_BRANCH"
git switch "$INTEGRATION_BRANCH"
```

The final `git switch` is intentional: after every task, and after the last
task, remain on the confirmed integration branch.

## ## Start the Next Task

Before creating task `T2`:

1. Return to `INTEGRATION_BRANCH`.
2. Verify it is clean and contains the previous task merge.
3. Create `T2` from `INTEGRATION_BRANCH`, not from `T1` and not from an older
   commit.
4. Record the same `SOURCE_BRANCH=<INTEGRATION_BRANCH>` in `T2`'s worktree.
5. Repeat the normal test, review, merge, and cleanup gates.

This makes the dependency chain explicit:

```text
integration branch at start
  -> task T1 -> merge into integration branch
  -> task T2 starts from updated integration branch
  -> merge into integration branch
```

## ## Original Checkout Protection

Once a task worktree exists, the checkout where the integration branch is
checked out is read-only for that task.

Allowed there:

- Read code and Git history.
- Inspect status, logs, diffs, and blame.
- Switch to the integration branch for the verified merge and cleanup.

Forbidden there:

- Edit task-owned files.
- Create task commits.
- Run task tests that write build, coverage, or log artifacts.
- Change task-related dependencies or configuration.

All task implementation and verification runs in the task worktree. Confirm
the current directory before task work:

```bash
git rev-parse --path-format=relative --git-common-dir 2>/dev/null | grep -q worktrees
```

An exit code of `0` means the command runs from a linked worktree.

## ## Validation Checklists

### Before the first task

- [ ] The current checkout is on a named branch, not detached `HEAD`.
- [ ] The user confirmed the current branch as `INTEGRATION_BRANCH`.
- [ ] The integration checkout is clean.
- [ ] The task branch name matches the task regex.
- [ ] No existing branch or worktree has the task name.
- [ ] `.claude/worktrees/` is ignored.

### Before each task

- [ ] Current branch is the confirmed `INTEGRATION_BRANCH`.
- [ ] The integration checkout is clean.
- [ ] The task branch is created from the current `INTEGRATION_BRANCH` tip.
- [ ] The task worktree records `SOURCE_BRANCH=<INTEGRATION_BRANCH>`.
- [ ] Edits, tests, and commits run only in the task worktree.

### Before task cleanup

- [ ] The task's focused and broader verification gates passed.
- [ ] The task worktree is clean.
- [ ] `.source_branch` identifies an existing integration branch.
- [ ] The integration checkout is clean before merging.
- [ ] `git merge --no-ff <task-branch>` completed successfully.
- [ ] `git merge-base --is-ancestor <task-branch> <integration-branch>` succeeds.
- [ ] The task worktree and branch are removed only after the successful merge.
- [ ] The final checkout is `INTEGRATION_BRANCH`.
