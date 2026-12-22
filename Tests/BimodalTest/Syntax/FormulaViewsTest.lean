/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Tactic.FormulaPositions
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

open FormalSystem.Syntax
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

/-! ## Every defined operator of `Formula`, both directions

One `lunfold` and one `lfold` per registered row of `FormalSystem.Syntax.Formula`. Where the
operator's expansion is signature-derived the assertion is spelled `sig% Sig.<op> ...`, which is
the same one-layer generator the `_expand` theorem's right-hand side comes from, so the `=ₛ`
check cannot drift from the pinned statement through a transcription slip. -/

example (p : Formula → Prop) (A : Formula) (h : p (A.neg)) : p (A.neg) := by
  lunfold neg
  guard_target =ₛ p (sig% Sig.neg A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.neg)) : p (sig% Sig.neg A) := by
  lfold neg
  guard_target =ₛ p (A.neg)
  exact h

example (p : Formula → Prop) (h : p (Formula.top)) : p (Formula.top) := by
  lunfold top
  guard_target =ₛ p (sig% Sig.top (L := Formula))
  exact h

example (p : Formula → Prop) (h : p (Formula.top)) : p (sig% Sig.top (L := Formula)) := by
  lfold top
  guard_target =ₛ p (Formula.top)
  exact h

example (p : Formula → Prop) (A B : Formula) (h : p (A.and B)) : p (A.and B) := by
  lunfold and
  guard_target =ₛ p (sig% Sig.and A B)
  exact h

example (p : Formula → Prop) (A B : Formula) (h : p (A.and B)) : p (sig% Sig.and A B) := by
  lfold and
  guard_target =ₛ p (A.and B)
  exact h

example (p : Formula → Prop) (A B : Formula) (h : p (A.or B)) : p (A.or B) := by
  lunfold or
  guard_target =ₛ p (sig% Sig.or A B)
  exact h

example (p : Formula → Prop) (A B : Formula) (h : p (A.or B)) : p (sig% Sig.or A B) := by
  lfold or
  guard_target =ₛ p (A.or B)
  exact h

example (p : Formula → Prop) (A B : Formula) (h : p (A.iff B)) : p (A.iff B) := by
  lunfold iff
  guard_target =ₛ p ((A.imp B).and (B.imp A))
  exact h

example (p : Formula → Prop) (A B : Formula) (h : p (A.iff B)) : p ((A.imp B).and (B.imp A)) := by
  lfold iff
  guard_target =ₛ p (A.iff B)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.someFuture)) : p (A.someFuture) := by
  lunfold someFuture
  guard_target =ₛ p (sig% Sig.someFuture A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.someFuture)) : p (sig% Sig.someFuture A) := by
  lfold someFuture
  guard_target =ₛ p (A.someFuture)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.allFuture)) : p (A.allFuture) := by
  lunfold allFuture
  guard_target =ₛ p (sig% Sig.allFuture A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.allFuture)) : p (sig% Sig.allFuture A) := by
  lfold allFuture
  guard_target =ₛ p (A.allFuture)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.somePast)) : p (A.somePast) := by
  lunfold somePast
  guard_target =ₛ p (sig% Sig.somePast A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.somePast)) : p (sig% Sig.somePast A) := by
  lfold somePast
  guard_target =ₛ p (A.somePast)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.allPast)) : p (A.allPast) := by
  lunfold allPast
  guard_target =ₛ p (sig% Sig.allPast A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.allPast)) : p (sig% Sig.allPast A) := by
  lfold allPast
  guard_target =ₛ p (A.allPast)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.kPlus)) : p (A.kPlus) := by
  lunfold kPlus
  guard_target =ₛ p (sig% Sig.kPlus A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.kPlus)) : p (sig% Sig.kPlus A) := by
  lfold kPlus
  guard_target =ₛ p (A.kPlus)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.kMinus)) : p (A.kMinus) := by
  lunfold kMinus
  guard_target =ₛ p (sig% Sig.kMinus A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.kMinus)) : p (sig% Sig.kMinus A) := by
  lfold kMinus
  guard_target =ₛ p (A.kMinus)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.always)) : p (A.always) := by
  lunfold always
  guard_target =ₛ p (sig% Sig.always A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.always)) : p (sig% Sig.always A) := by
  lfold always
  guard_target =ₛ p (A.always)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.sometimes)) : p (A.sometimes) := by
  lunfold sometimes
  guard_target =ₛ p (sig% Sig.sometimes A)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.sometimes)) : p (sig% Sig.sometimes A) := by
  lfold sometimes
  guard_target =ₛ p (A.sometimes)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.weakFuture)) : p (A.weakFuture) := by
  lunfold weakFuture
  guard_target =ₛ p (A.and A.allFuture)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.weakFuture)) : p (A.and A.allFuture) := by
  lfold weakFuture
  guard_target =ₛ p (A.weakFuture)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.weakPast)) : p (A.weakPast) := by
  lunfold weakPast
  guard_target =ₛ p (A.and A.allPast)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.weakPast)) : p (A.and A.allPast) := by
  lfold weakPast
  guard_target =ₛ p (A.weakPast)
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.co)) : p (A.co) := by
  lunfold co
  guard_target =ₛ p ((Formula.always (A.allPast.imp A.allPast.someFuture)).imp
      (A.allPast.imp A.allFuture))
  exact h

example (p : Formula → Prop) (A : Formula) (h : p (A.co)) :
    p ((Formula.always (A.allPast.imp A.allPast.someFuture)).imp
      (A.allPast.imp A.allFuture)) := by
  lfold co
  guard_target =ₛ p (A.co)
  exact h

/-! ## Every defined operator of `PlusFormula`, both directions

The TM⁺ counterpart of the block above. The thirteen rows shared with `Formula` are registered by
the same `register_lview_sig` lines, which range over the signature; only the four settled and
possible future forms (`Will`, `will`, `Could`, `could`) are `PlusFormula`-only. -/

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.neg)) : q (A.neg) := by
  lunfold neg
  guard_target =ₛ q (sig% Sig.neg A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.neg)) : q (sig% Sig.neg A) := by
  lfold neg
  guard_target =ₛ q (A.neg)
  exact h

example (q : PlusFormula → Prop) (h : q (PlusFormula.top)) : q (PlusFormula.top) := by
  lunfold top
  guard_target =ₛ q (sig% Sig.top (L := PlusFormula))
  exact h

example (q : PlusFormula → Prop) (h : q (PlusFormula.top)) :
    q (sig% Sig.top (L := PlusFormula)) := by
  lfold top
  guard_target =ₛ q (PlusFormula.top)
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (A.and B)) : q (A.and B) := by
  lunfold and
  guard_target =ₛ q (sig% Sig.and A B)
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (A.and B)) : q (sig% Sig.and A B) := by
  lfold and
  guard_target =ₛ q (A.and B)
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (A.or B)) : q (A.or B) := by
  lunfold or
  guard_target =ₛ q (sig% Sig.or A B)
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (A.or B)) : q (sig% Sig.or A B) := by
  lfold or
  guard_target =ₛ q (A.or B)
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (A.iff B)) : q (A.iff B) := by
  lunfold iff
  guard_target =ₛ q ((A.imp B).and (B.imp A))
  exact h

example (q : PlusFormula → Prop) (A B : PlusFormula) (h : q (A.iff B)) :
    q ((A.imp B).and (B.imp A)) := by
  lfold iff
  guard_target =ₛ q (A.iff B)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.someFuture)) : q (A.someFuture) := by
  lunfold someFuture
  guard_target =ₛ q (sig% Sig.someFuture A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.someFuture)) :
    q (sig% Sig.someFuture A) := by
  lfold someFuture
  guard_target =ₛ q (A.someFuture)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.allFuture)) : q (A.allFuture) := by
  lunfold allFuture
  guard_target =ₛ q (sig% Sig.allFuture A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.allFuture)) :
    q (sig% Sig.allFuture A) := by
  lfold allFuture
  guard_target =ₛ q (A.allFuture)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.somePast)) : q (A.somePast) := by
  lunfold somePast
  guard_target =ₛ q (sig% Sig.somePast A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.somePast)) :
    q (sig% Sig.somePast A) := by
  lfold somePast
  guard_target =ₛ q (A.somePast)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.allPast)) : q (A.allPast) := by
  lunfold allPast
  guard_target =ₛ q (sig% Sig.allPast A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.allPast)) :
    q (sig% Sig.allPast A) := by
  lfold allPast
  guard_target =ₛ q (A.allPast)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.kPlus)) : q (A.kPlus) := by
  lunfold kPlus
  guard_target =ₛ q (sig% Sig.kPlus A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.kPlus)) : q (sig% Sig.kPlus A) := by
  lfold kPlus
  guard_target =ₛ q (A.kPlus)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.kMinus)) : q (A.kMinus) := by
  lunfold kMinus
  guard_target =ₛ q (sig% Sig.kMinus A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.kMinus)) : q (sig% Sig.kMinus A) := by
  lfold kMinus
  guard_target =ₛ q (A.kMinus)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.always)) : q (A.always) := by
  lunfold always
  guard_target =ₛ q (sig% Sig.always A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.always)) : q (sig% Sig.always A) := by
  lfold always
  guard_target =ₛ q (A.always)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.sometimes)) : q (A.sometimes) := by
  lunfold sometimes
  guard_target =ₛ q (sig% Sig.sometimes A)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.sometimes)) :
    q (sig% Sig.sometimes A) := by
  lfold sometimes
  guard_target =ₛ q (A.sometimes)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.Will)) : q (A.Will) := by
  lunfold Will
  guard_target =ₛ q (PlusFormula.stab A.allFuture)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.Will)) :
    q (PlusFormula.stab A.allFuture) := by
  lfold Will
  guard_target =ₛ q (A.Will)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.will)) : q (A.will) := by
  lunfold will
  guard_target =ₛ q (PlusFormula.stab A.someFuture)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.will)) :
    q (PlusFormula.stab A.someFuture) := by
  lfold will
  guard_target =ₛ q (A.will)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.Could)) : q (A.Could) := by
  lunfold Could
  guard_target =ₛ q (PlusFormula.dstab A.allFuture)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.Could)) :
    q (PlusFormula.dstab A.allFuture) := by
  lfold Could
  guard_target =ₛ q (A.Could)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.could)) : q (A.could) := by
  lunfold could
  guard_target =ₛ q (PlusFormula.dstab A.someFuture)
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula) (h : q (A.could)) :
    q (PlusFormula.dstab A.someFuture) := by
  lfold could
  guard_target =ₛ q (A.could)
  exact h

/-! ## Occurrence selection

`lunfold` and `lfold` take an optional `(occs := ...)` clause, threaded into the
`Lean.Meta.Rewrite.Config` the underlying `rewriteTarget` / `rewriteLocalDecl` calls already
accept. Occurrences are numbered from 1.

Two properties of `rewrite` carry over unchanged and are worth stating, because neither is
obvious from the clause's spelling:

* The clause indexes occurrences of the **instantiated** pattern. `rewrite` fixes the pattern's
  metavariables at the first match, so on a goal containing `A.diamond` and `B.diamond` with
  `A ≠ B` there is only ONE occurrence of the instantiated pattern, and `(occs := 1, 2)` rewrites
  that one rather than both. Addressing both needs two calls. Where the repeated subformula is
  *identical*, as in the fourth example below, `(occs := 1, 2)` does rewrite both.
* The clause introduces **no new `throwError` path**. An out-of-range index is not a view-level
  error: `rewrite`'s own "Did not find an occurrence of the pattern" diagnostic is what surfaces,
  through the `view {name} failed to apply:` wrapper `applyView` already had. There is therefore
  no new message for a `#guard_msgs` test to pin. -/

example (p : Formula → Prop) (A : Formula)
    (h : p ((A.diamond).imp (A.neg.box.neg))) : p ((A.diamond).imp (A.diamond)) := by
  lunfold diamond (occs := 2)
  guard_target =ₛ p ((A.diamond).imp (A.neg.box.neg))
  exact h

example (p : Formula → Prop) (A : Formula)
    (h : p ((A.neg.box.neg).imp (A.diamond))) : p ((A.diamond).imp (A.diamond)) := by
  lunfold diamond (occs := 1)
  guard_target =ₛ p ((A.neg.box.neg).imp (A.diamond))
  exact h

example (p : Formula → Prop) (A : Formula)
    (hyp : p ((A.diamond).imp (A.diamond))) : p ((A.diamond).imp (A.neg.box.neg)) := by
  lunfold diamond (occs := 2) at hyp
  guard_hyp hyp :ₛ p ((A.diamond).imp (A.neg.box.neg))
  exact hyp

example (p : Formula → Prop) (A : Formula)
    (h : p ((A.neg.box.neg).imp (A.neg.box.neg))) : p ((A.diamond).imp (A.diamond)) := by
  lunfold diamond (occs := 1, 2)
  guard_target =ₛ p ((A.neg.box.neg).imp (A.neg.box.neg))
  exact h

example (q : PlusFormula → Prop) (A : PlusFormula)
    (h : q ((A.neg.stab.neg).imp (A.dstab))) :
    q ((A.neg.stab.neg).imp (A.neg.stab.neg)) := by
  lfold dstab (occs := 2)
  guard_target =ₛ q ((A.neg.stab.neg).imp (A.dstab))
  exact h

/-! ## Registry / operator-table agreements

Three compile-time checks, so that what a tactic reads as an operator and what a view folds
cannot drift apart silently. `FormalSystem.Tactic.FormulaPositions` and
`FormalSystem.Tactic.FormulaViews` are layer-0 siblings and neither imports the derivation tier,
so this file can hold both sides of the comparison; the `assert_not_exists` guard above is what
keeps that honest.

**What is deliberately NOT asserted** is the converse of (A): that a linear registered row has
*positions*. It does not hold, and widening `FormulaPositions.formulaViewOperators` to make it
hold would break the derivation tier, not this one.
`FormalSystem/Automation/ProofMode/Rewriting.lean`'s `run_elab validateRewriteAdapters` iterates
`formulaViewOperators` and demands `pathCertificate` succeed for every position of every operator
in that list, and `onePosition` dispatches on the position *label*, with a `Congruence.*` step
only for the sixteen labels `positionNames` defines. So each newly exposed operator would need a
new `Congruence` theorem first -- work that lives in the derivation tier, which this tier may not
import. The operators that are linear and registered but have no positions are `kPlus`,
`kMinus`, `sometimes`, `release`, `trigger`, and TM⁺'s `Will`, `will`, `Could` and `could`;
exposing them is recorded as owed to a derivation-tier follow-up. -/

section Agreements

open Lean Lean.Meta
open FormalSystem.Tactic.FormulaViews (View registeredViews viewHead? viewIsLinear)
open FormalSystem.Tactic.FormulaSyntax (Language operatorConst)
open FormalSystem.Tactic.FormulaPositions (formulaViewOperators)

/-- The constructors of a formula type, read from the environment rather than from a hand list. -/
private def constructorsOf (tyName : Name) : MetaM (Array Name) := do
  match (← getEnv).find? tyName with
  | some (.inductInfo info) => return info.ctors.toArray
  | _ => throwError "not an inductive type: {tyName}"

/-! (A) Every non-primitive operator the positional tables read has a registered view row at
that language's formula type, and (B) every operator they read is argument-linear.

(A) is exactly the disagreement the completeness rows removed: before them, seven operators in
`formulaViewOperators` -- `and`, `or`, `neg`, `allFuture`, `allPast`, `someFuture`, `somePast` --
were read positionally with no view able to fold or unfold them. -/

run_elab do
  for language in [Language.tm, Language.plus] do
    let tyName := language.formulaNamespace
    let ctors ← constructorsOf tyName
    let rows := registeredViews (← getEnv)
    let mut missing : Array Name := #[]
    let mut nonlinear : Array Name := #[]
    for operator in formulaViewOperators language do
      -- A constructor has nothing to expand, and its fields occur once by construction.
      if ctors.contains (tyName ++ operator) then continue
      match rows.find? (fun row => row.name == operator && row.formulaType == tyName) with
      | none => missing := missing.push operator
      | some row => unless ← viewIsLinear row do nonlinear := nonlinear.push operator
    unless missing.isEmpty do
      throwError "(A) operators read positionally at {tyName} with no registered view row: \
        {missing}"
    unless nonlinear.isEmpty do
      throwError "(B) operators read positionally at {tyName} whose expansion is not \
        argument-linear: {nonlinear}"

/-! (C) For every registered row, the constant `viewHead?` reads off the row's equation is the
same constant `operatorConst` resolves for that row's name at that formula type. This is the
agreement that keeps "what a tactic sees as an operator" and "what a view folds" the same
thing. -/

run_elab do
  let mut disagree : Array (Name × Name) := #[]
  for row in registeredViews (← getEnv) do
    let expected ← operatorConst (mkConst row.formulaType) row.name
    unless (← viewHead? row.name row.formulaType) == some expected do
      disagree := disagree.push (row.name, row.formulaType)
  unless disagree.isEmpty do
    throwError "(C) rows whose folded head disagrees with the operator table: {disagree}"

end Agreements

/-! ## Views-only axiom audit

The DONE WHEN clause's axiom check. Each theorem below is proved by `lunfold` and `lfold` alone,
on a goal that mentions no derivation, no object context and no frame class, and each
`#print axioms` result is pinned.

`applyView` itself reports `[propext, Classical.choice, Quot.sound]`. That is Lean's own
metaprogramming baseline -- the axioms `MetaM`, `Expr` manipulation and the simp/rewrite
machinery are built on -- and not an object-language axiom; it is the axiom profile of the
*elaborator*, which never enters the proof term of a theorem the elaborator produces. The
theorems below are what the tier actually certifies, and they depend on nothing. -/

/-- A theorem whose entire proof is two unfolds. -/
theorem viewsOnlyUnfold (p : Formula → Prop) (A B : Formula)
    (h : p ((A.neg.box.neg).imp (sig% Sig.and A B))) : p (A.diamond.imp (A.and B)) := by
  lunfold diamond
  lunfold and
  exact h

/-- info: 'BimodalTest.Syntax.FormulaViewsTest.viewsOnlyUnfold' does not depend on any axioms -/
#guard_msgs in
#print axioms viewsOnlyUnfold

/-- A theorem whose entire proof is two folds, at a named hypothesis and at the goal. -/
theorem viewsOnlyFold (p : Formula → Prop) (A : Formula)
    (hyp : p (sig% Sig.always A)) : p A.always := by
  lfold always at hyp
  exact hyp

/-- info: 'BimodalTest.Syntax.FormulaViewsTest.viewsOnlyFold' does not depend on any axioms -/
#guard_msgs in
#print axioms viewsOnlyFold

/-- A theorem proved by an occurrence-selected unfold. -/
theorem viewsOnlyOccurrence (q : PlusFormula → Prop) (A : PlusFormula)
    (h : q ((A.Will).imp (PlusFormula.stab A.allFuture))) :
    q ((A.Will).imp (A.Will)) := by
  lunfold Will (occs := 2)
  exact h

/-- info: 'BimodalTest.Syntax.FormulaViewsTest.viewsOnlyOccurrence' does not depend on any
axioms -/
#guard_msgs in
#print axioms viewsOnlyOccurrence

end BimodalTest.Syntax.FormulaViewsTest
