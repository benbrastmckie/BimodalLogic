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
temporal operators alone, whatever its premises mention. The `Always and sometimes` section
last is the same case: `△` and `▽` join the future and the past and name no modal operator, so
their use, distribution, introduction and three-way elimination rules are Temporal-family
content.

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

Every conclusion here names only a temporal operator, so these are pure under the
conclusion-keyed test even though their premises carry an object-language implication. The same
justification covers `alwaysMp` and `sometimesCases` in the `Always and sometimes` section
below: `alwaysMp` concludes `△B` and `sometimesCases` concludes an arbitrary `ψ` reached from a
`▽` fact, and in neither case does the conclusion name a Boolean connective. `futureMp` and
`pastMp` are the contextual form of `gDistribution`/`hDistribution`, and the leads-to and
progress rules in `TemporalBoolean.lean` consume them.
-/

/-- Distribute a `G`-scoped implication. -/
def futureMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allFuture)
    (hA : Γ ⊢[fc] A.allFuture) : Γ ⊢[fc] B.allFuture :=
  ctxMp (ctxMp (thmIn (gDistribution A B)) hAB) hA

/-- Distribute an `H`-scoped implication. -/
def pastMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allPast)
    (hA : Γ ⊢[fc] A.allPast) : Γ ⊢[fc] B.allPast :=
  ctxMp (ctxMp (thmIn (hDistribution A B)) hAB) hA

/-! ## Always and sometimes

`△φ` is `Hφ ∧ (φ ∧ Gφ)` and `▽φ` is `¬△(¬φ)`, but every rule here is stated about `△` and `▽`
directly, never through an unfolding: folding and unfolding the two is views-tier work. The
three use rules project an `△` fact onto its past, present and future components; `alwaysMp`
distributes an `△`-scoped implication; the three `▽` introductions take a witness in one of the
three directions; and `sometimesCases` eliminates a `▽` fact three ways.

Each reaches **down** to a closed schema in `FormalSystem/Theorems/TemporalDerived.lean` and
never sideways to another rule in this directory. Introduction of `△` itself is not here: it is
the scope rule `FormalSystem.Theorems.generalizedAlwaysK`, in the generalized-necessitation
layer beside its three siblings.
-/

/-- Use an `△` fact in the strict past. -/
def alwaysPast {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allPast :=
  ctxMp (thmIn (alwaysImpAllPast φ)) h

/-- Use an `△` fact at the present point. -/
def alwaysPresent {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ :=
  ctxMp (thmIn (alwaysToPresent φ)) h

/-- Use an `△` fact in the strict future. -/
def alwaysFuture {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allFuture :=
  ctxMp (thmIn (alwaysImpAllFuture φ)) h

/-- Distribute an `△`-scoped implication. The contextual form of `alwaysKDist`, in the shape
`futureMp` and `pastMp` already use. -/
def alwaysMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).always)
    (hA : Γ ⊢[fc] A.always) : Γ ⊢[fc] B.always :=
  ctxMp (ctxMp (thmIn (alwaysKDist A B)) hAB) hA

/-- Introduce `▽` from a present-point fact. -/
def sometimesIntro {φ : Formula} (h : Γ ⊢[fc] φ) : Γ ⊢[fc] φ.sometimes :=
  ctxMp (thmIn (presentToSometimes φ)) h

/-- Introduce `▽` from a past witness. -/
def sometimesPastIntro {φ : Formula} (h : Γ ⊢[fc] φ.somePast) : Γ ⊢[fc] φ.sometimes :=
  ctxMp (thmIn (pastToSometimes φ)) h

/-- Introduce `▽` from a future witness. -/
def sometimesFutureIntro {φ : Formula} (h : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] φ.sometimes :=
  ctxMp (thmIn (futureToSometimes φ)) h

/-- Three-way elimination of a `▽` fact, in past, present, future order.

`sometimesToOr` turns the `▽` fact into `Pφ ∨ (φ ∨ Fφ)` and two nested `orElim` steps discharge
the three branches. The `Propositional` copy of `orElim` is the one named: `Perpetuity/` is not
in this module's import closure, and naming it explicitly keeps that true of any module that
later imports both. -/
def sometimesCases {φ ψ : Formula} (h : Γ ⊢[fc] φ.sometimes)
    (hPast : Γ ⊢[fc] φ.somePast.imp ψ) (hPresent : Γ ⊢[fc] φ.imp ψ)
    (hFuture : Γ ⊢[fc] φ.someFuture.imp ψ) : Γ ⊢[fc] ψ :=
  let inner : Formula := φ.or φ.someFuture
  let hOr : Γ ⊢[fc] φ.somePast.or inner := ctxMp (thmIn (sometimesToOr φ)) h
  let hInner : Γ ⊢[fc] inner.imp ψ :=
    deductionTheorem Γ inner ψ
      (FormalSystem.Theorems.Propositional.orElim (inner :: Γ) φ φ.someFuture ψ
        (DerivationTree.assumption _ _ (by simp [inner]))
        (DerivationTree.weakening Γ _ _ hPresent (by intro x hx; simp [hx]))
        (DerivationTree.weakening Γ _ _ hFuture (by intro x hx; simp [hx])))
  FormalSystem.Theorems.Propositional.orElim Γ φ.somePast inner ψ hOr hPast hInner

end FormalSystem.Theorems.ProofMode
