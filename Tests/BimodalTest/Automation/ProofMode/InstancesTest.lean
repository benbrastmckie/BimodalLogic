/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances

/-!
# Acceptance tests for the per-language interface instances

TM⁻, TM⋆ and TM▷ are instances of the proof-mode interface. This file makes that claim an
assertion rather than a promise, in the three ways an instance can be nominal rather than real:

1. **A generic rule actually reaches the calculus.** Each example below applies a declaration
   proved once over its class, at a non-TM calculus, with the target context explicit and no
   rule restated. If an instance were only nominally present, the generic declaration would not
   elaborate at it.
2. **The instance names itself.** `Boolean.languageName` is the only source of a printed
   language name in proof mode, so each calculus's `rfl` row is what a diagnostic will actually
   say about it.
3. **Absence is a fact, not an omission.** TM⁻ supplies `Modal.stability := none` and both
   `Temporal.strictFuture`/`strictPast := none`. Instance-field absence IS how the interface
   refuses the `⊡`, Until and Since rules at a language without those operators, so each `none`
   is pinned by `rfl` rather than left implicit.

Plus a fourth, measured: every new instance's axiom set is pinned at `[propext]` by a
`#guard_msgs`-wrapped `#print axioms` row, in the shape `AxiomAuditTest.lean` already uses.

## These are rule-level, not tactic scripts — and why

Deliberately modelled on `FormalSystem/Theorems/ProofMode/Instances.lean`'s own
`InstanceChecks` section rather than on `lstart`/`lintro` scripts. Tactic-level support at a
non-TM calculus waits on the deletion of `Judgment.language`, to which
`FormalSystem/Automation/ProofMode/Meta.lean`'s own docstring already commits: a TM⁻ goal passes
the structural judgment reader but is reported as TM by every site that reads that field. Until
that lands, a tactic script at TM⁻ would be testing the elaborator's language field rather than
the instance, so the instance is tested where it actually lives.

## Why the `[propext]` rows are intentionally narrow

The same reading `AxiomAuditTest.lean` records. `[propext]` is the narrow side of the
deduction-theorem boundary. Every row below is `[propext]` because each of these calculi
supplies its own native deduction theorem, so `HilbertBase`'s derivations never route through
`FormalSystem/Metalogic/`, where `Classical.choice` and `Quot.sound` enter. A newly classical
row here is a finding about the instance, never a stale expectation to widen — widening one
would delete the only evidence that these instances sit on the narrow side at all.

## No new `throwError` path

This record adds no elaborator diagnostic: every deliverable is rule-level, so the task's
negative-test obligation (a `#guard_msgs` pin per new `throwError`) has no applicable site
here. The per-site diagnostic pins stay in
`Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`, unchanged.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.ProofMode

namespace BimodalTest.Automation.ProofMode.InstancesTest

variable {fc : FrameClass}

/-! ## TM⁻

Eight classes: `Boolean`, `BooleanTransform`, `ConjElim`, `Modal`, `ModalBoolean`, `Temporal`,
`TemporalBoolean`, `TemporalDense`.
-/

open FormalSystem.MinusLanguage

/-- The generic left conjunction elimination applied at TM⁻, with the target context explicit. -/
example (A B : MinusFormula) (Γ : FormalSystem.MinusLanguage.Context)
    (d : Γ ⊢⁻[fc] A.and B) : Γ ⊢⁻[fc] A :=
  Boolean.conjElimL (Γ := Γ) d

/-- The generic cut applied at TM⁻, with the target context explicit. -/
example (A B : MinusFormula) (Γ : FormalSystem.MinusLanguage.Context) (hA : Γ ⊢⁻[fc] A)
    (d : (A :: Γ) ⊢⁻[fc] B) : Γ ⊢⁻[fc] B :=
  Boolean.cutIn (Γ := Γ) hA d

/-- The generic disjunction elimination applied at TM⁻: the `BooleanTransform` instance. -/
example (A B C : MinusFormula) (Γ : FormalSystem.MinusLanguage.Context) (hOr : Γ ⊢⁻[fc] A.or B)
    (hAC : Γ ⊢⁻[fc] A.imp C) (hBC : Γ ⊢⁻[fc] B.imp C) : Γ ⊢⁻[fc] C :=
  BooleanTransform.orElim Γ A B C hOr hAC hBC

/-- The generic scope introduction at TM⁻'s `□`, the same declaration TM and TM⁺ reach. -/
example (Γ : FormalSystem.MinusLanguage.Context) (φ : MinusFormula) (d : Γ ⊢⁻[fc] φ) :
    (Γ.map MinusFormula.box) ⊢⁻[fc] φ.box :=
  Modal.scopeIntro minusBoxNecessity Γ φ d

/-- The generic T rule at TM⁻'s `□`. -/
example (A : MinusFormula) (Γ : FormalSystem.MinusLanguage.Context)
    (h : Γ ⊢⁻[fc] A.box) : Γ ⊢⁻[fc] A :=
  Modal.necElim minusBoxNecessity h

/-! ### The four new `Tense` field suppliers, reached through generic rules

`minusFutureMono`, `minusPastMono`, `minusFutureBind` and `minusPastBind` are the four closed
schemata TM⁻ had no ready declaration for. Each is exercised below through a declaration proved
once over a direction given as a parameter — `Temporal.evConsequence` consumes `mono` and
`Temporal.evBind` consumes `bind` — rather than by restating the schema.
-/

/-- `Temporal.evConsequence` at TM⁻'s future direction: consumes `minusFutureMono`. -/
example (Γ : FormalSystem.MinusLanguage.Context) (A B : MinusFormula)
    (hMap : Γ ⊢⁻[fc] (A.imp B).allFuture) (hA : Γ ⊢⁻[fc] A.someFuture) :
    Γ ⊢⁻[fc] B.someFuture :=
  Temporal.evConsequence minusFutureTense hMap hA

/-- `Temporal.evConsequence` at TM⁻'s past direction: consumes `minusPastMono`. -/
example (Γ : FormalSystem.MinusLanguage.Context) (A B : MinusFormula)
    (hMap : Γ ⊢⁻[fc] (A.imp B).allPast) (hA : Γ ⊢⁻[fc] A.somePast) :
    Γ ⊢⁻[fc] B.somePast :=
  Temporal.evConsequence minusPastTense hMap hA

/-- `Temporal.evBind` at TM⁻'s future direction: consumes `minusFutureBind`. -/
example (Γ : FormalSystem.MinusLanguage.Context) (A B : MinusFormula)
    (hMap : Γ ⊢⁻[fc] (A.imp B.someFuture).allFuture) (hA : Γ ⊢⁻[fc] A.someFuture) :
    Γ ⊢⁻[fc] B.someFuture :=
  Temporal.evBind minusFutureTense hMap hA

/-- `Temporal.evBind` at TM⁻'s past direction: consumes `minusPastBind`. -/
example (Γ : FormalSystem.MinusLanguage.Context) (A B : MinusFormula)
    (hMap : Γ ⊢⁻[fc] (A.imp B.somePast).allPast) (hA : Γ ⊢⁻[fc] A.somePast) :
    Γ ⊢⁻[fc] B.somePast :=
  Temporal.evBind minusPastTense hMap hA

/-- `Temporal.scopeIntro` at TM⁻'s future direction. -/
example (Γ : FormalSystem.MinusLanguage.Context) (φ : MinusFormula) (d : Γ ⊢⁻[fc] φ) :
    (Γ.map MinusFormula.allFuture) ⊢⁻[fc] φ.allFuture :=
  Temporal.scopeIntro minusFutureTense Γ φ d

/-- `Dense.allCollapse` at TM⁻'s future direction: the `TemporalDense` instance, gated on the
frame class exactly as the class states it. -/
example (hFrame : FrameClass.Dense ≤ fc) (Γ : FormalSystem.MinusLanguage.Context) (φ : MinusFormula)
    (h : Γ ⊢⁻[fc] φ.allFuture.allFuture) : Γ ⊢⁻[fc] φ.allFuture :=
  Dense.allCollapse minusDenseFuture hFrame Γ h

/-- `Dense.allCollapse` at TM⁻'s past direction: the half TM⁻ has no axiom for. -/
example (hFrame : FrameClass.Dense ≤ fc) (Γ : FormalSystem.MinusLanguage.Context) (φ : MinusFormula)
    (h : Γ ⊢⁻[fc] φ.allPast.allPast) : Γ ⊢⁻[fc] φ.allPast :=
  Dense.allCollapse minusDensePast hFrame Γ h

/-! ## TM⋆ and TM▷

The Boolean family only: `Boolean`, `BooleanTransform`, `ConjElim`. Their `Modal`, `Stability`,
`Temporal` and frame-class instances are a named follow-up, not an omission this file should
pretend away.
-/

/-- The generic left conjunction elimination applied at TM⋆. -/
example (A B : FormalSystem.StarLanguage.StarFormula)
    (Γ : FormalSystem.StarLanguage.StarContext)
    (d : FormalSystem.StarLanguage.StarDerivationTree fc Γ (A.and B)) :
    FormalSystem.StarLanguage.StarDerivationTree fc Γ A :=
  Boolean.conjElimL (Γ := Γ) d

/-- The generic cut applied at TM⋆. -/
example (A B : FormalSystem.StarLanguage.StarFormula)
    (Γ : FormalSystem.StarLanguage.StarContext)
    (hA : FormalSystem.StarLanguage.StarDerivationTree fc Γ A)
    (d : FormalSystem.StarLanguage.StarDerivationTree fc (A :: Γ) B) :
    FormalSystem.StarLanguage.StarDerivationTree fc Γ B :=
  Boolean.cutIn (Γ := Γ) hA d

/-- The generic left conjunction elimination applied at TM▷. -/
example (A B : FormalSystem.OpenLanguage.OpenFormula)
    (Γ : FormalSystem.OpenLanguage.OpenContext)
    (d : FormalSystem.OpenLanguage.OpenDerivationTree fc Γ (A.and B)) :
    FormalSystem.OpenLanguage.OpenDerivationTree fc Γ A :=
  Boolean.conjElimL (Γ := Γ) d

/-- The generic cut applied at TM▷. -/
example (A B : FormalSystem.OpenLanguage.OpenFormula)
    (Γ : FormalSystem.OpenLanguage.OpenContext)
    (hA : FormalSystem.OpenLanguage.OpenDerivationTree fc Γ A)
    (d : FormalSystem.OpenLanguage.OpenDerivationTree fc (A :: Γ) B) :
    FormalSystem.OpenLanguage.OpenDerivationTree fc Γ B :=
  Boolean.cutIn (Γ := Γ) hA d

/-! ## Each instance names itself

`Boolean.languageName` is the only source of a printed language name in proof mode, so these
three rows are what a diagnostic resolved at each calculus will actually say.
-/

/-- TM⁻ names itself. -/
example : Boolean.languageName MinusD = "TM⁻" := rfl

/-- TM⋆ names itself. -/
example : Boolean.languageName FormalSystem.StarLanguage.StarDerivationTree = "TM⋆" := rfl

/-- TM▷ names itself. -/
example : Boolean.languageName FormalSystem.OpenLanguage.OpenDerivationTree = "TM▷" := rfl

/-! ## Absence as a fact

Three `rfl` rows pinning that TM⁻ supplies `none` where it has no operator. This is the
interface's refusal mechanism: the `⊡` rules, the Until rules and the Since rules take their
bundle as a parameter, so they are unreachable at TM⁻ by construction rather than by an
elaborator-level language comparison.
-/

/-- TM⁻ has one necessity operator, so no stability bundle. -/
example : Modal.stability (D := MinusD) = none := rfl

/-- TM⁻ is tense-primitive, so no Until bundle. -/
example : Temporal.strictFuture (D := MinusD) = none := rfl

/-- TM⁻ is tense-primitive, so no Since bundle. -/
example : Temporal.strictPast (D := MinusD) = none := rfl

/-! ## Pinned axiom sets

Sixteen rows: TM⁻'s eight instances plus its `HilbertBase` value and `minusSubstContext`,
TM⋆'s three and TM▷'s three, each at `[propext]`, with five more for the pinned field suppliers
in the section below — twenty-one in all. See the module docstring on why these are
intentionally narrow.
-/

/--
info: 'FormalSystem.Theorems.ProofMode.instBooleanMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instBooleanMinus

/--
info: 'FormalSystem.Theorems.ProofMode.instBooleanTransformMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instBooleanTransformMinus

/--
info: 'FormalSystem.Theorems.ProofMode.instConjElimMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instConjElimMinus

/--
info: 'FormalSystem.Theorems.ProofMode.instModalMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instModalMinus

/--
info: 'FormalSystem.Theorems.ProofMode.instModalBooleanMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instModalBooleanMinus

/--
info: 'FormalSystem.Theorems.ProofMode.instTemporalMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instTemporalMinus

/--
info: 'FormalSystem.Theorems.ProofMode.instTemporalBooleanMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instTemporalBooleanMinus

/--
info: 'FormalSystem.Theorems.ProofMode.instTemporalDenseMinus' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instTemporalDenseMinus

/--
info: 'FormalSystem.Theorems.ProofMode.minusHilbertBase' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.minusHilbertBase

/--
info: 'FormalSystem.MinusLanguage.ProofMode.minusSubstContext' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.MinusLanguage.ProofMode.minusSubstContext

/--
info: 'FormalSystem.Theorems.ProofMode.instBooleanStar' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instBooleanStar

/--
info: 'FormalSystem.Theorems.ProofMode.instBooleanTransformStar' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instBooleanTransformStar

/--
info: 'FormalSystem.Theorems.ProofMode.instConjElimStar' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instConjElimStar

/--
info: 'FormalSystem.Theorems.ProofMode.instBooleanOpen' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instBooleanOpen

/--
info: 'FormalSystem.Theorems.ProofMode.instBooleanTransformOpen' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instBooleanTransformOpen

/--
info: 'FormalSystem.Theorems.ProofMode.instConjElimOpen' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.Theorems.ProofMode.instConjElimOpen

/-! ## The four pinned `Tense` suppliers, measured in their own right -/

/--
info: 'FormalSystem.MinusLanguage.ProofMode.minusFutureMono' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.MinusLanguage.ProofMode.minusFutureMono

/--
info: 'FormalSystem.MinusLanguage.ProofMode.minusFutureBind' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.MinusLanguage.ProofMode.minusFutureBind

/--
info: 'FormalSystem.MinusLanguage.ProofMode.minusPastMono' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.MinusLanguage.ProofMode.minusPastMono

/--
info: 'FormalSystem.MinusLanguage.ProofMode.minusPastBind' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.MinusLanguage.ProofMode.minusPastBind

/--
info: 'FormalSystem.MinusLanguage.ProofMode.minusDensityPast' depends on axioms: [propext]
-/
#guard_msgs in
#print axioms FormalSystem.MinusLanguage.ProofMode.minusDensityPast

end BimodalTest.Automation.ProofMode.InstancesTest
