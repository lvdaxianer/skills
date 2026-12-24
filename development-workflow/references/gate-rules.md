# Workflow Gate Rules

> Complete do/do-not gate checklist for development-workflow. Back to [SKILL.md](../SKILL.md).

## ## Gate Rules

- Do not ask for confirmation when the next action is mandated by this workflow.
- The plan-approval gate is intentionally user-controlled: present the plan and
  wait for explicit approval before taking any implementation-start action.
- Do not treat discussion, silence, acknowledgement, or an unqualified response
  as plan approval. Requested changes return the workflow to the approval gate.
- Do not skip validation, even for small or documentation-only changes.
- Do not create a branch, worktree, OpenSpec asset, test, or implementation file
  before the user has explicitly approved the implementation plan.
- Do not implement production code before the OpenSpec plan has been written and validated.
- Do not write task-owned files or create task commits from the original/current
  checkout. Use a dedicated project worktree paired with the correctly named
  branch, and verify it with `git worktree list --porcelain`,
  `git branch --show-current`, and `pwd` before continuing.
- Do not lose the integration branch identity: ask the user to confirm the
  current branch before the first task, record it as `SOURCE_BRANCH` in every
  task worktree, and use it as the only merge target for that change.
- Do not begin new feature or bug-fix work until the correctly named dedicated
  branch and its project worktree have been created or selected.
- Do not decide, implement, review, test, or approve any domain-triggered work
  until the authoritative domain skill listed in Domain Authority Delegation
  has been read from its canonical sources and its applicable requirements
  have been recorded as evidence. This applies to `code-review-spec`,
  `logging-boundaries`, `backend-reliability-guidelines`,
  `frontend-interaction-guidelines`, `rest-api-documentation`, and
  `project-hygiene`.
- Do not replace a domain skill with a summary, impression, "close enough"
  judgment, or partial rule coverage. Every applicable rule from the
  authoritative domain skill must be checked; any uncovered rule must be
  explicitly accounted for.
- Do not write the RED test before the task boundary and agent dispatch plan has
  been defined.
- Do not continue after material plan drift; return to plan approval and obtain
  explicit approval for the revised scope, tasks, acceptance criteria, or checks.
- Do not use direct main-agent execution without recording why delegation is
  unavailable, unsafe, or not useful.
- Do not run overlapping implementation agents in the same working tree.
- Do not exceed 3 parallel implementer subagents or 5 total parallel agents by
  default; queue extra work instead.
- Do not treat the concurrency limit as a target.
- Do not start a new subagent for a repair loop when the original subagent can
  receive the findings and continue.
- Do not advance delegated work from subagent report alone; first merge or apply
  the subagent result into the task worktree, run main agent review, and send
  findings back to the same subagent until the review passes.
- Do not claim completion until every verified task branch has been merged into
  the confirmed integration branch. A dirty source worktree, missing source
  worktree, or merge conflicts must stop the integration gate and preserve
  unrelated work.
- Do not create a workflow commit from a `features/*` or `fixes/*` task branch
  before the commit gate passes.
- Do not remove a task worktree or branch before the separate closure gate passes:
  the branch must match the cleanup allowlist, both worktrees must be clean,
  `.source_branch` must resolve the merge target, and ancestry must be verified.
- Do not use `git worktree remove --force`, `git branch -D`, or any equivalent
  destructive operation to bypass a failed closure gate.
- Do not delete local branches outside `features/*` or `fixes/*`, and do not
  delete remote branches as part of task closeout.
- Do not create standalone planning commits by default; carry OpenSpec planning
  files with the first atomic task commit for a complete business module.
- Do not create a standalone OpenSpec or documentation commit unless the change
  is documentation-only or no business implementation remains to carry it.
- Do not keep implementation code that was written before a failing test unless the user
  explicitly exempted the task from TDD.
- Do not pass the REST API documentation gate for a task with an affected public
  Controller/API route until every affected route is mapped to a business module,
  each module has exactly one `apis/<module>.md`, and the module document covers
  the required REST API contract for every affected route. Do not create
  endpoint-per-file documentation.
- Do not mark a task complete before RED, GREEN, the applicable REST API
  documentation gate, broader verification, plan-implementation consistency
  audit, `code-review-spec`, fixes, re-verification, and commit gates all pass.
- Do not mark a task complete, commit it, integrate it, or start the next task
  before the mandatory per-task audit passes. The audit must explicitly verify
  the task boundary, acceptance criteria, diff scope, test and broader
  verification evidence, applicable domain rules, REST API documentation where
  applicable, review evidence, and absence of implementation drift. A user must
  explicitly say "不用检查" (or a listed equivalent) to waive only this gate.
- Do not batch-complete tasks at the end. Progress must be durable after every finished task.
- Do not combine unrelated plan tasks into one commit.
- Do not commit unrelated user changes. Preserve existing dirty work that is outside the task.
- Do not commit build artifacts, tool-local files, or secrets; run the
  `project-hygiene` leak check at the commit gate.
- Do not hand-edit the managed blocks of baseline files; when build manifests,
  tool directories, binary file types, or environment variable references
  change, delegate the baseline sync to `project-hygiene`.
- If a gate fails, fix the failure and re-run the same gate before continuing.
- If a clear fix is available during review, make it immediately and verify again.
- If the same blocker prevents progress after repeated attempts, report the blocker with
  exact command output and the affected file path.
- For `code-review-spec`, a gate only passes after every applicable rule has been checked and any uncovered rule has been explicitly accounted for.
- The final audit gate only passes when the OpenSpec checklist, implementation diff, tests, REST API documentation coverage where applicable, and review evidence agree that the planned change is complete.
