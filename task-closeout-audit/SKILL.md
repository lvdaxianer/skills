---
name: task-closeout-audit
description: "仅在用户显式调用 /task-closeout-audit 时使用：审计当前 Git 仓库中的任务分支和 worktree，依据待整合内容和合并证据自动整合或清理安全资源，并始终用中文回答。保留未知 source 仍有内容、锁定、超出范围和孤立资源。"
compatibility: Requires Git and a Bash-compatible shell; no network or external package is needed.
---

# 任务收尾审计

仅在用户显式调用 `/task-closeout-audit` 时使用。它会回答任务是否合并、
临时分支是否仍存在、worktree 是否仍存在，并对有待整合内容的任务自动完成
整合，对没有待整合内容的资源自动完成清理。

## 用户可见输出语言（强制）

- 最终回答必须全部使用中文：标题、表头、状态解释、清理结果、告警、汇总
  和限制说明都不得使用英文报告模板。
- `TASK|...`、`ORPHAN_WORKTREE|...`、`SUMMARY|...` 等机器记录只作为内部
  证据解析，不要原样复制到用户报告中。
- 分支名、worktree 路径、source branch 名称和必要的命令保持原样，因为它们
  是 Git 事实；除这些事实外，不要保留英文状态词或英文说明。

## 状态中文映射

| 内部状态 | 用户可见中文 |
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
| 其他 `SKIPPED_*` | 已跳过：按实际原因用中文说明 |
| `WORKTREE_REMOVE_FAILED` | worktree 删除失败 |
| `BRANCH_DELETE_FAILED` | 分支删除失败 |
| `ORPHAN_WORKTREE` | 孤立 worktree |
| `WARNING_HISTORICAL_NAME` | 历史命名警告 |

## 清理安全边界

- 任务分支存在 source branch 尚未包含的独有提交，或 worktree 存在除
  `.source_branch` 外的本地改动时，视为仍有待整合内容。
- 可读的 `.source_branch` 必须指向现有本地 source branch；目标有效且安全时，
  自动提交任务本地改动、合并任务分支，再清理任务 worktree 和本地分支。
- 没有待整合内容的任务，即使 merge evidence 为未合并或未知，也可以在路径、
  当前 worktree、锁定状态和分支删除检查通过后直接清理。
- source metadata 缺失或 source 分支不存在时，不猜测合并目标；仍有提交或本地
  改动的任务必须保留并报告未知证据。
- 当前、锁定、路径缺失、超出约定目录、source 脏、合并冲突、提交失败或删除
  失败的资源仍必须保留；worktree 删除失败时不得继续删除关联分支。
- 不删除远程分支，不清理孤立 worktree，不重置 source worktree 的用户改动。

## 执行步骤

1. 确认当前目录位于目标 Git 仓库内。
2. 运行 Skill 目录中的脚本：

   ```bash
   bash <skill-root>/scripts/audit_task_closeout.sh
   ```

3. 读取每一条 `TASK|...` 和 `ORPHAN_WORKTREE|...` 记录，不得只总结当前
   任务或第一条记录。
4. 根据 `evidence:`、`cleanup:` 和 `SUMMARY|...` 记录生成中文报告；将所有
   内部状态按上面的映射翻译。
5. 如果脚本报错，展示中文错误说明并停止，不得自行追加破坏性清理。

## 中文报告规则

必须提供简洁的中文表格或等价摘要，包含以下信息：

| 任务分支 | 合并证据 | 分支 | Worktree | 修改状态 | 来源分支 | 清理结果 | 告警 |
|---|---|---|---|---|---|---|---|
| 分支名 | 已合并/未合并/未知 | 存在/不存在 | 存在/不存在 | 干净/有未提交修改 | source branch 或不可用 | 已清理/已跳过/失败及中文原因 | 命名、孤立或元数据告警 |

报告结尾必须用中文给出：

- 已合并、未合并、未知、已清理、已跳过、失败和孤立 worktree 的数量；
- 所有未解决或被跳过的具体项目；
- 哪些清理动作实际执行成功；
- 删除后的本地记录不能证明历史上曾经合并完成这一限制。

`NO_TASK_RECORDS` 应翻译为“当前没有发现可审计的任务记录；不能据此证明
历史任务都已合并并清理”。

## 内部资源

- `scripts/audit_task_closeout.sh`：确定性的 Git 审计和安全自动清理脚本。
- `tests/test_audit_task_closeout.sh`：覆盖已清理、自动整合、无内容直清、未知
  有内容保留、锁定、source 脏、冲突、当前和孤立状态的临时仓库回归测试。
- `evals/evals.json`：显式调用、安全边界和中文输出评测提示。
