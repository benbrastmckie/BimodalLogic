# Handoff after Phase 9 — task 947, gate one

> **SUPERSEDED ON ONE POINT, in the same dispatch that wrote this file.** Everything below about
> the escape clause is wrong: it records P6's escape as 771 against a 230 original and the clause
> as failing. P6 needs **no** escape — all three of its bridges fall to one run-A pattern applied
> three times — so run A reports an escape-free script at 34 invocations with `escape 0`, the
> escape clause is **satisfied**, and the whole-selection aggregate is **148 against 82**, not 144.
> The verdict is still RE-PLAN, now on the two length clauses alone. See
> `phase-10-handoff-20261129T0230Z.md`, which is current, and the `phase 9.1` commit.

- **Dispatch**: seq 14, session `sess_1795891539_05bd38`
- **Phases complete**: 1–9 of 12. **Run A is complete: all 19 selected entries are landed and
  measured.**
- **Tree state**: green. Full `lake build` through the guard: `exit_status=0`, 3029 jobs, zero
  `error:`, zero `warning:`. A forced scoped build of `BimodalLib.ProofMode.Complete` logs
  `checked 19 proof-mode script(s) for reference citation`, negative control still firing, no
  violation.
- **Read the Phase 6, 7 and 8 handoffs first.** Everything in all three still holds.

## The immediate next action

Phase 10: the run-B variants, under the excluded rule set, written **only where an excluded rule
actually changes the script** and reported entirely apart from run A. Nothing in Phase 10 or 11
can change the verdict; run A is closed and its figures are final.

## THE VERDICT IS DECIDED: RE-PLAN. All three GO clauses fail.

This is not a projection from a partial sweep any more. Run A is complete and every clause is
answerable with figures on the page.

| GO clause | Required | Measured | Verdict |
|---|---|---|---|
| Shorter in aggregate | script < hand | **144 against 82** (1.76× loss) | fails |
| Shorter for a clear majority | > half of 19 | **4 wins of 19** (plus 2 ties, 13 losses) | fails |
| No escape longer than its original | escape ≤ original | **P6: 771 against 230** (3.35×) | fails |

The hand aggregate of 82 reproduces the 82-invocation bar the plan fixed in advance, which is the
check that both sides were measured in one unit. The Rollback section states RE-PLAN is a
**successful completion** of this task, not a failure, and the dispatch requires
`requires_user_review` on it so no downstream proof-mode task is dispatched on the unrevised plan.

## The complete run-A measurement, 19 of 19

| # | entry | script | hand | ratio | outcome |
|---|---|--:|--:|--:|---|
| B1 | `identity` | 3 | 5 | 0.6 | **win** |
| B2 | `lceImpThm` | 4 | **0** | null | loss |
| B3 | `pairing` | 6 | 2 | 3.0 | loss |
| B4 | `casesRule` | 9 | 1 | 9.0 | loss |
| B5 | `classicalMerge` | 10 | 1 | 10.0 | loss |
| B6 | `em` | 2 | 2 | 1.0 | tie |
| M1 | `boxToPresent` | 3 | **0** | null | loss |
| M2 | `diamond4` | 8 | 16 | 0.5 | **win** |
| M3 | `modal5` | 4 | 6 | 0.666 | **win** |
| M4 | `tBoxToDiamond` | 4 | 12 | 0.333 | **win** |
| M5 | `modalDualityNeg` | 9 | 5 | 1.8 | loss |
| P1 | `perpetuity1` | 4 | 4 | 1.0 | tie |
| P2 | `perpetuity2` | 6 | 2 | 3.0 | loss |
| P3 | `perpetuity3` | 5 | 4 | 1.25 | loss |
| P4 | `perpetuity4` | 9 | 8 | 1.125 | loss |
| P5 | `perpetuity5` | 15 | **0** | null | loss |
| P6 | `perpetuity6` | 30 | 7 | 4.285 | loss, **escape 771** |
| P7 | `boxToFuture` | 4 | 3 | 1.333 | loss |
| P8 | `bridge1` | 9 | 4 | 2.25 | loss |

By fragment: Boolean 34 against 11, ModalBoolean 28 against 39 (the one fragment the mode wins),
Perpetuity 82 against 32. Outcomes: 14 `closed_by_rules`, 4 `closed_with_leaf_automation`, 1
`closed_with_term_escape`, 0 `not_closed`. Every entry closed; the mode is *adequate* in the sense
of reach and *inadequate* in the sense the gate measures.

**The structural cause, which the report must state rather than leave as a tone**: the hand proofs
are short in this unit *because the library has already factored its own work*. `perpetuity2`'s
body is two invocations because it is `perpetuity1` contraposed; `perpetuity5`'s is zero because it
is one composition of `perpetuity4` with `persistence`. A gate-one script may cite none of them, so
it rebuilds the composed structure every time. The comparison is a factored library against an
unfactored script, and that is worth saying plainly in the report, because it is also the obvious
shape of any revision: let scripts cite one another.

## The missing-rule list — eight unexercised run-A rules

Every one was assigned a home by the plan's `### Rule coverage check`, and every falsification is
a measurement, not an opinion. This is the report's spine and the plan now carries each correction
inline beneath that check.

1. **`lstart`** — unusable against a closed registered statement: lints as a no-op, `--wfail` fails
   the build. (Phase 6; the plan predicted this one.)
2. **`lleft`/`lright`** — assigned B5; they introduce a disjunction *goal* and the only selected
   entry with one is B6 `em`, unprovable by choosing a side. (Phase 6.)
3. **`lmodalCases`** — assigned M2; strips the goal's own `◇`, leaving `[◇φ] ⊢ φ` on a `◇` collapse.
   (Phase 7.)
4. **The plain core `ltemporalIntro`** — assigned P7. Two measurements, the second sharper than the
   first: `ltemporal_intro future using []` leaves `⊢[fc] φ` with an **empty** context; and the
   `△`/`▽` scope kinds *do not exist in the core form at all* —
   `ltemporal_intro always using [x] as y` is refused with ``expected `future` or `past` `` and
   compiles the moment an empty `keeping []` is added. (Phases 8 and 9.)
5. **`lsometimesCases`** — assigned P2 and P4; the three branches open and the present one closes
   in two invocations, but the past/future branches hand back `φ.somePast` / `φ.someFuture`, and
   `Formula.somePast φ` is `⊤ S φ` — a *since* formula, not an implication — so `lapply` is
   refused. Every `snce`/`untl` elimination (`lsince`, `luntil`, `expand`/`contract`) is **run B**.
   (Phase 8.)
6. **`lsometimesIntro`** — assigned P8; `bridge1`'s conclusion comes from *refuting* `□△φ`, so no
   time holds a witness for `▽¬φ`, and a `▽` introduction is exactly a witness rule. (Phase 9.)
7. **`lfold`** — assigned M5 and P8; M5 closed with `lunfold` alone and P8 uses neither, so it is
   exercised nowhere. (Phases 7 and 9.)

**The meta-finding behind all seven**: every home was assigned from the *shape of a rule's name
against the shape of an entry*, never from an attempted script. Seven of those guesses were wrong.
A coverage survey done that way cannot distinguish a rule the selection exercises from one it
merely sounds applicable to, and that is itself a gate-one finding about how to survey a rule set.

Three findings about the measurement rather than the rules: the six failure classes have no member
for "the mode has no rule for this leaf and automation is the right answer" (`missing_rule` is
carried as the closest fit, by B5, B6 and P8); the views tier earns no invocation anywhere in the
Boolean or ModalBoolean fragments; and a plain `lake build` does not surface the `Complete.lean`
sweep output, so **Phase 11's one-command sweep must force the aggregator** rather than rely on a
build.

**And one finding that vindicates the gate's own ruling, to be stated as prominently as the rest**:
`ltemporalIntroKeeping`, the single declaration admitted to run A from the excluded merge, is
load-bearing. Seven of the eight Perpetuity entries rest on it, and without it the `△` scope cannot
be named at all. The `## Decisions` admission has evidence now, not an argument — and the report
must still state the admission at the top, so a RE-PLAN is read as earned on a qualified rule set.

## Measurement method worth reusing in Phases 10–12

- **Escape size.** Each escape term was elaborated in its own position by a one-off `elab` tactic
  reading `Expr.sizeWithoutSharing` after `instantiateMVars`; the reference figure came from the
  same function over the declaration's `ConstantInfo.value?`. One function on both sides, the same
  discipline the length unit rests on. Figures: 271, 339, 161 against a reference value of 230.
- **The conversion offset is exactly one invocation**, systematically: `lstart h` becomes
  `intro fc φ` plus `lintro h`. P6 landed at 30 against the acceptance table's 29, P5 at 15
  against 13 (that one is +2 because the converted script also needs a second `·` bullet nesting).
- **`lintro` and `lapply` see through `Formula.diamond` and `Formula.neg` unaided**, which is why
  the `◇`-heavy scripts are short and why the views tier measures as dead weight.

## Verification discharge for Phase 9, as the dispatch directs

Same narrowing form, same resolution as Phases 7 and 8: `verify-touched.sh --task-dir <this task>
BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` resolved `SELECT: (none)` and classified
the path **OWED**, so NO APPLICABLE NARROWING FORM holds — the owed row is recorded undischarged in
`records/full-sweep-owed.jsonl` and the complete gate set is deferred to the once-per-batch close
(`verify-deploy.sh`), never forgiven. The fallback battery exits 1 on the same 4 NEW pre-existing
`core`-extension deploy/source-store skew failures under `.claude/scripts/tests/`.
`typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
