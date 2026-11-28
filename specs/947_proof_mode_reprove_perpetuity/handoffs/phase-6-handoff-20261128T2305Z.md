# Handoff after Phase 6 — task 947, gate one

- **Dispatch**: seq 12, session `sess_1795891539_05bd38`
- **Phases complete**: 1, 2, 3, 4, 5, 6 of 12 (all four repair phases, the tree, the Boolean fragment)
- **Tree state**: green. `lake build BimodalLib BimodalLibTest` succeeds with no warning under `--wfail`.
- **Last commit**: `ed706dca8`

## The immediate next action

Phase 7: write M1–M5 into `BimodalLib/ProofMode/ModalBoolean/Base.lean`, which exists as a
building skeleton with its imports already correct. Copy the shape of
`BimodalLib/ProofMode/Boolean/Base.lean`, which is the worked precedent for every remaining
script phase: `#reprove_record … in reprove <entry> as <name> := by intro fc …` followed by
`#compare_record <name> <entry> kind "hand"`.

## The reference lengths, already derived — do not re-measure

All 19, in the schema's unit of tactic invocations, measured with `declTacticCount` over each
fully-qualified registry name. These replace the plan's non-blank-line figures, and the plan's
`## The Selection, Fixed` table now carries them.

| | B1 | B2 | B3 | B4 | B5 | B6 | M1 | M2 | M3 | M4 | M5 | P1 | P2 | P3 | P4 | P5 | P6 | P7 | P8 |
|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| hand | 5 | **0** | 2 | 1 | 1 | 2 | **0** | 16 | 6 | 12 | 5 | 4 | 2 | 4 | 8 | **0** | 7 | 3 | 4 |

Aggregate **82 across 19 entries**, mean 4.3. Three zero-denominator rows — B2, M1, P5 — and
**B4 is not one** (the plan said it was).

## What the gate measures so far

| # | entry | script | hand | ratio | outcome |
|---|---|--:|--:|--:|---|
| B1 | `identity` | 3 | 5 | 0.6 | win |
| B2 | `lceImpThm` | 4 | 0 | null | loss |
| B3 | `pairing` | 6 | 2 | 3.0 | loss |
| B4 | `casesRule` | 9 | 1 | 9.0 | loss |
| B5 | `classicalMerge` | 10 | 1 | 10.0 | loss |
| B6 | `em` | 2 | 2 | 1.0 | tie |

Boolean fragment aggregate **34 against 11**: one win, one tie, four losses. **On the evidence so
far the verdict points at RE-PLAN**, which the plan's Rollback section states is a successful
completion of this task rather than a failure. Do not steer the remaining scripts toward GO; the
cause of the losses is structural and is stated in the Phase 6 annotation.

## Things a successor must know before writing a script

1. **`lclose` forces `noncomputable reprove`.** `noncomputable` goes on the `reprove` command,
   inside the `#reprove_record … in` wrapper, not on the wrapper. Pinned in
   `Tests/BimodalLibTest/PairingNoncomputableTest.lean`.
2. **A non-`closed_by_rules` outcome requires a failure class.** `failure "none"` against
   `closed_with_leaf_automation` is refused by the emitter. B5 and B6 carry `missing_rule`, on
   the reading that the mode has no rule for a classical propositional leaf;
   `automation_too_weak` would be wrong because the automation worked.
3. **Both lengths are derived; the commands no longer take `tactics` or `lengths`.** The syntax
   is `#reprove_record <decl> stage <s> outcome <s> failure <s> escape <n> in <command>` and
   `#compare_record <script> <reference> kind <s>`.
4. **Never `lstart`.** On a closed registered statement it lints as a no-op and `--wfail` fails
   the build. Open with `intro` over the statement's binders, then `lintro`.
5. **Re-pin the cost baseline after any phase touching `BimodalLib/Diagnostics`,
   `FormalSystem/Automation/ProofMode`, `FormalSystem/Theorems/ProofMode` or the cost probe.**
   The plan's "one re-pin, after Phase 3" decision is falsified; three re-pins so far. Check
   `bash scripts/proof-mode-cost-baseline.sh` exit status at the end of every such phase.
6. **`typst-sync-check.sh --counts-only` is the blocking pre-commit gate** and moves whenever a
   file under `Tests/` is added or grows. `bash scripts/typst-sync-check.sh --fix` regenerates
   `typst/generated/status.typ`; stage it yourself.
7. **`git-commit-scoped.sh` silently drops out-of-scope paths.** Read its WARN lines on every
   commit and widen `specs/state.json`'s `file_scope` when it fires. It did fire, on the three
   relocated test paths.

## Findings owed to the Phase 12 report's missing-rule list

- `lstart` is unusable against a closed registered statement (`script_too_awkward`).
- `lleft`/`lright` **cannot be exercised anywhere in run A**: they introduce a disjunction goal,
  and the only selected entry with one is B6 `em`, unprovable by choosing a side. The plan's own
  rule-coverage check assigns them to B5, which cannot exercise them.
- The six failure classes have no member for "the mode has no rule for this leaf and automation
  is the right answer"; `missing_rule` is carried as the closest fit and reads as a defect where
  the measurement is a design boundary.
- The cost baseline's one script-against-hand row was a **unit** error: tactic invocations against
  constructor applications, reported as a ratio of 1.0. Derived in one unit it is a 1.5× loss.
- 31 of the probe's 57 declared tactic lists were wrong, the whole `lintro`/`lexact` ladder among
  them.

## Open plan defects, resolved in execution and recorded inline

- **Phase 3 is internally inconsistent** on the zero-denominator case: its task bullet asks for an
  invariant admitting a null at `hand_proof_length = 0`, its verification bullet asks that such a
  record be refused, and Phase 9 requires it to be emitted. Resolved in favour of the task bullet
  and the plan's `## Decisions` section. See the Phase 3 annotation.
- **Phase 2's declared test path** would have added an unenumerated `BimodalTest -> BimodalLib`
  library edge; relocated to `Tests/BimodalLibTest/PairingNoncomputableTest.lean`.
