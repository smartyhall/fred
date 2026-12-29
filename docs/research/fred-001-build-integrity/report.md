# FRED-001 — Build integrity and coverage baseline report

**Campaign:** FRED-001  
**Repository:** `smartyhall/fred`  
**Base revision:** `c785aa1799828984ad377f3895d9d1719175a90f` (`origin/research/test-baseline` after PR #1)  
**Producer branch:** `research/fred-001-dependency-verification`  
**Producer status:** implementation and local verification complete; draft PR #2 (`https://github.com/smartyhall/fred/pull/2`) open against `research/test-baseline`; implementation commit `035581cf998045f80fca30a1b12555efe8790667`; live PR CI run `https://github.com/smartyhall/fred/actions/runs/52439479737` observed (overall failure from 14 expected baseline test failures; coverage report and artifact upload succeeded). The final branch head commit after this CI record is recorded in the handoff.  
**Disposition:** producer disposition only. Independent qualification is FRED-001Q and must not treat this report, findings, or acceptance matrix as independent approval.

## 1. Scope and constraints

FRED-001 establishes a reproducible, verifiable Java 17 build, strict dependency verification, and a measured JaCoCo coverage baseline for Fred characterization.

Constraints preserved:

- No production Java changes.
- No changes to existing Java tests or assertions.
- No remediation of `DNSRequesterTest` failures (FRED-002).
- No repository-wide line-ending remediation (FRED-003).
- No changes to `next`, upstream refs, system Java default, or other worktrees.
- Strict Gradle dependency verification kept enabled. No blanket trusted-artifact rules, no disabled signature checks, and no lenient mode.
- `.github/workflows/package.yml` unchanged.
- Raw logs, binaries, generated coverage HTML, private host paths, and credentials are not committed.
- No self-approval or merge.

## 2. Environment and model

- **Agent:** Freebuff desktop coding agent. The underlying model/provider identity was not available for independent verification in this session.
- **Host OS:** Microsoft Windows 10 Pro, version 10.0.19045.
- **Shell:** Git Bash (POSIX syntax).
- **JDK selected for this shell:** Eclipse Temurin `17.0.21.1+2` (`java version "17.0.21.1" 2026-11-17`). System default Java remained JDK 21 and was not changed.
- **Gradle:** wrapper only, Gradle `8.14.5`.
- **Git configuration:** repository-local `core.autocrlf=false`; changed files use LF.
- **Host resources:** 8 GB physical memory, 6 logical processors, about 94 GB free disk on drive C at the time of measurement. No Gradle daemon was used (`--no-daemon`).
- **Environment check:** `bash docs/research/check-environment.sh --with-gradle` passed with 0 failures and 0 warnings at the FRED-000 check, and the environment was rechecked for this worktree with Gradle 8.14.5.
- **Reference revisions observed:** `origin/research/test-baseline` = `c785aa1799828984ad377f3895d9d1719175a90f`; `origin/next` = `upstream/next` = `e47748d92d7df69c50d78e0bf111be05e720bb0e` (unchanged).
- **Remote/account:** GitHub CLI authenticated as `smartyhall`.

Resource constraints affected timing: full suite runs took under 3 minutes with warm dependency caches; cold-cache compile took about 4 minutes; JaCoCo report generation took about 2 minutes. The workflow uses separate test and report timeouts to account for this.

## 3. Baseline observations and original finding dispositions

### FRED-000-F002 — Gradle distribution checksum verification

**Observed at base:** `gradle/wrapper/gradle-wrapper.properties` set Gradle `8.14.5` and `validateDistributionUrl=true`, but had no `distributionSha256Sum`. README claimed checksum verification was configured. Wrapper JAR identity (`7d3a4ac4de1c32b59bc6a4eb8ecb8e612ccd0cf1ae1e99f66902da64df296172`) is separate from distribution archive verification.

**Evidence:** The authoritative checksum from `https://services.gradle.org/distributions/gradle-8.14.5-bin.zip.sha256` is:

`6f74b601422d6d6fc4e1f9a1ab6522f642c2fdcbc15ae33ebd30ba3d7198e854`

An independently downloaded `gradle-8.14.5-bin.zip` was 138,068,841 bytes and had the same SHA-256.

**Disposition:** remediated. Added `distributionSha256Sum` to the wrapper properties. In isolated fresh wrapper homes, the correct checksum downloaded and unpacked Gradle 8.14.5 (exit 0, `.ok` marker present), while an all-zero checksum failed before use with `Verification of Gradle distribution failed!` (exit 1, no `.ok` marker).

### FRED-000Q-F004 — Documentation Gradle version

**Observed:** README Gradle documentation links used `8.14.3` while the wrapper uses `8.14.5`. Both 8.14.5 documentation URLs returned HTTP 200.

**Disposition:** remediated. All three README documentation links now target `8.14.5`.

### FRED-000-F003 — Jakarta Activation dependency verification

**Observed:** Historical CI run `52338046924` on base `0b8434c577` rejected `jakarta.activation-api-2.1.4.jar` and `.pom` during `compileTestJava` under strict verification. The latest pre-change CI run `52429050279` at `c785aa17` compiled and ran the full suite in the plain job (1,401 tests, 14 failures), while the coverage job failed on JaCoCo verification. A local strict compile with a fresh `GRADLE_USER_HOME` at `c785aa17` exited 0 in 4m17s.

**Artifact checks:**

- Downloaded JAR and POM SHA-256 values match checked-in metadata.
- PGP signatures on both files are GOOD with signing subkey `6DD3B8C64EF75253BEB2C53AD908A43FB7EC07AC` (primary `CAE38BC93D90B852D88465DD3A1959EEF8726006`, UID `Eclipse Project for JAF <jaf-dev@eclipse.org>`).
- The base checked-in keyring had 23 primary keys and did not contain this key. Fresh-cache Gradle builds had to retrieve it from a keyserver.

**Root cause assessment:** The missing keyring entry is observed, and fresh-cache key retrieval is a credible contributor to the historical failure on a clean CI cache. The historical run failure was not reproduced. Claiming a definitive root cause would overstate the evidence. The remediation removes the key-server dependency for this key.

**Disposition:** mitigated; root cause not conclusively reproduced. Added the verified public key to both keyring files. No artifact checksum was weakened or changed for Jakarta Activation.

### FRED-000-F004 — JaCoCo dependency verification blocks coverage

**Observed:** At `c785aa17`, the coverage mode failed with four verification errors:

- `org.jacoco.agent-0.8.13.jar`
- `org.jacoco.agent-0.8.13.pom`
- `org.jacoco.build-0.8.13.pom`
- `ow2-1.5.1.pom`

`jacocoTestReport` was skipped by the earlier workflow, so no valid coverage existed.

**Additional scope found:** Resolving and running the report also requires ASM 9.8 artifacts and a trusted key for `org.ow2`. The final provenance set has 17 artifacts:

- 9 JaCoCo 0.8.13 artifacts (`agent` jar/pom, `ant` jar/pom, `build` pom, `core` jar/pom, `report` jar/pom)
- 1 OW2 parent POM (`org.ow2:ow2:1.5.1`)
- 7 ASM 9.8 artifacts (`asm-bom` pom, `asm` jar/pom, `asm-commons` jar/pom, `asm-tree` jar/pom)

**Provenance:**

- All downloaded artifacts matched Maven Central SHA-1 files.
- All JaCoCo `.asc` signatures are GOOD with key `CB43338E060CF9FA` (`Evgeny Mandrikov (CODE SIGNING KEY)`, fingerprint `A413F67D71BEEC23ADD0CE0ACB43338E060CF9FA`).
- All four JaCoCo jars matched hashes inside the official `jacoco-0.8.13.zip`; its SHA-256 matched the checksum published by jacoco.org (`96586427ed734138ca4867ca2ceeb70c27e856a113638ea41709ec0734147c60`).
- `ow2-1.5.1.pom` signature is GOOD with key `991EFB94DB91127D` (`Antoine Mottier <gpg@mottier.xyz>`, fingerprint `10F3C7A02ECA55E502BADCF3991EFB94DB91127D`).
- ASM 9.8 signatures use existing trusted key `5F69AD087600B22C` (fingerprint `A5BD02B93E7A40482EB1D66A5F69AD087600B22C`, already scoped to `org.ow2.asm`). Gradle strict verification accepted them.

**Disposition:** remediated. Added scoped trusted keys for `org.jacoco` and `org.ow2`, added the verified public keys, and added exact SHA-256 entries with `origin="manually checked"` for all 17 artifacts. Full detail is in `dependency-provenance.tsv`.

### FRED-000Q-F003 — Baseline workflow does not run on pull requests

**Disposition:** remediated. See section 7.

### FRED-000-F005 — `DNSRequesterTest` failures

**Disposition:** preserved and assigned to FRED-002. Both plain and coverage full-suite runs report 170 test classes, 1,401 tests, 14 failures, 0 errors, and 0 skipped. All failures are in `freenet.node.DNSRequesterTest`: 11 Mockito setup failures and 3 assertion failures. No attempt was made to fix them.

## 4. Changes made

Implementation files changed:

1. `gradle/wrapper/gradle-wrapper.properties` — added `distributionSha256Sum`.
2. `gradle/verification-metadata.xml` — added scoped trusted keys for `org.jacoco` and `org.ow2`; added SHA-256 entries for 17 artifacts with `origin="manually checked"`.
3. `gradle/verification-keyring.keys` and `gradle/verification-keyring.gpg` — added four verified public keys (JAF, EE4J, JaCoCo, OW2), total 27 primary keys; excluded the ignored/unneeded `BB2914C1FA0811C3` key from the export. `.keys` stays LF-only.
4. `README.md` — Gradle documentation links changed from 8.14.3 to 8.14.5.
5. `.github/workflows/test-baseline.yml` — added pull-request trigger, explicit strict verification, checked-in coverage init script, separate report step, expanded artifacts and retention, unchanged read-only permissions.
6. `docs/research/fred-001-build-integrity/coverage.gradle` — research-only JaCoCo 0.8.13 init script with XML and HTML reports and no exclusions.
7. `docs/research/fred-001-build-integrity/generate-coverage-report.sh` — executable report script. Requires non-empty `build/jacoco/test.exec`; runs `jacocoTestReport -x test` under strict verification; writes `build/coverage-status.txt`; exits 2 with `NO_VALID_EXECUTION_DATA` instead of reporting zero coverage.
8. `docs/research/fred-001-build-integrity/` deliverables — this report, `findings.json`, `acceptance-matrix.tsv`, `dependency-provenance.tsv`, `coverage-baseline.json`.
9. `docs/research/environment-guide.md` and `docs/research/environment-manifest.json` — updated file hashes, coverage commands, and finding dispositions.

No production Java, test Java, test fixtures, `build.gradle`, `settings.gradle`, `.github/workflows/package.yml`, or `next` refs were changed.

## 5. Dependency verification and controls

Strict verification stayed enabled throughout:

- Metadata keeps signature and metadata verification enabled.
- Build commands pass `--dependency-verification=strict`.
- Trusted keys are scoped by group: `org.jacoco` and `org.ow2` were added; ASM remains under existing `org.ow2.asm`; no broad or global trusted key was added.
- Only verified public keys were added to the keyring. No artifact rule was loosened and no existing checksum was removed.

Controls executed:

| Control | Result | Evidence |
| --- | --- | --- |
| Wrapper good checksum | PASS, exit 0 | Fresh wrapper home downloaded and unpacked Gradle 8.14.5; `.ok` marker present |
| Wrapper bad checksum | PASS, exit 1 | All-zero checksum rejected before distribution use with `Verification of Gradle distribution failed!`; no `.ok` marker |
| Tampered cached artifact | PASS, exit 1 | Disposable cache copy with appended bytes in `pebble-3.1.5.jar` failed strict verification; one artifact failed |
| Strict compile | PASS, exit 0 | `compileJava compileTestJava` with strict verification |
| Cold-cache compile | PASS, exit 0 | Fresh `GRADLE_USER_HOME` at base; 4m17s including wrapper download and dependency verification |
| Post-change fresh-home focused coverage run | PASS, exit 0 | Fresh `GRADLE_USER_HOME`; 2m29s; downloaded wrapper and resolved/verified test and JaCoCo dependencies; compile tasks were up-to-date from the previous local build |

The tampered-cache control used a copy of the Gradle user home. The shared cache was not modified.

## 6. Coverage baseline

### Commands and outcomes

Plain full suite:

```sh
./gradlew --no-daemon --console=plain --dependency-verification=strict test
```

- Exit status 1 (expected failures).
- 170 test classes, 1,401 tests, 14 failures, 0 errors, 0 skipped.
- Duration: 2m44s.
- Failed test cases: all 14 are in `freenet.node.DNSRequesterTest`.

Coverage full suite:

```sh
./gradlew --no-daemon --console=plain --dependency-verification=strict \
  -I docs/research/fred-001-build-integrity/coverage.gradle test
```

- Exit status 1 (same expected failures).
- 170 test classes, 1,401 tests, 14 failures, 0 errors, 0 skipped.
- Duration: 2m51s.
- Failed test cases are identical to the plain run.
- Execution data: `build/jacoco/test.exec`, 217,026 bytes.
- JaCoCo session: `DeskMate-10-1-d2f7d7f3`, start epoch ms `1798511746560`, dump epoch ms `1798511883484`.

Report generation:

```sh
bash docs/research/fred-001-build-integrity/generate-coverage-report.sh
```

- Exit status 0.
- Status: `COVERAGE_STATUS=REPORT_GENERATED`.
- Duration: 2m03s for the first Gradle report task; a full-data verification rerun of the script took 3m03s. Both exited 0.
- XML: `build/reports/jacoco/test/jacocoTestReport.xml`, 10,430,690 bytes, complete.
- HTML: `build/reports/jacoco/test/html/index.html`.
- Missing-execution-data negative check: isolated script run with no `test.exec` exited 2 with `COVERAGE_STATUS=NO_VALID_EXECUTION_DATA`; it did not report zero coverage.

### Measured totals

Scope: 43 packages, 2,374 class entries (including nested and anonymous classes), 1,108 source files. No exclusions. Main source set only.

| Counter | Covered | Missed | Total | Coverage |
| --- | ---: | ---: | ---: | ---: |
| Instruction | 136,631 | 445,463 | 582,094 | 23.47% |
| Branch | 10,412 | 41,577 | 51,989 | 20.03% |
| Line | 25,460 | 81,453 | 106,913 | 23.81% |
| Complexity | 6,814 | 34,473 | 41,287 | 16.50% |
| Method | 3,534 | 11,537 | 15,071 | 23.45% |
| Class | 721 | 1,475 | 2,196 | 32.83% |

### Partial-coverage caveat

This baseline comes from a suite with 14 failing tests. It is not a passing-suite baseline. Failed `DNSRequesterTest` cases still execute parts of `freenet/node/DNSRequester` before failing. `DNSRequesterTest` is the only test that references that class. The class shows 24 of 65 lines, 11 of 22 branches, 93 of 265 instructions, and 8 of 15 methods covered. After FRED-002 changes test behavior, coverage will change; treat this baseline as time-specific and tied to `sourceRevision` `c785aa17` with only FRED-001 infrastructure changes applied.

## 7. CI workflow

`.github/workflows/test-baseline.yml` now supports:

- `push` to `research/test-baseline`
- `pull_request` targeting `research/test-baseline`
- `workflow_dispatch`

Preserved and added properties:

- Matrix modes `plain` and `coverage` remain separate.
- `fail-fast: false`.
- `permissions: contents: read`.
- No `pull_request_target`.
- No paid services, no repository secrets, no Gradle cache added.
- Java 17 (Temurin) and Gradle wrapper validation action retained.
- Test step runs under strict verification and uses `--stacktrace`; coverage mode adds the checked-in init script. The step uses `set -o pipefail` and `tee` so the real test exit status is preserved and the full log is captured.
- Report step runs only for coverage mode, with `if: always()`, its own 10-minute timeout, and uses existing execution data (`-x test`).
- Artifact upload uses `if: always()` with 30-day retention and includes:
  - test log
  - `build/coverage-status.txt`
  - JUnit XML and HTML reports
  - JaCoCo XML/HTML reports
  - dependency-verification reports

No Gradle user-home cache is added to CI. A fresh cache makes every run verify downloaded artifacts against checked-in metadata and keyrings, avoids cache poisoning and stale verification state, and has acceptable duration for this repository. The tradeoff is repeated downloads on each run.

**Live CI observation (PR #2, commit `035581cf998045f80fca30a1b12555efe8790667`):** `Fred test baseline` run `52439479737` (`https://github.com/smartyhall/fred/actions/runs/52439479737`, event `pull_request`) completed with overall conclusion `failure`. Both matrix jobs compiled under strict verification and ran the full suite; each JUnit artifact has 170 XML files, 1,401 tests, 14 failures, 0 errors, 0 skipped, all failures in `freenet.node.DNSRequesterTest`. The plain job concluded failure from the expected test exit status (1m30s). The coverage job test step concluded failure for the same expected reason; its `Generate coverage report` step succeeded with `BUILD SUCCESSFUL in 13s` and `COVERAGE_STATUS=REPORT_GENERATED`, and its artifact includes JaCoCo XML/HTML and `build/coverage-status.txt`. Artifacts uploaded: `fred-test-baseline-coverage` 3,643 files / 8,716,236 bytes; `fred-test-baseline-plain` 373 files / 379,565 bytes. No dependency-verification failure report was produced because strict verification passed; the workflow still includes the upload path for it. The CI coverage XML session was `runnervmee2he-127b0578` with slightly different counts from the local baseline (covered: 136,593 instructions, 10,415 branches, 25,443 lines); this is expected because run-specific execution timing differs. The existing `Build debian package` workflow for PR #2 run `52439479811` succeeded.

## 8. New findings

- **FRED-001-F001 (MEDIUM, remediated):** Checked-in keyring omitted trusted signing keys used by the build (Jakarta/JAF and EE4J), and other verification keys required for coverage. Added four verified public keys; removed the key-server dependency for current build keys. Historical CI failure is still not exactly reproduced.
- **FRED-001-F002 (MEDIUM, remediated):** The original four-artifact JaCoCo failure understated scope. Report resolution also needed ASM 9.8 artifacts and an `org.ow2` trusted key. Added 17 artifact hashes and two scoped trusted keys.
- **FRED-001-F003 (LOW, remediated):** Environment manifest and guide hashes/statuses were stale after FRED-001 changes; updated.
- **FRED-001-F004 (INFORMATIONAL, accepted):** Coverage report generation takes about two to four minutes and stays in a separate step with its own timeout; missing data is reported as unknown, not zero.
- **FRED-001-F005 (INFORMATIONAL, accepted):** Coverage baseline includes partial execution data from 14 known failing tests. FRED-002 owns the failures.
- **FRED-001-F006 (INFORMATIONAL, accepted):** PR CI overall conclusion is failure because the 14 known `DNSRequesterTest` baseline failures are preserved. Both jobs still compile, run, upload logs and JUnit results, and coverage mode generates and uploads coverage reports.

Full details and evidence references are in `findings.json`.

## 9. Acceptance matrix summary

`acceptance-matrix.tsv` records each Phase 6 control and scope requirement. All local controls pass. Workflow definition checks and the live PR workflow execution pass; the run's overall conclusion is failure only because the 14 known baseline tests fail. Independent qualification is not performed.

## 10. Limitations, risks, and integration notes

- **Historical Jakarta CI failure not reproduced.** The remediation removes a real keyring gap and cold-cache key-server dependency, but the exact historical failure cause is not proven. It remains a residual risk if the CI runner resolves a different key or metadata path.
- **Partial coverage.** The suite is red because of 14 `DNSRequesterTest` failures. Coverage numbers are a first baseline, not complete-suite coverage.
- **Fresh dependency versions.** FRED-002 may change Mockito/Byte Buddy or other dependencies. Any new artifact or version needs fresh provenance and verification metadata entries; do not weaken verification.
- **Integration order.** FRED-001 touches build verification metadata, keyring files, README, workflow, and research docs. FRED-002 is expected to change test/build dependency versions. Rebase FRED-002 on the merged FRED-001 branch and re-run strict resolution for any new or changed artifacts.
- **Report timing.** Local report generation was about two to four minutes across runs. CI gives the report step ten minutes; a very slow runner could still time out, in which case artifact upload preserves logs and status.
- **CI cache tradeoff.** No Gradle cache is stored in CI. This increases download time but keeps verification fresh and avoids cache poisoning.
- **Producer disposition is not independent approval.** FRED-001Q must independently inspect the branch, verification metadata, keyring changes, controls, coverage data, workflow, and evidence.

## 11. Reproduction

From the assigned worktree with `JAVA_HOME` set to JDK 17:

```sh
./gradlew --no-daemon --console=plain --dependency-verification=strict \
  compileJava compileTestJava

./gradlew --no-daemon --console=plain --dependency-verification=strict \
  test --tests 'freenet.crypt.HashTest'

./gradlew --no-daemon --console=plain --dependency-verification=strict test

./gradlew --no-daemon --console=plain --dependency-verification=strict \
  -I docs/research/fred-001-build-integrity/coverage.gradle test

bash docs/research/fred-001-build-integrity/generate-coverage-report.sh
```

Expected results:

- Strict compile: exit 0.
- Focused `HashTest`: exit 0.
- Full plain and coverage suites: exit 1 with 1,401 tests and 14 `DNSRequesterTest` failures.
- Coverage report script: exit 0 and `COVERAGE_STATUS=REPORT_GENERATED`; XML and HTML under `build/reports/jacoco/test/`.
- If `build/jacoco/test.exec` is missing or empty: exit 2 and `COVERAGE_STATUS=NO_VALID_EXECUTION_DATA`.

Private raw logs, XML test results, coverage HTML/XML copies, provenance downloads, and control logs are kept in the campaign evidence archive outside the repository, not committed.

## 12. Handoff and qualification readiness

Producer deliverables:

- `docs/research/fred-001-build-integrity/report.md`
- `docs/research/fred-001-build-integrity/findings.json`
- `docs/research/fred-001-build-integrity/acceptance-matrix.tsv`
- `docs/research/fred-001-build-integrity/dependency-provenance.tsv`
- `docs/research/fred-001-build-integrity/coverage-baseline.json`
- `docs/research/fred-001-build-integrity/coverage.gradle`
- `docs/research/fred-001-build-integrity/generate-coverage-report.sh`

Draft PR #2 is open at `https://github.com/smartyhall/fred/pull/2`. Live PR CI was observed in run `52439479737`; the final branch head after this CI record is recorded in the handoff. The branch is ready for FRED-001Q independent qualification. Do not merge without independent review and authorization.
