# project-hygiene

[English](./README.md) | [简体中文](./README.zh-CN.md)

Detection-driven baseline hygiene skill that idempotently maintains four files that commonly "rot" as a repository evolves: `.gitignore`, `.gitattributes`, `.editorconfig`, and `.env.example`.

## How It Works

- **Managed blocks only**: Writes happen only inside `# >>> project-hygiene (managed, do not edit by hand) >>> ... # <<< project-hygiene (managed) <<<` markers using each file's comment syntax. Hand-written entries outside the block are never touched.
- **Detection-driven**: Generates entries from manifests and file types actually present in the repo (`pom.xml`, `package.json`, `go.mod`, `Cargo.toml`, `pyproject.toml`, `composer.json`, Xcode projects, etc.) and prints a diff before writing.
- **Secret leak prevention**: Always ignores `.env` / `.env.*` (except templates), `*.pem`, `*.key`. If secrets are already tracked, requires `git rm --cached` first and reminds the user to rotate the secret.
- **Editor/AI tool directories**: Never blanket-ignores `.vscode/`, `.idea/`, `.claude/`, `.codex/` — checks `git ls-files` first and preserves shared team configs.
- **Env contract sync**: Scans source code for `process.env.*`, `os.Getenv`, `System.getenv`, `os.environ`, and `${VAR}` references and syncs placeholder-only keys into `.env.example`. Suspected obsolete variables are reported, never auto-deleted.

## When It Triggers

Project initialization, adding/removing build manifests, new build artifacts or tool directories appearing, CRLF pollution, new environment variable references, or suspected tracked secrets.

## Files

- [`SKILL.md`](./SKILL.md) — triggers, managed block rules, baseline red-line summary, conflict resolution, and non-negotiable rules.
- [`references/detection-tables.md`](./references/detection-tables.md) — full per-manifest detection tables and snippets for `.gitignore`, `.gitattributes`, `.editorconfig`, `.env.example`.
- [`references/sync-and-directory-policies.md`](./references/sync-and-directory-policies.md) — editor/AI directory policies, removal strategy, verification commands, one-time init list, and checklists.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/project-hygiene`), then ask the Agent to check repository hygiene or initialize baseline files.

## Related Skills

- [`git-branch-worktree-convention`](../git-branch-worktree-convention/README.md) — authoritative rules for `.claude/worktrees/`.
- [`code-review-spec`](../code-review-spec/README.md) — code-level formatting and naming red lines.
- [`development-workflow`](../development-workflow/README.md) — workflow stages that trigger hygiene checks.

## Testing

This skill is documentation/prompt-driven and has no standalone runtime tests. Verify manually with `git status --porcelain`, `git check-ignore -v`, `git check-attr -a`, and `git ls-files --eol` as listed in `SKILL.md`.
