/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.TemporalZTime

/-!
# TM⁺'s per-language discrete-time rule names

One line each, at `plusDiscreteFuture` and `plusDiscretePast`. Nothing here is a proof: every
proof is in `TemporalZTime.lean`, written once over a direction given as a parameter, and the
field-supply policy that fixes TM⁺'s axiom profile is recorded at the two bundles in
`Instances/Plus.lean`.

The six substitution helpers this module used to carry — a fresh TM atom, a three-way and a
two-way assignment, two premise projections and a binary transfer combinator — are gone with the
rules they served. A transferred rule needed them to read a TM proof at TM⁺ arguments; a rule
proved once over the interface needs only the bundle.

The future and the past name of each rule below are the SAME generic declaration at the two
bundles. That is what replaced the reflection-mirrored pair each one used to be, and it is why
this module no longer reflects anything: reflection does its remaining work per FIELD, inside
`plusDiscretePast`, not per rule.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode
  (Discrete Temporal plusUntil plusSince plusDiscreteFuture plusDiscretePast)

variable {fc : FrameClass} {Γ : PlusContext}

/-! ## One-step distribution, necessitation and scope introduction -/

/-- Next distributes over implication whenever its adjacent witnesses exist. -/
def nextK (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).next.imp (A.next.imp B.next)) :=
  Discrete.stepK plusDiscreteFuture A B

/-- Previous distributes over implication. -/
def prevK (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).prev.imp (A.prev.imp B.prev)) :=
  Discrete.stepK plusDiscretePast A B

/-- Necessitate a native theorem at a successor, with checked existence of the successor. -/
def nextNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : PlusFormula)
    (h : PlusDerivationTree fc [] A) : PlusDerivationTree fc [] A.next :=
  Discrete.stepNecessitation plusDiscreteFuture hFrame A h

/-- Necessitate a native theorem at a predecessor, with the same discrete-frame gate. -/
def prevNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : PlusFormula)
    (h : PlusDerivationTree fc [] A) : PlusDerivationTree fc [] A.prev :=
  Discrete.stepNecessitation plusDiscretePast hFrame A h

/-- Move exactly the selected body assumptions to the next point. -/
def generalizedNextK (hFrame : FrameClass.ZTime ≤ fc) (Γ : PlusContext) (A : PlusFormula)
    (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc (Γ.map PlusFormula.next) A.next :=
  Discrete.generalizedStepK plusDiscreteFuture hFrame Γ A h

/-- Move exactly the selected body assumptions to the previous point. -/
def generalizedPrevK (hFrame : FrameClass.ZTime ≤ fc) (Γ : PlusContext) (A : PlusFormula)
    (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc (Γ.map PlusFormula.prev) A.prev :=
  Discrete.generalizedStepK plusDiscretePast hFrame Γ A h

/-! ## Backward induction and adjacent-event monotonicity -/

/-- Apply discrete backward induction with the explicit frame requirement. -/
def futureBackwardInduction {φ : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : PlusDerivationTree fc Γ (φ.allFuture.imp φ).allFuture)
    (hEventually : PlusDerivationTree fc Γ φ.allFuture.someFuture) :
    PlusDerivationTree fc Γ φ.allFuture :=
  Discrete.backwardInduction plusDiscreteFuture hFrame Γ hStep hEventually

/-- The past mirror of discrete backward induction, with the same frame requirement. -/
def pastBackwardInduction {φ : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : PlusDerivationTree fc Γ (φ.allPast.imp φ).allPast)
    (hEventually : PlusDerivationTree fc Γ φ.allPast.somePast) :
    PlusDerivationTree fc Γ φ.allPast :=
  Discrete.backwardInduction plusDiscretePast hFrame Γ hStep hEventually

/-- Map a next event with a future-scoped implication; no successor is invented. -/
def nextConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allFuture)
    (hNext : PlusDerivationTree fc Γ φ.next) : PlusDerivationTree fc Γ ψ.next :=
  Temporal.strictEvent plusUntil hMap hNext

/-- Map a previous event with a past-scoped implication. -/
def prevConsequence {φ ψ : PlusFormula}
    (hMap : PlusDerivationTree fc Γ (φ.imp ψ).allPast)
    (hPrev : PlusDerivationTree fc Γ φ.prev) : PlusDerivationTree fc Γ ψ.prev :=
  Temporal.strictEvent plusSince hMap hPrev

/-! ## Ordinary invariance

Both invariance rules read `Discrete.invariantOfInduction`, so TM⁺ `linvariant` runs through the
generalizing induction rule at the rule layer, exactly as it did when the statement was
transferred from TM's own recovery.
-/

/-- Forward invariance over integer time, including the current one-step premise. -/
def forwardInvariantRule (A : PlusFormula) :
    PlusDerivationTree .ZTime []
      (A.imp ((A.imp A.next).imp ((A.imp A.next).allFuture.imp A.allFuture))) :=
  Discrete.invariantOfInduction plusDiscreteFuture plusDiscretePast le_rfl A

/-- Apply forward invariance with initialization, current step, and future step guarantees. -/
def forwardInvariant {Γ : PlusContext} {A : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : PlusDerivationTree fc Γ A) (hNow : PlusDerivationTree fc Γ (A.imp A.next))
    (hFuture : PlusDerivationTree fc Γ (A.imp A.next).allFuture) :
    PlusDerivationTree fc Γ A.allFuture :=
  Discrete.invariant plusDiscreteFuture plusDiscretePast hFrame Γ hInit hNow hFuture

/-- The past mirror of ordinary integer-time invariance. -/
def pastInvariantRule (hFrame : FrameClass.ZTime ≤ fc) (A : PlusFormula) :
    PlusDerivationTree fc []
      (A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast))) :=
  Discrete.invariantOfInduction plusDiscretePast plusDiscreteFuture hFrame A

/-- Apply past invariance with initialization and both required one-step guarantees. -/
def pastInvariant {Γ : PlusContext} {A : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : PlusDerivationTree fc Γ A) (hNow : PlusDerivationTree fc Γ (A.imp A.prev))
    (hPast : PlusDerivationTree fc Γ (A.imp A.prev).allPast) :
    PlusDerivationTree fc Γ A.allPast :=
  Discrete.invariant plusDiscretePast plusDiscreteFuture hFrame Γ hInit hNow hPast

/-! ## The generalizing Until/Since induction rule -/

/-- The generalizing Until induction rule at integer time. -/
def untilInductionRule (g e C : PlusFormula) :
    PlusDerivationTree FrameClass.ZTime []
      (((PlusFormula.next (e.or (g.and C))).imp C).imp
        (((PlusFormula.next (e.or (g.and C))).imp C).allFuture.imp
          ((PlusFormula.untl g e).imp C))) :=
  Discrete.inductionRule plusDiscreteFuture plusDiscretePast le_rfl g e C

/-- The Since mirror of the generalizing induction rule. -/
def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : PlusFormula) :
    PlusDerivationTree fc []
      (((PlusFormula.prev (e.or (g.and C))).imp C).imp
        (((PlusFormula.prev (e.or (g.and C))).imp C).allPast.imp
          ((PlusFormula.snce g e).imp C))) :=
  Discrete.inductionRule plusDiscretePast plusDiscreteFuture hFrame g e C

/-- Apply Until induction while retaining all current and persistent assumptions. -/
def untilInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.untl g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.next (e.or (g.and C))).imp C))
    (hFuture : PlusDerivationTree fc Γ
      ((PlusFormula.next (e.or (g.and C))).imp C).allFuture) :
    PlusDerivationTree fc Γ C :=
  Discrete.induction plusDiscreteFuture plusDiscretePast hFrame Γ hFact hNow hFuture

/-- Apply Since induction while retaining all current and persistent assumptions. -/
def sinceInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.snce g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.prev (e.or (g.and C))).imp C))
    (hPast : PlusDerivationTree fc Γ
      ((PlusFormula.prev (e.or (g.and C))).imp C).allPast) :
    PlusDerivationTree fc Γ C :=
  Discrete.induction plusDiscretePast plusDiscreteFuture hFrame Γ hFact hNow hPast

/-! ## Contraction and expansion

The four closed schemata are now the two bundles' own `contract` and `expand` fields, read here
under the names the rest of the TM⁺ tree already uses. Contraction holds at every frame class;
expansion carries the certificate. That gating split is recorded in `DiscreteStep`'s field types
rather than restated per rule.
-/

/-- `X e ∨ X(g ∧ U g e) → U g e`, at every frame class. -/
def untilContractRule (guard event : PlusFormula) :
    PlusDerivationTree fc [] (((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event)))).imp (.untl guard event)) :=
  plusDiscreteFuture.contract guard event

/-- `Y e ∨ Y(g ∧ S g e) → S g e`, at every frame class. -/
def sinceContractRule (guard event : PlusFormula) :
    PlusDerivationTree fc [] (((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event)))).imp (.snce guard event)) :=
  plusDiscretePast.contract guard event

/-- `U g e → X e ∨ X(g ∧ U g e)`, requiring integer time. -/
def untilExpandRule (hFrame : FrameClass.ZTime ≤ fc) (guard event : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.untl guard event).imp ((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event))))) :=
  plusDiscreteFuture.expand hFrame guard event

/-- `S g e → Y e ∨ Y(g ∧ S g e)`, requiring integer time. -/
def sinceExpandRule (hFrame : FrameClass.ZTime ≤ fc) (guard event : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.snce guard event).imp ((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event))))) :=
  plusDiscretePast.expand hFrame guard event

/-- Reduce an Until goal to its one-step disjunction, at every frame class. -/
def untilContract {guard event : PlusFormula}
    (h : PlusDerivationTree fc Γ ((PlusFormula.next event).or
      (PlusFormula.next (guard.and (.untl guard event))))) :
    PlusDerivationTree fc Γ (.untl guard event) :=
  Discrete.contractRule plusDiscreteFuture Γ h

/-- Reduce a Since goal to its one-step disjunction, at every frame class. -/
def sinceContract {guard event : PlusFormula}
    (h : PlusDerivationTree fc Γ ((PlusFormula.prev event).or
      (PlusFormula.prev (guard.and (.snce guard event))))) :
    PlusDerivationTree fc Γ (.snce guard event) :=
  Discrete.contractRule plusDiscretePast Γ h

/-- Expand an Until fact one step on integer time, keeping `X` in both branches. -/
def untilExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : PlusFormula}
    (h : PlusDerivationTree fc Γ (.untl guard event))
    (hEvent : PlusDerivationTree fc (PlusFormula.next event :: Γ) C)
    (hContinue : PlusDerivationTree fc
      (PlusFormula.next (guard.and (.untl guard event)) :: Γ) C) :
    PlusDerivationTree fc Γ C :=
  Discrete.expandCases plusDiscreteFuture hFrame Γ h hEvent hContinue

/-- Expand a Since fact one step on integer time, keeping `Y` in both branches. -/
def sinceExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : PlusFormula}
    (h : PlusDerivationTree fc Γ (.snce guard event))
    (hEvent : PlusDerivationTree fc (PlusFormula.prev event :: Γ) C)
    (hContinue : PlusDerivationTree fc
      (PlusFormula.prev (guard.and (.snce guard event)) :: Γ) C) :
    PlusDerivationTree fc Γ C :=
  Discrete.expandCases plusDiscretePast hFrame Γ h hEvent hContinue

/-! ## Adjacent-point persistence -/

/-- Move a persistent fact under an existing next witness; no successor is asserted. -/
def nextOfAllFuture {φ ψ : PlusFormula} (hφ : PlusDerivationTree fc Γ φ.allFuture)
    (hNext : PlusDerivationTree fc Γ ψ.next) : PlusDerivationTree fc Γ φ.next :=
  Discrete.stepOfAll plusDiscreteFuture Γ hφ hNext

/-- Move a persistent past fact under an existing previous witness. -/
def prevOfAllPast {φ ψ : PlusFormula} (hφ : PlusDerivationTree fc Γ φ.allPast)
    (hPrev : PlusDerivationTree fc Γ ψ.prev) : PlusDerivationTree fc Γ φ.prev :=
  Discrete.stepOfAll plusDiscretePast Γ hφ hPrev

/-- TM⁺ `G P` yields `X(G P)` on integer time, for arbitrary TM⁺ `P`. -/
def nextKeep (hFrame : FrameClass.ZTime ≤ fc) {P : PlusFormula}
    (h : PlusDerivationTree fc Γ P.allFuture) : PlusDerivationTree fc Γ P.allFuture.next :=
  Discrete.stepKeep plusDiscreteFuture hFrame Γ h

/-- TM⁺ `H P` yields `Y(H P)` on integer time, for arbitrary TM⁺ `P`. -/
def prevKeep (hFrame : FrameClass.ZTime ≤ fc) {P : PlusFormula}
    (h : PlusDerivationTree fc Γ P.allPast) : PlusDerivationTree fc Γ P.allPast.prev :=
  Discrete.stepKeep plusDiscretePast hFrame Γ h

end FormalSystem.PlusLanguage.ProofMode
