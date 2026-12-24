# Application Layer, CQRS, and Event Sourcing Reference

> Application services, command/query separation, and event sourcing trade-offs. Back to [SKILL.md](../SKILL.md).

## Application Layer
The application layer coordinates the domain objects to accomplish user goals. It is thin — it doesn't contain business logic, only orchestration.

### Application Service

```java
/**
 * Application service for order use cases.
 * Orchestrates domain objects but contains no business logic.
 *
 * @author {author}
 * @date 2026-03-26
 */
@Service
@Transactional
public class OrderApplicationService {

    private final OrderRepository orderRepository;
    private final DomainEventPublisher eventPublisher;

    /**
     * Handles place order command.
     *
     * @param command the place order command
     * @return the created order ID
     * @author {author}
     * @date 2026-03-26
     */
    public OrderId placeOrder(PlaceOrderCommand command) {
        // Step 1: create via factory
        OrderAggregate order = orderFactory.createOrder(
            new CustomerId(command.getCustomerId()),
            command.getItems().stream()
                .map(i -> new OrderItemData(
                    new ProductId(i.getProductId()),
                    i.getQuantity(),
                    new Money(i.getUnitPrice(), Currency.getInstance("USD"))
                ))
                .toList()
        );

        // Step 2: submit
        order.submit();

        // Step 3: persist
        orderRepository.save(order.getRoot());

        // Step 4: publish domain event
        eventPublisher.publish(new OrderSubmittedEvent(
            order.getRoot().getId(),
            new CustomerId(command.getCustomerId()),
            order.getRoot().getTotalAmount()
        ));

        return order.getRoot().getId();
    }
}
```

### CQRS (Command Query Responsibility Segregation)

Separate models for reading and writing. Commands modify state; queries read state.

```
┌──────────────────────────────────────────────────────────┐
│                     Write Side                            │
│  Command → Application Service → Domain → Repository     │
│  (Order submitted, price updated)                        │
└──────────────────────────────────────────────────────────┘
                            │
                            │ Domain Events
                            ▼
┌──────────────────────────────────────────────────────────┐
│                     Read Side                             │
│  Event Handlers → Projection → Read Model (DTOs)        │
│  (order_summary_view, customer_dashboard)                │
└──────────────────────────────────────────────────────────┘
```

### Event Sourcing

Instead of storing current state, store the sequence of events that led to it. The state is reconstructed by replaying events.

**When to use:**
- Full audit trail is required
- Temporal queries ("show me all state at point X")
- Complex aggregate history needed
- Event-driven integration between contexts

**Trade-offs:**
- Added complexity in event schema evolution
- Projections needed for read models
- Event replay can be slow for large aggregates

---
