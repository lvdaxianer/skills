# commit

[English](./README.md) | [简体中文](./README.zh-CN.md)

项目级提交规范 Skill：强制执行**中文 Conventional Commit + emoji 前缀 + 非空 body/footer** 规范。Skill 文档使用英文编写，生成的提交信息按规范使用中文。

## 核心规范

- **语言**：Subject 与 Body 必须为中文；Footer 可包含 `Refs:`、`BREAKING CHANGE:`、Issue ID 等英文技术标记。
- **格式**：`<emoji> <type>[optional scope]: <中文描述>`，例如 `🐛 fix(topo): 修复拓扑离线资源缺失问题`。
- **默认 Full Style**：Subject + 非空 Body（至少 1 行说明 what/why，每行建议 ≤72 字符）+ 非空 Footer（至少包含 `Refs:` 等追溯信息）。只有用户显式要求（如 `--style=simple`）时才使用 Simple Style。
- **Type 与 emoji 对照**：`feat` ✨、`fix` 🐛、`docs` 📝、`style` 🎨、`refactor` ♻️、`perf` ⚡️、`test` ✅、`chore` 🔧、`ci` 👷、`build` 📦、`revert` ⏪。
- **多行提交安全写法**：使用 HEREDOC（`git commit -m "$(cat <<'EOF' ... EOF)"`），避免把 `\n` 当作字面字符提交。
- **拆分原则**：多个独立变更应拆成多次提交。
- **集成支持**：支持 `Co-Authored-By` 与 `Refs: OpenSpec <change> task <id>` Footer。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 精简核心规则、格式骨架与提交前检查清单。
- [`references/examples.md`](./references/examples.md) — 完整提交示例、HEREDOC 命令、Co-Author、OpenSpec 与拆分示例。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/commit`），然后让 Agent 创建提交或调用 `/commit`。也可配合 `development-workflow` 进行逐任务提交。

## 相关 Skill

- [`development-workflow`](../development-workflow/README.md) — 逐任务提交工作流。
- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — 分支与 worktree 命名约定。
- [`code-review-spec`](../code-review-spec/README.md) — 代码审查红线规范。
