# Implementation Summary: Task #948

- **Task**: 948 - proof_mode_reprove_temporal_slice
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T20:26:00Z
- **Completed**: 2026-11-30T03:58:00Z
- **Effort**: ~3 hours against a 17-hour plan; all 10 phases closed
- **Dependencies**: 947, 949, 950, 972 — all recorded completed
- **Artifacts**: plans/01_gate-two-temporal-sweep.md, reports/01_gate-two-temporal-sweep-selection.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gate two measured the linear-time proof-mode rule set against 38 registered statements fixed in
the plan before any script was written. **33 landed and 5 are excluded on measured evidence**, as
33 proof-mode scripts across six modules under `BimodalLib/ProofMode/`, each paired by `reprove`
with the type of its registered statement and citing nothing it is measured against. One command
now reproduces both gates, reports gate two's two tiers separately against a committed coverage
ratchet, and refuses a coverage fall or a hand-edited tier column. The report
(`docs/development/proof-mode-adequacy-temporal.md`) carries per-entry measurements for all 38
selected entries, 16 missing-rule items each with a proposed follow-up, and the apparatus finding
that a coverage figure read off the dataset counts only what closed.

The headline result is that gate one's single aggregate was the wrong unit, and taking it
correctly reverses the sign: **tier I (adequacy) is 17 entries at script 142 against hand 160 —
shorter in aggregate — while losing on 10 of its 17 individual rows**; tier II (packaging) is 16
entries at 118 against 89. Folding them gives 260 against 249, a loss, and hides that the three
largest wins in the selection are all circular.

## What Changed

- `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean` — created; 7 entries (the expansion pair at
  `ZTime` and frame-parametrically, the Z1 backward-induction schema, the discreteness witness
  through its `noncomputable` leaf route, `noBlockingTriple`, the unfolding table's forward half)
- `BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean` — created; 5 entries (the `△`
  double-negation pair, the future and past K-distribution pair, the temporal duality step)
- `BimodalLib/ProofMode/ModalTemporalBoolean/Base.lean` — created; 3 entries (`persistence`,
  `boxToPast`, `bridge2`), the rows gate one left out
- `BimodalLib/ProofMode/Boolean/Linearity.lean` — created; 2 entries (`orInlThm`, `orInrThm`),
  `lleft` and `lright`'s only registered home anywhere
- `scripts/proof-mode-adequacy-sweep.sh` — reworked: the per-module gate/fragment table moved into
  the baseline file; gate one and gate two aggregated separately; gate two split into tier I and
  tier II with tier II excluded from every brevity clause; a per-module outcome table; planned
  against landed per gate; exit 4 on a coverage fall, exit 5 on a tier column disagreeing with
  `report_reference_descent`; `--update-baseline` as the only writer of the baseline
- `scripts/proof-mode-adequacy-baseline.json` — six gate-two rows added with measured outcome
  counts and computed tier columns, plus an `entries_planned` key on every row
- `docs/development/proof-mode-adequacy-temporal.md` — created; the gate-two report
- `docs/development/proof-mode-adequacy-perpetuity.md` — re-pinned to the gate-two measurement
  commit, with the shared-pin and coverage-ratchet contracts recorded
- `BimodalLib/INDEX.md` — regenerated; `## Second proofs` 22 → 55
- `BimodalLib.lean`, `BimodalLib/ProofMode/Complete.lean` — four new imports each
- `BimodalLib/ProofMode/README.md` and the three fragment READMEs — new rows, including the
  missing `TemporalBoolean/` row in the top-level path table

### Theorems and lemmas re-proved

33 registered statements, as `reprove <statement> as pm<Name> := by …` declarations. No new
theorem is stated: every script is elaborated against the type of an existing registered
statement, which pins it more tightly than a hand-written signature could.

## Decisions

- **Entry 26 landed and entry 27 did not — the reverse of what the plan predicted.**
  `noBlockingTriple` closes by `luntil expand` at 13 invocations against 15, while the
  `luntil induction` rule it was selected for refuses in substance: its own obligations need the
  absent `X(A ∨ B) → (X A ∨ X B)` split and a plain-fact `G`-scope preservation row. `dfSchema` is
  refused on a missing `H → X` carrying row, which is not the gap entries 14-17 fail on and could
  not soundly be a carrying row at all.
- **`bridge2` is `closed_by_rules`, not `closed_with_leaf_automation`.** `lclose` reads the
  *object* context's propositional skeleton, so a derivation named by `lmodal_use … as h` is not
  usable at the leaf; spending two implication rules instead is what the mode supports.
- **The citation ban was not widened to `FormalSystem.Theorems.ContextualProofs`.** Widening it is
  a Phase 2 edit that re-elaborates all 54 existing scripts, and Phase 2 closed before the need
  was found. A mechanical grep guard ran in its place and widening is follow-up item 12.
- **Under `--json` the sweep's aggregates go to stderr.** The determinism contract is `cmp` over
  two runs' stdout, so prose on stdout would have made the plan's two criteria mutually
  unsatisfiable.
- **A tier/descent disagreement exits 5, not 4**, so it is distinguishable from a coverage fall.

## Plan Deviations

- **Phase 6, entry 26 vs entry 27**: altered. The plan budgeted entry 26 for exclusion and
  expected 27 to land; the measurement reversed it. The phase's own exclusion route — prescribed
  for "any entry that did not close" — is the one taken, with entry 27 in
  `#### Reasoned Exclusions` and the phase marked `[COMPLETED WITH EXCLUSIONS]`. The record count
  lands on the criterion's own alternative value of 14.
- **Phase 10, `scripts/module-invariants-allowlist.txt`**: skipped — none was owed. After the
  index regeneration C5 reports exactly its recorded 4 findings and names no path this task
  introduced, so there was nothing to allowlist. One fewer file changed than the plan listed.
- **Testing & Validation, the widened banned-namespace clause**: corrected rather than met on its
  own terms; see Decisions above.
- **Testing & Validation, "C5 the only check held"**: corrected. C16's roots half also fails, on
  pre-existing findings outside this task's file scope; see Verification.

## Verification

- Build: **Success**. `lake build` exits 0 (3039 jobs) and `lake build BimodalLib` exits 0 (3085
  jobs) at every phase end, through `lake-build-guard.sh`, with zero `error:` lines. C1 confirms
  both `lake build` and `lake build BimodalTest` exit 0.
- Sorry count: **0** (`lean-sorry-census.sh` over the resolved source roots; C3 independently
  reports a zero structural sorry inventory across `FormalSystem/`, `BimodalTools/` and
  `BimodalLib/`).
- Vacuous count: **0**.
- Axiom count: **unchanged**; every one of the 33 new entries reports exactly
  `[propext, Classical.choice, Quot.sound]`, and no `axiom` declaration was added.
- `bash scripts/proof-mode-adequacy-sweep.sh` (no arguments): **exit 0**. Gate one reproduced
  exactly — 19 entries, 148 against 82, 4 / 2 / 13, 15 by rules, 4 leaf, 0 escapes, RE-PLAN. Gate
  two tier I 17 entries 142 against 160 (6/1/10, 3 zero-denominator); tier II 16 entries 118
  against 89 (3/1/12, 7 zero-denominator); coverage planned 38, landed 33.
- Negative tests: a lowered baseline row exits **4** naming both falls; a flipped tier exits **5**
  naming the disagreement. Both restored and neither lowered value committed.
- Determinism: two `--json` runs byte-identical under `cmp`, 108 lines each.
- `--check-fields`: exit 0, 25 fields, bidirectional assertion green — no diagnostics-page edit
  owed.
- `bash scripts/library-index.sh --check`: exit 0. `## Second proofs` = 55 = 22 + 33, read from
  the regenerated file.
- `bash scripts/check-module-invariants.sh` read per check: C1, C3, C4, C6, C9, C9D, C12, C13,
  C23, C26, C33 and INV **PASS**. **Two groups fail, both pre-existing and out of scope**: C5 at
  exactly its recorded 4 findings (line numbers moved as `INDEX.md` grew, no new name), and
  C16's roots half on 8 `docBlame` findings in `BimodalLib.Diagnostics.Emit` — a file byte-identical
  since this task's starting commit, last touched by the gate-one task before it, and already
  reachable from the `BimodalLib` root then. C16's roots half is skipped under `--no-build`, which
  is why this plan's recorded baseline never covered it.
- `bash scripts/typst-sync-check.sh --counts-only`: exit 0, `MISMATCH_COUNT=0`, at every phase
  commit.
- `bash scripts/check-header-attribution.sh`: exit 0, 0 unreviewed candidate pairs.
- `grep -rn 'ContextualProofs' BimodalLib/ProofMode/`: exits 1 with no output — no script escaped
  through a restating lemma the ban does not cover.
- **Batch gate deferral**: the complete gate set is deferred to the once-per-batch close. The
  scoped discharge ran here: `verify-touched.sh --task-dir <this task> <15 explicit paths>`
  reports 84 passed / 4 failed / 10 skipped of 98, and all four failures are agent-system harness
  suites that read no path this task touched (`test-specs-artifact-corpus.sh` on 12 `.gitkeep`
  files under `specs/archive/**`, `test-return-meta-status-vocabulary.sh` on a missing deployed
  lib function, `test-lint-postflight-boundary.sh` on an absent `skill-meta/SKILL.md`,
  `test-task-lookup-lib.sh` exit 2). Three touched paths fell to the OWED-NOT-PAID fallback and
  are recorded in `records/full-sweep-owed.jsonl`.
- Tests: Passed (C1 builds `BimodalTest`; the existing proof-mode acceptance tests are unchanged
  and the sweep probe elaborates clean on every run).
- Files verified: Yes.

## Impacts

- The linear-time rule set now has 33 measured second proofs, and 18 of the mode's tactics are
  exercised against registered statements rather than only against acceptance tests.
- One command measures both adequacy gates at one surface commit, with a committed coverage
  ratchet per module, so a later rule-set change that loses coverage on an already-swept fragment
  is a reported regression rather than a smaller number nobody reads.
- The tier partition is now load-bearing in the measurement itself, not only in prose: the
  baseline's tier column is cross-checked against `report_reference_descent` on every run, and a
  hand edit to it exits 5.
- Three downstream records consume the missing-rule list: the abstract front-end interface, the
  leads-to invariance library, and the reference-manual chapter.

## Follow-ups

The report's 16 numbered items each carry a proposed description. The four the measurement ranks
highest:

1. A plain-fact `G`/`H` preservation row in `FormalSystem/Automation/ProofMode/Carrying.lean` —
   it refuses three `ConnectDerived` rows and blocks `luntil induction`'s strict-`G` obligation.
2. A frame-class-free Until elimination — two more refused rows.
3. The `X(A ∨ B) → (X A ∨ X B)` split — the only thing between `luntil induction` and its single
   applicable registered statement.
4. A declaration-free record emitter in `BimodalLib/Diagnostics/Emit.lean` — without it no future
   gate can record a refusal as data, and every one will carry its failures in prose as this one
   does.

Items 1 and 2 land in `FormalSystem/{Theorems,Automation}/ProofMode/`, which a concurrent record
on the dense and real-time rules holds; they are sequenced after it.

Out of scope and left as found: the 8 pre-existing `docBlame` findings in
`BimodalLib.Diagnostics.Emit` that C16's roots half reports, and the four failing agent-system
harness suites.

## References

- `specs/948_proof_mode_reprove_temporal_slice/plans/01_gate-two-temporal-sweep.md`
- `specs/948_proof_mode_reprove_temporal_slice/reports/01_gate-two-temporal-sweep-selection.md`
- `specs/948_proof_mode_reprove_temporal_slice/.decisions.json`
- `docs/development/proof-mode-adequacy-temporal.md`
- `docs/development/proof-mode-adequacy-perpetuity.md`
- `records/proof-mode.md` (M5, gate two, evaluation lane)
