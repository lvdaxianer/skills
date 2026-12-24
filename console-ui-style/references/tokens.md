# Type Scale and CSS Variable Naming

## Fonts

- Body text: system sans-serif stack `-apple-system, "PingFang SC", "Microsoft YaHei", sans-serif`.
- Monospace (ID, UUID, JSON, timestamps, code): `ui-monospace, SFMono-Regular, Menlo, monospace`.

## Type Scale (Fixed — Do Not Improvise)

| Usage | Font Size | Font Weight | Notes |
|---|---|---|---|
| Uppercase English label / breadcrumb | 11px | 600 | Uppercase + 2px letter-spacing, theme accent color |
| Auxiliary text (time/IP/secondary notes) | 12px | 400 | Secondary text color |
| Table body, card content | 13px | 400/600 | Primary body size |
| Form fields, buttons | 14px | 400/600 | |
| Page title | 22px | 700 | |

Line height: 1.5 for body text, 1.3 inside table rows.

## CSS Variable Naming Convention

After deriving the palette, materialize it into these variables; the entire site references only variable names:

```css
--sidebar-bg        /* Sidebar background */
--sidebar-text      /* Sidebar icon/text */
--sidebar-active    /* Sidebar selected item background */
--content-bg        /* Content area background */
--card-bg           /* Card background */
--border            /* Hairline divider/border */
--accent            /* Accent: buttons, selection, progress bar, eyebrow labels */
--accent-hi         /* Accent lighter: button hover */
--accent-deep       /* Accent darker: button active/pressed, candidate text on accent bg */
--accent-soft       /* Very light accent tint: badges, selected backgrounds */
--accent-ink        /* Text color on accent background (white or accent-deep, chosen by contrast) */
--text-primary      /* Primary text */
--text-secondary    /* Secondary text */
--success           /* Success */
--warning           /* Warning */
--danger            /* Failure */
```

Rules:

- For a new color, look for an existing variable first; add one only if none fits and register it in this table.
- Never hardcode color values inside components; replace any hardcoded hex with a variable reference.
- For dark mode or a second palette, override only variable values — never touch component code.
