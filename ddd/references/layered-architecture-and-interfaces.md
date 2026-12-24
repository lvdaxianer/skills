# Layered Architecture and Interfaces Layer Reference

> Four-layer DDD architecture, dependency direction, REST Controllers, and Request/Response DTOs. Back to [SKILL.md](../SKILL.md).

## Layered Architecture Overview
DDD follows a strict four-layer architecture. Each layer has clear responsibilities and dependencies point inward only:

```
┌─────────────────────────────────────────┐
│   Interfaces Layer             │  ← Driving adapters: REST, gRPC, UI
├─────────────────────────────────────────┤
│   Application Layer            │  ← Use cases, orchestration
├─────────────────────────────────────────┤
│   Domain Layer                  │  ← Business rules, domain model
├─────────────────────────────────────────┤
│   Infrastructure Layer       │  ← Persistence, messaging, external services
└─────────────────────────────────────────┘
         Dependencies point inward only
```

| Layer | Responsibility | Dependency Rule |
|-------|---------------|----------------|
| **Interfaces** | Driving adapters — accepts external input (REST, gRPC, CLI) | Depends only on Application |
| **Application** | Orchestrates use cases, coordinates domain objects | Depends on Domain |
| **Domain** | Contains all business rules, entities, value objects, aggregates | No external dependencies |
| **Infrastructure** | Driven adapters — implements ports from Domain/Application | Supports all layers |

### Dependency Direction

**Critical rule**: Dependencies ALWAYS point inward. The Domain layer never depends on Application, Infrastructure, or Presentation. This is enforced through interfaces (e.g., `OrderRepository` is defined in Domain, implemented in Infrastructure).

```java
// Domain layer defines the interface
public interface OrderRepository {
    Optional<Order> findById(OrderId id);
}

// Infrastructure layer implements it
@Repository
public class JpaOrderRepository implements OrderRepository {
    // implements findById() using JPA
}
```


## Interfaces Layer
The interfaces layer contains driving adapters that bridge external systems to the application. It handles HTTP, gRPC, CLI, or any external input — accepting requests, validating input, and returning responses. It knows nothing about business rules.

### REST Controller

```java
/**
 * REST controller for order operations.
 * Responsible for HTTP request/response handling only.
 *
 * @author {author}
 * @date 2026-03-26
 */
@RestController
@RequestMapping("/api/v1/orders")
public class OrderController {

    private final OrderApplicationService orderService;

    public OrderController(OrderApplicationService orderService) {
        this.orderService = orderService;
    }

    /**
     * Creates a new order.
     *
     * @param request the order creation request
     * @return 201 Created with order ID
     * @author {author}
     * @date 2026-03-26
     */
    @PostMapping
    public ResponseEntity<OrderResponse> createOrder(
            @Valid @RequestBody CreateOrderRequest request) {
        // Guard: basic input validation happens here
        // No business logic — just HTTP handling
        OrderId orderId = orderService.placeOrder(
            new PlaceOrderCommand(
                request.getCustomerId(),
                request.getItems()
            )
        );
        return ResponseEntity
            .status(HttpStatus.CREATED)
            .body(OrderResponse.of(orderId));
    }

    /**
     * Retrieves an order by ID.
     *
     * @param id the order ID
     * @return 200 OK with order details
     * @author {author}
     * @date 2026-03-26
     */
    @GetMapping("/{id}")
    public ResponseEntity<OrderResponse> getOrder(@PathVariable String id) {
        OrderDto order = orderService.getOrder(new OrderId(id));
        return ResponseEntity.ok(OrderResponse.fromDto(order));
    }
}
```

### Request/Response DTOs

```java
/**
 * Request DTO for creating an order.
 * Immutable — designed for transfer only, not domain logic.
 *
 * @author {author}
 * @date 2026-03-26
 */
public record CreateOrderRequest(
    @NotNull(message = "customerId is required")
    String customerId,
    @NotEmpty(message = "items cannot be empty")
    List<OrderItemRequest> items
) {}

/**
 * Response DTO for order data.
 * Immutable record representing API output format.
 *
 * @author {author}
 * @date 2026-03-26
 */
public record OrderResponse(
    String orderId,
    String customerId,
    OrderStatusDto status,
    List<OrderItemResponse> items,
    MoneyDto totalAmount,
    Instant createdAt
) {
    public static OrderResponse of(OrderId id) {
        return new OrderResponse(id.getValue(), null, null, null, null, null);
    }

    public static OrderResponse fromDto(OrderDto dto) {
        return new OrderResponse(
            dto.orderId(),
            dto.customerId(),
            OrderStatusDto.fromStatus(dto.status()),
            dto.items().stream().map(OrderItemResponse::fromDto).toList(),
            MoneyDto.of(dto.totalAmount()),
            dto.createdAt()
        );
    }
}
```
