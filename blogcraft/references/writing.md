# Drafting: Craft Over Templates

Goal: the article argues for a **thesis** and shows its **trade-offs and limits**.
Templates are the enemy of good writing — never open with stock phrases like "随着……的发展" or "大多数团队都会……".

## Five craft rules (in priority order)

### 1. Write trade-offs, not feature ads
For every design point ask: **what does it cost, and what would a skeptical reader push back on?**
- Ad version: the server never waits for plugins, so startup is fast.
- Trade-off version: the server never waits, which shifts `NOT_READY` handling to clients — and buys a host that never fails health checks because of a plugin.

### 2. Concrete details instead of abstractions
- ❌ 系统优雅地隔离了插件故障
- ✅ 插件 A 的 Hook 抛异常时，日志进入 Plugin Runtime 诊断，同一会话的 Hook B 照常收到 `run.completed`
- Detail sources: real error codes, file paths, function names, HTTP routes, measured numbers. Never invent numbers — write exact behavior when you lack metrics.

### 3. Explain a core concept three ways
For every core mechanism, give all three forms so readers truly understand:
1. **Plain analogy**: one sentence for intuition (the metaphor must map to the mechanism)
2. **Precise code/rules**: real code block, table, or state machine
3. **Concrete scenario walkthrough**: one complete scenario from start to finish (e.g., Session A activates `@crm` while Session B stays unactivated — what happens step by step)

### 4. Cut explanation ruthlessly — trust the reader
- Say a point once. Delete follow-ups like "这意味着……" and "这正是……的原因".
- After each section ask: **which sentence could I delete without losing meaning?** Delete it.

### 5. Give the opposition its own section
Include a short section (e.g. "反方：……" or "代价与边界") stating the strongest objection in plain terms and answering it honestly. If it cannot be answered, state the applicability boundary — do not pretend the objection away.

## Tables & lists before walls of text

Use tables or lists whenever any condition holds:
- **≥3 parallel items**: bulleted list or compact table
- **Two-sided comparison** (gain vs. cost, Session A vs. Session B, can vs. cannot): always a 2- or 3-column table
- **Ordered steps**: numbered list (`1. 2. 3.`) rather than a long sentence with "先……再……最后……"
- Keep tables to 3-4 columns; cells should be short phrases, never mini-paragraphs

## Rhythm & text-image interleaving

- Follow dense reasoning with a short 10-20 character sentence (not a slogan).
- Every 3-4 paragraphs of text, give an example card (bad vs. good / prompt→output), a diagram, a mood-matched meme beat, or a code block. For skill introductions prefer concrete example cards and memes over flowcharts.
- Put technical figures where the reader is puzzled; put funny meme images right after a relatable pain point or punchline ("哎呀，翻车了！"), never as random decoration.
- Pattern: text introduces concept → figure shows the whole → text points at parts of the figure → code grounds it; or text sets up the pain → meme lands the emotion → short explanation ties it back.
- After a figure, one sentence pulls attention to a specific detail — do not repeat the figure's labels.
- Optional italic caption line under each image telling readers what to look at.

## Three reference skeletons (not rigid molds)

1. **Mechanism / architecture deep-dive**: concrete scene → why it fails → core mechanism (trade-offs) → scenario walkthrough → how to use
2. **Source-code walkthrough**: a puzzling behavior → follow the call chain with a map → key branches → design intent
3. **Opinion / launch post**: thesis → why now → evidence and costs → hands-on proof → call to action

## Three-pass revision (run internally before delivery)

- **Pass 1 — Cut**: trim 15-30% of length; remove summary sentences, repeated explanations, stock openings first
- **Pass 2 — Add**: add missing trade-offs, scenario walkthroughs, and real identifiers (codes/paths/endpoints)
- **Pass 3 — Read**: read aloud silently; split any 3+ consecutive sentences over 30 Chinese characters

## Markdown rendering safety (prevents broken preview formatting)

1. **Never nest inline code inside bold (`**...**`)**: some Markdown previewers print literal `**`. Write the bold phrase in plain text and move the code span outside.
2. **Avoid quotes inside backtick spans wrapped in quotes** (produces `""session""`): show JSON values in tables or fenced code blocks instead.
3. **Do not wrap a single symbol in backticks** (e.g. `` `@` `` renders as a special glyph in some previewers): write "显式 @ 提及" as plain text.
4. **Use `[label](url)` links**, not bare URLs pasted inside parentheses. For WeChat, avoid relying on clickable body links (see [platforms.md](platforms.md)).

## AI-tell floor

Enforced words live in `scripts/check_article.py` (`总而言之`, `综上所述`, `值得注意的是`, `让我们一探究竟`, `众所周知`, `不难看出`). Also ban: "不仅……更是……" constructions, rule-of-three parallelism, slogan endings on every section, and empty adjectives (`强大的`, `高效的`).
