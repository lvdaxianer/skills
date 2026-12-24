# code-review-spec

[English](./README.md) | [简体中文](./README.zh-CN.md)

语言无关的**代码级红线与审查清单**，覆盖 Java、Python、Go、TypeScript、Vue 等语言。本 README 同时说明如何配置 Claude Code `PostToolUse` Hook，在 `Edit`/`Write` 后自动触发代码审查。

## 强制规范要点

- **注释与文档**：方法/类/if-else 分支注释、JSDoc 严格多行格式、注释占比约 60%（40%–60% 可接受，最低不低于 40%）、`@author` 解析顺序（用户指定 → 默认 `lvdaxianer@yeah.net` → 项目既有约定 → git 配置 → 提问确认，禁止写死）。按 `SKILL.md` 第 5 条，新增或修改的代码注释必须使用中文。
- **规模与复杂度**：方法 ≤ 20 行，类/文件 ≤ 350 行，Controller ≤ 100 行，Service ≤ 300 行，圈复杂度 ≤ 10。4+ 个相等判断 if 分支必须用策略模式替代。
- **数据与安全**：禁止直接返回 `null`（用 `Optional` / `T | undefined` / `T | None` 等），参数数量限制（1–3 直接传、4–5 配置对象、6+ 必须重构），重复代码提取（相同 ≥3 处 / 相似 ≥2 处），禁止魔法数字/字符串（用常量或枚举），集合指定初始容量（考虑 `loadFactor`），循环内禁止 `+` 拼字符串，`equals`/`hashCode` 成对重写，无未使用 import 与变量。
- **循环与线程（Java）**：批量场景用批量 API 代替逐条 for 循环；循环内禁止直接调远程服务/DB（经 `backend-reliability-guidelines` 判定豁免除外）；自定义有命名线程池按业务隔离，配置有界队列、拒绝策略和阻塞远程调用超时。
- **日志、异常、数据库与 REST**：统一请求入口 INFO 审计日志（Controller 不重复记录），第三方/服务间调用正常走 DEBUG、慢/失败/超时走 WARN 并脱敏，OAuth2 认证退出分支打 WARN，业务标识 + 占位符日志，捕获具体异常（全局兜底异常层豁免但须转稳定错误契约），参数化 SQL 带 `LIMIT`，RESTful 路径/方法/参数位置规范。
- **范围与冲突处理**：有 git 时审查 `git diff`（先确认范围）。各领域冲突交给权威 Skill（`backend-reliability-guidelines`、`frontend-interaction-guidelines`、`logging-boundaries`、`ddd`）裁决。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 11 条核心审查规则与入口说明。
- [`spec.md`](./spec.md) — 完整规范、复杂度表、13.x 检查清单与审查报告模板。
- [`references/`](./references/) — 23 个按主题拆分的代码示例文件（由 `spec.md` 链接）。

## 通过 Claude Code Hook 自动触发

配置 `PostToolUse` Hook，在 `Edit` 或 `Write` 后**自动触发**代码审查：

| 触发工具 | 时机 |
|---------|------|
| `Edit` | 修改代码文件后 |
| `Write` | 写入新文件后 |

### 1. 配置文件

在 `~/.claude/settings.json` 中添加：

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

### 2. 配置项说明

| 配置项 | 说明 |
|-------|------|
| `matcher` | 匹配工具名，支持正则，如 `Edit\|Write` |
| `type: agent` | 使用 Agent 执行审查 |
| `prompt` | 发送给 Agent 的审查提示词 |
| `timeout` | 超时时间（秒） |
| `statusMessage` | 状态栏显示文本 |

### 3. Skill 安装位置

将本目录放到：

```text
~/.claude/skills/code-review-spec/SKILL.md
```

目录结构：

```text
~/.claude/
├── settings.json          # 全局配置（包含 hook）
└── skills/
    └── code-review-spec/
        ├── SKILL.md
        ├── spec.md
        └── references/
```

### 工作流程

```text
1. 用户编辑代码 (Edit/Write)
         ↓
2. PostToolUse Hook 触发
         ↓
3. Agent 执行 code-review-spec skill
         ↓
4. 审查代码并报告问题
         ↓
5. 如有 CRITICAL 严重问题，自动修复
```

### 验证配置

1. 校验 JSON：`jq empty ~/.claude/settings.json && echo "JSON 有效"`
2. 在 Claude Code 中执行 `/hooks` 重新加载，或重启 Claude Code。
3. 编辑任意代码文件，确认审查被触发。

### 常见问题

- **Hook 没触发？** 检查 `settings.json` JSON 语法、运行 `/hooks` 确认已加载、重启 Claude Code。
- **如何禁用自动触发？** 删除 `~/.claude/settings.json` 中的 `hooks` 配置项。
- **如何限制只审查特定文件类型？** 修改 `prompt` 中的文件类型限制（默认覆盖 `.java`、`.ts`、`.tsx`、`.js`、`.py`、`.go`、`.vue`、`.sql`）。
- **权限不足？** 确认 `permissions.allow` 包含 `Skill(code-review-spec)` 和 `Read`。

## 相关 Skill

- [`backend-reliability-guidelines`](../backend-reliability-guidelines/README.md) — 后端可靠性权威 Skill。
- [`logging-boundaries`](../logging-boundaries/README.md) — 生产日志治理权威 Skill。
- [`rest-api-documentation`](../rest-api-documentation/README.md) — REST API 文档契约规范。
