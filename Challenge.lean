import FormalSystem.Theorems.ProofMode

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : Context}

def denseAllFuture (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allFuture.allFuture) : Γ ⊢[fc] φ.allFuture := sorry


def denseAllPast (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allPast.allPast) : Γ ⊢[fc] φ.allPast := sorry


def continuity (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hStep : Γ ⊢[fc] (φ.allPast.imp φ.allPast.someFuture).always)
    (hPast : Γ ⊢[fc] φ.allPast) : Γ ⊢[fc] φ.allFuture := sorry


def priorUGap (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hUntil : Γ ⊢[fc] Formula.untl φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.someFuture) :
    Γ ⊢[fc] Formula.untl φ (Formula.or φ.neg (Formula.kPlus φ.neg)) := sorry


def priorSGapRule (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hSince : Γ ⊢[fc] Formula.snce φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.somePast) :
    Γ ⊢[fc] Formula.snce φ (Formula.or φ.neg (Formula.kMinus φ.neg)) := sorry


def separation (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hNow : Γ ⊢[fc] φ.kPlus)
    (hNoLast : Γ ⊢[fc] (Formula.kPlus (Formula.and φ (Formula.untl φ.neg φ))).neg) :
    Γ ⊢[fc] Formula.kPlus (Formula.and φ.kPlus φ.kMinus) := sorry

