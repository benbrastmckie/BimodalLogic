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
  .ofTMSubst (fun _ => A) (FormalSystem.Theorems.ProofMode.forwardInvariantRule (atom 0))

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
  .ofTMSubst (fun _ => A) (FormalSystem.Theorems.ProofMode.pastInvariantRule hFrame (atom 0))

/-- Apply past invariance with initialization and both required one-step guarantees. -/
def pastInvariant {Γ : PlusContext} {A : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : PlusDerivationTree fc Γ A) (hNow : PlusDerivationTree fc Γ (A.imp A.prev))
    (hPast : PlusDerivationTree fc Γ (A.imp A.prev).allPast) :
    PlusDerivationTree fc Γ A.allPast :=
  ctxMp (ctxMp (ctxMp (thmIn (pastInvariantRule hFrame A)) hInit) hNow) hPast

end FormalSystem.PlusLanguage.ProofMode
