# project-hygiene

[English](./README.md) | [简体中文](./README.zh-CN.md)

以“检测驱动 + 托管块”方式幂等维护项目基线文件的卫生纪律 Skill，覆盖四份最容易随仓库演进而“腐烂”的文件：`.gitignore`、`.gitattributes`、`.editorconfig` 和 `.env.example`。

## 核心机制

- **只写托管块**：写入仅发生在 `# >>> project-hygiene (managed, do not edit by hand) >>> ... # <<< project-hygiene (managed) <<<` 标记内（使用对应文件的注释语法），托管块外手写内容永不修改。
- **按实际技术栈检测**：根据仓库中真实存在的清单文件和文件类型（`pom.xml`、`package.json`、`go.mod`、`Cargo.toml`、`pyproject.toml`、`composer.json`、Xcode 工程等）生成条目，落盘前先输出 diff。
- **密钥防泄漏**：无条件忽略 `.env` / `.env.*`（模板除外）、`*.pem`、`*.key`。已跟踪的密钥文件必须先 `git rm --cached` 移出跟踪再忽略，并提醒轮换密钥。
- **编辑器与 AI 工具目录**：不盲目整目录忽略 `.vscode/`、`.idea/`、`.claude/`、`.codex/` —— 先查 `git ls-files`，保留团队共享配置。
- **环境变量契约同步**：扫描源码中的 `process.env.*`、`os.Getenv`、`System.getenv`、`os.environ`、`${VAR}` 引用，将仅占位符的新键同步进 `.env.example`；疑似废弃变量只报告、不自动删除。

## 触发场景

初始化项目、新增或移除构建清单、出现新构建产物或工具目录、CRLF 换行污染、代码新增环境变量引用、发现疑似已跟踪密钥等。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 触发条件、托管块规则、基线红线摘要、冲突处理与硬性规则。
- [`references/detection-tables.md`](./references/detection-tables.md) — `.gitignore`、`.gitattributes`、`.editorconfig`、`.env.example` 完整检测表与生成片段。
- [`references/sync-and-directory-policies.md`](./references/sync-and-directory-policies.md) — 编辑器/AI 目录策略、移除策略、验证命令、一次性初始化清单与检查清单。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/project-hygiene`），然后让 Agent 检查仓库卫生或初始化基线文件。

## 相关 Skill

- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — `.claude/worktrees/` 权威约定。
- [`code-review-spec`](../code-review-spec/README.md) — 代码级命名与格式红线。
- [`development-workflow`](../development-workflow/README.md) — 流程中触发卫生检查的时点。

## 验证方式

本 Skill 由文档/提示词规则驱动，无独立运行时测试。同步后可按 `SKILL.md` 中的命令用 `git status --porcelain`、`git check-ignore -v`、`git check-attr -a` 和 `git ls-files --eol` 手动验证。
