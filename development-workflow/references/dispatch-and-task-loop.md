# Task Boundaries, Agent Dispatch, and Mandatory Task Loop

> Agent boundary fields, concurrency caps, merge-review loop, and the 29-step per-task execution sequence. Back to [SKILL.md](../SKILL.md).

## ## Task Boundary And Agent Dispatch Requirements

Subagent orchestration principles are delegated to
`superpowers:subagent-driven-development` and `dispatching-parallel-agents`;
this workflow does not restate them. The rules below are workflow-local
policy that layers on top of those authoritative skills — task boundary
contents required by this workflow, the merge-review loop this workflow
enforces, and concurrency numbers this workflow caps for safety.

- Before RED, the selected OpenSpec task must define a task boundary and agent
  dispatch plan.
- The task boundary and agent dispatch plan must include:
  - module-oriented agent name
  - owned responsibility
  - allowed files or modules
  - out-of-scope work
  - dependencies
  - focused and broader verification commands
  - handoff evidence
- For a task that creates or modifies an externally exposed Controller/API route,
  the boundary must additionally include the affected public Controllers/routes,
  their business-module mapping, target `apis/<module>.md` files, and the REST
  API documentation coverage check.
- Use `superpowers:subagent-driven-development` as the default multi-agent
  orchestration principle for safely delegable tasks.
- multi-agent orchestration is the default execution principle when task
  boundaries are clear and delegation is safe.
- The main agent remains responsible for planning, context curation, dispatch,
  verification evidence, plan-implementation consistency audit,
  `code-review-spec`, task mark-complete, commits, final audit, OpenSpec
  archive, and final reporting.
- The main agent verifies the returned evidence before advancing gates.
- Direct main-agent execution is allowed only when delegation is unavailable, unsafe, or not useful. The workflow must record the fallback reason before RED.
- Parallel implementation is allowed only with disjoint write scopes or isolated worktrees.
- The workflow does not dispatch multiple implementation agents to edit overlapping files or modules in the same working tree.
- Analysis, review, and verification agents may run in parallel when they do not
  mutate overlapping files.
- The default maximum parallel implementer subagents is 3.
- The default maximum total parallel agents is 5 across implementer, analysis,
  review, and verification agents.
- The concurrency limit is a safety ceiling, not a target. Do not start agents
  only to fill capacity.
- When the limit is reached, queue additional agent work until a running agent
  completes or is closed.
- If a delegated task enters a repair loop, reuse the same subagent for that repair loop instead of starting a new implementer agent.
- For shared files, shared modules, or high-risk changes, reduce implementation concurrency to 1 even when the default limit would allow more agents.
- The subagent merge-review loop is mandatory for delegated implementation:
  merge or apply the subagent result into the task worktree, run main agent
  review, send the findings back to the same subagent when issues exist, and
  repeat merge, review, and fix until the main agent review passes.
- Do not mark delegated work complete from a subagent report alone. The main
  task worktree must contain the merged or applied result before review gates can pass.

## ## Mandatory Task Loop

For each development task, execute this exact order:

1. Use `superpowers:brainstorming` to clarify the requirement and approve the design.
2. Present the implementation plan to the user, including scope, task
   breakdown, acceptance criteria, verification approach, risks, and assumptions.
   Wait for explicit user approval. If the user requests changes, revise the plan
   and return to this step; do not begin worktree setup, OpenSpec persistence, test
   writing, or implementation before approval.
3. Classify the change as a new feature or bug fix. At the first task, ask the
   user whether the current branch is the change's integration branch. Create
   the correctly named task branch and its dedicated project worktree from that
   confirmed branch, record it as `SOURCE_BRANCH`, then verify the branch,
   worktree path, and current directory. Do not write task files from the
   original checkout. If the change initializes the project or adds/removes
   build manifests, tool or artifact directories, binary file types, or
   environment variable references, run the `project-hygiene` baseline sync
   inside the task worktree before task-owned edits.
4. Use `OpenSpec` from the dedicated worktree to create or update the written
   change, including the OpenSpec plan and task checklist.
5. Validate the OpenSpec change and keep those planning files available for the first related task commit. If the validated plan materially diverges from the approved plan, return to step 2.
6. Select the next unchecked task from the OpenSpec plan. Do not start later tasks early.
7. Define the task boundary and agent dispatch plan for the selected task before writing the failing test.
8. Dispatch a bounded module-oriented implementer agent when delegation is safe; otherwise record the direct-execution fallback reason before writing the failing test.
9. For delegated implementation, merge or apply the subagent result into the task worktree before accepting the task result.
10. Run main agent review on the merged or applied result.
11. If main agent review finds issues, send the findings back to the same subagent and repeat merge, review, and fix until the main agent review passes.
12. Use `superpowers:test-driven-development` and write the smallest useful TDD test for the selected task.
13. Run the focused test and confirm the RED failure is caused by missing behavior.
14. Implement the minimal GREEN change required by the failing test.
15. Run the focused test again and confirm it passes.
16. When the task creates or modifies an externally exposed Controller/API route,
    load `rest-api-documentation`, identify every affected public
    Controller/route and its business module, then create or update exactly one
    target-project module document at `apis/<module>.md` for each affected
    module. Each module document must contain complete endpoint sections for its
    affected public routes; do not create one document per endpoint or
    Controller. If no external Controller/API route is affected, record this
    gate as not applicable.
17. Run the relevant broader test, lint, build, or documentation check for the touched area.
18. Run a plan-implementation consistency audit using Superpowers audit capability. Confirm the implementation matches the OpenSpec plan, acceptance criteria, current task scope, and the REST API documentation coverage result when applicable.
19. Apply `code-review-spec` to the full diff for this task, strictly and item-by-item against the canonical sources.
20. Fix every issue that should be fixed under `code-review-spec`. Do not ask for confirmation
   before making clear quality, correctness, maintainability, performance, or security fixes.
21. Re-run the REST API documentation gate when applicable, plus the focused and broader verification commands after fixes.
22. Run the mandatory per-task audit. Re-check the task boundary, OpenSpec
    acceptance criteria, implementation diff, focused and broader verification
    evidence, all applicable domain rules, REST API documentation coverage when
    applicable, review findings, and implementation drift. Record the audit
    result and evidence. If any item fails, fix it and repeat the audit; do not
    advance to task completion. Only an explicit user audit opt-out may waive
    this gate.
23. Mark exactly one completed task immediately after the per-task audit passes
    in the OpenSpec checklist.
24. Pass the commit gate, then create one atomic English Conventional Commit for
    this task from the dedicated worktree by applying
    `commit --style=full`; the message must include a non-empty body and
    non-empty footer. Include uncommitted related OpenSpec planning files in this
    commit when the task carries a complete business module. Before committing,
    run the `project-hygiene` secret-leak check (`git ls-files`) and confirm no
    artifact, tool-local, or secret file is staged. No workflow commit is allowed
    before this gate passes.
25. After the commit succeeds, switch to the clean checkout of the recorded
   `SOURCE_BRANCH`, verify that the integration checkout is clean, merge the
   task branch with `--no-ff`, and verify `git merge-base --is-ancestor`.
26. Run the task worktree closure gate. Only after the task worktree and
   integration checkout are clean, ancestry verification succeeds, and the
   task branch has been confirmed to match `features/*` or `fixes/*`, may the
   workflow run non-forced `git worktree remove` and `git branch -d`, then
   verify the local worktree directory and Git registration are gone before
   returning to the confirmed integration branch. On failure, preserve both
   worktree and branch and do not start the next task.
27. After all tasks are complete, run a final audit to ensure all planned tasks are complete, all acceptance criteria are satisfied, every applicable external Controller/API route has module-document coverage, and no implementation drift remains.
28. Archive the completed OpenSpec change. If archival modifies repository
   files, create one final dedicated task worktree from the confirmed
   integration branch, commit the archive update, then merge and verify that
   task using the same task-integration loop.
29. After the final audit and OpenSpec archive work pass, return to the
   confirmed integration branch and verify it contains every completed task.
   If the source checkout has unrelated uncommitted changes, a merge conflict,
   or a missing task merge, stop and preserve that work. A failed integration
   must not claim completion.
