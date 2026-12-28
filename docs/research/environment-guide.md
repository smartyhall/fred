# Fred research environment guide

Status: established by FRED-000 from base revision
`0b8434c57740a13144fe1372a2dd06f1b74bbcc5` on branch
`research/fred-000-environment`.

This guide is portable. It does not contain host-specific paths, credentials,
private evidence, or downloaded binaries. Host-specific qualification records
stay outside the repository.

## 1. Scope and rules

Use this guide for local Fred research work, including FRED-001 and FRED-002.
Follow `AGENTS.md` for research method, resource policy, evidence handling, and
independent review.

- Keep `research/test-baseline` and the upstream-tracking `next` branch intact.
- Work on an assignment branch in a separate Git worktree outside the primary
  checkout.
- Do not disable dependency verification, weaken tests, or merge your own work.
- Keep the system-wide Java default unchanged.
- Preserve raw evidence privately outside the repository.

## 2. Prerequisites

Required tools are listed in `environment-manifest.json`. Check the current host
without changing it:

```sh
bash docs/research/check-environment.sh
```

Add `--with-gradle` to also run the Gradle wrapper version check.

| Tool | Requirement |
| --- | --- |
| Git | 2.x with worktree support |
| GitHub CLI (`gh`) | Authenticated to `github.com` with repository access |
| JDK 17 | Required for the research baseline. Eclipse Temurin is recommended |
| Gradle | Repository wrapper only (`8.14.5`); do not install system Gradle |
| Python 3 | For JSON, XML, checksum, and report helper tasks |
| curl | HTTP client for repository and artifact checks |
| jq | JSON inspection |
| OpenSSL, GnuPG, SHA-256 utility | Cryptography and download verification |
| unzip, ZIP creator (`zip` or `7z`), tar, gzip | Archive inspection and creation |
| Bash and ripgrep (`rg`) | Shell and source search |

Qualify the JDK 17 tools `java`, `javac`, `javap`, `jar`, `javadoc`, `jdeps`,
`jcmd`, `jstack`, and `jshell`. Java Flight Recorder (`jfr`) is included in
JDK 17 and JDK 21.

Fred compiles with source and target compatibility `1.8`, but the research CI
baseline runs on Java 17. Keep a newer JDK, if present, as a secondary runtime
for compatibility work. Do not make it the default for Fred commands.

Optional tools evaluated during FRED-000 are deferred until an assignment needs
them:

- Wireshark/TShark: useful for protocol capture, but capture setup can require
  administrator privileges and a packet-capture driver.
- Graphviz: useful for architecture diagrams.
- SQLite CLI: not used by the current build or test suite.
- `xmllint`/`xsltproc`: Python and JDK XML APIs cover current inspection needs.
- Extra documentation generators: JDK `javadoc` is available.

## 3. Environment setup

### Java 17

Point `JAVA17_HOME` at the JDK 17 installation and select it per shell. Do not
change the system-wide Java default.

Git Bash or POSIX shell:

```sh
export JAVA_HOME="${JAVA17_HOME:?Set JAVA17_HOME to the JDK 17 directory}"
"$JAVA_HOME/bin/java" -version
./gradlew --no-daemon --console=plain --version
```

Windows `cmd.exe` or PowerShell:

```bat
set "JAVA_HOME=%JAVA17_HOME%"
.\gradlew.bat --no-daemon --console=plain --version
```

Use `.\gradlew.bat` from `cmd.exe`/PowerShell. Some Windows hosts set
`NoDefaultCurrentDirectoryInExePath=1`, so a bare `gradlew.bat` is not found.
In Git Bash, `./gradlew` works and is used in the commands below.

If `JAVA17_HOME` is not inherited by a new shell, set it explicitly for that
shell. The host-specific qualification report records the installed JDK 17
location for this workstation.

### Repository line endings

Tests in `M3UFilterTest` and `PebbleUtilsTest` assert LF-only output. A CRLF
checkout adds two false failures on Windows.

Set this repository-local option:

```sh
git config --local core.autocrlf false
```

Verify the checkout:

```sh
git ls-files --eol test/freenet/client/filter/M3UFilterTest.java \
  test/freenet/clients/http/templates/pebble-utils-test-simple.html
```

Both files must show `i/lf` and `w/lf`. If a clean worktree still has CRLF, do
not discard work: preserve or commit changes first, then recreate that worktree
after `core.autocrlf=false` is set. New worktrees inherit the repository-local
setting.

### GitHub access

Verify authentication without printing the token:

```sh
gh auth status
gh repo view smartyhall/fred --json nameWithOwner,viewerPermission
```

The credential helper uses the operating-system keyring. Never paste tokens into
files, logs, or reports.

### Shared Gradle cache

`GRADLE_USER_HOME` is normally unset, so Gradle uses the user-level `~/.gradle`
cache (about 215 MB after the baseline build). Sharing this cache across
worktrees is safe: Gradle locks and validates artifacts, including strict
dependency verification. Build output and project cache remain inside each
worktree (`build/` and `.gradle/`).

Use `--no-daemon` for reproducible runs. Avoid more than two heavy concurrent
Gradle builds on an 8 GB host; focused concurrent builds are safe.

## 4. Workspace layout

Keep research artifacts outside the primary repository. Use a private research
root, for example `$FRED_RESEARCH_ROOT`:

```text
$FRED_RESEARCH_ROOT/
  worktrees/        Independent Git worktrees, one per assignment
  evidence/<ID>/    Raw logs, test XML/HTML, command records, downloaded CI evidence
  tmp/              Temporary files
  artifacts/        Copied build or report artifacts for handoff
  reports/<ID>/     Host-specific qualification and handoff reports
```

Never place worktrees, private evidence, logs, or downloaded binaries inside the
repository.

## 5. Worktree workflow

Run these commands from the primary checkout. Verify the assigned base SHA
before creating a worktree. Replace the branch names if the assignment specifies
different ones.

```sh
git fetch origin
git rev-parse origin/research/test-baseline
# Confirm the printed SHA matches the assignment's expected base revision.
```

Create independent worktrees for the planned assignments:

```sh
git worktree add -b research/fred-001-dependency-verification \
  "$FRED_RESEARCH_ROOT/worktrees/FRED-001" origin/research/test-baseline

git worktree add -b research/fred-002-mockito-dnsrequester \
  "$FRED_RESEARCH_ROOT/worktrees/FRED-002" origin/research/test-baseline
```

Do not start FRED-001 or FRED-002 until their assignments are issued. The
commands above are the prepared procedure.

Rules for each worktree:

1. Use a unique branch and a unique worktree directory.
2. Keep separate working files and separate `build/` directories.
3. Verify the branch, base SHA, and LF line endings before running tests.
4. Put run evidence in `evidence/<ID>/<run>/`; never overwrite an earlier run.
5. Do not edit files owned by another active worktree.
6. After handoff, remove the worktree only when its work is preserved and the
   integrator authorizes cleanup:

```sh
git worktree list
git worktree remove "$FRED_RESEARCH_ROOT/worktrees/FRED-001"
```

Use `--force` only when the worktree is clean or its untracked evidence has been
copied elsewhere. Delete branches only after integration or explicit approval.

## 6. Build and test commands

Run from the selected worktree with `JAVA_HOME` set to JDK 17.

Wrapper and Java check:

```sh
./gradlew --no-daemon --console=plain --version
```

Strict compile of production and test sources:

```sh
./gradlew --no-daemon --console=plain --dependency-verification=strict \
  compileJava compileTestJava
```

Expected result: success. Dependency verification is strict by default when
`gradle/verification-metadata.xml` is present; the explicit flag documents the
requirement.

Focused passing test:

```sh
./gradlew --no-daemon --console=plain test --tests 'freenet.crypt.HashTest'
```

Focused known-failing test:

```sh
./gradlew --no-daemon --console=plain test --tests 'freenet.node.DNSRequesterTest'
```

Expected baseline result: 16 tests run, 14 failures. Do not fix this in an
environment assignment.

Full existing suite:

```sh
./gradlew --no-daemon --console=plain test
```

Expected baseline result at the FRED-000 base revision:

- 170 test classes, 1,401 tests, 14 failures, 0 errors, 0 skipped.
- All 14 failures are in `freenet.node.DNSRequesterTest`.
- The command exits non-zero because those failures are expected.
- Reports are written to `build/reports/tests/test/index.html` and
  `build/test-results/test/TEST-*.xml`.

Preserve reports after a run because the next test run replaces them.

Windows `cmd.exe`/PowerShell equivalents use `.\gradlew.bat` with the same
arguments.

## 7. Known baseline failures and limitations

### DNSRequesterTest failures

Eleven failures are Mockito setup failures
(`MockitoException` -> `IllegalStateException` -> `IllegalAccessException`).
Three are assertion failures caused by the failed mocks. Fred uses Mockito
2.28.2 with Byte Buddy 1.9.10, which is not compatible with Java 17 reflection
rules. This is a known repository dependency issue, reserved for FRED-002.

### CRLF-only test failures

A CRLF checkout adds two failures:

- `M3UFilterTest.testSuiteTest`
- `PebbleUtilsTest.addChildAddsCorrectlyEvaluatedSimpleTemplateToHtmlNode`

They disappear with an LF checkout. Treat them as environment problems, not
baseline failures.

### Coverage verification failure

The research workflow applies a temporary Gradle init script with JaCoCo
0.8.13. At the FRED-000 base revision, `test` fails before executing tests with
strict dependency verification for four artifacts:

- `org.jacoco.agent-0.8.13.jar`
- `org.jacoco.agent-0.8.13.pom`
- `org.jacoco.build-0.8.13.pom`
- `ow2-1.5.1.pom` (`org.ow2:ow2:1.5.1`)

`jacocoTestReport` exits successfully but is skipped and produces no valid
coverage data. Do not disable verification. FRED-001 owns dependency
verification and coverage infrastructure.

### Jakarta Activation verification observation

CI run 3 (`52338046924`) rejected `jakarta.activation-api-2.1.4.jar` and its POM
during `compileTestJava` on the plain job. At the same base revision, local
strict compilation passed, and the checked-in metadata contains matching
SHA-256 values for both files. The CI failure was not reproduced locally. Its
exact cause remains unresolved; treat it as a runner-specific verification
condition and investigate it in FRED-001 without weakening verification.

### Deferred optional tooling

Wireshark/TShark, Graphviz, SQLite CLI, and XML command-line utilities are not
installed. They are not required for the baseline build or tests. Install them
only when an assignment needs them.

## 8. Evidence and artifact management

For each run, create a private directory such as `evidence/FRED-001/run-001/`.
Store:

- Exact command, Java/Gradle versions, start/end time, duration, and exit status.
- Full stdout/stderr log.
- `build/test-results/test/` XML and `build/reports/tests/test/` HTML copied
  before the next run.
- Coverage reports, if any, under `build/reports/jacoco/`.
- A short notes file describing environment deviations or interruptions.

Do not commit raw logs, host-specific paths, downloaded binaries, credentials,
or private reports. Commit only portable documentation, source, tests, and
required build metadata on the assignment branch. Do not commit `build/`,
`.gradle/`, or test output directories.

## 9. Session start checklist

1. `cd` to the primary checkout or assignment worktree.
2. Read `AGENTS.md` and the assignment.
3. Confirm branch, base SHA, remotes, and clean working state:
   `git status --short --branch`, `git rev-parse HEAD`.
4. Select JDK 17 for this shell:
   `export JAVA_HOME="${JAVA17_HOME:?}"`.
5. Confirm LF checkout:
   `git ls-files --eol test/freenet/client/filter/M3UFilterTest.java`.
6. Run `bash docs/research/check-environment.sh` (add `--with-gradle` to test the
   wrapper). From a worktree that does not yet contain this guide, run the script
   from the primary checkout or pass its path.
7. Verify GitHub access with `gh auth status`.
8. Create a unique evidence directory before building or testing.
9. Report exact commands, exit statuses, durations, test counts, and limitations.
10. Stop at handoff. Do not self-approve or merge.
