# Deployment Preflight Matrix

Environment checks must be read-only and run before any service stop or file write. Check results are classified as `PASS`, `NOTE`, and `FAIL`; any required `FAIL` stops the flow immediately.

## Three-Layer Checks and Unified Gate

One-click deployment must execute in this order: package-root `install.sh` static bootstrap → service-root `bin/doctor.sh` read-only host/cluster preflight → service-root `bin/deploy.sh` pre-mutation gate. On port conflict, insufficient disk space or inodes, insufficient permission, unknown runtime identity, dependency/config failure, or insufficient rollback space, only `dry-run` may be output — never stop services, write directories, create containers/Pods, or switch `lib`. `deploy.sh` must verify the report binding: package SHA, deployment mode, physical directories, and validity window.

Check entrypoints never automatically kill processes, change ports, clean disks, repair owner/group, modify firewalls, or install Docker/Kubernetes. They output only secret-free identity summaries, actual-value summaries, requirements, remediation suggestions, and evidence paths.

## Common Checks

| Check Item | Pass Criteria | On Failure |
| --- | --- | --- |
| Package identity | Manifest, package version, app version, source commit, and SHA-256 complete | Stop; instruct to re-obtain official package |
| Support matrix | OS, architecture, and tool versions within manifest | Stop; do not guess compatibility |
| Privileges | root/sudo or declared operation permissions available | Stop; ask customer admin |
| Customer directories | Root, config, data, log, and backup paths confirmed and absolute | Stop; never create default directories |
| Disk space / inodes | Free bytes and inodes cover package, runtime, logs, data, rollback, and retention reserve | Stop; advise expanding capacity or changing directory |
| Port conflict | Required ports free, or exact `lib` release / container / workload identity evidence present | Stop; list non-sensitive owners and ports |
| Directory permissions | owner/group, mode, and runtime-user permission checks match manifest | Stop; ask admin to fix — never auto-fix |
| Runtime identity | Existing process/container/workload uniquely binds to recorded service identity | Stop; never use broad `kill` |
| Resource reserve | Memory, CPU, file descriptors, process limits, and rollback space meet manifest | Stop; advise adjusting customer resources |
| Package contents | Required entrypoints, mode materials, permissions, and checksums pass | Stop; keep package unextracted to final dir |
| Persistence confirmation table | Frontend, backend, `lib`, `conf`, database, MinIO/object storage, and other non-rebuildable resources each have confirmed target, backup, and restore ownership | Stop; output missing-items dry-run only |

## Direct Host Execution

| Check Item | Pass Criteria | On Failure |
| --- | --- | --- |
| OS / architecture | Matches VM support matrix in manifest | Stop |
| Runtime | Host version sufficient, or bundled runtime checksum passes | Stop — never ask implementers to install online |
| Lifecycle | systemd unit or declared manual-mode materials complete | Stop — never guess stop commands |
| User / directories | Runtime account and directory permissions match declaration | Stop |
| Health / smoke | readiness, liveness, dependency, and business smoke commands exist | Stop — process existence never substitutes for acceptance |

## Docker

| Check Item | Pass Criteria | On Failure |
| --- | --- | --- |
| Docker daemon | Installed, running, and supported version | If verified offline install materials are bundled, may enter Docker install; otherwise stop |
| Compose / CLI | Version and command available | Stop |
| Image materials | Registry digest, local image ID, or archive SHA-256 match manifest | Stop — never use latest-only tags |
| Storage / ports | Docker disk, host dirs, mount permissions, and ports pass | Stop |
| Port conflict | Host port mappings have no unknown owner; container ports match Compose identity | Stop — never delete other containers |
| Host resources | Every `host-persistent` resource has customer-confirmed absolute host path; boundary, permission, space, backup, and restore checks pass | Stop — do not create containers |
| Image default resources | Frontend, backend, `lib`, `conf` defaults exist; empty override dirs fall back to image defaults | Stop — never rely on container writable layer |
| Mount manifest | Every mount declares purpose, read-only flag, backup/restore method, and does not overwrite `/app`, `/app/bin`, `/app/lib`, `/app/html`, or entrypoint | Stop — never create anonymous business volumes |
| Startup behavior | Egress-restricted startup downloads or installs nothing | Stop — preserve failure evidence |
| Container identity | Project, container, release label, image ID, and ports uniquely identifiable | Stop — never use broad `docker rm` patterns |

## Kubernetes (Existing Clusters Only)

| Check Item | Pass Criteria | On Failure |
| --- | --- | --- |
| kubectl | Command exists and version supported | Stop immediately |
| kubeconfig / context | Explicitly points to customer-confirmed cluster | Stop immediately — never guess from default context |
| Cluster connectivity | API server reachable, TLS and auth pass | Stop immediately |
| Namespace | Target namespace exists and customer-confirmed | Stop immediately |
| Permissions | Can run required get/apply/rollout/status verbs | Stop immediately |
| Nodes / architecture | Nodes match image architecture and resource requirements | Stop immediately |
| Storage / exposure | StorageClass and Ingress/LoadBalancer/NodePort scheme confirmed | Stop immediately |
| Port conflict | Service/Ingress/NodePort exposure boundary has no conflict and workload identity is unique | Stop immediately — create no resources |
| Images | Cluster can pull images or offline import completed | Stop immediately |
| Persistence | Every `cluster-persistent` resource uses existing bindable/bound PVC/PV with matching Namespace, StorageClass, capacity, access mode, and backup/restore evidence | Stop immediately |
| Default resource fallback | Frontend, backend, `lib`, `conf` image defaults exist; empty PVC override dirs may use image defaults | Stop immediately |
| No degraded fallback | Manifests contain no `hostPath`, anonymous volumes, or node-local dir in place of PVC/PV | Stop immediately |

When a Kubernetes cluster or usable PVC/PV is missing, never install k3s, create a cluster, use `hostPath`, or fall back to Docker or direct host execution. The installer outputs only the checklist of items the customer must supply: cluster address, kubeconfig, context, Namespace, permissions, image source, PVC/PV, StorageClass, backup/restore plan, and service exposure plan.

## Output Requirements

Every check outputs a non-sensitive line:

```text
[PASS] Package version: 2.4.1
[PASS] Customer deployment root: /data/company/app
[FAIL] Docker daemon: not running
Remediation: Ask the customer administrator to start Docker, then re-run ./doctor.sh
Diagnostics package: /tmp/service-deploy-diagnostics-<timestamp>.tar.gz
```

Output must include preflight report binding, free disk bytes/inodes, permission check results, and dry-run reasons — and must never output passwords, tokens, private keys, full connection strings, or kubeconfig contents.
