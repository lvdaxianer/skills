# Strategy Pattern Instead of Multiple Equality Ifs — Examples

> **Mandatory**: When code contains multiple `if` branches using **equality checks** (and reaching the threshold below), the **strategy pattern** must be used instead.

## Correct Examples

### Java

```java
// Correct: strategy pattern replaces multi-branch if-else
public interface PaymentStrategy {
    void pay(BigDecimal amount);
}

public class AlipayStrategy implements PaymentStrategy {
    @Override
    public void pay(BigDecimal amount) {
        // Alipay payment logic
    }
}

public class WechatPayStrategy implements PaymentStrategy {
    @Override
    public void pay(BigDecimal amount) {
        // WeChat Pay logic
    }
}

public class PaymentService {
    private final Map<String, PaymentStrategy> strategies;

    // Register strategies in a Map to avoid if-else chains
    public PaymentService() {
        strategies = new HashMap<>();
        strategies.put("alipay", new AlipayStrategy());
        strategies.put("wechat", new WechatPayStrategy());
    }

    public void pay(String type, BigDecimal amount) {
        PaymentStrategy strategy = strategies.get(type);
        if (strategy == null) {
            throw new IllegalArgumentException("Unsupported payment type: " + type);
        }
        strategy.pay(amount);
    }
}
```

### TypeScript

```typescript
// Correct: TypeScript strategy pattern
interface PaymentStrategy {
    pay(amount: number): void;
}

class AlipayStrategy implements PaymentStrategy {
    pay(amount: number): void {
        // Alipay payment logic
    }
}

class WechatPayStrategy implements PaymentStrategy {
    pay(amount: number): void {
        // WeChat Pay logic
    }
}

// Strategy factory / registry
class PaymentStrategyFactory {
    private static strategies: Record<string, PaymentStrategy> = {
        alipay: new AlipayStrategy(),
        wechat: new WechatPayStrategy(),
    };

    static getStrategy(type: string): PaymentStrategy {
        const strategy = this.strategies[type];
        if (!strategy) {
            throw new Error(`Unsupported payment type: ${type}`);
        }
        return strategy;
    }
}
```

### Python

```python
# Correct: Python strategy pattern via dict registry
from abc import ABC, abstractmethod

class PaymentStrategy(ABC):
    @abstractmethod
    def pay(self, amount: float) -> None:
        pass

class AlipayStrategy(PaymentStrategy):
    def pay(self, amount: float) -> None:
        # Alipay payment logic
        pass

class WechatPayStrategy(PaymentStrategy):
    def pay(self, amount: float) -> None:
        # WeChat Pay logic
        pass

# Strategy registry
strategies: dict[str, PaymentStrategy] = {
    "alipay": AlipayStrategy(),
    "wechat": WechatPayStrategy(),
}

def pay(payment_type: str, amount: float) -> None:
    strategy = strategies.get(payment_type)
    if strategy is None:
        raise ValueError(f"Unsupported payment type: {payment_type}")
    strategy.pay(amount)
```

## Wrong Examples

### Java

```java
// Wrong: multi-branch equality checks — use strategy pattern
public void pay(String type, BigDecimal amount) {
    if ("alipay".equals(type)) {
        // Alipay payment logic
    } else if ("wechat".equals(type)) {
        // WeChat Pay logic
    } else if ("bank".equals(type)) {
        // Bank card payment logic
    } else {
        throw new IllegalArgumentException("Unsupported payment type");
    }
}

// Wrong: multiple status equality branches
public void handleOrder(OrderStatus status) {
    if (status == OrderStatus.CREATED) {
        // CREATED handling
    } else if (status == OrderStatus.PAID) {
        // PAID handling
    } else if (status == OrderStatus.SHIPPED) {
        // SHIPPED handling
    } else if (status == OrderStatus.COMPLETED) {
        // COMPLETED handling
    } else {
        // Other status handling
    }
}
```

### TypeScript

```typescript
// Wrong: multi-branch equality checks
function processPayment(type: string, amount: number): void {
    if (type === 'alipay') {
        // Alipay payment logic
    } else if (type === 'wechat') {
        // WeChat Pay logic
    } else if (type === 'bank') {
        // Bank card payment logic
    } else {
        throw new Error('Unsupported payment type');
    }
}
```

### Python

```python
# Wrong: multi-branch equality checks
def process_payment(payment_type: str, amount: float) -> None:
    if payment_type == "alipay":
        # Alipay payment logic
        pass
    elif payment_type == "wechat":
        # WeChat Pay logic
        pass
    elif payment_type == "bank":
        # Bank card payment logic
        pass
    else:
        raise ValueError("Unsupported payment type")
```

## Applicability Guide

| Scenario | Use Strategy Pattern? |
|------|------------------|
| 2–3 simple branches | if-else is acceptable |
| 4+ equality branches | **Must** use strategy pattern |
| Complex branch logic (> 10 lines) | **Must** use strategy pattern |
| Branches likely to grow in the future | **Must** use strategy pattern |
| Branches are simple value mappings | A Map/dict lookup is sufficient |

## Implementation Styles by Language

| Language | Recommended Implementation |
|------|----------|
| Java | Interface + implementation classes + Map registry |
| TypeScript | Interface + classes + Record/Object map |
| Python | ABC + subclasses + dict mapping |
| Go | Function type or interface + Map registry |
