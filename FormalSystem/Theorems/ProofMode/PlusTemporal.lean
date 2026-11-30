/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.Plus
import FormalSystem.Theorems.ProofMode.PlusModalTemporalBoolean

/-!
# TM⁺'s Temporal-family rule names

Nothing is proved here. Every declaration below is a ONE-LINE instantiation of a generic
Temporal rule — proved once in `FormalSystem/Theorems/ProofMode/Temporal.lean` — at one of
TM⁺'s two directions, at one of its two strict operators, or at its `△`/`▽` bundle. The
schema-transfer scaffolding these rules used to need is gone with the proofs it served:
`ofTMSubst` is now reached only from the instance's own fields in `Instances/Plus.lean`.

The pairing is the whole content of the file. Each direction's consequence, bind and temporal-4
rules read `plusFutureTense` or `plusPastTense`, the guard, event and introduction rules read
`plusUntil` or `plusSince`, and the `△`/`▽` rules read `plusAlways` — the same generic
declarations serving both directions rather than a mirrored pair per rule.

`PlusModalTemporalBoolean` is imported although nothing here cites it: `Carrying.lean` reaches
`boxFutureKeep`, `boxPastKeep` and `boxAlwaysKeep` through this module's import closure, and
when the proofs this file used to carry went away so did the transitive path. The import stays
until the elaborator phase re-points that reference at the module that declares it.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode (Temporal plusFutureTense plusPastTense plusUntil
  plusSince plusAlways)

variable {fc : FrameClass} {Γ : PlusContext}

/-! ## Eventualities in both directions -/

/-- Map an eventuality through an implication valid throughout the strict future. -/
def futureConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allFuture)
    (hφ : PlusDerivationTree fc Γ φ.someFuture) :
    PlusDerivationTree fc Γ ψ.someFuture :=
  Temporal.evConsequence plusFutureTense hMap hφ

/-- Map a past eventuality through a past-scoped implication. -/
def pastConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allPast)
    (hφ : PlusDerivationTree fc Γ φ.somePast) : PlusDerivationTree fc Γ ψ.somePast :=
  Temporal.evConsequence plusPastTense hMap hφ

/-- Apply a future progress guarantee at an eventuality and collapse the nested future. -/
def futureBind {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ.someFuture).allFuture)
    (hφ : PlusDerivationTree fc Γ φ.someFuture) :
    PlusDerivationTree fc Γ ψ.someFuture :=
  Temporal.evBind plusFutureTense hMap hφ

/-- Apply a past progress guarantee at a past eventuality. -/
def pastBind {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ.somePast).allPast)
    (hφ : PlusDerivationTree fc Γ φ.somePast) : PlusDerivationTree fc Γ ψ.somePast :=
  Temporal.evBind plusPastTense hMap hφ

/-! ## Until and Since -/

/-- Weaken an Until guard using a future-scoped implication. -/
def untilGuard {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp χ).allFuture)
    (hUntil : PlusDerivationTree fc Γ (.untl φ ψ)) :
    PlusDerivationTree fc Γ (.untl χ ψ) :=
  Temporal.strictGuard plusUntil hMap hUntil

/-- Map an Until event while preserving its guard and operand order. -/
def untilEvent {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allFuture)
    (hUntil : PlusDerivationTree fc Γ (.untl χ φ)) :
    PlusDerivationTree fc Γ (.untl χ ψ) :=
  Temporal.strictEvent plusUntil hMap hUntil

/-- Weaken a Since guard using a past-scoped implication. -/
def sinceGuard {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp χ).allPast)
    (hSince : PlusDerivationTree fc Γ (.snce φ ψ)) :
    PlusDerivationTree fc Γ (.snce χ ψ) :=
  Temporal.strictGuard plusSince hMap hSince

/-- Map a Since event while preserving its guard and operand order. -/
def sinceEvent {φ ψ χ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allPast)
    (hSince : PlusDerivationTree fc Γ (.snce χ φ)) :
    PlusDerivationTree fc Γ (.snce χ ψ) :=
  Temporal.strictEvent plusSince hMap hSince

/-- Introduce `U g e` from persistent `G g` and eventual `F e`. -/
def untilIntro {guard event : PlusFormula} (hGuard : PlusDerivationTree fc Γ guard.allFuture)
    (hEvent : PlusDerivationTree fc Γ event.someFuture) :
    PlusDerivationTree fc Γ (.untl guard event) :=
  Temporal.strictIntro plusUntil hGuard hEvent

/-- Introduce `S g e` from persistent `H g` and past `P e`. -/
def sinceIntro {guard event : PlusFormula} (hGuard : PlusDerivationTree fc Γ guard.allPast)
    (hEvent : PlusDerivationTree fc Γ event.somePast) :
    PlusDerivationTree fc Γ (.snce guard event) :=
  Temporal.strictIntro plusSince hGuard hEvent

/-! ## Contextual time reflection -/

/-- Reflect a TM⁺ derivation with its whole context. -/
def reflectContext (Γ : PlusContext) (A : PlusFormula) (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc (Γ.map PlusFormula.reflectTime) A.reflectTime :=
  Temporal.reflectAll FormalSystem.Theorems.ProofMode.plusReflection Γ A h

/-- Reflecting a TM⁺ context twice returns it. -/
theorem reflectContext_involution (Γ : PlusContext) :
    (Γ.map PlusFormula.reflectTime).map PlusFormula.reflectTime = Γ :=
  Temporal.reflectAll_involution FormalSystem.Theorems.ProofMode.plusReflection Γ

/-- Goal-direction reflection over the reflected context. -/
def reflectGoal {A : PlusFormula}
    (h : PlusDerivationTree fc (Γ.map PlusFormula.reflectTime) A.reflectTime) :
    PlusDerivationTree fc Γ A :=
  Temporal.reflectBack FormalSystem.Theorems.ProofMode.plusReflection h

/-! ## Persistence through scope entry -/

/-- Temporal 4: retain `G P` inside a body entered under `G` or at an eventuality witness. -/
def futureKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.allFuture) :
    PlusDerivationTree fc Γ P.allFuture.allFuture :=
  Temporal.allKeep plusFutureTense h

/-- Past temporal 4. -/
def pastKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.allPast) :
    PlusDerivationTree fc Γ P.allPast.allPast :=
  Temporal.allKeep plusPastTense h

/-! ## Always and sometimes

`△` and `▽` join the future and the past and name no modal operator, so these are
Temporal-family rules. Introduction of `△` itself is the scope rule `generalizedAlwaysK`, in
`PlusRules.lean` beside its four siblings.
-/

/-- Use an `△` fact in the strict past, in TM⁺. -/
def alwaysPast {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A.allPast :=
  Temporal.alwaysUsePast plusAlways h

/-- Use an `△` fact at the present point, in TM⁺. -/
def alwaysPresent {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A :=
  Temporal.alwaysUseNow plusAlways h

/-- Use an `△` fact in the strict future, in TM⁺. -/
def alwaysFuture {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A.allFuture :=
  Temporal.alwaysUseFuture plusAlways h

/-- Distribute an `△`-scoped implication, in TM⁺. -/
def alwaysMp {A B : PlusFormula} (hAB : PlusDerivationTree fc Γ (A.imp B).always)
    (hA : PlusDerivationTree fc Γ A.always) : PlusDerivationTree fc Γ B.always :=
  Temporal.alwaysScopeMp plusAlways hAB hA

/-- Introduce `▽` from a present-point fact, in TM⁺. -/
def sometimesIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ A.sometimes :=
  Temporal.evNow plusAlways h

/-- Introduce `▽` from a past witness, in TM⁺. -/
def sometimesPastIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A.somePast) :
    PlusDerivationTree fc Γ A.sometimes :=
  Temporal.evPast plusAlways h

/-- Introduce `▽` from a future witness, in TM⁺. -/
def sometimesFutureIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A.someFuture) :
    PlusDerivationTree fc Γ A.sometimes :=
  Temporal.evFuture plusAlways h

/-- Three-way elimination of a `▽` fact in TM⁺, in past, present, future order. -/
def sometimesCases {A B : PlusFormula} (h : PlusDerivationTree fc Γ A.sometimes)
    (hPast : PlusDerivationTree fc Γ (A.somePast.imp B))
    (hPresent : PlusDerivationTree fc Γ (A.imp B))
    (hFuture : PlusDerivationTree fc Γ (A.someFuture.imp B)) :
    PlusDerivationTree fc Γ B :=
  Temporal.evCases plusAlways Γ h hPast hPresent hFuture

end FormalSystem.PlusLanguage.ProofMode
