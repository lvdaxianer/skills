# Tasks

## 1. 回归测试

- [x] 1.1 扩展 `task-closeout-audit/tests/test_audit_task_closeout.sh`，先加入“已合并但有未提交改动自动提交并合并”“未合并有独有提交自动合并”“未合并无独有提交直接清理”“未知无内容直接清理”“未知有内容保留”场景，并运行测试确认新断言在旧实现下失败
- [x] 1.2 补充 source worktree 脏、合并冲突和临时 source worktree 的失败保护断言，运行测试确认失败状态不会级联删除任务分支

## 2. 自动整合实现

- [x] 2.1 在 `task-closeout-audit/scripts/audit_task_closeout.sh` 中增加独有提交、待整合内容和 source worktree 定位函数，并保留现有任务/孤立资源扫描
- [x] 2.2 实现任务 worktree 本地改动的中文自动提交，排除 `.source_branch`，并将提交失败映射为保留任务资源的机器状态
- [x] 2.3 实现有效 source 的直接或临时 worktree 合并，处理 source 脏、锁定、冲突、临时 worktree 清理失败和成功后的分阶段删除
- [x] 2.4 实现无待整合内容任务的直接清理，以及未知 source 有内容保留、无内容清理的分流，并扩展汇总计数和证据输出

## 3. 文档与副本同步

- [x] 3.1 更新仓库内 `task-closeout-audit/SKILL.md` 的安全边界、执行行为和状态映射，确保用户可见约束与脚本一致
- [x] 3.2 将同一规则同步到 `/Users/lvdaxianer/.agents/skills/task-closeout-audit/SKILL.md`，并验证两份技能文本的相关段落一致

## 4. 验证与交付

- [x] 4.1 运行收尾审计回归测试、`bash -n` 和可用时的 `shellcheck`，记录全部结果
- [x] 4.2 运行 `openspec validate task-closeout-auto-integration --type change --strict`，核对任务清单、规格和实现覆盖
- [ ] 4.3 完成差异审查、中文报告规则审查和最终任务审计，确认 source branch ancestry、任务 worktree 清理及 `master` 集成结果

## Workflow follow-up

- 所有门禁通过后，将任务分支以非快进方式合并到 `master`。
- 合并后运行 OpenSpec 验证并归档已完成的 change。
