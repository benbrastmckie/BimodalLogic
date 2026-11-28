/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.TemporalDerived

/-!
# Temporal-family rules for the derivation proof mode

These rules construct native TM derivations whose statements name only the temporal
connectives. Contextual eventuality elimination requires an explicitly `G`- or `H`-mapped
context: an assumption at the current point cannot be silently moved to the point at which
an eventuality holds.

Future consequence and binding use the paper's UC/UG monotonicity and the derived temporal
distribution rules; their past mirrors follow by the calculus's time reflection rule. Until
and Since retain the source constructors' guard-first, event-second convention. The closed
schemata these contextual rules apply are not proof-mode content: they live in the
derived-theorem layer below this directory, in `FormalSystem/Theorems/TemporalDerived.lean`.
The frame-class rules are in `TemporalZTime.lean`, and the rules whose conclusions also name a
Boolean connective in `TemporalBoolean.lean`, which imports this module.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators FormalSystem.Theorems.TemporalDerived

variable {fc : FrameClass} {Γ : Context}

/-- Map a future eventuality through an implication that holds throughout the strict future. -/
def futureConsequence {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allFuture) (hφ : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] ψ.someFuture :=
  ctxMp (ctxMp (thmIn (fMono φ ψ)) hMap) hφ

/-- Map a past eventuality through an implication that holds throughout the strict past. -/
def pastConsequence {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allPast) (hφ : Γ ⊢[fc] φ.somePast) :
    Γ ⊢[fc] ψ.somePast :=
  ctxMp (ctxMp (thmIn (pMono φ ψ)) hMap) hφ

/-- Apply an eventual-future guarantee at a future eventuality, then collapse the result. -/
def futureBind {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ.someFuture).allFuture) (hφ : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] ψ.someFuture :=
  ctxMp (ctxMp (thmIn (futureBindRule φ ψ)) hMap) hφ

/-- Apply an eventual-past guarantee at a past eventuality. -/
def pastBind {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ.somePast).allPast) (hφ : Γ ⊢[fc] φ.somePast) :
    Γ ⊢[fc] ψ.somePast :=
  ctxMp (ctxMp (thmIn (pastBindRule φ ψ)) hMap) hφ

/-- Weaken an Until guard using a future-scoped implication. -/
def untilGuard {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp χ).allFuture) (hUntil : Γ ⊢[fc] Formula.untl φ ψ) :
    Γ ⊢[fc] Formula.untl χ ψ :=
  ctxMp (ctxMp (thmIn (untilMonoGuard φ χ ψ)) hMap) hUntil

/-- Map an Until event using a future-scoped implication. -/
def untilEvent {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allFuture) (hUntil : Γ ⊢[fc] Formula.untl χ φ) :
    Γ ⊢[fc] Formula.untl χ ψ :=
  ctxMp (ctxMp (thmIn (untilMonoEvent φ ψ χ)) hMap) hUntil

/-- Weaken a Since guard using a past-scoped implication. -/
def sinceGuard {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp χ).allPast) (hSince : Γ ⊢[fc] Formula.snce φ ψ) :
    Γ ⊢[fc] Formula.snce χ ψ :=
  ctxMp (ctxMp (thmIn (sinceMonoGuard φ χ ψ)) hMap) hSince

/-- Map a Since event using a past-scoped implication. -/
def sinceEvent {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allPast) (hSince : Γ ⊢[fc] Formula.snce χ φ) :
    Γ ⊢[fc] Formula.snce χ ψ :=
  ctxMp (ctxMp (thmIn (sinceMonoEvent φ ψ χ)) hMap) hSince

end FormalSystem.Theorems.ProofMode
