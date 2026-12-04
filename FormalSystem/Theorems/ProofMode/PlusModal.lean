/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.Plus

/-!
# TM⁺'s Modal-family rule names

Nothing is proved here. Every declaration below is a ONE-LINE instantiation of a generic Modal
rule — proved once in `FormalSystem/Theorems/ProofMode/Modal.lean` — at one of TM⁺'s two
necessity operators. The schema-transfer scaffolding these rules used to need is gone with the
proofs it served: `ofTMSubst` is now reached only from the instance's own fields.

The pairing is the whole content of the file: `□`/`◇` rules read the `box` operator, `⊡`/`⟐`
rules read the operator in the stability bundle, and the same four generic declarations
(`dualIntro`, `dualConsequence`, `necKeep`, `dualKeep`) serve both pairs.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode (plusBoxNecessity plusStabNecessity)

variable {fc : FrameClass} {Γ : PlusContext}

/-! ## `□` and `◇` -/

/-- Any current assertion is possible, by modal T. -/
def diamondIntro {A : PlusFormula} (hA : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ A.diamond :=
  FormalSystem.Theorems.ProofMode.Modal.dualIntro plusBoxNecessity hA

/-- Map a possibility with a necessary implication, retaining its modal scope. -/
def diamondConsequence {A B : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (A.imp B).box)
    (hA : PlusDerivationTree fc Γ A.diamond) : PlusDerivationTree fc Γ B.diamond :=
  FormalSystem.Theorems.ProofMode.Modal.dualConsequence plusBoxNecessity hMap hA

/-- Modal 4 as a scope-carrying rule: a `□` fact enters a `□` scope intact. -/
def boxKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ A.box) :
    PlusDerivationTree fc Γ A.box.box :=
  FormalSystem.Theorems.ProofMode.Modal.necKeep plusBoxNecessity h

/-- Modal 5 as a scope-carrying rule: a `◇` fact enters a `□` scope intact. -/
def diamondKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ A.diamond) :
    PlusDerivationTree fc Γ A.diamond.box :=
  FormalSystem.Theorems.ProofMode.Modal.dualKeep plusBoxNecessity h

/-! ## `⊡` and `⟐`

The same four declarations again, at the stability operator. That these four lines are the whole
of TM⁺'s stability rule set — with no statement repeated and no second proof — is the measured
payoff of stating the S5 rules over an operator parameter.
-/

/-- Any current assertion is possible through the present state, by stability T. -/
def settledPossibilityIntro {A : PlusFormula} (hA : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ A.dstab :=
  FormalSystem.Theorems.ProofMode.Modal.dualIntro plusStabNecessity hA

/-- Map a same-state possibility using an implication settled at that state. -/
def settledPossibilityConsequence {A B : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (PlusFormula.stab (A.imp B)))
    (hA : PlusDerivationTree fc Γ A.dstab) : PlusDerivationTree fc Γ B.dstab :=
  FormalSystem.Theorems.ProofMode.Modal.dualConsequence plusStabNecessity hMap hA

/-- Stability 4, from the primitive `stab_4`: a `⊡` fact enters a `⊡` scope intact. -/
def stabKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ (PlusFormula.stab A)) :
    PlusDerivationTree fc Γ (PlusFormula.stab (PlusFormula.stab A)) :=
  FormalSystem.Theorems.ProofMode.Modal.necKeep plusStabNecessity h

/-- Stability 5, the primitive `stab_5`: a `⟐` fact enters a `⊡` scope intact. -/
def dstabKeep {A : PlusFormula} (h : PlusDerivationTree fc Γ A.dstab) :
    PlusDerivationTree fc Γ (PlusFormula.stab A.dstab) :=
  FormalSystem.Theorems.ProofMode.Modal.dualKeep plusStabNecessity h

end FormalSystem.PlusLanguage.ProofMode
