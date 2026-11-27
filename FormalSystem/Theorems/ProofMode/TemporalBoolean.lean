/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.TemporalDerived

/-!
# Temporal-Boolean rules for the derivation proof mode

Every rule here is a closed theorem schema whose conclusion is an object-language
implication, or a contextual rule whose conclusion names a Boolean connective, so each
names both the temporal and the Boolean family.

The future rules use the paper's UC/UG monotonicity, UI absorption, and derived temporal
distribution/transitivity. Past theorem schemata follow by the calculus's time reflection
rule; contextual past wrappers use those schemata and the existing reflected monotonicity
rules.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators FormalSystem.Theorems.TemporalDerived

variable {fc : FrameClass} {Γ : Context}

/-- UI absorption collapses a nested strict-future eventuality, at every frame class. -/
def futureCollapse (φ : Formula) : ⊢[fc] φ.someFuture.someFuture.imp φ.someFuture :=
  impTrans
    (someFutureMono (mp topThm (pairing Formula.top φ.someFuture)))
    (DerivationTree.axiom [] _ (Axiom.absorb_until Formula.top φ) (FrameClass.base_le fc))

/-- The past mirror of strict-future eventuality collapse, obtained by time reflection. -/
def pastCollapse (φ : Formula) : ⊢[fc] φ.somePast.somePast.imp φ.somePast := by
  simpa only [Formula.reflectTime, Formula.reflect_time_some_future,
    Formula.reflect_time_involution] using
      DerivationTree.time_reflection _ (futureCollapse (fc := fc) φ.reflectTime)

/-- Persistent future information can be joined with an eventuality at its witness point. -/
def futureConjunction (φ ψ : Formula) :
    ⊢[fc] φ.allFuture.imp (ψ.someFuture.imp (φ.and ψ).someFuture) := by
  have hPair : ⊢[fc] φ.allFuture.imp (ψ.imp (φ.and ψ)).allFuture :=
    mp (DerivationTree.temporal_necessitation _ (pairing φ ψ))
      (gDistribution φ (ψ.imp (φ.and ψ)))
  exact impTrans hPair (fMono ψ (φ.and ψ))

/-- Time reflection gives the conjunction rule for past persistence and eventuality. -/
def pastConjunction (φ ψ : Formula) :
    ⊢[fc] φ.allPast.imp (ψ.somePast.imp (φ.and ψ).somePast) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_some_future, Formula.reflect_time_involution, Formula.and,
    Formula.neg] using
      DerivationTree.time_reflection _
        (futureConjunction (fc := fc) φ.reflectTime ψ.reflectTime)

/-- Future monotonicity and UI yield a compositional eventuality consequence rule. -/
def futureBindRule (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ.someFuture).allFuture.imp (φ.someFuture.imp ψ.someFuture) := by
  have hCollapse : ⊢[fc] (φ.someFuture.imp ψ.someFuture.someFuture).imp
      (φ.someFuture.imp ψ.someFuture) :=
    mp (futureCollapse ψ) bCombinator
  exact impTrans (fMono φ ψ.someFuture) hCollapse

/-- The past counterpart of the compositional eventuality consequence rule. -/
def pastBindRule (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ.somePast).allPast.imp (φ.somePast.imp ψ.somePast) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_some_future, Formula.reflect_time_involution] using
      DerivationTree.time_reflection _ (futureBindRule (fc := fc) φ.reflectTime ψ.reflectTime)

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
