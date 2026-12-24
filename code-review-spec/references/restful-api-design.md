# RESTful API Design Standard — Code Examples

> Corresponds to `spec.md` §9. Core principle: paths express resources and HTTP methods express actions; resource identifiers go in path, pagination/sorting/filtering go in query params, and body carries only resource data.

---

## 1. Resource Naming and Paths

### Wrong Examples (RPC Style, Verbs in URL)

```text
GET  /getUser?id=1
POST /user/create
POST /user/update
POST /user/delete
GET  /user/list
POST /order/queryById
```

Problems:
- Verbs appear in URLs and HTTP method semantics are bypassed (everything is POST).
- Resource identifier `id` travels via query, obscuring resource location.
- Inconsistent endpoint style — semantics cannot be inferred from URLs.

### Correct Examples (RESTful Style)

```text
GET    /users/{id}            # Get a single user
GET    /users                 # List users
POST   /users                 # Create a user
PUT    /users/{id}            # Replace a user in full
PATCH  /users/{id}            # Partially update a user
DELETE /users/{id}            # Delete a user
GET    /users/{userId}/orders # List a user's orders (hierarchy, ≤ 2 nesting levels)
```

---

## 2. Parameter Placement Rules

### Wrong Examples

```java
// Resource identifier passed via query
@GetMapping("/users")
public User getUser(@RequestParam Long id) { ... }

// Pagination metadata put into request body
@PostMapping("/users/list")
public Page<User> listUsers(@RequestBody UserPageQuery query) { ... }

// GET carrying a request body
@GetMapping("/orders")
public List<Order> listOrders(@RequestBody OrderQuery query) { ... }
```

### Correct Examples (Java / Spring Boot)

```java
/**
 * Paginated query of users.
 *
 * @param pageNum  Page number starting from 1
 * @param pageSize Page size
 * @param keyword  Optional filter keyword
 * @return Paginated user results
 * @author lvdaxianer@yeah.net
 * @date 2026-09-08
 */
@GetMapping("/users")
public Page<User> listUsers(@RequestParam Integer pageNum,
                            @RequestParam Integer pageSize,
                            @RequestParam(required = false) String keyword) {
    // Pagination and filter params all come from query params
    return userService.page(pageNum, pageSize, keyword);
}

/**
 * Query a single user.
 *
 * @param id User identifier in the path
 * @return User information
 * @author lvdaxianer@yeah.net
 * @date 2026-09-08
 */
@GetMapping("/users/{id}")
public User getUser(@PathVariable Long id) {
    // Resource identifier travels as a path variable
    return userService.getById(id);
}

/**
 * Create a user.
 *
 * @param request User resource payload in body
 * @return Created user
 * @author lvdaxianer@yeah.net
 * @date 2026-09-08
 */
@PostMapping("/users")
public User createUser(@RequestBody @Valid UserCreateRequest request) {
    // Body carries resource data only
    return userService.create(request);
}
```

### Correct Examples (TypeScript / Express)

```typescript
// Identifier in path, pagination/filter in query, resource data in body
router.get('/users/:id', (req, res) => {
  const user = userService.getById(req.params.id);
  res.json(user);
});

router.get('/users', (req, res) => {
  const { pageNum, pageSize, keyword } = req.query;
  res.json(userService.page(Number(pageNum), Number(pageSize), keyword));
});

router.post('/users', (req, res) => {
  res.status(201).json(userService.create(req.body));
});

router.delete('/users/:id', (req, res) => {
  userService.delete(req.params.id);
  res.status(204).end();
});
```

---

## 3. Exception Scenarios (Must State Rationale in API Docs)

### Complex Query Criteria in Body

When query conditions are numerous, very long (exceeding URL length limits, typically ~2000 characters), or contain arrays/nested structures, a dedicated search endpoint is allowed:

```text
POST /users/search
Body: { "ids": [1, 2, 3], "filters": { "status": ["ACTIVE", "PENDING"] }, "dateRange": { "start": "...", "end": "..." } }
```

Note: this is a read/query operation — do not overload `POST /users` (creation semantics). Always use an explicit sub-path such as `/search`.

### Batch Operations

When many resource identifiers must be passed (e.g. deleting dozens or hundreds of IDs) and cannot fit in a path:

```text
POST /users/batch-delete
Body: { "ids": [1, 2, 3, ...] }
```

### Forbidden Deviations

```text
GET /users/delete?id=1   # Forbidden: GET performs a write — exposed to prefetchers/crawlers/caches
GET /users/update        # Forbidden: same reason
```

---

## 4. Quick Review Reference

| Check Item | Pass Criteria |
|--------|----------|
| URL style | Plural nouns, lowercase kebab-case, no verbs |
| Resource identifier | In path (`@PathVariable` / `:id`), not query or body |
| Pagination / sort / filter | In query params, not mixed into body |
| GET / DELETE | No body; GET side-effect free |
| POST / PUT / PATCH | Body carries resource data only |
| Exception endpoints | Explicit sub-path (`/search`, `/batch-delete`) + rationale in docs |
