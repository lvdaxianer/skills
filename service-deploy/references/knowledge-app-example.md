# Knowledge App Reference Example

This is a layout reference derived from a read-only inspection of test host
10.100.32.70 on 2026-10-28. It is an example, not a hard-coded target. No
credentials or configuration values are included.

## Standard layout

    /opt/knowledge-app/
    ├── lib -> rollback/releases/kbsearch-20261028100814-c0de704-001/lib
    ├── html -> rollback/releases/kbsearch-20261028100814-c0de704-001/html
    ├── conf -> rollback/releases/kbsearch-20261028100814-c0de704-001/conf
    ├── data/
    │   ├── logs/
    │   └── records/
    ├── bin/
    │   ├── start.sh
    │   ├── stop.sh
    │   ├── restart.sh
    │   └── doctor.sh
    └── rollback/
        ├── deploy.lock
        ├── sequence.state
        └── releases/
            └── kbsearch-20261028100814-c0de704-001/
                ├── lib/
                ├── html/
                ├── conf/
                ├── release-manifest.json
                └── checksums.sha256

The target standard uses the service-local sequence suffix for every release.
Existing names are historical evidence and must not be renamed during a normal
deployment; new releases are staged under rollback/releases/ and selected only
by the matching root lib/html/conf selector links.

## Service behavior

- The four root bin scripts resolve the physical lib/html/conf targets, validate their
  manifest/checksum and load external env files without printing values.
- The runtime env files are external to the release and contain names such as
  KNOWLEDGE_SERVER_PORT, KNOWLEDGE_MANAGEMENT_PORT and integration keys.
  Values are intentionally not documented here.
- The process loads application libraries through /opt/knowledge-app/lib, so
  atomically switching that link changes the loaded release without copying the
  application in place.
- The systemd unit loads the external file through
  EnvironmentFile=/opt/knowledge-app/conf/knowledge-app.env; this is the
  systemd loading path.
- Direct Shell mode uses the root /opt/knowledge-app/bin/start.sh and needs an
  explicit restricted env loader before starting Java. Manual foreground mode
  can use exec in a terminal and stop with Ctrl+C; manual background mode
  requires an exact service-owned stop contract.
- Every restart first runs required dependency probes, then calls the exact
  knowledge-app.service unit and runs post-start health checks.

## Applying the standard

For a new deployment, preserve the observed conf/, data/ and external services.
Prepare the new release under rollback/releases/, verify SHA-256 and archive
boundaries, validate env key names/permissions without values, test the four
root scripts, switch lib/html/conf atomically, run the full health/smoke matrix,
write a schema-valid release record under data/records/, then preview/apply the
default five-version retention policy.

If this service is later packaged as Docker, keep the same service root and
make the runtime target explicit. Select registry, local-daemon or archive; the
image may contain default configuration and /app/lib. Cross-release persistent
host inputs belong in conf/ and data/ and any separately declared volumes.
Each release stores only its own `lib/html/conf` delta under
rollback/releases/<release-id>/; the release manifest records an ordered
override_chain, and Compose mounts every chain layer from its physical
absolute path at /app/overrides/layers/<precedence>:ro. Never mount a layer
over /app/lib, /app/html or /app/conf, or use a global service-root override directory. Record the
Registry digest or local image ID, container identity, physical Compose path,
mount manifest and every layer checksum, and recover them together on rollback.
