# Diagrams: archify

Prefer the `archify` skill (user-level, `~/.kimi-code/skills/archify`). Every major technical article needs real figures.

## Density & placement (hard rules)

- **≥3 images per 3000 Chinese chars, ≥5 per 5000** — more is welcome.
- Consider a figure whenever uninterrupted prose exceeds **600 chars**.
- Match figure type to content:
  - Module / layered architecture → `architecture`
  - Request or call lifecycle → `sequence`
  - State transitions, retries, terminals → `lifecycle`
  - Multi-role steps, onboarding → `workflow`
  - Data movement / read-write models → `dataflow`
  - Before/after or good/bad comparison → a side-by-side or two-branch comparison diagram
- Put every figure into the **outline** (position + name + purpose) before drafting — never bolt figures on afterward.

## Workflow

1. Read the mode's schema (`~/.kimi-code/skills/archify/schemas/<type>.schema.json`) and example (`~/.kimi-code/skills/archify/examples/`). **Copy the example's field shapes — do not guess fields.**
2. Write `<name>.<type>.json` and render:
   ```bash
   node ~/.kimi-code/skills/archify/renderers/<type>/render-<type>.mjs <input>.json <output>.html
   ```
3. The renderer validates layout (label overlap, bounds). **Fix the JSON and re-run — never edit renderers.**
4. Screenshot with Playwright and read the PNG back with an image reader before delivery.

## Battle-tested lessons

- **Labels**: `labelAt` explicit coordinates are faster and more reliable than trial-and-error `labelDx`/`labelDy`.
- **Workflow drop edges**: labels on cross-lane `drop` edges often land on other lane nodes — **omit labels on self-evident adjacent edges** instead of nudging forever.
- **Bidirectional vertical pairs**: separate outbound vs. return labels with explicit `labelAt` offsets (one left/up, one right/down).
- **Participant boxes** are ~86px wide in `sequence` mode: keep participant `label` short (≤4-5 Chinese chars), put long names in `sublabel`.
- **Segment headers**: keep the first message `y` well below `segment.from` (~40px gap) so labels do not sit on segment titles.
- **Hide the toolbar before screenshotting**, otherwise theme/export buttons appear in the image:
  ```js
  await page.addStyleTag({ content: '.toolbar{display:none!important}' })
  await page.locator('svg').first().screenshot({ path: outPng })
  ```
- Keep `.json` source files — users who want style changes can edit labels and re-render in seconds.
