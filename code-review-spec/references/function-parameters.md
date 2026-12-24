# Function Parameter Count Standard

> **Mandatory**: Function parameter counts are strictly controlled — exceeding limits requires refactoring.

## Parameter Count Rules

| Parameter Count | Handling |
|----------|----------|
| 1–3 | Pass directly — clear and concise |
| 4–5 | Use a config object / struct / dict |
| 6+ | **Must refactor**: split function or wrap parameters in a class |

## Correct Examples

### Java

```java
// Correct: 1-3 parameters passed directly
public User findUserById(Long id) { ... }
public User createUser(String name, String email) { ... }
public Order createOrder(Long userId, String productId, int quantity) { ... }

// Correct: 4-5 parameters wrapped in a request object
public class UserCreateRequest {
    private String name;
    private String email;
    private String phone;
    private String address;
    private Integer age;
}

public User createUser(UserCreateRequest request) { ... }

// Correct: 6+ parameters wrapped/split
public class OrderRequest {
    private Long userId;
    private List<OrderItem> items;
    private ShippingInfo shipping;
    private PaymentInfo payment;
}

public Order createOrder(OrderRequest request) { ... }
```

### TypeScript

```typescript
// Correct: 1-3 parameters
function findUserById(id: number): User { ... }
function createUser(name: string, email: string): User { ... }
function createOrder(userId: number, productId: string, quantity: number): Order { ... }

// Correct: 4-5 parameters in a config interface
interface UserCreateRequest {
    name: string;
    email: string;
    phone?: string;
    address?: string;
    age?: number;
}

function createUser(request: UserCreateRequest): User { ... }

// Correct: destructuring for readability
function createUser({ name, email, phone, address, age }: UserCreateRequest): User { ... }
```

### Python

```python
# Correct: 1-3 parameters
def find_user_by_id(user_id: int) -> User: ...
def create_user(name: str, email: str) -> User: ...
def create_order(user_id: int, product_id: str, quantity: int) -> Order: ...

# Correct: 4-5 parameters in a dict or dataclass
from dataclasses import dataclass

@dataclass
class UserCreateRequest:
    name: str
    email: str
    phone: str = ""
    address: str = ""
    age: int = 0

def create_user(request: UserCreateRequest) -> User: ...

# Correct: keyword-only parameters
def create_user(name: str, email: str, *, phone: str = "", address: str = "", age: int = 0) -> User: ...
```

### Go

```go
// Correct: 1-3 parameters
func FindUserByID(id int64) (User, error) { ... }
func CreateUser(name, email string) (User, error) { ... }
func CreateOrder(userID int64, productID string, quantity int) (Order, error) { ... }

// Correct: 4-5 parameters in a struct
type UserCreateRequest struct {
    Name    string
    Email   string
    Phone   string
    Address string
    Age     int
}

func CreateUser(req UserCreateRequest) (User, error) { ... }

// Correct: 6+ parameters wrapped
type OrderRequest struct {
    UserID   int64
    Items    []OrderItem
    Shipping ShippingInfo
    Payment  PaymentInfo
}

func CreateOrder(req OrderRequest) (Order, error) { ... }
```

## Wrong Examples

### Java

```java
// Wrong: 6+ parameters, hard to maintain
public User createUser(String name, String email, String phone,
                       String address, Integer age, String avatar,
                       String nickname, String bio) {
    // Positional order is easy to mix up; callers must remember every position
}

// Wrong: opaque parameter names
public void update(Long id, String v1, String v2, int v3, boolean v4) {
    // What are v1, v2, v3, v4? Completely unreadable
}
```

### TypeScript

```typescript
// Wrong: 6+ parameters
function createUser(
    name: string,
    email: string,
    phone: string,
    address: string,
    age: number,
    avatar: string,
    nickname: string,
    bio: string
): User { ... }

// Wrong: positional argument soup at call site
createUser("Zhang San", "test@example.com", "13800138000",
           "Beijing", 25, "avatar.png", "Nickname", "Bio");
// Which argument is phone? Which is address? Easy to swap
```

### Python

```python
# Wrong: 6+ parameters
def create_user(name: str, email: str, phone: str,
                address: str, age: int, avatar: str,
                nickname: str, bio: str) -> User: ...

# Wrong: caller must memorize every position
create_user("Zhang San", "test@example.com", "13800138000",
            "Beijing", 25, "avatar.png", "Nickname", "Bio")
```

### Go

```go
// Wrong: 6+ parameters
func CreateUser(name, email, phone, address string,
                age int, avatar, nickname, bio string) (User, error) {
    // Too many parameters — adjacent strings blur together
}
```

## Parameter Object Design Principles

### Principle 1: Group by Semantics

```typescript
// Wrong: ungrouped parameter list
function createOrder(userId: number, productId: string, quantity: number,
                     street: string, city: string, zipCode: string,
                     cardNumber: string, cardHolder: string) { ... }

// Correct: group into cohesive objects
interface ShippingAddress {
    street: string;
    city: string;
    zipCode: string;
}

interface PaymentMethod {
    cardNumber: string;
    cardHolder: string;
}

interface OrderRequest {
    userId: number;
    items: OrderItem[];
    shipping: ShippingAddress;
    payment: PaymentMethod;
}

function createOrder(request: OrderRequest) { ... }
```

### Principle 2: Mark Optional Parameters

```java
// Correct: use Builder pattern for optional parameters
public class UserCreateRequest {
    private final String name;      // Required
    private final String email;     // Required
    private String phone = "";      // Optional with default
    private String address = "";    // Optional
    private Integer age = 0;        // Optional

    public static Builder builder(String name, String email) {
        return new Builder(name, email);
    }

    public static class Builder {
        // Builder implementation...
    }
}

// Call site
UserCreateRequest request = UserCreateRequest.builder("Zhang San", "test@example.com")
    .phone("13800138000")
    .age(25)
    .build();
```

### Principle 3: Centralize Parameter Validation

```python
# Correct: validate inside the parameter object
@dataclass
class UserCreateRequest:
    name: str
    email: str
    phone: str = ""

    def __post_init__(self):
        if not self.name:
            raise ValueError("name must not be empty")
        if "@" not in self.email:
            raise ValueError("invalid email format")
        if self.phone and not self.phone.startswith("1"):
            raise ValueError("invalid phone format")

def create_user(request: UserCreateRequest) -> User:
    # Validation already ran in __post_init__ — use directly
    ...
```

## Parameter Refactoring Strategies

| Scenario | Refactoring Approach |
|------|----------|
| 6+ parameters | Wrap in a parameter object / struct |
| Unclear parameter meanings | Use named arguments or a config object |
| Optional parameters | Use Builder pattern or default values |
| Parameters come from the same object | Pass the object itself instead of unpacked fields |
| Parameters change frequently | Use a config object to ease extension |
