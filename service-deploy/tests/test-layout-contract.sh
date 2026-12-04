#!/usr/bin/env bash
# 验证交付包/服务根/release 三层目录和稳定运维入口的最小契约。
set -euo pipefail

SCRIPT_ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
CONTRACT_SCRIPT="$SCRIPT_ROOT/scripts/current-contract-test.sh"

test -x "$CONTRACT_SCRIPT"
output=$(bash "$CONTRACT_SCRIPT" --fixture)

# fixture 必须覆盖成功路径、物理 current 边界和混合层级失败场景。
grep -Fq 'layout fixture: PASS' <<<"$output"
grep -Fq 'case=normal: PASS' <<<"$output"
grep -Fq 'case=current-escape: PASS' <<<"$output"
grep -Fq 'case=current-dangling: PASS' <<<"$output"
grep -Fq 'case=current-regular-directory: PASS' <<<"$output"
grep -Fq 'case=mixed-release: PASS' <<<"$output"
grep -Fq 'case=legacy-layout: PASS' <<<"$output"
grep -Fq 'case=root-entrypoints: PASS' <<<"$output"
grep -Fq 'case=release-admin-entrypoint: PASS' <<<"$output"
grep -Fq 'entrypoints=doctor.sh,deploy.sh,service.sh,rollback.sh,uninstall.sh' <<<"$output"
grep -Fq 'runtime_entrypoints=start.sh,stop.sh,status.sh,healthcheck.sh' <<<"$output"
grep -Fq 'systemd_unit=demo.service' <<<"$output"
grep -Fq 'current=' <<<"$output"
grep -Fq 'release_root=' <<<"$output"

echo 'layout contract test: PASS'
