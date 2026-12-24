# ddd

[English](./README.md) | [简体中文](./README.zh-CN.md)

领域驱动设计（DDD）最佳实践 —— 覆盖战略设计、战术构件、分层架构、依赖方向与反模式识别，并提供具体 Java 代码示例。

## 覆盖内容

- **战略设计**：限界上下文（Bounded Context）、通用语言（Ubiquitous Language）、上下文映射（Context Mapping）。
- **战术构件**：值对象（Value Object）、实体（Entity）、聚合（Aggregate 边界与大小原则）、领域事件（Domain Event）、领域服务、仓库（Repository）与工厂（Factory）。
- **分层架构与依赖方向**：接口层（REST Controller、Request/Response DTO）、应用层（Application Service、CQRS、事件溯源）、领域层与基础设施层的依赖规则。
- **反模式**：贫血领域模型、上帝对象、破坏聚合边界、贫血服务与贫血值对象。
- **速查与包结构**：Entity 与 Value Object 对比、何时发布领域事件、限界上下文识别方法，以及带依赖约束的 Java 包结构。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 精简入口：适用范围、10 条核心规则、速选原则与 reference 加载表。
- [`references/strategic-design.md`](./references/strategic-design.md) — 限界上下文、通用语言、上下文映射与边界识别。
- [`references/value-objects-and-entities.md`](./references/value-objects-and-entities.md) — 构件总览、`Money` 与 `Order` Java 示例、`@author` 说明。
- [`references/aggregates-and-events.md`](./references/aggregates-and-events.md) — 聚合与领域事件 Java 示例。
- [`references/services-repositories-factories.md`](./references/services-repositories-factories.md) — 领域服务、仓库与工厂 Java 示例。
- [`references/layered-architecture-and-interfaces.md`](./references/layered-architecture-and-interfaces.md) — 四层架构、依赖方向、Controller 与 DTO。
- [`references/application-cqrs-and-event-sourcing.md`](./references/application-cqrs-and-event-sourcing.md) — 应用服务、CQRS 与事件溯源。
- [`references/anti-patterns-and-structure.md`](./references/anti-patterns-and-structure.md) — 反模式、速查表与 Java 包结构。

## 安装与使用

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/ddd`），然后讨论领域建模、聚合边界、领域事件或 CQRS 等话题。DDD 结构决策领域以本 Skill 为准（`code-review-spec` 会显式让渡）。

## 相关 Skill

- [`design-to-development`](../design-to-development/README.md) — 采用模块化单体分层，并在复杂领域建模时加载 `ddd`。
- [`backend-reliability-guidelines`](../backend-reliability-guidelines/README.md) — 事务一致性与持久化可靠性。
- [`code-review-spec`](../code-review-spec/README.md) — 代码级规范（DDD 领域规则以本 Skill 为准）。
