# 场景：定时任务 / 批处理

> `@Scheduled`、Quartz、XXL-Job、Airflow DAG、批处理脚本共用同一套日志规则。

---

## 独有规则

1. **默认静默**：正常成功执行不固定输出开始/结束 INFO；任务结果由 Metrics 和执行记录承载
2. **循环内绝对禁止逐条业务 log**：改用**汇总日志 + 失败采样**；按时间或百分比收敛的进度心跳除外
3. **长任务按条件心跳**：> 1 分钟的任务仅在诊断开启或达到超时/异常条件时按时间或百分比输出进度
4. **任务开始必须建立本次执行的 traceId**：有受控诊断上下文时校验并复用，没有上游时生成
5. **特定条件才输出**：失败、超时、状态变化、失败率超阈值或人工诊断时才输出日志
6. **单条失败 WARN 收敛**，**整体失败率超阈值 ERROR**
7. **日志生命周期维护必须使用定时器**：每日归档定时器负责将上一自然日已关闭的
   `info`/`error` 文件压缩为 `yyyyMMdd.zip`；每日清理定时器在归档成功后按
   `logging.archive.retention-days` 删除过期归档。两者不能只提供人工脚本。
8. **归档先于清理**：归档失败、校验失败或未取得维护锁时不得删除原始日志；多实例
   必须使用分布式锁、单实例调度或等价机制。

定时任务入口必须先建立本次执行的 trace context。调度器提供有效 traceId 时校验并
复用；没有入站请求或有效 ID 时生成新的 traceId。任务没有入站 Header 的要求，只有
调用下游 HTTP/RPC 时才把当前 traceId 注入出站请求。`jobName` 和调度器的
`jobRunId` 与 traceId 分开记录，便于从任务执行记录反查链路。

默认成功执行不打印固定的开始、结束或每次进度日志。需要排查某次任务时，必须在
执行前指定诊断 traceId，或开启受访问控制、限时、限量的目标任务诊断开关；执行期间
没有产生日志的内容，事后不能仅凭 traceId 补回。

### 日志维护任务的固定顺序

日志归档和清理是定时任务中的基础设施维护分支，必须明确拆成两个可观测阶段：

```text
归档定时器：建立 trace context → 获取维护锁 → 关闭上一日文件 → 临时 ZIP → 校验 → 原子提交 yyyyMMdd.zip
清理定时器：建立 trace context → 获取维护锁 → 确认归档成功 → 按 retention-days 校验路径/日期 → 删除合规目标
```

推荐配置两个不同的 cron 时间窗口；如果由一个调度入口串行执行，也必须保留“归档
成功后才能清理”的门禁。正常成功可以静默，锁失败、轮转失败、ZIP 校验失败或删除
失败必须输出带 trace context 和完整 stack 的 ERROR，并保留下一轮重试现场。

归档包固定为 `yyyyMMdd.zip`，内部固定包含 `info.log` 与 `error.log`；`info` 接收
INFO/WARN/ERROR，`error` 只接收 ERROR。完整的路径安全、保留公式和跨语言定时器契约见
[`../references/log-rotation-retention.md`](../references/log-rotation-retention.md)。

---

## 完整参考（Java/Spring）

```java
@Component
@Slf4j
public class OrderCleanupJob {
    private static final int FAIL_SAMPLE_LIMIT = 10;
    private static final long HEARTBEAT_INTERVAL_MS = 30_000L;
    private static final double HIGH_FAILURE_RATE = 0.05D;

    @Scheduled(cron = "0 0 2 * * ?")
    public void cleanExpiredOrders() {
        // 任务是链路起点：校验调度上下文或生成本次执行的 traceId
        String traceId = traceContext.resolveOrCreateRootTraceId();
        MDC.put("traceId", traceId);
        MDC.put("jobName", "orderCleanup");
        MDC.put("jobRunId", scheduler.currentExecutionId());
        long start = System.currentTimeMillis();
        boolean diagnostic = diagnosticPolicy.enabled("orderCleanup", traceId);

        try {
            if (diagnostic) {
                log.info("[订单清理] job start, name=orderCleanup, cron='0 0 2 * * ?'");
            }

            List<Order> expired = orderRepo.findExpired();
            BatchResult result = processBatch(expired);

            long cost = System.currentTimeMillis() - start;
            if (diagnostic || result.hasStateChange()) {
                log.info("[订单清理] job done, name=orderCleanup, cost={}ms, total={}, success={}, fail={}, failSample={}",
                         cost, result.total(), result.success(), result.fail(), result.failSample());
            }
            if (result.fail() > 0) {
                log.warn("[订单清理] job partial failure, name=orderCleanup, total={}, success={}, fail={}, failSample={}",
                         result.total(), result.success(), result.fail(), result.failSample());
            }

            // 失败率超阈值：升级 ERROR 触发告警
            if (result.failRate() > HIGH_FAILURE_RATE) {
                log.error("[订单清理] job high failure rate, name=orderCleanup, failRate={}%",
                          result.failRate() * 100);
            }
        } catch (JobExecutionException e) {
            log.error("[订单清理] job failed, name=orderCleanup, cost={}ms",
                      System.currentTimeMillis() - start, e);
            throw e;
        } finally {
            MDC.clear();
        }
    }

    /**
     * 批处理核心：汇总 + 采样，绝不逐条 log
     */
    private BatchResult processBatch(List<Order> orders) {
        int success = 0, fail = 0;
        List<String> failSample = new ArrayList<>(FAIL_SAMPLE_LIMIT);
        long lastHeartbeat = System.currentTimeMillis();

        for (int i = 0; i < orders.size(); i++) {
            try {
                cleanOne(orders.get(i));
                success++;
            } catch (OrderCleanupException e) {
                fail++;
                if (failSample.size() < FAIL_SAMPLE_LIMIT) {
                    failSample.add(orders.get(i).getId() + ":" + e.getClass().getSimpleName());
                }
            }

            // 进度心跳：每 30 秒或每 10% 输出一次
            if (diagnostic && System.currentTimeMillis() - lastHeartbeat > HEARTBEAT_INTERVAL_MS) {
                log.info("[订单清理] job progress, name=orderCleanup, done={}/{}", i + 1, orders.size());
                lastHeartbeat = System.currentTimeMillis();
            }
        }
        return new BatchResult(orders.size(), success, fail, failSample);
    }

    // ❌ 反例（绝不能这么写）
    // private void badBatch(List<Order> orders) {
    //     for (Order o : orders) {
    //         log.info("processing order {}", o.getId());   // 10 万条 = 10 万条日志
    //         cleanOne(o);
    //     }
    // }
}
```

---

## 多语言实现

### Go（cron + zerolog）

```go
func (j *OrderCleanupJob) Run(ctx context.Context) {
    traceID := "job-" + uuid.NewString()
    logger := log.With().Str("traceId", traceID).Str("job", "orderCleanup").Logger()
    ctx = logger.WithContext(ctx)
    start := time.Now()

    diagnostic := diagnosticPolicy.Enabled("orderCleanup", traceID)
    if diagnostic {
        logger.Info().Msg("[订单清理] job start")
    }
    result := j.processBatch(ctx, orders)
    cost := time.Since(start).Milliseconds()

    if diagnostic || result.StateChanged {
        logger.Info().Int("total", result.Total).Int("success", result.Success).
            Int("fail", result.Fail).Int64("cost", cost).Msg("[订单清理] job done")
    }
    if result.Fail > 0 {
        logger.Warn().Int("total", result.Total).Int("success", result.Success).
            Int("fail", result.Fail).Msg("[订单清理] job partial failure")
    }
}
```

### Python（APScheduler + structlog）

```python
@scheduler.scheduled_job("cron", hour=2)
def cleanup_expired_orders():
    trace_id = trace_context.resolve_or_create_root_trace_id()
    log = structlog.get_logger().bind(trace_id=trace_id, job="orderCleanup")
    diagnostic = diagnostic_policy.enabled("orderCleanup", trace_id)
    start = time.time()

    try:
        if diagnostic:
            log.info("[订单清理] job start")
        result = process_batch(orders, log)
        if diagnostic or result.state_changed:
            log.info("[订单清理] job done", cost_ms=int((time.time()-start)*1000),
                     total=result.total, success=result.success, fail=result.fail,
                     fail_sample=result.fail_sample[:10])
        if result.fail:
            log.warning("[订单清理] job partial failure", total=result.total,
                        success=result.success, fail=result.fail,
                        fail_sample=result.fail_sample[:10])
    except JobExecutionError as e:
        log.error("[订单清理] job failed", exc_info=e)
        raise
```

---

## Checklist

- [ ] 任务入口校验或生成 traceId，并 put 到 MDC / logger context
- [ ] 正常成功执行默认不输出固定开始/结束 INFO
- [ ] 失败、超时、状态变化、阈值告警或人工诊断时才输出日志
- [ ] 诊断在执行前开启，并限制任务范围、时间窗口和日志数量
- [ ] 没有产生日志的过程不会被描述为可由 traceId 事后补回
- [ ] 循环内无逐条 `log.info`
- [ ] 汇总日志带 total/success/fail/failSample
- [ ] 诊断或异常长任务有受控的 30s 或 10% 粒度进度心跳
- [ ] 整体异常有 ERROR + stack
- [ ] 失败率超阈值触发 ERROR（可告警）
- [ ] finally 里 `MDC.clear()`
- [ ] 存在每日归档定时器，并按 `yyyyMMdd.zip` 原子提交上一日 INFO/ERROR 日志
- [ ] 存在每日清理定时器，且只有归档成功后才按 `retention-days` 清理
- [ ] 清理保护当天活动文件、临时文件、未确认归档文件和非目标文件
- [ ] 多实例归档/清理使用维护锁或单实例调度
