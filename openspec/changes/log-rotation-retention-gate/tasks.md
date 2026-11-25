# Tasks

## 1. 建立日志归档与保留契约

- [x] 1.1 新增归档参考规范，定义 INFO/ERROR 分流、自然日切分、`yyyyMMdd.zip` 包结构、归档定时器、清理定时器、保留天数和多实例安全边界
  - 任务边界：只负责新增 `logging-boundaries/references/log-rotation-retention.md`，不修改其他治理文档或业务运行时代码。
  - 执行代理：主代理直接执行。回退原因：本任务只有一个独立文档文件，委派无法形成安全的并行写入边界，增加合并与复核成本。
  - 重点验证：文档存在且覆盖分流、日切、归档定时器、清理定时器、ZIP 命名、保留天数、失败保护和多实例锁。
  - 扩展验证：`openspec validate log-rotation-retention-gate --strict`、全量文档链接检查和日志领域审查。
  - 交付证据：参考规范文件、聚焦检查输出、OpenSpec strict 校验输出和任务审计记录。
- [x] 1.2 更新 `logging-boundaries/SKILL.md`、`references/decision-matrix.md`、`references/anti-patterns.md` 和 `scenarios/scheduled-job.md`，使入口、矩阵、反模式和定时任务示例一致
  - 任务边界：只修改上述四份日志治理文档和当前任务清单，不修改归档参考规范、业务运行时代码或 OpenSpec 规格。
  - 执行代理：主代理直接执行。回退原因：四份文档共享同一组术语和交叉引用，拆分并行写入会增加语义冲突，单写入者更易保持一致。
  - 重点验证：四份文档都引用归档参考规范，并覆盖分流、按天归档、归档定时器、清理定时器、保留天数和失败保护。
  - 扩展验证：链接检查、旧规则冲突检索、`openspec validate log-rotation-retention-gate --strict` 和全量文档审查。
  - 交付证据：四份同步后的文档、关键词/链接检查输出和任务审计记录。

## 2. 验证与审查

- [x] 2.1 新增文档契约测试并完成 RED/GREEN、OpenSpec 严格校验、链接/关键词一致性检查
  - 任务边界：只新增 `logging-boundaries/tests/test-log-rotation-retention-contract.sh`，并修复测试暴露的日志门禁文档缺口；不修改业务运行时代码或改变已批准的行为契约。
  - 执行代理：主代理直接执行。回退原因：测试需要集中读取同一组 Markdown 文档，单一写入者可保证断言与规范同步。
  - 重点验证：契约测试先在缺口存在时 RED，再在补齐后 GREEN；覆盖分流、日切、ZIP、两个定时器、保留天数、失败保护、路径安全和锁。
  - 扩展验证：OpenSpec strict、shell 语法、全量文档一致性和链接目标检查。
  - 交付证据：可执行测试脚本、RED/GREEN 输出、修复后的文档和任务审计记录。
- [x] 2.2 完成计划一致性审计、`code-review-spec`、`logging-boundaries` 领域审查和任务审计，修复发现的问题
  - 任务边界：审查本 change 的全部 diff、OpenSpec 要求、四份治理入口、归档参考规范和契约测试；只修复审查发现的问题并记录最终审计，不扩展功能范围。
  - 执行代理：主代理直接执行。回退原因：最终审查需要统一比对完整变更和跨文件一致性，拆分会削弱单一事实源审查。
  - 重点验证：契约测试、OpenSpec strict、任务完成度、链接/关键词一致性、日志五条铁律和计划实现一致性。
  - 扩展验证：完整 diff、Git 状态、staged 秘密/产物检查和归档前状态检查。
  - 交付证据：最终审计报告、完整验证输出和 clean task commit。
