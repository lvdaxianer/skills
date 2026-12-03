# Docker Deployment, Persistence and Incremental Overrides

## Scope and target selection

Docker is an optional `runtime_target=docker-container`; it does not remove the existing `host-process` target or the three lifecycle modes `systemd`, `manual-foreground` and `manual-background`. Kubernetes, Helm, Swarm and cluster scheduling are outside this reference.

The Docker release is the tuple. `registry` is optional and the selected
transport MUST be recorded in the release descriptor:

```text
release-id
release_mode: initial-image | image-update | override-only
base_release (required for override-only)
build_mode: built | reused
image_transport: registry | local-daemon | archive
service-name:<release-id>
registry/service-name@sha256:<digest> (registry mode)
service-name:<release-id> + local image ID (local-daemon/archive)
service-name:latest (verified alias state)
container/compose.yaml or an equivalent CLI manifest
docker-persistence-manifest.json
release-manifest.json
release-bound override manifest and its checksum
optional override-compaction evidence
```

The root `lib`, `html` and `conf` links MUST resolve to the matching directories under `rollback/releases/<release-id>/`. A container is accepted only when its labels, mode-specific image identity, Compose project, mounts and ports match the three-link-selected descriptor. The selected release owns only its delta; every effective override MUST resolve through its recorded `override_chain` of release directories. Compose MUST use rendered physical release paths, such as `/service-root/rollback/releases/<release-id>/{lib,html,conf}` mounted at declared override extension points, not unresolved root links or a global `/service-root/overrides` path.

## Build contract

This build contract applies to `release_mode=initial-image` and
`release_mode=image-update`. For `release_mode=override-only`, do not run the
build; follow the reuse checks below and validate the recorded image identity.

Build on a trusted build host or CI worker from a named source commit. Production MUST NOT build from an unreviewed context by default.

The Dockerfile MUST also satisfy [dockerfile-standard.md](dockerfile-standard.md). Build-time network access is allowed only on the trusted build host/CI worker for pinned, checksum- or signature-verified inputs. Runtime startup MUST NOT download or install software, code, packages, models, scripts or other resources to complete the image. The image must contain those resources, or a declared read-only persistent mount must supply them before start.

## Initial image build and override-only releases

The first Docker deployment for a service has no verified base release. It MUST
build the image from the reviewed Dockerfile and source context, verify the
resulting image identity, and then create the first release descriptor. The
selected transport determines how that built image reaches the target:

```text
initial-image -> build and verify image -> create release -> health/smoke -> record
```

After a verified release exists, classify every change before starting a build:

| Change scope | Release action | Image action |
| --- | --- | --- |
| Only `rollback/releases/<new-id>/lib`, `html` or `conf` incremental files change | Create a new release directory and new release-bound manifests | Reuse the previous verified image identity; do not build a new image |
| External `data` or `logs` changes only | Follow the relevant external-data procedure | No image build; do not silently turn it into an override |
| Application files packaged into the image, Dockerfile, base image, OS/runtime dependency, entrypoint, healthcheck, user, ports, default HTML/lib or other image content changes | Create a new image release | Build and verify a new image |

If the new image intentionally includes the complete effective override content,
classify it as `image-update` with `override_compaction.mode=baked`. This is an
image build, not an override-only release. The build input MUST be the exact
recorded `override_chain`, materialized deterministically in a temporary build
context; do not read an untracked global override directory.

An override-only release MUST satisfy all of the following:

1. A previous release record is `verified`/`recorded` and contains a resolvable
   immutable image identity.
2. `release_mode=override-only`, `build_mode=reused` and `base_release` identify
   that previous release.
3. The new release stores only the changed override files in its own
   `rollback/releases/<new-id>/{lib,html,conf}/` directories and writes a checksum manifest plus
   an ordered `override_chain` pointing to earlier release layers; it MUST NOT
   copy the full effective tree, edit an old release or use a global override
   directory.
4. The new manifest records the same image identity as `base_release` and the
   rendered Compose file mounts every physical release path in `override_chain`,
   newest first, never a root selector symlink path.
5. The normal stop, recreate/start, health, dependency, smoke and loaded-
   override checks pass before any root `lib`/`html`/`conf` selector or `latest`
   changes.

If the previous image identity is missing, cannot be inspected, or cannot be
retrieved under the selected transport, an override-only release is blocked.
Recover the recorded image or perform a new image build; never use `latest`, an
unverified tag or a guessed image as the base. Reusing an image means avoiding
`docker build`; Registry mode may still pull the exact recorded digest when the
target does not have it, while local-daemon/archive modes require the exact local
image or a verified archive.

## Override compaction and historical cleanup

Override compaction is the controlled way to reduce a long layer chain. It is
allowed only during `initial-image` or `image-update`, never during
`override-only` reuse:

1. Resolve the complete `override_chain` physically and validate every layer
   manifest, file checksum, precedence and compatibility.
2. Materialize the effective override tree in a temporary build context using
   the same newer-to-older precedence that the runtime adapter uses. Record the
   ordered source release IDs, a checksum of the ordered source chain and a
   checksum of the materialized effective tree. Do not modify source releases.
3. Build the new image with that materialized tree in the declared image path,
   verify the immutable image identity and inspect that the expected JAR/HTML
   files are inside the image. The new release uses
   `override_strategy=none`, an empty runtime `override_chain`, and
   `override_compaction.mode=baked`.
4. Deploy the new image, recreate the container, and pass status, readiness,
   liveness, dependency, loaded-artifact and business smoke checks. Verify the
   service does not read the old host override layers.
5. Write the verified release record before cleanup. Then run
   `retention preview <service-root> 5` and inspect the exact source-layer
   deletion set. Only `retention apply <service-root> 5 --apply` may remove
   unprotected source releases or their exact unused image identities.

If any build, image inspection, health, smoke, record or retention preview step
fails, keep all source layers and the failed release. Never delete historical
layers as part of `docker build`, `docker tag`, container recreation or a
generic `rm` command. The root `lib`/`html`/`conf` targets, previous, active, failed, unverified and
operator-protected releases remain protected. After cleanup, rollback to a
deleted source release is unavailable unless its own self-contained image and
required release evidence were retained, so the retention result must be
reported explicitly.

The build MUST:

1. pin every base image to a digest;
2. use a complete `.dockerignore` and a reproducible build context;
3. avoid secrets in `ARG`, `ENV`, image layers, build logs and labels;
4. use a non-root runtime user unless the service owner records a justified exception;
5. include only packaged defaults, application code and declared libraries;
6. add OCI labels for service, release ID, source commit, source URL and build timestamp;
7. generate an SBOM and provenance attestation when policy requires them;
8. produce an image reference and immutable digest before deployment.

The build MUST keep build tools, package-manager caches and credentials out of the runtime stage. `ENTRYPOINT`, `CMD`, `HEALTHCHECK` and startup hooks MUST be local and deterministic. A local loopback health probe is allowed, but `curl`/`wget` output MUST NOT be saved, executed or used to fetch a runtime dependency.

Example build commands. The publish step is conditional; the release system
supplies the values and MUST never print credentials:

```sh
docker buildx build \
  --provenance=true --sbom=true \
  --label org.opencontainers.image.revision="$SOURCE_COMMIT" \
  --label org.opencontainers.image.version="$RELEASE_ID" \
  --tag "$SERVICE:$RELEASE_ID" \
  .

# registry mode only: publish the same immutable tag
docker tag "$SERVICE:$RELEASE_ID" "$REGISTRY/$SERVICE:$RELEASE_ID"
docker push "$REGISTRY/$SERVICE:$RELEASE_ID"

docker image inspect "$SERVICE:$RELEASE_ID" \
  --format '{{.Id}} {{json .Config.Labels}}'

# registry mode only
docker buildx imagetools inspect "$REGISTRY/$SERVICE:$RELEASE_ID"
```

The deployment record MUST store `image_transport`, the service/release tag,
the optional Registry, and exactly one image identity: a Registry manifest
digest in `registry` mode or a local image ID in `local-daemon`/`archive` mode.
It MUST also store `release_mode`, `build_mode` and `base_release` when an image
is reused. The release tag MUST never be reused. `latest` is allowed only as a moving
alias for the most recently verified release; it is not a deployment artifact
and MUST fail validation when no immutable identity has been resolved.

## Release tag and `latest` alias contract

Use the following references for one service:

```text
<registry>/<service-name>:<release-id>       # registry mode historical tag
<service-name>:<release-id>                  # local-daemon/archive historical tag
<registry>/<service-name>:latest             # registry mode verified alias
<service-name>:latest                        # local verified alias
<registry>/<service-name>@sha256:<digest>    # registry production identity
<service-name>:<release-id> + local image ID  # local production identity
```

The release tag is created with the image and, in Registry mode only, pushed
to the Registry. It contains the full release ID and is never overwritten or
reused. In an `override-only` release, the new full release tag MAY be added to
the same immutable image identity as `base_release`; this is a new tag pointing
to the same image, not a rebuild and not a mutation of the old tag. A short
SHA-only tag such as `5119d6f` is not a standard deployment
identity because it hides timestamp and sequence information. If `docker
images` shows the same image ID on multiple rows, those rows are tags/aliases
for one image, not necessarily multiple builds; the release record must still
identify the canonical release tag and the mode-specific immutable identity.

`latest` MUST be updated only after all of the following have succeeded:

1. the selected transport resolved and verified the immutable identity; Registry mode additionally pushed and inspected the release tag;
2. the container was started by the resolved digest;
3. status, readiness, liveness, dependency and business smoke checks passed;
4. the release record was written as verified/recorded.

In `registry` mode, update the alias to the exact digest under the deployment
lock, then inspect it again:

```sh
docker buildx imagetools create \
  --tag "$REGISTRY/$SERVICE:latest" \
  "$IMAGE_DIGEST"
docker buildx imagetools inspect "$REGISTRY/$SERVICE:latest"
```

In Registry mode, the inspected `latest` digest MUST equal the recorded
release digest. A failed or unverified release MUST leave the previous
`latest` unchanged. If the service is already healthy but alias update or
verification fails, do not roll back the service; record
`latest_alias.status=failed`, preserve the digest-pinned runtime and retry the
alias operation. After a healthy rollback, update `latest` to the previous
release identity and verify it.

For `local-daemon` and `archive`, update the local alias only after health and
record success:

```sh
docker tag "$SERVICE:$RELEASE_ID" "$SERVICE:latest"
docker image inspect "$SERVICE:latest" --format '{{.Id}} {{json .Config.Labels}}'
```

The inspected local image ID MUST equal the recorded release image ID. A local
image ID MUST NOT be written as a fake `sha256:` Registry manifest digest.

## Image transport and pull contract

Select exactly one mode before stopping the `lib`-selected runtime:

| Mode | Required identity | Allowed commands | Registry requirement |
| --- | --- | --- | --- |
| `registry` | resolved manifest digest | `docker push`, `docker pull`, `docker buildx imagetools inspect` | Registry URL/auth required; secrets never recorded |
| `local-daemon` | local image ID from `docker image inspect` | local inspect, tag and run commands | no Registry, login or pull |
| `archive` | SHA-256 of `docker save` archive plus loaded local image ID | `sha256sum -c`, `docker load`, local inspect/tag/run | no Registry, login or pull |

Registry mode pushes a human-readable immutable tag `<service>:<release-id>` and
maintains `latest` only after verification, but deploys only:

```text
registry.example/<service>@sha256:<64-hex-digest>
```

Before container creation in `registry` mode:

```sh
docker pull "$IMAGE_DIGEST"
docker image inspect "$IMAGE_DIGEST" \
  --format '{{json .RepoDigests}} {{json .Config.Labels}}'
```

The deployment MUST compare the pulled digest and labels with the manifest.
Registry authentication is an external secret input; it MUST NOT be written to
release records or command output. If the digest cannot be pulled or inspected,
stop before stopping the `lib`-selected runtime.

For local-daemon mode, validate the already-loaded image before stopping:

```sh
docker image inspect "$SERVICE:$RELEASE_ID" \
  --format '{{.Id}} {{json .RepoTags}} {{json .Config.Labels}}'
```

Record the exact `Id`, release tag, OCI labels and local daemon identity. Do
not run `docker pull`, `docker login` or `docker buildx imagetools`.

For archive mode, create or receive the archive before the deployment gate:

```sh
sha256sum -c "$IMAGE_ARCHIVE.sha256"
docker load --input "$IMAGE_ARCHIVE"
docker image inspect "$SERVICE:$RELEASE_ID" \
  --format '{{.Id}} {{json .RepoTags}} {{json .Config.Labels}}'
```

The checksum MUST be verified before `docker load`; the loaded image ID and
release tag MUST match the manifest. Archive mode is not a substitute for a
Registry and MUST retain the verified archive until every protected rollback
reference has another verified source.

Before accepting the image in any mode, run the Dockerfile lint and runtime startup contract from [dockerfile-standard.md](dockerfile-standard.md). Prefer `--network none`; if the service requires a database, Redis, object store or another declared business dependency, use an egress-restricted network that allows only those exact targets. Registry, OS package, language package, code and model repositories MUST remain blocked. A blocked business dependency is a dependency-health failure; an attempted software/resource download is an image-contract failure and MUST fail the release.

## Persistence contract

The service root is the only default host boundary. `DEPLOY_ROOT` is already that complete service root; a custom value continues to work exactly as it does for host releases and MUST NOT be combined with `service_name`.

| Class | Default host location | Container treatment | Backup requirement |
| --- | --- | --- | --- |
| runtime config/secrets | `<service-root>/conf/` -> selected release `conf/` | read-only bind mount or `EnvironmentFile` | encrypted/access-controlled backup |
| TLS/Nginx config | selected release `<service-root>/conf/tls/`, `<service-root>/conf/nginx/` | read-only | certificate/key backup under security policy |
| business files | `<service-root>/data/` | read-write only at declared subpaths | MUST have restore procedure |
| containerized database/index | `<service-root>/data/volumes/<name>/` | dedicated read-write volume | MUST have database/index backup or rebuild evidence |
| release-bound incremental override | `<service-root>/rollback/releases/<release-id>/{lib,html,conf}/` | read-only extension mounts | record and backup manifest/files with the release |
| logs | `<service-root>/data/logs/` or journald | write-only/log driver | bounded rotation and capacity alert |
| release/audit state | `<service-root>/data/records/` and `rollback/` | not normally mounted | MUST be retained for recovery |
| runtime state | `<service-root>/data/run/` | optional temporary mount | never the sole source of truth |
| temp/cache | container `/tmp` or declared cache volume | ephemeral/rebuildable | no backup |

Before any Docker stop, write, container creation or root `lib`/`html`/`conf`
switch, the
operator MUST show and record a customer confirmation for each default
persistence resource:

| Resource | Image default | Required Docker target | Override behavior |
| --- | --- | --- | --- |
| frontend | packaged static assets | confirmed absolute host path | read-only release `html/` independent extension point |
| backend | packaged application package | confirmed absolute host path | read-only independent extension point |
| lib | packaged libraries | confirmed absolute host path | read-only release `lib/` extension point, image defaults remain visible |
| conf | packaged non-sensitive defaults | confirmed absolute host path | read-only release `conf/` extension point, image defaults remain visible |
| database | no durable container default | separate confirmed data path or external owner | writable data mount, restore evidence required |
| object-storage | no durable container default | separate confirmed data path or external owner | writable data mount, restore evidence required |

An empty release `html`/`lib`/`conf` delta directory is valid and means the
image default remains active. It does not remove the persistence requirement:
the release directory, owner, backup and restore procedure must still be recorded.
An unconfirmed resource or missing recovery evidence is a hard preflight
failure and produces dry-run only.

The container writable layer MUST NOT contain the only copy of business data, configuration, certificates, deployment records or non-rebuildable indexes. Every bind mount or volume MUST be listed in the persistence manifest with `host_path`, `container_path`, `purpose`, `read_only`, `backup` and `restore_procedure`.

Prefer an external database, Redis, Milvus/Elasticsearch and object store. If any runs in Docker, its data directory is a separate declared volume; `docker compose down --volumes` is a destructive operation and is forbidden in the normal release path.

## Defaults and incremental overrides

The image MAY contain default frontend assets, backend packages, configuration
and default `/app/lib`. Each release's direct `lib/`, `html/` and `conf/`
directories are immutable delta layers. The selected release manifest MUST
provide an ordered `override_chain`, newest layer first.
The renderer MUST mount every layer at a separate container path using physical
absolute host paths:

```yaml
volumes:
  # Generated once per layer in override_chain; index 00 has highest precedence.
  - /service-root/rollback/releases/<new-id>/lib:/app/overrides/layers/00/lib:ro
  - /service-root/rollback/releases/<new-id>/html:/app/overrides/layers/00/html:ro
  - /service-root/rollback/releases/<new-id>/conf:/app/overrides/layers/00/conf:ro
  - /service-root/rollback/releases/<base-id>/lib:/app/overrides/layers/01/lib:ro
  - /service-root/rollback/releases/<base-id>/html:/app/overrides/layers/01/html:ro
  - /service-root/rollback/releases/<base-id>/conf:/app/overrides/layers/01/conf:ro
```

The service adapter MUST load `/app/overrides/layers/00` before `01`, then older
layers, and finally packaged defaults. For JARs this means the ordered layer
`lib` directories are earlier on the classpath. For HTML/static assets, the
adapter MUST either support ordered roots or create a read-only overlay view
from the chain; if neither is possible, block the override-only release instead
of copying or silently dropping older layers. Never mount a global
`/service-root/overrides` directory or any release delta directly over `/app/lib`,
`/app/html` or `/app/conf`.

The service launcher MUST document deterministic precedence, normally:

```text
packaged defaults < external base config < external override config < environment variables
override JARs before packaged JARs on the classpath
```

The service-specific merge rules MUST be declared for properties, YAML or JSON. If a format cannot be safely merged, require a complete external replacement file and record that decision.

`releases/<release-id>/override-manifest.yaml` or JSON MUST list every file in
the selected `lib`/`html`/`conf` release delta, its mode (`add`, `replace` or `merge`), SHA-256, reason and
compatibility evidence. The release manifest MUST list every release ID in the
effective `override_chain` and its layer checksum. Only regular files in
declared extension points are allowed. Startup scripts, entrypoints, Docker
socket, host root, release switching scripts and arbitrary host paths are not
valid overrides. `html/` is valid only when the image/runtime declares and tests
an exact layered or overlay container path; if frontend assets are packaged into
the image, they roll back with the image and MUST NOT receive a fictitious mount.
For a compaction release, the manifest instead records the source chain and
effective-tree checksum; an empty runtime chain is valid only when image
inspection proves those files are packaged.

An operator MUST apply overrides through the deployment workflow. Dropping a JAR
into any layer does not activate it until a new release manifest, chain,
restart/recreate, health and smoke checks complete. The record stores layer IDs,
names, checksums, load order and manifest checksum, never file contents or
secrets.

## Container lifecycle modes

### `systemd` (recommended for unattended services)

The unit supervises a foreground Docker/Compose adapter and uses the
selector-selected manifest. It MUST be named `<service_name>.service`, declare
`User`, `WorkingDirectory`, `EnvironmentFile` or dedicated loader, dependency
preflight, `Restart`, start/stop timeouts, `LimitNOFILE` and exact
`ExecStart`/`ExecStop`. The adapter MUST not use `--volumes` on stop.

### `manual-foreground`

Use the selected release's physically rendered Compose file, for example `docker compose -f /service-root/rollback/releases/<release-id>/container/compose.yaml up`, or an equivalent `docker run` command without `-d`. The operator owns the terminal and uses `Ctrl+C`; health checks begin only after the operator confirms the exact container is running. Do not resolve mount paths through the root `lib`/`html`/`conf` selector links.

### `manual-background`

Use `docker compose ... up -d` or an exact `docker run --name <declared-name>`. Stop priority is:

1. service-owned exact Compose project/container stop;
2. recorded container ID after label, image, user, start-time, mount and port checks;
3. an exact container stop for the validated ID.

Never use broad container-name filters, `docker rm -f $(docker ps -aq)`, `docker kill $(docker ps -q)`, `docker system prune -a` or a PID-only host kill. A failed stop is a hard gate and blocks `lib` switching, retention and rollback continuation.

## Validation and health

Before stop, render and validate without creating containers:

```sh
docker compose -f /service-root/rollback/releases/<release-id>/container/compose.yaml config
```

Resolve every host mount physically and reject paths outside service-root,
release-bound override paths outside the selected `override_chain`, protected
release paths, undeclared device/FIFO targets and writable mounts for
config/secret/override paths. Verify the target Registry digest or local image
ID, labels, Compose project, container user, ports, required mounts and no
forbidden Docker socket/root mounts.

Also verify the runtime image contract before stop: `Config.User` is the declared non-root user, `WorkingDir` is `/app`, `Entrypoint` resolves inside the image, required `/app/bin` and `/app/lib` resources exist, and the startup process does not execute download/install commands. Inspect bounded logs, process command lines and declared filesystem changes; do not rely on `running` or an image healthcheck alone.

After start, prove all declared checks:

- container status and exact identity;
- readiness and liveness with the service timeout/retry policy;
- bounded startup logs without secret values;
- database/Redis/object-store/index dependency probes;
- Nginx config/proxy/TLS checks where applicable;
- read-only business API smoke tests;
- loaded mode-specific image identity and effective override/classpath evidence.
- offline or egress-restricted startup evidence showing no undeclared resource download.

Container running, `docker inspect` success or an HTTP `200` alone is insufficient.

## Rollback and recovery

On failure, stop only the new container identity, restore the recorded previous
root `lib`/`html`/`conf` targets, Registry digest or local image ID, physical
Compose manifest, persistence manifest and release-bound override manifest,
recreate the exact previous container and rerun status/readiness/liveness/
dependency/smoke checks. A previous image, verified archive or required mount
that cannot be restored makes rollback `failed` and requires incident handling;
do not select a third release. Application rollback never automatically rolls
back a database schema.

After SSH interruption or host reboot, `reconcile` MUST inspect durable state,
the root `lib`/`html`/`conf` targets, the selected transport's image identity/
verified archive, mounts and labels before creating anything. `manual-background`
has no automatic reboot recovery; use an operator runbook or choose systemd.

## Retention and image cleanup

The five-release policy applies to release descriptors. Before deleting an old
descriptor, resolve exact paths under `rollback/releases/` and confirm its image
identity (Registry digest or local image ID) is not referenced by the root
`lib`/`html`/`conf` targets, previous, active, failed, unverified, or another
retained release. Delete a local image only by its exact image ID after that
reference check. Registry retention is separate from local Docker cache and
verified archive retention. An emergency disk cleanup MUST preserve persistent
data, failed/unverified releases, verified rollback archives and all referenced
images.

## Kubernetes boundary

If the deployment target is Kubernetes, read
[kubernetes-persistence.md](kubernetes-persistence.md) and use its existing
PVC/PV hard gate. Do not translate this Compose/Docker contract into `kubectl`
commands implicitly; never use `hostPath` as a fallback.
