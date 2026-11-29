/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.TemporalDense

/-!
# Native TM⁺ temporal rules at the dense frame class

Both rules transfer their TM counterpart under a substitution and reattach the premise through
the native contextual lifting operation, so each retains the source rule's own explicit
`FrameClass.Dense ≤ fc` requirement. No TM⁺ principle is asserted that TM does not already
prove, and neither conclusion names a Boolean-family connective.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass DerivationTree)

variable {fc : FrameClass} {Γ : PlusContext}

private def atom (n : Nat) : Formula := .atom (Atom.mkFresh "" n)

private def premise (A : Formula) : DerivationTree fc [A] A :=
  .assumption _ _ (by simp)

private def transferUnary {σ : Atom → PlusFormula} {A C : Formula}
    (d : DerivationTree fc [A] C) (hA : PlusDerivationTree fc Γ (substPlus σ A)) :
    PlusDerivationTree fc Γ (substPlus σ C) :=
  substContext (.ofTMSubst σ d) (consContextProofs hA (nilContextProofs Γ))

/-- DN as a contextual rule: a doubly future-universal claim is already future-universal. -/
def denseAllFuture (hFrame : FrameClass.Dense ≤ fc) {φ : PlusFormula}
    (h : PlusDerivationTree fc Γ φ.allFuture.allFuture) :
    PlusDerivationTree fc Γ φ.allFuture :=
  transferUnary (σ := fun _ => φ)
    (FormalSystem.Theorems.ProofMode.denseAllFuture (φ := atom 0) hFrame (premise _)) h

/-- The past mirror of DN as a contextual rule: `H H φ` gives `H φ`. -/
def denseAllPast (hFrame : FrameClass.Dense ≤ fc) {φ : PlusFormula}
    (h : PlusDerivationTree fc Γ φ.allPast.allPast) :
    PlusDerivationTree fc Γ φ.allPast :=
  transferUnary (σ := fun _ => φ)
    (FormalSystem.Theorems.ProofMode.denseAllPast (φ := atom 0) hFrame (premise _)) h

end FormalSystem.PlusLanguage.ProofMode
