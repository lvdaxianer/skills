# development-workflow

[English](./README.md) | [简体中文](./README.zh-CN.md)

强制的**开发流程入口 Skill**：默认强制执行“需求头脑风暴 → 用户确认计划 → 确认集成分支与任务 worktree → OpenSpec 计划 → 任务边界/调度 → TDD RED/GREEN → REST API 文档门禁（适用时）→ 实现一致性审计与领域代码审查 → 逐任务提交并合并 → 归档与最终审计”循环，前一个任务未完成前不进入下一个。

## 显式用户退出机制（必须用户明确说出）

| 用户说 | 效果 |
|---|---|
| `"不要 workflow"` / `"不用 workflow"` / `"no workflow"` | 完全不启用本工作流，按普通任务处理 |
| `"不要 OpenSpec"` / `"不用 OpenSpec"` / `"skip OpenSpec"` | 跳过所有 OpenSpec 阶段，改用 OpenSpec 之外的持久任务清单 |
| `"不要分支"` / `"不要 worktree"` / `"no branch"` | 直接在当前分支/checkout 编辑、测试、提交，跳过分支/worktree 和回合合并 |
| `"不用检查"` / `"不用审计"` / `"跳过审计"` / `"no audit"` | 只跳过逐任务审计门禁（计划一致性、领域审查、验证、提交、终审仍保留） |

退出机制绝不因用户沉默、任务很小或模型自行判断而推断成立；退出项可以组合（除完全退出外），且不会自动放宽各领域权威 Skill（除非用户明确点名退出它们）。状态报告中的 `Opt-outs` 行必须回显当前生效的退出项。

## 编排的下游权威 Skill

- 分支/worktree 命名、`SOURCE_BRANCH`、原 checkout 隔离 → `git-branch-worktree-convention`
- 提交信息格式 → `commit`
- 代码级红线 → `code-review-spec`
- 后端可靠性 → `backend-reliability-guidelines`
- 前端交互 → `frontend-interaction-guidelines`
- 生产日志 → `logging-boundaries`
- 项目基线文件 → `project-hygiene`
- REST API 文档 → `rest-api-documentation`
- Worktree 创建安全机制 → `using-git-worktrees`（外部 Skill）

还包含：任务 worktree 收口门禁、风险分级标准变更档位、子 Agent 派发边界、强制任务循环、门禁规则与固定状态输出格式。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 精简入口：退出机制、流程图、领域权威委托、提交规则、状态格式与 reference 加载表。
- `references/sources-and-stages.md` — 依赖 Skill 来源、权威规则路径与阶段边界。
- `references/openspec-planning.md` — OpenSpec 资产结构、校验与归档规则。
- `references/worktree-closure-and-tiers.md` — worktree 收口门禁与 S/M/L 风险分级。
- `references/dispatch-and-task-loop.md` — 任务边界字段、并发上限与 29 步任务循环。
- `references/gate-rules.md` — 完整门禁清单。

## 安装与使用

将本目录连同仓库中的配套 Skill 一起复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/development-workflow`）。本流程默认严格，需要精简时请显式使用上述退出短语。若需要带 PRD 门禁和 RSI 上下文的产品级交付总控，参见 `prodflow`。

## 相关 Skill

- [`prodflow`](../prodflow/README.md) — 产品到交付总控（在 `DEVELOPMENT_READY` 后交接给本流程）。
- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — 循环内分支与 worktree 规范。
- [`commit`](../commit/README.md) — 逐任务提交信息规范。
