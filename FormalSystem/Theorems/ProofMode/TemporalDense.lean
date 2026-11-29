/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.LinearityDerived
import FormalSystem.ProofSystem.DerivedAxioms

/-!
# Temporal rules at the dense frame class

Every rule in this module carries an explicit `FrameClass.Dense ≤ fc` hypothesis, so the frame
class is a suffix on the temporal family name. The hypothesis is the one DN
(`LinearityDerived.density`) itself requires; no rule here is available at a frame class that
does not dominate `FrameClass.Dense`.

This module is pure in the architecture's sense: neither conclusion names a Boolean-family
connective. `G G φ` gives `G φ`, and its past mirror `H H φ` gives `H φ`. The mirror's own
implication schema has no consumer outside this module and is kept `private`; it is derived from
DN by native time reflection rather than restated as a second axiomatic principle.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.Combinators

variable {fc : FrameClass} {Γ : Context}

/-- DN as a contextual rule: a doubly future-universal claim is already future-universal. -/
def denseAllFuture (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allFuture.allFuture) : Γ ⊢[fc] φ.allFuture :=
  ctxMp (thmIn (LinearityDerived.density hFrame φ)) h

/-- The past mirror of DN as a closed schema, by native time reflection of DN itself. -/
private def densityPast (hFrame : FrameClass.Dense ≤ fc) (φ : Formula) :
    ⊢[fc] φ.allPast.allPast.imp φ.allPast :=
  DerivedAxioms.ofReflect (LinearityDerived.density hFrame φ.reflectTime)
    (by simp [Formula.reflectTime, Formula.allFuture, Formula.allPast, Formula.neg,
      Formula.reflect_time_involution])

/-- The past mirror of DN as a contextual rule: `H H φ` gives `H φ`. -/
def denseAllPast (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allPast.allPast) : Γ ⊢[fc] φ.allPast :=
  ctxMp (thmIn (densityPast hFrame φ)) h

end FormalSystem.Theorems.ProofMode
