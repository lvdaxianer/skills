---
name: console-ui-style
description: UI style specification for admin/console web applications — fixed structure (narrow sidebar, flyout submenus, compact lists, right-side drawers, NProgress, split-screen login page with brand pitch on the left and form on the right) plus a method to derive a color palette from a reference image or baseline (avoiding generic AI-looking templates). Use when implementing layouts, navigation, lists, detail drawers, login pages, or route transition animations for such apps. Triggers include layout, admin console, dashboard shell, navigation, sidebar, list page, detail drawer, login page, loading animation, theme, and color palette.
---

# Console Web Application UI Style Specification

Follow this specification when implementing frontend pages, especially admin/console applications. Details live in `references/`; this file lists only the must-follow essentials:

- [references/structure.md](references/structure.md): Structure spec (layout, resolution, submenus, lists, drawers, animations, login page)
- [references/themes.md](references/themes.md): Palette derivation method and baseline palettes
- [references/tokens.md](references/tokens.md): Type scale and CSS variable naming
- [references/charts.md](references/charts.md): Chart colors and form rules
- [references/gates.md](references/gates.md): Delivery gates (Floor/Reflex/Finish tiers + dual-viewport screenshots and cold review)
- [references/feedback.md](references/feedback.md): Empty/loading/failure/no-permission states and toast feedback

## Structure Essentials (Details in references/structure.md)

1. **Layout**: Narrow left sidebar (64–88px, icon + small label, light text on dark background), thin breadcrumb bar at the top of the main content area, and a three-tier page header ("uppercase English eyebrow label + large title + gray description").
2. **i18n**: Mandatory — at least Chinese and English. All copy goes through i18n keys (never hardcoded), with the language switcher inside the user menu.
3. **Resolution**: Design baseline for PC is 1440 × 900, with 1280 fallback without horizontal scrolling. Never hardcode pixel widths that overflow. Drawers use `min(560px, 90vw)`. Verify at 1440 × 900 first, then 1920.
4. **Submenus**: Never expand inline inside the sidebar. On select/hover, float a popover menu to the right of the sidebar, themed to match.
5. **Lists**: Compact row height 36–40px, hairline dividers + hover background, pill tabs + search + total count, status shown as colored dots. Fixed page-number pagination (no infinite scroll); inline row actions beyond 2 collapse into a "⋯" menu.
6. **Entity card grids** (projects/apps): Dot + type tag + title/description + stats row + bottom action row; `auto-fill, minmax(320px,1fr)` responsive columns (~3 columns at 1440, ~4 at 1920).
7. **Dialogs**: Every dialog (detail/form/confirmation) is a right-side slide-out drawer — never a centered modal.
8. **Route transitions**: Thin NProgress bar at the top (theme accent color), plus a subtle content fade-in with slight upward shift.
9. **Login page**: Left dark brand pitch area (slogan + 2×3 feature card grid), right form. After login, show a full-screen dark loading page (logo + progress bar + text) for ~1–1.5s before entering the home page.

## Palette Essentials (Details in references/themes.md)

- A theme is not a fixed template: with a reference image, extract the palette from it; without one, derive it from a primary color using fixed proportional relationships. The 4 baseline palettes are starting points or fallbacks only.
- Anti-AI-look: pure, low-saturation colors. No purple-blue gradients, glassmorphism, glowing borders, or decorative 3D.
- After choosing the palette, run a contrast re-check before building out pages. Use one shared set of CSS variables across the whole project.

## Execution Conventions

- **Component-library first**: When the project already uses a component library (Ant Design / Element Plus / Naive UI, etc.), everything the library can provide (tables, drawers, popovers, pagination, toasts, skeletons, dropdowns) must use library components with style variables overridden to match this spec. Only build custom wrappers for components the library genuinely lacks, keeping them consistent with this spec. Follow the project's existing library choice; do not introduce a new library on your own.
- **Delivery gates**: Pass all Floor items, capture dual-viewport screenshots, and run a cold review by an agent in a fresh context (see [gates.md](references/gates.md)).
- **Feedback**: Skeleton screens for loading, guided CTA buttons for empty states, retry buttons for failures, and toasts pinned to the top-right corner (see [feedback.md](references/feedback.md)).
- **Tokens**: Follow type scale and CSS variable rules in [tokens.md](references/tokens.md); never hardcode color values or font sizes inside components.
- **Palette tuning autonomy**: The implementer decides fine-tuning direction (light/dark, warm/cool) based on product character rather than asking the user "which theme/color to pick". Only when the user supplies a brand/reference must you follow it strictly.
- One palette per project; structural rules never change with the theme.
