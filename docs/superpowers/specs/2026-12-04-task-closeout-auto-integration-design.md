# 任务收尾自动整合设计

## 目标

让 `task-closeout-audit` 在无需人工确认的前提下，区分仍有待整合内容的任务分支与无效临时资源：有可靠 source branch 时自动提交、合并并清理；没有待整合内容时直接清理；缺少可靠合并目标但仍有内容时保留并报告。

## 关键决策

1. “仍需要 worktree”定义为任务分支存在 source branch 尚未包含的独有提交，或 worktree 存在除 `.source_branch` 外的本地改动。
2. `.source_branch` 必须解析为现有本地分支；未知 source 不猜测目标分支。未知 source 且没有待整合内容的任务可以清理，未知 source 仍有内容的任务必须保留。
3. 有效 source 且存在待整合内容时，先在任务分支提交本地改动，再在 source 分支所在 worktree 合并任务分支；合并或提交失败时保留所有资源。
4. source 分支所在 worktree 必须干净且未锁定；若 source 没有注册 worktree，使用临时 worktree 承载 source 分支，合并成功后移除临时 worktree。
5. 当前调用 worktree、锁定 worktree、路径越界、合并冲突和清理失败均不能绕过保护，也不能继续删除关联任务分支。

## 数据流

脚本先扫描本地任务分支和注册 worktree，分别计算合并证据、独有提交数和本地改动状态。随后按以下顺序处理：

```text
任务分支
  ├─ 无独有提交且无本地改动 ───────────────> 直接清理
  ├─ 有待整合内容 + source 有效 ───────────> 提交改动 -> 合并到 source -> 清理
  └─ 有待整合内容 + source 未知/不可用 ────> 保留并报告
```

合并目标只来自 `.source_branch`。如果 source 已被其他 worktree 使用，则在该 worktree 中合并；如果 source 未被使用，则创建临时 worktree，避免切换或修改用户当前 checkout。

## 错误处理

- 任务 worktree 中的提交失败、source worktree 脏、source 被锁定、合并冲突、临时 worktree 创建失败或合并后删除失败，都输出可解析的失败状态并保留任务分支。
- 自动提交只纳入任务 worktree 的实际变更，不纳入 `.source_branch` 元数据；提交信息固定为中文收尾整合信息。
- 已确认合并的脏任务在自动整合成功后才允许清理；删除动作失败时不删除任务分支。
- 未知 source 的任务不执行猜测性合并；只有明确没有待整合内容时才清理。

## 测试策略

- 已合并且干净：清理 worktree 和分支。
- 已合并但脏：自动提交本地文件、合并到 `master`、清理并验证文件进入 `master`。
- 未合并且有独有提交：自动合并并清理。
- 未合并但没有独有提交：直接清理。
- 未知 source 且干净无独有提交：直接清理。
- 未知 source 且有提交或本地改动：保留并报告未知状态。
- source worktree 脏、锁定、当前 worktree、合并冲突、孤立 worktree：继续保留并报告。
- 回归执行现有收尾审计测试，并检查脚本语法与 shellcheck 可用性。
