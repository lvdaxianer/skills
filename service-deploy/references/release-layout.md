# Canonical Service Layout and Physical Path Contract

## Path model

DEPLOY_ROOT is the customer-confirmed absolute final service root. service_name is
metadata only and MUST NOT be appended to DEPLOY_ROOT.

    <service_root>/
    ├── bin/                         # The sole post-install operator entrypoints
    │   ├── doctor.sh
    │   ├── deploy.sh
    │   ├── service.sh
    │   ├── rollback.sh
    │   ├── uninstall.sh
    │   ├── start.sh
    │   ├── stop.sh
    │   ├── status.sh
    │   └── healthcheck.sh
    ├── releases/<release-id>/       # Immutable release unit
    │   ├── lib/
    │   ├── html/
    │   ├── conf/
    │   ├── overrides/
    │   ├── release-manifest.json
    │   └── container/
    ├── lib -> releases/<release-id>/lib
    ├── conf/
    ├── data/
    ├── logs/
    ├── run/
    └── release-records/

`lib` is the single active-version selector. `current`, `active-release`,
`rollback/releases`, and service-root-root duplicate entrypoints are all forbidden.
Runtime config, logs, runtime state, operation records, and non-rebuildable data must
never exist solely inside a release directory or a container writable layer.

## Package and service boundary

The unified delivery package root handles only one-time bootstrap:

    deploy-package/
    ├── install.sh                  # Single package-root entrypoint
    ├── package-manifest.json
    ├── checksums.sha256
    ├── docs/
    ├── modes/
    └── app/
        └── bin/                    # The nine scripts installed into service_root/bin

After installation, all daily operations run from `service_root/bin`. Never return to
the delivery package directory and never call release-internal shell scripts directly.

## Entrypoint responsibilities

- `doctor.sh`: read-only site checks, layout and package report validation — never installs or repairs.
- `deploy.sh`: accepts only a fresh `doctor` report bound to the current package and physical directories; executes deploy/upgrade gates.
- `service.sh`: unified facade for daily operations such as start, stop, restart, status, logs.
- `start.sh`, `stop.sh`, `status.sh`, `healthcheck.sh`: co-located lifecycle helpers that resolve `lib` and act on the exact runtime identity.
- `rollback.sh`: rolls back only to `previous_release` recorded in the release record.
- `uninstall.sh`: uninstalls program files; data is retained by default and handled per confirmation sheet.

## Physical resolution contract

Each stable script MUST resolve service root from its own physical path, then resolve `lib`:

    SCRIPT_PHYSICAL_DIR=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd -P)
    SERVICE_ROOT=$(CDPATH= cd -- "$SCRIPT_PHYSICAL_DIR/.." && pwd -P)
    LIB_PHYSICAL=$(readlink -f -- "$SERVICE_ROOT/lib")
    RELEASES_PHYSICAL=$(CDPATH= cd -- "$SERVICE_ROOT/releases" && pwd -P)
    case "$LIB_PHYSICAL" in
      "$RELEASES_PHYSICAL"/*/lib) : ;;
      *) echo 'lib escapes releases' >&2; exit 64 ;;
    esac

Contract tests MUST verify the nine service-root entrypoints, that `lib` points to an
exact `<release>/lib`, that release directories contain no `bin/`, and reject root-level
duplicate entrypoints, dangling/escaping `lib` links, and any legacy selectors.

## Atomic lib switch

After preparation and validation complete, create a temp link in `service_root` and rename over `lib`:

    ln -s -- "$service_root/releases/$release_id/lib" "$service_root/.lib.$release_id.tmp"
    mv -Tf -- "$service_root/.lib.$release_id.tmp" "$service_root/lib"
    test "$(readlink -f -- "$service_root/lib")" = \
      "$(readlink -f -- "$service_root/releases/$release_id/lib")"

On failure, atomically restore the old `lib` to `previous_release` from the record,
restart the exact old identity, and re-verify status, health, and business smoke checks;
never guess a third release.
