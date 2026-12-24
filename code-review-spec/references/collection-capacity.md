# Collection Initial Capacity Standard

> **Mandatory**: Specify a sensible initial capacity when creating collections to avoid unnecessary resizing overhead.

## How Resizing Works

Default collection capacities are usually small (e.g. Java ArrayList defaults to 10), and exceeding capacity triggers a resize:
- **Resize cost**: allocate a new backing array + copy old elements
- **Performance impact**: repeated resizes add memory allocations and CPU work
- **Memory waste**: resizing can also reserve far more capacity than needed

## Java Examples

```java
// Wrong: no initial capacity specified
List<User> users = new ArrayList<>();  // Default capacity 10
Map<Long, User> userMap = new HashMap<>();  // Default capacity 16

// Correct: size for the expected element count
int expectedSize = 100;
List<User> users = new ArrayList<>(expectedSize);
Map<Long, User> userMap = new HashMap<>(expectedSize);

// Correct: HashMap capacity = expectedSize / loadFactor + 1
// Default loadFactor is 0.75
int expectedElements = 100;
int mapCapacity = (int) (expectedElements / 0.75) + 1;
Map<Long, User> userMap = new HashMap<>(mapCapacity);

// Correct: collection factory methods (Java 9+)
List<User> users = List.of(user1, user2, user3);  // Fixed-size, immutable
Set<User> userSet = Set.of(user1, user2, user3);

// Correct: Guava convenience helpers
List<User> users = Lists.newArrayListWithExpectedSize(100);
Map<Long, User> userMap = Maps.newHashMapWithExpectedSize(100);
```

### Default Capacities and Growth Factors

| Collection Type | Default Capacity | Growth Policy |
|----------|----------|----------|
| ArrayList | 10 | 1.5x |
| HashMap | 16 | 2x |
| HashSet | 16 | 2x |
| LinkedList | 0 | No resize (linked nodes) |
| TreeMap | 0 | No resize (red-black tree) |

### Capacity Formula

```java
// ArrayList: specify directly
List<T> list = new ArrayList<>(expectedSize);

// HashMap/HashSet: account for loadFactor
// Capacity = expectedSize / loadFactor + 1
int capacity = (int) (expectedSize / 0.75f) + 1;
Map<K, V> map = new HashMap<>(capacity);
Set<T> set = new HashSet<>(capacity);
```

## TypeScript Examples

```typescript
// TypeScript/JavaScript Arrays are dynamic and need no capacity
// But pre-allocation can still avoid repeated growth

// Wrong: appending one by one without pre-allocation
const users: User[] = [];
for (let i = 0; i < 100; i++) {
    users.push(fetchUser(i));  // May resize multiple times
}

// Correct: pre-allocate with new Array + fill + map
const users: User[] = new Array(100).fill(null).map((_, i) => fetchUser(i));

// Correct: Array.from
const users: User[] = Array.from({ length: 100 }, (_, i) => fetchUser(i));

// Map/Set need no upfront capacity
const userMap = new Map<number, User>();
const userSet = new Set<User>();
```

## Python Examples

```python
# Python lists are dynamic arrays — capacity cannot be set explicitly
# But pre-sizing avoids repeated growth

# Wrong: repeated append on an empty list
users = []
for i in range(100):
    users.append(fetch_user(i))  # May resize multiple times

# Correct: pre-allocated slots
users = [None] * 100
for i in range(100):
    users[i] = fetch_user(i)

# Correct: list comprehension (preferred)
users = [fetch_user(i) for i in range(100)]

# dict/set need no pre-sizing
user_dict = {}
user_set = set()
```

## Go Examples

```go
// Go slices accept an explicit capacity via make

// Wrong: no capacity hint — repeated growth
users := []User{}
for i := 0; i < 100; i++ {
    users = append(users, fetchUser(i))
}

// Correct: make with length 0 and capacity 100
users := make([]User, 0, 100)
for i := 0; i < 100; i++ {
    users = append(users, fetchUser(i))
}

// Correct: make with fixed length 100
users := make([]User, 100)
for i := 0; i < 100; i++ {
    users[i] = fetchUser(i)
}

// Map initial capacity hint
userMap := make(map[int64]User, 100)
```

## Capacity Selection Rules

| Scenario | Capacity Choice |
|------|----------|
| Exact count known | Use that count |
| Approximate range known | Use upper bound |
| Completely unknown | Use a modest heuristic or default |
| Very large dataset | Process in batches — avoid giant in-memory collections |

## Special Cases

### Uncertain Data Size

```java
// Wrong: blindly huge capacity wastes memory
List<User> users = new ArrayList<>(10000);  // Might only hold 10 items

// Correct: sensible default sizing when truly unknown
List<User> users = new ArrayList<>();

// Correct: when estimating a range, use a conservative bound
List<User> users = new ArrayList<>(Math.max(10, estimatedSize / 10));
```

### During Batch Operations

```java
// Correct: size result collection to input batch size
public List<User> batchProcess(List<Long> userIds) {
    List<User> results = new ArrayList<>(userIds.size());
    for (Long id : userIds) {
        results.add(fetchUser(id));
    }
    return results;
}
```

### HashMap Capacity Calculation

```java
// Correct: exact HashMap capacity formula
public static int calculateHashMapCapacity(int expectedSize, float loadFactor) {
    return (int) (expectedSize / loadFactor) + 1;
}

// Example usage
int expectedUsers = 1000;
int capacity = calculateHashMapCapacity(expectedUsers, 0.75f);
Map<Long, User> userMap = new HashMap<>(capacity);
```

## Capacity Checklist

| Check Item | Description |
|--------|------|
| Initial capacity set | Collections are created with a sensible initial capacity |
| Capacity reasonable | Capacity matches expected data volume |
| No over-allocation | Capacity is not wildly larger than actual need |
| Map loadFactor considered | HashMap/HashSet capacity accounts for load factor |
