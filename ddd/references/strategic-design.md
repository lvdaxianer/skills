# DDD Strategic Design Reference

> Read when defining bounded contexts, ubiquitous language, context maps, or discovering context boundaries. Back to [SKILL.md](../SKILL.md).

## Strategic Design
Strategic design is about the big picture — how the system is divided into bounded contexts and how they relate to each other.

### Bounded Context

A bounded context is a linguistic and conceptual boundary where a particular domain model is valid and consistent.

```
┌─────────────────────┐     ┌─────────────────────┐
│   Order Context     │     │   Warehouse Context  │
│   - Order           │     │   - Inventory        │
│   - OrderLine       │     │   - StockLevel       │
│   - CustomerRef     │     │   - Shipment        │
└─────────────────────┘     └─────────────────────┘
```

**Key principle:** Each bounded context has its own ubiquitous language. The word "Order" may mean different things in different contexts.

### Ubiquitous Language

A shared language between developers and domain experts, used consistently within a bounded context.

- **Rule**: Use the same terminology in code, documents, and conversation
- **Example**: If domain experts say "backorder", the code should use `Backorder`, not `DelayedOrder` or `OutOfStockItem`

### Context Mapping

How bounded contexts relate to each other:

| Pattern | Description | When to Use |
|---------|-------------|-------------|
| **Partnership** | Two contexts cooperate, joint roadmap | Mutually dependent domains |
| **Shared Kernel** | Shared subset of the domain model | Closely related, stable shared model |
| **Customer-Supplier** | Upstream produces, downstream consumes | Clear dependency, async communication |
| **Conformist** | Downstream conforms to upstream model | No influence over upstream |
| **Anti-Corruption Layer** | Translates between contexts | Integrating legacy/external systems |
| **Open Host Service** | Context defines a published protocol | Multiple consumers |
| **Published Language** | Shared exchange format (e.g., JSON schema) | Public APIs |
| **Separate Ways** | No integration needed | Completely independent |
| **Big Ball of Mud** | Unstructured, avoid if possible | Legacy systems |

---

## Bounded Context Discovery

Look for:
- Different business processes with different rules
- Teams that work independently
- Different terminology for the same concept
- Different rates of change
- Distinct persistence needs

---
