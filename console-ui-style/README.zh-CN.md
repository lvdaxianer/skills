# console-ui-style

[English](./README.md) | [简体中文](./README.zh-CN.md)

面向**管理后台 / 控制台类 Web 应用**的 UI 风格规范：固定结构布局 + 从参考图或基准现场推导色板的方法，避免千篇一律的“AI 模板脸”。

## 核心规范

- **固定结构**：窄左侧栏（64–88px 深色底）+ 悬停浮出子菜单（不在侧栏内展开）、细面包屑栏、三层页头（英文大写小标签 + 大标题 + 灰色描述）、紧凑列表（36–40px 行高、药丸 Tab、固定页码分页、最多露出 2 个行内操作、其余进“⋯”）、实体卡片网格、**一切弹框用右侧抽屉**（最多两层推入，不用居中 modal）、顶部 NProgress 路由过渡、左品牌宣讲右表单的 50/50 登录页。
- **强制多语言**：至少中/英双语，全部文案走 i18n 键值，不硬编码中文字符串。
- **分辨率门禁**：1440 × 900 设计基准（无横向滚动/截断/重叠），1280 兜底，1920 超宽屏内容区限宽 1600px 居中；抽屉宽度 `min(560px, 90vw)`。
- **色板推导**：有参考图从图中提取，无参考图用 OKLCH 明度步进推导 5 级强调色阶（`--accent`、`--accent-hi`、`--accent-deep`、`--accent-soft`、`--accent-ink`）。内置 4 套已验证基准色板（深绿控制台、墨黑开发者、纸白企业、藏蓝工业）。禁紫蓝渐变、玻璃拟态、发光描边、装饰性 3D。
- **组件库优先**：优先使用项目已有组件库（Ant Design、Element Plus、Naive UI 等）并覆盖样式变量，不重复造轮子、不主动引新库。
- **状态与图表**：骨架屏加载、带引导按钮的空态、失败重试、无权限态、右上角 Toast；仅用克制的 2D 图表。

## 目录与参考文件

- [`SKILL.md`](./SKILL.md) — 入口要点与执行约定。
- [`references/structure.md`](./references/structure.md) — 完整布局、子菜单、列表、卡片网格、抽屉、登录页与多语言规范。
- [`references/themes.md`](./references/themes.md) — OKLCH 色板推导方法与 4 套基准色板。
- [`references/tokens.md`](./references/tokens.md) — 字体、字阶与 CSS 变量命名表。
- [`references/charts.md`](./references/charts.md) — 图表取色与形式规范。
- [`references/gates.md`](./references/gates.md) — Floor / Reflex / Finish 三级交付门禁与审查流程。
- [`references/feedback.md`](./references/feedback.md) — 加载、空态、失败、无权限与 Toast 规范。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/console-ui-style`）。交付前必须完成 1440 × 900 与 1920 双视口截图，并交由全新上下文的 agent 做冷审查。

## 相关 Skill

- [`frontend-interaction-guidelines`](../frontend-interaction-guidelines/README.md) — 控件行为、交互状态与可靠性。
- [`design-to-development`](../design-to-development/README.md) — 全栈产品功能切片实现工作流。
