/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Modal
import FormalSystem.Theorems.ProofMode.PlusRules

/-!
# TM⁺ as an instance of the proof-mode interface

TM⁺'s instances of the interface classes. Every field is filled by a declaration that already
exists in the TM⁺ calculus, native wherever a native derivation exists and transferred by
`ofTMSubst` only where TM⁺ has no native derivation of its own to offer. The field-supply
policy is what fixes each language's axiom profile, so a field moved from transfer to native
is recorded rather than left to be discovered by a pinned row going green.

No rule is stated here. A further language adds its own module beside this one and changes
neither this file nor any family module.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.PlusLanguage FormalSystem.PlusLanguage.ProofMode

variable {fc : FrameClass}

/-- Substitute the two ordered TM⁺ arguments of a transferred binary schema. -/
private def plusAssignTwo (A B : PlusFormula) (p : Atom) : PlusFormula :=
  if p.freshIndex == some 0 then A else B

/-- Closed transitivity of TM⁺ implication, by `prop_k` and `prop_s` at the two premises. -/
private def plusImpTrans {A B C : PlusFormula}
    (h₁ : PlusDerivationTree fc [] (A.imp B)) (h₂ : PlusDerivationTree fc [] (B.imp C)) :
    PlusDerivationTree fc [] (A.imp C) :=
  .modus_ponens [] _ _
    (.modus_ponens [] _ _ (.axiom [] _ (.prop_k A B C) (FrameClass.base_le fc))
      (.modus_ponens [] _ _ (.axiom [] _ (.prop_s (B.imp C) A) (FrameClass.base_le fc)) h₂))
    h₁

/-- TM⁺'s Boolean-family instance.

Native: assumption, modus ponens, weakening, frame lifting, deduction, context substitution,
and disjunction elimination, each a `PlusDerivationTree` operation built by structural
recursion. Transferred: the two negation schemata, which TM⁺ has no native derivation of —
`ofTMSubst` reads the proved TM schema at an opaque TM⁺ argument. -/
instance instBooleanPlus : Boolean PlusFormula PlusDerivationTree where
  languageName := "TM⁺"
  assumption Γ A h := .assumption Γ A h
  modusPonens hAB hA := ctxMp hAB hA
  weakening d h := weaken d h
  liftFrame h d := d.lift h
  deduction Γ A B d := deductionTheorem Γ A B d
  substContext d hs := PlusLanguage.ProofMode.substContext d hs
  pairing A B := PlusLanguage.ProofMode.pairing A B
  orElim Γ A B C hOr hAC hBC := PlusLanguage.ProofMode.orElim Γ A B C hOr hAC hBC
  doubleNegation A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.Propositional.doubleNegation (TemporalSchema.atom 0))
  notNotIntro A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.Combinators.notNotIntro (TemporalSchema.atom 0))
  contraposeImp A B := .ofTMSubst (plusAssignTwo A B)
    (FormalSystem.Theorems.Propositional.contraposeImp
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  impRefl A := PlusLanguage.ProofMode.identity A
  impTrans h₁ h₂ := plusImpTrans h₁ h₂

/-- TM⁺'s conjunction-elimination capability, kept out of the Boolean instance for the measured
reason recorded on `ConjElim`: these two transfers are TM⁺'s only Boolean-family suppliers that
reach `Classical.choice`. -/
instance instConjElimPlus : ConjElim PlusFormula PlusDerivationTree where
  lceImp A B := PlusLanguage.ProofMode.lceImp A B
  rceImp A B := PlusLanguage.ProofMode.rceImp A B

/-! ## The Modal family

TM⁺ has two necessity operators, so it supplies the stability bundle. Both are `Necessity`
values of the same shape, which is what lets one proof of each S5 rule serve both.
-/

/-- TM⁺'s `□`. 4 is the primitive `modal_4`; 5 is the TM schema transferred by substitution,
TM⁺ having no native 5 of its own to re-derive from. -/
def plusBoxNecessity : Necessity PlusFormula PlusDerivationTree where
  operator := PlusFormula.box
  dist A B := .axiom [] _ (.modal_k_dist A B) (FrameClass.base_le _)
  nec A h := .necessitation A h
  t A := .axiom [] _ (.modal_t A) (FrameClass.base_le _)
  four A := .axiom [] _ (.modal_4 A) (FrameClass.base_le _)
  five A := .ofTMSubst (fun _ => A) (Congruence.diamond5 (TemporalSchema.atom 0))

/-- TM⁺'s `⨀`, native throughout: `stab_k`, derived `stabNecessitation`, `stab_t`, `stab_4`
and `stab_5` are all TM⁺'s own. -/
def plusStabNecessity : Necessity PlusFormula PlusDerivationTree where
  operator := PlusFormula.stab
  dist A B := .axiom [] _ (.stab_k A B) (FrameClass.base_le _)
  nec _ h := stabNecessitation h
  t A := .axiom [] _ (.stab_t A) (FrameClass.base_le _)
  four A := .axiom [] _ (.stab_4 A) (FrameClass.base_le _)
  five A := .axiom [] _ (.stab_5 A) (FrameClass.base_le _)

/-- TM⁺'s Modal-family instance, with the stability bundle a language carrying both operators
provides. -/
instance instModalPlus : Modal PlusFormula PlusDerivationTree where
  toBoolean := instBooleanPlus
  box := plusBoxNecessity
  stability := some
    { necessity := plusStabNecessity
      fromBox := fun A => .axiom [] _ (.box_stab A) (FrameClass.base_le _) }

end FormalSystem.Theorems.ProofMode
