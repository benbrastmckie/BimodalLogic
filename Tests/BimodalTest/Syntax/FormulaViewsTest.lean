/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Tactic.TemporalFormulaViews

/-!
# Views-tier tests

Every goal in this file is a views-only goal: a predicate `p : Formula → Prop` or
`q : PlusFormula → Prop` applied to a formula. No goal mentions a derivation, an object context
or a frame class, and this module imports only `FormalSystem.Tactic.TemporalFormulaViews`.

That is the point of the file, and the reason it sits here rather than under
`Tests/BimodalTest/Automation/ProofMode/`. A view changes only how a formula is written: it uses
definitions and formula equalities alone, so a theorem proved by `lunfold` and `lfold` on a goal
of this shape must depend on no object-language axiom. A file whose goals carried
`DerivationTree` could not witness that, because the axioms of the proof system would be in
scope.

## What has no row, and why

`reflectTime` matches the shape of a derived operator -- one argument, a definitional body --
but it is a structural recursion over the whole formula tree, not a connective, so its
expansion is not a one-layer equation and it gets no row. The primitive constructors `imp`,
`box`, `stab`, `untl`, `snce`, `bot` and `atom` have nothing to unfold.
-/

assert_not_exists FormalSystem.ProofSystem.DerivationTree
  FormalSystem.PlusLanguage.PlusDerivationTree

namespace BimodalTest.Syntax.FormulaViewsTest

open FormalSystem.Syntax (Formula)
open FormalSystem.PlusLanguage (PlusFormula)
open FormalSystem.Tactic.TemporalFormulaViews

/-! ## Negative cases

Each `throwError` path of the views tier is pinned by its message. -/

/-- error: no `_expand` equation for view notAnOperator at any formula type -/
#guard_msgs in
register_lview_sig notAnOperator

/-- error: unknown formula view notAView -/
#guard_msgs in
example (p : Formula → Prop) (A : Formula) (h : p A.diamond) : p A.diamond := by
  lunfold notAView
  exact h

/-! ## Core modal and one-step temporal rows, both directions -/

/-! Each pair asserts the rewritten goal **syntactically**, with `guard_target =ₛ`.
Without that assertion the test would be vacuous: a folded formula and its expansion are
definitionally equal, so `exact h` alone closes the goal whether or not the tactic fired. The
`=ₛ` check is what witnesses that `lunfold` and `lfold` actually rewrote. -/

example (p : Formula → Prop) (A : Formula) (h : p (A.neg.box.neg)) : p (A.diamond) := by
  lunfold diamond
  guard_target =ₛ p (A.neg.box.neg)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.diamond)) : p (A.neg.box.neg) := by
  lfold diamond
  guard_target =ₛ p (A.diamond)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (Formula.untl Formula.bot A)) : p (A.next) := by
  lunfold next
  guard_target =ₛ p (Formula.untl Formula.bot A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.next)) : p (Formula.untl Formula.bot A) := by
  lfold next
  guard_target =ₛ p (A.next)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (Formula.snce Formula.bot A)) : p (A.prev) := by
  lunfold prev
  guard_target =ₛ p (Formula.snce Formula.bot A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.prev)) : p (Formula.snce Formula.bot A) := by
  lfold prev
  guard_target =ₛ p (A.prev)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.neg.stab.neg)) : q (A.dstab) := by
  lunfold dstab
  guard_target =ₛ q (A.neg.stab.neg)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.dstab)) : q (A.neg.stab.neg) := by
  lfold dstab
  guard_target =ₛ q (A.dstab)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.neg.box.neg)) : q (A.diamond) := by
  lunfold diamond
  guard_target =ₛ q (A.neg.box.neg)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.diamond)) : q (A.neg.box.neg) := by
  lfold diamond
  guard_target =ₛ q (A.diamond)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (PlusFormula.untl PlusFormula.bot A))
    : q (A.next) := by
  lunfold next
  guard_target =ₛ q (PlusFormula.untl PlusFormula.bot A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.next))
    : q (PlusFormula.untl PlusFormula.bot A) := by
  lfold next
  guard_target =ₛ q (A.next)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (PlusFormula.snce PlusFormula.bot A))
    : q (A.prev) := by
  lunfold prev
  guard_target =ₛ q (PlusFormula.snce PlusFormula.bot A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.prev))
    : q (PlusFormula.snce PlusFormula.bot A) := by
  lfold prev
  guard_target =ₛ q (A.prev)
  exact h

/-! ## The `after` rows, both directions -/

example (p : Formula → Prop) (A B : Formula) (h : p (Formula.untl A.neg (A.and B)))
    : p (A.after B) := by
  lunfold after
  guard_target =ₛ p (Formula.untl A.neg (A.and B))
  exact h

example (p : Formula → Prop) (A B : Formula) (h : p (A.after B))
    : p (Formula.untl A.neg (A.and B)) := by
  lfold after
  guard_target =ₛ p (A.after B)
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (PlusFormula.untl A.neg (A.and B)))
    : q (A.after B) := by
  lunfold after
  guard_target =ₛ q (PlusFormula.untl A.neg (A.and B))
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (A.after B))
    : q (PlusFormula.untl A.neg (A.and B)) := by
  lfold after
  guard_target =ₛ q (A.after B)
  exact h

end BimodalTest.Syntax.FormulaViewsTest
