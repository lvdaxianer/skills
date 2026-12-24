# Inputs, Zero-Experience Delivery, and Ordered Workflow

> Full required-input contract, zero-experience delivery rules, 12-step execution workflow, and report schema keys. Back to [SKILL.md](../SKILL.md).

## ## Required inputs and preconditions

Collect and validate before any stop or write action:

| Input | Required contract |
| --- | --- |
| `package_manifest` | Versioned `package-manifest.json` matching [deployment-package-manifest.schema.json](deployment-package-manifest.schema.json), package SHA-256, source commit and supported mode payloads |
| `preflight_contract` | Manifest `preflight` object declaring common/mode checks, port conflict policy, storage byte/inode thresholds, permission targets, host resources and dependency checks |
| `preflight_report` | Fresh, redacted `doctor.sh` report bound to package SHA, deployment mode, resolved physical directories and report timestamp; required before mutation |
| `package_version` | Required immutable package identity; reject `latest`, `final`, missing or content-changing reuse |
| `deployment_mode` | Explicitly `vm`, `docker` or `kubernetes`; select before mode-specific checks |
| `DEPLOY_ROOT` | Absolute final service root; `/opt` is only a proposed value until customer confirmation; normalize physically before use; never append `service_name` |
| `directory_confirmation` | Customer-confirmed absolute root/config/data/log/backup paths, owner, permissions, space and data retention decision |
| `service_name` | Lowercase slug; reject `/`, `..`, whitespace, shell metacharacters and empty values |
| `artifact` | Path/package, type, SHA-256, version source, expected files and owner/group |
| `release_number` | Allocated by the sequence state under a service lock; never manually guessed |
| `config_path` | `<service-root>/conf/<name>`; external to releases |
| `runtime_target` | Exactly `host-process` or `docker-container` |
| `lifecycle.mode` | Exactly `systemd`, `manual-foreground` or `manual-background` |
| lifecycle commands | Exact start, stop, status, readiness, liveness and smoke commands |
| Docker manifest | Required for `docker-container`: `release_mode` (`initial-image`, `image-update` or `override-only`), optional `base_release`, `image_transport`, service/release tag, Registry and manifest digest only when `registry` is selected, local image ID for `local-daemon`/`archive`, `build_mode` (`built` or `reused`), latest alias status, Dockerfile/build evidence, Compose/CLI manifest, declared mounts, container labels, release-bound override manifest and optional override-compaction evidence |
| `persistence_resources` | Required for Docker/Kubernetes: default resource rows, customer decision, default-in-image flag, host path or PVC/PV target, container path, read-only flag, override policy, backup, restore procedure and confirmation record |
| `persistence_confirmation` | Required before mutation: every default resource is `confirmed`, or is explicitly `external-managed` with owner and recovery evidence; missing rows are dry-run only |
| release-bound overrides | Required for Docker when overrides exist: current delta under `<service-root>/releases/<release-id>/overrides/`, ordered `override_chain` of physical release layers, per-file SHA-256, effective mount/container paths, precedence and compatibility evidence; a global `<service-root>/overrides/` directory MUST NOT be used as an effective input |
| persistence mounts | Required for Docker data/config/index paths: host path, container path, purpose, read-only, backup and restore procedure |
| `migration` | Whether migrations exist, compatibility class, runner and approval/backup evidence |
| `retention` | Integer `>=0`; default `5` |

If a required input is unavailable, stop with a dry-run report. Do not infer a health endpoint, process identity, database safety, or stop command.

## ## Zero-experience delivery contract

When the user is preparing a deployment package or writing an implementation handbook, read the relevant files in this order:

1. [deployment-package.md](deployment-package.md) for package identity, mode payloads, offline closure, customer directory confirmation and delivery evidence.
2. [deployment-preflight-matrix.md](deployment-preflight-matrix.md) for the exact read-only checks and stop conditions for VM, Docker and an existing Kubernetes cluster.
3. [deployment-handbook.md](deployment-handbook.md) for the operator-facing quick path, one-click operations, configuration prompts, acceptance, upgrade, rollback, uninstall and incident handoff.
4. [kubernetes-persistence.md](kubernetes-persistence.md) for the existing-cluster PVC/PV gate and no-hostPath rule.
5. [deployment-package-manifest.schema.json](deployment-package-manifest.schema.json), [docker-persistence-manifest.schema.json](docker-persistence-manifest.schema.json), [kubernetes-persistence-manifest.schema.json](kubernetes-persistence-manifest.schema.json), `scripts/package-contract-test.sh` and `scripts/persistence-contract-test.sh` for machine validation.

The generated package and handbook MUST make the bootstrap and installed operator actions obvious:

```text
./install.sh      # One-time install/upgrade bootstrap
# After installation: <service_root>/bin/service.sh restart
# Daily entrypoints: doctor.sh deploy.sh service.sh rollback.sh uninstall.sh
# Lifecycle helpers: start.sh stop.sh status.sh healthcheck.sh
```

The bootstrap command is copied from the delivery package only for first installation. After installation, the handbook and success output MUST point to all nine commands under `<service_root>/bin/`; operators MUST NOT return to the delivery package directory or call scripts under `releases/<release-id>/bin/` for daily operations.

Do not ask a zero-experience operator to hand-edit YAML/JSON/env files, remember systemd/Docker/kubectl commands, select a release by guessing, or continue after a required preflight failure. Every handbook step MUST state purpose, operation, expected output, stop action and completion mark. The package version MUST appear in the handbook title, preflight output, install preview, success report, record and handoff.

Before installation, ask for the deployment mode and print the default persistence resource table. The customer MUST confirm every row as host-persistent, cluster-persistent or external-managed before the selected mode's preflight can pass. For Kubernetes, validate `kubectl`, kubeconfig, context, cluster connectivity, namespace, permissions, architecture, existing PVC/PV binding, storage and image availability; if any required item fails, stop without installing Kubernetes, using hostPath, creating application resources or falling back to VM/Docker.

The one-click preflight contract MUST be visible before installation. The package validator checks static package facts; `./doctor.sh` checks the selected host or existing cluster read-only; `./deploy.sh` accepts only a fresh redacted report whose package SHA, deployment mode, resolved directories and validity window match the current input. Any port conflict, insufficient bytes/inodes, owner/group or read/write/execute permission failure, resource shortfall, dependency/configuration failure, ambiguous process identity or missing rollback reserve MUST leave the run as `dry-run`. The entrypoints MUST NOT automatically kill processes, change ports, delete files, repair permissions, change firewall rules or install Docker/Kubernetes.

## ## Ordered workflow

Read only the references relevant to the request, then execute these gates in order:

1. Verify the versioned package manifest, package SHA-256, `preflight` contract, supported mode, default persistence resource catalog and customer-confirmed directory table. Ask for each resource decision and run the selected-mode read-only preflight; stop on any missing confirmation or required failure before resolving or writing service paths.
2. Resolve and record `DEPLOY_ROOT` as `service_root`, then resolve physical `releases`, `lib`, `conf`, `data`, `logs`, `run`, and `release-records`. Acquire `<service-root>/run/deploy.lock` with `flock` or a host-equivalent exclusive lock.
3. Validate the persistence resource manifest before artifact extraction. For Docker, resolve every host-persistent target as an absolute customer-approved path and validate mounts, permissions, space, backup and restore evidence. For Kubernetes, verify every cluster-persistent target is an existing bound or bindable PVC/PV in the confirmed Namespace and reject `hostPath`, anonymous volumes and missing StorageClass. Then validate artifact SHA-256 and archive contents before extracting into staging. For Docker, classify the release before validating transport: if no verified prior Docker release/image exists, require a new image build; if the change is override-only, reuse the recorded image identity and verify it is available or recoverable; if any packaged image input changed, require a new build; if the build compacts overrides, require recorded source-chain evidence and verify the materialized effective tree. Then validate the selected transport: Registry mode requires the resolved manifest digest and pull evidence; local-daemon mode requires an existing local image ID; archive mode requires a SHA-256-verified `docker save` archive and `docker load` evidence. In image-build modes validate Dockerfile/build evidence; in override-only mode validate the recorded base release's Dockerfile/build evidence and exact image identity. Always validate the service/release tag, OCI labels, provenance/SBOM policy, required runtime files, ordered override chain, compaction evidence when present and rendered Compose/CLI/Kubernetes manifest. Reject path traversal, tarbomb, unsafe links, external directory targets, bad permissions, missing required files, bundled live configuration and runtime download/install behavior.
4. Validate external configuration with the selected loader contract. Prefer a dedicated parser; a Shell loader is allowed only after restricted `KEY=value` validation. For Docker, validate every declared host mount physically and never copy a package env file over `<service-root>/conf`.
5. Allocate the next sequence in `release-records/sequence.state` (`0600`, deployment-user owned) while holding the service lock. Persist the allocation/attempt record before promoting the release; a failed attempt consumes the number.
6. Promote a complete staging directory or Docker release descriptor to `releases/<release-id>`. Run the contract test against the nine `<service_root>/bin/` entrypoints and the exact `lib` target; for Docker, render Compose with physical absolute paths for every release in `override_chain`, then validate the release mode, base release when present, transport-specific image identity, labels, mounts, ordered layer precedence and offline/egress-restricted startup. An override-only release must prove that its image identity equals the recorded base release identity. A compaction release must prove that the new image contains the recorded effective override tree and therefore does not depend on deleted source layers.
7. Detect migration content and apply the migration gate. Prefer expand/contract; do not allow an unapproved incompatible or irreversible migration.
8. Transition state `prepared -> validated -> stopped -> switched -> started`. Stop using the selected mode, atomically replace `lib` with a same-directory temporary symlink, verify its physical target, and start the host process or exact Docker/Compose identity using the declared environment-loading path.
9. Transition to `health-verified` only after the complete health matrix passes. For manual-foreground, the operator must confirm the foreground process is running before checks; `Ctrl+C` is the stop action.
10. Write a schema-valid record and transition to `recorded`. Only after the release is verified and recorded may Docker update `<service-name>:latest` to the exact verified local image identity; Registry mode updates the remote alias by manifest digest, while local-daemon/archive mode tags the verified local image ID. Re-inspect the alias. If alias update/verification fails, keep the digest- or ID-pinned service running, record `latest_alias.status=failed`, and require an operator retry; do not roll back a healthy service solely for an alias failure. On any release failure, keep the new release/descriptor, record `failed_phase`, leave the previous `latest` unchanged, atomically restore `previous_release`, its image/override inputs and persistence manifest when Docker is used, restart it, and re-run status and health.
11. If rollback health passes, update `latest` to the previous release identity and verify it; Registry mode uses the previous manifest digest and local modes use the previous image ID. State is `rolled-back`. If rollback health fails, state is `failed` with incident evidence and no third-release selection. Release the lock even after interruption via trap/reconcile.
12. Run `retention preview`, review the exact deletion set, then run `retention apply --apply` only after success is recorded. For compaction, this is the only cleanup path: never delete source layers from the image build step. Retention errors never delete protected or uncertain paths; every release referenced by a protected `override_chain` is protected too.

## ## Required report

Use the same keys as the schema, including:

```text
schema_version, service, service_root, host, operator, timestamp, timezone,
package_version, application_version, deployment_mode, runtime_target, container,
lifecycle_mode, environment_loading, version_source, source_commit,
release_id, release_number, artifact, artifact_checksum, previous_release,
current, status, failed_phase, health_check, smoke_check, rollback_target,
rollback_result, retention, deleted_releases, record_path
```

Every report MUST also include redacted `preflight` evidence with `contract_checksum`, `report_id`, `generated_at`, `expires_at`, selected mode checks, port conflict results, free bytes/inodes, permission results, resource results, dependency/configuration results, remediation summaries and evidence paths. The report binding MUST be checked again by `deploy.sh`; it is not a substitute for health verification.

For a Docker report, also include `release_mode`, `base_release`, `build_mode`, `override_chain`, `override_compaction`, image transport, optional Registry, immutable release tag, identity kind and image identity (manifest digest or local image ID), latest alias status/target identity/evidence path, Compose project, container ID when available, physical release root, release-bound Compose path, persistence mount summary, override manifest checksum and effective override files. For a dry run, label it `dry_run: true`, list exact commands and missing inputs, and do not fabricate status, health or checksum results.
