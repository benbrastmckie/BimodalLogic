/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.TemporalDerived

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

end FormalSystem.Theorems.ProofMode
