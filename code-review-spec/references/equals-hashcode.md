# equals/hashCode Standard

> **Mandatory**: When overriding `equals`, you **must** override `hashCode` at the same time — otherwise Map/Set behavior breaks.

## Why Override Both?

### Contract Relationship

`equals` and `hashCode` obey a strict contract:

1. **Equal objects must have equal hash codes**
   - If `a.equals(b)` is true, then `a.hashCode() == b.hashCode()` must be true

2. **Equal hash codes do not imply equality**
   - `a.hashCode() == b.hashCode()` does not guarantee `a.equals(b)` (hash collision)

3. **Consistency**
   - Multiple `hashCode` calls on an unmodified object must return the same value

### Consequences of Missing hashCode

```java
// Wrong: overrides equals only, not hashCode
public class User {
    private Long id;
    private String name;

    @Override
    public boolean equals(Object obj) {
        if (this == obj) return true;
        if (obj == null || getClass() != obj.getClass()) return false;
        User user = (User) obj;
        return Objects.equals(id, user.id);
    }
    // hashCode not overridden!
}

// Problem: broken Map/Set behavior
User user1 = new User(1L, "Alice");
User user2 = new User(1L, "Alice");

// user1.equals(user2) is true (same id)
// But user1.hashCode() != user2.hashCode() (identity hash used by default)

Set<User> userSet = new HashSet<>();
userSet.add(user1);
userSet.add(user2);
// Set now contains two "equal" objects — violating Set semantics!

Map<User, String> userMap = new HashMap<>();
userMap.put(user1, "data1");
userMap.put(user2, "data2");
// Map has two separate keys for equal objects — lookups fail
```

## Java Examples

### Correct Implementation

```java
// Correct: Objects.equals and Objects.hash
public class User {
    private Long id;
    private String name;
    private String email;

    @Override
    public boolean equals(Object obj) {
        if (this == obj) return true;
        if (obj == null || getClass() != obj.getClass()) return false;
        User user = (User) obj;
        return Objects.equals(id, user.id)
            && Objects.equals(name, user.name)
            && Objects.equals(email, user.email);
    }

    @Override
    public int hashCode() {
        return Objects.hash(id, name, email);
    }
}

// Correct: IDE-generated style
public class User {
    private Long id;
    private String name;

    @Override
    public boolean equals(Object o) {
        if (this == o) return true;
        if (o == null || getClass() != o.getClass()) return false;
        User user = (User) o;
        return Objects.equals(id, user.id)
            && Objects.equals(name, user.name);
    }

    @Override
    public int hashCode() {
        int result = id != null ? id.hashCode() : 0;
        result = 31 * result + (name != null ? name.hashCode() : 0);
        return result;
    }
}
```

### Using Lombok

```java
// Correct: @EqualsAndHashCode
import lombok.EqualsAndHashCode;

@EqualsAndHashCode
public class User {
    private Long id;
    private String name;
}

// Correct: include specific fields only
@EqualsAndHashCode(include = {"id"})
public class User {
    private Long id;
    private String name;  // Not part of equals/hashCode
}

// Correct: exclude fields
@EqualsAndHashCode(exclude = {"createTime", "updateTime"})
public class User {
    private Long id;
    private Date createTime;
    private Date updateTime;
}
```

### equals Implementation Rules

```java
// Correct: standard equals template
@Override
public boolean equals(Object obj) {
    // 1. Identity check
    if (this == obj) return true;

    // 2. Null and type checks
    if (obj == null || getClass() != obj.getClass()) return false;

    // 3. Cast
    User user = (User) obj;

    // 4. Field comparison using null-safe Objects.equals
    return Objects.equals(id, user.id)
        && Objects.equals(name, user.name);
}

// Wrong: no null handling
@Override
public boolean equals(Object obj) {
    User user = (User) obj;  // Possible NPE on null obj
    return id.equals(user.id);  // NPE when id is null
}

// Wrong: overloads equals(User) instead of overriding equals(Object)
public boolean equals(User user) {  // Wrong signature!
    return this.id.equals(user.id);
}
```

### hashCode Implementation Rules

```java
// Correct: Objects.hash (recommended)
@Override
public int hashCode() {
    return Objects.hash(id, name, email);
}

// Correct: manual 31 multiplier
@Override
public int hashCode() {
    int result = 17;
    result = 31 * result + (id != null ? id.hashCode() : 0);
    result = 31 * result + (name != null ? name.hashCode() : 0);
    return result;
}

// Correct: single field
@Override
public int hashCode() {
    return id != null ? id.hashCode() : 0;
}

// Wrong: constant hash (catastrophic HashMap performance)
@Override
public int hashCode() {
    return 1;  // All keys collide into one bucket
}

// Wrong: fields disagree with equals
@Override
public boolean equals(Object obj) {
    // Compares id and name
}

@Override
public int hashCode() {
    return id.hashCode();  // Uses id only — inconsistent with equals!
}
```

## TypeScript Examples

```typescript
// TypeScript has no built-in value equals/hashCode — implement explicitly

class User {
    constructor(
        readonly id: number,
        readonly name: string
    ) {}

    equals(other: User): boolean {
        if (this === other) return true;
        if (other == null) return false;
        return this.id === other.id && this.name === other.name;
    }

    hashCode(): number {
        let hash = 17;
        hash = 31 * hash + this.id;
        hash = 31 * hash + (this.name ? this.hashCodeString(this.name) : 0);
        return hash;
    }

    private hashCodeString(str: string): number {
        let hash = 0;
        for (let i = 0; i < str.length; i++) {
            hash = 31 * hash + str.charCodeAt(i);
        }
        return hash;
    }
}

// Built-in Set/Map compare object references
const userSet = new Set<User>();
userSet.add(new User(1, "Alice"));
userSet.add(new User(1, "Alice"));
// Set treats these as two distinct object references

// Correct: Map with composite string key
const userMap = new Map<string, User>();
userMap.set(`${id}:${name}`, user);

// Correct: deep comparison via a library like lodash
import { isEqual } from 'lodash';
const isSame = isEqual(user1, user2);
```

## Python Examples

```python
# Python uses __eq__ and __hash__

class User:
    def __init__(self, id: int, name: str):
        self.id = id
        self.name = name

    def __eq__(self, other):
        if self is other:
            return True
        if other is None or type(self) != type(other):
            return False
        return self.id == other.id and self.name == other.name

    def __hash__(self):
        return hash((self.id, self.name))  # Tuple hash

    def __repr__(self):
        return f"User({self.id}, {self.name})"

# set / dict behave correctly when both are consistent
user_set = set()
user_set.add(User(1, "Alice"))
user_set.add(User(1, "Alice"))
print(len(user_set))  # 1

user_dict = {}
user_dict[User(1, "Alice")] = "data"
user_dict[User(1, "Alice")] = "updated"
print(len(user_dict))  # 1
```

### Python Rules

```python
# Correct: dataclass generates __eq__
from dataclasses import dataclass

@dataclass
class User:
    id: int
    name: str
    # __eq__ auto-generated; dataclass sets __hash__ = None by default

# frozen=True or unsafe_hash=True generates __hash__

@dataclass(frozen=True)
class User:
    id: int
    name: str

@dataclass(eq=True, unsafe_hash=True)
class User:
    id: int
    name: str

# Wrong: __eq__ defined without __hash__ — object becomes unhashable
class User:
    def __init__(self, id: int):
        self.id = id

    def __eq__(self, other):
        return self.id == other.id
    # Python sets __hash__ to None; cannot be put in set/dict
```

## Go Examples

```go
// Go compares structs by value with == when all fields are comparable

type User struct {
    ID   int64
    Name string
}

func (u *User) Equals(other *User) bool {
    if u == other {
        return true
    }
    if other == nil {
        return false
    }
    return u.ID == other.ID && u.Name == other.Name
}

// Struct keys hash all fields together
userMap := make(map[User]string)

user1 := User{ID: 1, Name: "Alice"}
user2 := User{ID: 1, Name: "Alice"}

userMap[user1] = "data1"
userMap[user2] = "data2"  // Overwrites (identical field values)

// Pointer keys compare pointer addresses
userPtrMap := make(map[*User]string)
userPtrMap[&user1] = "data1"
userPtrMap[&user2] = "data2"  // Two distinct keys
```

## Implementation Checklists

### equals Checklist

| Check Item | Rule |
|--------|------|
| Identity check | `if (this == obj) return true;` |
| Null check | `if (obj == null) return false;` |
| Type check | `if (getClass() != obj.getClass()) return false;` |
| Null-safe field comparison | Use `Objects.equals` |
| Correct signature | Must be `equals(Object obj)` |
| Symmetry | `a.equals(b)` iff `b.equals(a)` |
| Transitivity | `a.equals(b)` and `b.equals(c)` imply `a.equals(c)` |
| Consistency | Repeated calls return the same result |

### hashCode Checklist

| Check Item | Rule |
|--------|------|
| Consistent with equals | Every field in `equals` participates in `hashCode` (or identity-only consistently) |
| Not constant | Avoid constant hashes that destroy bucket distribution |
| Null-safe | `field != null ? field.hashCode() : 0` or `Objects.hash` |
| Multiplier 31 | `31 * result + fieldHash` |

## Field Selection Principles

| Principle | Explanation |
|------|------|
| Business unique key | Prefer `id`, `code`, or similar unique identifiers |
| Unique composite | Use a field combination that determines uniqueness |
| Avoid mutable fields | Never use fields like `updateTime` that change after insertion |
| Performance | Hashing fewer stable fields is faster |

```java
// Correct: business unique identifier only
@Override
public boolean equals(Object obj) {
    // Compare id only
}

@Override
public int hashCode() {
    return id.hashCode();
}

// Correct: unique field combination
@Override
public boolean equals(Object obj) {
    // Compare userId + orderId
}

@Override
public int hashCode() {
    return Objects.hash(userId, orderId);
}

// Wrong: mutable field in hash-based key
@Override
public boolean equals(Object obj) {
    // Compare status (can change!)
}
// Changing status after adding to a HashSet corrupts lookups
```
