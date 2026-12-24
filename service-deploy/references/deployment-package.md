# Deployment Package Contract

This is the delivery package standard for package producers. A deployment package is not a standalone JAR, image, or YAML file — it is a complete delivery unit bundling version identity, per-mode materials, runtime closure, operator entrypoints, documentation, and verification evidence.

## 1. Package Identity

Package archive filenames MUST follow:

```text
<service-name>-package-<package-version>-<YYYYMMDD>-<architecture>.tar.gz
```

Untraceable names such as `latest.zip`, `final.tar.gz`, or `production-final.zip` are forbidden. Package version, application version, and server release ID are three distinct fields:

| Identity | Purpose | Origin |
| --- | --- | --- |
| `package_version` | Immutable delivery package version | Build/release pipeline |
| `application_version` | Version of the program inside the package | Application build artifact |
| `release_id` | One deployment on the customer machine | Deploy lock and `sequence.state` |

`package-manifest.json` inside the package MUST record package version, application version, build time, source commit, supported OS, CPU architecture, supported modes, offline capability, permissions, ports, migration notes, entrypoints, per-file SHA-256, mode payloads, default persistence resource directories, and the `preflight` contract. The resource inventory covers at least frontend, backend, lib, conf, database, and MinIO/object storage, marking image defaults, container extension paths, read-only attributes, override permission, backup requirements, and "must be confirmed by customer".

## 1.1 One-Click Deployment Preflight Contract

`preflight` MUST declare common checks, supported-mode checks, port conflict policy, minimum free bytes and inodes on target paths, owner/group/mode and read/write/execute permission requirements, memory/CPU/file descriptors/process limits, dependencies, and rollback space. Package validation only checks these fields are complete, safe, and parseable; actual port conflict, disk space/inodes, permission, and dependency connectivity on the target host are checked read-only by `./doctor.sh`.

The relationship between package validation, doctor, and deploy is fixed:

```text
package-contract-test.sh  ->  ./doctor.sh  ->  ./deploy.sh
     Static facts               Site facts        Mutation gate
```

When preflight declarations, port conflict checks, space/inode, permission declarations, or report binding are missing, the installer may output `dry-run` only — it must not stop services, write files, create containers/Pods, or switch `lib`.

## 2. Recommended Directory Layout

```text
deploy-package/
├── install.sh                  # Single one-time package-root entrypoint
├── package-manifest.json
├── checksums.sha256
├── docs/
│   ├── 00-getting-started.md
│   ├── 01-choosing-a-mode.md
│   ├── 02-direct-host.md
│   ├── 03-docker.md
│   ├── 04-kubernetes.md
│   ├── upgrade.md
│   ├── rollback.md
│   ├── uninstall.md
│   ├── troubleshooting.md
│   └── acceptance-checklist.md
├── modes/
│   ├── vm/
│   │   ├── runtime/
│   │   ├── service/
│   │   └── scripts/
│   ├── docker/
│   │   ├── image.tar
│   │   ├── compose.yaml
│   │   └── scripts/
│   └── kubernetes/
│       ├── manifests/
│       ├── values.example.yaml
│       └── scripts/
└── app/
    ├── application/
    ├── bin/                    # The nine scripts installed into service_root/bin
    ├── config.schema.json
    ├── health/
    └── smoke/
```

If a mode is not in the package's support matrix, the manifest MUST state why explicitly — never leave half-populated directories that look usable but are unverified.

The package root holds only `install.sh`, responsible for one-time verification, initial install, and upgrade bootstrap. After installation, the deployer must materialize the nine entrypoints physically under `<service-root>/bin/`. Subsequent daily operations must neither return to the package root nor invoke release-internal shell scripts directly.

## 3. Materials Required by Each of the Three Modes

### Direct Host Execution

- Complete application files and SHA-256.
- Verified runtime, or a runtime bundled in the package for offline use.
- systemd unit or explicit `manual-foreground` / `manual-background` lifecycle materials.
- External config templates, data directory initialization, log directory, and backup instructions.
- Status, readiness, liveness, startup-log, and business smoke checks.
- Restart recovery, upgrade, and rollback scripts.

### Docker

- Verified immutable release tag.
- Registry mode manifest digest, or `local-daemon` / `archive` mode local image ID.
- Offline `docker save` archive with SHA-256, or verified Registry info.
- Rendered Compose/CLI manifests using physical absolute paths — never `current` or other implicit selectors as mount sources.
- Default resource persistence confirmation table: frontend, backend, `lib`, `conf`, database, MinIO/object storage, indexes, and other non-rebuildable resources confirmed item by item.
- Persistence mount manifest: customer-confirmed absolute host paths, container paths, purpose, read-only flag, backup, and restore method. Code/config override directories may be empty but must exist in the manifest.
- Release-bound override delta, `override_chain`, file checksums, and load order.
- Offline / egress-restricted startup, container identity, health, and business smoke evidence.

### Kubernetes

- Prerequisites for connecting to an existing cluster; the package never installs Kubernetes.
- Namespace, permissions, image source, ConfigMap/Secret inputs, persistence storage, and service exposure declarations.
- Default resource persistence confirmation table: frontend, backend, `lib`, `conf`, database, MinIO/object storage, indexes, and other non-rebuildable resources each mapped to existing PVC/PV or `external-managed`.
- Existing PVC/PV, StorageClass, capacity, access modes, binding checks, backup, and restore evidence — never substitute `hostPath` for missing storage.
- Deployment/Service/Ingress/probe/resource-limit manifests or Helm values.
- Offline image import or private registry plan.
- Rollout, readiness, business smoke, upgrade, and rollback checks.
- Guardrails against wrong `kubectl` context and namespace.

## 4. Package Build and Pre-Delivery Verification

1. Pin source commit, application version, package version, and OS/architecture support matrix.
2. Generate package directories, manifest, checksums, and docs.
3. Run `scripts/package-contract-test.sh <package-root>`.
4. Run `doctor.sh` on a clean supported OS, verify port conflict, disk space/inodes, permission and resource results, then execute first deploy, restart, acceptance, upgrade, and rollback.
5. In Docker mode verify offline image import; in Kubernetes mode verify an existing cluster and namespace permissions.
6. Verify failed releases keep evidence and customer data/directory paths were not wrongly written.
7. Release the package archive, SHA-256, matching handbook, and acceptance checklist together — never ship bare program files alone.

## 4.1 Resource Persistence Confirmation Gate

The package must include a printable resource confirmation table. By default it contains at least these rows:

| Resource | Image Default Exists? | Customer-Confirmed Target | Default Override Method |
| --- | --- | --- | --- |
| Frontend | Yes | Docker absolute host path / Kubernetes PVC/PV | Dedicated frontend extension point, read-only |
| Backend | Yes | Docker absolute host path / Kubernetes PVC/PV | Dedicated backend extension point, read-only |
| `lib` | Yes | Docker absolute host path / Kubernetes PVC/PV | Dedicated lib extension point, read-only |
| `conf` | May exist | Docker absolute host path / Kubernetes PVC/PV | External config path, read-only |
| Database data | Usually no | Dedicated host path/PVC/PV or external DB | Dedicated writable data mount |
| MinIO / object storage data | Usually no | Dedicated host path/PVC/PV or external object storage | Dedicated writable data mount |
| Indexes / other non-rebuildable data | Per service declaration | Dedicated host path/PVC/PV or `external-managed` | Per manifest declaration |

Each row must record decision, confirmer, confirmation time, backup policy, restore steps, and record path. Without confirmation, stopping services, writing files, creating containers/Pods, or switching `lib` is forbidden — output dry-run only.

## 5. Forbidden Contents Inside Packages

- Production passwords, tokens, private keys, or real connection strings.
- Developer machine absolute paths, live `conf/`, logs, release records, or customer data.
- Scripts that download or install dependencies over the network at startup.
- Image identities with only a `latest` tag.
- Implicit steps requiring implementers to hand-edit complex YAML, JSON, or shell env files.
- Persistence directories lacking an owner, permissions, backup, or restore policy.

## 6. Directory Confirmation Requirement

Before any service stop, directory creation, config write, or image import, `deploy.sh` must display and ask the customer to confirm:

```text
Deployment root (service_root): ________________
Config directory: _____________________________
Data directory: _______________________________
Log directory: ________________________________
Backup directory: _____________________________
Runtime account: ______________________________
Service ports: ________________________________
Minimum free disk bytes / inodes: ______________
Directory owner/group/permissions: _____________
```

Deployment root is the final physical `service_root` — `service_name` must never be auto-appended. `/opt` is only a suggested default pending customer confirmation. Confirmed results and physical paths MUST be written into the deployment record.
