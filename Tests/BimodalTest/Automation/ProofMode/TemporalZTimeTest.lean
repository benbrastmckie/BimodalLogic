/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-! # One-step temporal rules and integer-time frame guards -/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.TemporalZTimeTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

-- Fold is Base-valid; forward unfolding retains the explicit integer-time gate and both joins.
example (g e : Formula) (hZ : FrameClass.ZTime ≤ fc) :
    [Formula.untl g e] ⊢[fc] Formula.untl g e := by
  lstart h
  luntil expand h as hEvent hContinue
  · luntil contract; lleft; lexact hEvent
  · luntil contract; lright; lexact hContinue

-- A false gate rejects atomically; a supplied fact remains usable after refusal.
example (provider : Γ ⊢[FrameClass.Dense] A.allFuture) :
    Γ ⊢[FrameClass.Dense] A.allFuture := by
  fail_if_success linduction future
  lexact provider

-- Invariance reuses the exact local frame certificate.
example (hZ : FrameClass.ZTime ≤ fc) :
    [A, A.imp A.next, (A.imp A.next).allFuture] ⊢[fc] A.allFuture := by
  lstart hInit hNow hFuture
  linvariant future
  · lexact hInit
  · lexact hNow
  · lexact hFuture

-- Integer-time expansion refuses a dense frame.
example : [Formula.untl A B] ⊢[FrameClass.Dense] Formula.untl A B := by
  lstart h
  fail_if_success luntil expand h as he hc
  lexact h

-- Use a local integer-time certificate and retain a strict H guarantee at the previous point.
example (hZ : FrameClass.ZTime ≤ fc) : [A.allPast] ⊢[fc] A.allPast.prev := by
  lstart hA
  lstep past using [] keeping [hA] as hA
  lexact hA

example : [(A.allFuture.imp A).allFuture, A.allFuture.someFuture] ⊢[FrameClass.ZTime]
    A.allFuture := by
  lstart hStep hBase
  linduction future
  · lexact hStep
  · lexact hBase

/-- error: integer-time reasoning requires FrameClass.ZTime ≤ FrameClass.Dense -/
#guard_msgs in
example : [Formula.untl A B] ⊢[FrameClass.Dense] Formula.untl A B := by
  lstart h
  luntil expand h as he hc

-- The gate's sibling guard: an integer-time rule invoked where the goal's frame class is still a
-- metavariable is refused before the gate parameter is ever created. The frame component of the
-- pair is deliberately left open -- assigning it is what would determine the frame class and
-- silence the guard -- so its own unsolved-goals report is pinned alongside.
/--
error: the frame class of the goal is undetermined
---
error: unsolved goals
case frame
fc : FrameClass
Γ : Context
A B C : Formula
⊢ FrameClass
-/
#guard_msgs in
example : (f : FrameClass) ×
    ([Formula.untl Formula.bot Formula.bot] ⊢[f] Formula.untl Formula.bot Formula.bot) := by
  refine ⟨?frame, ?proof⟩
  case proof =>
    lstart h
    luntil expand h as he hc

/-! ## Acceptance examples -/


example : [(A.imp B).next, A.next] ⊢[FrameClass.ZTime] B.next := by
  lstart hMap hA
  lstep future using [hMap, hA] as hMap hA
  lapply hMap
  lexact hA

example : [A, A.imp A.next, (A.imp A.next).allFuture] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart hInit hNow hFuture
  linvariant future
  · lexact hInit
  · lexact hNow
  · lexact hFuture

-- An exact local certificate discharges the frame premise: the body is the only goal.
example (fc : FrameClass) (hFrame : FrameClass.ZTime ≤ fc) : ⊢[fc] (A.imp A).next := by
  lstep future using []
  guard_target =ₛ ([] : Context) ⊢[fc] A.imp A
  lintro hA
  lexact hA

-- With no certificate in scope an abstract frame leaves the premise as a goal before the body.
example (fc : FrameClass) (hEq : fc = FrameClass.ZTime) : ⊢[fc] (A.imp A).next := by
  lstep future using []
  · guard_target =ₛ FrameClass.ZTime ≤ fc
    exact hEq.ge
  · guard_target =ₛ ([] : Context) ⊢[fc] A.imp A
    lintro hA
    lexact hA

example : [(A.imp B).prev, A.prev] ⊢[FrameClass.ZTime] B.prev := by
  lstart hMap hA
  lstep past using [hMap, hA] as hMap hA
  lapply hMap
  lexact hA

example : [A, A.imp A.prev, (A.imp A.prev).allPast] ⊢[FrameClass.ZTime] A.allPast := by
  lstart hInit hNow hPast
  linvariant past
  · lexact hInit
  · lexact hNow
  · lexact hPast

/-! ## Negative tests: the added diagnostic in `TemporalZTime.lean` -/

/-- error: induction requires the matching universal temporal goal -/
#guard_msgs in
example : [A] ⊢[FrameClass.ZTime] A := by
  lstart h
  linduction future

-- One added diagnostic in this module has no constructible trigger from user syntax, so it is
-- recorded here rather than pinned. It was established by compiled probe, not by reading:
--
-- * `TemporalZTime.lean`'s "backward induction does not prove the current conclusion". The
--   rule is applied to the goal's own `args[0]`, context and frame, so its type agrees with
--   the goal's by construction; a direction mismatch is caught one step earlier by
--   "induction requires the matching universal temporal goal" (measured: `linduction past` on a
--   `G`-headed goal reports that message, not this one).

/-! ## Since forms, the past direction, and the generalizing induction rule

The Since halves of contraction and expansion, the past direction of backward induction, and the
two `induction` tactics of the Until/Since family, in TM and in TM⁺.
-/

-- The Since mirror of the fold/unfold round trip at the top of this file.
example (g e : Formula) (hZ : FrameClass.ZTime ≤ fc) :
    [Formula.snce g e] ⊢[fc] Formula.snce g e := by
  lstart h
  lsince expand h as hEvent hContinue
  · lsince contract; lleft; lexact hEvent
  · lsince contract; lright; lexact hContinue

-- The past direction of backward induction (Z1), which previously appeared only in prose.
example : [(A.allPast.imp A).allPast, A.allPast.somePast] ⊢[FrameClass.ZTime] A.allPast := by
  lstart hStep hBase
  linduction past
  · lexact hStep
  · lexact hBase

-- `luntil induction`: the goal supplies `C`, the fact its guard and event, and the two
-- obligations left are the one-step premise now and its strict-`G` persistence.
example (g e : Formula) (hZ : FrameClass.ZTime ≤ fc) :
    [Formula.untl g e, (Formula.next (e.or (g.and C))).imp C,
      ((Formula.next (e.or (g.and C))).imp C).allFuture] ⊢[fc] C := by
  lstart hFact hNow hFuture
  luntil induction hFact
  · lexact hNow
  · lexact hFuture

-- `lsince induction`, the past mirror, with `Y` and strict `H`.
example (g e : Formula) (hZ : FrameClass.ZTime ≤ fc) :
    [Formula.snce g e, (Formula.prev (e.or (g.and C))).imp C,
      ((Formula.prev (e.or (g.and C))).imp C).allPast] ⊢[fc] C := by
  lstart hFact hNow hPast
  lsince induction hFact
  · lexact hNow
  · lexact hPast

-- Ordinary invariance is the instance `g := ⊤, e := ¬A, C := ¬A`, so `linvariant` and
-- `luntil induction` prove the same conclusion from the same three facts.
example : [A, A.imp A.next, (A.imp A.next).allFuture] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart hInit hNow hFuture
  linvariant future
  · lexact hInit
  · lexact hNow
  · lexact hFuture

-- Integer-time induction refuses a dense frame, atomically: the fact stays usable.
example : [Formula.untl A B] ⊢[FrameClass.Dense] Formula.untl A B := by
  lstart h
  fail_if_success luntil induction h
  lexact h

example : [Formula.snce A B] ⊢[FrameClass.Dense] Formula.snce A B := by
  lstart h
  fail_if_success lsince induction h
  lexact h

section Plus

open FormalSystem.PlusLanguage

variable {fcp : FrameClass} (P Q : PlusFormula)

/-! ### TM⁺

This file carried no TM⁺ coverage at all before. Both calculi reach the SAME generic rule, resolved
from the goal's own interface instance, so a TM⁺ copy of each integer-time tactic is what shows
TM⁺'s instance supplies the field that rule is projected from.
-/

-- TM⁺ invariance, which now transfers the recovered statement
-- `forwardInvariantOfInduction` rather than the direct rule.
example : PlusDerivationTree FrameClass.ZTime
    [P, P.imp P.next, (P.imp P.next).allFuture] P.allFuture := by
  lstart hInit hNow hFuture
  linvariant future
  · lexact hInit
  · lexact hNow
  · lexact hFuture

-- TM⁺ one-step expansion and contraction.
example (hZ : FrameClass.ZTime ≤ fcp) :
    PlusDerivationTree fcp [PlusFormula.untl P Q] (PlusFormula.untl P Q) := by
  lstart h
  luntil expand h as hEvent hContinue
  · luntil contract; lleft; lexact hEvent
  · luntil contract; lright; lexact hContinue

-- TM⁺ `luntil induction`.
example (R : PlusFormula) (hZ : FrameClass.ZTime ≤ fcp) :
    PlusDerivationTree fcp
      [PlusFormula.untl P Q, (PlusFormula.next (Q.or (P.and R))).imp R,
        ((PlusFormula.next (Q.or (P.and R))).imp R).allFuture] R := by
  lstart hFact hNow hFuture
  luntil induction hFact
  · lexact hNow
  · lexact hFuture

-- TM⁺ `lsince induction`.
example (R : PlusFormula) (hZ : FrameClass.ZTime ≤ fcp) :
    PlusDerivationTree fcp
      [PlusFormula.snce P Q, (PlusFormula.prev (Q.or (P.and R))).imp R,
        ((PlusFormula.prev (Q.or (P.and R))).imp R).allPast] R := by
  lstart hFact hNow hPast
  lsince induction hFact
  · lexact hNow
  · lexact hPast

end Plus

/-! ## Negative tests: the `luntil induction` / `lsince induction` diagnostic paths

`binaryInduction`'s own `throwError` is a defensive invariant check with no constructible
trigger: `C` is the goal's own formula and both premise metavariables are typed from it, so the
assembled rule's conclusion is the goal's type by construction. The fixtures below pin the two
PREDICTED EARLIER messages instead, so a green build is positive evidence that those two sites
fire first rather than mere absence of evidence about the defensive arm.
-/

-- `binaryArgs` fires first when the supplied fact is not an Until (Since) formula.
/-- error: induction expects an Until formula -/
#guard_msgs in
example : [A] ⊢[FrameClass.ZTime] B := by
  lstart h
  luntil induction h

/-- error: induction expects a Since formula -/
#guard_msgs in
example : [A] ⊢[FrameClass.ZTime] B := by
  lstart h
  lsince induction h

-- `integerTimeGate` fires first when the frame class cannot admit integer time.
/-- error: integer-time reasoning requires FrameClass.ZTime ≤ FrameClass.Dense -/
#guard_msgs in
example : [Formula.untl A B] ⊢[FrameClass.Dense] C := by
  lstart h
  luntil induction h

/-- error: integer-time reasoning requires FrameClass.ZTime ≤ FrameClass.Dense -/
#guard_msgs in
example : [Formula.snce A B] ⊢[FrameClass.Dense] C := by
  lstart h
  lsince induction h
end BimodalTest.Automation.ProofMode.TemporalZTimeTest
