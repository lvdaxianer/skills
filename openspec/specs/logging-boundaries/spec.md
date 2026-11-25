# logging-boundaries Specification

## Purpose
统一生产业务日志的 traceId 关联和定时任务输出边界，让跨服务调用可以按同一个 traceId 检索，同时避免正常定时任务持续产生无诊断价值的日志噪声。

## Requirements

### Requirement: 业务日志必须关联有效 trace context

业务入口在输出业务日志前 MUST 建立有效 trace context；有上游上下文时透传，没有上游上下文时由链路起点生成 `traceId`。系统级启动、框架初始化、健康检查等日志可以豁免。

#### Scenario: HTTP 请求缺少上游 traceId
- **WHEN** HTTP 请求没有携带有效的 trace context
- **THEN** 请求入口生成新的 `traceId`，后续业务日志和响应关联该 ID

#### Scenario: 定时任务作为链路起点
- **WHEN** 定时任务开始执行且没有入站请求
- **THEN** 任务上下文生成本次执行的 `traceId`，但不因生成 ID 而强制输出正常成功日志

### Requirement: traceId 必须贯穿跨服务调用链

HTTP、MQ、RPC 及其派生异步调用 MUST 传播当前链路的 `traceId`；每个参与服务的关键业务日志 MUST 能使用该 ID 关联，日志平台按 `traceId` 查询时应能获得已产生的跨服务日志。

#### Scenario: 服务调用下游服务
- **WHEN** 服务 A 使用 `traceId=abc` 调用服务 B
- **THEN** 服务 B 接收并绑定同一个 traceId，服务 A 与服务 B 的关键业务日志可按 `abc` 查询

#### Scenario: 异步任务继承链路
- **WHEN** 请求派生异步任务
- **THEN** 异步任务继承父链路 traceId，执行结束后清理上下文，避免线程复用串链

### Requirement: 定时任务正常执行默认静默

定时任务正常成功且没有诊断条件时 MUST NOT 固定输出 INFO 级别的开始、结束或逐步进度日志；吞吐、耗时、成功率等高频数值 MUST 使用 Metrics 表达。

#### Scenario: 普通定时任务成功
- **WHEN** 定时任务成功完成且未开启诊断、未发生状态变化或告警条件
- **THEN** 不输出固定的成功开始/结束业务日志，相关统计通过 Metrics 记录

#### Scenario: 批处理循环执行
- **WHEN** 定时任务循环处理多条数据
- **THEN** 不逐条输出业务日志，改用批次汇总、有限失败采样或受控进度心跳

### Requirement: 定时任务仅在特定条件下输出

定时任务 MUST 在失败、超时、失败率超阈值、重要状态变化或人工诊断开关开启时输出相应日志，并为这些日志绑定本次执行的 traceId；诊断日志 MUST 可按任务范围、时间窗口或采样上限控制。

#### Scenario: 定时任务失败
- **WHEN** 任务发生未预期异常或整体失败
- **THEN** 输出带 traceId 和完整异常堆栈的 ERROR 日志

#### Scenario: 任务满足告警条件
- **WHEN** 失败率、耗时或业务状态达到预设阈值
- **THEN** 输出有限的 WARN/ERROR 摘要，带任务标识、执行标识、traceId 和安全上下文

#### Scenario: 人工诊断指定一次任务
- **WHEN** 运维在任务执行前指定诊断 traceId 或开启目标任务的临时诊断开关
- **THEN** 本次任务及其下游调用输出受控关键日志，并可按该 traceId 检索完整已产生日志

### Requirement: 日志不存在时不得声称可追溯

日志治理 MUST 明确：traceId 只能关联已经产生的日志，不能在任务完成后补回此前被静默抑制的日志；需要完整排障时 MUST 在执行前开启诊断或采样策略。

#### Scenario: 事后查询普通静默任务
- **WHEN** 普通定时任务已成功完成且执行期间没有产生业务日志
- **THEN** 按该任务 traceId 查询不到被抑制的过程日志，系统应依赖任务执行记录和 Metrics 提供结果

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
