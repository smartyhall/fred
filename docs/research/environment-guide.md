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
Use `--repo-root DIR` to validate a different Git worktree; see Section 5.
The checker validates all five LF-sensitive fixtures (four M3U fixtures and the
Pebble template) by byte-level inspection with Python 3. It reports PASS only
when every fixture is present, readable, and free of carriage-return bytes.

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
change the system-wide Java default. Use the syntax for your shell.

Git Bash or POSIX shell:

```sh
export JAVA_HOME="${JAVA17_HOME:?Set JAVA17_HOME to the JDK 17 directory}"
"$JAVA_HOME/bin/java" -version
./gradlew --no-daemon --console=plain --version
```

Windows Command Prompt (`cmd.exe`):

```bat
set "JAVA_HOME=%JAVA17_HOME%"
"%JAVA_HOME%\bin\java" -version
.\gradlew.bat --no-daemon --console=plain --version
```

Windows PowerShell:

```powershell
$env:JAVA_HOME = $env:JAVA17_HOME
& "$env:JAVA_HOME\bin\java" -version
.\gradlew.bat --no-daemon --console=plain --version
```

Use `.\gradlew.bat` from `cmd.exe`/PowerShell. Some Windows hosts set
`NoDefaultCurrentDirectoryInExePath=1`, so a bare `gradlew.bat` is not found.
In Git Bash, `./gradlew` works and is used in the commands below.

Explicit `JAVA17_HOME` and `FRED_JAVA17_HOME` values are validated when set:

- A missing directory, a directory without `bin/java`, and a JDK with a major
  version other than 17 each produce a clear `WARN` diagnostic.
- Automatic discovery continues after an invalid explicit value. It checks
  `JAVA_HOME`, `java` on `PATH`, and standard install directories such as
  `$HOME/tools/jdk-17*` and `/usr/lib/jvm/*17*`.
- Successful validation of an explicit variable is reported separately from
  successful automatic discovery. A fallback discovery does not hide the
  invalid explicit value.
- If no usable JDK 17 exists, the check fails with exit status 1.
- The `JAVA_HOME` correction message uses the verified JDK 17 path. It never
  recommends an invalid `JAVA17_HOME` value. For `cmd.exe` and PowerShell, use
  the commands above.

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

The environment checker validates all five LF-sensitive fixtures by byte-level
inspection: `test/freenet/client/filter/m3u/safe.m3u`,
`test/freenet/client/filter/m3u/safe_madesafe.m3u`,
`test/freenet/client/filter/m3u/unsafe.m3u`,
`test/freenet/client/filter/m3u/unsafe_madesafe.m3u`, and
`test/freenet/clients/http/templates/pebble-utils-test-simple.html`. It fails on
CRLF, mixed LF and CRLF, unexpected carriage-return bytes, and missing or
unreadable fixtures. The checker only reads these files.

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

### Checking another worktree

Run the checker from the primary checkout with `--repo-root` to validate an
assignment worktree that does not contain the checker. Without `--repo-root`,
the script validates the repository that contains the script, not the caller's
current directory.

```sh
bash docs/research/check-environment.sh \
  --repo-root "$FRED_RESEARCH_ROOT/worktrees/FRED-001"
```

Add `--with-gradle` to include the wrapper check. Do not run the script from the
primary checkout and assume it validates a different worktree. If a worktree
already contains `docs/research/check-environment.sh`, running that copy
validates that worktree.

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

Coverage-enabled run (research-only JaCoCo `0.8.13`, XML and HTML, no
exclusions):

```sh
./gradlew --no-daemon --console=plain --dependency-verification=strict \
  -I docs/research/fred-001-build-integrity/coverage.gradle test
bash docs/research/fred-001-build-integrity/generate-coverage-report.sh
```

Expected coverage-mode result matches the plain suite: 170 test classes, 1,401
tests, 14 failures, 0 errors, 0 skipped. Report generation uses existing
`build/jacoco/test.exec` and writes XML/HTML under `build/reports/jacoco/test/`.
If execution data is missing or empty, the script writes
`COVERAGE_STATUS=NO_VALID_EXECUTION_DATA` and exits 2; it does not report zero
coverage. The report is partial because 14 known `DNSRequesterTest` failures
remain (FRED-002).

## 7. Known baseline findings and limitations

Findings recorded by FRED-000 use IDs `FRED-000-F001` to `FRED-000-F005`.
Each finding separates **observed** evidence from a **suspected** cause. An
unconfirmed cause is not a fact. FRED-001 dispositions are recorded in
`docs/research/fred-001-build-integrity/report.md`.

### FRED-000-F001 — Windows newline sensitivity

**Status:** Root cause not fixed in the repository. The LF workaround is
verified. The FRED-000R checker detects CRLF, mixed line endings, and
unexpected CR bytes in all five fixtures, but that detection does not fix the
repository-wide issue. Repository-level line-ending remediation is reserved for
FRED-003. Do not modify tests, production code, or `.gitattributes` in an
environment assignment.

**Observed:** With a CRLF working tree, the full suite has 16 failures. Two are
newline failures that do not occur with an LF checkout:

1. `freenet.client.filter.M3UFilterTest.testSuiteTest`
   - Test source: `test/freenet/client/filter/M3UFilterTest.java` (comparison
     at line 42, `ComparisonFailure`).
   - Fixtures: `test/freenet/client/filter/m3u/safe.m3u`,
     `test/freenet/client/filter/m3u/safe_madesafe.m3u`,
     `test/freenet/client/filter/m3u/unsafe.m3u`, and
     `test/freenet/client/filter/m3u/unsafe_madesafe.m3u`.
   - Observed line endings: the filter output uses LF (`\n`), while the
     expected fixture loaded from the CRLF checkout uses CRLF (`\r\n`).
   - Expected line endings: LF (`\n`) in the fixtures and in the filtered
     output.

2. `freenet.clients.http.utils.PebbleUtilsTest.addChildAddsCorrectlyEvaluatedSimpleTemplateToHtmlNode`
   - Test source: `test/freenet/clients/http/utils/PebbleUtilsTest.java`
     (assertion at line 21).
   - Fixture: `test/freenet/clients/http/templates/pebble-utils-test-simple.html`.
   - Observed line endings: rendered output is `Test!\r\n` (CRLF).
   - Expected line endings: the assertion expects `Test!\n` (LF). The
     template file is stored in Git with LF.

After setting repository-local `core.autocrlf=false` and using an LF working
tree, both tests pass. `git ls-files --eol` reports `i/lf w/lf` for both test
sources and both fixtures. The full suite then shows only the 14
`DNSRequesterTest` failures described in `FRED-000-F005`.

**Suspected cause:** On a checkout with newline conversion enabled, LF blobs are
written as CRLF in the working tree. The tests compare LF literals or LF filter
output against file content read from the working tree. The repository has no
`.gitattributes` rule to force LF. The exact conversion path is suspected, not
proven; the newline content difference itself is observed.

**Reproduction:** Use a CRLF working tree (for example, a checkout with
`core.autocrlf=true`), then run:

```sh
git config --local core.autocrlf false
./gradlew --no-daemon --console=plain test \
  --tests 'freenet.client.filter.M3UFilterTest' \
  --tests 'freenet.clients.http.utils.PebbleUtilsTest'
```

**Workaround:** Set `core.autocrlf=false` at repository scope before creating
worktrees, and confirm `i/lf w/lf` line endings. If a worktree still has CRLF,
preserve or commit its changes first, then recreate it. The underlying
repository issue remains unresolved until a later assignment adds line-ending
enforcement or normalizes input in tests.

### FRED-000-F002 — Gradle distribution checksum verification

**Observed:** `gradle/wrapper/gradle-wrapper.properties` sets
`distributionUrl` for Gradle `8.14.5` and `validateDistributionUrl=true`, but it
has no `distributionSha256Sum` entry. This contradicts `README.md`, which states
that checksum verification of the downloaded Gradle archive is configured.

Two different checks must not be confused:

- **Wrapper JAR file identity:** the checked-in
  `gradle/wrapper/gradle-wrapper.jar` has its SHA-256 recorded in
  `environment-manifest.json` (`7d3a4ac4de1c32b59bc6a4eb8ecb8e612ccd0cf1ae1e99f66902da64df296172`).
  This identifies the repository file. It does not authenticate the Gradle
distribution download.
- **Gradle distribution checksum verification:** the wrapper does not check the
  SHA-256 of the downloaded `gradle-8.14.5-bin.zip` because
  `distributionSha256Sum` is absent. `validateDistributionUrl=true` only checks
  the download URL.

The wrapper download and `--version` succeeded. The published SHA-256 for the
Gradle 8.14.5 binary distribution is
`6f74b601422d6d6fc4e1f9a1ab6522f642c2fdcbc15ae33ebd30ba3d7198e854`
(configured as `distributionSha256Sum` in FRED-001).

**Status:** Remediated in FRED-001. `distributionSha256Sum` contains the
authoritative checksum, README links target 8.14.5, and wrong-checksum
rejection was verified in an isolated wrapper home. See
`docs/research/fred-001-build-integrity/report.md`.

### FRED-000-F003 — Jakarta Activation dependency verification

**Observed:** In GitHub Actions run 3 (`52338046924`), the plain `test-baseline`
job rejected `jakarta.activation-api-2.1.4.jar` and
`jakarta.activation-api-2.1.4.pom` during `compileTestJava`, with strict
dependency verification active. At the same base revision, local strict
compilation (`--dependency-verification=strict compileJava compileTestJava`)
passed. The checked-in dependency verification metadata contains SHA-256 values
that match the downloaded JAR and POM. The CI failure was not reproduced
locally.

**Suspected cause:** A runner-specific verification condition, such as a
difference in repository resolution or artifact metadata on the CI runner. This
cause is unconfirmed.

**Status:** Mitigated in FRED-001. The checked-in keyring was missing the
trusted signing key used by Jakarta Activation and EE4J; verified public keys
were added. The historical CI failure was not exactly reproduced. Strict
dependency verification remains enabled. See
`docs/research/fred-001-build-integrity/report.md`.

### FRED-000-F004 — JaCoCo dependency verification blocks coverage

**Observed:** The research workflow applies a temporary Gradle init script with
JaCoCo `0.8.13`. At the FRED-000 base revision, `test` fails before tests run
because strict dependency verification rejects four artifacts:

- `org.jacoco.agent-0.8.13.jar`
- `org.jacoco.agent-0.8.13.pom`
- `org.jacoco.build-0.8.13.pom`
- `ow2-1.5.1.pom` (`org.ow2:ow2:1.5.1`)

`jacocoTestReport` exits successfully but is skipped and produces no valid
coverage data. No line or branch coverage measurement exists for this baseline.

**Status:** Remediated in FRED-001. Scoped trusted keys and SHA-256 entries for
JaCoCo 0.8.13, OW2, and ASM 9.8 are checked in; coverage XML and HTML are
generated under strict verification without exclusions. See
`docs/research/fred-001-build-integrity/report.md`.

### FRED-000-F005 — DNSRequesterTest baseline failures

**Observed:** The full existing test suite at the base revision reports:

- 170 test classes and 1,401 tests.
- 14 failures, 0 errors, 0 skipped.
- All 14 failures are in `freenet.node.DNSRequesterTest`.
- 11 failures are Mockito setup failures with the chain
  `MockitoException` -> `IllegalStateException` -> `IllegalAccessException`.
- 3 failures are assertion failures caused by the failed mocks.

A focused run of `DNSRequesterTest` reports 16 tests and 14 failures.

**Suspected cause:** Mockito 2.28.2 with Byte Buddy 1.9.10 is not compatible
with Java 17 reflection rules. The dependency versions and failure chain are
observed; the exact internal cause is suspected.

**Status:** Reserve root-cause investigation and remediation for FRED-002. Do
not fix this in an environment assignment.

### FRED-000Q follow-up findings

Independent qualification of FRED-000 recorded four findings. Their
dispositions are:

- **FRED-000Q-F001 — CRLF fixture detection false negative:** remediated in
  FRED-000R. The checker now inspects all five LF-sensitive fixtures at byte
  level with Python 3 and fails on CRLF, mixed line endings, lone CR bytes, or
  missing/unreadable fixtures. The repository-wide issue `FRED-000-F001`
  remains open and is reserved for FRED-003.
- **FRED-000Q-F002 — invalid `JAVA17_HOME` silently ignored:** remediated in
  FRED-000R. Explicit `JAVA17_HOME` and `FRED_JAVA17_HOME` values are validated
  and diagnosed. Automatic discovery is preserved as a documented fallback,
  and the `JAVA_HOME` correction message uses the verified JDK 17 path.
- **FRED-000Q-F003 — baseline workflow does not trigger on pull requests:**
  remediated in FRED-001. The workflow triggers on pull requests targeting
  `research/test-baseline` and keeps push and manual dispatch.
- **FRED-000Q-F004 — outdated Gradle documentation links:** remediated in
  FRED-001. README links target Gradle 8.14.5.

### Deferred optional tooling

Wireshark/TShark, Graphviz, SQLite CLI, and XML command-line utilities are not
installed. They are not required for the baseline build or tests. Install them
only when an assignment needs them. JDK `javadoc` is a required qualified JDK
17 tool; extra documentation generators are deferred.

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
   wrapper). From a worktree that does not yet contain the checker, run the
   primary checkout's script with `--repo-root "$(git rev-parse --show-toplevel)"`;
   running the primary script without `--repo-root` validates the primary
   checkout instead.
7. Verify GitHub access with `gh auth status`.
8. Create a unique evidence directory before building or testing.
9. Report exact commands, exit statuses, durations, test counts, and limitations.
10. Stop at handoff. Do not self-approve or merge.
