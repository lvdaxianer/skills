# service-deployment-persistence-gate Specification

## Purpose

为 VM、Docker 和 Kubernetes 部署建立默认资源确认、模式化持久化目标、镜像回退和未满足即停止的统一门禁。

## Requirements

### Requirement: Deployment resources require explicit persistence decisions

Every package supporting host-process, Docker or Kubernetes MUST declare one logical persistence catalog for the service root: `lib`, `conf`, `data`, `logs`, `run` and `release-records`, plus frontend, backend, database, object-storage and other non-rebuildable resources where applicable. Each row MUST have a customer decision, recovery owner, backup policy and restore procedure before deployment mutates state.

#### Scenario: Default resource confirmation is complete

- **WHEN** every listed resource has a customer confirmation, recovery owner, backup policy and restore procedure
- **THEN** mode-specific preflight may validate the physical persistence target while preserving the same logical service-root paths

#### Scenario: Default resource confirmation is incomplete

- **WHEN** any `lib`, `conf`, `data`, `logs`, `release-records`, frontend, backend, database or object-storage row is unconfirmed
- **THEN** deployment MUST stop before modifying the service and MUST print the missing row and the required confirmation fields

### Requirement: Persistence targets are mode-specific and fail closed

All supported modes MUST expose the same logical service-root layout. VM deployments MUST use customer-confirmed absolute host directories; Docker MUST map customer-confirmed host paths or named volumes to the declared logical paths; Kubernetes MUST use an existing reachable cluster and existing bound or bindable PVC/PV for each persisted logical path. Kubernetes MUST NOT silently use `hostPath`, create a cluster, or fall back to Docker/VM. External-managed rows MUST name the external owner and non-sensitive recovery evidence.

#### Scenario: VM persistence passes

- **WHEN** each confirmed absolute VM directory exists under the service root, has declared ownership/permissions/space and is backed up according to the manifest
- **THEN** deployment may render the host-process layout and MUST report the resolved physical paths

#### Scenario: Docker host persistence passes

- **WHEN** each resolved absolute host path or declared volume exists, is customer-confirmed, has declared ownership/permissions/space and is backed up according to the manifest
- **THEN** deployment may render the exact Compose mount to the corresponding logical service-root path

#### Scenario: Kubernetes PVC/PV is missing

- **WHEN** a required PVC/PV, StorageClass, binding or recovery policy is missing for a declared logical path
- **THEN** the deployment MUST stop before creating application resources and MUST report the exact storage prerequisite

#### Scenario: Kubernetes hostPath appears as fallback

- **WHEN** a Kubernetes manifest uses `hostPath` because a PVC/PV is unavailable
- **THEN** validation MUST fail and MUST NOT create or update the application workload

### Requirement: Image defaults remain available while persisted overrides are auditable

Frontend, backend, library and configuration resources MAY have complete defaults in the image or release. A confirmed empty host override directory, Docker volume or PVC MUST use the packaged default; a non-empty override MUST be read-only, checksum-validated and loaded only through a declared independent extension point. No persistence mount may replace `/app`, `/app/bin`, `/app/lib`, `/app/html` or the entrypoint.

#### Scenario: Empty override uses image default

- **WHEN** the confirmed host directory, Docker volume or PVC contains no override file
- **THEN** the service MUST start with the packaged release resource and record the empty override boundary

#### Scenario: Override resource is loaded

- **WHEN** a confirmed override file matches its manifest checksum and declared extension path
- **THEN** the service MUST load it with the declared precedence while retaining packaged resources not replaced

#### Scenario: Root masking is attempted

- **WHEN** an override mount targets a packaged resource root or entrypoint
- **THEN** validation MUST fail before stopping or replacing the current workload
