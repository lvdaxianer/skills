# Knowledge Model and Governance Matrix

Read this file only when deciding note roles, relationships, contrasts, or whole-repository governance. It is a decision reference, not a demand to migrate a project to a fixed directory layout or fixed frontmatter.

## Note Roles

| Role | Primary Question Answered | Common Connections |
| --- | --- | --- |
| Index / Map | What nodes exist in this topic and how to read on | Parent topic, subtopics, entry points |
| Concept | What it is and what cognitive problem it solves | Parent concept, similar concepts, examples |
| Method / Strategy | How to do it and when to use it | Prerequisites, approaches, verification |
| Architecture / Solution | How components collaborate and why designed this way | Constraints, data flows, decisions, deployment |
| Example / Case | How a concept lands in practice | Source concept, method, outcome |
| Decision Record | What was chosen and what was given up | Background, alternatives, downstream impact |
| Fact / Reference | What information can be cited directly | Source, conclusion, scope of applicability |

When a note serves multiple roles, keep one primary role and connect the other roles via links; do not split out hollow files just for categorization.

## Relationship Selection Matrix

| Relationship | When to Create | What the Link Context Should Explain | Usually Add a Backlink? |
| --- | --- | --- | --- |
| Parent / child | One topic contains the scope of another | "belongs to / expands / composed of" | Yes, at least in the index or map |
| Prerequisite / follow-up | Reading or implementation has cognitive/process dependencies | "read first / next" | Yes, to avoid one-way learning paths |
| Similar / contrast | Easily confused or solving adjacent problems | "similarities / key differences" | Yes, both sides should find the comparison |
| Opposing / trade-off | Goals or constraints pull in different directions | "trade-off / conflict / alternative" | Yes, in decision or comparison sections |
| Method / example | Example concretely demonstrates a method or concept | "example / implementation / case" | Depends on project navigation habits |
| Cause / effect | One note explains causal impact on another | "leads to / mitigates / affects" | Depends on reading paths |
| Alternative / scenario | Two options are interchangeable under different conditions | "when to choose" | Yes, especially for option notes |

Create a link only when the link text or its surrounding sentence can explain the relationship. Do not link notes that merely share a keyword without explainable reading value.

## Story Line Check

First write one sentence answering "what should the reader understand or decide from this note", then pick a structure:

- Concept: Problem/background → Definition → Mechanism → Example → Boundary → Related concepts.
- Method: Goal → Prerequisites → Steps → Verification → Failure handling → Applicability boundary.
- Architecture: Background constraints → Component responsibilities → Interactions/data flow → Key decisions → Failures and scaling.
- Decision: Status quo → Options → Evaluation criteria → Decision → Costs → Downstream impact.
- Index: Topic scope → Entry points → Subtopics → Recommended paths → Related topics.

After writing, check: does each paragraph answer a question raised by the previous one? Do examples prove the mechanism rather than decorate? Do limitations change the choice? Does the ending tell the reader what to do next?

## Comparison Matrix for Closely Related Topics

When comparing two topics, keep only dimensions that genuinely affect selection:

| Dimension | Question That Must Be Answered |
| --- | --- |
| Target problem | What problem does each solve — are they just synonymous rewordings? |
| Abstraction level | Principle, mechanism, tool, implementation, or case study? |
| Prerequisites | What data, environment, permissions, timing, or team skills are required? |
| Applicable scenario | When is one preferred over the other? |
| Cost | Performance, complexity, maintenance, migration, or cognitive cost? |
| Limitations | Under what conditions does each fail or cause side effects? |
| Composition | Can they be used together, or do they replace each other? |

Form at least one selection sentence: `If the goal is A and the prerequisite is B, choose C; if the constraint becomes D, choose E because F.`

## Governance Checklist

Handle in order of risk from lowest to highest:

1. Fix inferable relative paths, heading anchors, and index entry points.
2. Find an existing entry point or minimal navigation for orphan notes; report only when placement cannot be inferred.
3. Unify obvious terms and aliases while keeping a note of the old name for searchability.
4. When overlap is found, write the boundaries clearly first; consider merging only when both core content and purpose are identical.
5. Before merging or splitting, preserve valid facts, citations, and sources; never delete when unsure.
6. Check that new notes, indexes, adjacent notes, and diagrams form a traceable path.

## Minimal Change Report Format

```text
Modified files: ...
System position: ...
New relationships: ...
Contrast decisions: ...
Visual assets: ...
Open questions: ...
```
