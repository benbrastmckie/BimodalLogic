/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.Combinators
import FormalSystem.Theorems.ProofMode.Boolean

/-!
# A necessity crossing into a strict temporal scope

The scope rules come first: a `□` fact entering a `G`, `H` or `△` scope keeps its `□`, so the
body of the scope still has the boxed guarantee. `boxFutureKeep` applies TF (`⊢ □φ → G□φ`),
`boxPastKeep` its time reflection, and `boxAlwaysKeep` the two together with the identity at
the present point; all three are contextual rules whose statements name a modal and a temporal
operator and no connective, so they belong to the Modal-with-Temporal interaction.

The formulas they apply follow: MF (`⊢ □φ → □Gφ`) as `modalFuture`, TF's time reflection as
`temporalPast`, and the two reach-through schemata `boxToFuture` (`⊢ □φ → Gφ`) and `boxToPast`.
`boxToFuture` is MF followed by modal T, and `boxToPast` is its time reflection: nothing in this
module cites a declaration under `FormalSystem/Theorems/Perpetuity/`.

The TM⁺ mirrors of every rule here, and the closed TM⁺ scope conversions the finite scope
resolver consumes, live in `PlusModalTemporalBoolean.lean`.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.Combinators

variable {fc : FrameClass}

/-! ### MF, TF and their mirrors as formulas -/

/-- MF, the Modal-Temporal interaction axiom: `⊢ □φ → □Gφ`. A necessity is necessarily always
going to hold. -/
def modalFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture.box :=
  .axiom [] _ (Axiom.modal_future A) (FrameClass.base_le fc)

/-- TR, the time reflection of TF: `⊢ □φ → H□φ`. Derived locally from
`Combinators.temporalFutureDerived` by the calculus's own time-reflection rule, so it cites
nothing under `FormalSystem/Theorems/Perpetuity/`. -/
def temporalPast (A : Formula) : ⊢[fc] A.box.imp A.box.allPast := by
  have tf : ⊢[fc] A.reflectTime.box.imp A.reflectTime.box.allFuture :=
    FormalSystem.Theorems.Combinators.temporalFutureDerived A.reflectTime
  have td : ⊢[fc] (A.reflectTime.box.imp A.reflectTime.box.allFuture).reflectTime :=
    DerivationTree.time_reflection _ tf
  simp only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] at td
  exact td

/-- A boxed guarantee holds at every strictly future point: `⊢ □φ → Gφ`, by MF then modal T.
Cites nothing under `FormalSystem/Theorems/Perpetuity/`. -/
def boxToFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture :=
  impTrans (modalFuture A) (.axiom [] _ (Axiom.modal_t A.allFuture) (FrameClass.base_le fc))

/-- The time reflection of `boxToFuture`: `⊢ □φ → Hφ`, likewise Perpetuity-free. -/
def boxToPast (A : Formula) : ⊢[fc] A.box.imp A.allPast := by
  have hf : ⊢[fc] A.reflectTime.box.imp A.reflectTime.allFuture := boxToFuture A.reflectTime
  have td : ⊢[fc] (A.reflectTime.box.imp A.reflectTime.allFuture).reflectTime :=
    DerivationTree.time_reflection _ hf
  simp only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] at td
  exact td

/-! ### Carrying a `□` fact into a temporal scope -/

/-- TF: `□ P` yields `G(□ P)`, so a body entered under `G` (or at a future eventuality witness)
still has `□ P`. The scope rule for the target then removes the `G`, leaving `□ P` in the body. -/
def boxFutureKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allFuture :=
  ctxMp (thmIn (FormalSystem.Theorems.Combinators.temporalFutureDerived A)) h

/-- The past mirror of `boxFutureKeep`, by TF's time reflection `temporalPast`. The scope rule
for `H` then removes the `H`, leaving `□ P` in the body. -/
def boxPastKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allPast :=
  ctxMp (thmIn (temporalPast A)) h

/-- `□ P` yields `△(□ P)`, so a body entered under `△` still has `□ P`. The scope rule for `△`
(`generalizedAlwaysK`) then removes the `△`, leaving `□ P` in the body.

The closed schema is `⊢ □P → △(□P)`, assembled by `combineImpConj3` over three `□P`-premised
implications, since `△X = HX ∧ (X ∧ GX)`: `temporalPast` for `□P → H□P`, `Combinators.identity`
for `□P → □P` — `△`'s middle conjunct is `□P` itself, so no modal T step is involved — and
`Combinators.temporalFutureDerived` for `□P → G□P`.

The statement is **not** one of the perpetuity principles: `⊢ □P → △□P` is neither
`□φ → △φ` nor `□φ → □△φ`, and nothing here cites a declaration under
`FormalSystem/Theorems/Perpetuity/`. -/
def boxAlwaysKeep {Γ : Context} {P : Formula} (h : Γ ⊢[fc] P.box) :
    Γ ⊢[fc] P.box.always :=
  ctxMp (thmIn (combineImpConj3 (temporalPast P)
    (FormalSystem.Theorems.Combinators.identity P.box)
    (FormalSystem.Theorems.Combinators.temporalFutureDerived P))) h

end FormalSystem.Theorems.ProofMode
