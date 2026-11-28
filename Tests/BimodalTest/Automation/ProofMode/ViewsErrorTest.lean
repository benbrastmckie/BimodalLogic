/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# Diagnostic message coverage for the views tier and the position planner

Negative fixtures for the three `FormalSystem/Tactic/` modules that host the views tier
(`register_lview`, `lunfold`, `lfold`), the position and polarity planner, and the operator
resolver that both sit on. Each fixture pins one diagnostic site's message with `#guard_msgs`,
so a reworded or broken message fails the build instead of drifting silently.

## Why this file sits under the Automation tree

The sites it covers live under `FormalSystem/Tactic/`, so the Syntax-tree test directory would
be the obvious home. It is here instead because
`scripts/check-proof-mode-error-coverage.sh` reads its `-- @site:` tags, and resolves its own
import closure, over `Tests/BimodalTest/Automation/` -- a fixture outside that tree carries no
Tier-A credit and is not checked for being compiled at all. The gate's expectation corpus is
separately widened to the Syntax tree so the two messages already pinned there keep their
untagged credit; the tag reader and the closure check are not.

## The `@site` tag convention

A fixture is bound to the site it covers by a tag comment on the line immediately above its
`#guard_msgs`, as `<basename>#<declaration>#<ordinal>` -- see
`Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` for the full statement of the
convention and `scripts/proof-mode-error-coverage-manifest.txt` for the per-site record the
gate validates against.

Every `example` body here is expected to FAIL elaboration: that failure, and its exact message,
is the assertion. Nothing in this file proves a theorem.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Tactic.FormulaSyntax
open FormalSystem.Tactic.FormulaViews
open FormalSystem.Theorems.ProofMode

namespace BimodalTest.Automation.ProofMode.ViewsErrorTest

variable {fc : FrameClass} (Γ : Context) (A B : Formula)

/-! ## Malformed view registrations (`FormulaViews.lean`)

The registration elaborator checks the named equation's shape before it records a row. The five
rejections below are the five shapes it rejects, one fixture each. All five share one nameless
`elab_rules` ordinal bucket, which is why each needs its own tag. -/

/-- A declaration whose type is not an equality at all. -/
private theorem notAnEquality : True := trivial

-- @site: FormulaViews.lean#elab_rules#1
/-- error: expected a formula equality -/
#guard_msgs in
register_lview probeNotAnEquality notAnEquality

/-- An equality whose type is a function type, so it has no head constant to name. -/
private theorem functionEquality : (id : Nat → Nat) = id := rfl

-- @site: FormulaViews.lean#elab_rules#2
/-- error: expected a concrete formula type -/
#guard_msgs in
register_lview probeFunctionEquality functionEquality

/-- An equality at a concrete type that is neither formula type. -/
private theorem naturalEquality : (0 : Nat) = 0 := rfl

-- @site: FormulaViews.lean#elab_rules#3
/-- error: expected an equality of Formula or PlusFormula -/
#guard_msgs in
register_lview probeNaturalEquality naturalEquality

/-- A formula equality whose telescope carries a proof premise. -/
private theorem premisedEquality (_h : True) (A : Formula) : A.neg = A.neg := rfl

-- @site: FormulaViews.lean#elab_rules#4
/-- error: a formula view cannot require proof premises -/
#guard_msgs in
register_lview probePremisedEquality premisedEquality

/-! ## Explicit position paths (`FormulaPositions.lean`)

`lrewrite`'s `(path := [...])` clause is the user spelling that reaches the path walker. The two
rejections differ in whether the formula at the current point has registered positions at all. -/

-- The formula is a conjunction, so it has positions; the named component is not one of them.
-- @site: FormulaPositions.lean#selectOccurrence#2
/-- error: path component bananaComponent is unavailable; available components: [andLeft, andRight] -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg.and B := by
  lrewrite (doubleNegationIff A) (path := [bananaComponent])

-- The formula is a bare variable, so the planner registers no positions at it at all.
-- @site: FormulaPositions.lean#selectOccurrence#1
/-- error: cannot follow path component bananaComponent; no registered positions at A -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lrewrite (doubleNegationIff A) (path := [bananaComponent])

/-! ## Traversal bounds (`FormulaPositions.lean`)

The node and depth bounds of the occurrence traversal have no user spelling -- the `lsimp` budget
syntax exposes only `maxSteps`, `maxAttempts` and `maxScopes` -- so each bound is tripped by the
shape of the goal formula instead. Both formulas are generated rather than written out: a
hand-written 66-fold nesting or 1023-node conjunction is unreviewable. -/

/-- `nestNeg n A` is `A` under `n` negations, as a literal term. A `def` would not do: the
position traversal compares head constants without unfolding, so a `def`-wrapped formula is a
leaf to it. -/
local macro "nestNeg" n:num t:term : term => do
  let mut e := t
  for _ in [0:n.getNat] do
    e ← `(Formula.neg $e)
  return e

/-- `balancedAnd n A` is the perfect binary conjunction tree of height `n` over `A`, as a literal
term, for the same reason. -/
local macro "balancedAnd" n:num t:term : term => do
  let mut e := t
  for _ in [0:n.getNat] do
    e ← `(Formula.and $e $e)
  return e

-- 66 negations put a node at depth 66, one past the depth bound of 64, while the node count
-- stays at 67 -- well inside the node bound, so the depth diagnostic is the one that fires.
-- @site: FormulaPositions.lean#visitOccurrences#2
/-- error: formula traversal exceeded depth 64 -/
#guard_msgs in
example : Γ ⊢[fc] nestNeg 66 A := by
  lrewrite (doubleNegationIff A)

-- A conjunction tree of height 10 holds 2047 nodes at depth 10: past the node bound of 512 and
-- far inside the depth bound, so the node diagnostic fires instead.
-- @site: FormulaPositions.lean#visitOccurrences#1
/-- error: formula traversal exceeded 512 nodes -/
#guard_msgs in
example : Γ ⊢[fc] balancedAnd 10 A := by
  lrewrite (doubleNegationIff A)

/-! ## Primitive size calculation (`FormulaPositions.lean`)

Both size-calculation bounds sit behind the traversal above, whose depth bound is 64 times
tighter than the size calculation's fuel of 4096, so a formula deep enough to exhaust the fuel
would trip the traversal first -- if the traversal could see it. It cannot: the traversal
compares head constants without unfolding, while the size calculation reduces to weak head
normal form. A `def`-wrapped formula is therefore one leaf node to the traversal and a deep tree
to the size calculation, which is what makes both bounds reachable. -/

/-- A chain of `n` boxes over `A`, opaque to the position traversal and transparent to the size
calculation's weak-head reduction. -/
private def boxChain (A : Formula) : Nat → Formula
  | 0 => A
  | n + 1 => (boxChain A n).box

-- A chain of 4096 boxes drives the size recursion to fuel 0 before any accumulated size can
-- exceed its own level's remaining fuel, so the exhaustion arm fires and the excess arm does not.
-- @site: FormulaPositions.lean#primitiveSize#1
/-- error: formula size calculation exhausted its node/depth bound -/
#guard_msgs in
example : Γ ⊢[fc] boxChain A 4096 := by
  lsimp only [doubleNegationIff]

/-- Two box chains under one implication: 4103 primitive constructors, but only 2051 levels of
size recursion, so the fuel is never exhausted and the accumulated size is what overruns. -/
private def wideBoxChains (A : Formula) : Formula :=
  (boxChain A 2050).imp (boxChain A 2050)

-- @site: FormulaPositions.lean#primitiveSize#2
/-- error: formula size calculation exceeded 4096 constructors -/
#guard_msgs in
example : Γ ⊢[fc] wideBoxChains A := by
  lsimp only [doubleNegationIff]

/-! ## Operator resolution (`FormulaSyntax.lean`)

These three sites are reached through the metaprogramming API rather than through a tactic: no
surface syntax picks an operator the goal's formula type lacks, and none picks an arity. The
fixtures therefore drive the API directly, which is still a `#guard_msgs` assertion on the
message. The first and third share one message template -- the module's only intra-module
collision -- so neither could take untagged credit even in principle, and both are tagged. -/

-- @site: FormulaSyntax.lean#operatorConst#1
/-- error: operator dstab is not available at Formula -/
#guard_msgs in
run_meta do discard <| formulaApp .tm `dstab #[]

-- @site: FormulaSyntax.lean#operatorProbe#1
/-- error: operator dstab is not available at Formula -/
#guard_msgs in
run_meta do discard <| operatorProbe (Lean.mkConst ``Formula) `dstab 1

-- @site: FormulaSyntax.lean#operatorProbe?#1
/-- error: operator imp takes 2 arguments, not 1 -/
#guard_msgs in
run_meta do discard <| operatorProbe? (Lean.mkConst ``Formula) `imp 1

/-! ## Repeated registration (`FormulaViews.lean`)

LAST in the file by construction: this fixture needs a registration that SUCCEEDS first, and a
successful registration mutates the module's environment. The view name is a throwaway used by
nothing else, so the mutation cannot perturb any later declaration. -/

/-- A reflexivity equation: well-formed enough to register, and useless to apply. -/
private theorem throwawayReflexive (A : Formula) : A.neg = A.neg := rfl

register_lview probeThrowawayView throwawayReflexive

-- @site: FormulaViews.lean#elab_rules#5
/-- error: view already registered for FormalSystem.Syntax.Formula -/
#guard_msgs in
register_lview probeThrowawayView throwawayReflexive

end BimodalTest.Automation.ProofMode.ViewsErrorTest
