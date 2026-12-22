/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.HilbertBase
import FormalSystem.OpenLanguage.OpenDeduction

/-!
# TM▷ as an instance of the proof-mode interface

TM▷'s Boolean family: `Boolean`, `BooleanTransform` and `ConjElim` over `OpenFormula` and
`OpenDerivationTree`.

The whole module is three instances over one `HilbertBase` value, because TM▷'s propositional
basis is the standard classical Hilbert one (`OpenAxiom.prop_k`, `prop_s`, `ex_falso`, `peirce`)
and `FormalSystem/OpenLanguage/OpenDeduction.lean` supplies the deduction theorem and context
substitution. **No TM▷ metatheory is proved here**: every field below cites a landed
declaration, as this record's own scope requires.

## What is deliberately absent

TM▷'s `Modal`, `Stability`, `Temporal`, `TemporalBoolean` and frame-class instances, which are a
named follow-up behind the standing L▷ demotion ruling rather than this record's scope. Two TM▷
operators have no interface slot at all: `ofut` (`▷`) and `opast` (`◁`), each carrying a full
K/T/4/5 set, while `Modal` holds one `box` plus one optional `stability`.

## References

* `FormalSystem/Theorems/ProofMode/HilbertBase.lean` — the bridge supplying the Boolean family
* `FormalSystem/OpenLanguage/OpenDeduction.lean` — `openDeductionTheorem`, `openSubstContext`
* `docs/user-guide/proof-mode/languages.md` — the per-language accounting

## Tags

proof-mode · interface · instances · open-language · boolean-family
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.OpenLanguage

/-- TM▷'s classical Hilbert basis and its deduction theorem. -/
def openHilbertBase : HilbertBase OpenFormula OpenDerivationTree where
  assumption Γ A h := .assumption Γ A h
  mp hAB hA := .modus_ponens _ _ _ hAB hA
  weakening d h := .weakening _ _ _ d h
  exFalso Γ A := .axiom Γ _ (OpenAxiom.ex_falso A) (FrameClass.base_le _)
  peirce Γ A B := .axiom Γ _ (OpenAxiom.peirce A B) (FrameClass.base_le _)
  deduction Γ A B d := FormalSystem.OpenLanguage.ProofMode.openDeductionTheorem Γ A B d

/-- TM▷'s Boolean-family instance. `substContext` is `openSubstContext`; every closed schema
comes from the bridge. -/
instance instBooleanOpen : Boolean OpenFormula OpenDerivationTree where
  languageName := "TM▷"
  assumption Γ A h := .assumption Γ A h
  modusPonens hAB hA := .modus_ponens _ _ _ hAB hA
  weakening d h := .weakening _ _ _ d h
  liftFrame h d := d.lift h
  substContext d hs := FormalSystem.OpenLanguage.ProofMode.openSubstContext d hs
  pairing A B := openHilbertBase.pairing A B
  doubleNegation A := openHilbertBase.doubleNegation A
  notNotIntro A := openHilbertBase.notNotIntro A
  contraposeImp A B := openHilbertBase.contraposeImp A B
  impRefl A := openHilbertBase.impRefl A
  impTrans h₁ h₂ := openHilbertBase.impTrans h₁ h₂
  impPost A B C := openHilbertBase.impPost A B C
  impCompose A B C := openHilbertBase.impCompose A B C

/-- TM▷'s derivation-transforming capability, a sibling class rather than part of `Boolean` for
the measured reason recorded on `BooleanTransform`. -/
instance instBooleanTransformOpen : BooleanTransform OpenFormula OpenDerivationTree where
  deduction Γ A B d := openHilbertBase.deduction Γ A B d
  orElim Γ A B C hOr hAC hBC := openHilbertBase.orElim Γ A B C hOr hAC hBC

/-- TM▷'s conjunction-elimination capability, likewise a sibling class. -/
instance instConjElimOpen : ConjElim OpenFormula OpenDerivationTree where
  lceImp A B := openHilbertBase.lceImp A B
  rceImp A B := openHilbertBase.rceImp A B

end FormalSystem.Theorems.ProofMode
