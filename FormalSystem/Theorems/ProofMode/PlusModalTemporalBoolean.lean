/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusRules
import FormalSystem.Theorems.ProofMode.ModalTemporalBoolean

/-!
# A necessity crossing into a strict temporal scope, in TM⁺

The scope rules are what this module exists for: `boxFutureKeep` carries a `□` fact into a `G`
scope, `boxPastKeep` into an `H` scope and `boxAlwaysKeep` into an `△` scope, each keeping the
`□` so the body of the scope still has the boxed guarantee. They are the TM⁺ mirrors of the
rules in `ModalTemporalBoolean.lean`, and their statements name a modal and a temporal operator
and no connective.

The formulas they apply are declared ahead of them, as declaration order requires:
`temporalFuture` is TF (`⊢ □φ → G□φ`), transferred from the TM schema by `ofTMSubst`, and
`temporalPast` its time reflection, derived by the TM⁺ calculus's own time-reflection rule.

The closed scope conversions consumed by the finite scope resolver are last: small, explicit
TM⁺ adapters over the TM source declarations. TM uses those source declarations directly. No
mixed-word scope search or semantic extraction is hidden in these functions, and nothing in this
module cites a declaration under `FormalSystem/Theorems/Perpetuity/`.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : PlusContext}

private def atom : Formula := .atom (Atom.mkFresh "" 0)

/-! ### TF and its time reflection as formulas -/

/-- TF in TM⁺: `⊢ □φ → G□φ`, transferred from the TM schema at an opaque TM⁺ argument. -/
def temporalFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allFuture) :=
  .ofTMSubst (fun _ => P) (FormalSystem.Theorems.Combinators.temporalFutureDerived atom)

/-- TR in TM⁺, the time reflection of `temporalFuture`: `⊢ □φ → H□φ`. -/
def temporalPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allPast) := by
  have tf : PlusDerivationTree fc [] (P.reflectTime.box.imp P.reflectTime.box.allFuture) :=
    temporalFuture P.reflectTime
  have td : PlusDerivationTree fc []
      ((P.reflectTime.box.imp P.reflectTime.box.allFuture).reflectTime) :=
    PlusDerivationTree.time_reflection _ tf
  simp only [PlusFormula.reflectTime, PlusFormula.reflect_time_all_future,
    PlusFormula.reflect_time_involution] at td
  exact td

/-! ### Carrying a `□` fact into a temporal scope -/

/-- TF in TM⁺: `□ P` yields `G(□ P)`, so a body entered under `G` (or at a future eventuality
witness) still has `□ P`. The scope rule for the target then removes the `G`. -/
def boxFutureKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allFuture :=
  ctxMp (thmIn (temporalFuture P)) h

/-- The past mirror of `boxFutureKeep`, by TF's time reflection `temporalPast`. -/
def boxPastKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allPast :=
  ctxMp (thmIn (temporalPast P)) h

/-- `□ P` yields `△(□ P)` in TM⁺, so a body entered under `△` still has `□ P`. The scope rule
for `△` (`generalizedAlwaysK`) then removes the `△`.

`△X = HX ∧ (X ∧ GX)`, so the three conjuncts are this file's own `temporalPast`, the premise
itself — `△`'s middle conjunct is `□P`, so no modal T step is involved — and `temporalFuture`,
recombined by `PlusRules.andIntro`. The statement `⊢ □P → △□P` is none of the perpetuity
principles, and nothing here cites a declaration under
`FormalSystem/Theorems/Perpetuity/`. -/
def boxAlwaysKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.always :=
  andIntro (boxPastKeep h) (andIntro h (boxFutureKeep h))

/-! ### Closed scope conversions for the finite scope resolver -/

/-- A boxed guarantee is valid at every strictly future point. -/
def boxToFuture (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp A.allFuture) :=
  .ofTMSubst (fun _ => A) (FormalSystem.Theorems.ProofMode.boxToFuture atom)

/-- A boxed guarantee is valid at every strictly past point. -/
def boxToPast (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp A.allPast) :=
  .ofTMSubst (fun _ => A) (FormalSystem.Theorems.ProofMode.boxToPast atom)

/-- Positive introspection for an opaque boxed guarantee. -/
def boxIteration (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp A.box.box) :=
  .ofTMSubst (fun _ => A) (FormalSystem.ProofSystem.DerivedAxioms.modal4 atom)

/-- Transitivity retains a universal future guarantee after advancing in time. -/
def futureIteration (A : PlusFormula) :
    PlusDerivationTree fc [] (A.allFuture.imp A.allFuture.allFuture) :=
  .ofTMSubst (fun _ => A) (FormalSystem.Theorems.TemporalDerived.gTransitivity atom)

/-- The past mirror of future persistence. -/
def pastIteration (A : PlusFormula) :
    PlusDerivationTree fc [] (A.allPast.imp A.allPast.allPast) :=
  .ofTMSubst (fun _ => A) (FormalSystem.Theorems.TemporalDerived.hTransitivity atom)

/-- Necessity implies stability at the present state. -/
def boxToStability (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp (.stab A)) :=
  .axiom [] _ (.box_stab A) (FrameClass.base_le fc)

end FormalSystem.PlusLanguage.ProofMode
