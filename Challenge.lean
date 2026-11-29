import FormalSystem.Theorems.ProofMode.PlusTemporalZTime

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : Context}

def nextDual (hFrame : FrameClass.ZTime ≤ fc) (φ : Formula) :
    ⊢[fc] (Formula.next φ).neg.imp (Formula.next φ.neg) := sorry


def untilInductionRule (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      ((Formula.next (e.or (g.and C))).imp C).imp
        (((Formula.next (e.or (g.and C))).imp C).allFuture.imp
          ((Formula.untl g e).imp C)) := sorry


def untilInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.untl g e)
    (hNow : Γ ⊢[fc] (Formula.next (e.or (g.and C))).imp C)
    (hFuture : Γ ⊢[fc] ((Formula.next (e.or (g.and C))).imp C).allFuture) :
    Γ ⊢[fc] C := sorry


def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : Formula) :
    ⊢[fc]
      ((Formula.prev (e.or (g.and C))).imp C).imp
        (((Formula.prev (e.or (g.and C))).imp C).allPast.imp
          ((Formula.snce g e).imp C)) := sorry


def sinceInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.snce g e)
    (hNow : Γ ⊢[fc] (Formula.prev (e.or (g.and C))).imp C)
    (hPast : Γ ⊢[fc] ((Formula.prev (e.or (g.and C))).imp C).allPast) :
    Γ ⊢[fc] C := sorry


def forwardInvariantOfInduction (A : Formula) :
    ⊢[FrameClass.ZTime] A.imp ((A.imp A.next).imp
      ((A.imp A.next).allFuture.imp A.allFuture)) := sorry


def pastInvariantOfInduction (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) :
    ⊢[fc] A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast)) := sorry


def untilInductionRule (g e C : PlusFormula) :
    PlusDerivationTree FrameClass.ZTime []
      (((PlusFormula.next (e.or (g.and C))).imp C).imp
        (((PlusFormula.next (e.or (g.and C))).imp C).allFuture.imp
          ((PlusFormula.untl g e).imp C))) := sorry


def untilInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.untl g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.next (e.or (g.and C))).imp C))
    (hFuture : PlusDerivationTree fc Γ
      ((PlusFormula.next (e.or (g.and C))).imp C).allFuture) :
    PlusDerivationTree fc Γ C := sorry


def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : PlusFormula) :
    PlusDerivationTree fc []
      (((PlusFormula.prev (e.or (g.and C))).imp C).imp
        (((PlusFormula.prev (e.or (g.and C))).imp C).allPast.imp
          ((PlusFormula.snce g e).imp C))) := sorry


def sinceInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.snce g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.prev (e.or (g.and C))).imp C))
    (hPast : PlusDerivationTree fc Γ
      ((PlusFormula.prev (e.or (g.and C))).imp C).allPast) :
    PlusDerivationTree fc Γ C := sorry

