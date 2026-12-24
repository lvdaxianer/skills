# Chart Guidelines

Lightweight rules for charts on dashboards and analytics pages: do not chase complex visualization — keep it sufficient, restrained, and free of generic AI styling.

## Colors

- Derive chart series colors from the current theme palette in a fixed order: accent → success green → warning orange → standard blue → grayscale. Never use a component library's default rainbow palette.
- For a single series, use the accent color directly; for two-series "good/bad" comparisons, use success green / failure red.
- Grid lines use thin `--border` lines; axis labels use 12px secondary text color.

## Form

- Use 2D charts only: line, bar, donut, area — never 3D charts or shadowed pseudo-3D effects.
- Donut charts have at most 5 slices; merge anything beyond that into "Other".
- Large metric cards: value in 28px bold + tabular numbers, label in 12px secondary color, trend shown as a small arrow + percentage (green up / red down, or by semantics).

## Data Labels

- Numbers on charts use 12px tabular/monospace figures to avoid line-wrap misalignment of long numbers.
- When real data is unavailable, fill charts with clearly labeled demo data — never deliver empty charts or a screen full of dashes.
- Tooltips follow the theme card style (`--card-bg` + hairline border + border-radius), never browser-default styling.
