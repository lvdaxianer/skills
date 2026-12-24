# Scenario: MQ Consumers

> Logging constraints for Kafka / RocketMQ / RabbitMQ / Pulsar consumers. For producer side, see the producer section below (and [`http-api.md`](http-api.md) for sync HTTP clients).

---

## Scenario-Specific Rules

1. **Success log level by frequency**: Low-frequency critical messages → INFO; high-frequency messages → DEBUG (with Metrics for monitoring)
2. **traceId must be propagated via message headers**: Upstream producers put traceId in headers; consumers extract from headers into MDC
3. **Retry count must be logged**: `retryCount` / delivery attempt is key to diagnosing production issues
4. **Dead-letter events must log ERROR + full redacted payload**: This is the last safety net before manual intervention
5. **Idempotency hits log at INFO**: Not an error, but worth seeing (indicates duplicate delivery)

---

## Complete Reference (Java/Spring Kafka)

```java
@Slf4j
@Component
public class OrderConsumer {

    @KafkaListener(topics = "order-events", groupId = "order-service")
    public void consume(ConsumerRecord<String, String> record,
                        Acknowledgment ack,
                        @Header(KafkaHeaders.DELIVERY_ATTEMPT) Integer attempt) {
        // Extract traceId from header; generate if missing
        String traceId = header(record, "X-Trace-Id", () -> "mq-" + UUID.randomUUID().toString().replace("-", ""));
        MDC.put("traceId", traceId);
        MDC.put("msgId", record.key());

        long start = System.currentTimeMillis();
        try {
            // High-frequency messages: DEBUG; low-frequency critical messages: INFO
            log.debug("[MqConsume] mq received, topic={}, key={}, attempt={}",
                      record.topic(), record.key(), attempt);

            if (idempotent.check(record.key())) {
                // Idempotent hit: INFO — duplicate delivery is worth seeing
                log.info("[MqConsume] mq idempotent hit, key={}, attempt={}", record.key(), attempt);
                ack.acknowledge();
                return;
            }

            orderService.handle(record.value());
            ack.acknowledge();
            log.debug("[MqConsume] mq done, key={}, cost={}ms", record.key(), System.currentTimeMillis() - start);
        } catch (RetryableException e) {
            // Retryable exception: WARN + attempt count + cause
            log.warn("[MqConsume] mq retry, key={}, attempt={}, cause={}",
                     record.key(), attempt, e.getMessage());
            throw e;   // Let framework retry (outer boundary owns final failure logging)
        } catch (NonRetryableMessageException e) {
            // Non-retryable: ERROR + redacted payload snapshot (last evidence before DLQ)
            log.error("[MqConsume] mq unrecoverable, key={}, attempt={}, payload={}",
                      record.key(), attempt,
                      truncate(mask(record.value()), 4096), e);
            throw new NonRetryableException(e);
        } finally {
            MDC.clear();
        }
    }
}

/**
 * Dead-letter topic consumer: every record reaching here logs ERROR.
 */
@KafkaListener(topics = "order-events.DLT", groupId = "order-dlq")
public void consumeDlq(ConsumerRecord<String, String> record) {
    log.error("[MqDlq] mq DLQ received, key={}, payload={}",
              record.key(), truncate(mask(record.value()), 8192));
    // Typically persist to DB and trigger alerts for human follow-up
}
```

---

## Producer Side (Brief)

Producers also obey the boundaries:

```java
// ✅ Put traceId into header on send so consumers continue the trace
producer.send(new ProducerRecord<>(topic, null, key, value,
    List.of(new RecordHeader("X-Trace-Id", MDC.get("traceId").getBytes(StandardCharsets.UTF_8)))));

log.info("[MqProduce] mq sent, topic={}, key={}", topic, key);   // INFO at key business milestones

// Send failure callback — log with throwable stack and redacted context
// onFailure: log.error("[MqProduce] mq send failed, topic={}, key={}", topic, key, ex);
```

**Note**: Do not log full message bodies at INFO — same rules as HTTP bodies.

---

## Multi-Language Implementations

### Go (sarama / segmentio + zerolog)

```go
func (c *Consumer) Handle(ctx context.Context, msg kafka.Message) error {
    traceID := headerVal(msg, "X-Trace-Id", uuid.NewString)
    ctx = log.With().Str("traceId", traceID).Str("msgId", string(msg.Key)).Logger().WithContext(ctx)
    logger := log.Ctx(ctx)

    logger.Debug().Str("topic", msg.Topic).Msg("[MqConsume] mq received")
    if err := process(ctx, msg); err != nil {
        logger.Warn().Err(err).Msg("[MqConsume] mq retry")
        return err
    }
    return nil
}
```

### Python (aiokafka + structlog)

```python
async def consume(msg):
    trace_id = next((v.decode() for k, v in msg.headers if k == "X-Trace-Id"), f"mq-{uuid4().hex}")
    structlog.contextvars.bind_contextvars(trace_id=trace_id, msg_id=msg.key)
    log = structlog.get_logger()
    try:
        log.debug("[MqConsume] mq received", topic=msg.topic)
        await process(msg.value)
    except RetryableError as e:
        log.warning("[MqConsume] mq retry", cause=str(e))
        raise
    finally:
        structlog.contextvars.clear_contextvars()
```

---

## Checklist

- [ ] traceId propagated in message headers on both producer and consumer sides
- [ ] Success log level chosen by message frequency (high-freq DEBUG / low-freq critical INFO)
- [ ] Idempotency hits logged at INFO with msgId
- [ ] Each retry logs WARN with retryCount/attempt + cause
- [ ] DLQ logs ERROR with redacted, length-capped full payload snapshot (or stored safely + ref logged if oversized)
- [ ] MDC cleared in `finally` to avoid cross-message leakage on consumer thread reuse
- [ ] Payloads truncated to a size cap so huge messages never explode log files
