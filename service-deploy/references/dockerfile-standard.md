# Dockerfile Standard

## Scope

This spec governs Dockerfiles, build contexts, and runtime entrypoints for `runtime_target=docker-container`. It pairs with [docker-deployment.md](docker-deployment.md): this file owns how the image is built and where resources come from at startup; the Docker deployment reference owns image release, host persistence, lifecycle, health, rollback, and retention.

Kubernetes, Helm, and Swarm do not automatically inherit this spec; those targets must follow their respective container standards.

## Non-negotiable rules

Production Dockerfiles MUST obey all of these rules:

1. Production base images MUST be pinned by full digest, e.g. `eclipse-temurin:21-jre@sha256:<64-hex>` — floating tags like `latest`, `stable`, `dev`, `snapshot`, or unapproved tags are forbidden.
2. Production images MUST use separate build and runtime stages. If multi-stage build is genuinely impossible, document the reason and prove build tools, caches, and credentials never enter the runtime stage.
3. The build context must have a `.dockerignore` excluding at least `.git/`, `.env*`, secrets, private keys/certificates, `conf/`, `logs/`, `run/`, `release-records/`, local caches, test outputs, and un-audited build artifacts.
4. `COPY` may copy only declared application artifacts, default config, static assets, models, and libraries. Remote URL `ADD` is forbidden in production Dockerfiles. Download archives in a build stage, verify them, and then bring local files into the runtime stage via `COPY`.
5. Dependency downloads may happen only inside trusted build stages, using lockfiles, pinned versions, and SHA-256/signature verification. Downloads must become auditable image layers or build artifacts.
6. The runtime stage must run as a non-root user. Any exception must document reason, impact scope, and compensating controls. User, group, and UID/GID must be fixed or explicitly recorded in the release manifest — never dynamically created depending on the host.
7. Set an explicit `WORKDIR /app` and use stable paths such as `/app/bin`, `/app/lib`, `/app/conf`, `/app/html`, `/app/data`. Default frontend, backend, config, and Java libraries must remain bundled in the image; host/PVC overrides are mounted by deployment into separate read-only extension/layer paths like `/app/overrides/<extension>` or `/app/overrides/layers/<precedence>/lib` — never overwriting `/app`, `/app/bin`, `/app/lib`, `/app/html`, or the entrypoint.
8. Use a local, deterministic `ENTRYPOINT`. The startup script must replace itself with the real main process via `exec`. `CMD` provides stable default arguments only — never downloads, installs, or remote scripts.
9. `HEALTHCHECK` performs only a quick local probe. It must not download resources, modify data, or replace the deployment flow's readiness, liveness, dependency, and business smoke checks.
10. The runtime image must support `read_only: true`; directories that genuinely need writes use only declared `tmpfs` or persistence mounts. Never leave business data, config, certs, logs, release records, or non-rebuildable indexes solely in the container writable layer.

## Standard runtime layout

Recommended production image layout:

```text
/app/
├── bin/
│   ├── entrypoint.sh       # Local startup entry — validates and execs main process
│   └── healthcheck.sh      # Fast local probe — never downloads resources
├── lib/                    # Default libraries bundled in image — never shadowed directly by override layers
├── conf/                   # Non-sensitive default config; live config comes from external conf/ or EnvironmentFile
├── html/                   # Default frontend assets in image; external overrides must use declared extension points
├── data/                   # Used only when explicitly declared by manifest
└── overrides/
    └── layers/             # Read-only layers mounted by Compose per release override_chain
```

`conf/` inside the image may hold non-sensitive defaults only. Deployment never copies image default config back into `<service-root>/conf`, and never bakes host live env files, certificates, or secrets into the image.

## Reference Dockerfile

The example below is a structural template, not a ready-to-deploy business Dockerfile. Replace all versions, digests, artifact paths, and user IDs with values verified in the release manifest:

```dockerfile
# syntax=docker/dockerfile:1.7
FROM registry.example.invalid/build-jdk:21@sha256:<64-hex> AS build
WORKDIR /src

# Copy only lockfile and build descriptor to leverage cache without live config.
COPY pom.xml pom.xml
COPY pom.xml.sha256 pom.xml.sha256
RUN sha256sum -c pom.xml.sha256
RUN ./mvnw -B -DskipTests package

FROM registry.example.invalid/runtime-jre:21@sha256:<64-hex> AS runtime
WORKDIR /app
RUN addgroup --gid 10001 service \
 && adduser --uid 10001 --gid 10001 --disabled-password service
COPY --from=build --chown=10001:10001 target/app.jar /app/lib/app.jar
COPY --chown=10001:10001 bin/ /app/bin/
COPY --chown=10001:10001 conf/defaults/ /app/conf/
RUN chmod 0555 /app/bin/entrypoint.sh /app/bin/healthcheck.sh \
 && chmod 0555 /app \
 && test -r /app/lib/app.jar
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["/app/bin/entrypoint.sh"]
CMD ["/app/lib/app.jar"]
HEALTHCHECK --interval=5s --timeout=3s --retries=18 \
  CMD ["/app/bin/healthcheck.sh"]
```

For Node, Python, Go, or other runtimes, the directory, user, and entrypoint contracts still apply; dependency locking, artifact verification, and build/runtime stage separation must be implemented per ecosystem.

## Entrypoint contract

`/app/bin/entrypoint.sh` MUST:

- Use `set -eu` (or equivalent fail-fast) and verify required local files, directories, and external config exist before startup.
- Never `source` unverified live config bundled in the image; shell env loaders must obey [artifact-and-config-security.md](artifact-and-config-security.md).
- Never execute remote shells, package installs, or resource downloads.
- Load `/app/overrides/layers/<n>/lib` from newest to oldest per `override_chain` precedence, and load `/app/lib` last; never let an override layer overwrite `/app/lib`, and never assume there is only one override directory.
- End by `exec`-ing the single main process and propagating its exit code to the container runtime.
- Never depend on the host's current working directory, host `PATH`, undeclared sockets, or arbitrary external files.

The following are forbidden inside runtime entrypoint, `CMD`, `HEALTHCHECK`, startup hooks, and application startup scripts:

```text
curl/wget/aria2c downloading files or scripts
git clone/fetch/pull
curl ... | sh, wget ... | bash, or equivalent remote execution
apt/apk/yum/dnf/pip/npm/pnpm/yarn/mvn/gradle install or update
Downloading JARs, wheels, npm packages, models, browsers, fonts, certs, or archives and then using them
Controlling download URLs, install commands, or remote scripts via env vars
```

Tools like `curl` or `wget` may be used only when genuinely required for local health checks — and targets must be loopback or declared local services. Responses must never be saved to files, piped to a shell, or used as a runtime dependency-fetch mechanism.

## Runtime network policy

"Cannot download at runtime" does not mean "the service must be completely offline". Network targets the service may reach must be declared in the deployment manifest — e.g. database, Redis, Milvus/Elasticsearch, object storage, or internal APIs. These targets are forbidden by default:

- Container registries, OS package repos, language package registries, code repositories;
- Model hubs, script CDNs, browser/font download sites;
- Any URLs, IPs, and ports not listed in the dependency inventory.

Prefer `--network none` for dependency-free startup tests. If the service genuinely depends on external components, use an egress-restricted network allowing only declared business dependencies, and ensure registries, package repos, code repos, and model hubs are unreachable during the test. Failing to reach a business dependency is a dependency health failure; attempting to download or install is an image contract failure — never hide it behind retries.

## Build and acceptance commands

Build and deploy tools must pass registry auth without leaking credentials. Values in example commands are placeholders:

```sh
# 1. Check Dockerfile syntax and best practices
docker buildx build --check .

# 2. Build with SBOM/provenance; all base images are digest-pinned in Dockerfile
docker buildx build --provenance=true --sbom=true \
  --label org.opencontainers.image.revision="$SOURCE_COMMIT" \
  --label org.opencontainers.image.version="$RELEASE_ID" \
  --tag "$REGISTRY/$SERVICE:$RELEASE_ID" \
  --push .

# 3. Verify by digest only after pull
docker pull "$IMAGE_DIGEST"
docker image inspect "$IMAGE_DIGEST" \
  --format '{{json .RepoDigests}} {{json .Config.User}} {{json .Config.WorkingDir}} {{json .Config.Entrypoint}} {{json .Config.Labels}}'

# 4. Services with no business dependencies must start with --network none; others use egress allowlist
docker run --rm --network none "$IMAGE_DIGEST" \
  /app/bin/healthcheck.sh

# 5. Inspect image history for obvious secrets or runtime-install layers
docker history --no-trunc "$IMAGE_DIGEST"
```

Do not judge only by exit codes above. Acceptance must also confirm:
- `/app/bin/entrypoint.sh`, healthcheck, default JAR/libs, and required static assets exist with correct permissions.
- `Config.User` is the declared non-root user, `WorkingDir` is `/app`, and the entrypoint is a local path.
- Selected image identity (registry manifest digest or local image ID), OCI labels, and SBOM/provenance match the release record.
- Startup logs show no download/install behavior, process command lines hide no download commands, and the container creates no undeclared files.
- Actually loaded JARs/overrides come from the image/manifest belonging to the current release.
- Runtime network policy allows only declared business dependencies.

If a service needs external business dependencies, do not misclassify a `--network none` failure as an image failure — use a precise allowlist and record dependency unavailability and runtime download attempts as separate results.

## Failure behavior

When Dockerfile lint, digest pinning, artifact integrity, user/entrypoint, runtime offline/egress-restricted startup, network policy, or log checks fail:

1. Fail before stopping `current` or replacing containers.
2. Preserve the failed release descriptor, image digest, check output paths, and failed phase.
3. Never bypass gates via retries, startup-script re-downloads, or ad-hoc installs.
4. Restore only the recorded previous release per the existing rollback state machine — never guess a third release.
