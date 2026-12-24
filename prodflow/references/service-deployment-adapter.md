# Optional service-deployment Handoff Protocol

## Deployment Decision Timing

Only after development, testing, acceptance, and final audit complete and the run enters `FINAL_AUDIT_PASSED` does the product orchestrator generate a deployment decision record. The control plane writes `.product/runs/<runId>/deployment/dry-run.json` first and returns a Chinese operator prompt equivalent to:

> 是否需要部署？请明确授权并提供部署参数；未授权不会执行真实部署。

Deployment is not a default step. When the user explicitly chooses not to deploy, the run may enter `VERIFIED_NOT_DEPLOYED`; without an explicit choice it stays in `DEPLOYMENT_DECISION_REQUIRED`.

## dry-run Constraints

A dry-run report must mark `dry_run: true`, list missing required inputs and known exact lifecycle commands, and never guess deployment root, service name, health checks, migration safety, stop commands, or secrets. Deployment inputs are validated per the authoritative `service-deployment` skill and include at least:
- `DEPLOY_ROOT`, `service_name`, artifact, and its SHA-256;
- External `config_path`, `runtime_target`, `lifecycle.mode`, and start/stop/status/readiness/liveness/smoke commands;
- Migration strategy and retention; Docker targets also require Docker manifest, image identity, mount, and override evidence.

Reports and messages never store passwords, tokens, private keys, complete sensitive connection URLs, or config file contents.

## Handoff After Explicit Authorization

Only when the current request includes `approved: true`, an operator, an authorization reason, and complete, valid deployment parameters do we append to `service-deployment`:

```yaml
kind: request
action: execute
status: pending
from: prodflow
to: service-deployment
```

The adapter sends only auditable input references and redacted parameter summaries — it never executes shell, systemd, Docker, SSH, or real service switches itself. `service-deployment` continues to own pre-deploy validation, immutable releases, health matrix, rollback, retention policy, and final release evidence.

## Failure and Idempotency

- Unauthorized: only generate/update dry-run — never send an execute message.
- User explicitly declines deployment: record `VERIFIED_NOT_DEPLOYED`, operator, reason, and dry-run release evidence.
- Missing parameters: return `DEPLOYMENT_INPUT_REQUIRED` and send no execute message.
- Invalid parameters: return a stable error code and perform no deployment action beyond writing the diagnostic record.
- Deployment requests for the same run use a fixed correlation ID — repeated calls return the existing request rather than publishing again.
- Deployment results must be written back to the fact store: without health, business smoke, loaded-artifact, and release record evidence, never mark `DEPLOYED`.
