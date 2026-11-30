# Implementation Summary: Task #952

- **Task**: 952 - Proof mode: abstract the frontend over a proof-mode interface
- **Status**: [IN PROGRESS]
- **Started**: 2026-11-30T05:12:00Z
- **Completed**: 2026-11-30T06:40:00Z
- **Effort**: ~1.5 hours of dispatch time; 4 of the plan's 15 phases, ~8 of 29 planned hours
- **Dependencies**: 948, 951, 963, 964, 969, 977 (all completed)
- **Artifacts**: plans/01_abstract-frontend-interface.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Phases 1 through 4 of the proof-mode interface abstraction are implemented, verified and
committed: the `Boolean` interface class with both languages as instances, and the `Modal`
interface class with its generic S5 rules, both instances, and TM⁺'s Modal rule module reduced
to one-line instantiations. The full `lake build` and the whole acceptance suite are green, and
the suite passes BYTE-UNCHANGED — zero of the two pre-authorized re-pins have been consumed.
Phases 5 through 15 (the Temporal family, the interaction classes, the frame-class modules, the
elaborators and the documentation) remain, and the plan file plus a phase-end handoff carry the
pattern and the three measured constraints a successor needs.

## What Changed

Two commits, each closing a phase pair (the class and its instances cannot be green separately,
because every call site of a genericized rule needs an instance to resolve):

- `e9bf71fa4` — task 952 phase 1-2
- `9ef0abb80` — task 952 phase 3-4

### New modules

- `FormalSystem/Theorems/ProofMode/Boolean.lean` — rewritten. Holds `class Boolean (L) [HasBot L]
  [HasImp L] (D : FrameClass → List L → L → Type)` with the structural operations
  (assumption, modus ponens, weakening, frame lifting, deduction, context substitution), the
  light closed propositional schemata, and `languageName`; the sibling capability class
  `ConjElim`; `Boolean.kit`, deriving the congruence kernel's implication kit from the class; and
  the generic rules `closedIn`, `conjIntro`, `cutIn`, `conjElimL`, `conjElimR`, `disjCases`,
  `revDeduction`, `ctxLift`, `doubleNegationEquiv`, `conjunctionSelfEquiv`.
- `FormalSystem/Theorems/ProofMode/TMRules.lean` — NEW. TM's calculus plumbing (`substContext`,
  `nilContextProofs`, `consContextProofs`), moved out of `Boolean.lean` and mirroring
  `PlusRules.lean`.
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` — NEW. `instBooleanTM`, `instConjElimTM`,
  `tmBoxNecessity`, `instModalTM`, and TM's ten one-line per-language rule names.
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` — NEW. `instBooleanPlus`,
  `instConjElimPlus`, `plusBoxNecessity`, `plusStabNecessity`, `instModalPlus`.
- `FormalSystem/Theorems/ProofMode/Instances.lean` — NEW. Aggregator, plus eleven `example`s
  that are the measurement the abstraction is real: one generic declaration applied at both
  calculi, and one generic `Modal.scopeIntro` applied at all three necessity operators in the
  project.

### Rewritten modules

- `FormalSystem/Theorems/ProofMode/Modal.lean` — the `Necessity` structure (an operator carried
  as a field, with closed K distribution, necessitation, T, 4 and 5), the `Stability` bundle
  (a second operator plus the `□`-to-`⊡` inclusion), `class Modal extends Boolean`, the
  projections `Necessity.toRules`/`toS5`/`toStep`, and the generic rules `necElim`, `necKeep`,
  `dualKeep`, `dualIntro`, `dualConsequence`, `scopeIntro`, `stabFromBox`. The TM-concrete rules
  it used to hold are gone.
- `FormalSystem/Theorems/ProofMode/PlusModal.lean` — 127 lines to 81. All eight declarations are
  one-line instantiations of four generic rules; every proof body and all the schema-transfer
  scaffolding is deleted.
- `FormalSystem/Theorems/ProofMode/Congruence/Basic.lean` — `Kit` loses its `imp` field;
  `[HasImp L]` determines the implication, so no kit supplies a bridge to the signature's one.
- `FormalSystem/Theorems/ProofMode/Congruence/Boolean.lean`, `Congruence/Modal.lean` — updated
  for that change.
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean`, `ModalBoolean.lean`,
  `FormalSystem/Theorems/ProofMode.lean`, `FormalSystem/Automation/ProofMode/Meta.lean` — import
  edits only.
- `FormalSystem.lean`, both ProofMode `README.md` inventory blocks, `FormalSystem/README.md`,
  `FormalSystem/Theorems/README.md`, `README.md`, `typst/generated/status.typ` — regenerated.

## Decisions

- **A per-language rule name stays, as a one-line wrapper, until the elaborator carries the
  derivation head constant.** `mkAppM` allocates a metavariable for an implicit derivation
  family and does not solve it from the argument's type, so an elaborator reaching a generic
  rule fails with `expected to have type ?D ?fc ?Γ (...)`. Each language's name is therefore a
  one-line instantiation — which is exactly the "reduced to instance fields" criterion — and
  Phase 11's structural judgment reader is what lets the wrappers go.
- **Generic rules carry base names distinct from the per-language ones.**
  `check-module-invariants` C23 fails on an outer-namespace declaration sharing a base name with
  an inner one, which is precisely the generic-rule/per-language-name relation. Hence
  `Boolean.cutIn`/`conjElimL`/`conjElimR`/`conjIntro`/`disjCases` and `Modal.necKeep`/`dualKeep`.
- **Conjunction elimination is a sibling capability class, not a `Boolean` field.** Measured, not
  stylistic — see Verification below.
- **`Necessity` hoists the operator out and the congruence structures are projections of it.**
  Holding `NecessityRules` and `NecessityS5` directly as class fields was not possible: each
  carries its own `operator` field and each is indexed by a frame-class-dependent `Kit`, so a
  pair per operator would need a propositional field to stay consistent, and neither holds T or
  necessitation. The projections keep "each operator supplied exactly once" true by construction.
- **`Boolean.kit` derives the congruence kit from the class, but each language keeps its own
  light suppliers.** `impRefl`/`impTrans` are class fields filled by `Combinators.identity` /
  `Combinators.impTrans` for TM and `identity` / a native `prop_k`+`prop_s` composition for TM⁺.
  Deriving them from `deduction` instead would have pulled `Classical.choice` into the `[propext]`
  congruence row.

## Plan Deviations

- **Phase 1, the `Boolean` field list** altered: `cut` is a generic RULE (`Boolean.cutIn`) rather
  than a field, because the same phase's rule list states it generically and a field plus a rule
  of the same name cannot coexist; it is derived from `deduction` and `modusPonens`.
- **Phase 1, the generic rule names** altered: stated once over the class as planned, but under
  unique base names inside the `Boolean` namespace, forced by C23 and by `register_lrewrite`'s
  refusal of a seed whose carrier is a type variable.
- **Phase 1, the `Kit` restatement** deferred to Phase 3, so `Congruence/Modal.lean` was churned
  once rather than twice. Completed there.
- **Phase 3, the Modal class fields** altered to `box : Necessity L D` plus
  `stability : Option (Stability L D box.operator)`, with the congruence structures as
  projections — see Decisions.
- **Commit boundaries merged**: phases 1+2 on one commit and 3+4 on one commit. Every plan task
  ran in plan order; only the commit boundary moved, because a class and its instances cannot be
  green separately.
- Two files outside any phase's declared list were edited as forced consequences:
  `Congruence/Boolean.lean` and `Congruence/Temporal.lean` had to follow `Kit` losing a field,
  and `Automation/ProofMode/Meta.lean` needed one import line changed to see the relocated
  declarations.

## Verification

- Build: Success. `lake-build-guard.sh build --timeout 1800 -- build` exit 0 (3043 jobs) and
  `-- build BimodalTest` exit 0 (3136 jobs) at both commits, 0 `error:` lines in either capture.
- Sorry count: 0 (`lean-sorry-census.sh` over the resolved source roots).
- Vacuous count: 0.
- Axiom count: unchanged — no `axiom` declaration added.
- Tests: Passed, and byte-unchanged. All 193 `#guard_msgs` acceptance fixtures and C2's fifty
  pinned axiom sets pass without edit; **zero of the two pre-authorized re-pins consumed.**
- `check-module-invariants.sh` read per-check against the plan's Recorded Gate Baseline: exactly
  two groups FAIL, both the baseline's own (C5 at its 4 unresolved module paths in `BimodalLib/`
  and `docs/development/`; C16 at its one `BimodalLib.Diagnostics.Emit docBlame` entry). C1, C2,
  C3, C4, C23, C26, C33, C38 and INV all PASS.
- `check-metalogic-cycles.sh` exit 0. `check-header-attribution.sh` exit 0 with 0 unreviewed
  candidate pairs. `typst-sync-check.sh` exit 0, and `--counts-only` exit 0 before each commit.
- Files verified: Yes.

### The one measured finding worth carrying forward

**A rule stated over a typeclass depends on the entire instance it resolves, so every field's
axiom profile joins the profile of every rule that reaches that instance — including rules that
use none of that field.** On first assembly of the Modal instances, `plusModalKeeping` and
`plusCases` moved from `[propext, Quot.sound]` to `[propext, Classical.choice, Quot.sound]`. The
generic rule was `[propext]` alone; the weight came from `lceImp`/`rceImp`, whose suppliers
(`Propositional.lceImp`, `[propext, Classical.choice, Quot.sound]`) are the only Boolean-family
suppliers in either language that reach `Classical.choice`. Moving those two schemata to a
sibling `ConjElim` class returned both rows to `[propext, Quot.sound]` and dropped
`instBooleanPlus` itself to `[propext, Quot.sound]`. This was a fix, not a re-pin: the pinned
expectation was right and the implementation was brought back to it. Every later family phase
can hit the same trap, so the rule is now: measure a candidate field's supplier in both
languages before adding it to a shared class, and site a `Classical.choice`-reaching supplier in
a capability class instead.

### Measurement hazard for Phases 10 and 15

`find FormalSystem/Theorems/ProofMode -name 'Plus*.lean'` now also matches the new
`Instances/Plus.lean`, which is an instance module and not a rule copy. The glob reports 1678
lines where the rule-copy total is 1567 — down 46 from the 1613-line baseline. The headline
duplication figure must exclude `Instances/Plus.lean` or it will read as a 65-line increase.

### Out of scope, not attributable to this work

`verify-deploy.sh` gate 4 fails on a pre-existing task-number citation at
`BimodalLib/ProofMode/ModalBoolean/Base.lean:82`. Several `.claude/scripts/tests/` harness suites
fail on fixtures this work touches no input of (two look for source-store paths absent from a
deploy consumer, one reports 12 zero-length `specs/` artifacts, one an extension terminal-status
roster, one is a slow suite that exceeds a 170-second run). The complete gate set is deferred to
the orchestration close per this dispatch's Batch Gate Deferral directive; the owed record is in
`records/full-sweep-owed.jsonl`.

## Impacts

- Every Modal-family rule is now proved once. One generic `Modal.scopeIntro` serves TM's `□`,
  TM⁺'s `□` and TM⁺'s `⊡`; `necKeep`/`dualKeep` replace two per-language copies of
  `universalKeep`/`existentialKeep` that the research measured as byte-identical.
- `Boolean.ctxLift` is the single context-lifting recursion every scope-introduction rule in
  every family is built from — TM⁺'s `liftContext` has five instantiations today, and all of them
  are this one declaration.
- The instance modules are sited so a further language adds a module and changes none: the
  downstream instances-for-other-languages work no longer has to edit a family module.
- `languageName` on the instance is in place as the single source of a printed language name, so
  Phase 11's goal-derived diagnostics have their mechanism waiting.

## Follow-ups

- Phases 5-15 remain. The next action is Phase 5: `class Temporal extends Boolean` in
  `Temporal.lean`, with a field for the per-language `reflectTime` function.
- `Theorems/ProofMode/ModalBoolean.lean` currently holds TM⁺ seeds rather than the
  `ModalBoolean` class content. Phase 7 both declares that class there and moves those seeds to
  `Instances/Plus.lean`; the move and the class must land in the same phase or the import graph
  cycles.
- The import-order rule the remaining phases must follow, and the three measured constraints, are
  written up in `handoffs/phase-4-handoff-20261130T063255Z.md`.

## References

- `specs/952_proof_mode_abstract_frontend_interface/plans/01_abstract-frontend-interface.md` —
  the plan, with per-phase `#### Measured Verification` blocks for phases 1-2 and 3-4
- `specs/952_proof_mode_abstract_frontend_interface/reports/01_abstract-frontend-interface.md` —
  the research report whose six load-bearing findings this work confirmed or corrected
- `specs/952_proof_mode_abstract_frontend_interface/handoffs/phase-2-handoff-20261130T055049Z.md`
- `specs/952_proof_mode_abstract_frontend_interface/handoffs/phase-4-handoff-20261130T063255Z.md`
- `specs/952_proof_mode_abstract_frontend_interface/issues.jsonl` — nine recorded issues and wins
