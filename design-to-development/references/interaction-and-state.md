# Design-to-Interaction State Reference

Design images usually show only the ideal success state. Before implementing, turn the visible design into tasks, states, and recovery paths; concrete interaction red lines are governed by `frontend-interaction-guidelines`.

## Design Input Extraction

Extract from text or images:
- Pages, routes, and page hierarchy
- Primary content, metadata, status badges, and action entry points
- Primary actions, secondary actions, and destructive actions
- Form fields, required fields, defaults, validation messages, and submission method
- List pagination, filtering, search, sorting, and selection behavior
- Modals, drawers, menus, tooltips, drag-and-drop, and keyboard paths
- Layout constraints on desktop, tablet, mobile, and narrow screens

Write anything an image cannot confirm into "Design Assumptions" — never silently invent business rules.

## Page State Matrix

Check every page for at least:

| State | What to Specify |
| --- | --- |
| Initial / loading | Page-level or local loading, and whether skeleton screens are used |
| Success | Main content, action results, and next path |
| Empty | Why it is empty and whether a next-step action is offered |
| No results | Search/filter criteria and how to clear them |
| Error | User-understandable cause, retry, and preserving user input |
| No permission | Hidden, disabled, or explained why |
| Offline / timeout | Whether retryable and whether draft is preserved |
| Long-running task | Progress, cancel, background run, and resume |
| Narrow screen | Content wrapping/reflow, scrolling, and action reachability |

## Operation State Matrix

Define item by item for save, submit, delete, publish, upload, batch actions, and search:

```text
Before trigger → During → Success → Failure → Retry / Undo / Recover
```

- Immediately enter loading/disabled on trigger to prevent duplicate requests.
- Delete and irreversible operations require confirmation first, with copy explaining consequences.
- Optimistic updates must have rollback or visible recovery paths.
- Search, filter, pagination, and tab switches must prevent stale responses from overwriting newer state.
- Batch actions state whether scope is "current page" or "all results" and handle partial success.

## Component and State Boundaries

- Page components own task paths and layout composition.
- Reusable components receive minimal stable identifiers — not full entities or large object graphs passed for convenience.
- Stores hold state shared across components and routes; inputs, dialogs, and local request states stay in components or composables first.
- The same product state uses consistent copy, placement, color, timing, and recovery behavior.
- When the project's existing component library provides a capability, reuse it first; custom components must record which component capabilities were searched and why they could not be reused.

## Visual Verification Boundary

Visual comparison checks layout hierarchy, spacing, color, typography, responsiveness, and state feedback; behavior tests check actionable outcomes. Never hide missing interactions behind snapshots, and never hardcode static text from a one-off mockup into a non-reusable component.
