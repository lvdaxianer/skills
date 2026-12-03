#!/usr/bin/env bash
# 验证统一服务根目录、根 lib/html/conf 入口和生命周期脚本的最小契约。
set -euo pipefail

SCRIPT_ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
CONTRACT_SCRIPT="$SCRIPT_ROOT/scripts/current-contract-test.sh"

test -x "$CONTRACT_SCRIPT"
output=$(bash "$CONTRACT_SCRIPT" --fixture)

# fixture 必须覆盖成功路径和四类路径边界失败场景。
grep -Fq 'layout fixture: PASS' <<<"$output"
grep -Fq 'case=normal: PASS' <<<"$output"
grep -Fq 'case=escape: PASS' <<<"$output"
grep -Fq 'case=html-escape: PASS' <<<"$output"
grep -Fq 'case=mixed-release: PASS' <<<"$output"
grep -Fq 'case=dangling: PASS' <<<"$output"
grep -Fq 'case=regular-directory: PASS' <<<"$output"
grep -Fq 'case=conf-regular: PASS' <<<"$output"
grep -Fq 'entrypoints=start.sh,stop.sh,restart.sh,doctor.sh' <<<"$output"
grep -Fq 'systemd_unit=demo.service' <<<"$output"
grep -Fq 'active_html=' <<<"$output"
grep -Fq 'active_conf=' <<<"$output"
grep -Fq 'release_links=lib,html,conf' <<<"$output"

echo 'layout contract test: PASS'
