# DDD Anti-Patterns, Quick Reference, and Java Package Structure

> Anti-patterns to avoid, decision quick-reference tables, and canonical Java package layout. Back to [SKILL.md](../SKILL.md).

## Anti-Patterns
### 1. Anemic Domain Model

Entities and value objects with little to no behavior — just getters and setters. Business logic spills into application services.

**Problem:**
```java
// BAD: Anemic entity
public class Order {
    private Long id;
    private BigDecimal total;   // Just data, no logic

    public BigDecimal getTotal() { return total; }
    public void setTotal(BigDecimal total) { this.total = total; }
}
```

**Solution:** Move behavior into the domain model.

### 2. God Objects

Putting too much logic in a single class/aggregate. Violates single responsibility.

**Problem:** A single `Order` class that handles pricing, validation, fulfillment, notifications, reporting.

**Solution:** Separate aggregates with clear boundaries. Use domain events for cross-aggregate communication.

### 3. Violating Aggregate Boundaries

Accessing internal entities from outside the aggregate. Breaks encapsulation.

**Problem:**
```java
// BAD: Accessing internal entity
Order order = orderRepo.findById(id);
order.getLines().get(0).setQuantity(5);  // Bypasses aggregate root
```

**Solution:** All modifications through aggregate root methods.

### 4. Anemic Services

Application services that contain all business logic instead of domain model.

**Problem:** Service methods that look like: `calculatePrice()`, `validateOrder()`, `sendNotification()` — all in one service.

**Solution:** Distribute logic to the appropriate domain objects (entities, value objects, domain services).

### 5. Anemic Value Objects

Value objects that are mutable and have no validation.

**Solution:** Make value objects immutable and self-validating.

---

## Quick Reference
### Entity vs Value Object

| Question | Answer = Entity | Answer = Value Object |
|----------|-----------------|----------------------|
| Does it need identity? | Yes | No |
| Should it be mutable? | Often yes | No (immutable) |
| Does it have lifecycle continuity? | Yes | No |
| Can two with same attributes be interchangeable? | No | Yes |
### Aggregate Size

| Too Small | Just Right | Too Large |
|-----------|-----------|-----------|
| One entity per aggregate | Cluster of related objects | Entire system as one aggregate |
| High inter-aggregate coordination | Clear transactional boundary | Transaction conflicts, performance issues |
### When to Publish Domain Events

- State changes that other parts of the system care about
- Cross-aggregate business rules are satisfied
- After the aggregate root commits successfully
- Never within a constructor (use factory or factory method instead)

## Package Structure (Java)
```
com.example.interfaces/                        # Layer 1: Interfaces (driving adapters)
├── rest/
│   └── OrderController.java                 // REST adapter
├── dto/
│   ├── request/
│   │   ├── CreateOrderRequest.java         // Input DTO
│   │   └── OrderItemRequest.java
│   └── response/
│       ├── OrderResponse.java
│       └── MoneyDto.java

com.example.application/                       # Layer 2: Application
├── order/
│   ├── OrderApplicationService.java        // Application service
│   ├── PlaceOrderCommand.java              // Command DTO
│   └── OrderDto.java                       // Query DTO
└── event/
    └── OrderEventHandler.java              // Event handler

com.example.domain/                           # Layer 3: Domain (core, no deps)
├── model/
│   ├── order/
│   │   ├── Order.java                      // Aggregate root (entity)
│   │   ├── OrderId.java                    // Value object
│   │   ├── OrderLine.java                  // Entity (internal to aggregate)
│   │   ├── OrderStatus.java                // Value object (enum-like)
│   │   ├── Money.java                      // Value object
│   │   ├── OrderSubmittedEvent.java        // Domain event
│   │   └── OrderDomainException.java       // Domain exception
│   ├── customer/
│   │   └── CustomerId.java
│   └── pricing/
│       ├── PricingService.java             // Domain service
│       └── DiscountPolicy.java             // Value object / strategy
├── repository/
│   └── OrderRepository.java                // Repository interface (defined here)
└── factory/
    └── OrderFactory.java                   // Factory

com.example.infrastructure/                   # Layer 4: Infrastructure
├── persistence/
│   ├── JpaOrderRepository.java             // Repository implementation
│   └── entity/
│       └── OrderEntity.java               // JPA entity
├── messaging/
│   └── DomainEventPublisher.java          // Event publishing (e.g., Kafka)
└── external/
    └── PaymentGatewayAdapter.java          // Anti-corruption layer
```

### Dependency Rules Summary

```
presentation → application → domain ← infrastructure
                         ↑
                    (interface only)
```

- `domain/` — **Core**. Zero dependencies on any other layer. Defines repository interfaces.
- `application/` — Depends on `domain/`. Orchestrates domain objects.
- `interfaces/` — Depends on `application/`. Driving adapters (REST, gRPC, CLI) handle HTTP only.
- `infrastructure/` — Implements interfaces from `domain/`. Driven adapters (DB, messaging, external services).
