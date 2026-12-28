# AGENTS.md — Fred characterization research

## Mission and scope

This fork of Hyphanet's Java reference daemon (Fred) supports evidence-driven research toward an implementation-independent specification and portable conformance suite. Do not undertake a language port or redesign production code without an explicit assignment. Fred's observed behavior is evidence, not automatically a normative requirement.

Keep the upstream-tracking next branch pristine. Use research branches and separate worktrees; do not merge, force-push, rewrite history, or modify upstream without explicit authorization. Check the assigned base SHA and existing changes before work. Do not overwrite another agent's work. The future specification belongs in a separate repository; do not assume it already exists.

## Resource policy

Prefer qualified low-cost or free agents (e.g. DeepSeek via Freebuff, or models available through Free Pi and Free Code). Verify actual provider/model identity, authorization, usage limits and data handling before use; do not assume advertised names imply equivalent capabilities or free usage. Reserve Codex for explicitly authorized escalations. Never switch to a paid model, enable billing, expose credentials, or circumvent provider limits. Keep assignments provider-neutral. Record model/provider as reported, including uncertainty. Stop at a safe checkpoint if blocked or approaching a resource limit.

## Baseline and commands

Read build.gradle, wrapper configuration, README, and relevant existing tests before choosing commands. Use the checked-in Gradle wrapper and Java 17 for the current research baseline. On Unix, run:
- ./gradlew --no-daemon --console=plain test
- ./gradlew --no-daemon --console=plain test --tests 'fully.qualified.TestClass'

On Windows use gradlew.bat. Confirm task names and prerequisites against the pinned revision. Do not assume baseline CI is green. The research/test-baseline workflow runs plain and JaCoCo-instrumented tests independently; inspect exact-commit results and artifacts. Record test counts, failures, skips, durations, line and branch coverage when available. File counts are not coverage. Distinguish build/configuration failures, test failures, hangs and infrastructure failures. Do not disable or weaken tests to obtain green CI. Report timeouts with evidence; isolate slow tests rather than silently excluding them.

## Research method

Start with keys and URI parsing (src/freenet/keys, especially FreenetURI and corresponding tests); then assess dependencies before expanding to cryptography, metadata, client protocol, transport, routing, storage and plugins. Historical documents in devnotes/specs are evidence to reconcile, not presumed current truth.

1. Inventory relevant source, existing tests, dependencies and historical documentation at an exact commit.
2. Identify observable behavior and boundaries; distinguish public interoperability requirements from Java implementation details.
3. Write characterization tests for valid inputs, malformed inputs, boundaries, canonicalization, serialization and errors as appropriate. Prefer externally observable assertions over private implementation details.
4. Derive expected values independently where possible (published standards, hand calculations, independently implemented algorithms, or captured reference outputs). Label the evidence type. Never generate expected values by invoking the same function under test in the assertion.
5. Execute focused tests and relevant regression tests. Preserve exact commands, results and reproducible inputs. Demonstrate meaningful assertions with a negative control or targeted mutation when practical; never commit temporary mutations.
6. Extract portable vectors where applicable: stable IDs, input bytes/encoding, expected output or error category, conditions, provenance and reference commit. Avoid Java-specific exception names as normative requirements unless compatibility demands them.
7. Record ambiguities, discrepancies and proposed specification rules separately. Mark observed, inferred, proposed and independently verified claims explicitly. Do not canonize bugs or security weaknesses.

Use deterministic seeds, fixed clocks where appropriate, explicit charset and locale, isolated temporary directories and bounded waits. No live public network, real user data, production keys or secrets in tests; use synthetic fixtures and isolated local peers. Do not weaken cryptographic or privacy guarantees. Report suspected vulnerabilities privately to the maintainer before public disclosure. Avoid new dependencies without approval; respect upstream licensing and attribution.

## Independent qualification

Separate producer, reviewer and integrator roles. No agent may approve its own work or claim independent qualification of its own outputs. Prefer a different model family or independently operated reviewer; CI is necessary evidence, not a substitute for review. Reviewers reproduce results at the exact head, challenge expected values, inspect negative cases and identify missing behavior. Preserve unresolved findings and limitations. Submit draft PRs against the assigned research integration branch only when requested or authorized; never target upstream by default. No self-merge.

## Assignment template

- ID / title / producer or qualifier role
- Repository, base SHA, branch and worktree
- Objective, source scope, exclusions and dependencies
- Required deliverables and evidence
- Commands, resource/time budget and stopping conditions
- Acceptance criteria and independent reviewer

## Handoff template

- Disposition: PASS / PASS WITH LIMITATIONS / FAIL / BLOCKED (producer self-assessment is not approval)
- Base SHA, final SHA, branch, PR if applicable, model/provider
- Files changed and behavior characterized
- Commands and exact results, test counts, timings, coverage if measured
- Vector IDs and evidence references; negative controls
- Findings, uncertainty, blockers and remaining work
- CI run links and artifact locations; explicit independent-review status

## Acceptance gate

An assignment is ready for independent review when changes are scoped, expected behavior is traceable, tests are reproducible, relevant regressions are reported, evidence is preserved, and limitations are explicit. A failing baseline must be documented and distinguished from introduced regressions. Do not claim complete coverage, interoperability, reproducible builds or specification conformance without corresponding evidence. Grow tests and specification together subsystem by subsystem; do not make 100% line coverage a prerequisite.
