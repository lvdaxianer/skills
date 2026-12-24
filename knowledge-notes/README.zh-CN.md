# knowledge-notes

[English](./README.md) | [简体中文](./README.zh-CN.md)

把项目中的 Markdown/文本笔记当作**可导航的知识系统**维护，而不是彼此孤立的文档 —— 覆盖笔记角色、故事线、语义互链、相近主题对比和架构图表达。

## 核心能力

- **先预检**：用 `rg --files` 找出 `.md`、`.markdown`、`.txt`、索引、README、术语表与已有资源，识别断链和孤立节点。
- **四种工作模式**：新写/改写、治理/修复、关系/对比、视觉表达。默认直接修改项目文件（用户只要求分析或审阅时不动文件）。
- **故事线结构**：背景/问题 → 核心概念 → 运作机制 → 示例或证据 → 边界/限制 → 相近主题对比 → 应用/下一步，并按笔记角色调整。
- **语义关系与差异化**：建立上位/下位、前置/后续、相近/对立、方法/示例、原因/结果等有意义的关系并补充反向入口；按具体维度说明“何时选 A、何时选 B”。
- **视觉与可编辑图源**：文字或表格能表达清楚就不配图；架构图优先保留可编辑 Mermaid 图源，图片与正文保持可追溯。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 适用范围、工作流程与规则。
- [`references/knowledge-model.md`](./references/knowledge-model.md) — 笔记角色、关系选择矩阵、故事线模板与治理清单。
- [`references/visualization.md`](./references/visualization.md) — 视觉选择矩阵、Mermaid 约定与图像生成规则。
- [`agents/openai.yaml`](./agents/openai.yaml) — OpenAI 兼容的 Agent 界面元数据。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/knowledge-notes`），然后让 Agent 编写、整理或审阅项目笔记。

## 相关 Skill

- [`project-context-sync`](../project-context-sync/README.md) — 同步到 Agent 启动文件的结构化项目事实。
- [`rest-api-documentation`](../rest-api-documentation/README.md) — 结构化的 REST API 模块文档。
