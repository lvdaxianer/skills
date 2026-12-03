# Deployment Checklist v2

Mark every gate with a command output, record path or explicit operator confirmation. Do not infer success from intent.

## 1. Preflight (read-only)

- [ ] Run the three-layer preflight in order: package static contract, `<service-root>/bin/doctor.sh` read-only host/cluster checks, then `./deploy.sh` mutation gate; any failure remains `dry-run`.
- [ ] Confirm the versioned package name, `package_version`, `application_version`, source commit, package SHA-256 and supported OS/architecture/mode matrix; reject `latest`, `final` and unversioned packages.
- [ ] Confirm the manifest `preflight` contract declares common/mode checks, port conflict policy, minimum free bytes/inodes, permission targets, resources, dependencies and rollback reserve.
- [ ] Run `scripts/package-contract-test.sh <package-root>` before copying package files into the customer service root; retain the result as delivery evidence.
- [ ] Ask the operator to select exactly one deployment mode: `vm`, `docker` or existing `kubernetes`; run only that mode's preflight and stop on required failures.
- [ ] Record the customer's confirmed absolute service root, config, data, logs and backup paths; `/opt` remains a proposal until explicitly confirmed, and `service_name` MUST NOT be appended.
- [ ] Confirm the installed service root exposes executable `bin/start.sh`, `bin/stop.sh`, `bin/restart.sh` and `bin/doctor.sh`; package-level deploy/service/rollback/uninstall wrappers, if present, delegate to them.
- [ ] Print the default persistence resource table and obtain an explicit customer decision for frontend, backend, lib, conf, database, object-storage and other non-rebuildable resources; missing confirmation keeps the run dry-run only.
- [ ] Validate absolute `DEPLOY_ROOT` as the complete `service_root`, lowercase `service_name` as metadata, release ID fields and the physical root boundary.
- [ ] Resolve root `lib`, `html` and `conf` with physical paths; record active/previous targets and reject outside/dangling/regular-directory targets, mixed release IDs or any current-style selector.
- [ ] Acquire `rollback/deploy.lock`; install traps for lock and named temporary state cleanup.
- [ ] Check disk warning/critical thresholds, owner/group, service user, runtime version and permissions.
- [ ] Check every required port for conflict and listener boundary; accept an existing listener only with exact lib/html/conf-selected service identity evidence, otherwise stop.
- [ ] 检查每个必需端口的端口冲突和监听边界；只有精确 lib/html/conf 选择器对应的服务身份证据才可继续，否则停止。
- [ ] Check free bytes and inode thresholds on package, release, data, logs, backup, Docker and rollback filesystems; record the non-sensitive result.
- [ ] Check owner/group, mode and runtime-user read/write/execute access for every resolved directory; do not auto-fix permissions.
- [ ] 检查每个解析目录的权限、owner/group、模式和运行用户读写执行能力；不自动修复权限。
- [ ] Check memory, CPU, open-file/process limits, dependency/configuration reachability and required dependency probes, existing process/container identity, log capacity and rollback/retention reserve.
- [ ] Bind the redacted doctor report to package SHA, deployment mode, resolved physical paths and validity window; stale/mismatched reports remain dry-run.
- [ ] Verify artifact SHA-256; if policy requires, verify signature/provenance/SBOM.
- [ ] Inspect tar members for absolute/`../` paths, links, tarbomb, forbidden directories and devices.
- [ ] Confirm required files, executable scripts, owner/group and release layout.
- [ ] Check external env owner/group, mode, parser grammar, required key names/non-empty status and typed formats without printing values.
- [ ] Resolve lifecycle mode, exact start/stop/status/health commands and environment-loading mechanism.
- [ ] If this is an independent Nginx frontend, confirm the customer-approved Nginx root and validate only from `<nginx-root>/html`; do not invent or append a service directory prefix.
- [ ] For the `factory` module, confirm `html/factory -> html/releases/factory/<release-id>` is the only active selector, the release ID is exact, and no `latest`, `current`, directory-order guess, dangling link or path escape exists.
- [ ] Validate `release-manifest.json`, `checksums.sha256`, `public_base_path=/factory/`, `index.html`, static references, forbidden files and absence of production-public `.map` files; use `scripts/frontend-nginx-contract-test.sh` and retain its output.
- [ ] Validate Nginx locations for `/factory`, `/factory/`, assets and History fallback: missing static assets return `404`; only an explicit `default_module=factory` permits `/` to redirect to `/factory/`.
- [ ] Resolve `runtime_target` as `host-process` or `docker-container`; for Docker select exactly one `image_transport`: `registry`, `local-daemon` or `archive`. Record the immutable release tag, Registry manifest digest or local image ID, latest alias status, Compose/CLI manifest, project/name labels and mode-specific evidence.
- [ ] For `registry`, verify Registry URL/auth, push/pull and manifest digest; for `local-daemon`, inspect the preloaded local image ID without `docker login`/`pull`; for `archive`, verify the archive SHA-256 before `docker load` and inspect the loaded image ID. Never require a Registry when the selected mode is local.
- [ ] For Docker, read and apply `dockerfile-standard.md`: verify digest-pinned bases, scoped `.dockerignore`, runtime stage, non-root user, `/app` layout, local entrypoint and required packaged resources.
- [ ] For Docker image-build modes, run `docker buildx build --check`; for every mode run an offline or egress-restricted startup test and prove entrypoint/startup/healthcheck does not download or install resources. Override-only reuses the base build evidence and does not run a new build.
- [ ] For the first Docker deployment, confirm no verified prior image/release exists and require a new image build plus transport-specific identity verification.
- [ ] For a later Docker deployment, classify the change as `override-only` or `image-update`; override-only changes may reuse only the exact verified base image identity and must create a new release directory, while image-content changes require a new build.
- [ ] For Docker, classify every release-bound `lib`/`html`/`conf` delta, `data`, `volumes`, `logs` and `run` path with backup/restore policy; reject a global shared override directory and container writable-layer-only business data.
- [ ] For Docker, verify every host-persistent frontend/backend/lib/html/conf/database/object-storage target is an absolute customer-confirmed host path with ownership, permissions, capacity, backup and restore evidence; empty release delta directories must retain the image default.
- [ ] For Docker, validate rendered mounts physically, reject `/app/lib` replacement, Docker socket/host-root mounts and implicit anonymous business volumes.
- [ ] For Docker, validate the release-bound `lib/html/conf` override manifest, JAR/config/HTML checksums, deterministic precedence and compatibility evidence without printing values; if a resource is packaged in the image, keep it as the default and do not invent a full-directory mount.
- [ ] For Docker, validate `override_chain` newest-first, ensure every referenced release layer exists and is protected from retention, and verify the runtime adapter loads newer layers before older layers without copying the full effective tree.
- [ ] For Docker compaction builds, validate `override_compaction.mode=baked`, the ordered source release IDs, source-chain checksum and effective-tree checksum; prove the new image contains the effective JAR/HTML/config content and does not read old host layers.
- [ ] For manual-background, validate user/cmdline/artifact/start-time/port identity and exact stop contract.
- [ ] Detect migrations, compatibility class, runner, backup and approval evidence.
- [ ] For Kubernetes, verify existing cluster/context/Namespace permissions and every cluster-persistent resource's existing/bound PVC/PV, StorageClass, capacity, access mode and recovery evidence; reject hostPath and stop before creating workloads when any item is missing.

## 2. Prepare and validate

- [ ] Lock and allocate next never-used three-digit sequence in `rollback/sequence.state` (`0600`); persist attempt in `data/records` before promotion.
- [ ] Build and regex-validate `<service-name>-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>`; use `manual` if no Git/version.
- [ ] Extract only into a new staging directory below `rollback/releases`; never overwrite existing root selectors, data or bin.
- [ ] Run the root `lib/html/conf` and four `bin` entrypoint contract test against normal, escaping, dangling and regular-directory fixtures.
- [ ] Promote complete staging directory to immutable `rollback/releases/<release-id>`.
- [ ] For Docker, promote the immutable release descriptor containing `image_transport`, release tag, mode-specific image identity and persistence/override manifests; do not build from production context.

## 3. Stop, switch and start

- [ ] Record `previous_release` and write state `validated`.
- [ ] Stop with declared adapter; status must prove old identity is down. Stop failure blocks switching.
- [ ] State `stopped`; under the deployment lock replace root `lib`, `html` and `conf` with same-directory temporary symlinks; verify all three physical targets belong to the same release.
- [ ] State `switched`; start via systemd EnvironmentFile, restricted Shell loader or dedicated parser.
- [ ] State `started`; verify process/service user, cmdline, loaded artifact and port ownership.
- [ ] For Docker, verify exact container/project identity, service/release labels, Registry digest or local image ID, configured user, mounts and port ownership.
- [ ] For foreground mode, operator confirms process running before health checks; Ctrl+C remains the stop contract.
- [ ] For an independent frontend, do not run frontend `start.sh`/`stop.sh`/`restart.sh`; after atomic link switch run `nginx -t`, then only `systemctl reload nginx.service` when systemd manages Nginx.

## 4. Health verification

- [ ] Run status, readiness and liveness with declared timeout/retry/interval.
- [ ] Inspect bounded startup logs for fatal errors without copying secrets.
- [ ] Check database, Redis, object storage and other declared dependencies.
- [ ] Check Nginx config/proxy/TLS/listener boundary where applicable.
- [ ] Run real read-only business smoke API; web stacks also check homepage and History fallback.
- [ ] For an independent frontend, check `/factory/` and `/factory/index.html` status/content type, one static asset, one deep route, one missing asset (`404`), cache headers, security-denied files and release/version marker; do not use backend API checks as a frontend substitute.
- [ ] Prove loaded JAR/executable comes from the root `lib` target; process existence or Actuator UP alone is insufficient.
- [ ] For Docker, prove the effective image digest and override classpath/configuration match the lib/html/conf-selected descriptor; container `running` alone is insufficient.
- [ ] For Docker, verify registry/package/code/model repositories are blocked at runtime; allow only declared business dependencies such as database, Redis or object storage.
- [ ] Only after health/smoke pass and the verified release record is written, update `latest` under the lock: Registry mode uses the exact manifest digest; local-daemon/archive tags the exact local image ID. Inspect the alias and compare the mode-specific identity with the record.

## 5. Rollback and interruption

- [ ] On failure, retain failed release and state `failed` with `failed_phase`.
- [ ] Stop only the new process identity; if stop fails, stop and request operator action.
- [ ] Restore the recorded previous `lib`, `html` and `conf` targets together, start the exact previous identity and rerun status/health.
- [ ] For Docker, restore the previous Registry digest or local image ID, persistence manifest and override manifest; for archive mode, require a verified rollback archive when the image is not loaded. Never remove volumes during rollback.
- [ ] After rollback health passes, update `latest` to the previous mode-specific identity and verify it; if alias update fails, preserve the healthy pinned service and record a retry-required alias failure.
- [ ] If rollback passes, state `rolled-back`; if it fails, state `failed`, report incident and do not choose a third release.
- [ ] After SSH interruption, run reconcile from durable state; never remove unknown locks or processes.
- [ ] For an independent frontend rollback, select only the recorded exact release, revalidate `nginx -t`, reload `nginx.service` when applicable and repeat the complete frontend smoke matrix.

## 6. Record and retention

- [ ] Write a schema-valid record with all required fields and redaction rules.
- [ ] Run `retention.sh preview <service-root> 5`, record exact deletion candidates.
- [ ] After a verified success, run `retention.sh apply <service-root> 5 --apply`; protect root `lib`/`html`/`conf` targets, previous/active/failed/unverified releases.
- [ ] Record `deleted_releases`, release `record_path`, final active lib and retention result.
- [ ] For Docker, retain image identities referenced by protected releases and verified rollback archives; delete local images only by exact unreferenced image ID; never use `docker system prune -a`.
- [ ] For Docker layered overrides, retain every release referenced by a protected `override_chain`; never delete a base layer still referenced by root `lib`/`html`/`conf`, previous, active, failed, unverified or retained release.
- [ ] For Docker compaction, never delete source layers during image build; only after the new release is verified and recorded, run retention preview/apply and record exact deleted source release IDs.
- [ ] Protect the identity referenced by `latest`; a failed/unverified release MUST NOT move or replace the alias.
- [ ] Release the lock and return the required report.
- [ ] For frontend retention, preview before apply, keep five verified releases by default, and protect current, previous, failed, unverified and record-referenced `html/releases/factory/<release-id>` directories.
- [ ] Do not let any one-click entrypoint automatically kill an unknown process, change a port, delete files, repair ownership, alter firewall rules or install Docker/Kubernetes.
