# frontend-interaction-guidelines

[English](./README.md) | [简体中文](./README.zh-CN.md)

**Frontend interaction quality** standards for implementation and review — making pages, components, forms, lists, and workflows reliable, understandable, and consistent in behavior, states, feedback, and recovery. Complements visual-design skills (it governs behavior, not visual taste).

## What It Covers

- **Scope**: Pages, components, forms, modals, lists, dashboards, editors, workflows, buttons, loading/empty/error/disabled/offline/permission states, submit/delete actions, debounce/throttle, drag-and-drop, selection and batch operations, tooltips/popovers/menus, keyboard behavior, motion, responsive interaction, accessibility interaction quality, cross-page state consistency, runtime resilience, and page lifecycle.
- **Two modes**: `implementation mode` and `review mode` (prioritized findings).
- **Async Operation Lifecycle**: Trigger → in-flight → success / failure → retry / cancel / recover, preventing duplicate triggers and stale-response overwrites.
- **Specific patterns**: Submit/delete/pay duplicate prevention, reversible optimistic updates with rollback, destructive action confirmation, list/table refresh without flicker, and consistent state copy/placement.

## Files

- [`SKILL.md`](./SKILL.md) — scope, mode selection, async operation lifecycle, and non-negotiable rules.
- [`references/interaction-checklist.md`](./references/interaction-checklist.md) — full interaction review checklist.
- `agents/` — agent interface metadata.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/frontend-interaction-guidelines`). `design-to-development` and `development-workflow` load it for frontend interaction work; its canonical rules outrank other skills on frontend interaction behavior.

## Related Skills

- [`console-ui-style`](../console-ui-style/README.md) — visual layout, palette, and drawer/list structure conventions for admin consoles.
- [`design-to-development`](../design-to-development/README.md) — full-stack product slice workflow that integrates these interaction rules.
- [`frontend-interaction-guidelines` vs `code-review-spec`](../code-review-spec/README.md) — `code-review-spec` delegates frontend interaction matters here.
