/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.TemporalZTime

/-!
# The `liveness` tactic family: present-inclusive leads-to, invariance and progress

The strict temporal operators are irreflexive, so the strict progress guarantee
`G(φ → Fψ)` that `lprogress` composes says nothing about the present point. The standard
TLA/UNITY safety and liveness rules that DO speak about the present are stated over the
present-inclusive operators instead:

* `G'A = A ∧ G A` and `H'A = A ∧ H A`, the present-inclusive universals;
* `F'A = A ∨ F A` and `P'A = A ∨ P A`, the present-inclusive existentials;
* `φ ↝ ψ = G'(φ → F'ψ)`, present-inclusive leads-to.

The rules are proved once each, generically over a direction, in
`FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`; present-inclusive invariance is
`Discrete.weakInvariant` in `FormalSystem/Theorems/ProofMode/TemporalZTime.lean`. Every tactic
here assembles those proved rules and native derivation constructors only. The strict layer is
not duplicated: `lleadsto of_strict` is the bridge to it, and `lprogress using/cases/trans/
consequence` go on composing the strict form underneath.

## The tactic surface

| Command | Goal | Obligations left |
|---|---|---|
| `lleadsto refl` | `φ ↝ φ` | none |
| `lleadsto of_imp` | `φ ↝ ψ` | `G'(φ → ψ)` |
| `lleadsto of_strict using h` | `φ ↝ ψ`, `h : G(φ → Fψ)` | the present instance `φ → Fψ` |
| `lleadsto trans using h` | `φ ↝ χ`, `h : φ ↝ ψ` | `ψ ↝ χ` |
| `lleadsto cases` | `(φ₁ ∨ φ₂) ↝ ψ` | `φ₁ ↝ ψ` and `φ₂ ↝ ψ` |
| `lleadsto consequence using h` | `φ' ↝ ψ'`, `h : φ ↝ ψ` | `G'(φ' → φ)` and `G'(ψ → ψ')` |
| `linvariant weak future/past` | `A ∧ G A` | `A`, `A → X A`, `G(A → X A)` |
| `lprogress wf using [h₁, …, hₙ]` | `(a₁ ∨ ⋯ ∨ aₙ ∨ ⊥) ↝ ψ` | none |

`lprogress wf` is the FINITE-FAMILY (lattice) form of well-founded progress, which is the whole
of it: the object language has no quantifiers, so there is no ordinal-indexed schema to offer.
The family is given HEAD-GREATEST, so `hᵢ` proves `aᵢ ↝ (ψ ∨ aᵢ₊₁ ∨ ⋯ ∨ aₙ ∨ ⊥)` — the goal, or
a strictly lower member.

## The tactic-level residual on the duality

Present-inclusive transitivity, consequence and well-founded progress need the duality
`¬F¬A → G A`, which `Tense` deliberately does not carry. The RULES take it as an explicit
hypothesis and so hold at every frame class; the TACTICS obtain it per language by projecting
`DiscreteStep.allOfNotEv` through `judgment.discreteStep?`, which is gated on the calculus having
integer-time data.

The residual is therefore real and is recorded rather than hidden: `lleadsto trans`,
`lleadsto consequence` and `lprogress wf` are available only at a calculus with a
`TemporalDiscrete` instance, even though the rules they apply are frame-polymorphic. Both
existing calculi have one. The alternative — a duality field on `Tense` or on the
`TemporalBoolean` class — was rejected because it would contradict `Tense`'s own stated design
and would force an unmeasured double-negation derivation at TM⁻, where `someFuture` is derived
rather than primitive. A later record adding a dedicated duality bundle can re-point this module
without touching a single rule.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

/-- The present-inclusive leads-to rules, in the namespace they are proved in. -/
private def livenessRule (rule : Name) : Name :=
  ``FormalSystem.Theorems.ProofMode.TemporalBoolean ++ rule

/-! ## Reading and building the present-inclusive forms -/

/-- `G'A` / `H'A`, built from the goal calculus's own operators. -/
private def weakAllOf (judgment : Judgment) (past : Bool) (A : Expr) : MetaM Expr := do
  formulaApp judgment.language `and
    #[A, ← formulaApp judgment.language (if past then `allPast else `allFuture) #[A]]

/-- `F'A` / `P'A`, built from the goal calculus's own operators. -/
private def weakEvOf (judgment : Judgment) (past : Bool) (A : Expr) : MetaM Expr := do
  formulaApp judgment.language `or
    #[A, ← formulaApp judgment.language (if past then `somePast else `someFuture) #[A]]

/-- `φ ↝ ψ`, built from the goal calculus's own operators. -/
private def leadsToOf (judgment : Judgment) (past : Bool) (φ ψ : Expr) : MetaM Expr := do
  weakAllOf judgment past
    (← formulaApp judgment.language `imp #[φ, ← weakEvOf judgment past ψ])

/-- A present-inclusive leads-to statement, with the direction it is stated in. -/
private structure LeadsToW where
  /-- `true` for the past direction, `false` for the future. -/
  past : Bool
  /-- The source `φ`. -/
  source : Expr
  /-- The target `ψ`. -/
  target : Expr

/-- Read `G'(φ → F'ψ)` back off a formula, in either direction.

Structural throughout: the conjunction, the implication, the target disjunction and the scope are
each matched by the goal calculus's own operator name, and the two halves of the conjunction are
checked to agree, so a conjunction that merely looks like one is rejected rather than misread. -/
private def leadsToW? (judgment : Judgment) (formula : Expr) : MetaM (Option LeadsToW) := do
  let type := judgment.formulaType
  let some conjuncts ← operatorArgs? type `and 2 formula | return none
  let body := conjuncts[0]!
  let some imp ← operatorArgs? type `imp 2 body | return none
  let some disjuncts ← operatorArgs? type `or 2 imp[1]! | return none
  let read (past : Bool) : MetaM (Option LeadsToW) := do
    let eventual := if past then `somePast else `someFuture
    let universal := if past then `allPast else `allFuture
    let some strict ← operatorArgs? type eventual 1 disjuncts[1]! | return none
    unless ← isDefEq disjuncts[0]! strict[0]! do return none
    let some scopedBody ← operatorArgs? type universal 1 conjuncts[1]! | return none
    unless ← isDefEq scopedBody[0]! body do return none
    return some ⟨past, imp[0]!, disjuncts[0]!⟩
  if let some result ← read false then return result
  read true

/-- Require a present-inclusive leads-to statement. -/
private def requireLeadsToW (judgment : Judgment) (formula : Expr) : MetaM LeadsToW := do
  let some result ← leadsToW? judgment formula
    | throwError "expected a present-inclusive leads-to statement G'(φ → F'ψ), or a past mirror"
  return result

/-- One direction's discrete one-step bundle, read off the goal's own `TemporalDiscrete`
instance. The refusal reuses the integer-time wording the sibling ZTime tactics already use for
the same condition, rather than adding a second message for it; it is the only diagnostic site
in this module that no fixture can trigger, since both existing calculi declare the instance. -/
private def discreteBundleOf (judgment : Judgment) (past : Bool) : MetaM Expr := do
  let direction := if past then "Since" else "Until"
  let some bundle ← judgment.discreteStep? past
    | throwError "this calculus has no integer-time data for its {direction} operator"
  return bundle

/-- The duality `¬F¬A → G A` at the goal calculus, as the ∀-schema the rules take.

Projected from `DiscreteStep.allOfNotEv` and eta-expanded over the schema's own binders, so the
term handed to a rule is the unapplied schema rather than one instance of it. -/
private def dualityOf (judgment : Judgment) (past : Bool) : MetaM Expr := do
  let bundle ← discreteBundleOf judgment past
  withLocalDecl `fc' .implicit (mkConst ``FormalSystem.ProofSystem.FrameClass) fun frame =>
    withLocalDecl `A .default judgment.formulaType fun formula => do
      let body ← mkAppOptM ``FormalSystem.Theorems.ProofMode.DiscreteStep.allOfNotEv
        ((← judgment.carrierSlots) ++
          #[none, none, none, none, some bundle, some frame, some formula])
      mkLambdaFVars #[frame, formula] body

/-- This direction's `Tense` bundle, read off the goal's own `Temporal` instance. -/
private def directionOf (judgment : Judgment) (past : Bool) : MetaM Expr :=
  judgment.temporalField (if past then `past else `future)

/-! ## The leads-to tactics -/

private def leadsToReflGoal : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let shape ← requireLeadsToW judgment judgment.formula
  unless ← isDefEq shape.source shape.target do
    throwError "lleadsto refl expects a goal whose source and target agree"
  -- `mkAppOptM` with the frame supplied, not `mkAppM`: reflexivity is the one rule here with no
  -- premise, so nothing else determines its implicit frame class and `mkAppM` would return a
  -- term carrying a metavariable.
  finishTemporal goal (← mkAppOptM (livenessRule `leadsToRefl)
    ((← judgment.carrierSlots) ++ #[none, none, some judgment.frame,
      some (← directionOf judgment shape.past), some judgment.context, some shape.source]))

private def leadsToOfImpGoal : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let shape ← requireLeadsToW judgment judgment.formula
  let premise ← temporalPremiseGoal judgment (← weakAllOf judgment shape.past
    (← formulaApp judgment.language `imp #[shape.source, shape.target]))
  finishTemporal goal (← mkAppM (livenessRule `leadsToOfImp)
    #[← directionOf judgment shape.past, judgment.context, premise]) [premise.mvarId!]

private def leadsToOfStrictGoal (term : Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let shape ← requireLeadsToW judgment judgment.formula
  let given ← adaptProof (← elaborateProof term) judgment
  let universal := if shape.past then `allPast else `allFuture
  let eventual := if shape.past then `somePast else `someFuture
  let strict ← formulaApp judgment.language `imp
    #[shape.source, ← formulaApp judgment.language eventual #[shape.target]]
  unless ← isDefEq (← proofJudgment given).formula
      (← formulaApp judgment.language universal #[strict]) do
    throwError "lleadsto of_strict expects the goal's own persistent strict guarantee"
  let hNow ← temporalPremiseGoal judgment strict
  finishTemporal goal (← mkAppM (livenessRule `leadsToOfStrict)
    #[← directionOf judgment shape.past, judgment.context, hNow, given]) [hNow.mvarId!]

private def leadsToTransGoal (term : Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let wanted ← requireLeadsToW judgment judgment.formula
  let given ← adaptProof (← elaborateProof term) judgment
  let step ← requireLeadsToW judgment (← proofJudgment given).formula
  unless step.past == wanted.past && (← isDefEq step.source wanted.source) do
    throwError "lleadsto trans expects a first step with the goal's own source and direction"
  let second ← temporalPremiseGoal judgment
    (← leadsToOf judgment wanted.past step.target wanted.target)
  finishTemporal goal (← mkAppM (livenessRule `leadsToTransW)
    #[← directionOf judgment wanted.past, ← dualityOf judgment wanted.past,
      judgment.context, given, second]) [second.mvarId!]

private def leadsToCasesGoal : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let shape ← requireLeadsToW judgment judgment.formula
  let some cases ← operatorArgs? judgment.formulaType `or 2 shape.source
    | throwError "lleadsto cases expects a disjunctive source"
  let first ← temporalPremiseGoal judgment
    (← leadsToOf judgment shape.past cases[0]! shape.target)
  let second ← temporalPremiseGoal judgment
    (← leadsToOf judgment shape.past cases[1]! shape.target)
  finishTemporal goal (← mkAppM (livenessRule `leadsToDisj)
    #[← directionOf judgment shape.past, judgment.context, first, second])
    [first.mvarId!, second.mvarId!]

private def leadsToConsequenceGoal (term : Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let wanted ← requireLeadsToW judgment judgment.formula
  let given ← adaptProof (← elaborateProof term) judgment
  let have_ ← requireLeadsToW judgment (← proofJudgment given).formula
  let hPre ← temporalPremiseGoal judgment (← weakAllOf judgment wanted.past
    (← formulaApp judgment.language `imp #[wanted.source, have_.source]))
  let hPost ← temporalPremiseGoal judgment (← weakAllOf judgment wanted.past
    (← formulaApp judgment.language `imp #[have_.target, wanted.target]))
  finishTemporal goal (← mkAppM (livenessRule `leadsToConseqW)
    #[← directionOf judgment wanted.past, ← dualityOf judgment wanted.past,
      judgment.context, hPre, hPost, given]) [hPre.mvarId!, hPost.mvarId!]

/-! ## Present-inclusive invariance -/

/-- Read `G'A` / `H'A` back off a formula in a fixed direction, returning the body `A`.

A reader returning `Option` rather than three separate refusals: the conjunction, the scope and
the agreement of the two halves are three ways for the same condition to fail, so they share one
diagnostic site and one fixture rather than three of each. -/
private def weakAllBody? (judgment : Judgment) (past : Bool) (formula : Expr) :
    MetaM (Option Expr) := do
  let universal := if past then `allPast else `allFuture
  let some conjuncts ← operatorArgs? judgment.formulaType `and 2 formula | return none
  let some scopedBody ← operatorArgs? judgment.formulaType universal 1 conjuncts[1]!
    | return none
  unless ← isDefEq scopedBody[0]! conjuncts[0]! do return none
  return some conjuncts[0]!

private def weakInvariantGoal (past : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let universal := if past then `allPast else `allFuture
  let some body ← weakAllBody? judgment past judgment.formula
    | throwError "present-inclusive invariance requires a conjunctive A ∧ G A goal"
  let (frame, sideGoals) ← integerTimeGate judgment
  let bundle ← discreteBundleOf judgment past
  let opposite ← discreteBundleOf judgment !past
  let stepOperator := if past then `prev else `next
  let step ← formulaApp judgment.language `imp
    #[body, ← formulaApp judgment.language stepOperator #[body]]
  let hInit ← temporalPremiseGoal judgment body
  let hNow ← temporalPremiseGoal judgment step
  let hScope ← temporalPremiseGoal judgment
    (← formulaApp judgment.language universal #[step])
  let proof ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Discrete.weakInvariant
    ((← judgment.carrierSlots) ++ #[none, none, none, none, none, none, none, none,
      some bundle, some opposite, some frame, some judgment.context, some body,
      some hInit, some hNow, some hScope])
  finishTemporal goal proof
    (sideGoals ++ [hInit.mvarId!, hNow.mvarId!, hScope.mvarId!])

/-! ## Finite well-founded progress -/

/-- Read a `⊥`-terminated right-nested disjunction back as the family it is the `disj` of. -/
private partial def familyOf (judgment : Judgment) (formula : Expr) :
    MetaM (Option (Array Expr)) := do
  if ← isDefEq formula (← formulaApp judgment.language `bot #[]) then return some #[]
  let some disjuncts ← operatorArgs? judgment.formulaType `or 2 formula | return none
  let some tail ← familyOf judgment disjuncts[1]! | return none
  return some (#[disjuncts[0]!] ++ tail)

private def wfProgressGoal (terms : Array Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let shape ← requireLeadsToW judgment judgment.formula
  let some family ← familyOf judgment shape.source
    | throwError "lprogress wf expects a ⊥-terminated disjunction of the family as its source"
  unless terms.size == family.size do
    throwError "lprogress wf requires one premise per family member"
  let listNil ← mkAppOptM ``List.nil #[some judgment.formulaType]
  let mut familyExpr := listNil
  for member in family.reverse do
    familyExpr ← mkAppM ``List.cons #[member, familyExpr]
  let mut premises := mkConst ``PUnit.unit [Level.succ Level.zero]
  for term in terms.reverse do
    premises ← mkAppM ``Prod.mk #[← adaptProof (← elaborateProof term) judgment, premises]
  -- The frame is supplied rather than left to unification: at the EMPTY family the premise
  -- bundle is `PUnit.unit`, which mentions no frame class at all.
  finishTemporal goal (← mkAppOptM (livenessRule `wfProgress)
    ((← judgment.carrierSlots) ++ #[none, none, some judgment.frame, none,
      some (← directionOf judgment shape.past), some (← dualityOf judgment shape.past),
      some judgment.context, some shape.target, some familyExpr, some premises]))

/-! ## Syntax -/


/-- Close a present-inclusive leads-to goal by reflexivity. -/
syntax (name := lleadstoRefl) "lleadsto" ppSpace &"refl" : tactic

/-- Reduce a present-inclusive leads-to goal to the present-inclusive implication. -/
syntax (name := lleadstoOfImp) "lleadsto" ppSpace &"of_imp" : tactic

/-- Bridge from a persistent strict progress guarantee, leaving its present instance. -/
syntax (name := lleadstoOfStrict) "lleadsto" ppSpace &"of_strict" ppSpace "using" ppSpace
  colGt term : tactic

/-- Compose a supplied first leads-to step with a second step left as a goal. -/
syntax (name := lleadstoTrans) "lleadsto" ppSpace &"trans" ppSpace "using" ppSpace colGt term :
  tactic

/-- Split a present-inclusive leads-to goal with a disjunctive source into its two cases. -/
syntax (name := lleadstoCases) "lleadsto" ppSpace &"cases" : tactic

/-- Weaken a supplied leads-to: strengthen the source, weaken the target, both under `G'`. -/
syntax (name := lleadstoConsequence) "lleadsto" ppSpace &"consequence" ppSpace "using" ppSpace
  colGt term : tactic

/-- Apply present-inclusive integer-time invariance to an `A ∧ G A` goal.

Two syntaxes with the direction as a literal atom rather than one taking an `ident`: the sibling
ZTime module's direction reader is `private` there and so unreachable from here, and refusing a
third word at the PARSER rather than re-throwing its message avoids a second diagnostic site
carrying a template the existing site's untagged credit depends on being unique. -/
syntax (name := linvariantWeakFuture) "linvariant" ppSpace &"weak" ppSpace &"future" : tactic

/-- The past mirror of `linvariant weak future`. -/
syntax (name := linvariantWeakPast) "linvariant" ppSpace &"weak" ppSpace &"past" : tactic

/-- Apply finite well-founded progress over a head-greatest family. -/
syntax (name := lprogressWf) "lprogress" ppSpace &"wf" ppSpace "using" ppSpace "[" term,* "]" :
  tactic

elab_rules : tactic
  | `(tactic| lleadsto refl) => leadsToReflGoal
  | `(tactic| lleadsto of_imp) => leadsToOfImpGoal
  | `(tactic| lleadsto of_strict using $proof:term) => leadsToOfStrictGoal proof
  | `(tactic| lleadsto trans using $proof:term) => leadsToTransGoal proof
  | `(tactic| lleadsto cases) => leadsToCasesGoal
  | `(tactic| lleadsto consequence using $proof:term) => leadsToConsequenceGoal proof
  | `(tactic| linvariant weak future) => weakInvariantGoal false
  | `(tactic| linvariant weak past) => weakInvariantGoal true
  | `(tactic| lprogress wf using [$terms:term,*]) =>
    wfProgressGoal (terms.getElems.map (·.raw))

end FormalSystem.Automation.ProofMode
