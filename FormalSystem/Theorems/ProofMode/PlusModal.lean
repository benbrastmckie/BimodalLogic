/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusRules
import FormalSystem.Theorems.ProofMode.Modal

/-!
# Native TM⁺ possibility rules

Possibility introduction and consequence transfer the checked TM derivations at arbitrary
TM⁺ formulas. Context substitution supplies the caller's opaque premise derivations.

The carrying rules let a fact enter a scope intact rather than stripped: `boxKeep` and
`diamondKeep` for `□`/`◇`, and `stabKeep` and `dstabKeep` for `⊡`/`⟐`. All four instantiate
the shared `NecessityS5` statement, which states 4 and 5 once over a necessity operator given as
a parameter.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass DerivationTree)
open FormalSystem.Theorems.ProofMode.Congruence (NecessityS5 plusKit plusBoxS5 plusStabS5)

variable {fc : FrameClass} {Γ : PlusContext}

private def atom (n : Nat) : Formula := .atom (Atom.mkFresh "" n)

private def assign (A B : PlusFormula) (p : Atom) : PlusFormula :=
  if p.freshIndex == some 0 then A else B

/-- Any current assertion is possible, by the source calculus's modal T rule. -/
def diamondIntro {A : PlusFormula} (hA : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ A.diamond :=
  substContext (.ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.ProofMode.diamondIntro (.assumption [atom 0] (atom 0) (by simp))))
      (consContextProofs hA (nilContextProofs Γ))

/-- Map a possibility with a necessary implication, retaining its modal scope. -/
def diamondConsequence {A B : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (A.imp B).box)
    (hA : PlusDerivationTree fc Γ A.diamond) : PlusDerivationTree fc Γ B.diamond :=
  substContext (.ofTMSubst (assign A B)
    (FormalSystem.Theorems.ProofMode.diamondConsequence
      (Γ := [((atom 0).imp (atom 1)).box, (atom 0).diamond])
      (A := atom 0) (B := atom 1)
      (.assumption _ _ (by simp)) (.assumption _ _ (by simp))))
      (consContextProofs hMap (consContextProofs hA (nilContextProofs Γ)))

/-- Any current assertion is possible through the present state, by stability T. -/
def settledPossibilityIntro {A : PlusFormula} (hA : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ A.dstab := by
  refine deductionTheorem Γ (PlusFormula.stab A.neg) .bot ?_
  have hA' := weaken hA (List.subset_cons_self (PlusFormula.stab A.neg) Γ)
  have hNegA : PlusDerivationTree fc (PlusFormula.stab A.neg :: Γ) A.neg :=
    ctxMp (.axiom _ _ (.stab_t A.neg) (FrameClass.base_le fc))
      (.assumption _ _ (by simp))
  exact ctxMp hNegA hA'

/-- Map a same-state possibility using an implication settled at that state. -/
def settledPossibilityConsequence {A B : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (PlusFormula.stab (A.imp B)))
    (hA : PlusDerivationTree fc Γ A.dstab) : PlusDerivationTree fc Γ B.dstab := by
  have hContra : PlusDerivationTree fc [] ((A.imp B).imp (B.neg.imp A.neg)) :=
    .ofTMSubst (assign A B)
      (FormalSystem.Theorems.Propositional.contraposeImp (atom 0) (atom 1))
  have hSettledContra : PlusDerivationTree fc Γ
      (PlusFormula.stab (B.neg.imp A.neg)) :=
    ctxMp (ctxMp (.axiom Γ _ (.stab_k (A.imp B) (B.neg.imp A.neg))
      (FrameClass.base_le fc)) (thmIn (stabNecessitation hContra))) hMap
  refine deductionTheorem Γ (PlusFormula.stab B.neg) .bot ?_
  have hNegA : PlusDerivationTree fc (PlusFormula.stab B.neg :: Γ)
      (PlusFormula.stab A.neg) :=
    ctxMp (ctxMp (.axiom _ _ (.stab_k B.neg A.neg) (FrameClass.base_le fc))
      (weaken hSettledContra (List.subset_cons_self (PlusFormula.stab B.neg) Γ)))
      (.assumption _ _ (by simp))
  exact ctxMp (weaken hA (List.subset_cons_self (PlusFormula.stab B.neg) Γ)) hNegA

/-! ## Persistence through scope entry

4 and 5 as scope-carrying rules at the level of judgments: a fact enters a scope intact. Neither
is stated as an implication here — the implication is the closed schema in `NecessityS5`, and
these are its contextual forms.
-/

/-- 4 for any necessity operator supplying it: an `operator` fact enters an `operator` scope
intact. A scope-carrying rule at the level of judgments, not an implication. -/
def universalKeep (rules : NecessityS5 (plusKit fc)) {A : PlusFormula}
    (h : PlusDerivationTree fc Γ (rules.operator A)) :
    PlusDerivationTree fc Γ (rules.operator (rules.operator A)) :=
  ctxMp (thmIn (rules.four A)) h

/-- 5 for any necessity operator supplying it: a `dual` fact enters an `operator` scope intact.
A scope-carrying rule at the level of judgments, not an implication. -/
def existentialKeep (rules : NecessityS5 (plusKit fc)) {A : PlusFormula}
    (h : PlusDerivationTree fc Γ (rules.dual A)) :
    PlusDerivationTree fc Γ (rules.operator (rules.dual A)) :=
  ctxMp (thmIn (rules.five A)) h

/-! ### Carrying into a `□` scope -/

/-- Modal 4 in TM⁺, from the primitive `modal_4`: a `□` fact enters a `□` scope intact. -/
def boxKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ A.box) :
    PlusDerivationTree fc Γ A.box.box :=
  universalKeep plusBoxS5 h

/-- Modal 5 in TM⁺, transferred from the TM schema: a `◇` fact enters a `□` scope intact. -/
def diamondKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ A.diamond) :
    PlusDerivationTree fc Γ A.diamond.box :=
  existentialKeep plusBoxS5 h

/-! ### Carrying into a `⊡` scope -/

/-- Stability 4, from the primitive `stab_4`: a `⊡` fact enters a `⊡` scope intact. -/
def stabKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ (PlusFormula.stab A)) :
    PlusDerivationTree fc Γ (PlusFormula.stab (PlusFormula.stab A)) :=
  universalKeep plusStabS5 h

/-- Stability 5, the primitive `stab_5`: a `⟐` fact enters a `⊡` scope intact. -/
def dstabKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ A.dstab) :
    PlusDerivationTree fc Γ (PlusFormula.stab A.dstab) :=
  existentialKeep plusStabS5 h

end FormalSystem.PlusLanguage.ProofMode
