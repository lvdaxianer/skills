#!/usr/bin/env bash
# 验证 Nginx 前端 factory 模块的版本目录、活动入口和静态包边界。
set -euo pipefail

SCRIPT_ROOT=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
CONTRACT_SCRIPT="$SCRIPT_ROOT/scripts/frontend-nginx-contract-test.sh"
MANIFEST_SCHEMA="$SCRIPT_ROOT/references/frontend-release-manifest.schema.json"

# 测试先确认校验器存在，避免测试在实现缺失时静默跳过。
test -x "$CONTRACT_SCRIPT"
test -r "$MANIFEST_SCHEMA"

# schema 本身必须是合法 JSON，并且保留前端模块的关键契约字段。
python3 - "$MANIFEST_SCHEMA" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as handle:
    schema = json.load(handle)
required = set(schema["required"])
assert {"module", "release_id", "public_base_path", "application_version", "source_commit", "build_time"}.issubset(required)
assert schema["properties"]["module"]["const"] == "factory"
assert schema["properties"]["public_base_path"]["const"] == "/factory/"
PY

# fixture 模式必须覆盖正常发布和关键安全边界。
output=$(bash "$CONTRACT_SCRIPT" --fixture)
grep -Fq 'frontend nginx fixture: PASS' <<<"$output"
grep -Fq 'case=normal: PASS' <<<"$output"
grep -Fq 'case=escape: PASS' <<<"$output"
grep -Fq 'case=dangling: PASS' <<<"$output"
grep -Fq 'case=legacy-selector: PASS' <<<"$output"
grep -Fq 'case=missing-metadata: PASS' <<<"$output"
grep -Fq 'case=bad-base-path: PASS' <<<"$output"
grep -Fq 'case=asset-escape: PASS' <<<"$output"
grep -Fq 'case=sensitive-file: PASS' <<<"$output"
grep -Fq 'layout=html/factory->html/releases/factory/<release-id>' <<<"$output"
grep -Fq 'public_base_path=/factory/' <<<"$output"

echo 'frontend nginx contract test: PASS'
