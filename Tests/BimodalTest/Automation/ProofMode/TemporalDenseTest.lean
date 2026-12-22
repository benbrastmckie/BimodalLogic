/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-! # Dense density rules and the dense frame guard -/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.TemporalDenseTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

/-! ## TM

Four shapes per direction: a concrete decided tag, an abstract tag with an exact local
certificate, an abstract tag with none, and a refusal on an incompatible concrete tag.
-/

-- A concrete `FrameClass.Dense` goal decides its own gate.
example : [A.allFuture.allFuture] ⊢[FrameClass.Dense] A.allFuture := by
  lstart h
  ldense future
  lexact h

-- `Dense ≤ RTime` holds by `decide`, so the Dense rule is available at a concrete real-time goal.
example : [A.allFuture.allFuture] ⊢[FrameClass.RTime] A.allFuture := by
  lstart h
  ldense future
  lexact h

-- The past mirror at a concrete dense goal.
example : [A.allPast.allPast] ⊢[FrameClass.Dense] A.allPast := by
  lstart h
  ldense past
  lexact h

-- An exact local certificate discharges the gate: the premise is the only goal left.
example (hD : FrameClass.Dense ≤ fc) : [A.allFuture.allFuture] ⊢[fc] A.allFuture := by
  lstart h
  ldense future
  guard_target =ₛ [A.allFuture.allFuture] ⊢[fc] A.allFuture.allFuture
  lexact h

-- The past mirror with an exact local certificate.
example (hD : FrameClass.Dense ≤ fc) : [A.allPast.allPast] ⊢[fc] A.allPast := by
  lstart h
  ldense past
  lexact h

-- With no certificate in scope the gate surfaces as an ordinary Lean goal, ahead of the premise.
example (hEq : fc = FrameClass.Dense) : [A.allFuture.allFuture] ⊢[fc] A.allFuture := by
  lstart h
  ldense future
  · guard_target =ₛ FrameClass.Dense ≤ fc
    exact hEq.ge
  · lexact h

-- The past mirror with no certificate in scope.
example (hEq : fc = FrameClass.Dense) : [A.allPast.allPast] ⊢[fc] A.allPast := by
  lstart h
  ldense past
  · guard_target =ₛ FrameClass.Dense ≤ fc
    exact hEq.ge
  · lexact h

-- `Dense ≤ ZTime` is refuted by `decide`, so the tactic refuses atomically and the supplied fact
-- stays usable after the refusal.
example : [A.allFuture] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart h
  fail_if_success ldense future
  lexact h

-- The same refusal pinned by message.
/-- error: dense reasoning requires FrameClass.Dense ≤ FrameClass.ZTime -/
#guard_msgs in
example : [A.allFuture.allFuture] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart h
  ldense future

-- The past mirror's refusal on the same incompatible tag.
/-- error: dense reasoning requires FrameClass.Dense ≤ FrameClass.ZTime -/
#guard_msgs in
example : [A.allPast.allPast] ⊢[FrameClass.ZTime] A.allPast := by
  lstart h
  ldense past

/-! ## TM⁺

Both calculi reach the SAME generic rule, resolved from the goal's own interface instance, so a
TM⁺ copy of each shape is what shows TM⁺'s instance supplies the bundle that rule is projected
from.
-/

open FormalSystem.PlusLanguage

variable {fcp : FrameClass} (P Q : PlusFormula)

-- TM⁺ at a concrete dense goal.
example : PlusDerivationTree FrameClass.Dense [P.allFuture.allFuture] P.allFuture := by
  lstart h
  ldense future
  lexact h

-- TM⁺ past mirror at a concrete dense goal.
example : PlusDerivationTree FrameClass.Dense [P.allPast.allPast] P.allPast := by
  lstart h
  ldense past
  lexact h

-- TM⁺ with an exact local certificate at an abstract frame class.
example (hD : FrameClass.Dense ≤ fcp) :
    PlusDerivationTree fcp [P.allFuture.allFuture] P.allFuture := by
  lstart h
  ldense future
  lexact h

-- TM⁺ past mirror with an exact local certificate.
example (hD : FrameClass.Dense ≤ fcp) :
    PlusDerivationTree fcp [P.allPast.allPast] P.allPast := by
  lstart h
  ldense past
  lexact h

-- TM⁺ with no certificate in scope: the gate is an ordinary goal.
example (hEq : fcp = FrameClass.Dense) :
    PlusDerivationTree fcp [P.allFuture.allFuture] P.allFuture := by
  lstart h
  ldense future
  · guard_target =ₛ FrameClass.Dense ≤ fcp
    exact hEq.ge
  · lexact h

-- TM⁺ past mirror with no certificate in scope.
example (hEq : fcp = FrameClass.Dense) :
    PlusDerivationTree fcp [P.allPast.allPast] P.allPast := by
  lstart h
  ldense past
  · guard_target =ₛ FrameClass.Dense ≤ fcp
    exact hEq.ge
  · lexact h

-- TM⁺ refusal on the incompatible concrete tag.
/-- error: dense reasoning requires FrameClass.Dense ≤ FrameClass.ZTime -/
#guard_msgs in
example : PlusDerivationTree FrameClass.ZTime [P.allFuture.allFuture] P.allFuture := by
  lstart h
  ldense future

end BimodalTest.Automation.ProofMode.TemporalDenseTest
