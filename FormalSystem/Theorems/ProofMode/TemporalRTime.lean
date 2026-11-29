/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.DedekindDerived
import FormalSystem.ProofSystem.DerivedAxioms

/-!
# Temporal rules at the real-time frame class

Every rule in this module carries an explicit `FrameClass.RTime ≤ fc` hypothesis, so the frame
class is a suffix on the temporal family name. `continuity` is CO
(`DedekindDerived.coDerived`); `priorUGap` and `priorSGapRule` are the Reynolds gap principles PU
(`Axiom.prior_U_gap`) and its past mirror (`DerivedAxioms.priorSGap`); `separation` is SEP
(`Axiom.sep`). PU and SEP are Reynolds 1992, printed p.168.

**Purity exception, stated rather than hidden.** `priorUGap`'s conclusion names `or` and `neg`,
and `separation`'s names `and`, so a conclusion-keyed reading of the architecture's purity rule
would push both into a Temporal-Boolean interaction module. They are filed here instead because
the architecture's frame-class table files PU and SEP at `TemporalRTime`: the Boolean connectives
are internal to the source axioms' own statements, not an interaction this module introduces.
`scripts/check-module-invariants.sh` C38 names exactly `ModalTemporalBoolean.lean` and
`PlusModalTemporalBoolean.lean` in its scope; it does not reach this file and must not be widened
to it.

**Two naming warnings carried from the source docstrings.** `Axiom.prior_U_gap` is *not*
`Axiom.prior_UZ`, which is the integer well-ordering Prior axiom at `FrameClass.ZTime`; and
`Formula.kPlus` is *not* `kplusFormula`.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.Combinators

variable {fc : FrameClass} {Γ : Context}

/-- CO as a contextual rule: the triangle step premise and a past-universal claim give the
future-universal claim. -/
def continuity (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hStep : Γ ⊢[fc] (φ.allPast.imp φ.allPast.someFuture).always)
    (hPast : Γ ⊢[fc] φ.allPast) : Γ ⊢[fc] φ.allFuture :=
  ctxMp (ctxMp (thmIn (DedekindDerived.coDerived hFrame φ)) hStep) hPast

/-- PU as a contextual rule: an unbounded `φ`-segment with a future gap has a definable upper
endpoint. -/
def priorUGap (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hUntil : Γ ⊢[fc] Formula.untl φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.someFuture) :
    Γ ⊢[fc] Formula.untl φ (Formula.or φ.neg (Formula.kPlus φ.neg)) :=
  ctxMp (thmIn (DerivationTree.axiom [] _ (Axiom.prior_U_gap φ) hFrame)) (andIntro hUntil hGap)

/-- The past mirror of PU as a contextual rule, over the reflected gap principle. -/
def priorSGapRule (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hSince : Γ ⊢[fc] Formula.snce φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.somePast) :
    Γ ⊢[fc] Formula.snce φ (Formula.or φ.neg (Formula.kMinus φ.neg)) :=
  ctxMp (thmIn (DerivedAxioms.priorSGap hFrame φ)) (andIntro hSince hGap)

/-- SEP as a contextual rule: a `K⁺`-claim with no last `φ`-point separates into `K⁺` and `K⁻`. -/
def separation (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hNow : Γ ⊢[fc] φ.kPlus)
    (hNoLast : Γ ⊢[fc] (Formula.kPlus (Formula.and φ (Formula.untl φ.neg φ))).neg) :
    Γ ⊢[fc] Formula.kPlus (Formula.and φ.kPlus φ.kMinus) :=
  ctxMp (thmIn (DerivationTree.axiom [] _ (Axiom.sep φ) hFrame)) (andIntro hNow hNoLast)

end FormalSystem.Theorems.ProofMode
