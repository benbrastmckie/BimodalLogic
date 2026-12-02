/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-! # Real-time continuity, gap and separation rules, and the real-time frame guard -/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.TemporalRTimeTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

/-! ## TM

Four shapes per tactic: a concrete decided tag, an abstract tag with an exact local certificate,
an abstract tag with none, and a refusal on an incompatible concrete tag.
-/

-- CO at a concrete `FrameClass.RTime` goal.
example : [(A.allPast.imp A.allPast.someFuture).always, A.allPast] ⊢[FrameClass.RTime]
    A.allFuture := by
  lstart hStep hPast
  lcontinuity
  · lexact hStep
  · lexact hPast

-- PU at a concrete real-time goal.
example : [Formula.untl A Formula.top, A.neg.someFuture] ⊢[FrameClass.RTime]
    Formula.untl A (Formula.or A.neg (Formula.kPlus A.neg)) := by
  lstart hUntil hGap
  luntil gap
  · lexact hUntil
  · lexact hGap

-- The past mirror of PU at a concrete real-time goal.
example : [Formula.snce A Formula.top, A.neg.somePast] ⊢[FrameClass.RTime]
    Formula.snce A (Formula.or A.neg (Formula.kMinus A.neg)) := by
  lstart hSince hGap
  lsince gap
  · lexact hSince
  · lexact hGap

-- SEP at a concrete real-time goal.
example : [A.kPlus, (Formula.kPlus (Formula.and A (Formula.untl A.neg A))).neg]
    ⊢[FrameClass.RTime] Formula.kPlus (Formula.and A.kPlus A.kMinus) := by
  lstart hNow hNoLast
  lseparate
  · lexact hNow
  · lexact hNoLast

-- An exact local certificate discharges each gate: only the rule's own premises remain.
example (hR : FrameClass.RTime ≤ fc) :
    [(A.allPast.imp A.allPast.someFuture).always, A.allPast] ⊢[fc] A.allFuture := by
  lstart hStep hPast
  lcontinuity
  · guard_target =ₛ [(A.allPast.imp A.allPast.someFuture).always, A.allPast] ⊢[fc]
      (A.allPast.imp A.allPast.someFuture).always
    lexact hStep
  · lexact hPast

example (hR : FrameClass.RTime ≤ fc) :
    [Formula.untl A Formula.top, A.neg.someFuture] ⊢[fc]
      Formula.untl A (Formula.or A.neg (Formula.kPlus A.neg)) := by
  lstart hUntil hGap
  luntil gap
  · lexact hUntil
  · lexact hGap

example (hR : FrameClass.RTime ≤ fc) :
    [Formula.snce A Formula.top, A.neg.somePast] ⊢[fc]
      Formula.snce A (Formula.or A.neg (Formula.kMinus A.neg)) := by
  lstart hSince hGap
  lsince gap
  · lexact hSince
  · lexact hGap

example (hR : FrameClass.RTime ≤ fc) :
    [A.kPlus, (Formula.kPlus (Formula.and A (Formula.untl A.neg A))).neg] ⊢[fc]
      Formula.kPlus (Formula.and A.kPlus A.kMinus) := by
  lstart hNow hNoLast
  lseparate
  · lexact hNow
  · lexact hNoLast

-- With no certificate in scope the gate surfaces as an ordinary Lean goal, ahead of the premises.
example (hEq : fc = FrameClass.RTime) :
    [(A.allPast.imp A.allPast.someFuture).always, A.allPast] ⊢[fc] A.allFuture := by
  lstart hStep hPast
  lcontinuity
  · guard_target =ₛ FrameClass.RTime ≤ fc
    exact hEq.ge
  · lexact hStep
  · lexact hPast

example (hEq : fc = FrameClass.RTime) :
    [Formula.untl A Formula.top, A.neg.someFuture] ⊢[fc]
      Formula.untl A (Formula.or A.neg (Formula.kPlus A.neg)) := by
  lstart hUntil hGap
  luntil gap
  · guard_target =ₛ FrameClass.RTime ≤ fc
    exact hEq.ge
  · lexact hUntil
  · lexact hGap

example (hEq : fc = FrameClass.RTime) :
    [Formula.snce A Formula.top, A.neg.somePast] ⊢[fc]
      Formula.snce A (Formula.or A.neg (Formula.kMinus A.neg)) := by
  lstart hSince hGap
  lsince gap
  · guard_target =ₛ FrameClass.RTime ≤ fc
    exact hEq.ge
  · lexact hSince
  · lexact hGap

example (hEq : fc = FrameClass.RTime) :
    [A.kPlus, (Formula.kPlus (Formula.and A (Formula.untl A.neg A))).neg] ⊢[fc]
      Formula.kPlus (Formula.and A.kPlus A.kMinus) := by
  lstart hNow hNoLast
  lseparate
  · guard_target =ₛ FrameClass.RTime ≤ fc
    exact hEq.ge
  · lexact hNow
  · lexact hNoLast

-- `RTime ≤ ZTime` is refuted by `decide`, so the tactic refuses atomically and a supplied fact
-- stays usable after the refusal. `RTime ≤ Dense` is refuted too, and is used below as a second
-- refusing concrete tag.
example : [A.allFuture] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart h
  fail_if_success lcontinuity
  lexact h

/-- error: real-time reasoning requires FrameClass.RTime ≤ FrameClass.ZTime -/
#guard_msgs in
example : [A.allPast] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart hPast
  lcontinuity

/-- error: real-time reasoning requires FrameClass.RTime ≤ FrameClass.Dense -/
#guard_msgs in
example : [Formula.untl A Formula.top] ⊢[FrameClass.Dense]
    Formula.untl A (Formula.or A.neg (Formula.kPlus A.neg)) := by
  lstart hUntil
  luntil gap

/-- error: real-time reasoning requires FrameClass.RTime ≤ FrameClass.ZTime -/
#guard_msgs in
example : [Formula.snce A Formula.top] ⊢[FrameClass.ZTime]
    Formula.snce A (Formula.or A.neg (Formula.kMinus A.neg)) := by
  lstart hSince
  lsince gap

/-- error: real-time reasoning requires FrameClass.RTime ≤ FrameClass.Dense -/
#guard_msgs in
example : [A.kPlus] ⊢[FrameClass.Dense] Formula.kPlus (Formula.and A.kPlus A.kMinus) := by
  lstart hNow
  lseparate

/-! ## TM⁺

Both calculi reach the SAME generic rule, resolved from the goal's own interface instance, so a
TM⁺ copy of each shape is what shows TM⁺'s instance supplies the bundle that rule is projected
from.
-/

open FormalSystem.PlusLanguage

variable {fcp : FrameClass} (P Q : PlusFormula)

-- TM⁺ CO at a concrete real-time goal.
example : PlusDerivationTree FrameClass.RTime
    [(P.allPast.imp P.allPast.someFuture).always, P.allPast] P.allFuture := by
  lstart hStep hPast
  lcontinuity
  · lexact hStep
  · lexact hPast

-- TM⁺ PU and its past mirror at a concrete real-time goal.
example : PlusDerivationTree FrameClass.RTime
    [PlusFormula.untl P PlusFormula.top, P.neg.someFuture]
    (PlusFormula.untl P (PlusFormula.or P.neg (PlusFormula.kPlus P.neg))) := by
  lstart hUntil hGap
  luntil gap
  · lexact hUntil
  · lexact hGap

example : PlusDerivationTree FrameClass.RTime
    [PlusFormula.snce P PlusFormula.top, P.neg.somePast]
    (PlusFormula.snce P (PlusFormula.or P.neg (PlusFormula.kMinus P.neg))) := by
  lstart hSince hGap
  lsince gap
  · lexact hSince
  · lexact hGap

-- TM⁺ SEP at a concrete real-time goal.
example : PlusDerivationTree FrameClass.RTime
    [P.kPlus, (PlusFormula.kPlus (PlusFormula.and P (PlusFormula.untl P.neg P))).neg]
    (PlusFormula.kPlus (PlusFormula.and P.kPlus P.kMinus)) := by
  lstart hNow hNoLast
  lseparate
  · lexact hNow
  · lexact hNoLast

-- TM⁺ with an exact local certificate at an abstract frame class.
example (hR : FrameClass.RTime ≤ fcp) : PlusDerivationTree fcp
    [(P.allPast.imp P.allPast.someFuture).always, P.allPast] P.allFuture := by
  lstart hStep hPast
  lcontinuity
  · lexact hStep
  · lexact hPast

example (hR : FrameClass.RTime ≤ fcp) : PlusDerivationTree fcp
    [PlusFormula.untl P PlusFormula.top, P.neg.someFuture]
    (PlusFormula.untl P (PlusFormula.or P.neg (PlusFormula.kPlus P.neg))) := by
  lstart hUntil hGap
  luntil gap
  · lexact hUntil
  · lexact hGap

example (hR : FrameClass.RTime ≤ fcp) : PlusDerivationTree fcp
    [PlusFormula.snce P PlusFormula.top, P.neg.somePast]
    (PlusFormula.snce P (PlusFormula.or P.neg (PlusFormula.kMinus P.neg))) := by
  lstart hSince hGap
  lsince gap
  · lexact hSince
  · lexact hGap

example (hR : FrameClass.RTime ≤ fcp) : PlusDerivationTree fcp
    [P.kPlus, (PlusFormula.kPlus (PlusFormula.and P (PlusFormula.untl P.neg P))).neg]
    (PlusFormula.kPlus (PlusFormula.and P.kPlus P.kMinus)) := by
  lstart hNow hNoLast
  lseparate
  · lexact hNow
  · lexact hNoLast

-- TM⁺ with no certificate in scope: the gate is an ordinary goal.
example (hEq : fcp = FrameClass.RTime) : PlusDerivationTree fcp
    [(P.allPast.imp P.allPast.someFuture).always, P.allPast] P.allFuture := by
  lstart hStep hPast
  lcontinuity
  · guard_target =ₛ FrameClass.RTime ≤ fcp
    exact hEq.ge
  · lexact hStep
  · lexact hPast

example (hEq : fcp = FrameClass.RTime) : PlusDerivationTree fcp
    [PlusFormula.untl P PlusFormula.top, P.neg.someFuture]
    (PlusFormula.untl P (PlusFormula.or P.neg (PlusFormula.kPlus P.neg))) := by
  lstart hUntil hGap
  luntil gap
  · guard_target =ₛ FrameClass.RTime ≤ fcp
    exact hEq.ge
  · lexact hUntil
  · lexact hGap

example (hEq : fcp = FrameClass.RTime) : PlusDerivationTree fcp
    [PlusFormula.snce P PlusFormula.top, P.neg.somePast]
    (PlusFormula.snce P (PlusFormula.or P.neg (PlusFormula.kMinus P.neg))) := by
  lstart hSince hGap
  lsince gap
  · guard_target =ₛ FrameClass.RTime ≤ fcp
    exact hEq.ge
  · lexact hSince
  · lexact hGap

example (hEq : fcp = FrameClass.RTime) : PlusDerivationTree fcp
    [P.kPlus, (PlusFormula.kPlus (PlusFormula.and P (PlusFormula.untl P.neg P))).neg]
    (PlusFormula.kPlus (PlusFormula.and P.kPlus P.kMinus)) := by
  lstart hNow hNoLast
  lseparate
  · guard_target =ₛ FrameClass.RTime ≤ fcp
    exact hEq.ge
  · lexact hNow
  · lexact hNoLast

-- TM⁺ refusals on the incompatible concrete tags.
/-- error: real-time reasoning requires FrameClass.RTime ≤ FrameClass.ZTime -/
#guard_msgs in
example : PlusDerivationTree FrameClass.ZTime [P.allPast] P.allFuture := by
  lstart hPast
  lcontinuity

/-- error: real-time reasoning requires FrameClass.RTime ≤ FrameClass.Dense -/
#guard_msgs in
example : PlusDerivationTree FrameClass.Dense [P.kPlus]
    (PlusFormula.kPlus (PlusFormula.and P.kPlus P.kMinus)) := by
  lstart hNow
  lseparate

end BimodalTest.Automation.ProofMode.TemporalRTimeTest
