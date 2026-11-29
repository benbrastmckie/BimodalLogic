import FormalSystem.Theorems.LinearityDerived
import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.PlusRules

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : Context}

def futureLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.someFuture)
    (h₂ : Γ ⊢[fc] ψ.someFuture)
    (hTogether : Γ ⊢[fc] (Formula.someFuture (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.someFuture (φ.and ψ.someFuture)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.someFuture (φ.someFuture.and ψ)).imp χ) : Γ ⊢[fc] χ := sorry


def pastLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.somePast)
    (h₂ : Γ ⊢[fc] ψ.somePast)
    (hTogether : Γ ⊢[fc] (Formula.somePast (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.somePast (φ.and ψ.somePast)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.somePast (φ.somePast.and ψ)).imp χ) : Γ ⊢[fc] χ := sorry


def untilLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.untl φ ψ)
    (h₂ : Γ ⊢[fc] Formula.untl χ θ)
    (hTogether : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.untl (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ := sorry


def sinceLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.snce φ ψ)
    (h₂ : Γ ⊢[fc] Formula.snce χ θ)
    (hTogether : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.snce (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ := sorry


def futureLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.someFuture)
    (h₂ : PlusDerivationTree fc Γ B.someFuture)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B.someFuture)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.someFuture.and B)).imp C)) :
    PlusDerivationTree fc Γ C := sorry


def pastLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.somePast)
    (h₂ : PlusDerivationTree fc Γ B.somePast)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B.somePast)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.somePast.and B)).imp C)) :
    PlusDerivationTree fc Γ C := sorry


def untilLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.untl A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.untl C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E := sorry


def sinceLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.snce A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.snce C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E := sorry

