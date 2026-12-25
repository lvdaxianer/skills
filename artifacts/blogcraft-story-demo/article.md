# 为了查清一个报错，他加了一堆日志，结果搜出了别人的请求

> 说明：老周、小唐及交接班排查过程是合成虚构的示意人物与情节，对话和压缩时间线均为叙事示意。文中的 Java 改法、类名、日志模板与规则来自本仓库 `logging-boundaries` 的真实文档；另外，本文写作时在本机用 Java 21 真实运行了一个零依赖复现程序 `LoggingEvidenceDemo.java`，文中标出的「实测输出」逐字来自那次运行，没有编造任何指标。

离交接班只剩十分钟，小唐在群里连发了两条消息：

“用户那单到底为什么失败？”

“跟今晚这次改动有没有关系？能给准话不，别让我盲回滚。”

老周是订单服务的值班开发，有个改不掉的毛病：只要觉得“看不清”，他就想让系统多说话——先补几行 `log.info`，再不行就开 DEBUG，总以为日志够多，原因总会自己浮出来。今晚他只想在交班前查清这一单，给用户和小唐一个能核对的说法。要是交班时只剩一句“日志里看不清”，这单今晚还是记在他头上，小唐也没法决定动不动回滚。

用户给了出问题时的那串 `traceId`。老周把它粘进日志平台，按回车。

屏幕上是两行红色的 `ERROR`。

第一行只有 `failed: Read timed out` 这么一句文字，没有异常类名，更没有调用栈。第二行倒是有堆栈，可最顶上写着 `java.lang.RuntimeException: order create failed`，栈顶帧直直指向业务代码里的一个 catch 块。他点开展开往下翻，全是包装之后的路径，看不到最底下是哪次调用先超时。

他的老习惯立刻接管了手。

他在下游调用前后各塞了一行 `log.info`，只打 `orderId`，没敢贴整个请求体；随后通过 Actuator 的 `/loggers` 把相关包的 DEBUG 临时打开，不用重启服务。接着他拿两笔自己的测试单做对照，第一笔记作订单 A，第二笔记作订单 B，挨着发了出去。

他在小窗里敲了一句：“先别回滚，我再抓一轮现场。”

## 日志确实多了，可线索开始说谎

调试输出跟着新日志一起涌进来，屏幕总算不空了。

老周拖着滚动条往下找订单 A，刚对上前面的 `orderId`，手指忽然停住。

按订单 A 的 `traceId` 搜出来的结果里，夹着一条异步通知日志：

```text
traceId=trace-A ... [AsyncNotify] send notify, orderId=order-B
```

`traceId` 是订单 A 的，`orderId` 却是订单 B 的。

他愣了几秒，又搜了一遍订单 B。同一个通知模板在另一处也冒了出来，ID 和正文还是各说各的。

麻烦比“看不清”更大了。刚才他拦着小唐别回滚，底气来自日志搜索；现在连搜索结果本身都靠不住——顺着一条 `traceId` 查下去，可能查到另一笔订单的事。

小唐又发来一句：“你这边 DEBUG 还开着？线上流量还在走。”

老周脸上有点挂不住。按老经验，他这会儿该再补两行更精确的 `log.info`。可手放在键盘上，第一次没敲下去：再加两行，谁能保证下一条搜出来的 `traceId` 不是隔壁订单的？

他把 `/loggers` 里的级别改回原值，又把刚塞的两行 `log.info` 注释掉，屏幕安静下来。

“不对，”他盯着源码目录说，“先不让它多说话。先查这两句话是谁写的，ID 又是谁塞进去的。”

## 他顺着两行 ERROR 和一条串号日志往回查

老周打开 Grep，直接搜屏幕上那句 `failed: `，在业务层的 catch 块里找到了源头：

```java
catch (Exception e) {
    log.error("failed: " + e.getMessage());
    throw new RuntimeException("order create failed"); // 没带原始 cause e
}
```

再顺着 `throw` 往上追，统一异常处理边界也在记这条异常。同一失败在两层各说了一次话，所以搜索框里蹦出两条 `ERROR`。

第二行只有包装后的堆栈，原因也在这段代码里：原异常被接住后重新 `new` 了一个运行期异常，只传了文字消息，没把原来的 `e` 作为 cause 传进去。调用链在包装那一刻被剪断，上游就算打印完整堆栈，也只能从“你在这里重新 new 异常”的位置开始讲。

开头两行 `ERROR` 的来历清楚了。那 `order-B` 为什么挂着 `trace-A`？他顺着 `@Async` 找到线程池配置，看到 worker 执行前后没有可靠的 MDC 快照和清理。

肉眼看到这里，他忍住没直接下结论，而是把两个怀疑拆成对照实验：异常分别试“只打消息”“重包装不带 cause”“重包装带 cause”；线程用一个单线程池连跑两个任务，看前一个留下的 `ThreadLocal` 会不会落到下一个头上。

故事在这里和真实实验合流：为了让你也能核对这两步机制，我把同样两组对照写成了零依赖的 `LoggingEvidenceDemo.java`，在本机用 Java 21 真实跑了一次。下面是这次运行的逐字输出：

```text
[1] message-only log
failed: simulated-store-timeout

[2] wrapper without cause (upstream sees wrapper stack only)
top line: java.lang.RuntimeException: order create failed
has Caused by: false

[3] wrapper with cause (upstream stack includes original cause)
top line: java.lang.RuntimeException: order create failed
has Caused by: true
cause line: Caused by: java.lang.IllegalStateException: simulated-store-timeout

[4] ThreadLocal on reused pool worker without propagation/clear
fresh worker initial mdc: null
order-A leaked trace-A; order-B worker sees traceId=trace-A
```

`has Caused by: false` 到 `true` 这一行变化说明，根因不是不存在，是重新包装时没把它接上；只要原 `e` 作为 cause 留下，`Caused by: java.lang.IllegalStateException: simulated-store-timeout` 就会出现在上游堆栈里。

`[4]` 则解释了那条串号日志。新 worker 刚出生，`MDC` 是 `null`，因为常见的 `MDC` 底层是 `ThreadLocal`，不会自动跨线程跟任务走；可前一个任务在线程里留了值没清掉，池里下一个任务就会读到它——所以订单 B 看到了 `trace-A`。`InheritableThreadLocal` 也救不了线程池：它在线程创建时继承一次，复用时不会按每个任务重新继承。

老周把在群里打的那句“再抓一轮现场”撤了回来。

**查不到原因，往往不是日志太少，而是异常证据和 traceId 在边界上传错了。排障要赢的不是日志数量，而是让每次失败在统一边界带着完整堆栈、带着正确的 traceId 只出场一次。**

代价也跟着摆上桌：他要删掉 catch 里那些让人安心的日志，不再让每个方法各自喊疼，还得给入口、异常处理和异步线程池补齐统一的边界代码。

## 最后一战：他只改边界，并当场重跑验证

老周沿着这条因果链改了三处边界。

**第一处，让原异常链活到统一边界，只记一次。**

Service 里删掉“记一笔再往上抛”。能当场恢复的预期业务异常按规则记 `WARN` 收尾；处理不了就带上原始 cause 往上交，规则文档里的写法是：

```java
catch (Exception e) {
    throw new BizException(ErrorCode.STOCK_FAIL, e);   // Upstream logs once
}
```

统一异常处理边界用占位符给上下文，把异常对象放最后一个参数，让日志框架输出完整堆栈和 cause 链：

```java
log.error("[OrderCreate] createOrder failed, orderId={}", orderId, e);
```

参数校验失败、库存不足这类预期分支记 `WARN`；空指针、超时这类非预期错误记 `ERROR`。给前端的返回只放稳定 `errorCode`、中文 `message` 和同一个 `traceId`，原始异常细节留在内部脱敏日志里。

**第二处，入口统一管 traceId，不再手工往字符串里拼。**

`TraceFilter` 读取上游 `X-Trace-Id`，为空时生成去掉横线的 UUID 放进 MDC，并在 `finally` 里清掉；日志 pattern 统一输出它，业务代码里不再手写拼接：

```java
String traceId = Optional.ofNullable(req.getHeader(HEADER))
                         .filter(s -> !s.isEmpty())
                         .orElse(UUID.randomUUID().toString().replace("-", ""));
MDC.put("traceId", traceId);
try {
    chain.doFilter(req, resp);
} finally {
    MDC.clear();
}
```

**第三处，异步任务提交时快照 MDC，跑完恢复现场。**

仓库参考实现用 Spring `TaskDecorator`：提交任务时在调用方线程拷贝上下文，到 worker 线程先保存原值再换成当前任务的，结束后在 `finally` 里恢复原值或清空。核心结构如下：

```java
Map<String, String> ctx = MDC.getCopyOfContextMap();
return () -> {
    Map<String, String> previous = MDC.getCopyOfContextMap();
    if (ctx != null) MDC.setContextMap(ctx);
    try {
        runnable.run();
    } finally {
        if (previous != null) {
            MDC.setContextMap(previous);
        } else {
            MDC.clear();
        }
    }
};
```

把它传给 `ThreadPoolTaskExecutor.setTaskDecorator(...)`，业务方法标 `@Async("mdcAwareExecutor")` 即可。多层嵌套线程池可用 TTL 包装 executor，但要接好 SLF4J MDC 桥接。其他语言职责相同：Go 传 `context.Context`，Python 用 `contextvars`，Node.js 用 `AsyncLocalStorage`。

改完不能只靠“我觉得行了”。故事里的老周在测试环境重跑了那两笔测试单；真实世界里，我们也运行了 `LoggingEvidenceDemo.java` 的第 `[5]` 组——先故意用脏值污染 worker，再测快照和清理逻辑。真实输出是：

```text
[5] submitter snapshot + worker restore/clear (decorator pattern)
task A(order-A) -> mdc=trace-A
task B(order-B) -> mdc=trace-B
clean caller task sees clean worker -> mdc=null
```

三行分别回答三个问题：订单 A 拿到 A 的 ID；轮到订单 B，读不到 A 留下的值；调用方本身没带上下文时，worker 预存的脏值也不会漏给这个干净任务。

验证边界也交代清楚：真实运行的是同语义的零依赖 Java 机制复现，证明 cause 链和 `ThreadLocal` 快照/清理机制本身；Spring 的 `TraceFilter`、`MdcTaskDecorator` 代码取自仓库参考实现，这次没有启动完整 Spring 服务。接进你的工程后，还要在测试环境用真实请求加一次异步调用核一眼 pattern 和 ID。

故事里，老周重跑后按订单 A 的 `traceId` 再搜一次：业务路径能串起来，失败在统一边界只有一条带完整 cause 链的堆栈，异步通知后面的 `orderId` 终于是订单 A 自己。

他给和小唐的对话框里发过去一句：“别盲回滚。根因位置能复现了，我把边界日志和 ID 链路修好后，按同一个 `traceId` 能把整条线对出来。”

## 交班前，他删掉了开场加的那两行日志

小唐回他：“所以你折腾一圈，最后功劳是把日志删了？”

老周笑了笑，把开场注释掉的那两行临时 `log.info` 彻底删掉。最终留下的 diff 主要是入口 Filter、统一异常处理、日志 pattern 和异步执行器的边界代码。

“以前出事我第一反应是开 DEBUG、补 `log.info`；下次再出事，我先查异常在哪层被接住、cause 传没传下去、`traceId` 跨线程谁负责放进去。”他说，“DEBUG 留着，但只在知道要看哪段细节时用 `/loggers` 打开，用完关掉。”

“那 Service 里以后是不是连 `log.info` 都不能写？”小唐追问。

不是。统一的是同一个异常别在 catch-rethrow 链路上反复打，业务里程碑和分层职责还得保留：

| 场景 | 怎么处理日志 | 别越的界 |
|---|---|---|
| HTTP 业务接口 | INFO 记受控摘要或字段可控的安全载荷 | 单请求固定 INFO 控制在 3 条以内，不乱 dump body |
| HTTP Client 调用 | 正常走 DEBUG，慢或失败记 WARN 安全快照 | 先脱敏、限长，不能原样外泄 |
| 批处理循环 | 按批次汇总总数、成败数和少量失败样本 | 不在每行循环里刷 INFO |
| 定时任务正常成功 | 默认安静，异常、超时、状态变化或诊断时输出 | 没输出的日志，事后拿 `traceId` 也搜不回来 |

`traceId` 也只是关联键。吞吐、成功率、耗时、积压量交给 Metrics；跨服务经过了哪几跳交给 Trace；日志负责“发生了什么具体事件、带着什么脱敏上下文”。密码、token、完整证件号和银行卡号任何级别都不进日志，手机号等敏感字段靠日志框架层的转换器统一脱敏。

这套改法有成本。原来没有统一异常边界、入口 MDC Filter，或者线程池各自为政的项目，前期得收拢一轮配置；合入后还得靠评审防有人继续写“记了 `ERROR` 又原样抛”。

你要在自己的项目落地，按这四步顺序查就够起步：

1. 入口在第一条业务日志前绑好 `traceId`，`finally` 里清理，pattern 自动输出。
2. 异常收敛到一个统一边界记录一次，原始异常放最后参数，向外重包装必须带 cause。
3. 所有 `@Async` 和线程池接上经过验证的 MDC 传播与清理，嵌套池确认桥接。
4. 剩余日志只留业务里程碑、受控快照和异常边界，数字指标挪给 Metrics，再做一次全文脱敏检查。

第二天早上群里又跳出一条报错提醒。

老周点开日志平台，先把 `traceId` 粘了进去。

## 仓库与可复现材料

文中的规则和 Spring/Java 参考实现来自 `skills` 仓库的 `logging-boundaries` skill（目录 `logging-boundaries/`），里面有 5 条铁律、反模式对照和各语言场景示例。本次样稿的真实复现程序与原始输出也收录在仓库的 `artifacts/blogcraft-story-demo/` 下：[LoggingEvidenceDemo.java](./LoggingEvidenceDemo.java) 和 [repro-output.txt](./repro-output.txt)，下载后可用 `javac` 和 `java` 重跑核对。

- GitHub：[skills 仓库](https://github.com/lvdaxianer/skills)（目录 `logging-boundaries/`）

如果这个仓库对你有用，欢迎 Star；发现规则漏了场景，或者你也踩过日志串号的坑，欢迎提 Issue 或 PR。
