#!/usr/bin/env bash
# 使用严格模式，避免未初始化变量和隐藏命令失败。
set -euo pipefail

# 通过 Git common dir 定位主仓库，支持从任意 linked worktree 调用。
git_common_dir="$(git rev-parse --git-common-dir 2>/dev/null)" || {
  printf '%s\n' 'ERROR|not inside a Git repository' >&2
  exit 2
}
# Git 可能返回相对路径，需要先转换为绝对路径。
if [[ "$git_common_dir" != /* ]]; then
  git_common_dir="$(CDPATH= cd -- "$git_common_dir" && pwd -P)"
fi
repo_root="$(dirname -- "$git_common_dir")"
task_root="$repo_root/.claude/worktrees"

# 解析 porcelain 输出时分别保存路径、分支和锁定状态。
worktree_paths=()
worktree_branches=()
worktree_locks=()
current_path=''
current_branch=''
current_locked='NO'

# 将当前解析到的 worktree 记录追加到数组。
flush_worktree() {
  if [ -n "$current_path" ]; then
    worktree_paths+=("$current_path")
    worktree_branches+=("$current_branch")
    worktree_locks+=("$current_locked")
  fi
}

# 使用 Git porcelain 格式读取所有注册的 worktree。
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    worktree\ *)
      flush_worktree
      current_path="${line#worktree }"
      current_branch=''
      current_locked='NO'
      ;;
    branch\ refs/heads/*)
      current_branch="${line#branch refs/heads/}"
      ;;
    locked*)
      current_locked='YES'
      ;;
    '')
      flush_worktree
      current_path=''
      current_branch=''
      current_locked='NO'
      ;;
  esac
done < <(git -C "$repo_root" worktree list --porcelain)
flush_worktree

# 只发现约定命名空间下的本地任务分支，兼容历史命名。
task_branches=()
while IFS= read -r branch || [ -n "$branch" ]; do
  [ -n "$branch" ] && task_branches+=("$branch")
done < <(git -C "$repo_root" for-each-ref --format='%(refname:short)' refs/heads/features refs/heads/fixes)

# 当前主 checkout 的分支只用于判断未知 source 是否没有独有提交。
baseline_branch="$(git -C "$repo_root" branch --show-current 2>/dev/null || true)"
current_worktree_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [ -n "$current_worktree_root" ]; then
  current_worktree_root="$(CDPATH= cd -- "$current_worktree_root" && pwd -P)"
fi

# 判断一个 worktree 分支是否属于已发现的任务分支。
has_task_branch() {
  local candidate="$1"
  local branch
  for branch in "${task_branches[@]}"; do
    [ "$branch" = "$candidate" ] && return 0
  done
  return 1
}

# 查找某个分支对应的注册 worktree 路径。
worktree_path_for_branch() {
  local wanted="$1"
  local i
  for i in "${!worktree_branches[@]}"; do
    if [ "${worktree_branches[$i]}" = "$wanted" ]; then
      printf '%s\n' "${worktree_paths[$i]}"
      return 0
    fi
  done
  return 1
}

# 查找某个分支对应 worktree 的锁定状态。
worktree_lock_for_branch() {
  local wanted="$1"
  local i
  for i in "${!worktree_branches[@]}"; do
    if [ "${worktree_branches[$i]}" = "$wanted" ]; then
      printf '%s\n' "${worktree_locks[$i]}"
      return 0
    fi
  done
  printf '%s\n' 'NO'
}

# 只接受精确的 SOURCE_BRANCH 键，忽略其他本地辅助信息。
read_source_branch() {
  local path="$1"
  local key value
  while IFS='=' read -r key value || [ -n "$key" ]; do
    if [ "$key" = 'SOURCE_BRANCH' ]; then
      printf '%s\n' "$value"
      return 0
    fi
  done < "$path/.source_branch"
  return 1
}

# 读取 worktree 修改状态，Skill 自己的 metadata 不算用户改动。
worktree_dirty_status() {
  local path="$1"
  local status_line
  if [ ! -d "$path" ]; then
    printf '%s\n' 'UNKNOWN'
    return 0
  fi
  while IFS= read -r status_line || [ -n "$status_line" ]; do
    [ -n "$status_line" ] || continue
    [ "${status_line:3}" = '.source_branch' ] && continue
    printf '%s\n' 'UNCOMMITTED'
    return 0
  done < <(git -C "$path" status --porcelain --ignored --untracked-files=all 2>/dev/null)
  printf '%s\n' 'CLEAN'
}

# 统计任务分支相对 source 的独有提交数。
unique_commit_count() {
  local task_branch="$1"
  local source_branch="$2"
  git -C "$repo_root" rev-list --count "$source_branch..$task_branch" 2>/dev/null || printf '%s\n' 'UNKNOWN'
}

# 没有 source metadata 时，只把当前主 checkout 已包含的任务视为无内容。
unknown_unique_state() {
  local task_branch="$1"
  if [ -z "$baseline_branch" ] || [ "$baseline_branch" = "$task_branch" ]; then
    printf '%s\n' 'UNKNOWN'
  elif ! git -C "$repo_root" show-ref --verify --quiet "refs/heads/$baseline_branch"; then
    printf '%s\n' 'UNKNOWN'
  elif git -C "$repo_root" merge-base --is-ancestor "$task_branch" "$baseline_branch"; then
    printf '%s\n' 'NO'
  else
    printf '%s\n' 'YES'
  fi
}

# 汇总任务是否仍有需要保留或整合的内容。
pending_content_state() {
  local task_branch="$1"
  local source_branch="$2"
  local dirty="$3"
  local count
  [ "$dirty" = 'UNCOMMITTED' ] && { printf '%s\n' 'YES'; return; }
  [ -n "$source_branch" ] || { unknown_unique_state "$task_branch"; return; }
  count="$(unique_commit_count "$task_branch" "$source_branch")"
  if [ "$count" = 'UNKNOWN' ]; then
    printf '%s\n' 'UNKNOWN'
  elif [ "$count" -gt 0 ]; then
    printf '%s\n' 'YES'
  else
    printf '%s\n' 'NO'
  fi
}

# 只把 source worktree 的真实用户改动视为脏。
source_dirty_status() {
  local path="$1"
  if [ ! -d "$path" ]; then
    printf '%s\n' 'UNKNOWN'
  elif [ -n "$(git -C "$path" status --porcelain --untracked-files=all 2>/dev/null)" ]; then
    printf '%s\n' 'UNCOMMITTED'
  else
    printf '%s\n' 'CLEAN'
  fi
}

# 先把任务 worktree 中的实际变更提交到任务分支。
commit_task_changes() {
  local path="$1"
  git -C "$path" add -A >/dev/null 2>&1 || return 1
  git -C "$path" reset -q -- .source_branch >/dev/null 2>&1 || true
  git -C "$path" diff --cached --quiet && return 2
  git -C "$path" commit -q -m '🔀 chore(task-closeout): 整合任务 worktree 改动'
}

# 在指定 source worktree 中执行非强制合并，失败时尽量回滚冲突现场。
merge_in_source_worktree() {
  local source_path="$1"
  local task_branch="$2"
  if git -C "$source_path" merge --no-ff --no-edit "$task_branch" >/dev/null 2>&1; then
    return 0
  fi
  git -C "$source_path" merge --abort >/dev/null 2>&1 || true
  return 1
}

# 在 source 已有 worktree 或临时 worktree 中整合任务分支。
integrate_task_branch() {
  local task_branch="$1"
  local source_branch="$2"
  local source_path=''
  local source_lock='NO'
  local temp_parent=''
  local temp_path=''
  branch_delete_path=''
  temporary_source_path=''
  temporary_source_parent=''
  source_path="$(worktree_path_for_branch "$source_branch" || true)"
  if [ -n "$source_path" ]; then
    source_lock="$(worktree_lock_for_branch "$source_branch")"
    [ "$source_lock" = 'NO' ] || return 10
    [ "$(source_dirty_status "$source_path")" = 'CLEAN' ] || return 11
    branch_delete_path="$source_path"
    merge_in_source_worktree "$source_path" "$task_branch" || return 12
    return 0
  fi
  temp_parent="$(mktemp -d "/tmp/task-closeout-source.XXXXXX")" || return 13
  temp_path="$temp_parent/source"
  if ! git -C "$repo_root" worktree add -q "$temp_path" "$source_branch"; then
    rmdir "$temp_parent" >/dev/null 2>&1 || true
    return 14
  fi
  if ! merge_in_source_worktree "$temp_path" "$task_branch"; then
    git -C "$repo_root" worktree remove --force -- "$temp_path" >/dev/null 2>&1 || true
    rmdir "$temp_parent" >/dev/null 2>&1 || true
    return 15
  fi
  branch_delete_path="$temp_path"
  temporary_source_path="$temp_path"
  temporary_source_parent="$temp_parent"
  return 0
}

# 根据已验证的 source 或 baseline 删除任务分支。
delete_task_branch() {
  local task_branch="$1"
  local merge_target="$2"
  local delete_path="$3"
  if [ -n "$delete_path" ] && git -C "$delete_path" branch -d -- "$task_branch" >/dev/null 2>&1; then
    return 0
  fi
  if [ -n "$merge_target" ] && [ "$merge_target" = "$baseline_branch" ] && git -C "$repo_root" branch -d -- "$task_branch" >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

# 清理任务 worktree 和本地分支，严格按 worktree 后 branch 顺序执行。
cleanup_task_resource() {
  local task_branch="$1"
  local path="$2"
  local merge_target="$3"
  local delete_path="$4"
  local lock='NO'
  cleanup_state='SKIPPED'
  cleanup_reason='no-safe-cleanup-path'
  if [ -z "$path" ]; then
    if delete_task_branch "$task_branch" "$merge_target" "$delete_path"; then
      branch_state='ABSENT'
      cleanup_state='CLEANED'
      cleanup_reason='merged-or-empty-branch-deleted'
      cleaned_count=$((cleaned_count + 1))
    else
      cleanup_state='BRANCH_DELETE_FAILED'
      cleanup_reason='branch-delete-failed-without-worktree'
      cleanup_failed_count=$((cleanup_failed_count + 1))
    fi
    return
  fi
  if [ "$path" = "$current_worktree_root" ]; then
    cleanup_state='SKIPPED_CURRENT_WORKTREE'
    cleanup_reason='current-worktree-in-use'
    cleanup_skipped_count=$((cleanup_skipped_count + 1))
    return
  fi
  lock="$(worktree_lock_for_branch "$task_branch")"
  if [ "$lock" = 'YES' ]; then
    cleanup_state='SKIPPED_LOCKED_WORKTREE'
    cleanup_reason='locked-worktree'
    cleanup_skipped_count=$((cleanup_skipped_count + 1))
    return
  fi
  case "$path" in
    "$task_root"/*) ;;
    *)
      cleanup_state='SKIPPED_OUTSIDE_TASK_ROOT'
      cleanup_reason='worktree-outside-configured-task-root'
      cleanup_skipped_count=$((cleanup_skipped_count + 1))
      return
      ;;
  esac
  if [ ! -d "$path" ]; then
    cleanup_state='SKIPPED_MISSING_WORKTREE_PATH'
    cleanup_reason='registered-path-missing'
    cleanup_skipped_count=$((cleanup_skipped_count + 1))
    return
  fi
  if ! git -C "$repo_root" worktree remove --force -- "$path" >/dev/null 2>&1; then
    cleanup_state='WORKTREE_REMOVE_FAILED'
    cleanup_reason='worktree-remove-failed'
    cleanup_failed_count=$((cleanup_failed_count + 1))
    return
  fi
  worktree_state='ABSENT'
  if delete_task_branch "$task_branch" "$merge_target" "$delete_path"; then
    branch_state='ABSENT'
    cleanup_state='CLEANED'
    cleanup_reason='worktree-and-branch-deleted'
    cleaned_count=$((cleaned_count + 1))
  else
    cleanup_state='BRANCH_DELETE_FAILED'
    cleanup_reason='worktree-deleted-but-branch-delete-failed'
    cleanup_failed_count=$((cleanup_failed_count + 1))
  fi
}

# 临时 source 只在任务 worktree 和任务分支处理完成后移除。
cleanup_temporary_source() {
  [ -n "${temporary_source_path:-}" ] || return 0
  if ! git -C "$repo_root" worktree remove -- "$temporary_source_path" >/dev/null 2>&1; then
    return 1
  fi
  rmdir "$temporary_source_parent" >/dev/null 2>&1 || true
  temporary_source_path=''
  temporary_source_parent=''
}

# 输出固定标题，机器记录仅供内部解析，最终用户报告由 Skill 翻译。
printf '%s\n' 'Task closeout audit (automatic integration enabled)'
printf '%s\n' "Repository: $repo_root"
printf '%s\n' 'TASK|branch|merge|branch_state|worktree_state|dirty|source|name_check|path|pending|integration|cleanup_state'

# 汇总计数覆盖合并证据、整合动作和清理结果。
merged_count=0
unmerged_count=0
unknown_count=0
integrated_count=0
pending_cleanup_count=0
cleaned_count=0
cleanup_skipped_count=0
cleanup_failed_count=0
orphan_count=0
branch_delete_path=''
temporary_source_path=''
temporary_source_parent=''

# 逐个任务分支收集合并、待整合和 metadata 证据。
if [ "${#task_branches[@]}" -gt 0 ]; then
  for branch in "${task_branches[@]}"; do
    branch_state='PRESENT'
    branch_delete_path=''
    temporary_source_path=''
    temporary_source_parent=''
    path=''
    path="$(worktree_path_for_branch "$branch" || true)"
    if [ -n "$path" ]; then
      worktree_state='PRESENT'
      dirty="$(worktree_dirty_status "$path")"
    else
      worktree_state='ABSENT'
      dirty='N/A'
    fi
    source=''
    if [ -n "$path" ] && [ -f "$path/.source_branch" ]; then
      source="$(read_source_branch "$path" || true)"
    fi
    merge_state='UNKNOWN'
    if [ -z "$source" ]; then
      merge_reason='missing-source-metadata'
    elif ! git -C "$repo_root" show-ref --verify --quiet "refs/heads/$source"; then
      merge_reason='source-branch-missing'
    elif git -C "$repo_root" merge-base --is-ancestor "$branch" "$source"; then
      merge_state='MERGED'
      merge_reason='ancestor-check-passed'
      merged_count=$((merged_count + 1))
    else
      merge_state='NOT_MERGED'
      merge_reason='ancestor-check-failed'
      unmerged_count=$((unmerged_count + 1))
    fi
    [ "$merge_state" = 'UNKNOWN' ] && unknown_count=$((unknown_count + 1))

    pending_state="$(pending_content_state "$branch" "$source" "$dirty")"
    integration_state='NOT_NEEDED'
    cleanup_state='NOT_APPLICABLE'
    cleanup_reason='no-pending-content'
    if [ "$pending_state" = 'YES' ] && [ -n "$source" ] && git -C "$repo_root" show-ref --verify --quiet "refs/heads/$source"; then
      if [ "$dirty" = 'UNCOMMITTED' ]; then
        if commit_task_changes "$path"; then
          dirty='CLEAN'
        else
          integration_state='TASK_COMMIT_FAILED'
          cleanup_state='SKIPPED_INTEGRATION_FAILED'
          cleanup_reason='task-worktree-commit-failed'
        fi
      fi
      if [ "$integration_state" = 'NOT_NEEDED' ]; then
        if integrate_task_branch "$branch" "$source"; then
          integration_state='INTEGRATED'
          integrated_count=$((integrated_count + 1))
          if [ "$merge_state" = 'NOT_MERGED' ]; then
            unmerged_count=$((unmerged_count - 1))
            merged_count=$((merged_count + 1))
          fi
          merge_state='MERGED'
          merge_reason='automatic-integration-succeeded'
        else
          integration_result="$?"
          case "$integration_result" in
            10) integration_state='SKIPPED_SOURCE_LOCKED'; cleanup_reason='source-worktree-locked' ;;
            11) integration_state='SKIPPED_SOURCE_DIRTY'; cleanup_reason='source-worktree-has-uncommitted-changes' ;;
            12|15) integration_state='MERGE_FAILED'; cleanup_reason='source-merge-failed' ;;
            13|14) integration_state='SOURCE_WORKTREE_FAILED'; cleanup_reason='temporary-source-worktree-create-failed' ;;
            16|17) integration_state='SOURCE_CLEANUP_FAILED'; cleanup_reason='temporary-source-worktree-remove-failed' ;;
            *) integration_state='INTEGRATION_FAILED'; cleanup_reason='integration-command-failed' ;;
          esac
          cleanup_state='SKIPPED_INTEGRATION_FAILED'
        fi
      fi
    elif [ "$pending_state" = 'YES' ]; then
      integration_state='SKIPPED_UNKNOWN_SOURCE'
      cleanup_state='SKIPPED_UNKNOWN_SOURCE'
      cleanup_reason='pending-content-without-source-branch'
    elif [ "$pending_state" = 'UNKNOWN' ]; then
      integration_state='SKIPPED_UNKNOWN_CONTENT'
      cleanup_state='SKIPPED_UNKNOWN_CONTENT'
      cleanup_reason='cannot-prove-no-pending-content'
    fi

    if [ "$cleanup_state" = 'NOT_APPLICABLE' ] && { [ "$pending_state" = 'NO' ] || [ "$integration_state" = 'INTEGRATED' ]; }; then
      cleanup_task_resource "$branch" "$path" "${source:-$baseline_branch}" "$branch_delete_path"
      if [ "$integration_state" = 'INTEGRATED' ] && [ -n "$temporary_source_path" ]; then
        if ! cleanup_temporary_source; then
          cleanup_state='SOURCE_CLEANUP_FAILED'
          cleanup_reason='temporary-source-worktree-remove-failed'
          cleanup_failed_count=$((cleanup_failed_count + 1))
        fi
      fi
    fi
    if [ "$merge_state" = 'MERGED' ] && { [ "$branch_state" = 'PRESENT' ] || [ "$worktree_state" = 'PRESENT' ]; }; then
      pending_cleanup_count=$((pending_cleanup_count + 1))
    fi
    if [[ "$branch" == *'✅'* && "$branch" == *'-T'* && "$branch" == *'--'* ]]; then
      name_check='CANONICAL'
    else
      name_check='WARNING_HISTORICAL_NAME'
    fi
    printf 'TASK|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' \
      "$branch" "$merge_state" "$branch_state" "$worktree_state" "$dirty" \
      "${source:-N/A}" "$name_check" "${path:-N/A}" "$pending_state" \
      "$integration_state" "$cleanup_state"
    printf '  evidence: %s (%s)\n' "$merge_reason" "$branch"
    printf '  cleanup: %s (%s)\n' "$cleanup_state" "$cleanup_reason"
  done
fi

# 检查任务目录下没有对应本地 task branch 的 registered worktree。
for i in "${!worktree_paths[@]}"; do
  path="${worktree_paths[$i]}"
  branch="${worktree_branches[$i]}"
  case "$path" in
    "$task_root"/*)
      if [ -z "$branch" ]; then
        orphan_count=$((orphan_count + 1))
        printf 'ORPHAN_WORKTREE|path=%s|reason=DETACHED\n' "$path"
      elif ! has_task_branch "$branch"; then
        orphan_count=$((orphan_count + 1))
        printf 'ORPHAN_WORKTREE|path=%s|branch=%s|reason=NON_TASK_BRANCH\n' "$path" "$branch"
      fi
      ;;
  esac
done

# 没有任何记录时明确说明不可发现，不宣称历史任务已完成。
if [ "${#task_branches[@]}" -eq 0 ] && [ "$orphan_count" -eq 0 ]; then
  printf '%s\n' 'NO_TASK_RECORDS|No discoverable task branches or task worktrees; historical completion is not inferred.'
fi

# 输出汇总，明确记录整合、自动清理、跳过和失败数量。
printf '%s\n' 'SUMMARY|merged='"$merged_count"'|not_merged='"$unmerged_count"'|unknown='"$unknown_count"'|integrated='"$integrated_count"'|merged_pending_cleanup='"$pending_cleanup_count"'|cleaned='"$cleaned_count"'|cleanup_skipped='"$cleanup_skipped_count"'|cleanup_failed='"$cleanup_failed_count"'|orphan_worktrees='"$orphan_count"
printf '%s\n' 'Automatic integration and cleanup ran only when the recorded evidence and safety checks allowed it.'
