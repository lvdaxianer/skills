# Planning: Intake, Research, Thesis & Outline

## 1. Intake

Read [preferences.md](preferences.md) first and apply confirmed preferences. Ask only for what is still missing:

- **Topic**: what to cover, and what the user cares about most
- **Audience**: beginner vs. senior engineers — controls depth and jargon density
- **Tone**: formal / conversational / playful (default: conversational with a bit of wit, per preferences)
- **Platform**: WeChat Official Account (needs cover + image hosting, external links not clickable), Juejin, Medium, etc.
- **Length**: short (<1500 chars) / standard (3000-5000) / long (>5000 Chinese chars)

## 2. Research (project first, web second)

1. **Project sources first**: `docs/`, module READMEs, source code, `docs/examples/`. Code snippets must come from real files — never fabricate API names or parameters.
2. **Web search second**: find how others cover the topic. Purpose: identify the common consensus you can sharpen or disagree with, not copy their structure.
3. After drafting, verify key function/class/command names in prose actually exist in the repo with Grep.

## 3. Thesis & outline approval (thesis before sections)

The outline shown to the user must contain all of the following:

- **One-sentence core thesis**: a stance someone could disagree with. Test: *if the author claimed the opposite, the whole article would collapse.* Counter-example: "This post introduces Nexum's plugin design" (that is a table of contents, not a thesis).
- **Cost / counter-argument per major point**: note where each claim costs complexity so the draft does not read like an ad.
- **3-5 title candidates**: include at least one punchy hook-style title; avoid textbook-style labels.
- **Section-by-section outline**: each section lists its points AND the evidence backing them (code / data / scenario).
- **Visual / figure plan**: position, visual kind (`example` card, `meme`, or `archify <mode>`), and purpose (concrete input/output proof, structural clarity, or emotional beat such as "哎呀，翻车了！") of every figure — for simple skill intros keep flowcharts to 0–1 and favor `example` + `meme` (rules in [diagrams.md](diagrams.md)).

Do not write prose until the user approves the outline. Skip this gate in revision mode unless the user asks for restructuring.
