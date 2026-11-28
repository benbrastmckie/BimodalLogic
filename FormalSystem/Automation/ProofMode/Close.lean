/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Meta
import FormalSystem.Metalogic.Decidability.Propositional.Tactic

/-!
# Closing propositional leaves of a native derivation

The proof mode builds structure; this module closes the leaves whose remaining content is
propositional. `lclose` reads the goal's native judgment, discharges its enumerable object
assumptions into an implication chain, reflects that chain's implication/`⊥` skeleton into a
closed `PropForm`, decides tautologyhood with the kernel, and reassembles the verdict as native
derivation data: the proved `tautologyDerivableFc'`, `DerivationTree.weakening` back into the
goal's object context, and one `DerivationTree.modus_ponens` per discharged assumption. Nothing
semantic stands in for a derivation, and the tautology verdict is read by the kernel alone: no
step delegates to a compiler-evaluated decision procedure, so the closer's axiom profile stays at
`[propext, Classical.choice, Quot.sound]`.

`□`, `Until` and `Since` subformulas are reified as opaque variables, so a leaf whose proof needs
a modal or temporal step is not a leaf this closer can close: it is refused with a message rather
than half-proved. A TM⁺ goal is refused for the same reason — the reflective closer behind this
one is stated for TM only.

The tautology verdict is read here, by reducing `PropForm.isTaut` before any proof term is built,
rather than by catching a failure out of `PropDecide.mkIsTautProof`: that helper elaborates
`by decide` through `elabTermEnsuringType`, which postpones the tactic, so its failure is logged
rather than thrown and a placeholder is substituted in the assigned term.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

open FormalSystem.Tactic.FormulaSyntax (Language)

open FormalSystem.Metalogic.Decidability.Propositional

/-- Ceiling on the number of distinct opaque subformulas the closer reifies.

The kernel decision on `PropForm.isTaut` is exponential in distinct leaves. Measured on this
toolchain under default options: 13 leaves 5s, 14 leaves 10s, 15 leaves 17s, and 16 leaves aborts
with `(deterministic) timeout at whnf, maximum number of heartbeats (200000)`. The closer refuses
at 16 or more so that the failure is its own message rather than a kernel abort. -/
private def maxDistinctLeaves : Nat := 15

/-- Fold an assumption list and a conclusion into the object implication `e₀ → ⋯ → eₙ → φ`. -/
private def implicationChain (entries : Array Expr) (formula : Expr) : MetaM Expr := do
  let mut result := formula
  for entry in entries.reverse do
    result ← mkAppM ``FormalSystem.Syntax.Formula.imp #[entry, result]
  return result

/-- Close a propositional leaf of a native TM derivation goal.

Discharges the goal's enumerable object assumptions into an implication chain, reifies that
chain's propositional skeleton, decides it with the kernel, and rebuilds the result as native
derivation data. An object context that cannot be enumerated discharges nothing and takes the
plain nil-weakening path, which still closes a leaf whose own conclusion is a tautology. -/
private def closeLeaf : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  unless judgment.language == Language.tm do
    throwError "lclose closes TM goals only; this goal is a TM⁺ derivation, which has no \
      propositional closer yet"
  let entries : Array Expr ←
    try
      contextEntries judgment.context
    catch _ =>
      pure #[]
  let chain ← implicationChain entries judgment.formula
  let leafRef ← IO.mkRef (#[] : Array Expr)
  let skeleton ← PropDecide.reify chain leafRef
  let leaves ← leafRef.get
  if leaves.size > maxDistinctLeaves then
    throwError "lclose refuses a leaf with {leaves.size} distinct opaque subformulas: the kernel \
      decision is exponential and the limit is {maxDistinctLeaves}"
  let verdict ← withDefault <| whnf (← mkAppM ``PropForm.isTaut #[skeleton])
  unless verdict.isConstOf ``Bool.true do
    throwError "lclose cannot close this leaf: its propositional skeleton is not a tautology, so \
      no propositional closer applies"
  let tautProof ← PropDecide.mkIsTautProof skeleton
  let env ← PropDecide.mkEnvExpr leaves
  let nil ← mkListLit (mkConst ``FormalSystem.Syntax.Formula) []
  let closed ← mkAppM ``tautologyDerivableFc' #[skeleton, tautProof, env, judgment.frame]
  let mut proof ← mkExpectedTypeHint closed (← derivationType judgment nil chain)
  unless isNilContext judgment.context do
    let inclusion ← mkAppM ``List.nil_subset #[judgment.context]
    proof ← mkAppM ``FormalSystem.ProofSystem.DerivationTree.weakening
      #[nil, judgment.context, chain, proof, inclusion]
  for entry in entries do
    proof ← modusPonens judgment proof (← assumptionProof judgment entry)
  goal.assign proof
  replaceMainGoal []

/-- Close a propositional leaf: discharge the enumerable object assumptions, decide the
implication skeleton with the kernel, and reassemble a native derivation. -/
syntax (name := lclose) "lclose" : tactic

elab_rules : tactic
  | `(tactic| lclose) => closeLeaf

end FormalSystem.Automation.ProofMode
