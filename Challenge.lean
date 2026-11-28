import FormalSystem.Theorems.ProofMode.PlusModal
import FormalSystem.Theorems.ProofMode.Congruence.Modal

namespace FormalSystem.Theorems.ProofMode.Congruence

open FormalSystem.Syntax FormalSystem.ProofSystem

/-- Modal 5 as a closed TM schema, derived from `modal_5_collapse` at `¬A` and citing nothing
under `FormalSystem/Theorems/Perpetuity/`. -/
def diamond5 {fc : FrameClass} (A : Formula) : ⊢[fc] A.diamond.imp A.diamond.box := sorry

def boxKeep {fc : FrameClass} {Γ : FormalSystem.Syntax.Context} {A : Formula}
    (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.box.box := sorry

def diamondKeep {fc : FrameClass} {Γ : FormalSystem.Syntax.Context} {A : Formula}
    (h : Γ ⊢[fc] A.diamond) : Γ ⊢[fc] A.diamond.box := sorry

def boxKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ A.box) : PlusDerivationTree fc Γ A.box.box := sorry

def diamondKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ A.diamond) : PlusDerivationTree fc Γ A.diamond.box := sorry

def stabKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ (PlusFormula.stab A)) :
    PlusDerivationTree fc Γ (PlusFormula.stab (PlusFormula.stab A)) := sorry

def dstabKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ A.dstab) :
    PlusDerivationTree fc Γ (PlusFormula.stab A.dstab) := sorry

