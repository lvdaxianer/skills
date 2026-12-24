# Batch Processing Examples

> **General rule**: Where batch processing applies, processing one item at a time in a for loop is forbidden.

## Java

```java
// Wrong: per-item processing in a for loop
for (User user : users) {
    userRepository.save(user);
}

// Correct: batch processing
userRepository.saveAll(users);
```

```java
// Wrong: per-item query in a for loop
for (Long id : ids) {
    User user = userRepository.findById(id);
    // Handling logic
}

// Correct: batch query
List<User> users = userRepository.findAllById(ids);
```

## Python

```python
# Wrong: per-item processing in a for loop
for item in items:
    process_item(item)

# Correct: batch processing
process_batch(items)
```

```python
# Wrong: per-item insert in a for loop
for record in records:
    db.insert(record)

# Correct: batch insert
db.insert_many(records)
```

## TypeScript

```typescript
// Wrong: per-item processing in a for loop
for (const id of ids) {
    await api.delete(id);
}

// Correct: batch processing
await api.deleteBatch(ids);
```

```typescript
// Wrong: per-item query in a for loop
for (const id of ids) {
    const item = await db.findById(id);
}

// Correct: batch query
const items = await db.findByIds(ids);
```
