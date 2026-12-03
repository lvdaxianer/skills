#!/usr/bin/env bash
# 验证 retention 只操作 rollback/releases，并保护根 lib 的物理目标。
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
RETENTION="$SCRIPT_DIR/../scripts/retention.sh"
TEMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/retention-layout.XXXXXX")
trap 'rm -rf -- "$TEMP_ROOT"' EXIT

SERVICE_ROOT="$TEMP_ROOT/service"
RELEASES="$SERVICE_ROOT/rollback/releases"
mkdir -p "$RELEASES/demo-20261203153000-v1.0.0-001/lib" \
  "$RELEASES/demo-20261203153000-v1.0.0-001/html" \
  "$RELEASES/demo-20261203153000-v1.0.0-001/conf" \
  "$RELEASES/demo-20261203153100-v1.1.0-002/lib" \
  "$RELEASES/demo-20261203153100-v1.1.0-002/html" \
  "$RELEASES/demo-20261203153100-v1.1.0-002/conf" \
  "$SERVICE_ROOT/data/records" "$SERVICE_ROOT/data/logs" \
  "$SERVICE_ROOT/bin"
ln -s rollback/releases/demo-20261203153100-v1.1.0-002/lib "$SERVICE_ROOT/lib"
ln -s rollback/releases/demo-20261203153100-v1.1.0-002/html "$SERVICE_ROOT/html"
ln -s rollback/releases/demo-20261203153100-v1.1.0-002/conf "$SERVICE_ROOT/conf"

cat > "$SERVICE_ROOT/data/records/old.json" <<'EOF'
{"release_id":"demo-20261203153000-v1.0.0-001","status":"verified","previous_release":""}
EOF
cat > "$SERVICE_ROOT/data/records/active.json" <<'EOF'
{"release_id":"demo-20261203153100-v1.1.0-002","status":"verified"}
EOF
cat > "$SERVICE_ROOT/data/records/invalid.json" <<'EOF'
{"release_id":"demo-20261203153100-v1.1.0-002","status":"verified","previous_lib":"/tmp/retention-layout-fixture/rollback/releases/demo-20261203153000-v1.0.0-001/lib"}
EOF

preview=$("$RETENTION" preview "$SERVICE_ROOT" 1)
grep -Fq 'active_lib=' <<<"$preview"
grep -Fq 'active_html=' <<<"$preview"
grep -Fq 'active_conf=' <<<"$preview"
grep -Fq 'apply_status=preview_only' <<<"$preview"
grep -Fq 'deleted_releases=demo-20261203153000-v1.0.0-001' <<<"$preview"
! grep -Fq 'current=' <<<"$preview"

if "$RETENTION" apply "$SERVICE_ROOT" 1 --apply >/dev/null 2>&1; then
  echo 'invalid previous_lib unexpectedly allowed apply' >&2
  exit 1
fi
test -d "$RELEASES/demo-20261203153000-v1.0.0-001"

rm -f "$SERVICE_ROOT/data/records/invalid.json"
"$RETENTION" apply "$SERVICE_ROOT" 1 --apply >/dev/null
test ! -d "$RELEASES/demo-20261203153000-v1.0.0-001"
test -d "$RELEASES/demo-20261203153100-v1.1.0-002"
test "$(readlink -f "$SERVICE_ROOT/lib")" = "$(readlink -f "$RELEASES/demo-20261203153100-v1.1.0-002/lib")"
test "$(readlink -f "$SERVICE_ROOT/html")" = "$(readlink -f "$RELEASES/demo-20261203153100-v1.1.0-002/html")"
test "$(readlink -f "$SERVICE_ROOT/conf")" = "$(readlink -f "$RELEASES/demo-20261203153100-v1.1.0-002/conf")"
echo 'retention layout contract test passed'
