# design-to-development — Installation and Overview

[English](./README.md) | [简体中文](./README.zh-CN.md)

`design-to-development` turns a text requirement OR a design image into a runnable, reusable full-stack product slice on a fixed stack: **Vue 3 + Vite + TypeScript + SCSS + Tailwind + Pinia** on the frontend and **Java 21 + Spring Boot + H2 + MyBatis-Plus** on the backend. It enforces JDK 21 preflight, `superpowers:brainstorming` design confirmation, TDD, frontend interaction, backend reliability, logging, code review, and verification gates.

> This file is an installation protocol meant for an AI to read and execute. When a user says "install `design-to-development`", the AI follows this document to install the main skill, dependency skills, platform mapping, and post-install verification — rather than only copying a single `SKILL.md`.

See [`SKILL.md`](./SKILL.md) and the [`references/`](./references/architecture.md) files for the skill rules themselves.

## 1. Installation Goals

After installation, the AI must be able to use `design-to-development` directly and locate its declared spec dependencies at runtime. The fixed tech stack never changes with installation method:

- Frontend: Vue 3, Vite, TypeScript, SCSS, Tailwind CSS, Pinia, Vue Router
- Backend: JDK 21, Spring Boot, Maven, H2, MyBatis-Plus, Flyway or an auditable migration tool

Frontend directory layout is also part of the fixed architecture. New projects organize by technical type with pages grouped by business module:

```text
frontend/
├── public/
├── src/
│   ├── main.ts
│   ├── app/ layouts/ router/
│   ├── views/<module>/             # Pages, page-specific components, __tests__
│   ├── components/                 # Cross-page shared components
│   ├── stores/ composables/
│   ├── api/                        # API clients and mocks Adapter
│   ├── types/ utils/ styles/ assets/
│   └── test/                       # Test setup and shared fixtures
└── tests/e2e/
```

API clients, Pinia stores, and types live in `api/`, `stores/`, and `types/` in files named by business domain; pages and components never build backend requests directly or import mocks. Page-specific components stay in `views/<module>/components/`, and only components stably reused across pages enter `components/`. Unit/component tests sit next to source, and cross-page flow tests go in `tests/e2e/`. Existing projects reuse equivalent directories and fill in gaps incrementally only when a new capability needs them.

## 2. Execution Contract for the AI

After reading this file, execute in this order:

1. Identify the parent directory of the directory containing this file as the repository root; do not assume the current shell working directory is the repo root.
2. Identify the current runtime and pick the matching skill target directory:
   - Claude Code: `~/.claude/skills/` first
   - Codex: `~/.codex/skills/` first
   - Environments using an Agent skill root: their configured `~/.agents/skills/`
   - Project-only install when requested: `.claude/skills/` in the project or the platform's project-level directory
3. Read the full dependency list in Section 3. The main skill and all "required for every development task" dependencies must be installed; recommended extension dependencies are installed by default too so they are not discovered missing mid-implementation.
4. Prefer copying or linking same-name skills from this repository. For dependencies not in this repo, use the current platform's configured skill registry, plugin installer, or skill management capability to install by exact name.
5. An existing, verifiable same-name skill can be reused. When an existing directory's contents are unclear or have a version conflict, do not overwrite or delete it — report the conflict and stop installing that dependency.
6. Run Section 6 verification after installation. Never report "installation succeeded" when any required skill, main-skill reference file, or the brainstorming entry point cannot be verified.
7. Output the installation result from Section 7 (template in Section 6.3), including target directory, actual installed items, reused items, conflicts, missing items, and verification results.

The install request itself already authorizes executing installation — do not repeatedly ask "shall I install?" once target directory and source are confirmed. Still do not bypass permissions or run unknown remote scripts.

## 3. Dependency Inventory

### 3.1 Main Skill

| Skill | Source | Level |
| --- | --- | --- |
| `design-to-development` | Current directory | Required |

### 3.2 Required for Every Development Task

These skills are hard dependencies of the main workflow and must be installed or verified before real implementation starts:

| Skill | Purpose |
| --- | --- |
| `brainstorming` or `superpowers:brainstorming` | Requirements discussion, design confirmation, and pre-implementation gate |
| `frontend-interaction-guidelines` | Frontend interactions, states, duplicate actions, and recovery paths |
| `backend-reliability-guidelines` | Backend reliability, transactions, idempotency, concurrency, errors, and config |
| `code-review-spec` | Code-level standards and change review |
| `logging-boundaries` | traceId, MDC, redaction, log levels, and async boundaries |
| `test-driven-development` | TDD RED/GREEN/REFACTOR flow |
| `verification-before-completion` | Fresh evidence before completion and delivery audit |

`superpowers:brainstorming` is the preferred entry name. If the platform does not support the `superpowers:` namespace but provides a local `brainstorming` skill of the same name, use `brainstorming` as an equivalent adapter entry — never skip the brainstorming gate because of this. If neither exists, install the Superpowers plugin or the platform's brainstorming skill.

### 3.3 Recommended Pre-installed Extension Dependencies

These trigger on corresponding tasks and are recommended to install together:

| Skill | Trigger condition |
| --- | --- |
| `ui-ux-pro-max` | Design image parsing, visual systems, layout, typography, color, motion, visual accessibility, or 3D visual direction |
| `threejs-*` | 3D, WebGL, Three.js, models, cameras, shaders, post-processing, or 3D performance |
| `rest-api-documentation` | Adding or modifying public Controllers/APIs |
| `project-hygiene` | Initializing a project, build manifests, environment variables, or baseline files |
| `ddd` | Complex domain modeling, aggregate boundaries, or domain events |
| `vue-best-practices` | Vue components, composition logic, and template implementation |
| `vue-pinia-best-practices` | Pinia stores and cross-page state |
| `vue-router-best-practices` | Vue Router routes and navigation guards |
| `vue-testing-best-practices` | Vue component and frontend behavior tests |

### 3.4 Authoritative Sources and Path Mapping

Fetch in the source order below — never let the AI guess repository URLs:

| Skill / Suite | Authoritative Source | Source Path |
| --- | --- | --- |
| `design-to-development` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `design-to-development/SKILL.md` |
| `frontend-interaction-guidelines` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `frontend-interaction-guidelines/SKILL.md` |
| `backend-reliability-guidelines` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `backend-reliability-guidelines/SKILL.md` |
| `code-review-spec` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `code-review-spec/SKILL.md` |
| `logging-boundaries` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `logging-boundaries/SKILL.md` |
| `ddd` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `ddd/SKILL.md` |
| `rest-api-documentation` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `rest-api-documentation/SKILL.md` |
| `project-hygiene` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `project-hygiene/SKILL.md` |
| `ui-ux-pro-max` | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `ui-ux-pro-max/SKILL.md` |
| Vue-specific skills | [lvdaxianer/skills](https://gitee.com/lvdaxianer/skills.git) | `<skill-name>/SKILL.md` — confirm the path exists before installing |
| `brainstorming`, `test-driven-development`, `verification-before-completion` | [Superpowers](https://github.com/cline/superpowers.git) | `<skill-name>/SKILL.md` |
| `threejs-*` suite | [CloudAI-X/threejs-skills](https://github.com/CloudAI-X/threejs-skills.git) | `skills/<skill-name>/SKILL.md` |

This repository's first-party source is `https://gitee.com/lvdaxianer/skills.git`; Superpowers process dependencies come from `https://github.com/cline/superpowers.git`; Three.js implementation references come from `https://github.com/CloudAI-X/threejs-skills.git`. If a team uses an internal mirror, substitute a registered equivalent mirror while keeping the same skill paths unchanged and recording the actual URL used.

### 3.5 Download and Clone Commands

To install from a clean environment, clone the sources into a temporary or controlled source directory first, then copy/link skills from there:

```sh
FIRST_PARTY_SOURCE="${FIRST_PARTY_SOURCE:-$HOME/.cache/lvdaxianer-skills}"
SUPERPOWERS_SOURCE="${SUPERPOWERS_SOURCE:-$HOME/.cache/superpowers}"
THREEJS_SOURCE="${THREEJS_SOURCE:-$HOME/.cache/threejs-skills}"

if [ ! -d "$FIRST_PARTY_SOURCE/.git" ]; then
  git clone https://gitee.com/lvdaxianer/skills.git "$FIRST_PARTY_SOURCE"
fi

if [ ! -d "$SUPERPOWERS_SOURCE/.git" ]; then
  git clone https://github.com/cline/superpowers.git "$SUPERPOWERS_SOURCE"
fi

if [ ! -d "$THREEJS_SOURCE/.git" ]; then
  git clone https://github.com/CloudAI-X/threejs-skills.git "$THREEJS_SOURCE"
fi
```

Verify sources and files after cloning:

```sh
git -C "$FIRST_PARTY_SOURCE" remote get-url origin
git -C "$SUPERPOWERS_SOURCE" remote get-url origin
git -C "$THREEJS_SOURCE" remote get-url origin
test -f "$FIRST_PARTY_SOURCE/design-to-development/SKILL.md"
test -f "$FIRST_PARTY_SOURCE/ui-ux-pro-max/SKILL.md"
test -f "$SUPERPOWERS_SOURCE/brainstorming/SKILL.md"
test -f "$SUPERPOWERS_SOURCE/test-driven-development/SKILL.md"
test -f "$SUPERPOWERS_SOURCE/verification-before-completion/SKILL.md"
test -f "$THREEJS_SOURCE/skills/threejs-fundamentals/SKILL.md"
test -f "$THREEJS_SOURCE/skills/threejs-performance/SKILL.md"
```

If a Vue-specific skill or `ui-ux-pro-max` is missing from the `lvdaxianer/skills` source, do not treat a nonexistent path as downloaded: update to a trusted mirror or use the platform's same-name skill package, and run Section 6 verification on the final `SKILL.md`. Three.js skills must come from `CloudAI-X/threejs-skills`'s `skills/` directory — do not substitute `ui-ux-pro-max` visual suggestions for implementation skills.

### 3.6 Dependencies Available Directly in This Repository

When the repo containing this README is this repository, the following directories can be installed directly without network access:

```text
design-to-development
frontend-interaction-guidelines
backend-reliability-guidelines
code-review-spec
logging-boundaries
ddd
rest-api-documentation
project-hygiene
```

If you already have a local checkout of this repo, use it directly; otherwise fetch from the Gitee URL in Section 3.4. Do not guess Superpowers dependencies from this repo — use the Superpowers source in Section 3.4.

## 4. Installation Methods

### 4.1 Choose the Target Directory

Prefer installing into the global skill directory actually loaded by the current AI. Do not blindly copy into every directory just because multiple AI tools exist on the machine.

Decision rules:

```text
Current runtime is Claude Code     → ~/.claude/skills
Current runtime is Codex           → ~/.codex/skills
Current runtime exposes ~/.agents  → ~/.agents/skills
User explicitly asks for project-level install
                                   → <project>/.claude/skills or the platform's project dir
```

If the runtime cannot be determined, read the current platform's skill loading config first; if still unclear, report candidate directories and ask the user to specify — do not silently install into the wrong place.

### 4.2 Local Repository Copy Mode

Copy mode suits users who want to pin this version into a target environment. For each same-name skill, the AI applies this logic:

```text
source = <repo-root>/<skill-name>
target = <target-skill-dir>/<skill-name>

source/SKILL.md missing          → mark "local source missing", go to Section 5
target does not exist            → create parent of target and copy source
target exists and verifiable     → reuse, do not overwrite again
target exists but unclear        → mark conflict, do not delete or overwrite
```

Example POSIX command for one local skill:

```sh
mkdir -p "$TARGET_SKILL_ROOT"
cp -R "$REPO_ROOT/design-to-development" "$TARGET_SKILL_ROOT/"
```

Before running, substitute `REPO_ROOT` and `TARGET_SKILL_ROOT` with verified absolute paths. Do not use unresolved wildcards or copy the repo root into a nested directory inside the target.

### 4.3 Repository Symlink Mode

Symlinks suit ongoing development and updates of this repository. Only use when this repo directory is trusted and will not be moved:

```sh
mkdir -p "$TARGET_SKILL_ROOT"
ln -sfn "$REPO_ROOT/design-to-development" "$TARGET_SKILL_ROOT/design-to-development"
```

Link dependency skills one by one as well. If a target is a real directory rather than a symlink, never overwrite with `ln -sfn` — report the conflict first to avoid destroying existing user skills.

### 4.4 Windows PowerShell

Windows uses equivalent target directories and copy logic:

```powershell
$TargetSkillRoot = Join-Path $env:USERPROFILE ".claude\skills"
New-Item -ItemType Directory -Force -Path $TargetSkillRoot | Out-Null
Copy-Item -Recurse -Path (Join-Path $RepoRoot "design-to-development") -Destination $TargetSkillRoot
```

If a target already exists, do not overwrite directly — inspect its `SKILL.md`, version, and source first, then decide whether to reuse or report a conflict.

## 5. Protocol for Installing Missing Dependencies

When a dependency is neither in the current checkout nor in the target directory, the AI must handle it in this order:

1. Clone or reuse the matching source directory from the exact URL in Section 3.4; 3D tasks must prepare both `ui-ux-pro-max` and `threejs-*`.
2. If the dependency belongs to the `superpowers:*` namespace, use the Superpowers source or the platform's official adapter for that suite; also confirm `superpowers:brainstorming` is callable.
3. If the authoritative source lacks that path, use the platform's skill search/install capability to search by exact name and record the actual source.
4. After installation, re-check the target directory and `SKILL.md` frontmatter.
5. If the platform has no install capability, no trusted source exists, or installation needs user credentials, stop and report the exact missing items. Never invent URLs or run `curl | sh`, `wget | sh`, or unknown installers.

Missing dependencies cannot be replaced by "a summary paragraph". This skill's spec dependencies must exist as readable skill files before actual development can start.

## 6. Post-Install Verification

### 6.1 File Verification

For the main skill and every required dependency, confirm:

```sh
test -f "$TARGET_SKILL_ROOT/<skill-name>/SKILL.md"
rg -q '^name:' "$TARGET_SKILL_ROOT/<skill-name>/SKILL.md"
```

For the main skill, also confirm all these reference files exist:

```text
references/architecture.md
references/environment-preflight.md
references/workflow.md
references/interaction-and-state.md
references/api-and-data-contract.md
references/quality-gates.md
references/visual-and-3d.md
```

### 6.2 Behavior Verification

The AI must confirm:
- `design-to-development`'s `SKILL.md` is installed and matches its trigger description.
- The brainstorming entry is available and requires design confirmation before implementation.
- Frontend, backend, logging, code review, TDD, and verification dependencies are all readable.
- This skill's README files, `SKILL.md`, and dependency files were not truncated or nested one directory too deep during installation.
- If the current environment needs a restart or skill-index refresh, tell the user the next step explicitly — never treat "files copied" as "loaded by runtime".

### 6.3 Installation Result Template

```text
Skill installation: PASS | FAIL
Runtime: <Claude Code | Codex | other>
Target root: <absolute path>
Main skill: design-to-development (<installed | reused | conflict>)
Required dependencies: <installed/reused names>
Recommended dependencies: <installed/reused names>
Missing dependencies: <names or none>
Conflicts: <names or none>
Verification: <commands/results>
Next step: <ready to use | refresh/restart runtime | manual action required>
```

Only output `Skill installation: PASS` when `Missing dependencies: none`, `Conflicts: none`, and verification passes.

## 7. How to Use After Installation

After installation succeeds, the user can directly ask:

```text
Build a runnable product feature slice from this text requirement: ...
```

Or:

```text
Implement a development-grade product feature from this design image.
```

The skill runs JDK 21 environment preflight first, then enters brainstorming. Input can be text only or an image only — the user is never required to provide both.
