# Design

## Context

现有脚本只依据 ancestry 判断“已合并”，并且只清理已合并且干净的任务 worktree。脚本通过 `git worktree list --porcelain` 发现资源，任务目录固定为 `.claude/worktrees/`，任务 source 由 `.source_branch` 提供。实现必须保持 shell 脚本可独立运行、无外部依赖，并保留当前 worktree、锁定资源、路径边界和删除失败保护。

## Goals / Non-Goals

**Goals:**

- 从任务分支独有提交和 worktree 本地改动计算“是否仍需要 worktree”。
- 对有效 source branch 自动整合待保留内容，并在成功后清理。
- 对无待整合内容的任务直接清理。
- 对缺少 source 但有内容的任务保留并输出可解析原因。
- 让测试验证真实 Git worktree、提交、合并、冲突和锁定行为。

**Non-Goals:**

- 不猜测缺失 source，不自动选择 `master`、`main` 或当前分支作为合并目标。
- 不处理远程分支，不删除非任务命名空间，不清理孤立 worktree。
- 不强制删除当前或锁定 worktree，不重置 source worktree 的用户改动。
- 不引入新的运行时依赖或改变中文报告的外部格式约定。

## Decisions

### 1. 用内容证据而不是 merge 状态决定是否需要

对有有效 source 的任务，使用 `git rev-list --count <source>..<task>` 判断独有提交，并沿用排除 `.source_branch` 的 porcelain 状态判断本地改动。无 source 时，使用任务分支相对当前仓库可见基线的独有提交和本地改动作为保留证据；不能证明存在内容时才允许直接清理。这样能覆盖未合并、脏和未知三类输入，同时不把缺少 metadata 误认为已合并。

备选方案是只保留未知状态，安全但无法收尾；或把当前分支当作默认 source，操作目标不确定，故不采用。

### 2. 先在任务分支提交，再从 source worktree 合并

任务 worktree 有实际改动时，先排除 `.source_branch` 后执行 `git add -A` 和固定中文提交。source 分支存在注册 worktree 时，在该 worktree 中执行 `git merge --no-ff <task>`；source 没有注册 worktree 时创建临时 worktree 并在其中合并，避免切换用户当前 checkout。source worktree 脏或锁定时立即保留任务资源。

备选方案是将差异生成补丁直接应用到 source，难以保证提交 ancestry 和冲突语义；或切换主 checkout，可能破坏用户当前工作状态，故不采用。

### 3. 分阶段清理并保持失败不级联

只有任务提交成功、source 合并成功、临时 source worktree（如有）清理成功后，才删除任务 worktree；任务 worktree 删除成功后才执行 `git branch -d`。任一阶段失败都输出独立状态并保留关联 branch，便于下一次审计重试。

## Risks / Trade-offs

- [自动提交可能纳入用户原本想继续编辑的内容] → 仅在用户显式调用该收尾技能时执行，并将提交范围限制为任务 worktree 的实际变化；`.source_branch` 永不纳入提交。
- [合并冲突会留下未完成的 source 状态] → 不使用强制合并；冲突时保留任务资源并报告冲突阶段，source worktree 的冲突现场不再自动清理。
- [无法从未知 source 证明独有提交] → 只在能明确证明“没有待整合内容”时清理；只要有本地改动、分支提交或证据不足，就保留。
- [source 没有 worktree 时临时 worktree 可能清理失败] → 将临时 worktree 清理视为合并完成前的独立门禁，失败则保留任务分支，不继续删除。

## Migration Plan

1. 先更新回归测试，覆盖自动整合、无内容清理和未知有内容保留。
2. 实现脚本逻辑并同步技能文档与安装副本。
3. 运行脚本语法检查、收尾审计回归测试、OpenSpec 校验和代码审查。
4. 仅在所有验证通过后合并任务分支；旧的已合并且干净任务继续兼容，旧的脏/未合并输入按新规则自动整合或按证据保留。

## Open Questions

无。source 不可用时的保留策略和自动提交边界已经由规格固定。
