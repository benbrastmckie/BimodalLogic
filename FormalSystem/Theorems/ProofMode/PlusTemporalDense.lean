/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.TemporalDense

/-!
# TM⁺'s per-language dense-frame rule names

One line each, at `plusDenseFuture` and `plusDensePast`. Nothing here is a proof: the one proof
is `Dense.allCollapse` in `TemporalDense.lean`, written once over a direction given as a
parameter, and the field-supply policy that fixes TM⁺'s axiom profile is recorded at the two
bundles in `Instances/Plus.lean`.

The three substitution helpers this module used to carry — a fresh TM atom, a premise projection
and a unary transfer combinator — are gone with the transferred rules they served. Both names
below are the SAME generic declaration at the two bundles, so each retains the source schema's
own explicit `FrameClass.Dense ≤ fc` requirement, and neither conclusion names a Boolean-family
connective.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode (plusDenseFuture plusDensePast)
open FormalSystem.Theorems.ProofMode.Dense (allCollapse)

variable {fc : FrameClass} {Γ : PlusContext}

/-- DN as a contextual rule: a doubly future-universal claim is already future-universal. -/
def denseAllFuture (hFrame : FrameClass.Dense ≤ fc) {φ : PlusFormula}
    (h : PlusDerivationTree fc Γ φ.allFuture.allFuture) :
    PlusDerivationTree fc Γ φ.allFuture :=
  allCollapse plusDenseFuture hFrame Γ h

/-- The past mirror of DN as a contextual rule: `H H φ` gives `H φ`. -/
def denseAllPast (hFrame : FrameClass.Dense ≤ fc) {φ : PlusFormula}
    (h : PlusDerivationTree fc Γ φ.allPast.allPast) :
    PlusDerivationTree fc Γ φ.allPast :=
  allCollapse plusDensePast hFrame Γ h

end FormalSystem.PlusLanguage.ProofMode
