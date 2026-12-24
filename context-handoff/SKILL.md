---
name: context-handoff
description: "Generate a safe, structured, copy-ready handoff package from the current conversation. Use this skill whenever the user says they want to switch sessions, preserve context, summarize important context, generate handoff information, or avoid repeating project/server details—even when they do not explicitly name this skill. Chinese triggers include ‘我要换会话’、‘总结上下文’、‘生成交接信息’、‘保留重要信息’ and ‘方便新会话继续’. Capture project paths, repositories, branches, servers, environments, progress, decisions, commands, risks, and next steps without guessing or leaking secrets."
compatibility: "No external tools or runtime dependencies required."
---

# Session Context Handoff

Use this skill when the user is about to switch sessions, is worried about losing context, or explicitly asks to "summarize context / generate handoff info / preserve important information". The goal is not to recap the chat, but to produce a fact package that a new session can pick up directly.

## Core Rules

1. **Only organize information traceable to the current session.** User messages, executed tool outputs, and explicitly confirmed conclusions count as facts. Plans, guesses, unexecuted commands, and "maybe we could" must not be written as completed items.
2. **Do not guess.** Write fields without reliable evidence as `Not provided` (`未提供`) or `To confirm` (`待确认`), especially servers, ports, paths, branches, repository URLs, deployment methods, and commands.
3. **Distinguish states.** Keep confirmed facts, completed items, confirmed decisions, open questions, risks, and next steps separate. Never write a suggestion as a decision.
4. **Preserve actionable context.** When present in the session, prioritize project paths, repository URLs, branches, worktrees, servers/environments, ports, deployment commands, test commands, key files, and failure results.
5. **Redact before output.** Any password, token, API key, private key, cookie, Authorization value, credential-bearing connection string, or suspected secret must be replaced with `[REDACTED]` (`[已脱敏]`). Do not reproduce the original secret, surrounding fragments, or reversible transforms in the output. When unsure whether something is sensitive, treat it as sensitive and tell the user to supply it through a secure channel.
6. **Do not add new facts.** Do not automatically include live information just because a tool can access a directory or server; include it only if there is evidence in the session or the user explicitly asks to check it.
7. **Keep the copy boundary clean.** The final reply must contain only one Markdown code block, with no headings, explanations, apologies, or extra suggestions outside the block, so the user can click the chat UI's copy button directly.

## Triggers and Modes

- Directly trigger when the user says things like "switch to a new session" / `我要换会话`, `帮我保留上下文`, `生成交接信息`, `总结重要信息`, or `方便新会话继续`.
- Directly trigger when the user explicitly invokes `/context-handoff`.
- By default use the **standard** mode: cover all fixed fields while compressing repetitive descriptions.
- When the user asks for a "concise version" (`简洁版`), keep only goal, project, current status, key paths/commands, todos, blockers, and next steps; still keep safety markers and missing-field markers.
- When the user asks for a "full version" (`完整版`), add decision rationale, verification results, failed attempts, risks, open questions, and evidence sources.
- When the user specifies fields, prioritize those fields while still keeping secret redaction, fact status markers, and the "Next Steps" field.

## Extraction Workflow

Scan the context internally in this order; once finished, output only the handoff package:

1. Identify the current task goal and the background a new session must know.
2. Collect project and environment facts: project name, purpose, local path, repository, branch, worktree, server, environment, ports, and deployment method.
3. Collect execution status: completed steps, in-progress steps, failed or rolled-back steps, and the most recent reliable verification result.
4. Collect decisions and constraints: approaches explicitly chosen by the user, non-negotiable constraints, and interface/data/compatibility requirements.
5. Collect action items: next steps by priority, blockers, open questions, and risks.
6. Tag each item with its status: `Confirmed` (`已确认`), `To confirm` (`待确认`), `Not provided` (`未提供`), or `Inferred (do not treat as fact)` (`推断（不要当作事实）`). Prefer omitting inferences when they can be avoided.
7. Run a sensitive-data scan before rendering the final Markdown. When a secret is found, keep only the field's purpose, never its value.
8. Check the output: every completed item has session evidence; missing runtime info was not filled in; no secrets are output; exactly one code block exists.

## Fixed Output Template

Output using the structure below (render labels and values in the user's language; for Chinese users use the Chinese labels shown in parentheses or translate the headings to Chinese). Keep fields with no information and write `Not provided` (`未提供`) or `To confirm` (`待确认`) rather than deleting key fields to hide gaps. Put commands, paths, and repository URLs in code formatting; write sensitive values only as `[REDACTED]`.

    # Session Handoff Package (会话交接包)

    ## 1. Current Goal (当前目标)
    - Goal (目标):
    - Background / success criteria (背景/成功标准):
    - Mode (模式): standard / concise / full (标准版 / 简洁版 / 完整版)

    ## 2. Project & Repository (项目与仓库)
    - Project (项目):
    - Local path (本地路径):
    - Repository URL (仓库地址):
    - Current branch (当前分支):
    - Worktree:

    ## 3. Server & Runtime Environment (服务器与运行环境)
    - Environment (环境):
    - Host / connection method (主机/连接方式):
    - Port (端口):
    - Runtime & version (运行时与版本):
    - Deployment method / command (部署方式/命令):
    - Note (说明): missing info must be explicitly marked

    ## 4. Current Status (当前状态)
    - Status (状态): Not started / In progress / Completed / Blocked (未开始 / 进行中 / 已完成 / 被阻塞)
    - Completed (已完成):
    - In progress (进行中):
    - Latest verification result (最近验证结果):
    - Failed attempts or rollbacks (失败尝试或回滚):

    ## 5. Confirmed Decisions & Constraints (已确认的决策与约束)
    - Decisions (决策):
    - Constraints (约束):
    - Do not change (不要改变的内容):

    ## 6. Key Files & Commands (关键文件与命令)
    - Files (文件):
    - Test commands (测试命令):
    - Build / start commands (构建/启动命令):
    - Other key commands (其他关键命令):

    ## 7. Todos & Next Steps (待办与下一步)
    1. [High/Medium/Low] Todo item — Done when:
    2. [High/Medium/Low] Todo item — Done when:

    ## 8. Open Questions, Risks & Blockers (待确认问题、风险与阻塞)
    - To confirm (待确认):
    - Risks (风险):
    - Blockers (阻塞):

    ## 9. Prompt to Start the New Session (新会话启动提示)
    Please continue from this handoff package. Confirm "Current Goal" and "Next Steps" first, do not re-ask facts already listed, and ask the user about items marked "To confirm / Not provided" before proceeding.

## Quality and Safety Check

Check each item before outputting:
- Is there exactly one Markdown code block?
- Does it contain the requested fields plus the standard goal, status, todos, and next steps?
- Did you avoid writing plans as done, suggestions as decisions, or inferences as facts?
- Are missing servers, paths, branches, ports, etc. explicitly marked?
- Are all passwords, tokens, private keys, cookies, authenticated URLs, and suspected secrets redacted?
- Are failure results, risks, and unresolved options preserved instead of only "everything went smoothly"?
- Can a new session tell what to do next using this package alone?
