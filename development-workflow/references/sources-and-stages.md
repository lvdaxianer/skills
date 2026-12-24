# Workflow Required Sources and Stage Boundaries

> Detailed pointer skills, canonical rule sources, and stage boundary rules for development-workflow. Back to [SKILL.md](../SKILL.md).

## ## Required Sources

Load and follow these skills at their required workflow stages:

- `git-branch-worktree-convention` whenever creating or validating branch names,
  setting up worktrees, recording SOURCE_BRANCH, or enforcing original-checkout
  write protection.
- `project-hygiene` whenever a change initializes a project, adds or removes
  build manifests, introduces new tool, artifact, or binary file types, adds
  environment variable references, or touches baseline files (`.gitignore`,
  `.gitattributes`, `.editorconfig`, `.env.example`).
- `superpowers:brainstorming` for requirement discussion, alternatives, and approved design.
- The action-specific OpenSpec skill suite for durable change assets:
  - `openspec-new-change` with `openspec-continue-change`, or `openspec-ff-change`, for planning.
  - `openspec-apply-change` for implementation.
  - `openspec-verify-change` for implementation verification.
  - `openspec-sync-specs` when approved delta specs must be synchronized.
  - `openspec-archive-change` for archival.
- `superpowers:subagent-driven-development` for bounded multi-agent task execution when tasks can be safely delegated.
- `superpowers:test-driven-development` for RED/GREEN/REFACTOR discipline before production code.
- `superpowers:verification-before-completion` or the closest available Superpowers audit skill for plan-implementation consistency audit.
- `code-review-spec` from `/Users/lvdaxianer/.agents/skills/code-review-spec/SKILL.md`
  whenever a task writes, modifies, reviews, or formats source code.
- `logging-boundaries` from `/Users/lvdaxianer/.codex/skills/logging-boundaries/SKILL.md`
  whenever a task writes, modifies, reviews, tests, or advises on production logging.
- `backend-reliability-guidelines` whenever a task touches backend APIs, services,
  controllers, jobs, queues, webhooks, migrations, configuration, validation,
  authorization, idempotency, transactions, concurrency, error handling, or
  backend observability.
- `frontend-interaction-guidelines` whenever a task touches frontend pages,
  components, forms, modals, lists, dashboards, editors, workflows, buttons,
  loading, empty/error states, submit/save/delete/publish/pay/upload/batch
  actions, debounce/throttle, keyboard behavior, motion, responsive
  interaction, accessibility interaction quality, operation reliability, or
  cross-page state consistency.
- `rest-api-documentation` whenever a task creates or modifies an externally
  exposed Controller or API route. Apply its module-document rules and complete
  the REST API documentation gate before broader verification.
- `commit` from `/Users/lvdaxianer/.codex/skills/commit/SKILL.md`.

The project `openspec/` directory stores change and specification assets; it is
not a skill package. Do not search for or require `openspec/SKILL.md`.

Canonical rule sources used through those pointer skills:

- `/Users/lvdaxianer/.claude/skills/code-review-spec/SKILL.md`
- `/Users/lvdaxianer/.claude/skills/code-review-spec/spec.md`
- `/Users/lvdaxianer/.claude/skills/code-review-spec/references/*`
- `/Users/lvdaxianer/.codex/skills/logging-boundaries/SKILL.md`
- `/Users/lvdaxianer/.claude/skills/logging-boundaries/SKILL.md`
- `rest-api-documentation/SKILL.md`
- `rest-api-documentation/references/api-document-template.md`
- `/Users/lvdaxianer/.claude/commands/commit.md`

If any required source cannot be read, stop and report the missing source.

## ## Stage Boundaries

- Requirement discussion uses `superpowers:brainstorming`. While the user is still
  clarifying requirements, alternatives, trade-offs, or acceptance criteria, do not
  require OpenSpec files.
- Plan approval is a mandatory user-controlled gate after brainstorming and before
  worktree setup or any task-owned file write. Present the implementation scope,
  task breakdown, acceptance criteria, verification approach, risks, and assumptions,
  then wait for the user to explicitly approve that plan.
- Discussion, silence, acknowledgement, or a request for changes is not approval.
  If the user requests changes, revise the plan and return to the plan-approval
  gate. Do not create a branch, worktree, OpenSpec asset, test, or implementation
  file before explicit approval.
- If the OpenSpec plan or task breakdown materially diverges from the approved plan,
  stop and return to plan approval before continuing.
- Requirement persistence uses OpenSpec. Once the user chooses to write the
  requirement into files, create or update exactly one OpenSpec change for the
  independent change.
- Implementation first defines a task boundary and agent dispatch plan after the
  OpenSpec planning asset has been created and validated, then uses
  `superpowers:test-driven-development`.
- After all planned tasks finish, emit a final audit report that lists completed
  tasks, lists unfinished tasks, and includes a final review summary before the
  workflow is considered fully closed.
- Every task must pass a separate per-task audit after implementation review and
  re-verification and before its checklist item can be marked complete. This is
  a hard gate: the next task, task completion marker, commit, and integration are
  forbidden until the audit passes, unless the user explicitly opts out with one
  of the audit opt-out phrases above.
