# Implementation Summary: Task #1013

- **Task**: 1013 - Add metamorphic tests for the derivation proof mode
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T22:57:04Z
- **Completed**: 2026-12-02T23:22:00Z
- **Effort**: 0.5 hours (plan estimate 6 hours)
- **Dependencies**: None
- **Artifacts**: plans/01_metamorphic-relations-plan.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` now defines a `metamorphic` command and 22 pinned calls of it. The command takes one statement and one script, and elaborates the script against transformed statements under five relations: time reflection, substitution, renaming, calculus parity and frame monotonicity. Every operator family has at least one call under all five relations, each relation has a negative control, and the relations the mode does not satisfy are pinned as findings. `lake test` builds the module.

## What Changed

- `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` — created (798 lines). The `metamorphic` command, the mirror tables with a completeness check over the 14 direction-bearing tactic kinds, 16 family calls, 5 negative controls and one positive twin, each under `#guard_msgs`.
- `Tests/BimodalTest/Automation/ProofModeTest.lean` — one import line.
- `Tests/BimodalTest/Automation/README.md` — one table row.
- `typst/generated/status.typ` — regenerated; `tests-file-count` 128 to 129, `tests-line-count` 38380 to 39179, and the commit stamp.

Family coverage, one call or more per family in `records/proof-mode-architecture.md`:

| Family | Script core | Base class |
|---|---|---|
| Boolean | `lapply`/`lexact`; `lclose`; `lcases` patterns | Base |
| Modal | `lmodal_intro necessity` | Base |
| Temporal | `luntil intro`; `ltemporal_cases`; `llinearity cases`; `ltemporal_intro always`; `lsometimes cases` | Base |
| Modal with Boolean | `lfold diamond` | Base |
| Temporal with Boolean | `lprogress using`; `lleadsto of_imp` | Base |
| Modal with Temporal with Boolean | `ltemporal_intro future keeping` | Base |
| Temporal at ZTime | `lstep past` | ZTime |
| Temporal at Dense | `ldense future` | Dense |
| Temporal at RTime | `luntil gap` | RTime |

Findings pinned in the file (relations the mode does not satisfy):

- `ltemporal_intro always`: the `ltime_reflect` route refuses with `the goal does not have the requested universal modality`. The mirrored route closes.
- `lsometimes cases`: both reflection routes fail. The tactic opens branches in past, present, future order, which mirroring does not reverse.
- At TM⁻, `ltemporal_cases`, `lprogress`, `ldense` and `llinearity cases` refuse with a goal-shape message where the task expects an instance-absence message.
- At TM⋆ and TM▷, `luntil intro` and `luntil gap` refuse with a goal-shape message although both calculi have Until. Not in the plan's list; found by the build.
- Outside TM and TM⁺, `lleadsto of_imp` fails with a raw `Application type mismatch`. Not in the plan's list.
- Boolean scripts close in all five calculi and `lmodal_intro necessity` closes at TM⁻, beyond what `docs/user-guide/proof-mode/languages.md` states.

One result that is not a finding but is worth knowing: the reflection control cites the one-direction fact `connectPast`. Its mirrored script fails, as intended, and its `ltime_reflect` route closes. That is the use `ltime_reflect` exists for.

## Decisions

- An instance-absence refusal is pinned as `failed to synthesize <Class> <Formula>`. The first line alone is `failed to synthesize` and does not name the class; the hint lines after the class line are still dropped.
- A declared finding is two-sided. `known [reflected]` makes a failing route a `finding:` line, and makes the command throw if that route starts to close.
- The summary line counts what passed (`reflection 1 of 2 routes`, `substitution 1 of 3`), so a control's pinned info line agrees with its error.
- A script that closes at a class not above the declared base throws. The plan left this case open.
- Every pinned line was taken from build output by a scratch helper that reads the `#guard_msgs` diff. All of them matched the research report's expectations.

## Plan Deviations

- **Phase 1, aggregator import** altered: the plan placed the import between `ModalTest` and `TemporalBooleanProgressTest`. The sorted position is after `LivenessTest`, and that is where it is.
- **Phase 4, negative controls** altered: the frame control uses the empty context `[] ⟹ A.imp A` with `in [TM]`, as in the second scratch file, so that only the frame relation fails.
- **Phase 4, full gate set** deferred to the batch close, as the dispatch's Batch Gate Deferral directs. The scoped discharge is listed under Verification.
- The file is 798 lines against an estimate of 350-450. The pinned matrices account for the difference.

## Verification

- Build: Success. Full `lake build` exit 0, `Build completed successfully (3041 jobs)`, 0 `error:` lines. `lake test` through the build guard exit 0 (3136 jobs), 0 errors, 0 warnings. The `.olean` files for `MetamorphicTest` and `ProofModeTest` are newer than their sources.
- Module build: exit 0 with no warning.
- Sorry count: 0
- Vacuous count: 0 in files this task touched. The repository-wide grep returns 2, both in files this task did not touch and both present at the starting commit (`FormalSystem/Semantics/PointTransport.lean:215`, `FormalSystem/Examples/TemporalStructures.lean:495`).
- Axiom count: 16, unchanged from the starting commit.
- Tests: Passed. 22 `metamorphic` calls and the kind-table check, all pinned.
- `scripts/check-proof-mode-error-coverage.sh`: PASS, 210 sites (139 COVERED, 70 UNREACHABLE, 1 DYNAMIC), same as the baseline.
- `scripts/check-module-invariants.sh --emit-inventory --check`: PASS.
- `scripts/typst-sync-check.sh --counts-only`: MISMATCH_COUNT=0.
- `git diff --stat b99e269ea -- FormalSystem/`: empty.
- Plan compliance check: skipped (the plan names no Lean goal).
- `verify-touched.sh` over the four paths: exit 1. The free fallback set failed 5 suites and the mapped set failed 2 new ones. None reads a path this task touched. Four of the five are in the plan's baseline (`test-lint-postflight-boundary`, `test-return-meta-status-vocabulary`, `test-specs-artifact-corpus`, `test-task-lookup-lib`). The others are `test-lint-agent-contracts` (no failing assertion when run alone) and `test-lint-dead-command-recommendations` (fails alone, on an absent external source store). Across the three runs in this dispatch the failing set changed each time; `test-stall-reprompt-wiring` and `test-lint-state-writer-boundary` each failed once.
- The complete gate set was not run here. It is deferred to the once-per-batch close (`verify-deploy.sh`), and the two Lean paths are recorded as owed in `records/full-sweep-owed.jsonl`.
- Files verified: Yes

## Impacts

- The proof mode has its first relational tests. A change in a tactic's reach at any of the five calculi, or at any frame class, now turns a pinned matrix red.
- `ltime_reflect` has a forced home: every call runs it, and 20 of the 22 close under it.
- A new `luntil*` or `lsince*` tactic kind without a row in `kindPairs` fails the completeness check.

## Follow-ups

- The reach statements in `docs/user-guide/proof-mode/languages.md` and `FormalSystem/Automation/ProofMode/README.md` are stale against the measured parity results. Out of scope here.
- The goal-shape refusals at TM⁻, TM⋆ and TM▷ are candidates for repair in `FormalSystem/Automation/ProofMode/`. When one is repaired, its pinned line here changes and must be re-pinned.
- The shell suites that `verify-touched.sh` selects are not stable on a shared tree: three runs gave three different failing sets.

## References

- specs/1013_proof_mode_metamorphic_tests/plans/01_metamorphic-relations-plan.md
- specs/1013_proof_mode_metamorphic_tests/reports/01_metamorphic-relations-research.md
- specs/1013_proof_mode_metamorphic_tests/scratch/ (prototype and logs)
- records/proof-mode-architecture.md, section "Operator families"
