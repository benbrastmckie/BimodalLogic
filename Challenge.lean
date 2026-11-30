import FormalSystem.MinusLanguage.Derivation

namespace FormalSystem.MinusLanguage.ProofMode

open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.MinusLanguage

def minusSubstContext {fc : FrameClass} {Γ Δ : Context} {A : MinusFormula}
    (d : Δ ⊢⁻[fc] A) (hs : ∀ ψ, ψ ∈ Δ → Γ ⊢⁻[fc] ψ) : Γ ⊢⁻[fc] A := sorry


def minusFutureMono {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B).allFuture).imp (A.someFuture.imp B.someFuture) := sorry


def minusFutureBind {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B.someFuture).allFuture).imp (A.someFuture.imp B.someFuture) := sorry


def minusPastMono {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B).allPast).imp (A.somePast.imp B.somePast) := sorry


def minusPastBind {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B.somePast).allPast).imp (A.somePast.imp B.somePast) := sorry

