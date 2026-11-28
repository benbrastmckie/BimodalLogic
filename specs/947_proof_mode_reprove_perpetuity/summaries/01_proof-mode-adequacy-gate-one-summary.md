# Implementation Summary: Task #947

- **Task**: 947 - proof_mode_reprove_perpetuity (M3, gate one: first fragment sweep)
- **Status**: [IN PROGRESS]
- **Started**: 2026-11-28T23:10:00Z
- **Completed**: 2026-11-29T02:40:00Z
- **Effort**: ~3.5 hours (dispatch 14; phases 7-10 of 12)
- **Dependencies**: 946, 955, 961, 971, 973, 1001 (all completed); M18 library layout and registry
- **Artifacts**: plans/01_proof-mode-adequacy-gate-one.md, reports/01_proof-mode-adequacy-gate-one.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

This dispatch landed the gate's entire measurement: run A over all 19 selected library entries
(phases 7, 8, 9) and run B over the same selection under the excluded rule set (phase 10), each
entry paired by `reprove` against the type of its registered statement and carrying a
`#reprove_record` and `#compare_record`. Ten of the plan's twelve phases are now complete; the
one-command sweep and the report remain. **The gate's outcome is decided and it is RE-PLAN**, on
two of the three GO clauses, with the third satisfied.

## What Changed

- `BimodalLib/ProofMode/ModalBoolean/Base.lean` — the five run-A scripts M1–M5 (`boxToPresent`,
  `diamond4`, `modal5`, `tBoxToDiamond`, `modalDualityNeg`) with a record pair each, plus the
  fragment's measured findings.
- `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` — the eight run-A Perpetuity scripts
  P1–P8 (`perpetuity1`…`perpetuity6`, `boxToFuture`, `bridge1`) with a record pair each; the `RunB`
  namespace with two run-B variants; and the 19-entry run-B disposition table.
- `specs/947_proof_mode_reprove_perpetuity/plans/01_proof-mode-adequacy-gate-one.md` — phases 7–10
  marked `[COMPLETED]` with their measured results, deviations annotated inline, and the plan's own
  `### Rule coverage check` corrected where measurement falsified it.

No file under `FormalSystem/Examples/` was touched, as the description requires. No script cites
its reference proof or anything under `FormalSystem.Theorems.Perpetuity`: the build-time check
reports `checked 21 proof-mode script(s) for reference citation` with its negative control still
firing.

## Decisions

- **Run A reports the escape-free P6, not the shorter escape variant.** P6 first landed as the
  acceptance script converted verbatim, with three raw term-mode escapes elaborating to 771 against
  a reference whose entire elaborated value is 230 — on which the gate would have failed all three
  clauses. All three escapes proved unnecessary: each falls to one pattern applied three times
  (take the scope operator off the fact with `ltemporal_intro … using`, hand the propositional leaf
  to `lclose`). The escape-free script is 34 invocations with `escape 0`. It is what run A reports,
  because an escape is by definition outside the rule set the gate measures; the escape variant's
  figures are kept beside it so the clause is answerable in both directions.
- **M5 keeps its plan-mandated `lunfold` even though the proof closes without it.** The selection
  fixes M5 as the fragment's views-tier row, and a mandated row that exercises nothing measures
  nothing. Both figures are reported: 9 with the views step, 8 without.
- **Every falsified coverage assignment was recorded as a measurement, not worked around.** Seven
  run-A rules the plan assigned homes to are not exercised by the fixed selection, each with a
  probe behind the claim rather than an argument.

## Plan Deviations

- **Phase 8, P7** altered: the plan requires the plain core `ltemporal_intro future`, no `keeping`.
  That form cannot prove `boxToFuture` — `ltemporal_intro future using []` leaves `⊢[fc] φ` with an
  empty context, dropping the `□φ` premise — so the script uses the `keeping` form.
- **Phase 9, P8** altered: the plan requires `lsometimes … using` plus `lunfold`/`lfold`. Neither is
  reachable: `bridge1`'s conclusion comes from *refuting* `□△φ`, so no time holds a witness for
  `▽¬φ`, and a `▽` introduction is exactly a witness rule. The script contraposes instead.
- **Phase 7, M2** altered: the plan's reason for the entry is `lmodal_cases`, which cannot close it
  — it strips the goal's own `◇`, leaving `[◇φ] ⊢ φ`. The script opens both `◇`s with `lintro` and
  carries `□¬φ` into a `□` body through modal 4.
- **Phase 10 scope narrowed**: only one of the three declared fragment modules was modified, because
  no excluded rule shortens any Boolean or ModalBoolean entry. Each is recorded `=` with its reason.
- **Phase 10 Scope Hypothesis falsified**: the plan estimated 8–12 of 19 entries would be shortened
  by an excluded rule. The measured count is **2**.

Two corrections were landed as their own sub-step commits rather than folded in silently, because
both changed figures the verdict rests on: `phase 7.1` (M2 and M5 carried an unnecessary `lunfold`)
and `phase 9.1` (P6 needs no term-mode escape).

## Verification

- Build: Success. Full `lake build` through the guard at each phase end — `exit_status=0`, 3029
  jobs, zero `error:`, zero `warning:` under `--wfail`, with each touched module's `.olean` newer
  than its source.
- Sorry count: 0
- Vacuous count: 0
- Axiom count: unchanged (every script's recorded axiom set is
  `[propext, Classical.choice, Quot.sound]`, which is the library's existing profile)
- Tests: the existing acceptance tests in
  `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` pass unchanged; no phase
  edits that file and the green full build covers it.
- No-citation check: `checked 21 proof-mode script(s) for reference citation`, negative control
  fires, no violation.
- `bash scripts/typst-sync-check.sh --counts-only`: exit 0, `MISMATCH_COUNT=0`, at every phase.
- Files verified: Yes
- **Full gate set deferred, not forgiven.** Per this dispatch's batch-gate directive, each phase
  ran the narrowing `verify-touched.sh --task-dir … <path>`. Every touched path resolved
  `SELECT: (none)` and classified **OWED** — no map row, no class row — so the NO APPLICABLE
  NARROWING FORM condition held and each owed row is recorded undischarged in
  `records/full-sweep-owed.jsonl` for the once-per-batch close (`verify-deploy.sh`). The fallback
  battery exits 1 on 4–5 NEW failures, all under `.claude/scripts/tests/` and none reachable from a
  `BimodalLib` `.lean` edit; cause established directly rather than assumed —
  `test-task-lookup-lib.sh` reports
  `task-lookup-lib.sh not found (mode=source-store): agent-system/extensions/core/scripts/lib/task-lookup-lib.sh`,
  the deployed/source-store skew this dispatch's own banner flagged for the `core` extension. The
  failing set drifts run to run, which is further evidence it is a concurrency-sensitive sibling
  artefact. Phase 10's battery never started: it queued behind the `specs/.gate-lock` mutex held by
  a concurrently running `verify-deploy` Gate 8 — the very once-per-batch close the directive
  defers to — and was torn down after 480 seconds of `gate-lock-host waiting` rather than left
  blocking, its OWED resolution having already been read from the resolution summary.

## The gate's outcome

| GO clause | Required | Measured | Verdict |
|---|---|---|---|
| Shorter in aggregate | script < hand | **148 against 82** (1.80×) | **fails** |
| Shorter for a clear majority | > half of 19 | **4 wins of 19** (2 ties, 13 losses) | **fails** |
| No escape longer than its original | escape ≤ original | no run-A entry needs an escape | satisfied |

Run B: 146 against 82, 4 wins of 19 — it changes neither failing clause. By fragment, run A:
Boolean 34 against 11, ModalBoolean 28 against 39 (the one fragment the mode wins), Perpetuity 86
against 32. Outcomes: 15 `closed_by_rules`, 4 `closed_with_leaf_automation`, 0
`closed_with_term_escape`, 0 `not_closed` — **every entry closed**. The hand aggregate of 82
reproduces the bar the plan fixed in advance, which is the check that both sides were measured in
one unit.

The structural cause is worth stating plainly: the hand proofs are short in this unit *because the
library has already factored its own work*. `perpetuity2`'s body is two invocations because it is
`perpetuity1` contraposed; `perpetuity5`'s is zero because it is one composition of `perpetuity4`
with `persistence`. A gate-one script may cite none of them, so it rebuilds the composed structure
every time. The comparison is a factored library against an unfactored script — which is also the
obvious shape of any revision.

## Impacts

- Phases 11 and 12 remain: the one-command sweep, and the report with its verdict at
  `docs/development/proof-mode-adequacy-perpetuity.md`. All measurement they need is now landed and
  committed, so neither has to re-derive a figure.
- **The verdict being RE-PLAN holds fourteen later records until their plans are revised**, which is
  the branch the description's ruling exists to keep reachable. The plan's Rollback section states
  RE-PLAN is a successful completion of this task rather than a failure, and the description
  requires `requires_user_review` on it so no downstream proof-mode task is dispatched on an
  unrevised plan.
- **M17's own comparison cannot be settled on this selection.** The excluded rewriting tactics save
  two invocations across all 19 entries, because
  `FormalSystem/Tactic/FormulaPositions.lean`'s `positionNames` registers no argument position for
  `always` or `sometimes`; measured, `lsimp only [doubleNegationIff] at h` against `h : △¬¬φ` is
  refused with `lsimp made no decreasing change with the supplied rules`. Every remaining bridge in
  the Perpetuity fragment is a step *inside* an `△` scope, exactly where the tier cannot reach.
  That is a fact about the comparison, not a verdict on the tactics, and it is owed to M17's record.
- **The one admitted declaration is load-bearing.** `ltemporalIntroKeeping` carries seven of the
  eight Perpetuity entries, and without it the `△` scope cannot be named at all — the core
  `ltemporalIntro` accepts only `future` and `past`. The prior decision's admission now has
  evidence instead of an argument, and the report must state it at the top beside the ruling so a
  RE-PLAN is read as earned on a qualified rule set.

## Follow-ups

- Phase 11 (the sweep command) and Phase 12 (the report and verdict) are outstanding.
- The missing-rule list owed to the report has eight members, each with a measurement behind it:
  `lstart`, `lleft`/`lright`, `lmodalCases`, the plain core `ltemporalIntro`, `lsometimesCases`,
  `lsometimesIntro`, and `lfold`. Behind all of them is one meta-finding — every home in the plan's
  `### Rule coverage check` was assigned from the shape of a rule's name against the shape of an
  entry, never from an attempted script, and seven of those guesses were wrong.
- Two findings about the measurement rather than the rules: the six failure classes have no member
  for "the mode has no rule for this leaf and automation is the right answer" (`missing_rule` is
  carried as the closest fit by B5, B6, P6 and P8); and a plain `lake build` does not surface
  `BimodalLib/ProofMode/Complete.lean`'s sweep output, so Phase 11's sweep must force the
  aggregator rather than rely on a build.
- `BimodalLib/INDEX.md`'s `## Second proofs` count has moved by 21 rows and is regenerated once in
  Phase 12, as the plan declares.

## References

- `specs/947_proof_mode_reprove_perpetuity/plans/01_proof-mode-adequacy-gate-one.md`
- `specs/947_proof_mode_reprove_perpetuity/reports/01_proof-mode-adequacy-gate-one.md`
- `specs/947_proof_mode_reprove_perpetuity/handoffs/phase-7-handoff-20261129T0020Z.md`
- `specs/947_proof_mode_reprove_perpetuity/handoffs/phase-8-handoff-20261129T0105Z.md`
- `specs/947_proof_mode_reprove_perpetuity/handoffs/phase-9-handoff-20261129T0145Z.md`
- `specs/947_proof_mode_reprove_perpetuity/handoffs/phase-10-handoff-20261129T0230Z.md`
- `BimodalLib/ProofMode/ModalBoolean/Base.lean`
- `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`
