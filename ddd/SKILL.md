---
name: ddd
description: Use when working on DDD (Domain-Driven Design) architecture — bounded contexts, entities, value objects, aggregates, domain events, repositories, domain services, factories, CQRS, event sourcing. Trigger when user mentions DDD, domain modeling, strategic design, tactical design, CQRS, event sourcing, or asks about architectural patterns for complex business domains.
---

# Domain-Driven Design (DDD) Best Practices

## Overview

Domain-Driven Design focuses on modeling software around the business domain, bridging technical and business language through a shared model.

**When to apply DDD:**
- Complex business domains with rich rules and invariants
- Teams that need a shared ubiquitous language
- Long-lived systems where maintainability matters
- Systems where domain experts and developers collaborate closely

**When NOT to apply full DDD:**
- Simple CRUD applications with minimal business logic
- Highly standardized workflows without complex business rules
- Short-lived, disposable scripts or prototypes (still keep basic layering)

## Core Principles (Quick Rules)

These are the non-negotiable design rules — details and Java examples live in `references/`:

1. **Bounded Context & language**: Model per bounded context with its own ubiquitous language; use the exact domain term in code (e.g. `Backorder`, not `DelayedOrder`). Bridge contexts explicitly via context mapping (ACL, customer-supplier, published language, etc.).
2. **Value Objects**: Immutable, no identity, self-validating, equality by attributes. Prefer `final` classes and side-effect-free methods returning new instances.
3. **Entities**: Identity persists across state changes; equality by ID, not attributes. Protect entity invariants inside domain methods (not in callers).
4. **Aggregates**: One root entity is the only entry point from outside. External references point only to the aggregate root or IDs. All state changes go through aggregate root methods inside one transaction. Keep aggregates small.
5. **Repositories**: Defined as interfaces in the Domain layer and operating on **aggregate roots only**; implemented in Infrastructure. Never expose internal entities directly.
6. **Domain Events**: Immutable facts named in past tense (`OrderSubmittedEvent`). Publish after aggregate commit for cross-aggregate or cross-context reactions — never inside constructors. Never publish raw entities.
7. **Domain Services & Factories**: Put cross-entity domain logic that fits no single entity into a stateless Domain Service; encapsulate complex aggregate construction in Factories ensuring valid initial state.
8. **Application Services are thin**: Orchestrate use cases, transactions, repository calls, and event publishing — never hold business rules.
9. **Dependency direction (critical)**: Dependencies point inward only — `Interfaces → Application → Domain` and `Infrastructure → Application/Domain ports`. Domain depends on **zero** frameworks (no Spring, MyBatis-Plus, JPA annotations, or HTTP types).
10. **DTO separation**: Controllers validate syntax/transport constraints and return Response DTOs; never expose Domain Entities or Persistence Models as API payloads.

## Reference Loading (Read Before Implementing)

Load only the reference files matching the task at hand — all Java code examples and tables are in `references/`:

| Task / Topic | Reference File |
| --- | --- |
| Bounded contexts, ubiquitous language, context mapping patterns, context discovery | `references/strategic-design.md` |
| Value objects (`Money`), entities (`Order`), building blocks overview, `@author {author}` note | `references/value-objects-and-entities.md` |
| Aggregate roots, transactional boundaries, domain events and base event classes | `references/aggregates-and-events.md` |
| Domain services (`PricingService`), repository interfaces, factories (`OrderFactory`) | `references/services-repositories-factories.md` |
| Four-layer architecture, dependency inversion, REST Controllers, Request/Response DTO records | `references/layered-architecture-and-interfaces.md` |
| Application services (`OrderApplicationService`), CQRS read/write split, event sourcing use cases & trade-offs | `references/application-cqrs-and-event-sourcing.md` |
| Anti-patterns (anemic model, god objects, boundary violations), quick decision tables, Java package structure | `references/anti-patterns-and-structure.md` |

## Quick Selection Rules

- **Entity vs Value Object**: needs identity / lifecycle continuity → Entity; interchangeable by value / immutable → Value Object.
- **Aggregate size**: prefer small aggregates around one consistency boundary; coordinate cross-aggregate rules via Domain Events rather than giant aggregates.
- **When to add CQRS or Event Sourcing**: only when read/write asymmetry or full audit/temporal replay justifies the extra operational and schema-evolution complexity.

## Related Skills

- `design-to-development`: modular-monolith directory boundaries; load this skill for complex domain modeling.
- `backend-reliability-guidelines`: transaction, concurrency, and migration safety for repositories and application services.
- `code-review-spec`: code-level red lines (`@author` resolution, method length, null safety); defers DDD structural rules to this skill.
