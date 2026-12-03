# Implementation Summary: Task #1014

- **Task**: 1014 - Measure proof-mode leaf-closer reach against the labelled benchmark
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T23:24:17Z
- **Completed**: 2026-12-03T00:05:00Z
- **Effort**: 0.75 hours
- **Dependencies**: None
- **Artifacts**: plans/01_benchmark-reach-measurement.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed an elaboration-time harness that runs the proof mode's leaf closer `lclose` on labelled corpus rows, kernel-checks every term it builds, and prints per-row records plus closure tables; a committed 33-row seeded fixture with a pinned test; and the page `docs/development/proof-mode-reach-benchmark.md`. On the 777-row benchmark the closer closed 369 of 369 valid rows (297 propositional arm, 72 builder arm) and refused 408 of 408 invalid rows; no invalid row closed on either corpus measured. The page reports that figure as agreement with the dataset's oracle, not as a reach figure, and gives the pre-curation `timeout` stratum (268 of 281 closed) beside it.

## What Changed

- `BimodalTools/ProofModeReach.lean` — Created: `#proof_mode_reach <string term>` and `#proof_mode_reach_file "path"`, the row reader, `runRow`, the refusal classifier, the summary tables, and the option `proofModeReach.zeroHeartbeats`. No theorem; no `main`.
- `BimodalTools.lean` — aggregator import.
- `BimodalTools/README.md` — generated inventory row with description; `Last verified`.
- `Tests/fixtures/proof-mode-reach-sample.jsonl` — Created: 33 verbatim benchmark rows (12 invalid, 12 propositional arm, 9 builder arm).
- `Tests/fixtures/README.md` — Contents row and the sampling recipe.
- `Tests/BimodalToolsTest/ProofModeReachTest.lean` — Created: nine `#guard_msgs` pins (the fixture, the hard failure, three unusable-row errors, the leaf ceiling and its 15-leaf control, a third label, a refused theorem) and two derivations showing `□□⊥ → ⊥` and `□p → (□(□p → ⊥) → ⊥)` are theorems the closer refuses.
- `Tests/BimodalToolsTest.lean`, `Tests/BimodalToolsTest/README.md` — aggregator import, inventory row.
- `docs/development/proof-mode-reach-benchmark.md` — Created; `docs/development/README.md` — index row.
- `typst/generated/status.typ` — regenerated counts.
- `specs/1014_proof_mode_benchmark_reach_measurement/evidence/` — `reach-bench.txt`, `reach-validated.txt`, `reach-bench-phase1.txt`, `reach-bench-final.txt`, `RefusedTheorems.lean`.

## Decisions

- The kernel check calls `Environment.addDeclCore` directly. The planned `addDecl` under `withoutModifyingEnv` hands the check to a background task on this toolchain: a probe `Nat := Bool.true` was reported accepted and its kernel error logged afterwards.
- All rows are logged as one info message (records, then summary), so `#guard_msgs` pins one message and the `--stdin` run prints clean lines.
- The 13 refused `timeout` rows are split on the page into two machine-checked theorem families (4 rows) and nine rows marked not established; nothing is claimed by inspection.
- The task description's word "unbiased" is not used for any figure, per the plan.

## Plan Deviations

- **Phase 1, kernel check** altered: `Environment.addDeclCore` in place of `addDecl` under `withoutModifyingEnv` (see Decisions).
- **Phase 1, per-row record** altered: one info message for the whole run; `arm` and `refusal` are separate fields.
- **Phase 1, `BimodalTools/README.md` row** altered: the Contents table is a generated inventory block, regenerated with `--emit-inventory`.
- **Phase 2, leaf-ceiling pin** altered: the closer's limit is 15 distinct leaves (refused at 16), not a 16-leaf ceiling; the test pins a 16-atom row and a 15-atom control. Corrected in the Phase 3 commit.
- **Phase 3, refused rows** altered: two families machine-checked in the test file instead of marked "by inspection".
- **Phase 3 and 4, `check-module-invariants.sh`** altered: run once after the last source edit; exit 1 on row C16 only.
- **Phase 4, `verify-touched.sh`** altered: ran and exited 1 (see Verification); the complete gate set is deferred to the batch close.

## Verification

- Build: Success. `lake build` (default target) exit 0, 3041 jobs, zero `error:` lines; `lake build BimodalTools BimodalToolsTest BimodalLib BimodalLibTest BimodalTest --wfail` exit 0, 3262 jobs; both through the build guard. `.olean` files for both new modules are newer than their sources.
- Sorry count: 0
- Vacuous count: 0 in files this task touched. The repo-wide grep returns 2 hits, both in `FormalSystem/` files this task did not touch (`Semantics/PointTransport.lean:215`, `Examples/TemporalStructures.lean:495`).
- Axiom count: 16, equal to the count at the starting commit `28d6cf40f`.
- Tests: Passed. `ProofModeReachTest` builds inside `lake build BimodalToolsTest --wfail`; deleting the hard-failure pin in a scratch copy makes it fail.
- Done-when: the page's reproduction command exits 0 and prints `summary invalid_checked=408 invalid_closed=0`; tables identical across three runs.
- Plan compliance check: skipped (the plan has no theorem goals).
- Files verified: Yes

### Gates that are not green, and why

- **`bash scripts/check-module-invariants.sh`: exit 1, on row C16 alone.** A new `docBlame` finding in `BimodalTest.Automation.ProofMode.MetamorphicTest`, committed by sibling task 1013 (`91458f8aa`). Every other row passes, including C12, C13, C28, C29, C30 and INV. Not edited.
- **`bash .claude/scripts/verify-touched.sh` over the 11 touched paths: exit 1**, 83 suites passed and 6 failed: `test-lint-agent-contracts`, `test-lint-postflight-boundary`, `test-return-meta-status-vocabulary`, `test-specs-artifact-corpus`, `test-stall-reprompt-wiring`, `test-task-lookup-lib`. Each is an agent-system self-test failing on the deployed `.claude` tree (announced stale for `core` by the dispatch) or on archived tasks' directories (12 zero-length artifacts, all under `specs/archive/`); none names a file this task touched. Whether they were already failing at the starting commit was not measured.
- `bash scripts/readme-lint.sh BimodalTools Tests docs`: exit 1 at its standing baseline (5 / 12 / 5 / 3), output identical to the pre-edit run apart from the file count.
- The complete gate set was deferred to the batch stage and not run here.

## Impacts

- Any JSONL corpus with `id`, `label`, `frame_class`, `formula_ast` and the two depth metrics can now be run through the closer with one command.
- The test pins `lclose`'s refusal of `□□⊥ → ⊥`; a closer that learns to supply modal T instances will turn that pin red.

## Follow-ups

- The closer does not supply a modal T instance at a subformula; two theorem families in the pre-curation pool are refused for that reason.
- Nine refused `timeout` rows have no established validity.
- Why 268 stored `timeout` labels disagree with the closer was not investigated.
- The C16 `docBlame` finding in `MetamorphicTest.lean` belongs to task 1013.

## References

- `specs/1014_proof_mode_benchmark_reach_measurement/plans/01_benchmark-reach-measurement.md`
- `specs/1014_proof_mode_benchmark_reach_measurement/reports/01_benchmark-reach-measurement.md`
- `specs/1014_proof_mode_benchmark_reach_measurement/evidence/`
