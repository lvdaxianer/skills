# OpenSpec Planning Requirements

> Full OpenSpec asset layout, approval-before-write rules, validation, and integration rules. Back to [SKILL.md](../SKILL.md).

## ## OpenSpec Planning Requirements

- Use `superpowers:brainstorming` before writing the plan so the plan captures the intended behavior, constraints, trade-offs, and acceptance criteria.
- Do not create or update OpenSpec assets until the user has explicitly approved
  the implementation plan. The approval brief must cover scope, task breakdown,
  acceptance criteria, verification, risks, and assumptions.
- Treat the approved plan as a contract. If OpenSpec introduces material scope,
  task, acceptance, or verification changes, stop and return to the user plan
  approval gate before continuing.
- Use `openspec-new-change` with `openspec-continue-change`, or use
  `openspec-ff-change`, to create or update the written change asset under
  `openspec/changes/<change-name>/`.
- Before creating or updating the written change asset, verify that the project
  root contains a non-hidden `openspec/` directory. If it is missing,
  initialize the OpenSpec scaffold first and select Codex and Claude instruction targets.
  Hidden `.openspec` paths do not satisfy the project OpenSpec root requirement.
- Future persisted changes and approved specs must be based on the project OpenSpec workflow.
  Keep changes under `openspec/changes/` and approved specs under `openspec/specs/`.
  Non-OpenSpec documents do not replace OpenSpec change/spec assets as the
  authoritative source.
- Use the local OpenSpec `spec-driven` layout:
  - `openspec/changes/<change-name>/.openspec.yaml`
  - `openspec/changes/<change-name>/proposal.md`
  - `openspec/changes/<change-name>/design.md`
  - `openspec/changes/<change-name>/tasks.md`
  - `openspec/changes/<change-name>/specs/<capability>/spec.md`
- Validate the OpenSpec change with `openspec validate <change-name> --strict`.
- The OpenSpec plan is a required project asset. Validate it before implementing
  production code. The workflow does not require a standalone planning commit by
  default.
  OpenSpec planning files are committed with the first atomic task commit that
  carries a complete business module.
- For every new feature or bug fix, create or select a dedicated branch and a
  dedicated project Git worktree as one mandatory setup step before any
  task-owned file is written. Branch naming, worktree paths, SOURCE_BRANCH
  recording, and original-checkout write protection are delegated to
  `git-branch-worktree-convention`. This workflow does not restate those rules.
- The dedicated worktree must be created using the task-branch naming and path
  conventions specified in `git-branch-worktree-convention` (emoji-prefixed
  task branches, `.claude/worktrees/` root). The user confirms the integration
  branch once at the first task; each task starts from and merges back into it.
- The agent must not begin task work until both the required branch and its
  dedicated worktree have been created or selected and the worktree preflight
  checks pass. If the branch is checked out elsewhere, the path is occupied, or
  the current directory is not the selected worktree, stop and repair setup
  before continuing.
- A standalone OpenSpec or documentation commit is allowed only when the change
  is documentation-only or when no business implementation remains to carry the
  document update.
- Every planned task must have one durable checkbox or equivalent status marker. Mark exactly one completed task immediately after its gate passes. Do not batch-complete tasks at the end.
- If a session resumes mid-change, read the OpenSpec task list first, continue from the first unchecked task, and preserve already completed task markers.
- After every OpenSpec change is fully executed and verified, archive the completed OpenSpec change according to the repository's OpenSpec archive process.
- After the final audit and archive flow completes, produce a final audit report
  that lists completed tasks and lists unfinished tasks for the completed change.
  The report format and required topics are delegated to `openspec-archive-change`.
  This workflow does not restate report structure rules.
- After the final audit and OpenSpec archive work pass, return to the clean
  checkout/worktree of the confirmed integration branch. Verify that every
  completed task branch was merged into it and that it contains the change.
  There is no extra parent/feature branch to merge at the end. Merge conflicts,
  a missing source worktree, or unrelated uncommitted source changes are
  blocking conditions; preserve existing work and do not claim completion
  until integration succeeds.
