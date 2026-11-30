/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.TemporalRTime

/-!
# TM⁺'s per-language real-time rule names

One line each, at `plusRTime`. Nothing here is a proof: the proofs are `RTime.gapRule`,
`RTime.continuityRule` and `RTime.separationRule` in `TemporalRTime.lean`, and the field-supply
policy that fixes TM⁺'s axiom profile is recorded at the bundle in `Instances/Plus.lean` — where
both gap principles and separation are NATIVE, TM⁺ carrying `prior_U_gap` and `sep` as
primitives.

The four substitution helpers this module used to carry — a fresh TM atom, two premise
projections and a binary transfer combinator — are gone with the transferred rules they served.
Each name below retains the source schema's own explicit `FrameClass.RTime ≤ fc` requirement, and
the two gap rules are the SAME generic declaration at the bundle's two directions. The purity
exception recorded in `TemporalRTime.lean`'s docstring carries over unchanged.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode (RTime plusRTime)

variable {fc : FrameClass} {Γ : PlusContext}

/-- CO as a contextual rule: the triangle step premise and a past-universal claim give the
future-universal claim. -/
def continuity (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hStep : PlusDerivationTree fc Γ (φ.allPast.imp φ.allPast.someFuture).always)
    (hPast : PlusDerivationTree fc Γ φ.allPast) :
    PlusDerivationTree fc Γ φ.allFuture :=
  RTime.continuityRule plusRTime hFrame Γ hStep hPast

/-- PU as a contextual rule: an unbounded `φ`-segment with a future gap has a definable upper
endpoint. -/
def priorUGap (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hUntil : PlusDerivationTree fc Γ (PlusFormula.untl φ PlusFormula.top))
    (hGap : PlusDerivationTree fc Γ φ.neg.someFuture) :
    PlusDerivationTree fc Γ
      (PlusFormula.untl φ (PlusFormula.or φ.neg (PlusFormula.kPlus φ.neg))) :=
  RTime.gapRule plusRTime.future hFrame Γ hUntil hGap

/-- The past mirror of PU as a contextual rule, over the reflected gap principle. -/
def priorSGapRule (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hSince : PlusDerivationTree fc Γ (PlusFormula.snce φ PlusFormula.top))
    (hGap : PlusDerivationTree fc Γ φ.neg.somePast) :
    PlusDerivationTree fc Γ
      (PlusFormula.snce φ (PlusFormula.or φ.neg (PlusFormula.kMinus φ.neg))) :=
  RTime.gapRule plusRTime.past hFrame Γ hSince hGap

/-- SEP as a contextual rule: a `K⁺`-claim with no last `φ`-point separates into `K⁺` and `K⁻`. -/
def separation (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hNow : PlusDerivationTree fc Γ φ.kPlus)
    (hNoLast : PlusDerivationTree fc Γ
      (PlusFormula.kPlus (PlusFormula.and φ (PlusFormula.untl φ.neg φ))).neg) :
    PlusDerivationTree fc Γ (PlusFormula.kPlus (PlusFormula.and φ.kPlus φ.kMinus)) :=
  RTime.separationRule plusRTime hFrame Γ hNow hNoLast

end FormalSystem.PlusLanguage.ProofMode
