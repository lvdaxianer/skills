#!/usr/bin/env bash
# 预览或显式执行 rollback/releases 下的精确版本清理。
set -euo pipefail

readonly RELEASE_ID_PATTERN='^[a-z0-9][a-z0-9-]*-[0-9]{14}-[A-Za-z0-9._~-]+-[0-9]{3}$'

usage() {
  echo "usage: $0 preview|apply SERVICE_ROOT [COUNT] [--apply]" >&2
  exit 2
}

resolve_existing() {
  local path resolved
  path=$1
  resolved=$(readlink -f -- "$path" 2>/dev/null) && {
    printf '%s\n' "$resolved"
    return 0
  }
  [ -e "$path" ] || return 1
  CDPATH= cd -P -- "$path" && pwd -P
}

contains_line() {
  printf '%b\n' "$1" | grep -F -x -- "$2" >/dev/null 2>&1
}

extract() {
  local key record
  key=$1
  record=$2
  sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$record" | head -n 1
}

append_line() {
  printf '%s\n%s' "$1" "$2"
}

mode=${1:-}
root=${2:-}
count=${3:-5}
apply=0
[ "$mode" = preview ] || [ "$mode" = apply ] || usage
[ -n "$root" ] || usage
for arg in "$@"; do
  [ "$arg" = --apply ] && apply=1
done
case "$count" in
  ''|*[!0-9]*) echo 'count must be a non-negative integer' >&2; exit 2 ;;
esac

root=$(resolve_existing "$root") || { echo 'service root is not readable' >&2; exit 1; }
rollback_root=$(resolve_existing "$root/rollback") || { echo 'rollback directory missing' >&2; exit 1; }
releases=$(resolve_existing "$rollback_root/releases") || { echo 'rollback/releases missing' >&2; exit 1; }
case "$releases" in
  "$rollback_root"/releases) : ;;
  *) echo 'invalid rollback/releases boundary' >&2; exit 1 ;;
esac
test -d "$releases" || { echo 'rollback/releases is not a directory' >&2; exit 1; }

active_boundary=ok
active_lib=
active_html=
active_conf=
active_id=
lib_link="$root/lib"
html_link="$root/html"
conf_link="$root/conf"
if [ -L "$lib_link" ] && [ -L "$html_link" ] && [ -L "$conf_link" ]; then
  active_lib=$(readlink -f -- "$lib_link" 2>/dev/null || true)
  active_html=$(readlink -f -- "$html_link" 2>/dev/null || true)
  active_conf=$(readlink -f -- "$conf_link" 2>/dev/null || true)
  case "$active_lib" in
    "$releases"/*/lib) : ;;
    *) active_boundary=invalid; echo 'root lib selector is outside rollback/releases; apply is blocked' >&2 ;;
  esac
  case "$active_html" in
    "$releases"/*/html) : ;;
    *) active_boundary=invalid; echo 'root html is outside rollback/releases; apply is blocked' >&2 ;;
  esac
  case "$active_conf" in
    "$releases"/*/conf) : ;;
    *) active_boundary=invalid; echo 'root conf is outside rollback/releases; apply is blocked' >&2 ;;
  esac
  if [ "$active_boundary" = ok ]; then
    active_release_root=$(CDPATH= cd -P -- "$(dirname -- "$active_lib")" && pwd -P)
    if [ "$(CDPATH= cd -P -- "$(dirname -- "$active_release_root")" && pwd -P)" != "$releases" ]; then
      active_boundary=invalid
      echo 'root lib/html/conf selectors are not direct children of one release; apply is blocked' >&2
    else
      active_id=$(basename -- "$active_release_root")
      [ "$active_html" = "$active_release_root/html" ] || {
        active_boundary=invalid
        echo 'root html selects a different release; apply is blocked' >&2
      }
      [ "$active_conf" = "$active_release_root/conf" ] || {
        active_boundary=invalid
        echo 'root conf selects a different release; apply is blocked' >&2
      }
    fi
  fi
else
  active_boundary=missing
  echo 'root lib/html/conf are missing or not symbolic links; apply is blocked' >&2
fi

protected_ids=
known_ids=
verified_ids=
record_boundary=ok
[ -n "$active_id" ] && protected_ids=$(append_line "$protected_ids" "$active_id")
records_dir="$root/data/records"
for record in "$records_dir"/*.json; do
  [ -f "$record" ] || continue
  rel_id=$(extract release_id "$record" || true)
  rel_state=$(extract status "$record" || true)
  previous=$(extract previous_release "$record" || true)
  [ -n "$rel_id" ] && known_ids=$(append_line "$known_ids" "$rel_id")
  [ -n "$previous" ] && protected_ids=$(append_line "$protected_ids" "$previous")
  for selector in lib html conf; do
    previous_target=$(extract "previous_$selector" "$record" || true)
    [ -n "$previous_target" ] || continue
    case "$previous_target" in
      "$releases"/*/"$selector")
        previous_target_root=$(CDPATH= cd -P -- "$(dirname -- "$previous_target")" && pwd -P)
        previous_target_release=$(basename -- "$previous_target_root")
        if [ -n "$previous" ] && [ "$previous_target_release" != "$previous" ]; then
          record_boundary=invalid
          echo "recorded previous_$selector does not match previous_release; apply is blocked" >&2
        else
          protected_ids=$(append_line "$protected_ids" "$previous_target_release")
        fi
        ;;
      *)
        record_boundary=invalid
        echo "recorded previous_$selector is outside rollback/releases; apply is blocked" >&2
        ;;
    esac
  done
  case "$rel_state" in
    verified) verified_ids=$(append_line "$verified_ids" "$rel_id") ;;
    failed|rolled-back|prepared|validated|stopped|switched|started|'') protected_ids=$(append_line "$protected_ids" "$rel_id") ;;
  esac
done

for dir in "$releases"/*; do
  [ -d "$dir" ] || continue
  resolved=$(resolve_existing "$dir" || true)
  if [ -z "$resolved" ] || [ "$(CDPATH= cd -P -- "$(dirname -- "$resolved")" && pwd -P)" != "$releases" ]; then
    echo "refusing unsafe release candidate: $(basename -- "$dir")" >&2
    continue
  fi
  rel_id=$(basename -- "$resolved")
  [[ "$rel_id" =~ $RELEASE_ID_PATTERN ]] || {
    protected_ids=$(append_line "$protected_ids" "$rel_id")
    continue
  }
  contains_line "$known_ids" "$rel_id" || protected_ids=$(append_line "$protected_ids" "$rel_id")
done

newest=$(printf '%b' "$verified_ids" | sort -r | head -n "$count")
protected_ids=$(append_line "$protected_ids" "$newest")
deleted_ids=
for dir in "$releases"/*; do
  [ -d "$dir" ] || continue
  rel_id=$(basename -- "$dir")
  contains_line "$protected_ids" "$rel_id" && continue
  resolved=$(resolve_existing "$dir" || true)
  [ -n "$resolved" ] || { echo "refusing unsafe candidate: $rel_id" >&2; continue; }
  [ "$(CDPATH= cd -P -- "$(dirname -- "$resolved")" && pwd -P)" = "$releases" ] || {
    echo "refusing nested candidate: $rel_id" >&2
    continue
  }
  deleted_ids=$(append_line "$deleted_ids" "$rel_id")
done

deleted_summary=$(printf '%b' "$deleted_ids" | sed '/^$/d' | tr '\n' ' ' | sed 's/ $//' | sed 's/^$/none/')
printf 'service_root=%s\nactive_lib=%s\nactive_html=%s\nactive_conf=%s\nkeep_count=%s\ndeleted_releases=%s\n' \
  "$root" "$active_lib" "$active_html" "$active_conf" "$count" "$deleted_summary"
if [ "$mode" = apply ] && [ "$apply" -eq 1 ]; then
  [ "$active_boundary" = ok ] && [ "$record_boundary" = ok ] || { echo 'apply_status=blocked'; exit 1; }
  while IFS= read -r rel_id; do
    [ -n "$rel_id" ] || continue
    candidate="$releases/$rel_id"
    resolved=$(resolve_existing "$candidate") || { echo "refusing delete: $rel_id" >&2; exit 1; }
    [ "$(CDPATH= cd -P -- "$(dirname -- "$resolved")" && pwd -P)" = "$releases" ] || exit 1
    rm -rf -- "$resolved"
  done <<EOF
$(printf '%b' "$deleted_ids")
EOF
  echo 'apply_status=applied'
else
  echo 'apply_status=preview_only'
fi
