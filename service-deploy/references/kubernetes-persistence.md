# Kubernetes Persistence Hard Gate

## Unified Logical Service Directories

Kubernetes uses the same logical service directories as VM and Docker: `bin`, `lib`, `releases`, `conf`, `data`, `logs`, `run`, and `release-records`. Every persistence path must map to an existing, accessible, bound PVC/PV or be explicitly declared as `external-managed`. Missing PVC/PV is a hard failure — never use `hostPath`, anonymous node storage, cluster creation, or fallback to Docker/VM.

This document applies only to an existing, accessible, customer-confirmed Kubernetes cluster. It neither installs clusters nor downgrades Kubernetes into Docker or bare-metal execution.

## Resource Table Confirmed First by Implementers

`./doctor.sh` must print the following default resources first, and the implementer gets each row confirmed by the customer:

| Resource | Image Default | Kubernetes Persistence Target | Default Access | Override Rule |
| --- | --- | --- | --- | --- |
| Frontend static assets | `/app/html` in image or service-declared path | Existing PVC/PV | Read-only | Mount only separate `/app/overrides/frontend` |
| Backend package | `/app/bin` in image or service-declared path | Existing PVC/PV | Read-only | Mount only separate backend extension point |
| lib | `/app/lib` in image | Existing PVC/PV | Read-only | Never overwrite `/app/lib`; use `/app/overrides/lib` only |
| conf | Default config in image | Existing PVC/PV | Read-only | Use external config path; keep image defaults intact |
| Database data | No container default data relied on | Dedicated PVC/PV or external DB | Read-write | Never store in container writable layer |
| MinIO / object storage data | No container default data relied on | Dedicated PVC/PV or external object storage | Read-write | Never treat Pod filesystem as sole source |
| Indexes / other data | Per service declaration | Dedicated PVC/PV or external-managed | Per manifest | Must have backup and restore steps |

The customer must choose one for each row:
- `cluster-persistent`: fill in existing and bindable PVC/PV, Namespace, StorageClass, capacity, access modes, and backup policy.
- `external-managed`: fill in external system owner, non-sensitive reference, and restore evidence.
- Unconfirmed or answered with "prepare later": only `dry-run` output is allowed — never create Deployment, StatefulSet, Service, or Pod.

## Read-Only Checks That Must Pass

1. `kubectl`, kubeconfig, context, and Namespace must be exact values specified by the customer.
2. API Server, RBAC permissions, architecture, resource quotas, StorageClass, and image source checks pass.
3. Each `cluster-persistent` PVC/PV already exists or is explicitly bindable; once bound, capacity, access mode, and mount path match the manifest.
4. Every config/code override PVC mounts read-only; database, MinIO, index, and other data PVCs mount read-write per manifest.
5. Record PVC/PV name, Namespace, StorageClass, binding status, backup policy, and restore command reference — never record kubeconfig contents, tokens, or full connection strings.
6. Validate that Kubernetes manifests contain no `hostPath`, no anonymous volumes, no undeclared PVCs, and do not mount the whole `/app` or overwrite `/app/bin`, `/app/lib`, `/app/html`, or the entrypoint.

## Immediate Stop Conditions

`./doctor.sh` must fail and stop on any of:
- Missing existing cluster, context, Namespace, permissions, or StorageClass.
- Required PVC/PV missing, unbound, undersized, or with mismatched access modes.
- Implementer cannot confirm a resource's persistence target, backup ownership, or restore steps.
- Attempt to use `hostPath`, node-local dirs, anonymous volumes, or Pod writable layer in place of PVC/PV.
- Image provides default resources and the corresponding PVC/PV override directory is empty AND intended to be used as an override without fallback semantics (empty code/config override dirs only fall back to image defaults per rules below — never data PVCs).
- Override mount would hide image default resources without a service-declared separate extension point.

## Resource Fallback and Upgrades

An image may bundle complete default frontend, backend, `lib`, and `conf` resources. When a code/config override PVC directory is empty, image defaults are used; when files exist, only files passing manifest validation are loaded and unlisted defaults still load from the image. Upgrades must create a new release and new manifest — never modify old PVC contents or an old release's overlay. When health, effective-load, or smoke checks fail, restore only the recorded previous release and persistence manifest.
