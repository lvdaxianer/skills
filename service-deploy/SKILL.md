---
name: service-deployment
description: "Use for Linux service deploy, upgrade, rollback, restart, release, Docker image build/deploy, Kubernetes workload delivery, container persistence, deployment-package preparation, operator-handbook writing, or deployment-standard work. Enforces one canonical service-root/bin entry layer, immutable releases/lib selector, versioned packages, machine-verifiable preflight, customer-confirmed persistence, safe lifecycle modes, health gates, auditable rollback, five-release retention, and optional backend/frontend/nginx/Docker stack deployment."
compatibility: "Linux shell utilities; systemd optional; service-specific lifecycle and health commands required."
---

# Service Deployment Standard v2

Use this Skill whenever a service is deployed, upgraded, rolled back, restarted, published, or standardized on Linux. It is a contract for deployment decisions, not a service-specific implementation. Never connect to a server, execute a real deployment, or expose secrets unless the user explicitly authorizes that operation in the current request.

## Core Invariants Summary

Full non-negotiable text is in [`references/core-invariants.md`](references/core-invariants.md). Always enforce at minimum:

- **One bootstrap vs daily entry layer**: Delivery package root provides only `install.sh`. Installed service root provides nine executable entrypoints under `<service_root>/bin/`: `doctor.sh`, `deploy.sh`, `service.sh`, `rollback.sh`, `uninstall.sh`, `start.sh`, `stop.sh`, `status.sh` and `healthcheck.sh`. The service root has no duplicate scripts, and `releases/<release-id>/bin/` is forbidden.
- **Single selector and physical paths**: `lib -> releases/<release-id>/lib` is the only active-version selector (reject `current`, `active-release`, dangling/escaping links). `DEPLOY_ROOT` is the customer-confirmed absolute final service root; never append `service_name`. Templates use resolved physical path variables (`RELEASE_ROOT`, `CONF_ROOT`, `DATA_ROOT`, `LOG_ROOT`, `RUN_ROOT`, `RECORD_ROOT`).
- **Customer confirmation before mutation**: Confirm `DEPLOY_ROOT` plus config/data/log/backup paths and every persistence row before any stop, write, container/Pod creation, or `lib` switch. Unconfirmed input produces `dry-run` only (`/opt` is only a proposal until confirmed).
- **Explicit modes**: `deployment_mode` is `vm`, `docker`, or `kubernetes`; `runtime_target` is `host-process` or `docker-container`; lifecycle mode is `systemd`, `manual-foreground`, or `manual-background` (PID file alone is never proof).
- **Immutable releases & identities**: Package identity requires immutable `package_version`, `application_version`, commit/`manual`, and SHA-256 manifest (`latest`/`final` rejected). Releases are immutable directories (or immutable Docker release tag + resolved digest/local image ID + release record). Release IDs match `<service-name>-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>` with monotonic service-local sequence under lock.
- **Preflight gate (three layers)**: `preflight` contract in manifest (port conflict policy, bytes/`inode` thresholds, permission targets, resources, dependencies) → package static validation → read-only `doctor.sh` → `deploy.sh` mutation gate verifying report binding to package SHA, mode, physical dirs, and validity window. Any port conflict, insufficient inode/bytes, permission failure, stale/mismatched report keeps run in `dry-run`. Entrypoints never auto-kill processes, change ports, delete files, or repair permissions automatically. Port conflict reports listener boundary and non-sensitive owner summary; unknown owner is a hard failure.
- **Persistence rules**: Docker `host-persistent` uses customer-confirmed absolute host paths; Kubernetes `cluster-persistent` uses existing reachable PVC/PV (`hostPath`, anonymous business volumes, or falling back to Docker/VM are forbidden). Mounts never replace `/app`, `/app/bin`, `/app/lib`, `/app/html`, or entrypoint. Container writable layer is never the sole copy of data/config/certs/records. No global shared `<service-root>/overrides/` — use release-bound deltas and ordered `override_chain`.
- **Docker image rules**: Image builds satisfy [dockerfile-standard.md](references/dockerfile-standard.md) (digest-pinned bases, build/runtime stages, non-root, local entrypoint, no runtime downloads). First Docker release requires a verified build; `override-only` reuses exact verified base image identity into a new release directory; image-content changes require rebuild; compaction records source chain and effective-tree checksum before any source cleanup. Transport is `registry`, `local-daemon`, or `archive`; update `:latest` alias only after verified record (by digest for registry, local ID for local modes).
- **External config, lifecycle, health**: External config outside releases via restricted parser/loader contract. Atomic `lib` switch via temp symlink in `service_root` + rename. Release succeeds only after status, readiness, liveness, startup-log, dependency, business smoke and loaded-artifact checks pass (process running or Actuator `UP` alone is insufficient).
- **Rollback and retention**: Failed releases stay on disk marked failed/unverified. Rollback targets only recorded `previous_release`; if rollback health also fails, stop and report incident — never guess a third release. Default retention keeps five newest verified releases while protecting `lib` target, previous, active, failed, unverified, and override-chain-referenced releases; `retention preview` before `--apply`.
- **Redaction**: Reports and records never contain env values, passwords, tokens, private keys, or complete sensitive connection URLs.

## Required Inputs (Summary)

Collect and validate every input in the full table at [`references/preconditions-and-execution.md`](references/preconditions-and-execution.md) before any stop or write action — notably `package_manifest`, `preflight_contract`, `preflight_report`, `package_version`, `deployment_mode`, `DEPLOY_ROOT`, `directory_confirmation`, `service_name`, `artifact`, `release_number`, `config_path`, `runtime_target`, `lifecycle.mode`, exact lifecycle/health commands, Docker manifest (for containers), `persistence_resources`, `persistence_confirmation`, release-bound overrides/mounts, `migration`, and `retention` (integer `>=0`, default `5`). Never infer health endpoints, process identity, DB safety, or stop commands.

## Ordered Workflow (Summary)

Read only relevant references and execute the detailed steps in [`preconditions-and-execution.md`](references/preconditions-and-execution.md) in order:

1. Verify package manifest, SHA-256, `preflight` contract, mode, persistence catalog and confirmed directories; run selected-mode read-only preflight before writing paths.
2. Resolve physical `service_root` paths and acquire `<service-root>/run/deploy.lock` (`flock` or host-equivalent).
3. Validate persistence manifest, artifact SHA-256/archive safety, Docker release classification/transport/build or override chain evidence, and rendered manifests.
4. Validate external config with restricted parser/loader (never copy package env over `<service-root>/conf`).
5. Allocate next sequence in `release-records/sequence.state` (`0600`) under lock; persist attempt before promoting (failed attempt consumes number).
6. Promote staging/descriptor to `releases/<release-id>`; verify nine `bin` entrypoints, exact `lib` target, and Docker identity/chain checks.
7. Apply migration gate (prefer expand/contract; block unapproved incompatible/irreversible migrations).
8. Transition `prepared -> validated -> stopped -> switched -> started`; atomic `lib` switch and exact start via declared env-loading path.
9. Reach `health-verified` only after full health matrix passes (for `manual-foreground`, operator confirms foreground process; `Ctrl+C` stops).
10. Write schema-valid record (`recorded`); only then update/verify `latest` alias (`latest_alias.status=failed` + retry on alias failure without rolling back a healthy service). On release failure, keep evidence, restore `previous_release` atomically, restart, re-verify.
11. If rollback health passes, update `latest` to previous identity and mark `rolled-back`; otherwise mark `failed` with incident evidence (no third release). Release lock via trap/reconcile.
12. Run `retention preview`, review exact set, then `retention apply --apply` only after success recorded (compaction cleanup only via this path; never delete protected or uncertain paths).

## Zero-Experience Delivery Rules

When preparing a package or handbook, read `deployment-package.md`, `deployment-preflight-matrix.md`, `deployment-handbook.md`, `kubernetes-persistence.md`, and the manifest schemas/scripts in routing below. Generated handbook and installer output must state purpose, action, expected output, stop action, and completion mark in every step; never require hand-editing YAML/JSON/env, memorizing `systemctl`/`docker`/`kubectl`, or guessing releases. Package version must appear in handbook title, preflight output, install preview, success report, record, and handoff.

## Required Report

Use the schema keys listed in [`preconditions-and-execution.md`](references/preconditions-and-execution.md) plus redacted `preflight` evidence (`contract_checksum`, `report_id`, `generated_at`, `expires_at`, checks, `port conflict` results, bytes/`inode`, `permission` results, remediation, evidence paths). The report binding MUST be re-checked by `deploy.sh`. Docker reports add `release_mode`, `override_chain`, transport/image identity, alias status, Compose paths, and mount summary; dry runs set `dry_run: true` without fabricating status or health.

## Reference routing

- [core-invariants.md](references/core-invariants.md): full non-negotiable invariants list summarized above.
- [preconditions-and-execution.md](references/preconditions-and-execution.md): full required inputs table, zero-experience rules, detailed 12-step workflow, and report keys.
- [release-layout.md](references/release-layout.md): root, physical path, lib selector contract and layout.
- [release-naming-and-retention.md](references/release-naming-and-retention.md): ID grammar, sequence state, lock, preview/apply and protection set.
- [artifact-and-config-security.md](references/artifact-and-config-security.md): archive, permissions, SHA-256 and env parser/source boundaries.
- [docker-deployment.md](references/docker-deployment.md): Docker image, registry, persistence, override, lifecycle, recovery and image retention contract.
- [dockerfile-standard.md](references/dockerfile-standard.md): Dockerfile structure, build/runtime boundary, resource completeness and no-runtime-download contract.
- [docker-persistence-manifest.schema.json](references/docker-persistence-manifest.schema.json): machine-readable Docker persistent mount and release-bound override manifest schema.
- [kubernetes-persistence.md](references/kubernetes-persistence.md): Kubernetes existing-cluster PVC/PV persistence gate, resource confirmation table and no-hostPath fallback rule.
- [kubernetes-persistence-manifest.schema.json](references/kubernetes-persistence-manifest.schema.json): machine-readable PVC/PV confirmation and no-hostPath schema.
- [docker-release-manifest.schema.json](references/docker-release-manifest.schema.json): machine-readable release unit schema binding image, physical Compose, override checksums and source commit.
- [docker-compose.template.yaml](references/docker-compose.template.yaml): safe Compose starting template; replace service-root and mode-specific image identity after validation.
- [lifecycle-modes.md](references/lifecycle-modes.md): systemd, manual foreground/background, process identity and interruption handling.
- [database-and-health.md](references/database-and-health.md): migration gates and health/smoke matrix.
- [rollback-state-machine.md](references/rollback-state-machine.md): states, transitions, reconcile and incident stop.
- [stack-and-recoverability.md](references/stack-and-recoverability.md): backend/frontend/nginx/migration stacks and service recovery.
- [deployment-checklist.md](references/deployment-checklist.md): executable preflight-to-retention checklist.
- [release-record.schema.json](references/release-record.schema.json): release record schema.
- [knowledge-app-example.md](references/knowledge-app-example.md): historical layout example only; never copy its secrets or hard-code its host.
- [sceneforge-issue-mapping.md](references/sceneforge-issue-mapping.md): map observed deployment findings to v2 controls.
- [deployment-package.md](references/deployment-package.md): versioned package identity, mode payloads, offline closure, package layout, directory confirmation and delivery validation.
- [deployment-handbook.md](references/deployment-handbook.md): zero-experience quick path, one-click deployment/service operations, mode chapters, acceptance, upgrade, rollback, uninstall and handoff.
- [deployment-preflight-matrix.md](references/deployment-preflight-matrix.md): read-only checks, pass conditions and stop actions for VM, Docker and existing Kubernetes.
- [deployment-package-manifest.schema.json](references/deployment-package-manifest.schema.json): machine-readable package identity, supported modes, entrypoints, payloads and file checksums.

Reusable local helpers:

- `scripts/current-contract-test.sh`: safe current/release/service-root path contract test; it does not start a service unless explicitly asked.
- `scripts/retention.sh`: preview by default and explicit `--apply` deletion of an exact safe set.
- `scripts/package-contract-test.sh`: read-only package identity, entrypoint, payload, checksum, link and sensitive-file validator.
