# Task 282 Handoff — c9 Probe Run, NO-GO for Both c8 and c9

**Date**: 2026-11-28
**Session**: sess_1795928697_7364fb (dispatch 5)
**Status**: BLOCKED pending a user decision

## Immediate Next Action

None available to an agent. Answer the `user_decision` in `.orchestrator-handoff.json` first. A
re-dispatch under the same conditions would re-measure the same walls and return the same verdict.

## What Closed This Dispatch

- **Phase 2 [COMPLETED]** — the probe that had been deferred across prior dispatches. Verdict
  **NO-GO for c9 and for c8**.
- **Phase 4 [COMPLETED]** — NO-GO branch executed; `run_c9` stays stratified as settled.
- **Phase 5 [COMPLETED WITH EXCLUSIONS]** — its own conditional gate closed, as the plan directs.
- **Phase 6 [COMPLETED]** — the previously-deferred doc remainder turned out to depend on a
  decision, not on regenerated output, so it became doable.
- **Phase 3 [BLOCKED]**, **Phase 7 [BLOCKED]** — blocker entries written in the plan.

## The Measurement (state of record)

Enumerated population per exact level (3 atoms, modal <= 2, temporal <= 2, with duals), read from
the generator's own `[enum]` output: L3 684, L4 7,852, L5 75,851, L6 682,504, L7 6,115,038,
cumulative 6,881,929. Growth ratio 8.96-9.00x across L5->L6->L7, so L8 ~= 55M and L9 ~= 490M.

Enumeration accumulates every level into one array and runs no dedup until it finishes, at a
measured 1.1 KiB resident per formula. The probe hit 7.1 GiB RSS at level 7 in 13 seconds and was
killed by its own cap. **c8 needs ~65 GiB, c9 ~580 GiB, on a 30 GiB machine.** Secondary walls:
pre-dedup checkpoint ~14 GiB (c8) / ~125 GiB (c9) at a measured 207 bytes/formula, and JSONL
~150-250 GiB (c8) / ~2 TiB (c9), against ~19 GiB free on a 96%-full volume.

Pipeline shrink measured at c5: 84,387 enumerated -> 80,245 structural dedup -> 99,068 after dual
enrichment -> 32,160 after atom-permutation canonicalization (3.0x). That canonicalization is a
step in `DatasetGeneratorMain`, after enumeration completes, so it cannot relieve the memory peak.

The full record lives in `run_c9`'s NOTE in `scripts/run_dataset_generation.sh`.

## Corrections to Carried Claims

- The `~11M formulas / >12h` c9 estimate was wrong in **magnitude** (~50x), not merely in timing.
- `run_c8`'s "~1.7M formulas at level 8, 60-90 min" premise is wrong by more than an order of
  magnitude. c8 was treated as a GO-by-default regeneration by the plan; it is not.
- The dispatch's framing that **disk** would bind the verdict is not what the measurement found:
  RAM binds first, and it binds at c8, not c9.
- `data/**` is gitignored, so this task's two README edits are untracked — a standing condition
  the 2026-07-14 pass had already recorded.

## Key Decisions

- Probed by reading the generator's existing instrumentation rather than extending
  `EnumBenchmarkMain.lean`: `file_scope` excludes `BimodalTools/`, and the harness's own
  accumulate-all-levels structure would hit the same wall it was being asked to measure.
- c9 stratified retention is documented as **settled**, not pending a probe. The probe has run.
- The HF card's c8 "(partial)" label was kept and explained rather than dropped.
- No estimate was adjusted to make a run look feasible; the partial c8 was not relabelled
  exhaustive.

## Deviations

Recorded inline on the plan's checklist items for Phases 2, 3, 4, 5, 6 and 7, and collected in
`summaries/01_exhaustive-enumeration-summary.md`'s `## Plan Deviations`.
