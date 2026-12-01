# Implementation Summary: Task #974

- **Task**: 974 - Theorem library: entries for the stability operator
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T21:08:39Z
- **Completed**: 2026-11-30T23:35:00Z
- **Effort**: ~2.5 hours wall clock against a 16.5-hour estimate
- **Dependencies**: `theorem_library_layout_and_registry`, `proof_mode_s5_aware_box_scopes`, `proof_mode_abstract_frontend_interface`, `theorem_library_countermodels`, `proof_mode_reprove_perpetuity`, `investigate_stability_as_modal_family` (all landed)
- **Artifacts**: plans/01_stability-entries-registry-sweep.md, reports/01_stability-entries-research.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`TheoremEntry` could hold no statement naming `⊡`, and — because its `proof` field quantifies
over every assignment — no restricted law in any language. This task landed a second registry
row type whose proof obligation is demanded only at the assignments its substitution class
admits, declared and registered 39 L⁺ rows against it, closed the near-miss pairing in both
directions, retired the collapse conjecture as a derivation, swept nine of the new entries in
the TM⁺ proof mode, and wrote the sweep report. Every item of the record's own `DONE WHEN` is
discharged.

## What Changed

### The registry machinery

- `BimodalLib/Fragment.lean` — `SubstClass.pure (future past : List Nat)`, the fourth value the
  pasting schemata need; `SubstClass.Holds`, what a class demands of an assignment;
  `IsPlusAtom`, the atom predicate AS is restricted to; `plusVar` relocated here from the
  countermodel module, because the L⁺ row's `profile_eq` is stated at it and `Registry.lean`
  cannot import a countermodel module.
- `BimodalLib/Registry.lean` — `PlusTheoremEntry`, with
  `proof : ∀ fc, frameClass ≤ fc → ∀ v, substClass.Holds v → PlusDerivationTree fc [] (stmt v)`
  and a `boundedBy : List Name` field; `register_plus_theorem X [(dual := Y)]
  [(bounded_by := Z, W)]`, which INFERS the substitution class from the registered
  declaration's own `Prop` premises and refuses an unrecognized shape; `nameListOfExpr?`.
- `BimodalLib/Registry/Complete.lean` — `derivationKind?` widened to classify a
  `PlusDerivationTree` exactly as a `DerivationTree`; `plusRegistryRows`; `rowBoundedBy`;
  `assert_registry_complete` unions both row sets and reports the L/L⁺ split per scan.
- `BimodalLib/Theorems/Complete.lean` — a SECOND `assert_registry_complete` invocation aimed at
  `BimodalLib.Theorems`, which is what makes the L⁺ half complete by construction.
- `BimodalLib/Index.lean` — `PlusTheoremEntry` rendering with the language, substitution class
  and bounds per row; `reifyPlusFormula?` and `polarityP` with the `⊡`/`⟐` dual pair;
  `renderReproofs` counting both pairing row types.
- `BimodalLib/Pairing.lean` — `PlusReproofEntry`; `reprove` dispatches on the registered
  declaration's own derivation family, so one command serves both languages.
- `BimodalLib/Diagnostics/Emit.lean` — `fragmentOf` tries each row type's accessor in turn, so a
  `⊡` script's record reports its real fragment instead of `"unregistered"`.
- `BimodalLib/ProofMode/Complete.lean` — `reproofPairs` walks both pairing row types, so the
  nine new scripts' citations are actually checked.

### The entries

- `BimodalLib/Theorems/ModalBoolean/Stability.lean` — NEW. The collapse `⊢ φ ↔ ⊡φ` for
  state-local `φ` as a derivation, with `stabMono`, `stabNegIntro`, `rigidNeg` and `stabRigid`;
  `atomStabOf` (AS); the S5 family of `⊡` (`stabK`, `stabT`, `stabFour`, `stabFive`,
  `stabConjIff`) and of `⟐` (`dstabIntro`, `dstabDefIff`, `dstabDisjIff`,
  `dstabStabCollapseIff`); MS (`boxStab`); the `□ ↦ ⊡` relabelling transfer (`stabSubst`,
  `stabAx`, `stabTr`) with 13 transferred counterparts and 3 direct derivations
  (`stabDisjIntro`, `dstabStabConj`, `dstabConjDstabIff`). 30 registered rows.
- `BimodalLib/Theorems/ModalTemporalBoolean/Stability.lean` — NEW. PS, US, FS, GS, and the
  `Will`/`will`/`Could`/`could` principles. 9 registered rows.

### The pairing and the conjecture

- `BimodalLib/Countermodels/{ModalBoolean,ModalTemporalBoolean}/Base.lean` — four `nearMiss`
  fields retargeted to the L⁺ rows this task entered; every affected note and docstring section
  rewritten to state the two-directional pairing.
- `BimodalLib/Countermodels/Complete.lean` — `assert_near_miss_targets_resolve` gains the
  reciprocal arm.
- `BimodalLib/Conjectures/ModalBoolean/Collapse.lean` — `stabCollapseDerivable.status :=
  .derived`, naming the entry that answers it. The registration is kept as the link.

### The sweep and the report

- `BimodalLib/ProofMode/ModalBoolean/Stability.lean` — NEW. Scripts S1–S7.
- `BimodalLib/ProofMode/ModalTemporalBoolean/Stability.lean` — NEW. Scripts T1–T2.
- `docs/development/proof-mode-sweep-stability.md` — NEW. The measurements, the five-item
  missing-rule list, the three measured channel refusals, and no verdict.

### Docs, records and generated files

- `docs/reference/bimodal-lib.md`, `BimodalLib/README.md` — the L⁺ row, the fourth
  `SubstClass` value, both widened checks, the two-directional pairing, the measured axiom-set
  widening. The false claim that `substClass` is `schematic` for every row is corrected.
- `records/theorem-library.md`, `records/proof-mode.md` — the implemented part cut and replaced
  with a pointer to what exists; M21 marked LANDED with its remainder named.
- `scripts/module-invariants-allowlist.txt` — three documented `C5` exemptions added, one stale
  entry pruned.
- `BimodalLib/INDEX.md` (regenerated each registration phase), `typst/generated/status.typ`
  (regenerated in Phase 7), `Tests/BimodalLibTest/{RegistryCheckTest,DiagnoseTest,CountermodelTest}.lean`
  (three `#guard_msgs` pins).

## Decisions

1. **A second row type, not a polymorphic `TheoremEntry`.** The quantifier over assignments, not
   the formula type, is what blocks a restricted law, so a polymorphic `TheoremEntry` would have
   cost every keyed site and still not carried one.
2. **The substitution class is inferred, not declared.** `register_plus_theorem` reads the
   registered declaration's own `Prop` premises and refuses a shape it does not recognise. The
   per-entry class is therefore a build invariant; filing PS as `schematic` is a type error,
   demonstrated by a `fail_if_success` driver.
3. **The L⁺-aimed registration scan was added, not assumed.** The default
   `assert_registry_complete` scans `FormalSystem.Theorems`, where no L⁺ derivation lives. The
   record's `DONE WHEN` is discharged only by the second invocation over `BimodalLib.Theorems`.
4. **`cmDetermined` pairs with the collapse row.** `Fp → ⊡Fp` is refuted at `Base`, so no
   Determined row can exist; the collapse is the same schema with its side condition in place.
   The determinism reading stays in the row's `note`.
5. **`cmSomePastStab` stays note-only.** Nothing in the tree states the law it bounds.
6. **The retargeted `nearMiss` names are unchecked (single backtick).** The checked form needs
   an import the entry module already makes in reverse — a literal cycle. Existence enforcement
   moves to the forward arm of the invariant, which is what that arm is for.
7. **An escape cites what the entry's own proof cites, never the entry.**
   `assert_no_reference_citation` bans the latter. All nine scripts measure as
   `report_reference_descent` **independent**.

## Plan Deviations

- **Phase 1 verification** altered: the `plusVar` move shortened its pretty-printed name in five
  countermodel rows, so `INDEX.md` did move; regenerated per Decision 8.
- **Phase 2** altered: the L⁺ count is folded into the EXISTING `assert_registry_complete` log
  line rather than emitted as a second one, so `RegistryCheckTest.lean`'s two pins move 2-for-2
  and `tests-line-count` is unmoved.
- **Phase 3** altered: the three L⁺ columns render only in a cell holding an L⁺ row, so all 227
  L rows stay byte-identical; the one moved region is the `⊡`/`⟐` dual section, which now
  reports a real census instead of prose Phase 4 would have falsified.
- **Phase 4** altered: the aimed `assert_registry_complete BimodalLib.Theorems` invocation was
  added — the import alone does not make the check see an L⁺ derivation.
- **Phase 5** `[COMPLETED WITH EXCLUSIONS]`: 16 new counterparts, not 25. Nine of the 25 relabel
  onto a statement Phase 4 already entered or are statement-identical on the L side; recorded as
  a Reasoned Exclusions table. All 25 statements are present.
- **Phase 6** `[COMPLETED WITH EXCLUSIONS]`: SS and the conjunct-exchanged PS excluded as
  unprobed stated Non-Goals. `register_plus_theorem` gained a `noncomputable` route.
- **Phase 7** altered: three `Tests/` pins needed updating, not one; the retargeted `nearMiss`
  names are single-backtick to avoid an import cycle.
- **Phase 8** altered: the `## Second proofs` renderer, `assert_no_reference_citation` and
  `report_reference_descent` all had to be widened — each was keyed on `ReproofEntry` alone.
- **Phase 9** altered: three allowlist entries were needed and they are not the two predicted;
  one stale entry was pruned.

## Verification

- Build: **Success.** `lake build BimodalLib` exit 0 (3095 jobs), `lake build BimodalLibTest`
  exit 0 (2777 jobs), `lake build` default target exit 0 (3041 jobs), all through
  `lake-build-guard.sh`, zero `error:` lines.
- Sorry count: **0** over every root `lean-src-roots.sh` resolves.
- Vacuous count: **2**, both pre-existing in `FormalSystem/` files this task did not touch
  (`Semantics/PointTransport.lean:215`, `Examples/TemporalStructures.lean:495`).
- Axiom count: **16**, equal to the count at the starting commit `8cd5cda6e`. Zero under
  `BimodalLib/`. Zero `native_decide` uses under `BimodalLib/`.
- Registration: `FormalSystem.Theorems` scan reports 221 closed derivations, 221 registered
  (221 L, 0 L⁺) — unchanged from the starting commit, which is the regression that check
  catches. `BimodalLib.Theorems` scan reports 45 closed, 45 registered (6 L, **39 L⁺**), 2
  rules.
- Near-miss pairing: 13 countermodel rows checked in both directions; 4 name a near miss, **4 of
  which resolve to a registry row and are checked in reverse**. Negative test confirmed:
  dropping `boxStab`'s `bounded_by` clause fails the build and names both sides.
- Sweep: 63 scripts checked for reference citation (54 + 9); descent reports 17 ancestors, 46
  independent, 0 exhausted. All nine new scripts are independent. No record carries
  `automation_too_weak`; none reports its fragment as `"unregistered"`.
- Generated files: `scripts/library-index.sh --check` exit 0; `## Second proofs` 55 → **64**,
  exactly the nine scripts landed. `scripts/typst-sync-check.sh --counts-only`
  `MISMATCH_COUNT=0`.
- `scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3`, `C12`, `C13`, `C26`, `C29`,
  `C30`, `C31`, `C32`, `INV` **PASS**; `C5` **baseline-unchanged at 4** unresolved paths and
  `C20` baseline-unchanged at its three recorded FAIL lines. The script's exit code stays 1 for
  that pre-existing reason.
- `lake exe runLinter BimodalLib`: no finding beyond the Phase 2 baseline set.
- Scoped discharge: `verify-touched.sh --task-dir <this task> <Phase 9's paths>` ran the
  narrowing form; 85 passed, 4 failed, 10 skipped. All four failures are pre-existing and
  unattributable — `git diff`/`git status` over `.claude/**`, `specs/archive/**` and
  `agent-system/**` are empty for this task. **The full gate set is deferred to the batch
  stage, not independently run here.** See the plan's Phase 9 `#### Verification notes`.
- Files verified: Yes.

## Impacts

- The registry can now hold a law of the extended language, and can hold a RESTRICTED law in
  either language. A misfiled substitution class is a type error rather than a mislabelling.
- The L⁺ half of the registry is complete by construction: a closed `PlusDerivationTree` added
  under `BimodalLib/Theorems/` with no `register_plus_theorem` line fails the build.
- The near-miss pairing is a link between two rows in both directions, so a one-sided link is a
  build failure rather than an undetected drift.
- `reprove` serves either language, so a TM⁺ proof-mode script can be paired with a registered
  L⁺ statement and carry a diagnostic record — which is what made the sweep possible at all.
- Five named, measured rule gaps are available to the mode lane, each with the entry that needed
  it, the polarity, and the verbatim refusal.

## Follow-ups

- **SS and the conjunct-exchanged PS** are not entered. Both route through `time_reflection`
  onto `reflectTime` of a `dstab` formula and are unprobed.
- **The five missing-rule items** are the mode lane's work, not this record's. Items 2 and 3
  could be discharged by one tactic parameterized by a side condition on the formula; items 4
  and 5 are the two halves of one absence seen from two scopes.
- **`proofFragmentRow` and the subsumption scan** remain L-only. Both walk `registryRows`;
  neither is in this task's `DONE WHEN`, and an L⁺ row is simply invisible to them.
- **`rowDual?` is L-only**, so a `(dual := ...)` clause on an L⁺ row is recorded in the row but
  not checked by `assert_registry_complete`'s dual arm. One such row exists (`stabConjIff`).
- **Eight of nine sweep rows have a reference length of 0**, so the length axis of this report
  carries little signal. A unit that counted derivation nodes rather than tactic invocations
  would measure those rows; that is a change to the measurement, not to the sweep.

## References

- `specs/974_theorem_library_stability_entries/plans/01_stability-entries-registry-sweep.md`
- `specs/974_theorem_library_stability_entries/reports/01_stability-entries-research.md`
- `specs/974_theorem_library_stability_entries/probes/{row,collapse,relabel}-probe.lean`
- `docs/development/proof-mode-sweep-stability.md`
- `docs/reference/bimodal-lib.md`, `BimodalLib/README.md`, `BimodalLib/INDEX.md`
- `records/theorem-library.md`, `records/proof-mode.md`
