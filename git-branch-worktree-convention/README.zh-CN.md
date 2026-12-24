# git-branch-worktree-convention

[English](./README.md) | [简体中文](./README.zh-CN.md)

项目级 **Git 分支与 worktree 约定**：一个 change 先确认唯一的集成分支，所有任务分支都从它切出，完成的任务再合并回它 —— 全程保护原始 checkout。`dev` 只是集成分支的一个例子，并非硬编码。

## 规范要点

- **集成分支模型**：首次任务开始前与用户确认一次，整个 change 内固定不变。不再另建“父分支/聚合分支”——集成分支本身就是唯一聚合点。最终停留在包含所有已合并任务的集成分支上。
- **任务分支命名**：`features/✅<change-id>-T<task-num>--<task中文名>` 与 `fixes/✅<change-id>-T<task-num>--<子问题中文名>`（✅ emoji 前缀 + 中文任务描述为本项目既有约定），附精确正则校验。
- **`SOURCE_BRANCH` 可追溯**：在 worktree 元数据（如 `.source_branch`）中记录来源分支，确保完成的任务合并回确认的集成分支 —— `task-closeout-audit` 也据此安全定位合并目标。
- **创建、合并、下一任务与原 checkout 保护**：原始 checkout 保持干净供手动工作使用；合并只在持有集成分支的干净 checkout/worktree 中执行。
- **校验清单**：首个任务前、每个任务前、任务清理前的检查项与不可违反规则（未经授权绝不强推、reset 或跳 hook）。

## 职责边界

| 关注点 | 权威归属 |
| --- | --- |
| 分支命名、集成分支来源、`SOURCE_BRANCH`、合并目标、原 checkout 保护 | **本 Skill** |
| Worktree 创建安全机制 | `using-git-worktrees`（外部 Skill） |
| 工作流时点与任务门禁 | `development-workflow` |
| 提交信息格式 | `commit` |

## 目录文件

- [`SKILL.md`](./SKILL.md) — 模型、权威边界、集成分支/命名/来源规则、核心提醒与硬性规则。
- [`references/procedures.md`](./references/procedures.md) — 可直接复制的分支/worktree 创建、`.source_branch` 写入、合并清理、下一任务与 checkout 保护命令及检查清单。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/git-branch-worktree-convention`）。在创建/校验任务分支或 worktree、合并已完成任务或执行 `task-closeout-audit` 时使用。

## 相关 Skill

- [`development-workflow`](../development-workflow/README.md) — 在强制开发循环中调用这里的分支/worktree 门禁。
- [`task-closeout-audit`](../task-closeout-audit/README.md) — 收尾时依赖 `SOURCE_BRANCH` 元数据与整合证据。
- [`project-hygiene`](../project-hygiene/README.md) — 确保 `.claude/worktrees/` 正确加入 `.gitignore`。
