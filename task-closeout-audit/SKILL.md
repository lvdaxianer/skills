---
name: task-closeout-audit
description: "Use only when the user explicitly invokes /task-closeout-audit: audit task branches and worktrees in the current Git repository, automatically integrate or clean up safe resources based on pending changes and merge evidence, and always answer in Chinese. Preserve resources whose unknown source still has content, locked worktrees, out-of-scope resources, and orphan worktrees."
compatibility: Requires Git and a Bash-compatible shell; no network or external package is needed.
---

# Task Closeout Audit

Use only when the user explicitly invokes `/task-closeout-audit`. It answers
whether tasks are merged, whether temporary branches still exist, and whether
worktrees still exist. It automatically integrates tasks that still have pending
content and cleans up resources that have no pending content.

## User-Visible Output Language (Mandatory)

- The final answer to the user must be entirely in Chinese: headings, table
  headers, status explanations, cleanup results, warnings, summaries, and
  limitation notes must not use English report templates.
- Machine records such as `TASK|...`, `ORPHAN_WORKTREE|...`, and `SUMMARY|...`
  are for internal evidence parsing only — never copy them verbatim into the
  user report.
- Branch names, worktree paths, source branch names, and necessary commands stay
  verbatim because they are Git facts; apart from those facts, keep no English
  status words or English explanations in the user report.

## Status-to-Chinese Mapping

| Internal Status | User-Visible Chinese |
|---|---|
| `MERGED` | 已合并 |
| `NOT_MERGED` | 未合并 |
| `UNKNOWN` | 未知（证据不足） |
| `PRESENT` / `ABSENT` | 存在 / 不存在 |
| `CLEAN` / `UNCOMMITTED` | 干净 / 有未提交修改 |
| `CLEANED` | 已清理 |
| `INTEGRATED` | 已自动整合 |
| `NOT_NEEDED` | 不需要整合 |
| `SKIPPED_DIRTY` | 已跳过：存在未提交修改且无法安全整合 |
| `SKIPPED_CURRENT_WORKTREE` | 已跳过：当前正在使用的 worktree |
| `SKIPPED_LOCKED_WORKTREE` | 已跳过：worktree 已锁定 |
| `SKIPPED_UNKNOWN_SOURCE` | 已跳过：缺少可用来源分支 |
| `SKIPPED_UNKNOWN_CONTENT` | 已跳过：无法确认待整合内容 |
| `SKIPPED_SOURCE_DIRTY` | 已跳过：来源 worktree 有未提交修改 |
| `TASK_COMMIT_FAILED` | 整合失败：任务改动提交失败 |
| `MERGE_FAILED` | 整合失败：合并冲突或合并命令失败 |
| `SOURCE_WORKTREE_FAILED` | 整合失败：来源 worktree 准备失败 |
| `SOURCE_CLEANUP_FAILED` | 整合失败：临时来源 worktree 清理失败 |
| Other `SKIPPED_*` | 已跳过：按实际原因用中文说明 |
| `WORKTREE_REMOVE_FAILED` | worktree 删除失败 |
| `BRANCH_DELETE_FAILED` | 分支删除失败 |
| `ORPHAN_WORKTREE` | 孤立 worktree |
| `WARNING_HISTORICAL_NAME` | 历史命名警告 |

## Cleanup Safety Boundaries

- Treat a task as still having pending content when its branch has commits not
  yet contained in the source branch, or when its worktree has local changes
  other than `.source_branch`.
- A readable `.source_branch` must point to an existing local source branch.
  When the target is valid and safe, automatically commit task-local changes,
  merge the task branch, and then clean up the task worktree and local branch.
- Tasks with no pending content may be cleaned up directly even when merge
  evidence is NOT_MERGED or UNKNOWN, provided path, current-worktree, lock, and
  branch-deletion checks all pass.
- When source metadata is missing or the source branch does not exist, do not
  guess a merge target; tasks that still have commits or local changes must be
  kept and reported as having unknown evidence.
- Resources that are current, locked, have missing paths, lie outside the
  conventional directory, have a dirty source, or hit merge conflicts, commit
  failures, or deletion failures must always be preserved. When worktree removal
  fails, never proceed to delete the associated branch.
- Never delete remote branches, clean up orphan worktrees, or reset user changes
  in a source worktree.

## Execution Steps

1. Confirm the current directory is inside the target Git repository.
2. Run the script in the skill directory:

   ```bash
   bash <skill-root>/scripts/audit_task_closeout.sh
   ```

3. Read every `TASK|...` and `ORPHAN_WORKTREE|...` record — never summarize only
   the current task or the first record.
4. Build the Chinese report from the `evidence:`, `cleanup:`, and `SUMMARY|...`
   records, translating every internal status using the mapping above.
5. If the script errors, show a Chinese error explanation and stop; never append
   destructive cleanup actions on your own.

## Chinese Report Rules

Provide a concise Chinese table (or equivalent summary) with this information
(use these exact Chinese column headers):

| 任务分支 | 合并证据 | 分支 | Worktree | 修改状态 | 来源分支 | 清理结果 | 告警 |
|---|---|---|---|---|---|---|---|
| 分支名 | 已合并/未合并/未知 | 存在/不存在 | 存在/不存在 | 干净/有未提交修改 | source branch 或不可用 | 已清理/已跳过/失败及中文原因 | 命名、孤立或元数据告警 |

End the report in Chinese with:

- Counts of merged, unmerged, unknown, cleaned, skipped, failed, and orphan worktrees;
- Every unresolved or skipped specific item;
- Which cleanup actions actually succeeded;
- The limitation that post-deletion local records cannot prove a merge was historically completed.

Translate `NO_TASK_RECORDS` as:
“当前没有发现可审计的任务记录；不能据此证明历史任务都已合并并清理”.

## Internal Resources

- `scripts/audit_task_closeout.sh`: deterministic Git audit and safe auto-cleanup script.
- `tests/test_audit_task_closeout.sh`: temporary-repository regression tests covering cleaned,
  auto-integrated, direct cleanup with no content, preserved unknown content, locked, dirty source,
  conflict, current, and orphan states.
- `evals/evals.json`: evaluation prompts for explicit invocation, safety boundaries, and Chinese output.
