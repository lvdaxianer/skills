# Intake Routing Protocol

## Purpose

The intake router judges task type, behavior risk, and scope first, then selects a delivery profile that is sufficient but not excessive. Routing results must be explainable, overridable, and recoverable.

## Inputs and Outputs

The router reads:
- Raw user input;
- Current project context;
- Published common and project Guardrails;
- Whether code, tests, config, data, external APIs, or deployment are involved.

Output contains at least:

```yaml
profile: quick-action | content | bugfix | feature | high-risk
reason_codes: []
confidence: high | medium | low
scope_summary: ...
required_artifacts: []
blocked_reasons: []
override: null
```

## Profile Criteria

### `quick-action`

Only for local text, formatting, or wording changes that do not change system behavior. Must produce a minimal task record and change verification — never misclassify a behavior change as a `quick-action`.

### `content`

For articles, READMEs, API descriptions, operator manuals, and product docs. Must specify target audience, content scope, factual sources, and review checks; a full product PRD is not required.

### `bugfix`

For bugs with stable reproduction steps, clear expected behavior, and bounded impact. Must produce a Bug Record, regression verification, and an evidence plan.

### `feature`

Use for new user flows, business rules, APIs, data models, cross-module state, or product trade-offs. Must enter the three-Worker PRD gate.

### `high-risk`

Use for permissions, sensitive data, payments, irreversible data changes, DB migrations, cross-system integration, production release, or heavy resource consumption. Must enter full PRD plus extra risk gates.

## Automatic Escalation Rules

- `quick-action` escalates to `content`, `bugfix`, or `feature` if it changes behavior.
- `bugfix` escalates to `feature` or `high-risk` if reproduction is flaky, expected behavior is unclear, multiple modules are involved, or high-risk boundaries are touched.
- Any profile that includes production deployment must append the deployment decision states — never auto-execute real deployment.
- Low confidence without high risk: may proceed with defaults while recording assumptions. High-risk low confidence must block.

## Human Override

The console may change the profile, but must append a versioned override record: original profile, new profile, operator, time, reason, and affected artifacts. Unfrozen artifacts are regenerated under the new profile after override; a frozen PRD is never silently rewritten.
