# Value Objects and Entities Reference

> Tactical building blocks: immutable value objects and identity-bearing entities with Java examples. Back to [SKILL.md](../SKILL.md).

## Tactical Design

### Building Blocks Overview

```
Domain Model
├── Value Objects        # Immutable, identity-less concepts
├── Entities              # Objects with identity continuity
├── Aggregates           # Cluster of related objects with one root
├── Domain Events         # Something notable happened
├── Domain Services       # Operations that don't belong to entities
├── Repositories          # Persistence abstraction
└── Factories            # Object creation logic
```

### Value Objects

Value objects are immutable descriptions of qualities. They have no identity — two value objects with the same attributes are interchangeable.

**Characteristics:**
- Immutable after creation
- No identity (equality based on attributes)
- Self-validating
- Side-effect-free methods

**Example — Money:**

> **Note on `@author {author}`**: `{author}` is a placeholder, never hardcode a fixed author. Resolve it in this order: explicitly given by the user in the current conversation → the prevailing `@author` convention in the repo → `git config user.email` → if none can be determined, ask the user who the author should be and wait for the answer before continuing.

```java
/**
 * Value object representing a monetary amount with currency.
 * Immutable by design — all operations return new instances.
 *
 * @author {author}
 * @date 2026-03-26
 */
public final class Money {

    private final BigDecimal amount;
    private final Currency currency;

    /**
     * Constructor with validation.
     *
     * @param amount   the monetary amount (must not be null, must be >= 0)
     * @param currency the currency code (must not be null, 3 chars ISO code)
     * @author {author}
     * @date 2026-03-26
     */
    public Money(BigDecimal amount, Currency currency) {
        // Guard: validate non-null
        this.amount = Objects.requireNonNull(amount, "amount must not be null");
        this.currency = Objects.requireNonNull(currency, "currency must not be null");
        // Guard: validate non-negative
        if (amount.compareTo(BigDecimal.ZERO) < 0) {
            throw new IllegalArgumentException("amount must not be negative");
        }
        this.amount = amount.stripTrailingZeros();
    }

    /**
     * Adds another money amount.
     *
     * @param other the money to add (must have same currency)
     * @return new Money instance with sum
     * @throws IllegalArgumentException if currencies don't match
     * @author {author}
     * @date 2026-03-26
     */
    public Money add(Money other) {
        // Guard: same currency enforcement
        if (!this.currency.equals(other.currency)) {
            throw new IllegalArgumentException(
                "cannot add different currencies: " + this.currency + " and " + other.currency
            );
        }
        return new Money(this.amount.add(other.amount), this.currency);
    }

    /**
     * Multiplies the amount by a factor.
     *
     * @param factor the multiplication factor
     * @return new Money instance with scaled amount
     * @author {author}
     * @date 2026-03-26
     */
    public Money multiply(double factor) {
        return new Money(
            this.amount.multiply(BigDecimal.valueOf(factor)),
            this.currency
        );
    }

    @Override
    public boolean equals(Object o) {
        // Value objects: equality by all attributes
        if (this == o) return true;
        if (o == null || getClass() != o.getClass()) return false;
        Money money = (Money) o;
        return amount.compareTo(money.amount) == 0
            && currency.equals(money.currency);
    }

    @Override
    public int hashCode() {
        // Immutable fields, safe to cache hash
        return Objects.hash(amount, currency);
    }

    public BigDecimal getAmount() { return amount; }
    public Currency getCurrency() { return currency; }
}
```

### Entities

Entities are objects with a distinct identity that persists across state changes. Identity is primary, not attributes.

**Characteristics:**
- Mutable state
- Identity persists across lifecycle
- Equality by identity (ID), not attributes
- May have invariants that span multiple attributes

**Example — Order:**

```java
/**
 * Entity representing a customer order.
 * Identity is established at creation and never changes.
 *
 * @author {author}
 * @date 2026-03-26
 */
public class Order {

    private final OrderId id;           // Identity — never changes
    private CustomerId customerId;
    private OrderStatus status;
    private List<OrderLine> lines;
    private Money totalAmount;

    /**
     * Creates a new order draft.
     *
     * @param customerId the customer placing the order
     * @author {author}
     * @date 2026-03-26
     */
    public Order(CustomerId customerId) {
        // Identity assigned at creation
        this.id = OrderId.generate();
        this.customerId = Objects.requireNonNull(customerId);
        this.status = OrderStatus.DRAFT;
        this.lines = new ArrayList<>();
        this.totalAmount = new Money(BigDecimal.ZERO, Currency.getInstance("USD"));
    }

    /**
     * Adds a line item to the order.
     *
     * @param productId the product being ordered
     * @param quantity  the quantity (must be > 0)
     * @param unitPrice the price per unit (must not be null)
     * @author {author}
     * @date 2026-03-26
     */
    public void addLine(ProductId productId, int quantity, Money unitPrice) {
        // Invariant: can only add lines to draft orders
        if (this.status != OrderStatus.DRAFT) {
            throw new OrderDomainException("cannot modify order in status: " + this.status);
        }
        // Guard: quantity validation
        if (quantity <= 0) {
            throw new IllegalArgumentException("quantity must be positive");
        }
        OrderLine line = new OrderLine(productId, quantity, unitPrice);
        this.lines.add(line);
        recalculateTotal();
    }

    /**
     * Submits the order for processing.
     *
     * @throws OrderDomainException if order is in invalid state
     * @author {author}
     * @date 2026-03-26
     */
    public void submit() {
        // Invariant: order must have at least one line
        if (this.lines.isEmpty()) {
            throw new OrderDomainException("cannot submit empty order");
        }
        this.status = OrderStatus.SUBMITTED;
    }

    private void recalculateTotal() {
        this.totalAmount = this.lines.stream()
            .map(OrderLine::getSubtotal)
            .reduce(
                new Money(BigDecimal.ZERO, Currency.getInstance("USD")),
                Money::add
            );
    }

    public OrderId getId() { return id; }
    public OrderStatus getStatus() { return status; }
    public List<OrderLine> getLines() { return Collections.unmodifiableList(lines); }
    public Money getTotalAmount() { return totalAmount; }
}
```
