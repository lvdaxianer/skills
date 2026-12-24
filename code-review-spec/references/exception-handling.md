# Exception Handling Examples

## Java

```java
try {
    // Business logic
} catch (SpecificException e) {
    // Handle specific exception and preserve cause
    throw new BusinessException("Human-readable error message", e);
}

// Exception chaining
throw new BusinessException("Original error context", causeException);
```

## Go

```go
result, err := doSomething()
if err != nil {
    // Wrap specific error with %w to preserve the chain
    return fmt.Errorf("operation failed: %w", err)
}
```

## TypeScript / Vue

```typescript
try {
    // Business logic
} catch (error) {
    // Handle specific error types; rethrow others
    if (error instanceof SpecificException) {
        throw new BusinessException("Human-readable error message", error);
    }
    throw error;
}
```

```typescript
// Error handling in a Vue composable
const fetchUser = async (userId: number): Promise<User> => {
    try {
        const response = await api.getUser(userId);
        return response.data;
    } catch (error) {
        if (error instanceof NotFoundError) {
            throw new UserNotFoundException(`User ${userId} not found`, error);
        }
        throw error;
    }
};
```

## Python

```python
try:
    # Business logic
    pass
except SpecificException as e:
    # Handle specific exception with explicit cause chaining
    raise BusinessException("Human-readable error message") from e

# Exception chaining
raise BusinessException("Original error context") from cause_exception
```
