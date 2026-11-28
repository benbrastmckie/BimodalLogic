import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.Combinators

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass}

/-- TR, the time reflection of TF: `⊢ □φ → H□φ`, derived locally and citing nothing under
`FormalSystem/Theorems/Perpetuity/`. -/
def temporalPast (A : Formula) : ⊢[fc] A.box.imp A.box.allPast := sorry

def boxToFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture := sorry

def boxToPast (A : Formula) : ⊢[fc] A.box.imp A.allPast := sorry

def boxFutureKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allFuture := sorry

def boxPastKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allPast := sorry

def temporalFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allFuture) := sorry

def temporalPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allPast) := sorry

def boxFutureKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allFuture := sorry

def boxPastKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allPast := sorry

