# Visual Expression and Architecture Diagram Guidelines

Read this file only when a note needs illustrations, flowcharts, architecture diagrams, data flows, sequence views, or deployment views. Visual content must improve understanding and verification, never decoration.

## Visual Selection Matrix

| Information Type | Preferred Form | When It Applies | What to Avoid |
| --- | --- | --- | --- |
| Concept definitions and boundaries | Prose, tables | Few relationships, linearly readable | Replacing definitions with abstract images |
| Hierarchy and entry points | Index, tree list | Navigating multiple topics | Generating posters with no links |
| Flows and states | Mermaid flowchart/state or step table | Order, branching, and state changes matter | Omitting failure paths |
| Components and data flows | Mermaid graph/flowchart | Architecture relationships need review and updates | Delivering only a non-editable PNG |
| Call sequences | Mermaid sequenceDiagram | Time ordering and responsibility boundaries matter | Mixing synchronous and asynchronous calls |
| Deployment topology | Mermaid graph or text diagram | Environments, boundaries, and connections must be verified | Treating guessed infrastructure as fact |
| Scenario intuition | Generated concept illustration | Visuals clarify abstract relationships or usage context | Generating decorative images unrelated to the text |

If a table or prose already expresses the information completely, do not generate an image. For complex architectures, keep the prose, the Mermaid source, and derived SVG/PNG together.

## Architecture Diagram Workflow

1. Extract components, responsibilities, boundaries, directions, protocols/data, timing, and key constraints from requirements and existing notes.
2. Write a component list and a relationship list first, marking facts, assumptions, and items to confirm.
3. Pick the minimal diagram type: graph for boundaries/dependencies, flowchart for paths, sequence diagram for call order, deployment diagram for environment topology.
4. Produce the Mermaid/text source first, then add prose explaining why each component exists, what connections carry, and how failures are handled.
5. Generate SVG/PNG from the source only when the user explicitly needs image output or Markdown rendering requires it; always keep the source.
6. Cross-check at the end: components, connections, directions, constraints in the diagram must match the text. Label uncertain items "to confirm" instead of filling them in out of thin air.

A minimal architecture diagram must answer: who is responsible for what, who calls whom, where data flows, where boundaries lie, and what key constraints apply. A diagram of boxes and arrows with no responsibilities or direction is not done.

## Mermaid Conventions

```mermaid
flowchart LR
    Client[Caller] --> Gateway[Entry Boundary]
    Gateway --> Service[Business Service]
    Service --> Store[(Fact Store)]
    Service --> Event[Event / Async Channel]
    Event --> Worker[Background Worker]
```

- Use real project terminology for node names; never invent specific product names for unknown components.
- Use subgraphs or boundary nodes to represent systems, trust domains, projects, and public knowledge scopes.
- Edge direction must reflect actual flow; label whether an edge carries a request, event, data, or control relationship.
- Do not mix "possible", "planned", and "implemented" on the same layer without distinction; use a legend when needed.
- Below the diagram, state the source's purpose, key assumptions, and the relationships readers should focus on.

## Concept Illustrations and Image Generation

An image generation prompt has four parts: subject facts, visual purpose, composition/style, and exclusions. Prefer images that explain mechanisms, hierarchies, scenarios, or comparisons; do not ask the model to invent architectural facts, interface names, exact numbers, or unverifiable text.

When image generation is available:

- Decide on the single question the image answers; do not cram unrelated concepts into one image.
- Use the project's existing asset directory and naming rules; without rules, use a minimal asset directory next to the note.
- In Markdown, use a valid relative path, descriptive alt text, and a one-sentence caption of purpose.
- If an image contains uncertain or metaphorical content, mark the caption as "conceptual illustration" — never treat it as system fact.

When image generation is unavailable:

- Never claim an image was generated, and never create fake binary files or links.
- Keep the executable prompt and provide a readable alternative using Mermaid, tables, or text structure.
- In the change report, state which tool is missing and where to generate the asset later.

## Asset and Consistency Check

- Image and diagram references use relative paths that resolve inside the project.
- Every referenced asset exists; any new asset not referenced by any note must either be wired into an index or reported for cleanup.
- Diagram source, derived images, and component/relationship names in prose stay consistent.
- When changing components, boundaries, or data flows, update the diagram source, caption, prose, and related indexes together.
- Check that alt text explains what the image conveys, rather than just saying "architecture diagram" or "illustration".
