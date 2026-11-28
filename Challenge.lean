import FormalSystem.StarLanguage.Derivation
import FormalSystem.OpenLanguage.OpenDerivation

namespace FormalSystem.StarLanguage.ProofMode

open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.StarLanguage

def starDeductionTheorem {fc : FrameClass} (Γ : StarContext) (A B : StarFormula)
    (d : (A :: Γ) ⊢⋆[fc] B) : Γ ⊢⋆[fc] A.imp B := sorry


def starDeductionConverse {fc : FrameClass} (Γ : StarContext) (A B : StarFormula)
    (d : Γ ⊢⋆[fc] A.imp B) : (A :: Γ) ⊢⋆[fc] B := sorry


def starSubstContext {fc : FrameClass} {Γ : StarContext} {φ : StarFormula}
    (d : Γ ⊢⋆[fc] φ) {Δ : StarContext}
    (hs : ∀ ψ, ψ ∈ Γ → Δ ⊢⋆[fc] ψ) : Δ ⊢⋆[fc] φ := sorry


def starGeneralizedModalK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) : (Γ.map StarFormula.box) ⊢⋆[fc] StarFormula.box φ := sorry


def starGeneralizedTemporalK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) :
    (Γ.map StarFormula.allFuture) ⊢⋆[fc] StarFormula.allFuture φ := sorry


def starGeneralizedPastK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) :
    (Γ.map StarFormula.allPast) ⊢⋆[fc] StarFormula.allPast φ := sorry


def starGeneralizedStabK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) : (Γ.map StarFormula.stab) ⊢⋆[fc] StarFormula.stab φ := sorry


def openDeductionTheorem {fc : FrameClass} (Γ : OpenContext) (A B : OpenFormula)
    (d : (A :: Γ) ⊢▷[fc] B) : Γ ⊢▷[fc] A.imp B := sorry


def openDeductionConverse {fc : FrameClass} (Γ : OpenContext) (A B : OpenFormula)
    (d : Γ ⊢▷[fc] A.imp B) : (A :: Γ) ⊢▷[fc] B := sorry


def openSubstContext {fc : FrameClass} {Γ : OpenContext} {φ : OpenFormula}
    (d : Γ ⊢▷[fc] φ) {Δ : OpenContext}
    (hs : ∀ ψ, ψ ∈ Γ → Δ ⊢▷[fc] ψ) : Δ ⊢▷[fc] φ := sorry


def openGeneralizedModalK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.box) ⊢▷[fc] OpenFormula.box φ := sorry


def openGeneralizedTemporalK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) :
    (Γ.map OpenFormula.allFuture) ⊢▷[fc] OpenFormula.allFuture φ := sorry


def openGeneralizedPastK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) :
    (Γ.map OpenFormula.allPast) ⊢▷[fc] OpenFormula.allPast φ := sorry


def openGeneralizedStabK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.stab) ⊢▷[fc] OpenFormula.stab φ := sorry


def openGeneralizedOfutK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.ofut) ⊢▷[fc] OpenFormula.ofut φ := sorry


def openGeneralizedOpastK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.opast) ⊢▷[fc] OpenFormula.opast φ := sorry

