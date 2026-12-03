# Lifecycle Modes, Process Identity and Environment Loading

Select one mode before stop/start; do not infer it from files found on a host.
Select `runtime_target=host-process` or `runtime_target=docker-container`
separately. The lifecycle mode names remain the same for both targets.

Every service root MUST provide these executable boundaries:

```text
<service-root>/bin/start.sh
<service-root>/bin/stop.sh
<service-root>/bin/restart.sh
<service-root>/bin/doctor.sh
```

Each script resolves the physical root `lib`, `html` and `conf` links and rejects
any target that is not the matching `rollback/releases/<release-id>/{lib,html,conf}`
set. Scripts load configuration from the selected release `conf/<service_name>.env`
and any declared secret file without printing values.

| `lifecycle.mode` | Start | Stop | Restart | Environment loading |
| --- | --- | --- | --- | --- |
| `systemd` | `<service_name>.service` | `<service_name>.service` | `systemctl restart <service_name>.service` | unit `EnvironmentFile` |
| `manual-foreground` | restricted env load then `exec` foreground command | operator `Ctrl+C` | stop/start through stable scripts | explicit loader/parser |
| `manual-background` | restricted env load then service-approved command | exact stop command or full identity contract | stable scripts | explicit loader/parser |

## Stable entrypoints

`start.sh` resolves the release from the root `lib/html/conf` symlink set, validates its
manifest/checksum and starts only that identity. `stop.sh` stops only the
validated identity. `restart.sh` runs required dependency probes before any
stop, then restarts the exact target and runs post-start health checks.
`doctor.sh` is read-only and supports deployment preflight, dependency probes,
status/readiness/liveness and business smoke checks according to the package
manifest.

The scripts MUST fail closed on an escaping, dangling or regular `lib`, a
missing manifest/checksum, ambiguous process/container/workload identity or a
missing configuration loader. They MUST NOT sort release directories, read a
`current` link, use `active-release`, or use broad process/container filters.

## systemd

The only supported Unit name is `/etc/systemd/system/<service_name>.service`.
The file name, `FragmentPath`, service name and operator command MUST match
exactly; aliases and templated Units are not standard deployment identities.

```ini
[Unit]
Description=<service_name>
After=network-online.target
Wants=network-online.target

[Service]
User=<runtime-user>
WorkingDirectory=<service-root>
EnvironmentFile=<service-root>/conf/<service_name>.env
ExecStart=<service-root>/bin/start.sh
ExecStop=<service-root>/bin/stop.sh
ExecStartPre=<service-root>/bin/doctor.sh --phase=dependencies
Restart=on-failure
RestartSec=5
TimeoutStartSec=90
TimeoutStopSec=30
LimitNOFILE=65536
```

The Unit MUST use the confirmed physical service root. `ExecStartPre` is a
startup gate for initial start and automatic recovery. The operator-facing
`bin/restart.sh` MUST run the same required dependency probes before calling:

```sh
systemctl restart <service_name>.service
```

It MUST NOT invoke `systemctl restart` recursively from the Unit's own
`ExecStart`, `ExecStop` or `ExecReload`. `Restart=on-failure` is for process
crashes, not a substitute for readiness, dependency or smoke checks.

Verify the exact Unit's `EnvironmentFile`, `ExecStart`, `ExecStop`,
`ExecStartPre`, `WorkingDirectory`, `User`, restart policy and loaded process
command line. Direct execution of `bin/start.sh` does not inherit systemd's
EnvironmentFile; the script must load the external configuration itself when
run outside systemd.

## manual-foreground

Use when an operator intentionally owns the terminal. The command must
explicitly load the external env through the selected safe loader, then `exec`
the main process:

```sh
set -a
. /service-root/conf/<service_name>.env
set +a
exec /usr/bin/java -cp "/service-root/lib/*" com.example.Main
```

The example is valid only after restricted env validation. The operator presses
`Ctrl+C` to stop. The Skill MUST wait for confirmation that the process is
running before status/health checks and must record
`environment_loading=explicit Shell loader` or `dedicated env parser`. It must
not fabricate asynchronous health evidence.

## manual-background

Allow only with an exact service-owned stop command or a unique process identity
contract. The stop priority is:

1. service-owned exact stop command that verifies its target;
2. recorded PID plus all identity checks below;
3. an exact `kill <validated-pid>` only after checks pass.

Never use `killall java`, `pkill java`, `pkill -f java`, a basename-only match,
or a PID-only kill. Before stop, validate the process owner equals the declared
service user, `/proc/<pid>/cmdline` contains the expected release `lib` path,
the target executable resolves inside the intended release, the process start
time matches recorded state, and the configured listening port belongs to that
PID. If any check is unavailable, stop and report unsafe stop; do not switch or
claim rollback.

After background start, capture PID, start time, user, cmdline, artifact path
and ports in temporary state. If startup or health fails, stop only the newly
captured identity; if cleanup fails, do not start a rollback process until an
operator resolves the orphan. A failed `stop` is a hard gate.

## docker-container adapters

### Docker systemd

Use `<service_name>.service` to supervise a foreground `docker compose up` or
an equivalent exact Docker adapter. The Unit MUST use the physically resolved
release manifest associated with the root `lib` link and MUST declare `User`,
`WorkingDirectory`, environment loading, dependency preflight, `Restart`,
`RestartSec`, `TimeoutStartSec`, `TimeoutStopSec` and `LimitNOFILE`.
`ExecStop` MUST stop the declared Compose project/container and MUST NOT delete
volumes.

### Docker manual-foreground

Run the selected release's physically rendered Compose file, for example:

```sh
docker compose -f /service-root/rollback/releases/<release-id>/container/compose.yaml up
```

The operator owns the terminal and presses `Ctrl+C`. Do not use the root `lib`
symlink as a mount source; the rendered descriptor must contain physical
release paths.

### Docker manual-background

Run the selected release's physically rendered Compose file with `up -d` or an
exact `docker run --name <declared-name>`. Stop priority is exact service-owned
Compose/container stop, then the recorded container ID after verifying labels,
digest, user, start time, mounts and ports. Never use broad `docker rm -f`,
`docker kill` filters or `docker system prune -a`.

Docker `lib/html/conf` deltas are read-only mounts at separate ordered extension
points such as `/app/overrides/layers/00/lib`; they MUST NOT be mounted over
packaged `/app/lib`, `/app/html` or `/app/conf`. Changing an override creates a new delta release, updates
`override_chain`, requires a restart and full health/smoke verification.

## kubernetes adapters

Kubernetes uses the root `lib/html/conf` targets to resolve and validate the selected
release manifest before applying a workload. `bin/start.sh`, `stop.sh` and
`restart.sh` call only the confirmed Namespace and exact workload identity.
`doctor.sh` MUST verify the existing cluster, PVC/PV, image identity, ports and
required dependency probes before any Pod replacement. No `hostPath`, anonymous
volume or broad label selector is allowed.

## Interruption and cleanup

Use `trap` for `EXIT`, `INT` and `TERM` to release `rollback/deploy.lock` and
remove only named temporary links/state files. Persist state before a
network-sensitive step. On reconnect run `reconcile`: resolve the root `lib/html/conf` selector set,
inspect process/container/workload identity and continue verification or use the
recorded rollback target. Never remove a lock directory by age or kill an
unknown process.

## Environment loading report

Report only one of `systemd EnvironmentFile`, `explicit Shell loader`,
`dedicated env parser`, or `not started`, plus the config path. Never output
environment values, secrets or complete sensitive connection URLs.
