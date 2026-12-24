# String Concatenation Standard

> **Mandatory**: Using `+` or `concat` to concatenate strings inside loops is forbidden — use StringBuilder/StringBuffer or the language's string-joining method.

## Performance Impact

Strings are immutable — every concatenation allocates a new object:
- **Memory overhead**: new string object per concatenation
- **GC pressure**: many temporary objects burden garbage collection
- **Performance drop**: in-loop concatenation degrades at O(n²)

## Java Examples

```java
// Wrong: + concatenation inside a loop
String result = "";
for (String item : items) {
    result += item;  // Allocates new object every iteration — terrible
}

// Wrong: concat inside a loop
String result = "";
for (String item : items) {
    result = result.concat(item);  // Also allocates new objects
}

// Correct: StringBuilder
StringBuilder builder = new StringBuilder(items.size() * 20);  // Estimated capacity
for (String item : items) {
    builder.append(item);
}
String result = builder.toString();

// Correct: String.join (simple cases)
String result = String.join(",", items);

// Correct: Collectors.joining (stream pipeline)
String result = items.stream()
    .collect(Collectors.joining(","));

// Correct: StringBuffer (shared across threads)
StringBuffer buffer = new StringBuffer();
for (String item : items) {
    buffer.append(item);
}
String result = buffer.toString();
```

### StringBuilder vs StringBuffer

| Type | Thread-safe | Performance | When to Use |
|------|----------|------|----------|
| StringBuilder | No | Faster | Single thread, inside methods |
| StringBuffer | Yes | Slower | Shared across multiple threads |

### Choosing by Scenario

```java
// Scenario: few concatenations (≤ 3) — + is fine and JIT-optimized
String message = "User " + userName + " logged in";

// Scenario: concatenation inside a loop — use StringBuilder
StringBuilder builder = new StringBuilder();
for (Item item : items) {
    builder.append(item.getName()).append(",");
}

// Scenario: collection to comma-separated string — String.join
String names = String.join(",", userNames);

// Scenario: complex formatting — String.format or MessageFormat
String message = String.format("User %s logged in at %s from IP %s",
    userName, loginTime, ipAddress);
```

## TypeScript Examples

```typescript
// Wrong: += in a loop
let result = "";
for (const item of items) {
    result += item;  // Creates new strings repeatedly
}

// Correct: array + join
const result = items.join("");

// Correct: array + join with separator
const result = items.join(",");

// Correct: template literal (few interpolations)
const message = `User ${userName} logged in`;

// Correct: Array.from + join (generated sequences)
const result = Array.from({ length: 100 }, (_, i) => `item${i}`).join(",");
```

### Template Literals vs String Concatenation

```typescript
// Wrong: many + concatenations
const message = "User " + userName + " logged in at " + time + ", IP: " + ip;

// Correct: template literal (recommended)
const message = `User ${userName} logged in at ${time}, IP: ${ip}`;

// Correct: multiline template literal
const html = `
<div class="user-card">
    <span>${userName}</span>
    <span>${email}</span>
</div>
`;
```

## Python Examples

```python
# Wrong: += in a loop
result = ""
for item in items:
    result += item  # New string every iteration

# Correct: join
result = "".join(items)

# Correct: join with separator
result = ",".join(items)

# Correct: list comprehension + join
result = ",".join([item.name for item in items])

# Correct: f-string (few interpolations, preferred)
message = f"User {user_name} logged in"

# Correct: format (complex formatting)
message = "User {} logged in at {}, IP: {}".format(user_name, time, ip)
```

### f-string vs format vs %

```python
# Preferred order: f-string > format > %

# Correct: f-string (Python 3.6+, best performance)
message = f"User {user_name} logged in"

# Correct: format (Python 3.0+)
message = "User {} logged in".format(user_name)

# Avoid: % formatting (legacy syntax)
message = "User %s logged in" % user_name
```

## Go Examples

```go
// Wrong: += in a loop
result := ""
for _, item := range items {
    result += item  // New string every iteration
}

// Correct: strings.Join
result := strings.Join(items, "")

// Correct: strings.Join with separator
result := strings.Join(items, ",")

// Correct: strings.Builder (Go 1.10+)
var builder strings.Builder
builder.Grow(1000)  // Pre-size to reduce growth
for _, item := range items {
    builder.WriteString(item)
}
result := builder.String()

// Correct: fmt.Sprintf for formatting
message := fmt.Sprintf("User %s logged in at %s", userName, loginTime)
```

### strings.Builder Best Practices

```go
func buildMessage(items []string) string {
    var builder strings.Builder

    // Pre-grow capacity (optional, improves performance)
    totalLen := 0
    for _, item := range items {
        totalLen += len(item)
    }
    builder.Grow(totalLen)

    for _, item := range items {
        builder.WriteString(item)
    }

    return builder.String()
}
```

## Selection Guide

### Java

| Scenario | Recommended |
|------|----------|
| Few concatenations (≤ 3) | Direct `+` |
| Inside loops | `StringBuilder` |
| Collection to string | `String.join()` or `Collectors.joining()` |
| Formatted string | `String.format()` |
| Multi-threaded builder | `StringBuffer` |

### TypeScript

| Scenario | Recommended |
|------|----------|
| Few concatenations | Template literal `${}` |
| Inside loops | Array collect + `join()` |
| Multi-line strings | Template literal |
| Formatted strings | Template literal |

### Python

| Scenario | Recommended |
|------|----------|
| Few concatenations | `f-string` |
| Inside loops | `join()` |
| Formatted strings | `f-string` or `format()` |
| Logging args | `%s` lazy args (logging module) |

### Go

| Scenario | Recommended |
|------|----------|
| Few concatenations | Direct `+` or `fmt.Sprintf` |
| Inside loops | `strings.Builder` |
| Collection to string | `strings.Join` |
| Formatted strings | `fmt.Sprintf` |

## Performance Comparison Examples

### Java Benchmark

```java
// Concatenating 10,000 strings

// Approach 1: + in loop (wrong)
String result = "";
for (int i = 0; i < 10000; i++) {
    result += "item" + i;
}
// Time: ~500ms (O(n²))

// Approach 2: StringBuilder (correct)
StringBuilder builder = new StringBuilder(50000);
for (int i = 0; i < 10000; i++) {
    builder.append("item").append(i);
}
String result = builder.toString();
// Time: ~1ms (O(n))
```

### Python Benchmark

```python
import time

# Approach 1: + in loop (wrong)
start = time.time()
result = ""
for i in range(10000):
    result += f"item{i}"
print(f"+= time: {time.time() - start:.3f}s")  # ~0.5s (typical CPython)

# Approach 2: join (correct)
start = time.time()
result = "".join([f"item{i}" for i in range(10000)])
print(f"join time: {time.time() - start:.3f}s")  # ~0.001s
```
