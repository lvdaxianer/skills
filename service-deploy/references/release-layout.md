# Unified Service Layout and Physical Path Contract

## Path model

```text
DEPLOY_ROOT = customer-confirmed absolute service root
service_name = lowercase slug used for release IDs, image names, labels and systemd unit
service_root = DEPLOY_ROOT
```

`DEPLOY_ROOT` is already the complete service root. Never append `service_name`.
`/opt` is only a proposal until the customer confirms the physical root.

```text
<service_root>/
├── lib -> rollback/releases/<release-id>/lib
├── conf/
│   ├── <service_name>.env
│   └── <service_name>.secret.env        # optional, mode 0600
├── data/
│   ├── logs/                            # durable logs when declared
│   └── records/                         # release, preflight and rollback records
├── bin/
│   ├── start.sh
│   ├── stop.sh
│   ├── restart.sh
│   └── doctor.sh
└── rollback/
    ├── releases/<release-id>/
    │   ├── lib/
    │   ├── release-manifest.json
    │   └── checksums.sha256
    ├── deploy.lock
    └── sequence.state
```

The four `bin` scripts are mandatory, executable, stable operator boundaries.
`conf/` and `data/` remain outside releases. Temporary runtime state is
rebuildable and MUST NOT be treated as business data or a rollback input.
There is no `current` directory, `active-release` file, or latest-directory
selection rule.

## Release and lib contract

The immutable release unit is:

```text
rollback/releases/<service-name>-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>/
├── lib/
├── release-manifest.json
└── checksums.sha256
```

The root `lib` MUST be a symlink whose resolved target is the direct `lib`
child of one release under the same service root. Resolve it with `readlink -f`
or an equivalent physical-path implementation, reject regular directories,
dangling links, symlink chains escaping `rollback/releases`, and targets whose
manifest or checksum does not match.

The release ID is allocated under `rollback/deploy.lock`; failed and deleted
releases consume their sequence and are never reused. The manifest records the
release ID, application/package version, source commit or `manual`, build time,
deployment mode, artifact checksum, previous release target and mode-specific
image/workload identity without secrets.

## Physical resolution contract

Every stable lifecycle script MUST derive the physical service root before
using relative paths:

```sh
SCRIPT_PHYSICAL_DIR=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd -P)
SERVICE_ROOT=$(CDPATH= cd -- "$SCRIPT_PHYSICAL_DIR/.." && pwd -P)
LIB_PHYSICAL=$(readlink -f -- "$SERVICE_ROOT/lib")
ROLLBACK_ROOT=$(CDPATH= cd -- "$SERVICE_ROOT/rollback" && pwd -P)
RELEASES_PHYSICAL=$(CDPATH= cd -- "$ROLLBACK_ROOT/releases" && pwd -P)
case "$LIB_PHYSICAL" in
  "$RELEASES_PHYSICAL"/*/lib) : ;;
  *) echo 'lib escapes rollback/releases' >&2; exit 64 ;;
esac
```

The script MUST resolve the release directory from `LIB_PHYSICAL`, then load
the sibling manifest and checksum file. It MUST NOT sort release directories,
read `current`, or accept a caller-provided unverified release as the active
target.

The contract test MUST invoke the stable root paths:

```text
/service-root/bin/start.sh
/service-root/bin/stop.sh
/service-root/bin/restart.sh
/service-root/bin/doctor.sh
```

It MUST assert the same physical service root, `rollback/releases` boundary and
release target for every script, and reject an escaping `lib`, regular `lib`,
dangling `lib`, missing manifest, bad checksum or missing executable entrypoint.

## Atomic lib switch

After staging and validation, create the temporary link in the same directory
and atomically replace the root `lib` link:

```sh
ln -s -- "$service_root/rollback/releases/$release_id/lib" \
  "$service_root/.lib.$release_id.tmp"
mv -Tf -- "$service_root/.lib.$release_id.tmp" "$service_root/lib"
test "$(readlink -f -- "$service_root/lib")" = \
  "$(readlink -f -- "$service_root/rollback/releases/$release_id/lib")"
```

If same-filesystem atomic replacement is unavailable, stop and report; never
copy over an active `lib` directory or switch to staging. On failure, restore
the recorded old link, restart the exact old target and rerun status/health.

## Configuration and mode boundaries

The live files `<service-root>/conf/<service_name>.env` and the optional
secret file remain untouched during release promotion. Archive extraction MUST
target a staging directory under `rollback/releases` and reject entries that
write to `conf`, `data`, `bin`, or the service root.

For Docker, release-bound overrides and Compose descriptors MUST use physical
paths under the selected release, never a root `lib` link or a global override
directory. The root `lib` is a release selector and metadata boundary; it MUST
NOT be mounted wholesale over the image's packaged `/app/lib`.

For Kubernetes, the selected release manifest, image identity, namespace,
PVC/PV and declared override inputs MUST be validated before Pod creation. No
`hostPath`, anonymous volume or undeclared mount is allowed.

`data/logs` and `data/records` are external durable boundaries only when the
package persistence manifest declares them. Reports and records MUST NOT
contain passwords, tokens, private keys or complete sensitive URLs.
