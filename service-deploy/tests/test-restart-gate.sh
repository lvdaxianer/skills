#!/usr/bin/env bash
# 验证 required 依赖门禁、精确 systemd unit 和外置 env 的安全边界。
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
SKILL_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd -P)
TEMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/restart-gate-contract.XXXXXX")
trap 'rm -rf -- "$TEMP_ROOT"' EXIT

assert_contains() {
  local needle=$1
  local path=$2
  grep -F -- "$needle" "$path" >/dev/null || {
    echo "missing '$needle' in $path" >&2
    return 1
  }
}

write_fixture() {
  local root=$1
  mkdir -p "$root/bin" "$root/conf" "$root/fake-bin"
  cat > "$root/bin/doctor.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  --phase=dependencies)
    [ "${REQUIRED_DEPENDENCY_RESULT:-fail}" = pass ] || {
      echo '[doctor] required dependency probe failed: elasticsearch' >&2
      exit 1
    }
    echo '[doctor] required dependency probe passed: elasticsearch'
    ;;
  --phase=post-restart)
    echo '[doctor] readiness/liveness/smoke passed'
    ;;
  *)
    echo 'unsupported phase' >&2
    exit 2
    ;;
esac
EOF
  cat > "$root/bin/restart.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
"$ROOT/bin/doctor.sh" --phase=dependencies
systemctl restart demo.service
"$ROOT/bin/doctor.sh" --phase=post-restart
EOF
  chmod 0750 "$root/bin/doctor.sh" "$root/bin/restart.sh"
  cat > "$root/fake-bin/systemctl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$SYSTEMCTL_CALL_LOG"
EOF
  chmod 0750 "$root/fake-bin/systemctl"
}

run_restart_case() {
  local root=$1
  local result=$2
  local log="$root/systemctl.calls"
  : > "$log"
  if REQUIRED_DEPENDENCY_RESULT="$result" SYSTEMCTL_CALL_LOG="$log" PATH="$root/fake-bin:$PATH" "$root/bin/restart.sh" >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

failed_root="$TEMP_ROOT/failed"
write_fixture "$failed_root"
if run_restart_case "$failed_root" fail; then
  echo 'required dependency failure unexpectedly allowed restart' >&2
  exit 1
fi
test ! -s "$failed_root/systemctl.calls"

passed_root="$TEMP_ROOT/passed"
write_fixture "$passed_root"
run_restart_case "$passed_root" pass
test "$(cat "$passed_root/systemctl.calls")" = 'restart demo.service'

env_root="$TEMP_ROOT/env"
mkdir -p "$env_root/conf"
cat > "$env_root/conf/demo.env" <<'EOF'
APP_MODE=prod
ES_ENDPOINT=https://es.internal:9200
EOF
cat > "$env_root/conf/demo.secret.env" <<'EOF'
ES_PASSWORD=redacted-fixture-secret
EOF
cat > "$env_root/restricted-loader.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
load_restricted_env() {
  local file line key value
  file=$1
  while IFS= read -r line || [ -n "$line" ]; do
    [ -z "$line" ] && continue
    [[ "$line" =~ ^[A-Za-z_][A-Za-z0-9_]*=[^$\`\|\;\(\)\<\>]*$ ]] || return 1
    key=${line%%=*}
    value=${line#*=}
    [ -n "$value" ] || return 1
    printf -v "$key" '%s' "$value"
    export "$key"
  done < "$file"
}
load_restricted_env "$1"
EOF
chmod 0750 "$env_root/restricted-loader.sh"
source "$env_root/restricted-loader.sh" "$env_root/conf/demo.env"
test "${APP_MODE:-}" = prod
printf 'APP_MODE=\$(touch %s)\n' "$env_root/should-not-exist" > "$env_root/unsafe.env"
if (source "$env_root/restricted-loader.sh" "$env_root/unsafe.env"); then
  echo 'unsafe shell env unexpectedly loaded' >&2
  exit 1
fi
test ! -e "$env_root/should-not-exist"

unit_file="$env_root/demo.service"
cat > "$unit_file" <<EOF
[Service]
EnvironmentFile=$env_root/conf/demo.env
EnvironmentFile=-$env_root/conf/demo.secret.env
ExecStart=$env_root/bin/start.sh
ExecStop=$env_root/bin/stop.sh
EOF
assert_contains "EnvironmentFile=$env_root/conf/demo.env" "$unit_file"
assert_contains "EnvironmentFile=-$env_root/conf/demo.secret.env" "$unit_file"
assert_contains "ExecStart=$env_root/bin/start.sh" "$unit_file"
assert_contains "ExecStop=$env_root/bin/stop.sh" "$unit_file"
if grep -Eq 'ES_PASSWORD=|redacted-fixture-secret' "$unit_file"; then
  echo 'systemd unit leaked env value' >&2
  exit 1
fi

assert_contains 'required dependency probes' "$SKILL_ROOT/references/lifecycle-modes.md"
assert_contains 'EnvironmentFile' "$SKILL_ROOT/references/lifecycle-modes.md"
assert_contains 'without printing' "$SKILL_ROOT/references/lifecycle-modes.md"
echo 'restart gate contract test passed'
