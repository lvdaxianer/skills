# No Remote Service or DB Calls Inside Loops — Examples

> **General rule**: Directly calling remote services or connecting to a database inside loop structures such as `for`, `map`, `forEach`, or `filter` is forbidden.

## Correct Examples

### Java

```java
// Correct: batch fetch first, then loop in memory
List<User> users = userRepository.findAllById(ids);  // Batch query
List<UserDTO> results = new ArrayList<>();
for (User user : users) {
    UserDTO dto = transform(user);  // In-memory operation only
    results.add(dto);
}
```

### TypeScript

```typescript
// Correct: batch fetch first, then loop in memory
const users = await userService.findByIds(userIds);  // Batch query
const results = users.map(user => transform(user));   // In-memory operation only
```

### Python

```python
# Correct: batch fetch first, then loop in memory
users = user_repository.find_all_by_ids(user_ids)  # Batch query
results = [transform(user) for user in users]       # In-memory operation only
```

### Go

```go
// Correct: batch fetch first, then loop in memory
users := userRepository.FindAllByIDs(ids)  // Batch query
for _, user := range users {
    results = append(results, transform(user))  // In-memory operation only
}
```

## Wrong Examples

### Java

```java
// Wrong: database call inside a for loop
for (Long id : ids) {
    User user = userRepository.findById(id);  // One DB query per record
}

// Wrong: remote service call inside forEach
userIds.forEach(id -> {
    remoteService.getUserDetail(id);  // One remote call per record
});
```

### TypeScript

```typescript
// Wrong: remote service call inside map
const results = userIds.map(async id => {
    return await remoteService.getUserDetail(id);  // One remote call per record
});

// Wrong: database call inside filter
const activeUsers = userIds.filter(id => {
    return database.isUserActive(id);  // One DB query per record
});
```

### Python

```python
# Wrong: remote service call inside a for loop
for user_id in user_ids:
    user = api.get_user(user_id)  # One remote call per record

# Wrong: database call inside a list comprehension
active_users = [u for u in db.get_all_users() if db.is_active(u.id)]  # One DB query per record
```

### Go

```go
// Wrong: remote service call inside a for loop
for _, id := range ids {
    user, _ := remoteService.GetUserDetail(id)  // One remote call per record
}
```

## Sliding-Window Batching Example

### Java

```java
// Correct: chunked processing, 100 items per batch
private static final int BATCH_SIZE = 100;

public void processUsers(List<Long> userIds) {
    // Process large lists in chunks to avoid loading/processing everything at once
    for (int i = 0; i < userIds.size(); i += BATCH_SIZE) {
        List<Long> batch = userIds.subList(i, Math.min(i + BATCH_SIZE, userIds.size()));
        processBatch(batch);  // Each chunk still uses a batch operation
    }
}
```
