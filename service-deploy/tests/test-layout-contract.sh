#!/usr/bin/env bash
# 验证统一 service-root 目录和唯一 lib selector 契约。
set -euo pipefail

SCRIPT_ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
CONTRACT_SCRIPT="$SCRIPT_ROOT/scripts/current-contract-test.sh"

test -x "$CONTRACT_SCRIPT"
output=$(bash "$CONTRACT_SCRIPT" --fixture)

# fixture 必须覆盖成功路径、lib 边界和混合层级失败场景。
grep -Fq 'layout fixture: PASS' <<<"$output"
grep -Fq 'case=normal: PASS' <<<"$output"
grep -Fq 'case=lib-escape: PASS' <<<"$output"
grep -Fq 'case=lib-dangling: PASS' <<<"$output"
grep -Fq 'case=current-selector: PASS' <<<"$output"
grep -Fq 'case=mixed-release-bin: PASS' <<<"$output"
grep -Fq 'case=legacy-layout: PASS' <<<"$output"
grep -Fq 'case=root-entrypoints: PASS' <<<"$output"
grep -Fq 'case=release-admin-entrypoint: PASS' <<<"$output"
grep -Fq 'entrypoints=doctor.sh,deploy.sh,service.sh,rollback.sh,uninstall.sh,start.sh,stop.sh,status.sh,healthcheck.sh' <<<"$output"
grep -Fq 'systemd_unit=demo.service' <<<"$output"
grep -Fq 'lib=' <<<"$output"
grep -Fq 'release_root=' <<<"$output"

echo 'layout contract test: PASS'
