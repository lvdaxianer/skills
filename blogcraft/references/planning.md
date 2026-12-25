# Planning: Intake, Research, Thesis & Outline

## 1. Intake

Read [preferences.md](preferences.md) first and apply confirmed preferences. Ask only for what is still missing:

- **Topic**: what to cover, and what the user cares about most
- **Audience**: beginner vs. senior engineers — controls depth and jargon density
- **Tone**: formal / conversational / playful (default: conversational with a bit of wit, per preferences)
- **Platform**: WeChat Official Account (needs cover + image hosting, external links not clickable), Juejin, Medium, etc.
- **Length**: short (<1500 chars) / standard (3000-5000) / long (>5000 Chinese chars)

Default to a story-driven narrative spine. Do not add an extra intake question about skeleton choice — pick `detective` (破案式), `growth` (成长式), or `showdown` (对决式) from the topic and state the choice in the outline. Use a non-narrative reference skeleton only when the user explicitly asks for a straight/reference-style explanation or the deliverable is mainly a lookup reference.

## 2. Research (project first, web second)

1. **Project sources first**: `docs/`, module READMEs, source code, `docs/examples/`, git history, real issues/PRs, test failures, command output. Code snippets must come from real files — never fabricate API names or parameters.
2. **Collect real narrative anchors**: look for an actual bug, failed attempt, error log, benchmark, user workflow, or design dispute that can carry the opening and turning point. Record where each anchor came from (file, commit, issue, command, or reproducible test).
3. **Web search second**: find how others cover the topic. Purpose: identify the common consensus you can sharpen or disagree with, not copy their structure.
4. After drafting, verify key function/class/command names in prose actually exist in the repo with Grep.

## 3. Thesis, story gates & outline approval (thesis before sections)

Default principle: **story is the shell, thesis is the skeleton, real details are the evidence.** A good story creates a reason to care about the mechanism; it never replaces the mechanism. A role-less narrator explaining three parallel mechanisms fails story mode even if each section has a scene intro.

The outline shown to the user must contain all of the following in story mode:

- **One-sentence core thesis**: a stance someone could disagree with. Test: *if the author claimed the opposite, the whole article would collapse.* Counter-example: "This post introduces Nexum's plugin design" (that is a table of contents, not a thesis). The reader should feel the central question early and see the thesis stated plainly no later than the turning point — never hide it until the final paragraph as a twist, and never delay a first-principles orientation beyond what a new reader needs to follow the scene.
- **Chosen skeleton & opening honesty label**: name `detective` (破案式), `growth` (成长式), or `showdown` (对决式), and write the exact Chinese label that will appear in the opening if the persona, dialogue, or timeline is fictional/composite (e.g. `以下人物与排查过程为合成示意，代码与规则来自真实项目`). Real-person or first-person incident claims must cite real sources.
- **Character card (4 mandatory fields)**:
  1. name (or real first-person narrator, or labeled fictional name such as `老周`) and concrete role
  2. immediate goal for this story (specific enough to fail or succeed on-page)
  3. external stake / cost of failure (what happens to them if they fail — not vague "users suffer")
  4. old habit AND blind spot / wrong belief that causes their first wrong move
- **Limited POV / knowledge budget**: state what the protagonist knows at three points — opening, turning point, and climax. Flag any technical fact that cannot appear in narration yet because the protagonist has not discovered it. This prevents paragraph-one root-cause spoilers and omniscient lecture drift.
- **Causal section chain**: list sections in fixed order. For every section after the inciting one, explicitly write:
  - `Trigger from previous beat`: which prior choice/consequence forces this scene
  - `Protagonist's choice -> consequence -> forced next choice`: the action and its cost, in causal language (`因为……所以……结果……只好……`)
  - `Technical point + narrative role`: what the reader learns AND its job in the story (`obstacle` / `clue` / `tool` / `cost`); never "character explains feature X"
  - `On-screen scene anchor`: exact log/code/command/error on screen, physical action, or short dialogue (not abstract mood)
  - `Evidence source`: real file path, commit/issue, command run, test, or reproducible behavior
  - `Ending beat change`: for the final beat, state the observable behavior/habit change (`before: first instinct X` → `after: first instinct Y`) alongside the accepted trade-off.
- **Non-interchangeability check (swap test result)**: explicitly explain why the major sections cannot be reordered (each later scene needs a clue/decision produced by an earlier one). If two sections can swap cleanly, merge them into a single causal scene or rewrite their triggers before showing the outline. Never pass three parallel anti-patterns as three parallel story sections.
- **Escalating attempts & turning-point action**: state which reasonable attempt grows out of the blind spot, what new clue falsifies the current assumption, and the exact investigative action that produces the turning-point insight (reproduction, A/B comparison, call-chain trace, source read).
- **Climax verification plan**: name the single decisive change and the REAL verification that proves it on-page (a command/test to run, a reproducible input→output pair, or verified real-case before/after). Never invent latency, QPS, error-rate, or count improvements; if you have no measured number, show exact behavior or run the test and report what actually happened.
- **Cost / counter-argument per major point**: note where each claim costs complexity so the draft does not read like an ad. In story mode, mark whether it lands in a failed attempt, a competing route's genuine win, or the closing boundary beat.
- **3-5 title candidates**: include at least one punchy hook-style title rooted in the story's conflict or outcome (scene, failure, reversal); avoid textbook labels and fake clickbait promises.
- **Technical completeness check**: confirm that across the causal sections (using compact code blocks, 3-4 column tables, or numbered steps where clearest) the reader still gets unambiguous answers to what it is, how it works, what it costs, and how to use it.
- **Visual / figure plan**: position every figure at a story beat, with visual kind (`example` card, `meme`, or `archify <mode>`) and purpose (concrete proof at the climax, structural clarity at the mechanism reveal, or emotional beat such as "哎呀，翻车了！" at a real failure). Never diagram the plot's checklist just to summarize the story; for simple skill intros keep flowcharts to 0–1 and favor `example` + `meme` (rules in [diagrams.md](diagrams.md)).

Before presenting the outline, self-audit it against all seven story gates in [SKILL.md](../SKILL.md). If any gate fails — especially the swap test or character blind spot — fix the outline silently first, do not present a weak outline for approval.

Do not write prose until the user approves the outline. Skip this gate in revision mode unless the user asks for restructuring.
