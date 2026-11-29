/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.TemporalZTime

/-!
# Native TM⁺ temporal rules at the discrete frame class

Next and Previous use transferred source distribution schemata and the native contextual
lifting operation. Necessitation retains the explicit ZTime gate proving that an adjacent
point exists. Ordinary invariance transfers the source derivation while retaining the current
one-step premise as well as its strict future or past counterpart. Backward induction carries
the source rule's own frame requirement.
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

private def assignPair (A B : PlusFormula) (p : Atom) : PlusFormula :=
  if p.freshIndex == some 0 then A else B

/-- Apply discrete backward induction with the source rule's explicit frame requirement. -/
def futureBackwardInduction {φ : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : PlusDerivationTree fc Γ (φ.allFuture.imp φ).allFuture)
    (hEventually : PlusDerivationTree fc Γ φ.allFuture.someFuture) :
    PlusDerivationTree fc Γ φ.allFuture :=
  transferBinary (σ := assign φ φ φ)
    (FormalSystem.Theorems.ProofMode.futureBackwardInduction
      (φ := atom 0) hFrame (premiseL _ _) (premiseR _ _))
    hStep hEventually

/-- The past mirror of discrete backward induction, with the same frame requirement. -/
def pastBackwardInduction {φ : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : PlusDerivationTree fc Γ (φ.allPast.imp φ).allPast)
    (hEventually : PlusDerivationTree fc Γ φ.allPast.somePast) :
    PlusDerivationTree fc Γ φ.allPast :=
  transferBinary (σ := assign φ φ φ)
    (FormalSystem.Theorems.ProofMode.pastBackwardInduction
      (φ := atom 0) hFrame (premiseL _ _) (premiseR _ _))
    hStep hEventually

/-- Map a next event with a future-scoped implication; no successor is invented. -/
def nextConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allFuture)
    (hNext : PlusDerivationTree fc Γ φ.next) : PlusDerivationTree fc Γ ψ.next :=
  untilEvent hMap hNext

/-- Map a previous event with a past-scoped implication. -/
def prevConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allPast)
    (hPrev : PlusDerivationTree fc Γ φ.prev) : PlusDerivationTree fc Γ ψ.prev :=
  sinceEvent hMap hPrev

/-- Next distributes over implication, without asserting that a successor exists. -/
def nextK (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).next.imp (A.next.imp B.next)) :=
  .ofTMSubst (assignPair A B) (FormalSystem.Theorems.ProofMode.nextK (atom 0) (atom 1))

/-- Previous distributes over implication, by the transferred reflected source rule. -/
def prevK (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).prev.imp (A.prev.imp B.prev)) :=
  .ofTMSubst (assignPair A B) (FormalSystem.Theorems.ProofMode.prevK (atom 0) (atom 1))

/-- Necessitate a native theorem at a successor, with checked existence of the successor. -/
def nextNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : PlusFormula)
    (h : PlusDerivationTree fc [] A) : PlusDerivationTree fc [] A.next :=
  nextConsequence
    (.temporal_necessitation _ (deductionTheorem [] .top A (thmIn h)))
    (.ofTMSubst (fun _ => A) (FormalSystem.Theorems.DiscreteUnfolding.succIndicatorAt hFrame))

/-- Necessitate a native theorem at a predecessor, with the same discrete-frame gate. -/
def prevNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : PlusFormula)
    (h : PlusDerivationTree fc [] A) : PlusDerivationTree fc [] A.prev :=
  prevConsequence
    (pastNecessitation _ (deductionTheorem [] .top A (thmIn h)))
    (.ofTMSubst (fun _ => A) (FormalSystem.Theorems.DiscreteUnfolding.prevIndicatorAt hFrame))

/-- Move exactly the selected body assumptions to the next point. -/
def generalizedNextK (hFrame : FrameClass.ZTime ≤ fc) (Γ : PlusContext) (A : PlusFormula)
    (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc (Γ.map PlusFormula.next) A.next :=
  liftContext PlusFormula.next (nextNecessitation hFrame) nextK Γ A h

/-- Move exactly the selected body assumptions to the previous point. -/
def generalizedPrevK (hFrame : FrameClass.ZTime ≤ fc) (Γ : PlusContext) (A : PlusFormula)
    (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc (Γ.map PlusFormula.prev) A.prev :=
  liftContext PlusFormula.prev (prevNecessitation hFrame) prevK Γ A h

/-- Forward invariance over integer time, including the current one-step premise. -/
def forwardInvariantRule (A : PlusFormula) :
    PlusDerivationTree .ZTime []
      (A.imp ((A.imp A.next).imp ((A.imp A.next).allFuture.imp A.allFuture))) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.ProofMode.forwardInvariantOfInduction (atom 0))

/-- Apply forward invariance with initialization, current step, and future step guarantees. -/
def forwardInvariant {Γ : PlusContext} {A : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : PlusDerivationTree fc Γ A) (hNow : PlusDerivationTree fc Γ (A.imp A.next))
    (hFuture : PlusDerivationTree fc Γ (A.imp A.next).allFuture) :
    PlusDerivationTree fc Γ A.allFuture :=
  ctxMp (ctxMp (ctxMp (thmIn ((forwardInvariantRule A).lift hFrame)) hInit) hNow) hFuture

/-- The transferred past mirror of ordinary integer-time invariance. -/
def pastInvariantRule (hFrame : FrameClass.ZTime ≤ fc) (A : PlusFormula) :
    PlusDerivationTree fc []
      (A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast))) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.ProofMode.pastInvariantOfInduction hFrame (atom 0))

/-- Apply past invariance with initialization and both required one-step guarantees. -/
def pastInvariant {Γ : PlusContext} {A : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : PlusDerivationTree fc Γ A) (hNow : PlusDerivationTree fc Γ (A.imp A.prev))
    (hPast : PlusDerivationTree fc Γ (A.imp A.prev).allPast) :
    PlusDerivationTree fc Γ A.allPast :=
  ctxMp (ctxMp (ctxMp (thmIn (pastInvariantRule hFrame A)) hInit) hNow) hPast



/-! ## The generalizing Until/Since induction rule

Both closed rules transfer their TM sources; the TM⁺ invariance rules above transfer the
recovered statements (`forwardInvariantOfInduction`, `pastInvariantOfInduction`), so TM⁺
`linvariant` runs through the induction rule at the rule layer too.
-/

/-- The generalizing Until induction rule at integer time, transferred from TM. -/
def untilInductionRule (g e C : PlusFormula) :
    PlusDerivationTree FrameClass.ZTime []
      (((PlusFormula.next (e.or (g.and C))).imp C).imp
        (((PlusFormula.next (e.or (g.and C))).imp C).allFuture.imp
          ((PlusFormula.untl g e).imp C))) :=
  .ofTMSubst (TemporalSchema.assign4 g e C g)
    (FormalSystem.Theorems.ProofMode.untilInductionRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1) (TemporalSchema.atom 2))

/-- The Since mirror of the generalizing induction rule, transferred from TM. -/
def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : PlusFormula) :
    PlusDerivationTree fc []
      (((PlusFormula.prev (e.or (g.and C))).imp C).imp
        (((PlusFormula.prev (e.or (g.and C))).imp C).allPast.imp
          ((PlusFormula.snce g e).imp C))) :=
  .ofTMSubst (TemporalSchema.assign4 g e C g)
    (FormalSystem.Theorems.ProofMode.sinceInductionRule hFrame (TemporalSchema.atom 0)
      (TemporalSchema.atom 1) (TemporalSchema.atom 2))

/-- Apply Until induction while retaining all current and persistent assumptions. -/
def untilInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.untl g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.next (e.or (g.and C))).imp C))
    (hFuture : PlusDerivationTree fc Γ
      ((PlusFormula.next (e.or (g.and C))).imp C).allFuture) :
    PlusDerivationTree fc Γ C :=
  ctxMp (ctxMp (ctxMp (thmIn ((untilInductionRule g e C).lift hFrame)) hNow) hFuture) hFact

/-- Apply Since induction while retaining all current and persistent assumptions. -/
def sinceInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.snce g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.prev (e.or (g.and C))).imp C))
    (hPast : PlusDerivationTree fc Γ
      ((PlusFormula.prev (e.or (g.and C))).imp C).allPast) :
    PlusDerivationTree fc Γ C :=
  ctxMp (ctxMp (ctxMp (thmIn (sinceInductionRule hFrame g e C)) hNow) hPast) hFact
/-! ## Contraction and expansion

The four closed schemata stay inside this TM⁺ module: an `.ofTMSubst`-transferred schema depends
only on its TM source, which is below the proof-mode tree in
`FormalSystem/Theorems/DiscreteUnfolding.lean`, so it adds no edge inside the tree wherever it
sits. A TM⁺ derived-theorem layer is a separate, later decision.
-/

/-- `X e ∨ X(g ∧ U g e) → U g e`, at every frame class. -/
def untilContractRule (guard event : PlusFormula) :
    PlusDerivationTree fc [] (((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event)))).imp (.untl guard event)) :=
  .ofTMSubst (TemporalSchema.assign4 guard event guard guard)
    (FormalSystem.Theorems.DiscreteUnfolding.untilContractRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1))

/-- `Y e ∨ Y(g ∧ S g e) → S g e`, at every frame class. -/
def sinceContractRule (guard event : PlusFormula) :
    PlusDerivationTree fc [] (((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event)))).imp (.snce guard event)) :=
  .ofTMSubst (TemporalSchema.assign4 guard event guard guard)
    (FormalSystem.Theorems.DiscreteUnfolding.sinceContractRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1))

/-- `U g e → X e ∨ X(g ∧ U g e)`, requiring integer time. -/
def untilExpandRule (hFrame : FrameClass.ZTime ≤ fc) (guard event : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.untl guard event).imp ((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event))))) :=
  .ofTMSubst (TemporalSchema.assign4 guard event guard guard)
    (FormalSystem.Theorems.DiscreteUnfolding.untilExpandRule hFrame (TemporalSchema.atom 0)
      (TemporalSchema.atom 1))

/-- `S g e → Y e ∨ Y(g ∧ S g e)`, requiring integer time. -/
def sinceExpandRule (hFrame : FrameClass.ZTime ≤ fc) (guard event : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.snce guard event).imp ((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event))))) :=
  .ofTMSubst (TemporalSchema.assign4 guard event guard guard)
    (FormalSystem.Theorems.DiscreteUnfolding.sinceExpandRule hFrame (TemporalSchema.atom 0)
      (TemporalSchema.atom 1))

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

/-! ## Adjacent-point persistence -/

/-- Move a persistent fact under an existing next witness; no successor is asserted. -/
def nextOfAllFuture {φ ψ : PlusFormula} (hφ : PlusDerivationTree fc Γ φ.allFuture)
    (hNext : PlusDerivationTree fc Γ ψ.next) : PlusDerivationTree fc Γ φ.next :=
  TemporalSchema.apply2 (σ := TemporalSchema.assign4 φ ψ φ φ)
    (FormalSystem.Theorems.TemporalDerived.nextOfAllFutureRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1)) hφ hNext

/-- Move a persistent past fact under an existing previous witness. -/
def prevOfAllPast {φ ψ : PlusFormula} (hφ : PlusDerivationTree fc Γ φ.allPast)
    (hPrev : PlusDerivationTree fc Γ ψ.prev) : PlusDerivationTree fc Γ φ.prev :=
  TemporalSchema.apply2 (σ := TemporalSchema.assign4 φ ψ φ φ)
    (FormalSystem.Theorems.TemporalDerived.prevOfAllPastRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1)) hφ hPrev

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
