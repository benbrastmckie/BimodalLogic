/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Boolean
import FormalSystem.Theorems.ModalS5

/-!
# Modal-family rules for the derivation proof mode

Possibility introduction is derived from modal T. Possibility consequence requires a boxed
implication: a current-point implication does not provide a guarantee at the possible
alternative selected by the possibility premise.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.Combinators

variable {fc : FrameClass}

/-- Possibility introduction from a current assertion, derived from modal T. -/
def diamondIntro {Γ : Context} {A : Formula} (hA : Γ ⊢[fc] A) :
    Γ ⊢[fc] A.diamond := by
  apply FormalSystem.Metalogic.Core.deductionTheorem Γ A.neg.box Formula.bot
  have hA' : A.neg.box :: Γ ⊢[fc] A :=
    .weakening Γ _ _ hA (List.subset_cons_self _ _)
  have hnA : A.neg.box :: Γ ⊢[fc] A.neg :=
    ctxMp (.axiom _ _ (.modal_t A.neg) (FrameClass.base_le fc))
      (.assumption _ _ (by simp))
  exact ctxMp hnA hA'

/-- Map a possible assertion through a necessary implication using the derived modal K rule. -/
def diamondConsequence {fc : FrameClass} {Γ : Context} {A B : Formula}
    (hMap : Γ ⊢[fc] (A.imp B).box) (hA : Γ ⊢[fc] A.diamond) :
    Γ ⊢[fc] B.diamond :=
  ctxMp (ctxMp (thmIn (ModalS5.kDistDiamond A B)) hMap) hA

end FormalSystem.Theorems.ProofMode
