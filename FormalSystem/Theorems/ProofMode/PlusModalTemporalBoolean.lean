/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.ModalTemporalBoolean

/-!
# TM⁺'s ModalTemporalBoolean rule names

Nothing is proved here. Every declaration below is a ONE-LINE instantiation of a generic
ModalTemporalBoolean rule — proved once in
`FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` — at TM⁺'s `□` crossing,
`plusBoxCrossing` in `Instances/Plus.lean`, or a projection out of one of TM⁺'s own bundles.

**The scope rules come first**, matching the TM module and the record's within-module ordering.
`boxFutureKeep` carries a `□` fact into a `G` scope, `boxPastKeep` into an `H` scope and
`boxAlwaysKeep` into an `△` scope, each keeping the `□` so the body of the scope still has the
boxed guarantee. The formulas they apply follow, then the closed scope conversions the finite
scope resolver consumes.

The three iteration conversions are no longer separate transfers: `boxIteration` is 4 at TM⁺'s
`□`, and `futureIteration`/`pastIteration` are temporal 4 at its two directions — each already a
field of the bundle the Modal and Temporal families carry. `boxToStability` is the inclusion in
TM⁺'s stability bundle. No `ofTMSubst` call and no `atom` helper is reached from this module any
more.

There is no `⊡` section here either. TM⁺ has the stability operator but no
`⊡`-into-temporal-scope schema, so it supplies no second `Crossing`, and the generic rules are
unreachable at `⊡` by instance absence. They would serve it unchanged at a second bundle.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.ProofMode (ModalTemporalBoolean plusBoxCrossing plusBoxNecessity
  plusFutureTense plusPastTense plusStabilityBundle)

variable {fc : FrameClass} {Γ : PlusContext}

/-! ### Carrying a `□` fact into a temporal scope -/

/-- TF in TM⁺: `□ P` yields `G(□ P)`, so a body entered under `G` (or at a future eventuality
witness) still has `□ P`. The scope rule for the target then removes the `G`. -/
def boxFutureKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allFuture :=
  ModalTemporalBoolean.necIntoFuture plusBoxCrossing Γ h

/-- The past mirror of `boxFutureKeep`, by TF's time reflection. -/
def boxPastKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allPast :=
  ModalTemporalBoolean.necIntoPast plusBoxCrossing Γ h

/-- `□ P` yields `△(□ P)` in TM⁺, so a body entered under `△` still has `□ P`. -/
def boxAlwaysKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.always :=
  ModalTemporalBoolean.necIntoAlways plusBoxCrossing Γ h

/-! ### TF and its time reflection as formulas -/

/-- TF in TM⁺: `⊢ □φ → G□φ`. -/
def temporalFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allFuture) :=
  ModalTemporalBoolean.necIntoFutureFormula plusBoxCrossing P

/-- TR in TM⁺, the time reflection of `temporalFuture`: `⊢ □φ → H□φ`. -/
def temporalPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allPast) :=
  ModalTemporalBoolean.necIntoPastFormula plusBoxCrossing P

/-! ### Closed scope conversions for the finite scope resolver -/

/-- A boxed guarantee is valid at every strictly future point. -/
def boxToFuture (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp A.allFuture) :=
  ModalTemporalBoolean.necToFuture plusBoxCrossing A

/-- A boxed guarantee is valid at every strictly past point. -/
def boxToPast (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp A.allPast) :=
  ModalTemporalBoolean.necToPast plusBoxCrossing A

/-- Positive introspection for an opaque boxed guarantee: 4 at TM⁺'s `□`. -/
def boxIteration (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp A.box.box) :=
  plusBoxNecessity.four A

/-- Transitivity retains a universal future guarantee after advancing in time: temporal 4 at
TM⁺'s future direction. -/
def futureIteration (A : PlusFormula) :
    PlusDerivationTree fc [] (A.allFuture.imp A.allFuture.allFuture) :=
  plusFutureTense.four A

/-- The past mirror of future persistence. -/
def pastIteration (A : PlusFormula) :
    PlusDerivationTree fc [] (A.allPast.imp A.allPast.allPast) :=
  plusPastTense.four A

/-- Necessity implies stability at the present state: the inclusion in TM⁺'s stability
bundle. -/
def boxToStability (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp (.stab A)) :=
  plusStabilityBundle.fromBox A

end FormalSystem.PlusLanguage.ProofMode
