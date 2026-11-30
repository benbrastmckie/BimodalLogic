/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.ModalBoolean
import FormalSystem.Theorems.ProofMode.TemporalBoolean
import FormalSystem.Theorems.ProofMode.TemporalDense
import FormalSystem.Theorems.ProofMode.HilbertBase
import FormalSystem.Theorems.MinusTemporalDerived

/-!
# TM⁻ as an instance of the proof-mode interface

TM⁻'s instances of the interface classes. The language is `MinusFormula` and the derivation
family is `MinusLanguage.DerivationTree`, abbreviated `MinusD` here so a class application reads
without the ambient `DerivationTree` ambiguity.

TM⁻ instantiates EIGHT of the fourteen interface classes, which is the correct deliverable
rather than a partial one: a language's instance is the set of classes for the operators it
actually has, and TM⁻ is tense-primitive with one necessity operator. The six it does not
instantiate each have a named reason, recorded in `docs/user-guide/proof-mode/languages.md`.

## Where each field comes from

Everything propositional comes from `HilbertBase` through `minusHilbertBase`: TM⁻'s axiom
basis has `prop_k`, `prop_s`, `ex_falso` and `peirce`, and
`FormalSystem/Theorems/MinusDeduction.lean` has the deduction theorem, so the eight closed
`Boolean` schemata, both `ConjElim` fields and `BooleanTransform.orElim` are the bridge's
derivations rather than eleven new TM⁻ proofs. What TM⁻ supplies itself is exactly what the
bridge cannot reach: `liftFrame` (its own frame-class gating), `substContext`
(`minusSubstContext`, by structural recursion over its own constructors) and `languageName`.

The temporal half's two `Tense` bundles need four closed schemata TM⁻ has no ready declaration
for — `mono` and `bind` per direction — which are derived here once per field, per
`Instances/README.md`'s rule.

## The 5 trap

`Necessity.five` wants `⊢ ◇A → □◇A`, i.e. `⊢ dualOf box A → box (dualOf box A)`. TM⁻'s own
`Axiom.modal_5` is the **5-collapse** shape `◇□φ → □φ` and does not fill it. The filler is
`notBoxImpBoxNotBox` at the negated argument: `⊢⁻ ¬□χ → □¬□χ` at `χ := A.neg` is exactly
`⊢⁻ ¬□¬A → □¬□¬A`.

## No rule is stated here

A rule proved over a class lives in that class's family module. This file holds field suppliers
and instances only, as `Instances/TM.lean` and `Instances/Plus.lean` do.

## References

* `FormalSystem/Theorems/ProofMode/HilbertBase.lean` — the bridge supplying the Boolean family
* `FormalSystem/Theorems/MinusDeduction.lean` — `minusDeductionTheorem`, `boxImpBoxBox`,
  `notBoxImpBoxNotBox`
* `FormalSystem/Theorems/MinusTemporalDerived.lean` — the tense suppliers `temp_k`-level `hK`,
  `h4`, `pastNecessitation`, `tcFuture`, `tcPast`
* `docs/user-guide/proof-mode/languages.md` — the per-language and per-class accounting

## Tags

proof-mode · interface · instances · minus-language · tense-primitive
-/

namespace FormalSystem.MinusLanguage.ProofMode

open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.MinusLanguage
open FormalSystem.Metalogic.Conservativity

/-! ## Context substitution

The one structural operation TM⁻ had no declaration for. Structural recursion, transcribing
`FormalSystem/StarLanguage/StarDeduction.lean`'s `starSubstContext` arm for arm: the three
empty-context rules (MN, TN, TR) are re-weakened into the target context, and `weakening`
composes its inclusion into the substitution it recurses with.
-/

/-- **Context substitution for TM⁻**: replace each assumption of the source context `Δ` by a
derivation in a common target context `Γ`. -/
def minusSubstContext {fc : FrameClass} : {Γ Δ : Context} → {A : MinusFormula} →
    (Δ ⊢⁻[fc] A) → (∀ ψ, ψ ∈ Δ → Γ ⊢⁻[fc] ψ) → (Γ ⊢⁻[fc] A)
  | _, _, _, .axiom _ φ ax hfc, _ => .axiom _ φ ax hfc
  | _, _, _, .assumption _ φ hφ, hs => hs φ hφ
  | _, _, _, .modus_ponens _ _ _ d₁ d₂, hs =>
      .modus_ponens _ _ _ (minusSubstContext d₁ hs) (minusSubstContext d₂ hs)
  | _, _, _, .necessitation φ d, _ => minusThmIn _ (.necessitation φ d)
  | _, _, _, .temporal_necessitation φ d, _ => minusThmIn _ (.temporal_necessitation φ d)
  | _, _, _, .time_reflection φ d, _ => minusThmIn _ (.time_reflection φ d)
  | _, _, _, .weakening _ _ _ d h, hs =>
      minusSubstContext d (fun ψ hψ => hs ψ (h hψ))

end FormalSystem.MinusLanguage.ProofMode

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.MinusLanguage FormalSystem.MinusLanguage.ProofMode
open FormalSystem.Metalogic.Conservativity

/-- TM⁻'s derivation family. `FormalSystem.MinusLanguage.DerivationTree` collides by name with
`FormalSystem.ProofSystem.DerivationTree`, which this namespace's headers open, so every class
application below names the family through this abbreviation instead of disambiguating at each
site. -/
abbrev MinusD : FrameClass → List MinusFormula → MinusFormula → Type :=
  FormalSystem.MinusLanguage.DerivationTree

/-! ## The Hilbert base

TM⁻'s six base operations. Nothing propositional is proved below this value: the eight closed
`Boolean` schemata, both `ConjElim` fields and `BooleanTransform.orElim` are read off the
bridge's derivations over it.
-/

/-- TM⁻'s classical Hilbert basis and its deduction theorem, the value every Boolean-family
field below is derived from. -/
def minusHilbertBase : HilbertBase MinusFormula MinusD where
  assumption Γ A h := .assumption Γ A h
  mp hAB hA := .modus_ponens _ _ _ hAB hA
  weakening d h := .weakening _ _ _ d h
  exFalso Γ A := .axiom Γ _ (Axiom.ex_falso A) (FrameClass.base_le _)
  peirce Γ A B := .axiom Γ _ (Axiom.peirce A B) (FrameClass.base_le _)
  deduction Γ A B d := minusDeductionTheorem Γ A B d

/-! ## The Boolean family -/

/-- TM⁻'s Boolean-family instance. Three fields are TM⁻'s own — `languageName`, `liftFrame`
(frame-class gating) and `substContext` (`minusSubstContext`) — plus the two structural
operations shared with the bridge. Every closed schema comes from `minusHilbertBase`. -/
instance instBooleanMinus : Boolean MinusFormula MinusD where
  languageName := "TM⁻"
  assumption Γ A h := .assumption Γ A h
  modusPonens hAB hA := .modus_ponens _ _ _ hAB hA
  weakening d h := .weakening _ _ _ d h
  liftFrame h d := d.lift h
  substContext d hs := minusSubstContext d hs
  pairing A B := minusHilbertBase.pairing A B
  doubleNegation A := minusHilbertBase.doubleNegation A
  notNotIntro A := minusHilbertBase.notNotIntro A
  contraposeImp A B := minusHilbertBase.contraposeImp A B
  impRefl A := minusHilbertBase.impRefl A
  impTrans h₁ h₂ := minusHilbertBase.impTrans h₁ h₂
  impPost A B C := minusHilbertBase.impPost A B C
  impCompose A B C := minusHilbertBase.impCompose A B C

/-- TM⁻'s derivation-transforming capability, a sibling class rather than part of `Boolean` for
the measured reason recorded on `BooleanTransform`. Both fields come from the bridge, so both
are as cheap as TM⁻'s own deduction theorem. -/
instance instBooleanTransformMinus : BooleanTransform MinusFormula MinusD where
  deduction Γ A B d := minusHilbertBase.deduction Γ A B d
  orElim Γ A B C hOr hAC hBC := minusHilbertBase.orElim Γ A B C hOr hAC hBC

/-- TM⁻'s conjunction-elimination capability, likewise a sibling class. Both fields come from
the bridge. -/
instance instConjElimMinus : ConjElim MinusFormula MinusD where
  lceImp A B := minusHilbertBase.lceImp A B
  rceImp A B := minusHilbertBase.rceImp A B

/-! ## The Modal family

TM⁻ has one necessity operator, so `stability := none`. That is not an omission: instance
absence IS how the interface refuses the `⊡` rules at a language without `⊡`.
-/

/-- TM⁻'s `□`. K, T and 4 are the axioms `modal_k`, `modal_t` and the derived
`boxImpBoxBox`; `nec` is the `necessitation` constructor. 5 is `notBoxImpBoxNotBox` at the
negated argument — see the module docstring on why `Axiom.modal_5` does not fill this field. -/
def minusBoxNecessity : Necessity MinusFormula MinusD where
  operator := MinusFormula.box
  dist A B := .axiom [] _ (Axiom.modal_k A B) (FrameClass.base_le _)
  nec A h := .necessitation A h
  t A := .axiom [] _ (Axiom.modal_t A) (FrameClass.base_le _)
  four A := boxImpBoxBox A
  five A := notBoxImpBoxNotBox (MinusFormula.neg A)

/-- TM⁻'s Modal-family instance. -/
instance instModalMinus : Modal MinusFormula MinusD where
  toBoolean := instBooleanMinus
  box := minusBoxNecessity
  stability := none

/-- TM⁻'s ModalBoolean interaction. The class has no field of its own: every member is derived
from the necessity data and `Boolean`'s closed schemata. -/
instance instModalBooleanMinus : ModalBoolean MinusFormula MinusD where
  toModal := instModalMinus

end FormalSystem.Theorems.ProofMode
