# 日志归档与保留门禁实施计划

## 文件责任

- `logging-boundaries/references/log-rotation-retention.md`：唯一的归档、分流、定时器和保留策略参考规范。
- `logging-boundaries/SKILL.md`：总入口，声明该门禁为生产日志的强制要求。
- `logging-boundaries/references/decision-matrix.md`：增加文件分流和维护任务的速查规则。
- `logging-boundaries/references/anti-patterns.md`：增加归档、清理和误删反模式。
- `logging-boundaries/scenarios/scheduled-job.md`：增加归档/清理定时任务契约与检查清单。
- `logging-boundaries/tests/test-log-rotation-retention-contract.sh`：以文档契约测试验证关键要求和交叉引用。
- `openspec/changes/log-rotation-retention-gate/`：需求、设计、规格和任务状态事实源。

## 任务

1. 新增并校验归档参考规范，补齐级别分流、自然日、ZIP、两个定时器、失败保护、锁和保留天数；聚焦检查先 RED 后 GREEN。
2. 将总则、矩阵、反模式和定时任务场景同步到参考规范，并完成交叉引用与旧规则冲突检查。
3. 新增文档契约测试；先用测试暴露总入口缺口（RED），再补齐保留天数显式规则并运行 GREEN。
4. 运行 OpenSpec 严格校验、shell 语法、文档链接和全量一致性检查。
5. 按日志领域五条铁律、`code-review-spec` 和计划一致性执行最终审查，修复问题后重跑验证。
6. 完成任务审计、更新 OpenSpec 勾选项、提交并合并回 `master`，最后归档 OpenSpec。

## 验收标准

- INFO/WARN/ERROR 分流及 DEBUG 边界明确。
- 每日归档定时器必需存在，产出严格 `yyyyMMdd.zip`。
- 每日清理定时器必需存在，保留天数配置和删除公式明确。
- 失败不误删、归档幂等、原子落盘、活动文件保护和多实例锁均有文档证据。
- 所有相关文档互相引用且无旧规则冲突，OpenSpec 与契约测试通过。
