/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Tactic.FormulaPositions
import FormalSystem.Automation.ProofMode.Modal
import FormalSystem.Theorems.ProofMode.Congruence
import FormalSystem.Theorems.ProofMode.PlusModalTemporalBoolean
import Lean.Elab.Tactic.Rewrite

/-!
# Checked positional rewriting of native derivations

The planner retains the role of the target, polarity, scope demand and exact occurrence.
Replay invokes the pure congruence kernel and supplied derivations, with no inspection of a
provider body. Fact rewriting adds a new name and preserves the original object context.
-/

namespace FormalSystem.Automation.ProofMode

open FormalSystem.Tactic.FormulaSyntax (Language)

open Lean Meta Elab Tactic FormalSystem.Tactic.FormulaPositions
open FormalSystem.Theorems.ProofMode

initialize registerTraceClass `proofMode.rewrite

/-- A closed positional transfer plus its independently planned scope word and polarity. -/
structure PathCertificate where
  /-- Pure kernel descriptor. -/
  step : Expr
  /-- Outermost-first nonidentity demands. -/
  word : Array Name
  /-- Implication-antecedent parity. -/
  flips : Bool

private def composeSteps (outer inner : Expr) : MetaM Expr :=
  mkAppM ``Congruence.Step.comp #[outer, inner]

private def stepAt (j : Judgment) (rule : Name) (bundleSlots : Nat)
    (bundle : Expr) (arguments : Array Expr := #[]) : MetaM Expr := do
  mkAppOptM rule ((← j.carrierSlots) ++ Array.replicate bundleSlots none
    ++ #[some bundle] ++ arguments.map some ++ #[some j.frame])

/-- The implication-antecedent step at a fixed consequent, read off the `Boolean` instance. -/
private def impLeftStep (j : Judgment) (consequent : Expr) : MetaM Expr := do
  mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.impLeftStep
    ((← j.carrierSlots) ++ #[none, some consequent, some j.frame])

/-- The implication-consequent step at a fixed antecedent, read off the `Boolean` instance. -/
private def impRightStep (j : Judgment) (antecedent : Expr) : MetaM Expr := do
  mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.impRightStep
    ((← j.carrierSlots) ++ #[none, some antecedent, some j.frame])

/-- The body step of a necessity operator, from the operator's own bundle. -/
private def necessityStep (j : Judgment) (bundle : Expr) : MetaM Expr := do
  stepAt j ``FormalSystem.Theorems.ProofMode.Necessity.toStep 1 bundle

/-- The body step of one direction's universal tense operator. -/
private def tenseStep (j : Judgment) (past : Bool) : MetaM Expr := do
  stepAt j ``FormalSystem.Theorems.ProofMode.Tense.toStep 1
    (← j.temporalField (if past then `past else `future))

/-- A strict-operator position: the guard at a fixed event, or the event at a fixed guard. -/
private def strictStep (j : Judgment) (past guard : Bool) (other : Expr) : MetaM Expr := do
  let some bundle ← j.strictTense? past
    | throwError "this calculus has no strict {if past then "Since" else "Until"} operator"
  stepAt j (if guard then ``FormalSystem.Theorems.ProofMode.StrictTense.guardStep
    else ``FormalSystem.Theorems.ProofMode.StrictTense.eventStep) 2 bundle #[other]

/-- A one-step position. `narrow` demands the one-step operator itself and needs the direction's
discrete bundle; the wide form demands the direction's universal scope and is `eventStep` at
guard `⊥`, needing no declaration of its own. -/
private def oneStepStep (j : Judgment) (past narrow : Bool) : MetaM Expr := do
  if narrow then
    let some bundle ← j.discreteStep? past
      | throwError "this calculus has no integer-time data for its one-step operator"
    stepAt j ``FormalSystem.Theorems.ProofMode.DiscreteStep.toStep 7 bundle
  else
    strictStep j past false (← formulaApp j.language `bot #[])

private def negStep (j : Judgment) : MetaM Expr := do
  impLeftStep j (← formulaApp j.language `bot #[])

private def settledStep (j : Judgment) : MetaM Expr := do
  let some bundle ← j.stabilityNecessity?
    | throwError "this calculus has no settledness operator"
  necessityStep j bundle

private def onePosition (j : Judgment) (p : FormulaPosition) (exactNext : Bool) : MetaM Expr := do
  let left := p.arguments[0]!
  let right := p.arguments.getD 1 left
  match p.name with
  | `impLeft => impLeftStep j right
  | `impRight => impRightStep j left
  | `boxBody => necessityStep j (← j.modalBox)
  | `stabilityBody => settledStep j
  | `futureBody => tenseStep j false
  | `pastBody => tenseStep j true
  | `untilGuard => strictStep j false true right
  | `untilEvent => strictStep j false false left
  | `sinceGuard => strictStep j true true right
  | `sinceEvent => strictStep j true false left
  | `nextBody => oneStepStep j false exactNext
  | `prevBody => oneStepStep j true exactNext
  | `negBody => negStep j
  | `andLeft =>
    composeSteps (← negStep j)
      (← impLeftStep j (← formulaApp j.language `neg #[right]))
  | `andRight =>
    composeSteps (← negStep j)
      (← composeSteps (← impRightStep j left) (← negStep j))
  | `orLeft => composeSteps (← impLeftStep j right) (← negStep j)
  | `orRight => impRightStep j (← formulaApp j.language `neg #[left])
  | `possibilityBody | `settledPossibilityBody =>
    let middle ← if p.name == `possibilityBody then necessityStep j (← j.modalBox)
      else settledStep j
    composeSteps (← negStep j) (← composeSteps middle (← negStep j))
  | `futureEvent => strictStep j false false (← formulaApp j.language `top #[])
  | `pastEvent => strictStep j true false (← formulaApp j.language `top #[])
  | _ => throwError "no checked congruence for position {p.name}"

/-- Construct one shared native path certificate; Plus uses its native step instances. -/
def pathCertificate (j : Judgment) (path : Array FormulaPosition)
    (evidenceWord : Array Name := #[]) : MetaM PathCertificate := do
  let mut step ← mkAppM ``Congruence.Step.identity #[← j.congruenceKit]
  let plan := planPath path evidenceWord
  for (position, exactNext) in plan.positions.reverse do
    step ← composeSteps (← onePosition j position exactNext) step
  return ⟨step, plan.word, plan.flips⟩

/-- A rule statement, never its proof body, including a possible scoped equivalence. -/
structure RewriteEvidence where
  /-- Native data supplied by the caller. -/
  proof : Expr
  /-- Original native judgment. -/
  judgment : Judgment
  /-- Unary modalities preceding the leaf implication/equivalence. -/
  word : Array Name
  /-- Left formula in the user's orientation. -/
  left : Expr
  /-- Right formula in the user's orientation. -/
  right : Expr
  /-- Whether both implication directions are available. -/
  equivalence : Bool

/-- The scope operators a rewrite walks outward through, read off the goal's own instances: the
four every temporal-modal calculus has, the one-step pair, and the settledness scope exactly when
the resolved `Modal` instance carries a second necessity operator. No language is named, so a
further calculus with its own second operator reaches the same list with no edit here. -/
private def scopeOperators (j : Judgment) : MetaM (Array Name) := do
  let base := #[`box, `allFuture, `allPast, `next, `prev]
  if (← j.stabilityNecessity?).isSome then return base.push `stab else return base

/-- Read the outer scope word and leaf implication, retaining its actual native indices. -/
def readRewriteEvidence (proof : Expr) : MetaM RewriteEvidence := do
  let some j ← judgment? (← inferType proof)
    | throwError "lrewrite requires a native implication or equivalence"
  let mut current := j.formula
  let mut word := #[]
  for _ in [:64] do
    current ← instantiateMVars current
    if current.getAppFn.isMVar then
      throwError "rewrite rule has an undetermined conclusion; supply its formula parameters"
    let mut next := none
    for operator in ← scopeOperators j do
      if let some args ← rigidOperatorArgs? j.language.formulaType operator 1 current then
        next := some (operator, args[0]!)
        break
    match next with
    | some (operator, body) =>
      word := word.push operator
      current := body
    | none => break
  let iffState ← saveState
  if let some args ← rigidOperatorArgs? j.language.formulaType `and 2 current then
    if let some lhs ← rigidOperatorArgs? j.language.formulaType `imp 2 args[0]! then
      if let some rhs ← rigidOperatorArgs? j.language.formulaType `imp 2 args[1]! then
        let sourceMVars ← getMVars current
        let converse ← isDefEq lhs[0]! rhs[1]!
        let converse := converse && (← isDefEq lhs[1]! rhs[0]!)
        let changed ← sourceMVars.anyM (·.isAssigned)
        if converse && !changed then
          return ⟨proof, j, word, lhs[0]!, lhs[1]!, true⟩
  iffState.restore
  let some args ← rigidOperatorArgs? j.language.formulaType `imp 2 current
    | throwError "expected an implication or a conjunction of converse implications"
  return ⟨proof, j, word, args[0]!, args[1]!, false⟩

private def wordStep (j : Judgment) (word : Array Name) : MetaM Expr := do
  let mut positions := #[]
  for operator in word do
    let names := positionNames operator
    positions := positions.push ⟨names[0]!, operator, #[j.formula], 0⟩
  return (← pathCertificate j positions word).step

private def closedRule (j : Judgment) (rule : Name) (arguments : Array Expr) : MetaM Expr := do
  let proof ← mkAppOptM rule (#[some j.frame] ++ arguments.map some)
  adaptProof proof j

private def evidenceArrow (j : Judgment) (e : RewriteEvidence)
    (reverse : Bool) : MetaM Expr := do
  if reverse && !e.equivalence then
    throwError "one-way implication has the wrong direction for this goal/fact and polarity"
  let proof ← adaptProof e.proof j
  if !e.equivalence then return proof
  let forward ← formulaApp j.language `imp #[e.left, e.right]
  let backward ← formulaApp j.language `imp #[e.right, e.left]
  let rule := if reverse then ``FormalSystem.Theorems.ProofMode.ConjElim.rceImp
    else ``FormalSystem.Theorems.ProofMode.ConjElim.lceImp
  let projection ← mkAppOptM rule
    ((← j.carrierSlots) ++ #[none, some j.frame, some forward, some backward])
  let projected ← mkAppM ``Congruence.Step.demandMono #[← wordStep j e.word, projection]
  modusPonens j (← adaptProof projected j) proof

private def liftClosed (j : Judgment) (proof : Expr) (word : Array Name) : MetaM Expr := do
  let empty ← contextExpr j.formulaType #[]
  let mut proof ← adaptProof proof { j with context := empty }
  for operator in word.reverse do
    let scope ← match operator with
      | `box => pure Scope.necessity
      | `stab => pure Scope.settled
      | `allFuture => pure Scope.future
      | `allPast => pure Scope.past
      | _ => throwError "closed Next/Previous necessitation needs its separate existence premise"
    let some source ← judgment? (← inferType proof) | throwError "expected a closed derivation"
    let (rule, parameters) ← scope.rule j
    proof ← mkAppM rule (parameters ++ #[empty, source.formula, proof])
  adaptProof proof j

/-- The closed schema carrying a `□` fact out to another single scope, read off the goal's own
instances: the `□`-into-temporal crossing for `G` and `H`, the stability bundle's bridge from
`□` for the settledness operator. -/
private def crossingSchema (j : Judgment) (target : Name) (leaf : Expr) : MetaM Expr := do
  let crossingRule (rule : Name) : MetaM Expr := do
    let slots := (← j.carrierSlots) ++
      #[none, some j.frame, none, none, none, none, some (← j.boxCrossing), some leaf]
    mkAppOptM rule slots
  match target with
  | `allFuture =>
    crossingRule ``FormalSystem.Theorems.ProofMode.ModalTemporalBoolean.necToFuture
  | `allPast =>
    crossingRule ``FormalSystem.Theorems.ProofMode.ModalTemporalBoolean.necToPast
  | `stab =>
    let some bundle ← j.stability?
      | throwError "this calculus has no settledness operator"
    let slots := (← j.carrierSlots) ++ #[none, some bundle, some j.frame, some leaf]
    mkAppOptM ``FormalSystem.Theorems.ProofMode.Stability.fromBox slots
  | _ => throwError "unsupported boxed scope conversion"

/-- The iteration schema for a single scope word — modal 4 at a necessity operator, temporal 4
at a direction — as a rule name plus the bundle it is projected from. Both are read off the
goal's own instance, so neither names a language. -/
private def iterationRule (j : Judgment) (operator : Name) : MetaM (Name × Expr) := do
  match operator with
  | `box => return (``FormalSystem.Theorems.ProofMode.Necessity.four, ← j.modalBox)
  | `allFuture =>
    return (``FormalSystem.Theorems.ProofMode.Tense.four, ← j.temporalField `future)
  | `allPast =>
    return (``FormalSystem.Theorems.ProofMode.Tense.four, ← j.temporalField `past)
  | _ => throwError "no iteration rule for the requested scope"

private def scopeConvert (j : Judgment) (proof : Expr) (source target : Array Name)
    (leaf : Expr) : MetaM Expr := do
  if source == target then return proof
  if source.size == 1 && target.size == 1 && source[0]! == `box then
    let schema ← crossingSchema j target[0]! leaf
    return ← modusPonens j (← adaptProof schema j) proof
  if source.size == 1 && !target.isEmpty && target.all (· == source[0]!) then
    let operator := source[0]!
    let (rule, bundle) ← iterationRule j operator
    let mut proof := proof
    let mut body := leaf
    for _ in [:target.size - 1] do
      let slots := (← j.carrierSlots) ++ #[some bundle, some j.frame, some body]
      let schema ← mkAppOptM rule slots
      proof ← modusPonens j (← adaptProof schema j) proof
      body ← formulaApp j.language operator #[body]
    return proof
  throwError "missing scoped rewrite evidence: available {source}, required {target}"

private def supportedScopeConversion (source target : Array Name) : Bool :=
  source == target || (source.size == 1 && target.size == 1 && source[0]! == `box &&
    #[`allFuture, `allPast, `stab].contains target[0]!) ||
  (source.size == 1 && !target.isEmpty && target.all (· == source[0]!) &&
    #[`box, `allFuture, `allPast].contains source[0]!)

/-- Plan the replacement on formula syntax before building or discharging a certificate. -/
def rewriteReplacement (j : Judgment) (e : RewriteEvidence) (occurrence : Occurrence)
    (symm : Bool) : MetaM Expr := do
  let old := if symm then e.right else e.left
  let new := if symm then e.left else e.right
  unless ← isDefEq occurrence.formula old do
    throwError "selected occurrence does not match the rule"
  let replacement ← instantiateMVars (← occurrence.replace j.language new)
  if replacement.hasExprMVar then
    throwError "rewrite leaves an undetermined formula parameter; supply its arguments explicitly"
  if replacement == (← instantiateMVars j.formula) then
    throwError "rewrite would leave the formula unchanged"
  return replacement

/-- Replay one selected native rewrite and return the whole-formula implication. -/
def rewriteCertificate (j : Judgment) (e : RewriteEvidence) (occurrence : Occurrence)
    (goalRole symm : Bool) (expose : Bool := false) : MetaM (Expr × Expr × List MVarId) := do
  let replacement ← rewriteReplacement j e occurrence symm
  let certificate ← pathCertificate j occurrence.path e.word
  let reverseOriginal := (goalRole != certificate.flips) != symm
  let a := if reverseOriginal then e.right else e.left
  let b := if reverseOriginal then e.left else e.right
  let leaf ← formulaApp j.language `imp #[a, b]
  let empty ← contextExpr j.formulaType #[]
  let closed ← isDefEq e.judgment.context empty
  let premiseJudgment := if closed then { j with context := empty } else j
  let mut premise ← evidenceArrow premiseJudgment e reverseOriginal
  let mut obligations := []
  let mut route := "exact"
  if e.word.isEmpty && closed then
    route := "closed"
    premise ← liftClosed j premise certificate.word
  else if supportedScopeConversion e.word certificate.word then
    premise ← adaptProof (← scopeConvert premiseJudgment premise e.word certificate.word leaf) j
    if e.word != certificate.word then route := "conversion"
  else
      unless expose && !certificate.word.isEmpty do
        throwError "missing scoped rewrite evidence: \
          available {e.word}, required {certificate.word}"
      route := "exposed"
      let mut demanded := leaf
      for operator in certificate.word.reverse do
        demanded ← formulaApp j.language operator #[demanded]
      let kernelDemand ← mkAppM ``Congruence.Step.demand #[certificate.step, leaf]
      unless ← isDefEq demanded kernelDemand do throwError "scope planner/kernel demand mismatch"
      let needed ← mkFreshExprSyntheticOpaqueMVar (← derivationType j j.context demanded)
      premise := needed
      obligations := [needed.mvarId!]
  let transfer ← mkAppM ``Congruence.Step.transfer #[certificate.step, a, b]
  let result ← modusPonens j (← adaptProof transfer j) premise
  trace[proofMode.rewrite] "rule {e.proof}, path {occurrence.path.map (·.name)}, \
    demand {certificate.word}, route {route}, frame {j.frame}, \
    goal={goalRole}, reversed={reverseOriginal}, output {replacement}"
  return (result, replacement, obligations)

/-- Side conditions of a rule are solved only by exact local evidence, never proof search. -/
def resolveRuleParameters (parameters : Array Expr) : MetaM (List MVarId) := do
  let mut pending := []
  for parameter in parameters do
    if !parameter.isMVar || (← parameter.mvarId!.isAssigned) then continue
    let type ← instantiateMVars (← inferType parameter)
    if type.hasExprMVar then
      throwError "rewrite premise has undetermined parameters; supply the rule arguments"
    if ← isProp type then
      for localDecl in ← getLCtx do
        if localDecl.isImplementationDetail then continue
        let saved ← saveState
        if ← isDefEq type localDecl.type then
          parameter.mvarId!.assign localDecl.toExpr
          break
        saved.restore
    else if (← judgment? type).isNone then
      throwError "rewrite has an undetermined data parameter; supply it explicitly"
    if !(← parameter.mvarId!.isAssigned) && type.isAppOf ``LE.le then
      let arguments := type.getAppArgs
      if arguments.size >= 4 then
        let carrier ← inferType arguments[arguments.size - 1]!
        if ← isDefEq carrier (mkConst ``FormalSystem.ProofSystem.FrameClass) then
          try
            let decision ← whnf (← mkDecide type)
            if decision.isConstOf ``Bool.true then
              parameter.mvarId!.assign (← mkDecideProof type)
            else if decision.isConstOf ``Bool.false then
              throwError "incompatible concrete frame classes in rewrite rule"
          catch error =>
            -- Abstract tags are kept as obligations; a computed false gate is rejected.
            if !(← instantiateMVars type).hasFVar && !(← instantiateMVars type).hasExprMVar then
              throw error
    if !(← parameter.mvarId!.isAssigned) then
      parameter.mvarId!.setKind .syntheticOpaque
      pending := pending ++ [parameter.mvarId!]
  return pending

/-- Read the parameters inserted by elaborating a rewrite rule. -/
def rewriteParameters (proof : Expr) (parameters : Array Expr) : MetaM (Array Expr) :=
  proofParameters proof parameters

/-- Prepare a once-elaborated theorem by its type; derivation values remain opaque. -/
def prepareRewriteRule (proof : Expr) (j : Judgment) :
    MetaM (RewriteEvidence × Array Expr) := do
  let (parameters, _, type) ← forallMetaTelescopeReducing (← inferType proof)
  if type.isAppOf ``Eq then
    throwError "formula equalities belong to named views (lunfold or lfold)"
  let some source ← judgment? type | throwError "expected a native rewrite rule"
  unless source.language == j.language do throwError "rewrite rule uses another object language"
  if source.frame.isMVar then discard <| isDefEq source.frame j.frame
  if source.context.isMVar then
    discard <| isDefEq source.context (← contextExpr j.formulaType #[])
  return (← readRewriteEvidence (mkAppN proof parameters), ← rewriteParameters proof parameters)

/-- Elaborate an explicit rule term once, including its implicit premises. -/
def elaborateRewriteRule (term : Syntax) (j : Judgment) :
    TacticM (RewriteEvidence × Array Expr) := do
  prepareRewriteRule (← elaborateProof term) j

/-- Every unassigned proof hole must be represented by an explicit remaining goal. -/
def checkRewriteHoles (proof : Expr) (allowed : List MVarId) : MetaM Unit := do
  for mvarId in ← getMVars (← instantiateMVars proof) do
    unless allowed.contains mvarId do
      throwError "rewrite contains an unaccounted implicit premise; provide its evidence explicitly"

/-- Keep only live rule premises; remove this invocation's discarded elaboration jobs. -/
def retainedRewriteParameters (parameters : Array Expr) (proof : Expr)
    (firstNewIndex : Nat) : TacticM (Array Expr) := do
  let retained ← getMVars (← instantiateMVars proof)
  let mut result := #[]
  let mut discarded := []
  for parameter in parameters do
    if !parameter.isMVar || (← parameter.mvarId!.isAssigned) then continue
    let mvarId := parameter.mvarId!
    if retained.contains mvarId then result := result.push parameter
    else if (← mvarId.getDecl).index >= firstNewIndex then discarded := mvarId :: discarded
  modifyThe Term.State fun state =>
    { state with
      syntheticMVars := discarded.foldl (fun entries mvarId => entries.erase mvarId)
        state.syntheticMVars
      pendingMVars := state.pendingMVars.filter (!discarded.contains ·) }
  return result

/-- Find a unique applicable occurrence, or the first one for deterministic simplification. -/
def chooseRewriteOccurrence (j : Judgment) (e : RewriteEvidence) (symm : Bool)
    (path : Option (Array Name)) : MetaM Occurrence := do
  if let some path := path then return ← selectOccurrence j.language j.formula path
  let mut candidates : Array Occurrence := #[]
  let old := if symm then e.right else e.left
  for occurrence in ← formulaOccurrences j.language j.formula do
    let saved ← saveState
    if ← isDefEq occurrence.formula old then
      candidates := candidates.push occurrence
    saved.restore
  if candidates.isEmpty then
    let wrappers ← stoppedWrappers j.language j.formula
    if !wrappers.isEmpty then
      throwError "no matching rewrite occurrence; traversal stopped at {wrappers} \
        (no registered position)"
    throwError "no matching rewrite occurrence"
  if candidates.size != 1 then
    throwError "ambiguous rewrite ({candidates.size} occurrences); select a path from \
      {candidates.map fun occurrence => occurrence.path.map (·.name)}"
  return candidates[0]!

/-- Install a checked whole-formula certificate at the explicitly planned conclusion type. -/
def finishRewrite (goal : MVarId) (j : Judgment) (proof replacement : Expr)
    (pending : List MVarId) (fact : Option (Expr × Name)) : TacticM Unit := do
  if (← instantiateMVars replacement).hasExprMVar then
    throwError "rewrite leaves an undetermined formula parameter; supply the rule arguments"
  checkRewriteHoles proof pending
  match fact with
  | some (source, name) =>
    let result ← modusPonens j proof source
    let expected ← derivationType j j.context replacement
    unless ← isDefEq (← inferType result) expected do
      throwError "rewrite certificate does not prove the planned fact"
    replaceMainGoal (pending ++ [← nameProof goal name (← mkExpectedTypeHint result expected)])
  | none =>
    let next ← mkFreshExprSyntheticOpaqueMVar (← derivationType j j.context replacement)
    let result ← modusPonens j proof next
    unless ← isDefEq (← inferType result) (← goal.getType) do
      throwError "rewrite certificate does not reconstruct the original goal"
    goal.assign result
    replaceMainGoal (pending ++ [next.mvarId!])

/-- Apply a checked rewrite at a goal or add a rewritten fact, transactionally. -/
def nativeRewrite (term : Syntax) (symm : Bool) (path : Option (Array Name))
    (fact : Option (Syntax × Name)) (expose : Bool) : TacticM Unit := withMainContext do
  let saved ← saveState
  try
    let goal ← getMainGoal
    let goalJudgment ← requireJudgment goal
    let fact ← fact.mapM fun (term, name) => do
      let proof ← elaborateProof term
      let some j ← judgment? (← inferType proof) | throwError "expected a native fact"
      let proof ← adaptProof proof goalJudgment
      return (proof, name, j.formula)
    let j := { goalJudgment with formula := fact.map (·.2.2) |>.getD goalJudgment.formula }
    let factValue := fact.map fun (proof, name, _) => (proof, name)
    let firstNewIndex := (← getMCtx).mvarCounter
    let raw ← elaborateProof term
    let (e, parameters) ← prepareRewriteRule raw j
    let occurrence ← chooseRewriteOccurrence j e symm path
    let (certificate, replacement, sideGoals) ←
      rewriteCertificate j e occurrence fact.isNone symm expose
    let parameters ← retainedRewriteParameters parameters certificate firstNewIndex
    let parameterGoals ← resolveRuleParameters parameters
    unless expose || parameterGoals.isEmpty do
      throwError "rewrite requires side conditions; supply evidence or use (obligations := expose)"
    finishRewrite goal j certificate replacement (parameterGoals ++ sideGoals) factValue
  catch error =>
    saved.restore
    throw error

/-- Rewrite through checked derivation congruence, optionally at one explicit formula path. -/
syntax (name := lrewrite) "lrewrite" (ppSpace "←")? ppSpace colGt term:max
  (ppSpace "(" &"path" " := " "[" ident,* "]" ")")?
  (ppSpace "at" ppSpace colGt term ppSpace "as" ppSpace colGt ident)?
  (ppSpace "(" &"obligations" " := " ident ")")? : tactic

elab_rules : tactic
  | `(tactic| lrewrite $[←%$reverse]? $rule:term $[(path := [$path:ident,*])]?
      $[at $fact:term as $name:ident]? $[(obligations := $mode:ident)]?) => do
    if let some mode := mode then
      unless mode.getId == `expose do throwError "expected obligations := expose"
    nativeRewrite rule reverse.isSome
      (path.map (·.getElems.map (·.getId)))
      (fact.map fun fact => (fact, name.get!.getId)) mode.isSome

/-- Build a `Judgment` for a NAMED language, for the compile-time adequacy validators only.

The validators below are the one place in the frontend that must name both languages: their job
is to check every adapter in each calculus at compile time, so they loop over both by
construction. That is not goal dispatch, and it is why this enumeration is sited here, beside
the loop that already carries it, rather than in `Meta.lean` — which reads its judgments
structurally and names no language at all. No elaborator calls this. -/
private def judgmentOfLanguage (language : Language) (frame context formula : Expr) : Judgment :=
  { formulaType := language.formulaType
    derivation := match language with
      | .tm => ``FormalSystem.ProofSystem.DerivationTree
      | .plus => ``FormalSystem.PlusLanguage.PlusDerivationTree
    frame := frame
    context := context
    formula := formula }

/-- Validate every finite scope adapter's actual telescope at module elaboration, including
native Plus arguments. This catches runtime-builder drift without a Cartesian proof suite. -/
def validateScopeAdapters : MetaM Unit := do
  for language in #[Language.tm, Language.plus] do
    let frame := mkConst ``FormalSystem.ProofSystem.FrameClass.Base
    let plain ← formulaApp language `bot #[]
    let probe : Judgment := judgmentOfLanguage language frame (← contextExpr
      language.formulaType #[]) plain
    let settled := (← probe.stabilityNecessity?).isSome
    let leaf ← if settled then formulaApp language `stab #[plain] else pure plain
    let mut routes := #[(#[`box], #[`allFuture]), (#[`box], #[`allPast]),
      (#[`box], #[`box, `box]), (#[`allFuture], #[`allFuture, `allFuture]),
      (#[`allPast], #[`allPast, `allPast])]
    if settled then routes := routes.push (#[`box], #[`stab])
    for (source, target) in routes do
      let mut sourceFormula := leaf
      for operator in source.reverse do
        sourceFormula ← formulaApp language operator #[sourceFormula]
      let mut targetFormula := leaf
      for operator in target.reverse do
        targetFormula ← formulaApp language operator #[targetFormula]
      let context ← contextExpr language.formulaType #[sourceFormula]
      let judgment : Judgment := judgmentOfLanguage language frame context targetFormula
      let result ← scopeConvert judgment (← assumptionProof judgment sourceFormula)
        source target leaf
      unless ← isDefEq (← inferType result) (← derivationType judgment context targetFormula) do
        throwError "scope adapter has an incompatible result type: {source} to {target}"

run_elab validateScopeAdapters

/-- Check every positional builder, closed scope lift and iff projection against its planned
formula. Runtime constant arities therefore have a compile-time backstop in both languages. -/
def validateRewriteAdapters : MetaM Unit := do
  for language in #[Language.tm, Language.plus] do
    withLocalDeclD `A (mkConst language.formulaNamespace) fun a => do
      withLocalDeclD `B (mkConst language.formulaNamespace) fun b => do
        withLocalDeclD `C (mkConst language.formulaNamespace) fun c => do
          let frame := mkConst ``FormalSystem.ProofSystem.FrameClass.Base
          let context ← contextExpr language.formulaType #[]
          let j : Judgment := judgmentOfLanguage language frame context a
          for operator in formulaViewOperators language do
            let names := positionNames operator
            let arguments := if names.size == 2 then #[a, c] else #[a]
            for index in [:names.size] do
              let position : FormulaPosition := ⟨names[index]!, operator, arguments, index⟩
              let hints := if operator == `next || operator == `prev then
                  #[#[], #[operator]] else #[#[]]
              for hint in hints do
                let cert ← pathCertificate j #[position] hint
                let old := arguments[index]!
                let original ← position.replace language old
                let changed ← position.replace language b
                let arrow ← formulaApp language `imp #[old, b]
                let mut demand := arrow
                for scope in cert.word.reverse do
                  demand ← formulaApp language scope #[demand]
                let conclusion ← if cert.flips then
                    formulaApp language `imp #[changed, original]
                  else formulaApp language `imp #[original, changed]
                let expected ← derivationType j context
                  (← formulaApp language `imp #[demand, conclusion])
                let transfer ← mkAppM ``Congruence.Step.transfer #[cert.step, old, b]
                unless ← isDefEq (← inferType transfer) expected do
                  throwError "positional adapter has an incompatible telescope: {position.name}"
          let identity ← mkAppM ``Congruence.Kit.refl #[← j.congruenceKit, a]
          let arrow ← formulaApp language `imp #[a, a]
          let pair ← mkAppM ``FormalSystem.Theorems.ProofMode.Boolean.conjIntro
            #[identity, identity]
          let scopes := (#[`box, `allFuture, `allPast] : Array Name) ++
            (if (← j.stabilityNecessity?).isSome then #[`stab] else #[])
          for scope in scopes do
            let lifted ← liftClosed j identity #[scope]
            let expected ← derivationType j context (← formulaApp language scope #[arrow])
            unless ← isDefEq (← inferType lifted) expected do
              throwError "closed scope adapter has an incompatible telescope: {scope}"
            let equivalence ← liftClosed j pair #[scope]
            let evidence ← readRewriteEvidence equivalence
            for reverse in #[false, true] do
              let projected ← evidenceArrow j evidence reverse
              unless ← isDefEq (← inferType projected) expected do
                throwError "scoped equivalence projection has an incompatible telescope: {scope}"

run_elab validateRewriteAdapters

end FormalSystem.Automation.ProofMode
