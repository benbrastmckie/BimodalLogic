/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.TM
import FormalSystem.Theorems.ProofMode.Temporal

/-!
# Temporal-Boolean rules for the derivation proof mode

Every rule here is a contextual rule whose conclusion names both a temporal operator and a
Boolean connective, so each names both families.

The closed theorem schemata these rules apply are not proof-mode content: they live in the
derived-theorem layer below this directory, in `FormalSystem/Theorems/TemporalDerived.lean`
(`futureCollapse`, `pastCollapse`, `futureConjunction`, `pastConjunction`, `futureBindRule`,
`pastBindRule`, and the leads-to schemata). The future rules use the paper's UC/UG
monotonicity, UI absorption, and derived temporal distribution/transitivity; the past
wrappers use the reflected schemata and the existing reflected monotonicity rules.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators FormalSystem.Theorems.TemporalDerived

variable {fc : FrameClass} {Γ : Context}

/-- Combine `G φ` and `F ψ` into `F (φ ∧ ψ)` without exposing an eventuality's time. -/
def futureAnd {φ ψ : Formula}
    (hφ : Γ ⊢[fc] φ.allFuture) (hψ : Γ ⊢[fc] ψ.someFuture) :
    Γ ⊢[fc] (φ.and ψ).someFuture :=
  ctxMp (ctxMp (thmIn (futureConjunction φ ψ)) hφ) hψ

/-- Combine `H φ` and `P ψ` into `P (φ ∧ ψ)` through the reflected conjunction rule. -/
def pastAnd {φ ψ : Formula}
    (hφ : Γ ⊢[fc] φ.allPast) (hψ : Γ ⊢[fc] ψ.somePast) :
    Γ ⊢[fc] (φ.and ψ).somePast :=
  ctxMp (ctxMp (thmIn (pastConjunction φ ψ)) hφ) hψ

/-- Compose future progress guarantees, retaining the second guarantee through temporal 4. -/
def progressTrans {φ ψ χ : Formula}
    (hφψ : Γ ⊢[fc] (φ.imp ψ.someFuture).allFuture)
    (hψχ : Γ ⊢[fc] (ψ.imp χ.someFuture).allFuture) :
    Γ ⊢[fc] (φ.imp χ.someFuture).allFuture := by
  let bridge := ψ.someFuture.imp χ.someFuture
  let guarantee := ψ.imp χ.someFuture
  have hPersistent : Γ ⊢[fc] guarantee.allFuture.allFuture :=
    ctxMp (thmIn (gTransitivity guarantee)) hψχ
  have hBridge : Γ ⊢[fc] bridge.allFuture :=
    ctxMp
      (ctxMp (thmIn (gDistribution guarantee.allFuture bridge))
        (thmIn (DerivationTree.temporal_necessitation _ (futureBindRule ψ χ))))
      hPersistent
  exact ctxMp (ctxMp (thmIn (gImpTrans φ ψ.someFuture χ.someFuture)) hφψ) hBridge

/-- Compose past progress guarantees using the reflected persistence and consequence rules. -/
def pastProgressTrans {φ ψ χ : Formula}
    (hφψ : Γ ⊢[fc] (φ.imp ψ.somePast).allPast)
    (hψχ : Γ ⊢[fc] (ψ.imp χ.somePast).allPast) :
    Γ ⊢[fc] (φ.imp χ.somePast).allPast := by
  let bridge := ψ.somePast.imp χ.somePast
  let guarantee := ψ.imp χ.somePast
  have hPersistent : Γ ⊢[fc] guarantee.allPast.allPast :=
    ctxMp (thmIn (hTransitivity guarantee)) hψχ
  have hBridge : Γ ⊢[fc] bridge.allPast :=
    ctxMp
      (ctxMp (thmIn (hDistribution guarantee.allPast bridge))
        (thmIn (pastNecessitation _ (pastBindRule ψ χ))))
      hPersistent
  exact ctxMp (ctxMp (thmIn (hImpTrans φ ψ.somePast χ.somePast)) hφψ) hBridge

/-! ## Strict leads-to: consequence, transitivity and cases

The current leads-to form is `φ → Fψ`; the persistent form is `G(φ → Fψ)`. The closed schemata
these rules apply are in the derived-theorem layer below this directory: the leads-to schemata in
`FormalSystem/Theorems/TemporalDerived.lean`, `casesRule` in
`FormalSystem/Theorems/Propositional/Core.lean`.
-/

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
  pastMp (pastMp (thmIn (pastNecessitation _
    (Propositional.casesRule φ₁ φ₂ ψ.somePast))) h₁) h₂

end FormalSystem.Theorems.ProofMode
