# frontend-interaction-guidelines

[English](./README.md) | [简体中文](./README.zh-CN.md)

**前端交互质量**实现与审查规范 —— 让页面、组件、表单、列表和工作流在行为、状态、反馈与恢复路径上可靠、可理解且一致。它与视觉设计类 Skill 互补：本 Skill 管“行为”，不管“好不好看”。

## 覆盖范围

- **适用范围**：页面、组件、表单、弹窗、列表、仪表盘、编辑器、工作流、按钮，loading / empty / error / disabled / offline / permission 状态，提交/删除操作，防抖/节流，拖拽，选择与批量操作，tooltip/popover/menu，键盘行为，动效，响应式交互，无障碍交互质量，跨页状态一致性，运行时韧性与页面生命周期。
- **两种模式**：`Implementation mode`（实现）与 `Review mode`（分级审查）。
- **异步操作生命周期**：触发前 → 触发中 → 成功 / 失败 → 重试 / 撤销 / 恢复，防止重复触发与过期响应覆盖新状态。
- **重点模式**：提交/删除/支付防重、乐观更新可回滚、破坏性操作二次确认、列表/表格刷新防闪烁，以及跨页面统一的状态文案、位置与恢复方式。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 范围、模式选择、异步操作生命周期与不可违反的交互规则。
- [`references/interaction-checklist.md`](./references/interaction-checklist.md) — 完整交互审查清单。
- `agents/` — Agent 界面元数据。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/frontend-interaction-guidelines`）。`design-to-development` 和 `development-workflow` 在前端交互任务中加载本 Skill；在前端交互行为领域，本 Skill 的规则具有最高优先级。

## 相关 Skill

- [`console-ui-style`](../console-ui-style/README.md) — 后台/控制台布局、色板与抽屉/列表视觉结构规范。
- [`design-to-development`](../design-to-development/README.md) — 集成这些交互规则的全栈产品切片流程。
- [`code-review-spec`](../code-review-spec/README.md) — 代码审查红线（前端交互问题交由本 Skill 裁决）。
