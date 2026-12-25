# blogcraft

[English](./README.md) | [简体中文](./README.zh-CN.md)

端到端技术文章写作、改稿与发布 skill。skill 文档为英文，**产出的文章、封面与分享文案默认用中文**（用户要求其他语言除外）。

它把"讲故事的技术写作法"、渐进式 `references/` 加载、archify 技术图解、真实示例卡片（Before/After、口令→产出）、按情绪搭配的搞笑梗图、公众号封面模板、GitHub + jsDelivr 图床、平台外链适配和可执行自检脚本整合成一条流水线。

## 核心能力

- **双模式**：新文 9 步流水线，或最小改动的改稿模式（保护已验证的代码和图片链接，不顺手重写无关段落）。
- **故事做外壳，观点做骨架，真实细节做证据**：默认提供三种叙事骨架——破案式（`detective`）、成长式（`growth`）、对决式（`showdown`），用户明确要求直述/查阅型内容时才用非叙事结构。大纲仍必须给出一句可被反对的核心主张及其代价/取舍。
- **七道故事硬门禁（skill 规则用英文写，文章用中文写）**：具体有名主角 + 当下目标、失败代价、旧习惯与认知盲区（只写“某开发”不合格）；`选择→后果→被迫的下一选择` 因果链并通过“段落调换测试”；由盲区引发的尝试带来冲突升级；贴近主角当下认知的视角与屏幕级细节；主角靠调查动作撞出转折（最迟在此明写观点）并以真实运行/证据验证高潮（绝不编指标）；结尾有可见的行为/习惯变化与代价边界；虚构/合成人物、压缩时间线和戏剧化对话必须在开头明示，但代码、接口、错误码、机制和指标必须真实。技术点只能作为障碍、线索、工具或代价进入情节，禁止并列知识章节。
- **写作水平方法**：写取舍不写广告、具体细节代替套话、一个概念三种方式讲透、让反方与边界自然落在情节里（不强制独立段落）、三遍改稿法（删/补/读）。
- **图文结合与格式安全**：图片密度硬指标（每 3000 字 ≥3 张）、表格/列表优先于大段文字、Markdown 格式安全规则（禁止加粗包行内代码等）。
- **配图与图床**：三轨配图按文章类型搭配——archify 技术图解、真实示例图卡片（坏 vs 好、口令→产出）、搞笑梗图（如“哎呀，翻车了！”）。介绍单个 skill 时以“示例图 + 梗图”为主，流程图全篇 0–1 张。内置示例卡片模板、梗图 HTML 模板、公众号封面模板（1125×480）、锁定 commit 的 jsDelivr 地址、公众号正文外链适配。
- **可执行自检与脚本**：`check_article.py` 拦截 AI 腔与 Markdown 格式隐患；`upload_images.py` 批量推图并替换为 jsDelivr 地址。

## 文件说明

- [`SKILL.md`](./SKILL.md) — 模式选择、流程总览、硬性红线与参考文档加载表（≤200 行）。
- [`references/`](./references/) — 规划、写作法、改稿 SOP、用户偏好、技术图解/示例图/梗图配图、封面、图床、平台适配、发布与提交。
- [`scripts/check_article.py`](./scripts/check_article.py) — 发布前自检：AI 腔词、加粗嵌套代码、图片密度、代码围栏闭合。
- [`scripts/upload_images.py`](./scripts/upload_images.py) — 批量推送本地图片并替换为锁定 commit 的 jsDelivr 链接。
- [`assets/cover-template.html`](./assets/cover-template.html) — 已验证的公众号封面模板（1125×480，深色主题）。
- [`assets/example-card-template.html`](./assets/example-card-template.html) — 已验证的 1080px 宽示例卡片模板（`compare` 对比或 `io` 口令→产出两种模式，软换行不改原文，高度自适应）。
- [`assets/meme-template.html`](./assets/meme-template.html) — 已验证的 960×540 漫画风梗图模板（`panic`/`cry`/`fire`/`smug` 四种表情，支持 URL 参数换文案，零外部图片依赖）。

## 安装与使用

把本目录复制到 Agent 的 skills 目录（如 `~/.kimi-code/skills/blogcraft` 或 `~/.claude/skills/blogcraft`），然后直接说："用 blogcraft 写一篇关于 XX 的技术文章"（默认走故事骨架，也可以指定"用破案式 / 成长式 / 对决式来讲"），或"帮我改一下这篇技术文章的语气"。

注意：技术图解默认调用用户级 `archify` skill（`~/.kimi-code/skills/archify`），未安装时改用当前环境可用的绘图能力；示例卡片和梗图直接用内置 `assets/` 模板（或自制 HTML/SVG）通过 Playwright/Chromium 本地渲染成 PNG，无需下载外部图片。

## 相关 Skill

- [`commit`](../commit/README.md) — 最终提交阶段的提交信息规范。
- [`knowledge-notes`](../knowledge-notes/README.md) — 面向项目内部知识库笔记治理；blogcraft 面向对外发布的文章。
