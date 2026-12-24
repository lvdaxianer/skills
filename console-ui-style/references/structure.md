# Structure Specification

The full version of the "Structure Essentials" in SKILL.md. Common to all themes — never changes with the palette.

## 1. Overall Layout: Narrow Left Sidebar + Main Content Area

- Left navigation is **narrow** (icon + short label only, ~64–88px wide) — expressive yet prominent.
- The left sidebar uses a **color clearly distinct from the main content area** for strong visual separation.
- Left sidebar layout: brand logo at top, nav items in the middle (icon above, small text label below), and secondary actions at bottom (user, settings, language switcher).
- Main content area: a thin breadcrumb/title bar on top (with search box, user avatar, status badge), and page content below.
- Page content header uses a three-tier structure: "small breadcrumb/eyebrow label (uppercase English, accent/muted color) + large title + one-line gray description".
- **Fixed top-right bar order**: search box → status badge → user area (avatar + name/role + logout button).
- Clicking the avatar opens a user menu (popover style): profile info, language/theme switcher, logout. "Logout" is a red text item pinned at the bottom.
- **Breadcrumb ↔ sidebar linkage**: The page-header eyebrow label must map back to the selected sidebar item. Check both are consistent before delivery — never "breadcrumb in module A, sidebar highlighting B".

## 2. Internationalization (Mandatory)

- All pages **must be internationalized** with at least Chinese and English. Never hardcode Chinese strings inside components.
- All copy goes through i18n keys (e.g. `t('user.list.title')`). Organize locale files by page/module with `zh` and `en` keys strictly aligned.
- The language switcher lives in the top-bar user menu (see Section 1). Switching takes effect immediately and persists the choice.
- Write copy semantically without concatenating sentence fragments (avoids word-order bugs across Chinese and English). Format dates and numbers by the current locale; never translate IDs or code.
- Uppercase English eyebrow labels (breadcrumbs, page-header eyebrows) are decorative styling labels — they too go through i18n and update when the language switches (or follow the i18n label mapping).

## 3. Resolution Adaptation (Mandatory)

- All PC pages use **1440 × 900 as the design baseline resolution**. Every layout must be fully usable there: no horizontal scrollbar, no clipped content, no overlapping.
- 1280–1440 narrow fallback: layout compression is allowed (fewer columns, wrapping toolbars), but no horizontal scrolling and must remain usable. No deep mobile adaptation required.
- Never hardcode pixel widths that cause overflow on smaller screens: main content adapts via flex/grid, table column widths use `minmax` or percentages, and action columns can compress or collapse into "⋯".
- Drawer width uses capped expressions like `min(560px, 90vw)` so it never crushes content on lower resolutions.
- On ultrawide screens (1920 and above), cap the content container at `max-width: 1600px` centered with side whitespace to avoid unreadably long table rows.
- At acceptance, actually render and check in a 1440 × 900 viewport, then verify at 1920 width. Both must be clean.

## 4. Submenus: Hover Flyout

- Nav items with children **never expand inside the sidebar**. On select/hover, float a **small popover menu to the right of the sidebar** (title + child item list) with shadow and rounded corners. Popover colors follow the current theme.
- While the flyout is visible, the corresponding sidebar item stays highlighted (small left vertical bar or light background).
- The flyout sits **flush against the sidebar's right edge** and aligns vertically with the selected item.
- At most **two flyout levels**. Deeper hierarchy moves into the page (left in-page sub-navigation or top tabs) — never popovers inside popovers beyond that.
- Flyout child items use list layout (optional dot prefix) with a clear hover highlight background.

## 5. List Pages: Compact Style

- Compact row height (~36–40px) with dense information: left type badge + primary name (bold) + secondary note (small gray text), multiple field columns in the middle, time/IP/status on the right.
- No heavy table borders — use **hairline dividers** and a light hover background.
- Top toolbar: type tabs (pill-shaped segmented control) + search box + filter dropdown + total count.
- Status shown as a colored dot + text (green for success / red for failure).
- No zebra stripes. Wrap the table in a single card container (light background + rounded corners + hairline border).
- **Pagination**: Fixed page-number pagination — never infinite scroll. Bottom-right shows "Total N + page numbers" with page jump, since admin/audit pages need to locate historical records.
- **Inline row actions**: At most 2 action buttons directly visible per row; extras collapse into a "⋯" dropdown. Dangerous actions (like delete) go inside "⋯" in red and require a second confirmation click/modal.

## 6. Card Grid Pages (Entity Objects)

For pages displaying **entity objects** such as projects, applications, or workspaces (as opposed to dense record lists in Section 5). Choose by content: fewer objects with rich info each → card grid; many records with flat fields → compact list.

- **Card structure** (top to bottom):
  1. Top row: colored dot + type tag (left, 12px secondary color) ⋯ more actions (right, prominent only on hover);
  2. Object name (bold title) + one-line gray description;
  3. Stats row: key metrics, e.g. "0 workspaces · 1 member", 12px secondary color;
  4. Auxiliary info like timestamp (monospace, 12px);
  5. Hairline divider;
  6. Bottom action row: primary action on left (accent/green text + ↗, e.g. "New Workspace"), secondary action on right (e.g. "Manage Workspaces").
- **Click behavior**: Clicking the card body enters the object (detail page / workspace); management actions stay in "⋯" or the bottom action row.
- **Responsive columns**: Use `grid-template-columns: repeat(auto-fill, minmax(320px, 1fr))` with 16px gap — ~3 columns at 1440, ~4 at 1920, auto-dropping to 2 then 1 on narrower screens without overflow.
- Card styling: white background + hairline border + 12px radius. Hover may slightly lift (`translateY(-2px)`) with a slightly deeper shadow over 150–200ms — no large movement or scale animations.

## 7. Every Dialog Uses a Right-Side Drawer

- **Every popup/dialog (detail, form, confirm, edit, create) slides in as a drawer from the right** — never a centered modal.
- Width by content: ~480–560px for detail/form, narrower for simple confirmations. Background dims under a semi-transparent overlay; clicking overlay or top-right × closes it.
- Drawer header: theme-accent small label (uppercase English) + title + close button at top-right.
- Detail drawer body: key-value description list ("label + value") with hairline dividers between rows; long values (JSON/ID) in monospace.
- Form drawer body: vertical form fields + fixed bottom action bar (primary button + cancel).
- **Nesting**: Clicking detail/edit inside a drawer pushes a **second drawer overlaying from the right** on top of the first (without route navigation). The second drawer header has a back arrow to step back level by level. Maximum two levels — deeper interactions return to the page.
- **Submit**: Submit button shows loading state (spinner + label switches to "Submitting...") and prevents duplicate clicks. On success, close the drawer and show a top-right toast.

## 8. Route Transition Animation

- Show a **thin progress bar at the top** during page navigation (theme accent color, NProgress style) that advances quickly from 0 and fades out on completion.
- Page content itself only needs a gentle fade-in / slight upward shift — no flashy animations.

## 9. Login Page: Left Brand Pitch + Right Form

- Split 50/50 (or 45% left).
- **Left dark brand area** (solid color or subtle grid texture background from the theme's dark tone): logo + product name at top; large slogan in the middle (English eyebrow label + two-line large heading + description paragraph); a 2-column × 3-row feature card grid below (translucent-bordered cards: icon + title + one-line description); small footer text like version number at bottom.
- **Right form area**: English eyebrow label (e.g. `WELCOME BACK`) + large title + subtitle; form fields (username, password with visibility toggle, remember-me checkbox, captcha + refresh link); primary button as a large rounded theme-colored button; small gray hint text below button.
- On login success → after redirect, show a **full-screen dark theme loading page**: centered logo + thin progress bar + text (e.g. "Entering workspace"), lasting ~1–1.5s before entering the home page.
- **Validation and errors**: Field validation errors appear as small red text below the field (see feedback.md). Failed login shows a toast like "Invalid username or password" (never revealing which one was wrong). After 5 consecutive failures on the same account, the login button enters a 30-second countdown cooldown.
