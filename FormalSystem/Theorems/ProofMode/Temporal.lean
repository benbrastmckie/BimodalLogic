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
Whole-judgment time reflection, Until and Since introduction, temporal 4 and the two
scope-distributing modus-ponens rules are here too: each derives a formula built from the
temporal operators alone, whatever its premises mention.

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

/-! ## Contextual time reflection -/

/-- Reflect a derivation together with its whole context. Structural recursion on the context:
deduction closes the context, closed time reflection acts, and reverse deduction reopens it.
`reflectTime` commutes with implication definitionally. -/
def reflectContext : (Γ : Context) → (A : Formula) → (Γ ⊢[fc] A) →
    Context.map Formula.reflectTime Γ ⊢[fc] A.reflectTime
  | [], A, h => .time_reflection A h
  | B :: Γ, A, h =>
      reverseDeduction (reflectContext Γ (B.imp A) (deductionTheorem Γ B A h))

/-- Reflecting a context twice returns it. -/
theorem reflectContext_involution (Γ : Context) :
    Context.map Formula.reflectTime (Context.map Formula.reflectTime Γ) = Γ := by
  simp [Context.map, Function.comp_def, Formula.reflect_time_involution]

/-- Goal-direction reflection: prove a goal from its reflection over the reflected context. -/
def reflectGoal {A : Formula}
    (h : Context.map Formula.reflectTime Γ ⊢[fc] A.reflectTime) : Γ ⊢[fc] A := by
  have d := reflectContext _ _ h
  rwa [reflectContext_involution, Formula.reflect_time_involution] at d

/-! ## Until/Since introduction -/

/-- Introduce `U g e` from persistent `G g` and eventual `F e`. -/
def untilIntro {guard event : Formula} (hGuard : Γ ⊢[fc] guard.allFuture)
    (hEvent : Γ ⊢[fc] event.someFuture) : Γ ⊢[fc] Formula.untl guard event :=
  ctxMp (ctxMp (thmIn (untilIntroRule guard event)) hGuard) hEvent

/-- Introduce `S g e` from persistent `H g` and past `P e`. -/
def sinceIntro {guard event : Formula} (hGuard : Γ ⊢[fc] guard.allPast)
    (hEvent : Γ ⊢[fc] event.somePast) : Γ ⊢[fc] Formula.snce guard event :=
  ctxMp (ctxMp (thmIn (sinceIntroRule guard event)) hGuard) hEvent

/-! ## Persistence through scope entry -/

/-- Temporal 4: `G P` yields `G(G P)`, so a body entered under `G` (or at an eventuality
witness) still has `G P`. -/
def futureKeep {P : Formula} (h : Γ ⊢[fc] P.allFuture) : Γ ⊢[fc] P.allFuture.allFuture :=
  ctxMp (thmIn (gTransitivity P)) h

/-- The past mirror of `futureKeep`. -/
def pastKeep {P : Formula} (h : Γ ⊢[fc] P.allPast) : Γ ⊢[fc] P.allPast.allPast :=
  ctxMp (thmIn (hTransitivity P)) h

/-! ## Scoped modus ponens

Both conclusions name only a temporal operator, so these are pure under the conclusion-keyed
test even though their premises carry an object-language implication. They are the contextual
form of `gDistribution`/`hDistribution`, and the leads-to and progress rules in
`TemporalBoolean.lean` consume them.
-/

/-- Distribute a `G`-scoped implication. -/
def futureMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allFuture)
    (hA : Γ ⊢[fc] A.allFuture) : Γ ⊢[fc] B.allFuture :=
  ctxMp (ctxMp (thmIn (gDistribution A B)) hAB) hA

/-- Distribute an `H`-scoped implication. -/
def pastMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allPast)
    (hA : Γ ⊢[fc] A.allPast) : Γ ⊢[fc] B.allPast :=
  ctxMp (ctxMp (thmIn (hDistribution A B)) hAB) hA

end FormalSystem.Theorems.ProofMode
