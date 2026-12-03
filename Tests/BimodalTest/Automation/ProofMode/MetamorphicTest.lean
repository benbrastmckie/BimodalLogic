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

* **Time reflection.** Two routes, both against the statement with every direction word
  mirrored. The *mirrored* route runs the script with its direction words mirrored too. The
  *`ltime_reflect`* route runs `ltime_reflect` and then the original script, with each letter
  the script mentions replaced by its reflection.
* **Substitution.** The script closes the statement with its letters instantiated at compound
  formulas. Three instantiations are run: every letter an implication, every letter a
  conjunction, and a mix of `□` and `G`.
* **Renaming.** The script with its bound hypothesis names changed builds the same derivation
  term. The comparison is `Expr` equality, which ignores binder names, and the term's node count
  is printed beside it.
* **Calculus parity.** The script closes in each calculus listed after `in` (default: all of
  TM, TM⁺, TM⁻, TM⋆ and TM▷) and in no other. An unlisted calculus has one of two outcomes:
  *refused*, with the first line of the refusal pinned, or *not expressible*, when the statement
  itself does not elaborate there because the calculus lacks an operator it names.
* **Frame monotonicity.** The script closes at every frame class above the one named after `at`
  (default `Base`), closes at an abstract class given a certificate that it lies above the base,
  and is refused at every class that does not lie above the base.

## Findings

A relation the mode does not satisfy stays in this file, with what the mode does instead pinned.
There are two kinds.

* A reflection route that fails is declared with `known [mirrored]` or `known [reflected]`. The
  call then reports the failure as a `finding:` line and does not throw. It throws if the route
  starts to close, so the pin cannot go stale.
* A parity refusal is a finding when the calculus has the instance the tactic dispatches on and
  the refusal is a goal-shape message. Reach beyond what the user guide states is a finding too.
  Both are pinned in the matrix and marked by a comment above the call.

The section "Findings" at the end of the file lists them in one place.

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

/-! ## Mirroring

Time reflection swaps future with past. On syntax that is three maps: name components
(`allFuture`, `untl`), keyword atoms (`future`, `luntil`), and syntax node kinds. The kinds
matter because `elab_rules` dispatch on the kind of a node: with only the atom rewritten, a
mirrored `lsince intro` would still run as `luntil intro`. -/

/-- The mirror of one component of a name. -/
def mirrorComponent : String → String
  | "allFuture" => "allPast" | "allPast" => "allFuture"
  | "someFuture" => "somePast" | "somePast" => "someFuture"
  | "untl" => "snce" | "snce" => "untl"
  | "next" => "prev" | "prev" => "next"
  | "future" => "past" | "past" => "future"
  | "kPlus" => "kMinus" | "kMinus" => "kPlus"
  | s => s

/-- The mirror of a keyword atom. -/
def mirrorAtom : String → String
  | "luntil" => "lsince" | "lsince" => "luntil"
  | "future" => "past" | "past" => "future"
  | s => s

/-- The tactic syntax kinds that come in a future and a past form, by their names inside
`FormalSystem.Automation.ProofMode`. The completeness check below fails when a kind of this sort
is missing. -/
def kindPairs : List (String × String) := [
  ("luntil", "lsince"), ("luntilIntro", "lsinceIntro"),
  ("luntilContract", "lsinceContract"), ("luntilExpand", "lsinceExpand"),
  ("luntilInduction", "lsinceInduction"), ("luntilGap", "lsinceGap"),
  ("linvariantWeakFuture", "linvariantWeakPast")]

/-- The mirror of a syntax node kind. -/
def mirrorKind (k : Name) : Name :=
  let ns := `FormalSystem.Automation.ProofMode
  match kindPairs.find? (fun (a, b) => k == ns ++ Name.mkSimple a || k == ns ++ Name.mkSimple b)
  with
  | some (a, b) =>
    if k == ns ++ Name.mkSimple a then ns ++ Name.mkSimple b else ns ++ Name.mkSimple a
  | none => k

/-- The mirror of a name, component by component. -/
def mirrorName : Name → Name
  | .str p s => .str (mirrorName p) (mirrorComponent s)
  | .num p n => .num (mirrorName p) n
  | .anonymous => .anonymous

/-- The mirror of a piece of syntax: a statement or a script. -/
partial def mirror : Syntax → Syntax
  | .ident info _ n pre => let n' := mirrorName n; .ident info n'.toString.toRawSubstring n' pre
  | .atom info v => .atom info (mirrorAtom v)
  | .node info k args => .node info (mirrorKind k) (args.map mirror)
  | s => s

/-- Whether a tactic kind's own name marks it as one half of a future and past pair. -/
def isDirectionalKind (s : String) : Bool :=
  s.startsWith "luntil" || s.startsWith "lsince" || s.startsWith "linvariantWeak"

/-- Every direction-bearing tactic kind in the proof mode has a mirror in `kindPairs`, and that
mirror is itself a registered kind. A new `luntil*` or `lsince*` tactic without a table row
would make the mirrored route run the unmirrored tactic. -/
def directionalKinds : CoreM (Array Name) := do
  let kinds := (Parser.parserExtension.getState (← getEnv)).kinds
  let ns := `FormalSystem.Automation.ProofMode
  let found := kinds.foldl (init := #[]) fun acc k _ =>
    if k.getPrefix == ns && isDirectionalKind k.getString! then acc.push k else acc
  for k in found do
    if mirrorKind k == k then
      throwError "tactic kind {k} has no mirror in kindPairs"
    unless kinds.contains (mirrorKind k) do
      throwError "the mirror of tactic kind {k} is not a registered kind"
  return found.qsort (·.toString < ·.toString)

/--
info: linvariantWeakFuture linvariantWeakPast lsince lsinceContract lsinceExpand lsinceGap lsinceInduction lsinceIntro luntil luntilContract luntilExpand luntilGap luntilInduction luntilIntro
-/
#guard_msgs in
run_cmd do
  let found ← liftCoreM directionalKinds
  logInfo (String.intercalate " " (found.map (·.getString!)).toList)

/-! ## Running one variant -/

/-- The part of an error message that is pinned: its first line. Lean's own instance-absence
message puts the class on its second line, so that line is kept too; the hint lines after it
change with the toolchain and are dropped. -/
def firstLine (s : String) : String :=
  match (s.splitOn "\n").map (·.trimAscii.toString) with
  | "failed to synthesize" :: cls :: _ => s!"failed to synthesize {cls}"
  | l :: _ => l
  | [] => ""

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

/-- The five calculi: label, formula type, derivation type. -/
def calculi : Array (String × Name × Name) := #[
  ("TM", ``FormalSystem.Syntax.Formula, ``FormalSystem.ProofSystem.DerivationTree),
  ("TM⁺", ``FormalSystem.PlusLanguage.PlusFormula,
    ``FormalSystem.PlusLanguage.PlusDerivationTree),
  ("TM⁻", ``FormalSystem.MinusLanguage.MinusFormula,
    ``FormalSystem.MinusLanguage.DerivationTree),
  ("TM⋆", ``FormalSystem.StarLanguage.StarFormula,
    ``FormalSystem.StarLanguage.StarDerivationTree),
  ("TM▷", ``FormalSystem.OpenLanguage.OpenFormula,
    ``FormalSystem.OpenLanguage.OpenDerivationTree)]

/-- One calculus label, as the `in [...]` clause below names it. There is one alternative per
row of `calculi` above, so an unknown label is a parse error at the call site rather than a
lookup that fails during elaboration. -/
declare_syntax_cat metamorphicCalculus
/-- TM: `Syntax.Formula` with `ProofSystem.DerivationTree`. -/
syntax "TM" : metamorphicCalculus
/-- TM⁺: `PlusLanguage.PlusFormula` with `PlusLanguage.PlusDerivationTree`. -/
syntax "TM⁺" : metamorphicCalculus
/-- TM⁻: `MinusLanguage.MinusFormula` with `MinusLanguage.DerivationTree`. -/
syntax "TM⁻" : metamorphicCalculus
/-- TM⋆: `StarLanguage.StarFormula` with `StarLanguage.StarDerivationTree`. -/
syntax "TM⋆" : metamorphicCalculus
/-- TM▷: `OpenLanguage.OpenFormula` with `OpenLanguage.OpenDerivationTree`. -/
syntax "TM▷" : metamorphicCalculus

/-- `metamorphic [at <class>] [in [<calculi>]] [known [<routes>]] <letters> : <context> ⟹
<conclusion> := by <script>` runs the script against transformed copies of the statement and
throws when a relation between the runs fails. `at` names the frame class the statement is based
at (default `Base`), `in` lists the calculi the script is expected to close in (default all
five), and `known` lists the reflection routes, `mirrored` or `reflected`, that are recorded
findings for this script. -/
syntax (name := metamorphic) "metamorphic " (" at " ident)?
  (" in " "[" metamorphicCalculus,* "]")? (&" known " "[" ident,* "]")? ident* " : "
  term " ⟹ " term " := " "by " tacticSeq : command

/-- The three instantiations the substitution relation runs. Each maps the letter at index `i`,
given two fresh letters, to a compound formula. -/
def substitutions : Array (String × (Nat → Term → Term → MacroM Term)) := #[
  ("implication", fun _ p q => `(($p).imp $q)),
  ("conjunction", fun _ p q => `(($p).and $q)),
  ("modal and temporal", fun i p q =>
    if i % 2 == 0 then `(($p).imp ($q).box) else `((($p).allFuture).and $q))]

elab_rules : command
  | `(metamorphic $[at $base?]? $[in [$cs?,*]]? $[known [$known?,*]]? $letters:ident* :
      $ctx:term ⟹ $concl:term := by $tacs:tacticSeq) => do
    let baseName := (base?.map (·.getId.toString)).getD "Base"
    let some (_, baseFc) := frames.find? (·.1 == baseName)
      | throwError "unknown frame class {baseName}"
    let baseId := mkIdent (``FrameClass ++ Name.mkSimple baseName)
    let listed : Array String := match cs? with
      | some cs => cs.getElems.map fun c => c.raw[0].getAtomVal
      | none => calculi.map (·.1)
    let known : Array String := match known? with
      | some ks => ks.getElems.map (·.getId.toString)
      | none => #[]
    if let some k := known.find? (fun k => k != "mirrored" && k != "reflected") then
      throwError "unknown reflection route {k}; the routes are mirrored and reflected"
    let mut lines : Array String := #[]
    let mut violations : Array String := #[]
    let binders ← letters.mapM fun l => `(bracketedBinder| ($l : Formula))
    -- Calculus parity
    for (label, formula, derivation) in calculi do
      let cbinders ← letters.mapM fun l => `(bracketedBinder| ($l : $(mkIdent formula)))
      let statement ← `(command| example $cbinders:bracketedBinder* :
        $(mkIdent derivation) $baseId $ctx $concl → True := fun _ => True.intro)
      if (← runVariant statement).isSome then
        if listed.contains label then
          violations := violations.push
            s!"parity: the statement is not expressible in the listed {label}"
        else
          lines := lines.push s!"parity {label}: not expressible"
        continue
      let cmd ← `(command| noncomputable example $cbinders:bracketedBinder* :
        $(mkIdent derivation) $baseId $ctx $concl := by $tacs)
      match ← runVariant cmd, listed.contains label with
      | none, true => pure ()
      | some m, false => lines := lines.push s!"parity {label}: refused: {m}"
      | none, false =>
        violations := violations.push s!"parity: the script closes in the unlisted {label}"
      | some m, true =>
        violations := violations.push s!"parity: the script fails in the listed {label}: {m}"
    -- Frame monotonicity
    for (label, fc) in frames do
      let cmd ← `(command| noncomputable example $binders:bracketedBinder* :
        DerivationTree $(mkIdent (``FrameClass ++ Name.mkSimple label)) $ctx $concl := by $tacs)
      match ← runVariant cmd, decide (baseFc ≤ fc) with
      | none, true => pure ()
      | some m, false => lines := lines.push s!"frame {label}: refused: {m}"
      | none, false =>
        violations := violations.push
          s!"frame: the script closes at {label}, which is not above {baseName}"
      | some m, true =>
        violations := violations.push s!"frame: the script fails at {label}: {m}"
    let cmd ← `(command| noncomputable example {fc : FrameClass} (hBase : $baseId ≤ fc)
        $binders:bracketedBinder* : DerivationTree fc $ctx $concl := by $tacs)
    if let some m ← runVariant cmd then
      violations := violations.push
        s!"frame: the script fails at an abstract class above {baseName}: {m}"
    -- Time reflection
    let mctx : Term := ⟨mirror ctx⟩
    let mconcl : Term := ⟨mirror concl⟩
    let mtacs : TSyntax ``tacticSeq := ⟨mirror tacs⟩
    let cmd ← `(command| noncomputable example $binders:bracketedBinder* :
        DerivationTree $baseId $mctx $mconcl := by $mtacs)
    let mut routes := 0
    match ← runVariant cmd, known.contains "mirrored" with
    | none, false => routes := routes + 1
    | some m, true => lines := lines.push s!"finding: reflection, mirrored script: {m}"
    | some m, false =>
      violations := violations.push s!"reflection: the mirrored script fails: {m}"
    | none, true =>
      violations := violations.push "reflection: the mirrored script closes, against `known`"
    let reflect : Name → Option Term := fun n =>
      if letters.any (·.getId == n) then some ⟨mkIdent (n ++ `reflectTime)⟩ else none
    let rtacs : TSyntax ``tacticSeq := ⟨← liftMacroM (substLetters reflect tacs)⟩
    let cmd ← `(command| noncomputable example $binders:bracketedBinder* :
        DerivationTree $baseId $mctx $mconcl := by
          ltime_reflect
          ($rtacs))
    match ← runVariant cmd, known.contains "reflected" with
    | none, false => routes := routes + 1
    | some m, true => lines := lines.push s!"finding: reflection, ltime_reflect route: {m}"
    | some m, false =>
      violations := violations.push s!"reflection: the ltime_reflect route fails: {m}"
    | none, true =>
      violations := violations.push
        "reflection: the ltime_reflect route closes, against `known`"
    -- Substitution
    let fresh := letters.mapIdx fun i _ =>
      (mkIdent (Name.mkSimple s!"P{i}"), mkIdent (Name.mkSimple s!"Q{i}"))
    let freshBinders ← (fresh.map (·.1) ++ fresh.map (·.2)).mapM fun l =>
      `(bracketedBinder| ($l : Formula))
    let mut substituted := 0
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
      match ← runVariant cmd with
      | none => substituted := substituted + 1
      | some m =>
        violations := violations.push s!"substitution ({label}): the script fails: {m}"
    -- Renaming
    let bound := boundNames tacs
    let renamedTacs : TSyntax ``tacticSeq := ⟨renameIdents (fun n =>
      if bound.contains n then some (Name.mkSimple (n.toString ++ "_renamed")) else none) tacs⟩
    let funBinders ← letters.mapM fun l => `(Term.funBinder| ($l : Formula))
    let asTerm (t : TSyntax ``tacticSeq) : CommandElabM Term :=
      `(fun $funBinders* => (by $t : DerivationTree $baseId $ctx $concl))
    let mut renamed := "renaming fails"
    match ← runTerm (← asTerm tacs), ← runTerm (← asTerm renamedTacs) with
    | .ok e, .ok e' =>
      if e == e' then
        renamed := s!"renaming {bound.size} names, {e.sizeWithoutSharing} nodes"
      else
        violations := violations.push <| "renaming: the derivation terms differ " ++
          s!"({e.sizeWithoutSharing} and {e'.sizeWithoutSharing} nodes)"
    | .error m, _ => violations := violations.push s!"renaming: the script fails: {m}"
    | .ok _, .error m =>
      violations := violations.push s!"renaming: the renamed script fails: {m}"
    let summary := s!"metamorphic in {listed.toList} at {baseName}: " ++
      s!"reflection {routes} of 2 routes; " ++
      s!"substitution {substituted} of {substitutions.size}; {renamed}"
    logInfo (String.intercalate "\n" (summary :: lines.toList))
    unless violations.isEmpty do
      throwError "metamorphic relation violated:\n{String.intercalate "\n" violations.toList}"

/-! ## Boolean -/

-- Finding: closes in all five calculi, which is more than the user guide states.

/--
info: metamorphic in [TM, TM⁺, TM⁻, TM⋆, TM▷] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 2 names, 139 nodes
-/
#guard_msgs in
metamorphic A B : [A.imp B, A] ⟹ B := by
  lstart hAB hA
  lapply hAB
  lexact hA

/--
info: metamorphic in [TM] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 0 names, 547 nodes
parity TM⁺: refused: lclose closes TM goals only; this goal is a TM⁺ derivation, which has no propositional closer yet
parity TM⁻: refused: lclose closes TM goals only; this goal is a TM⁻ derivation, which has no propositional closer yet
parity TM⋆: refused: lclose closes TM goals only; this goal is a TM⋆ derivation, which has no propositional closer yet
parity TM▷: refused: lclose closes TM goals only; this goal is a TM▷ derivation, which has no propositional closer yet
-/
#guard_msgs in
metamorphic in [TM] A B : [A.and B] ⟹ B.or A := by
  lclose

-- Finding: closes in all five calculi, as above. The patterns `⟨a, b⟩` and `(a | b)` are read
-- by the Boolean tactics alone.
/--
info: metamorphic in [TM, TM⁺, TM⁻, TM⋆, TM▷] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 4 names, 659 nodes
-/
#guard_msgs in
metamorphic A B C : [A.and (B.or C)] ⟹ A := by
  lstart hMixed
  lcases hMixed as ⟨hA, (hB | hC)⟩
  · lexact hA
  · lexact hA

/-! ## Modal -/

-- Finding: closes at TM⁻, which is more than the user guide states.

/--
info: metamorphic in [TM, TM⁺, TM⁻] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 2 names, 559 nodes
parity TM⋆: refused: failed to synthesize FormalSystem.Theorems.ProofMode.Modal FormalSystem.StarLanguage.StarFormula
parity TM▷: refused: failed to synthesize FormalSystem.Theorems.ProofMode.Modal FormalSystem.OpenLanguage.OpenFormula
-/
#guard_msgs in
metamorphic in [TM, TM⁺, TM⁻] A B : [(A.imp B).box, A.box] ⟹ B.box := by
  lstart hAB hA
  lmodal_intro necessity using [hAB, hA] as hAB hA
  lapply hAB
  lexact hA

/-! ## Temporal -/

-- Finding: TM⋆ and TM▷ have Until, and `luntil intro` refuses with a goal-shape message.
/--
info: metamorphic in [TM, TM⁺] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 2 names, 157 nodes
parity TM⁻: not expressible
parity TM⋆: refused: intro expects an Until formula
parity TM▷: refused: intro expects an Until formula
-/
#guard_msgs in
metamorphic in [TM, TM⁺] A B : [A.allFuture, B.someFuture] ⟹ A.untl B := by
  lstart hGuard hEvent
  luntil intro
  · lexact hGuard
  · lexact hEvent

-- Finding: TM⁻ has the `Temporal` instance, and `ltemporal_cases` refuses there with a
-- goal-shape message instead of an instance-absence message.
/--
info: metamorphic in [TM, TM⁺] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 3 names, 607 nodes
parity TM⁻: refused: expected a strict future or past eventuality goal
parity TM⋆: refused: expected a strict future or past eventuality goal
parity TM▷: refused: expected a strict future or past eventuality goal
-/
#guard_msgs in
metamorphic in [TM, TM⁺] A B : [(A.imp B).allFuture, A.someFuture] ⟹ B.someFuture := by
  lstart hMap hEvent
  ltemporal_cases hEvent using [hMap] as hA hMap
  lapply hMap
  lexact hA

-- Finding: `llinearity cases` refuses at TM⁻ with a goal-shape message. TM⁻ has no
-- `TemporalLinear` instance, and the message does not say so.
/--
info: metamorphic in [TM, TM⁺] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 5 names, 1031 nodes
parity TM⁻: refused: llinearity cases requires a future, past, Until or Since fact
parity TM⋆: refused: llinearity cases requires a future, past, Until or Since fact
parity TM▷: refused: llinearity cases requires a future, past, Until or Since fact
-/
#guard_msgs in
metamorphic in [TM, TM⁺] A B : [A.someFuture, B.someFuture] ⟹
    ((A.and B).someFuture.or
      ((A.and B.someFuture).someFuture.or (A.someFuture.and B).someFuture)) := by
  lstart h₁ h₂
  llinearity cases h₁ h₂ as hT hF hS
  · lleft; lexact hT
  · lright; lleft; lexact hF
  · lright; lright; lexact hS

-- Finding: under `ltime_reflect` a `△` scope is refused, because `ltime_reflect` does not fold
-- through `△`. The mirrored route closes.
/--
info: metamorphic in [TM, TM⁺] at Base: reflection 1 of 2 routes; substitution 3 of 3; renaming 2 names, 723 nodes
parity TM⁻: refused: failed to synthesize FormalSystem.Theorems.ProofMode.ModalTemporalBoolean FormalSystem.MinusLanguage.MinusFormula
parity TM⋆: refused: failed to synthesize FormalSystem.Theorems.ProofMode.ModalTemporalBoolean FormalSystem.StarLanguage.StarFormula
parity TM▷: refused: failed to synthesize FormalSystem.Theorems.ProofMode.ModalTemporalBoolean FormalSystem.OpenLanguage.OpenFormula
finding: reflection, ltime_reflect route: the goal does not have the requested universal modality
-/
#guard_msgs in
metamorphic in [TM, TM⁺] known [reflected] A : [A.box] ⟹ A.box.always := by
  lstart hA
  ltemporal_intro always using [] keeping [hA] as hk
  lexact hk

-- Finding: `lsometimes cases` fails both reflection routes. It opens its branches in the order
-- past, present, future; mirroring swaps the direction words inside the bullets and leaves the
-- bullets in place.
/--
info: metamorphic in [TM, TM⁺] at Base: reflection 0 of 2 routes; substitution 3 of 3; renaming 4 names, 563 nodes
parity TM⁻: not expressible
parity TM⋆: refused: lsometimes cases requires a ▽ fact
parity TM▷: refused: lsometimes cases requires a ▽ fact
finding: reflection, mirrored script: Application type mismatch: The argument
finding: reflection, ltime_reflect route: lsometimes cases requires a ▽ fact
-/
#guard_msgs in
metamorphic in [TM, TM⁺] known [mirrored, reflected] A : [A.sometimes] ⟹ A.sometimes := by
  lstart hA
  lsometimes cases hA as hPast hNow hFuture
  · lsometimes past using hPast
  · lsometimes present using hNow
  · lsometimes future using hFuture

/-! ## Modal with Boolean -/

/--
info: metamorphic in [TM, TM⁺] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 1 names, 187 nodes
parity TM⁻: refused: view diamond does not match a formula in this location
parity TM⋆: refused: view diamond does not match a formula in this location
parity TM▷: refused: view diamond does not match a formula in this location
-/
#guard_msgs in
metamorphic in [TM, TM⁺] A : [A.diamond] ⟹ A.neg.box.neg := by
  lstart h
  lfold diamond
  lexact h

/-! ## Temporal with Boolean -/

-- Finding: TM⁻ has the `TemporalBoolean` instance, and `lprogress` refuses there with a
-- goal-shape message.
/--
info: metamorphic in [TM, TM⁺] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 2 names, 255 nodes
parity TM⁻: refused: lprogress expected a future- or past-scoped progress goal
parity TM⋆: refused: lprogress expected a future- or past-scoped progress goal
parity TM▷: refused: lprogress expected a future- or past-scoped progress goal
-/
#guard_msgs in
metamorphic in [TM, TM⁺] A B C :
    [(A.imp B.someFuture).allFuture, (B.imp C.someFuture).allFuture] ⟹
      (A.imp C.someFuture).allFuture := by
  lstart hAB hBC
  lprogress using [hAB, hBC]

-- Finding: outside TM and TM⁺ `lleadsto of_imp` fails with a raw type mismatch from the
-- elaborator, not with a refusal of its own.
/--
info: metamorphic in [TM, TM⁺] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 1 names, 129 nodes
parity TM⁻: refused: Application type mismatch: The argument
parity TM⋆: refused: Application type mismatch: The argument
parity TM▷: refused: Application type mismatch: The argument
-/
#guard_msgs in
metamorphic in [TM, TM⁺] A B : [((A.imp B).and ((A.imp B).allFuture))] ⟹
    ((A.imp (B.or B.someFuture)).and ((A.imp (B.or B.someFuture)).allFuture)) := by
  lstart h
  lleadsto of_imp
  lexact h

/-! ## Modal with Temporal with Boolean -/

/--
info: metamorphic in [TM, TM⁺] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 1 names, 621 nodes
parity TM⁻: refused: failed to synthesize FormalSystem.Theorems.ProofMode.ModalTemporalBoolean FormalSystem.MinusLanguage.MinusFormula
parity TM⋆: refused: failed to synthesize FormalSystem.Theorems.ProofMode.Temporal FormalSystem.StarLanguage.StarFormula
parity TM▷: refused: failed to synthesize FormalSystem.Theorems.ProofMode.Temporal FormalSystem.OpenLanguage.OpenFormula
-/
#guard_msgs in
metamorphic in [TM, TM⁺] A : [A.box] ⟹ A.box.allFuture := by
  lstart hBox
  ltemporal_intro future keeping [hBox] as hBox
  lexact hBox

/-! ## Temporal at `ZTime` -/

/--
info: metamorphic in [TM, TM⁺] at ZTime: reflection 2 of 2 routes; substitution 3 of 3; renaming 1 names, 809 nodes
parity TM⁻: not expressible
parity TM⋆: refused: this calculus has no integer-time data for its Since operator
parity TM▷: not expressible
frame Base: refused: integer-time reasoning requires FrameClass.ZTime ≤ FrameClass.Base
frame Dense: refused: integer-time reasoning requires FrameClass.ZTime ≤ FrameClass.Dense
frame RTime: refused: integer-time reasoning requires FrameClass.ZTime ≤ FrameClass.RTime
-/
#guard_msgs in
metamorphic at ZTime in [TM, TM⁺] A : [A.allPast] ⟹ A.allPast.prev := by
  lstart hA
  lstep past using [] keeping [hA] as hA
  lexact hA

/-! ## Temporal at `Dense` -/

-- Finding: TM⁻ has the `TemporalDense` instance, and `ldense` refuses there with a goal-shape
-- message.
/--
info: metamorphic in [TM, TM⁺] at Dense: reflection 2 of 2 routes; substitution 3 of 3; renaming 1 names, 145 nodes
parity TM⁻: refused: dense reasoning requires the matching universal temporal goal
parity TM⋆: refused: dense reasoning requires the matching universal temporal goal
parity TM▷: refused: dense reasoning requires the matching universal temporal goal
frame Base: refused: dense reasoning requires FrameClass.Dense ≤ FrameClass.Base
frame ZTime: refused: dense reasoning requires FrameClass.Dense ≤ FrameClass.ZTime
-/
#guard_msgs in
metamorphic at Dense in [TM, TM⁺] A : [A.allFuture.allFuture] ⟹ A.allFuture := by
  lstart h
  ldense future
  lexact h

/-! ## Temporal at `RTime` -/

/--
info: metamorphic in [TM, TM⁺] at RTime: reflection 2 of 2 routes; substitution 3 of 3; renaming 2 names, 351 nodes
parity TM⁻: not expressible
parity TM⋆: refused: gap reasoning requires the matching Until or Since goal
parity TM▷: refused: gap reasoning requires the matching Until or Since goal
frame Base: refused: real-time reasoning requires FrameClass.RTime ≤ FrameClass.Base
frame Dense: refused: real-time reasoning requires FrameClass.RTime ≤ FrameClass.Dense
frame ZTime: refused: real-time reasoning requires FrameClass.RTime ≤ FrameClass.ZTime
-/
#guard_msgs in
metamorphic at RTime in [TM, TM⁺] A : [A.untl .top, A.neg.someFuture] ⟹
    A.untl (A.neg.or A.neg.kPlus) := by
  lstart hUntil hGap
  luntil gap
  · lexact hUntil
  · lexact hGap

/-! ## Negative controls

One per relation. Each script closes its statement and violates the relation named, so the
command must throw, and the pinned error says which relation failed and why. -/

-- Reflection: the script cites `connectPast`, a library fact stated in one direction only, so
-- the mirrored script fails. The `ltime_reflect` route closes: reusing a one-direction fact for
-- the other direction is what `ltime_reflect` is for.
/--
info: metamorphic in [TM] at Base: reflection 1 of 2 routes; substitution 3 of 3; renaming 1 names, 97 nodes
parity TM⁺: refused: Application type mismatch: The argument
parity TM⁻: refused: Application type mismatch: The argument
parity TM⋆: refused: Application type mismatch: The argument
parity TM▷: refused: Application type mismatch: The argument
---
error: metamorphic relation violated:
reflection: the mirrored script fails: lapply conclusion does not match the goal
-/
#guard_msgs in
metamorphic in [TM] A : [A] ⟹ A.someFuture.allPast := by
  lstart h
  lapply (FormalSystem.Theorems.ConnectDerived.connectPast A)
  lexact h

-- Substitution: the script probes the shape of the goal, which is a bare letter.
/--
info: metamorphic in [TM, TM⁺, TM⁻, TM⋆, TM▷] at Base: reflection 2 of 2 routes; substitution 1 of 3; renaming 2 names, 53 nodes
---
error: metamorphic relation violated:
substitution (conjunction): the script fails: The tactic provided to `fail_if_success` succeeded but was expected to fail:
substitution (modal and temporal): the script fails: The tactic provided to `fail_if_success` succeeded but was expected to fail:
-/
#guard_msgs in
metamorphic A B : [A, B] ⟹ B := by
  lstart hA hB
  fail_if_success lsplit
  lexact hB

-- Renaming: the script looks a hypothesis up by a name literal, which renaming does not reach.
/--
info: metamorphic in [TM, TM⁺, TM⁻, TM⋆, TM▷] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming fails
---
error: metamorphic relation violated:
renaming: the renamed script fails: no hypothesis named hA
-/
#guard_msgs in
metamorphic A : [A] ⟹ A := by
  lstart hA
  run_tac Lean.Elab.Tactic.withMainContext do
    let some d := (← Lean.getLCtx).findFromUserName? `hA | throwError "no hypothesis named hA"
    (← Lean.Elab.Tactic.getMainGoal).assign d.toExpr

-- Calculus parity: the `lfold diamond` script also closes in TM⁺, which the list omits.
/--
info: metamorphic in [TM] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 1 names, 187 nodes
parity TM⁻: refused: view diamond does not match a formula in this location
parity TM⋆: refused: view diamond does not match a formula in this location
parity TM▷: refused: view diamond does not match a formula in this location
---
error: metamorphic relation violated:
parity: the script closes in the unlisted TM⁺
-/
#guard_msgs in
metamorphic in [TM] A : [A.diamond] ⟹ A.neg.box.neg := by
  lstart h
  lfold diamond
  lexact h

-- Frame monotonicity: plain `exact` of a `Base` theorem does not lift to a higher class.
/--
info: metamorphic in [TM] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 0 names, 7 nodes
parity TM⁺: refused: Application type mismatch: The argument
parity TM⁻: refused: Application type mismatch: The argument
parity TM⋆: refused: Application type mismatch: The argument
parity TM▷: refused: Application type mismatch: The argument
---
error: metamorphic relation violated:
frame: the script fails at Dense: Type mismatch
frame: the script fails at ZTime: Type mismatch
frame: the script fails at RTime: Type mismatch
frame: the script fails at an abstract class above Base: Type mismatch
-/
#guard_msgs in
metamorphic in [TM] A : [] ⟹ A.imp A := by
  exact (FormalSystem.Theorems.Combinators.identity A : ⊢ A.imp A)

-- Its positive twin: `lexact` lifts the same theorem to every class.
/--
info: metamorphic in [TM] at Base: reflection 2 of 2 routes; substitution 3 of 3; renaming 0 names, 7 nodes
parity TM⁺: refused: Application type mismatch: The argument
parity TM⁻: refused: Application type mismatch: The argument
parity TM⋆: refused: Application type mismatch: The argument
parity TM▷: refused: Application type mismatch: The argument
-/
#guard_msgs in
metamorphic in [TM] A : [] ⟹ A.imp A := by
  lexact (FormalSystem.Theorems.Combinators.identity A : ⊢ A.imp A)

/-! ## Findings

Each is pinned at the call named.

* **`△` under `ltime_reflect`** (`ltemporal_intro always`). The `ltime_reflect` route refuses
  with `the goal does not have the requested universal modality`. The mirrored route closes.
* **`lsometimes cases` under reflection.** Both routes fail. The tactic opens its branches in
  the order past, present, future, which mirroring does not reverse.
* **Goal-shape refusals where an instance exists.** At TM⁻: `ltemporal_cases`, `lprogress` and
  `ldense`, whose instances TM⁻ has, and `llinearity cases`, whose instance it lacks, each
  refuse with a message about the shape of the goal. At TM⋆ and TM▷ the Until and Since tactics
  do the same. The task's parity relation expects an instance-absence message in each case.
* **Reach beyond the user guide.** `docs/user-guide/proof-mode/languages.md` says the tactic
  layer does not yet work at a calculus other than TM. The Boolean scripts close in all five
  calculi, and the `lmodal_intro necessity` script closes at TM⁻.
-/

end BimodalTest.Automation.ProofMode.MetamorphicTest
