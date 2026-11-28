# Handoff after Phase 7 — task 947, gate one

- **Dispatch**: seq 14, session `sess_1795891539_05bd38`
- **Phases complete**: 1–7 of 12 (four repair phases, the tree, Boolean, ModalBoolean)
- **Tree state**: green. Full `lake build` through the guard: `exit_status=0`, 3029 jobs, zero
  `error:`, no warning under `--wfail`, and the touched module's `.olean` is newer than its source.
- **Everything in the Phase 6 handoff still holds.** Read
  `handoffs/phase-6-handoff-20261128T2305Z.md` first: its seven "things a successor must know"
  were all confirmed again here, none was falsified, and nothing below replaces them.

## The immediate next action

Phase 8: write P1–P4 and P7 into `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`,
which exists as a building skeleton with its imports already correct. Both landed fragments are
worked precedents; `BimodalLib/ProofMode/ModalBoolean/Base.lean` is the closer one, because the
Perpetuity entries open modal and temporal scopes the way M3/M4 do.

## What the gate measures so far — 11 of 19 entries

| # | entry | script | hand | ratio | outcome |
|---|---|--:|--:|--:|---|
| B1 | `identity` | 3 | 5 | 0.6 | win |
| B2 | `lceImpThm` | 4 | **0** | null | loss |
| B3 | `pairing` | 6 | 2 | 3.0 | loss |
| B4 | `casesRule` | 9 | 1 | 9.0 | loss |
| B5 | `classicalMerge` | 10 | 1 | 10.0 | loss |
| B6 | `em` | 2 | 2 | 1.0 | tie |
| M1 | `boxToPresent` | 3 | **0** | null | loss |
| M2 | `diamond4` | 9 | 16 | 0.562 | win |
| M3 | `modal5` | 4 | 6 | 0.666 | win |
| M4 | `tBoxToDiamond` | 4 | 12 | 0.333 | win |
| M5 | `modalDualityNeg` | 9 | 5 | 1.8 | loss |

Running total **63 script against 50 hand**: four wins, one tie, six losses. The fragments run
opposite ways and the reason is structural, not a defect in any script: a Boolean hand proof
reaches a term-level combinator in one or two invocations and a script must walk the same
structure, while a modal hand proof assembles axiom instances and necessitations by hand and the
scope rules collapse exactly that. **The verdict still points at RE-PLAN** on aggregate and on the
majority count. Do not steer the remaining scripts toward GO; write the shortest honest script and
record what it measures. The plan's Rollback section states RE-PLAN is a successful completion of
this task.

The eight unmeasured entries have hand lengths 4, 2, 4, 8, **0**, 7, 3, 4 (P1–P8) — 32 of the
82-invocation bar. Three zero-denominator rows are already spent (B2, M1, P5 remains).

## Three findings added to the Phase 12 missing-rule list

- **`lmodal_cases` cannot be exercised anywhere in run A, and M2 is not its home.** It is the
  tactic entry to `diamondConsequence` (`◇A`, `□(A → B)` ⊢ `◇B`), so it strips the goal's own `◇`
  and leaves `[A] ⊢ B`. Measured on M2: `lmodal_cases h as hEvent` leaves `[◇φ] ⊢ φ`, and
  `◇φ → φ` is not valid; `keeping [h]` only widens that to `[◇φ, ◇◇φ] ⊢ φ`. **Do not assume P4
  rescues it** — a probe on P4's shape `(▽φ).diamond.imp φ.diamond` leaves `[▽φ] ⊢ φ` under the
  same stripping. If P4's script does reach it, say so and correct the finding; if it does not,
  `lmodalCases` joins `lstart` and `lleft`/`lright` as an unexercised run-A rule.
- **The views tier closed M2, which was selected as a derivation-tier row.** The gate's
  views/derivation split must be read off the records' `distinct_tactics`, never off the
  selection's stated reasons.
- **The plan's `### Rule coverage check` assigned every home from name shape, not from an
  attempted script**, and two of its guesses are now falsified (`lleft`/`lright` at B5,
  `lmodalCases` at M2) with a third narrowed (`lfold`'s whole coverage now rests on P8). That is
  itself a gate-one finding about how a rule set should be surveyed, and it is owed to the report.
  The corrected assignments are recorded inline in the plan beneath that check.

## Four things Phase 7 established that a successor should rely on

1. **The no-citation check now has positive evidence.** `-- build BimodalLib.ProofMode.Complete`
   logs `checked 11 proof-mode script(s) for reference citation` with the negative control still
   firing. That closes Phase 5's honest limit (`checked 0`), and it covers three entries that
   reprove `FormalSystem.Theorems.Perpetuity` declarations — the exact namespace the check bans.
   Every Perpetuity script in Phases 8–9 is in that namespace too, so run this module's build, not
   only the fragment module's, at each phase end.
2. **`intro fc φ` then `lintro` works unchanged on a modal statement**, and `intro` does introduce
   the implicit `{fc : FrameClass}`. Every M-script opens that way.
3. **`lunfold <view>` and `lunfold <view> at h` are the reach-around for a `neg`-headed goal or
   hypothesis**, and `lintro`/`lapply` then see through `neg` to `imp` without a further unfold.
   `neg` and `diamond` are both registered views (`FormalSystem/Tactic/TemporalFormulaViews.lean`).
   This is what made M2 and M5 closable at all.
4. **This fragment needed no leaf automation**: all five are `closed_by_rules` with
   `failure "none"`, so the Phase 6 trap (the emitter refusing `failure "none"` against
   `closed_with_leaf_automation`) did not fire here. It will fire again the moment a script
   reaches for `lclose`.

## Verification discharge for Phase 7, recorded as the dispatch directs

The narrowing form run was `verify-touched.sh --task-dir <this task>
BimodalLib/ProofMode/ModalBoolean/Base.lean`. It resolved `SELECT: (none)` and classified that
path **OWED** — no map row, no class row — so the NO APPLICABLE NARROWING FORM condition holds:
the owed row is recorded undischarged in `records/full-sweep-owed.jsonl` and the complete gate set
is deferred to the once-per-batch close (`verify-deploy.sh`), never forgiven. The fallback
`--cost-class free` battery it ran exits 1 on 5 NEW failures, all under `.claude/scripts/tests/`;
cause established directly, not assumed — `test-task-lookup-lib.sh` reports
`task-lookup-lib.sh not found (mode=source-store): agent-system/extensions/core/scripts/lib/task-lookup-lib.sh`,
the deployed/source-store skew this dispatch's banner flagged for the `core` extension.
Pre-existing, branch-wide, outside this phase's edit scope. `typst-sync-check.sh --counts-only`
exits 0 with `MISMATCH_COUNT=0`.
