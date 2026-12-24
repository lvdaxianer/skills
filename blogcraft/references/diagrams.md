# Diagrams & Illustrations (Technical Diagrams + Meme Images)

Not every article is an architecture deep-dive. Choose visuals by **what the article needs at that spot**: technical clarity or emotional punch. Two tracks are allowed and encouraged to mix in one article:

- **Technical diagram (Track A)**: explains structure, flow, state, or data. Use the `archify` skill (user-level, `~/.kimi-code/skills/archify`).
- **Meme / funny illustration (Track B)**: lands an emotion or relatable scene — a crash ("哎呀，翻车了！"), a crying requirement change, a smug "真香" moment. Build it with `assets/meme-template.html`, custom HTML/SVG, or an available image-generation tool. Never hotlink random external meme URLs.

## Choose visual mix by article flavor

| Article flavor | Primary visuals | Where meme / illustration images shine |
|---|---|---|
| Architecture deep-dive / source walkthrough | Mostly Track A archify diagrams | Optional light accent (0–2) at a pain point or intro; logic still carried by technical figures |
| Knowledge explainer / tool introduction / opinion | Mix Track A + Track B | Intro hook, common mistake scene, skepticism / counter-argument, closing payoff ("真香") |
| Pitfall postmortem / rant / light-hearted explainer | Track B + short Track A snippets/tables | Frequent emotional beats ("翻车", "当场裂开", "强行淡定", "真香"); pair every joke with real code/rules |

## Density & placement (hard rules)

- **≥3 images per 3000 Chinese chars, ≥5 per 5000** — both archify diagrams and meme PNGs count as `![alt](url)` figures.
- Consider a figure whenever uninterrupted prose exceeds **600 chars**.
- **Match figure type to purpose**:
  - Module / layered architecture → `architecture`
  - Request or call lifecycle → `sequence`
  - State transitions, retries, terminals → `lifecycle`
  - Multi-role steps, onboarding → `workflow`
  - Data movement / read-write models → `dataflow`
  - Before/after or good/bad comparison → side-by-side / two-branch diagram
  - "翻车", "崩溃", "真香", reader self-recognition ("也许你就这样提交的") → Track B meme illustration
- Put every figure in the **outline** before drafting: position + visual kind (`archify <mode>` or `meme`) + purpose (what logic it explains OR what emotion it punctuates).

## Track A: Technical diagrams via archify

### Workflow

1. Read the mode's schema (`~/.kimi-code/skills/archify/schemas/<type>.schema.json`) and example (`~/.kimi-code/skills/archify/examples/`). **Copy the example's field shapes — do not guess fields.**
2. Write `<name>.<type>.json` and render:
   ```bash
   node ~/.kimi-code/skills/archify/renderers/<type>/render-<type>.mjs <input>.json <output>.html
   ```
3. The renderer validates layout (label overlap, bounds). **Fix the JSON and re-run — never edit renderers.**
4. Screenshot with Playwright and read the PNG back with an image reader before delivery. Archify titles, diagram, and summary cards live inside `.container` — screenshot `.container` (not bare `svg`) when you want the full card-style figure, or bare `svg` for a pure diagram.

### Battle-tested lessons

- **Labels**: `labelAt` explicit coordinates are faster and more reliable than trial-and-error `labelDx`/`labelDy`.
- **Workflow drop edges**: labels on cross-lane `drop` edges often land on other lane nodes or lane headers — **omit labels on self-evident adjacent edges** and keep lane titles short (`Agent 处理` instead of a long sentence) so vertical drop arrows do not cross text.
- **Bidirectional vertical pairs**: separate outbound vs. return labels with explicit `labelAt` offsets (one left/up, one right/down).
- **Participant boxes** are ~86px wide in `sequence` mode: keep participant `label` short (≤4-5 Chinese chars), put long names in `sublabel`. Keep the first message `y` well below `segment.from` (~60px gap) so labels do not sit on segment titles.
- **Hide the toolbar before screenshotting**:
  ```js
  await page.addStyleTag({ content: '.toolbar{display:none!important}' })
  await page.locator('.container').screenshot({ path: outPng }) // or svg for pure diagram
  ```
- Keep `.json` source files — users who want style changes can edit labels and re-render in seconds.

## Track B: Meme & funny illustrations

### Rules that keep memes funny instead of awkward

1. **Emotion serves the point**: every meme illustrates a named moment next to the text it punctuates (e.g., after listing vague one-line commits: "哎呀，翻车了！"). Never drop a meme in a dry architectural paragraph just to fill space.
2. **Short, punchy text on image**: main caption ≤12 Chinese chars (`哎呀，翻车了！`, `这需求又改了？！`, `问题不大，还能跑`), optional subtitle ≤24 chars, badge ≤6 chars. Huge bold type, high contrast, clean margins — readable on a phone screen.
3. **Self-contained & clean**: use the bundled cartoon mascot template, self-drawn SVG/HTML, or a native image-generation tool when available. Do not use watermarked third-party stickers, celebrity faces, or offensive memes. Keep one visual style consistent across the memes in a single article.
4. **Caption / explanation after every meme**: one italic caption or punchline sentence right below the image (`*“哎呀，翻车了”——三个月后对着 git log 考古的人，大概就是这个表情。*`).
5. **Save HTML source next to PNG**: store `<name>.html` + `<name>.png` in `artifacts/<topic-slug>/` so caption tweaks re-render in seconds, then upload PNGs through jsDelivr exactly like Track A figures.

### Bundled template: `assets/meme-template.html`

Verified 960×540 comic-sticker template (offline self-contained SVG cat mascot, four moods, three color themes). Override parameters via URL query string — no file edits needed per image:

| Parameter | Values / example | Notes |
|---|---|---|
| `title` | `哎呀，翻车了！` | Main punchline, ≤12 Chinese chars |
| `sub` | `git commit -m "update"` | Small mono subtitle pill; empty string hides it |
| `badge` | `事故现场` | Top-left tilted stamp, ≤6 chars; empty string hides it |
| `mood` | `panic` / `cry` / `fire` / `smug` | Shocked crash / crying / unimpressed on fire / smug "真香" |
| `theme` | `cream` / `yellow` / `dark` | Warm paper / bold yellow / dark tech |

Render with Playwright (adjust `executablePath` to a cached Chromium or installed Chrome when Playwright's default browser binary is missing):

```bash
node --input-type=module - <<'EOF'
import { createRequire } from 'module';
const require = createRequire('<path-to-any-playwright-package>/package.json');
const { chromium } = require('playwright');
const base = 'file://<abs-path-to-skill>/assets/meme-template.html';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 960, height: 540 }, deviceScaleFactor: 2 });
const q = new URLSearchParams({
  mood: 'panic', theme: 'cream', badge: '事故现场',
  title: '哎呀，翻车了！', sub: 'git commit -m "update"'
});
await p.goto(base + '?' + q.toString());
await p.waitForTimeout(300);
await p.screenshot({ path: '<abs-article-dir>/11-meme-oops.png' });
await b.close();
EOF
```

To keep an editable HTML artifact for a specific meme, copy `meme-template.html` to `<article-dir>/<name>.html` and edit the `DEFAULTS` object at the top of `<script>` — opening it without query params then renders that exact caption.
