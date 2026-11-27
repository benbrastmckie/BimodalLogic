/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-! # Modal scope acceptance examples and scope diagnostics -/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.ModalTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

/-! ## Acceptance examples -/

example : [(A.imp B).box, A.box] ⊢ B.box := by
  lstart hAB hA
  lmodal_intro necessity using [hAB, hA] as hAB hA
  lapply hAB
  lexact hA

-- □ facts travel to an alternative; current facts cannot leak into it.
example : [A.box, A.diamond, A] ⊢ (A.and A).diamond := by
  lstart hBox hPossible hCurrent
  lmodal_cases hPossible using [hBox] as hEvent hA
  lsplit
  · fail_if_success lexact hCurrent
    lexact hEvent
  · lexact hA

-- An explicit empty selection must not inherit the matching outer guarantee.
example : [(A.imp A).box, A.imp A] ⊢ (A.imp A).box := by
  lstart hBox hCurrent
  lmodal_intro necessity using []
  fail_if_success lexact hCurrent
  lintro hA
  lexact hA

example (p : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree FrameClass.Base
      [p.stab.stab, p.stab.dstab] (p.stab.and p.stab).dstab := by
  lstart hSettled hPossible
  lmodal_cases hPossible using [hSettled] as hEvent hScoped
  lsplit
  · lexact hEvent
  · lexact hScoped

-- Exercise dynamically selected rules and past/dual variants at their tactic entry points.
example : [A.box] ⊢ A.and A := by
  lstart hBox
  lmodal_use hBox as hA
  lsplit
  · lexact hA
  · lmodal_use hBox

example : [A] ⊢ A.diamond := by
  lstart hA
  lmodal_intro possibility
  lexact hA

example (p : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree FrameClass.Base [p.stab] (p.or p).stab := by
  lstart hP
  lmodal_intro settled using [hP] as hP
  lleft
  lexact hP

example (p : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree FrameClass.Base [p.stab] p.dstab := by
  lstart hP
  lmodal_intro settled_possibility
  lmodal_use hP

/-! ## Negative tests: the added diagnostics in `Modal.lean` and `Meta.lean` -/

/-- error: the goal does not have the requested universal modality -/
#guard_msgs in
example : [A.box] ⊢ A := by
  lstart h
  lmodal_intro necessity using []

-- The name list, when supplied, must match the guarantee count exactly. One guarantee is
-- selected here, so the interpolated figure in the message is fixed at 1.
/-- error: expected 1 body hypothesis names in the supplied guarantee order -/
#guard_msgs in
example : [A.box] ⊢ A.box := by
  lstart h
  lmodal_intro necessity using [h] as x y

-- Two added diagnostics in these modules have no constructible trigger from user syntax, so
-- they are recorded here rather than pinned. Both were established by compiled probe, not by
-- reading:
--
-- * `Modal.lean`'s "expected a native derivation", in the guarantee loop of `scopedGuarantees`.
--   Every proof reaching that loop has already passed `adaptProof`, whose own
--   "expected a native derivation, not a semantic fact or a validity proof" fires first
--   (measured: `lmodal_intro necessity using [True.intro]` reports adaptProof's message), and
--   the `using`-less path builds its proofs with `assumptionProof`, which cannot produce a
--   non-derivation.
-- * `Meta.lean`'s "expected a native derivation", in `proofJudgment`. Every in-tree call site
--   passes either an `adaptProof` result or a term built by `mkAppM` from a checked rule, so
--   the `judgment?` lookup never fails. The arm guards a future caller that passes a raw
--   elaborated term.

end BimodalTest.Automation.ProofMode.ModalTest
