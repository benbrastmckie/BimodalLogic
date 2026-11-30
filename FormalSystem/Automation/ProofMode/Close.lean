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
than half-proved. A TM⁺ goal is refused for a different reason, and through a different
mechanism: the reflective transfer behind this closer is stated for TM only, so TM⁺ declares no
`PropositionalClosure` instance, synthesis fails, and that CAUGHT failure is the refusal. No
language tag is compared here, and the message's variable half is read off the goal's own
`Boolean` instance, so a further calculus reaches the same arm and names itself.

The tautology verdict is read here, by reducing `PropForm.isTaut` before any proof term is built,
rather than by catching a failure out of `PropDecide.mkIsTautProof`: that helper elaborates
`by decide` through `elabTermEnsuringType`, which postpones the tactic, so its failure is logged
rather than thrown and a placeholder is substituted in the assigned term.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Decidability.Propositional (PropForm tautologyDerivableFc')

/-- The reflective propositional leaf-closer capability, in a class of its own rather than among
`Boolean`'s fields or as an optional member of it.

A SEPARATE CLASS, and the reason is the diagnostic rather than the axiom profile. A calculus
that lacks this capability declares no instance, so synthesis genuinely FAILS and the `lclose`
elaborator can catch that failure and report it as instance absence — which is what makes the
refusal correct for a later calculus with no elaborator edit, where an optional `none`-valued
member would have required one. `ConjElim` and the temporal capability classes are siblings for
the measured axiom-profile reason instead; this one is a sibling for the refusal mechanism.

**What the field asserts, and why `Boolean` does not already imply it.** Every `Boolean`
instance proves the classical implication/`⊥` tautologies one at a time, by hand. This field
asserts something strictly stronger and quite different in kind: that the calculus has a
REFLECTIVE transfer — a single schema taking any `PropForm` together with a kernel-checked
`isTaut` verdict to a closed derivation of its reflection. That is what `closeLeaf` below
consumes, and it exists for TM only, in
`FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'`. TM⁺ is refused not
for lacking propositional completeness but for lacking that transfer.

The statement is signature-generic because `PropForm` names only `var`, `fls` and `imp`:
`PropForm.denoteSig` reflects into any carrier with the two connectives, and
`PropForm.denote_eq_denoteSig` records that it is `denote` at `Formula`.

**WHY THIS CLASS IS SITED HERE AND NOT IN `Theorems/ProofMode/Boolean.lean`**, where every other
interface class lives. Its field's content IS a Metalogic result — Kalmár's construction for the
implicational fragment — so any module stating it must be allowed to reach
`FormalSystem.Metalogic.Decidability.Propositional`. `Theorems` is layer 2 and `Metalogic` is
layer 3, so a class in `Theorems/ProofMode/` reaching it is an UPWARD edge that
`scripts/check-metalogic-cycles.sh` assertion B refuses; measured, siting the class in
`Boolean.lean` and its TM instance in `Instances/TM.lean` produced exactly two surplus edges
there. `Automation` is layer 3, BESIDE `Metalogic` rather than above it, so the edge is
intra-layer here and this module already carries it. The architectural cost is real and worth
stating: a further calculus's instance of THIS class must also be declared at the Automation
layer rather than in its own `Instances/` module, unlike every other interface class. That cost
is intrinsic to a capability whose content is a Metalogic theorem, not a consequence of the
siting. -/
class PropositionalClosure (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- The reflective transfer: a kernel-checked tautology verdict on a `PropForm` yields a closed
  derivation of that form's reflection, at every frame class and under every environment. -/
  tautology : ∀ {fc : FrameClass} (p : PropForm) (env : Nat → L),
    p.isTaut = true → D fc [] (p.denoteSig env)

/-- TM's reflective leaf-closer capability instance, and the ONLY instance of this class in the
project. `tautologyDerivableFc'` is the transfer; `denote_eq_denoteSig` rewrites its conclusion
into the class's signature-generic form.

TM⁺ deliberately declares no counterpart. That absence is the whole mechanism by which `lclose`
refuses a TM⁺ goal: synthesis fails, the elaborator catches the failure, and the message names
the goal's own calculus through its `Boolean` instance rather than comparing a language tag. -/
noncomputable instance instPropositionalClosureTM :
    PropositionalClosure Formula DerivationTree where
  tautology {fc} p env h := by
    rw [← PropForm.denote_eq_denoteSig]
    exact tautologyDerivableFc' p h env fc

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

open FormalSystem.Metalogic.Decidability.Propositional

/-- Whether the goal's calculus has the reflective propositional leaf-closer capability.

Instance ABSENCE is the capability test, and the catch is what makes it a reportable refusal:
a calculus with no `PropositionalClosure` instance fails synthesis, this returns `none`, and
`closeLeaf` names the goal's own calculus through its `Boolean` instance rather than comparing a
language tag. The raw `synthInstance` error is never leaked.

Resolution hangs off the same carrier slots as every other goal-derived instance lookup, so it
does not depend on a native-constructor lookup failing — under the goal-derived structural-step
route those constructors resolve no instance at all and would never fail for a calculus that
merely lacks this capability.

Sited in this module rather than in `Meta.lean` beside the other accessors, because the class it
resolves is sited here too, for the layering reason that class's own docstring records. -/
def Judgment.propositionalClosure? (judgment : Judgment) : MetaM (Option Expr) := do
  try
    return some (← mkAppOptM ``FormalSystem.Theorems.ProofMode.PropositionalClosure.tautology
      ((← judgment.carrierSlots) ++ #[none]))
  catch _ => return none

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
  -- Capability by instance ABSENCE, not by a language comparison. The variable half of the
  -- message is the goal's own calculus, read off its `Boolean` instance, so a further calculus
  -- reaches this arm and names itself correctly with no edit here. "TM" in the fixed half names
  -- the calculus the reflective kernel in `Metalogic.Decidability.Propositional.Kalmar` is
  -- stated for, which is a fact about this closer rather than a test on the goal.
  if (← judgment.propositionalClosure?).isNone then
    throwError "lclose closes TM goals only; this goal is a {← judgment.languageName} \
      derivation, which has no propositional closer yet"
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
