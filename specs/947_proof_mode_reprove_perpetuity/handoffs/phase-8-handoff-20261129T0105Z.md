# Handoff after Phase 8 — task 947, gate one

- **Dispatch**: seq 14, session `sess_1795891539_05bd38`
- **Phases complete**: 1–8 of 12 (four repair phases, the tree, Boolean, ModalBoolean, Perpetuity
  P1–P4 and P7)
- **Tree state**: green. Full `lake build` through the guard: `exit_status=0`, 3029 jobs, zero
  `error:`, zero `warning:`.
- **Read the Phase 6 and Phase 7 handoffs first.** Everything in both still holds; nothing in
  either has been falsified, and nothing below replaces them.

## The immediate next action

Phase 9: write P5 (`perpetuity5`), P6 (`perpetuity6`) and P8 (`bridge1`) into the same module,
`BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`, appending after P7. These are the
three hardest rows and the ones the verdict is most sensitive to. The P5 and P6 scripts already
exist in deduction form in `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean`
and convert the same way the P1–P4 ones did — **but P6 carries three raw term-mode escapes**
(inline `alwaysMp`/`alwaysNecessitation`/`modal_k_dist` terms), so its `escape` argument is not 0
and the gate's "no declaration needing a raw term-mode escape longer than its original" clause
bites exactly there. Size each escape and pass the real figure.

## What the gate measures so far — 16 of 19 entries

| # | entry | script | hand | ratio | outcome |
|---|---|--:|--:|--:|---|
| B1 | `identity` | 3 | 5 | 0.6 | win |
| B2 | `lceImpThm` | 4 | **0** | null | loss |
| B3 | `pairing` | 6 | 2 | 3.0 | loss |
| B4 | `casesRule` | 9 | 1 | 9.0 | loss |
| B5 | `classicalMerge` | 10 | 1 | 10.0 | loss |
| B6 | `em` | 2 | 2 | 1.0 | tie |
| M1 | `boxToPresent` | 3 | **0** | null | loss |
| M2 | `diamond4` | 8 | 16 | 0.5 | win |
| M3 | `modal5` | 4 | 6 | 0.666 | win |
| M4 | `tBoxToDiamond` | 4 | 12 | 0.333 | win |
| M5 | `modalDualityNeg` | 9 | 5 | 1.8 | loss |
| P1 | `perpetuity1` | 4 | 4 | 1.0 | tie |
| P2 | `perpetuity2` | 6 | 2 | 3.0 | loss |
| P3 | `perpetuity3` | 5 | 4 | 1.25 | loss |
| P4 | `perpetuity4` | 9 | 8 | 1.125 | loss |
| P7 | `boxToFuture` | 4 | 3 | 1.333 | loss |

Running total **90 script against 71 hand**: four wins, two ties, ten losses. The three remaining
entries have hand lengths P5 **0**, P6 7, P8 4 — 11 of the 82-invocation bar, against which P6's
own script was 29 tactic invocations in deduction form, so **the aggregate and the majority count
are both already decided against GO and P5/P6 will widen the gap**. Write the shortest honest
script and record what it measures; do not steer toward GO. The plan's Rollback section states
RE-PLAN is a successful completion of this task.

## The missing-rule list as it stands — six unexercised run-A rules

Each was assigned a home by the plan's `### Rule coverage check` and each is falsified by a
measurement, not by an opinion. This is the report's spine.

1. **`lstart`** — unusable against a closed registered statement: lints as a no-op and `--wfail`
   fails the build. (Phase 6, and the plan predicted it.)
2. **`lleft`/`lright`** — assigned to B5; they introduce a disjunction *goal* and the only selected
   entry with one is B6 `em`, unprovable by choosing a side. (Phase 6.)
3. **`lmodalCases`** — assigned to M2; it strips the goal's own `◇`, leaving `[◇φ] ⊢ φ` on a `◇`
   collapse. `keeping [h]` only widens that to `[◇φ, ◇◇φ] ⊢ φ`. (Phase 7.)
4. **The plain core `ltemporalIntro`** — assigned to P7; `ltemporal_intro future using []` leaves
   `⊢[fc] φ` with an **empty** context, dropping the `□φ` premise. (Phase 8.)
5. **`lsometimesCases`** — assigned to P2 and P4; the three branches open, the present one closes
   in two invocations, and the past/future branches hand back `φ.somePast` / `φ.someFuture`, where
   `Formula.somePast φ` is `⊤ S φ`, a *since* formula and not an implication, so `lapply` is
   refused. Every `snce`/`untl` elimination (`lsince`, `luntil`, `expand`/`contract`) is **run B**.
   (Phase 8.) **This one touches the ruling itself**: task 946 is a hard dependency of the gate and
   its three-way elimination turns out to need the excluded set to be usable at all.
6. **`lfold`** — not falsified, narrowed: its whole coverage now rests on P8, since M5 needed
   `lunfold` alone. Settle it in Phase 9.

Beside those, two findings about the measurement rather than the rules: the six failure classes
have no member for "the mode has no rule for this leaf and automation is the right answer"
(`missing_rule` is carried as the closest fit), and the views tier earns no invocation anywhere in
the Boolean or ModalBoolean fragments — M2 and M5 both close without one.

**And one positive finding that must be stated as prominently as the rest**: the one admitted
declaration, `ltemporalIntroKeeping`, is load-bearing and now has evidence rather than an
argument. Without it P1, P3, P4 and P7 all record `not_closed` — four of the eight Perpetuity rows
and three of the four mandated principles in that group.

## Three things Phase 8 established that a successor should rely on

1. **The acceptance figures are offset by exactly one, systematically.** `lstart h` becomes
   `intro fc φ` plus `lintro h`. The acceptance table's P1 3, P2 5, P3 4, P4 8 are 4, 6, 5, 9
   here. P5's 13 and P6's 29 will be 14 and 30 unless the script changes.
2. **`lintro` and `lapply` see through `Formula.diamond` and `Formula.neg` unaided.** No `lunfold`
   is needed to open a `◇` goal or apply a `¬`-headed fact. This is what makes the `◇`-heavy
   scripts short, and it is why the views tier measures as dead weight so far.
3. **A plain `lake build` does not surface the `Complete.lean` sweep output** — its `logInfo` lines
   appear only when that module is re-elaborated, so a cached build reports nothing and a green
   sweep is indistinguishable from a skipped one. `touch BimodalLib/ProofMode/Complete.lean` then
   build it scoped. **Phase 11's one-command sweep must force the aggregator**, not rely on a
   plain build.

## Verification discharge for Phase 8, recorded as the dispatch directs

`verify-touched.sh --task-dir <this task> BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`
again resolved `SELECT: (none)` and classified the path **OWED**, so the NO APPLICABLE NARROWING
FORM condition holds: the owed row is recorded undischarged in `records/full-sweep-owed.jsonl` and
the complete gate set is deferred to the once-per-batch close (`verify-deploy.sh`), never
forgiven. The fallback battery exits 1 on 4 NEW failures, all under `.claude/scripts/tests/`, all
the same pre-existing `core`-extension deploy/source-store skew established in Phase 7
(`test-task-lookup-lib.sh`: `task-lookup-lib.sh not found (mode=source-store)`). One of Phase 7's
five passed this run, which is itself evidence these are concurrency-sensitive sibling artefacts.
`typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
