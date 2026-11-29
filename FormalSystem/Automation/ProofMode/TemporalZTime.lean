/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Modal
import FormalSystem.Automation.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.TemporalZTime
import FormalSystem.Theorems.ProofMode.PlusTemporalZTime

/-!
# Checked temporal tactics at the discrete frame class

Every tactic here either carries an explicit `FrameClass.ZTime ≤ fc` certificate or is the
frame-polymorphic half of a pair whose other half does, so the frame class is a suffix on the
temporal family name.

One-step expansion and contraction of Until and Since come first.

Next/Previous introduction shifts exactly the selected assumptions. Invariance leaves current
initialization, the current one-step implication, and its strict G/H persistence as obligations.
Both operations require an explicit or generated `FrameClass.ZTime ≤ fc` certificate.

* `lstep future/past using [..] keeping [..] as h.. k..` additionally carries strict `G P`
  (future) or `H P` (past) facts to the adjacent point. Temporal 4 gives `G(G P)`; the successor
  indicator `X ⊤` (`succIndicatorAt`, from the same ZTime gate) moves it under `X` by
  `nextOfAllFuture`; the shifted body therefore holds `G P` again. Bare current facts are
  rejected. Names list `using` guarantees first, then kept facts.
* `linduction future/past` applies the discrete backward-induction schema Z1, leaving
  `G(G φ → φ)` and `F(G φ)` (past mirror with H/P). Strict G omits the present.
* `luntil induction <fact>` / `lsince induction <fact>` apply the generalizing Until/Since
  induction rule, of which ordinary invariance is the instance `g := ⊤, e := ¬A, C := ¬A`. The
  goal supplies `C`, the fact its guard and event, and the two obligations left are the one-step
  premise `X(e ∨ (g ∧ C)) → C` now and its strict `G` (or `H`) persistence.

The integer-time gate reuses an exact local certificate or decides a concrete tag. An abstract
gate remains an explicit proof obligation.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

/-- Checked one-step rule declarations for the selected language. -/
private def oneStepRule (judgment : Judgment) (rule : Name) : MetaM Name := do
  let pair ← match rule with
    | `untilContract => pure (``FormalSystem.Theorems.ProofMode.untilContract,
        ``FormalSystem.PlusLanguage.ProofMode.untilContract)
    | `sinceContract => pure (``FormalSystem.Theorems.ProofMode.sinceContract,
        ``FormalSystem.PlusLanguage.ProofMode.sinceContract)
    | `untilExpandCases => pure (``FormalSystem.Theorems.ProofMode.untilExpandCases,
        ``FormalSystem.PlusLanguage.ProofMode.untilExpandCases)
    | `sinceExpandCases => pure (``FormalSystem.Theorems.ProofMode.sinceExpandCases,
        ``FormalSystem.PlusLanguage.ProofMode.sinceExpandCases)
    -- Unreachable from parsed syntax: `rule` is supplied by the elaborator at the two call
    -- sites below, never by user syntax, so no `#guard_msgs` test can reach this arm.
    | _ => throwError "unregistered one-step temporal rule {rule}"
  return judgment.language.ruleName pair.1 pair.2

/-- The one-step branches `X e` and `X(g ∧ U g e)` (or `Y`/`S`). -/
private def stepBranches (judgment : Judgment) (past : Bool) (guard event : Expr) :
    MetaM (Expr × Expr) := do
  let (operator, step, _, _) := binaryOperators past
  let whole ← formulaApp judgment.language operator #[guard, event]
  let now ← formulaApp judgment.language step #[event]
  let later ← formulaApp judgment.language step
    #[← formulaApp judgment.language `and #[guard, whole]]
  return (now, later)

private def binaryContract (past : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let (guard, event) ← binaryArgs judgment past judgment.formula "contract"
  let (now, later) ← stepBranches judgment past guard event
  let premise ← temporalPremiseGoal judgment (← formulaApp judgment.language `or #[now, later])
  let ruleName ← oneStepRule judgment (if past then `sinceContract else `untilContract)
  finishTemporal goal (← mkAppM ruleName #[premise]) [premise.mvarId!]

private def binaryExpand (past : Bool) (term : Syntax) (eventName continueName : Name) :
    TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let fact ← adaptProof (← elaborateProof term) judgment
  let (guard, event) ← binaryArgs judgment past (← proofJudgment fact).formula "expand"
  let (gate, gateGoals) ← integerTimeGate judgment
  let (now, later) ← stepBranches judgment past guard event
  let branch (head : Expr) : MetaM Expr := do
    mkFreshExprSyntheticOpaqueMVar (← derivationType judgment
      (← mkAppM ``List.cons #[head, judgment.context]) judgment.formula)
  let hEvent ← branch now
  let hContinue ← branch later
  let proof ← mkAppM
    (← oneStepRule judgment (if past then `sinceExpandCases else `untilExpandCases))
    #[gate, fact, hEvent, hContinue]
  let named (body : Expr) (name : Name) (head : Expr) : MetaM MVarId :=
    body.mvarId!.withContext do
      nameProof body.mvarId! name (← assumptionProof (← requireJudgment body.mvarId!) head)
  let eventGoal ← named hEvent eventName now
  let continueGoal ← named hContinue continueName later
  finishTemporal goal proof (gateGoals ++ [eventGoal, continueGoal])

/-- Reduce an Until goal to `X e ∨ X(g ∧ U g e)`, at every frame class. -/
syntax (name := luntilContract) "luntil" ppSpace &"contract" : tactic

/-- Expand an Until fact one step on integer time; both branches keep `X` and prove the goal. -/
syntax (name := luntilExpand) "luntil" ppSpace &"expand" ppSpace colGt term ppSpace "as"
  ppSpace colGt ident ppSpace colGt ident : tactic

/-- Reduce a Since goal to `Y e ∨ Y(g ∧ S g e)`, at every frame class. -/
syntax (name := lsinceContract) "lsince" ppSpace &"contract" : tactic

/-- Expand a Since fact one step on integer time; both branches keep `Y`. -/
syntax (name := lsinceExpand) "lsince" ppSpace &"expand" ppSpace colGt term ppSpace "as"
  ppSpace colGt ident ppSpace colGt ident : tactic

elab_rules : tactic
  | `(tactic| luntil contract) => binaryContract false
  | `(tactic| lsince contract) => binaryContract true
  | `(tactic| luntil expand $proof:term as $event:ident $cont:ident) =>
    binaryExpand false proof event.getId cont.getId
  | `(tactic| lsince expand $proof:term as $event:ident $cont:ident) =>
    binaryExpand true proof event.getId cont.getId

/-- The generalizing Until/Since induction rule: an Until (or Since) fact plus the one-step
premise `X(e ∨ (g ∧ C)) → C` now and throughout the strict future (or past) prove the goal `C`.

`C` is read off the goal itself, the guard and event off the supplied fact, so the assembled
proof has the goal's own type by construction. -/
private def binaryInduction (past : Bool) (term : Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let fact ← adaptProof (← elaborateProof term) judgment
  let (guard, event) ← binaryArgs judgment past (← proofJudgment fact).formula "induction"
  let (frame, sideGoals) ← integerTimeGate judgment
  let (_, step, universal, _) := binaryOperators past
  let body ← formulaApp judgment.language step
    #[← formulaApp judgment.language `or
        #[event, ← formulaApp judgment.language `and #[guard, judgment.formula]]]
  let premise ← formulaApp judgment.language `imp #[body, judgment.formula]
  let hNow ← temporalPremiseGoal judgment premise
  let hScope ← temporalPremiseGoal judgment
    (← formulaApp judgment.language universal #[premise])
  let rule := if past then judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.sinceInduction
      ``FormalSystem.PlusLanguage.ProofMode.sinceInduction
    else judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.untilInduction
      ``FormalSystem.PlusLanguage.ProofMode.untilInduction
  let proof ← mkAppM rule #[frame, fact, hNow, hScope]
  -- UNREACHABLE: a defensive invariant check. `C` is the goal's own formula and both premise
  -- metavariables are typed from it, so the rule's conclusion is the goal's type by
  -- construction. The reachable rejections on this path fire earlier: `binaryArgs` rejects a
  -- fact that is not an Until (Since) formula, and `integerTimeGate` rejects an undetermined
  -- frame class. Phase-7 fixtures pin those two predicted-earlier messages.
  unless ← isDefEq (← inferType proof) (← goal.getType) do
    throwError "until/since induction does not prove the current conclusion"
  goal.assign proof
  replaceMainGoal (sideGoals ++ [hNow.mvarId!, hScope.mvarId!])

/-- Apply the generalizing Until induction rule to an Until fact, leaving the current one-step
premise and its strict-future persistence. -/
syntax (name := luntilInduction) "luntil" ppSpace &"induction" ppSpace colGt term : tactic

/-- Apply the generalizing Since induction rule to a Since fact, leaving the current one-step
premise and its strict-past persistence. -/
syntax (name := lsinceInduction) "lsince" ppSpace &"induction" ppSpace colGt term : tactic

elab_rules : tactic
  | `(tactic| luntil induction $proof:term) => binaryInduction false proof
  | `(tactic| lsince induction $proof:term) => binaryInduction true proof
private def adjacent (past : Bool) (terms : Option (Array Syntax))
    (keptTerms : Option (Array Syntax)) (names : Array Syntax) : TacticM Unit :=
    withMainContext do
  let judgment ← requireJudgment (← getMainGoal)
  let (frame, sideGoals) ← integerTimeGate judgment
  let operator := if past then `prev else `next
  let rule := if past then judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.generalizedPrevK
      ``FormalSystem.PlusLanguage.ProofMode.generalizedPrevK
    else judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.generalizedNextK
      ``FormalSystem.PlusLanguage.ProofMode.generalizedNextK
  match keptTerms with
  | none => introduceMappedScope operator rule #[frame] terms names
  | some kept =>
    let selected ← scopedGuarantees judgment operator terms
    let shifted ← carriedFacts judgment operator kept (some frame)
    introduceScopeFromProofs operator rule #[frame] (selected ++ shifted) names
  setGoals (sideGoals ++ (← getGoals))

private def invariant (past : Bool) : TacticM Unit :=
    withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let (frame, sideGoals) ← integerTimeGate judgment
  let rule := if past then judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.pastInvariant
      ``FormalSystem.PlusLanguage.ProofMode.pastInvariant
    else judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.forwardInvariant
      ``FormalSystem.PlusLanguage.ProofMode.forwardInvariant
  let operator := if past then `allPast else `allFuture
  let some args ← operatorArgs? judgment.language.formulaType operator 1 judgment.formula
    | throwError "invariance requires the matching universal temporal goal"
  let rule ← mkAppOptM rule
    #[some judgment.frame, some judgment.context, some args[0]!, some frame]
  let goals ← goal.apply rule
  replaceMainGoal (sideGoals ++ goals)

/-- Discrete backward induction (Z1): `G(G φ → φ)` and `F(G φ)` give `G φ` on integer time. -/
private def induction (past : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let (universal, existential) := if past then (`allPast, `somePast)
    else (`allFuture, `someFuture)
  let some args ← operatorArgs? judgment.language.formulaType universal 1 judgment.formula
    | throwError "induction requires the matching universal temporal goal"
  let (frame, sideGoals) ← integerTimeGate judgment
  let whole ← formulaApp judgment.language universal #[args[0]!]
  let step ← formulaApp judgment.language universal
    #[← formulaApp judgment.language `imp #[whole, args[0]!]]
  let eventually ← formulaApp judgment.language existential #[whole]
  let hStep ← mkFreshExprSyntheticOpaqueMVar (← derivationType judgment judgment.context step)
  let hEventually ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context eventually)
  let rule := if past then judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.pastBackwardInduction
      ``FormalSystem.PlusLanguage.ProofMode.pastBackwardInduction
    else judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.futureBackwardInduction
      ``FormalSystem.PlusLanguage.ProofMode.futureBackwardInduction
  let proof ← mkAppM rule #[frame, hStep, hEventually]
  unless ← isDefEq (← inferType proof) (← goal.getType) do
    throwError "backward induction does not prove the current conclusion"
  goal.assign proof
  replaceMainGoal (sideGoals ++ [hStep.mvarId!, hEventually.mvarId!])

/-- Shift selected Next/Previous guarantees to a checked adjacent-point body. `keeping [k]`
also carries strict G/H facts. Names: `using` guarantees, then kept facts. -/
syntax (name := lstep) "lstep" ppSpace colGt ident
  (ppSpace "using" ppSpace "[" term,* "]")? (ppSpace &"keeping" ppSpace "[" term,* "]")?
  (ppSpace "as" (ppSpace colGt ident)+)? : tactic

/-- Apply integer-time invariance, leaving initialization and both step obligations. -/
syntax (name := linvariant) "linvariant" ppSpace colGt ident : tactic

/-- Apply discrete backward induction (Z1), leaving the persistent step and the eventual base. -/
syntax (name := linduction) "linduction" ppSpace colGt ident : tactic

private def pastDirection (kind : Syntax) : TacticM Bool :=
  match kind.getId with
  | `future => pure false
  | `past => pure true
  | _ => throwError "expected `future` or `past`"

elab_rules : tactic
  | `(tactic|
      lstep $kind:ident $[using [$terms:term,*]]? $[keeping [$kept:term,*]]?
        $[as $names:ident*]?) => do
    adjacent (← pastDirection kind) (terms.map (·.getElems.map (·.raw)))
      (kept.map (·.getElems.map (·.raw))) (names.map (·.map (·.raw)) |>.getD #[])
  | `(tactic| linvariant $kind:ident) => do invariant (← pastDirection kind)
  | `(tactic| linduction $kind:ident) => do induction (← pastDirection kind)

end FormalSystem.Automation.ProofMode
