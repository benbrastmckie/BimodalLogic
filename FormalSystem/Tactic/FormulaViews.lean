/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Tactic.FormulaSyntax
import Lean.Elab.Tactic.Rewrite

/-!
# Formula views

A view names an equation between two formulas. Both directions use the same registered equation.
The definition and metadata layers are shared by tactic clients independently of their judgments.
-/

assert_not_exists FormalSystem.ProofSystem.DerivationTree
  FormalSystem.PlusLanguage.PlusDerivationTree

namespace FormalSystem.Tactic.FormulaViews

open Lean Meta Elab Tactic Command
open FormalSystem.Syntax (Formula)
open FormalSystem.PlusLanguage (PlusFormula)

/-- One equation for one formula type and public view name. -/
structure View where
  /-- Name used by the two view tactics. -/
  name : Name
  /-- Type of the two formulas. -/
  formulaType : Name
  /-- Equation identifying the named and expanded forms. -/
  equation : Name

/-- Persistent registrations for named formula views added by library modules. -/
initialize views : SimplePersistentEnvExtension View (Array View) ←
  registerSimplePersistentEnvExtension {
    addImportedFn := fun entries => entries.foldl (· ++ ·) #[]
    addEntryFn := Array.push
  }

/-- Every registered row. The environment extension is the single source: there is no
built-in table beside it, and `register_lview_sig` is how a row gets in.

The rows are registered from modules *downstream* of this one, never from this one.
`views` is an `initialize` declaration, and Lean refuses to evaluate an `[init]` declaration in
the module that declares it, so a `register_lview` or `register_lview_sig` command cannot run
here. `FormalSystem/Tactic/TemporalFormulaViews.lean` is the first module that can.

This is the public reader: a consumer that needs to check the registry against something else
of its own -- an operator table, a diagnostic manifest -- enumerates it through this function
rather than re-deriving the row set. -/
def registeredViews (env : Environment) : Array View := views.getState env

@[inherit_doc registeredViews]
private abbrev allViews (env : Environment) : Array View := registeredViews env

/-- Occurrences of the free variable `fvarId` in `e`. -/
private partial def countFVar (fvarId : FVarId) : Expr → Nat
  | .fvar id => if id == fvarId then 1 else 0
  | .app f a => countFVar fvarId f + countFVar fvarId a
  | .lam _ t b _ => countFVar fvarId t + countFVar fvarId b
  | .forallE _ t b _ => countFVar fvarId t + countFVar fvarId b
  | .letE _ t v b _ => countFVar fvarId t + countFVar fvarId v + countFVar fvarId b
  | .mdata _ e => countFVar fvarId e
  | .proj _ _ e => countFVar fvarId e
  | _ => 0

/-- Whether a row's equation is **argument-linear**: every binder of the equation occurs exactly
once in its right-hand side.

This is the mechanical form of the rationale `FormalSystem/Tactic/FormulaPositions.lean`'s
`positionChildren` states in prose -- "An unregistered wrapper may repeat its arguments" -- and
it is the property that makes a one-layer expansion safe to treat as a single positional step.
A wrapper that repeats an argument needs its own congruence theorem instead. -/
def viewIsLinear (row : View) : MetaM Bool := do
  forallTelescope (← getConstInfo row.equation).type fun args type => do
    let some (_, _, rhs) := type.eq? | return false
    for arg in args do
      let some fvarId := arg.fvarId? | return false
      unless countFVar fvarId rhs == 1 do return false
    return true

/-- Read the folded operator of a named formula view without changing a goal. -/
def viewHead? (name formulaType : Name) : MetaM (Option Name) := do
  let some view := (allViews (← getEnv)).find?
      (fun row => row.name == name && row.formulaType == formulaType)
    | return none
  forallTelescope (← getConstInfo view.equation).type fun _ type =>
    pure (type.eq?.bind fun (_, lhs, _) => lhs.getAppFn.constName?)

/-- The side of a view equation `rewrite` keys its search on. -/
private def viewPattern? (row : View) (fold : Bool) : MetaM (Option Expr) := do
  let proof ← mkConstWithFreshMVarLevels row.equation
  let (_, _, type) ← forallMetaTelescopeReducing (← inferType proof)
  match (← matchEq? type) with
  | some (_, lhs, rhs) => return some (if fold then rhs else lhs)
  | none => return none

/-- Whether a view's pattern occurs in `e`, the test `rewrite` itself performs.
Conservative: `true` whenever the question cannot be settled. -/
private def patternOccurs (row : View) (fold : Bool) (e : Expr) : MetaM Bool :=
  withoutModifyingState do
    try
      let some pattern ← viewPattern? row fold | return true
      if pattern.getAppFn.isMVar then return true
      return (← kabstract (← instantiateMVars e) pattern).hasLooseBVars
    catch _ => return true

/-- Register a formula-data equation with no proof premises. -/
syntax (name := registerLview) "register_lview " ident ppSpace ident : command

elab_rules : command
  | `(register_lview $view:ident $equation:ident) => do
    let equationName ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo equation
    let formulaType ← liftTermElabM do
      forallTelescopeReducing (← getConstInfo equationName).type fun args type => do
        let some (dataType, _, _) := type.eq?
          | throwErrorAt equation "expected a formula equality"
        let some dataName := dataType.constName?
          | throwErrorAt equation "expected a concrete formula type"
        unless dataName == ``Formula || dataName == ``PlusFormula do
          throwErrorAt equation "expected an equality of Formula or PlusFormula"
        for arg in args do
          if ← isProp (← inferType arg) then
            throwErrorAt equation "a formula view cannot require proof premises"
        pure dataName
    if (allViews (← getEnv)).any
        (fun row => row.name == view.getId && row.formulaType == formulaType) then
      throwErrorAt view "view already registered for {formulaType}"
    modifyEnv fun env => views.addEntry env ⟨view.getId, formulaType, equationName⟩

/-- The formula types a signature-level view registration ranges over, in registration order. -/
def signatureFormulaTypes : List Name := [``Formula, ``PlusFormula]

/-- The names an expansion equation for `operator` may carry at the formula type `formulaType`,
in search order.

`T.op_expand` is the ordinary spelling. `T.op.expand` is the spelling an operator whose name
begins with a capital must use: `check-module-invariants.sh`'s check C23 rejects an
`Uppercase_x` declaration name and asks for the dotted form, so `PlusFormula.Will`'s equation is
`PlusFormula.Will.expand` rather than `PlusFormula.Will_expand`. -/
def expansionCandidates (formulaType operator : Name) : Array Name :=
  #[formulaType ++ operator.appendAfter "_expand", formulaType ++ operator ++ `expand]

/-- Register one view over the whole signature rather than once per language.

`register_lview_sig op` resolves `op`'s expansion equation at each formula type of
`signatureFormulaTypes` -- see `expansionCandidates` for the names it looks for -- skipping a
type that has none, and delegates to `register_lview` for each type that does. A view no formula
type has an equation for is an error, not a silent no-op. -/
syntax (name := registerLviewSig) "register_lview_sig " ident : command

elab_rules : command
  | `(register_lview_sig $view:ident) => do
    let operator := view.getId
    let mut registered : Array Name := #[]
    for formulaType in signatureFormulaTypes do
      let some candidate := (expansionCandidates formulaType operator).find?
          (← getEnv).contains | continue
      registered := registered.push formulaType
      elabCommand (← `(register_lview $view $(mkCIdent candidate)))
    if registered.isEmpty then
      throwErrorAt view "no `_expand` equation for view {operator} at any formula type"

/-- Change how a formula is written at a goal or named hypothesis.

`occurrences` selects which occurrences of the view's pattern to rewrite, as
`Lean.Meta.Rewrite.Config`'s own `occs` field. `none` leaves the configuration at its default,
so a call with no occurrence clause behaves exactly as before. -/
def applyView (name : TSyntax `ident) (location : Option (TSyntax `ident))
    (fold : Bool) (occurrences : Option (Array Nat) := none) : TacticM Unit := withMainContext do
  let config : Rewrite.Config := match occurrences with
    | some indices => { occs := .pos indices.toList }
    | none => {}
  let rows := (allViews (← getEnv)).filter (fun row => row.name == name.getId)
  if rows.isEmpty then throwErrorAt name "unknown formula view {name.getId}"
  let localId ← location.mapM fun ident => getFVarId ident
  let mut cause : Option MessageData := none
  for row in rows do
    let saved ← saveState
    try
      let equation := mkCIdent row.equation
      match localId with
      | some id => rewriteLocalDecl equation fold id config
      | none => rewriteTarget equation fold config
      return
    catch ex =>
      saved.restore
      let .error _ message := ex | throw ex
      if cause.isNone then
        let subject ← match localId with
          | some id => pure (← id.getDecl).type
          | none => getMainTarget
        if ← patternOccurs row fold subject then
          cause := some message
  match cause with
  | some message =>
    throwErrorAt name "view {name.getId} failed to apply:{indentD message}"
  | none =>
    throwErrorAt name "view {name.getId} does not match a formula in this location"

/-- Which occurrences of a view's pattern to rewrite. Occurrences are numbered from 1, in the
order `rewrite` itself finds them. Omitting the clause rewrites as `rewrite` does by default. -/
syntax viewOccs := ppSpace "(" &"occs" " := " num,+ ")"

/-- Read an occurrence clause as the index list `Rewrite.Config.occs` takes. -/
private def viewOccsIndices (stx : TSyntax ``viewOccs) : TacticM (Array Nat) := do
  match stx with
  | `(viewOccs| (occs := $indices,*)) => pure (indices.getElems.map (·.getNat))
  | _ => throwErrorAt stx "expected an occurrence list"

/-- Expand a named formula view using its defining equation. -/
syntax (name := lunfold) "lunfold " ident (viewOccs)? (ppSpace &"at" ppSpace ident)? : tactic

/-- Fold the expansion of a named formula view. -/
syntax (name := lfold) "lfold " ident (viewOccs)? (ppSpace &"at" ppSpace ident)? : tactic

elab_rules : tactic
  | `(tactic| lunfold $view:ident $[$occs:viewOccs]? $[at $loc:ident]?) => do
    applyView view loc false (← occs.mapM viewOccsIndices)
  | `(tactic| lfold $view:ident $[$occs:viewOccs]? $[at $loc:ident]?) => do
    applyView view loc true (← occs.mapM viewOccsIndices)

end FormalSystem.Tactic.FormulaViews
