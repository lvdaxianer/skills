# knowledge-notes

[English](./README.md) | [简体中文](./README.zh-CN.md)

Maintains a project's Markdown/text notes as a **navigable knowledge system** rather than isolated documents — organizing note roles, story lines, semantic links, topic differentiation, and architecture diagrams.

## What It Does

- **Preflight first**: Discovers `.md`/`.markdown`/`.txt` files, indexes, READMEs, glossaries, existing assets, broken links, and orphan nodes using `rg --files`.
- **Four working modes**: Write/rewrite, govern/repair, relate/contrast, and visual expression. Edits files directly (unless the user asked only for analysis or review).
- **Story-line structure**: Background/problem → Core concepts → Mechanism → Examples/evidence → Boundaries → Comparison with adjacent topics → Next steps, adapted to each note's role.
- **Semantic linking & differentiation**: Builds meaningful parent/child, prerequisite/follow-up, similar/opposing, method/example, and cause/effect links with backlinks where useful. Compares adjacent topics on concrete dimensions ("when to choose A vs B") instead of vague overlap.
- **Visuals with editable sources**: Uses tables/prose when sufficient, prefers editable Mermaid source over plain PNGs for architecture, and traces every image back to the prose.

## Files

- [`SKILL.md`](./SKILL.md) — scope, workflow, and rules.
- [`references/knowledge-model.md`](./references/knowledge-model.md) — note roles, relationship matrix, story-line templates, and governance checklist.
- [`references/visualization.md`](./references/visualization.md) — visual selection matrix, Mermaid conventions, and image generation rules.
- [`agents/openai.yaml`](./agents/openai.yaml) — OpenAI-compatible agent interface metadata.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/knowledge-notes`), then ask the Agent to write, organize, or audit project notes.

## Related Skills

- [`project-context-sync`](../project-context-sync/README.md) — structured project facts synced into Agent startup files.
- [`rest-api-documentation`](../rest-api-documentation/README.md) — structured REST API module documentation.
