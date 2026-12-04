#!/usr/bin/env bash
# 只读验证统一 service root、唯一 lib selector 和单层生命周期入口。
set -euo pipefail

readonly RELEASE_ID_PATTERN='^[a-z0-9][a-z0-9-]{0,62}-[0-9]{14}-[A-Za-z0-9][A-Za-z0-9._+~-]{0,63}-[0-9]{3}$'

usage() {
  echo "usage: $0 --fixture | --service-root ROOT --release-id ID [--service-name NAME] [--execute]" >&2
  exit 2
}

fail() {
  echo "contract failure: $*" >&2
  return 1
}

entrypoints() {
  printf '%s\n' doctor.sh deploy.sh service.sh rollback.sh uninstall.sh start.sh stop.sh status.sh healthcheck.sh
}

resolve_existing() {
  local path=$1
  readlink -f -- "$path" 2>/dev/null && return 0
  [ -e "$path" ] || return 1
  CDPATH= cd -P -- "$path" && pwd -P
}

manifest_value() {
  local manifest=$1
  local key=$2
  awk -F'"' -v key="$key" '$2 == key { print $4; exit }' "$manifest"
}

verify_checksums() {
  local release_root=$1
  local checksums=$2
  [ -s "$checksums" ] || { fail "checksum file is empty: $checksums"; return 1; }
  if command -v sha256sum >/dev/null 2>&1; then
    (CDPATH= cd -- "$release_root" && sha256sum -c -- "$checksums") || return 1
  else
    (CDPATH= cd -- "$release_root" && shasum -a 256 -c "$checksums") || return 1
  fi
}

validate_entrypoints() {
  local service_root=$1
  local entrypoint
  while IFS= read -r entrypoint; do
    [ -f "$service_root/bin/$entrypoint" ] || { fail "missing service-root entrypoint: $entrypoint"; return 1; }
    [ -x "$service_root/bin/$entrypoint" ] || { fail "service-root entrypoint is not executable: $entrypoint"; return 1; }
    [ ! -e "$service_root/$entrypoint" ] || { fail "entrypoint must not be at service root: $entrypoint"; return 1; }
  done < <(entrypoints)
}

validate_systemd_unit() {
  local manifest=$1
  local service_name=$2
  local declared_unit
  declared_unit=$(manifest_value "$manifest" systemd_unit)
  [ -n "$declared_unit" ] || { fail "manifest systemd_unit is missing"; return 1; }
  [ -n "$service_name" ] || service_name=$(manifest_value "$manifest" service_name)
  [ -n "$service_name" ] || { fail "service name is missing"; return 1; }
  [ "$declared_unit" = "$service_name.service" ] || { fail "systemd unit must be $service_name.service"; return 1; }
  case "$declared_unit" in
    */*|*@*|*.service.service) fail "systemd unit is not exact: $declared_unit"; return 1 ;;
  esac
  printf '%s\n' "$declared_unit"
}

validate_layout() {
  local service_root=$1
  local requested_release=$2
  local service_name=$3
  local execute=$4
  local lib_target releases_root release_root release_id
  local manifest checksums declared_release declared_lib declared_root unit
  local required_dir legacy_path

  service_root=$(resolve_existing "$service_root") || { fail "service root is not readable"; return 1; }
  for required_dir in bin releases conf data logs run release-records; do
    [ -e "$service_root/$required_dir" ] || { fail "missing service root boundary: $required_dir"; return 1; }
  done
  for legacy_path in current html rollback active-release; do
    [ ! -e "$service_root/$legacy_path" ] || { fail "legacy service-root boundary is forbidden: $legacy_path"; return 1; }
  done
  validate_entrypoints "$service_root" || return 1

  [ -L "$service_root/lib" ] || { fail "lib must be a symbolic link"; return 1; }
  lib_target=$(resolve_existing "$service_root/lib") || { fail "lib is dangling"; return 1; }
  releases_root=$(resolve_existing "$service_root/releases") || { fail "releases is not readable"; return 1; }
  case "$lib_target" in
    "$releases_root"/*/lib) : ;;
    *) fail "lib target escapes releases or is not release/lib: $lib_target"; return 1 ;;
  esac
  release_root=$(CDPATH= cd -P -- "$(dirname -- "$lib_target")" && pwd -P)
  [ "$(CDPATH= cd -P -- "$(dirname -- "$release_root")" && pwd -P)" = "$releases_root" ] || {
    fail "lib target is not a direct release child"
    return 1
  }
  release_id=$(basename -- "$release_root")
  [[ "$release_id" =~ $RELEASE_ID_PATTERN ]] || { fail "invalid release id: $release_id"; return 1; }
  [ -z "$requested_release" ] || [ "$requested_release" = "$release_id" ] || { fail "lib release does not match request"; return 1; }
  for required_dir in lib html conf; do
    [ -d "$release_root/$required_dir" ] || { fail "release boundary is missing: $required_dir"; return 1; }
  done
  [ ! -e "$release_root/bin" ] || { fail "release bin is forbidden; use service-root bin"; return 1; }
  for release_dir in "$releases_root"/*; do
    [ -d "$release_dir" ] || continue
    [ ! -e "$release_dir/bin" ] || { fail "release bin is forbidden: $release_dir/bin"; return 1; }
  done

  manifest="$release_root/release-manifest.json"
  checksums="$release_root/checksums.sha256"
  [ -r "$manifest" ] || { fail "release manifest is missing"; return 1; }
  [ -r "$checksums" ] || { fail "release checksum file is missing"; return 1; }
  verify_checksums "$release_root" "$checksums" || return 1
  declared_release=$(manifest_value "$manifest" release_id)
  declared_lib=$(manifest_value "$manifest" lib_path)
  declared_root=$(manifest_value "$manifest" release_root)
  [ "$declared_release" = "$release_id" ] || { fail "manifest release_id mismatch"; return 1; }
  [ "$declared_lib" = "$lib_target" ] || { fail "manifest lib_path mismatch"; return 1; }
  [ "$declared_root" = "$release_root" ] || { fail "manifest release_root mismatch"; return 1; }
  unit=$(validate_systemd_unit "$manifest" "$service_name") || return 1
  if [ "$execute" -eq 1 ]; then
    CONTRACT_TEST_ONLY=1 "$service_root/bin/doctor.sh" --phase=contract >/dev/null
  fi
  printf 'lib=%s\nrelease_root=%s\nrelease_id=%s\nsystemd_unit=%s\nentrypoints=%s\n' \
    "$lib_target" "$release_root" "$release_id" "$unit" \
    "$(entrypoints | paste -sd, -)"
}

write_fixture_entrypoints() {
  local root=$1
  local entrypoint
  while IFS= read -r entrypoint; do
    cat > "$root/bin/$entrypoint" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'contract-entrypoint=%s\n' "$(basename -- "$0")"
EOF
    chmod 0750 "$root/bin/$entrypoint"
  done < <(entrypoints)
}

create_valid_fixture() {
  local root=$1
  local release=$2
  local release_root lib_target
  release_root="$root/releases/$release"
  mkdir -p "$release_root/lib" "$release_root/html" "$release_root/conf" \
    "$root/bin" "$root/releases" "$root/conf" "$root/data" "$root/logs" "$root/run" "$root/release-records"
  printf 'fixture\n' > "$release_root/lib/marker.txt"
  printf '<!doctype html>\n' > "$release_root/html/index.html"
  printf 'DEMO_MODE=fixture\n' > "$release_root/conf/demo.env"
  lib_target=$(resolve_existing "$release_root/lib")
  cat > "$release_root/release-manifest.json" <<EOF
{
  "release_id": "$release",
  "service_name": "demo",
  "systemd_unit": "demo.service",
  "lib_path": "$lib_target",
  "release_root": "$(resolve_existing "$release_root")"
}
EOF
  (CDPATH= cd -- "$release_root" && shasum -a 256 lib/marker.txt html/index.html conf/demo.env > checksums.sha256)
  write_fixture_entrypoints "$root"
  ln -s "releases/$release/lib" "$root/lib"
}

expect_rejection() {
  if "$@" >/dev/null 2>&1; then
    echo "invalid fixture unexpectedly passed: $*" >&2
    return 1
  fi
}

run_fixture() {
  local release root output other_release
  fixture_root=$(mktemp -d /tmp/service-layout-contract.XXXXXX)
  trap 'if [ -n "$fixture_root" ]; then rm -rf -- "$fixture_root"; fi' EXIT
  release=demo-20261203153000-v1.2.0-001

  root="$fixture_root/normal"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  output=$(validate_layout "$root" "$release" demo 1)
  printf 'case=normal: PASS\n%s\n' "$output"

  root="$fixture_root/lib-escape"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  rm -f "$root/lib"
  mkdir -p "$fixture_root/outside/lib"
  ln -s "$fixture_root/outside/lib" "$root/lib"
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=lib-escape: PASS'

  root="$fixture_root/lib-dangling"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  rm -f "$root/lib"
  ln -s "releases/missing/lib" "$root/lib"
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=lib-dangling: PASS'

  root="$fixture_root/current-selector"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  ln -s "releases/$release" "$root/current"
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=current-selector: PASS'

  root="$fixture_root/mixed-release-bin"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  other_release='demo-20261203153100-v1.0.0-002'
  mkdir -p "$root/releases/$other_release/bin"
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=mixed-release-bin: PASS'

  root="$fixture_root/legacy-layout"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  mkdir "$root/rollback"
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=legacy-layout: PASS'

  root="$fixture_root/root-entrypoints"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  printf '#!/usr/bin/env bash\n' > "$root/deploy.sh"
  chmod 0750 "$root/deploy.sh"
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=root-entrypoints: PASS'

  root="$fixture_root/release-admin-entrypoint"
  mkdir -p "$root"
  create_valid_fixture "$root" "$release"
  mkdir "$root/releases/$release/bin"
  printf '#!/usr/bin/env bash\n' > "$root/releases/$release/bin/deploy.sh"
  chmod 0750 "$root/releases/$release/bin/deploy.sh"
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=release-admin-entrypoint: PASS'
  echo 'layout fixture: PASS'
}

fixture=0
execute=0
service_root=
release=
service_name=
while [ "$#" -gt 0 ]; do
  case "$1" in
    --fixture) fixture=1; shift ;;
    --service-root) service_root=$2; shift 2 ;;
    --release-id) release=$2; shift 2 ;;
    --service-name) service_name=$2; shift 2 ;;
    --execute) execute=1; shift ;;
    *) usage ;;
  esac
done

if [ "$fixture" -eq 1 ]; then
  run_fixture
  exit 0
fi
[ -n "$service_root" ] && [ -n "$release" ] || usage
validate_layout "$service_root" "$release" "$service_name" "$execute"
echo 'layout contract: PASS'
