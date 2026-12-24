# task-closeout-audit

[English](./README.md) | [简体中文](./README.zh-CN.md)

审计当前 Git 仓库中的任务分支与 worktree，并安全地自动整合或清理符合条件的资源。**仅在用户显式调用 `/task-closeout-audit` 时触发**，并且**给用户的最终回答始终使用中文**（Skill 说明文档为英文，面向用户的报告契约强制中文）。

## 工作流程

1. 运行 [`scripts/audit_task_closeout.sh`](./scripts/audit_task_closeout.sh)，输出机器可解析的 `TASK|...`、`ORPHAN_WORKTREE|...`、`evidence:`、`cleanup:` 与 `SUMMARY|...` 记录。
2. 对仍有待整合内容（未包含进来源分支的提交或本地改动）的任务，在 `.source_branch` 指向有效本地来源分支且安全检查全部通过时，自动提交本地改动并合并任务分支。
3. 对没有待整合内容的任务，即使合并证据为未合并或未知，只要路径、当前 worktree、锁定和分支删除检查通过，就直接清理 worktree 与本地分支。
4. 按固定中文表格与汇总规则生成中文报告。

## 安全边界

- source 元数据缺失或来源分支不存在时，绝不猜测合并目标。
- 当前正在使用的、已锁定的、超出约定目录的、来源 worktree 脏的或存在合并冲突的资源一律保留。
- 不删除远程分支、不清理孤立 worktree、不重置来源 worktree 的用户改动。
- worktree 删除失败时绝不继续删除关联分支。
- 报告中明确说明：删除后的本地记录无法证明历史上曾经完成合并。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 执行步骤、安全边界与状态中文映射表。
- [`scripts/audit_task_closeout.sh`](./scripts/audit_task_closeout.sh) — 确定性审计与安全清理脚本（仅需 Bash + Git）。
- [`tests/test_audit_task_closeout.sh`](./tests/test_audit_task_closeout.sh) — 临时仓库回归测试。
- [`evals/evals.json`](./evals/evals.json) — 显式调用、安全边界与中文输出评测提示。

## 使用与测试

在 Git 仓库内显式调用 `/task-closeout-audit`。手动运行测试：

```bash
bash <skill-root>/tests/test_audit_task_closeout.sh
```

## 相关 Skill

- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — 分支命名与整合约定。
- [`context-handoff`](../context-handoff/README.md) — 未完成工作的会话交接包。
