/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusRules
import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.PlusModalTemporalBoolean

/-!
# Native TM⁺ temporal rules

The proved TM temporal rules transfer by `ofTMSubst` at arbitrary TM⁺ formula arguments.
Context substitution then supplies the caller's opaque premise derivations. This shares the
source calculus's proof theory, including shifted substitution under time reflection, without
replacing native derivation data by semantic truth or extracting it from `Nonempty`.

Only the rules whose statements name the temporal connectives alone live here. The transferred
closed schemata that name an implication or a conjunction are in `PlusTemporalBoolean.lean`,
and the transferred frame-class rules in `PlusTemporalZTime.lean`.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass DerivationTree)

variable {fc : FrameClass} {Γ : PlusContext}

private def atom (n : Nat) : Formula := .atom (Atom.mkFresh "" n)

private def assign (A B C : PlusFormula) (p : Atom) : PlusFormula :=
  match p.freshIndex with
  | some 0 => A
  | some 1 => B
  | _ => C

private def premiseL (A B : Formula) : DerivationTree fc [A, B] A :=
  .assumption _ _ (by simp)

private def premiseR (A B : Formula) : DerivationTree fc [A, B] B :=
  .assumption _ _ (by simp)

private def transferBinary {σ : Atom → PlusFormula} {A B C : Formula}
    (d : DerivationTree fc [A, B] C)
    (hA : PlusDerivationTree fc Γ (substPlus σ A))
    (hB : PlusDerivationTree fc Γ (substPlus σ B)) :
    PlusDerivationTree fc Γ (substPlus σ C) :=
  substContext (.ofTMSubst σ d)
    (consContextProofs hA (consContextProofs hB (nilContextProofs Γ)))

/-- Map an eventuality through an implication valid throughout the strict future. -/
def futureConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allFuture)
    (hφ : PlusDerivationTree fc Γ φ.someFuture) :
    PlusDerivationTree fc Γ ψ.someFuture :=
  transferBinary (σ := assign φ ψ ψ)
    (FormalSystem.Theorems.ProofMode.futureConsequence (φ := atom 0) (ψ := atom 1)
      (premiseL _ _) (premiseR _ _)) hMap hφ

/-- Map a past eventuality through a past-scoped implication. -/
def pastConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allPast)
    (hφ : PlusDerivationTree fc Γ φ.somePast) : PlusDerivationTree fc Γ ψ.somePast :=
  transferBinary (σ := assign φ ψ ψ)
    (FormalSystem.Theorems.ProofMode.pastConsequence (φ := atom 0) (ψ := atom 1)
      (premiseL _ _) (premiseR _ _)) hMap hφ

/-- Apply a future progress guarantee at an eventuality and collapse the nested future. -/
def futureBind {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ.someFuture).allFuture)
    (hφ : PlusDerivationTree fc Γ φ.someFuture) :
    PlusDerivationTree fc Γ ψ.someFuture :=
  transferBinary (σ := assign φ ψ ψ)
    (FormalSystem.Theorems.ProofMode.futureBind (φ := atom 0) (ψ := atom 1)
      (premiseL _ _) (premiseR _ _)) hMap hφ

/-- Apply a past progress guarantee at a past eventuality. -/
def pastBind {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ.somePast).allPast)
    (hφ : PlusDerivationTree fc Γ φ.somePast) : PlusDerivationTree fc Γ ψ.somePast :=
  transferBinary (σ := assign φ ψ ψ)
    (FormalSystem.Theorems.ProofMode.pastBind (φ := atom 0) (ψ := atom 1)
      (premiseL _ _) (premiseR _ _)) hMap hφ

/-- Weaken an Until guard using a future-scoped implication. -/
def untilGuard {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp χ).allFuture)
    (hUntil : PlusDerivationTree fc Γ (.untl φ ψ)) :
    PlusDerivationTree fc Γ (.untl χ ψ) :=
  transferBinary (σ := assign φ ψ χ)
    (FormalSystem.Theorems.ProofMode.untilGuard (φ := atom 0) (ψ := atom 1) (χ := atom 2)
      (premiseL _ _) (premiseR _ _)) hMap hUntil

/-- Map an Until event while preserving its guard and operand order. -/
def untilEvent {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allFuture)
    (hUntil : PlusDerivationTree fc Γ (.untl χ φ)) :
    PlusDerivationTree fc Γ (.untl χ ψ) :=
  transferBinary (σ := assign φ ψ χ)
    (FormalSystem.Theorems.ProofMode.untilEvent (φ := atom 0) (ψ := atom 1) (χ := atom 2)
      (premiseL _ _) (premiseR _ _)) hMap hUntil

/-- Weaken a Since guard using a past-scoped implication. -/
def sinceGuard {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp χ).allPast)
    (hSince : PlusDerivationTree fc Γ (.snce φ ψ)) :
    PlusDerivationTree fc Γ (.snce χ ψ) :=
  transferBinary (σ := assign φ ψ χ)
    (FormalSystem.Theorems.ProofMode.sinceGuard (φ := atom 0) (ψ := atom 1) (χ := atom 2)
      (premiseL _ _) (premiseR _ _)) hMap hSince

/-- Map a Since event while preserving its guard and operand order. -/
def sinceEvent {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allPast)
    (hSince : PlusDerivationTree fc Γ (.snce χ φ)) :
    PlusDerivationTree fc Γ (.snce χ ψ) :=
  transferBinary (σ := assign φ ψ χ)
    (FormalSystem.Theorems.ProofMode.sinceEvent (φ := atom 0) (ψ := atom 1) (χ := atom 2)
      (premiseL _ _) (premiseR _ _)) hMap hSince


/-! ## Contextual time reflection -/

/-- Reflect a TM⁺ derivation with its whole context, by native `liftContext`. Reflection
commutes with implication definitionally, so its distribution schema is identity. -/
def reflectContext (Γ : PlusContext) (A : PlusFormula) (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc (Γ.map PlusFormula.reflectTime) A.reflectTime :=
  liftContext PlusFormula.reflectTime (fun A h => .time_reflection A h)
    (fun A B => identity (A.reflectTime.imp B.reflectTime)) Γ A h

/-- Reflecting a TM⁺ context twice returns it. -/
theorem reflectContext_involution (Γ : PlusContext) :
    (Γ.map PlusFormula.reflectTime).map PlusFormula.reflectTime = Γ := by
  simp [Function.comp_def, PlusFormula.reflect_time_involution]

/-- Goal-direction reflection over the reflected context. -/
def reflectGoal {A : PlusFormula}
    (h : PlusDerivationTree fc (Γ.map PlusFormula.reflectTime) A.reflectTime) :
    PlusDerivationTree fc Γ A := by
  have d := reflectContext _ _ h
  rwa [reflectContext_involution, PlusFormula.reflect_time_involution] at d

/-! ## Introduction and persistence -/

/-- Introduce `U g e` from persistent `G g` and eventual `F e`. -/
def untilIntro {guard event : PlusFormula} (hGuard : PlusDerivationTree fc Γ guard.allFuture)
    (hEvent : PlusDerivationTree fc Γ event.someFuture) :
    PlusDerivationTree fc Γ (.untl guard event) :=
  transferBinary (σ := assign guard event event)
    (FormalSystem.Theorems.ProofMode.untilIntro (guard := atom 0) (event := atom 1)
      (premiseL _ _) (premiseR _ _)) hGuard hEvent

/-- Introduce `S g e` from persistent `H g` and past `P e`. -/
def sinceIntro {guard event : PlusFormula} (hGuard : PlusDerivationTree fc Γ guard.allPast)
    (hEvent : PlusDerivationTree fc Γ event.somePast) :
    PlusDerivationTree fc Γ (.snce guard event) :=
  transferBinary (σ := assign guard event event)
    (FormalSystem.Theorems.ProofMode.sinceIntro (guard := atom 0) (event := atom 1)
      (premiseL _ _) (premiseR _ _)) hGuard hEvent

/-- Temporal 4: retain `G P` inside a body entered under `G` or at an eventuality witness. -/
def futureKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.allFuture) :
    PlusDerivationTree fc Γ P.allFuture.allFuture :=
  ctxMp (thmIn (futureIteration P)) h

/-- Past temporal 4. -/
def pastKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.allPast) :
    PlusDerivationTree fc Γ P.allPast.allPast :=
  ctxMp (thmIn (pastIteration P)) h

end FormalSystem.PlusLanguage.ProofMode
