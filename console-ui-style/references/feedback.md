# UI States and Message Feedback

Unified handling rules for list pages and asynchronous operations.

## Loading State

- Use **skeleton screens** for list loading: 3–5 gray placeholder bars with the same row height as real rows (36–40px) — never a centered spinner.
- Drawer/popover content loading: use skeleton bars inside the drawer too — never show a blank empty drawer.
- First page load exceeding 3s: keep the NProgress bar running at the top alongside the skeleton screen.

## Empty State

- Centered layout: icon or simple illustration + one explanatory sentence + one primary button (guiding the next action), e.g. "No applications yet — Register an app".
- When emptiness is caused by filters, change the button to "Clear filters".
- Never show a bare "No data" label with no guidance at all.

## Failure State

- Request failure: centered error message (one clear sentence like "Failed to load — check your network and retry") + a "Reload" primary button.
- Failure state replaces the entire list area — do not mix it with stale data.

## No-Permission State

- Whole-page no permission: centered lock icon + text "No access permission — contact your administrator"; never a blank page or crash page.
- Button/action-level no permission: gray out and disable, with hover tooltip explaining why (e.g. "Platform admins only") — better than hiding it and letting the backend error surface later.

## Toast Feedback

- Position: **pinned to the top-right corner** of the page, sliding in/out, stacking downward.
- Duration: success disappears automatically after 3s; failure stays 5s and has a manual close (×).
- Style: status icon on left + one-sentence message; semantic green for success, semantic red for failure, following the current theme palette.
- Copy states the result and the object, e.g. "Role bound to lvdaxianer" — never generic "Operation succeeded".
- Field-level errors on form submit failure: small red text below the corresponding field. Whole-form errors (like insufficient permission) summarize above the drawer's bottom action bar, plus a toast.
