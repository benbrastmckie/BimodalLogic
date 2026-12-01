/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import Lean.Elab.Command
import Lean.Meta.Reduce
import FormalSystem.ProofSystem.Derivation
import FormalSystem.PlusLanguage.Derivation
import BimodalLib.Fragment

/-!
# The theorem registry

A theorem is registered by reference: one line, `register_theorem X`, names a closed derivation
`X` declared elsewhere and adds a row for it. The row is a definition of type
`BimodalLib.TheoremEntry`, built from the type of `X` and checked by the kernel. The registry
is the set of constants of that type; nothing is stored in an environment extension.

## Main definitions

* `BimodalLib.TheoremEntry`: a row. Its `proof` field cites the registered declaration at the
  row's statement, so the statement is read from the declaration and cannot be retyped; its
  `profile_eq` field is closed by `rfl`, so the fragment and the modal operator set are
  computed and not asserted.
* `register_theorem X` and `register_theorem X (dual := Y)`: the registration command. The row
  of `X` is the constant `BimodalLib.Registry.X`, with the full name of `X` after the prefix.
* `BimodalLib.PlusTheoremEntry`: the L⁺ row, over `PlusFormula`/`PlusDerivationTree`. Its
  `proof` field takes `substClass.Holds v` as a premise, so the row proves its statement only
  at the assignments its substitution class admits and a restricted law cannot be filed as
  schematic.
* `register_plus_theorem X`, with the optional `(dual := Y)` and `(bounded_by := Z, W)`
  clauses: the L⁺ registration command. The substitution class is inferred from `X`'s own
  `Prop` premises, and an unrecognized premise shape is a command error.

## Frame class

The frame class of a row is read from the binders of the declaration: a derivation stated at
every class is filed at `Base`; one with a hypothesis `C ≤ fc` at `C`; one stated at a fixed
class at that class. Above `Base` this is the class the derivation is stated at. The row proves
derivability there and does not prove failure at a weaker class.
-/

namespace BimodalLib

open Lean Meta Elab Command
open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage

/-- The canonical schema variables: distinct atoms, at which a schematic statement is
instantiated to compute its profile. An instance at distinct atoms contains exactly the
operators of the schema. -/
def schemaVar (i : Nat) : Formula := .atom (Atom.mkFresh "p" i)

/-- A registered theorem. Every field but `dual` is fixed by the registered declaration; the
`proof` and `profile_eq` fields are what the kernel checks. -/
structure TheoremEntry where
  /-- The number of schema variables of the statement. -/
  arity : Nat
  /-- The frame class the derivation is stated at. -/
  frameClass : FrameClass
  /-- The statement, as a function of an assignment to its schema variables. -/
  stmt : (Nat → Formula) → Formula
  /-- The registered derivation, at every frame class above `frameClass` and every assignment.
  Because it holds at every assignment, the statement is schematic in all its variables. -/
  proof : ∀ fc, frameClass ≤ fc → ∀ v, DerivationTree fc [] (stmt v)
  /-- The primitive operators of the statement. -/
  profile : Profile
  /-- The profile is the computed one. -/
  profile_eq : profileF (stmt schemaVar) = profile
  /-- The substitution class of the statement. -/
  substClass : SubstClass := .schematic
  /-- The declaration registered as the dual law in the other polarity, if one is declared. -/
  dual : Option Name := none

/-- The fragment a row is filed in. -/
def TheoremEntry.fragment (e : TheoremEntry) : Fragment := e.profile.fragment

/-- The namespace that holds the rows: the row of `X` is `BimodalLib.Registry.X`. -/
def registryPrefix : Name := `BimodalLib.Registry

/-- The name of the row of a declaration. -/
def rowName (n : Name) : Name := registryPrefix ++ n

/-- A name as an expression built from `Name.anonymous`, `Name.mkStr` and `Name.mkNum` only,
so that `nameOfExpr?` reads it back. -/
def nameToExpr : Name → Expr
  | .anonymous => mkConst ``Name.anonymous
  | .str p s => mkApp2 (mkConst ``Name.mkStr) (nameToExpr p) (mkStrLit s)
  | .num p k => mkApp2 (mkConst ``Name.mkNum) (nameToExpr p) (mkNatLit k)

/-- Reads back a name written by `nameToExpr`. -/
partial def nameOfExpr? (e : Expr) : Option Name :=
  match e.getAppFn.constName?, e.getAppArgs with
  | some ``Name.anonymous, #[] => some .anonymous
  | some ``Name.mkStr, #[p, .lit (.strVal s)] => (nameOfExpr? p).map (.str · s)
  | some ``Name.mkNum, #[p, .lit (.natVal k)] => (nameOfExpr? p).map (.num · k)
  | _, _ => none

/-- Reads a `List Name` written from `nameToExpr` members. -/
partial def nameListOfExpr? (e : Expr) : Option (List Name) :=
  match e.getAppFn.constName?, e.getAppArgs with
  | some ``List.nil, _ => some []
  | some ``List.cons, #[_, a, t] => (· :: ·) <$> nameOfExpr? a <*> nameListOfExpr? t
  | _, _ => none

/-- The frame class a closed derivation is stated at, and whether that class is fixed in the
conclusion (in which case the row lifts the derivation along `C ≤ fc`). Fails if the type is
not that of a derivation. -/
def frameClassOf (n : Name) (type : Expr) : MetaM (Expr × Bool) :=
  forallTelescope type fun xs body => do
    let mut cls : Option Expr := none
    for x in xs do
      let t ← whnfR (← inferType x)
      if t.isAppOfArity ``LE.le 4 then cls := some t.appFn!.appArg!
    let body ← whnfR body
    unless body.isAppOfArity ``DerivationTree 3 do
      throwError "register_theorem: {.ofConstName n} is not a derivation: its type ends in\
        {indentExpr body}"
    let fcE := body.getAppArgs[0]!
    if fcE.isFVar then return (cls.getD (mkConst ``FrameClass.Base), false)
    else return (fcE, true)

/-- Builds the row of the closed derivation `n` from its type. -/
def mkTheoremEntry (n : Name) (dual : Option Name) : MetaM Expr := do
  let ci ← getConstInfo n
  unless ci.levelParams.isEmpty do
    throwError "register_theorem: {.ofConstName n} is universe-polymorphic"
  let (cls, fixed) ← frameClassOf n ci.type
  let entry ← withLocalDeclD `fc (mkConst ``FrameClass) fun fc => do
    withLocalDeclD `h (← mkAppM ``LE.le #[cls, fc]) fun h => do
    withLocalDeclD `v (← mkArrow (mkConst ``Nat) (mkConst ``Formula)) fun v => do
      let mut ty := ci.type
      let mut args : Array Expr := #[]
      let mut k := 0
      repeat
        let .forallE _ d b _ := ty | break
        let d' ← whnfR d
        let a ←
          if d'.isConstOf ``FrameClass then pure fc
          else if d'.isConstOf ``Formula then do
            let a := mkApp v (mkNatLit k)
            k := k + 1
            pure a
          else if d'.isAppOfArity ``LE.le 4 then pure h
          else throwError "register_theorem: {.ofConstName n} is not a closed derivation: it \
            takes a premise of type{indentExpr d}"
        args := args.push a
        ty := b.instantiate1 a
      let concl ← whnfR ty
      let φ := concl.getAppArgs[2]!
      let ctx ← whnf concl.getAppArgs[1]!
      unless ctx.isAppOf ``List.nil do
        throwError "register_theorem: {.ofConstName n} is not a closed derivation: its context \
          is{indentExpr ctx}"
      if φ.containsFVar fc.fvarId! then
        throwError "register_theorem: the statement of {.ofConstName n} depends on the frame \
          class"
      let stmt ← mkLambdaFVars #[v] φ
      let d := mkAppN (mkConst n) args
      let d ← if fixed then mkAppOptM ``DerivationTree.lift #[cls, fc, h, none, none, d]
        else pure d
      let proof ← mkLambdaFVars #[fc, h, v] d
      let atSchema := mkApp stmt (mkConst ``schemaVar)
      let prof ← reduce (← mkAppM ``profileF #[atSchema.headBeta])
      let profEq ← mkExpectedTypeHint (← mkEqRefl prof)
        (← mkEq (← mkAppM ``profileF #[atSchema]) prof)
      let dualE ← match dual with
        | none => mkAppOptM ``Option.none #[mkConst ``Name]
        | some y => mkAppM ``Option.some #[nameToExpr y]
      mkAppM ``TheoremEntry.mk
        #[mkNatLit k, cls, stmt, proof, prof, profEq, mkConst ``SubstClass.schematic, dualE]
  instantiateMVars entry

/-- Adds the row of `n` to the environment, checked by the kernel and compiled, with a
generated docstring. -/
def addTheoremEntry (n : Name) (dual : Option Name) : MetaM Unit := do
  let entry ← mkTheoremEntry n dual
  let declName := rowName n
  if (← getEnv).contains declName then
    throwError "register_theorem: {.ofConstName n} is already registered"
  addAndCompile <| .defnDecl <| mkDefinitionValEx declName [] (mkConst ``TheoremEntry) entry
    .abbrev .safe [declName]
  addDocStringCore declName
    s!"The registry row of `{n}`: its statement, frame class and operator profile, read from \
      the type of the declaration."

/-- `register_theorem X` adds the registry row of the closed derivation `X`, as the constant
`BimodalLib.Registry.X` of type `BimodalLib.TheoremEntry`. The row is built from the type of
`X`: nothing is retyped. `register_theorem X (dual := Y)` also records `Y` as the law in the
other polarity. The command fails if `X` is not a closed derivation: a derivation from the
empty context whose only premises are formulas, a frame class, and at most a hypothesis
`C ≤ fc`. -/
syntax (name := registerTheorem)
  "register_theorem " ident (" (" &"dual" " := " ident ")")? : command

/-- Elaborates `register_theorem`. -/
@[command_elab registerTheorem] def elabRegisterTheorem : CommandElab := fun stx => do
  match stx with
  | `(register_theorem $x:ident $[(dual := $y?:ident)]?) => liftTermElabM do
    let n ← realizeGlobalConstNoOverloadWithInfo x
    let dual ← y?.mapM fun y => realizeGlobalConstNoOverloadWithInfo y
    addTheoremEntry n dual
  | _ => throwUnsupportedSyntax

/-! ## The L⁺ row

`TheoremEntry` is `Formula`-only by type, so no statement naming `⊡` can be one of its rows.
Its `proof` field is also quantified over *every* assignment, which makes every row of it
schematic by construction: the obstruction to a restricted law is the quantifier, not the
formula type. `PlusTheoremEntry` fixes both at once. It is stated over
`PlusFormula`/`PlusDerivationTree`, and its `proof` field takes `substClass.Holds v` as a
premise, so the derivation is demanded only at the assignments the row's own substitution
class admits.

The consequence is that misfiling is a type error rather than a mislabelling: a `⊡` law
restricted to state-local formulas and filed as `schematic` gets no `Holds` premise to consume
and does not typecheck. -/

/-- A registered theorem of the extended language. Every field but `dual` and `boundedBy` is
fixed by the registered declaration; the `proof` and `profile_eq` fields are what the kernel
checks.

The `proof` field differs from `TheoremEntry.proof` in taking the substitution class's own
demand on the assignment as a premise. A row whose `substClass` is `.schematic` gets `True`
there and so proves its statement at every assignment, exactly as an L row does; a row at
`.atoms`, `.stateLocal` or `.pure` proves it only where the class admits. -/
structure PlusTheoremEntry where
  /-- The number of schema variables of the statement. -/
  arity : Nat
  /-- The frame class the derivation is stated at. -/
  frameClass : FrameClass
  /-- The statement, as a function of an assignment to its schema variables. -/
  stmt : (Nat → PlusFormula) → PlusFormula
  /-- The substitution class of the statement: which assignments the row proves it at. -/
  substClass : SubstClass
  /-- The registered derivation, at every frame class above `frameClass` and every assignment
  the substitution class admits. -/
  proof : ∀ fc, frameClass ≤ fc → ∀ v, substClass.Holds v → PlusDerivationTree fc [] (stmt v)
  /-- The primitive operators of the statement. -/
  profile : Profile
  /-- The profile is the computed one. -/
  profile_eq : profileP (stmt plusVar) = profile
  /-- The declaration registered as the dual law in the other polarity, if one is declared. -/
  dual : Option Name := none
  /-- The countermodel rows that bound this law: a list, because one law can be bounded from
  more than one side. `cmAllFutureStab` and `cmStabAllFuturePast` both bound GS, one by its
  converse and one by dropping its side condition. -/
  boundedBy : List Name := []

/-- The fragment an L⁺ row is filed in. -/
def PlusTheoremEntry.fragment (e : PlusTheoremEntry) : Fragment := e.profile.fragment

/-- The substitution-class information collected from a declaration's `Prop`-typed binders:
the variable positions restricted to atoms, to state-local formulas, to pure-future formulas
and to pure-past formulas. -/
structure SubstScan where
  /-- Positions restricted to atoms. -/
  atoms : Array Nat := #[]
  /-- Positions restricted to state-local formulas. -/
  stateLocal : Array Nat := #[]
  /-- Positions restricted to pure-future formulas. -/
  future : Array Nat := #[]
  /-- Positions restricted to pure-past formulas. -/
  past : Array Nat := #[]
  deriving Inhabited

/-- Which variable position a `Prop`-typed binder restricts, and how. `v` is the assignment
variable the formula binders were abstracted into and `k` the number of them seen so far, so
the argument is matched against the `k` expressions `v 0, …, v (k-1)` this builder itself
constructed rather than parsed back out of a numeral. Returns `none` for a binder whose shape
names no recognized restriction, which the caller refuses. -/
def substPremiseKind? (v : Expr) (k : Nat) (d : Expr) : MetaM (Option (Name × Nat)) := do
  let d ← whnfR d
  let some f := d.getAppFn.constName? | return none
  unless d.getAppNumArgs == 1 do return none
  let arg := d.appArg!
  let mut pos : Option Nat := none
  for j in [0:k] do
    if ← isDefEq arg (mkApp v (mkNatLit j)) then
      pos := some j
      break
  let some i := pos | return none
  if f == ``FormalSystem.PlusLanguage.PlusFormula.StateLocal then return some (`stateLocal, i)
  if f == ``IsPlusAtom then return some (`atoms, i)
  if f == ``FormalSystem.PlusLanguage.PlusFormula.IsPureFuture then return some (`future, i)
  if f == ``FormalSystem.PlusLanguage.PlusFormula.IsPurePast then return some (`past, i)
  return none

/-- The substitution class a scan determines. A scan that names restrictions from two
different families has no `SubstClass` value, and is refused rather than widened to the
weakest of them. -/
def SubstScan.toSubstClass (n : Name) (s : SubstScan) : MetaM Expr := do
  let families :=
    (if s.atoms.isEmpty then 0 else 1) + (if s.stateLocal.isEmpty then 0 else 1) +
      (if s.future.isEmpty && s.past.isEmpty then 0 else 1)
  if families == 0 then return mkConst ``SubstClass.schematic
  if families > 1 then
    throwError "register_plus_theorem: the premises of {.ofConstName n} restrict variables \
      from more than one substitution family (atoms, state-local, pure); no `SubstClass` \
      value expresses that, and filing the law under the weakest of them would overstate it"
  let mkList (a : Array Nat) : MetaM Expr := do
    let mut e ← mkAppOptM ``List.nil #[mkConst ``Nat]
    for i in a.reverse do e ← mkAppM ``List.cons #[mkNatLit i, e]
    return e
  if !s.atoms.isEmpty then return ← mkAppM ``SubstClass.atoms #[← mkList s.atoms]
  if !s.stateLocal.isEmpty then return ← mkAppM ``SubstClass.stateLocal #[← mkList s.stateLocal]
  mkAppM ``SubstClass.pure #[← mkList s.future, ← mkList s.past]

/-- The frame class an L⁺ closed derivation is stated at, and whether that class is fixed in
the conclusion. Mirrors `frameClassOf` over `PlusDerivationTree`. -/
def plusFrameClassOf (n : Name) (type : Expr) : MetaM (Expr × Bool) :=
  forallTelescope type fun xs body => do
    let mut cls : Option Expr := none
    for x in xs do
      let t ← whnfR (← inferType x)
      if t.isAppOfArity ``LE.le 4 then cls := some t.appFn!.appArg!
    let body ← whnfR body
    unless body.isAppOfArity ``FormalSystem.PlusLanguage.PlusDerivationTree 3 do
      throwError "register_plus_theorem: {.ofConstName n} is not an L⁺ derivation: its type \
        ends in{indentExpr body}"
    let fcE := body.getAppArgs[0]!
    if fcE.isFVar then return (cls.getD (mkConst ``FrameClass.Base), false)
    else return (fcE, true)

/-- Scans the binders of `n` for the substitution restrictions its `Prop`-typed premises name,
and returns the arity and the scan. A `Prop` premise of an unrecognized shape is refused: the
command does not guess, and does not fall back on `schematic`. -/
def scanSubstPremises (n : Name) (type : Expr) : MetaM (Nat × SubstScan) := do
  withLocalDeclD `v (← mkArrow (mkConst ``Nat) (mkConst ``FormalSystem.PlusLanguage.PlusFormula))
      fun v => do
    withLocalDeclD `fc (mkConst ``FrameClass) fun fc => do
      let mut ty := type
      let mut scan : SubstScan := {}
      let mut k := 0
      repeat
        let .forallE _ d b _ := ty | break
        let d' ← whnfR d
        let a ←
          if d'.isConstOf ``FrameClass then pure fc
          else if d'.isConstOf ``FormalSystem.PlusLanguage.PlusFormula then do
            let a := mkApp v (mkNatLit k)
            k := k + 1
            pure a
          else if d'.isAppOfArity ``LE.le 4 then mkSorry d' true
          else if (← isProp d') then
            match ← substPremiseKind? v k d' with
            | some (`atoms, i) => scan := { scan with atoms := scan.atoms.push i }
            | some (`stateLocal, i) =>
                scan := { scan with stateLocal := scan.stateLocal.push i }
            | some (`future, i) => scan := { scan with future := scan.future.push i }
            | some (`past, i) => scan := { scan with past := scan.past.push i }
            | _ => throwError "register_plus_theorem: {.ofConstName n} takes a `Prop` premise \
                whose shape names no substitution restriction this command recognizes:\
                {indentExpr d}\n\nThe recognized shapes are `(v i).StateLocal`, \
                `BimodalLib.IsPlusAtom (v i)`, `FormalSystem.PlusLanguage.IsPureFuture (v i)` \
                and `FormalSystem.PlusLanguage.IsPurePast (v i)`. Extend the classifier rather \
                than filing the law as schematic."
            mkSorry d' true
          else throwError "register_plus_theorem: {.ofConstName n} is not a closed derivation: \
            it takes a premise of type{indentExpr d}"
        ty := b.instantiate1 a
      return (k, scan)

/-- Applies the `Holds` hypothesis `hs` at the variable position `i` of the `field`-th
component of the substitution class's demand, producing the restriction premise the registered
declaration takes. The membership side goal is read off the applied type rather than
constructed, so this does not depend on how `∀ i ∈ l, _` desugars. -/
def applyHolds (hs : Expr) (field : Option Nat) (i : Nat) : MetaM Expr := do
  let base ← match field with
    | none => pure hs
    | some 0 => mkAppM ``And.left #[hs]
    | some _ => mkAppM ``And.right #[hs]
  let app := mkApp base (mkNatLit i)
  let .forallE _ memTy _ _ := ← whnf (← inferType app)
    | throwError "register_plus_theorem: the substitution class's demand does not apply at a \
        variable position"
  return mkApp app (← mkDecideProof memTy)

/-- Builds the L⁺ row of the closed derivation `n` from its type, inferring the substitution
class from the declaration's own `Prop` premises. -/
def mkPlusTheoremEntry (n : Name) (dual : Option Name) (boundedBy : List Name) :
    MetaM Expr := do
  let ci ← getConstInfo n
  unless ci.levelParams.isEmpty do
    throwError "register_plus_theorem: {.ofConstName n} is universe-polymorphic"
  let (cls, fixed) ← plusFrameClassOf n ci.type
  let (_, scan) ← scanSubstPremises n ci.type
  let substClass ← scan.toSubstClass n
  let plusFormula := mkConst ``FormalSystem.PlusLanguage.PlusFormula
  let entry ← withLocalDeclD `fc (mkConst ``FrameClass) fun fc => do
    withLocalDeclD `h (← mkAppM ``LE.le #[cls, fc]) fun h => do
    withLocalDeclD `v (← mkArrow (mkConst ``Nat) plusFormula) fun v => do
    withLocalDeclD `hs (← mkAppM ``SubstClass.Holds #[substClass, v]) fun hs => do
      let mut ty := ci.type
      let mut args : Array Expr := #[]
      let mut k := 0
      repeat
        let .forallE _ d b _ := ty | break
        let d' ← whnfR d
        let a ←
          if d'.isConstOf ``FrameClass then pure fc
          else if d'.isConstOf ``FormalSystem.PlusLanguage.PlusFormula then do
            let a := mkApp v (mkNatLit k)
            k := k + 1
            pure a
          else if d'.isAppOfArity ``LE.le 4 then pure h
          else if (← isProp d') then
            let some (fam, i) ← substPremiseKind? v k d'
              | throwError "register_plus_theorem: unrecognized `Prop` premise{indentExpr d}"
            let field : Option Nat :=
              if fam == `future then some 0 else if fam == `past then some 1 else none
            applyHolds hs field i
          else throwError "register_plus_theorem: {.ofConstName n} is not a closed derivation: \
            it takes a premise of type{indentExpr d}"
        args := args.push a
        ty := b.instantiate1 a
      let concl ← whnfR ty
      let φ := concl.getAppArgs[2]!
      let ctx ← whnf concl.getAppArgs[1]!
      unless ctx.isAppOf ``List.nil do
        throwError "register_plus_theorem: {.ofConstName n} is not a closed derivation: its \
          context is{indentExpr ctx}"
      if φ.containsFVar fc.fvarId! then
        throwError "register_plus_theorem: the statement of {.ofConstName n} depends on the \
          frame class"
      let stmt ← mkLambdaFVars #[v] φ
      let d := mkAppN (mkConst n) args
      let d ← if fixed then
          mkAppM ``FormalSystem.PlusLanguage.PlusDerivationTree.lift #[h, d]
        else pure d
      let proof ← mkLambdaFVars #[fc, h, v, hs] d
      let atSchema := mkApp stmt (mkConst ``plusVar)
      let prof ← reduce (← mkAppM ``profileP #[atSchema.headBeta])
      let profEq ← mkExpectedTypeHint (← mkEqRefl prof)
        (← mkEq (← mkAppM ``profileP #[atSchema]) prof)
      let dualE ← match dual with
        | none => mkAppOptM ``Option.none #[mkConst ``Name]
        | some y => mkAppM ``Option.some #[nameToExpr y]
      let mut boundedE ← mkAppOptM ``List.nil #[mkConst ``Name]
      for y in boundedBy.reverse do
        boundedE ← mkAppM ``List.cons #[nameToExpr y, boundedE]
      mkAppM ``PlusTheoremEntry.mk
        #[mkNatLit k, cls, stmt, substClass, proof, prof, profEq, dualE, boundedE]
  instantiateMVars entry

/-- The substitution class of a row, as text, for the generated docstring. -/
def substClassText (e : Expr) : MetaM String := do
  let e ← whnf e
  match e.getAppFn.constName? with
  | some ``SubstClass.schematic => return "schematic"
  | some ``SubstClass.atoms => return s!"atoms {← ppExpr e.appArg!}"
  | some ``SubstClass.stateLocal => return s!"stateLocal {← ppExpr e.appArg!}"
  | some ``SubstClass.pure =>
      return s!"pure {← ppExpr e.getAppArgs[0]!} {← ppExpr e.getAppArgs[1]!}"
  | _ => return "unknown"

/-- Adds the L⁺ row of `n` to the environment, checked by the kernel, with a generated
docstring that also names the inferred substitution class.

Code is generated for the row unless the registered declaration is itself `noncomputable`, in
which case the row is added without compilation and tagged `noncomputable` too -- a row whose
`proof` field cites a noncomputable term is itself noncomputable. This is the same route
`BimodalLib/Pairing.lean`'s `addDefn` takes for a `noncomputable reprove`, taken here without
a syntax modifier because the registered declaration's own status already decides it. -/
def addPlusTheoremEntry (n : Name) (dual : Option Name) (boundedBy : List Name) :
    MetaM Unit := do
  let entry ← mkPlusTheoremEntry n dual boundedBy
  let declName := rowName n
  if (← getEnv).contains declName then
    throwError "register_plus_theorem: {.ofConstName n} is already registered"
  let cls ← whnf entry
  let clsText ← if cls.isAppOfArity ``PlusTheoremEntry.mk 9 then
      substClassText cls.getAppArgs[3]! else pure "unknown"
  let decl : Declaration := .defnDecl <|
    mkDefinitionValEx declName [] (mkConst ``PlusTheoremEntry) entry .abbrev .safe [declName]
  if isNoncomputable (← getEnv) n then
    addDecl decl
    modifyEnv (addNoncomputable · declName)
  else
    addAndCompile decl
  addDocStringCore declName
    s!"The L⁺ registry row of `{n}`: its statement, frame class, operator profile and \
      substitution class, read from the type of the declaration. Substitution class: \
      `{clsText}`."

/-- `register_plus_theorem X` adds the L⁺ registry row of the closed `PlusDerivationTree`-valued
declaration `X`, as the constant `BimodalLib.Registry.X` of type
`BimodalLib.PlusTheoremEntry`. The row is built from the type of `X`: nothing is retyped, and
the substitution class is INFERRED from `X`'s own `Prop`-typed premises -- `(v i).StateLocal`
gives `.stateLocal [i]`, `BimodalLib.IsPlusAtom (v i)` gives `.atoms [i]`,
`FormalSystem.PlusLanguage.IsPureFuture (v i)` and `IsPurePast (v j)` give `.pure`, and no
`Prop` premise at all gives `.schematic`. A `Prop` premise of any other shape is a command
error rather than a silent `schematic` filing.

`register_plus_theorem X (dual := Y)` records `Y` as the law in the other polarity.
`register_plus_theorem X (bounded_by := Z, W)` records the countermodel rows that bound `X`. -/
syntax (name := registerPlusTheorem)
  "register_plus_theorem " ident (atomic(" (" &"dual" " := " ident ")"))?
    (atomic(" (" &"bounded_by" " := " ident,+ ")"))? : command

/-- Elaborates `register_plus_theorem`. -/
@[command_elab registerPlusTheorem] def elabRegisterPlusTheorem : CommandElab := fun stx => do
  match stx with
  | `(register_plus_theorem $x:ident $[(dual := $y?:ident)]? $[(bounded_by := $z?,*)]?) =>
    liftTermElabM do
      let n ← realizeGlobalConstNoOverloadWithInfo x
      let dual ← y?.mapM fun y => realizeGlobalConstNoOverloadWithInfo y
      let bounded ← match z? with
        | none => pure []
        | some zs => zs.getElems.toList.mapM fun z =>
            realizeGlobalConstNoOverloadWithInfo z
      addPlusTheoremEntry n dual bounded
  | _ => throwUnsupportedSyntax

end BimodalLib
