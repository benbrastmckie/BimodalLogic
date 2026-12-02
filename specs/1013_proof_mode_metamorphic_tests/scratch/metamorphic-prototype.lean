import FormalSystem.Automation.ProofMode

open Lean Elab Command Term Meta Parser Tactic
open FormalSystem.Syntax FormalSystem.ProofSystem

namespace Proto

def mirrorComponent : String → String
  | "allFuture" => "allPast" | "allPast" => "allFuture"
  | "someFuture" => "somePast" | "somePast" => "someFuture"
  | "untl" => "snce" | "snce" => "untl"
  | "next" => "prev" | "prev" => "next"
  | "future" => "past" | "past" => "future"
  | "kPlus" => "kMinus" | "kMinus" => "kPlus"
  | s => s

def mirrorAtom : String → String
  | "luntil" => "lsince" | "lsince" => "luntil"
  | "future" => "past" | "past" => "future"
  | s => s

/-- Syntax kinds are what `elab_rules` dispatch on, so they are mirrored with the atoms. -/
def mirrorKind (k : Name) : Name :=
  let ns := `FormalSystem.Automation.ProofMode
  let pairs : List (String × String) := [("luntil", "lsince"), ("luntilIntro", "lsinceIntro"),
    ("luntilContract", "lsinceContract"), ("luntilExpand", "lsinceExpand"),
    ("luntilInduction", "lsinceInduction"), ("luntilGap", "lsinceGap"),
    ("linvariantWeakFuture", "linvariantWeakPast")]
  match pairs.find? (fun (a, b) => k == ns ++ Name.mkSimple a || k == ns ++ Name.mkSimple b) with
  | some (a, b) => if k == ns ++ Name.mkSimple a then ns ++ Name.mkSimple b else ns ++ Name.mkSimple a
  | none => k

def mirrorName : Name → Name
  | .str p s => .str (mirrorName p) (mirrorComponent s)
  | .num p n => .num (mirrorName p) n
  | .anonymous => .anonymous

partial def mirror : Syntax → Syntax
  | .ident info _ n pre => let n' := mirrorName n; .ident info n'.toString.toRawSubstring n' pre
  | .atom info v => .atom info (mirrorAtom v)
  | .node info k args => .node info (mirrorKind k) (args.map mirror)
  | s => s

partial def collectIdents (stx : Syntax) (acc : NameSet := {}) : NameSet :=
  match stx with
  | .ident _ _ n _ => acc.insert n
  | .node _ _ args => args.foldl (fun a s => collectIdents s a) acc
  | _ => acc

/-- Names bound by the script: `lstart`/`lintro` arguments, the `lhave` name, and everything
after an `as` atom in the same node. -/
partial def binders (stx : Syntax) (acc : NameSet := {}) : NameSet :=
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
        else acc := binders a acc
    return acc
  | _ => acc

partial def renameIdents (f : Name → Option Name) : Syntax → Syntax
  | .ident info raw n pre => match f n with
    | some n' => .ident info n'.toString.toRawSubstring n' pre
    | none => .ident info raw n pre
  | .node info k args => .node info k (args.map (renameIdents f))
  | s => s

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

/-- Run a command against a private message log; keep everything else. -/
def tryCommand (cmd : Syntax) : CommandElabM (Option String) := do
  let msgs0 := (← get).messages
  modify fun s => { s with messages := {} }
  let ok ← try
      withoutModifyingEnv (elabCommand cmd)
      pure true
    catch _ => pure false
  let errs := (← get).messages.toList.filter (·.severity == .error)
  let text ← errs.mapM (·.data.toString)
  modify fun s => { s with messages := msgs0 }
  if ok && errs.isEmpty then return none
  return some ((String.intercalate " | " text).takeWhile (· != '\n')).toString

/-- Elaborate a closed proof term and return it instantiated. -/
def closedProof (t : Term) : CommandElabM (Option Expr) := do
  let msgs0 := (← get).messages
  let r ← try
      some <$> liftTermElabM do
        let e ← Term.elabTerm t none
        Term.synthesizeSyntheticMVarsNoPostponing
        instantiateMVars e
    catch _ => pure none
  modify fun s => { s with messages := msgs0 }
  return r

declare_syntax_cat calc_name
syntax "TM" : calc_name
syntax "TM⁺" : calc_name
syntax "TM⁻" : calc_name
syntax "TM⋆" : calc_name
syntax "TM▷" : calc_name

syntax (name := metamorphic) "metamorphic " (" at " ident)?
  (" in " "[" calc_name,* "]")? ident* " : " term " ⟹ " term " := "
  "by " tacticSeq : command

def calculi : Array (String × Name × Name) := #[
  ("TM", ``FormalSystem.Syntax.Formula, ``FormalSystem.ProofSystem.DerivationTree),
  ("TM⁺", ``FormalSystem.PlusLanguage.PlusFormula, ``FormalSystem.PlusLanguage.PlusDerivationTree),
  ("TM⁻", ``FormalSystem.MinusLanguage.MinusFormula, ``FormalSystem.MinusLanguage.DerivationTree),
  ("TM⋆", ``FormalSystem.StarLanguage.StarFormula, ``FormalSystem.StarLanguage.StarDerivationTree),
  ("TM▷", ``FormalSystem.OpenLanguage.OpenFormula, ``FormalSystem.OpenLanguage.OpenDerivationTree)]

def frames : Array (String × FrameClass) :=
  #[("Base", .Base), ("Dense", .Dense), ("ZTime", .ZTime), ("RTime", .RTime)]

elab_rules : command
  | `(metamorphic $[at $base?]? $[in [$cs?,*]]? $letters:ident* :
      $ctx:term ⟹ $concl:term := by $tacs:tacticSeq) => do
    let baseName := (base?.map (·.getId.toString)).getD "Base"
    let some (_, baseFc) := frames.find? (·.1 == baseName)
      | throwError "unknown frame class {baseName}"
    let baseId := mkIdent (``FrameClass ++ Name.mkSimple baseName)
    let wanted : Array String := match cs? with
      | some cs => cs.getElems.map fun c => c.raw[0].getAtomVal
      | none => calculi.map (·.1)
    let mut lines : Array String := #[]
    let mut violations : Array String := #[]
    let bs ← letters.mapM fun l => `(bracketedBinder| ($l : Formula))
    -- (4) calculus parity
    for (label, F, D) in calculi do
      let cbs ← letters.mapM fun l => `(bracketedBinder| ($l : $(mkIdent F)))
      let cmd ← `(command| example $cbs:bracketedBinder* :
        $(mkIdent D) $baseId $ctx $concl := by $tacs)
      match ← tryCommand cmd, wanted.contains label with
      | none, true => lines := lines.push s!"parity {label}: closes"
      | some m, false => lines := lines.push s!"parity {label}: refused: {m}"
      | none, false => violations := violations.push s!"parity: closes at unlisted {label}"
      | some m, true => violations := violations.push s!"parity: fails at listed {label}: {m}"
    -- (5) frame monotonicity
    for (label, fc) in frames do
      let cmd ← `(command| example $bs:bracketedBinder* :
        DerivationTree $(mkIdent (``FrameClass ++ Name.mkSimple label)) $ctx $concl := by $tacs)
      match ← tryCommand cmd, decide (baseFc ≤ fc) with
      | none, true => lines := lines.push s!"frame {label}: closes"
      | some m, false => lines := lines.push s!"frame {label}: refused: {m}"
      | none, false => lines := lines.push s!"frame {label}: closes below the declared base"
      | some m, true => violations := violations.push s!"frame: fails at {label}: {m}"
    let cmd ← `(command| example {fc : FrameClass} (hBase : $baseId ≤ fc) $bs:bracketedBinder* :
        DerivationTree fc $ctx $concl := by $tacs)
    match ← tryCommand cmd with
    | none => lines := lines.push s!"frame abstract with certificate: closes"
    | some m => violations := violations.push s!"frame: fails at an abstract class above the base: {m}"
    -- (1) reflection
    let mctx : Term := ⟨mirror ctx⟩
    let mconcl : Term := ⟨mirror concl⟩
    let mtacs : TSyntax ``tacticSeq := ⟨mirror tacs⟩
    let cmd ← `(command| example $bs:bracketedBinder* :
        DerivationTree $baseId $mctx $mconcl := by $mtacs)
    match ← tryCommand cmd with
    | none => lines := lines.push "reflection, mirrored script: closes"
    | some m => violations := violations.push s!"reflection: mirrored script fails: {m}"
    let cmd ← `(command| example $bs:bracketedBinder* :
        DerivationTree $baseId $mctx $mconcl := by
          ltime_reflect
          ($tacs))
    match ← tryCommand cmd with
    | none => lines := lines.push "reflection, ltime_reflect then the original script: closes"
    | some m => violations := violations.push s!"reflection: ltime_reflect route fails: {m}"
    -- (2) substitution
    let fresh := letters.mapIdx fun i _ =>
      (mkIdent (Name.mkSimple s!"P{i}"), mkIdent (Name.mkSimple s!"Q{i}"))
    let mut table : Array (Name × Term) := #[]
    for h : i in [:letters.size] do
      let (p, q) := fresh[i]!
      let t ← if i % 2 == 0 then `(($p).imp ($q).box) else `((($p).allFuture).and ($q))
      table := table.push (letters[i].getId, t)
    let σ : Name → Option Term := fun n => (table.find? (·.1 == n)).map (·.2)
    let sctx : Term := ⟨← liftMacroM (substLetters σ ctx)⟩
    let sconcl : Term := ⟨← liftMacroM (substLetters σ concl)⟩
    let stacs : TSyntax ``tacticSeq := ⟨← liftMacroM (substLetters σ tacs)⟩
    let ps := fresh.map (·.1) ++ fresh.map (·.2)
    let pbs ← ps.mapM fun l => `(bracketedBinder| ($l : Formula))
    let cmd ← `(command| example $pbs:bracketedBinder* :
        DerivationTree $baseId $sctx $sconcl := by $stacs)
    match ← tryCommand cmd with
    | none => lines := lines.push "substitution: closes"
    | some m => violations := violations.push s!"substitution: fails: {m}"
    -- (3) renaming
    let bound := binders tacs
    let rtacs : TSyntax ``tacticSeq := ⟨renameIdents
      (fun n => if bound.contains n then some (Name.mkSimple (n.toString ++ "_renamed")) else none) tacs⟩
    let fbs ← letters.mapM fun l => `(Term.funBinder| ($l : Formula))
    let mk (t : TSyntax ``tacticSeq) : CommandElabM Term :=
      `(fun $fbs* => (by $t : DerivationTree $baseId $ctx $concl))
    match ← closedProof (← mk tacs), ← closedProof (← mk rtacs) with
    | some e, some e' =>
      if e == e' then
        lines := lines.push s!"renaming ({bound.size} names): same derivation term, {e.sizeWithoutSharing} nodes"
      else
        violations := violations.push s!"renaming: derivation terms differ ({e.sizeWithoutSharing} vs {e'.sizeWithoutSharing} nodes)"
    | _, none => violations := violations.push "renaming: the renamed script fails"
    | none, _ => violations := violations.push "renaming: the script fails"
    logInfo (String.intercalate "\n" lines.toList)
    unless violations.isEmpty do
      throwError "metamorphic relation violated:\n{String.intercalate "\n" violations.toList}"

end Proto

open Proto

-- Boolean
metamorphic A B : [A.imp B, A] ⟹ B := by
  lstart hAB hA
  lapply hAB
  lexact hA

-- Modal
metamorphic in [TM, TM⁺, TM⁻] A B : [(A.imp B).box, A.box] ⟹ B.box := by
  lstart hAB hA
  lmodal_intro necessity using [hAB, hA] as hAB hA
  lapply hAB
  lexact hA

-- Temporal
metamorphic in [TM, TM⁺] A B : [A.allFuture, B.someFuture] ⟹ A.untl B := by
  lstart hGuard hEvent
  luntil intro
  · lexact hGuard
  · lexact hEvent

metamorphic in [TM, TM⁺] A B : [(A.imp B).allFuture, A.someFuture] ⟹ B.someFuture := by
  lstart hMap hEvent
  ltemporal_cases hEvent using [hMap] as hA hMap
  lapply hMap
  lexact hA

-- TemporalBoolean
metamorphic in [TM, TM⁺] A B C :
    [(A.imp B.someFuture).allFuture, (B.imp C.someFuture).allFuture] ⟹ (A.imp C.someFuture).allFuture := by
  lstart hAB hBC
  lprogress using [hAB, hBC]

-- ModalBoolean (view fold/unfold)
metamorphic in [TM] A : [A.diamond] ⟹ A.neg.box.neg := by
  lstart h
  lfold diamond
  lexact h

-- ModalTemporalBoolean: a box fact crossing into G
metamorphic in [TM, TM⁺] A : [A.box] ⟹ A.box.allFuture := by
  lstart hBox
  ltemporal_intro future keeping [hBox] as hBox
  lexact hBox

-- TemporalZTime
metamorphic at ZTime in [TM, TM⁺] A : [A.allPast] ⟹ A.allPast.prev := by
  lstart hA
  lstep past using [] keeping [hA] as hA
  lexact hA

-- TemporalDense
metamorphic at Dense in [TM, TM⁺, TM⁻] A : [A.allFuture.allFuture] ⟹ A.allFuture := by
  lstart h
  ldense future
  lexact h

-- TemporalRTime
metamorphic at RTime in [TM, TM⁺] A : [A.untl Formula.top, A.neg.someFuture] ⟹
    A.untl (A.neg.or A.neg.kPlus) := by
  lstart hUntil hGap
  luntil gap
  · lexact hUntil
  · lexact hGap

-- lclose
metamorphic in [TM] A B : [A.and B] ⟹ B.or A := by
  lclose

/-! negative controls -/
-- reflection: script cites a one-directional library fact
metamorphic A : [A] ⟹ A.someFuture.allPast := by
  lstart h
  lapply (FormalSystem.Theorems.ConnectDerived.connectPast A)
  lexact h

-- substitution: a shape probe
metamorphic A B : [A, B] ⟹ A := by
  lstart hA hB
  fail_if_success lsplit
  lexact hA

-- renaming: a name literal
metamorphic A : [A] ⟹ A := by
  lstart hA
  exact (by assumption)

metamorphic A : [A] ⟹ A := by
  lstart hA
  run_tac do
    let some d := (← Lean.getLCtx).findFromUserName? `hA | throwError "no hypothesis named hA"
    (← Lean.Elab.Tactic.getMainGoal).assign d.toExpr

-- frame: plain exact does not lift
metamorphic A : [A] ⟹ A.imp A := by
  exact (FormalSystem.Theorems.Combinators.identity A : ⊢ A.imp A).weakening [] _ (by simp)
