# Code Duplication Detection Standard

> **Mandatory**: When identical or similar code appears multiple times, extract it into a shared method/function.

## Duplication Thresholds

| Duplication Level | Requirement |
|----------|----------|
| Identical code block ≥ 3 places | **Must** extract into a shared method |
| Similar code block ≥ 2 places | **Should** extract, distinguishing differences via parameters |
| Similar structure, different logic | Consider template method pattern |

## Correct Examples

### Java — Extract Shared Template

```java
// Wrong: duplicated flow scattered across methods
public class OrderService {
    public void processOrder(Order order) {
        log.info("[OrderProcess] start order: {}", order.getId());
        try {
            validateOrder(order);
            calculatePrice(order);
            saveOrder(order);
            log.info("[OrderProcess] order succeeded: {}", order.getId());
        } catch (Exception e) {
            log.error("[OrderProcess] order failed: {}", order.getId(), e);
        }
    }

    public void processRefund(Refund refund) {
        log.info("[RefundProcess] start refund: {}", refund.getId());
        try {
            validateRefund(refund);
            calculateRefundAmount(refund);
            saveRefund(refund);
            log.info("[RefundProcess] refund succeeded: {}", refund.getId());
        } catch (Exception e) {
            log.error("[RefundProcess] refund failed: {}", refund.getId(), e);
        }
    }
}

// Correct: extract a shared processing template
public abstract class ProcessTemplate<T> {

    protected abstract void validate(T entity);
    protected abstract void process(T entity);
    protected abstract void save(T entity);
    protected abstract String getProcessName();
    protected abstract String getEntityId(T entity);

    public void execute(T entity) {
        String processName = getProcessName();
        String entityId = getEntityId(entity);

        log.info("[{}] start: {}", processName, entityId);
        try {
            validate(entity);
            process(entity);
            save(entity);
            log.info("[{}] succeeded: {}", processName, entityId);
        } catch (Exception e) {
            log.error("[{}] failed: {}", processName, entityId, e);
            throw e;
        }
    }
}

public class OrderProcessor extends ProcessTemplate<Order> {
    @Override
    protected String getProcessName() { return "OrderProcess"; }
    @Override
    protected String getEntityId(Order order) { return order.getId(); }
    // Other implementations...
}
```

### TypeScript — Extract Shared Function

```typescript
// Wrong: repeated API call logic in multiple places
async function fetchUser(id: number): Promise<User> {
    try {
        const response = await fetch(`/api/users/${id}`);
        if (!response.ok) {
            throw new Error(`Request failed: ${response.status}`);
        }
        return response.json();
    } catch (error) {
        console.error(`Failed to fetch user:`, error);
        throw error;
    }
}

async function fetchOrder(id: number): Promise<Order> {
    try {
        const response = await fetch(`/api/orders/${id}`);
        if (!response.ok) {
            throw new Error(`Request failed: ${response.status}`);
        }
        return response.json();
    } catch (error) {
        console.error(`Failed to fetch order:`, error);
        throw error;
    }
}

// Correct: extract a shared request helper
async function fetchApi<T>(endpoint: string, resourceName: string): Promise<T> {
    try {
        const response = await fetch(endpoint);
        if (!response.ok) {
            throw new Error(`Request failed: ${response.status}`);
        }
        return response.json();
    } catch (error) {
        console.error(`Failed to fetch ${resourceName}:`, error);
        throw error;
    }
}

async function fetchUser(id: number): Promise<User> {
    return fetchApi<User>(`/api/users/${id}`, "user");
}

async function fetchOrder(id: number): Promise<Order> {
    return fetchApi<Order>(`/api/orders/${id}`, "order");
}
```

### Python — Extract Shared Logic

```python
# Wrong: repeated data transformation loops
def process_users(users: list[dict]) -> list[User]:
    results = []
    for user_dict in users:
        user = User(
            id=user_dict["id"],
            name=user_dict["name"],
            email=user_dict["email"],
            created_at=datetime.strptime(user_dict["created_at"], "%Y-%m-%d")
        )
        results.append(user)
    return results

def process_orders(orders: list[dict]) -> list[Order]:
    results = []
    for order_dict in orders:
        order = Order(
            id=order_dict["id"],
            user_id=order_dict["user_id"],
            amount=float(order_dict["amount"]),
            created_at=datetime.strptime(order_dict["created_at"], "%Y-%m-%d")
        )
        results.append(order)
    return results

# Correct: extract generic transformation helpers
def parse_datetime(date_str: str) -> datetime:
    """Shared date parsing helper."""
    return datetime.strptime(date_str, "%Y-%m-%d")

def transform_list(data_list: list[dict], transformer: Callable[[dict], T]) -> list[T]:
    """Shared list mapping helper."""
    return [transformer(item) for item in data_list]

def transform_user(user_dict: dict) -> User:
    return User(
        id=user_dict["id"],
        name=user_dict["name"],
        email=user_dict["email"],
        created_at=parse_datetime(user_dict["created_at"])
    )

def process_users(users: list[dict]) -> list[User]:
    return transform_list(users, transform_user)
```

### Go — Extract Shared Handler

```go
// Wrong: duplicated error handling and logging
func ProcessOrder(order Order) error {
    log.Printf("[OrderProcess] start: %d", order.ID)
    err := validateOrder(order)
    if err != nil {
        log.Printf("[OrderProcess] validation failed: %d, %v", order.ID, err)
        return err
    }
    err = saveOrder(order)
    if err != nil {
        log.Printf("[OrderProcess] save failed: %d, %v", order.ID, err)
        return err
    }
    log.Printf("[OrderProcess] succeeded: %d", order.ID)
    return nil
}

func ProcessRefund(refund Refund) error {
    log.Printf("[RefundProcess] start: %d", refund.ID)
    err := validateRefund(refund)
    if err != nil {
        log.Printf("[RefundProcess] validation failed: %d, %v", refund.ID, err)
        return err
    }
    // ... repeated structure
    return nil
}

// Correct: extract a shared processor template
type Processor interface {
    Validate() error
    Process() error
    Save() error
    GetProcessName() string
    GetEntityID() string
}

func ExecuteProcess(p Processor) error {
    name := p.GetProcessName()
    id := p.GetEntityID()

    log.Printf("[%s] start: %s", name, id)

    if err := p.Validate(); err != nil {
        log.Printf("[%s] validation failed: %s, %v", name, id, err)
        return err
    }

    if err := p.Process(); err != nil {
        log.Printf("[%s] processing failed: %s, %v", name, id, err)
        return err
    }

    if err := p.Save(); err != nil {
        log.Printf("[%s] save failed: %s, %v", name, id, err)
        return err
    }

    log.Printf("[%s] succeeded: %s", name, id)
    return nil
}
```

## Template Method Pattern Example

### Java

```java
// Correct: template method handles a fixed sequence of steps
public abstract class DataImporter {

    // Template method: defines the fixed pipeline
    public final void importData(String filePath) {
        List<String> lines = readFile(filePath);
        List<Object> data = parseLines(lines);
        validateData(data);
        saveData(data);
        logImportResult(data.size());
    }

    // Steps implemented by subclasses
    protected abstract List<Object> parseLines(List<String> lines);
    protected abstract void validateData(List<Object> data);
    protected abstract void saveData(List<Object> data);

    // Shared private helpers
    private List<String> readFile(String filePath) {
        // Generic file reading logic
    }

    private void logImportResult(int count) {
        log.info("Import finished, {} rows", count);
    }
}

public class UserImporter extends DataImporter {
    @Override
    protected List<Object> parseLines(List<String> lines) {
        // User-specific parsing logic
    }

    @Override
    protected void validateData(List<Object> data) {
        // User-specific validation logic
    }

    @Override
    protected void saveData(List<Object> data) {
        // User-specific persistence logic
    }
}
```

## How to Detect Duplication

### Manual Detection

1. **Look during code review**: similar block structures
2. **Check before refactoring**: search for identical or similar snippets
3. **IDE support**: use built-in duplicate-code inspection

### Tooling

| Language | Recommended Tools |
|------|----------|
| Java | PMD, SonarQube, IntelliJ IDEA |
| TypeScript | ESLint (duplicate detection rules), SonarQube |
| Python | pylint (`duplicate-code`), SonarQube |
| Go | go vet, golangci-lint (dupl) |

## Refactoring Principles

| Principle | Explanation |
|------|------|
| Single responsibility | Extracted method does one thing only |
| Clear naming | Method name accurately describes behavior |
| Sensible parameters | Use a parameter object for complex inputs |
| Keep concise | Extracted method stays ≤ 20 lines |
| Test coverage | Extracted method must have unit tests |
