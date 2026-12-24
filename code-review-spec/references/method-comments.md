# Method Comment Examples

> **Note**: `{author}` in the examples is a placeholder — resolve its actual value per §2 "Author Tag" in [../spec.md](../spec.md) (user-specified → default `lvdaxianer@yeah.net` → project convention → git config → ask user). Never hardcode a fixed author. Per spec, write new/modified code comments in Chinese in actual code; English below illustrates structure only.

## Java

```java
/**
 * Brief description of what the method does
 *
 * @param paramName Parameter description (valid and invalid values)
 * @param paramName2 Parameter description
 * @return Return value description (possible values, edge cases)
 * @author {author}
 * @date Creation date (format: yyyy-MM-dd)
 */
public void methodName(String paramName) {

}
```

## Go

```go
// MethodName Brief description of what the method does
//
// Parameters:
//   - paramName: Parameter description (valid and invalid values)
//   - paramName2: Parameter description
//
// Returns: Return value description (possible values, edge cases)
//
// Author: {author}
// Date: 2024-01-15
func MethodName(paramName string) {

}
```

## TypeScript / Vue

> JSDoc must use multi-line format: `/**` and `*/` each on their own line, and the method description and each `@` tag on their own lines. Never compress multiple tags onto one line.

```typescript
/**
 * Brief description of what the method does
 *
 * @param paramName - Parameter description (valid and invalid values)
 * @param paramName2 - Parameter description
 * @returns Return value description (possible values, edge cases)
 * @author {author}
 * @date 2024-01-15
 */
function methodName(paramName: string): void {

}

/**
 * Vue composable example
 *
 * @param userId - User ID (valid value > 0)
 * @returns User info object
 * @author {author}
 * @date 2024-01-15
 */
async function fetchUser(userId: number): Promise<User> {

}
```

```typescript
// Vue component form (script setup)
// <script setup lang="ts">
/**
 * Fetch user information
 *
 * @param userId - User ID (valid value > 0)
 * @returns User info object
 * @author {author}
 * @date 2024-01-15
 */
const getUser = async (userId: number): Promise<User> => {

};
```

## Python

```python
def method_name(param_name: str) -> None:
    """
    Brief description of what the method does

    Args:
        param_name: Parameter description (valid and invalid values)
        param_name2: Parameter description

    Returns:
        Return value description (possible values, edge cases)

    Author: {author}
    Date: 2024-01-15
    """
    pass
```

```python
async def fetch_user(user_id: int) -> dict:
    """
    Fetch user information

    Args:
        user_id: User ID (valid value > 0)

    Returns:
        Dictionary of user information

    Raises:
        UserNotFoundError: Raised when the user does not exist

    Author: {author}
    Date: 2024-01-15
    """
    pass
```
