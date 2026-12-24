# Deployment Handbook Standard

This is the standard for operator handbooks delivered to on-site implementers. The handbook must bind to the deployment package version and target readers who have no Linux, Docker, or Kubernetes experience.

## 1. What the First Page Must State

```text
Product: <product name>
Package version: <package_version>
Application version: <application_version>
Build time: <build_time>
Supported OS / architecture: <supported_os>/<architectures>
Supported modes: direct host execution / Docker / existing Kubernetes cluster
Estimated duration: <minutes>
Privilege requirement: <root|sudo|namespace-admin>
Technical contact: <name/channel>
```

Must state explicitly: the Kubernetes section deploys only onto an existing cluster and never creates a cluster; systems outside the support matrix must not proceed with installation.

## 2. One-Page Quick Start

The front of the handbook must clearly separate one-time bootstrap from post-install entrypoints:

```bash
./install.sh      # The single one-time entrypoint at package root
```

The quick path must spell out the three-layer preflight: validate the deployment package first, then the installer runs the service root's `doctor.sh` for read-only host checks, and finally the service root's `deploy.sh` verifies the bound report before allowing changes. Proceeding is forbidden on any port conflict, insufficient disk space/inodes, insufficient permission, or a dry-run report.

`install.sh` belongs only to the delivery package root and covers first install, upgrade bootstrap, and handoff boundaries. After installation succeeds, daily operations must switch to the single set of entrypoints in the installed service root:

```text
<service-root>/bin/
├── doctor.sh
├── deploy.sh
├── service.sh
├── rollback.sh
├── uninstall.sh
├── start.sh
├── stop.sh
├── status.sh
└── healthcheck.sh
```

The service root's `bin/` holds the nine canonical entrypoints. `releases/<release-id>/` must never contain `bin/`, and scripts inside a release must never be used as a second layer of operator entrypoints.

`service.sh` must offer at least these menu options:

```text
1. View service status
2. Start service
3. Stop service
4. Restart service
5. View recent logs
6. View access URL
0. Back
```

Every entrypoint must display package version, current release or target identity, and run applicable health checks after the operation. The handbook must never ask implementers to memorize `systemctl`, `docker compose`, or `kubectl` commands.

## 3. Pre-Deployment Preparation Checklist

```text
[ ] Complete versioned deployment package obtained
[ ] Package name, package version, and SHA-256 verified
[ ] Server or cluster address confirmed
[ ] Admin / namespace permissions confirmed
[ ] Dependencies (database, cache, object storage, etc.) confirmed
[ ] Access ports and domain/certificates confirmed
[ ] Port conflict checks passed, listener boundary and non-sensitive owner summary recorded
[ ] Disk space and inode checks passed, with space reserved for runtime, logs, rollback, and retention
[ ] Runtime user owner/group and read/write/execute permission checks passed
[ ] Data backup location confirmed
[ ] Deployment root, config, data, log, and backup directories confirmed with customer
[ ] Persistence target confirmed item by item for frontend, backend, lib, conf, database, MinIO/object storage, and other non-rebuildable resources
[ ] Docker absolute host paths confirmed; Kubernetes existing PVC/PV, Namespace, StorageClass, and binding status confirmed
[ ] On-site contact and escalation contact designated
```

## 4. Fixed Structure for Every Step

Every operational step MUST use this structure:

```text
Purpose: What this step does now.
Action: Give only copy-paste-ready commands or one explicit choice.
Expected output: What the terminal should display.
If abnormal: Stop immediately, do not guess, and state which diagnostic entrypoint to run.
Done when: How to confirm this step is genuinely complete.
```

Example:

```text
Purpose: Check whether this machine meets deployment prerequisites.

Action: Copy this line into the terminal and press Enter:
./doctor.sh

Expected output: Every "required" item shows "PASS", ending with "Ready to install".

If abnormal: Do NOT run ./deploy.sh. Send the diagnostics package path to the project contact.

Done when: No required item shows "FAIL" and customer directory confirmation is complete.
```

### 4.1 Failure Boundary for One-Click Preflight

`./doctor.sh` must check package contract, OS/architecture, runtime, port conflict, disk space/inodes, directory permissions, memory/CPU/file descriptors/process limits, dependencies, config, existing process/container identity, persistence, logs, and rollback space. The report must bind to package SHA, deployment mode, physical directories, and validity window, and output redacted summaries only.

When any required check fails or customer confirmation is incomplete, the result can only be `dry-run`. One-click entrypoints never automatically kill processes, change ports, clean disks, repair owner/group, change firewall rules, or install Docker/Kubernetes. Implementers should hand the diagnostics package to an administrator or project contact and re-run `./doctor.sh` afterward.

## 5. Choosing Deployment Mode

```text
One physical/VM machine and app runs directly on the server: choose "Direct host execution".
Docker is already running on site: choose "Docker".
A reachable Kubernetes cluster and namespace are already provided on site: choose "Kubernetes".
No Kubernetes cluster: cannot choose Kubernetes — the installer will stop.
```

### Direct Host Execution Chapter

Must explain OS, architecture, privileges, runtime, ports, directories, auto-start, access URL, logs, restart, upgrade, and rollback. Prefer package entrypoints; systemd details belong in troubleshooting notes only.

### Docker Chapter

Must explain Docker daemon, Compose/CLI, offline image import or Registry, ports, persistence mounts, logs, container recovery, restart, upgrade, and rollback. Must show the default resource confirmation table first; frontend, backend, lib, and conf overrides use customer-confirmed absolute host paths, while databases and MinIO/object storage use dedicated data paths. Offline deployments must explicitly say "Do NOT run docker pull".

### Kubernetes Chapter

Must state that only existing clusters are supported and explain how to verify context, Namespace, permissions, images, ConfigMap/Secret, PVC/PV, StorageClass, binding status, service exposure, and rollout. Override directories for frontend, backend, lib, and conf may be empty (empty means image defaults are used); databases and MinIO/object storage must have dedicated PVC/PV or external-managed evidence. When cluster, PVC/PV, or binding status cannot be detected, stop — never use `hostPath`, and provide the list of items the platform admin must supply.

## 6. Config and Customer Directory Confirmation

The handbook must explain configuration in a table: purpose, required or not, example, default, validation rule, and security note. Passwords are never written into the handbook, echoed, or logged; implementers must not edit `.env`, YAML, or JSON files by hand.

The installer must display:

```text
Program/release root: <physical path>
Config directory: <physical path>
Data directory: <physical path>
Log directory: <physical path>
Backup directory: <physical path>
```

Paths must match the customer confirmation sheet. Never write files or stop existing services before `CONFIRM-DIRECTORY` is typed. Ordinary upgrades must not silently change the deployment root.

## 6.1 Resource Persistence Confirmation

Before any deployment action, the implementer must walk the customer through confirming each row of this table:

| Resource | Default State | Docker Target | Kubernetes Target | Override Allowed |
| --- | --- | --- | --- | --- |
| Frontend | Default bundled in image | Absolute host path | Existing PVC/PV | Yes, separate extension point |
| Backend | Default bundled in image | Absolute host path | Existing PVC/PV | Yes, separate extension point |
| lib | Default bundled in image | Absolute host path | Existing PVC/PV | Yes, never overwrite image lib root |
| conf | Default may be in image | Absolute host path | Existing PVC/PV | Yes, external config path |
| Database data | No image default relied on | Dedicated host data path | Dedicated PVC/PV | N/A — must be recoverable |
| MinIO / object storage data | No image default relied on | Dedicated host data path | Dedicated PVC/PV | N/A — must be recoverable |

If a customer has not confirmed a row, run only `./doctor.sh` and report that persistence confirmation is incomplete. Never run `./deploy.sh`, stop services, create containers, or create Pods. Implementers do not hand-edit YAML/JSON — entrypoint scripts collect confirmation and write it into the deployment record.

## 7. Installation Acceptance

```text
[ ] Installer displays "Installation successful"
[ ] Package version and application version match expectations
[ ] Service status is healthy
[ ] Reachable from browser/client
[ ] Login or core business action succeeds
[ ] Data can be saved and read back
[ ] Service recovers automatically after restart
[ ] Log directory is locatable
[ ] Data and backup locations handed over
[ ] Current release_id recorded
[ ] Rollback entrypoint confirmed usable
```

A process existing, a container being `running`, Actuator `UP`, or a Pod being `Ready` are never sufficient alone for final acceptance.

## 8. Upgrade, Restart, Rollback, and Uninstall

- **Upgrade**: Verify package version and SHA-256 → run package-root `./doctor.sh` → customer directory confirmation → run package-root `./deploy.sh` → accept per checklist. (If `doctor.sh`/`deploy.sh` live in `<service-root>/bin/`, use those canonical paths.)
- **Restart**: Run `<service-root>/bin/service.sh restart` → wait for status and health checks → record output.
- **Rollback**: Stop further operations → run `<service-root>/bin/rollback.sh` → wait for previous healthy release → re-run acceptance. Never guess a release on your own.
- **Uninstall**: Run `<service-root>/bin/uninstall.sh` → double-confirm whether to retain data → verify handling of program, config, data, logs, and backups.

If the new release and the recorded previous release both fail health checks, stop, preserve evidence, and contact the owner — never try a third release at random.

## 9. Troubleshooting and Handoff

Organize the troubleshooting chapter by symptom: insufficient permission, port conflict, insufficient disk space/inodes, Docker daemon not running, image import failure, Kubernetes unreachable, database connection failure, health check failure, upgrade failure, rollback failure. For each symptom write the stop condition, `./doctor.sh` step, expected output, and contact path. Never automatically kill processes or ask implementers to run broad destructive fix commands.

At handoff, provide non-sensitive info only:

```text
Package version, application version, deployment mode, release_id, deployment root, access URL, ports, log directory, backup location, diagnostics package path, deployment time, and implementer.
```

Never provide passwords, tokens, private keys, or complete sensitive connection strings.
