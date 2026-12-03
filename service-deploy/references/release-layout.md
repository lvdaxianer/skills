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
├── html -> rollback/releases/<release-id>/html
├── conf -> rollback/releases/<release-id>/conf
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
    │   ├── html/
    │   ├── conf/
    │   ├── release-manifest.json
    │   └── checksums.sha256
    ├── deploy.lock
    └── sequence.state
```

The four `bin` scripts are mandatory, executable, stable operator boundaries.
`lib`、`html` 和 `conf` 是当前 release 的三个物理选择器；三者必须始终指向同一个
release。`data/` remains outside releases. Temporary runtime state is rebuildable and
MUST NOT be treated as business data or a rollback input.
There is no `current` directory, `active-release` file, or latest-directory
selection rule.

## Release and selector contract

The immutable release unit is:

```text
rollback/releases/<service-name>-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>/
├── lib/
├── html/
├── conf/
├── release-manifest.json
└── checksums.sha256
```

The root `lib`、`html` 和 `conf` MUST be symlinks whose resolved targets are the
direct matching children of one release under the same service root. Resolve all
three with `readlink -f` or an equivalent physical-path implementation, reject
regular directories, dangling links, symlink chains escaping `rollback/releases`,
mixed release IDs and targets whose manifest or checksum does not match.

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
HTML_PHYSICAL=$(readlink -f -- "$SERVICE_ROOT/html")
CONF_PHYSICAL=$(readlink -f -- "$SERVICE_ROOT/conf")
ROLLBACK_ROOT=$(CDPATH= cd -- "$SERVICE_ROOT/rollback" && pwd -P)
RELEASES_PHYSICAL=$(CDPATH= cd -- "$ROLLBACK_ROOT/releases" && pwd -P)
case "$LIB_PHYSICAL" in
  "$RELEASES_PHYSICAL"/*/lib) : ;;
  *) echo 'lib escapes rollback/releases' >&2; exit 64 ;;
esac
case "$HTML_PHYSICAL" in
  "$RELEASES_PHYSICAL"/*/html) : ;;
  *) echo 'html escapes rollback/releases' >&2; exit 64 ;;
esac
case "$CONF_PHYSICAL" in
  "$RELEASES_PHYSICAL"/*/conf) : ;;
  *) echo 'conf escapes rollback/releases' >&2; exit 64 ;;
esac
test "$(CDPATH= cd -P -- "$(dirname -- "$LIB_PHYSICAL")" && pwd -P)" = \
  "$(CDPATH= cd -P -- "$(dirname -- "$HTML_PHYSICAL")" && pwd -P)"
test "$(CDPATH= cd -P -- "$(dirname -- "$LIB_PHYSICAL")" && pwd -P)" = \
  "$(CDPATH= cd -P -- "$(dirname -- "$CONF_PHYSICAL")" && pwd -P)"
```

The script MUST resolve all three physical selectors, assert their common
release directory, then load that release's manifest and checksum file. It MUST
NOT sort release directories, read `current`, or accept a caller-provided
unverified release as the active target.

The contract test MUST invoke the stable root paths:

```text
/service-root/bin/start.sh
/service-root/bin/stop.sh
/service-root/bin/restart.sh
/service-root/bin/doctor.sh
```

It MUST assert the same physical service root, `rollback/releases` boundary and
release target for every script, and reject escaping, regular or dangling
`lib`/`html`/`conf` selectors, missing manifest, bad checksum or missing
executable entrypoint.

## Atomic selector switch

After staging and validation, create three temporary links in the same directory
and atomically replace the root `lib`、`html`、`conf` links as one locked switch:

```sh
ln -s -- "$service_root/rollback/releases/$release_id/lib" \
  "$service_root/.lib.$release_id.tmp"
ln -s -- "$service_root/rollback/releases/$release_id/html" \
  "$service_root/.html.$release_id.tmp"
ln -s -- "$service_root/rollback/releases/$release_id/conf" \
  "$service_root/.conf.$release_id.tmp"
mv -Tf -- "$service_root/.lib.$release_id.tmp" "$service_root/lib"
mv -Tf -- "$service_root/.html.$release_id.tmp" "$service_root/html"
mv -Tf -- "$service_root/.conf.$release_id.tmp" "$service_root/conf"
test "$(readlink -f -- "$service_root/lib")" = \
  "$(readlink -f -- "$service_root/rollback/releases/$release_id/lib")"
test "$(readlink -f -- "$service_root/html")" = \
  "$(readlink -f -- "$service_root/rollback/releases/$release_id/html")"
test "$(readlink -f -- "$service_root/conf")" = \
  "$(readlink -f -- "$service_root/rollback/releases/$release_id/conf")"
```

If same-filesystem atomic replacement is unavailable, stop and report; never
copy over an active `lib` directory or switch to staging. On failure, restore
the recorded old link, restart the exact old target and rerun status/health.

## Configuration and mode boundaries

The release-bound files under `<service-root>/conf/` are selected by the root
`conf` link and are promoted together with `lib` and `html`. Secrets MUST still
be injected through the declared configuration source and MUST NOT be committed
to a package. Archive extraction MUST target a staging directory under
`rollback/releases` and reject entries that write to `data`, `bin`, or the
service root outside the new release.

For Docker, the selected release's direct `lib/`, `html/` and `conf/` directories
are the incremental override inputs. Compose descriptors MUST use their physical
paths, never a global override directory or an unresolved root link. The root
links select and audit the layer; runtime mounts MUST target declared extension
points so image defaults remain visible.

For Kubernetes, the selected release manifest, image identity, namespace,
PVC/PV and declared `lib`/`html`/`conf` incremental inputs MUST be validated
before Pod creation. No `hostPath`, anonymous volume or undeclared mount is allowed.

`data/logs` and `data/records` are external durable boundaries only when the
package persistence manifest declares them. Reports and records MUST NOT
contain passwords, tokens, private keys or complete sensitive URLs.
