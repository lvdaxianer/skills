# lvdaxianer-skills

[English](./README.md) | [简体中文](./README.zh-CN.md)

> 一套面向 Claude Code、Codex 及其他兼容 Agent 运行时的工程规范 Skill 集合 —— 覆盖开发流程、产品到交付总控、代码审查、提交与分支约定、前后端可靠性、REST API 文档、生产日志、DDD、项目上下文与仓库卫生、控制台 UI 风格、部署会话/任务收尾以及技术文章写作与发布。所有 Skill 之间**互不冲突、互相引用**，并明确各领域权威归属。

## 目录

- [是什么](#是什么)
- [Skill 一览（共 19 个）](#skill-一览共-19-个)
- [关系与领域权威](#关系与领域权威)
- [双语文档约定](#双语文档约定)
- [保留的语言行为约定](#保留的语言行为约定)
- [安装](#安装)
- [测试](#测试)
- [目录结构](#目录结构)
- [贡献规范](#贡献规范)

---

## 是什么

每个 Skill 子目录都是一个可独立安装的 Skill，包含 `SKILL.md` 入口文件（带 frontmatter `name` 和 `description`）、可选的 `references/`、`scenarios/`、`scripts/`、`tests/`、`evals/`，以及**两份互相引用的 README**。设计哲学是**“硬红线 + 深化引用 + 单一领域权威”**：

- **硬红线**：字面可判定的规则（方法 ≤ 20 行、注释占比 ≥ 40%、禁止写死 `@author`、日志带 trace context 和业务标识等）。
- **深化引用**：跨领域细节只在权威 Skill 及其 `references/` 中定义，其他 Skill 显式引用而不复述出不一致的副本。
- **冲突处理**：规则冲突时由对应领域的权威 Skill 裁决（见各 `SKILL.md`/`spec.md` 的元规则）。

---

## Skill 一览（共 19 个）

| # | Skill（目录 → frontmatter `name`） | 定位与能力 | 典型触发场景 |
|---|---|---|---|
| 1 | [`prodflow`](./prodflow/README.md)（`prodflow`） | **产品到交付总控**：入口分流、按需 PRD（主 Worker + 2 个独立复检 Worker）、控制平面预检、RSI 上下文快照/注入/使用回传、证据门禁、可选部署 | 需求到交付全链路、多 Worker PRD 门禁、RSI 知识治理 |
| 2 | [`development-workflow`](./development-workflow/README.md)（`development-workflow`） | **严格开发循环**：头脑风暴 → 确认计划 → 集成分支/worktree → OpenSpec → TDD RED/GREEN → API 文档门禁 → 审计/review → 逐任务提交合并；支持中英文显式退出短语 | 代码、测试、文档、配置、重构任务的全流程执行 |
| 3 | [`design-to-development`](./design-to-development/README.md)（`design-to-development`） | 文字需求**或**设计图 → 固定 Vue 3 + Vite + TS + SCSS + Tailwind + Pinia 与 Java 21 + Spring Boot + H2 + MyBatis-Plus 全栈切片（其 README 内含供 AI 执行的安装协议） | 文字/设计图生成原型、产品功能切片、接后端的高保真页面 |
| 4 | [`git-branch-worktree-convention`](./git-branch-worktree-convention/README.md)（`git-branch-worktree-convention`） | 确认的集成分支、`features/✅...--中文名` / `fixes/✅...` 命名、`SOURCE_BRANCH` 可追溯、回合合并、原 checkout 保护 | 创建任务分支/worktree、合并已完成任务 |
| 5 | [`commit`](./commit/README.md)（`commit`） | 中文 Conventional Commit + type emoji 前缀 + 非空 body/footer、HEREDOC 写法、OpenSpec 追溯 footer | 创建提交、生成提交信息（`/commit`） |
| 6 | [`code-review-spec`](./code-review-spec/README.md)（`code-review-spec`） | 语言无关代码红线、复杂度上限、注释规范、JSDoc 多行规则、Java 线程池规范、RESTful 设计、13.x 审查清单 + Claude Code `PostToolUse` 自动审查 Hook | 代码修改/审查、PR 审查、`/code-review-spec`、自动审查 Hook |
| 7 | [`backend-reliability-guidelines`](./backend-reliability-guidelines/README.md)（`backend-reliability-guidelines`） | 后端可靠性：幂等、事务、并发、迁移、校验、稳定错误契约、优雅停机与健康检查、过载保护等运行时生命周期 | 后端 API、Service、Job、队列、Webhook、迁移、配置变更 |
| 8 | [`frontend-interaction-guidelines`](./frontend-interaction-guidelines/README.md)（`frontend-interaction-guidelines`） | 前端交互行为：防重复触发、乐观更新回滚、loading/empty/error/权限状态、异步生命周期、列表刷新防闪烁 | Web/移动端页面、表单、弹窗、列表、编辑器、工作流 |
| 9 | [`console-ui-style`](./console-ui-style/README.md)（`console-ui-style`） | 控制台 UI 风格：窄侧栏 + 浮出子菜单、紧凑列表、右侧抽屉、NProgress、左右分栏登录页、OKLCH 色板推导、强制多语言、Floor/Reflex/Finish 门禁 | 后台/控制台布局、导航、列表/详情、登录页、主题色板 |
| 10 | [`logging-boundaries`](./logging-boundaries/README.md)（`logging-boundaries`） | 生产日志纪律：5 条铁律、级别决策矩阵、脱敏、MDC/trace 透传、每日 `yyyyMMdd.zip` 归档与保留门禁、场景细则 | 后端日志、traceId/MDC、`log.info/warn/error/debug`、日志轮转 |
| 11 | [`ddd`](./ddd/README.md)（`ddd`） | DDD 战略/战术设计：限界上下文、Entity/VO/Aggregate/Domain Event/Repository/Factory、分层架构与反模式 | 领域建模、聚合边界、CQRS、事件溯源 |
| 12 | [`rest-api-documentation`](./rest-api-documentation/README.md)（`rest-api-documentation`） | 按业务模块维护 `apis/<module>.md`，完整覆盖请求/响应/Header/Cookie/错误表与可运行 curl/HTTP 示例 | 编写或审查 REST API 文档；修改对外 Controller |
| 13 | [`project-hygiene`](./project-hygiene/README.md)（`project-hygiene`） | 检测驱动 + 托管块幂等维护 `.gitignore`、`.gitattributes`、`.editorconfig`、`.env.example`，含密钥泄漏检查 | 项目初始化、构建清单变化、新产物/工具目录、CRLF、新环境变量 |
| 14 | [`project-context-sync`](./project-context-sync/README.md)（`project-context-sync`） | 以 `.project-context/` 为事实源，幂等同步到 `.claude` / `AGENTS.md` 等文件的 `PROJECT-CONTEXT:managed` 托管块（自带确定性 Python CLI） | 初始化项目上下文、记录项目约定、clone 后恢复 Agent 配置 |
| 15 | [`context-handoff`](./context-handoff/README.md)（`context-handoff`） | 单一代码块可直接复制的会话交接包（标准/简洁/完整三档），强制脱敏并显式标注缺失字段 | 换会话、“总结上下文”、`我要换会话` 等、`/context-handoff` |
| 16 | [`service-deploy`](./service-deploy/README.md)（**`service-deployment`**） | Linux/VM、Docker、已有 K8s 部署契约：9 入口 `service_root/bin`、`lib` 选择器、不可变 release、三层 preflight、客户持久化确认、Dockerfile 与 Nginx 标准 | 服务部署/升级/回滚/重启、交付包、现场部署手册 |
| 17 | [`task-closeout-audit`](./task-closeout-audit/README.md)（`task-closeout-audit`） | 脚本审计任务分支与 worktree，安全时自动整合待整合内容并清理无遗留资源；**给用户的回答始终为中文**。仅限显式 `/task-closeout-audit` 调用 | 仅显式调用 `/task-closeout-audit` |
| 18 | [`knowledge-notes`](./knowledge-notes/README.md)（`knowledge-notes`） | 把项目 Markdown/文本笔记当可导航知识系统维护：角色、故事线、语义互链、主题对比、Mermaid/配图治理 | 整理项目笔记、知识库治理、建立笔记间关联 |
| 19 | [`blogcraft`](./blogcraft/README.md)（`blogcraft`） | 技术文章流水线：观点与取舍大纲、写作水平规则、archify 配图、封面模板、jsDelivr 图床、公众号外链适配、自检脚本；默认产出中文文章 | 写技术博客/文章、修改润色、架构拆解、公众号推文 |

> **命名提示**：目录 `service-deploy/` 的 frontmatter `name` 为 `service-deployment`，文档中也称 `service-deployment`。安装到 `~/.claude/skills/` 时建议将目标目录命名为 `service-deployment`，使目录名与 Skill 名一致。

---

## 关系与领域权威

```text
编排层
  ├── prodflow                  （产品需求 → PRD 门禁 → 开发 → 验证 → 可选部署）
  └── design-to-development     （文字/设计图 → 全栈切片；独立于 OpenSpec/worktree）

工程开发流程入口
  └── development-workflow      （默认强制，除非用户显式退出）
        ├── 分支与 worktree     → git-branch-worktree-convention
        ├── 提交格式           → commit
        ├── 代码红线           → code-review-spec
        ├── API 文档           → rest-api-documentation
        └── 基线文件           → project-hygiene

领域权威（在各自领域内优先）
  ├── 后端可靠性               → backend-reliability-guidelines
  ├── 前端交互                 → frontend-interaction-guidelines
  ├── 控制台 UI 结构           → console-ui-style
  ├── 生产日志                 → logging-boundaries
  ├── DDD 设计                 → ddd
  └── 部署决策                 → service-deployment（目录 service-deploy/）
```

规则：
1. 各领域权威 Skill 负责其领域细则，其他 Skill 只做引用、不复述冲突版本。
2. `development-workflow` 的流程退出项不会自动放宽领域 Skill —— 除非用户明确点名退出该领域 Skill。
3. 未经用户明确授权，任何 Skill 都不得执行真实部署、删除远程分支或读取/暴露密钥。

---

## 双语文档约定

仓库内所有 README 统一遵循以下约定：

- **仓库根目录与每个 Skill 文件夹下的 `README.md`** 都是**默认英文版**。
- **`README.zh-CN.md`** 是**简体中文版本**。
- 两份文件顶部都有互相引用的语言切换链接：
  `[English](./README.md) | [简体中文](./README.zh-CN.md)`。

所有 `SKILL.md` 指令文件及其随附的英文 `references/`、`scenarios/` 文档均用英文编写，保证跨运行时可移植；其中属于功能性触发词、脚本原样输出或强制中文输出格式的字符串会被保留并在文档中说明。

---

## 保留的语言行为约定

把 Skill 说明文档翻成英文，**不会**改变这些 Skill 有意设计的运行时语言行为：

| Skill | 按设计保留的语言行为 |
|---|---|
| `commit` | 提交标题与正文使用中文（`<emoji> <type>: <中文描述>`） |
| `git-branch-worktree-convention` | 任务分支后缀使用中文描述（`--<task中文名>`） |
| `code-review-spec` | 新增或修改的**代码注释**必须用中文编写；`backend-reliability-guidelines`/`logging-boundaries` 中面向用户的错误 `message` 为中文 |
| `task-closeout-audit` | 仅限 `/task-closeout-audit` 显式调用；面向用户的最终报告**始终用中文** |
| `prodflow` | 新生成的现场操作文档、协议和操作提示使用中文；控制台操作界面文案为中文 |
| `development-workflow` | `不要 OpenSpec`、`不要分支`、`不要 workflow` 等中文退出短语与英文短语同样有效 |
| `context-handoff` | `我要换会话`、`总结上下文` 等中文触发词直接触发；交接模板标签按用户语言渲染 |
| `blogcraft` | 产出的文章正文、公众号封面与分享文案默认中文；去 AI 腔检查面向中文套话 |

---

## 安装

每个 Skill 文件夹都是自包含的。把你需要的 Skill 目录复制或软链接到运行时对应的 skills 目录即可：

| 运行时 | 常见全局 skills 目录 |
| --- | --- |
| Claude Code | `~/.claude/skills/` |
| Codex | `~/.codex/skills/` |
| 使用 Agent skill root 的环境 | `~/.agents/skills/` |
| 仅安装到项目 | `<project>/.claude/skills/`（或对应平台项目级目录） |

示例（POSIX）：

```bash
SKILL_TARGET="$HOME/.claude/skills"
mkdir -p "$SKILL_TARGET"

# 复制单个 Skill（复制整个目录，让 references/scripts/tests 一并带上）
cp -R "./logging-boundaries" "$SKILL_TARGET/"

# 或在本地开发时使用软链接（把 service-deploy 链接为 service-deployment）
ln -s "$(pwd)/service-deploy" "$SKILL_TARGET/service-deployment"
```

注意事项：
- 请复制**整个 Skill 目录**而不只是 `SKILL.md` —— 许多 Skill 会相对自身根目录读取 `references/`、`scenarios/` 或 `scripts/`。
- 若需把 `design-to-development` 连同外部必需依赖（Superpowers `brainstorming`、TDD、verification 等）一并安装，请按 [`design-to-development/README.md`](./design-to-development/README.md) 中的安装协议执行。

---

## 测试

运行随附测试套件的命令如下：

```bash
# prodflow 控制平面（要求 Node >= 22.5；88 个测试）
npm test --prefix prodflow/references/control-plane

# prodflow 编排 README 与入口测试
node --test prodflow/test/*.test.mjs

# project-context-sync（Python 标准库 unittest）
python3 -m unittest discover -s project-context-sync/tests

# logging-boundaries 文档契约测试（需要 rg）
bash logging-boundaries/tests/test-log-rotation-retention-contract.sh

# service-deploy 契约测试（需要 rg 和 bash）
for t in service-deploy/tests/test-*.sh; do bash "$t"; done

# task-closeout-audit Git 集成回归测试
bash task-closeout-audit/tests/test_audit_task_closeout.sh
```

---

## 目录结构

```text
lvdaxianer-skills/
├── README.md                         # 英文仓库总说明（默认）
├── README.zh-CN.md                   # 中文仓库总说明
├── DEVELOPMENT_WORKFLOW_GUIDE.md     # 历史中文工作流指南
├── apis/                             # prodflow 引用的 API 参考文档
│   ├── global-knowledge.md
│   └── rsi-context.md
├── prodflow/                         # 每个 Skill 目录均包含：
│   ├── SKILL.md                      #   英文 Skill 指令 + frontmatter
│   ├── README.md                     #   英文 README（默认，链接到中文版）
│   ├── README.zh-CN.md               #   中文 README（链接回英文版）
│   └── ...                           #   references/ scenarios/ scripts/ tests/ ...
├── development-workflow/
├── code-review-spec/
├── ...                               # 共 19 个 Skill 目录（见上方一览表）
└── openspec/                         # OpenSpec 规格与已归档变更
```

---

## 贡献规范

新增或修改本仓库中的 Skill 时请遵守：
1. `SKILL.md` 必须精简（≤ 200 行，建议约 80–160 行）：只内联触发条件、不可违反红线、流程摘要与 reference 加载表。详细规则、长示例、复杂表格与分步操作放入 `references/*.md`（按需渐进加载），并在该 Skill 的双语 README 中列出。
2. `SKILL.md`（frontmatter `description` 与正文）用英文编写；仅在功能性触发词、运行时原样字符串或显式中文输出要求处保留中文。
3. 每个 Skill 文件夹同时维护 `README.md`（英文默认）与 `README.zh-CN.md`（中文），两份文件顶部互相链接，内容同步更新。
4. 同步更新根目录 `README.md` 与 `README.zh-CN.md` 的 Skill 清单。
5. 修改文档、脚本或契约测试后，运行 [测试](#测试) 一节列出的完整测试命令。
