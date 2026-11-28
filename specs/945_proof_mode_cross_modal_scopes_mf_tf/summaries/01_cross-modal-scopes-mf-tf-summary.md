# Implementation Summary: Task #945

- **Task**: 945 - Proof mode: cross-modal scopes from MF and TF
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T09:41:00Z
- **Completed**: 2026-11-28T10:30:00Z
- **Effort**: ~1 hour (plan estimate: 8 hours)
- **Dependencies**: `proof_mode_s5_aware_box_scopes` (hard; satisfied — the `CarryRule` table it
  established is live in `FormalSystem/Automation/ProofMode/Carrying.lean`)
- **Artifacts**: plans/01_cross-modal-scopes-mf-tf.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`ltemporal_intro future|past … keeping [h]` now accepts a `□` hypothesis and delivers `□A` in the
scope body, in both time directions and in both TM and TM⁺. Two rows were appended to the one
shared carrying table, the four contextual scope rules those rows name were supplied (two per
language), and the closed schemata those rules apply were supplied — reaching *down* to
`Combinators.temporalFutureDerived` for TF in the future direction and deriving its past mirror
locally by `time_reflection`, so the proof-mode rule layer cites nothing under
`FormalSystem/Theorems/Perpetuity/`. No elaborator changed, no tactic syntax was added, and no new
`throwError` path was introduced.

## What Changed

### Rules and schemata

- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` — now TM-only and Perpetuity-free
  (two imports, one namespace, 81 lines). Added the contextual scope rules `boxFutureKeep` and
  `boxPastKeep`, and ahead of them the formulas they apply: `modalFuture` (MF, `⊢ □φ → □Gφ`, the
  `Axiom.modal_future` instance), `temporalPast` (TR, `⊢ □φ → H□φ`, by `time_reflection` of
  `Combinators.temporalFutureDerived`), `boxToFuture` (`⊢ □φ → Gφ`, MF then modal T) and
  `boxToPast`. Its `FormalSystem.PlusLanguage.ProofMode` namespace block and its
  `ProofMode.PlusRules` + `Theorems.Perpetuity.Helpers` imports were removed.
- `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` — **new** (94 lines). The TM⁺
  scope rules `boxFutureKeep`/`boxPastKeep`, the formulas they apply (`temporalFuture`, an
  `ofTMSubst` transfer of the TM schema, and `temporalPast`, its native time reflection), and the
  six closed scope conversions relocated from the TM module with names and namespace unchanged —
  `boxToFuture` and `boxToPast` re-derived Perpetuity-free from the TM module's own pair, the other
  four carried over verbatim.

### Table and elaborator data

- `FormalSystem/Automation/ProofMode/Carrying.lean` — two rows **appended** after the existing
  eight: `(source := box, target := allFuture)` and `(source := box, target := allPast)`, both
  `framed := false`, each naming its TM and TM⁺ rule. Two matching docstring table rows. Both
  `` `` `` rule-name literals resolved through the existing transitive import chain, so no explicit
  import was needed.

### Tests

- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` — the `#guard` key list extended to
  ten rows; the `G`-target and `H`-target rejection pins updated to their two-symbol source lists;
  the `X`-target pin left untouched with one symbol; four per-row fixtures added.
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` — nine fixtures appended
  in a section of their own: TF-shaped and its past mirror (TM), MF-shaped `□GA` and `□HA` (TM),
  the TM⁺ copies of the TF- and MF-shaped pair, the `(□,□)`-with-`(□,G)` nesting composition, the
  eventuality-witness path across `ltemporal_cases`, and a negative `#guard_msgs` fixture pinning
  the rejection of a bare current fact.

### Import plumbing, docs and generated surfaces

- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean`, `FormalSystem/Automation/ProofMode/Rewriting.lean`
  — one import line each, following the relocated TM⁺ schemata. The research report's claim that
  `Rewriting.lean` needs no edit was false: it imports the TM module **directly**.
- `FormalSystem/Theorems/ProofMode.lean`, `FormalSystem.lean` — the new module's re-export and
  library-root import.
- `docs/user-guide/proof-mode/modal-temporal-boolean.md` — a "Carrying a necessity into a temporal
  scope" section with two worked examples and the two stated limits.
- `docs/user-guide/proof-mode/temporal.md` — the stale rule-selection sentence corrected: "G into G
  or X, H into H or Y, **and □ into G or H**".
- `docs/user-guide/derivation-proof-mode.md`, `FormalSystem/Theorems/ProofMode/README.md`,
  `FormalSystem/Automation/ProofMode/README.md`, `Tests/BimodalTest/Automation/README.md` —
  descriptions and inventory prose for the new capability.
- `typst/generated/status.typ`, `FormalSystem/Theorems/README.md`, `FormalSystem/README.md`,
  `FormalSystem/Tactic/README.md`, `README.md` — regenerated counts and inventory blocks.

## Decisions

- **Declaration order is schemata-then-scope-rules in both rule modules**, with the prescribed
  *reading* order (scope rules first) carried by the module docstring and the `/-! ### … -/`
  section headers. Lean requires a definition before its use, so the plan's own device applies.
- **Fixture 7's tactic order is `ltemporal_intro future` then `lmodal_intro necessity`.** The goal
  `A.box.box.allFuture` is `G(□□A)`, so the new `(□,G)` row fires at the outer scope and the
  pre-existing `(□,□)` row fires in the body — the composition evidence the plan asked for, with
  the two scopes in the order the goal's own shape dictates.
- **`FormalSystem/Theorems/ProofMode/README.md`'s new inventory row was given a description by
  hand in Phase 2** rather than left as the generator's `<!-- TODO: add description -->`
  placeholder, so no placeholder was ever committed. Phase 5 still wrote the prose paragraph and
  the relocated-schema table rows.
- **No stamp bump and no baseline edit.** `readme-lint.sh` reported none of this task's touched
  READMEs as newly stale, so `scripts/readme-date-baseline.txt` was not edited and no
  grandfathered row was un-grandfathered.
- **Perpetuity-freedom was reached as an import condition, not merely a citation condition**:
  neither rule module's import closure contains any `FormalSystem.Theorems.Perpetuity*` module.

## Plan Deviations

- **Phase 2's `grep -rn 'Perpetuity' …` criterion** ("finds nothing") is unsatisfiable alongside
  Phase 1's and Phase 2's own task-list items, which require each module docstring to *state* that
  nothing in it cites a declaration under `FormalSystem/Theorems/Perpetuity/`. Discharged by its
  intent instead: `grep -n 'Theorems\.Perpetuity'` — the dotted Lean-name form any citation must
  take — returns nothing over both files, while the remaining hits are the mandated slash-path
  prose. Recorded in `issues.jsonl`.
- **Phase 4 also extended `ModalTemporalBooleanTest.lean`'s `Authors:` line** from `Tanner Duve` to
  `Tanner Duve, Benjamin Brast-McKie`, which Phase 4's task list does not name but
  `rules/authorship-attribution.md` requires for a material edit. It is the only change outside
  the appended block, and it sits in the header rather than in any of the six pre-existing scripts.
- No plan step was skipped, altered in substance, or deferred. Every declaration landed at the
  signature pinned under `## Lean Challenge Statements`.

## Verification

- **Build**: Success. Unscoped `lake build` exits 0 with zero warnings (3029 jobs); `lake build
  BimodalTest` exits 0 with zero warnings (3117 jobs). Both run twice, at the Phase 4 and Phase 5
  ends, through `lake-build-guard.sh`.
- **Sorry count**: 0 (`lean-sorry-census.sh` over all six resolved source roots:
  `sorry_count: 0`, empty inventory). No `sorry` in any file this task touched.
- **Vacuous count**: 0 for this task. The repo-wide grep reports 2 matches —
  `FormalSystem/Examples/TemporalStructures.lean:495` and
  `FormalSystem/Semantics/PointTransport.lean:215` — both present at the starting commit
  `6f55bac98` (count 2 there too) and in files this task does not touch.
- **Axiom count**: 14, unchanged from the 14 measured at the starting commit. No `axiom`
  declaration added.
- **Axiom profiles**, measured on the live tree rather than carried from the plan: the six TM
  declarations (`modalFuture`, `temporalPast`, `boxToFuture`, `boxToPast`, `boxFutureKeep`,
  `boxPastKeep`) each report `[propext]`; the six TM⁺ declarations (`temporalFuture`,
  `temporalPast`, `boxFutureKeep`, `boxPastKeep`, `boxToFuture`, `boxToPast`) each report
  `[propext, Quot.sound]`. Bit-for-bit the plan's figures, so the Rollback/Contingency `[BLOCKED]`
  branch for a profile mismatch did not trigger and no `AxiomAuditTest.lean` row was widened.
- **Tests**: Passed. `BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest`,
  `BimodalTest.Automation.ProofMode.CarryingTest` and the
  `BimodalTest.Automation.ProofModeTest` aggregator each exit 0 with zero warnings, so the
  `run_meta` row audit accepted both new rules' source, target, kept body and frame flag, the
  `#guard` key pin passes with ten rows, and every `#guard_msgs` pin matches.
- **Pinned message text** was read from the compiler's own output, never typed from the plan:
  `` `keeping` carries only G, □-scoped facts into the G scope ``,
  `` `keeping` carries only H, □-scoped facts into the H scope ``. The `X`-target pin still carries
  a one-symbol list, confirming the rows were appended rather than inserted.
- **Absolute gates, all exit 0**: `check-metalogic-cycles.sh` (all assertions PASS, no new upward
  import); `check-copyright-headers.sh --strict` (`missing: 0`, `total: 810`, up from 809);
  `check-header-attribution.sh --strict` (`unreviewed candidate pairs: 0`);
  `check-proof-mode-error-coverage.sh` (`RESULT: PASS`, `uncovered: 0`, at the recorded baseline of
  147 sites / 93 COVERED / 53 UNREACHABLE / 1 DYNAMIC); `typst-sync-check.sh --counts-only`
  (`MISMATCH_COUNT=0`); `mk_all --lib FormalSystem --check` (`No update necessary`).
- **`check-module-invariants.sh`**, read per check: `ALL CHECKS PASSED`, exit 0, 57 PASS groups,
  zero FAIL, at every phase end from Phase 2 onwards — including `C1 lake build exits 0`,
  `C1 lake build BimodalTest exits 0`, `C3` sorry inventory ZERO, `C16` docBlame with no
  un-nolisted finding, and `C33 FormalSystem.lean … 810 import line(s)`. `INV` is **green**, better
  than the plan's recorded RED baseline: running `--emit-inventory` repaired the three
  pre-existing stale blocks (`FormalSystem/Automation/ProofMode/README.md`,
  `FormalSystem/Tactic/README.md`, root `README.md`) alongside this task's own.
- **`readme-lint.sh`**, baseline-relative: exit 1 with **9 new stale dates and 0 new missing
  dates** — exactly the recorded baseline, with 0 baseline rows newly prunable. None of this
  task's touched READMEs is reported stale at all, so no stamp was bumped and
  `scripts/readme-date-baseline.txt` was not edited.
- **Scoped touched-path discharge, and the deferral this dispatch carries**: the complete gate set
  was **DEFERRED to the orchestration close**, not independently run here, per this dispatch's
  Batch Gate Deferral directive. The narrowing invocation run instead was
  `verify-touched.sh --task-dir … <8 explicit paths>`. It returned exit 1. Its 20 SELECT suites and
  98-suite OWED fallback battery produced 7 NEW failures, every one investigated and attributed
  away from this task: the three `docs/user-guide/**` paths map to no suite and were recorded OWED
  in this task's own `records/full-sweep-owed.jsonl`; `test-specs-artifact-corpus.sh` fails on 12
  zero-length `.gitkeep` files under `specs/archive/**`; and
  `test-lint-dead-command-recommendations.sh` fails only on its own external-source-store fixture
  assertion, consistent with the stale `core` deploy this dispatch's deploy-freshness context
  declares. This task touched no `.claude/**` or `agent-system/**` path. Those findings are
  deferred to the once-per-batch `verify-deploy.sh` close — deferred, never forgiven.
- **Files verified**: Yes.

## Impacts

- All four `carriedFacts` call sites gain the capability at once — `introduceKeeping` and
  `eventualityCases` in `Automation/ProofMode/Temporal.lean`, `introduceKeeping` and
  `possibilityCases` in `Automation/ProofMode/Modal.lean` — so a `□` fact is now keepable across
  `ltemporal_cases` and `ladvance` as well, beyond what the DONE WHEN asked for. Fixture 8 covers
  that path.
- MF and TF are now used in the proof mode, where they were used nowhere before.
- `ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean` form a coherent TM/TM⁺ module
  pair matching the convention every other pair in that directory follows, and the TM⁺ half is now
  the single home of the six closed scope conversions `Rewriting.lean`'s `scopeConvert` resolves.
- `□` into an adjacent-point (`X`/`Y`) scope remains rejected, by design: no row was added there.

## Follow-ups

- Re-filing MF/TF/MR/TR as formulas into a below-the-tree interaction module, so that
  `Theorems/ProofMode/ModalTemporalBoolean.lean`'s `temporalPast` — a closed schema deliberately
  left inside the tree, on the three grounds the plan's `## Decisions` records — moves to the
  derived-theorem layer. This is the "missing TM⁺ derived-theorem layer" item the purity and
  import-direction design record already anticipates.
- `always`/`sometimes` targets are owned by the stream's third record,
  `proof_mode_always_sometimes_scopes`.
- `Rewriting.lean`'s TM slots still name `FormalSystem.Theorems.Perpetuity.boxToFuture`/`boxToPast`
  and could now be re-pointed at this task's Perpetuity-free pair. Left alone deliberately:
  outside this task's DONE WHEN.
- `verify-touched.sh` has no map or class row for `docs/user-guide/**`, so any docs-only phase
  pays the 98-suite fallback battery. A map row for that tree would turn a widened battery into a
  genuine narrowing.

## References

- `specs/945_proof_mode_cross_modal_scopes_mf_tf/plans/01_cross-modal-scopes-mf-tf.md`
- `specs/945_proof_mode_cross_modal_scopes_mf_tf/reports/01_cross-modal-scopes-mf-tf.md`
- `specs/945_proof_mode_cross_modal_scopes_mf_tf/issues.jsonl`
- `specs/945_proof_mode_cross_modal_scopes_mf_tf/records/full-sweep-owed.jsonl`
- `specs/945_proof_mode_cross_modal_scopes_mf_tf/handoffs/` — the four per-phase handoffs
- `records/proof-mode-architecture.md`, `records/proof-mode.md`
- Commits: `369df0ee8` (phase 1), `6b61ffcb3` (phase 2), `f4e5e6be9` (phase 3),
  `34e0d27c0` (phase 4)
