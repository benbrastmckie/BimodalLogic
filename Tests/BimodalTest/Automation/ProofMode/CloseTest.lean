/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# Leaf closing acceptance tests

`lclose` discharges the goal's enumerable object assumptions into an implication chain and then
tries two arms on that chain in a fixed order: the **propositional arm** (reify the chain's
implication/`⊥` skeleton into a closed `PropForm`, decide it with the kernel, rebuild through
`tautologyDerivableFc'`), and, only when that verdict is not `true`, the **compositional-builder
arm** (ground-reify the chain over fresh reserved atoms, run `buildCompositionalProof`, transport
back along `DerivationTree.substNil`). The fixtures below are the shapes each arm is required to
close, plus the interleavings that show the closer composes with the rest of the mode. The
refusal paths are pinned in `ErrorTest.lean`, not here.

## Why the propositional arm's fixtures carry `noncomputable`

The keyword is required of the propositional arm and **not** of the builder arm, which is why the
two sections below differ. The propositional arm routes through `tautologyDerivableFc'`, which is
itself `noncomputable` -- it lifts a `Base`-level Kalmar derivation, and that derivation's
construction reaches `Classical.propDecidable` through the deduction theorem. A plain `example`
over that arm therefore fails to compile with "consider marking it as 'noncomputable' because it
depends on 'FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'', which is
'noncomputable'" (measured). The keyword is not a weakening of the result: `PropForm.isTaut`
stays computable and kernel-reduced, as `PropForm.lean`'s own noncomputability note records, and
that arm's axiom profile is pinned at `[propext, Classical.choice, Quot.sound]` in
`AxiomAuditTest.lean`.

The builder arm reaches `tautologyDerivableFc'` on no path at all: it consumes
`buildCompositionalProof`, which is computable, and `matchDerived` beneath it admits only
computable derived theorems. Its fixtures therefore compile WITHOUT the keyword (measured), and
its profile is the lighter `[propext, Quot.sound]`, pinned in `AxiomAuditTest.lean` as well.

## The opaque-leaf reading, and which arm it is a reading of

In the PROPOSITIONAL arm, `□`, `Until` and `Since` subformulas are reified as opaque variables,
so that arm closes a leaf that is propositionally valid *treating them as atoms*. The
`A.box`/`A.untl B` fixture in the first section is therefore a propositional modus ponens whose
premises happen to be modal, not a modal step.

That reading is **not** universal, and the second section is what makes the difference
checkable. The BUILDER arm recurses through all six primitive constructors instead of stopping at
`imp`/`⊥`, so a leaf whose proof needs a genuine modal or temporal step is no longer refused
outright: it is refused only when the builder declines too. Each fixture in the second section is
a goal whose reified propositional skeleton is `var 0` or `var 0 → var 1` -- non-tautologies, so
the propositional arm declines on every one of them, and the fixture asserts a capability rather
than restating one.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.CloseTest

variable {fc : FrameClass} (Γ : Context) (A B : Formula)

/-! ## Propositional leaves

Six shapes, all closed by the FIRST arm: the assumption-discharge case, a closed tautology,
derived connectives on both sides of the turnstile, opaque modal and temporal subformulas, and the
two abstract-context cases where the object context cannot be enumerated at all.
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

/-! ## Non-propositional leaves

Three shapes the propositional arm declines and the compositional-builder arm closes. Each is a
goal whose reified skeleton is a non-tautology -- `(PropForm.var 0).isTaut` and
`((PropForm.var 0).imp (PropForm.var 1)).isTaut` both reduce to `false` (measured) -- so each
fixture asserts a capability the first arm does not have, rather than restating one it does.

No fixture here carries `noncomputable`, and that is itself the assertion: the builder route
reaches `tautologyDerivableFc'` on no path, so the keyword the section above explains is not
required of this one. Adding it would not be a formatting preference but a false claim about the
route.

The derivation each one yields is native throughout: a kernel-reduced `Option.get` of
`buildCompositionalProof`'s result, transported by `DerivationTree.substNil` off its fresh
concrete atoms, lifted from `FrameClass.Base` by `FrameClass.base_le`, and finished by the same
`weakening`/`modus_ponens` tail the first arm uses. Nothing semantic stands in anywhere, and no
`native_decide` is emitted.
-/

-- Modal necessitation: the body `A → A` is provable, so `□(A → A)` is, by the builder's `box`
-- strategy over its identity strategy. A genuine modal step, not an opaque propositional one.
example : ([] : Context) ⊢[fc] (A.imp A).box := by lclose

-- The same necessitation under a discharged assumption. This exercises three things at once: the
-- builder's `A → B`-where-`B`-is-provable strategy on the chain `A → □(B → B)`, the shared
-- `weakening` back into the object context, and the one `modus_ponens` that re-applies the
-- assumption.
example : [A] ⊢[fc] (B.imp B).box := by lclose

-- A temporal leaf: `□A → G(□A)` is the TF derived theorem, which `matchDerived` admits directly.
-- `allFuture` is notation for a right-hand side over the primitives, and the builder arm's ground
-- reifier unfolds it to that primitive form before matching, which is what lets the derived
-- theorem be recognised at all.
example : ([] : Context) ⊢[fc] A.box.imp (A.box.allFuture) := by lclose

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
