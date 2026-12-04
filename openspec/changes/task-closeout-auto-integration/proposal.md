# Proposal

## Why

当前 `task-closeout-audit` 只能清理已证明合并且干净的任务；未合并、未知或有未提交修改的 worktree 会长期残留，即使其中没有任何仍需保留的内容。用户已经明确授权收尾阶段自动判断任务是否仍有待整合内容，并在可以确定目标时直接整合，否则直接清理或保留不可安全判断的现场。

## What Changes

- 将“仍需要 worktree”定义为任务分支存在 source branch 尚未包含的独有提交，或 worktree 存在除 `.source_branch` 外的本地改动。
- 对有效 `.source_branch` 指向的任务，自动提交本地改动并合并任务分支到 source branch。
- 对没有待整合内容的未合并或未知任务，直接清理 worktree 和本地任务分支。
- 对未知 source 但仍有独有提交或本地改动的任务保留现场并报告原因，不猜测合并目标。
- 保留当前、锁定、路径越界、source 脏、合并冲突和删除失败等安全边界，并扩展机器可解析的整合结果。
- 更新中文技能说明、回归测试和收尾报告状态映射。

## Capabilities

### New Capabilities

无。本次变更扩展已有收尾审计能力，不新增独立能力边界。

### Modified Capabilities

- `task-closeout-audit`: 修改任务待整合判定、自动整合、自动清理和失败保留要求。

## Impact

- 修改 `task-closeout-audit/scripts/audit_task_closeout.sh` 的 Git 状态判断、提交、合并、临时 source worktree 和清理流程。
- 修改 `task-closeout-audit/tests/test_audit_task_closeout.sh`，覆盖自动整合和未知资源分流。
- 修改 `task-closeout-audit/SKILL.md` 及安装副本的安全边界和报告映射。
- 不引入外部依赖，不修改远程分支，不清理孤立 worktree，不改变现有任务分支发现范围。
