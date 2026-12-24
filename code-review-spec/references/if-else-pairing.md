# If-Else Branch Handling Examples

## Basic Principles

- An if statement must cover all branches that need handling.
- When an if branch sets a value, switches state, handles an error, performs a fallback, or logs something critical, else must be written with sensible handling.
- Else may be omitted only when it genuinely has no executable logic, needs no default/fallback value, and creates no risk of uninitialized values, null values, inconsistent state, resource leaks, or missing critical logs.
- Never write an empty else, meaningless comment, or placeholder statement just to satisfy a formal requirement.

## Correct Examples

### Java

```java
// Correct: if sets a value, else sets a fallback value
int result;
if (condition) {
    result = calculateValue();  // Normal computed result
} else {
    result = fallbackValue();  // Fallback value
}

// Correct: if has value, else sets empty/default state
String displayName;
if (user != null) {
    displayName = user.getName();
} else {
    displayName = "Guest";  // Sensible display value for empty state
}

// Correct: boolean assignment
boolean isActive;
if (status == Status.ENABLED) {
    isActive = true;
} else {
    isActive = false;  // All other statuses map to false
}

// Correct: business enum value
OrderStatus status;
if (isPaid) {
    status = OrderStatus.PAID;
} else {
    status = OrderStatus.UNPAID;  // Unpaid state
}

// Correct: else has no real logic and is omitted
if (cache.containsKey(key)) {
    refreshExpireTime(key);
}
```

### TypeScript

```typescript
// Correct: if sets a value, else sets an alternative
const discount = isMember ? calculateDiscount() : 0;  // No discount for non-members

// Correct: else sets a sensible default
let userName: string;
if (currentUser) {
    userName = currentUser.name;
} else {
    userName = "Guest";  // Sensible display value for empty state
}

// Correct: fallback handling
const config = isConfigLoaded ? loadedConfig : defaultConfig;

// Correct: else has no real logic and is omitted
if (shouldTrackEvent) {
    trackEvent(eventName);
}
```

### Python

```python
# Correct: if sets a value, else sets an alternative
result = calculate_value() if condition else fallback_value()

# Correct: else sets empty/default state
items = fetch_items() if has_items else []

# Correct: business logic branch
status = OrderStatus.PAID if is_paid else OrderStatus.PENDING

# Correct: else has no real logic and is omitted
if should_record_metric:
    record_metric(metric_name)
```

## Wrong Examples

### Java

```java
// Wrong: if without else, missing required branch handling
int result;
if (condition) {
    result = calculateValue();  // Only handles condition=true
}
// result may be uninitialized

// Wrong: missing required else handling
boolean isValid;
if (value > 0) {
    isValid = true;
}
// isValid is not handled when false

// Wrong: using early return instead of else obscures pairing
if (user != null) {
    return user.getName();
}
return "Guest";  // Less clear and more error-prone than an explicit if-else pair
```

### TypeScript

```typescript
// Wrong: if without else, missing required branch handling
let result: number;
if (condition) {
    result = 100;
}
// result may be undefined

// Wrong: missing required else branch
let status: string;
if (isSuccess) {
    status = "success";
}
// Should be: else { status = "failure"; }
```

### Python

```python
# Wrong: if without else, missing required branch handling
result = None
if condition:
    result = calculate_value()
# result may still be None in the else case
```

## Reasonable Value Types for the Else Branch

| Scenario | Possible Else Value |
|------|------------------|
| Empty state | Empty string `""`, `null`, empty collection `[]` |
| Default value | `0`, `false`, `DEFAULT_VALUE` |
| Alternative value | `fallbackValue()`, alternate data source |
| Fallback value | `defaultConfig`, `ERROR_CODE` |
| Business enum | `OrderStatus.UNPAID`, `UserRole.GUEST` |
| Null safety | `Optional.empty()`, `Result.Err()` |
