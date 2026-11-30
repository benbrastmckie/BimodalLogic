/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Boolean
import FormalSystem.Automation.ProofMode.Carrying
import FormalSystem.Theorems.ProofMode.Modal
import FormalSystem.Theorems.ProofMode.PlusModal

/-!
# Checked modal and temporal scope introduction

Selected modal guarantees become assumptions only in the body derivation. Generalized K
reconstructs their modalities, and context substitution discharges the original guarantees.
An outer Lean hypothesis retains its original object context and cannot leak into the body.

## `keeping`

`using [g]` strips the scope's own operator from each selected fact, and stays the default, so
every script written without `keeping` keeps its meaning. `keeping [k]` instead carries a fact
into the body intact, by the row of `Carrying.lean` for the fact's operator and the scope being
entered: a `□` fact and a `◇` fact may enter a `□` scope (modal 4 and 5), and a `⊡` fact and a
`⟐` fact a `⊡` scope (stability 4 and 5). `Carrying.lean`'s table is what decides which fact
shape may enter which scope; a merely current fact is rejected, since no native rule carries it
to a possible alternative.

Body names list the event (`lmodal_cases` only), then the `using` guarantees in order, then the
`keeping` facts in order.
-/

namespace FormalSystem.Automation.ProofMode

open FormalSystem.Tactic.FormulaSyntax (Language)

open Lean Meta Elab Tactic

/-- The universal modalities with checked contextual introduction rules. -/
inductive Scope where
  | necessity
  | settled
  | future
  | past
  | always
  deriving BEq

/-- Formula operator associated with a scoped rule. -/
def Scope.operator : Scope → Name
  | .necessity => `box
  | .settled => `stab
  | .future => `allFuture
  | .past => `allPast
  | .always => `always

/-- The scope's generic contextual introduction rule, together with the operator bundle it is
applied to, both resolved from the GOAL's own interface instance.

This is where the `(scope, language)` table went. One declaration per scope — not one per scope
per language — and the bundle it takes comes from the goal's own `Modal` or `Temporal`
instance, so a further calculus reaches the same three declarations with no edit here. The
bundle also fixes the formula type and the derivation family, which is why the call sites can
keep reaching these rules through `mkAppM`.

A scope whose operator the goal's calculus does not have is refused by the ABSENCE of its
bundle, not by a language comparison, and the refusal names the calculus the goal resolved. -/
def Scope.rule (scope : Scope) (judgment : Judgment) : MetaM (Name × Array Expr) := do
  let modalIntro := ``FormalSystem.Theorems.ProofMode.Modal.scopeIntro
  let tenseIntro := ``FormalSystem.Theorems.ProofMode.Temporal.scopeIntro
  match scope with
  | .necessity => return (modalIntro, #[← judgment.modalBox])
  | .future => return (tenseIntro, #[← judgment.temporalField `future])
  | .past => return (tenseIntro, #[← judgment.temporalField `past])
  | .always =>
    return (``FormalSystem.Theorems.ProofMode.Temporal.alwaysIntro,
      #[← judgment.temporalField `always])
  | .settled =>
    let some stab ← judgment.stabilityNecessity?
      | throwError "settledness requires a settledness operator, which \
        {← judgment.languageName} does not have"
    return (modalIntro, #[stab])

/-- Build an assumption-substitution environment from supplied native derivations. -/
private def contextProofEnvironment (judgment : Judgment) (proofs : Array Expr) : MetaM Expr := do
  -- `nilProofs` reaches no `Boolean` field, so its telescope carries neither signature
  -- instance and `carrierSlots`' four-slot prefix does not fit it: the slots here are the
  -- formula type, the derivation family, the frame class and the target context.
  let mut result ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.nilProofs
    #[some judgment.formulaType, some (← judgment.derivationFamily),
      some judgment.frame, some judgment.context]
  for proof in proofs.reverse do
    result ← mkAppM ``FormalSystem.Theorems.ProofMode.Boolean.consProofs #[proof, result]
  return result

/-- Substitute selected opaque guarantees into a derivation's assumption context. -/
def substituteProofs (judgment : Judgment) (proof : Expr)
    (assumptions : Array Expr) : MetaM Expr := do
  let environment ← contextProofEnvironment judgment assumptions
  let source ← proofJudgment proof
  mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.substContext ((← judgment.carrierSlots) ++
    #[none, some judgment.frame, some judgment.context, some source.context,
      some source.formula, some proof, some environment])

/-- Elaborate the selected guarantees, or every matching assumption when `terms` is `none`, and
check that each has the unary `operator` scope. Each result is adapted to the goal judgment. -/
def scopedGuarantees (judgment : Judgment) (operator : Name)
    (terms : Option (Array Syntax)) : TacticM (Array Expr) := do
  let mut proofs : Array Expr := #[]
  match terms with
  | none =>
    for formula in ← contextEntries judgment.context do
      if (← operatorArgs? judgment.formulaType operator 1 formula).isSome then
        proofs := proofs.push (← assumptionProof judgment formula)
  | some terms =>
    for term in terms do
      proofs := proofs.push (← adaptProof (← elaborateProof term) judgment)
  for proof in proofs do
    let some source ← judgment? (← inferType proof)
      | throwError "expected a native derivation"
    unless (← operatorArgs? judgment.formulaType operator 1 source.formula).isSome do
      throwError "selected guarantee must have the matching {operatorSymbol operator} scope"
  return proofs

/-- `introduceMappedScope` over already checked guarantee derivations. The rule receives
`parameters`, then the body context, body formula and body derivation. Bodies are named in the
order of `proofs`, or `h1, h2, …` when `names` is empty. -/
def introduceScopeFromProofs (operator rule : Name) (parameters proofs : Array Expr)
    (names : Array Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some goalArgs ← operatorArgs? judgment.formulaType operator 1 judgment.formula
    | throwError "the goal does not have the requested universal modality"
  let mut formulas : Array Expr := #[]
  for proof in proofs do
    let some source ← judgment? (← inferType proof)
      | throwError "expected a native derivation"
    let some args ← operatorArgs? judgment.formulaType operator 1 source.formula
      | throwError "selected guarantee does not have the requested modality"
    formulas := formulas.push args[0]!
  unless names.isEmpty || names.size == formulas.size do
    throwError "expected {formulas.size} body hypothesis names in the supplied guarantee order"
  let context ← contextExpr judgment.formulaType formulas
  let body ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment context goalArgs[0]!)
  let lifted ← mkAppM rule (parameters ++ #[context, goalArgs[0]!, body])
  let proof ← substituteProofs judgment lifted proofs
  unless ← isDefEq (← inferType proof) (← goal.getType) do
    throwError "contextual introduction produced an incompatible judgment"
  goal.assign proof
  let mut bodyGoal := body.mvarId!
  for i in [:formulas.size] do
    bodyGoal ← bodyGoal.withContext do
      let bodyJudgment ← requireJudgment bodyGoal
      let name := if names.isEmpty then Name.mkSimple s!"h{i + 1}" else names[i]!.getId
      nameProof bodyGoal name (← assumptionProof bodyJudgment formulas[i]!)
  replaceMainGoal [bodyGoal]

/-- Select guarantees and introduce their checked mapped-context scope. -/
def introduceMappedScope (operator rule : Name) (parameters : Array Expr)
    (terms : Option (Array Syntax)) (names : Array Syntax) : TacticM Unit :=
    withMainContext do
  let judgment ← requireJudgment (← getMainGoal)
  let proofs ← scopedGuarantees judgment operator terms
  introduceScopeFromProofs operator rule parameters proofs names

/-- Introduce a universal modality through its registered native contextual rule. -/
private def introduceScope (scope : Scope) (terms : Option (Array Syntax)) (names : Array Syntax) :
    TacticM Unit := withMainContext do
  let judgment ← requireJudgment (← getMainGoal)
  let (rule, parameters) ← scope.rule judgment
  introduceMappedScope scope.operator rule parameters terms names

/-- `lmodal_intro` with `keeping`: select the body assumptions and additionally carry facts into
the body intact through their `Carrying.lean` row. -/
private def introduceKeeping (scope : Scope) (terms : Option (Array Syntax))
    (keptTerms : Array Syntax) (names : Array Syntax) : TacticM Unit := withMainContext do
  let judgment ← requireJudgment (← getMainGoal)
  -- The scope's own language gate is bound BEFORE any carrying lookup, so
  -- `lmodal_intro settled keeping [...]` on a TM goal reports "settledness requires the TM⁺
  -- language" rather than reaching the table at all.
  let (rule, parameters) ← scope.rule judgment
  let selected ← scopedGuarantees judgment scope.operator terms
  let kept ← carriedFacts judgment scope.operator keptTerms
  introduceScopeFromProofs scope.operator rule parameters (selected ++ kept) names

private def modalUse (term : Syntax) (name : Option Name) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let proof ← adaptProof (← elaborateProof term) judgment
  let some source ← judgment? (← inferType proof) | throwError "expected a derivation"
  -- The second operator's own bundle, present exactly when the goal's calculus has a second
  -- necessity operator. Its PRESENCE, not a language name, is what decides both which
  -- diagnostic this site reports and which bundle T is instantiated at.
  let stability ← judgment.stabilityNecessity?
  let bundle ←
    match ← operatorArgs? judgment.formulaType `box 1 source.formula with
    | some _ => pure (← judgment.modalBox)
    | none =>
      match stability with
      | some stab =>
        match ← operatorArgs? judgment.formulaType `stab 1 source.formula with
        | some _ => pure stab
        | none => throwError "lmodal_use expected necessity or settledness"
      | none => throwError "lmodal_use expected necessity"
  let result ← mkAppM ``FormalSystem.Theorems.ProofMode.Modal.necElim #[bundle, proof]
  match name with
  | some name => replaceMainGoal [← nameProof goal name result]
  | none =>
    unless ← isDefEq (← inferType result) (← goal.getType) do
      throwError "modal body does not match the goal; use `as name` to retain it"
    goal.assign result
    replaceMainGoal []

private def introducePossibility (settled : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let operator := if settled then `dstab else `diamond
  let bundle ← if settled then
      (do
        let some stab ← judgment.stabilityNecessity?
          | throwError "settled possibility requires a settledness operator, which \
            {← judgment.languageName} does not have"
        pure stab)
    else judgment.modalBox
  let some args ← operatorArgs? judgment.formulaType operator 1 judgment.formula
    | throwError "possibility introduction expected an object possibility goal"
  let premise ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment judgment.context args[0]!)
  goal.assign (← mkAppM ``FormalSystem.Theorems.ProofMode.Modal.dualIntro #[bundle, premise])
  replaceMainGoal [premise.mvarId!]

private def possibilityCases (term : Syntax) (selected : Option (Array Syntax))
    (keptTerms : Array Syntax) (names : Array Syntax) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let (scope, operator, conclusion) ←
    match ← operatorArgs? judgment.formulaType `diamond 1 judgment.formula with
    | some args => pure (Scope.necessity, `diamond, args)
    | none =>
      if (← judgment.stabilityNecessity?).isNone then
        throwError "possibility cases require a possibility conclusion"
      let some args ← operatorArgs? judgment.formulaType `dstab 1 judgment.formula
        | throwError "possibility cases require a possibility conclusion"
      pure (Scope.settled, `dstab, args)
  let eventProof ← adaptProof (← elaborateProof term) judgment
  let some source ← judgment? (← inferType eventProof)
    | throwError "expected a native derivation"
  let some event ← operatorArgs? judgment.formulaType operator 1 source.formula
    | throwError "expected a possibility derivation"
  let selectedProofs ← scopedGuarantees judgment scope.operator selected
  let kept ← carriedFacts judgment scope.operator keptTerms
  let guarantees := selectedProofs ++ kept
  let mut formulas : Array Expr := #[]
  for guarantee in guarantees do
    let some source ← judgment? (← inferType guarantee)
      | throwError "expected a native derivation"
    let some args ← operatorArgs? judgment.formulaType scope.operator 1 source.formula
      | throwError "selected guarantee must have the matching modal scope"
    formulas := formulas.push args[0]!
  unless names.size == formulas.size + 1 do
    throwError "expected an alternative name and {formulas.size} scoped assumption names \
      (using, then keeping)"
  let context ← contextExpr judgment.formulaType formulas
  let assumptions := #[event[0]!] ++ formulas
  let bodyContext ← contextExpr judgment.formulaType assumptions
  let body ← mkFreshExprSyntheticOpaqueMVar
    (← derivationType judgment bodyContext conclusion[0]!)
  let implication ← mkAppOptM ``FormalSystem.Theorems.ProofMode.BooleanTransform.deduction
    ((← judgment.carrierSlots) ++
      #[none, some judgment.frame, some context, some event[0]!, some conclusion[0]!,
        some body])
  let some implicationJudgment ← judgment? (← inferType implication)
    | throwError "expected a native implication derivation"
  let (rule, parameters) ← scope.rule judgment
  let lifted ← mkAppM rule
    (parameters ++ #[context, implicationJudgment.formula, implication])
  let mapping ← substituteProofs judgment lifted guarantees
  -- `parameters` is `Scope.rule`'s own bundle array; for the two scopes this function
  -- reaches it holds exactly the `Necessity` the goal's dual operator belongs to.
  let proof ← mkAppM ``FormalSystem.Theorems.ProofMode.Modal.dualConsequence
    #[parameters[0]!, mapping, eventProof]
  unless ← isDefEq (← inferType proof) (← goal.getType) do
    throwError "possibility consequence produced an incompatible judgment"
  goal.assign proof
  let mut bodyGoal := body.mvarId!
  for i in [:assumptions.size] do
    bodyGoal ← bodyGoal.withContext do
      let bodyJudgment ← requireJudgment bodyGoal
      nameProof bodyGoal names[i]!.getId (← assumptionProof bodyJudgment assumptions[i]!)
  replaceMainGoal [bodyGoal]

/-- Introduce necessity/settledness scopes or their dual possibility goals. -/
syntax (name := lmodalIntro) "lmodal_intro" ppSpace colGt ident
  (ppSpace "using" ppSpace "[" term,* "]")? (ppSpace "as" (ppSpace colGt ident)+)? : tactic

/-- Introduce necessity/settledness, additionally keeping `□`/`◇` facts in a `□` body and
`⊡`/`⟐` facts in a `⊡` body through 4 and 5. An explicit `using` list selects facts whose outer
operator is removed. -/
syntax (name := lmodalIntroKeeping) "lmodal_intro" ppSpace colGt ident
  (ppSpace "using" ppSpace "[" term,* "]")? ppSpace &"keeping" ppSpace "[" term,* "]"
  (ppSpace "as" (ppSpace colGt ident)+)? : tactic

/-- Apply modal T to a necessity or settledness derivation. -/
syntax (name := lmodalUse) "lmodal_use" ppSpace colGt term
  (ppSpace "as" ppSpace colGt ident)? : tactic

/-- Open a possible alternative, carrying only guarantees with the matching modal scope. -/
syntax (name := lmodalCases) "lmodal_cases" ppSpace colGt term
  (ppSpace "using" ppSpace "[" term,* "]")? (ppSpace &"keeping" ppSpace "[" term,* "]")?
  ppSpace "as" (ppSpace colGt ident)+ : tactic

/-- Introduce strict universal future or past through its generalized K rule. -/
syntax (name := ltemporalIntro) "ltemporal_intro" ppSpace colGt ident
  (ppSpace "using" ppSpace "[" term,* "]")? (ppSpace "as" (ppSpace colGt ident)+)? : tactic

elab_rules : tactic
  | `(tactic| lmodal_intro $kind:ident $[using [$terms:term,*]]? $[as $names:ident*]?) => do
    if kind.getId == `possibility || kind.getId == `settled_possibility then
      unless terms.isNone && names.isNone do
        throwError "possibility introduction takes no scoped hypothesis list"
      introducePossibility (kind.getId == `settled_possibility)
      return
    let scope ← match kind.getId with
      | `necessity => pure Scope.necessity
      | `settled => pure Scope.settled
      | _ => throwError "expected `necessity` or `settled`"
    introduceScope scope (terms.map (·.getElems.map (·.raw)))
      (names.map (·.map (·.raw)) |>.getD #[])
  | `(tactic| ltemporal_intro $kind:ident $[using [$terms:term,*]]? $[as $names:ident*]?) => do
    let scope ← match kind.getId with
      | `future => pure Scope.future
      | `past => pure Scope.past
      | _ => throwError "expected `future` or `past`"
    introduceScope scope (terms.map (·.getElems.map (·.raw)))
      (names.map (·.map (·.raw)) |>.getD #[])
  | `(tactic| lmodal_intro $kind:ident $[using [$terms:term,*]]?
      keeping [$kept:term,*] $[as $names:ident*]?) => do
    let scope ← match kind.getId with
      | `necessity => pure Scope.necessity
      | `settled => pure Scope.settled
      | _ => throwError "expected `necessity` or `settled`"
    introduceKeeping scope (terms.map (·.getElems.map (·.raw)))
      (kept.getElems.map (·.raw)) (names.map (·.map (·.raw)) |>.getD #[])
  | `(tactic| lmodal_use $proof:term $[as $name:ident]?) =>
    modalUse proof (name.map (·.getId))
  | `(tactic| lmodal_cases $proof:term $[using [$terms:term,*]]?
      $[keeping [$kept:term,*]]? as $names:ident*) =>
    possibilityCases proof (terms.map (·.getElems.map (·.raw)))
      ((kept.map (·.getElems.map (·.raw))).getD #[]) (names.map (·.raw))

end FormalSystem.Automation.ProofMode
