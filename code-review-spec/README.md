# code-review-spec

[English](./README.md) | [简体中文](./README.zh-CN.md)

Language-agnostic **code-level red lines and review checklist** covering Java, Python, Go, TypeScript, Vue, and more. It also documents how to wire Claude Code `PostToolUse` hooks for automatic code review after `Edit`/`Write`.

## What It Enforces

- **Comments & docs**: Method/class/branch comments, JSDoc strict multi-line layout, comment ratio ~60% (40%–60% acceptable, never below 40%), and `@author` resolution order (user → default `lvdaxianer@yeah.net` → project convention → git config → ask user; never hardcode). New/modified code comments are written in Chinese per rule 5 of `SKILL.md`.
- **Size & complexity**: Method ≤ 20 lines, class/file ≤ 350 lines, Controller ≤ 100 lines, Service ≤ 300 lines, cyclomatic complexity ≤ 10. Strategy pattern replaces 4+ equality if branches.
- **Data & safety**: Null-safe returns (no bare `null`), parameter limits (1–3 direct, 4–5 config object, 6+ refactor), duplication extraction (≥3 identical / ≥2 similar), constants instead of magic values, initial collection capacity (`loadFactor` aware), no `+` string concat in loops, paired `equals`/`hashCode`, no unused imports/variables.
- **Loops & threads (Java)**: Batch APIs instead of per-item loops; no remote/DB calls in loops (unless exempted via `backend-reliability-guidelines`); custom named thread pools isolated per business domain with bounded queues, rejection policies, and timeouts for blocking remote calls.
- **Logging, exceptions, DB, REST**: Unified HTTP entry audit at INFO (no duplicate Controller logs), third-party/inter-service calls at DEBUG and failures/slow calls at WARN with redaction, OAuth2 auth exit branches at WARN, business tags + placeholders, specific exception catching (with global boundary exemption to stable error contracts), parameterized SQL with `LIMIT`, RESTful paths/methods/parameter placement.
- **Scope & conflict resolution**: Reviews `git diff` when git is present (confirm scope first). Defers to authoritative skills (`backend-reliability-guidelines`, `frontend-interaction-guidelines`, `logging-boundaries`, `ddd`) on their domains.

## Files

- [`SKILL.md`](./SKILL.md) — 11 core review rules and entry instructions.
- [`spec.md`](./spec.md) — full specification, complexity table, 13.x checklist, and review report template.
- [`references/`](./references/) — 23 per-topic example files linked from `spec.md`.

## Automatic Trigger Configuration via Claude Code Hooks

Configure a `PostToolUse` hook so review runs **automatically** after `Edit` or `Write`.

| Trigger Tool | When |
|---------|------|
| `Edit` | After modifying a code file |
| `Write` | After writing a new file |

### 1. Settings Configuration

Add the following to `~/.claude/settings.json`:

```json
{
  "permissions": {
    "allow": [
      "Skill(code-review-spec)",
      "Read"
    ]
  },
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "agent",
            "prompt": "Review the modified code file using code-review-spec skill.\n\nExtract the file path from the hook arguments ($ARGUMENTS), read the file, and check:\n- Class and method documentation (Javadoc/comments)\n- Comment ratio (must be ≥40%, target ~60%)\n- Naming conventions\n- Method length (≤20 lines)\n- Security, exception handling, logging standards\n- Thread pool isolation across business modules\n- Code complexity limits\n- If/else branch handling: require else only when the branch has meaningful fallback/default/error/logging logic; omit else when there is truly nothing to do and no correctness risk\n\nIMPORTANT: \n1. Only review and fix code files (.java, .ts, .tsx, .js, .py, .go, .vue, .sql, etc.)\n2. Do NOT edit .claude directory, skills directory, or settings files\n3. Only fix CRITICAL issues - missing class/method comments, comment ratio <40%, method length >20 lines, shared thread pools across core business modules\n4. Report findings briefly, do not overwhelm\n\nHook arguments: $ARGUMENTS",
            "timeout": 120,
            "statusMessage": "Running code review..."
          }
        ]
      }
    ]
  }
}
```

### 2. Configuration Fields

| Field | Description |
|-------|-------------|
| `matcher` | Tool name regex, e.g. `Edit\|Write` |
| `type: agent` | Run review via an agent |
| `prompt` | Review prompt sent to the agent |
| `timeout` | Timeout in seconds |
| `statusMessage` | Message shown in the status bar |

### 3. Install Location

Place this skill directory at:

```text
~/.claude/skills/code-review-spec/SKILL.md
```

Directory layout:

```text
~/.claude/
├── settings.json          # Global settings including the hook
└── skills/
    └── code-review-spec/
        ├── SKILL.md
        ├── spec.md
        └── references/
```

### Workflow

```text
1. User edits code (Edit/Write)
         ↓
2. PostToolUse Hook fires
         ↓
3. Agent runs code-review-spec skill
         ↓
4. Reviews code and reports issues
         ↓
5. Auto-fixes CRITICAL issues if present
```

### Verify Configuration

1. Validate JSON: `jq empty ~/.claude/settings.json && echo "valid JSON"`
2. Reload hooks with `/hooks` inside Claude Code, or restart Claude Code.
3. Edit a code file and confirm the review triggers.

### FAQ

- **Hook didn't fire?** Check JSON syntax, run `/hooks` to confirm it is loaded, and restart Claude Code.
- **Disable auto trigger?** Remove the `hooks` block from `~/.claude/settings.json`.
- **Limit to certain file types?** Adjust the file-type filter lines in the hook `prompt` (defaults to `.java`, `.ts`, `.tsx`, `.js`, `.py`, `.go`, `.vue`, `.sql`).
- **Permission denied?** Ensure `permissions.allow` includes `Skill(code-review-spec)` and `Read`.

## Related Skills

- [`backend-reliability-guidelines`](../backend-reliability-guidelines/README.md) — backend reliability domain authority.
- [`logging-boundaries`](../logging-boundaries/README.md) — production logging governance authority.
- [`rest-api-documentation`](../rest-api-documentation/README.md) — API documentation contracts.
