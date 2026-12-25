# Drafting: Craft Over Templates

Goal: tell a **true technical story** that argues for a **thesis** and shows its **trade-offs and limits**.
Default principle: **story is the shell, thesis is the skeleton, real details are the evidence.**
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

### 3. Explain a core concept three ways — spread across the story
Give all three forms for every core mechanism across the article, placed where investigation, obstacle, or climax needs them — never as three adjacent textbook subsections or a character lecturing all three in one scene:
1. **Plain analogy**: one sentence for intuition (the metaphor must map to the mechanism)
2. **Precise code/rules**: real code block, table, or state machine
3. **Concrete scenario walkthrough**: one complete scenario from start to finish (e.g., Session A activates `@crm` while Session B stays unactivated — what happens step by step)

### 4. Cut explanation ruthlessly — trust the reader
- Say a point once. Delete follow-ups like "这意味着……" and "这正是……的原因".
- After each section ask: **which sentence could I delete without losing meaning?** Delete it.

### 5. Give the opposition a real place in the story
State the strongest objection in plain terms and answer it honestly. In story mode it can live inside a failed attempt, a round the rival approach genuinely wins, or a closing boundary beat ("那什么时候这招不灵？") — a standalone section (`反方：……` / `代价与边界`) is optional, not mandatory. If it cannot be answered, state the applicability boundary; never pretend the objection away.

## Narrative craft: seven story gates in prose (default story mode)

Outline gates are not enough — the prose itself must pass all seven gates. Re-check each one before delivery.

1. **Character + blind spot (人物与盲区)**:
   - Give the protagonist a concrete name (or real first-person "我" backed by real experience, or an explicitly labeled fictional name) and make all four character facts felt in the opening 300–500 Chinese chars: immediate goal, external stake/cost of failure, old habit, and blind spot that drives their first move.
   - ❌ Role label: "负责订单的后端开发打开日志平台……" (could be anyone; nothing personal at stake)
   - ✅ Character: `老周` habitually adds log lines whenever something breaks, wants to give the user an answer before handoff, and believes more logs mean more safety.
2. **Causal chain + non-interchangeability (因果链与不可调换测试)**:
   - Write transitions as consequence, not topic shift. Ban connector words that merely stack topics (`再说……`, `另外……`, `还有一个问题……`) when what follows was not caused by the previous action. Replace with causal pressure: what the protagonist just saw, ruled out, or broke that forces the next move.
   - **Swap test on finished prose:** try swapping two adjacent sections mentally (or swapping their core technical point). If headings and transitions can be patched in two sentences and the article still reads fine, rewrite the beats so one section's action genuinely produces the next section's clue or problem.
3. **Escalation through failed attempts (冲突升级)**:
   - The first wrong move must come from the blind spot (e.g. turning DEBUG on, adding `log.info` everywhere, raising a timeout). It fails in a way that teaches something AND creates a sharper problem.
   - Every scene earns its keep twice: moves the protagonist's situation (`goal → choice → consequence → new pressure`) AND advances understanding. Cut scenes that only set mood or repeat what a heading already said. Never arrange three independent technical chapters as "one more thing went wrong".
4. **Limited POV + on-screen scenes (视角与场景细节)**:
   - Stay inside what the protagonist knows at that moment. Early prose shows symptoms and clues on screen; mechanism explanations appear only when a question on-page demands them.
   - Ground each beat in 2–3 concrete on-screen details: the exact log line/code/command, what the protagonist clicks/pastes/compares, a brief hesitation or line of dialogue. Prefer specific action over narrator summary (`他把 traceId 粘进搜索框，盯着两行一模一样的 ERROR` beats `排查过程十分艰难`).
   - Do not dump the full root cause and fix in paragraph two just to "give the thesis early". State the core question early; state the thesis plainly at the turning point once the evidence makes it land.
5. **Investigation turning point + action climax (转折与高潮验证)**:
   - Turning point = protagonist runs an investigative action (reproduction, controlled comparison, call-chain trace, reading a specific branch in source) that falsifies their old belief, then states the insight/thesis in plain words.
   - Climax = ONE decisive change followed by a real verification scene: run the real test/command (or use verified real-case evidence), show exact input/output or code behavior before and after, and let the protagonist react to that concrete result. Never invent latency/QPS/error-rate numbers to make the climax feel bigger; write exact behavior when metrics do not exist.
6. **Visible ending change + opposition/boundary (变化、代价与反方)**:
   - Close the loop on the character's habit: show the concrete moment next time (or imagine it concretely in story terms) — before: first instinct was X; after: first instinct is Y — and what trade-off/cost they now accept.
   - Give the strongest objection a real place in the story: inside a failed attempt, a round the rival approach genuinely wins, or a closing boundary beat ("那什么时候这招不灵？"). A standalone section (`反方：……` / `代价与边界`) is optional; honest answer and applicability boundary are mandatory.
7. **Factual honesty & labeled fiction (叙事事实边界)**:
   - Real-person / real-incident stories must come from real records (issues, commits, logs, the user's own account). Never pass a fictional incident off as a real production postmortem.
   - Fictional or composite named characters, compressed timelines, scene-setting details, and dramatized dialogue ARE allowed — and encouraged over faceless "某开发" — as long as an explicit Chinese label appears in the opening paragraph (e.g. `人物与情节为合成示意，代码与规则来自真实项目`).
   - Regardless of label: code snippets, API names, error codes, mechanisms, and all numerical metrics/benchmarks must be real and verified. Fiction may dramatize what a character says; it may not invent evidence.

### Technology's role in a story (anti-lecture gate)

Technical concepts enter scenes in four roles only: **obstacle** (what blocks the goal), **clue** (what contradicts the current belief), **tool** (what the protagonist uses to test or fix), or **cost** (what the fix makes harder). Never put a documentation paragraph into a character's mouth just to explain a feature.

Protect technical density at the point of need: keep real code blocks, exact error strings, 3-4 column tables, and numbered steps wherever they explain better than prose. The story changes the order and motivation in which facts arrive — it does not remove facts. By the end, the reader must clearly know what it is, how it works, what it costs, and how to use it.

### Parallel-list failure vs. causal chain (self-test reference)

- ❌ Parallel-list case report: Section 1 explains missing stack traces → Section 2 explains duplicate logging → Section 3 explains MDC loss. Sections can be shuffled; protagonist is a camera lens.
- ✅ Causal chain: protagonist searches a user-supplied `traceId` to settle the ticket before handoff → finds two `ERROR` lines and no stack → habit drives him to turn DEBUG on and add logs to "see more" → the flood buries context and exposes an async line carrying a different request's ID → he stops adding logs and traces where MDC and exceptions cross boundaries → fixes the boundary and re-sends one real test request to verify. Swapping sections 3 and 4 breaks the discovery path.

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

## Story skeletons (default) and non-narrative fallback

Pick by topic in the planning stage; these are reference shapes, not fixed chapter templates — merge or reorder beats ONLY by rebuilding explicit causal triggers so the seven story gates and the section swap test still pass:

1. **Detective / 破案式** — for debugging, source-code walkthroughs, postmortems, mysterious behavior:
   protagonist with a blind spot meets a puzzling symptom → habit-driven first hypothesis → concrete attempt whose failure exposes a contradictory clue → protagonist forced to test the new question → root-cause mechanism discovered via trace/reproduction (code + trade-offs) → decisive fix and real verification → next-time instinct change and boundary
2. **Growth / 成长式** — for skill/rule/tool introductions, workflow upgrades, refactoring:
   concrete protagonist with a goal and a stubborn old habit → old approach seems to work → specific trigger exposes its cost and a failed attempt escalates the problem → new insight through hands-on trial (thesis stated plainly) → how the new mechanism works when needed (code + rules) → before/after real proof → changed habit, cost, boundary, and how the reader can try it
3. **Showdown / 对决式** — for architecture choices, opinion pieces, A-vs-B trade-offs:
   a concrete decision-maker facing a task with real stakes (plus their initial bias) → route A chosen for a reason and genuinely wins a round → hidden cost surfaces in a consequence route B was designed to solve → route B tried (or modeled on the same task) and exposes its own cost → decision criteria emerge from comparing consequences (core thesis) → concrete choice rule and where neither fits. Do not write this as a neutral feature table with a story hat; keep the decision-maker's stakes driving each round.
4. **Non-narrative fallback** — only when the user asks for a straight/reference explanation or the piece is mainly lookup material:
   concrete question → thesis → mechanism (trade-offs) → scenario walkthrough → how to use

## Three-pass revision (run internally before delivery)

- **Pass 1 — Cut**: trim 15-30% of length; remove stock openings, repeated morals after scenes, narrator spoiler summaries, throat-clearing transitions, and suspense filler first
- **Pass 2 — Add**: add missing causal links (`choice → consequence → forced next choice`), on-screen actions/details, trade-offs, scenario walkthroughs, and real identifiers (codes/paths/endpoints); check that every story beat has real evidence behind it
- **Pass 3 — Read**: read aloud silently; run all seven story gates on the final prose including the section swap test and limited-POV check, confirm the ending shows a concrete habit/behavior change, and split any 3+ consecutive sentences over 30 Chinese characters

## Markdown rendering safety (prevents broken preview formatting)

1. **Never nest inline code inside bold (`**...**`)**: some Markdown previewers print literal `**`. Write the bold phrase in plain text and move the code span outside.
2. **Avoid quotes inside backtick spans wrapped in quotes** (produces `""session""`): show JSON values in tables or fenced code blocks instead.
3. **Do not wrap a single symbol in backticks** (e.g. `` `@` `` renders as a special glyph in some previewers): write "显式 @ 提及" as plain text.
4. **Use `[label](url)` links**, not bare URLs pasted inside parentheses. For WeChat, avoid relying on clickable body links (see [platforms.md](platforms.md)).

## AI-tell floor

Enforced words live in `scripts/check_article.py` (`总而言之`, `综上所述`, `值得注意的是`, `让我们一探究竟`, `众所周知`, `不难看出`). Also ban: "不仅……更是……" constructions, rule-of-three parallelism, slogan endings on every section, and empty adjectives (`强大的`, `高效的`).
