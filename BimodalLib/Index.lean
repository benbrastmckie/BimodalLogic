/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Conjecture
import BimodalLib.Conservativity.Table
import BimodalLib.Countermodel
import BimodalLib.Pairing
import BimodalLib.ProofFragment
import BimodalLib.Registry.Complete

/-!
# The library index

`library_index` renders, in Markdown, every theorem row, pairing row, conservativity edge,
conjecture and countermodel in the environment: theorems by fragment and frame class, second
proofs by statement, conservativity edges with their verdict, the theorems whose reference proof
leaves the cell of their statement, conjectures with their status and note, countermodels by
grade and by fragment and frame class, and, for each pair of dual operators, the rows that state
a law for the universal operator and declare no dual.

The index is a report. It reads the kernel-checked rows and adds nothing to them: the fragment
and frame class it prints are those of the rows, and the statement it prints is the type of
the registered declaration.

## Which row types it renders

Both theorem row types: `BimodalLib.TheoremEntry` over the base language and
`BimodalLib.PlusTheoremEntry` over the extended one. The two are rendered into one set of
per-fragment tables with the language stated per row, because `⊡` belongs to the Modal family
and a `⊡` law is filed in `ModalBoolean` exactly as a `□` law is. An L⁺ row also carries its
substitution class -- inferred by `register_plus_theorem` from the declaration's own premises,
never asserted -- and the countermodel rows that bound it. Every L row prints `schematic`,
which is what `TheoremEntry.proof`'s quantifier over all assignments makes it.

The pairing section counts both pairing row types -- `ReproofEntry` and `PlusReproofEntry` --
and states the language per row, for the same reason the theorem tables do: `reprove` serves
either language under one prefix, so a count keyed on one row type would silently drop the
other half of a sweep. The conservativity, proof-fragment, conjecture and countermodel sections
are unchanged; countermodels are driven by `CountermodelEntry` rows, which this module's
theorem branch does not touch.

## The polarity census

`BimodalLib.polarityF` records which operators of each dual pair occur in a formula, by
pattern over the primitives: `◇` is recognized as `¬□¬`, `G` as `¬F¬`, and so on, with the
most specific pattern taken first, so that the `G` and `H` inside an `always` are not counted
again. No mechanical test decides whether one law is the dual of another, so the listing of
laws with no dual rests on declared links: a row is listed when its statement has the
universal operator of a pair and its `dual` field is empty.
-/

namespace BimodalLib

open Lean Meta Elab Command
open FormalSystem.Syntax FormalSystem.ProofSystem

/-- Which operators of each dual pair occur in a formula. -/
structure Polarity where
  /-- `□` occurs outside a `◇`. -/
  box : Bool := false
  /-- `◇` occurs. -/
  diamond : Bool := false
  /-- `G` occurs outside an `F`, an `always` and a `sometimes`. -/
  allFuture : Bool := false
  /-- `F` occurs. -/
  someFuture : Bool := false
  /-- `H` occurs outside a `P`, an `always` and a `sometimes`. -/
  allPast : Bool := false
  /-- `P` occurs. -/
  somePast : Bool := false
  /-- `always` occurs outside a `sometimes`. -/
  always : Bool := false
  /-- `sometimes` occurs. -/
  sometimes : Bool := false
  /-- `⊡` occurs outside a `⟐`. Only an L⁺ row can carry this. -/
  stab : Bool := false
  /-- `⟐` occurs. Only an L⁺ row can carry this. -/
  dstab : Bool := false
  deriving DecidableEq, Repr, Inhabited

/-- The census of a formula built from two parts. -/
def Polarity.join (a b : Polarity) : Polarity :=
  ⟨a.box || b.box, a.diamond || b.diamond, a.allFuture || b.allFuture,
    a.someFuture || b.someFuture, a.allPast || b.allPast, a.somePast || b.somePast,
    a.always || b.always, a.sometimes || b.sometimes, a.stab || b.stab, a.dstab || b.dstab⟩

/-- Reads `¬φ`. -/
def asNeg? : Formula → Option Formula
  | .imp φ .bot => some φ
  | _ => none

/-- Reads `φ ∧ ψ`, which is `¬(φ → ¬ψ)`. -/
def asAnd? (χ : Formula) : Option (Formula × Formula) := do
  let .imp φ nψ ← asNeg? χ | none
  let ψ ← asNeg? nψ
  pure (φ, ψ)

/-- Reads `◇φ`, which is `¬□¬φ`. -/
def asDiamond? (χ : Formula) : Option Formula := do
  let .box nφ ← asNeg? χ | none
  asNeg? nφ

/-- Reads `Gφ`, which is `¬F¬φ`. -/
def asAllFuture? (χ : Formula) : Option Formula := do
  let .untl (.imp .bot .bot) nφ ← asNeg? χ | none
  asNeg? nφ

/-- Reads `Hφ`, which is `¬P¬φ`. -/
def asAllPast? (χ : Formula) : Option Formula := do
  let .snce (.imp .bot .bot) nφ ← asNeg? χ | none
  asNeg? nφ

/-- Reads `always φ`, which is `Hφ ∧ (φ ∧ Gφ)`. -/
def asAlways? (χ : Formula) : Option Formula := do
  let (h, rest) ← asAnd? χ
  let (φ, g) ← asAnd? rest
  let φh ← asAllPast? h
  let φg ← asAllFuture? g
  if φh = φ ∧ φg = φ then some φ else none

/-- Reads `sometimes φ`, which is `¬ always ¬φ`. -/
def asSometimes? (χ : Formula) : Option Formula := do
  let nφ ← asAlways? (← asNeg? χ)
  asNeg? nφ

/-- The polarity census of a formula, by pattern over the primitives, most specific pattern
first. -/
partial def polarityF (χ : Formula) : Polarity :=
  if let some φ := asSometimes? χ then { polarityF φ with sometimes := true }
  else if let some φ := asAlways? χ then { polarityF φ with always := true }
  else if let some φ := asAllFuture? χ then { polarityF φ with allFuture := true }
  else if let some φ := asAllPast? χ then { polarityF φ with allPast := true }
  else if let some φ := asDiamond? χ then { polarityF φ with diamond := true }
  else match χ with
    | .untl (.imp .bot .bot) φ => { polarityF φ with someFuture := true }
    | .snce (.imp .bot .bot) φ => { polarityF φ with somePast := true }
    | .box φ => { polarityF φ with box := true }
    | .untl φ ψ => (polarityF φ).join (polarityF ψ)
    | .snce φ ψ => (polarityF φ).join (polarityF ψ)
    | .imp φ ψ => (polarityF φ).join (polarityF ψ)
    | .atom _ => {}
    | .bot => {}

/-- A pair of dual operators: a name for each and how to read each off a census. -/
structure DualPair where
  /-- The universal operator, as printed. -/
  universal : String
  /-- The existential operator, as printed. -/
  existential : String
  /-- Whether the universal operator occurs. -/
  hasUniversal : Polarity → Bool
  /-- Whether the existential operator occurs. -/
  hasExistential : Polarity → Bool

/-- The dual pairs of both languages. The pair of `⊡` and `⟐` belongs to the extended
language, so only an L⁺ row can carry it; it is listed last and unconditionally, on the same
footing as the others, so a `⊡` law with no declared dual is reported exactly as a `□` law
with none is. -/
def dualPairs : List DualPair :=
  [⟨"□", "◇", (·.box), (·.diamond)⟩,
   ⟨"G", "F", (·.allFuture), (·.someFuture)⟩,
   ⟨"H", "P", (·.allPast), (·.somePast)⟩,
   ⟨"always", "sometimes", (·.always), (·.sometimes)⟩,
   ⟨"⊡", "⟐", (·.stab), (·.dstab)⟩]

/-- A formula from an expression in constructor normal form, whose schema variables are
applications of `v` to a numeral. -/
partial def reifyFormula? (v : Expr) (e : Expr) : Option Formula :=
  match e.getAppFn.constName?, e.getAppArgs with
  | some ``Formula.bot, #[] => some .bot
  | some ``Formula.atom, #[_] => some (.atom (Atom.mkFresh "a" 0))
  | some ``Formula.imp, #[a, b] => .imp <$> reifyFormula? v a <*> reifyFormula? v b
  | some ``Formula.box, #[a] => .box <$> reifyFormula? v a
  | some ``Formula.untl, #[a, b] => .untl <$> reifyFormula? v a <*> reifyFormula? v b
  | some ``Formula.snce, #[a, b] => .snce <$> reifyFormula? v a <*> reifyFormula? v b
  | _, _ =>
    match e with
    | .app f (.lit (.natVal k)) => if f == v then some (.atom (Atom.mkFresh "p" k)) else none
    | _ => none

/-- A formula of the extended language from an expression in constructor normal form, whose
schema variables are applications of `v` to a numeral. -/
partial def reifyPlusFormula? (v : Expr) (e : Expr) :
    Option FormalSystem.PlusLanguage.PlusFormula :=
  match e.getAppFn.constName?, e.getAppArgs with
  | some ``FormalSystem.PlusLanguage.PlusFormula.bot, #[] => some .bot
  | some ``FormalSystem.PlusLanguage.PlusFormula.atom, #[_] =>
      some (.atom (Atom.mkFresh "a" 0))
  | some ``FormalSystem.PlusLanguage.PlusFormula.imp, #[a, b] =>
      .imp <$> reifyPlusFormula? v a <*> reifyPlusFormula? v b
  | some ``FormalSystem.PlusLanguage.PlusFormula.box, #[a] => .box <$> reifyPlusFormula? v a
  | some ``FormalSystem.PlusLanguage.PlusFormula.stab, #[a] => .stab <$> reifyPlusFormula? v a
  | some ``FormalSystem.PlusLanguage.PlusFormula.untl, #[a, b] =>
      .untl <$> reifyPlusFormula? v a <*> reifyPlusFormula? v b
  | some ``FormalSystem.PlusLanguage.PlusFormula.snce, #[a, b] =>
      .snce <$> reifyPlusFormula? v a <*> reifyPlusFormula? v b
  | _, _ =>
    match e with
    | .app f (.lit (.natVal k)) => if f == v then some (.atom (Atom.mkFresh "p" k)) else none
    | _ => none

open FormalSystem.PlusLanguage in
/-- Reads `¬φ` in the extended language. -/
def asPlusNeg? : PlusFormula → Option PlusFormula
  | .imp φ .bot => some φ
  | _ => none

open FormalSystem.PlusLanguage in
/-- Reads `φ ∧ ψ` in the extended language, which is `¬(φ → ¬ψ)`. -/
def asPlusAnd? (χ : PlusFormula) : Option (PlusFormula × PlusFormula) := do
  let .imp φ nψ ← asPlusNeg? χ | none
  let ψ ← asPlusNeg? nψ
  pure (φ, ψ)

open FormalSystem.PlusLanguage in
/-- Reads `◇φ`, which is `¬□¬φ`. -/
def asPlusDiamond? (χ : PlusFormula) : Option PlusFormula := do
  let .box nφ ← asPlusNeg? χ | none
  asPlusNeg? nφ

open FormalSystem.PlusLanguage in
/-- Reads `⟐φ`, which is `¬⊡¬φ`. -/
def asPlusDstab? (χ : PlusFormula) : Option PlusFormula := do
  let .stab nφ ← asPlusNeg? χ | none
  asPlusNeg? nφ

open FormalSystem.PlusLanguage in
/-- Reads `Gφ`, which is `¬F¬φ`. -/
def asPlusAllFuture? (χ : PlusFormula) : Option PlusFormula := do
  let .untl (.imp .bot .bot) nφ ← asPlusNeg? χ | none
  asPlusNeg? nφ

open FormalSystem.PlusLanguage in
/-- Reads `Hφ`, which is `¬P¬φ`. -/
def asPlusAllPast? (χ : PlusFormula) : Option PlusFormula := do
  let .snce (.imp .bot .bot) nφ ← asPlusNeg? χ | none
  asPlusNeg? nφ

open FormalSystem.PlusLanguage in
/-- Reads `always φ`, which is `Hφ ∧ (φ ∧ Gφ)`. -/
def asPlusAlways? (χ : PlusFormula) : Option PlusFormula := do
  let (h, rest) ← asPlusAnd? χ
  let (φ, g) ← asPlusAnd? rest
  let φh ← asPlusAllPast? h
  let φg ← asPlusAllFuture? g
  if φh = φ ∧ φg = φ then some φ else none

open FormalSystem.PlusLanguage in
/-- Reads `sometimes φ`, which is `¬ always ¬φ`. -/
def asPlusSometimes? (χ : PlusFormula) : Option PlusFormula := do
  let nφ ← asPlusAlways? (← asPlusNeg? χ)
  asPlusNeg? nφ

open FormalSystem.PlusLanguage in
/-- The polarity census of a formula of the extended language, by pattern over the primitives,
most specific pattern first, exactly as `polarityF` does for the base language, with the
`⊡`/`⟐` pair added. -/
partial def polarityP (χ : PlusFormula) : Polarity :=
  if let some φ := asPlusSometimes? χ then { polarityP φ with sometimes := true }
  else if let some φ := asPlusAlways? χ then { polarityP φ with always := true }
  else if let some φ := asPlusAllFuture? χ then { polarityP φ with allFuture := true }
  else if let some φ := asPlusAllPast? χ then { polarityP φ with allPast := true }
  else if let some φ := asPlusDiamond? χ then { polarityP φ with diamond := true }
  else if let some φ := asPlusDstab? χ then { polarityP φ with dstab := true }
  else match χ with
    | .untl (.imp .bot .bot) φ => { polarityP φ with someFuture := true }
    | .snce (.imp .bot .bot) φ => { polarityP φ with somePast := true }
    | .box φ => { polarityP φ with box := true }
    | .stab φ => { polarityP φ with stab := true }
    | .untl φ ψ => (polarityP φ).join (polarityP ψ)
    | .snce φ ψ => (polarityP φ).join (polarityP ψ)
    | .imp φ ψ => (polarityP φ).join (polarityP ψ)
    | .atom _ => {}
    | .bot => {}

/-- What the index prints for one theorem row. -/
structure IndexRow where
  /-- The registered declaration. -/
  decl : Name
  /-- The statement, as the declaration states it. -/
  statement : String
  /-- The fragment of the row. -/
  fragment : Fragment
  /-- The frame class of the row. -/
  frameClass : String
  /-- The profile of the row. -/
  profile : Profile
  /-- The polarity census of the statement. -/
  polarity : Polarity
  /-- The declared dual. -/
  dual : Option Name
  /-- The language the row is stated over: `L` for a `TheoremEntry` row and `L⁺` for a
  `PlusTheoremEntry` one. -/
  language : String := "L"
  /-- The substitution class of the row, as text. Every L row is `schematic` by construction;
  an L⁺ row carries the class inferred from its declaration's own premises. -/
  substClass : String := "schematic"
  /-- The countermodel rows that bound this law, where the row names any. -/
  boundedBy : List Name := []

/-- Reads a Boolean literal. -/
def boolOfExpr? (e : Expr) : Option Bool :=
  if e.isConstOf ``Bool.true then some true
  else if e.isConstOf ``Bool.false then some false
  else none

/-- Reads a profile in constructor normal form. -/
def profileOfExpr? (e : Expr) : Option Profile := do
  guard (e.isAppOfArity ``Profile.mk 3)
  let a := e.getAppArgs
  pure ⟨← boolOfExpr? a[0]!, ← boolOfExpr? a[1]!, ← boolOfExpr? a[2]!⟩

/-- Reads a fragment constant. -/
def fragmentOfExpr? (e : Expr) : Option Fragment :=
  match e.constName? with
  | some ``Fragment.Boolean => some .Boolean
  | some ``Fragment.ModalBoolean => some .ModalBoolean
  | some ``Fragment.TemporalBoolean => some .TemporalBoolean
  | some ``Fragment.ModalTemporalBoolean => some .ModalTemporalBoolean
  | _ => none

/-- Pretty-prints an expression on one line, with the namespaces of the two languages open. -/
def ppOneLine (e : Expr) : MetaM String :=
  let opened : List OpenDecl := [`FormalSystem.Syntax, `FormalSystem.ProofSystem,
    `FormalSystem.PlusLanguage, `FormalSystem.Theorems.ModalS5, `BimodalLib].map (.simple · [])
  withTheReader Core.Context (fun c => { c with openDecls := opened ++ c.openDecls }) do
    return (← ppExpr e).pretty (width := 100000)

/-- The statement of a closed derivation, as its declaration states it. -/
def statementString (n : Name) : MetaM String := do
  forallTelescope (← getConstInfo n).type fun _ body => do
    ppOneLine (← whnfR body).getAppArgs[2]!

/-- The statement of a closed L⁺ derivation, as its declaration states it. The conclusion's
third argument is the formula in either language, so this is `statementString` over a
`PlusDerivationTree`-valued type and is kept separate only to name what it reads. -/
def plusStatementString (n : Name) : MetaM String := statementString n

/-- The index row of a theorem row. -/
def indexRow (n : Name) (ci : ConstantInfo) : MetaM IndexRow := do
  let bad {α} : MetaM α := throwError "the registry row of {n} is not in the expected form"
  let some val := ci.value? | bad
  unless val.isAppOfArity ``TheoremEntry.mk 8 do bad
  let args := val.getAppArgs
  let some profile := profileOfExpr? (← reduce args[4]!) | bad
  let some fc := (← whnf args[1]!).constName? | bad
  let census ← withLocalDeclD `v (← mkArrow (mkConst ``Nat) (mkConst ``Formula)) fun v => do
    let some φ := reifyFormula? v (← reduce (mkApp args[2]! v).headBeta) | bad
    pure (polarityF φ)
  return {
    decl := n, statement := ← statementString n, fragment := profile.fragment,
    frameClass := fc.getString!, profile, polarity := census, dual := rowDual? ci }

/-- The members of a `List Nat` in constructor normal form, as text, in order. A member the
reader cannot read is printed `?` rather than dropped, so a malformed list is visible in the
rendered index instead of silently shortening it. -/
partial def natListMembers (l : Expr) : List String :=
  match l.getAppFn.constName?, l.getAppArgs with
  | some ``List.cons, #[_, a, t] =>
      (match a.nat? with | some k => toString k | none => "?") :: natListMembers t
  | _, _ => []

/-- A `List Nat` in constructor normal form, as the index prints it. -/
def natListString (l : Expr) : String :=
  "[" ++ ", ".intercalate (natListMembers l) ++ "]"

/-- The substitution class of an L⁺ row, as the index prints it. -/
def substClassString (e : Expr) : String :=
  let natList := natListString
  match e.getAppFn.constName?, e.getAppArgs with
  | some ``SubstClass.schematic, _ => "schematic"
  | some ``SubstClass.atoms, #[l] => s!"atoms {natList l}"
  | some ``SubstClass.stateLocal, #[l] => s!"stateLocal {natList l}"
  | some ``SubstClass.pure, #[f, p] => s!"pure {natList f} {natList p}"
  | _, _ => "unknown"

/-- The index row of an L⁺ theorem row. The statement is read from the registered declaration
and the profile, substitution class and `boundedBy` list from the row, exactly as the L branch
reads its own fields: nothing here is asserted. -/
def plusIndexRow (n : Name) (ci : ConstantInfo) : MetaM IndexRow := do
  let bad {α} : MetaM α :=
    throwError "the L⁺ registry row of {n} is not in the expected form"
  let some val := ci.value? | bad
  unless val.isAppOfArity ``PlusTheoremEntry.mk 9 do bad
  let args := val.getAppArgs
  let some profile := profileOfExpr? (← reduce args[5]!) | bad
  let some fc := (← whnf args[1]!).constName? | bad
  let plusFormula := mkConst ``FormalSystem.PlusLanguage.PlusFormula
  let census ← withLocalDeclD `v (← mkArrow (mkConst ``Nat) plusFormula) fun v => do
    let some φ := reifyPlusFormula? v (← reduce (mkApp args[2]! v).headBeta) | bad
    pure (polarityP φ)
  let dual : Option Name := do
    let d := args[7]!
    guard (d.isAppOfArity ``Option.some 2)
    nameOfExpr? d.appArg!
  return {
    decl := n, statement := ← plusStatementString n, fragment := profile.fragment,
    frameClass := fc.getString!, profile, polarity := census, dual,
    language := "L⁺", substClass := substClassString (← whnf args[3]!),
    boundedBy := (nameListOfExpr? args[8]!).getD [] }

/-- A name in backticks. -/
def code (s : String) : String := "`" ++ s ++ "`"

/-- The frame classes, in the order the index lists them. -/
def frameClassOrder : List String := ["Base", "Dense", "ZTime", "RTime"]

/-- The fragments, in the order the index lists them. -/
def fragmentOrder : List Fragment :=
  [.Boolean, .ModalBoolean, .TemporalBoolean, .ModalTemporalBoolean]

/-- The theorem sections of the index. -/
def renderTheorems (rows : Array IndexRow) : String := Id.run do
  let mut out := s!"## Theorems\n\n{rows.size} registered theorems. A frame class other than \
    `Base` is the class the registered derivation is stated at; the row proves derivability \
    there and at every stronger class, and does not prove failure at a weaker one.\n\n"
  out := out ++ "| Fragment | " ++ " | ".intercalate frameClassOrder ++ " | Total |\n"
  out := out ++ "|---|" ++ String.join (frameClassOrder.map fun _ => "---|") ++ "---|\n"
  for fr in fragmentOrder do
    let inFr := rows.filter (·.fragment == fr)
    let cells := frameClassOrder.map fun fc => toString (inFr.filter (·.frameClass == fc)).size
    out := out ++ s!"| {code fr.name} | " ++ " | ".intercalate cells ++ s!" | {inFr.size} |\n"
  for fr in fragmentOrder do
    out := out ++ s!"\n### {fr.name}\n"
    for fc in frameClassOrder do
      let cell := rows.filter fun r => r.fragment == fr && r.frameClass == fc
      if cell.isEmpty then continue
      let label := if fc == "Base" then "Base" else s!"stated at {fc}"
      out := out ++ s!"\n#### {fr.name}, {label} ({cell.size})\n\n"
      -- The three L⁺ columns are rendered only in a cell that holds an L⁺ row. For a cell
      -- of L rows alone they would carry no information -- `L`, `schematic` and no bound in
      -- every line -- and widening every table in the index to say so would move 227 rows to
      -- report nothing. A cell with an L⁺ row in it carries all three for every row of that
      -- cell, so the two languages are compared on one footing where they actually meet.
      let anyPlus := cell.any (·.language != "L")
      if anyPlus then
        out := out ++ "| Declaration | Language | Statement | Modal operators | \
          Substitution class | Declared dual | Bounds |\n"
        out := out ++ "|---|---|---|---|---|---|---|\n"
      else
        out := out ++ "| Declaration | Statement | Modal operators | Declared dual |\n"
        out := out ++ "|---|---|---|---|\n"
      for r in cell do
        let dual := match r.dual with
          | some d => code (toString d)
          | none => ""
        if anyPlus then
          let bounds := ", ".intercalate (r.boundedBy.map fun b => code (toString b))
          out := out ++ s!"| {code (toString r.decl)} | {r.language} | {code r.statement} | \
            {r.profile.opsName} | {code r.substClass} | {dual} | {bounds} |\n"
        else
          out := out ++ s!"| {code (toString r.decl)} | {code r.statement} | \
            {r.profile.opsName} | {dual} |\n"
  return out

/-- The dual-pair section of the index. -/
def renderDuals (rows : Array IndexRow) : String := Id.run do
  let mut out := "## Laws with no declared dual\n\nEach operator is entered in both \
    polarities. For each pair, the rows below state a law for the universal operator and \
    declare no dual with `register_theorem X (dual := Y)`. The operators of a statement are \
    recognized by pattern over the primitives; whether one law is the dual of another is \
    declared, not computed.\n"
  for p in dualPairs do
    let u := rows.filter fun r => p.hasUniversal r.polarity
    let e := rows.filter fun r => p.hasExistential r.polarity
    let both := u.filter fun r => p.hasExistential r.polarity
    let undeclared := u.filter (·.dual.isNone)
    out := out ++ s!"\n### {p.universal} and {p.existential}\n\n"
    out := out ++ s!"{u.size - both.size} rows have {p.universal} only, \
      {e.size - both.size} have {p.existential} only, {both.size} have both. \
      {undeclared.size} of the {u.size} rows with {p.universal} declare no dual.\n\n"
    for r in undeclared do
      out := out ++ s!"- {code (toString r.decl)}: {code r.statement}\n"
  return out

/-- The pairing section of the index. -/
def renderReproofs : MetaM String := do
  let env ← getEnv
  -- Both pairing row types are counted. `reprove` serves either language and emits the
  -- matching row type under one prefix, so a count keyed on `ReproofEntry` alone would report
  -- the L half of the sweep and silently drop the L⁺ half. The two rows hold the registry row
  -- in the same argument position and have the same arity, so one reader serves both.
  let mut pairs : Array (String × String × String) := #[]
  for (n, ci) in env.constants.map₁.toList ++ env.constants.map₂.toList do
    unless reproofPrefix.isPrefixOf n do continue
    let lang ←
      if ci.type.isConstOf ``ReproofEntry then pure "L"
      else if ci.type.isConstOf ``PlusReproofEntry then pure "L⁺"
      else continue
    let some val := ci.value? | continue
    unless val.isAppOfArity ``ReproofEntry.mk 2
        || val.isAppOfArity ``PlusReproofEntry.mk 2 do continue
    let some row := val.getAppArgs[0]!.constName? | continue
    pairs := pairs.push (toString (row.replacePrefix registryPrefix .anonymous),
      toString (n.replacePrefix reproofPrefix .anonymous), lang)
  let sorted := pairs.qsort fun a b => a.1 < b.1 || (a.1 == b.1 && a.2.1 < b.2.1)
  let mut out := s!"## Second proofs\n\n{sorted.size} second proofs paired with a registered \
    statement by `reprove X as Y := t`.\n"
  unless sorted.isEmpty do
    out := out ++ "\n| Registered statement | Second proof | Language |\n|---|---|---|\n"
    for (x, y, lang) in sorted do
      out := out ++ s!"| {code x} | {code y} | {lang} |\n"
  return out

/-- The conservativity-edge section of the index. The status of a row is the constructor of its
verdict, so it reads "proved" or "refuted" only when the row holds a kernel-checked proof of its
statement or of the negation. -/
def renderEdges : MetaM String := do
  let env ← getEnv
  let mut items : Array (Nat × String × Option (String × String)) := #[]
  for (n, ci) in env.constants.map₁.toList ++ env.constants.map₂.toList do
    unless ci.type.isConstOf ``ConservativityEdge do continue
    let c := mkConst n
    let bad {α} (what : String) : MetaM α :=
      throwError "the conservativity edge {n} has no computable {what}"
    let orderE ← whnf (← mkAppM ``ConservativityEdge.order #[c])
    let some order := orderE.rawNatLit? <|> orderE.nat? | bad "order"
    let .lit (.strVal smaller) ← whnf (← mkAppM ``ConservativityEdge.smaller #[c])
      | bad "cell"
    let .lit (.strVal larger) ← whnf (← mkAppM ``ConservativityEdge.larger #[c])
      | bad "cell"
    let .lit (.strVal reference) ← whnf (← mkAppM ``ConservativityEdge.reference #[c])
      | bad "reference"
    let fcE ← whnf (← mkAppM ``ConservativityEdge.frameClass #[c])
    let fc ← if fcE.isAppOfArity ``Option.some 2 then
        pure ((← whnf fcE.appArg!).constName?.map (·.getString!) |>.getD "?")
      else pure "every class"
    let verdict ← whnf (← mkAppM ``ConservativityEdge.verdict #[c])
    let (status, obstruction) ← match verdict.getAppFn.constName? with
      | some ``EdgeVerdict.proved => pure ("proved", none)
      | some ``EdgeVerdict.refuted => pure ("refuted", none)
      | some ``EdgeVerdict.open =>
        let .lit (.strVal text) ← whnf verdict.appArg! | bad "obstruction"
        pure ("open", some (reference, text))
      | _ => bad "verdict"
    items := items.push (order,
      s!"| {smaller} | {larger} | {fc} | {status} | {code reference} |\n", obstruction)
  let sorted := items.qsort (·.1 < ·.1)
  let mut out := s!"## Conservativity edges\n\n{sorted.size} registered edges. An edge claims \
    that the larger cell or system derives nothing new about the formulas of the smaller cell. \
    A row reads proved when it holds a proof of its statement, refuted when it holds a proof of \
    the negation, and open otherwise; the last column names the theorem, or for an open edge \
    the conjecture that states it.\n\n"
  out := out ++ "| Smaller cell | Larger cell or system | Frame class | Status | Reference |\n"
  out := out ++ "|---|---|---|---|---|\n"
  for (_, row, _) in sorted do
    out := out ++ row
  let opens := sorted.filterMap (·.2.2)
  unless opens.isEmpty do
    out := out ++ "\n### Open edges\n\nWhat stands in the way of each open edge.\n\n"
    for (reference, text) in opens do
      out := out ++ s!"- {code reference}: {text}\n"
  return out

/-- The conjecture section of the index. -/
def renderConjectures : MetaM String := do
  let env ← getEnv
  let mut items : Array (String × String) := #[]
  for (n, ci) in env.constants.map₁.toList ++ env.constants.map₂.toList do
    unless ci.type.isConstOf ``Conjecture do continue
    let c := mkConst n
    let some fr := fragmentOfExpr? (← reduce (← mkAppM ``Conjecture.fragment #[c]))
      | throwError "the conjecture {n} has no computable fragment"
    let some ops := profileOfExpr? (← reduce (← mkAppM ``Conjecture.ops #[c]))
      | throwError "the conjecture {n} has no computable operator set"
    let fcE ← whnf (← mkAppM ``Conjecture.frameClass #[c])
    let fc ← if fcE.isAppOfArity ``Option.some 2 then
        pure ((← whnf fcE.appArg!).constName?.map (·.getString!) |>.getD "?")
      else pure "every class"
    let some status := (← whnf (← mkAppM ``Conjecture.status #[c])).constName?
      | throwError "the conjecture {n} has no computable status"
    let .lit (.strVal note) ← whnf (← mkAppM ``Conjecture.note #[c])
      | throwError "the note of the conjecture {n} is not a string literal"
    let stmt ← ppOneLine (← whnfCore (← whnfR (← mkAppM ``Conjecture.statement #[c])))
    let statusName := match status with
      | ``ConjectureStatus.unsettled => ConjectureStatus.unsettled.name
      | ``ConjectureStatus.heuristicallyRefuted => ConjectureStatus.heuristicallyRefuted.name
      | ``ConjectureStatus.undetermined => ConjectureStatus.undetermined.name
      | ``ConjectureStatus.derived => ConjectureStatus.derived.name
      | _ => ConjectureStatus.refuted.name
    items := items.push (toString n,
      s!"### {code (toString n)}\n\n- Fragment: {code fr.name}; modal operators: \
        {ops.opsName}; frame class: {fc}\n- Status: {statusName}\n- Statement: \
        {code stmt}\n- Note: {note}\n")
  let sorted := items.qsort (·.1 < ·.1)
  let mut out := s!"## Conjectures\n\n{sorted.size} registered conjectures. A conjecture is a \
    statement with no proof; none is a result.\n"
  for (_, s) in sorted do
    out := out ++ "\n" ++ s
  return out

/-! ## The countermodel section

The entry type is generic over `PointTruth`, and `evalExpr` is monomorphic, so the walk below
takes an explicit branch over `CountermodelEntry Formula` and `CountermodelEntry PlusFormula`.
That per-language branching is the accepted price of one entry type rather than two, and it is
confined to this meta-code: no statement in the library is affected by it. The style follows
`renderConjectures` — environment walk, `mkAppM` projections, `ppOneLine` — rather than
`rowStatement?`'s `unsafe evalExpr`.
-/

/-- A `Name` from an expression built from the constructors of `Name`, which is the shape
`` `Foo `` elaborates to. `nameOfExpr?` of `BimodalLib/Registry.lean` reads the `mkStr`/`mkNum`
aliases instead, so both forms are covered between them. -/
partial def nameFromExpr? (e : Expr) : Option Name :=
  match e.getAppFn.constName?, e.getAppArgs with
  | some ``Name.anonymous, #[] => some .anonymous
  | some ``Name.str, #[p, .lit (.strVal s)] => (nameFromExpr? p).map (.str · s)
  | some ``Name.num, #[p, .lit (.natVal k)] => (nameFromExpr? p).map (.num · k)
  | _, _ => nameOfExpr? e

/-- Reads a grade constant. -/
def gradeOfExpr? (e : Expr) : Option Grade :=
  match e.constName? with
  | some ``Grade.semantic => some .semantic
  | some ``Grade.certificate => some .certificate
  | some ``Grade.gatedTableau => some .gatedTableau
  | _ => none

/-- Reads an `Option String` in constructor normal form. -/
def optStringOfExpr? (e : Expr) : Option (Option String) :=
  if e.isAppOfArity ``Option.some 2 then
    match e.appArg! with
    | .lit (.strVal s) => some (some s)
    | _ => none
  else if e.isAppOfArity ``Option.none 1 then some none
  else none

/-- What the index prints for one countermodel row. -/
structure CountermodelRow where
  /-- The constant that holds the row. -/
  decl : Name
  /-- The language the row is stated in, as printed. -/
  language : String
  /-- The refuted inference, as the row states it. -/
  statement : String
  /-- The fragment the row is filed in. -/
  fragment : Fragment
  /-- The frame class the row's model lives at. -/
  frameClass : String
  /-- The operator profile of the row. -/
  profile : Profile
  /-- What stands behind the refutation. -/
  grade : Grade
  /-- The declaration of the model the refutation uses, where the proof names one. -/
  model : Option String
  /-- The declaration this refutation bounds, where it bounds one. -/
  nearMiss : Option Name
  /-- What the row shows and what it does not. -/
  note : String

/-- The countermodel row held by the constant `n`, whose type is `CountermodelEntry L` for the
language `lang`. -/
def countermodelRow (n : Name) (lang : String) : MetaM CountermodelRow := do
  let c := mkConst n
  let bad {α} (what : String) : MetaM α :=
    throwError "the countermodel row {n} has no computable {what}"
  let some profile := profileOfExpr? (← reduce (← mkAppM ``CountermodelEntry.profile #[c]))
    | bad "profile"
  let some grade := gradeOfExpr? (← whnf (← mkAppM ``CountermodelEntry.grade #[c]))
    | bad "grade"
  let some fc := (← whnf (← mkAppM ``CountermodelEntry.frameClass #[c])).constName?
    | bad "frame class"
  let some model := optStringOfExpr? (← whnf (← mkAppM ``CountermodelEntry.model #[c]))
    | bad "model field"
  let .lit (.strVal note) ← whnf (← mkAppM ``CountermodelEntry.note #[c]) | bad "note"
  let nmE ← reduce (← mkAppM ``CountermodelEntry.nearMiss #[c])
  let nearMiss ← if nmE.isAppOfArity ``Option.some 2 then
      match nameFromExpr? nmE.appArg! with
      | some nm => pure (some nm)
      | none => bad "near-miss name"
    else pure none
  -- `whnf`, not `reduce`: the head `def` unfolds so the inference is visible, while the
  -- defined tense operators inside it survive. `reduce` would print `G` and `F` as their
  -- Until/Since/negation expansions, which the theorem half does not do either.
  let premises ← whnf (← mkAppM ``CountermodelEntry.premises #[c])
  let conclusion ← whnf (← mkAppM ``CountermodelEntry.conclusion #[c])
  let conclusionStr ← ppOneLine conclusion
  let statement ← if premises.isAppOfArity ``List.nil 1 then pure s!"⊭ {conclusionStr}"
    else pure s!"{← ppOneLine premises} ⊭ {conclusionStr}"
  return {
    decl := n, language := lang, statement := statement, fragment := profile.fragment,
    frameClass := fc.getString!, profile := profile, grade := grade, model := model,
    nearMiss := nearMiss, note := note }

/-- The countermodel rows in the environment: every constant whose type is `CountermodelEntry L`
for one of the two languages, with the language's printed name. -/
def countermodelRows : MetaM (Array CountermodelRow) := do
  let env ← getEnv
  let mut out := #[]
  for (n, ci) in env.constants.map₁.toList ++ env.constants.map₂.toList do
    unless ci.type.isAppOfArity ``CountermodelEntry 3 do continue
    -- The per-language branch. `evalExpr` is monomorphic, so the language is read off the
    -- type's first argument and the two cases are named here rather than abstracted over.
    let lang ← match ci.type.getAppArgs[0]!.constName? with
      | some ``Formula => pure "L"
      | some ``FormalSystem.PlusLanguage.PlusFormula => pure "L⁺"
      | _ => continue
    out := out.push (← countermodelRow n lang)
  return out.qsort (·.decl.toString < ·.decl.toString)

/-- The grades, in the order the index lists them. -/
def gradeOrder : List Grade := [.semantic, .certificate, .gatedTableau]

/-- The countermodel section of the index: the per-grade census, the per-fragment and
per-frame-class breakdown, and one table of rows per cell. -/
def renderCountermodels (rows : Array CountermodelRow) : String := Id.run do
  let mut out := s!"## Countermodels\n\n{rows.size} registered countermodels. A row records a \
    refuted inference, the strongest frame class at which its model lives, and a refutation the \
    kernel checks. A row is filed at its MAXIMAL frame class only: the frame-class order is a \
    tree, so an inference may carry two maximal rows, and the weaker readings are derived by \
    `CountermodelEntry.transferLe` rather than registered. An ungated `invalid` verdict from a \
    decision procedure is never a row; it is a conjecture at `heuristically refuted`.\n\n"
  out := out ++ "### Census by grade\n\n| Grade | What stands behind it | Rows |\n|---|---|---|\n"
  let behind : Grade → String
    | .semantic => "a Lean theorem, by an explicit model"
    | .certificate => "a finite certificate accepted by a proved checker"
    | .gatedTableau => "an open saturated branch passing the gates, with the gate theorem applied"
  for g in gradeOrder do
    let inG := rows.filter (·.grade == g)
    out := out ++ s!"| {code g.name} | {behind g} | {inG.size} |\n"
  out := out ++"\n### Census by fragment and frame class\n\n"
  out := out ++ "| Fragment | " ++ " | ".intercalate frameClassOrder ++ " | Total |\n"
  out := out ++ "|---|" ++ String.join (frameClassOrder.map fun _ => "---|") ++ "---|\n"
  for fr in fragmentOrder do
    let inFr := rows.filter (·.fragment == fr)
    let cells := frameClassOrder.map fun fc => toString (inFr.filter (·.frameClass == fc)).size
    out := out ++ s!"| {code fr.name} | " ++ " | ".intercalate cells ++ s!" | {inFr.size} |\n"
  for fr in fragmentOrder do
    for fc in frameClassOrder do
      let cell := rows.filter fun r => r.fragment == fr && r.frameClass == fc
      if cell.isEmpty then continue
      out := out ++ s!"\n### {fr.name}, maximal at {fc} ({cell.size})\n\n"
      out := out ++ "| Row | Language | Inference | Grade | Model | Bounds |\n"
      out := out ++ "|---|---|---|---|---|---|\n"
      for r in cell do
        let model := match r.model with
          | some m => code m
          | none => ""
        let nm := match r.nearMiss with
          | some d => code (toString d)
          | none => ""
        out := out ++ s!"| {code (toString r.decl)} | {r.language} | {code r.statement} | \
          {r.grade.name} | {model} | {nm} |\n"
  let withNotes := rows.filter (·.note != "")
  unless withNotes.isEmpty do
    out := out ++ "\n### What each row shows\n\n"
    for r in withNotes do
      out := out ++ s!"- {code (toString r.decl)}: {r.note}\n"
  return out

/-- The whole index, as Markdown. -/
def renderIndex : MetaM String := do
  let lRows ← (← registryRows).mapM fun (n, ci) => indexRow n ci
  let pRows ← (← plusRegistryRows).mapM fun (n, ci) => plusIndexRow n ci
  let rows := lRows ++ pRows
  return "# BimodalLib index\n\nGenerated by `scripts/library-index.sh` from the rows of the \
    library; do not edit. Regenerate it with that script after registering a theorem, a \
    second proof, a conservativity edge or a conjecture.\n\n" ++ renderTheorems rows ++ "\n"
    ++ (← renderReproofs)
    ++ "\n" ++ (← renderEdges) ++ "\n" ++ (← renderProofFragments) ++ "\n"
    ++ (← renderConjectures) ++ "\n" ++ renderCountermodels (← countermodelRows) ++ "\n"
    ++ renderDuals rows

/-- `library_index` prints the index of the library, in Markdown, to standard output.
`library_index to "path"` writes it to a file instead. The index covers the theorem rows,
pairing rows, conservativity edges and conjectures of the modules imported where the command
runs. -/
syntax (name := libraryIndex) "library_index" (" to " str)? : command

/-- Elaborates `library_index`. -/
@[command_elab libraryIndex] def elabLibraryIndex : CommandElab := fun stx =>
  match stx with
  | `(library_index $[to $path?:str]?) => do
    let text ← liftTermElabM renderIndex
    match path? with
    | some path => IO.FS.writeFile path.getString text
    | none => IO.println text
  | _ => throwUnsupportedSyntax

end BimodalLib
