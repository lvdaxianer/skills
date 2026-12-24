#!/usr/bin/env bash
set -euo pipefail

skill_root=$(cd "$(dirname "$0")/.." && pwd)

assert_file() {
  local path="$1"
  test -f "$path" || {
    echo "missing required file: $path" >&2
    exit 1
  }
}

assert_contains() {
  local needle="$1"
  local path="$2"
  rg -F -- "$needle" "$path" >/dev/null || {
    echo "missing required text '$needle' in $path" >&2
    exit 1
  }
}

assert_file "$skill_root/references/deployment-package.md"
assert_file "$skill_root/references/deployment-handbook.md"
assert_file "$skill_root/references/deployment-preflight-matrix.md"
assert_file "$skill_root/references/deployment-package-manifest.schema.json"
assert_file "$skill_root/references/kubernetes-persistence.md"
assert_file "$skill_root/references/kubernetes-persistence-manifest.schema.json"
assert_file "$skill_root/scripts/package-contract-test.sh"
assert_file "$skill_root/scripts/persistence-contract-test.sh"
assert_file "$skill_root/tests/test-persistence-hard-gate.sh"

for entrypoint in deploy.sh service.sh doctor.sh rollback.sh uninstall.sh start.sh stop.sh status.sh healthcheck.sh install.sh; do
  assert_contains "$entrypoint" "$skill_root/SKILL.md"
done

assert_contains "<service_root>/bin/" "$skill_root/SKILL.md"
assert_contains "releases/<release-id>/bin/" "$skill_root/SKILL.md"

for reference in deployment-package.md deployment-handbook.md deployment-preflight-matrix.md deployment-package-manifest.schema.json kubernetes-persistence.md; do
  assert_contains "$reference" "$skill_root/SKILL.md"
done

for document in SKILL.md references/deployment-package.md references/deployment-handbook.md references/deployment-preflight-matrix.md references/deployment-checklist.md; do
  assert_contains "preflight" "$skill_root/$document"
  assert_contains "port conflict" "$skill_root/$document"
  assert_contains "inode" "$skill_root/$document"
  assert_contains "permission" "$skill_root/$document"
  assert_contains "dry-run" "$skill_root/$document"
done

assert_contains "report binding" "$skill_root/SKILL.md"
assert_contains "never automatically kill processes" "$skill_root/references/deployment-handbook.md"
assert_contains "minimum_free_inodes" "$skill_root/references/deployment-package-manifest.schema.json"

python3 - "$skill_root/references/deployment-package-manifest.schema.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    schema = json.load(stream)

required = {
    "package_name",
    "package_version",
    "application_version",
    "source_commit",
    "supported_modes",
    "supported_os",
    "architectures",
    "offline_supported",
    "persistence_resources",
    "files",
    "preflight",
    "service_entrypoints",
    "service_layout",
    "lifecycle",
}
missing = required.difference(schema.get("properties", {}))
if missing:
    raise SystemExit(f"schema missing properties: {sorted(missing)}")
catalog = schema["$defs"]["persistenceCatalogItem"]
catalog_required = {
    "resource_class", "default_in_image", "required_confirmation",
    "container_path", "read_only", "override_allowed", "backup",
}
if not catalog_required.issubset(catalog.get("required", [])):
    raise SystemExit("persistence catalog schema is missing confirmation fields")
expected_resources = {"frontend", "backend", "lib", "conf", "database", "object-storage"}
actual_resources = set(catalog["properties"]["resource_class"]["enum"])
if not expected_resources.issubset(actual_resources):
    raise SystemExit("persistence catalog schema is missing default resource classes")
preflight = schema["$defs"]["preflight"]
for field in {"common_checks", "mode_checks", "ports", "storage", "permissions", "resources", "dependencies"}:
    if field not in preflight["required"]:
        raise SystemExit(f"preflight schema is missing required field: {field}")
for definition in {"preflightPort", "storageRequirements", "permissionRequirement", "resourceRequirements"}:
    if definition not in schema["$defs"]:
        raise SystemExit(f"preflight schema is missing definition: {definition}")
entrypoints = schema["properties"]["service_entrypoints"]
if set(entrypoints["required"]) != {"doctor", "deploy", "service", "rollback", "uninstall", "start", "stop", "status", "healthcheck"}:
    raise SystemExit("service entrypoint schema is incomplete")
layout = schema["properties"]["service_layout"]
if set(layout["required"]) != {
    "service_root", "service_bin", "release_root", "lib", "conf", "data", "logs", "run", "release_records",
}:
    raise SystemExit("service layout schema is incomplete")
lifecycle = schema["properties"]["lifecycle"]
if not {"mode", "systemd_unit", "config_path"}.issubset(lifecycle["required"]):
    raise SystemExit("lifecycle schema is incomplete")
dependency = schema["$defs"]["dependencyRequirement"]
if "probe" not in dependency["required"]:
    raise SystemExit("dependency probe schema is missing")
probe = dependency["properties"]["probe"]
if not {"type", "timeout_seconds", "retries"}.issubset(probe["required"]):
    raise SystemExit("dependency probe fields are incomplete")
PY

echo "foolproof delivery contract test passed"
