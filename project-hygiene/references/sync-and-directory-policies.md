# Sync, Editor Directory, and Removal Policies

> Editor/AI tool directory rules, tech-stack change sync strategy, and one-time initialization checklist. Back to [SKILL.md](../SKILL.md).

## ## Editor and AI Tool Directories (.gitignore Decision Rules — No Blanket Ignoring)

**Do not blanket-ignore entire directories.** They often contain shared team config that must be checked before deciding.

### `.claude/` / `.codex/`

- Ignore: `.claude/worktrees/` (authoritative convention in `git-branch-worktree-convention`), `.claude/settings.local.json`, and local session/log files under `.codex/`.
- Keep committable: `.claude/settings.json`, `.claude/skills/`, `.claude/agents/`, and other shared team config.
- Check `git ls-files .claude .codex` before acting: never add a new ignore for a subpath that already has tracked files.

### `.vscode/` / `.idea/`

By default generate an "ignore most, allow shared config" shape:

```gitignore
.vscode/*
!.vscode/settings.json
!.vscode/extensions.json
!.vscode/launch.json
!.idea/
```

- `.idea/` is ignored by default (JetBrains sharing practices vary widely).
- If `git ls-files` shows team members already track files under `.vscode/` or `.idea/`, **respect the status quo** — report only, change nothing, and let the user decide.

---

## ## Sync and Removal Strategy (When Tech Stacks Change)

Applies uniformly to all four baseline files:

1. **New tech stack** (new manifest / file type / env var appears): re-detect and merge new entries into the managed block.
2. **Removed tech stack** (manifest disappears): remove corresponding entries from the managed block, but **first list "entries to be removed" explicitly in the diff**. If the corresponding artifacts/source files still exist, warn and keep the entry instead.
3. **Suspected obsolete env vars are never auto-deleted** — report only, user confirms.
4. **Entry conflicts**: when an entry is also set by hand-written content outside the managed block, the hand-written entry wins and the managed block does not duplicate it.

### Verification

Run after every sync:

```bash
git status --porcelain              # should no longer show artifacts/tool dirs
git check-ignore -v <sample-path>   # spot-check that .gitignore entries actually match
git check-attr -a <sample-file>     # spot-check that .gitattributes takes effect
git ls-files --eol | grep crlf     # no CRLF-polluted text files
```

---

## ## One-Time Initialization Checklist (Remind Only, Not Managed)

These files are generated once and stay stable; they are outside continuous sync. Check and remind the user at project initialization — list whatever is missing and do not auto-create them:

- `LICENSE`
- `README.md`
- `CODEOWNERS`
- `.github/` PR and issue templates
- `SECURITY.md`

---

## Checklists

### Initialization / First Sync

- [ ] Detect all manifest files and file types; list detected tech stacks to the user
- [ ] Run secret leak check (`git ls-files`); untrack any hits first
- [ ] Check tracked files under `.claude/` `.codex/` `.vscode/` `.idea/`
- [ ] Scan environment variable references and generate/complete `.env.example`
- [ ] Generate managed blocks for the four baseline files, output the diff, and write to disk
- [ ] Verify with `git status` and `git ls-files --eol`
- [ ] Report gaps in the one-time initialization checklist (LICENSE/README/CODEOWNERS, etc.)

### On Tech Stack Changes

- [ ] New manifest / file type / env var → re-detect and merge entries
- [ ] Removed manifest → list entries to remove in diff; keep and warn if artifacts still exist
- [ ] Suspected obsolete env vars reported only, never auto-deleted
- [ ] No content outside managed blocks touched
- [ ] Spot-check with `git check-ignore -v` / `git check-attr -a`
