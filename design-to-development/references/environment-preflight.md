# JDK 21 Environment Preflight Reference

This reference is used at `design-to-development` startup. It must run before requirements discussion, brainstorming, project scaffolding, and any code modification. The goal is to guarantee backend builds use a complete JDK 21, not just a JRE or a different Java version.

## 1. Pass Criteria

All of the following must hold before entering requirements analysis and development:
- `java` command is available.
- `javac` command is available — a JRE alone does not pass.
- Both `java -version` and `javac -version` report major version 21.
- `JAVA_HOME` points to that same JDK 21, and its `bin/java` and `bin/javac` are executable.
- The current project process's `PATH` resolves `java` and `javac` from that JDK 21.

Having only Java 17, Java 22, or another version still counts as failing. Never skip the JDK 21 check just because a higher version exists on the machine.

### POSIX Check

Run in macOS, Linux, or another POSIX shell:

```sh
java -version 2>&1 | sed -n '1p'
javac -version 2>&1
test -n "$JAVA_HOME"
test -x "$JAVA_HOME/bin/java"
test -x "$JAVA_HOME/bin/javac"
```

Read the output and confirm major version `21`. Do not rely only on exit codes — also confirm `JAVA_HOME` and the resolved commands point to the same JDK.

### PowerShell Check

Run in Windows PowerShell:

```powershell
java -version 2>&1
javac -version 2>&1
Test-Path "$env:JAVA_HOME\bin\java.exe"
Test-Path "$env:JAVA_HOME\bin\javac.exe"
```

Read the output and confirm major version `21`. Empty `JAVA_HOME`, an older version, or a directory with `java.exe` but no `javac.exe` all fail.

## 2. Direct Installation When Missing

The user authorizes direct JDK 21 installation when startup preflight finds it missing. Do not ask for confirmation again — first report the OS, package manager, and command to be used, then run the install. Detect platform and package manager first and use only trusted package managers from this table:

| Platform | Package Manager Probe | Install Command |
| --- | --- | --- |
| macOS | `command -v brew` | `brew install --cask temurin@21` |
| Debian/Ubuntu | `command -v apt-get` | `sudo apt-get update && sudo apt-get install -y openjdk-21-jdk` |
| Fedora/RHEL | `command -v dnf` | `sudo dnf install -y java-21-openjdk-devel` |
| Arch Linux | `command -v pacman` | `sudo pacman -S --noconfirm jdk21-openjdk` |
| Windows | `Get-Command winget` | `winget install --exact --id EclipseAdoptium.Temurin.21.JDK` |
| Windows fallback | `Get-Command choco` | `choco install temurin21 -y` |

Execution rules:
1. Prefer the first-party or OS-recognized package manager detected on the current platform; on Windows use existing Chocolatey only when `winget` is unavailable.
2. When Linux install commands need admin privileges, use the system's `sudo` authorization flow — never try to bypass permission controls.
3. When other JDKs are already installed, install JDK 21 alongside them — never uninstall, overwrite, or reset old versions.
4. Never use `curl | sh`, `wget | sh`, unknown download URLs, unverified install scripts, or installers asking for credentials.
5. If no package manager exists, permissions are insufficient, or installation fails, stop all subsequent work immediately and output a reproducible manual install command plus the failure reason.

If the environment has no usable package manager, do not download or execute an unknown installer just to get JDK. Report the blocker and wait for the user to install JDK 21 or provide a trusted package manager.

## 3. Bind the Current Project Process After Install

After installation, modify environment variables only for the current skill process and its child processes — never auto-edit the user's shell profile, system registry, or global Java default.

### macOS

```sh
export JAVA_HOME="$(/usr/libexec/java_home -v 21)"
export PATH="$JAVA_HOME/bin:$PATH"
```

### Linux

Compute the JDK root from the resolved `javac`, then bind for the current process:

```sh
JAVAC_PATH="$(readlink -f "$(command -v javac)")"
export JAVA_HOME="$(dirname "$(dirname "$JAVAC_PATH")")"
export PATH="$JAVA_HOME/bin:$PATH"
```

If the distro does not support `readlink -f`, use its JDK path query mechanism — never guess paths or point `JAVA_HOME` at a JRE directory.

### Windows PowerShell

After resolving the JDK 21 install directory, set for the current PowerShell process only:

```powershell
$env:JAVA_HOME = "<resolved-jdk-21-path>"
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
```

`<resolved-jdk-21-path>` must be replaced with a real existing directory containing `bin\java.exe` and `bin\javac.exe` — never execute the literal placeholder.

## 4. Post-Install Verification

Re-run Section 1 checks and additionally confirm command origin matches `JAVA_HOME`:

```sh
command -v java
command -v javac
java -version
javac -version
printf 'JAVA_HOME=%s\n' "$JAVA_HOME"
```

On Windows use `Get-Command java`, `Get-Command javac`, and `$env:JAVA_HOME` for equivalent checks. Only proceed to Maven, Spring Boot initialization, or TDD when `java`, `javac`, `JAVA_HOME`, and major version 21 all pass.

## 5. Failure Handling

Stop immediately on any of the following — do not start brainstorming, scaffold the project, write code, or run backend builds:
- `java` or `javac` missing.
- Major version is not 21.
- `JAVA_HOME` unset, non-executable, or inconsistent with resolved command locations.
- Package manager missing, insufficient install privileges, or install command failed.
- Full JDK 21 still cannot be confirmed after installation.
- Current platform is outside verified install paths.

A failure report must include at least: platform, detected package manager, install command executed, `java`/`javac` versions, `JAVA_HOME`, failure reason, and suggested manual next step. Output must contain no tokens, passwords, private keys, or full sensitive environment variables.

## 6. Completion Evidence

Record preflight evidence at completion in this structure:

```text
JDK preflight: PASS | FAIL
OS/package manager: <platform and manager>
java: <version and resolved path>
javac: <version and resolved path>
JAVA_HOME: <redacted or resolved path>
installation: <already present | installed | blocked>
next step: <continue | stop with manual action>
```
