# project-context-sync

[English](./README.md) | [简体中文](./README.zh-CN.md)

以可提交、可迁移的 `.project-context/` 目录作为项目启动事实的**唯一事实源**，并将确认过的项目事实幂等同步到 `.claude/CLAUDE.md`、`.codex/AGENTS.md`、`.kimi/AGENTS.md` 等 Agent 入口文件。

## 核心机制

- **事实源**：`.project-context/` 包含 `project.md`、`conventions.md`、`commands.md`、`architecture.md` 和 `targets.json`（也可增加其他 `.md` 文件）。
- **只改托管块**：只更新目标文件中的 `<!-- BEGIN PROJECT-CONTEXT:managed --> ... <!-- END PROJECT-CONTEXT:managed -->` 区块，区块外的用户内容完整保留。
- **确定性脚本**（`scripts/context_sync.py`）：`init` → 编辑 `.project-context/*.md` → `preview` → `verify` → `sync`。重复执行 `sync` 不产生额外 diff。
- **安全红线**：拒绝绝对路径、`..` 目录穿越、逃逸项目根目录的符号链接和疑似密钥（Token、密码、私钥等）。报错只输出类别和相对路径，不回显密钥值。

## 适用场景

- 用户明确要求“记住这条项目规则”或保存稳定的项目约定。
- 新 `git clone` 的项目需要恢复多个 Agent 的启动上下文。
- 将同一组项目事实同步到 Claude、Codex、Kimi 或 `targets.json` 注册的自定义入口文件。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 工作流、文件格式与安全规则。
- [`scripts/context_sync.py`](./scripts/context_sync.py) — 确定性 init/preview/verify/sync 命令行脚本。
- [`tests/test_context_sync.py`](./tests/test_context_sync.py) — 覆盖同步、目录穿越、符号链接与密钥检测的测试。

## 使用方式

```bash
# 在目标项目根目录执行（将 <skill-root> 替换为已安装的 skill 路径）
python <skill-root>/scripts/context_sync.py init --root .
python <skill-root>/scripts/context_sync.py preview --root .
python <skill-root>/scripts/context_sync.py verify --root .
python <skill-root>/scripts/context_sync.py sync --root .
```

安装 Skill 本身：将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/project-context-sync`）。

## 相关 Skill

- [`project-hygiene`](../project-hygiene/README.md) — 维护 `.gitignore` 等基线文件（可忽略本地配置、保留共享上下文）。
- [`context-handoff`](../context-handoff/README.md) — 一次性会话交接包（区别于长期项目事实）。
