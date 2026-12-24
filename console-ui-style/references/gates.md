# Delivery Gates

Borrows Hallmark's (github.com/Nutlope/hallmark) tiered gate philosophy: rules do not all carry equal weight — sort them into three tiers.

## Floor: Never Pass (Blocks Delivery)

If any item fails, fix it before delivering:

- **Resolution**: No horizontal scroll, no clipping, no overlap in a 1440 × 900 viewport; no horizontal scroll at 1280 either.
- **Contrast**: Body text-to-background contrast ≥ 4.5:1, large headings ≥ 3:1; white or dark text on accent backgrounds must be readable.
- **i18n completeness**: No hardcoded UI strings bypassing i18n; `zh` and `en` locale keys match exactly; switching languages never shows raw key names.
- **Factuality**: Never fabricate real data, features, or links; clearly label demo/mock data.
- **Interaction usability**: Buttons give click feedback, forms can submit/show errors, drawers open and close — no dead clickable elements.

## Reflex: Model Default Instincts (Waivable with Reason)

These are common patterns in AI-generated pages — avoid by default; when intentionally used because this spec mandates them, treat them as "documented and accepted" rather than re-litigating:

- Page header "English eyebrow label + large title + description" three-tier structure (mandated by this spec — CloudDesk style rather than mechanical defaulting).
- Colored status dots, pill tabs, skeleton screens.
- Strong separation of a dark sidebar + light content area.

What is genuinely AI-flavored and NOT on the waiver list: purple-blue gradients, glassmorphism, glowing borders, full-page centered heroes, recoloring a single word inside a title, and screens full of icon cards.

## Finish: Craftsmanship Details (Reminders, Non-Blocking)

- Hover transitions run 150–200ms with natural easing.
- Numbers use `tabular-nums`; timestamps/IDs use monospace where appropriate.
- Table column alignment follows content type (text left, numbers right, status centered).

## Delivery Workflow

1. Once pages are done, use a headless browser to take one screenshot at **1440 × 900** and one at **1920**.
2. Hand the screenshots to a **review agent in a fresh context** (without the implementation history) to review visually: check against this skill's Floor list plus overall visual quality and list issues.
3. Fix the review findings and pass re-review before delivering; note review feedback and fixes in the delivery notes.
