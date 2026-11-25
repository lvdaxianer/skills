# Proposal

## Why

现有日志治理规则定义了日志级别、traceId、脱敏和降噪边界，但没有规定
INFO/ERROR 文件分流、每日归档、压缩包命名、定时清理和保留天数。缺少这些
门禁会导致日志目录无限增长、错误日志难以独立检索，并让不同项目自行实现
不一致的轮转与删除策略。

## What Changes

- 为生产日志增加强制的 INFO/ERROR 文件分流契约：INFO 文件包含 INFO、WARN、ERROR；ERROR 文件只包含 ERROR。
- 规定日志按自然日切分，并由定时器将上一自然日的两类日志归档为 `yyyyMMdd.zip`。
- 规定独立的定时清理流程，按可配置的保留天数删除过期归档和已确认归档的原始日志。
- 增加归档失败保护、幂等、原子落盘、活动日志保护和多实例调度锁规则。
- 同步日志总则、定时任务场景、决策矩阵和反模式清单，并提供跨语言定时器实现契约。

## Capabilities

### New Capabilities

无。

### Modified Capabilities

- `logging-boundaries`: 增加日志文件分流、按天归档、定时清理和保留策略要求。

## Impact

- 影响 `logging-boundaries/SKILL.md` 及其 `references/`、`scenarios/` 文档。
- 影响 `openspec/specs/logging-boundaries/spec.md` 的生产日志行为契约。
- 不修改具体业务运行时代码、公共 API 或第三方依赖；项目使用者必须按新契约在其运行时配置日志框架和定时器。
