/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Boolean
import FormalSystem.Theorems.ModalS5
import FormalSystem.Theorems.ProofMode.Congruence.Modal

/-!
# Modal-family rules for the derivation proof mode

Possibility introduction is derived from modal T. Possibility consequence requires a boxed
implication: a current-point implication does not provide a guarantee at the possible
alternative selected by the possibility premise.

`boxKeep` and `diamondKeep` are modal 4 and 5 as scope-carrying rules: they let a `□` fact and a
`◇` fact enter a `□` scope intact rather than stripped. They are instances of the shared
`Congruence.NecessityS5` statement, so 4 and 5 are stated once over a necessity operator given as
a parameter and not repeated per operator.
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

/-! ## Persistence through scope entry

4 and 5 as scope-carrying rules at the level of judgments: a fact enters a scope intact. Neither
is stated as an implication here — the implication is the closed schema in
`Congruence.NecessityS5`, and these are its contextual forms.
-/

/-- 4 for any necessity operator supplying it: an `operator` fact enters an `operator` scope
intact. A scope-carrying rule at the level of judgments, not an implication. -/
def universalKeep {Γ : Context} (rules : Congruence.NecessityS5 (Congruence.tmKit fc))
    {A : Formula} (h : Γ ⊢[fc] rules.operator A) :
    Γ ⊢[fc] rules.operator (rules.operator A) :=
  ctxMp (thmIn (rules.four A)) h

/-- 5 for any necessity operator supplying it: a `dual` fact enters an `operator` scope intact.
A scope-carrying rule at the level of judgments, not an implication. -/
def existentialKeep {Γ : Context} (rules : Congruence.NecessityS5 (Congruence.tmKit fc))
    {A : Formula} (h : Γ ⊢[fc] rules.dual A) :
    Γ ⊢[fc] rules.operator (rules.dual A) :=
  ctxMp (thmIn (rules.five A)) h

/-! ### Carrying into a `□` scope -/

/-- Modal 4 as a scope-carrying rule: a `□` fact enters a `□` scope intact. -/
def boxKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.box.box :=
  universalKeep Congruence.tmBoxS5 h

/-- Modal 5 as a scope-carrying rule: a `◇` fact enters a `□` scope intact. -/
def diamondKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.diamond) : Γ ⊢[fc] A.diamond.box :=
  existentialKeep Congruence.tmBoxS5 h

end FormalSystem.Theorems.ProofMode
