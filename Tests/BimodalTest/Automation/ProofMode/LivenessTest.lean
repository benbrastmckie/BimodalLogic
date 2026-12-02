/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# Present-inclusive leads-to, invariance and progress

The `liveness` family's acceptance matrix: each of the eight rule groups -- reflexivity,
implication-to-leads-to, the bridge from the strict layer, transitivity, finite cases,
consequence, present-inclusive invariance, and finite well-founded progress -- in the FUTURE and
the PAST direction, at TM and at TM-plus. Thirty-two cells, all present.

Leads-to is written out in full at every cell rather than behind an abbreviation. `A ~> B` is
`G'(A -> F'B)`, which is `(A -> (B or F B)) and G(A -> (B or F B))`; writing it out is what makes
these fixtures assert the DEFINITION as well as the rules, and an abbreviation would hide exactly
the shape the elaborator's goal reader has to match.

The two `linvariant weak` cells carry a concrete `FrameClass.ZTime`; every other cell is
frame-polymorphic, because the duality the composing rules consume is read off the calculus's
`TemporalDiscrete` INSTANCE and not off a frame certificate. That is measured, not assumed: a
`FrameClass.ZTime <= fc` binder added to these cells goes unused.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage

namespace BimodalTest.Automation.ProofMode.LivenessTest

variable {fc : FrameClass} (A B C D : Formula) (P Q R S : PlusFormula)

/-! ## Future, TM -/

-- Reflexivity: the present disjunct discharges both halves, so no premise is needed.
example :
    ([] : Context) ⊢[fc]
      ((A.imp (A.or A.someFuture)).and
        ((A.imp (A.or A.someFuture)).allFuture)) := by
  lleadsto refl

-- An implication under the present-inclusive scope gives a leads-to.
example :
    [((A.imp B).and
       ((A.imp B).allFuture))] ⊢[fc]
      ((A.imp (B.or B.someFuture)).and
        ((A.imp (B.or B.someFuture)).allFuture)) := by
  lstart h
  lleadsto of_imp
  lexact h

-- The bridge from the strict layer: the persistent guarantee plus its present instance.
example :
    [(A.imp B.someFuture).allFuture, A.imp B.someFuture] ⊢[fc]
      ((A.imp (B.or B.someFuture)).and
        ((A.imp (B.or B.someFuture)).allFuture)) := by
  lstart hAll hNow
  lleadsto of_strict using hAll
  lexact hNow

-- Transitivity; the second step is left as the single remaining goal.
example :
    [((A.imp (B.or B.someFuture)).and
       ((A.imp (B.or B.someFuture)).allFuture)),
     ((B.imp (C.or C.someFuture)).and
       ((B.imp (C.or C.someFuture)).allFuture))] ⊢[fc]
      ((A.imp (C.or C.someFuture)).and
        ((A.imp (C.or C.someFuture)).allFuture)) := by
  lstart hFirst hSecond
  lleadsto trans using hFirst
  lexact hSecond

-- Finite cases: a common target covers the disjoined source.
example :
    [((A.imp (C.or C.someFuture)).and
       ((A.imp (C.or C.someFuture)).allFuture)),
     ((B.imp (C.or C.someFuture)).and
       ((B.imp (C.or C.someFuture)).allFuture))] ⊢[fc]
      (((A.or B).imp (C.or C.someFuture)).and
        (((A.or B).imp (C.or C.someFuture)).allFuture)) := by
  lstart hA hB
  lleadsto cases
  · lexact hA
  · lexact hB

-- Consequence: strengthen the source, weaken the target, both under the scope.
example :
    [((B.imp (C.or C.someFuture)).and
       ((B.imp (C.or C.someFuture)).allFuture)),
     ((A.imp B).and
       ((A.imp B).allFuture)),
     ((C.imp D).and
       ((C.imp D).allFuture))] ⊢[fc]
      ((A.imp (D.or D.someFuture)).and
        ((A.imp (D.or D.someFuture)).allFuture)) := by
  lstart hMid hPre hPost
  lleadsto consequence using hMid
  · lexact hPre
  · lexact hPost

-- Present-inclusive invariance: the conclusion retains the present instance.
example :
    [A, A.imp A.next, (A.imp A.next).allFuture] ⊢[FrameClass.ZTime]
      A.and A.allFuture := by
  lstart hInit hNow hScope
  linvariant weak future
  · lexact hInit
  · lexact hNow
  · lexact hScope

-- Finite well-founded progress over a two-member head-greatest family: each member
-- leads to the goal or to a strictly lower member, which is literally the tail.
example :
    [((A.imp ((C.or (B.or Formula.bot)).or (C.or (B.or Formula.bot)).someFuture)).and
       ((A.imp ((C.or (B.or Formula.bot)).or (C.or (B.or Formula.bot)).someFuture)).allFuture)),
     ((B.imp ((C.or Formula.bot).or (C.or Formula.bot).someFuture)).and
       ((B.imp ((C.or Formula.bot).or (C.or Formula.bot).someFuture)).allFuture))] ⊢[fc]
      (((A.or (B.or Formula.bot)).imp (C.or C.someFuture)).and
        (((A.or (B.or Formula.bot)).imp (C.or C.someFuture)).allFuture)) := by
  lstart h1 h2
  lprogress wf using [h1, h2]

/-! ## Past, TM -/

-- Reflexivity: the present disjunct discharges both halves, so no premise is needed.
example :
    ([] : Context) ⊢[fc]
      ((A.imp (A.or A.somePast)).and
        ((A.imp (A.or A.somePast)).allPast)) := by
  lleadsto refl

-- An implication under the present-inclusive scope gives a leads-to.
example :
    [((A.imp B).and
       ((A.imp B).allPast))] ⊢[fc]
      ((A.imp (B.or B.somePast)).and
        ((A.imp (B.or B.somePast)).allPast)) := by
  lstart h
  lleadsto of_imp
  lexact h

-- The bridge from the strict layer: the persistent guarantee plus its present instance.
example :
    [(A.imp B.somePast).allPast, A.imp B.somePast] ⊢[fc]
      ((A.imp (B.or B.somePast)).and
        ((A.imp (B.or B.somePast)).allPast)) := by
  lstart hAll hNow
  lleadsto of_strict using hAll
  lexact hNow

-- Transitivity; the second step is left as the single remaining goal.
example :
    [((A.imp (B.or B.somePast)).and
       ((A.imp (B.or B.somePast)).allPast)),
     ((B.imp (C.or C.somePast)).and
       ((B.imp (C.or C.somePast)).allPast))] ⊢[fc]
      ((A.imp (C.or C.somePast)).and
        ((A.imp (C.or C.somePast)).allPast)) := by
  lstart hFirst hSecond
  lleadsto trans using hFirst
  lexact hSecond

-- Finite cases: a common target covers the disjoined source.
example :
    [((A.imp (C.or C.somePast)).and
       ((A.imp (C.or C.somePast)).allPast)),
     ((B.imp (C.or C.somePast)).and
       ((B.imp (C.or C.somePast)).allPast))] ⊢[fc]
      (((A.or B).imp (C.or C.somePast)).and
        (((A.or B).imp (C.or C.somePast)).allPast)) := by
  lstart hA hB
  lleadsto cases
  · lexact hA
  · lexact hB

-- Consequence: strengthen the source, weaken the target, both under the scope.
example :
    [((B.imp (C.or C.somePast)).and
       ((B.imp (C.or C.somePast)).allPast)),
     ((A.imp B).and
       ((A.imp B).allPast)),
     ((C.imp D).and
       ((C.imp D).allPast))] ⊢[fc]
      ((A.imp (D.or D.somePast)).and
        ((A.imp (D.or D.somePast)).allPast)) := by
  lstart hMid hPre hPost
  lleadsto consequence using hMid
  · lexact hPre
  · lexact hPost

-- Present-inclusive invariance: the conclusion retains the present instance.
example :
    [A, A.imp A.prev, (A.imp A.prev).allPast] ⊢[FrameClass.ZTime]
      A.and A.allPast := by
  lstart hInit hNow hScope
  linvariant weak past
  · lexact hInit
  · lexact hNow
  · lexact hScope

-- Finite well-founded progress over a two-member head-greatest family: each member
-- leads to the goal or to a strictly lower member, which is literally the tail.
example :
    [((A.imp ((C.or (B.or Formula.bot)).or (C.or (B.or Formula.bot)).somePast)).and
       ((A.imp ((C.or (B.or Formula.bot)).or (C.or (B.or Formula.bot)).somePast)).allPast)),
     ((B.imp ((C.or Formula.bot).or (C.or Formula.bot).somePast)).and
       ((B.imp ((C.or Formula.bot).or (C.or Formula.bot).somePast)).allPast))] ⊢[fc]
      (((A.or (B.or Formula.bot)).imp (C.or C.somePast)).and
        (((A.or (B.or Formula.bot)).imp (C.or C.somePast)).allPast)) := by
  lstart h1 h2
  lprogress wf using [h1, h2]

/-! ## Future, TM-plus -/

-- Reflexivity: the present disjunct discharges both halves, so no premise is needed.
example :
    PlusDerivationTree fc
      []
      ((P.imp (P.or P.someFuture)).and
        ((P.imp (P.or P.someFuture)).allFuture)) := by
  lleadsto refl

-- An implication under the present-inclusive scope gives a leads-to.
example :
    PlusDerivationTree fc
      [((P.imp Q).and
       ((P.imp Q).allFuture))]
      ((P.imp (Q.or Q.someFuture)).and
        ((P.imp (Q.or Q.someFuture)).allFuture)) := by
  lstart h
  lleadsto of_imp
  lexact h

-- The bridge from the strict layer: the persistent guarantee plus its present instance.
example :
    PlusDerivationTree fc
      [(P.imp Q.someFuture).allFuture, P.imp Q.someFuture]
      ((P.imp (Q.or Q.someFuture)).and
        ((P.imp (Q.or Q.someFuture)).allFuture)) := by
  lstart hAll hNow
  lleadsto of_strict using hAll
  lexact hNow

-- Transitivity; the second step is left as the single remaining goal.
example :
    PlusDerivationTree fc
      [((P.imp (Q.or Q.someFuture)).and
       ((P.imp (Q.or Q.someFuture)).allFuture)),
     ((Q.imp (R.or R.someFuture)).and
       ((Q.imp (R.or R.someFuture)).allFuture))]
      ((P.imp (R.or R.someFuture)).and
        ((P.imp (R.or R.someFuture)).allFuture)) := by
  lstart hFirst hSecond
  lleadsto trans using hFirst
  lexact hSecond

-- Finite cases: a common target covers the disjoined source.
example :
    PlusDerivationTree fc
      [((P.imp (R.or R.someFuture)).and
       ((P.imp (R.or R.someFuture)).allFuture)),
     ((Q.imp (R.or R.someFuture)).and
       ((Q.imp (R.or R.someFuture)).allFuture))]
      (((P.or Q).imp (R.or R.someFuture)).and
        (((P.or Q).imp (R.or R.someFuture)).allFuture)) := by
  lstart hA hB
  lleadsto cases
  · lexact hA
  · lexact hB

-- Consequence: strengthen the source, weaken the target, both under the scope.
example :
    PlusDerivationTree fc
      [((Q.imp (R.or R.someFuture)).and
       ((Q.imp (R.or R.someFuture)).allFuture)),
     ((P.imp Q).and
       ((P.imp Q).allFuture)),
     ((R.imp S).and
       ((R.imp S).allFuture))]
      ((P.imp (S.or S.someFuture)).and
        ((P.imp (S.or S.someFuture)).allFuture)) := by
  lstart hMid hPre hPost
  lleadsto consequence using hMid
  · lexact hPre
  · lexact hPost

-- Present-inclusive invariance: the conclusion retains the present instance.
example :
    PlusDerivationTree FrameClass.ZTime
      [P, P.imp P.next, (P.imp P.next).allFuture]
      (P.and P.allFuture) := by
  lstart hInit hNow hScope
  linvariant weak future
  · lexact hInit
  · lexact hNow
  · lexact hScope

-- Finite well-founded progress over a two-member head-greatest family: each member
-- leads to the goal or to a strictly lower member, which is literally the tail.
example :
    PlusDerivationTree fc
      [((P.imp ((R.or (Q.or PlusFormula.bot)).or (R.or (Q.or PlusFormula.bot)).someFuture)).and
        ((P.imp ((R.or (Q.or PlusFormula.bot)).or
          (R.or (Q.or PlusFormula.bot)).someFuture)).allFuture)),
     ((Q.imp ((R.or PlusFormula.bot).or (R.or PlusFormula.bot).someFuture)).and
       ((Q.imp ((R.or PlusFormula.bot).or (R.or PlusFormula.bot).someFuture)).allFuture))]
      (((P.or (Q.or PlusFormula.bot)).imp (R.or R.someFuture)).and
        (((P.or (Q.or PlusFormula.bot)).imp (R.or R.someFuture)).allFuture)) := by
  lstart h1 h2
  lprogress wf using [h1, h2]

/-! ## Past, TM-plus -/

-- Reflexivity: the present disjunct discharges both halves, so no premise is needed.
example :
    PlusDerivationTree fc
      []
      ((P.imp (P.or P.somePast)).and
        ((P.imp (P.or P.somePast)).allPast)) := by
  lleadsto refl

-- An implication under the present-inclusive scope gives a leads-to.
example :
    PlusDerivationTree fc
      [((P.imp Q).and
       ((P.imp Q).allPast))]
      ((P.imp (Q.or Q.somePast)).and
        ((P.imp (Q.or Q.somePast)).allPast)) := by
  lstart h
  lleadsto of_imp
  lexact h

-- The bridge from the strict layer: the persistent guarantee plus its present instance.
example :
    PlusDerivationTree fc
      [(P.imp Q.somePast).allPast, P.imp Q.somePast]
      ((P.imp (Q.or Q.somePast)).and
        ((P.imp (Q.or Q.somePast)).allPast)) := by
  lstart hAll hNow
  lleadsto of_strict using hAll
  lexact hNow

-- Transitivity; the second step is left as the single remaining goal.
example :
    PlusDerivationTree fc
      [((P.imp (Q.or Q.somePast)).and
       ((P.imp (Q.or Q.somePast)).allPast)),
     ((Q.imp (R.or R.somePast)).and
       ((Q.imp (R.or R.somePast)).allPast))]
      ((P.imp (R.or R.somePast)).and
        ((P.imp (R.or R.somePast)).allPast)) := by
  lstart hFirst hSecond
  lleadsto trans using hFirst
  lexact hSecond

-- Finite cases: a common target covers the disjoined source.
example :
    PlusDerivationTree fc
      [((P.imp (R.or R.somePast)).and
       ((P.imp (R.or R.somePast)).allPast)),
     ((Q.imp (R.or R.somePast)).and
       ((Q.imp (R.or R.somePast)).allPast))]
      (((P.or Q).imp (R.or R.somePast)).and
        (((P.or Q).imp (R.or R.somePast)).allPast)) := by
  lstart hA hB
  lleadsto cases
  · lexact hA
  · lexact hB

-- Consequence: strengthen the source, weaken the target, both under the scope.
example :
    PlusDerivationTree fc
      [((Q.imp (R.or R.somePast)).and
       ((Q.imp (R.or R.somePast)).allPast)),
     ((P.imp Q).and
       ((P.imp Q).allPast)),
     ((R.imp S).and
       ((R.imp S).allPast))]
      ((P.imp (S.or S.somePast)).and
        ((P.imp (S.or S.somePast)).allPast)) := by
  lstart hMid hPre hPost
  lleadsto consequence using hMid
  · lexact hPre
  · lexact hPost

-- Present-inclusive invariance: the conclusion retains the present instance.
example :
    PlusDerivationTree FrameClass.ZTime
      [P, P.imp P.prev, (P.imp P.prev).allPast]
      (P.and P.allPast) := by
  lstart hInit hNow hScope
  linvariant weak past
  · lexact hInit
  · lexact hNow
  · lexact hScope

-- Finite well-founded progress over a two-member head-greatest family: each member
-- leads to the goal or to a strictly lower member, which is literally the tail.
example :
    PlusDerivationTree fc
      [((P.imp ((R.or (Q.or PlusFormula.bot)).or (R.or (Q.or PlusFormula.bot)).somePast)).and
       ((P.imp ((R.or (Q.or PlusFormula.bot)).or (R.or (Q.or PlusFormula.bot)).somePast)).allPast)),
     ((Q.imp ((R.or PlusFormula.bot).or (R.or PlusFormula.bot).somePast)).and
       ((Q.imp ((R.or PlusFormula.bot).or (R.or PlusFormula.bot).somePast)).allPast))]
      (((P.or (Q.or PlusFormula.bot)).imp (R.or R.somePast)).and
        (((P.or (Q.or PlusFormula.bot)).imp (R.or R.somePast)).allPast)) := by
  lstart h1 h2
  lprogress wf using [h1, h2]

end BimodalTest.Automation.ProofMode.LivenessTest
