# 日志归档与保留门禁设计

## 目标

为 `logging-boundaries` 增加可执行的日志文件生命周期门禁：INFO/WARN/ERROR
分流、按自然日切分、每日 ZIP 归档、定时清理和可配置保留天数，并保持现有
traceId、脱敏、DEBUG 热开和降噪规则。

## 设计摘要

- INFO 文件接收 INFO、WARN、ERROR；ERROR 文件只接收 ERROR。
- 每日归档定时器在新自然日处理上一日已关闭文件，生成 `yyyyMMdd.zip`。
- 归档采用临时文件、校验、原子重命名和幂等处理；失败保留原始日志并重试。
- 每日清理定时器在归档成功后按 `logging.archive.retention-days` 清理，值为 N 时保留最近 N 个自然日。
- 活动文件、临时文件、无效名称和未确认归档的原始日志不得删除。
- 多实例部署必须使用分布式锁、单实例调度或等价机制。

## 范围

只更新日志治理 Skill 文档和 OpenSpec 契约，不实现具体应用的 Logback、zap、
structlog 或 pino 配置。各运行时项目按该契约实现自己的日志框架和定时器。

## 验证

使用文档契约测试、OpenSpec 严格校验、链接检查、关键词冲突检查及全量 diff 审查。
