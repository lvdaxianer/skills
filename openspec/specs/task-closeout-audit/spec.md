# Task Closeout Audit

## Purpose

为任务完成后的 Git 收尾提供可重复、证据明确的审计和自动清理能力，帮助用户确认任务是否合并，并自动移除已确认合并且安全的临时分支和 worktree。

## Requirements

### Requirement: Explicit read-only invocation

The system SHALL provide the `task-closeout-audit` skill for explicit invocation through `/task-closeout-audit`. It SHALL mutate Git state without asking for confirmation only when the task's remaining content and recorded source branch provide a deterministic cleanup or integration path; otherwise it SHALL preserve the unresolved resource and report the blocking evidence.

#### Scenario: User invokes the audit command

- **WHEN** the user invokes `/task-closeout-audit` from within a Git repository
- **THEN** the skill scans the repository and automatically integrates and cleans tasks with a deterministic path, directly cleans tasks with no remaining content, and preserves unresolved resources without asking for confirmation

#### Scenario: Automatic integration has a valid target

- **WHEN** a task has unique commits or local worktree changes and `.source_branch` names an existing local source branch
- **THEN** the skill may commit the local changes and merge the task branch into that source branch before cleanup, without asking for confirmation

#### Scenario: Automatic integration has no valid target

- **WHEN** a task has unique commits or local worktree changes but source metadata is missing or names a nonexistent branch
- **THEN** the skill MUST preserve the task resource and report that the source branch is unavailable

### Requirement: Repository task inventory

The system SHALL inspect all locally discoverable task branches under `features/`
or `fixes/`, all registered Git worktrees, and each available `.source_branch`
record associated with a task worktree.

#### Scenario: Task branch and worktree are both present

- **WHEN** a task branch has a registered worktree
- **THEN** the report identifies the task branch, worktree path, source branch metadata, whether the worktree has uncommitted changes, and cleanup state

#### Scenario: Historical task naming is non-canonical

- **WHEN** a local task branch uses a historical name under `features/` or `fixes/` that does not match the current emoji naming convention
- **THEN** the audit includes it and marks naming irregularity as a warning instead of excluding it

### Requirement: Evidence-based merge and cleanup status

The system SHALL determine whether a task still needs its worktree by checking for task-branch commits not contained by the recorded source branch or local worktree changes other than `.source_branch`. If no remaining content exists, it SHALL remove the task worktree and local task branch when the configured path and safety checks pass. If remaining content exists and the recorded source branch is valid, it SHALL integrate the content into that source branch before cleanup. It SHALL preserve resources when the source is unavailable, the source worktree is unsafe, integration fails, the task worktree is current or locked, the path is outside the configured root, or cleanup fails.

#### Scenario: Merged clean task is cleaned automatically

- **WHEN** a task branch is an ancestor of its existing recorded source branch, its registered worktree is under the task-worktree root, and the worktree is clean and not the current checkout
- **THEN** the system removes the task worktree, deletes the merged local task branch, and reports both cleanup actions as successful

#### Scenario: Merged dirty task is integrated and cleaned

- **WHEN** a merged task worktree contains uncommitted changes other than `.source_branch`, the recorded source branch exists, and the source worktree is safe to update
- **THEN** the system commits the local changes on the task branch, merges the task branch into the recorded source branch, removes the task worktree, and deletes the local task branch

#### Scenario: Merged dirty task is preserved

- **WHEN** a merged task worktree contains uncommitted changes but the source worktree is current, locked, dirty, unavailable, or otherwise unsafe to update
- **THEN** the system does not remove the worktree or branch and reports the failed or skipped integration reason

#### Scenario: Unmerged task with unique commits is integrated and cleaned

- **WHEN** the task tip is not an ancestor of an existing recorded source branch, the task branch has unique commits, and both worktrees satisfy the safety checks
- **THEN** the system merges the task branch into the recorded source branch, removes the task worktree, and deletes the local task branch

#### Scenario: Unmerged task has no remaining content

- **WHEN** the task tip has no commits beyond the recorded source branch and the task worktree has no local changes other than `.source_branch`
- **THEN** the system removes the task worktree and local task branch without performing a merge

#### Scenario: Unknown task has no remaining content

- **WHEN** source metadata is unavailable or invalid, the task branch has no detectable unique commits relative to its available history, and the task worktree has no local changes
- **THEN** the system may remove the task worktree and local task branch because no content requires integration

#### Scenario: Unknown task still has content

- **WHEN** source metadata is unavailable or invalid and the task branch has unique commits or the task worktree has local changes
- **THEN** the system preserves the task worktree and local task branch and reports unknown merge evidence

#### Scenario: Unmerged or unknown task is preserved

- **WHEN** the source branch is missing, metadata is unavailable, the task has remaining content, or the task cannot pass integration safety checks
- **THEN** the system performs no destructive cleanup and reports the corresponding unknown, not-merged, skipped, or failed evidence

#### Scenario: Integration failure does not cascade

- **WHEN** task-local commit, source checkout preparation, source merge, or temporary source worktree cleanup fails
- **THEN** the system preserves the task worktree and local task branch and reports the exact failed integration stage

#### Scenario: Cleanup failure does not cascade

- **WHEN** task worktree removal fails after integration or direct cleanup preparation
- **THEN** the system does not attempt to delete the associated branch and reports the worktree removal failure

#### Scenario: Unsafe source or task worktree is preserved

- **WHEN** the source worktree is dirty or locked, the task worktree is current or locked, or either path is outside the configured safety boundary
- **THEN** the system does not force the unsafe operation, preserves the affected resources, and reports the safety reason

### Requirement: Cleanup-aware report

The system SHALL include a machine-readable cleanup and integration state for every discovered task and aggregate counts for merged, not merged, unknown, integrated, cleaned, skipped, and failed outcomes. The final user-visible response SHALL be written entirely in Chinese, including table headers, status descriptions, cleanup results, warnings, summary counts, and limitations. Stable machine-record keys MAY remain internal and SHALL NOT be presented as the user-facing report.

#### Scenario: Mixed cleanup and integration outcomes are summarized

- **WHEN** the repository contains clean tasks, dirty tasks requiring integration, tasks with no remaining content, unmerged tasks, unknown tasks, and failed or unsafe resources
- **THEN** the report includes each task's evidence, integration result, resource state, cleanup result, and aggregate counts without claiming preserved resources were deleted

#### Scenario: Mixed cleanup outcomes are summarized

- **WHEN** the repository contains merged clean, integrated dirty, directly cleaned, preserved unmerged, and unknown tasks
- **THEN** the report includes each task's merge evidence, resource state, integration result, cleanup result, and aggregate cleanup counts without claiming skipped resources were deleted

#### Scenario: No task records are discoverable

- **WHEN** no task branch or task worktree is discoverable in the repository
- **THEN** the report says that no discoverable task records remain and explicitly avoids claiming that every historical task was merged and cleaned up

#### Scenario: User-visible report is Chinese

- **WHEN** the Skill presents the audit result to the user
- **THEN** all visible headings, table fields, status meanings, integration and cleanup explanations, warnings, summary counts, and limitations are expressed in Chinese, while branch names and file paths remain unchanged
