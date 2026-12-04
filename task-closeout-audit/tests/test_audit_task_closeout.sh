#!/usr/bin/env bash
# 测试脚本使用多个临时仓库，验证自动清理行为及其安全边界。
set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
AUDIT_SCRIPT="$SCRIPT_DIR/../scripts/audit_task_closeout.sh"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/task-closeout-audit.XXXXXX")"
trap 'rm -rf "$fixture"' EXIT

configure_repo() {
  local repo="$1"
  mkdir -p "$repo/.claude/worktrees/features" "$repo/.claude/worktrees/fixes"
  git init -q -b master "$repo"
  git -C "$repo" config user.name 'Task Closeout Test'
  git -C "$repo" config user.email 'task-closeout@example.invalid'
  git -C "$repo" commit --allow-empty -q -m '初始化测试仓库'
  printf '.claude/worktrees/\n' > "$repo/.gitignore"
  git -C "$repo" add .gitignore
  git -C "$repo" commit -q -m '忽略测试 worktree'
}

record_source() {
  local path="$1"
  printf 'SOURCE_BRANCH=master\n' > "$path/.source_branch"
  local worktree_git_dir
  worktree_git_dir="$(git -C "$path" rev-parse --git-dir)"
  mkdir -p "$worktree_git_dir/info"
  printf '.source_branch\n' >> "$worktree_git_dir/info/exclude"
}

create_merged_task() {
  local repo="$1" branch="$2" path="$3"
  git -C "$repo" worktree add -q -b "$branch" "$path" master
  record_source "$path"
  git -C "$path" commit --allow-empty -q -m "完成 $branch"
  git -C "$repo" merge --no-ff -q "$branch" -m "合并 $branch"
}

create_unmerged_task() {
  local repo="$1" branch="$2" path="$3"
  git -C "$repo" worktree add -q -b "$branch" "$path" master
  record_source "$path"
  git -C "$path" commit --allow-empty -q -m "完成 $branch"
}

# 合并且干净的任务必须直接清理 worktree 和本地分支。
clean_repo="$fixture/clean-repo"
configure_repo "$clean_repo"
clean_branch='features/✅TEST-001-T1--已合并任务'
clean_path="$clean_repo/.claude/worktrees/$clean_branch"
create_merged_task "$clean_repo" "$clean_branch" "$clean_path"
clean_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$clean_report" in
  *"CLEANED"*) ;;
  *) echo "expected merged clean task to be cleaned" >&2; exit 1 ;;
esac
test ! -e "$clean_path"
! git -C "$clean_repo" show-ref --verify --quiet "refs/heads/$clean_branch"
case "$clean_report" in
  *"SUMMARY|merged=1|not_merged=0|unknown=0|integrated=0|merged_pending_cleanup=0|cleaned=1"*) ;;
  *) echo "expected cleaned task summary" >&2; exit 1 ;;
esac

# 合并但脏的任务必须自动提交、合并并清理。
dirty_branch='features/✅TEST-002-T1--合并但有改动'
dirty_path="$clean_repo/.claude/worktrees/$dirty_branch"
create_merged_task "$clean_repo" "$dirty_branch" "$dirty_path"
printf '未提交内容\n' > "$dirty_path/uncommitted.txt"
dirty_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$dirty_report" in
  *"CLEANED"*) ;;
  *) echo "expected dirty merged task to be integrated and cleaned" >&2; exit 1 ;;
esac
test ! -e "$dirty_path"
! git -C "$clean_repo" show-ref --verify --quiet "refs/heads/$dirty_branch"
test "$(git -C "$clean_repo" show master:uncommitted.txt)" = '未提交内容'

# worktree 被锁定时删除失败，不得级联删除分支。
locked_branch='features/✅TEST-003-T1--合并但被锁定'
locked_path="$clean_repo/.claude/worktrees/$locked_branch"
create_merged_task "$clean_repo" "$locked_branch" "$locked_path"
git -C "$clean_repo" worktree lock "$locked_path"
locked_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$locked_report" in
  *"SKIPPED_LOCKED_WORKTREE"*) ;;
  *) echo "expected locked worktree removal failure" >&2; exit 1 ;;
esac
test -d "$locked_path"
git -C "$clean_repo" show-ref --verify --quiet "refs/heads/$locked_branch"
git -C "$clean_repo" worktree unlock "$locked_path"

# 有效 source 的未合并任务必须自动整合并清理。
unmerged_branch='fixes/✅TEST-004-T1--未合并任务'
unmerged_path="$clean_repo/.claude/worktrees/$unmerged_branch"
create_unmerged_task "$clean_repo" "$unmerged_branch" "$unmerged_path"
unmerged_tip="$(git -C "$unmerged_path" rev-parse HEAD)"
unmerged_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$unmerged_report" in
  *"CLEANED"*) ;;
  *) echo "expected unmerged task to be integrated and cleaned" >&2; exit 1 ;;
esac
test ! -d "$unmerged_path"
! git -C "$clean_repo" show-ref --verify --quiet "refs/heads/$unmerged_branch"
git -C "$clean_repo" merge-base --is-ancestor "$unmerged_tip" master

# 未知 source 且无待整合内容的任务必须直接清理。
unknown_branch='features/✅TEST-005-T1--缺少证据任务'
unknown_path="$clean_repo/.claude/worktrees/$unknown_branch"
git -C "$clean_repo" worktree add -q -b "$unknown_branch" "$unknown_path" master
unknown_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$unknown_report" in
  *"CLEANED"*) ;;
  *) echo "expected empty unknown task to be cleaned" >&2; exit 1 ;;
esac
test ! -d "$unknown_path"
! git -C "$clean_repo" show-ref --verify --quiet "refs/heads/$unknown_branch"

# 未知 source 但仍有独有提交的任务必须保留并报告未知证据。
unknown_content_branch='features/✅TEST-007-T1--未知仍有内容'
unknown_content_path="$clean_repo/.claude/worktrees/$unknown_content_branch"
git -C "$clean_repo" worktree add -q -b "$unknown_content_branch" "$unknown_content_path" master
git -C "$unknown_content_path" commit --allow-empty -q -m '未知任务仍有内容'
unknown_content_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$unknown_content_report" in
  *"UNKNOWN"*) ;;
  *) echo "expected unknown task with content to remain unknown" >&2; exit 1 ;;
esac
test -d "$unknown_content_path"
git -C "$clean_repo" show-ref --verify --quiet "refs/heads/$unknown_content_branch"

# 有效 source 且没有独有提交的任务必须直接清理。
no_content_branch='fixes/✅TEST-008-T1--无独有提交任务'
no_content_path="$clean_repo/.claude/worktrees/$no_content_branch"
git -C "$clean_repo" worktree add -q -b "$no_content_branch" "$no_content_path" master
record_source "$no_content_path"
no_content_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$no_content_report" in
  *"CLEANED"*) ;;
  *) echo "expected task without unique commits to be cleaned" >&2; exit 1 ;;
esac
test ! -d "$no_content_path"
! git -C "$clean_repo" show-ref --verify --quiet "refs/heads/$no_content_branch"

# source worktree 有改动时，任务必须保留且不得自动合并。
source_dirty_repo="$fixture/source-dirty-repo"
configure_repo "$source_dirty_repo"
source_dirty_branch='features/✅TEST-009-T1--来源分支有改动'
source_dirty_path="$source_dirty_repo/.claude/worktrees/$source_dirty_branch"
create_unmerged_task "$source_dirty_repo" "$source_dirty_branch" "$source_dirty_path"
printf 'source 未提交内容\n' > "$source_dirty_repo/source-dirty.txt"
source_dirty_report="$(cd "$source_dirty_repo" && "$AUDIT_SCRIPT")"
case "$source_dirty_report" in
  *"SKIPPED_SOURCE_DIRTY"*) ;;
  *) echo "expected dirty source to block integration" >&2; exit 1 ;;
esac
test -d "$source_dirty_path"
git -C "$source_dirty_repo" show-ref --verify --quiet "refs/heads/$source_dirty_branch"

# source 与任务分支冲突时，必须回滚冲突并保留任务资源。
conflict_repo="$fixture/conflict-repo"
configure_repo "$conflict_repo"
conflict_branch='features/✅TEST-010-T1--合并冲突'
conflict_path="$conflict_repo/.claude/worktrees/$conflict_branch"
git -C "$conflict_repo" worktree add -q -b "$conflict_branch" "$conflict_path" master
record_source "$conflict_path"
printf 'task 内容\n' > "$conflict_path/conflict.txt"
git -C "$conflict_path" add conflict.txt
git -C "$conflict_path" commit -q -m '任务冲突内容'
printf 'source 内容\n' > "$conflict_repo/conflict.txt"
git -C "$conflict_repo" add conflict.txt
git -C "$conflict_repo" commit -q -m '来源冲突内容'
conflict_report="$(cd "$conflict_repo" && "$AUDIT_SCRIPT")"
case "$conflict_report" in
  *"MERGE_FAILED"*) ;;
  *) echo "expected merge conflict to be preserved" >&2; exit 1 ;;
esac
test -d "$conflict_path"
git -C "$conflict_repo" show-ref --verify --quiet "refs/heads/$conflict_branch"
test "$(git -C "$conflict_repo" show HEAD:conflict.txt)" = 'source 内容'

# source branch 未被其他 worktree 使用时，必须通过临时 worktree 完成整合。
temporary_repo="$fixture/temporary-source-repo"
configure_repo "$temporary_repo"
git -C "$temporary_repo" switch -q -c baseline
temporary_branch='features/✅TEST-011-T1--临时来源整合'
temporary_path="$temporary_repo/.claude/worktrees/$temporary_branch"
create_unmerged_task "$temporary_repo" "$temporary_branch" "$temporary_path"
temporary_tip="$(git -C "$temporary_path" rev-parse HEAD)"
temporary_report="$(cd "$temporary_repo" && "$AUDIT_SCRIPT")"
case "$temporary_report" in
  *"CLEANED"*) ;;
  *) echo "expected temporary source worktree integration to succeed" >&2; exit 1 ;;
esac
test ! -d "$temporary_path"
! git -C "$temporary_repo" show-ref --verify --quiet "refs/heads/$temporary_branch"
git -C "$temporary_repo" merge-base --is-ancestor "$temporary_tip" master
test "$(git -C "$temporary_repo" worktree list | wc -l | tr -d ' ')" = '1'

# detached orphan worktree 不具备合并证据，必须保留并继续报告。
orphan_path="$clean_repo/.claude/worktrees/orphan-detached"
git -C "$clean_repo" worktree add --detach -q "$orphan_path" master
orphan_report="$(cd "$clean_repo" && "$AUDIT_SCRIPT")"
case "$orphan_report" in
  *"ORPHAN_WORKTREE"*) ;;
  *) echo "expected orphan worktree status" >&2; exit 1 ;;
esac
test -d "$orphan_path"

# 从 linked task worktree 调用时，当前 worktree 不应被脚本删除。
current_repo="$fixture/current-repo"
configure_repo "$current_repo"
current_branch='features/✅TEST-006-T1--当前任务'
current_path="$current_repo/.claude/worktrees/$current_branch"
create_merged_task "$current_repo" "$current_branch" "$current_path"
current_report="$(cd "$current_path" && "$AUDIT_SCRIPT")"
case "$current_report" in
  *"SKIPPED_CURRENT_WORKTREE"*) ;;
  *) echo "expected current worktree to be preserved" >&2; exit 1 ;;
esac
test -d "$current_path"
git -C "$current_repo" show-ref --verify --quiet "refs/heads/$current_branch"

# 没有任务记录时仍不能宣称历史任务已经完成。
empty_repo="$fixture/empty-repo"
configure_repo "$empty_repo"
empty_report="$(cd "$empty_repo" && "$AUDIT_SCRIPT")"
case "$empty_report" in
  *"NO_TASK_RECORDS"*) ;;
  *) echo "expected no-task-records status in empty repository" >&2; exit 1 ;;
esac

printf '%s\n' 'PASS: merged clean tasks are cleaned and unsafe states are preserved'
