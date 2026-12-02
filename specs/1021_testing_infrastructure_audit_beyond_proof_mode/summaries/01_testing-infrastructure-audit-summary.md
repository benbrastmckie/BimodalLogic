# Implementation Summary: Task #1021

- **Task**: 1021 - Audit the testing infrastructure outside the proof mode and revise the testing standard
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T22:57:00Z
- **Completed**: 2026-12-02T23:25:00Z
- **Effort**: about 0.5 hours wall clock (plan estimate 5.5 hours)
- **Dependencies**: None
- **Artifacts**: plans/01_testing-infrastructure-audit.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`docs/development/TESTING_STANDARDS.md` was rewritten around five rules a new test or gate must
meet, each with an in-repo exemplar and counter-example, and now carries an audit table with 12
test-library rows and 16 CI rows. `docs/development/PROPERTY_TESTING_GUIDE.md` and
`Tests/README.md` were brought into agreement with it and with the tree. A proposal packet of 15
follow-up records is rendered below and in `records/proposal-packet.md`; none was filed.

## What Changed

- `docs/development/TESTING_STANDARDS.md` — rewritten: what a green run certifies; the five rules
  (derived over declared, negative control required, generated or sampled inputs, ratchet over
  allowlist, output-pinning over success-only); corrected organization and naming; the retained
  "What May Stay in the Library" section; the two audit tables. The coverage-percentage tables,
  the quoted workflow fragment, the TDD sample and every snippet using names absent from the
  tree were removed.
- `docs/development/PROPERTY_TESTING_GUIDE.md` — rewritten (714 lines to about 200): the
  `#eval Testable.check` call shape, the generators that exist, what the three property files
  sample today, and two requirements on a property file (a fixed `randomSeed`; one pinned
  false-property control per generator).
- `Tests/README.md` — run commands corrected (`lake exe test` removed), the `lake test` boundary
  stated, the `hashCommand` option and the CI step added to the new-library steps, the three
  root files listed, date stamp added.
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/audit-evidence.md` — new:
  every figure re-derived with its command.
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/eval-block-classifier.py` —
  new: the classifier behind the print-only `#eval` count.
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/proposal-packet.md` — new:
  the packet.

## Decisions

- **Three test libraries, not six.** The description's "six test libraries" is the number of
  `lean_lib` targets; three are test libraries. The audit table is built on the corrected
  population (9 `BimodalTest` areas, 2 sibling libraries, `Tests/fixtures/`).
- **Row populations are derived.** The standard prints the two listing commands above its
  tables, so a missing row is detectable.
- **The standard quotes almost no counts.** It cites the command instead. The only numbers kept
  are CI step durations, with the `gh` commands that reproduce them.
- **Sampling is not required where a proof exists.** The report proposed sampled codec round
  trips; the wire codec's round-trip law is already a theorem
  (`BimodalTools/CanonicalWire/RoundTrip.lean`), so the standard says so and the packet record
  was replaced.
- **The guide was rewritten whole**, not patched: most of its examples did not elaborate.

## Corrections to the Research Report

Phase 1 re-derived every figure. Four did not survive:

| Report | Re-derived |
|---|---|
| 72 print-only `#eval` blocks | 62. The report counted `#eval` lines inside docstrings; `DerivationBenchmark.lean` has no live `#eval` |
| `example : True` in `Integration/`: "45-49" | 45 live; the other 4 are commented out |
| header-attribution stale rows "counted, not failed" | a row whose header changed fails under `--strict`; only a row for a pair that stopped being a candidate goes unvisited |
| "no gate has a runner-measured cost on record" | step durations are readable with `gh run view`; three runs were read |

Not re-verified, and marked so where used: the `sorry`-placeholder and placeholder-description
claims about two READMEs in record 15; the local exit 1 of `check-paper-definitions.sh`.

## Plan Deviations

- **Task 2.7** altered: besides the items listed, the "Common Testing Mistakes" and "Test
  Documentation" sections were removed outright; each cited declarations or a coverage figure
  absent from the tree.
- **Task 3.3** altered: the CI table gained a "Rules not met" column (the plan gave it to the
  library table only), so every failing gate links its rule.
- **Task 4.1 onward** altered: the guide was rewritten whole instead of edited in place.
- **Phase 6 scope hypothesis**: 15 records, not 12. The both-directions check against the audit
  rows added records for gate negative controls, the evidence-probe wired list and the
  `ForMathlib` import guard, and split the report's record 11.

## Verification

- Build: N/A (documentation only; no `.lean`, script, baseline or workflow file modified)
- Tests: N/A
- Lean snippets: every new snippet in the standard and the guide was elaborated with
  `lean_run_code` with no errors, including the pinned false-property control.
- `bash scripts/check-module-invariants.sh --no-build`: exit 0 after phases 2 and 3 and at
  phase 6. One intermediate run (phases 4-5) exited 1 on C28 alone, for a `longLine` warning in
  `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean`, a sibling task's in-flight
  file; it cleared without action from this task.
- Task-reference and record-versioning lints: exit 0, 0 findings, on all three landing files.
- `bash scripts/readme-lint.sh Tests`: no finding names `Tests/README.md` (baseline 4); summary
  counts 5 / 12 / 5 / 3 against baseline 5 / 12 / 5 / 4. Still exits 1 on other files (record 15).
- Row derivation: 0 misses for the library table and 0 for the CI table. Five rule sections;
  every exemplar path and all 63 packet paths pass `test -e`.
- **Scoped touched-path check: exit 1, not green.**
  `bash .claude/scripts/verify-touched.sh --task-dir <task dir> <three paths>` ran 99
  agent-system suites: 84 passed, 5 failed, 10 skipped. The five failures
  (`test-lint-agent-contracts`, `test-lint-postflight-boundary`,
  `test-return-meta-status-vocabulary`, `test-specs-artifact-corpus`, `test-task-lookup-lib`)
  report conditions of the deployed agent system in this repository (an absent source-store
  path, a missing skill file, 12 zero-length artifacts corpus-wide, a status-vocabulary
  mismatch). None reads the three touched files, and the two suites that do check them
  (`test-check-record-versioning.sh`, `test-check-task-references.sh`) passed. Whether those
  five also fail at the starting commit was not measured.
- The two `docs/` paths were classified OWED by `verify-touched.sh` and recorded in
  `records/full-sweep-owed.jsonl`. The full gate set was deferred to the batch-level stage and
  not run in this dispatch.
- Files verified: Yes

## Proposal Packet

Rendered for the user; nothing is filed. Rules: 1 derived over declared; 2 negative control;
3 generated or sampled inputs; 4 ratchet over allowlist; 5 output-pinning.

| # | Subject | Rule | Edit target(s) | Change |
|---|---|---|---|---|
| 1 | Print-only `#eval` tallies in the proof-search tests (53 blocks) | 5 | `Tests/BimodalTest/Automation/ProofSearchTest.lean`, `EdgeCaseTest.lean`, `NormalizationTest.lean`; then C27 in `scripts/check-module-invariants.sh` | Throw on a non-zero failure count or pin with `#guard_msgs`; extend C27 to `Tests/` |
| 2 | Benchmarks and isolated bare `#eval` blocks | 5 | `Tests/BimodalTest/Automation/ProofSearchBenchmark.lean`; `Tests/BimodalToolsTest/EnumeratorCountsTest.lean`, `FormulaMutatorTest.lean`, `ProofFirstTests.lean` | Pin non-timing output or stop evaluating at elaboration time |
| 3 | Vacuous integration tests (45 `example : True`) | 5 | the six test files under `Tests/BimodalTest/Integration/` | Restate each with its derivation as the type |
| 4 | Disabled tests kept as comments | 2 | `Tests/BimodalTest/Integration/AutomationProofSystemTest.lean`, `TemporalIntegrationTest.lean`, `ProofSystemSemanticsTest.lean`; `Tests/BimodalTest/ProofSystem/AxiomsTest.lean`; `Tests/BimodalTest/Automation/TacticsTest.lean`, `TacticsTest_Simple.lean` | Convert to pinned failure expectations, or delete where false |
| 5 | Property files: seed, control, subject | 2, 3 | `Tests/BimodalTest/Syntax/FormulaPropertyTest.lean`, `ProofSystem/DerivationPropertyTest.lean`, `Semantics/SemanticPropertyTest.lean`, `Property/Generators.lean` | Set `randomSeed`; add a false-property control per generator; sample project definitions, not `Int` and `List` |
| 6 | Tableau verdicts declared by hand | 1, 3 | `Tests/BimodalTest/Metalogic/Decidability/TableauConformance.lean` | Sampled cross-check of the engine against an independent evaluator |
| 7 | Proof search on hand-listed formulas only | 3 | `Tests/BimodalTest/Automation/ProofSearchTest.lean` | A sampled agreement property over `Formula` |
| 8 | Dataset validators and script tests run in no workflow | 2 | `.github/workflows/ci.yml` (wiring `scripts/test-move-modules.py`, `scripts/test-sync-dataset-artifacts.py`, `dataset_validator`) | One CI step, with its audit row and report line |
| 9 | `readme-lint.sh` not run over `Tests` | 1 | `.github/workflows/ci.yml` step `readme-lint`; `scripts/verify-all.sh` line 104 | Add `Tests` after fixing or baselining its findings |
| 10 | `check-paper-definitions.sh` is skip-only on the runner | 2 | `scripts/check-paper-definitions.sh`; `docs/reference/paper-definitions-of-record.md` | Committed drifted fixture exercised every run; re-pin |
| 11 | **Ruling requested**: should a stale baseline row fail? | 4 | `scripts/check-module-invariants.sh` (C5, C11, C12, C13, C20); `scripts/readme-lint.sh`; `scripts/check-header-attribution.sh`; `scripts/nolints.json` | Fail instead of report. The report-only behaviour is deliberate in several scripts, and how many live stale rows this would turn red is unmeasured |
| 12 | Gates with no negative control | 2 | `scripts/library-index.sh`, `check-copyright-headers.sh`, `check-header-attribution.sh`, `readme-lint.sh`, `typst-sync-check.sh`, `check-module-invariants.sh` | A must-fail fixture exercised on every run; may be split per script |
| 13 | Evidence probes: wired list typed by hand | 1, 2 | `scripts/check-evidence-probes.sh` | Fail on an unwired probe; add a must-fail fixture. Most expensive check step on the runner (407-586 s) |
| 14 | `ForMathlib` smoke test: single-import property unguarded | 2 | `Tests/BimodalTest/ForMathlib/SmokeTest.lean`; `scripts/check-module-invariants.sh` | Check for exactly one `import` line |
| 15 | Stale documents outside this task's files | 1 | `Tests/BimodalTest/README.md`, `Tests/BimodalToolsTest/README.md`, `Tests/BimodalTest/Integration/README.md`, `Tests/BimodalTest/Property/README.md`, `docs/development/CI_CD_PROCESS.md`, `docs/README.md`, `docs/development/README.md`, `docs/project-info/test-coverage.md` | Bring into agreement with the tree and the standard |

Per-record evidence, notes and the row-to-record coverage table are in
`records/proposal-packet.md`.

## Impacts

- Six documents link the standard by a description that mentions coverage targets or test
  patterns it no longer carries (record 15); no link is broken.
- The standard asks that a change adding a test directory or a CI step add its audit row.
- `docs/development/README.md` is in a sibling task's territory and was not touched.

## Follow-ups

- The 15 packet records await the user's decision; record 11 needs a ruling first.
- Establish whether the five failing agent-system suites fail independently of this task.
- No plan revision landed during the dispatch (`.plan-revised.json` absent at each phase).

## References

- specs/1021_testing_infrastructure_audit_beyond_proof_mode/plans/01_testing-infrastructure-audit.md
- specs/1021_testing_infrastructure_audit_beyond_proof_mode/reports/01_testing-infrastructure-audit.md
- specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/audit-evidence.md
- specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/proposal-packet.md
