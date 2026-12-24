# service-deploy (`service-deployment`)

[English](./README.md) | [简体中文](./README.zh-CN.md)

> Folder name: `service-deploy` · Skill frontmatter `name`: `service-deployment`. Copy/symlink into the skills directory keeping either your platform's preferred skill directory name (`~/.claude/skills/service-deployment` recommended for exact `name` match).

Linux deployment, upgrade, rollback, restart, release standardization, Docker image build/deploy, Kubernetes workload delivery, and container persistence contract — designed so services can be deployed safely and repeatedly by non-expert operators with **zero human memory of `systemctl`/`docker`/`kubectl` commands**.

## Non-Negotiable Invariants

- **Canonical service root layout**: `<service_root>/bin/` holds the single post-install entry layer (`doctor.sh`, `deploy.sh`, `service.sh`, `rollback.sh`, `uninstall.sh`, `start.sh`, `stop.sh`, `status.sh`, `healthcheck.sh`). Release directories never contain `bin/`. `lib -> releases/<release-id>/lib` is the **only active-version selector** (no `current`, `latest`, or ad-hoc links).
- **Package vs service root**: `install.sh` exists only at delivery package root for one-time bootstrap. Daily operations run only under `<service_root>/bin/`.
- **Three-layer preflight**: Package static contract validation (`scripts/package-contract-test.sh`) → read-only `doctor.sh` site checks → `deploy.sh` mutation gate bound to package SHA, deployment mode, physical directories, and report TTL. Failures (port conflict, disk/inode shortage, permission failure, etc.) stay `dry-run` and never auto-kill processes, change ports, or fix permissions.
- **Persistence confirmation**: Default resource persistence table must be confirmed by the customer before any mutation. Docker uses absolute host paths (`host-persistent`); Kubernetes uses existing bound/bindable PVC/PV (`cluster-persistent`) — never `hostPath`, container writable-layer data, or cluster fallback.
- **Dockerfile discipline**: Digest-pinned bases, build/runtime stage separation, non-root user, local `exec` entrypoint, no runtime downloads/installs, `.dockerignore` protection, and `read_only: true` support.
- **Health & rollback**: Success requires status, readiness, liveness, startup log, dependency, business smoke, and loaded-artifact checks. Rollback targets only recorded `previous_release`; if it also fails health, stop and report — never guess a third release. Default retention keeps 5 verified releases with active/protected sets safe.
- **Frontend Nginx standard**: Immutable releases under `<nginx-root>/html/releases/factory/<release-id>` with atomic `html/factory` symlink switching.

## Files

- [`SKILL.md`](./SKILL.md) — authoritative deployment contract.
- [`references/core-invariants.md`](./references/core-invariants.md) — full verbatim non-negotiable invariants list (summarized in `SKILL.md`).
- [`references/preconditions-and-execution.md`](./references/preconditions-and-execution.md) — full required-input table, zero-experience rules, 12-step workflow, and report schema keys.
- [`references/`](./references/) — 25+ additional reference specs and JSON schemas, including `deployment-package.md`, `deployment-handbook.md`, `deployment-preflight-matrix.md`, `release-layout.md`, `dockerfile-standard.md`, `docker-deployment.md`, `frontend-nginx-standard.md`, `kubernetes-persistence.md`, `lifecycle-modes.md`, `rollback-state-machine.md`, and `release-naming-and-retention.md`.
- [`scripts/`](./scripts/) — read-only contract validators for delivery packages, persistence manifests, frontend Nginx modules, and current layout.
- [`tests/`](./tests/) — contract regression tests (7 shell test scripts).
- [`evals/`](./evals/evals.json) — evaluation cases.

## Usage and Testing

Copy or symlink this folder into your Agent's skills directory (e.g. `~/.claude/skills/service-deployment`), then ask the Agent to prepare a deployment package, write a deployment handbook, or deploy/upgrade a service on a Linux host. Real deployments require explicit user authorization in the current request.

Run tests locally:

```bash
for t in <skill-root>/tests/test-*.sh; do bash "$t"; done
```

## Related Skills

- [`service-deployment` vs `prodflow`](../prodflow/README.md) — `prodflow` orchestrates delivery and calls `service-deployment` for actual deploy execution after user authorization.
- [`logging-boundaries`](../logging-boundaries/README.md) — log lifecycle and retention discipline for deployed services.
