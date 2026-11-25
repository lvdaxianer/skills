# Spec Delta

## ADDED Requirements

### Requirement: 日志文件必须按级别分流并按自然日切分

生产日志 MUST 将 INFO、WARN、ERROR 写入 INFO 视角文件，将 ERROR 单独写入 ERROR
视角文件；ERROR 事件允许同时出现在两个文件。日志文件 MUST 按配置时区的自然日
切分，业务日志仍 MUST 保留有效 trace context 和全局脱敏边界。DEBUG 默认不进入
INFO/ERROR 归档流，临时诊断 MUST 继续受热开、限量和脱敏规则控制。

#### Scenario: 业务日志写入分流文件

- **WHEN** 应用产生 INFO、WARN 或 ERROR 事件
- **THEN** 事件写入当天的 INFO 文件；其中 ERROR 事件同时写入当天的 ERROR 文件

#### Scenario: 自然日切换

- **WHEN** 日志时区进入下一个自然日
- **THEN** 新事件写入新日期文件，上一日文件进入可归档状态，不能继续混写

### Requirement: 系统 MUST 通过定时器归档每日日志

系统 MUST 提供受控的每日归档定时器，在新自然日处理上一日已关闭的 INFO 和 ERROR
文件，生成严格命名为 `yyyyMMdd.zip` 的归档包。归档包 MUST 同时包含该日期的
INFO 和 ERROR 日志；归档 MUST 使用临时文件、完成写入和校验后再原子提交，并且
必须幂等。归档失败 MUST 保留原始日志并输出带完整 stack 的 ERROR，供下一轮重试。

#### Scenario: 每日归档成功

- **WHEN** 归档定时器处理日期 `20261124` 的已关闭日志文件
- **THEN** 生成 `20261124.zip`，包内包含该日 INFO 和 ERROR 日志，临时文件不作为最终归档

#### Scenario: 归档失败

- **WHEN** ZIP 写入、校验或原子提交失败
- **THEN** 保留原始日志和失败现场，输出带 trace context 的 ERROR + stack，下一轮允许重试

#### Scenario: 重复执行归档

- **WHEN** 同一日期的归档定时器重复执行
- **THEN** 已完成的归档不被破坏或重复生成，任务安全结束并记录可观测摘要

### Requirement: 系统 MUST 通过定时器按保留天数清理

系统 MUST 提供每日清理定时器，并在归档成功后按 `logging.archive.retention-days`
执行清理。该配置 MUST 是大于等于 1 的整数；值为 N 时保留最近 N 个自然日，
删除日期早于 `today - (N - 1)` 的严格 `yyyyMMdd.zip` 归档。清理 MAY 删除已确认
归档的旧原始日志，但 MUST 保护活动日文件、未完成归档、无效日期文件名和未确认
归档的原始文件。多实例部署 MUST 使用锁或单实例调度避免并发清理。

#### Scenario: 清理超期归档

- **WHEN** 当前日期为 `20261125` 且 `retention-days=7`
- **THEN** 保留 `20261119.zip` 至最新归档，删除更早且已校验的日期归档

#### Scenario: 清理保护活动和未归档文件

- **WHEN** 清理目录中存在当天活动日志、临时 ZIP、无效日期名称或无对应成功归档的原始日志
- **THEN** 清理定时器不得删除这些文件，并输出受控告警或错误摘要

#### Scenario: 多实例维护任务

- **WHEN** 同一服务的多个实例同时触发归档或清理定时器
- **THEN** 只有持有维护锁或被选为调度者的实例执行写入/删除，其余实例安全跳过
