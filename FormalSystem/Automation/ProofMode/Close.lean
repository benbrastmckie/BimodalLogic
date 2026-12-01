/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Meta
import FormalSystem.Metalogic.Decidability.Propositional.Tactic
import FormalSystem.Metalogic.Decidability.ProofExtraction
import FormalSystem.ProofSystem.Substitution

/-!
# Closing leaves of a native derivation

The proof mode builds structure; this module closes the leaves. `lclose` reads the goal's native
judgment, discharges its enumerable object assumptions into an implication chain, and then tries
TWO arms on that chain, in this order:

1. **The propositional arm.** Reflect the chain's implication/`⊥` skeleton into a closed
   `PropForm`, decide tautologyhood with the kernel, and reassemble the verdict as native
   derivation data through the proved `tautologyDerivableFc'`. `□`, `Until` and `Since`
   subformulas are reified as opaque variables here, so this arm closes a leaf that is
   propositionally valid *treating them as atoms*; its axiom profile is
   `[propext, Classical.choice, Quot.sound]`.
2. **The compositional-builder arm**, entered only when the propositional verdict is not
   `true`. Ground-reify the chain over fresh reserved atoms, run
   `Metalogic.Decidability.buildCompositionalProof` on the resulting closed formula, consume the
   `Option` in the kernel, and transport the derivation back along `DerivationTree.substNil`,
   lifting from `FrameClass.Base` by `FrameClass.base_le`. This arm closes genuinely modal and
   temporal leaves — necessitation of a provable body, the derived theorems `matchDerived`
   admits — and measures lighter, at `[propext, Quot.sound]`.

Both arms end in the SAME tail: `DerivationTree.weakening` back into the goal's object context,
and one `DerivationTree.modus_ponens` per discharged assumption. Nothing semantic stands in for a
derivation in either, and neither verdict is read by a compiled evaluator: the propositional one
reduces `PropForm.isTaut` and the builder one reduces `Option.isSome`, both in the kernel. A leaf
neither arm closes is refused with a message rather than half-proved.

A TM⁺ goal is refused before either arm, and through a different mechanism: the reflective
transfer behind the propositional arm is stated for TM only, so TM⁺ declares no
`PropositionalClosure` instance, synthesis fails, and that CAUGHT failure is the refusal. No
language tag is compared here, and the message's variable half is read off the goal's own
`Boolean` instance, so a further calculus reaches the same arm and names itself.

The tautology verdict is read here, by reducing `PropForm.isTaut` before any proof term is built,
rather than by catching a failure out of `PropDecide.mkIsTautProof`: that helper elaborates
`by decide` through `elabTermEnsuringType`, which postpones the tactic, so its failure is logged
rather than thrown and a placeholder is substituted in the assigned term. The builder arm reads
its own verdict the same way and for the same reason.

## The two `Automation → Metalogic` import edges

This module reaches `Metalogic` twice, and both edges are legitimate for the one reason
`PropositionalClosure`'s own docstring records at length: `Automation` and `Metalogic` are both
layer 3 in `scripts/measure-refactor-partitions.py`'s `LAYERS`, so the edge is INTRA-layer and
contributes nothing to `scripts/check-metalogic-cycles.sh` assertion B's upward set. The first
edge is `Metalogic.Decidability.Propositional.Tactic`, whose `tautologyDerivableFc'` is the
propositional arm's transfer. The second is `Metalogic.Decidability.ProofExtraction`, whose
`buildCompositionalProof` is the builder arm's. `ProofSystem.Substitution` is a third new import
but not a third edge: `ProofSystem` is below `Automation`, and `DerivationTree.substNil` is the
builder arm's transport off its fresh concrete atoms.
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

/-- Fuel handed to `buildCompositionalProof` by the builder arm.

Measured on this toolchain, under the default heartbeat budget: `□⁵⁰(p → p)` closes at fuel 60,
and so does a 50-link implication chain, while `□²⁰(p → p)` DECLINES at fuel 20. Fuel, not
heartbeats, is therefore the binding limit on this arm, which is why it carries no
resource-ceiling guard and no refusal of its own. Recorded here as a measurement on this
toolchain, in the way `maxDistinctLeaves` records its own ceiling, and not as a theorem: a reader
on a different toolchain should re-derive it rather than inherit it. -/
private def builderFuel : Nat := 60

/-- The reserved atom base every fresh ground leaf carries.

Reserved, and that is what makes collision impossible rather than merely unlikely: `groundReify`
abstracts the goal's `Formula.atom` applications too, so no atom of the original goal survives
into the ground formula and no original atom can ever equal a fresh one. -/
private def groundLeafBase : String := "lcloseGroundLeaf"

/-- Fold an assumption list and a conclusion into the object implication `e₀ → ⋯ → eₙ → φ`. -/
private def implicationChain (entries : Array Expr) (formula : Expr) : MetaM Expr := do
  let mut result := formula
  for entry in entries.reverse do
    result ← mkAppM ``FormalSystem.Syntax.Formula.imp #[entry, result]
  return result

/-- The `i`-th fresh ground leaf, as an `Atom` expression. -/
private def groundAtom (i : Nat) : MetaM Expr := do
  let index ← mkAppOptM ``Option.some #[some (mkConst ``Nat), some (mkNatLit i)]
  mkAppM ``FormalSystem.Syntax.Atom.mk #[mkStrLit groundLeafBase, index]

/-- Reify a `Formula` expression into a CLOSED `Formula` expression over fresh reserved atoms,
accumulating the abstracted subterms into `leafRef` in index order.

The same shape as `PropDecide.reify`, with `box`/`untl`/`snce` moved out of the opaque case and
into the recursive one: all six primitive constructors recurse, and every maximal
non-constructor subterm — **including a `Formula.atom` application** — is abstracted to a fresh
`Atom.mk groundLeafBase (some i)`, deduplicated by structural `Expr` equality after `whnf`
(NOT `isDefEq`, which can loop on metavariables). Abstracting the atoms too is what rules out a
collision between an original atom and a fresh one.

`whnf` is also what unfolds the derived connectives — `neg`, `and`, `or`, `allFuture`, `allPast`,
`next`, `always` — into the primitive form `matchAxiom` and `matchDerived` pattern-match on.

Why a ground formula at all: `DecidableEq Formula` cannot reduce on an `fvar`, so
`(buildCompositionalProof (A.imp B) fuel).isSome` reduces to neither `true` nor `false` for
schematic `A`/`B`, and every proof-mode goal is schematic. Running the builder on the ground image
and transporting back along `DerivationTree.substNil` is what removes that blocker. -/
private partial def groundReify (e : Expr) (leafRef : IO.Ref (Array Expr)) : MetaM Expr := do
  let e ← whnf e
  let fn := e.getAppFn
  let args := e.getAppArgs
  if fn.isConstOf ``FormalSystem.Syntax.Formula.bot && args.size == 0 then
    return mkConst ``FormalSystem.Syntax.Formula.bot
  else if fn.isConstOf ``FormalSystem.Syntax.Formula.imp && args.size == 2 then
    mkAppM ``FormalSystem.Syntax.Formula.imp
      #[← groundReify args[0]! leafRef, ← groundReify args[1]! leafRef]
  else if fn.isConstOf ``FormalSystem.Syntax.Formula.box && args.size == 1 then
    mkAppM ``FormalSystem.Syntax.Formula.box #[← groundReify args[0]! leafRef]
  else if fn.isConstOf ``FormalSystem.Syntax.Formula.untl && args.size == 2 then
    mkAppM ``FormalSystem.Syntax.Formula.untl
      #[← groundReify args[0]! leafRef, ← groundReify args[1]! leafRef]
  else if fn.isConstOf ``FormalSystem.Syntax.Formula.snce && args.size == 2 then
    mkAppM ``FormalSystem.Syntax.Formula.snce
      #[← groundReify args[0]! leafRef, ← groundReify args[1]! leafRef]
  else
    let leaves ← leafRef.get
    let index ←
      match leaves.findIdx? (· == e) with
      | some index => pure index
      | none =>
        leafRef.modify (·.push e)
        pure leaves.size
    mkAppM ``FormalSystem.Syntax.Formula.atom #[← groundAtom index]

/-- The substitution that carries the ground formula back to the schematic one: an
`Atom → Formula` lambda as a nested `ite` chain over the fresh reserved atoms, with
`Formula.atom q` as the final fallthrough.

The shape `BimodalLib/Theorems/Enumerated/Base.lean`'s generated substitutions already use. Its
`DecidableEq Atom` tests all reduce, because every condition compares a bound variable against a
CONCRETE atom, which is why `substF σ φ₀` lands definitionally on the schematic target and the
transported term needs a type ascription rather than a `simp only [substF, …, reduceIte]` step. -/
private def groundSubst (leaves : Array Expr) : MetaM Expr := do
  let formulaType := mkConst ``FormalSystem.Syntax.Formula
  withLocalDeclD `q (mkConst ``FormalSystem.Syntax.Atom) fun q => do
    let mut body ← mkAppM ``FormalSystem.Syntax.Formula.atom #[q]
    for offset in [0:leaves.size] do
      let index := leaves.size - 1 - offset
      let condition ← mkEq q (← groundAtom index)
      body ← mkAppOptM ``ite
        #[some formulaType, some condition, none, some leaves[index]!, some body]
    mkLambdaFVars #[q] body

/-- Try to close the nil-context derivation of `chain` through the compositional builder.

TM-ONLY, INTRINSICALLY, and not by a test performed here: the arm consumes
`buildCompositionalProof`, which is typed at `DerivationTree` over `Formula`, so there is no TM⁺
reading of it to gate on. The existing `Judgment.propositionalClosure?` instance test in
`closeLeaf` already functions as "this goal is TM" and already fires first, so this arm needs no
second capability class and the frontend-abstraction record that rewrites this elaborator carries
none. The `maxDistinctLeaves` ceiling also fires before either arm, so a ≥16-leaf goal is refused
even where the builder could have closed it.

Returns `none` on a decline rather than throwing, so that `closeLeaf` keeps ownership of its
third and last refusal message: a ground decline reduces promptly to `false` by `rfl` (measured),
so the arm reports rather than aborts. -/
private def builderClosedTerm? (judgment : Judgment) (chain nilType : Expr) :
    MetaM (Option Expr) := do
  let leafRef ← IO.mkRef (#[] : Array Expr)
  let ground ← groundReify chain leafRef
  let builder ← mkAppM ``FormalSystem.Metalogic.Decidability.buildCompositionalProof
    #[ground, mkNatLit builderFuel]
  let isSome ← mkAppM ``Option.isSome #[builder]
  unless (← withDefault <| whnf isSome).isConstOf ``Bool.true do
    return none
  let witness ← mkExpectedTypeHint (← mkEqRefl (mkConst ``Bool.true))
    (← mkEq isSome (mkConst ``Bool.true))
  let extracted ← mkAppOptM ``Option.get #[none, some builder, some witness]
  let substituted ← mkAppM ``FormalSystem.ProofSystem.DerivationTree.substNil
    #[← groundSubst (← leafRef.get), extracted]
  let lifted ← mkAppM ``FormalSystem.ProofSystem.DerivationTree.lift
    #[← mkAppM ``FormalSystem.ProofSystem.FrameClass.base_le #[judgment.frame], substituted]
  return some (← mkExpectedTypeHint lifted nilType)

/-- Close a leaf of a native TM derivation goal, through either of two arms.

Discharges the goal's enumerable object assumptions into an implication chain, then tries the
propositional arm on that chain — reify its implication/`⊥` skeleton, decide it with the kernel,
rebuild through `tautologyDerivableFc'` — and, only if that verdict is not `true`, the
compositional-builder arm, which grounds the chain over fresh reserved atoms, runs
`buildCompositionalProof`, and transports the result back along `DerivationTree.substNil`. Both
arms feed the same weakening-and-modus-ponens tail.

The ORDER is forced rather than preferred: the builder route reaches a lighter axiom profile and
does not go through `tautologyDerivableFc'`, so putting it first would reroute the existing
pinned propositional profiles in `AxiomAuditTest.lean` off that transfer and change what they
measure.

An object context that cannot be enumerated discharges nothing and takes the plain nil-weakening
path, which still closes a leaf whose own conclusion either arm can prove. -/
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
  let nil ← mkListLit (mkConst ``FormalSystem.Syntax.Formula) []
  let nilType ← derivationType judgment nil chain
  let mut proof ←
    if verdict.isConstOf ``Bool.true then
      let tautProof ← PropDecide.mkIsTautProof skeleton
      let env ← PropDecide.mkEnvExpr leaves
      let closed ← mkAppM ``tautologyDerivableFc' #[skeleton, tautProof, env, judgment.frame]
      mkExpectedTypeHint closed nilType
    else
      -- The builder fallback, and the SAME message when it declines too: the goals that reach it
      -- are exactly the ones that receive this message today, and the measured absence of a
      -- heartbeat ceiling on the builder (fuel is the binding limit) leaves no second refusal to
      -- report. Occurrence 3 of 3 in this declaration; the manifest keys sites by enclosing
      -- declaration and ordinal, so this one stays here rather than moving into the helper.
      match ← builderClosedTerm? judgment chain nilType with
      | some closed => pure closed
      | none =>
        throwError "lclose cannot close this leaf: its propositional skeleton is not a tautology, \
          so no propositional closer applies"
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
