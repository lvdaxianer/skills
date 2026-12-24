# Constants and Magic Numbers Standard

> **Mandatory**: Using magic numbers or magic strings directly in code is forbidden — define constants or enums.

## What Is a Magic Number?

**Magic number**: A number or string literal appearing directly in code with unclear meaning.

```java
// Magic value examples
if (status == 1) { ... }           // Which status is 1?
if (age > 18) { ... }              // What does 18 mean?
if (type.equals("A")) { ... }      // Which type is "A"?
setTimeout(3000);                   // 3000 ms? Why 3000?
```

## Correct Examples

### Java — Constants and Enums

```java
// Wrong: magic numbers and strings
public class OrderService {
    public void processOrder(Order order) {
        if (order.getStatus() == 1) {  // What is 1?
            // Handling logic
        }
        if (order.getType().equals("A")) {  // What is "A"?
            // Handling logic
        }
        if (order.getAmount() > 10000) {  // What threshold is 10000?
            // Handling logic
        }
    }
}

// Correct: named constants
public class OrderConstants {
    // Status constants
    public static final int STATUS_CREATED = 1;
    public static final int STATUS_PAID = 2;
    public static final int STATUS_SHIPPED = 3;
    public static final int STATUS_COMPLETED = 4;

    // Business thresholds
    public static final BigDecimal HIGH_VALUE_THRESHOLD = new BigDecimal("10000");
    public static final int TIMEOUT_SECONDS = 30;
}

// Correct: enums (recommended)
public enum OrderStatus {
    CREATED(1, "Created"),
    PAID(2, "Paid"),
    SHIPPED(3, "Shipped"),
    COMPLETED(4, "Completed");

    private final int code;
    private final String description;

    OrderStatus(int code, String description) {
        this.code = code;
        this.description = description;
    }

    public int getCode() { return code; }
    public String getDescription() { return description; }
}

public enum OrderType {
    NORMAL("A", "Regular order"),
    VIP("B", "VIP order"),
    GROUP("C", "Group-buy order");

    private final String code;
    private final String description;

    // Constructor and getters...
}

// Using enums
public class OrderService {
    public void processOrder(Order order) {
        if (order.getStatus() == OrderStatus.CREATED.getCode()) {
            // Handle newly created order
        }
        if (order.getType() == OrderType.NORMAL.getCode()) {
            // Handle regular order
        }
        if (order.getAmount().compareTo(OrderConstants.HIGH_VALUE_THRESHOLD) > 0) {
            // Handle high-value order
        }
    }
}
```

### TypeScript — Constants and Enums

```typescript
// Wrong: magic numbers and strings
function processOrder(order: Order): void {
    if (order.status === 1) { ... }
    if (order.type === 'A') { ... }
    if (order.amount > 10000) { ... }
}

// Correct: constant objects
const ORDER_STATUS = {
    CREATED: 1,
    PAID: 2,
    SHIPPED: 3,
    COMPLETED: 4,
} as const;

const ORDER_TYPE = {
    NORMAL: 'A',
    VIP: 'B',
    GROUP: 'C',
} as const;

const BUSINESS_THRESHOLD = {
    HIGH_VALUE: 10000,
    TIMEOUT_MS: 30000,
} as const;

// Correct: enums (recommended)
enum OrderStatus {
    CREATED = 1,
    PAID = 2,
    SHIPPED = 3,
    COMPLETED = 4,
}

enum OrderType {
    NORMAL = 'A',
    VIP = 'B',
    GROUP = 'C',
}

// Using constants
function processOrder(order: Order): void {
    if (order.status === ORDER_STATUS.CREATED) { ... }
    if (order.type === ORDER_TYPE.NORMAL) { ... }
    if (order.amount > BUSINESS_THRESHOLD.HIGH_VALUE) { ... }
}
```

### Python — Constants and Enums

```python
from enum import Enum

# Wrong: magic numbers and strings
def process_order(order: dict) -> None:
    if order["status"] == 1: ...
    if order["type"] == "A": ...
    if order["amount"] > 10000: ...

# Correct: module-level constants
ORDER_STATUS_CREATED = 1
ORDER_STATUS_PAID = 2
ORDER_STATUS_SHIPPED = 3
ORDER_STATUS_COMPLETED = 4

ORDER_TYPE_NORMAL = "A"
ORDER_TYPE_VIP = "B"

HIGH_VALUE_THRESHOLD = 10000

# Correct: enums (recommended)
class OrderStatus(Enum):
    CREATED = 1
    PAID = 2
    SHIPPED = 3
    COMPLETED = 4

class OrderType(Enum):
    NORMAL = "A"
    VIP = "B"
    GROUP = "C"

# Using enums
def process_order(order: dict) -> None:
    if order["status"] == OrderStatus.CREATED.value: ...
    if order["type"] == OrderType.NORMAL.value: ...
```

### Go — Constants

```go
// Wrong: magic numbers and strings
func ProcessOrder(order Order) error {
    if order.Status == 1 { ... }
    if order.Type == "A" { ... }
    if order.Amount > 10000 { ... }
}

// Correct: grouped constants
const (
    OrderStatusCreated   = 1
    OrderStatusPaid      = 2
    OrderStatusShipped   = 3
    OrderStatusCompleted = 4
)

const (
    OrderTypeNormal = "A"
    OrderTypeVIP    = "B"
    OrderTypeGroup  = "C"
)

const (
    HighValueThreshold = 10000
    TimeoutSeconds     = 30
)

// Correct: iota for sequential constants
const (
    StatusCreated Status = iota + 1  // 1
    StatusPaid                          // 2
    StatusShipped                       // 3
    StatusCompleted                     // 4
)

// Using constants
func ProcessOrder(order Order) error {
    if order.Status == OrderStatusCreated { ... }
    if order.Type == OrderTypeNormal { ... }
    if order.Amount > HighValueThreshold { ... }
}
```

## Constant Definition Standards

### Naming Convention

| Language | Constant Naming | Example |
|------|----------|------|
| Java | UPPER_SNAKE_CASE | `MAX_RETRY_COUNT` |
| TypeScript | UPPER_SNAKE_CASE or camelCase | `MAX_RETRY_COUNT` / `maxRetryCount` |
| Python | UPPER_SNAKE_CASE | `MAX_RETRY_COUNT` |
| Go | PascalCase or UPPER_SNAKE_CASE | `MaxRetryCount` / `MAX_RETRY_COUNT` |

### Organizing Constants

```java
// Correct: group by business domain
public class OrderConstants {
    // Status-related
    public static final int STATUS_CREATED = 1;
    public static final int STATUS_PAID = 2;

    // Type-related
    public static final String TYPE_NORMAL = "A";
    public static final String TYPE_VIP = "B";

    // Threshold-related
    public static final BigDecimal HIGH_VALUE_THRESHOLD = new BigDecimal("10000");
}

// Correct: global constants in their own file
public class GlobalConstants {
    public static final int MAX_RETRY_COUNT = 3;
    public static final int DEFAULT_TIMEOUT_MS = 30000;
    public static final String DEFAULT_CHARSET = "UTF-8";
}
```

## Enum vs Constant Choice

| Scenario | Recommended |
|------|------|
| Fixed small set of options needing type safety | **Enum** |
| Options carry associated metadata/description | **Enum** |
| Single numeric threshold | **Constant** |
| Configuration-style parameter | **Constant** |
| Need to iterate all values | **Enum** |

## Special Cases

### Time / Date Durations

```java
// Wrong: magic numbers
setTimeout(3000);  // 3s? 30s?
scheduleAt(86400000);  // One day?

// Correct: named time constants
public class TimeConstants {
    public static final long SECOND_MS = 1000L;
    public static final long MINUTE_MS = 60 * SECOND_MS;
    public static final long HOUR_MS = 60 * MINUTE_MS;
    public static final long DAY_MS = 24 * HOUR_MS;

    public static final int DEFAULT_TIMEOUT_SECONDS = 30;
}

setTimeout(TimeConstants.DEFAULT_TIMEOUT_SECONDS * TimeConstants.SECOND_MS);
```

### HTTP Status Codes

```typescript
// Wrong
if (response.status === 200) { ... }
if (response.status === 404) { ... }

// Correct: standard enum or constant map
const HTTP_STATUS = {
    OK: 200,
    CREATED: 201,
    BAD_REQUEST: 400,
    UNAUTHORIZED: 401,
    NOT_FOUND: 404,
    INTERNAL_ERROR: 500,
} as const;

if (response.status === HTTP_STATUS.OK) { ... }
```

### Business Rule Thresholds

```java
// Wrong: hardcoded business rule
if (order.getAmount() > 10000) {
    applyVIPDiscount();
}

// Correct: business rule constants
public class BusinessRuleConstants {
    // VIP order amount threshold
    public static final BigDecimal VIP_ORDER_THRESHOLD = new BigDecimal("10000");

    // VIP discount multiplier
    public static final BigDecimal VIP_DISCOUNT_RATE = new BigDecimal("0.9");

    // Max orders per regular user
    public static final int MAX_ORDERS_PER_USER = 100;
}

if (order.getAmount().compareTo(BusinessRuleConstants.VIP_ORDER_THRESHOLD) > 0) {
    applyVIPDiscount();
}
```
