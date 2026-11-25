#!/usr/bin/env bash

# 日志归档门禁文档契约测试。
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
        echo "契约缺失: $file_path -> $expected" >&2
        exit 1
    fi
}

assert_contains "$SKILL_FILE" 'references/log-rotation-retention.md'
assert_contains "$SKILL_FILE" 'info` 文件接收 INFO、WARN、ERROR'
assert_contains "$SKILL_FILE" 'logging.archive.retention-days'
assert_contains "$SKILL_FILE" 'retention-days` MUST 是大于等于 1 的整数'
assert_contains "$SKILL_FILE" 'today - (N - 1)'

assert_contains "$REFERENCE_FILE" '每日归档定时器（必须）'
assert_contains "$REFERENCE_FILE" '每日清理定时器（必须）'
assert_contains "$REFERENCE_FILE" '<archive-directory>/yyyyMMdd.zip'
assert_contains "$REFERENCE_FILE" 'info.log'
assert_contains "$REFERENCE_FILE" 'error.log'
assert_contains "$REFERENCE_FILE" '原子重命名'
assert_contains "$REFERENCE_FILE" '分布式锁'

assert_contains "$MATRIX_FILE" '日志文件生命周期决策表'
assert_contains "$ANTI_PATTERN_FILE" '没有每日归档定时器'
assert_contains "$ANTI_PATTERN_FILE" '没有每日清理定时器或只靠人工清理'
assert_contains "$SCHEDULED_FILE" '日志维护任务的固定顺序'
assert_contains "$SCHEDULED_FILE" '归档成功后按'

for file_path in "$SKILL_FILE" "$MATRIX_FILE" "$ANTI_PATTERN_FILE" "$SCHEDULED_FILE"; do
    assert_contains "$file_path" 'log-rotation-retention.md'
done

test -f "$REFERENCE_FILE"
echo '日志归档保留门禁契约测试通过'
