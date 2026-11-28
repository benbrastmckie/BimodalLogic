/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# Propositional leaf closing acceptance tests

`lclose` closes a leaf whose remaining content is propositional: it discharges the goal's
enumerable object assumptions into an implication chain, reifies that chain's implication/`⊥`
skeleton into a closed `PropForm`, decides it with the kernel, and rebuilds the verdict as native
derivation data. The fixtures below are the shapes the closer is required to close, plus the
interleavings that show it composes with the rest of the mode. The refusal paths are pinned in
`ErrorTest.lean`, not here.

## Why every fixture carries `noncomputable`

`lclose` routes through `tautologyDerivableFc'`, which is itself `noncomputable` -- it lifts a
`Base`-level Kalmar derivation, and that derivation's construction reaches
`Classical.propDecidable` through the deduction theorem. A plain `example` over this closer
therefore fails to compile with "consider marking it as 'noncomputable' because it depends on
'FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'', which is
'noncomputable'" (measured). The keyword is not a weakening of the result: `PropForm.isTaut`
stays computable and kernel-reduced, as `PropForm.lean`'s own noncomputability note records, and
the closer's axiom profile is pinned at `[propext, Classical.choice, Quot.sound]` in
`AxiomAuditTest.lean`.

## The opaque-leaf reading these fixtures depend on

`□`, `Until` and `Since` subformulas are reified as opaque variables, so `lclose` closes a leaf
that is propositionally valid *treating them as atoms*. The `A.box`/`A.untl B` fixture below is
therefore a propositional modus ponens whose premises happen to be modal, not a modal step; a
leaf needing a genuine modal or temporal step is refused.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.CloseTest

variable {fc : FrameClass} (Γ : Context) (A B : Formula)

/-! ## The leaf shapes

Six shapes: the assumption-discharge case, a closed tautology, derived connectives on both sides
of the turnstile, opaque modal and temporal subformulas, and the two abstract-context cases where
the object context cannot be enumerated at all.
-/

-- The discharge case: the assumptions become an implication chain, the chain is decided, and the
-- assumptions are re-applied by modus ponens inside the goal's own context.
noncomputable example : [A, A.imp B] ⊢[fc] B := by lclose

-- A closed tautology needs no discharge: the nil-weakening path alone closes it.
noncomputable example : ([] : Context) ⊢[fc] A.imp (B.imp A) := by lclose

-- Derived connectives on both sides unfold into the implication/bottom skeleton before
-- reification, so no `and`/`or` rule is needed.
noncomputable example : [A.and B] ⊢[fc] B.or A := by lclose

-- `□` and `Until` subformulas are reified as opaque variables, which leaves a propositional
-- modus ponens the closer can decide.
noncomputable example : [A.box, A.box.imp (A.untl B)] ⊢[fc] A.untl B := by lclose

-- An abstract context cannot be enumerated, so nothing is discharged; the leaf still closes
-- because its own conclusion is a tautology.
noncomputable example : Γ ⊢[fc] A.imp (B.imp A) := by lclose

-- An abstract tail behind a concrete head degrades the same way, rather than refusing.
noncomputable example : (A :: Γ) ⊢[fc] A.imp A := by lclose

/-! ## Interleaving with the rest of the mode

The closer is a leaf closer, so what matters is that it composes: after the mode has named the
assumptions, after the mode has introduced implications, and standing alone.
-/

-- After `lstart`, which names the assumptions without changing the judgment.
noncomputable example : [A.and B] ⊢[fc] B.or A := by
  lstart
  lclose

-- After two `lintro`s, whose deduction-theorem route has already reshaped the context.
noncomputable example : ([] : Context) ⊢[fc] A.imp ((A.imp B).imp B) := by
  lintro hA
  lintro hAB
  lclose

-- Standing alone on a closed tautology, with no preceding tactic.
noncomputable example : ([] : Context) ⊢[fc] A.imp A := by lclose

end BimodalTest.Automation.ProofMode.CloseTest
