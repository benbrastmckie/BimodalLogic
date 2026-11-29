# Implementation Summary: Task #296

- **Task**: 296 - Re-add derived binary temporal operators with dedup fix
- **Status**: [COMPLETED]
- **Started**: 2026-07-14T11:00:00Z
- **Completed**: 2026-11-28T23:40:00Z
- **Effort**: ~6 hours across 4 dispatches (Phases 1-3 earlier; Phase 4-5 this dispatch, ~35 min)
- **Dependencies**: 295 (the removal this task reverses)
- **Artifacts**: plans/01_derived-binary-operators-plan.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The 6 derived binary temporal operators (`release`, `weakUntil`, `trigger`, `weakSince`,
`strongRelease`, `strongTrigger`) are back in the formula enumerator, and the fold/representation
layer that made their absence unmeasurable is complete. A fresh complexity-4 generator run of the
live pipeline carries **21 of 21 derived operators with nonzero presence**, up from 13 of 21 in
the previously published dataset. No dedup or canonicalization machinery was changed: the research
report's finding that the removal's premise was false — the operators contribute hundreds of
genuinely new canonical classes, and the "zero presence" reading was an artifact of a fold layer
that had no constructors for them — is confirmed end to end against real pipeline output.

## What Changed

Phases 1-3 (earlier dispatches, already committed):

- `BimodalTools/FormulaEnumerator.lean` — re-added the 6 binary cross-product builders to
  `enumExactHelper`, `sampleOne`, `sampleOneRandom`, `randomSubFormula`, and (closing a
  pre-existing parity gap) `partitionCrossProduct`; extended the `#guard` membership assertions.
- `FormalSystem/Automation/Normalization.lean` — 4 new `EnrichedFormula` constructors
  (`release`, `weak_until`, `trigger`, `weak_since`), fold recognition for all 6 binary
  operators, the matching `toPrimitive`/`toJson`/`prettyPrint`/`toSExpr` cases, 4 `@[simp]` `rfl`
  unfold lemmas, and the `Formula.matchBinaryDerived` / `EnrichedFormula.topBinaryTag` /
  `valueCensus` / `foldedCensus` census utilities.
- `Tests/BimodalTest/Automation/NormalizationTest.lean` — fold-tag, round-trip,
  `release(p,⊥) → allFuture p` regression, and census cross-check `#guard` rows.

Phase 4-5 (this dispatch) changed no source file. Output artifact only:

- `data/bmlogic-c4.jsonl` — regenerated fresh: 3087 records, replacing the June-8 file's 806.
  **This file is not in the commit**: `/data` is gitignored (`.gitignore:108`), so the
  regeneration is real on disk and carried by nothing in git history. The June-8 file and its
  metadata were copied aside before the run (they are not recoverable from git either, contrary
  to the plan's Rollback section).
- `data/bmlogic-c4_metadata.json` — regenerated alongside it, same gitignore caveat.
- `specs/296_re_add_derived_binary_operators_with_dedup_fix/plans/01_derived-binary-operators-plan.md`
  — Phase 5 heading brought into the canonical `### Phase N: {name} [STATUS]` grammar (see
  Verification below); no change to any phase status or to the Reasoned Exclusions table.

## Decisions

- **The acceptance set was re-derived rather than taken on faith.** The task description's goal
  of "all 13 derived operators" does not name a set anywhere in the code; the code has 21 derived
  operators, and 13 is exactly the number already present in the June-8 dataset before any fix.
  The real gap was the 8 absent operators — the 6 binary ones plus `always`/`sometimes` — and the
  phase was judged against closing that gap, which it does.
- **Phase 5 was not executed, and its exclusion is recorded rather than its code.** Its admission
  condition (Phase 4 finds `always`/`sometimes` missing) is unmet, so the `passesFilter` gate was
  left alone; the complexity-2 *atomic* `always(p)`/`sometimes(p)` instances do remain gated,
  which is accepted behaviour since representation is achieved at complexity ≥ 3 arguments. See
  the phase's `#### Reasoned Exclusions` table.
- **No exact pre-fix/post-fix live delta was measured.** Producing one requires reverting the
  Phase 1 enumerator branches and re-running the pipeline, which the phase's own single-run
  budget excludes. The top-level class count (648) is reported against the report's +690
  prediction instead, with that limitation stated rather than papered over.

## Plan Deviations

- **Phase 5, task 2** (`passesFilter` gate adjustment) skipped: precondition unmet —
  `always`/`sometimes` are present (417 / 311 records).
- **Phase 5, task 3** (re-run census on a fresh c4 slice) skipped: redundant with the Phase 4
  census, which measured the same artifact on a fresh full run.
- Phase 4 itself ran as written, with every checklist item completed.
- **Phase 1, live-binary baseline** deferred (earlier dispatch): the baseline run triggers the
  same executable rebuild as Phase 4, so it was folded into Phase 4 — which this dispatch
  discharged. The enumeration-level delta was captured instead via `#eval`
  (`enumExactHelper` c4 = 7852, c5 = 75914) with `#guard` membership at c3. For the record, the
  live pipeline's own enumeration count at c4 is 8536, not 7852: the pipeline aggregates
  complexity levels 1-4 under its own modal/temporal depth budget, whereas the pinned `#eval`
  counts a single exact level.
- **Phase 2, `modal_fold` macro** altered (earlier dispatch): the 4 unfold lemmas were added and
  the three unfold-direction macros extended, but the reverse-direction `modal_fold` macro was
  deliberately left alone — these operators' unfold RHS contains further derived operators
  (`.or`/`.all_future`/`.all_past`), so a `← _unfold` rewrite would break simp confluence in the
  existing `RoundTripTests`. The value-level `foldFormula`/`recognizeComposites` path, which is
  what the census and serialization actually use, handles them fully.

## Verification

- Build: **Success** — guarded full build of all six libraries (`FormalSystem`, `BimodalTest`,
  `BimodalTools`, `BimodalToolsTest`, `BimodalLib`, `BimodalLibTest`): 3229 jobs, guard
  `exit_status=0`, zero `error:` lines across both captured streams. This compiles the
  `#guard` census and fold-tag rows, which a failing assertion would turn into an error.
- Sorry count: **0** (`lean-sorry-census.sh` over all six resolved source roots).
- Vacuous count: **2**, both pre-existing and legitimate (`AnyPoint`, `int_domain_universal`);
  unchanged, since this dispatch edited no `.lean` file.
- Axiom count: **14**, unchanged for the same reason.
- Fresh-enumeration path confirmed: generator log shows
  `[gen] Starting formula enumeration (exhaustive mode, max complexity 4)` with no
  `Loading formulas from checkpoint` line; no `data/bmlogic-c4.checkpoint` existed at launch, and
  neither `--use-checkpoint` nor `--resume-from` was passed, so `useCheckpointFile`
  (`BimodalTools/DatasetGeneratorMain.lean:1016`) is false by construction.
- Acceptance census (folded tag, over `formula_folded_json`, fresh file vs June-8 baseline):

  | operator | June-8 records | fresh records | fresh occurrences |
  |----------|---------------:|--------------:|------------------:|
  | release | 0 | 98 | 98 |
  | weakUntil | 0 | 135 | 135 |
  | trigger | 0 | 98 | 98 |
  | weakSince | 0 | 135 | 135 |
  | strongRelease | 0 | 96 | 96 |
  | strongTrigger | 0 | 96 | 96 |
  | always | 0 | 417 | 441 |
  | sometimes | 0 | 311 | 321 |
  | (13 others) | all nonzero | all nonzero | — |

  Derived operators with nonzero presence: **21/21** fresh, 13/21 at the June-8 baseline.
- Value-level cross-check (recursive `Formula.matchBinaryDerived` over every subformula node of
  all 3087 parsed records, 0 parse failures): release 98, weakUntil 185, trigger 98,
  weakSince 185, strongRelease 193, strongTrigger 193 — all 6 nonzero, agreeing with the
  folded census on presence.
- Stage counts: enumeration 8536 → +26 valid seeds → 8149 unique → `Deduplicated 8149 → 3087
  (2.6x reduction)` → 3087 labeled (29 valid, 2931 invalid, 127 timeout; 37s labeling,
  VmPeak 5.7 GiB, VmRSS 110 MiB).
- Scoped gate: `verify-touched.sh --task-dir ... data/bmlogic-c4.jsonl
  data/bmlogic-c4_metadata.json plans/01_derived-binary-operators-plan.md`. The plan path mapped
  to `test-specs-artifact-corpus.sh`; both `data/` paths map to no suite and were classified
  **OWED** (recorded in `records/full-sweep-owed.jsonl`), which pulled in the script's own
  free-cost fallback battery. 84 passed, 4 failed, 10 skipped of 98. Under the batch-deferral
  directive the complete gate set is deferred to this invocation's once-per-batch close, not
  independently re-run here.
- Tests: the 4 failing suites are all unattributable to this task, which touched no file any of
  them inspects — `test-lint-postflight-boundary.sh` and `test-task-lookup-lib.sh` fail on
  missing `agent-system/extensions/core/**` source-store paths; `test-specs-artifact-corpus.sh`
  fails on 12 zero-length `.gitkeep` files under `specs/archive/**`;
  `test-return-meta-status-vocabulary.sh` fails on extension terminal statuses `assembled` /
  `consulted` missing from the shared vocabulary library.
- Files verified: Yes.
- **Landing verification reconciled (staleness, not conflict).** The blob-equality landing check
  refused this task on two paths — `Theories/Bimodal/Automation/FormulaEnumerator.lean` and
  `Theories/Bimodal/Automation/Normalization.lean` — differing between the branch tip and the
  commit that last touched them under those names (`3c89fb802`, "phase 3: value-level operator
  census + fold-tag cross-check", 2026-07-14). Neither path exists at the tip: both were
  renamed wholesale afterwards, each at 99% similarity (`R099`), by commits that are not this
  task's and did not rewrite its content —
  `Theories/Bimodal/Automation/Normalization.lean` -> `FormalSystem/Automation/Normalization.lean`
  (the `Theories/Bimodal` -> `FormalSystem` module-path rename, commit `5359fef7d`), and
  `FormalSystem/Automation/FormulaEnumerator.lean` -> `BimodalTools/FormulaEnumerator.lean`
  (the 25-module tooling relocation, commit `e350bb7ca`). The remaining commits the refusal named
  are cosmetic: Apache header insertion across `Automation/`, and two task-number-parenthetical
  sweeps.
  Carried-forward evidence at the tip, checked rather than assumed: all six derived binary
  operators are present at both successor sites (`BimodalTools/FormulaEnumerator.lean`: release,
  weakUntil, trigger, weakSince, strongRelease, strongTrigger; `FormalSystem/Automation/Normalization.lean`:
  the same six), and all five declarations this task added to the old path survive at the new one
  — `Formula.matchBinaryDerived`, `EnrichedFormula.topBinaryTag`, `Formula.foldedBinaryTag`,
  `valueCensus`, `foldedCensus` — with `Tests/BimodalTest/Automation/NormalizationTest.lean`
  still exercising them. No content of this task's was lost or overwritten, so there is no
  conflict to resolve; the refusal was the checker comparing against intentionally relocated
  paths.
- **Phase-heading conformance.** The Phase 5 heading carried its `(optional)` qualifier inside the
  phase-number token (`### Phase 5 (optional): ...`), which fails
  `phase-heading-patterns.sh`'s `PHASE_HEADING_ERE` (`^### Phase [0-9]+(\.[0-9]+)?:` — the colon
  must follow the number immediately) and so made the phase invisible to every
  conforming-heading-filtered scan. The qualifier was moved after the colon
  (`### Phase 5: always/sometimes complexity gate (optional) [COMPLETED WITH EXCLUSIONS]`);
  `has_nonconforming_phase_headings` now reports clean and the DONE count reads 5 of 5. The
  phase's status marker and its Reasoned Exclusions table are unchanged.

## Impacts

- Downstream dataset consumers see all 21 derived operators in `formula_folded_json`,
  `formula_folded_str`, and `formula_folded_sexpr`. Any consumer that enumerated the enriched tag
  vocabulary from a pre-fix dataset will encounter four tags it has never seen
  (`release`, `weakUntil`, `trigger`, `weakSince`) plus `always`, `sometimes`, `strongRelease`,
  `strongTrigger`.
- The published c4 dataset grows 3.8x (806 → 3087 records) on a fresh run of the same
  complexity bound. c5/c6/c7 remain at their old vintages and will show the same multiple when
  regenerated; c5 was ~12.8k classes pre-fix and the report predicts +60.5% there.
- `EnrichedFormula` gained 4 constructors, so every exhaustive match over it in downstream code
  must now cover them — the compiler enforces this, and the in-repo sites are already updated.

## Follow-ups

- `Formula.matchBinaryDerived` carries a ⊥-guard only for `release`/`trigger`, not for
  `weakUntil`/`weakSince`/`strongRelease`/`strongTrigger`. Over the full fresh dataset this makes
  the value-level and folded-tag top-level censuses disagree on 158 of 3087 records, every one of
  shape value=`X` / folded=`<none>` (weakUntil 26, weakSince 26, strongRelease 53,
  strongTrigger 53): the fold layer's child-first ⊥/⊤ collapse rewrites the degenerate instance
  first, e.g. `weakUntil(p,⊥)` folds to `(or (next p) (neg (someFuture top)))`. Both readings are
  correct and presence is unaffected, but a reader expecting the two censuses to agree
  unconditionally will be surprised. Either add the four missing guards or document the
  asymmetry at the matcher.
- The enriched-JSON tag spelling for multi-word operators is camelCase in current code
  (`someFuture`, `allFuture`, `weakFuture`, `strongRelease`) while the June-8 dataset carries
  snake_case (`some_future`, `all_future`, …). A consumer reading both vintages needs alias
  handling. Unrelated to this task's changes; worth a schema-version note in the dataset
  metadata.
- `data/bmlogic-c5.jsonl`, `-c6`, and `-c7` are still pre-fix vintages and now understate their
  operator coverage; regenerating c5 is cheap, c6 is a ~25min run, and c7 has its own labeling
  blocker.
- `data/bmlogic.jsonl` and `data/bmlogic.checkpoint` were left in a truncated/stale state by an
  unrelated accidental generator invocation during this batch run; neither is this task's
  output, but both are stale on disk.

## References

- `specs/296_re_add_derived_binary_operators_with_dedup_fix/plans/01_derived-binary-operators-plan.md`
- `specs/296_re_add_derived_binary_operators_with_dedup_fix/reports/01_derived-binary-operators.md`
- `BimodalTools/FormulaEnumerator.lean`, `BimodalTools/DatasetGeneratorMain.lean`
- `FormalSystem/Automation/Normalization.lean`,
  `Tests/BimodalTest/Automation/NormalizationTest.lean`
