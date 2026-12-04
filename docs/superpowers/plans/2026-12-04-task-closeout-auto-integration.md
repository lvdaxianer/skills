# Task Closeout Auto Integration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让任务收尾审计自动识别待整合内容，在可靠 source branch 上提交并合并，或对无内容资源直接清理，同时保留无法安全判断的现场。

**Architecture:** 保留现有单文件 Bash 审计入口和机器记录格式，新增独有提交/待整合判定、source worktree 定位、自动提交、合并和分阶段清理辅助函数。测试继续使用真实临时 Git 仓库，直接验证分支、提交、worktree 注册和最终 source 内容。

**Tech Stack:** Bash、Git worktree、OpenSpec CLI、shell 回归测试。

---

### Task 1: 写自动整合回归测试

**Files:**
- Modify: `task-closeout-audit/tests/test_audit_task_closeout.sh`

- [ ] 写测试覆盖脏已合并任务自动提交并合并到 `master`，断言本地文件进入 `master`、任务 worktree 和分支被清理。
- [ ] 写测试覆盖未合并独有提交自动合并、未合并无独有提交直接清理、未知无内容清理和未知有内容保留。
- [ ] 写测试覆盖 source worktree 脏、合并冲突、锁定任务 worktree、当前任务 worktree和孤立 worktree的保留行为。
- [ ] 运行 `bash task-closeout-audit/tests/test_audit_task_closeout.sh`，预期新增行为断言在旧脚本下失败。

### Task 2: 实现自动提交与整合

**Files:**
- Modify: `task-closeout-audit/scripts/audit_task_closeout.sh`

- [ ] 增加独有提交计数和待整合判定，保持 `.source_branch` 不计入脏状态。
- [ ] 增加任务 worktree 自动提交和 source worktree 选择逻辑，任务提交失败时输出失败状态并保留任务资源。
- [ ] 增加直接/临时 source worktree 合并逻辑，合并成功后按 worktree 删除、分支删除顺序收尾，失败不级联。
- [ ] 运行聚焦回归测试，预期所有自动整合与保护场景通过。

### Task 3: 同步文档和 OpenSpec 状态

**Files:**
- Modify: `task-closeout-audit/SKILL.md`
- Modify: `/Users/lvdaxianer/.agents/skills/task-closeout-audit/SKILL.md`
- Modify: `openspec/changes/task-closeout-auto-integration/tasks.md`

- [ ] 更新文档描述自动整合、直接清理、未知 source 保留和失败保护。
- [ ] 同步安装副本并用 `diff` 验证相关规则一致。
- [ ] 完成代码审查和 OpenSpec 任务勾选。

### Task 4: 全量验证和集成

**Files:**
- Verify: `task-closeout-audit/scripts/audit_task_closeout.sh`
- Verify: `task-closeout-audit/tests/test_audit_task_closeout.sh`
- Verify: `openspec/changes/task-closeout-auto-integration/`

- [ ] 运行 `bash -n task-closeout-audit/scripts/audit_task_closeout.sh`。
- [ ] 运行 `bash task-closeout-audit/tests/test_audit_task_closeout.sh`。
- [ ] 若 `shellcheck` 可用，运行 `shellcheck task-closeout-audit/scripts/audit_task_closeout.sh`。
- [ ] 运行 `openspec validate task-closeout-auto-integration --type change --strict`。
- [ ] 检查 `git diff --check`、任务 worktree 状态和 source branch ancestry，完成提交、合并与归档。
