# Null Safety Examples

> **General rule**: Directly returning `null` is forbidden — use the language's null-safe mechanisms.

## Java

### Wrap Return Values in Optional

```java
// Wrong: returning null directly
public User findUserById(Long id) {
    User user = userRepository.findById(id);
    return user;  // May return null
}

// Correct: wrap in Optional
public Optional<User> findUserById(Long id) {
    return userRepository.findById(id);
}

// Correct: caller handles Optional
public String getUserName(Long id) {
    return findUserById(id)
        .map(User::getName)
        .orElse("Guest");  // Provide a default value
}

// Correct: fluent Optional chaining
public Optional<String> getUserEmail(Long id) {
    return findUserById(id)
        .filter(User::isActive)
        .map(User::getEmail);
}
```

### Optional Usage Rules

```java
// Wrong: calling get() directly can throw NoSuchElementException
Optional<User> user = findUserById(id);
User result = user.get();  // Dangerous!

// Correct: provide a default with orElse()
User result = user.orElse(new User());

// Correct: throw a clear exception with orElseThrow()
User result = user.orElseThrow(() -> new UserNotFoundException(id));

// Correct: conditional action with ifPresent()
user.ifPresent(u -> log.info("User found: {}", u.getName()));

// Wrong: Optional as a method parameter
public void processUser(Optional<User> user) { ... }  // Not recommended

// Correct: pass the object directly and handle null inside the method
public void processUser(User user) {
    if (user == null) {
        // Handle absent value
        return;
    }
    // Normal handling
}
```

## TypeScript

### Strict Null Checks

```typescript
// Wrong: undeclared possible undefined
function findUserById(id: number): User {
    return users.find(u => u.id === id);  // Actually returns User | undefined
}

// Correct: explicit return type
function findUserById(id: number): User | undefined {
    return users.find(u => u.id === id);
}

// Correct: caller handles undefined
function getUserName(id: number): string {
    const user = findUserById(id);
    if (user === undefined) {
        return "Guest";  // Default value
    }
    return user.name;
}

// Correct: optional chaining and nullish coalescing
const userName = findUserById(id)?.name ?? "Guest";
const userEmail = user?.profile?.email ?? "";  // Multi-level optional chaining
```

### Type Declaration Rules

```typescript
// Wrong: implicit any or uncertain type
let result;  // Type is any

// Correct: explicitly nullable/undefined
let result: User | null = null;
let items: User[] | undefined;

// Correct: optional properties
interface User {
    id: number;
    name: string;
    email?: string;  // Optional — may be undefined
}

// Correct: optional function parameter
function updateUser(id: number, name?: string): void {
    const finalName = name ?? "Unnamed";
}
```

## Python

### Optional Type Annotations

```python
from typing import Optional

# Wrong: ambiguous return type
def find_user_by_id(user_id: int):
    return user_repository.find(user_id)  # May return None

# Correct: explicit Optional
def find_user_by_id(user_id: int) -> Optional[User]:
    return user_repository.find(user_id)

# Correct: caller handles None
def get_user_name(user_id: int) -> str:
    user = find_user_by_id(user_id)
    if user is None:
        return "Guest"  # Default value
    return user.name

# Correct: Python 3.10+ union syntax
def find_user_by_id(user_id: int) -> User | None:
    return user_repository.find(user_id)
```

### None Checking Rules

```python
# Wrong: truthiness check can misclassify empty list or empty string
if not user:
    pass  # None, [], "", etc. all enter here

# Correct: explicit None check
if user is None:
    pass

# Wrong: == comparison with None
if user == None:
    pass

# Correct: identity comparison with is
if user is None:
    pass

# Correct: Walrus operator (Python 3.8+)
if (user := find_user_by_id(id)) is not None:
    print(f"User found: {user.name}")
```

## Go

### Return Error Instead of nil Pointer

```go
// Wrong: returning a pointer that may be nil
func FindUserByID(id int64) *User {
    user, _ := userRepository.Find(id)
    return user  // May return nil
}

// Correct: value + error
func FindUserByID(id int64) (User, error) {
    user, err := userRepository.Find(id)
    if err != nil {
        return User{}, err  // Return zero value + error
    }
    return user, nil
}

// Correct: caller handles error
func GetUserName(id int64) string {
    user, err := FindUserByID(id)
    if err != nil {
        return "Guest"  // Default value
    }
    return user.Name
}

// Correct: define an explicit error value
var ErrUserNotFound = errors.New("user not found")

func FindUserByID(id int64) (User, error) {
    user, err := userRepository.Find(id)
    if err != nil {
        return User{}, ErrUserNotFound
    }
    return user, nil
}
```

### Pointer Usage Rules

```go
// Correct: return value (not pointer) when struct zero value is valid
type Config struct {
    Timeout int
    Retry   int
}

func DefaultConfig() Config {
    return Config{Timeout: 30, Retry: 3}  // Value return
}

// Correct: use pointer only when "unset" must differ from "zero"
type Options struct {
    Timeout *int  // nil means unset
    Retry   *int
}

func ParseOptions(input string) Options {
    // Keep nil when the user did not specify
    return Options{}
}

// Correct: check pointer for nil
func ApplyTimeout(opts Options) int {
    if opts.Timeout == nil {
        return 30  // Use default
    }
    return *opts.Timeout
}
```

## Null Safety Principles

### Return Value Rules

| Scenario | Java | TypeScript | Python | Go |
|------|------|------------|--------|-----|
| May not exist | `Optional<T>` | `T \| undefined` | `Optional[T]` | `(T, error)` |
| Explicitly absent | `orElseThrow()` | Throw exception | Raise exception | Return error |
| Provide default | `orElse(default)` | `?? default` | `if x is None: ...` | Handle error with default |

### Parameter Rules

| Scenario | Rule |
|------|------|
| Must exist | Type excludes null; validate inside method |
| Optional parameter | Use optional syntax or provide default |
| Never pass Optional as parameter | Java: pass the object directly, not `Optional<T>` |

### Checking Rules

| Language | Correct | Wrong |
|------|----------|----------|
| Java | `Optional.isPresent()` | Calling `optional.get()` bare |
| TypeScript | `=== undefined` / `=== null` | `== null` (loose equality) |
| Python | `is None` | `== None` / `if not x` |
| Go | `== nil` (pointers) | Silently ignoring returned errors |
