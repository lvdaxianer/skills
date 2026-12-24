#!/usr/bin/env bash

# Documentation contract test for the log archive retention gate.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SKILL_FILE="$ROOT_DIR/logging-boundaries/SKILL.md"
REFERENCE_FILE="$ROOT_DIR/logging-boundaries/references/log-rotation-retention.md"
MATRIX_FILE="$ROOT_DIR/logging-boundaries/references/decision-matrix.md"
ANTI_PATTERN_FILE="$ROOT_DIR/logging-boundaries/references/anti-patterns.md"
SCHEDULED_FILE="$ROOT_DIR/logging-boundaries/scenarios/scheduled-job.md"

assert_contains() {
    local file_path="$1"
    local expected="$2"
    if ! rg -Fq -- "$expected" "$file_path"; then
        echo "Missing contract phrase: $file_path -> $expected" >&2
        exit 1
    fi
}

assert_contains "$SKILL_FILE" 'references/log-rotation-retention.md'
assert_contains "$SKILL_FILE" 'info` log accepts INFO, WARN, and ERROR'
assert_contains "$SKILL_FILE" 'logging.archive.retention-days'
assert_contains "$SKILL_FILE" '`retention-days` MUST be an integer greater than or equal to 1'
assert_contains "$SKILL_FILE" 'today - (N - 1)'

assert_contains "$REFERENCE_FILE" 'Daily Archive Timer (Mandatory)'
assert_contains "$REFERENCE_FILE" 'Daily Cleanup Timer (Mandatory)'
assert_contains "$REFERENCE_FILE" '<archive-directory>/yyyyMMdd.zip'
assert_contains "$REFERENCE_FILE" 'info.log'
assert_contains "$REFERENCE_FILE" 'error.log'
assert_contains "$REFERENCE_FILE" 'atomic rename'
assert_contains "$REFERENCE_FILE" 'distributed lock'

assert_contains "$MATRIX_FILE" 'Log File Lifecycle Decision Table'
assert_contains "$ANTI_PATTERN_FILE" 'Missing daily archive timer'
assert_contains "$ANTI_PATTERN_FILE" 'Missing daily cleanup timer or manual-only cleanup'
assert_contains "$SCHEDULED_FILE" 'Fixed Order for Log Maintenance Tasks'
assert_contains "$SCHEDULED_FILE" 'after archive success'

for file_path in "$SKILL_FILE" "$MATRIX_FILE" "$ANTI_PATTERN_FILE" "$SCHEDULED_FILE"; do
    assert_contains "$file_path" 'log-rotation-retention.md'
done

test -f "$REFERENCE_FILE"
echo 'Log rotation retention gate contract test passed'
