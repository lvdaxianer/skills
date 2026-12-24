# Class Comment Examples

> **Note**: `{author}` in the examples is a placeholder — resolve its actual value per §2 "Author Tag" in [../spec.md](../spec.md) (user-specified → default `lvdaxianer@yeah.net` → project convention → git config → ask user). Never hardcode a fixed author. Write actual new/modified code comments in Chinese per spec.

## Java

```java
/**
 * Class description: core functionality and responsibility
 *
 * @author {author}
 * @date Creation date (format: yyyy-MM-dd)
 */
public class ClassName {

}
```

## Go

```go
// PackageName Module/class description: core functionality and responsibility
//
// Author: {author}
// Date: 2024-01-15
package service
```

## TypeScript / Vue

```typescript
/**
 * Class/module description: core functionality and responsibility
 *
 * @author {author}
 * @date 2024-01-15
 */
export class UserService {

}

/**
 * Vue component description: core functionality and responsibility
 *
 * @author {author}
 * @date 2024-01-15
 */
export default defineComponent({

});
```

## Python

```python
"""
Class/module description: core functionality and responsibility

Author: {author}
Date: 2024-01-15
"""
class UserService:

    pass
```

```python
"""
Component module description: core functionality and responsibility

Author: {author}
Date: 2024-01-15
"""
```
