---
name: blogcraft
description: End-to-end pipeline for writing, revising, and publishing story-driven technical articles (blogs, WeChat posts, architecture deep-dives, launch posts). Uses narrative spines (detective, growth, showdown) backed by an arguable thesis and real evidence, plus archify diagrams, concrete example showcase cards and mood-matched meme illustrations, non-AI-sounding prose, cover generation, jsDelivr image hosting, platform adaptation, and commit standards. Use when the user asks to write, polish, or republish a technical article, blog post, or 推文.
---

# blogcraft: Technical Article Writing & Publishing Pipeline

Deliverables: article Markdown + figures (technical diagrams, example cards, and/or meme illustrations) + cover (for WeChat) + verified image URLs + share copy + convention-compliant commit.

The skill instructions are in English; **the articles and share copy it produces are written in Chinese by default** (unless the user explicitly asks for another language).

## 0. Pick the mode first

- **New article**: run the pipeline below. Read [references/preferences.md](references/preferences.md) at the start — confirmed user preferences override defaults here.
- **Revising an existing article**: follow [references/revision.md](references/revision.md) — change only what was asked; preserve verified code and image URLs; never rewrite unrelated paragraphs.

## New-article pipeline

```
1. Intake → 2. Research → 3. Thesis + story spine approval → 4. Visuals
→ 5. Draft → 6. Cover → 7. Image hosting → 8. Share copy → 9. Check & commit
```

Default narrative principle: **story is the shell, thesis is the skeleton, real details are the evidence.** Pick `detective` (破案式), `growth` (成长式), or `showdown` (对决式) unless the user asks for a straight reference-style explanation.

Load reference files on demand — do not read them all at once:

| Stage | Reference |
|---|---|
| 1-3 Intake, research, thesis, story spine & outline | [references/planning.md](references/planning.md) |
| 5 Drafting (story craft, tables, format safety) | [references/writing.md](references/writing.md) |
| 4 Visuals (diagrams, example cards & meme images) | [references/diagrams.md](references/diagrams.md) |
| 6 Cover image | [references/cover.md](references/cover.md) |
| 7 Image hosting (jsDelivr) | [references/cdn.md](references/cdn.md) |
| Platform adaptation (WeChat links, etc.) | [references/platforms.md](references/platforms.md) |
| 8-9 Share copy & commit | [references/publish.md](references/publish.md) |

## Non-negotiable red lines

1. **Thesis + passing story gates**: the outline must state a one-sentence core thesis (an arguable position) and its cost/trade-off. In story mode it must ALSO pass all seven story gates below — both before showing the outline and again before delivery.
2. **Real code and real evidence only**: code examples come from real project source or docs — never invent APIs, error codes, metrics, or benchmark results. Real first-person/character incidents require real sources; fictional or composite personas, scenes, and dialogue are allowed only when explicitly labeled as illustrative in the opening paragraph and never presented as real proof. After drafting, spot-check key identifiers with Grep in the codebase.
3. **Image progression**: draft with local relative paths (previewable); only declare done after remote URLs return HTTP 200.
4. **Right visual for the content**: for a **simple skill / rule / small tool introduction**, use mostly **example showcase cards** (bad vs. good, prompt → output — built from real examples via `assets/example-card-template.html`) plus **funny meme illustrations** (`assets/meme-template.html`); allow **0–1 flowcharts** per article — never turn checklists or usage lists into flowcharts. Reserve heavy archify use for genuine architecture/mechanism deep-dives (fix JSON and re-run; **never edit renderers**). Never hotlink random meme URLs.
5. **Text-image interleaving**: ≥3 images per 3000 Chinese chars (≥5 per 5000); avoid >600 chars of uninterrupted prose; every image gets a following explanation or punchline.
6. **Visual self-check**: read generated diagrams, example cards, meme illustrations, and covers back with an image reader before delivering.
7. **Pre-delivery check**: run `python3 <skill>/scripts/check_article.py <article.md>` and fix failures; then re-run the seven story gates on the prose itself (not just the outline). Fix prose that passes the checker but fails the story gates.
8. **Commit format**: use the `commit` skill when available; otherwise English Conventional Commit + type emoji + non-empty body + `Refs:` footer.

## Story gates (hard stops for story mode)

A scene-setting intro followed by parallel knowledge chapters is NOT a story. Enforce all seven gates:

1. **Character + blind spot (人物与盲区)**: the protagonist has a concrete name (or a real first-person narrator, or an explicitly labeled fictional name) AND four facts: immediate goal, external stake/cost of failure, an old habit, and a blind spot/belief that causes the first wrong move. A job label alone ("a backend developer", "负责订单的开发") fails.
2. **Causal chain + non-interchangeability (因果链与不可调换测试)**: every beat follows `choice -> consequence -> forced next choice`, triggered by the protagonist's previous action. **Swap test:** if two sections can exchange positions without breaking cause-and-effect or losing a clue needed later, the outline is a parallel list — rewrite it before drafting.
3. **Escalation through failed attempts (冲突升级)**: escalation comes from attempts that seem reasonable to the protagonist's blind spot and fail in revealing ways. Each attempt surfaces a new clue that changes the protagonist's next question; obstacles escalate instead of three unrelated technical problems sitting side by side.
4. **Limited POV + on-screen scenes (视角与场景细节)**: narration stays close to what the protagonist knows right now. Every major beat lands on on-screen evidence and action (exact log/code/command/error, a search, a comparison, a pause, believable dialogue) rather than narrator summary. Do not dump the root-cause lecture in the opening before the protagonist earns it.
5. **Investigation turning point + action climax (转折与高潮验证)**: the protagonist discovers the turning-point insight through a concrete action (reproducing, comparing, tracing source, eliminating a hypothesis), not by hearing the author lecture. The thesis is stated plainly no later than the turning point. The climax is one decisive change followed by real verification (a real test/command run, reproducible before/after behavior, or verified case evidence) — never an invented metric.
6. **Visible ending change (人物变化与代价)**: the ending shows a concrete change in what the protagonist stops doing or does first next time, plus the cost/boundary they accept. Technical concepts enter the plot as obstacles, clues, tools, or costs — never as characters reciting documentation. The reader must still finish knowing what it is, how it works, its trade-offs, and how to use it.
7. **Honesty boundary for drama (叙事事实边界)**: real-person/real-incident claims need real records. For composite or fictional scenes, put a clear Chinese label in the opening (e.g. `人物与情节为合成示意，代码与规则来自真实项目`) that covers character, dramatized dialogue, and compressed timeline; keep all code, APIs, error codes, mechanisms, and any measured numbers strictly real.

## Working directory convention

Put all artifacts in `artifacts/<topic-slug>/`: `article.md`, figure `.json`/`.html`/`.png` (diagram, example card, meme), `cover.html`/`cover.png`. Keep everything in one folder so hosting upload and commit stay atomic.

## Anti-patterns

- Writing the draft before confirming tone and platform
- Outlines with headings only and no core thesis, or story outlines with plot beats but no technical mechanism
- Treating a role label ("a developer") as a protagonist, or giving the protagonist no blind spot / cost of failure
- Parallel knowledge chapters that pass headings and facts but fail the section swap test
- Narrator-announced twists, full root-cause spoilers in paragraph one, or characters reciting documentation in dialogue
- Inventing metrics, benchmark results, APIs, or error codes for drama — or presenting a fictional/composite persona or dramatized quote as a real record
- Sacrificing code, tables, or clear how-to-use answers for plot pacing, or hiding the thesis until a surprise ending
- Announcing completion while images still point to local paths
- Using Imgur or other China-unreachable image hosts
- Drawing flowcharts/lifecycle diagrams for a simple skill's checklists — or pasting memes that do not land a specific point
- Rewriting paragraphs the user did not ask to change during revision
- Delivering Markdown only, without figures and share copy
