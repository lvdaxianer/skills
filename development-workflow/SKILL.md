---
name: development-workflow
description: "Use when starting or executing development tasks that must follow a mandatory brainstorming-first, user-plan-approved, OpenSpec-plan-first, TDD-first, implementation-audited, code-review-gated, commit-per-task workflow before moving to the next task. Honors explicit user opt-outs: '不要 OpenSpec' skips OpenSpec stages, '不要分支' works directly on the current branch, '不要 workflow' disables this skill entirely."
---

# Development Workflow

The workflow is mandatory by default. Do not treat it as optional guidance. Any
deviation from the workflow is noncompliant **unless the user explicitly opts out**
using one of the phrases in "Explicit User Opt-Outs" below.

Use this skill to enforce a strict development loop. It applies to every code, test,
documentation, configuration, and refactoring task unless the user explicitly provides a
stricter workflow or an explicit opt-out.

## Explicit User Opt-Outs

The user can disable parts of this workflow, or the whole workflow, by stating one of
the following phrases (or a clear equivalent) in the current conversation. Opt-outs
apply only when the user states them explicitly — never assume an opt-out from silence,
task size, or your own judgment.

| User says | Effect |
|---|---|
| "不要 workflow" / "不用 workflow" / "no workflow" | Do not activate this skill at all. Exit immediately and handle the request as an ordinary task. None of the stages, gates, or status formats below apply. |
| "不要 OpenSpec" / "不用 OpenSpec" / "skip OpenSpec" | Skip every OpenSpec stage: no `openspec/changes/` asset, no `openspec validate`, no OpenSpec archive, no `Refs: OpenSpec …` footer. Keep a durable task checklist outside OpenSpec (e.g., the task tracking tool) so progress still survives session breaks. All other stages and gates — branch/worktree setup, TDD, verification, review, per-task commit, final audit — still apply. |
| "不要分支" / "不要 worktree" / "no branch" | Skip task branch and worktree creation. Edit, test, and commit directly on the current branch in the current checkout. Record the current branch name once, and skip merge-back, worktree cleanup, and source-branch integration steps. All other stages still apply. |
| "不用检查" / "不用审计" / "跳过审计" / "no audit" | Skip only the per-task audit gate when the user explicitly says so. All other task gates, including plan-implementation consistency audit, domain review, verification, task marking, commit, and final audit, still apply. |

Rules:

- "不要 workflow" overrides everything, including any other opt-out.
- "不要 OpenSpec" and "不要分支" compose: the user may state both at once.
- An opt-out never relaxes the domain skills (`code-review-spec`,
  `logging-boundaries`, `backend-reliability-guidelines`,
  `frontend-interaction-guidelines`, `project-hygiene`). Opting out of those
  requires the user to name them explicitly.
- Echo every active opt-out in status reports via the `Opt-outs` line.

## Workflow Flowchart

```mermaid
flowchart TD
    A[Brainstorming: clarify requirements and design] --> B[Present implementation plan]
    B --> C{User explicitly approves plan?}
    C -- "No / changes requested" --> B
    C -- "Yes" --> D[Confirm integration branch]
    D --> E[Create task branch and dedicated worktree]
    E --> F[Create or update OpenSpec plan]
    F --> G{Plan still matches approval?}
    G -- "No: material drift" --> B
    G -- "Yes" --> H[Validate OpenSpec]
    H --> I[Select next unchecked task]
    I --> J[Define task boundary and dispatch plan]
    J --> K[Dispatch bounded agent or record direct fallback]
    K --> L[RED: write and run focused check]
    L --> M[GREEN: implement minimal change]
    M --> N[Broader verification]
    N --> O[Plan audit and code review]
    O --> P[Fix findings and re-verify]
    P --> Q{Per-task audit passes?}
    Q -- "No" --> O
    Q -- "Yes" --> R[Mark task complete and commit]
    R --> S[Merge into SOURCE_BRANCH and verify ancestry]
    S --> C[Worktree closure gate]
    C --> T{Tasks remaining?}
    T -- "Yes" --> I
    T -- "No" --> U[Final audit and OpenSpec archive]
    U --> V[Verify integration branch contains the change]
```

## Domain Authority Delegation

This workflow controls process only. It does not encode standards. Whenever a
task touches a domain listed below, the corresponding skill is authoritative
and must be executed strictly and item-by-item against its canonical sources
(SKILL.md, spec.md, and every applicable `references/*` file). Summaries,
impressions, "close enough", or selective coverage do not satisfy a domain
skill.

| Domain trigger | Authoritative skill |
|---|---|
| Any source code writing, modification, review, or formatting | `code-review-spec` |
| Production logging: log statements, levels, fields, redaction, trace/MDC, DEBUG controls, log-volume behavior | `logging-boundaries` |
| Backend implementation and backend review: APIs, services, jobs, queues, webhooks, migrations, configuration, validation, authorization, idempotency, transactions, concurrency, error handling, observability | `backend-reliability-guidelines` |
| Frontend interaction implementation and review: pages, components, forms, modals, editors, workflows, buttons, loading/empty/error/disabled states, submit/save/delete/publish/pay/upload/batch actions, debounce/throttle, keyboard, motion, responsive interaction, accessibility interaction quality, operation reliability, cross-page state consistency | `frontend-interaction-guidelines` |
| External Controller or API route documentation: public route contract, module grouping, `apis/<module>.md` placement, Controller-to-module coverage | `rest-api-documentation` |
| Project baseline files: `.gitignore`/`.gitattributes`/`.editorconfig`/`.env.example` synchronization, secret-leak prevention, editor and AI tool directory policy | `project-hygiene` |

Delegation rules:

- Read the pointer skill and every canonical source file it requires before
  making decisions in that domain. Do not approximate a rule from this workflow,
  from another skill, or from general knowledge.
- When two domain skills overlap on the same concern, the more specific domain
  wins on that concern (logging concern → `logging-boundaries`;
  frontend-interaction concern → `frontend-interaction-guidelines`;
  backend-reliability concern → `backend-reliability-guidelines`;
  external API documentation concern → `rest-api-documentation`).
  `code-review-spec` continues to govern all non-domain code quality concerns.
- Include the applied domain rules and reference files as evidence in the
  focused test, plan-implementation consistency audit, and `code-review-spec`
  gates for the task.
- If any pointer, canonical skill, or required reference file cannot be read,
  stop the affected task or gate and report the unavailable source. Never
  invent, summarize, or approximate a missing rule.

## Reference Loading (Progressive Disclosure)

This SKILL.md holds only workflow entry rules. Read the matching reference file **before** entering that stage — never act from this summary alone:

| Stage / Need | Reference File |
| --- | --- |
| Pointer skills, canonical rule paths, and stage boundaries | `references/sources-and-stages.md` (read before planning and domain work) |
| OpenSpec layout, validation, plan drift, merge and archive rules | `references/openspec-planning.md` (read at OpenSpec planning and archive stages) |
| Worktree cleanup allowlist, closure script, and S/M/L risk tiers | `references/worktree-closure-and-tiers.md` (read before setup and before any worktree/branch cleanup) |
| Task boundary fields, agent concurrency caps, merge-review loop, 29-step task sequence | `references/dispatch-and-task-loop.md` (read before RED and per-task execution) |
| Complete do/do-not gate checklist | `references/gate-rules.md` (read at every gate check and final audit) |

Non-negotiable process invariants kept inline:
- Load and verify every required skill source for the current stage before deciding in that domain (see `references/sources-and-stages.md` for full source list). If any required source is unreadable, stop and report — never approximate rules.
- Explicit user plan approval is required before creating branches, worktrees, OpenSpec assets, tests, or implementation files. Discussion or silence is not approval.
- OpenSpec layout must be `openspec/changes/<change-name>/` with proposal, design, tasks, and `specs/<capability>/spec.md`, validated via `openspec validate <change-name> --strict` before production code. `openspec/` is a project asset directory — never look for `openspec/SKILL.md`.
- Each task follows RED → GREEN → broader verification → REST API doc gate (if public routes affected) → plan audit + `code-review-spec` → fixes & re-verify → per-task audit → mark exactly one task complete → `commit` gate → merge into `SOURCE_BRANCH` → worktree closure. Do not start later tasks early.
- Default agent concurrency ceiling: ≤ 3 implementers and ≤ 5 total parallel agents; disjoint write scopes only; reuse the same subagent for repair loops.

## Commit Message Requirements

Commit message format is delegated to the `commit` skill; this workflow does
not restate that standard.

- Every workflow-created commit — task implementations, OpenSpec archives,
  and workflow-driven documentation — MUST invoke `commit --style=full`
  unless the user explicitly requests `--style=simple`. Follow the canonical
  `commit` skill item-by-item; do not accept summaries or "close enough"
  substitutes.
- For OpenSpec-driven task commits, the footer SHOULD carry
  `Refs: OpenSpec <change-name> task <task-id>` so traceability lands on the
  OpenSpec change. All other formatting rules (subject emoji, non-empty
  body/footer, English Conventional Commit style, etc.) are owned by the
  `commit` skill.

## Required Status Format

When reporting progress, include the current task and gate:

```markdown
Current task: <task name>
Gate: <brainstorming | plan approval | worktree setup | project-hygiene sync | OpenSpec plan | OpenSpec validation | task boundary and agent dispatch | RED | GREEN | REST API documentation | broader verification | plan-implementation consistency audit | code-review-spec | per-task audit | task mark-complete | commit | source-branch integration | worktree closure | final audit | OpenSpec archive | next task>
Opt-outs: <none | no OpenSpec | no branch | ...>
Evidence: <command or file checked>
```

Keep reports concise. Problems or risks come before summaries.
