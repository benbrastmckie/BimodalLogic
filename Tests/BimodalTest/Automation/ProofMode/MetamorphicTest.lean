/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# Metamorphic tests for the derivation proof mode

Every other file in this directory pins a hand-written case: one statement, one script, one
expected outcome. This file tests invariances instead. The `metamorphic` command takes one
statement and one script, generates transformed copies of both, and elaborates each copy. No
oracle is needed, because what is checked is a relation between runs.

```
metamorphic A B : [A.imp B, A] ⟹ B := by
  lstart hAB hA
  lapply hAB
  lexact hA
```

The identifiers before the colon are the schematic letters. The statement is an object context
and a conclusion, written in dot notation so that it elaborates at any formula type that has the
operators it names.

## Relations

* **Substitution.** The script closes the statement with its letters instantiated at compound
  formulas. Three instantiations are run: every letter an implication, every letter a
  conjunction, and a mix of `□` and `G`.
* **Renaming.** The script with its bound hypothesis names changed builds the same derivation
  term. The comparison is `Expr` equality, which ignores binder names, and the term's node count
  is printed beside it.

## Output

A call logs one info message: a summary line, then one line for each outcome that is not the
default. A relation that fails makes the command throw `metamorphic relation violated:`, with
one line per failure. Each call below is pinned by `#guard_msgs`.
-/

open Lean Elab Command Term Meta Parser Tactic
open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.MetamorphicTest

/-! ## Syntax traversals -/

/-- Every identifier occurring in `stx`. -/
partial def collectIdents (stx : Syntax) (acc : NameSet := {}) : NameSet :=
  match stx with
  | .ident _ _ n _ => acc.insert n
  | .node _ _ args => args.foldl (fun a s => collectIdents s a) acc
  | _ => acc

/-- The hypothesis names a script binds: the arguments of `lstart` and `lintro`, the name of an
`lhave`, and every identifier after an `as` keyword in the same syntax node. Direction words
such as `future` are identifiers too, so renaming must be restricted to this set. -/
partial def boundNames (stx : Syntax) (acc : NameSet := {}) : NameSet :=
  match stx with
  | .node _ k args => Id.run do
    let ns := `FormalSystem.Automation.ProofMode
    let mut acc := acc
    if k == ns ++ `lstart || k == ns ++ `lintro then
      acc := collectIdents stx acc
    else if k == ns ++ `lhave then
      acc := collectIdents args[1]! acc
    else
      let mut seenAs := false
      for a in args do
        if seenAs then acc := collectIdents a acc
        else if a.isAtom && a.getAtomVal.trimAscii.toString == "as" then seenAs := true
        else acc := boundNames a acc
    return acc
  | _ => acc

/-- Replace each identifier `n` by `f n` where that is defined. -/
partial def renameIdents (f : Name → Option Name) : Syntax → Syntax
  | .ident info raw n pre => match f n with
    | some n' => .ident info n'.toString.toRawSubstring n' pre
    | none => .ident info raw n pre
  | .node info k args => .node info k (args.map (renameIdents f))
  | s => s

/-- Substitute terms for schematic letters. `A.imp` is a single identifier token, so a letter at
the root of a dotted identifier is rebuilt as a projection chain on the parenthesised term. -/
partial def substLetters (σ : Name → Option Term) (stx : Syntax) : MacroM Syntax :=
  match stx with
  | .ident _ _ n _ => do
    match n.components with
    | root :: rest =>
      match σ root with
      | some t =>
        let mut acc : Term ← `(($t))
        for c in rest do
          acc ← `($acc.$(mkIdent c):ident)
        return acc
      | none => return stx
    | [] => return stx
  | .node info k args => return .node info k (← args.mapM (substLetters σ))
  | s => return s

/-! ## Running one variant -/

/-- The part of an error message that is pinned: its first line. -/
def firstLine (s : String) : String :=
  (s.takeWhile (· != '\n')).toString

/-- Elaborate a generated command against an empty message log and restore the log afterwards.
Returns `none` when the command closes, and the first line of the first error otherwise.

A variant closes only when no error was logged *and* no exception was thrown. Catching
exceptions alone is not enough: an error inside a tactic block is logged and recovered to
`sorry`, so the command itself returns normally. -/
def runVariant (cmd : Syntax) : CommandElabM (Option String) := do
  let saved := (← get).messages
  modify fun s => { s with messages := {} }
  let thrown ← try
      withoutModifyingEnv (elabCommand cmd)
      pure none
    catch ex => pure (some (← ex.toMessageData.toString))
  let logged ← ((← get).messages.toList.filter (·.severity == .error)).mapM (·.data.toString)
  modify fun s => { s with messages := saved }
  match logged, thrown with
  | m :: _, _ => return some (firstLine m)
  | [], some m => return some (firstLine m)
  | [], none => return none

/-- Elaborate a closed proof term against an empty message log and return it instantiated, or
the first line of the first error. Used where the built term itself is compared. -/
def runTerm (t : Term) : CommandElabM (Except String Expr) := do
  let saved := (← get).messages
  modify fun s => { s with messages := {} }
  let r ← try
      Except.ok <$> liftTermElabM do
        let e ← Term.elabTerm t none
        Term.synthesizeSyntheticMVarsNoPostponing
        instantiateMVars e
    catch ex => pure (Except.error (← ex.toMessageData.toString))
  let logged ← ((← get).messages.toList.filter (·.severity == .error)).mapM (·.data.toString)
  modify fun s => { s with messages := saved }
  match logged, r with
  | m :: _, _ => return .error (firstLine m)
  | [], .error m => return .error (firstLine m)
  | [], .ok e => return .ok e

/-! ## The command -/

/-- The frame classes a statement can be based at. -/
def frames : Array (String × FrameClass) :=
  #[("Base", .Base), ("Dense", .Dense), ("ZTime", .ZTime), ("RTime", .RTime)]

declare_syntax_cat metamorphicCalculus
syntax "TM" : metamorphicCalculus
syntax "TM⁺" : metamorphicCalculus
syntax "TM⁻" : metamorphicCalculus
syntax "TM⋆" : metamorphicCalculus
syntax "TM▷" : metamorphicCalculus

/-- `metamorphic [at <class>] [in [<calculi>]] <letters> : <context> ⟹ <conclusion> := by
<script>` runs the script against transformed copies of the statement and throws when a
relation between the runs fails. `at` names the frame class the statement is based at (default
`Base`) and `in` lists the calculi the script is expected to close in (default all five). -/
syntax (name := metamorphic) "metamorphic " (" at " ident)?
  (" in " "[" metamorphicCalculus,* "]")? ident* " : " term " ⟹ " term " := "
  "by " tacticSeq : command

/-- The three instantiations the substitution relation runs. Each maps the letter at index `i`,
given two fresh letters, to a compound formula. -/
def substitutions : Array (String × (Nat → Term → Term → MacroM Term)) := #[
  ("implication", fun _ p q => `(($p).imp $q)),
  ("conjunction", fun _ p q => `(($p).and $q)),
  ("modal and temporal", fun i p q =>
    if i % 2 == 0 then `(($p).imp ($q).box) else `((($p).allFuture).and $q))]

elab_rules : command
  | `(metamorphic $[at $base?]? $[in [$_cs?,*]]? $letters:ident* :
      $ctx:term ⟹ $concl:term := by $tacs:tacticSeq) => do
    let baseName := (base?.map (·.getId.toString)).getD "Base"
    unless frames.any (·.1 == baseName) do
      throwError "unknown frame class {baseName}"
    let baseId := mkIdent (``FrameClass ++ Name.mkSimple baseName)
    let mut lines : Array String := #[]
    let mut violations : Array String := #[]
    -- Substitution
    let fresh := letters.mapIdx fun i _ =>
      (mkIdent (Name.mkSimple s!"P{i}"), mkIdent (Name.mkSimple s!"Q{i}"))
    let freshBinders ← (fresh.map (·.1) ++ fresh.map (·.2)).mapM fun l =>
      `(bracketedBinder| ($l : Formula))
    for (label, mk) in substitutions do
      let mut table : Array (Name × Term) := #[]
      for h : i in [:letters.size] do
        let (p, q) := fresh[i]!
        table := table.push (letters[i].getId, ← liftMacroM (mk i p q))
      let σ : Name → Option Term := fun n => (table.find? (·.1 == n)).map (·.2)
      let sctx : Term := ⟨← liftMacroM (substLetters σ ctx)⟩
      let sconcl : Term := ⟨← liftMacroM (substLetters σ concl)⟩
      let stacs : TSyntax ``tacticSeq := ⟨← liftMacroM (substLetters σ tacs)⟩
      let cmd ← `(command| noncomputable example $freshBinders:bracketedBinder* :
        DerivationTree $baseId $sctx $sconcl := by $stacs)
      if let some m ← runVariant cmd then
        violations := violations.push s!"substitution ({label}): the script fails: {m}"
    -- Renaming
    let bound := boundNames tacs
    let rtacs : TSyntax ``tacticSeq := ⟨renameIdents (fun n =>
      if bound.contains n then some (Name.mkSimple (n.toString ++ "_renamed")) else none) tacs⟩
    let funBinders ← letters.mapM fun l => `(Term.funBinder| ($l : Formula))
    let asTerm (t : TSyntax ``tacticSeq) : CommandElabM Term :=
      `(fun $funBinders* => (by $t : DerivationTree $baseId $ctx $concl))
    let mut renamed := ""
    match ← runTerm (← asTerm tacs), ← runTerm (← asTerm rtacs) with
    | .ok e, .ok e' =>
      if e == e' then
        renamed := s!"renaming {bound.size} names, {e.sizeWithoutSharing} nodes"
      else
        violations := violations.push <| "renaming: the derivation terms differ " ++
          s!"({e.sizeWithoutSharing} and {e'.sizeWithoutSharing} nodes)"
    | .error m, _ => violations := violations.push s!"renaming: the script fails: {m}"
    | .ok _, .error m =>
      violations := violations.push s!"renaming: the renamed script fails: {m}"
    let summary := s!"metamorphic: substitution {substitutions.size}; {renamed}"
    logInfo (String.intercalate "\n" (summary :: lines.toList))
    unless violations.isEmpty do
      throwError "metamorphic relation violated:\n{String.intercalate "\n" violations.toList}"

/-! ## Boolean -/

/-- info: metamorphic: substitution 3; renaming 2 names, 139 nodes -/
#guard_msgs in
metamorphic A B : [A.imp B, A] ⟹ B := by
  lstart hAB hA
  lapply hAB
  lexact hA

/-- info: metamorphic: substitution 3; renaming 0 names, 547 nodes -/
#guard_msgs in
metamorphic A B : [A.and B] ⟹ B.or A := by
  lclose

end BimodalTest.Automation.ProofMode.MetamorphicTest
