/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Meta

/-!
# Named propositional steps for deeply embedded proofs

The commands apply native derivation-producing rules. Local names contain source-context
derivations, so a theorem from an outer scope cannot enter a smaller object context silently.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

/-! ## Generic rule application

Each helper below applies ONE generic interface rule, resolved from the goal's own carrier. The
frontend names no language in any of them: the formula type and the derivation family come from
`Judgment.carrierSlots`, and the interface instance is synthesized from that carrier.

Every rule's formula operands are passed EXPLICITLY alongside the object context. A class member
states its premise over `HasImp.imp A B` or `Sig.and A B`, while the goal carries the
per-language `imp` or `and`; unification does not solve the generic head against the concrete
one on its own, and `mkAppM` with the operands left implicit fails with `result contains
metavariables` (both measured). -/

/-- The body goal of a checked deduction step. `args` are the goal implication's two operands.
The current goal is assigned the generic deduction theorem applied to the fresh body goal, which
is returned for the caller to name and continue in. -/
private def deductionBody (goal : MVarId) (judgment : Judgment) (args : Array Expr) :
    MetaM MVarId := do
  let context ← mkAppM ``List.cons #[args[0]!, judgment.context]
  let body ← mkFreshExprSyntheticOpaqueMVar (← derivationType judgment context args[1]!)
  goal.assign (← mkAppOptM ``FormalSystem.Theorems.ProofMode.BooleanTransform.deduction
    ((← judgment.carrierSlots) ++
      #[none, some judgment.frame, some judgment.context, some args[0]!, some args[1]!,
      some body]))
  return body.mvarId!

/-- Project one side of an object conjunction. `side` is `` `left `` or `` `right ``; `args` are
the conjunction's two operands and `context` the object context both live in. -/
private def conjProjection (judgment : Judgment) (side : Name) (context : Expr)
    (args : Array Expr) (proof : Expr) : MetaM Expr := do
  let rule := if side == `left then ``FormalSystem.Theorems.ProofMode.Boolean.conjElimL
    else ``FormalSystem.Theorems.ProofMode.Boolean.conjElimR
  mkAppOptM rule ((← judgment.carrierSlots) ++
      #[none, some judgment.frame, none, some context, some args[0]!, some args[1]!, some proof])

/-- Join two branch derivations over an object disjunction. `args` are the disjunction's two
operands; the conclusion is the goal's own. -/
private def disjSplit (judgment : Judgment) (args : Array Expr)
    (proof left right : Expr) : MetaM Expr := do
  mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.disjCases ((← judgment.carrierSlots) ++
      #[none, some judgment.frame, some judgment.context, some args[0]!, some args[1]!,
      some judgment.formula, some proof, some left, some right])

private def start (names : Array Syntax) : TacticM Unit := withMainContext do
  let mut goal ← getMainGoal
  let judgment ← requireJudgment goal
  let formulas ← contextEntries judgment.context
  if !names.isEmpty && names.size != formulas.size then
    throwError "lstart expected {formulas.size} hypothesis names"
  for i in [:formulas.size] do
    let proof ← assumptionProof judgment formulas[i]!
    let name := if names.isEmpty then Name.mkSimple s!"h{i + 1}" else names[i]!.getId
    goal ← nameProof goal name proof
  replaceMainGoal [goal]

private def introduce (name : Name) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some args ← operatorArgs? judgment.formulaType `imp 2 judgment.formula
    | throwError "lintro expected an object-language implication"
  let body ← deductionBody goal judgment args
  let bodyJudgment ← requireJudgment body
  let body ← body.withContext do
    nameProof body name (← assumptionProof bodyJudgment args[0]!)
  replaceMainGoal [body]

private def exactProof (term : Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let proof ← elaborateProof term
  let proof ← adaptProof proof judgment
  unless ← isDefEq (← inferType proof) (← goal.getType) do
    throwError "the derivation does not prove the current object-language conclusion"
  goal.assign proof
  replaceMainGoal []

/-- Apply a once-elaborated native theorem; leave data parameters inferable from its premises.
Only holes created since `firstNewIndex` become new goals. Proposition and native derivation
premises come first, followed by object implications and then undetermined data parameters.

`firstNewIndex` MUST be snapshotted from `(← getMCtx).mvarCounter` BEFORE `proof` is elaborated.
The goal-partitioning loop below drops every metavariable whose declaration index is below
`firstNewIndex`, and elaborating the proof term is what creates the rule's own parameter
metavariables. A counter read AFTER elaboration therefore sits above all of them, so every
parameter metavariable is filtered out, none becomes a goal, and the surrounding `by` block fails
later with an opaque placeholder-synthesis error rather than at this call. `applyProof` below is
the in-tree caller that reads the counter in the required order. -/
def applyDerivationProof (proof : Expr) (firstNewIndex : Nat) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let (parameters, binders, type) ← forallMetaTelescopeReducing (← inferType proof)
  let allParameters ← proofParameters proof parameters
  let mut proof := mkAppN proof parameters
  let some source ← judgment? type | throwError "lapply expected a derivation-producing theorem"
  let mut conclusion := source.formula
  let mut antecedents : Array Expr := #[]
  let mut matched := false
  for _ in [:64] do
    if ← isDefEq conclusion judgment.formula then
      matched := true
      break
    let some args ← operatorArgs? judgment.formulaType `imp 2 conclusion
      | throwError "lapply conclusion does not match the goal"
    antecedents := antecedents.push args[0]!
    conclusion := args[1]!
  unless matched do throwError "lapply exceeded the implication-chain limit"
  proof ← adaptProof proof judgment
  let mut premises : Array MVarId := #[]
  for antecedent in antecedents do
    let premise ← mkFreshExprSyntheticOpaqueMVar
      (← derivationType judgment judgment.context antecedent)
    proof ← modusPonens judgment proof premise
    premises := premises.push premise.mvarId!
  -- Defensive invariant check with no constructible trigger from user syntax: once the
  -- implication chain above has matched the conclusion against `judgment.formula` and
  -- `adaptProof` has aligned frame class, object language and context, the two types agree by
  -- construction. A frame-class mismatch -- the nearest candidate trigger -- is rejected one
  -- step earlier by `adaptProof` with "different frame classes; supply an explicitly lifted
  -- derivation" (measured). Hence no `#guard_msgs` pin for this arm.
  unless ← isDefEq (← inferType proof) (← goal.getType) do
    throwError "the applied rule produced an incompatible judgment"
  for i in [:parameters.size] do
    if binders[i]!.isInstImplicit && !(← parameters[i]!.mvarId!.isAssigned) then
      let instanceGoal := parameters[i]!.mvarId!
      let instanceType ← instanceGoal.getType
      let message := m!"lapply could not synthesize the required instance {instanceType}"
      unless ← Term.synthesizeInstMVarCore instanceGoal (extraErrorMsg? := some message) do
        throwError message
  goal.assign proof
  let mut proofGoals : List MVarId := []
  let mut dataGoals : List MVarId := []
  for parameter in allParameters do
    if !parameter.isMVar || (← parameter.mvarId!.isAssigned) then continue
    let id := parameter.mvarId!
    if (← id.getDecl).index < firstNewIndex then continue
    let type ← inferType parameter
    if (← isProp type) || (← judgment? type).isSome then
      id.setKind .syntheticOpaque
      proofGoals := proofGoals ++ [id]
    else
      id.setKind .natural
      dataGoals := dataGoals ++ [id]
  replaceMainGoal (proofGoals ++ premises.toList ++ dataGoals)

private def applyProof (term : Syntax) : TacticM Unit := withMainContext do
  let saved ← saveState
  try
    let firstNewIndex := (← getMCtx).mvarCounter
    applyDerivationProof (← elaborateProof term) firstNewIndex
  catch error => saved.restore; throw error

private def splitConjunction : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some args ← operatorArgs? judgment.formulaType `and 2 judgment.formula
    | throwError "lsplit expected an object-language conjunction"
  let left ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context args[0]!)
  let right ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context args[1]!)
  goal.assign (← mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.conjIntro
    ((← judgment.carrierSlots) ++
      #[none, some judgment.frame, some judgment.context, some args[0]!, some args[1]!,
      some left, some right]))
  replaceMainGoal [left.mvarId!, right.mvarId!]

private def haveProof (name : Name) (formulaTerm : Syntax)
    (proofTerm : Option Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let formula ← Term.elabTerm formulaTerm (some judgment.formulaType)
  let proofGoal ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context formula)
  let context ← mkAppM ``List.cons #[formula, judgment.context]
  let continuation ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment context judgment.formula)
  let proof ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.cutIn
    ((← judgment.carrierSlots) ++
      #[none, none, some judgment.frame, some judgment.context, some formula,
      some judgment.formula, some proofGoal, some continuation])
  goal.assign proof
  let continuationGoal ← continuation.mvarId!.withContext do
    let continuationJudgment ← requireJudgment continuation.mvarId!
    nameProof continuation.mvarId! name (← assumptionProof continuationJudgment formula)
  match proofTerm with
  | none => replaceMainGoal [proofGoal.mvarId!, continuationGoal]
  | some term =>
    let value ← adaptProof (← elaborateProof term) { judgment with formula }
    unless ← isDefEq (← inferType value) (← inferType proofGoal) do
      throwError "the supplied derivation does not prove the intermediate assertion"
    proofGoal.mvarId!.assign value
    replaceMainGoal [continuationGoal]

/-- `operatorArgs?`, with the degenerate branch refused. Accept when the formula's syntactic head
is the operator's own declaration -- the user wrote it -- or when the unification fallback matched
and neither extracted argument is `bot`.

`and` and `or` are `def`s over the `imp`/`bot` primitives, so `operatorArgs?`'s unification
fallback matches every derived operator unfolding to their shape. Ten such operators project real
sub-structure of their own definition and are accepted unchanged; `▽φ` is the one whose `or`-match
is fabricated, because `A ⋁ B` is `(¬A) → B` and `▽φ` is `(△¬φ) → ⊥`, so the match succeeds only
at `B := ⊥`. Naming `bot` is what separates the two without naming any modal or temporal operator.

This guards the `and` and `or` probes of the cases path only. `imp` keeps plain `operatorArgs?`:
`◇A`, `¬A` and `▽A` each match `imp` with a `bot` consequent, so the same refusal at the
implication boundary would reject `lintro` on every negation and `◇` goal. -/
private def booleanOperatorArgs? (type : Expr) (operator : Name) (arity : Nat) (formula : Expr) :
    MetaM (Option (Array Expr)) := do
  let formula ← instantiateMVars formula
  if let some name ← FormalSystem.Tactic.FormulaSyntax.operatorConst? type operator then
    if formula.getAppFn.constName? == some name then
      return some formula.getAppArgs
  let some args ← operatorArgs? type operator arity formula | return none
  let some botName ← FormalSystem.Tactic.FormulaSyntax.operatorConst? type `bot
    | return some args
  if args.any (fun argument => argument.getAppFn.constName? == some botName) then return none
  return some args

/-- Refuse a fact whose only disjunctive reading is the degenerate one: both `booleanOperatorArgs?`
probes fail on it, yet plain `operatorArgs?` matches `or` with `bot` as a branch. Both halves are
needed. Without the first, a written `A ⋁ ⊥` -- whose syntactic head IS `or`, so the cases path
accepts it -- would be refused here before the path ever saw it (measured). Without the second,
nothing distinguishes the fabricated match from the ten derived operators whose `and`/`or` match
projects real sub-structure of their own definition.

Probed without retaining its unification, so a formula the cases path goes on to accept is left
untouched. -/
private def refuseDegenerateCases (type formula : Expr) : MetaM Unit := do
  let degenerate ← withoutModifyingState do
    if (← booleanOperatorArgs? type `and 2 formula).isSome then return false
    if (← booleanOperatorArgs? type `or 2 formula).isSome then return false
    let some args ← operatorArgs? type `or 2 formula | return false
    let some botName ← FormalSystem.Tactic.FormulaSyntax.operatorConst? type `bot
      | return false
    return args.any fun argument => argument.getAppFn.constName? == some botName
  if degenerate then
    throwError "lcases will not open the degenerate branches of this fact: its disjunctive \
      reading has ⊥ on one side. Eliminate a ▽ fact with lsometimes cases, and a double \
      negation through the double-negation rules"

private def casesProof (term : Syntax) (leftName rightName : Name) : TacticM Unit :=
    withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let proof ← adaptProof (← elaborateProof term) judgment
  let some source ← judgment? (← inferType proof) | throwError "expected a derivation"
  let formulaType := judgment.formulaType
  refuseDegenerateCases formulaType source.formula
  if let some args ← booleanOperatorArgs? formulaType `and 2 source.formula then
    let left ← conjProjection judgment `left source.context args proof
    let right ← conjProjection judgment `right source.context args proof
    let goal ← nameProof goal leftName left
    replaceMainGoal [← nameProof goal rightName right]
  else if let some args ← booleanOperatorArgs? formulaType `or 2 source.formula then
    let leftContext ← mkAppM ``List.cons #[args[0]!, judgment.context]
    let rightContext ← mkAppM ``List.cons #[args[1]!, judgment.context]
    let left ← mkFreshExprSyntheticOpaqueMVar
      (← derivationType judgment leftContext judgment.formula)
    let right ← mkFreshExprSyntheticOpaqueMVar
      (← derivationType judgment rightContext judgment.formula)
    let result ← disjSplit judgment args proof left right
    goal.assign result
    let leftGoal ← left.mvarId!.withContext do
      nameProof left.mvarId! leftName (← assumptionProof (← requireJudgment left.mvarId!) args[0]!)
    let rightGoal ← right.mvarId!.withContext do
      nameProof right.mvarId! rightName
        (← assumptionProof (← requireJudgment right.mvarId!) args[1]!)
    replaceMainGoal [leftGoal, rightGoal]
  else
    throwError "lcases expected an object conjunction or disjunction"

/-! ## Nested introduction patterns

An `lpat` names a position, opens it anonymously, destructures an object conjunction, or splits an
object disjunction, to any depth. Every node elaborates onto rules already in the tree: `andFst`
and `andSnd` for a conjunction position, `orCases` for a disjunction position, and `nameProof` for
a name. No rule exists to serve a pattern.
-/

/-- Introduction patterns for `lcases` and `lintro`: a name, an anonymous `_`, a conjunction
destructuring `⟨…⟩`, or a disjunction split `(… | …)`, nested to any depth. -/
declare_syntax_cat lpat

/-- Name the fact at this pattern position. -/
syntax (name := lpatName) ident : lpat

/-- Open this pattern position without naming its fact. -/
syntax (name := lpatAnonymous) "_" : lpat

/-- Destructure an object conjunction into two or more components. A flat tuple right-nests
against a right-associated `and`, so `⟨a, b, c⟩` reads `A ⋀ (B ⋀ C)`. -/
syntax (name := lpatTuple) "⟨" lpat ", " lpat,+ "⟩" : lpat

/-- Split an object disjunction into two or more alternatives. -/
syntax (name := lpatAlternation) "(" lpat " | " lpat,+ ")" : lpat

/-- The child patterns of a tuple or alternation node, in source order. The first component is a
direct argument and the rest sit in the separated list, so a flat `⟨a, b, c⟩` reads as three
children rather than two. -/
private def patternChildren (pattern : Syntax) : Array Syntax :=
  #[pattern[1]] ++ pattern[3].getSepArgs

/-- Every name a pattern binds, in source order. An anonymous position binds nothing. -/
private partial def patternNames (pattern : Syntax) : Array Syntax :=
  if pattern.isOfKind ``lpatName then #[pattern[0]]
  else if pattern.isOfKind ``lpatTuple || pattern.isOfKind ``lpatAlternation then
    (patternChildren pattern).foldl (init := #[]) fun names child => names ++ patternNames child
  else #[]

/-- Reject a name bound twice in one pattern. `nameProof` goes through `MVarId.note`, which
shadows an existing local silently, so without this check the earlier binding becomes unreachable
with no diagnostic at all. An anonymous position is exempt, because it binds nothing. -/
private def checkDistinctPatternNames (pattern : Syntax) : TacticM Unit := do
  let mut seen : Array Name := #[]
  for identifier in patternNames pattern do
    let name := identifier.getId
    if seen.contains name then
      throwError "the pattern binds {name} more than once; a repeated name silently shadows its \
        earlier binding, so give every position its own name or write _"
    seen := seen.push name

/-- Read an object conjunction at a pattern position, refusing a degenerate match. -/
private def conjunctionArgs (proof : Expr) (position : Syntax) :
    TacticM (Judgment × Array Expr) := do
  let judgment ← proofJudgment proof
  let some args ← booleanOperatorArgs? judgment.formulaType `and 2 judgment.formula
    | throwError "the pattern {position} expects an object conjunction at this position, but the \
        fact is {judgment.formula}"
  return (judgment, args)

/-- Read an object disjunction at a pattern position, refusing a degenerate match. -/
private def disjunctionArgs (proof : Expr) (position : Syntax) :
    TacticM (Judgment × Array Expr) := do
  let judgment ← proofJudgment proof
  let some args ← booleanOperatorArgs? judgment.formulaType `or 2 judgment.formula
    | throwError "the pattern {position} expects an object disjunction at this position, but the \
        fact is {judgment.formula}"
  return (judgment, args)

/-- Split a goal on an object disjunction through `orCases`, returning each branch goal paired
with the assumption derivation naming that branch's own alternative. -/
private def alternationBranches (goal : MVarId) (proof : Expr) (position : Syntax) :
    TacticM ((MVarId × Expr) × (MVarId × Expr)) := goal.withContext do
  let judgment ← requireJudgment goal
  let proof ← adaptProof proof judgment
  let (_, args) ← disjunctionArgs proof position
  let leftContext ← mkAppM ``List.cons #[args[0]!, judgment.context]
  let rightContext ← mkAppM ``List.cons #[args[1]!, judgment.context]
  let left ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment leftContext judgment.formula)
  let right ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment rightContext judgment.formula)
  goal.assign (← disjSplit judgment args proof left right)
  let leftItem ← left.mvarId!.withContext do
    pure (left.mvarId!, ← assumptionProof (← requireJudgment left.mvarId!) args[0]!)
  let rightItem ← right.mvarId!.withContext do
    pure (right.mvarId!, ← assumptionProof (← requireJudgment right.mvarId!) args[1]!)
  return (leftItem, rightItem)

/-- The depth-first pattern engine. Each item pairs a goal with a derivation valid in it. A tuple
node projects with `andFst`/`andSnd` and stays in the same goal; an alternation node replaces its
goal with one per branch. Left-to-right depth-first order reproduces `casesProof`'s
`[leftGoal, rightGoal]`, which `·`-structured scripts depend on, and a nested alternation of depth
`d` therefore opens `2 ^ d` branch goals. -/
private partial def applyPattern (items : List (MVarId × Expr)) (pattern : Syntax) :
    TacticM (List MVarId) := do
  if pattern.isOfKind ``lpatAnonymous then
    return items.map (·.1)
  if pattern.isOfKind ``lpatName then
    let name := pattern[0].getId
    return ← items.mapM fun (goal, proof) => goal.withContext (nameProof goal name proof)
  if pattern.isOfKind ``lpatTuple then
    let children := patternChildren pattern
    let mut result : List MVarId := []
    for (goal, proof) in items do
      let mut goals : List MVarId := [goal]
      let mut current := proof
      for index in [:children.size - 1] do
        let (judgment, args) ← conjunctionArgs current pattern
        let left ← conjProjection judgment `left judgment.context args current
        let right ← conjProjection judgment `right judgment.context args current
        goals ← applyPattern (goals.map fun goal => (goal, left)) children[index]!
        current := right
      result := result ++ (← applyPattern (goals.map fun goal => (goal, current))
        children[children.size - 1]!)
    return result
  if pattern.isOfKind ``lpatAlternation then
    let children := patternChildren pattern
    let mut result : List MVarId := []
    for item in items do
      let mut carried : List (MVarId × Expr) := [item]
      for index in [:children.size - 1] do
        let mut next : List (MVarId × Expr) := []
        for (goal, proof) in carried do
          let (branch, rest) ← alternationBranches goal proof pattern
          result := result ++ (← applyPattern [branch] children[index]!)
          next := next ++ [rest]
        carried := next
      for item in carried do
        result := result ++ (← applyPattern [item] children[children.size - 1]!)
    return result
  -- Unreachable: the four `lpat` productions above are exhaustive, and a non-`lpat` node cannot
  -- reach this engine, so there is no diagnostic message to carry here.
  throwUnsupportedSyntax

private def casesPattern (term : Syntax) (pattern : Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let proof ← adaptProof (← elaborateProof term) judgment
  checkDistinctPatternNames pattern
  refuseDegenerateCases judgment.formulaType (← proofJudgment proof).formula
  replaceMainGoal (← applyPattern [(goal, proof)] pattern)

/-- Introduce an object implication against a nested pattern. A bare name takes exactly the path
`introduce` takes on its own. Any other pattern applies the same checked deduction theorem and
then destructures the newly-available antecedent.

A goal that is not an object implication is delegated back to `introduce`, whose existing
diagnostic owns that condition -- this layer opens no second site for it, and `introduce`'s own
occurrence ordinals stay where they are. -/
private def introducePattern (pattern : Syntax) : TacticM Unit := withMainContext do
  checkDistinctPatternNames pattern
  if pattern.isOfKind ``lpatName then
    return ← introduce pattern[0].getId
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some args ← operatorArgs? judgment.formulaType `imp 2 judgment.formula
    | return ← introduce Name.anonymous
  let body ← deductionBody goal judgment args
  let bodyJudgment ← requireJudgment body
  let proof ← body.withContext do assumptionProof bodyJudgment args[0]!
  replaceMainGoal (← applyPattern [(body, proof)] pattern)

private def introduceDisjunction (left : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some args ← operatorArgs? judgment.formulaType `or 2 judgment.formula
    | throwError "expected an object disjunction"
  let rule := if left then ``FormalSystem.Theorems.ProofMode.Boolean.disjIntroL
    else ``FormalSystem.Theorems.ProofMode.Boolean.disjIntroR
  let branch := if left then args[0]! else args[1]!
  let premise ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context branch)
  goal.assign (← mkAppOptM rule ((← judgment.carrierSlots) ++
      #[none, none, some judgment.frame, some judgment.context, some args[0]!, some args[1]!,
      some premise]))
  replaceMainGoal [premise.mvarId!]

/-- Name the explicit assumptions in a native derivation context. -/
syntax (name := lstart) "lstart" (ppSpace colGt ident)* : tactic

/-- Introduce an object implication through the checked deduction theorem, naming its antecedent
by a nested pattern. -/
syntax (name := lintro) "lintro" ppSpace colGt lpat : tactic

/-- Close a native derivation goal using an existing derivation and checked weakening. -/
syntax (name := lexact) "lexact" ppSpace colGt term : tactic

/-- Apply an opaque derivation statement, generating native derivation premises. -/
syntax (name := lapply) "lapply" ppSpace colGt term : tactic

/-- Split an object conjunction through its derived introduction rule. -/
syntax (name := lsplit) "lsplit" : tactic

/-- Establish a named intermediate assertion and continue by checked cut. -/
syntax (name := lhave) "lhave" ppSpace colGt ident " : " term (" := " term)? : tactic

/-- Decompose a conjunction or open every branch of a disjunction. -/
syntax (name := lcases) "lcases" ppSpace colGt term " as " ident ppSpace colGt ident : tactic

/-- Decompose a fact against a nested pattern: a name, an anonymous `_`, a conjunction
destructuring `⟨…⟩`, or a disjunction split `(… | …)`, to any depth. -/
syntax (name := lcasesNested) "lcases" ppSpace colGt term " as " ppSpace colGt lpat : tactic

/-- Prove an object disjunction through its left alternative. -/
syntax (name := lleft) "lleft" : tactic

/-- Prove an object disjunction through its right alternative. -/
syntax (name := lright) "lright" : tactic

elab_rules : tactic
  | `(tactic| lstart $names:ident*) => start names
  | `(tactic| lintro $pattern:lpat) => introducePattern pattern
  | `(tactic| lexact $proof:term) => exactProof proof
  | `(tactic| lapply $proof:term) => applyProof proof
  | `(tactic| lsplit) => splitConjunction
  | `(tactic| lhave $name:ident : $formula:term $[:= $proof:term]?) =>
    haveProof name.getId formula (proof.map (·.raw))
  | `(tactic| lcases $proof:term as $left:ident $right:ident) =>
    casesProof proof left.getId right.getId
  | `(tactic| lcases $proof:term as $pattern:lpat) => casesPattern proof pattern
  | `(tactic| lleft) => introduceDisjunction true
  | `(tactic| lright) => introduceDisjunction false
end FormalSystem.Automation.ProofMode
