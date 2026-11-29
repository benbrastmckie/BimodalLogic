# Implementation Summary: Task #298

- **Task**: 298 - Fix c7 labeling bug and regenerate dataset
- **Status**: [COMPLETED]
- **Started**: 2026-06-08T00:00:00Z
- **Completed**: 2026-11-28T00:00:00Z
- **Effort**: ~6 hours of agent time across 7 dispatches, plus an 11-hour unattended generation run
- **Dependencies**: None
- **Artifacts**: plans/01_c7-labeling-bug.md, reports/01_c7-labeling-bug.md, check-c4-spotcheck.py, run-c7-regen.sh, handoffs/phase-4-handoff-20260824.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The c7 dataset generation stalled hard at record 13,750 on 3/3 attempts, with RSS growing
~40MB/6s, because `labelFormulaImpl`'s wall-clock timeout could not terminate a runaway
`decideAutoAdaptive` computation: `Task.spawn` creates unkillable pure tasks, so the abandoned
task kept branching exponentially after the timeout returned. The fix bounded the pure search
with a branch counter, replaced `Task.spawn` with a cancellable `IO.asTask`, and reduced fuel
adaptively by formula complexity. The full c7 dataset was then regenerated to completion:
**1,646,512 records**, peak RSS 1.79GB, generator exit 0, no stall.

## What Changed

- `FormalSystem/Metalogic/Decidability/Saturation.lean` — `expandBranchWithFuel` and
  `expandBranchWithFuel_tracedImpl` gained `maxBranches : Nat := 50000` and
  `branchesUsed : Nat := 0`, with the early `none` return placed **before** the fuel match so the
  guard fires even at `fuel > 0`. Soundness theorems (`tryBranch_inr`,
  `foldl_preserves_findClosure`, `expandBranchWithFuel_sound`, `blocking_sound`) were generalized
  over the new parameters; `termination_by fuel` was preserved, since `branchesUsed` does not
  participate in the decreasing measure.
- `BimodalTools/DatasetGenerator.lean` — `labelFormulaImpl` replaced the unkillable `Task.spawn`
  with `IO.asTask (prio := .dedicated)`; the timeout path sets a cooperative `abortRef` first and
  then calls `IO.cancel task`. Adaptive fuel `min 500 (150 + φ.complexity * 30)` was added inline
  (360 for c7, 500 for c12+), and countermodel extraction was bounded at the deciding fuel rather
  than the unbounded `soundFuel`.
- `data/bmlogic-c7.jsonl` — regenerated from 13,749 stalled records to 1,646,512 complete records
  (not git-tracked). The plain `.jsonl` is **absent because it was zstd-compressed, not because any
  run failed**: it now lives at `data/bmlogic-c7.jsonl.zst` (task 604's subject), one frame,
  152 MiB compressing 16.1 GiB at ratio 108.7 with an XXH64 check. Inspect it by streaming
  (`zstd -dc`) and never by decompressing to a temp file — only ~19GB is free on a 96%-full
  volume against 16.1 GiB decompressed, so a naive decompression would come within ~3GB of
  filling the root filesystem.
- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/check-c4-spotcheck.py` — created; the c4
  soundness gate that replaced a stale exact-record-count check.
- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/run-c7-regen.sh` — created; the detached,
  self-supervising generation driver (c4 gate, memory precondition, RSS watchdog, backup/restore).

Both code fixes are present and intact at HEAD `fff039502`, and have since been built upon rather
than merely preserved: subsequent work added `decideAutoAdaptiveCancellable`/`abortRef`
cooperative cancellation on top of the Phase 2 fix, and proved engine totality against the
`branchesUsed + fuel ≤ maxBranches` budget introduced in Phase 1.

## Decisions

- **Hybrid fix over full IO conversion.** Bounding the pure search (branch counter) *and* making
  the task cancellable gives defense in depth: the counter bounds the search, the abort ref
  cooperatively interrupts it, and `IO.cancel` signals the task. `IO.cancel` alone is only a
  signal — a non-observing pure computation ignores it and runs on as a zombie thread, which is
  exactly the original failure mode. Converting the whole decision procedure to IO with
  cooperative cancellation was left as the non-goal it was declared.
- **The c4 gate was rebuilt rather than relaxed.** The plan's exact-count gate (`== 806`) compared
  against a 2026-06-08 baseline predating ~525 commits to `FormalSystem/`; the same command now
  yields 3,087 records under identical settings. Rather than assume the drift benign or wave the
  gate through, the drift was verified by set comparison and the properties that must actually
  hold were encoded in `check-c4-spotcheck.py`: **0** valid<->invalid soundness flips, 802/806 =
  99.5% baseline coverage, and a timeout rate that *fell* 14.9% -> 4.2%. All 176 label changes are
  timeout<->decided (120 newly decided; 56 newly timing out, the priced-in cost of this fix's own
  adaptive-fuel reduction).
- **Detached driver over in-session generation.** An 11-hour run cannot survive a dispatch, so the
  driver was launched `setsid nohup` with its own gate, watchdog and backup/restore. It outlived
  the session that started it by three months and completed unattended.

## Plan Deviations

- **Phase 1** — `buildTableau` / `expandBranchWithFuel_traced` not updated to pass `maxBranches`
  explicitly *(skipped — Lean default parameter values make explicit threading unnecessary)*.
- **Phase 2** — `adaptiveFuel` implemented inline rather than as a named helper; fuel exposed via
  an optional `fuel : Nat := 500` parameter on `decideAutoAdaptive` *(altered)*.
- **Phase 2** — the plan's `IO.cancel`-only design was superseded by concurrent work's cooperative
  `abortRef`, which is strictly stronger; verified rather than rebuilt *(altered)*.
- **Phase 3** — c4 exact-count gate (`== 806`) replaced with the soundness gate above *(altered —
  the baseline is stale by ~525 commits; the replacement tests stronger properties)*.
- **Phase 3** — `parseFrameClass` gained a `dedekind` arm beyond the minimum needed to compile
  *(altered — one line, and without it `--frame-class dedekind` silently mislabels output)*.
- **Phase 4** — memory precondition lowered 20GB -> 12GB, and the RSS watchdog likewise *(altered
  — `earlyoom -m10 --prefer ^(lean|lake|claude|node|npm|opencode)$` on this host would kill the
  generator or the session before a 20GB ceiling was reached; observed peak 1.79GB, so neither
  bound binds)*.
- **Phase 4** — driver invokes `./.lake/build/bin/dataset_generator` directly rather than via
  `lake exe` *(altered — so RSS monitoring observes the generator, not the lake wrapper)*.
- **Phase 4** — the plan's "~77k formulas, 15-60 min" estimate was built on the June enumerator
  *(altered — 1,646,512 formulas at ~50/sec is ~11h; not a defect, per-formula work is bounded)*.
- **Phase 4** — final label counts taken by streaming the `.zst`-compressed dataset rather than by
  `grep` over a plain `.jsonl` *(altered — separate work compressed the file after generation)*.

## Verification

- Build: Success — full `lake build` green at exit 0, **3029 jobs**, zero `error:` across both
  captured streams. `BimodalTools` built explicitly as well (exit 0, 2052 jobs, zero errors),
  since a default `lake build` does not cover that non-default root.
- Sorry count: 0
- Vacuous count: 0 real occurrences. The contract's grep reports 2, both pre-existing and both
  genuine content rather than placeholders: `int_domain_universal ... := trivial`
  (`FormalSystem/Examples/TemporalStructures.lean:495`), a theorem whose statement is
  definitionally true, and `AnyPoint (_p _q : Point L F) : Prop := True`
  (`FormalSystem/Semantics/PointTransport.lean:215`), whose intended meaning *is* the trivial
  relation. This dispatch edited no `.lean` file, so neither can be attributable to it.
- Axiom count: 0 real declarations, not increased. The contract's grep reports 14, but every hit
  is wrapped prose inside a doc comment that happens to begin the line with the word "axiom"
  (e.g. `FormalSystem/MainResults.lean:14`, "axiom audit beside each result"), and 2 of the 14 are
  in `.md` files that are not Lean declarations at all. Declaration-level axiom profiles printed
  during the build show only the permitted `[propext, Classical.choice, Quot.sound]`.
- Tests: Passed — in-file cross-validation, prefilter and edge-case tests pass; c4 soundness gate
  PASS; plan compliance check skipped (no theorem identifiers in the Goals block, as expected for
  a tooling task with `Lean Intent: false`).
- Files verified: Yes

### c7 regeneration result

| Signal | Original failure | Final measured |
|---|---|---|
| Record 13,750 | hard stall, 3/3 attempts | passed; ran to end of enumeration |
| Record count | 13,749 (stalled) | **1,646,512** (119.7x) |
| Peak RSS | unbounded, +40MB/6s | **1,792,552 kB (1.79GB)** over 11h, vs a 15GB bar |
| Exit | never terminated | **exit 0**, driver logged `SUCCESS:` |

Final dataset integrity, re-verified in full at closeout against the `.zst` file: 1,646,512
lines, **zero** JSON parse failures, 1,646,512 unique ids and **zero** duplicates, labels
1,378,213 invalid / 218,972 timeout / 49,327 valid — an exact partition matching
`data/bmlogic-c7_metadata.json` field for field. No generator process remains.

## Impacts

- The c7 dataset is complete and usable for the first time; dependent work (tasks 231, 282, 296)
  is unblocked.
- The `maxBranches`/`branchesUsed` budget is now load-bearing well beyond this task: engine
  totality is proved relative to it, so the parameter is part of the decidability interface
  rather than a local safety valve.
- Any future generation run gets a reusable, session-independent harness in `run-c7-regen.sh`
  plus a soundness-based (not count-based) spot-check gate in `check-c4-spotcheck.py`.
- **The dataset's own feasibility targets are not met, and that is a dataset-quality question
  this task did not own**: the valid fraction is 2% against a `>=30%` target (the timeout rate,
  13%, does hold against its `<20%` target). The generator reports this itself. A 2%-valid
  corpus is thin for training a validity classifier, and deciding what to do about it is
  downstream work, not part of fixing the stall.

## Follow-ups

- The c7 valid fraction (2% vs a 30% target) warrants its own task: either the enumeration is
  dominated by structurally-invalid formulas that a prefilter should drop before labeling, or the
  target itself needs revisiting against the current enumerator.
- 218,972 c7 records (13%) are labeled `timeout` and carry no decision. Raising the wall-clock
  budget or the branch budget for just that slice would convert some of them; none of them are
  wrong, only undecided.
- The `.Dedekind` exhaustiveness arm added during Phase 3 is gone, because its premise was
  deleted upstream: `FrameClass` is now `{Base, Dense, ZTime, RTime}`
  (`FormalSystem/ProofSystem/Axioms.lean:505`), the `.Dedekind` constructor having been removed by
  later work, and `DatasetExport.lean` itself was relocated into
  `BimodalTools/DatasetGeneratorMain.lean`. The semantic half of that fix survives:
  `parseFrameClass` still maps `dedekind` to `.RTime` rather than silently degrading to `.Base`
  (`BimodalTools/DatasetGeneratorMain.lean:584`). Nothing to do — recorded so a reader does not
  hunt for a missing arm.
- This plan predates the `**Verification Tier**` per-phase field and declares none. Not
  retrofitted here (advisory-only, and the dispatch directive leaves the field as written).

## References

- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/plans/01_c7-labeling-bug.md`
- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/reports/01_c7-labeling-bug.md`
- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/handoffs/phase-4-handoff-20260824.md`
- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/logs/driver.log` — the `SUCCESS:` line and
  final label distribution
- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/logs/peak_rss_kb` — the 1,792,552 kB peak
- `data/bmlogic-c7_metadata.json` — record count, label counts, decision-method distribution
