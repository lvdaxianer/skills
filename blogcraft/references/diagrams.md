# Visuals: Technical Diagrams + Example Cards + Meme Images

Do not default to flowcharts for every article. Choose each figure by **what the reader needs to see**: a structure, a concrete input/output example, or an emotional punchline.

Three visual tracks are available — and the article's flavor decides the mix:

- **Track A · Technical diagram (`archify`)**: explains complex architecture, component interaction, state, or data flow. Use `archify` (`~/.kimi-code/skills/archify`).
- **Track B · Example / showcase card (`示例图`)**: shows *what actually happens* — bad vs. good side-by-side (`compare`), or what the user says/pastes → what the skill/tool outputs (`io`). Build with `assets/example-card-template.html` or custom HTML cards using real examples.
- **Track C · Meme / funny illustration**: punctuates emotion and relatability — a crash ("哎呀，翻车了！"), crying over changed requirements, a smug "真香". Build with `assets/meme-template.html`, custom HTML/SVG, or an available image-generation tool. Never hotlink random external meme URLs.

## Visual mix rules by article flavor

| Article flavor | Recommended mix | Flowchart budget (Track A `workflow` / `sequence` / `lifecycle`) |
|---|---|---|
| **Simple skill / rule / prompt convention / small CLI intro** (e.g. a commit-format skill) | **Track B 示例图 + Track C 梗图 are the main course.** Show before/after messages, prompt→output examples, real terminal output; add 1–3 memes at shared pain points. At most 1–2 lightweight structure maps if a real file/relationship layout helps installation | **0–1 per article (prefer 0).** Never turn checklists, rule tables, or a 3-item usage list into flowcharts or state machines |
| Architecture deep-dive / runtime mechanism | Track A archify diagrams carry the logic; Track B cards for real payloads/error contracts | Allowed where topology/ordering genuinely needs it (no hard cap, avoid repeating prose) |
| Knowledge explainer / opinion / postmortem | Mix Track B concrete examples with Track C emotional beats; add Track A only for non-obvious structures | ≤2 per article; prefer an example card when a flowchart would only repeat a numbered list |

Why the cap on flowcharts for simple skills: a reader learning a skill wants to **see what to type and what comes back** (and laugh at the shared pain), not look at 5 generic boxes with renderer legends (`Agent logic` / `Policy`) restating a checklist they just read.

## Density & placement (hard rules)

- **≥3 images per 3000 Chinese chars, ≥5 per 5000** — Track A diagrams, Track B example cards, and Track C memes all count as `![alt](url)` images. For a standard 3000–5000 char simple-skill article, a healthy mix is roughly **2–5 示例图 + 1–3 梗图** and **0–1 flowcharts**.
- Consider a figure whenever uninterrupted prose exceeds **600 chars**.
- **Match figure type to purpose**:
  - Complex module/layered topology → Track A `architecture`
  - Complex multi-service call lifecycle → Track A `sequence` (not for a 3-step local skill)
  - Data movement / model transformations → Track A `dataflow`
  - "坏的长什么样 vs 好的长什么样" / "我说了什么 → 它产出了什么" / 终端或消息输出长什么样 → **Track B `example` card**
  - "翻车", "崩溃", "真香", reader self-recognition ("也许你就这样提交的") → **Track C `meme` illustration**
- Put every figure in the **outline** before drafting: position + track/kind (`archify <mode>` / `example` / `meme`) + purpose (logic, concrete proof, or emotional beat). In story mode, attach figures to story beats (翻车 meme at the failed attempt, `compare` card for failed vs. working behavior, diagram at the mechanism reveal) — never draw a flowchart that merely retells the plot's steps.

## Track A: Technical diagrams via archify

1. Read the mode's schema (`~/.kimi-code/skills/archify/schemas/<type>.schema.json`) and example (`~/.kimi-code/skills/archify/examples/`). **Copy the example's field shapes — do not guess fields.**
2. Write `<name>.<type>.json` and render:
   ```bash
   node ~/.kimi-code/skills/archify/renderers/<type>/render-<type>.mjs <input>.json <output>.html
   ```
3. The renderer validates layout. **Fix the JSON and re-run — never edit renderers.**
4. Screenshot with Playwright and read the PNG back with an image reader. Screenshot `.container` (with `.toolbar` hidden via `addStyleTag`) when you want title + summary cards, or bare `svg` for a pure diagram.

Battle-tested archify lessons:
- `labelAt` explicit coordinates beat trial-and-error `labelDx`/`labelDy`.
- Omit labels on self-evident adjacent edges; keep lane titles short so `drop` arrows do not cross lane header text.
- Sequence participant `label` ≤4–5 Chinese chars (put detail in `sublabel`); keep first message `y` ~60px below `segment.from`.
- Keep `.json` sources in `artifacts/<topic-slug>/`.

## Track B: Example / showcase cards (`示例图`)

### Rules for good example cards

1. **Real verbatim content**: example lines come from project source (`SKILL.md`, `references/examples.md`), real command output, or real git history — never invent APIs or fake outputs. If you select an excerpt, mark the tag honestly (`真实示例节选`); soft-wrap in display does not alter text (`pre` uses `white-space: pre-wrap`, so DOM `textContent` stays verbatim).
2. **Show the contrast or the I/O clearly**: `compare` mode for 坏示例 vs 好示例 / Before vs After / Full vs Simple; `io` mode for 用户口令/输入 → AI 或工具的实际产出. Put a one-line takeaway in the bottom yellow bar.
3. **Readable on mobile**: light card background, monospace lines ≥16px rendered size (template auto-fits to min 16px then soft-wraps), Chinese headers bold. Save `<name>.html` source with edited `DEFAULTS` next to `<name>.png` in `artifacts/<topic-slug>/`.
4. **Explain below the image**: 1–2 sentences pointing out the exact difference (`右侧多了非空 body 和 Refs footer`) — do not merely repeat labels.

### Bundled template: `assets/example-card-template.html`

Two modes via `DEFAULTS` (edit in copied `.html`) or URL query params (pass arrays as JSON strings, e.g. `leftLines: JSON.stringify([...])`):

| Parameter | Applies to | Example / notes |
|---|---|---|
| `mode` | both | `compare` (left vs right cards) or `io` (prompt bubble → output card) |
| `leftStyle`, `rightStyle` | compare | Card color mood: `bad` (red, default left), `good` (green, default right), `info` (blue — use when both sides are valid options like Full vs. Simple) |
| `kicker`, `title` | both | Top blue pill (`示例对比` / `口令 → 产出`) and card title |
| `leftLabel`, `leftTag`, `leftLines` | compare | Left red-accent card header + lines array |
| `rightLabel`, `rightTag`, `rightLines` | compare | Right green-accent card header + lines array |
| `promptLabel`, `prompt` | io | Top prompt bubble label and Chinese instruction |
| `outputLabel`, `outputTag`, `outputLines` | io | Output card header + exact output lines array |
| `takeaway` | both | Bottom yellow takeaway bar; empty string hides it |

Render snippet (screenshots `#stage`, which auto-sizes height to content):

```bash
node --input-type=module - <<'EOF'
import { createRequire } from 'module';
const require = createRequire('<path-to-any-playwright-package>/package.json');
const { chromium } = require('playwright');
const base = 'file://<abs-path-to-skill>/assets/example-card-template.html';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1120, height: 1400 }, deviceScaleFactor: 2 });
const q = new URLSearchParams({
  mode: 'compare', kicker: '示例对比', title: '单行手搓 vs Full 三段',
  leftLabel: '坏示例', leftTag: '只有标题',
  rightLabel: '好示例', rightTag: '三段齐全',
  leftLines: JSON.stringify(['fix bug']),
  rightLines: JSON.stringify(['✨ feat(auth): add JWT token validation', '', 'Add token middleware.', '', 'Refs: auth enhancement']),
  takeaway: '默认 Full Style 必须有非空 body 和 Refs footer'
});
await p.goto(base + '?' + q.toString());
await p.waitForTimeout(300);
await p.locator('#stage').screenshot({ path: '<abs-article-dir>/12-example-compare.png' });
await b.close();
EOF
```

Verify in Playwright that every visible `<pre>` has `scrollWidth <= clientWidth + 1` and `textContent` equal to the intended source text, then read the PNG back with an image reader.

## Track C: Meme & funny illustrations

1. **Emotion serves the point**: every meme illustrates a named moment next to the text it punctuates ("哎呀，翻车了！" after vague commit examples). Never drop a meme as filler in a dry architecture section.
2. **Short text on image**: main caption ≤12 Chinese chars (`哎呀，翻车了！`, `这需求又改了？！`, `谁把换行写成字了？`), optional subtitle ≤24 chars, badge ≤6 chars. One meme style per article.
3. **Self-contained & clean**: use the bundled template, custom SVG/HTML, or a native image-generation tool. No watermarked third-party stickers or celebrity faces. Save `.html` source next to `.png`.
4. **Caption / explanation after every meme**, then upload via jsDelivr like any other image.

### Bundled template: `assets/meme-template.html`

Verified 960×540 comic-sticker template (offline SVG cat mascot). Override via URL query string or edit `DEFAULTS` in a copied `.html`:

| Parameter | Values / example | Notes |
|---|---|---|
| `title` | `哎呀，翻车了！` | Main punchline, ≤12 Chinese chars |
| `sub` | `git commit -m "update"` | Mono subtitle pill; empty hides it |
| `badge` | `事故现场` | Top-left tilted stamp, ≤6 chars; empty hides it |
| `mood` | `panic` / `cry` / `fire` / `smug` | Shocked / crying / on-fire deadpan / smug |
| `theme` | `cream` / `yellow` / `dark` | Warm paper / bold yellow / dark tech |

Render with Playwright at viewport `960×540`, `deviceScaleFactor: 2`, calling `page.screenshot({ path })` after `waitForTimeout(300)` (same pattern as Track B, adjusting viewport to 960×540 and screenshotting `page` directly). All template PNGs go through GitHub + jsDelivr and must return HTTP 200 before delivery.
