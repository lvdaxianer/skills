---
name: knowledge-notes
description: Use when creating, editing, organizing, or auditing a project-local Markdown or text knowledge base where notes need a coherent system, story line, meaningful links, contrast with adjacent topics, or visual and architecture explanations.
---

# Knowledge Notes

## Purpose

Maintain a project's Markdown/text notes as a navigable knowledge system: locate nodes first, then write content, build relationships, and draw contrasts, adding illustrations or editable architecture diagrams when needed.

## Scope

- Applies to new notes, rewrites, whole-repository governance, link maintenance, organizing closely related topics, and note illustrations.
- By default edit project files directly and report changes at the end — do not stop at "suggested edits".
- Not tied to Obsidian, a fixed directory layout, or frontmatter. Reuse the project's existing naming, directory, index, link, and asset conventions first.
- When the user asks only for analysis or review, do not modify files.
- Do not add links merely to increase link count; do not delete, merge, or rename notes without sufficient evidence.

## Workflow

### 1. Preflight the Project Knowledge Base

First read relevant Markdown/text files and entry pages in the project:

1. Use `rg --files` to locate `.md`, `.markdown`, `.txt`, and existing assets, excluding `.git`, dependencies, build outputs, and tool caches.
2. Find topic indexes, README, table-of-contents pages, glossaries, and adjacent content before and after target notes.
3. Identify note roles, topic hierarchy, existing relationships, broken links, orphan nodes, and peer topics.
4. Record existing asset directories, image references, and diagram formats. Establish only minimal necessary structure when no convention exists.

### 2. Choose the Working Mode

- **Write / rewrite**: Define the question the note answers, its knowledge role, prerequisites, follow-ups, adjacent concepts, and boundaries before writing the body.
- **Govern / repair**: Scan for orphan notes, broken links, stale images, duplicate content, index inconsistencies, and terminology drift; fix definite issues directly.
- **Relate / contrast**: Organize closely related topics around the same set of comparison dimensions, adding selection criteria and bidirectional navigation.
- **Visual expression**: Add visuals only when a diagram lowers comprehension cost; prefer editable Mermaid/text diagrams for architecture topics. Read [references/visualization.md](references/visualization.md) for details.

### 3. Build a Story Line

Advance around a single answerable question rather than piling up concepts. Default sequence:

`Background/Problem → Core Concepts → Mechanism → Examples or Evidence → Boundaries/Limitations → Comparison with Adjacent Topics → Application/Next Steps`

Adjust the order to the note's role: indexes emphasize navigation, decision records emphasize constraints and trade-offs, and how-to notes emphasize prerequisites, steps, and verification. Every paragraph must explain why it follows the previous one.

### 4. Build Semantic Relationships

Use the project's existing link format, or Markdown links with context, to express relationships. Prefer these relation types: parent/child, prerequisite/follow-up, similar/opposing, method/example, cause/effect, alternative/scenario. After linking to an adjacent note, add a backlink or index entry when it will not create noise. See [references/knowledge-model.md](references/knowledge-model.md) for relation selection and governance matrices.

### 5. Enforce Differentiation

For closely related topics, compare at least the dimensions relevant to the current question: problem solved, abstraction level, prerequisites, applicable scenarios, cost, limitations, and outputs. State clearly "when to choose A, when to choose B, and why" — never substitute "both are important" for a boundary. When overlap is high, evaluate merging or re-scoping; when unsure, preserve information and report it.

### 6. Maintain Visual Assets

- Generate concept, flow, or scenario diagrams only when they build intuition better than prose, and save them in the project's conventional asset directory.
- Architecture diagrams must show component responsibilities, boundaries, directions, data flow/sequence, and key constraints. Keep Mermaid/text source as authoritative; SVG/PNG are derived renderings.
- When using an image generation tool, prompts must come from note facts and visual purpose — never hand uncertain architectural facts to an image model to invent.
- Images, diagrams, and prose must be mutually traceable: relative paths resolve, alt text describes the purpose, and elements in the diagram are explained in the text.

### 7. Edit Directly and Wrap Up

Write directly to new notes, relevant indexes, adjacent notes, and confirmed asset references. Check links and asset paths afterwards, and report:

- Which files were modified, added, or deleted (delete only when explicitly requested by the user or confirmed safe).
- What systemic problem each change solves.
- Which relationships, comparisons, diagrams, or images were added.
- Which merges, deletions, renames, or factual conflicts were left untouched due to uncertainty.
