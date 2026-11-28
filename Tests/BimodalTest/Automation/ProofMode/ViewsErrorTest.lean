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

/-- error: expected a formula equality -/
#guard_msgs in
register_lview probeNotAnEquality notAnEquality

/-- An equality whose type is a function type, so it has no head constant to name. -/
private theorem functionEquality : (id : Nat → Nat) = id := rfl

/-- error: expected a concrete formula type -/
#guard_msgs in
register_lview probeFunctionEquality functionEquality

/-- An equality at a concrete type that is neither formula type. -/
private theorem naturalEquality : (0 : Nat) = 0 := rfl

/-- error: expected an equality of Formula or PlusFormula -/
#guard_msgs in
register_lview probeNaturalEquality naturalEquality

/-- A formula equality whose telescope carries a proof premise. -/
private theorem premisedEquality (_h : True) (A : Formula) : A.neg = A.neg := rfl

/-- error: a formula view cannot require proof premises -/
#guard_msgs in
register_lview probePremisedEquality premisedEquality

/-! ## Explicit position paths (`FormulaPositions.lean`)

`lrewrite`'s `(path := [...])` clause is the user spelling that reaches the path walker. The two
rejections differ in whether the formula at the current point has registered positions at all. -/

-- The formula is a conjunction, so it has positions; the named component is not one of them.
/-- error: path component bananaComponent is unavailable; available components: [andLeft, andRight] -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg.and B := by
  lrewrite (doubleNegationIff A) (path := [bananaComponent])

-- The formula is a bare variable, so the planner registers no positions at it at all.
/-- error: cannot follow path component bananaComponent; no registered positions at A -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lrewrite (doubleNegationIff A) (path := [bananaComponent])

/-! ## Repeated registration (`FormulaViews.lean`)

LAST in the file by construction: this fixture needs a registration that SUCCEEDS first, and a
successful registration mutates the module's environment. The view name is a throwaway used by
nothing else, so the mutation cannot perturb any later declaration. -/

/-- A reflexivity equation: well-formed enough to register, and useless to apply. -/
private theorem throwawayReflexive (A : Formula) : A.neg = A.neg := rfl

register_lview probeThrowawayView throwawayReflexive

/-- error: view already registered for FormalSystem.Syntax.Formula -/
#guard_msgs in
register_lview probeThrowawayView throwawayReflexive

end BimodalTest.Automation.ProofMode.ViewsErrorTest
