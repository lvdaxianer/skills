# blogcraft

[English](./README.md) | [简体中文](./README.zh-CN.md)

End-to-end technical article writing, revision, and publishing skill. The skill documentation is in English; **the articles, covers, and share copy it produces are in Chinese by default** (unless another language is requested).

It combines opinion-driven writing craft, progressive `references/` disclosure, archify diagrams, WeChat cover templates, GitHub + jsDelivr image hosting, platform link adaptation, and automated pre-delivery checks.

## What It Does

- **Two modes**: new-article pipeline (9 stages) or minimal-diff revision mode that protects verified code and image URLs.
- **Thesis before outline**: requires a one-sentence arguable thesis and its cost/trade-off before drafting — prevents articles from reading like doc summaries.
- **Craft rules**: trade-offs over ads, concrete details over clichés, three-way concept explanation (analogy → code → scenario walkthrough), a dedicated counter-argument section, and a three-pass cut/add/read edit.
- **Rich text + figures**: hard density rules (≥3 figures per 3000 Chinese chars), tables/lists preferred over walls of text, and Markdown format-safety rules (no bold-wrapped inline code, etc.).
- **Visuals & hosting**: archify renderer workflow, WeChat cover template (1125×480), commit-pinned jsDelivr URLs, and WeChat external-link adaptation.
- **Executable checks & scripts**: `check_article.py` blocks AI-tell phrases and broken Markdown; `upload_images.py` bulk-pushes images and swaps references to jsDelivr URLs.

## Files

- [`SKILL.md`](./SKILL.md) — modes, pipeline overview, red lines, and reference-loading table (≤200 lines).
- [`references/`](./references/) — planning, writing craft, revision SOP, user preferences, archify diagrams, cover, jsDelivr hosting, platform adaptation, publishing & commit.
- [`scripts/check_article.py`](./scripts/check_article.py) — pre-delivery checker for prose style, image density, and Markdown format safety.
- [`scripts/upload_images.py`](./scripts/upload_images.py) — bulk image push and jsDelivr reference replacement.
- [`assets/cover-template.html`](./assets/cover-template.html) — verified WeChat cover template (1125×480, dark theme).

## Installation and Usage

Copy this folder into your Agent skills directory (e.g. `~/.kimi-code/skills/blogcraft` or `~/.claude/skills/blogcraft`). Then ask: "用 blogcraft 写一篇关于 XX 的技术文章" or "帮我改一下这篇技术文章的语气".

Note: diagrams use the external `archify` skill when installed at `~/.kimi-code/skills/archify`; without it, generate figures by your environment's diagram capability.

## Related Skills

- [`commit`](../commit/README.md) — commit message format used in the final stage.
- [`knowledge-notes`](../knowledge-notes/README.md) — long-lived project notes knowledge base (blogcraft targets publishable articles rather than internal note systems).
