/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.HilbertBase
import FormalSystem.StarLanguage.StarDeduction

/-!
# TM⋆ as an instance of the proof-mode interface

TM⋆'s Boolean family: `Boolean`, `BooleanTransform` and `ConjElim` over `StarFormula` and
`StarDerivationTree`.

The whole module is three instances over one `HilbertBase` value, because TM⋆'s propositional
basis is the standard classical Hilbert one (`StarAxiom.prop_k`, `prop_s`, `ex_falso`, `peirce`)
and `FormalSystem/StarLanguage/StarDeduction.lean` supplies the deduction theorem and context
substitution. **No TM⋆ metatheory is proved here**: every field below cites a landed
declaration, as this record's own scope requires.

## What is deliberately absent

TM⋆'s `Modal`, `Stability`, `Temporal`, `TemporalBoolean` and frame-class instances. They are
feasible — `starGeneralizedModalK`, `starGeneralizedTemporalK`, `starGeneralizedPastK` and
`starGeneralizedStabK` all exist — but they are a named follow-up rather than this record's
scope. Two TM⋆ operators have no interface slot at all: the register modalities `timeStore` and
`timeRecall`, whose obstruction is already written in `FormalSystem/StarLanguage/README.md`.

## References

* `FormalSystem/Theorems/ProofMode/HilbertBase.lean` — the bridge supplying the Boolean family
* `FormalSystem/StarLanguage/StarDeduction.lean` — `starDeductionTheorem`, `starSubstContext`
* `docs/user-guide/proof-mode/languages.md` — the per-language accounting

## Tags

proof-mode · interface · instances · star-language · boolean-family
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.StarLanguage

/-- TM⋆'s classical Hilbert basis and its deduction theorem. -/
def starHilbertBase : HilbertBase StarFormula StarDerivationTree where
  assumption Γ A h := .assumption Γ A h
  mp hAB hA := .modus_ponens _ _ _ hAB hA
  weakening d h := .weakening _ _ _ d h
  exFalso Γ A := .axiom Γ _ (StarAxiom.ex_falso A) (FrameClass.base_le _)
  peirce Γ A B := .axiom Γ _ (StarAxiom.peirce A B) (FrameClass.base_le _)
  deduction Γ A B d := FormalSystem.StarLanguage.ProofMode.starDeductionTheorem Γ A B d

/-- TM⋆'s Boolean-family instance. `substContext` is `starSubstContext`; every closed schema
comes from the bridge. -/
instance instBooleanStar : Boolean StarFormula StarDerivationTree where
  languageName := "TM⋆"
  assumption Γ A h := .assumption Γ A h
  modusPonens hAB hA := .modus_ponens _ _ _ hAB hA
  weakening d h := .weakening _ _ _ d h
  liftFrame h d := d.lift h
  substContext d hs := FormalSystem.StarLanguage.ProofMode.starSubstContext d hs
  pairing A B := starHilbertBase.pairing A B
  doubleNegation A := starHilbertBase.doubleNegation A
  notNotIntro A := starHilbertBase.notNotIntro A
  contraposeImp A B := starHilbertBase.contraposeImp A B
  impRefl A := starHilbertBase.impRefl A
  impTrans h₁ h₂ := starHilbertBase.impTrans h₁ h₂
  impPost A B C := starHilbertBase.impPost A B C
  impCompose A B C := starHilbertBase.impCompose A B C

/-- TM⋆'s derivation-transforming capability, a sibling class rather than part of `Boolean` for
the measured reason recorded on `BooleanTransform`. -/
instance instBooleanTransformStar : BooleanTransform StarFormula StarDerivationTree where
  deduction Γ A B d := starHilbertBase.deduction Γ A B d
  orElim Γ A B C hOr hAC hBC := starHilbertBase.orElim Γ A B C hOr hAC hBC

/-- TM⋆'s conjunction-elimination capability, likewise a sibling class. -/
instance instConjElimStar : ConjElim StarFormula StarDerivationTree where
  lceImp A B := starHilbertBase.lceImp A B
  rceImp A B := starHilbertBase.rceImp A B

end FormalSystem.Theorems.ProofMode
