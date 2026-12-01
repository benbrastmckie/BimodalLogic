/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Registry

/-!
# Pairing a second proof with a registered statement

A statement is registered once and may be proved several times. `reprove X as Y := t`
elaborates the term `t` against the type of the registered declaration `X` and declares `Y`
with that type, so a second proof cannot drift from the statement it is a proof of: a proof of
anything else is a type error. The command then adds a row of type `BimodalLib.ReproofEntry`,
whose `proof` field cites `Y` at the statement of the row of `X`. The pairing is therefore a
term the kernel has checked, and not a naming convention.

## Main definitions

* `BimodalLib.ReproofEntry`: the row of the registered statement together with the second
  proof, at that row's statement.
* `BimodalLib.PlusReproofEntry`: the same, over the extended language. Its `proof` field
  carries the row's substitution-class premise, exactly as `PlusTheoremEntry.proof` does, so a
  second proof of a RESTRICTED law is demanded only at the assignments the class admits.
* `reprove X as Y := t`: the pairing command, over either language. It dispatches on the tree
  type of the registered declaration `X`, so one command serves both; the row of `Y` is the
  constant `BimodalLib.Reproofs.Y`, with the full name of `Y` after the prefix, in both cases.

## A noncomputable second proof

A `DerivationTree` is data, so `Y` and its row are definitions and the compiler generates code
for them. Some proofs cannot be compiled: a script that closes a leaf by the propositional
decision procedure routes through `tautologyDerivableFc'`, which is `noncomputable` because the
deduction theorem rests on `Classical.propDecidable`. `noncomputable reprove X as Y := t`
declares both `Y` and its row with no code generated, exactly as the `noncomputable` modifier
does on a `def`. The modifier is written rather than inferred: a script that needs it and omits
it gets Lean's own `dependsOnNoncomputable` error, which names the offending constant and says
what to do, and a script that does not need it keeps its generated code.

Over the extended language the same applies, and more often: a script that falls back on a
term escape cites the entry's own derivation, and an entry whose derivation is noncomputable
makes the script noncomputable too. The modifier is still written rather than inferred, for the
reason above.

Nothing in the library runs a second proof or its row — `BimodalLib/Index.lean` reads rows by
walking the environment, not by evaluating compiled code — so the modifier costs the library
nothing beyond the one word.
-/

namespace BimodalLib

open Lean Meta Elab Command
open FormalSystem.Syntax FormalSystem.ProofSystem

/-- A second proof of a registered statement. -/
structure ReproofEntry where
  /-- The row of the registered statement. -/
  entry : TheoremEntry
  /-- The second proof, at the statement of that row. -/
  proof : ∀ fc, entry.frameClass ≤ fc → ∀ v, DerivationTree fc [] (entry.stmt v)

/-- A second proof of a registered statement of the extended language. The `proof` field takes
the row's own substitution-class demand as a premise, so a second proof of a restricted law is
demanded only where the class admits -- the same shape, and for the same reason, as
`PlusTheoremEntry.proof`. -/
structure PlusReproofEntry where
  /-- The L⁺ row of the registered statement. -/
  entry : PlusTheoremEntry
  /-- The second proof, at the statement of that row and at the assignments its substitution
  class admits. -/
  proof : ∀ fc, entry.frameClass ≤ fc → ∀ v, entry.substClass.Holds v →
    FormalSystem.PlusLanguage.PlusDerivationTree fc [] (entry.stmt v)

/-- The namespace that holds the pairing rows: the row of `Y` is `BimodalLib.Reproofs.Y`. -/
def reproofPrefix : Name := `BimodalLib.Reproofs

/-- Adds a definition, generating code for it unless `nocode` is set, in which case the constant
is tagged `noncomputable` instead. The two `reprove` constants take the same route together: a
row whose `proof` field is a noncomputable term is itself noncomputable. -/
private def addDefn (nocode : Bool) (v : DefinitionVal) : TermElabM Unit := do
  let decl := Declaration.defnDecl v
  if nocode then
    addDecl decl
    modifyEnv (addNoncomputable · v.name)
  else
    addAndCompile decl

/-- `reprove X as Y := t` declares `Y` as a second proof of the statement registered for `X`.
The term `t` is elaborated against the type of `X`, so it is a type error for `t` to prove
anything else. The command also adds the row `BimodalLib.Reproofs.Y`, of type
`BimodalLib.ReproofEntry`, which pairs `Y` with the registry row of `X`. It fails if `X` has no
registry row. `Y` is declared in the current namespace.

`noncomputable reprove X as Y := t` declares `Y` and its row with no code generated, for a
script whose term depends on a noncomputable constant. See the module docstring. -/
syntax (name := reproveAs) (docComment)? ("noncomputable ")?
  "reprove " ident " as " ident " := " term : command

/-- Elaborates `reprove`. -/
@[command_elab reproveAs] def elabReproveAs : CommandElab := fun stx => do
  match stx with
  | `($[$doc?:docComment]? $[noncomputable%$nc?]? reprove $x:ident as $y:ident := $t:term) =>
    let nocode := nc?.isSome
    let ns ← getCurrNamespace
    liftTermElabM do
      let n ← realizeGlobalConstNoOverloadWithInfo x
      unless (← getEnv).contains (rowName n) do
        throwError "reprove: {.ofConstName n} has no registry row; register it with \
          `register_theorem` first"
      let declName := ns ++ y.getId
      if (← getEnv).contains declName then
        throwError "reprove: {declName} has already been declared"
      let type := (← getConstInfo n).type
      let val ← Term.withoutErrToSorry do
        let v ← Term.elabTermEnsuringType t type
        Term.synthesizeSyntheticMVarsNoPostponing
        instantiateMVars v
      if val.hasMVar then
        throwError "reprove: the proof of {declName} has unresolved metavariables"
      addDefn nocode <| mkDefinitionValEx declName [] type val
        (.regular (getMaxHeight (← getEnv) val + 1)) .safe [declName]
      addDeclarationRangesFromSyntax declName stx y
      Term.addTermInfo' y (mkConst declName) (isBinder := true)
      match doc? with
      | some doc => addDocString declName (mkNullNode #[]) doc
      | none => addDocStringCore declName s!"A second proof of the statement registered for `{n}`."
      -- The per-language branch. `derivationKind?`'s own test is reused rather than a
      -- language name: the registered declaration's tree type is what decides which row type
      -- the pairing is, and the two branches differ only in which `mk` they call and which
      -- argument position of the built row holds the proof field.
      let isPlus ← liftMetaM do
        Meta.forallTelescope (← getConstInfo n).type fun _ body => do
          return (← Meta.whnfR body).isAppOf
            ``FormalSystem.PlusLanguage.PlusDerivationTree
      let pairingName := reproofPrefix ++ declName
      if isPlus then
        let row ← mkPlusTheoremEntry declName none []
        let pairing ← mkAppM ``PlusReproofEntry.mk #[mkConst (rowName n), row.getAppArgs[4]!]
        addDefn nocode <| mkDefinitionValEx pairingName [] (mkConst ``PlusReproofEntry)
          (← instantiateMVars pairing) .abbrev .safe [pairingName]
      else
        let row ← mkTheoremEntry declName none
        let pairing ← mkAppM ``ReproofEntry.mk #[mkConst (rowName n), row.getAppArgs[3]!]
        addDefn nocode <| mkDefinitionValEx pairingName [] (mkConst ``ReproofEntry)
          (← instantiateMVars pairing) .abbrev .safe [pairingName]
      addDocStringCore pairingName
        s!"The pairing row of `{declName}`: a second proof of the statement registered for `{n}`."
  | _ => throwUnsupportedSyntax

end BimodalLib
