# Domain Services, Repositories, and Factories Reference

> Cross-entity domain services, aggregate repositories, and factory objects with Java examples. Back to [SKILL.md](../SKILL.md).

### Domain Services

Domain services handle operations that don't naturally belong to any entity or value object — typically multi-entity operations.

**Use domain services when:**
- The operation conceptually belongs to the domain but not a specific entity
- The operation involves multiple aggregates
- The operation is a pure transformation (no side effects)

```java
/**
 * Domain service for pricing calculations.
 * Pricing logic spans multiple products and discount rules.
 *
 * @author {author}
 * @date 2026-03-26
 */
public class PricingService {

    /**
     * Calculates the final price after applying discount rules.
     *
     * @param lines       the order lines to price
     * @param customerTier the customer's tier for discount eligibility
     * @return the final priced amount
     * @author {author}
     * @date 2026-03-26
     */
    public Money calculatePrice(List<OrderLine> lines, CustomerTier customerTier) {
        // Step 1: sum base prices
        Money baseTotal = lines.stream()
            .map(OrderLine::getSubtotal)
            .reduce(
                new Money(BigDecimal.ZERO, Currency.getInstance("USD")),
                Money::add
            );

        // Step 2: apply tier discount
        DiscountPolicy policy = DiscountPolicy.forTier(customerTier);
        return policy.applyTo(baseTotal);
    }
}
```

### Repositories

Repositories abstract the persistence of aggregates. They provide a collection-like interface for accessing aggregate roots.

**Rules:**
- Repositories operate on aggregate roots only
- Never expose internal entities or value objects directly
- Hide the persistence infrastructure details

```java
/**
 * Repository for Order aggregate persistence.
 * Abstracts database access behind a collection-like interface.
 *
 * @author {author}
 * @date 2026-03-26
 */
public interface OrderRepository {

    /**
     * Finds an order by its ID.
     *
     * @param id the order ID
     * @return Optional containing the order if found
     * @author {author}
     * @date 2026-03-26
     */
    Optional<Order> findById(OrderId id);

    /**
     * Finds all orders for a customer.
     *
     * @param customerId the customer ID
     * @return list of orders (never null)
     * @author {author}
     * @date 2026-03-26
     */
    List<Order> findByCustomerId(CustomerId customerId);

    /**
     * Saves an order aggregate.
     *
     * @param order the order to save
     * @author {author}
     * @date 2026-03-26
     */
    void save(Order order);

    /**
     * Removes an order from persistence.
     *
     * @param order the order to remove
     * @author {author}
     * @date 2026-03-26
     */
    void delete(Order order);
}
```

### Factories

Factories encapsulate the complex logic of creating objects, especially aggregates. They hide construction complexity and ensure invariants are established.

```java
/**
 * Factory for creating Order aggregates.
 * Encapsulates the construction logic and ensures valid initial state.
 *
 * @author {author}
 * @date 2026-03-26
 */
public class OrderFactory {

    /**
     * Creates a new order for a customer.
     *
     * @param customerId the customer placing the order
     * @param items     the initial items (must not be empty if provided)
     * @return new OrderAggregate ready for use
     * @author {author}
     * @date 2026-03-26
     */
    public OrderAggregate createOrder(CustomerId customerId, List<OrderItemData> items) {
        // Step 1: create the aggregate root
        Order order = new Order(customerId);

        // Step 2: populate initial state
        if (items != null && !items.isEmpty()) {
            for (OrderItemData item : items) {
                order.addLine(item.getProductId(), item.getQuantity(), item.getUnitPrice());
            }
        }

        return new OrderAggregate(order);
    }
}
```

---
