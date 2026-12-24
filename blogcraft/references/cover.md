# Cover Image (WeChat Official Account)

## Spec

- Size: **1125×480** (2.35:1) — fits WeChat head-article cover and share cards.
- Style: dark tech background + highlighted title + bottom topic pills + right-side visual motif.

## Steps

1. Copy the template `assets/cover-template.html` (verified dark style with 3D layer stack).
2. Edit the title (reuse or shorten the article's punchy title), top pill, and bottom topic capsules.
3. Screenshot with Playwright at viewport 1125×480:
   ```bash
   bun -e 'import {chromium} from "playwright"; const b = await chromium.launch(); const p = await b.newPage({viewport:{width:1125,height:480}}); await p.goto("file://<abs>/cover.html"); await p.waitForTimeout(500); await p.screenshot({path:"cover.png"}); await b.close()'
   ```
4. **Read the PNG back**: no clipped or overlapped characters, no garbled text, nothing touching canvas edges.

## Known pitfalls (already handled in template — keep them in mind when editing)

- **3D stack labels occluded by the layer above**: use two-character labels and position them toward the near corner (`left: 6%; bottom: 10%`).
- **Text counter-rotation**: rotating `rotateZ` only — never add back `rotateX` (causes mirrored text).
- **Title length**: ≤12 Chinese characters per line. If too long, **shorten the wording first** — do not just shrink font size and hope.
- **Title collides with the stack**: adjust stack `right` / `top` or add `scale(0.85)`. Read the screenshot after each tweak; aim to finish within 2 rounds.
