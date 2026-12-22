/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances

/-!
# TM's ModalTemporalBoolean rule names

Nothing is proved here. Every declaration below is a ONE-LINE instantiation of a generic
ModalTemporalBoolean rule — proved once in
`FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`, over a necessity operator given as a
parameter — at TM's `□` crossing, `tmBoxCrossing` in `Instances/TM.lean`.

**The scope rules come first**, which is the record's required within-module ordering and is now
possible: the generic rules read the schemata they apply off the `Crossing` bundle rather than
citing them by name, so the formulas no longer have to be declared ahead of the rules that use
them. A `□` fact entering a `G`, `H` or `△` scope keeps its `□`, so the body of the scope still
has the boxed guarantee; the scope rule for the target then removes the temporal operator.

The formulas follow: MF (`⊢ □φ → □Gφ`), TR (`⊢ □φ → H□φ`) and the two reach-through schemata
`boxToFuture` (`⊢ □φ → Gφ`) and `boxToPast`. Nothing in this module cites a declaration under
`FormalSystem/Theorems/Perpetuity/`; the TR derivation and the `△` crossing are built in
`Instances/TM.lean` from `Combinators.temporalFutureDerived` and the calculus's own
time-reflection rule.

There is no `⊡` section at TM. TM has one necessity operator, so it supplies one `Crossing`, and
the `⊡` rules are unreachable at TM by instance absence rather than by an exception written into
an elaborator. The generic rules would serve `⊡` unchanged at a second bundle.

The TM⁺ mirrors of every rule here, and the closed TM⁺ scope conversions the finite scope
resolver consumes, are in `PlusModalTemporalBoolean.lean`.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass}

/-! ### Carrying a `□` fact into a temporal scope -/

/-- TF: `□ P` yields `G(□ P)`, so a body entered under `G` (or at a future eventuality witness)
still has `□ P`. The scope rule for the target then removes the `G`, leaving `□ P` in the body. -/
def boxFutureKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allFuture :=
  ModalTemporalBoolean.necIntoFuture tmBoxCrossing Γ h

/-- The past mirror of `boxFutureKeep`, by TF's time reflection. The scope rule for `H` then
removes the `H`, leaving `□ P` in the body. -/
def boxPastKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allPast :=
  ModalTemporalBoolean.necIntoPast tmBoxCrossing Γ h

/-- `□ P` yields `△(□ P)`, so a body entered under `△` still has `□ P`. The scope rule for `△`
then removes the `△`, leaving `□ P` in the body. -/
def boxAlwaysKeep {Γ : Context} {P : Formula} (h : Γ ⊢[fc] P.box) :
    Γ ⊢[fc] P.box.always :=
  ModalTemporalBoolean.necIntoAlways tmBoxCrossing Γ h

/-! ### MF, TR and the two reach-through schemata as formulas -/

/-- MF, the Modal-Temporal interaction axiom: `⊢ □φ → □Gφ`. A necessity is necessarily always
going to hold. -/
def modalFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture.box :=
  ModalTemporalBoolean.necUnderFutureFormula tmBoxCrossing A

/-- TR, the time reflection of TF: `⊢ □φ → H□φ`. -/
def temporalPast (A : Formula) : ⊢[fc] A.box.imp A.box.allPast :=
  ModalTemporalBoolean.necIntoPastFormula tmBoxCrossing A

/-- A boxed guarantee holds at every strictly future point: `⊢ □φ → Gφ`. -/
def boxToFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture :=
  ModalTemporalBoolean.necToFuture tmBoxCrossing A

/-- The past mirror of `boxToFuture`: `⊢ □φ → Hφ`. -/
def boxToPast (A : Formula) : ⊢[fc] A.box.imp A.allPast :=
  ModalTemporalBoolean.necToPast tmBoxCrossing A

end FormalSystem.Theorems.ProofMode
