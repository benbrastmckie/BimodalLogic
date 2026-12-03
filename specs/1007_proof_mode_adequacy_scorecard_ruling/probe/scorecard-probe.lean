import BimodalLib.ProofMode.Complete

/-!
Research probe for the adequacy scorecard: per paired script, source tokens (leaves of Lean's own
syntax tree) of the script body and the reference body, a token-class breakdown, the direct
library constants the reference cites, and -- where both sides ground and evaluate -- the node
count and axiom-schema profile of the built and the reference derivation.

Run from the repository root:  lake env lean <this file>
-/

open Lean Elab Command Meta
open FormalSystem.Syntax FormalSystem.ProofSystem

namespace ScorecardProbe

/-- Counts per constructor: slots 0..6 are the seven rules, slot 7+i is axiom schema `i`. -/
def profGo {fc : FrameClass} {Γ : FormalSystem.Syntax.Context} {φ : Formula} :
    DerivationTree fc Γ φ → Array Nat → Array Nat
  | .axiom _ _ h _, a => (a.modify 0 (· + 1)).modify (7 + h.ctorIdx) (· + 1)
  | .assumption _ _ _, a => a.modify 1 (· + 1)
  | .modus_ponens _ _ _ d1 d2, a => profGo d2 (profGo d1 (a.modify 2 (· + 1)))
  | .necessitation _ d, a => profGo d (a.modify 3 (· + 1))
  | .temporal_necessitation _ d, a => profGo d (a.modify 4 (· + 1))
  | .time_reflection _ d, a => profGo d (a.modify 5 (· + 1))
  | .weakening _ _ _ d _, a => profGo d (a.modify 6 (· + 1))

def prof {fc : FrameClass} {Γ : FormalSystem.Syntax.Context} {φ : Formula} (d : DerivationTree fc Γ φ) : Array Nat :=
  profGo d (Array.replicate 64 0)

unsafe def evalProfUnsafe (e : Expr) : MetaM (Option (Array Nat)) := do
  try
    let ty ← inferType e
    return some (← Meta.evalExpr (Array Nat) ty e)
  catch _ => return none

@[implemented_by evalProfUnsafe]
def evalProf (_e : Expr) : MetaM (Option (Array Nat)) := return none

/-- Ground a declaration at frame class `fcName`: `FrameClass` binders at that class, `Formula`
binders at distinct atoms, a decidable `Prop` binder by `decide`. Returns the reason on failure. -/
def groundAt (n : Name) (fcName : Name) : TermElabM (Except String Expr) := do
  let info ← getConstInfo n
  unless info.levelParams.isEmpty do return .error "universe-polymorphic"
  let mut e := mkConst n
  let mut ty := info.type
  let mut i := 0
  repeat
    ty ← whnf ty
    unless ty.isForall do break
    let d := ty.bindingDomain!
    let arg ←
      if d.isConstOf ``FrameClass then pure (mkConst fcName)
      else if d.isConstOf ``Formula then
        let s := s!"q{i}"
        let stx ← `(Formula.atom (Atom.mk $(quote s) none))
        Term.elabTerm stx (some (mkConst ``Formula))
      else if (← isProp d) then
        try
          let dec ← whnf (← mkDecide d)
          unless dec.isConstOf ``Bool.true do return .error s!"false premise {← ppExpr d}"
          mkDecideProof d
        catch _ => return .error s!"undecided premise {← ppExpr d}"
      else return .error s!"binder of type {← ppExpr d}"
    i := i + 1
    e := mkApp e arg
    ty := ty.bindingBody!.instantiate1 arg
  unless ty.getAppFn.isConstOf ``DerivationTree do return .error "not a base-language judgment"
  return .ok e

def ground (n : Name) : TermElabM (Except String Expr) := do
  let mut last : Except String Expr := .error "no frame class tried"
  for fcName in [``FrameClass.Base, ``FrameClass.ZTime, ``FrameClass.Dense, ``FrameClass.RTime] do
    last ← groundAt n fcName
    if let .ok _ := last then return last
  return last

def profileOf (n : Name) : TermElabM (Except String (Array Nat)) := do
  match ← ground n with
  | .error r => return .error r
  | .ok e =>
    let p ← mkAppM ``prof #[e]
    match ← evalProf p with
    | some a => return .ok a
    | none => return .error "not evaluable (noncomputable or opaque)"

partial def leaves (stx : Syntax) (acc : Array (String × String)) : Array (String × String) :=
  match stx with
  | .atom _ v =>
    let c := v.toList.headD ' '
    acc.push ((if c.isAlpha || c == '_' then "kw" else "punct"), v)
  | .ident _ _ v _ => acc.push ("ident", v.toString)
  | .node _ k args =>
    if k == ``Lean.Parser.Command.docComment then acc
    else if k == numLitKind || k == strLitKind || k == charLitKind || k == scientificLitKind
        || k == nameLitKind then
      acc.push ("lit", "lit")
    else args.foldl (fun a s => leaves s a) acc
  | .missing => acc

def sliceOf (n : Name) : CommandElabM (Except String String) := do
  let env ← getEnv
  let some modIdx := env.getModuleIdxFor? n | return .error "no module"
  let modName := env.header.moduleNames[modIdx.toNat]!
  let path := System.FilePath.mk (modName.toString.replace "." "/" ++ ".lean")
  let some rs ← findDeclarationRanges? n | return .error "no ranges"
  let text ← IO.FS.readFile path
  let ls := (text.splitOn "\n").toArray
  let r := rs.range
  let mut out : Array String := #[]
  for li in [r.pos.line - 1 : r.endPos.line] do
    let l := ls[li]!
    let l := if li == r.endPos.line - 1 then String.ofList (l.toList.take r.endPos.column) else l
    let l := if li == r.pos.line - 1 then
        String.ofList (List.replicate r.pos.column ' ' ++ l.toList.drop r.pos.column) else l
    out := out.push l
  return .ok ("\n".intercalate out.toList)

def bodyLeaves (n : Name) : CommandElabM (Except String (Array (String × String) × Nat)) := do
  match ← sliceOf n with
  | .error e => return .error e
  | .ok src =>
    match Parser.runParserCategory (← getEnv) `command src with
    | .error e => return .error s!"parse: {e}"
    | .ok stx =>
      let all := leaves stx #[]
      match all.findIdx? (fun p => p.2 == ":=") with
      | none => return .error "no := leaf"
      | some i => return .ok (all.extract (i + 1) all.size, all.size)

def cls (a : Array (String × String)) (c : String) : Nat := (a.filter (·.1 == c)).size

def strList (xs : List String) : String := "[" ++ ", ".intercalate (xs.map (fun s => "\"" ++ s ++ "\"")) ++ "]"

def side (label : String) (n : Name) : CommandElabM String := do
  let tok ← bodyLeaves n
  let tokS := match tok with
    | .error e => s!"\"{label}_tok_err\": \"{e.replace "\"" "'" |>.replace "\n" " "}\""
    | .ok (a, tot) =>
      s!"\"{label}_tok\": {a.size}, \"{label}_decl_tok\": {tot}, \"{label}_kw\": {cls a "kw"}, \
        \"{label}_punct\": {cls a "punct"}, \"{label}_ident\": {cls a "ident"}, \
        \"{label}_lit\": {cls a "lit"}, \"{label}_identc\": {(a.filter (·.1 == "ident")).foldl (fun n p => n + (p.2.splitOn ".").length) 0}, \"{label}_first\": \"{(a[0]?.map (·.2)).getD ""}\""
  let pr ← liftTermElabM (profileOf n)
  let prS := match pr with
    | .error e => s!"\"{label}_prof_err\": \"{e.replace "\"" "'" |>.replace "\n" " "}\""
    | .ok a => s!"\"{label}_prof\": {a.toList}"
  return tokS ++ ", " ++ prS

run_cmd do
  let env ← getEnv
  let ax ← liftTermElabM (getConstInfoInduct ``Axiom)
  logInfo m!"SCHEMAS {strList (ax.ctors.map (·.getString!))}"
  for (script, stmt) in ← BimodalLib.ProofMode.reproofPairs do
    let some info := env.find? stmt | continue
    let used := (info.value?.map (·.getUsedConstants)).getD #[]
    let lib := used.filter fun c =>
      (`FormalSystem.Theorems).isPrefixOf c || (`FormalSystem.ProofSystem.DerivedAxioms).isPrefixOf c
    let banned := lib.filter fun c => BimodalLib.ProofMode.bannedNamespaces.any (·.isPrefixOf c)
    let s ← side "script" script
    let r ← side "ref" stmt
    logInfo m!"ROW \{\"script\": \"{script}\", \"statement\": \"{stmt}\", {s}, {r}, \
      \"ref_lib_cites\": {strList (lib.toList.map toString)}, \
      \"ref_banned_cites\": {strList (banned.toList.map toString)}}"

run_cmd do
  let env ← getEnv
  let paired := (← BimodalLib.ProofMode.reproofPairs).map (·.2)
  for (n, info) in env.constants.toList do
    unless BimodalLib.registryPrefix.isPrefixOf n do continue
    unless info.type.isConstOf ``BimodalLib.TheoremEntry do continue
    let stmt := n.replacePrefix BimodalLib.registryPrefix .anonymous
    let some modIdx := env.getModuleIdxFor? n | continue
    let modName := env.header.moduleNames[modIdx.toNat]!
    let fc ← liftTermElabM do
      let e ← whnf (← mkAppM ``BimodalLib.TheoremEntry.frameClass #[mkConst n])
      return e.getAppFn.constName?.map (·.getString!) |>.getD "?"
    logInfo m!"REG \{\"statement\": \"{stmt}\", \"module\": \"{modName}\", \"frame_class\": \"{fc}\", \
      \"paired\": {if paired.contains stmt then "true" else "false"}}"

end ScorecardProbe
