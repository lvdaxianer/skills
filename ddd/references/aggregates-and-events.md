# Aggregates and Domain Events Reference

> Aggregate roots, transactional boundaries, and immutable domain events with Java examples. Back to [SKILL.md](../SKILL.md).

### Aggregates

An aggregate is a cluster of related entities and value objects with one as the root. It defines a transactional boundary — all changes to objects within the aggregate happen through the root.

**Rules:**
- The aggregate root is the only object accessible from outside
- External references point only to the aggregate root
- Changes within an aggregate are atomic (single transaction)
- Invariants are enforced at the aggregate boundary

```java
/**
 * Aggregate root for order management.
 * All external access goes through Order (the root).
 *
 * @author {author}
 * @date 2026-03-26
 */
public class OrderAggregate {

    private final Order order;              // Root entity
    private final List<OrderLine> lines;    // Internal to aggregate

    // Guard: constructor enforces aggregate consistency
    public OrderAggregate(Order order) {
        this.order = Objects.requireNonNull(order);
        this.lines = new ArrayList<>(order.getLines());
    }

    // All modifications through aggregate root
    public void addLine(ProductId productId, int qty, Money price) {
        order.addLine(productId, qty, price);
    }

    public void submit() {
        order.submit();
    }
}
```

### Domain Events

Domain events represent something significant that happened in the domain. They are immutable records of past occurrences.

**Characteristics:**
- Named in past tense (OrderPlaced, PaymentReceived)
- Immutable and immutable payload
- Published after the state change is committed
- Can trigger side effects in the same or other bounded contexts

```java
/**
 * Base class for all domain events.
 * Domain events are immutable records of things that happened.
 *
 * @author {author}
 * @date 2026-03-26
 */
public abstract class DomainEvent {

    private final UUID eventId;
    private final Instant occurredOn;

    protected DomainEvent() {
        this.eventId = UUID.randomUUID();
        this.occurredOn = Instant.now();
    }

    public UUID getEventId() { return eventId; }
    public Instant getOccurredOn() { return occurredOn; }
}

/**
 * Event raised when an order is submitted.
 *
 * @author {author}
 * @date 2026-03-26
 */
public class OrderSubmittedEvent extends DomainEvent {

    private final OrderId orderId;
    private final CustomerId customerId;
    private final Money totalAmount;

    public OrderSubmittedEvent(OrderId orderId, CustomerId customerId, Money totalAmount) {
        super();
        this.orderId = orderId;
        this.customerId = customerId;
        this.totalAmount = totalAmount;
    }

    public OrderId getOrderId() { return orderId; }
    public CustomerId getCustomerId() { return customerId; }
    public Money getTotalAmount() { return totalAmount; }
}
```
