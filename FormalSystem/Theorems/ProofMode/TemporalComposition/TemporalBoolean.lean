/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve
-/

import FormalSystem.Theorems.ProofMode.TemporalComposition.Temporal

/-! # Strict leads-to consequence, transitivity and cases -/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators FormalSystem.Theorems.TemporalDerived

variable {fc : FrameClass} {Γ : Context}

/-! ## Strict leads-to: consequence, transitivity and cases

The current form is `φ → Fψ`; the persistent form is `G(φ → Fψ)`. The closed schemata these
rules apply live below the proof-mode tree, in `FormalSystem/Theorems/TemporalDerived.lean`
(the leads-to schemata), `FormalSystem/Theorems/Propositional/Core.lean` (`casesRule`) and
`FormalSystem/Theorems/DeductionTheorem.lean` (`closed2`, `closed3`). -/

/-- Distribute a `G`-scoped implication. -/
private def futureMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allFuture)
    (hA : Γ ⊢[fc] A.allFuture) : Γ ⊢[fc] B.allFuture :=
  ctxMp (ctxMp (thmIn (gDistribution A B)) hAB) hA

/-- Distribute an `H`-scoped implication. -/
private def pastMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allPast)
    (hA : Γ ⊢[fc] A.allPast) : Γ ⊢[fc] B.allPast :=
  ctxMp (ctxMp (thmIn (hDistribution A B)) hAB) hA

/-- Current leads-to consequence: strengthen the source now, weaken the target under `G`. -/
def leadsToConsequence {φ' φ ψ ψ' : Formula} (hPre : Γ ⊢[fc] φ'.imp φ)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allFuture) (h : Γ ⊢[fc] φ.imp ψ.someFuture) :
    Γ ⊢[fc] φ'.imp ψ'.someFuture :=
  ctxMp (ctxMp (ctxMp (thmIn (leadsToConsequenceRule φ' φ ψ ψ')) hPre) hPost) h

/-- A current leads-to followed by a persistent one. -/
def leadsToTrans {φ ψ χ : Formula} (h : Γ ⊢[fc] φ.imp ψ.someFuture)
    (hNext : Γ ⊢[fc] (ψ.imp χ.someFuture).allFuture) : Γ ⊢[fc] φ.imp χ.someFuture :=
  ctxMp (ctxMp (thmIn (leadsToTransRule φ ψ χ)) h) hNext

/-- Persistent leads-to consequence. Both side conditions are `G`-scoped; temporal 4 retains
the target weakening inside the persistent body. -/
def progressConsequence {φ' φ ψ ψ' : Formula} (hPre : Γ ⊢[fc] (φ'.imp φ).allFuture)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allFuture) (h : Γ ⊢[fc] (φ.imp ψ.someFuture).allFuture) :
    Γ ⊢[fc] (φ'.imp ψ'.someFuture).allFuture :=
  futureMp (futureMp (futureMp
    (thmIn (DerivationTree.temporal_necessitation _ (leadsToConsequenceRule φ' φ ψ ψ'))) hPre)
    (futureKeep hPost)) h

/-- Persistent finite-case composition: two persistent leads-to guarantees with a common
target cover their disjoined source. Iterate for more cases. -/
def progressCases {φ₁ φ₂ ψ : Formula} (h₁ : Γ ⊢[fc] (φ₁.imp ψ.someFuture).allFuture)
    (h₂ : Γ ⊢[fc] (φ₂.imp ψ.someFuture).allFuture) :
    Γ ⊢[fc] ((φ₁.or φ₂).imp ψ.someFuture).allFuture :=
  futureMp (futureMp
    (thmIn (DerivationTree.temporal_necessitation _
      (Propositional.casesRule φ₁ φ₂ ψ.someFuture))) h₁) h₂

/-- Current past leads-to consequence. -/
def pastLeadsToConsequence {φ' φ ψ ψ' : Formula} (hPre : Γ ⊢[fc] φ'.imp φ)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allPast) (h : Γ ⊢[fc] φ.imp ψ.somePast) :
    Γ ⊢[fc] φ'.imp ψ'.somePast :=
  ctxMp (ctxMp (ctxMp (thmIn (pastLeadsToConsequenceRule φ' φ ψ ψ')) hPre) hPost) h

/-- A current past leads-to followed by a persistent one. -/
def pastLeadsToTrans {φ ψ χ : Formula} (h : Γ ⊢[fc] φ.imp ψ.somePast)
    (hNext : Γ ⊢[fc] (ψ.imp χ.somePast).allPast) : Γ ⊢[fc] φ.imp χ.somePast :=
  ctxMp (ctxMp (thmIn (pastLeadsToTransRule φ ψ χ)) h) hNext

/-- Persistent past leads-to consequence; `hPost` is retained by past temporal 4. -/
def pastProgressConsequence {φ' φ ψ ψ' : Formula} (hPre : Γ ⊢[fc] (φ'.imp φ).allPast)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allPast) (h : Γ ⊢[fc] (φ.imp ψ.somePast).allPast) :
    Γ ⊢[fc] (φ'.imp ψ'.somePast).allPast :=
  pastMp (pastMp (pastMp
    (thmIn (pastNecessitation _ (pastLeadsToConsequenceRule φ' φ ψ ψ'))) hPre)
    (pastKeep hPost)) h

/-- Persistent past finite-case composition. -/
def pastProgressCases {φ₁ φ₂ ψ : Formula} (h₁ : Γ ⊢[fc] (φ₁.imp ψ.somePast).allPast)
    (h₂ : Γ ⊢[fc] (φ₂.imp ψ.somePast).allPast) :
    Γ ⊢[fc] ((φ₁.or φ₂).imp ψ.somePast).allPast :=
  pastMp (pastMp (thmIn (pastNecessitation _ (Propositional.casesRule φ₁ φ₂ ψ.somePast))) h₁) h₂

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass DerivationTree)

variable {fc : FrameClass} {Γ : PlusContext}

open TemporalSchema

/-- Apply a transferred closed ternary schema in context. -/
private def apply3 {σ : Atom → PlusFormula} {A B C D : Formula}
    (rule : DerivationTree fc [] (A.imp (B.imp (C.imp D))))
    (hA : PlusDerivationTree fc Γ (substPlus σ A)) (hB : PlusDerivationTree fc Γ (substPlus σ B))
    (hC : PlusDerivationTree fc Γ (substPlus σ C)) : PlusDerivationTree fc Γ (substPlus σ D) :=
  ctxMp (ctxMp (ctxMp (thmIn (.ofTMSubst σ rule)) hA) hB) hC

/-! ### Strict leads-to -/

/-- Current leads-to consequence: strengthen the source now, weaken the target under `G`. -/
def leadsToConsequence {φ' φ ψ ψ' : PlusFormula} (hPre : PlusDerivationTree fc Γ (φ'.imp φ))
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allFuture)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture)) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.someFuture) :=
  apply3 (σ := assign4 φ' φ ψ ψ') (Theorems.TemporalDerived.leadsToConsequenceRule (atom 0) (atom 1)
    (atom 2) (atom 3)) hPre hPost h

/-- A current leads-to followed by a persistent one. -/
def leadsToTrans {φ ψ χ : PlusFormula} (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture))
    (hNext : PlusDerivationTree fc Γ (ψ.imp χ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ.imp χ.someFuture) :=
  apply2 (σ := assign4 φ ψ χ χ)
    (Theorems.TemporalDerived.leadsToTransRule (atom 0) (atom 1) (atom 2)) h hNext

/-- Persistent leads-to consequence, with both side conditions `G`-scoped. -/
def progressConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ).allFuture)
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allFuture)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.someFuture).allFuture :=
  apply3 (σ := assign4 φ' φ ψ ψ') (FormalSystem.Metalogic.Core.closed3 fun hPre hPost h =>
    Theorems.ProofMode.progressConsequence (φ' := atom 0) (φ := atom 1) (ψ := atom 2)
      (ψ' := atom 3) hPre hPost h) hPre hPost h

/-- Persistent finite-case composition over a disjoined source. -/
def progressCases {φ₁ φ₂ ψ : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (φ₁.imp ψ.someFuture).allFuture)
    (h₂ : PlusDerivationTree fc Γ (φ₂.imp ψ.someFuture).allFuture) :
    PlusDerivationTree fc Γ ((φ₁.or φ₂).imp ψ.someFuture).allFuture :=
  apply2 (σ := assign4 φ₁ φ₂ ψ ψ) (FormalSystem.Metalogic.Core.closed2 fun h₁ h₂ =>
    Theorems.ProofMode.progressCases (φ₁ := atom 0) (φ₂ := atom 1) (ψ := atom 2) h₁ h₂) h₁ h₂

/-- Current past leads-to consequence. -/
def pastLeadsToConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ))
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allPast)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast)) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.somePast) :=
  apply3 (σ := assign4 φ' φ ψ ψ')
    (Theorems.TemporalDerived.pastLeadsToConsequenceRule (atom 0) (atom 1) (atom 2) (atom 3))
    hPre hPost h

/-- A current past leads-to followed by a persistent one. -/
def pastLeadsToTrans {φ ψ χ : PlusFormula} (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast))
    (hNext : PlusDerivationTree fc Γ (ψ.imp χ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ.imp χ.somePast) :=
  apply2 (σ := assign4 φ ψ χ χ)
    (Theorems.TemporalDerived.pastLeadsToTransRule (atom 0) (atom 1) (atom 2)) h hNext

/-- Persistent past leads-to consequence. -/
def pastProgressConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ).allPast)
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allPast)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.somePast).allPast :=
  apply3 (σ := assign4 φ' φ ψ ψ') (FormalSystem.Metalogic.Core.closed3 fun hPre hPost h =>
    Theorems.ProofMode.pastProgressConsequence (φ' := atom 0) (φ := atom 1) (ψ := atom 2)
      (ψ' := atom 3) hPre hPost h) hPre hPost h

/-- Persistent past finite-case composition. -/
def pastProgressCases {φ₁ φ₂ ψ : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (φ₁.imp ψ.somePast).allPast)
    (h₂ : PlusDerivationTree fc Γ (φ₂.imp ψ.somePast).allPast) :
    PlusDerivationTree fc Γ ((φ₁.or φ₂).imp ψ.somePast).allPast :=
  apply2 (σ := assign4 φ₁ φ₂ ψ ψ) (FormalSystem.Metalogic.Core.closed2 fun h₁ h₂ =>
    Theorems.ProofMode.pastProgressCases (φ₁ := atom 0) (φ₂ := atom 1) (ψ := atom 2) h₁ h₂)
    h₁ h₂

end FormalSystem.PlusLanguage.ProofMode
