/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.TemporalRTime

/-!
# Native TM⁺ temporal rules at the real-time frame class

Each rule transfers its TM counterpart under a substitution and reattaches the premises through
the native contextual lifting operation, so each retains the source rule's own explicit
`FrameClass.RTime ≤ fc` requirement. No TM⁺ principle is asserted that TM does not already
prove. The purity exception recorded in the TM module's docstring carries over unchanged.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass DerivationTree)

variable {fc : FrameClass} {Γ : PlusContext}

private def atom (n : Nat) : Formula := .atom (Atom.mkFresh "" n)

private def premiseL (A B : Formula) : DerivationTree fc [A, B] A :=
  .assumption _ _ (by simp)

private def premiseR (A B : Formula) : DerivationTree fc [A, B] B :=
  .assumption _ _ (by simp)

private def transferBinary {σ : Atom → PlusFormula} {A B C : Formula}
    (d : DerivationTree fc [A, B] C)
    (hA : PlusDerivationTree fc Γ (substPlus σ A))
    (hB : PlusDerivationTree fc Γ (substPlus σ B)) :
    PlusDerivationTree fc Γ (substPlus σ C) :=
  substContext (.ofTMSubst σ d)
    (consContextProofs hA (consContextProofs hB (nilContextProofs Γ)))

/-- CO as a contextual rule: the triangle step premise and a past-universal claim give the
future-universal claim. -/
def continuity (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hStep : PlusDerivationTree fc Γ (φ.allPast.imp φ.allPast.someFuture).always)
    (hPast : PlusDerivationTree fc Γ φ.allPast) :
    PlusDerivationTree fc Γ φ.allFuture :=
  transferBinary (σ := fun _ => φ)
    (FormalSystem.Theorems.ProofMode.continuity (φ := atom 0) hFrame
      (premiseL _ _) (premiseR _ _)) hStep hPast

/-- PU as a contextual rule: an unbounded `φ`-segment with a future gap has a definable upper
endpoint. -/
def priorUGap (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hUntil : PlusDerivationTree fc Γ (PlusFormula.untl φ PlusFormula.top))
    (hGap : PlusDerivationTree fc Γ φ.neg.someFuture) :
    PlusDerivationTree fc Γ
      (PlusFormula.untl φ (PlusFormula.or φ.neg (PlusFormula.kPlus φ.neg))) :=
  transferBinary (σ := fun _ => φ)
    (FormalSystem.Theorems.ProofMode.priorUGap (φ := atom 0) hFrame
      (premiseL _ _) (premiseR _ _)) hUntil hGap

/-- The past mirror of PU as a contextual rule, over the reflected gap principle. -/
def priorSGapRule (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hSince : PlusDerivationTree fc Γ (PlusFormula.snce φ PlusFormula.top))
    (hGap : PlusDerivationTree fc Γ φ.neg.somePast) :
    PlusDerivationTree fc Γ
      (PlusFormula.snce φ (PlusFormula.or φ.neg (PlusFormula.kMinus φ.neg))) :=
  transferBinary (σ := fun _ => φ)
    (FormalSystem.Theorems.ProofMode.priorSGapRule (φ := atom 0) hFrame
      (premiseL _ _) (premiseR _ _)) hSince hGap

/-- SEP as a contextual rule: a `K⁺`-claim with no last `φ`-point separates into `K⁺` and `K⁻`. -/
def separation (hFrame : FrameClass.RTime ≤ fc) {φ : PlusFormula}
    (hNow : PlusDerivationTree fc Γ φ.kPlus)
    (hNoLast : PlusDerivationTree fc Γ
      (PlusFormula.kPlus (PlusFormula.and φ (PlusFormula.untl φ.neg φ))).neg) :
    PlusDerivationTree fc Γ (PlusFormula.kPlus (PlusFormula.and φ.kPlus φ.kMinus)) :=
  transferBinary (σ := fun _ => φ)
    (FormalSystem.Theorems.ProofMode.separation (φ := atom 0) hFrame
      (premiseL _ _) (premiseR _ _)) hNow hNoLast

end FormalSystem.PlusLanguage.ProofMode
