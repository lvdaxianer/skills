#!/usr/bin/env bash
# 验证 retention 只操作 releases，并保护 lib 当前目标与 release-records 记录的版本。
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
RETENTION="$SCRIPT_DIR/../scripts/retention.sh"
TEMP_ROOT=$(mktemp -d /tmp/retention-layout.XXXXXX)
trap 'rm -rf -- "$TEMP_ROOT"' EXIT

SERVICE_ROOT="$TEMP_ROOT/service"
RELEASES="$SERVICE_ROOT/releases"
OLD_RELEASE="demo-20261203153000-v1.0.0-001"
CURRENT_RELEASE="demo-20261203153100-v1.1.0-002"
mkdir -p "$RELEASES/$OLD_RELEASE/bin" "$RELEASES/$OLD_RELEASE/lib" "$RELEASES/$OLD_RELEASE/html" "$RELEASES/$OLD_RELEASE/conf"
mkdir -p "$RELEASES/$CURRENT_RELEASE/bin" "$RELEASES/$CURRENT_RELEASE/lib" "$RELEASES/$CURRENT_RELEASE/html" "$RELEASES/$CURRENT_RELEASE/conf"
mkdir -p "$SERVICE_ROOT/release-records" "$SERVICE_ROOT/conf" "$SERVICE_ROOT/data" "$SERVICE_ROOT/logs" "$SERVICE_ROOT/run"
ln -s "releases/$CURRENT_RELEASE/lib" "$SERVICE_ROOT/lib"
SERVICE_ROOT=$(CDPATH= cd -P "$SERVICE_ROOT" && pwd -P)
RELEASES="$SERVICE_ROOT/releases"

cat > "$SERVICE_ROOT/release-records/old.json" <<EOF
{"release_id":"$OLD_RELEASE","status":"verified","previous_release":""}
EOF
cat > "$SERVICE_ROOT/release-records/current.json" <<EOF
{"release_id":"$CURRENT_RELEASE","status":"verified"}
EOF

preview=$("$RETENTION" preview "$SERVICE_ROOT" 1)
grep -Fq "service_root=$SERVICE_ROOT" <<<"$preview"
grep -Fq 'keep_count=1' <<<"$preview"
grep -Fq "deleted_releases=$OLD_RELEASE" <<<"$preview"
grep -Fq 'apply_status=preview_only' <<<"$preview"
grep -Fq "protected_lib=$RELEASES/$CURRENT_RELEASE/lib" <<<"$preview"
! grep -Fq 'active_html=' <<<"$preview"
! grep -Fq 'active_conf=' <<<"$preview"

"$RETENTION" apply "$SERVICE_ROOT" 1 --apply >/dev/null
test ! -d "$RELEASES/$OLD_RELEASE"
test -d "$RELEASES/$CURRENT_RELEASE"
test "$(readlink -f "$SERVICE_ROOT/lib")" = "$(readlink -f "$RELEASES/$CURRENT_RELEASE/lib")"

rm -f "$SERVICE_ROOT/lib"
mkdir "$SERVICE_ROOT/lib"
if "$RETENTION" apply "$SERVICE_ROOT" 1 --apply >/dev/null 2>&1; then
  echo 'regular lib directory unexpectedly allowed apply' >&2
  exit 1
fi

echo 'retention layout contract test passed'
