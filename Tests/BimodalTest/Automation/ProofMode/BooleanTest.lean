/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-! # Boolean rewriting and simplifier diagnostics -/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.BooleanTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

-- Negative positions reverse implication direction. Explicit paths disambiguate repeated leaves.
example (mapping : Γ ⊢[fc] B.imp A) (provider : Γ ⊢[fc] A.imp C) : Γ ⊢[fc] B.imp C := by
  lrewrite ← mapping (path := [impLeft]) at provider as mapped
  lexact mapped

private def weakeningSchema (X Y : Formula) : ⊢[fc] X.imp (Y.imp X) :=
  .axiom [] _ (.prop_s X Y) (FrameClass.base_le fc)

-- An unmatched data parameter is never guessed from the first Formula local in scope.
example (provider : Γ ⊢[fc] A) : Γ ⊢[fc] A := by
  fail_if_success lrewrite weakeningSchema at provider as guessed
  fail_if_success lrewrite weakeningSchema at provider as guessed (obligations := expose)
  lexact provider

/-- error: Unknown identifier `missingRewriteRule` -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lsimp only [missingRewriteRule]

/-- error: formula equalities belong to named views (lunfold or lfold) -/
#guard_msgs in
example (equality : A = B) : Γ ⊢[fc] A := by
  lrewrite equality

/-- error: rewrite would leave the formula unchanged -/
#guard_msgs in
example (mapping : Γ ⊢[fc] A.imp A) : Γ ⊢[fc] A := by
  lrewrite mapping

/-- error: lsimp budget exhausted: matches 1/0, scope positions 0/4096 -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg := by
  lsimp only [FormalSystem.Theorems.ProofMode.doubleNegationIff] (maxAttempts := 0)

/-- error: view diamond does not match a formula in this location -/
#guard_msgs in
example : Γ ⊢[fc] A.imp A := by
  lunfold diamond

/-- A view whose pattern is a bare variable: `rewrite` rejects it before matching. -/
private theorem probeReflexive (A : Formula) : A = A := rfl

register_lview reflProbe probeReflexive

/--
error: view reflProbe failed to apply:
  Invalid rewrite argument: The pattern to be substituted is a metavariable (`?A`) in this equality
    ?A = ?A
-/
#guard_msgs in
example : Γ ⊢[fc] A.imp A := by
  lunfold reflProbe

/-! ## Acceptance examples -/



example : [A.imp B, A] ⊢ B := by
  lstart hAB hA
  lapply hAB
  lexact hA

example : ⊢ A.imp A := by
  lintro hA
  lexact hA

example : [A, B] ⊢ A.and B := by
  lstart hA hB
  lsplit
  · lexact hA
  · lexact hB

example : [A.or B, A.imp C, B.imp C] ⊢ C := by
  lstart hAB hAC hBC
  lcases hAB as hA hB
  · lapply hAC
    lexact hA
  · lapply hBC
    lexact hB

opaque projectionContract : ⊢ (A.and B).imp A := by
  lintro h
  lcases h as hA hB
  lexact hA

-- Reuse an opaque contract and a provider with an abstract context through two cuts.
example (Γ : Context) (provider : Γ ⊢ A.and B) : Γ ⊢ C.imp A := by
  lintro hC
  lhave hPair : A.and B := provider
  lapply (projectionContract A B)
  lexact hPair

example : [A.or B] ⊢ B.or A := by
  lstart hEither
  lcases hEither as hA hB
  · lright
    lexact hA
  · lleft
    lexact hB

-- `lhave` without `:=` leaves the intermediate assertion as its own obligation.
example : [A, A.imp B] ⊢ B.and A := by
  lstart hA hAB
  lhave hB : B
  · lapply hAB
    lexact hA
  · lsplit
    · lexact hB
    · lexact hA

/-! ## Nested introduction patterns

Each example below is the compiled record of one `lpat` shape. The goal-ORDER examples are the
load-bearing ones: every `·` block names a binder that exists in exactly one branch, so a
reordering of the blocks fails to elaborate rather than passing silently.
-/

-- Conjunction destructuring.
example : [A.and B] ⊢ A := by
  lstart hBoth
  lcases hBoth as ⟨hA, hB⟩
  lexact hA

-- A flat three-element tuple right-nests against a right-associated `and`, so `⟨a, b, c⟩` reads
-- `A ⋀ (B ⋀ C)` rather than failing on arity.
example : [A.and (B.and C)] ⊢ C := by
  lstart hAll
  lcases hAll as ⟨hA, hB, hC⟩
  lexact hC

-- An anonymous component names nothing and still projects past itself.
example : [A.and B] ⊢ B := by
  lstart hBoth
  lcases hBoth as ⟨_, hB⟩
  lexact hB

-- Disjunction splitting.
example : [A.or B, A.imp C, B.imp C] ⊢ C := by
  lstart hEither hAC hBC
  lcases hEither as (hA | hB)
  · lapply hAC
    lexact hA
  · lapply hBC
    lexact hB

-- GOAL ORDER, depth 1: the first `·` block receives the LEFT alternative's goal. `hA` exists only
-- in that branch and `hB` only in the other, so swapping the blocks fails.
example : [A.or B] ⊢ B.or A := by
  lstart hEither
  lcases hEither as (hA | hB)
  · lright
    lexact hA
  · lleft
    lexact hB

-- GOAL ORDER, depth 2: four branch goals, depth-first left-to-right. Each block names a binder
-- bound in exactly one of the four branches.
example : [(A.or B).or (A.or B)] ⊢ B.or A := by
  lstart hNested
  lcases hNested as ((hLeftA | hLeftB) | (hRightA | hRightB))
  · lright
    lexact hLeftA
  · lleft
    lexact hLeftB
  · lright
    lexact hRightA
  · lleft
    lexact hRightB

-- Mixed nesting: the tuple's first component names a fact in the one goal, and its second
-- component splits that goal in two.
example : [A.and (B.or C)] ⊢ A := by
  lstart hMixed
  lcases hMixed as ⟨hA, (hB | _)⟩
  · lexact hA
  · lexact hA

-- An anonymous alternative still OPENS its branch goal; it only declines to name the branch
-- assumption, which is what you want when the branch closes from facts already in scope.
example : [A.or B, A.imp C, C] ⊢ C := by
  lstart hEither hAC hC
  lcases hEither as (hA | _)
  · lapply hAC
    lexact hA
  · lexact hC

-- `lintro` takes the same patterns: the checked deduction theorem first, then the pattern
-- against the newly-available antecedent.
example : ⊢ (A.and B).imp A := by
  lintro ⟨hA, hB⟩
  lexact hA

example : ⊢ (A.or B).imp (B.or A) := by
  lintro (hA | hB)
  · lright
    lexact hA
  · lleft
    lexact hB

-- An anonymous `lintro` still discharges the implication; it only declines to name the antecedent.
example : ⊢ A.imp (B.imp B) := by
  lintro _
  lintro hB
  lexact hB

end BimodalTest.Automation.ProofMode.BooleanTest
