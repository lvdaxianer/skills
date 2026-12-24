# commit

[English](./README.md) | [简体中文](./README.zh-CN.md)

Project-level commit convention skill that enforces **Chinese Conventional Commits** with an emoji prefix and non-empty `body` / `footer` sections. The skill documentation is written in English; the commit messages it produces are written in Chinese as required by the convention.

## What It Enforces

- **Language**: Commit subject and body must be in Chinese; footer may contain English technical tokens such as `Refs:`, `BREAKING CHANGE:`, and issue IDs.
- **Format**: `<emoji> <type>[optional scope]: <Chinese description>` — e.g. `✨ feat(auth): 添加 JWT token 验证`.
- **Full style by default**: Subject, non-empty body (at least 1 line explaining what and why, ≤72 chars per line), and non-empty footer (at least `Refs:` or traceability info). Simple style is used only when the user explicitly asks (`--style=simple`).
- **Type-to-emoji mapping**: `feat` ✨, `fix` 🐛, `docs` 📝, `style` 🎨, `refactor` ♻️, `perf` ⚡️, `test` ✅, `chore` 🔧, `ci` 👷, `build` 📦, `revert` ⏪.
- **Safe multi-line invocation**: Uses HEREDOC (`git commit -m "$(cat <<'EOF' ... EOF)"`) instead of literal `\n` strings.
- **Splitting**: Bundled unrelated changes should be split into independent commits.
- **Integration**: Supports `Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>` and `Refs: OpenSpec <change> task <id>` footers.

## Files

- [`SKILL.md`](./SKILL.md) — concise rules, style skeletons, and pre-commit checklist.
- [`references/examples.md`](./references/examples.md) — full commit examples, HEREDOC block, co-author, OpenSpec, and splitting examples.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/commit`), then ask the Agent to create a commit or run `/commit`. It also pairs with `development-workflow` for per-task commits.

## Related Skills

- [`development-workflow`](../development-workflow/README.md) — per-task commit workflow.
- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — branch and worktree naming conventions.
- [`code-review-spec`](../code-review-spec/README.md) — code review rules referenced during commits.
