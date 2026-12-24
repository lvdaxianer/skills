# ddd

[English](./README.md) | [简体中文](./README.zh-CN.md)

Domain-Driven Design (DDD) best practices — strategic design, tactical building blocks, layered architecture, dependency rules, and anti-pattern recognition, with concrete Java code examples.

## What It Covers

- **Strategic design**: Bounded Context, Ubiquitous Language, Context Mapping (partnership, shared kernel, customer-supplier, anticorruption layer, etc.).
- **Tactical building blocks**: Value Objects, Entities, Aggregates (boundaries and size guidance), Domain Events, Domain Services, Repositories, and Factories — with full code examples.
- **Layered architecture & dependency direction**: Interfaces layer (REST Controller, Request/Response DTOs), Application layer (Application Service, CQRS, Event Sourcing), Domain layer, and Infrastructure dependencies.
- **Anti-patterns**: Anemic Domain Model, God Objects, violating aggregate boundaries, anemic services, and anemic value objects.
- **Quick reference & package structure**: Entity vs Value Object comparison, when to publish domain events, bounded context discovery, and Java package structure with dependency rules.

## Files

- [`SKILL.md`](./SKILL.md) — concise entry: overview, 10 core rules, quick selection rules, and reference-loading table.
- [`references/strategic-design.md`](./references/strategic-design.md) — bounded contexts, ubiquitous language, context mapping, context discovery.
- [`references/value-objects-and-entities.md`](./references/value-objects-and-entities.md) — building blocks overview, `Money` and `Order` Java examples, `@author` note.
- [`references/aggregates-and-events.md`](./references/aggregates-and-events.md) — aggregates and domain events with Java examples.
- [`references/services-repositories-factories.md`](./references/services-repositories-factories.md) — domain services, repositories, and factories with Java examples.
- [`references/layered-architecture-and-interfaces.md`](./references/layered-architecture-and-interfaces.md) — four-layer architecture, dependency direction, Controllers and DTOs.
- [`references/application-cqrs-and-event-sourcing.md`](./references/application-cqrs-and-event-sourcing.md) — application services, CQRS, and event sourcing.
- [`references/anti-patterns-and-structure.md`](./references/anti-patterns-and-structure.md) — anti-patterns, quick decision tables, and Java package layout.

## Installation and Usage

Copy or symlink this folder into your Agent's skills directory (for example `~/.claude/skills/ddd`), then ask about domain modeling, aggregate boundaries, domain events, or CQRS. `code-review-spec` defers DDD structural decisions to this skill.

## Related Skills

- [`design-to-development`](../design-to-development/README.md) — uses modular monolith layering and loads `ddd` for complex domain modeling.
- [`backend-reliability-guidelines`](../backend-reliability-guidelines/README.md) — transaction consistency and domain persistence reliability.
- [`code-review-spec`](../code-review-spec/README.md) — code-level rules (DDD domain rules belong here).
