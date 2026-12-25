# Revision Mode

Use this flow when the user asks to modify an existing article — never rerun the full new-article pipeline.

## Three principles

1. **Minimal diff**: touch only what the user pointed at. Untouched paragraphs, code blocks, and image URLs stay byte-identical.
2. **Protect verified assets**: image-hosting links and verified code examples stay unless the user explicitly asks or verification shows they broke.
3. **Local check after edits**: run `scripts/check_article.py` after tone or de-AI-tell edits to confirm no banned phrases or broken formatting were introduced.

## Common revision requests

| User says | Action |
|---|---|
| "语气太生硬 / 太正式" | Rewrite diction, sentence length, transitions, and metaphors only; keep code and structure |
| "来个狠点的标题" | Update H1 in place, offer 2-3 alternative styles; check whether the cover title needs updating too |
| "太简单了" | Identify what is missing (depth? trade-offs? walkthrough?) and add focused sections — do not pad word count |
| "太像说明书 / 改成讲故事" | Treat as a requested structural rewrite (not minimal diff): pick `detective` / `growth` / `showdown` per [planning.md](planning.md) and [writing.md](writing.md), design a named/concrete protagonist with a blind spot and a causal chain that passes the section swap test, keep the existing thesis, verified code, real evidence, and image URLs, label any fictional/composite persona and dialogue in the opening while keeping code and metrics real, confirm the seven-gate outline before rewriting prose, then re-run all seven gates on the prose |
| "这个不要了" | Delete the specified block and repair surrounding transitions |
| "图片都看不到" | Diagnose local-vs-remote URL first, fix via [cdn.md](cdn.md); never rewrite body text to "fix" images |
| "格式不对 / 改用表格" | Apply tables/lists per [writing.md](writing.md) and fix broken Markdown nesting; run the checker |
| "多图文结合" / "少配流程图，多用示例图和搞笑图" | For skill/rule intros swap redundant workflow/lifecycle diagrams for example cards (`example-card-template.html` with real verbatim examples) and meme illustrations (`meme-template.html`), each with a following explanation, re-upload via jsDelivr, and update figure refs/numbering |

## Keeping a comparison copy

For major rewrites (full tone or style overhaul), write the new version to a temporary file first and show the user a before/after summary before replacing `article.md`. Clean up temporary files afterward.

## Report

Report which lines/sections changed — never just say "已改好".
