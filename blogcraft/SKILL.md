---
name: blogcraft
description: End-to-end pipeline for writing, revising, and publishing technical articles (blogs, WeChat posts, architecture deep-dives, launch posts). Covers requirement intake, opinion-driven outlining, archify diagrams, concrete example showcase cards and mood-matched meme illustrations, non-AI-sounding prose, cover generation, jsDelivr image hosting, platform adaptation, and commit standards. Use when the user asks to write, polish, or republish a technical article, blog post, or 推文.
---

# blogcraft: Technical Article Writing & Publishing Pipeline

Deliverables: article Markdown + figures (technical diagrams, example cards, and/or meme illustrations) + cover (for WeChat) + verified image URLs + share copy + convention-compliant commit.

The skill instructions are in English; **the articles and share copy it produces are written in Chinese by default** (unless the user explicitly asks for another language).

## 0. Pick the mode first

- **New article**: run the pipeline below. Read [references/preferences.md](references/preferences.md) at the start — confirmed user preferences override defaults here.
- **Revising an existing article**: follow [references/revision.md](references/revision.md) — change only what was asked; preserve verified code and image URLs; never rewrite unrelated paragraphs.

## New-article pipeline

```
1. Intake → 2. Research → 3. Thesis + outline approval → 4. Visuals
→ 5. Draft → 6. Cover → 7. Image hosting → 8. Share copy → 9. Check & commit
```

Load reference files on demand — do not read them all at once:

| Stage | Reference |
|---|---|
| 1-3 Intake, research, thesis & outline | [references/planning.md](references/planning.md) |
| 5 Drafting (craft, tables, format safety) | [references/writing.md](references/writing.md) |
| 4 Visuals (diagrams, example cards & meme images) | [references/diagrams.md](references/diagrams.md) |
| 6 Cover image | [references/cover.md](references/cover.md) |
| 7 Image hosting (jsDelivr) | [references/cdn.md](references/cdn.md) |
| Platform adaptation (WeChat links, etc.) | [references/platforms.md](references/platforms.md) |
| 8-9 Share copy & commit | [references/publish.md](references/publish.md) |

## Non-negotiable red lines

1. **Thesis first**: the outline must state a one-sentence core thesis (an arguable position) and its cost/trade-off. A table of contents summary is not a thesis.
2. **Real code only**: code examples come from real project source or docs — never invent APIs. After drafting, spot-check key identifiers with Grep in the codebase.
3. **Image progression**: draft with local relative paths (previewable); only declare done after remote URLs return HTTP 200.
4. **Right visual for the content**: for a **simple skill / rule / small tool introduction**, use mostly **example showcase cards** (bad vs. good, prompt → output — built from real examples via `assets/example-card-template.html`) plus **funny meme illustrations** (`assets/meme-template.html`); allow **0–1 flowcharts** per article — never turn checklists or usage lists into flowcharts. Reserve heavy archify use for genuine architecture/mechanism deep-dives (fix JSON and re-run; **never edit renderers**). Never hotlink random meme URLs.
5. **Text-image interleaving**: ≥3 images per 3000 Chinese chars (≥5 per 5000); avoid >600 chars of uninterrupted prose; every image gets a following explanation or punchline.
6. **Visual self-check**: read generated diagrams, example cards, meme illustrations, and covers back with an image reader before delivering.
7. **Pre-delivery check**: run `python3 <skill>/scripts/check_article.py <article.md>` and fix failures.
8. **Commit format**: use the `commit` skill when available; otherwise English Conventional Commit + type emoji + non-empty body + `Refs:` footer.

## Working directory convention

Put all artifacts in `artifacts/<topic-slug>/`: `article.md`, figure `.json`/`.html`/`.png` (diagram, example card, meme), `cover.html`/`cover.png`. Keep everything in one folder so hosting upload and commit stay atomic.

## Anti-patterns

- Writing the draft before confirming tone and platform
- Outlines with headings only and no core thesis
- Announcing completion while images still point to local paths
- Using Imgur or other China-unreachable image hosts
- Drawing flowcharts/lifecycle diagrams for a simple skill's checklists — or pasting memes that do not land a specific point
- Rewriting paragraphs the user did not ask to change during revision
- Delivering Markdown only, without figures and share copy
