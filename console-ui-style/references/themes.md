# Theme and Palette Derivation

For structure, see [structure.md](structure.md). This section solves color: not a pick-one-of-four template, but deriving a palette on the spot for the current project.

## Common Requirements

**Pure or low-saturation colors** — no purple-blue gradients, no glassmorphism, no glowing borders, no random decorative 3D shapes. Use near-white text on dark backgrounds for contrast, and dark gray text on light-gray backgrounds. Express every color as a CSS variable.

## Derivation Method (Preferred)

1. **When a reference image exists** (product logo, official site, client brand color, competitor screenshot): extract background, primary, text, and border colors from it, labeling each as measured or derived; dark backgrounds automatically pair with light text. Do not change style on your own for business keywords like "sci-fi feel" or "medical" — follow the reference.
2. **When no reference image exists**: pick one primary color from the project logo or brand keywords, then derive the rest by these relationships:
   - **Derive variants in OKLCH, not hex addition/subtraction** (following Hallmark's theme method): sidebar = primary with reduced lightness (L down to ~35%) or an independent dark tone; content area = primary with high lightness (L ≥ 97%) or plain white; card = content background ± one lightness step, separated by a 1px hairline border. OKLCH lightness steps are perceptually uniform — more stable than hex "mix % black/white". Write the palette as `oklch(L% C H)` during derivation; it can compile to hex in production.
   - **An accent is a scale, not a single hex**: `--accent` (main), `--accent-hi` (hover lighter), `--accent-deep` (active/pressed), `--accent-soft` (tinted badge/selected background), `--accent-ink` (text on accent background — use `accent-deep` or near-black/white chosen for contrast). See tokens.md for the variable table.
   - Status colors have fixed semantics: green for success / red for failure / orange for warning — never drift with the theme.
   - **Tables and metric numbers use `tabular-nums`** (tabular figures align digits in columns), not monospace font; reserve monospace for IDs/UUID/JSON/code.
3. **Re-check**: Once the palette is chosen, run a self-check against contrast rules (near-white text on dark sidebar, dark-gray text on light-gray sidebar, readable text on accent backgrounds). Adjust lightness when failing — never ship low-contrast combinations.

## Baseline Palettes (Verified — Ready to Use or Tweak)

**Baseline A · Deep Green Console** (private platforms, ops consoles — reference CloudDesk)
- Sidebar `#0B3D2E` / text `#DCEFE6`; content `#F5F6F7`, card `#FFFFFF`, border `#E5E7EB`; accent `#16A34A`. Scale: hi `#22C55E`, deep `#15803D`, soft `#E7F6EC`, ink `#FFFFFF`.

**Baseline A prohibitions**: No gradients on green buttons; do not introduce a second colored signal beyond accent green; never pure-black text on the sidebar.

**Baseline B · Ink-Black Developer** (developer tools, technical products — reference Linear/Vercel, dark overall)
- Sidebar/content `#0F1115` / `#16181D`, separated by `#26282E` borders; text `#F2F3F5` / secondary `#B9BEC7`; card `#1C1E24`; single cool-blue accent `#5E6AD2`. Scale: hi `#7A86E8`, deep `#4A54B8`, soft `rgba(94,106,210,0.15)`, ink `#FFFFFF`.

**Baseline B prohibitions**: No colored shadows/glows; no second accent color; cards must never use pure white.

**Baseline C · Paper-White Enterprise** (office collaboration, internal apps — reference Notion/Feishu)
- Sidebar `#F1F1EF` / text `#5C5A55` / selected `#ECECEA`; content `#FFFFFF`, border `#E9E9E7`; restrained deep-green accent `#2F6F4F` (buttons may use black background with white text). Scale: hi `#3D8A64`, deep `#24573D`, soft `#E3EEE8`, ink `#FFFFFF`.

**Baseline C prohibitions**: No high-saturation colors (rely on grayscale for texture); no colored sidebar selected states; no shadows.

**Baseline D · Navy Industrial** (enterprise/government, industry systems — reference telecom admin)
- Sidebar `#10243E` / text `#D2DEEB`; content `#F2F5F9`, card `#FFFFFF`, border `#E3E9F0`; accent `#1B62D6`. Scale: hi `#3D7FE3`, deep `#134FAC`, soft `#E8F0FE`, ink `#FFFFFF`.

**Baseline D prohibitions**: No red-vs-blue clashing surfaces (shrink failure red to dot + text); no dark content area (content background must stay light).

## How to Apply

1. Decide the palette before starting: with a reference image, use the derivation method; without one, pick the baseline closest in character from the 4 baselines and tweak it. **Tweaking direction (brand hue, light/dark, warm/cool) is decided by the implementer from product character** — never bounce "which theme or color?" back to the user. Only follow strictly when the user explicitly provides a brand or reference.
2. Write the palette into global CSS variables; every subsequent page references only variables.
3. Run a contrast check after finalizing the palette, before building out pages.
4. One palette per project — do not improvise page by page. If a second palette is truly needed (e.g. dark mode), keep the same primary-color relationships.
