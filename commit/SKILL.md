---
name: commit
description: Create English Conventional Commit messages with emoji prefixes and mandatory body/footer sections for this project
---

# Commit Skill

## Project Commit Standard

This skill is tailored for the `lvdaxianer-skills` project and strictly enforces English Conventional Commits with an emoji prefix and non-empty body/footer sections.

## Non-Negotiable Rules

1. **Commit messages must be written in English**
   - The subject description must be in English.
   - The body content must be in English.
   - Technical identifiers, file paths, and footer tokens (such as `Refs:`, `BREAKING CHANGE:`, issue IDs) keep their original form.

2. **The commit title must start with the emoji matching its type**
   - Format: `<emoji> <type>[optional scope]: <English description>`
   - Example: `🐛 fix(topo): fix missing offline topology resources`

3. **Commits must include a body and a footer by default**
   - Unless the user explicitly requests `--style=simple`, body and footer **must not be empty**.
   - Body: at least 1 non-empty line explaining what and why.
   - Footer: must include at least `Refs:` or other traceability information.

**Violating any of the rules above makes a commit non-compliant.**

## Commit Types & Emojis

| Type | Emoji | Meaning | When to Use |
|------|-------|---------|-------------|
| `feat` | ✨ | New feature | Adding a new capability |
| `fix` | 🐛 | Bug fix | Fixing a defect |
| `docs` | 📝 | Documentation | Documentation-only changes |
| `style` | 🎨 | Code style | Formatting, missing semicolons, etc. |
| `refactor` | ♻️ | Refactor | Neither fixes a bug nor adds a feature |
| `perf` | ⚡️ | Performance | Performance improvements |
| `test` | ✅ | Tests | Adding missing tests |
| `chore` | 🔧 | Maintenance | Build process or tooling changes |
| `ci` | 👷 | CI/CD | CI configuration changes |
| `build` | 📦 | Build system | Changes affecting the build system |
| `revert` | ⏪ | Revert | Reverting a previous commit |

## Style Skeletons

Full style (default):

```text
<emoji> <type>[optional scope]: <English description>

<body in English explaining what and why>

<footer>
```

Simple style (only on explicit user request, e.g. `--style=simple`):

```text
<emoji> <type>[optional scope]: <English description>
```

## Body, Footer, and Command Rules

- **Body**: Explain what changed and why (not implementation details); use bullet lists for multiple changes; contrast with prior behavior; reference issues/decisions; ≤ 72 chars per line; at least 1 non-empty line.
- **Footer**: Required by default — at least `Refs: <context>`. Also carries `BREAKING CHANGE:`, `Closes:`/`Fixes:`, `Co-Authored-By:` (when Claude co-authors: `Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>`), or `Refs: OpenSpec <change-name> task <task-id>` for OpenSpec tasks.
- **Git command**: Use HEREDOC `git commit -m "$(cat <<'EOF' ... EOF)"` for multi-line commits — never pass literal `\n` inside single-quoted strings.
- **Splitting**: Split unrelated changes into independent atomic commits rather than one mixed commit.

## Reference Examples

Read [`references/examples.md`](./references/examples.md) when you need full copy-ready examples:
- Full-style commit with long body and `Refs:` footer
- Body and footer examples (`Refs:`, `BREAKING CHANGE:`, `Fixes:`, `Co-Authored-By:`)
- Exact `git commit` HEREDOC shell block
- Co-authored commit example, OpenSpec task commit example, and good-vs-bad commit splitting examples

## Verification Checklist

Check before committing:
- [ ] The subject and body are written in English
- [ ] The subject starts with the correct type emoji
- [ ] The subject is no longer than 50 characters (recommended)
- [ ] Body has at least 1 non-empty line (explaining what/why)
- [ ] Footer contains at least `Refs:` or other traceability information
- [ ] There is a blank line separating body and footer
- [ ] When collaborating with Claude, the footer includes `Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>`
- [ ] For OpenSpec tasks, the footer includes `Refs: OpenSpec <change> task <id>`
