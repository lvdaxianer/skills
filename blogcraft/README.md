# blogcraft

[English](./README.md) | [简体中文](./README.zh-CN.md)

End-to-end technical article writing, revision, and publishing skill. The skill documentation is in English; **the articles, covers, and share copy it produces are in Chinese by default** (unless another language is requested).

It combines story-driven technical writing, progressive `references/` disclosure, archify technical diagrams, concrete example showcase cards, mood-matched meme illustrations, WeChat cover templates, GitHub + jsDelivr image hosting, platform link adaptation, and automated pre-delivery checks.

## What It Does

- **Two modes**: new-article pipeline (9 stages) or minimal-diff revision mode that protects verified code and image URLs.
- **Story shell, thesis skeleton, real evidence**: default narrative spines — `detective` (破案式), `growth` (成长式), and `showdown` (对决式) — plus an explicit non-narrative fallback when requested. Every outline still requires a one-sentence arguable thesis and its cost/trade-off.
- **Seven hard story gates (English rules, Chinese prose)**: named/concrete protagonist with goal, failure cost, old habit, and blind spot (a job label fails); `choice → consequence → next choice` causal chain passing a section swap test; escalation from blind-spot-driven failed attempts; limited POV and on-screen scene details; protagonist-driven investigation turning point (thesis stated plainly by then) and a climax proven by real verification; visible ending behavior change plus trade-off; strict fact/evidence boundaries with an explicit Chinese opening label for fictional/composite personas and dramatized dialogue. Technical concepts enter as obstacles, clues, tools, or costs — never parallel knowledge chapters.
- **Craft rules**: trade-offs over ads, concrete details over clichés, three-way concept explanation (analogy → code → scenario walkthrough), opposition/boundary placed naturally in the story, and a three-pass cut/add/read edit.
- **Rich text + figures**: hard density rules (≥3 figures per 3000 Chinese chars), tables/lists preferred over walls of text, and Markdown format-safety rules (no bold-wrapped inline code, etc.).
- **Visuals & hosting**: three visual tracks matched to article flavor — archify technical diagrams, concrete example showcase cards (bad vs. good / prompt → output), and mood-matched meme illustrations ("哎呀，翻车了！"). For simple skill intros, example cards + memes are the default and flowcharts are capped at 0–1 per article. Includes bundled example and meme HTML templates, WeChat cover template (1125×480), commit-pinned jsDelivr URLs, and WeChat external-link adaptation.
- **Executable checks & scripts**: `check_article.py` blocks AI-tell phrases and broken Markdown; `upload_images.py` bulk-pushes images and swaps references to jsDelivr URLs.

## Files

- [`SKILL.md`](./SKILL.md) — modes, pipeline overview, red lines, and reference-loading table (≤200 lines).
- [`references/`](./references/) — planning, writing craft, revision SOP, user preferences, diagrams / example cards / memes, cover, jsDelivr hosting, platform adaptation, publishing & commit.
- [`scripts/check_article.py`](./scripts/check_article.py) — pre-delivery checker for prose style, image density, and Markdown format safety.
- [`scripts/upload_images.py`](./scripts/upload_images.py) — bulk image push and jsDelivr reference replacement.
- [`assets/cover-template.html`](./assets/cover-template.html) — verified WeChat cover template (1125×480, dark theme).
- [`assets/example-card-template.html`](./assets/example-card-template.html) — verified 1080px-wide example showcase card (`compare` bad-vs-good or `io` prompt→output mode, soft-wrap preserves verbatim text, auto-sized height).
- [`assets/meme-template.html`](./assets/meme-template.html) — verified 960×540 comic-sticker meme template (`panic` / `cry` / `fire` / `smug` moods, URL-parameter overrides, no external images).

## Installation and Usage

Copy this folder into your Agent skills directory (e.g. `~/.kimi-code/skills/blogcraft` or `~/.claude/skills/blogcraft`). Then ask: "用 blogcraft 写一篇关于 XX 的技术文章" (defaults to a story spine; you can also specify "用破案式/成长式/对决式来讲") or "帮我改一下这篇技术文章的语气".

Note: technical diagrams use the external `archify` skill when installed at `~/.kimi-code/skills/archify` (otherwise use your environment's diagram capability). Example cards and meme illustrations render locally from `assets/` templates (or custom HTML/SVG) via Playwright/Chromium — no external image downloads.

## Related Skills

- [`commit`](../commit/README.md) — commit message format used in the final stage.
- [`knowledge-notes`](../knowledge-notes/README.md) — long-lived project notes knowledge base (blogcraft targets publishable articles rather than internal note systems).
