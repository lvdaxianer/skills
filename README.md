# lvdaxianer-skills

[English](./README.md) | [简体中文](./README.zh-CN.md)

> A collection of engineering-standard skills for Claude Code, Codex, and other Agent runtimes — covering development workflows, product-to-delivery orchestration, code review, commit/branch conventions, frontend/backend guidelines, REST API docs, logging, DDD, project context/hygiene, UI style, deployment, session/task closeout, and technical article publishing. All skills are designed to **complement rather than conflict with each other**, with explicit domain-authority cross-references.

## Table of Contents

- [What Is This](#what-is-this)
- [Skills Overview (19)](#skills-overview-19)
- [Relationships and Domain Authority](#relationships-and-domain-authority)
- [Bilingual Documentation Convention](#bilingual-documentation-convention)
- [Language-Specific Behavioral Conventions](#language-specific-behavioral-conventions)
- [Installation](#installation)
- [Testing](#testing)
- [Directory Structure](#directory-structure)
- [Contributing](#contributing)

---

## What Is This

Each skill subdirectory is an independently installable skill containing a `SKILL.md` entry file (with frontmatter `name` and `description`), optional `references/`, `scenarios/`, `scripts/`, `tests/`, and `evals/`, plus **two cross-linked README files**. The design philosophy is **"hard red lines + deep references + single domain authority"**:

- **Hard red lines**: Rules that can be checked literally (method ≤ 20 lines, comment ratio ≥ 40%, no hardcoded `@author`, log entries carrying trace context and business tags, etc.).
- **Deep references**: Cross-domain details live in authoritative skills and their `references/` files; other skills cite them instead of restating divergent copies.
- **Conflict resolution**: When rules collide, the domain's authoritative skill wins (see each `spec.md`/`SKILL.md` meta-rule).

---

## Skills Overview (19)

| # | Skill (folder → `name`) | Positioning / What It Does | Typical Trigger |
|---|---|---|---|
| 1 | [`prodflow`](./prodflow/README.md) (`prodflow`) | **Product-to-delivery orchestrator**: intake routing, optional PRD with Main + 2 independent review Workers, Control Plane preflight, RSI context snapshots/injection/usage feedback, evidence gate, optional deploy | Requirement to delivery pipeline, multi-Worker PRD review, RSI governance |
| 2 | [`development-workflow`](./development-workflow/README.md) (`development-workflow`) | **Strict development loop**: brainstorming → plan approval → branch/worktree → OpenSpec → TDD RED/GREEN → API doc gate → audit/review → per-task commit/merge, with explicit Chinese/English opt-outs | Code, test, doc, config, or refactor tasks under full workflow |
| 3 | [`design-to-development`](./design-to-development/README.md) (`design-to-development`) | Text requirement **or** design image → runnable Vue 3 + Vite + TS + SCSS + Tailwind + Pinia and Java 21 + Spring Boot + H2 + MyBatis-Plus full-stack slice (includes an AI-executable install protocol in its README) | Prototype from text/image, product feature slice, visual reproduction wired to backend |
| 4 | [`git-branch-worktree-convention`](./git-branch-worktree-convention/README.md) (`git-branch-worktree-convention`) | Confirmed integration branch, `features/✅...--中文名` / `fixes/✅...` branch naming, `SOURCE_BRANCH` traceability, merge-back, original checkout protection | Creating task branches/worktrees, merging completed tasks |
| 5 | [`commit`](./commit/README.md) (`commit`) | Chinese Conventional Commit + type emoji prefix + non-empty body/footer, HEREDOC format, OpenSpec footer traceability | Creating commits or generating commit messages (`/commit`) |
| 6 | [`code-review-spec`](./code-review-spec/README.md) (`code-review-spec`) | Language-agnostic code red lines, complexity limits, comment rules, JSDoc multi-line rule, thread pool rules, RESTful design, 13.x review checklist + Claude Code `PostToolUse` hook config | Code edits/reviews, PR review, `/code-review-spec`, auto-review hook |
| 7 | [`backend-reliability-guidelines`](./backend-reliability-guidelines/README.md) (`backend-reliability-guidelines`) | Backend reliability: idempotency, transactions, concurrency, migrations, validation, stable error contract, lifecycle/health/graceful shutdown, overload protection | Backend API, Service, Job, Queue, Webhook, migration, config work |
| 8 | [`frontend-interaction-guidelines`](./frontend-interaction-guidelines/README.md) (`frontend-interaction-guidelines`) | Frontend interaction behavior: duplicate prevention, optimistic rollback, loading/empty/error/permission states, async lifecycle, anti-flicker lists | Web/mobile pages, forms, modals, lists, editors, workflows |
| 9 | [`console-ui-style`](./console-ui-style/README.md) (`console-ui-style`) | Admin/console UI style: narrow sidebar + flyout submenus, compact lists, right drawers, NProgress, split login, OKLCH palette derivation, i18n mandatory, Floor/Reflex/Finish gates | Console layout, navigation, list/detail pages, login page, theme palette |
| 10 | [`logging-boundaries`](./logging-boundaries/README.md) (`logging-boundaries`) | Production logging discipline: 5 Iron Rules, level decision matrix, redaction, MDC/trace propagation, daily `yyyyMMdd.zip` archive + retention gate, scenario guides | Backend logs, traceId/MDC, `log.info/warn/error/debug`, log rotation |
| 11 | [`ddd`](./ddd/README.md) (`ddd`) | DDD strategic/tactical design: Bounded Context, Entity/VO/Aggregate/Domain Event/Repository/Factory, layering, anti-patterns | Domain modeling, aggregate boundaries, CQRS, event sourcing |
| 12 | [`rest-api-documentation`](./rest-api-documentation/README.md) (`rest-api-documentation`) | Module-scoped `apis/<module>.md` docs with full request/response/header/cookie/error tables and runnable curl/HTTP examples | Writing or auditing REST API docs; changing public Controllers |
| 13 | [`project-hygiene`](./project-hygiene/README.md) (`project-hygiene`) | Detection-driven managed-block maintenance of `.gitignore`, `.gitattributes`, `.editorconfig`, `.env.example` + secret leak checks | Project init, manifest changes, new artifacts/tool dirs, CRLF, new env vars |
| 14 | [`project-context-sync`](./project-context-sync/README.md) (`project-context-sync`) | `.project-context/` fact source synced idempotently into `PROJECT-CONTEXT:managed` blocks of `.claude`/`AGENTS.md` files (with deterministic Python CLI) | Initialize project context, record conventions, restore Agent files after clone |
| 15 | [`context-handoff`](./context-handoff/README.md) (`context-handoff`) | Copy-ready single-code-block session handoff package (standard/concise/full) with secret redaction and explicit missing-field markers | Switching sessions, "summarize context", `我要换会话` etc., `/context-handoff` |
| 16 | [`service-deploy`](./service-deploy/README.md) (**`service-deployment`**) | Linux/VM, Docker, existing-Kubernetes deployment contract: 9-entry `service_root/bin`, `lib` selector, immutable releases, 3-layer preflight, customer persistence confirmation, Dockerfile & Nginx standards | Service deploy/upgrade/rollback/restart, deployment packages, operator handbooks |
| 17 | [`task-closeout-audit`](./task-closeout-audit/README.md) (`task-closeout-audit`) | Audits task branches/worktrees via script, auto-integrates pending content when safe, cleans up eligible resources; **always reports to user in Chinese**. Explicit `/task-closeout-audit` only | Explicit `/task-closeout-audit` invocation only |
| 18 | [`knowledge-notes`](./knowledge-notes/README.md) (`knowledge-notes`) | Project Markdown/text notes as a navigable knowledge system: roles, story lines, semantic links, topic contrast, Mermaid/diagram governance | Organizing project notes, knowledge base cleanup, cross-note linking |
| 19 | [`blogcraft`](./blogcraft/README.md) (`blogcraft`) | Technical article pipeline: thesis + trade-off outlines, craft rules, archify figures, cover template, jsDelivr image hosting, WeChat link adaptation, self-check scripts; produces Chinese articles | Writing, revising, or publishing technical blogs/articles, 架构拆解, 公众号推文 |

> **Naming note**: Folder `service-deploy/` declares frontmatter `name: service-deployment`. Its references refer to it as `service-deployment`. When installing into `~/.claude/skills/`, naming the target directory `service-deployment` is recommended so directory and skill name match.

---

## Relationships and Domain Authority

```text
Orchestration layer
  ├── prodflow                  (product requirement → PRD gate → dev → verify → optional deploy)
  └── design-to-development     (text/design image → full-stack slice; independent of OpenSpec/worktrees)

Engineering workflow entry
  └── development-workflow      (mandatory loop unless user explicitly opts out)
        ├── Branch & worktree   → git-branch-worktree-convention
        ├── Commit format       → commit
        ├── Code red lines      → code-review-spec
        ├── API documentation   → rest-api-documentation
        └── Baseline files      → project-hygiene

Domain authorities (win inside their own domain)
  ├── Backend reliability       → backend-reliability-guidelines
  ├── Frontend interaction      → frontend-interaction-guidelines
  ├── Console UI structure      → console-ui-style
  ├── Production logging        → logging-boundaries
  ├── DDD design                → ddd
  └── Deployment decisions      → service-deployment (folder service-deploy/)
```

Rules:
1. Domain authorities own their domain's details — other skills reference rather than restate them.
2. An opt-out in `development-workflow` never relaxes domain skills unless the user explicitly opts out of those too.
3. No skill executes a real deployment, deletes remote branches, or touches secrets without explicit user authorization.

---

## Bilingual Documentation Convention

Every README in this repository follows one consistent convention:

- **`README.md` (at repository root and in every skill folder)** is the **default English version**.
- **`README.zh-CN.md`** is the **Simplified Chinese version**.
- Both files start with a language switcher linking to each other:
  `[English](./README.md) | [简体中文](./README.zh-CN.md)`.

All `SKILL.md` instruction files (and their bundled English documentation in `references/` and `scenarios/`) are written in English so skill prompts are portable across runtimes, while Chinese strings that serve as functional triggers, literal script outputs, or mandated output formats are preserved and documented.

---

## Language-Specific Behavioral Conventions

Translating skill instructions to English does **not** change the intentional runtime language behaviors these skills enforce:

| Skill | Language behavior preserved by design |
|---|---|
| `commit` | Commit subject and body are written in Chinese (`<emoji> <type>: <中文描述>`) |
| `git-branch-worktree-convention` | Task branch suffix uses Chinese descriptions (`--<task中文名>`) |
| `code-review-spec` | New or modified **code comments** must be written in Chinese; error `message` for users is Chinese in `backend-reliability-guidelines`/`logging-boundaries` |
| `task-closeout-audit` | Invoked only explicitly via `/task-closeout-audit`; final user-facing report is **always in Chinese** |
| `prodflow` | Newly generated operator docs/protocols/prompts use Chinese; the operator UI console copy is Chinese |
| `development-workflow` | Chinese opt-out phrases such as `不要 OpenSpec`, `不要分支`, `不要 workflow` are honored alongside English phrases |
| `context-handoff` | Chinese trigger phrases (`我要换会话`, `总结上下文`, etc.) trigger it directly; handoff labels render in the user's language |
| `blogcraft` | Generated articles, WeChat covers, and share copy default to Chinese; AI-tell checks target Chinese stock phrases |

---

## Installation

Each skill folder is self-contained. Copy or symlink the skill folders you need into your runtime's skills directory:

| Runtime | Typical global skills directory |
| --- | --- |
| Claude Code | `~/.claude/skills/` |
| Codex | `~/.codex/skills/` |
| Agent-skill-root environments | `~/.agents/skills/` |
| Project-only install | `<project>/.claude/skills/` (or platform equivalent) |

Example (POSIX):

```bash
SKILL_TARGET="$HOME/.claude/skills"
mkdir -p "$SKILL_TARGET"

# Copy a single skill (copy the whole folder so references/scripts/tests come along)
cp -R "./logging-boundaries" "$SKILL_TARGET/"

# Or symlink for local development (link service-deploy as service-deployment)
ln -s "$(pwd)/service-deploy" "$SKILL_TARGET/service-deployment"
```

Notes:
- Copy the **entire skill directory**, not just `SKILL.md` — many skills reference `references/`, `scenarios/`, or `scripts/` relative to their skill root.
- To install `design-to-development` together with all its required external skills (Superpowers `brainstorming`, TDD, verification, etc.), follow the AI-executable installation protocol in [`design-to-development/README.md`](./design-to-development/README.md).

---

## Testing

Run the bundled test suites with:

```bash
# prodflow Control Plane (Node >= 22.5; 88 tests)
npm test --prefix prodflow/references/control-plane

# prodflow orchestration README & entry tests
node --test prodflow/test/*.test.mjs

# project-context-sync (Python stdlib unittest)
python3 -m unittest discover -s project-context-sync/tests

# logging-boundaries doc contract test (requires rg)
bash logging-boundaries/tests/test-log-rotation-retention-contract.sh

# service-deploy contract tests (require rg and bash)
for t in service-deploy/tests/test-*.sh; do bash "$t"; done

# task-closeout-audit Git integration regression tests
bash task-closeout-audit/tests/test_audit_task_closeout.sh
```

---

## Directory Structure

```text
lvdaxianer-skills/
├── README.md                         # English repository overview (default)
├── README.zh-CN.md                   # 中文仓库说明
├── DEVELOPMENT_WORKFLOW_GUIDE.md     # Legacy Chinese workflow guide
├── apis/                             # API reference docs used by prodflow
│   ├── global-knowledge.md
│   └── rsi-context.md
├── prodflow/                         # Each of the 19 skill folders contains:
│   ├── SKILL.md                      #   English skill instructions + frontmatter
│   ├── README.md                     #   English skill README (default, links to zh-CN)
│   ├── README.zh-CN.md               #   中文 README（链接回英文 README）
│   └── ...                           #   references/ scenarios/ scripts/ tests/ ...
├── development-workflow/
├── code-review-spec/
├── ...                               # 19 skill directories total (listed above)
└── openspec/                         # OpenSpec specs and archived changes
```

---

## Contributing

When adding or updating skills in this repository:
1. Keep `SKILL.md` short (≤ 200 lines, ideally ~80–160 lines): put only triggers, non-negotiable red lines, a concise workflow summary, and a reference-loading table inline. Move detailed rules, long examples, tables, and step-by-step procedures into `references/*.md` (progressive disclosure — load references per stage/task) and link them from the skill's bilingual READMEs.
2. Write `SKILL.md` (frontmatter `description` and body) in English; preserve Chinese only where it is a functional trigger, literal runtime string, or explicit Chinese-output requirement.
3. Keep both READMEs present in the skill folder — `README.md` (English, default) and `README.zh-CN.md` (Chinese) — cross-linking each other at the top, and update both together.
4. Keep root `README.md` and `README.zh-CN.md` in sync with the skill table above.
5. Run the full test commands listed under [Testing](#testing) after any change to docs, scripts, or contract tests.
