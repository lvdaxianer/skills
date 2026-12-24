# context-handoff

[English](./README.md) | [简体中文](./README.zh-CN.md)

Generates a safe, structured, copy-ready **session context handoff package** from the current conversation so a new session can continue work without repeating project, server, or progress details.

## What It Does

- **Trigger phrases**: Explicit `/context-handoff` invocation, English requests like "switch sessions" / "summarize context" / "generate handoff info", and Chinese triggers such as `我要换会话`, `总结上下文`, `生成交接信息`, `保留重要信息`, `方便新会话继续`.
- **Modes**: `standard` (default, all fixed fields without repetition), `concise` (goal, project, status, key paths/commands, todos, blockers, next steps), and `full` (adds rationale, verification results, failed attempts, risks, open questions, and evidence sources). Custom field lists are also honored.
- **Fixed 9-section template**: Goal, Project & Repository, Server & Runtime Environment, Current Status, Confirmed Decisions & Constraints, Key Files & Commands, Todos & Next Steps, Open Questions/Risks/Blockers, and New Session Startup Prompt. Labels can be rendered in the user's language.

## Core Safety Rules

1. Only facts traceable to the current session are used; plans and guesses never appear as completed work.
2. Unknown fields are marked `Not provided` / `To confirm` — never guessed.
3. Statuses, decisions, and facts are clearly distinguished (confirmed, to confirm, not provided, inferred).
4. Secrets (passwords, tokens, keys, cookies, auth strings) are always redacted to `[REDACTED]` before output.
5. The final answer contains **only one Markdown code block**, ready to copy with one click.

## Files

- [`SKILL.md`](./SKILL.md) — rules, extraction workflow, and output template.
- [`evals/evals.json`](./evals/evals.json) — evaluation cases covering English and Chinese triggers.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/context-handoff`). Then say "switch sessions, summarize context" or invoke `/context-handoff`.

## Related Skills

- [`project-context-sync`](../project-context-sync/README.md) — persist durable project facts across sessions and tools.
- [`task-closeout-audit`](../task-closeout-audit/README.md) — audit and clean up task branches/worktrees at closeout.
