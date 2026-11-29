/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Carrying
import FormalSystem.Automation.ProofMode.Modal
import FormalSystem.Automation.ProofMode.Rewriting
import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.TemporalBoolean
import FormalSystem.Theorems.ProofMode.TemporalLinearity
import FormalSystem.Theorems.ProofMode.TemporalZTime
import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.PlusTemporalBoolean
import FormalSystem.Theorems.ProofMode.PlusTemporalLinearity
import FormalSystem.Tactic.TemporalFormulaViews

/-!
# Scoped temporal steps for native derivations

Eventuality elimination opens an object-language derivation under the event and selected
future- or past-scoped assumptions. Deduction and generalized necessitation close that scope;
consequence or bind reconstructs the outer eventuality. No semantic time witness is introduced,
and an eventual assertion never becomes a current assertion in the caller's context.

Until and Since operations use the source calculus's guard-first, event-second constructors.
Every command applies a proved native rule; the rule's statement fixes the remaining premises.

## Commands

| Command | Native rule |
| --- | --- |
| `ltemporal_cases d using [..] keeping [..] as e h.. k..` | consequence under the event |
| `ladvance d using [..] keeping [..] as e h.. k..` | temporal bind under the event |
| `ltemporal_intro future/past using [..] keeping [..] as h.. k..` | generalized G/H K |
| `ltemporal_use d` | G/H distribution or F/P consequence |
| `luntil guard/event using d` | Until operand monotonicity |
| `luntil intro` | `untilIntro`: `G g` and `F e` |
| `lsometimes past/present/future using d` | the matching `▽` introduction rule |
| `lsometimes cases d as h h h` | `sometimesCases`, three body goals in time order |
| `llinearity cases d₁ d₂ as h h h` | the pair's linearity rule, three goals in CN's order |
| `ltime_reflect [as h..]` | `reflectGoal`, mapping the whole context and the conclusion |
| `ltime_reflect using d [as h]` | `reflectContext` on a native fact |

`lsince` mirrors each `luntil` form with H/P/Y and `S`.

## Body name order

Names always list the event (cases/advance only), then the `using` guarantees in order, then
the `keeping` facts in order. Omitting `using` selects every
matching assumption; `using []` selects none.

## `keeping`

`keeping [k]` applies the row of `Carrying.lean` for the fact's operator and the scope entered. Here
a future step accepts only a strict `G P` fact and a past step only an `H P` fact. Temporal 4
(`futureKeep`/`pastKeep`) turns it into `G(G P)`/`H(H P)` before the scope rule removes one
operator, so the body holds `G P`/`H P` again. A bare current fact is rejected: no native rule
carries it to a later point. `using` guarantees are still unwrapped exactly once.

## Frame gates

Integer-time expansion, invariance and backward induction receive their
`FrameClass.ZTime ≤ fc` premise from an exact local certificate or a decided concrete tag. An
incompatible concrete tag is rejected immediately. An abstract tag becomes an explicit goal.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic
open FormalSystem.Tactic.FormulaSyntax (Language)
open FormalSystem.Tactic.FormulaViews (viewHead?)

private def existentialOperator (scope : Scope) : Name :=
  match scope with
  | .future => `someFuture
  | _ => `somePast

private def temporalGoal (judgment : Judgment) : MetaM (Scope × Expr) := do
  if let some args ← operatorArgs? judgment.language.formulaType `someFuture 1 judgment.formula then
    return (.future, args[0]!)
  if let some args ← operatorArgs? judgment.language.formulaType `somePast 1 judgment.formula then
    return (.past, args[0]!)
  throwError "expected a strict future or past eventuality goal"

/-- Check and install a temporal certificate with explicit premise goals. -/
def finishTemporal (goal : MVarId) (proof : Expr) (goals : List MVarId := []) :
    TacticM Unit := do
  unless ← isDefEq (← inferType proof) (← goal.getType) do
    throwError "the temporal rule does not prove the current conclusion"
  goal.assign proof
  replaceMainGoal goals

/-- A fresh native premise at the goal's frame class and context. -/
def temporalPremiseGoal (judgment : Judgment) (formula : Expr) : MetaM Expr := do
  mkFreshExprSyntheticOpaqueMVar (← derivationType judgment judgment.context formula)

/-- Checked TM and TM⁺ declarations of the temporal composition rules. -/
private def compositionRule (judgment : Judgment) (rule : Name) : MetaM Name := do
  let pair ← match rule with
    | `untilIntro => pure (``FormalSystem.Theorems.ProofMode.untilIntro,
        ``FormalSystem.PlusLanguage.ProofMode.untilIntro)
    | `sinceIntro => pure (``FormalSystem.Theorems.ProofMode.sinceIntro,
        ``FormalSystem.PlusLanguage.ProofMode.sinceIntro)
    | `reflectGoal => pure (``FormalSystem.Theorems.ProofMode.reflectGoal,
        ``FormalSystem.PlusLanguage.ProofMode.reflectGoal)
    | `reflectContext => pure (``FormalSystem.Theorems.ProofMode.reflectContext,
        ``FormalSystem.PlusLanguage.ProofMode.reflectContext)
    -- Unreachable from parsed syntax: `rule` is supplied by this module's own elaborators,
    -- never by the user, and every value they pass is matched above. The arm guards a future
    -- caller passing an unregistered name, and is deliberately unpinned for want of a trigger.
    | _ => throwError "unregistered temporal composition rule {rule}"
  return judgment.language.ruleName pair.1 pair.2

/-! ## Integer-time gate -/

/-- The `FrameClass.ZTime ≤ fc` premise of an explicitly requested integer-time rule. An exact
local certificate or a decided concrete tag discharges it; an incompatible concrete tag is
rejected; an abstract tag is returned as an explicit goal. -/
def integerTimeGate (judgment : Judgment) : TacticM (Expr × List MVarId) := do
  let type ← mkAppM ``LE.le
    #[mkConst ``FormalSystem.ProofSystem.FrameClass.ZTime, judgment.frame]
  if (← instantiateMVars type).hasExprMVar then
    throwError "the frame class of the goal is undetermined"
  let gate ← mkFreshExprMVar type
  -- Narrowed from a bare `catch _`: only `resolveRuleParameters`' own frame-class rejection is
  -- reported as a frame-class problem. Anything else -- a `maxRecDepth`, an interrupt, a
  -- `Decidable`-synthesis failure arising for another reason -- keeps its original message
  -- appended, so the real cause reaches the user. The dedicated substring predicate is outside
  -- this module's import closure, so the match is written with `splitOn` instead.
  --
  -- The append branch is deliberately unpinned: no trigger for it is constructible from user
  -- syntax. The guard one line above already rejects an undetermined frame class, so the gate
  -- type is always closed by the time `resolveRuleParameters` sees it; `FrameClass` has exactly
  -- four constructors and `Decidable (FrameClass.ZTime ≤ ·)` is synthesizable at every one of
  -- them, so `mkDecide`/`whnf` cannot fail here; and a `maxRecDepth` or an interrupt is not
  -- reachable from a test. The branch exists so that a future non-decidable tag, or an interrupt,
  -- surfaces its own cause rather than a false frame-class diagnosis.
  let pending ← try resolveRuleParameters #[gate] catch error => do
    let original ← error.toMessageData.toString
    if (original.splitOn "incompatible concrete frame classes").length > 1 then
      throwError "integer-time reasoning requires FrameClass.ZTime ≤ {judgment.frame}"
    else
      throwError "integer-time reasoning requires FrameClass.ZTime ≤ {judgment.frame}\n{original}"
  return (gate, pending)

/-! ## Eventuality cases, advance and universal introduction with `keeping` -/

private def eventualityCases (bind : Bool) (term : Syntax)
    (selected : Option (Array Syntax)) (keptTerms : Array Syntax) (names : Array Syntax) :
    TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let (scope, conclusion) ← temporalGoal judgment
  let eventProof ← adaptProof (← elaborateProof term) judgment
  let source ← proofJudgment eventProof
  let some eventArgs ← operatorArgs? judgment.language.formulaType (existentialOperator scope) 1
      source.formula
    | throwError "the selected eventuality has the wrong time direction"
  let selectedProofs ← scopedGuarantees judgment scope.operator selected
  let kept ← carriedFacts judgment scope.operator keptTerms
  let guarantees := selectedProofs ++ kept
  let mut formulas : Array Expr := #[]
  for guarantee in guarantees do
    let source ← proofJudgment guarantee
    let some args ← operatorArgs? judgment.language.formulaType scope.operator 1 source.formula
      | throwError "selected guarantee must have the matching universal time scope"
    formulas := formulas.push args[0]!
  unless names.size == formulas.size + 1 do
    throwError "expected an event name and {formulas.size} scoped assumption names \
      (using, then keeping)"
  let context ← contextExpr judgment.language formulas
  let bodyContext ← contextExpr judgment.language (#[eventArgs[0]!] ++ formulas)
  let bodyFormula := if bind then judgment.formula else conclusion
  let body ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment bodyContext bodyFormula)
  let deductionName := judgment.language.ruleName
    ``FormalSystem.Metalogic.Core.deductionTheorem
    ``FormalSystem.PlusLanguage.ProofMode.deductionTheorem
  let implication ← mkAppM deductionName #[context, eventArgs[0]!, bodyFormula, body]
  let implicationJudgment ← proofJudgment implication
  let lifted ← mkAppM (← scope.rule judgment.language)
    #[context, implicationJudgment.formula, implication]
  let mapping ← substituteProofs judgment lifted guarantees
  let ruleName := match scope, bind with
    | .future, false => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.futureConsequence
      ``FormalSystem.PlusLanguage.ProofMode.futureConsequence
    | .future, true => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.futureBind
      ``FormalSystem.PlusLanguage.ProofMode.futureBind
    | _, false => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.pastConsequence
      ``FormalSystem.PlusLanguage.ProofMode.pastConsequence
    | _, true => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.pastBind
      ``FormalSystem.PlusLanguage.ProofMode.pastBind
  let proof ← mkAppM ruleName #[mapping, eventProof]
  let mut bodyGoal := body.mvarId!
  let assumptions := #[eventArgs[0]!] ++ formulas
  for i in [:assumptions.size] do
    bodyGoal ← bodyGoal.withContext do
      let bodyJudgment ← requireJudgment bodyGoal
      nameProof bodyGoal names[i]!.getId (← assumptionProof bodyJudgment assumptions[i]!)
  finishTemporal goal proof [bodyGoal]

/-- `ltemporal_intro` with `keeping`: select the body assumptions and retain strict guarantees. -/
private def introduceKeeping (scope : Scope) (terms : Option (Array Syntax))
    (keptTerms : Array Syntax) (names : Array Syntax) : TacticM Unit := withMainContext do
  let judgment ← requireJudgment (← getMainGoal)
  let selected ← scopedGuarantees judgment scope.operator terms
  let kept ← carriedFacts judgment scope.operator keptTerms
  introduceScopeFromProofs scope.operator (← scope.rule judgment.language) #[]
    (selected ++ kept) names

private def temporalUse (term : Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let mapping ← adaptProof (← elaborateProof term) judgment
  let source ← proofJudgment mapping
  let (scope, mappingArgs) ←
    match ← operatorArgs? judgment.language.formulaType `allFuture 1 source.formula with
    | some args => pure (Scope.future, args)
    | none =>
      match ← operatorArgs? judgment.language.formulaType `allPast 1 source.formula with
      | some args => pure (Scope.past, args)
      | none => throwError "ltemporal_use requires a universally scoped implication"
  let some implicationArgs ← operatorArgs? judgment.language.formulaType `imp 2 mappingArgs[0]!
    | throwError "ltemporal_use requires an implication inside its time scope"
  let universal ← operatorArgs? judgment.language.formulaType scope.operator 1 judgment.formula
  let eventual ← operatorArgs? judgment.language.formulaType (existentialOperator scope) 1
    judgment.formula
  let (operator, conclusion) ← match universal, eventual with
    | some args, _ => pure (scope.operator, args[0]!)
    | _, some args => pure (existentialOperator scope, args[0]!)
    | _, _ => throwError "the goal must have the implication's future or past direction"
  unless ← isDefEq implicationArgs[1]! conclusion do
    throwError "the scoped implication's conclusion does not match the temporal goal"
  let premiseFormula ← formulaApp judgment.language operator
    #[implicationArgs[0]!]
  let premise ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context premiseFormula)
  let proof ← if universal.isSome then do
    let name := match scope with
      | .future => judgment.language.ruleName
        ``FormalSystem.Theorems.TemporalDerived.gDistribution
        ``FormalSystem.PlusLanguage.ProofMode.gDistribution
      | _ => judgment.language.ruleName
        ``FormalSystem.Theorems.TemporalDerived.hDistribution
        ``FormalSystem.PlusLanguage.ProofMode.hDistribution
    let distribution ← mkAppOptM name
      #[some judgment.frame, some implicationArgs[0]!, some implicationArgs[1]!]
    let distribution ← adaptProof distribution judgment
    let implication ← modusPonens judgment distribution mapping
    modusPonens judgment implication premise
  else do
    let name := match scope with
      | .future => judgment.language.ruleName
        ``FormalSystem.Theorems.ProofMode.futureConsequence
        ``FormalSystem.PlusLanguage.ProofMode.futureConsequence
      | _ => judgment.language.ruleName
        ``FormalSystem.Theorems.ProofMode.pastConsequence
        ``FormalSystem.PlusLanguage.ProofMode.pastConsequence
    mkAppM name #[mapping, premise]
  finishTemporal goal proof [premise.mvarId!]

/-! ## Until and Since -/

/-- Binary operator, one-step operator, universal and existential scope of a direction. -/
def binaryOperators (past : Bool) : Name × Name × Name × Name :=
  if past then (`snce, `prev, `allPast, `somePast)
  else (`untl, `next, `allFuture, `someFuture)

private def binaryTemporal (past guard : Bool) (term : Syntax) : TacticM Unit :=
    withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let operator := if past then `snce else `untl
  let scopeOperator := if past then `allPast else `allFuture
  let some goalArgs ← operatorArgs? judgment.language.formulaType operator 2 judgment.formula
    | throwError "expected the corresponding Until or Since goal"
  let mapping ← adaptProof (← elaborateProof term) judgment
  let source ← proofJudgment mapping
  let some scopeArgs ← operatorArgs? judgment.language.formulaType scopeOperator 1 source.formula
    | throwError "monotonicity requires an implication in the matching time scope"
  let some implicationArgs ← operatorArgs? judgment.language.formulaType `imp 2 scopeArgs[0]!
    | throwError "monotonicity requires a scoped implication"
  let targetIndex := if guard then 0 else 1
  unless ← isDefEq implicationArgs[1]! goalArgs[targetIndex]! do
    throwError "the implication's conclusion does not match the selected operand"
  let sourceArgs := goalArgs.set! targetIndex implicationArgs[0]!
  let sourceFormula ← formulaApp judgment.language operator sourceArgs
  let premise ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context sourceFormula)
  let name := match past, guard with
    | false, true => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.untilGuard
      ``FormalSystem.PlusLanguage.ProofMode.untilGuard
    | false, false => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.untilEvent
      ``FormalSystem.PlusLanguage.ProofMode.untilEvent
    | true, true => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.sinceGuard
      ``FormalSystem.PlusLanguage.ProofMode.sinceGuard
    | true, false => judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.sinceEvent
      ``FormalSystem.PlusLanguage.ProofMode.sinceEvent
  finishTemporal goal (← mkAppM name #[mapping, premise]) [premise.mvarId!]

/-- Read `U g e`/`S g e`, returning guard and event. -/
def binaryArgs (judgment : Judgment) (past : Bool) (formula : Expr) (what : String) :
    MetaM (Expr × Expr) := do
  let (operator, _, _, _) := binaryOperators past
  let some args ← operatorArgs? judgment.language.formulaType operator 2 formula
    | throwError "{what} expects {if past then "a Since" else "an Until"} formula"
  return (args[0]!, args[1]!)

private def binaryIntro (past : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let (guard, event) ← binaryArgs judgment past judgment.formula "intro"
  let (_, _, universal, existential) := binaryOperators past
  let hGuard ← temporalPremiseGoal judgment (← formulaApp judgment.language universal #[guard])
  let hEvent ← temporalPremiseGoal judgment (← formulaApp judgment.language existential #[event])
  let rule ← compositionRule judgment (if past then `sinceIntro else `untilIntro)
  finishTemporal goal (← mkAppM rule #[hGuard, hEvent]) [hGuard.mvarId!, hEvent.mvarId!]

/-! ## Contextual time reflection -/

private def reflectionPairs (language : Language) : Array (Name × Name) :=
  #[(`untl, `snce), (`snce, `untl), (`someFuture, `somePast), (`somePast, `someFuture),
    (`allFuture, `allPast), (`allPast, `allFuture), (`next, `prev), (`prev, `next),
    (`imp, `imp), (`and, `and), (`or, `or), (`neg, `neg), (`box, `box),
    (`diamond, `diamond)] ++ if language == .plus then #[(`stab, `stab), (`dstab, `dstab)]
    else #[]

/-- The registered event-first and inclusive views, with their time mirrors. -/
private def viewPairs : Array (Name × Name) :=
  #[(`release, `trigger), (`trigger, `release), (`weakUntil, `weakSince),
    (`weakSince, `weakUntil), (`strongRelease, `strongTrigger),
    (`strongTrigger, `strongRelease), (`inclusiveUntil, `inclusiveSince),
    (`inclusiveSince, `inclusiveUntil)]

/-- Syntactic time reflection of a formula expression that keeps registered heads. Atoms, `⊥`
and `⊤` are fixed; unregistered subterms are wrapped in `reflectTime`. The caller checks the
result against the actual `reflectTime` by definitional equality. -/
private partial def reflectView (language : Language) (formula : Expr) : MetaM Expr := do
  let formula ← instantiateMVars formula
  let some head := formula.getAppFn.constName? | wrap formula
  for (source, target) in reflectionPairs language do
    if head == (← operatorConst language.formulaType source) then
      return ← formulaApp language target (← formula.getAppArgs.mapM (reflectView language))
  for (source, target) in viewPairs do
    if (← viewHead? source language.formulaNamespace) == some head then
      let some reflected ← viewHead? target language.formulaNamespace
        -- Unreachable: every one of `viewPairs`' eight targets is registered by
        -- `register_lview` for BOTH `Formula` and `PlusFormula`, so `viewHead?` cannot return
        -- `none` for a pair whose source just matched. The arm guards a future one-sided
        -- registration, and is deliberately unpinned for want of a trigger.
        | throwError "missing reflected formula view {target}"
      return ← mkAppM reflected (← formula.getAppArgs.mapM (reflectView language))
  for fixed in #[`atom, `bot, `top] do
    if head == (← operatorConst language.formulaType fixed) then return formula
  wrap formula
where
  wrap (formula : Expr) : MetaM Expr :=
    mkAppM (language.ruleName ``FormalSystem.Syntax.Formula.reflectTime
      ``FormalSystem.PlusLanguage.PlusFormula.reflectTime) #[formula]

/-- Reflect a context entry by entry, keeping an abstract tail as an explicit mapped list. -/
private partial def reflectContextView (language : Language) (context : Expr) : MetaM Expr := do
  let context ← whnfR (← instantiateMVars context)
  match context.getAppFn.constName? with
  | some ``List.nil => return context
  | some ``List.cons =>
    let args := context.getAppArgs
    mkAppM ``List.cons #[← reflectView language args[1]!,
      ← reflectContextView language args[2]!]
  | _ =>
    let reflect := mkConst (language.ruleName ``FormalSystem.Syntax.Formula.reflectTime
      ``FormalSystem.PlusLanguage.PlusFormula.reflectTime)
    mkAppM ``List.map #[reflect, context]

/-- The reflected judgment type, checked against the type of the native reflection rule. -/
private def reflectedType (judgment : Judgment) (actual : Expr) : MetaM Expr := do
  let expected ← derivationType judgment (← reflectContextView judgment.language judgment.context)
    (← reflectView judgment.language judgment.formula)
  -- Defensive invariant with no constructible trigger: `reflectionPairs` mirrors `reflectTime`'s
  -- own structural recursion, each view pair agrees by its `register_lview` expand equation, and
  -- an unregistered head is wrapped in `reflectTime` itself, so the syntactic mirror is defeq to
  -- the native rule's type in every case. Probed across the three structurally distinct classes
  -- -- a registered view (`inclusiveUntil`), a second view family (`weakUntil`), and a
  -- registered-but-unmirrored head that falls through to the wrap (`before`) -- and all three
  -- reflected defeq. Deliberately unpinned for want of a trigger.
  unless ← isDefEq expected actual do
    throwError "reflected view does not match the native reflection rule"
  return expected

private def timeReflect (names : Option (Array Syntax)) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let context ← reflectContextView judgment.language judgment.context
  let formula ← reflectView judgment.language judgment.formula
  let body ← temporalPremiseGoal { judgment with context } formula
  let proof ← mkAppOptM (← compositionRule judgment `reflectGoal)
    #[some judgment.frame, some judgment.context, some judgment.formula, some body]
  finishTemporal goal proof [body.mvarId!]
  if let some names := names then
    evalTactic (← `(tactic| lstart $(names.map (⟨·⟩)):ident*))

private def timeReflectUsing (term : Syntax) (name : Option Name) : TacticM Unit :=
    withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let fact ← elaborateProof term
  let some source ← judgment? (← inferType fact)
    | throwError "ltime_reflect using expects a native derivation"
  if (← instantiateMVars fact).hasExprMVar then
    throwError "reflected fact has unresolved parameters; supply its arguments explicitly"
  unless source.language == judgment.language do
    throwError "different object languages; supply an explicit derivation embedding"
  let reflected ← mkAppM (← compositionRule judgment `reflectContext)
    #[source.context, source.formula, fact]
  let type ← reflectedType source (← inferType reflected)
  let reflected ← mkExpectedTypeHint reflected type
  match name with
  | some name => replaceMainGoal [← nameProof goal name reflected]
  | none =>
    let proof ← adaptProof reflected judgment
    unless ← isDefEq (← inferType proof) (← goal.getType) do
      throwError "the reflected derivation does not prove the current conclusion"
    goal.assign proof
    replaceMainGoal []

/-! ## Syntax -/

/-- Open an eventuality body using only selected G/H guarantees; `using []` selects none.
`keeping [k]` additionally carries strict G/H facts so the body still has them. Name the event,
then `using` guarantees, then kept facts. -/
syntax (name := ltemporalCases) "ltemporal_cases" ppSpace colGt term
  (ppSpace "using" ppSpace "[" term,* "]")? (ppSpace &"keeping" ppSpace "[" term,* "]")?
  ppSpace "as" (ppSpace colGt ident)+ : tactic

/-- Open an eventuality with an eventual body conclusion, using the proved temporal bind rule.
`keeping` retains strict G/H facts in the body as for `ltemporal_cases`. -/
syntax (name := ladvance) "ladvance" ppSpace colGt term
  (ppSpace "using" ppSpace "[" term,* "]")? (ppSpace &"keeping" ppSpace "[" term,* "]")?
  ppSpace "as" (ppSpace colGt ident)+ : tactic

/-- Introduce strict G/H, additionally keeping strict G/H facts in the body through temporal 4.
An explicit `using` list selects facts whose outer temporal operator is removed. -/
syntax (name := ltemporalIntroKeeping) "ltemporal_intro" ppSpace colGt ident
  (ppSpace "using" ppSpace "[" term,* "]")? ppSpace &"keeping" ppSpace "[" term,* "]"
  (ppSpace "as" (ppSpace colGt ident)+)? : tactic

/-- Apply a G/H-scoped implication, leaving the corresponding G/H/F/P premise. -/
syntax (name := ltemporalUse) "ltemporal_use" ppSpace colGt term : tactic

/-- Map the guard or event of an Until goal with a future-scoped implication. -/
syntax (name := luntil) "luntil" ppSpace colGt ident ppSpace "using" ppSpace colGt term : tactic

/-- Introduce `U g e` from `G g` and `F e`. -/
syntax (name := luntilIntro) "luntil" ppSpace &"intro" : tactic

/-- Map the guard or event of a Since goal with a past-scoped implication. -/
syntax (name := lsince) "lsince" ppSpace colGt ident ppSpace "using" ppSpace colGt term : tactic

/-- Introduce `S g e` from `H g` and `P e`. -/
syntax (name := lsinceIntro) "lsince" ppSpace &"intro" : tactic

/-- Introduce `▽` from a witness in a named direction: `lsometimes past|present|future using d`.
The direction is explicit because `φ` may itself be a `Pψ`, so it is not recoverable from the
witness alone. -/
syntax (name := lsometimesIntro) "lsometimes" ppSpace colGt ident ppSpace "using" ppSpace
  colGt term : tactic

/-- Eliminate a `▽` fact three ways: `lsometimes cases d as h₁ h₂ h₃` opens one body goal per
witness direction, in past, present, future order, naming the body assumption in each. -/
syntax (name := lsometimesCases) "lsometimes" ppSpace &"cases" ppSpace colGt term ppSpace "as"
  (ppSpace colGt ident)+ : tactic

/-- Open the three cases linearity licenses from a pair of same-shape temporal facts:
`llinearity cases d₁ d₂ as hTogether hFirst hSecond`. The pair is two future eventualities, two
past eventualities, two Until facts or two Since facts, and the three body goals are presented in
CN's order -- both witnesses together, the first witness earlier, the second witness earlier --
whatever order the underlying schema carries.

The two facts are parsed at `max` precedence because they are adjacent with no separator: at the
default precedence `d₁ d₂` parses as the single application `d₁ d₂`. A compound fact is therefore
written parenthesised, `llinearity cases (f a) (g b) as h h h`. -/
syntax (name := llinearityCases) "llinearity" ppSpace &"cases" ppSpace colGt term:max ppSpace
  colGt term:max ppSpace "as" (ppSpace colGt ident)+ : tactic

/-- Replace `Γ ⊢ A` by `reflect Γ ⊢ reflect A`, mapping every assumption; `as` names them. -/
syntax (name := ltimeReflect) "ltime_reflect" (ppSpace "as" (ppSpace colGt ident)+)? : tactic

/-- Reflect a native fact with its whole context and close the goal, or name it with `as`. -/
syntax (name := ltimeReflectUsing) "ltime_reflect" ppSpace "using" ppSpace colGt term
  (ppSpace "as" ppSpace colGt ident)? : tactic

private def guardOrEvent (kind : TSyntax `ident) : TacticM Bool :=
  match kind.getId with
  | `guard => pure true
  | `event => pure false
  | _ => throwError "expected `guard` or `event`"

private def futureOrPast (kind : TSyntax `ident) : TacticM Scope :=
  match kind.getId with
  | `future => pure .future
  | `past => pure .past
  | `always => pure .always
  | _ => throwError "expected `future`, `past` or `always`"

private def sometimesDirection (kind : TSyntax `ident) : TacticM Name :=
  match kind.getId with
  | `past => pure `past
  | `present => pure `present
  | `future => pure `future
  | _ => throwError "expected `past`, `present` or `future`"

/-- `lsometimes past|present|future using d`: introduce a `▽` goal from a witness. -/
private def sometimesIntroduce (kind : TSyntax `ident) (term : Syntax) : TacticM Unit :=
    withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some _ ← operatorArgs? judgment.language.formulaType `sometimes 1 judgment.formula
    | throwError "lsometimes requires a ▽ goal"
  let witness ← adaptProof (← elaborateProof term) judgment
  let ruleName ← match ← sometimesDirection kind with
    | `past => pure (judgment.language.ruleName
        ``FormalSystem.Theorems.ProofMode.sometimesPastIntro
        ``FormalSystem.PlusLanguage.ProofMode.sometimesPastIntro)
    | `future => pure (judgment.language.ruleName
        ``FormalSystem.Theorems.ProofMode.sometimesFutureIntro
        ``FormalSystem.PlusLanguage.ProofMode.sometimesFutureIntro)
    | _ => pure (judgment.language.ruleName
        ``FormalSystem.Theorems.ProofMode.sometimesIntro
        ``FormalSystem.PlusLanguage.ProofMode.sometimesIntro)
  finishTemporal goal (← mkAppM ruleName #[witness]) []

/-- `lsometimes cases d as h₁ h₂ h₃`: eliminate a `▽` fact into three body goals.

`sometimesCases` takes three object-language implications, so each body goal is opened in the
context extended by its own witness formula and closed by the deduction theorem before the rule
receives it -- the same shape `lcases` uses for a disjunction. -/
private def sometimesEliminate (term : Syntax) (names : Array Syntax) : TacticM Unit :=
    withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let proof ← adaptProof (← elaborateProof term) judgment
  let source ← proofJudgment proof
  let some args ← operatorArgs? judgment.language.formulaType `sometimes 1 source.formula
    | throwError "lsometimes cases requires a ▽ fact"
  unless names.size == 3 do
    throwError "expected three body assumption names (past, present, future)"
  let inner := args[0]!
  let witnesses := #[← formulaApp judgment.language `somePast #[inner], inner,
    ← formulaApp judgment.language `someFuture #[inner]]
  let deductionName := judgment.language.ruleName
    ``FormalSystem.Metalogic.Core.deductionTheorem
    ``FormalSystem.PlusLanguage.ProofMode.deductionTheorem
  let mut bodies : Array Expr := #[]
  let mut implications : Array Expr := #[]
  for witness in witnesses do
    let bodyContext ← mkAppM ``List.cons #[witness, judgment.context]
    let body ← mkFreshExprSyntheticOpaqueMVar
      (← derivationType judgment bodyContext judgment.formula)
    bodies := bodies.push body
    implications := implications.push
      (← mkAppM deductionName #[judgment.context, witness, judgment.formula, body])
  let result ← mkAppM (judgment.language.ruleName
    ``FormalSystem.Theorems.ProofMode.sometimesCases
    ``FormalSystem.PlusLanguage.ProofMode.sometimesCases)
    #[proof, implications[0]!, implications[1]!, implications[2]!]
  goal.assign result
  let mut goals : List MVarId := []
  for i in [:3] do
    let body := bodies[i]!
    let bodyGoal ← body.mvarId!.withContext do
      nameProof body.mvarId! names[i]!.getId
        (← assumptionProof (← requireJudgment body.mvarId!) witnesses[i]!)
    goals := goals ++ [bodyGoal]
  replaceMainGoal goals

/-! ## Linearity case analysis -/

/-- The four shapes `llinearity cases` accepts, with each operator's arity.

The eventuality operators are probed BEFORE the binary ones, and the order is load-bearing:
`Fφ` is `U(⊤, φ)` definitionally, so an `F` fact also matches `untl` with guard `⊤`. Probing
`someFuture` first routes an eventuality pair to the eventuality rule, while a genuine `U g e`
with `g` not `⊤` fails the eventuality probe and falls through to `untl`. -/
private def linearityShapes : Array (Name × Nat) :=
  #[(`someFuture, 1), (`somePast, 1), (`untl, 2), (`snce, 2)]

/-- Read the shape of the first linearity fact: the operator, its arity and its arguments. -/
private def linearityShape? (judgment : Judgment) (formula : Expr) :
    MetaM (Option (Name × Nat × Array Expr)) := do
  for (operator, arity) in linearityShapes do
    if let some args ← operatorArgs? judgment.language.formulaType operator arity formula then
      return some (operator, arity, args)
  return none

/-- The three case formulas a shape licenses, in CN's order: both witnesses together, the first
witness earlier, the second witness earlier.

For an eventuality pair `Fφ`, `Fψ` these are `F(φ ∧ ψ)`, `F(φ ∧ Fψ)` and `F(Fφ ∧ ψ)`. For a
binary pair `U(φ, ψ)`, `U(χ, θ)` all three share CN's fixed guard `φ ∧ χ` and only the event
varies: `ψ ∧ θ`, `ψ ∧ χ`, `φ ∧ θ`. -/
private def linearityCaseFormulas (judgment : Judgment) (operator : Name)
    (args₁ args₂ : Array Expr) : MetaM (Array Expr) := do
  let language := judgment.language
  let conj (a b : Expr) : MetaM Expr := formulaApp language `and #[a, b]
  if operator == `someFuture || operator == `somePast then
    let eventual (a : Expr) : MetaM Expr := formulaApp language operator #[a]
    let φ := args₁[0]!
    let ψ := args₂[0]!
    return #[← eventual (← conj φ ψ), ← eventual (← conj φ (← eventual ψ)),
      ← eventual (← conj (← eventual φ) ψ)]
  let guard ← conj args₁[0]! args₂[0]!
  let binary (event : Expr) : MetaM Expr := formulaApp language operator #[guard, event]
  return #[← binary (← conj args₁[1]! args₂[1]!), ← binary (← conj args₁[1]! args₂[0]!),
    ← binary (← conj args₁[0]! args₂[1]!)]

/-- The TM or TM⁺ linearity rule for a shape. The pair is dispatched by position, which is why
`TemporalLinearity.lean` and `PlusTemporalLinearity.lean` carry identical premise orders. -/
private def linearityRule (judgment : Judgment) (operator : Name) : Name :=
  match operator with
  | `someFuture => judgment.language.ruleName
    ``FormalSystem.Theorems.ProofMode.futureLinearityCases
    ``FormalSystem.PlusLanguage.ProofMode.futureLinearityCases
  | `somePast => judgment.language.ruleName
    ``FormalSystem.Theorems.ProofMode.pastLinearityCases
    ``FormalSystem.PlusLanguage.ProofMode.pastLinearityCases
  | `untl => judgment.language.ruleName
    ``FormalSystem.Theorems.ProofMode.untilLinearityCases
    ``FormalSystem.PlusLanguage.ProofMode.untilLinearityCases
  | _ => judgment.language.ruleName
    ``FormalSystem.Theorems.ProofMode.sinceLinearityCases
    ``FormalSystem.PlusLanguage.ProofMode.sinceLinearityCases

/-- `llinearity cases d₁ d₂ as hTogether hFirst hSecond`: open the three ordered cases.

Each linearity rule takes its three cases as object-language implications, so every body goal is
opened in the context extended by its own case formula and closed by the deduction theorem before
the rule receives it -- the same shape `lsometimes cases` uses. -/
private def linearityEliminate (first second : Syntax) (names : Array Syntax) :
    TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  unless names.size == 3 do
    throwError "expected three body assumption names (together, first earlier, second earlier)"
  let proof₁ ← adaptProof (← elaborateProof first) judgment
  let proof₂ ← adaptProof (← elaborateProof second) judgment
  let source₁ ← proofJudgment proof₁
  let source₂ ← proofJudgment proof₂
  let some (operator, arity, args₁) ← linearityShape? judgment source₁.formula
    | throwError "llinearity cases requires a future, past, Until or Since fact"
  let some args₂ ← operatorArgs? judgment.language.formulaType operator arity source₂.formula
    | throwError "llinearity cases requires both facts to name the same temporal operator"
  let witnesses ← linearityCaseFormulas judgment operator args₁ args₂
  let deductionName := judgment.language.ruleName
    ``FormalSystem.Metalogic.Core.deductionTheorem
    ``FormalSystem.PlusLanguage.ProofMode.deductionTheorem
  let mut bodies : Array Expr := #[]
  let mut implications : Array Expr := #[]
  for witness in witnesses do
    let bodyContext ← mkAppM ``List.cons #[witness, judgment.context]
    let body ← mkFreshExprSyntheticOpaqueMVar
      (← derivationType judgment bodyContext judgment.formula)
    bodies := bodies.push body
    implications := implications.push
      (← mkAppM deductionName #[judgment.context, witness, judgment.formula, body])
  let result ← mkAppM (linearityRule judgment operator)
    #[proof₁, proof₂, implications[0]!, implications[1]!, implications[2]!]
  goal.assign result
  let mut goals : List MVarId := []
  for i in [:3] do
    let body := bodies[i]!
    let bodyGoal ← body.mvarId!.withContext do
      nameProof body.mvarId! names[i]!.getId
        (← assumptionProof (← requireJudgment body.mvarId!) witnesses[i]!)
    goals := goals ++ [bodyGoal]
  replaceMainGoal goals

elab_rules : tactic
  | `(tactic| ltemporal_cases $proof:term $[using [$terms:term,*]]?
      $[keeping [$kept:term,*]]? as $names:ident*) =>
    eventualityCases false proof (terms.map (·.getElems.map (·.raw)))
      ((kept.map (·.getElems.map (·.raw))).getD #[]) (names.map (·.raw))
  | `(tactic| ladvance $proof:term $[using [$terms:term,*]]?
      $[keeping [$kept:term,*]]? as $names:ident*) =>
    eventualityCases true proof (terms.map (·.getElems.map (·.raw)))
      ((kept.map (·.getElems.map (·.raw))).getD #[]) (names.map (·.raw))
  | `(tactic| ltemporal_intro $kind:ident $[using [$terms:term,*]]?
      keeping [$kept:term,*] $[as $names:ident*]?) => do
    introduceKeeping (← futureOrPast kind) (terms.map (·.getElems.map (·.raw)))
      (kept.getElems.map (·.raw)) (names.map (·.map (·.raw)) |>.getD #[])
  | `(tactic| ltemporal_use $proof:term) => temporalUse proof
  | `(tactic| luntil $kind:ident using $proof:term) => do
    binaryTemporal false (← guardOrEvent kind) proof
  | `(tactic| luntil intro) => binaryIntro false
  | `(tactic| lsince $kind:ident using $proof:term) => do
    binaryTemporal true (← guardOrEvent kind) proof
  | `(tactic| lsince intro) => binaryIntro true
  | `(tactic| lsometimes cases $proof:term as $names:ident*) =>
    sometimesEliminate proof (names.map (·.raw))
  | `(tactic| llinearity cases $first:term $second:term as $names:ident*) =>
    linearityEliminate first second (names.map (·.raw))
  | `(tactic| lsometimes $kind:ident using $proof:term) => sometimesIntroduce kind proof
  | `(tactic| ltime_reflect $[as $names:ident*]?) => timeReflect (names.map (·.map (·.raw)))
  | `(tactic| ltime_reflect using $proof:term $[as $name:ident]?) =>
    timeReflectUsing proof (name.map (·.getId))
end FormalSystem.Automation.ProofMode
