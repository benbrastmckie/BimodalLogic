/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve
-/

import FormalSystem.Theorems.ProofMode.TemporalComposition.Temporal

/-!
# Adjacent-time rules, contraction and integer-time expansion

Contraction and transport to an existing successor or predecessor hold at Base.
Expansion and adjacent scope persistence require the integer-time certificate.

The closed schemata these contextual rules apply are not proof-mode content: the one-step
contraction and expansion schemata live in `FormalSystem/Theorems/DiscreteUnfolding.lean`, and
the adjacent-persistence schemata in `FormalSystem/Theorems/TemporalDerived.lean`.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators FormalSystem.Theorems.TemporalDerived

variable {fc : FrameClass} {Γ : Context}

/-! ## One-step contraction and expansion -/

/-- Reduce an Until goal to its one-step disjunction, at every frame class. -/
def untilContract {guard event : Formula}
    (h : Γ ⊢[fc] (Formula.next event).or (Formula.next (guard.and (Formula.untl guard event)))) :
    Γ ⊢[fc] Formula.untl guard event :=
  ctxMp (thmIn (DiscreteUnfolding.untilContractRule guard event)) h

/-- Reduce a Since goal to its one-step disjunction, at every frame class. -/
def sinceContract {guard event : Formula}
    (h : Γ ⊢[fc] (Formula.prev event).or (Formula.prev (guard.and (Formula.snce guard event)))) :
    Γ ⊢[fc] Formula.snce guard event :=
  ctxMp (thmIn (DiscreteUnfolding.sinceContractRule guard event)) h

/-- Expand an Until fact one step on integer time. Both branches keep their `X` and must prove
the common conclusion. -/
def untilExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : Formula}
    (h : Γ ⊢[fc] Formula.untl guard event)
    (hEvent : Formula.next event :: Γ ⊢[fc] C)
    (hContinue : Formula.next (guard.and (Formula.untl guard event)) :: Γ ⊢[fc] C) :
    Γ ⊢[fc] C :=
  orCases (ctxMp (thmIn (DiscreteUnfolding.untilExpandRule hFrame guard event)) h) hEvent hContinue

/-- Expand a Since fact one step on integer time, keeping `Y` in both branches. -/
def sinceExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : Formula}
    (h : Γ ⊢[fc] Formula.snce guard event)
    (hEvent : Formula.prev event :: Γ ⊢[fc] C)
    (hContinue : Formula.prev (guard.and (Formula.snce guard event)) :: Γ ⊢[fc] C) :
    Γ ⊢[fc] C :=
  orCases (ctxMp (thmIn (DiscreteUnfolding.sinceExpandRule hFrame guard event)) h) hEvent hContinue

/-- Move a persistent fact under an existing next witness. Frame-polymorphic: the witness is a
premise. With `futureKeep` and `succIndicatorAt` it supplies `X(G P)` for `generalizedNextK`. -/
def nextOfAllFuture {φ ψ : Formula} (hφ : Γ ⊢[fc] φ.allFuture) (hNext : Γ ⊢[fc] ψ.next) :
    Γ ⊢[fc] φ.next :=
  ctxMp (ctxMp (thmIn (nextOfAllFutureRule φ ψ)) hφ) hNext

/-- Move a persistent past fact under an existing previous witness. -/
def prevOfAllPast {φ ψ : Formula} (hφ : Γ ⊢[fc] φ.allPast) (hPrev : Γ ⊢[fc] ψ.prev) :
    Γ ⊢[fc] φ.prev :=
  ctxMp (ctxMp (thmIn (prevOfAllPastRule φ ψ)) hφ) hPrev

/-- `G P` yields `X(G P)` on integer time: temporal 4, then the successor indicator. -/
def nextKeep (hFrame : FrameClass.ZTime ≤ fc) {P : Formula} (h : Γ ⊢[fc] P.allFuture) :
    Γ ⊢[fc] P.allFuture.next :=
  nextOfAllFuture (futureKeep h) (thmIn (DiscreteUnfolding.succIndicatorAt hFrame))

/-- `H P` yields `Y(H P)` on integer time: past temporal 4, then the predecessor indicator. -/
def prevKeep (hFrame : FrameClass.ZTime ≤ fc) {P : Formula} (h : Γ ⊢[fc] P.allPast) :
    Γ ⊢[fc] P.allPast.prev :=
  prevOfAllPast (pastKeep h) (thmIn (DiscreteUnfolding.prevIndicatorAt hFrame))

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass DerivationTree)

variable {fc : FrameClass} {Γ : PlusContext}

open TemporalSchema

/-! ### Contraction and expansion -/

/-- `X e ∨ X(g ∧ U g e) → U g e`, at every frame class. -/
def untilContractRule (guard event : PlusFormula) :
    PlusDerivationTree fc [] (((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event)))).imp (.untl guard event)) :=
  .ofTMSubst (assign4 guard event guard guard)
    (Theorems.DiscreteUnfolding.untilContractRule (atom 0) (atom 1))

/-- `Y e ∨ Y(g ∧ S g e) → S g e`, at every frame class. -/
def sinceContractRule (guard event : PlusFormula) :
    PlusDerivationTree fc [] (((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event)))).imp (.snce guard event)) :=
  .ofTMSubst (assign4 guard event guard guard)
    (Theorems.DiscreteUnfolding.sinceContractRule (atom 0) (atom 1))

/-- `U g e → X e ∨ X(g ∧ U g e)`, requiring integer time. -/
def untilExpandRule (hFrame : FrameClass.ZTime ≤ fc) (guard event : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.untl guard event).imp ((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event))))) :=
  .ofTMSubst (assign4 guard event guard guard)
    (Theorems.DiscreteUnfolding.untilExpandRule hFrame (atom 0) (atom 1))

/-- `S g e → Y e ∨ Y(g ∧ S g e)`, requiring integer time. -/
def sinceExpandRule (hFrame : FrameClass.ZTime ≤ fc) (guard event : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.snce guard event).imp ((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event))))) :=
  .ofTMSubst (assign4 guard event guard guard)
    (Theorems.DiscreteUnfolding.sinceExpandRule hFrame (atom 0) (atom 1))

/-- Reduce an Until goal to its one-step disjunction, at every frame class. -/
def untilContract {guard event : PlusFormula}
    (h : PlusDerivationTree fc Γ ((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event))))) :
    PlusDerivationTree fc Γ (.untl guard event) :=
  ctxMp (thmIn (untilContractRule guard event)) h

/-- Reduce a Since goal to its one-step disjunction, at every frame class. -/
def sinceContract {guard event : PlusFormula}
    (h : PlusDerivationTree fc Γ ((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event))))) :
    PlusDerivationTree fc Γ (.snce guard event) :=
  ctxMp (thmIn (sinceContractRule guard event)) h

/-- Expand an Until fact one step on integer time, keeping `X` in both branches. -/
def untilExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : PlusFormula}
    (h : PlusDerivationTree fc Γ (.untl guard event))
    (hEvent : PlusDerivationTree fc (PlusFormula.next event :: Γ) C)
    (hContinue : PlusDerivationTree fc
      (PlusFormula.next (guard.and (.untl guard event)) :: Γ) C) :
    PlusDerivationTree fc Γ C :=
  orCases (ctxMp (thmIn (untilExpandRule hFrame guard event)) h) hEvent hContinue

/-- Expand a Since fact one step on integer time, keeping `Y` in both branches. -/
def sinceExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : PlusFormula}
    (h : PlusDerivationTree fc Γ (.snce guard event))
    (hEvent : PlusDerivationTree fc (PlusFormula.prev event :: Γ) C)
    (hContinue : PlusDerivationTree fc
      (PlusFormula.prev (guard.and (.snce guard event)) :: Γ) C) :
    PlusDerivationTree fc Γ C :=
  orCases (ctxMp (thmIn (sinceExpandRule hFrame guard event)) h) hEvent hContinue

/-- Move a persistent fact under an existing next witness; no successor is asserted. -/
def nextOfAllFuture {φ ψ : PlusFormula} (hφ : PlusDerivationTree fc Γ φ.allFuture)
    (hNext : PlusDerivationTree fc Γ ψ.next) : PlusDerivationTree fc Γ φ.next :=
  apply2 (σ := assign4 φ ψ φ φ)
    (Theorems.TemporalDerived.nextOfAllFutureRule (atom 0) (atom 1)) hφ hNext

/-- Move a persistent past fact under an existing previous witness. -/
def prevOfAllPast {φ ψ : PlusFormula} (hφ : PlusDerivationTree fc Γ φ.allPast)
    (hPrev : PlusDerivationTree fc Γ ψ.prev) : PlusDerivationTree fc Γ φ.prev :=
  apply2 (σ := assign4 φ ψ φ φ)
    (Theorems.TemporalDerived.prevOfAllPastRule (atom 0) (atom 1)) hφ hPrev

/-- TM⁺ `G P` yields `X(G P)` on integer time, for arbitrary TM⁺ `P`. -/
def nextKeep (hFrame : FrameClass.ZTime ≤ fc) {P : PlusFormula}
    (h : PlusDerivationTree fc Γ P.allFuture) : PlusDerivationTree fc Γ P.allFuture.next :=
  nextOfAllFuture (ψ := PlusFormula.top) (futureKeep h)
    (thmIn (.ofTMSubst (fun _ => P)
      (FormalSystem.Theorems.DiscreteUnfolding.succIndicatorAt hFrame)))

/-- TM⁺ `H P` yields `Y(H P)` on integer time, for arbitrary TM⁺ `P`. -/
def prevKeep (hFrame : FrameClass.ZTime ≤ fc) {P : PlusFormula}
    (h : PlusDerivationTree fc Γ P.allPast) : PlusDerivationTree fc Γ P.allPast.prev :=
  prevOfAllPast (ψ := PlusFormula.top) (pastKeep h)
    (thmIn (.ofTMSubst (fun _ => P)
      (FormalSystem.Theorems.DiscreteUnfolding.prevIndicatorAt hFrame)))

end FormalSystem.PlusLanguage.ProofMode
