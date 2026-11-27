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

namespace TM

private theorem diamond_eq (A : Formula) : A.diamond = A.neg.box.neg := rfl
private theorem next_eq (A : Formula) : A.next = Formula.untl Formula.bot A := rfl
private theorem prev_eq (A : Formula) : A.prev = Formula.snce Formula.bot A := rfl

end TM

namespace TMPlus

private theorem diamond_eq (A : PlusFormula) : A.diamond = A.neg.box.neg := rfl
private theorem dstab_eq (A : PlusFormula) : A.dstab = A.neg.stab.neg := rfl
private theorem next_eq (A : PlusFormula) : A.next = PlusFormula.untl PlusFormula.bot A := rfl
private theorem prev_eq (A : PlusFormula) : A.prev = PlusFormula.snce PlusFormula.bot A := rfl

end TMPlus

/-- Views available for the two core languages. -/
private def coreViews : Array View := #[
  ⟨`diamond, ``Formula, ``TM.diamond_eq⟩, ⟨`next, ``Formula, ``TM.next_eq⟩,
  ⟨`prev, ``Formula, ``TM.prev_eq⟩,
  ⟨`diamond, ``PlusFormula, ``TMPlus.diamond_eq⟩, ⟨`dstab, ``PlusFormula, ``TMPlus.dstab_eq⟩,
  ⟨`next, ``PlusFormula, ``TMPlus.next_eq⟩, ⟨`prev, ``PlusFormula, ``TMPlus.prev_eq⟩]

/-- Built-in rows and extensions share the same lookup. -/
private def allViews (env : Environment) : Array View := coreViews ++ views.getState env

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

/-- Change how a formula is written at a goal or named hypothesis. -/
def applyView (name : TSyntax `ident) (location : Option (TSyntax `ident))
    (fold : Bool) : TacticM Unit := withMainContext do
  let rows := (allViews (← getEnv)).filter (fun row => row.name == name.getId)
  if rows.isEmpty then throwErrorAt name "unknown formula view {name.getId}"
  let localId ← location.mapM fun ident => getFVarId ident
  let mut cause : Option MessageData := none
  for row in rows do
    let saved ← saveState
    try
      let equation := mkCIdent row.equation
      match localId with
      | some id => rewriteLocalDecl equation fold id
      | none => rewriteTarget equation fold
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

/-- Expand a named formula view using its defining equation. -/
syntax (name := lunfold) "lunfold " ident (ppSpace &"at" ppSpace ident)? : tactic

/-- Fold the expansion of a named formula view. -/
syntax (name := lfold) "lfold " ident (ppSpace &"at" ppSpace ident)? : tactic

elab_rules : tactic
  | `(tactic| lunfold $view:ident $[at $loc:ident]?) => applyView view loc false
  | `(tactic| lfold $view:ident $[at $loc:ident]?) => applyView view loc true

end FormalSystem.Tactic.FormulaViews
