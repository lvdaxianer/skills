#!/usr/bin/env bash
# 只读验证服务根目录的 lib/html/conf 入口、release 证明和稳定生命周期入口。
set -euo pipefail

readonly ENTRYPOINTS=(start.sh stop.sh restart.sh doctor.sh)
readonly RELEASE_ID_PATTERN='^[A-Za-z0-9][A-Za-z0-9._-]*-[0-9]{14}-[A-Za-z0-9._-]+-[0-9]{3}$'

usage() {
  # CLI 只接受明确的服务根目录和 release ID，不提供“最新版本”分支。
  echo "usage: $0 --fixture | --service-root ROOT --release-id ID [--service-name NAME] [--execute]" >&2
  exit 2
}

fail() {
  # 所有拒绝都输出稳定前缀，便于部署系统收集证据而不泄露配置值。
  echo "contract failure: $*" >&2
  return 1
}

resolve_existing() {
  # 优先使用物理解析，确保后续边界比较不受软链接别名影响。
  local path resolved
  path=$1
  resolved=$(readlink -f -- "$path" 2>/dev/null) && {
    printf '%s\n' "$resolved"
    return 0
  }
  # macOS 没有 readlink -f 时，只允许解析已经存在的路径。
  [ -e "$path" ] || return 1
  CDPATH= cd -P -- "$path" && pwd -P
}

manifest_value() {
  # 契约只读取非敏感的元数据字段，变量值不会进入输出。
  local manifest key
  manifest=$1
  key=$2
  awk -F'"' -v key="$key" '$2 == key { print $4; exit }' "$manifest"
}

verify_checksums() {
  # 校验清单必须在 release 目录内执行，避免相对路径逃逸。
  local release_root checksums
  release_root=$1
  checksums=$2
  [ -s "$checksums" ] || { fail "checksum file is empty: $checksums"; return 1; }
  if command -v sha256sum >/dev/null 2>&1; then
    # Linux 使用 sha256sum，失败即阻断后续生命周期动作。
    (CDPATH= cd -- "$release_root" && sha256sum -c -- "$checksums") || return 1
  else
    # macOS 使用兼容的 shasum 校验实现。
    (CDPATH= cd -- "$release_root" && shasum -a 256 -c "$checksums") || return 1
  fi
}

validate_entrypoints() {
  # 稳定入口必须位于 service root/bin，而不是 release 内部的副本。
  local service_root entrypoint
  service_root=$1
  for entrypoint in "${ENTRYPOINTS[@]}"; do
    # 文件不存在时必须立即拒绝，不允许退化到猜测命令。
    [ -f "$service_root/bin/$entrypoint" ] || { fail "missing entrypoint: $entrypoint"; return 1; }
    # 不可执行文件不能作为部署或 systemd 的生命周期入口。
    [ -x "$service_root/bin/$entrypoint" ] || { fail "entrypoint is not executable: $entrypoint"; return 1; }
  done
}

validate_systemd_unit() {
  # systemd 只允许服务名对应的精确 unit，不接受模板或别名。
  local manifest service_name declared_unit expected_unit
  manifest=$1
  service_name=$2
  # manifest 必须声明 unit，避免调用方自行拼接隐藏目标。
  declared_unit=$(manifest_value "$manifest" systemd_unit)
  [ -n "$declared_unit" ] || { fail "manifest systemd_unit is missing"; return 1; }
  [ -n "$service_name" ] || service_name=$(manifest_value "$manifest" service_name)
  [ -n "$service_name" ] || { fail "service name is missing"; return 1; }
  expected_unit="${service_name}.service"
  [ "$declared_unit" = "$expected_unit" ] || { fail "systemd unit must be $expected_unit"; return 1; }
  case "$declared_unit" in
    # 目录、模板和重复后缀都意味着目标不唯一。
    */*|*@*|*.service.service) fail "systemd unit is not exact: $declared_unit"; return 1 ;;
    # 精确的 service unit 已通过等值校验。
    *) : ;;
  esac
  printf '%s\n' "$declared_unit"
}

validate_layout() {
  # 该函数串联所有只读门禁，任何失败都返回非零且不产生写入。
  local service_root requested_release service_name execute
  local rollback_root releases_root lib_link html_link conf_link
  local lib_target html_target conf_target release_root release_parent release_id
  local manifest checksums declared_release declared_lib declared_html declared_conf declared_service unit
  local required_dir
  service_root=$1
  requested_release=$2
  service_name=$3
  execute=$4

  # 先解析服务根目录，再检查六个固定边界。
  service_root=$(resolve_existing "$service_root") || { fail "service root is not readable"; return 1; }
  for required_dir in lib html conf data bin rollback; do
    [ -e "$service_root/$required_dir" ] || { fail "missing service root boundary: $required_dir"; return 1; }
  done
  validate_entrypoints "$service_root" || return 1
  rollback_root=$(resolve_existing "$service_root/rollback") || { fail "rollback is not readable"; return 1; }
  releases_root=$(resolve_existing "$rollback_root/releases") || { fail "rollback/releases is not readable"; return 1; }
  lib_link="$service_root/lib"
  html_link="$service_root/html"
  conf_link="$service_root/conf"
  # 三个根入口必须都是软链接，普通目录会破坏原子切换和回滚语义。
  for link_name in lib html conf; do
    [ -L "$service_root/$link_name" ] || { fail "root $link_name must be a symbolic link"; return 1; }
  done
  lib_target=$(resolve_existing "$lib_link") || { fail "root lib is dangling"; return 1; }
  html_target=$(resolve_existing "$html_link") || { fail "root html is dangling"; return 1; }
  conf_target=$(resolve_existing "$conf_link") || { fail "root conf is dangling"; return 1; }
  # 三个物理目标都必须是同一个 release 下的直接子目录。
  case "$lib_target" in
    "$releases_root"/*/lib) : ;;
    *) fail "root lib target escapes rollback/releases: $lib_target"; return 1 ;;
  esac
  case "$html_target" in
    "$releases_root"/*/html) : ;;
    *) fail "root html target escapes rollback/releases: $html_target"; return 1 ;;
  esac
  case "$conf_target" in
    "$releases_root"/*/conf) : ;;
    *) fail "root conf target escapes rollback/releases: $conf_target"; return 1 ;;
  esac
  release_root=$(CDPATH= cd -P -- "$(dirname -- "$lib_target")" && pwd -P)
  release_parent=$(CDPATH= cd -P -- "$(dirname -- "$release_root")" && pwd -P)
  [ "$release_parent" = "$releases_root" ] || { fail "release is not a direct child of rollback/releases"; return 1; }
  release_id=$(basename -- "$release_root")
  # release ID 的时间戳和序列格式同时保证可排序和可审计。
  [[ "$release_id" =~ $RELEASE_ID_PATTERN ]] || { fail "invalid release id: $release_id"; return 1; }
  [ "$lib_target" = "$release_root/lib" ] || { fail "lib is not the release lib directory"; return 1; }
  [ "$html_target" = "$release_root/html" ] || { fail "html does not select the same release"; return 1; }
  [ "$conf_target" = "$release_root/conf" ] || { fail "conf does not select the same release"; return 1; }
  [ -d "$lib_target" ] && [ -d "$html_target" ] && [ -d "$conf_target" ] || {
    fail "release lib/html/conf directories are incomplete"
    return 1
  }
  [ -z "$requested_release" ] || [ "$requested_release" = "$release_id" ] || { fail "active release does not match request"; return 1; }
  manifest="$release_root/release-manifest.json"
  checksums="$release_root/checksums.sha256"
  # manifest 与 checksum 必须属于同一个物理 release 单元。
  [ -r "$manifest" ] || { fail "release manifest is missing"; return 1; }
  [ -r "$checksums" ] || { fail "release checksum file is missing"; return 1; }
  verify_checksums "$release_root" "$checksums" || return 1
  declared_release=$(manifest_value "$manifest" release_id)
  declared_lib=$(manifest_value "$manifest" lib_path)
  declared_html=$(manifest_value "$manifest" html_path)
  declared_conf=$(manifest_value "$manifest" conf_path)
  declared_service=$(manifest_value "$manifest" service_name)
  # manifest 中的 release、lib/html/conf 和服务名必须与现场物理解析完全一致。
  [ "$declared_release" = "$release_id" ] || { fail "manifest release_id mismatch"; return 1; }
  [ "$declared_lib" = "$lib_target" ] || { fail "manifest lib_path mismatch"; return 1; }
  [ "$declared_html" = "$html_target" ] || { fail "manifest html_path mismatch"; return 1; }
  [ "$declared_conf" = "$conf_target" ] || { fail "manifest conf_path mismatch"; return 1; }
  [ -z "$service_name" ] || [ "$declared_service" = "$service_name" ] || { fail "manifest service_name mismatch"; return 1; }
  unit=$(validate_systemd_unit "$manifest" "$service_name") || return 1
  if [ "$execute" -eq 1 ]; then
    # execute 仅运行只读 doctor contract 阶段，不执行启动、停止或重启。
    CONTRACT_TEST_ONLY=1 "$service_root/bin/doctor.sh" --phase=contract >/dev/null
  fi
  printf 'active_lib=%s\nactive_html=%s\nactive_conf=%s\nrelease_id=%s\nsystemd_unit=%s\nrelease_links=lib,html,conf\nentrypoints=%s\n' \
    "$lib_target" "$html_target" "$conf_target" "$release_id" "$unit" "$(IFS=,; echo "${ENTRYPOINTS[*]}")"
}

write_fixture_entrypoints() {
  # fixture 的四个脚本只打印入口名，用于验证可执行边界而不启动服务。
  local root entrypoint
  root=$1
  for entrypoint in "${ENTRYPOINTS[@]}"; do
    cat > "$root/bin/$entrypoint" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'contract-entrypoint=%s\n' "$(basename -- "$0")"
EOF
    chmod 0750 "$root/bin/$entrypoint"
  done
}

create_valid_fixture() {
  # 创建一个带 manifest、checksum 和根 lib/html/conf 链接的最小有效 release。
  local root release release_root canonical_lib canonical_html canonical_conf
  root=$1
  release=$2
  release_root="$root/rollback/releases/$release"
  mkdir -p "$release_root/lib" "$release_root/html" "$release_root/conf" "$root/data/logs" "$root/data/records" "$root/bin"
  canonical_lib=$(resolve_existing "$release_root/lib")
  canonical_html=$(resolve_existing "$release_root/html")
  canonical_conf=$(resolve_existing "$release_root/conf")
  # marker、首页和配置文件代表 release 内容，checksum 只覆盖 release 内的相对路径。
  printf 'fixture\n' > "$release_root/lib/marker.txt"
  printf '<!doctype html>\n' > "$release_root/html/index.html"
  printf 'DEMO_MODE=fixture\n' > "$release_root/conf/demo.env"
  cat > "$release_root/release-manifest.json" <<EOF
{
  "release_id": "$release",
  "service_name": "demo",
  "systemd_unit": "demo.service",
  "lib_path": "$canonical_lib",
  "html_path": "$canonical_html",
  "conf_path": "$canonical_conf"
}
EOF
  (CDPATH= cd -- "$release_root" && shasum -a 256 lib/marker.txt html/index.html conf/demo.env > checksums.sha256)
  write_fixture_entrypoints "$root"
  ln -s "rollback/releases/$release/lib" "$root/lib"
  ln -s "rollback/releases/$release/html" "$root/html"
  ln -s "rollback/releases/$release/conf" "$root/conf"
}

expect_rejection() {
  # 非法 fixture 必须失败；命令成功则说明边界门禁失效。
  if "$@" >/dev/null 2>&1; then
    echo "invalid fixture unexpectedly passed: $*" >&2
    return 1
  fi
}

run_fixture() {
  # 四类 fixture 共用一个临时父目录，退出时只清理该精确目录。
  local fixture_root release root output
  fixture_root=$(mktemp -d "${TMPDIR:-/tmp}/service-layout-contract.XXXXXX")
  trap 'if [ -n "${fixture_root:-}" ]; then rm -rf -- "$fixture_root"; fi' EXIT
  release=demo-20261203153000-v1.2.0-001

  root="$fixture_root/normal"
  mkdir -p "$root/rollback/releases"
  create_valid_fixture "$root" "$release"
  # 正常场景必须解析到物理 release lib，并通过 doctor contract 阶段。
  output=$(validate_layout "$root" "$release" demo 1)
  printf 'case=normal: PASS\n%s\n' "$output"

  root="$fixture_root/escape"
  mkdir -p "$root/rollback/releases"
  create_valid_fixture "$root" "$release"
  rm -f "$root/lib"
  mkdir -p "$fixture_root/outside/lib"
  ln -s "$fixture_root/outside/lib" "$root/lib"
  # 越界目标不得被接受，即使目标目录本身存在。
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=escape: PASS'

  root="$fixture_root/html-escape"
  mkdir -p "$root/rollback/releases"
  create_valid_fixture "$root" "$release"
  rm -f "$root/html"
  mkdir -p "$fixture_root/outside/html"
  ln -s "$fixture_root/outside/html" "$root/html"
  # html 也不得逃出 rollback/releases 边界。
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=html-escape: PASS'

  root="$fixture_root/mixed-release"
  mkdir -p "$root/rollback/releases"
  create_valid_fixture "$root" "$release"
  other_release='demo-20261203153100-v1.0.0-002'
  mkdir -p "$root/rollback/releases/$other_release/html"
  rm -f "$root/html"
  ln -s "rollback/releases/$other_release/html" "$root/html"
  # lib/html/conf 必须共同选择一个 release，不能混用版本。
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=mixed-release: PASS'

  root="$fixture_root/dangling"
  mkdir -p "$root/rollback/releases"
  create_valid_fixture "$root" "$release"
  rm -f "$root/lib"
  ln -s "rollback/releases/missing/lib" "$root/lib"
  # 悬空链接不得回退到其他 release 或按目录顺序猜测。
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=dangling: PASS'

  root="$fixture_root/regular-directory"
  mkdir -p "$root/rollback/releases"
  create_valid_fixture "$root" "$release"
  rm -f "$root/lib"
  mkdir "$root/lib"
  # 普通目录不能伪装成活动版本选择器。
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=regular-directory: PASS'

  root="$fixture_root/conf-regular"
  mkdir -p "$root/rollback/releases"
  create_valid_fixture "$root" "$release"
  rm -f "$root/conf"
  mkdir "$root/conf"
  # conf 也必须是当前 release 的软链接，不能退化成稳定普通目录。
  expect_rejection validate_layout "$root" "$release" demo 0
  echo 'case=conf-regular: PASS'
  echo 'layout fixture: PASS'
}

fixture=0
execute=0
service_root=
release=
service_name=
while [ "$#" -gt 0 ]; do
  # 参数解析只改变检查目标，不改变任何部署现场状态。
  case "$1" in
    --fixture) fixture=1; shift ;;
    --service-root) service_root=${2:-}; shift 2 ;;
    --release-id) release=${2:-}; shift 2 ;;
    --service-name) service_name=${2:-}; shift 2 ;;
    --execute) execute=1; shift ;;
    *) usage ;;
  esac
done

if [ "$fixture" -eq 1 ]; then
  # fixture 模式是本地契约测试，不触碰用户确认的 service root。
  run_fixture
  exit 0
fi
[ -n "$service_root" ] && [ -n "$release" ] || usage
# 正常模式只输出物理解析结果和非敏感元数据。
validate_layout "$service_root" "$release" "$service_name" "$execute"
echo 'layout contract: PASS'
