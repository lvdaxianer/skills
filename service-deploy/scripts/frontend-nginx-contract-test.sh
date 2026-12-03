#!/usr/bin/env bash
# 只读验证 Nginx 前端 factory 模块的 release 边界、静态产物和活动入口。
set -euo pipefail

readonly MODULE_NAME='factory'
readonly PUBLIC_BASE_PATH='/factory/'
readonly RELEASE_ID_PATTERN='^factory-[0-9]{14}-[A-Za-z0-9][A-Za-z0-9._+~-]{0,63}-[0-9]{3}$'

usage() {
  # CLI 只允许显式 html 根目录和 release ID，不提供“最新版本”猜测分支。
  echo "usage: $0 --fixture | --html-root ROOT --release-id ID" >&2
  exit 2
}

fail() {
  # 错误只输出路径和字段名等非敏感证据，不输出文件内容或环境值。
  echo "frontend contract failure: $*" >&2
  return 1
}

resolve_existing() {
  # 使用物理路径比较边界，避免软链接别名绕过目录检查。
  local path=$1
  readlink -f -- "$path" 2>/dev/null && return 0
  [ -e "$path" ] || return 1
  CDPATH= cd -P -- "$path" && pwd -P
}

manifest_value() {
  # fixture 使用简单 JSON，生产调用方仍需先通过正式 JSON schema 校验。
  local manifest=$1
  local key=$2
  awk -F'"' -v key="$key" '$2 == key { print $4; exit }' "$manifest"
}

validate_manifest() {
  # 使用 Python 标准库执行严格 JSON 字段校验，避免用文本匹配误判嵌套或重复字段。
  local manifest=$1
  local requested_release=$2
  python3 - "$manifest" "$requested_release" <<'PY'
import json
import re
import sys
from datetime import datetime

manifest_path, requested_release = sys.argv[1:]
with open(manifest_path, encoding="utf-8") as handle:
    document = json.load(handle)

required = {
    "module",
    "release_id",
    "public_base_path",
    "application_version",
    "source_commit",
    "build_time",
}
if not isinstance(document, dict) or not required.issubset(document):
    raise SystemExit("manifest required fields are incomplete")
allowed = required | {"artifact_type", "default_module", "files"}
if set(document) - allowed:
    raise SystemExit("manifest contains undeclared fields")
if document["module"] != "factory":
    raise SystemExit("manifest module is not factory")
if document["release_id"] != requested_release:
    raise SystemExit("manifest release_id does not match target")
if not re.fullmatch(r"factory-[0-9]{14}-[A-Za-z0-9][A-Za-z0-9._+~-]{0,63}-[0-9]{3}", document["release_id"]):
    raise SystemExit("manifest release_id is invalid")
if document["public_base_path"] != "/factory/":
    raise SystemExit("manifest public_base_path is invalid")
if not isinstance(document["application_version"], str) or not document["application_version"]:
    raise SystemExit("manifest application_version is invalid")
if not re.fullmatch(r"manual|[0-9a-fA-F]{7,64}", document["source_commit"]):
    raise SystemExit("manifest source_commit is invalid")
try:
    datetime.fromisoformat(document["build_time"].replace("Z", "+00:00"))
except (TypeError, ValueError):
    raise SystemExit("manifest build_time is invalid")
if "artifact_type" in document and document["artifact_type"] != "static-frontend":
    raise SystemExit("manifest artifact_type is invalid")
if "default_module" in document and not isinstance(document["default_module"], bool):
    raise SystemExit("manifest default_module is invalid")
files = document.get("files", [])
if not isinstance(files, list):
    raise SystemExit("manifest files is invalid")
for item in files:
    if not isinstance(item, dict) or set(item) != {"path", "sha256"}:
        raise SystemExit("manifest files entry is invalid")
    if not re.fullmatch(r"(?!/)(?!.*(?:^|/)\.\.(?:/|$))(?!.*(?:^|/)\.env(?:$|\.))[A-Za-z0-9._~/-]+", item["path"]):
        raise SystemExit("manifest file path is invalid")
    if not re.fullmatch(r"[0-9a-fA-F]{64}", item["sha256"]):
        raise SystemExit("manifest file checksum is invalid")
PY
}

verify_checksums() {
  # 校验清单只能在当前 release 内执行，路径逃逸会使校验直接失败。
  local release_root=$1
  local checksums=$2
  [ -s "$checksums" ] || { fail "checksum file is empty: $checksums"; return 1; }
  if command -v sha256sum >/dev/null 2>&1; then
    (CDPATH= cd -- "$release_root" && sha256sum -c -- "$checksums") >/dev/null || return 1
  else
    (CDPATH= cd -- "$release_root" && shasum -a 256 -c "$checksums") >/dev/null || return 1
  fi
}

validate_symlinks() {
  # release 内禁止越界链接，避免 Nginx 读取 html 目录外的文件。
  local release_root=$1
  local link target
  while IFS= read -r -d '' link; do
    target=$(resolve_existing "$link") || { fail "release symlink is dangling: $link"; return 1; }
    case "$target" in
      "$release_root"/*) : ;;
      *) fail "release symlink escapes release: $link"; return 1 ;;
    esac
  done < <(find "$release_root" -type l -print0)
}

validate_static_files() {
  # 只允许构建产物，元数据文件单独保留但不能被公开访问。
  local release_root=$1
  local file relative
  [ -f "$release_root/index.html" ] || { fail 'index.html is missing'; return 1; }
  while IFS= read -r -d '' file; do
    relative=${file#"$release_root"/}
    case "$relative" in
      .env|.env.*|*.pem|*.key|*.crt|*.p12|*.jks|.git|.git/*|node_modules/*|src/*|*.map)
        fail "forbidden frontend file: $relative"
        return 1
        ;;
      release-manifest.json|checksums.sha256|index.html|*) : ;;
    esac
  done < <(find "$release_root" -type f -print0)
}

validate_index_references() {
  # index.html 中的本地 src/href 必须指向同一个 release 中的真实文件。
  local release_root=$1
  local reference relative
  grep -Fq "$PUBLIC_BASE_PATH" "$release_root/index.html" || {
    fail "index.html does not declare public base path: $PUBLIC_BASE_PATH"
    return 1
  }
  if grep -Eiq 'localhost|127\.0\.0\.1|0\.0\.0\.0|file://' "$release_root/index.html"; then
    fail 'index.html contains a development or local endpoint'
    return 1
  fi
  while IFS= read -r reference; do
    case "$reference" in
      /factory/*)
        relative=${reference#"$PUBLIC_BASE_PATH"}
        case "$relative" in
          ../*|*/../*|*/..|..)
            fail "index.html asset escapes release: $relative"
            return 1
            ;;
        esac
        [ -f "$release_root/$relative" ] || {
          fail "index.html references a missing asset: $relative"
          return 1
        }
        ;;
      /*) : ;;
      *) [ "$reference" = '#' ] || {
        fail "index.html contains an undeclared relative asset: $reference"
        return 1
      } ;;
    esac
  done < <(grep -Eo '(src|href)="[^"]+"' "$release_root/index.html" | sed -E 's/^[^\"]+"([^\"]+)"$/\1/' || true)
}

validate_release() {
  # 串联单个 release 的所有静态只读门禁。
  local html_root=$1
  local requested_release=$2
  local html_root_physical releases_root factory_link active_root release_id
  local manifest checksums declared_module declared_release declared_base
  html_root_physical=$(resolve_existing "$html_root") || { fail 'html root is not readable'; return 1; }
  releases_root=$(resolve_existing "$html_root_physical/releases/factory") || {
    fail 'html/releases/factory is not readable'
    return 1
  }
  factory_link="$html_root_physical/factory"
  [ -L "$factory_link" ] || { fail 'html/factory must be a symbolic link'; return 1; }
  active_root=$(resolve_existing "$factory_link") || { fail 'html/factory is dangling'; return 1; }
  case "$active_root" in
    "$releases_root"/*) : ;;
    *) fail "html/factory escapes html/releases/factory: $active_root"; return 1 ;;
  esac
  [ -d "$active_root" ] || { fail 'active factory target is not a directory'; return 1; }
  release_id=$(basename -- "$active_root")
  [[ "$release_id" =~ $RELEASE_ID_PATTERN ]] || { fail "invalid factory release id: $release_id"; return 1; }
  [ -z "$requested_release" ] || [ "$requested_release" = "$release_id" ] || {
    fail "active factory release does not match requested release"
    return 1
  }
  manifest="$active_root/release-manifest.json"
  checksums="$active_root/checksums.sha256"
  [ -r "$manifest" ] || { fail 'release manifest is missing'; return 1; }
  [ -r "$checksums" ] || { fail 'release checksum file is missing'; return 1; }
  validate_manifest "$manifest" "$release_id" || { fail 'release manifest schema validation failed'; return 1; }
  declared_module=$(manifest_value "$manifest" module)
  declared_release=$(manifest_value "$manifest" release_id)
  declared_base=$(manifest_value "$manifest" public_base_path)
  [ "$declared_module" = "$MODULE_NAME" ] || { fail 'manifest module mismatch'; return 1; }
  [ "$declared_release" = "$release_id" ] || { fail 'manifest release_id mismatch'; return 1; }
  [ "$declared_base" = "$PUBLIC_BASE_PATH" ] || { fail 'manifest public_base_path mismatch'; return 1; }
  validate_static_files "$active_root" || return 1
  validate_symlinks "$active_root" || return 1
  validate_index_references "$active_root" || return 1
  verify_checksums "$active_root" "$checksums" || { fail 'checksum verification failed'; return 1; }
  printf 'layout=html/factory->html/releases/factory/<release-id>\nrelease_id=%s\npublic_base_path=%s\n' \
    "$release_id" "$PUBLIC_BASE_PATH"
}

write_valid_release() {
  # 构造包含真实静态引用和校验清单的最小合法 fixture。
  local html_root=$1
  local release_id=$2
  local release_root
  release_root="$html_root/releases/factory/$release_id"
  mkdir -p "$release_root/assets"
  printf '<!doctype html><script src="/factory/assets/app.123.js"></script>\n' > "$release_root/index.html"
  printf 'console.log("factory");\n' > "$release_root/assets/app.123.js"
  cat > "$release_root/release-manifest.json" <<EOF
{
  "module": "factory",
  "release_id": "$release_id",
  "public_base_path": "/factory/",
  "application_version": "v1.2.0",
  "source_commit": "manual",
  "build_time": "2026-12-03T15:30:00+08:00"
}
EOF
  (CDPATH= cd -- "$release_root" && shasum -a 256 index.html assets/app.123.js > checksums.sha256)
  ln -s "releases/factory/$release_id" "$html_root/factory"
}

expect_rejection() {
  # 非法 fixture 成功返回表示校验器漏掉了一个安全边界。
  if "$@" >/dev/null 2>&1; then
    echo "invalid fixture unexpectedly passed: $*" >&2
    return 1
  fi
}

fixture_root=''

cleanup_fixture() {
  # 清理函数使用默认空值，避免 set -u 在退出陷阱中访问局部变量失败。
  [ -n "${fixture_root:-}" ] && rm -rf -- "$fixture_root"
}

run_fixture() {
  # 所有 fixture 仅使用临时目录，退出时清理精确创建的目录。
  local root release
  fixture_root=$(mktemp -d "${TMPDIR:-/tmp}/frontend-nginx-contract.XXXXXX")
  trap cleanup_fixture EXIT
  release='factory-20261203153000-v1.2.0-001'

  root="$fixture_root/normal/html"
  mkdir -p "$root/releases/factory"
  write_valid_release "$root" "$release"
  validate_release "$root" "$release" >/dev/null
  echo 'case=normal: PASS'

  root="$fixture_root/escape/html"
  mkdir -p "$root/releases/factory" "$fixture_root/escape/outside"
  write_valid_release "$root" "$release"
  rm -f "$root/factory"
  ln -s "$fixture_root/escape/outside" "$root/factory"
  expect_rejection validate_release "$root" "$release"
  echo 'case=escape: PASS'

  root="$fixture_root/dangling/html"
  mkdir -p "$root/releases/factory"
  write_valid_release "$root" "$release"
  rm -f "$root/factory"
  ln -s 'releases/factory/missing-release' "$root/factory"
  expect_rejection validate_release "$root" "$release"
  echo 'case=dangling: PASS'

  root="$fixture_root/legacy/html"
  mkdir -p "$root/releases/factory/latest"
  ln -s 'releases/factory/latest' "$root/factory"
  expect_rejection validate_release "$root" latest
  echo 'case=legacy-selector: PASS'

  root="$fixture_root/missing-metadata/html"
  mkdir -p "$root/releases/factory"
  write_valid_release "$root" "$release"
  rm -f "$root/releases/factory/$release/release-manifest.json"
  expect_rejection validate_release "$root" "$release"
  echo 'case=missing-metadata: PASS'

  root="$fixture_root/bad-base-path/html"
  mkdir -p "$root/releases/factory"
  write_valid_release "$root" "$release"
  sed -i.bak 's#"/factory/"#"/"#' "$root/releases/factory/$release/release-manifest.json"
  rm -f "$root/releases/factory/$release/release-manifest.json.bak"
  expect_rejection validate_release "$root" "$release"
  echo 'case=bad-base-path: PASS'

  root="$fixture_root/asset-escape/html"
  mkdir -p "$root/releases/factory"
  write_valid_release "$root" "$release"
  sed -i.bak 's#/factory/assets/app.123.js#/factory/../outside.js#' "$root/releases/factory/$release/index.html"
  rm -f "$root/releases/factory/$release/index.html.bak"
  (CDPATH= cd -- "$root/releases/factory/$release" && shasum -a 256 index.html assets/app.123.js > checksums.sha256)
  expect_rejection validate_release "$root" "$release"
  echo 'case=asset-escape: PASS'

  root="$fixture_root/sensitive/html"
  mkdir -p "$root/releases/factory"
  write_valid_release "$root" "$release"
  printf 'PLACEHOLDER_VALUE=fixture-only\n' > "$root/releases/factory/$release/.env"
  expect_rejection validate_release "$root" "$release"
  echo 'case=sensitive-file: PASS'
  echo 'frontend nginx fixture: PASS'
  printf 'layout=html/factory->html/releases/factory/<release-id>\npublic_base_path=/factory/\n'
}

fixture=0
html_root=''
release_id=''
while [ "$#" -gt 0 ]; do
  # 参数只决定检查目标，不会写入 Nginx 或发布目录。
  case "$1" in
    --fixture) fixture=1; shift ;;
    --html-root) html_root=${2:-}; shift 2 ;;
    --release-id) release_id=${2:-}; shift 2 ;;
    *) usage ;;
  esac
done

if [ "$fixture" -eq 1 ]; then
  # fixture 模式只用于本地契约测试。
  run_fixture
  exit 0
fi

[ -n "$html_root" ] && [ -n "$release_id" ] || usage
validate_release "$html_root" "$release_id"
echo 'frontend nginx contract: PASS'
