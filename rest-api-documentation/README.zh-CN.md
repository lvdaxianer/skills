# rest-api-documentation

[English](./README.md) | [简体中文](./README.zh-CN.md)

编写、补全、统一与审查 **REST API 接口文档**的规范与工作流 —— 按业务模块组织文档，让调用方仅凭文档就能构造请求、处理响应并定位常见错误。

## 核心规范

- **按业务模块维护**：对外 Controller/API 文档统一放在项目根目录的 `apis/<module>.md` —— 每个业务模块一个 Markdown 文件（如 `apis/orders.md`），绝不一接口一文件。
- **覆盖范围表**：模块文档开头说明职责与范围，并提供 Controller/route → 文档章节的覆盖表，覆盖每个对外 Controller。归属不确定的标“待确认”并在交付前解决。
- **完整请求契约**：Method、完整 URL，路径参数、查询参数、表单参数、Request Header、Request Cookie、`requestBody` 分别列表说明（类型、必填、默认值、格式/范围/枚举、示例、业务含义）。不适用的类别明确写“不适用”。
- **完整响应契约**：按 HTTP 状态码列出成功与实际失败分支，包含业务错误码、响应 Header、响应 Cookie、字段表与调用方处理建议。
- **可运行示例**：与字段表一致的 `curl`、原始 HTTP、成功 JSON 与错误 JSON 示例，凭据一律用占位符。不猜测接口细节 —— 未知信息写“待确认”。
- **OpenAPI**：默认不生成 OpenAPI；用户明确要求时遵循 OpenAPI 格式，同时保留契约完整性。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 模块规则、5 步工作流与交付自检清单。
- [`references/api-document-template.md`](./references/api-document-template.md) — 可复制的模块 Markdown 模板（含完整字段表与 HTTP/curl 示例）。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/rest-api-documentation`），然后让 Agent 编写某模块接口文档或审查现有 API 文档。

## 相关 Skill

- [`development-workflow`](../development-workflow/README.md) — 对外 Controller 变更时的 API 文档门禁。
- [`backend-reliability-guidelines`](../backend-reliability-guidelines/README.md) — 文档中记录的后端错误契约与幂等规则。
- [`code-review-spec`](../code-review-spec/README.md) — `references/restful-api-design.md` 中的 RESTful 设计规范。
