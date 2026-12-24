# console-ui-style

[English](./README.md) | [简体中文](./README.zh-CN.md)

UI style specification for **admin / console web applications**: a fixed structural layout plus a method to derive a custom color palette from a reference image or baseline, designed to avoid the generic "AI template" look.

## What It Enforces

- **Fixed structure**: Narrow left sidebar (64–88px, dark background) with hover flyout submenus (never inline expansion), thin breadcrumb bar, 3-tier page header (uppercase English eyebrow + large title + gray description), compact lists (36–40px rows, pill tabs, fixed page-number pagination, max 2 inline actions + "⋯"), entity card grids, **all dialogs as right-side drawers** (max 2 stacked, never centered modals), NProgress route transitions, and a 50/50 login page with a dark brand pitch on the left and form on the right.
- **Mandatory i18n**: At least Chinese and English via i18n keys — no hardcoded UI strings.
- **Resolution gates**: 1440 × 900 design baseline (no horizontal scroll/clipping), 1280 fallback, 1920 ultrawide capped at 1600px centered; drawers use `min(560px, 90vw)`.
- **Palette derivation**: Extract from reference images when given, or derive with OKLCH lightness steps into a 5-variable accent scale (`--accent`, `--accent-hi`, `--accent-deep`, `--accent-soft`, `--accent-ink`). Four verified baseline palettes (Deep Green Console, Ink-Black Developer, Paper-White Enterprise, Navy Industrial) included. No purple-blue gradients, glassmorphism, glow borders, or decorative 3D.
- **Component-library first**: Use the project's existing library (Ant Design, Element Plus, Naive UI) and override variables rather than rebuilding components or adding new libraries.
- **States & charts**: Skeleton loading, guided empty states, retry on failure, no-permission states, top-right toasts; 2D-only restrained charts.

## Files and References

- [`SKILL.md`](./SKILL.md) — entry rules and execution conventions.
- [`references/structure.md`](./references/structure.md) — full layout, submenu, list, card grid, drawer, login, and i18n rules.
- [`references/themes.md`](./references/themes.md) — OKLCH palette derivation and the 4 baseline palettes.
- [`references/tokens.md`](./references/tokens.md) — fonts, type scale, and CSS variable naming table.
- [`references/charts.md`](./references/charts.md) — chart colors and form rules.
- [`references/gates.md`](./references/gates.md) — Floor / Reflex / Finish delivery tiers and review workflow.
- [`references/feedback.md`](./references/feedback.md) — loading, empty, failure, no-permission, and toast specs.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/console-ui-style`). Before delivery it requires dual-viewport screenshots (1440 × 900 and 1920) and a cold review by an agent in a fresh context.

## Related Skills

- [`frontend-interaction-guidelines`](../frontend-interaction-guidelines/README.md) — behavior, interaction states, and reliability of controls.
- [`design-to-development`](../design-to-development/README.md) — full-stack product implementation workflow.
