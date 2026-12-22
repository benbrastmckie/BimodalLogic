/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Meta
import BimodalLib.Countermodel.Gates
import BimodalLib.Countermodel.Lookup

/-!
# Diagnosing a proof-mode leaf no closer proves

`lcountermodel` reads an unclosed proof-mode leaf off the goal and answers it with a
countermodel, under a fixed precedence: the countermodel half of this library first, by its own
lookup, and the in-repository tableau after that, at a stated grade.

## This tactic never closes a goal and assigns nothing

Every arm of `lcountermodel` reports with `logInfo` and returns with the goal untouched. No
metavariable is assigned, no proof term is built, and no `DerivationTree` constructor is
applied. A countermodel is a diagnostic: it can say why a branch stayed open, and it cannot say
that the goal is false. Running the tactic twice, or running it and then closing the leaf by
hand, both behave exactly as if it had not run.

## A row is a hit only where its frame class reaches the goal's

A row's `refutation` is `¬ GenericConsequenceIn frameClass premises conclusion`: the inference
fails over the frames of the class the row is filed at. That bounds derivability at that class
and at every class below it in the `FrameClass` order — a weaker class admits every frame the
row's class does — and at no other. `BimodalLib.Countermodels.TemporalBoolean.ZTime.cmDensity`
refutes `GGp → Gp` at `ZTime`, and the same formula is an axiom at `Dense`. So a row whose
inference has the leaf's shape is reported as a hit only when `BimodalLib.refutationReaches`
holds of the goal's class and the row's; a row of the right shape filed out of reach is named in
the miss report, with the comparison that failed, and the tableau arm then runs as on any miss.

A goal whose frame class is schematic is a hit against any row of its shape, and the report says
that the row refutes one instance of the schema rather than the goal at a class.

## Compiled evaluation is admitted here, and only because nothing is proved

The leaf is lifted from the goal's own expressions to `Formula` / `PlusFormula` **values** with
`evalExpr`, and the lookup that consumes them is ordinary compiled Lean. The proof mode's
refusal of compiled evaluation (`docs/user-guide/proof-mode/closing.md`) is a rule about what may
stand in for a derivation; a diagnostic that assigns no proof term puts nothing in the trust
base, so the rule is not in play. The same reasoning is what admits `BimodalLib/Subsumption.lean`'s
registry scan, whose `evalExpr`-under-`try` shape this module reuses.

## The two verdicts the tableau arm can return, and the difference between them

On a lookup miss the folded leaf goes to `buildTableau`, and the gate bundle
`BimodalLib.gatesOK` decides which of two quite different things is reported.

* **`gatesOK = true`** — the open saturated branch passes every hypothesis of
  `not_valid_of_hasOpen_int`, so `BimodalLib.not_genericConsequenceIn_of_gatesOK` applies to it
  and the report is at the `gatedTableau` grade. Nothing is constructed from it: no kernel term,
  no registered row. Bulk admission of gated verdicts is the theorem library's own work.
* **`gatesOK = false`** — the `invalid` verdict is the decision procedure's own and is backed by
  no theorem. It is reported as **explicitly heuristic**, with the failing flags named. At
  `ZTime` this is the expected outcome rather than a defect: `regionLabelCheck` and
  `temporalWitnessCheck` come back `false` on an open branch there even for a trivially invalid
  formula, which is a fact about today's `.ZTime` rules and not a theorem about them.

## The stability modal has no wire format on either side

An L⁺ leaf naming `⊡` that the L⁺ lookup misses receives a stated refusal rather than a verdict,
and the refusal names the gap on both sides: this repository's canonical wire codec encodes
`Formula` and has no `PlusFormula` encoder or decoder, and the ModelChecker's own tag vocabulary
has no `stab` tag to decode into. Adding one is a two-sided change that cannot be landed from
this repository. The one step that does serve such a leaf is the library lookup itself —
`BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox` is the demonstration that it can.

## This module is outside the error-coverage gate's denominator

`scripts/check-proof-mode-error-coverage.sh` enumerates its sites from `SITE_DIRS`, which is
exactly `FormalSystem/Automation/ProofMode` and `FormalSystem/Tactic`. This file is in neither,
so its diagnostics are neither counted by nor creditable to that gate: they are pinned by hand
in `Tests/BimodalLibTest/DiagnoseTest.lean`, and a reworded message here is caught by those pins
alone.

## Main definitions

* `BimodalLib.frameClassLabel`: a frame class as the diagnostic prints it.
* `BimodalLib.ppDiagnosticExpr`: an object-language expression on one line, under the opened
  namespaces the library's own index opens.
* `BimodalLib.registeredCountermodels`, `BimodalLib.registeredCountermodelsP`: the environment
  walk, returning each registered row's declaration paired with the entry **value** the lookup
  consumes.
* `BimodalLib.DiagnosedLeaf`: a leaf lifted to values, in one of the two languages.
* `BimodalLib.leafValue?`: the lift, `none` when the leaf does not reduce to a closed value.
* `BimodalLib.frameClassValue?`: the goal's frame class as a value, `none` when it is schematic.
* `BimodalLib.refutationReaches`: whether a row filed at one class bounds a goal stated at
  another.
* `BimodalLib.reachNote`, `BimodalLib.outOfReachNote`: what a hit says about the two classes when
  they differ, and what a miss says about a row of the leaf's shape filed out of reach.
* `BimodalLib.diagnosticGateFlags`: the nine conjuncts of `BimodalLib.gatesOK`, each under the
  name the tableau bridge's wire format gives it, so a heuristic verdict can say which gate
  failed.
* `BimodalLib.tableauVerdict`: the tableau arm's whole report, as text.
* `BimodalLib.plusTableauNote`: what the tableau arm has to say about an L⁺ leaf, which is that
  it has no arm there — the stability-modal refusal, or the restate-in-TM route.
* `BimodalLib.diagnoseLeaf`: the tactic's whole body, as an `MVarId → MetaM Unit`, so a test can
  exercise it and then check that the goal was left unassigned.

## Tags

countermodel · diagnostic · proof-mode · lookup · tableau · gates · tactic
-/

namespace BimodalLib

open Lean Meta Elab Tactic
open FormalSystem.Syntax FormalSystem.Semantics FormalSystem.ProofSystem
open FormalSystem.PlusLanguage
open FormalSystem.Metalogic.Decidability
open FormalSystem.Metalogic.Decidability.Verified.Bridge
open FormalSystem.Automation.ProofMode

/-! ## Printing -/

/--
A frame class as the diagnostic prints it: the constructor's own name, without its namespace.

`BimodalTools.DatasetGenerator.frameClassName` is the same function, and cannot be reached:
`lakefile.toml` forbids the `BimodalLib -> BimodalTools` edge, which is the same reason
`BimodalLib/Countermodel/Gates.lean` carries its own copy of the gate bundle.
-/
def frameClassLabel : FrameClass → String
  | .Base => "Base"
  | .Dense => "Dense"
  | .ZTime => "ZTime"
  | .RTime => "RTime"

/--
An object-language expression on one line, with the library's own namespaces opened so that the
notation prints rather than the fully qualified constructors.

`BimodalLib.ppOneLine` in `BimodalLib/Index.lean` is the same function, and is deliberately not
imported: `BimodalLib.Index` reaches `BimodalLib.Registry.Complete`, whose registrations collide
with the test library's own fixtures — the collision
`Tests/BimodalLibTest/CountermodelTest.lean`'s header records. A five-line duplicate is the
cheaper of the two costs.
-/
def ppDiagnosticExpr (e : Expr) : MetaM String :=
  let opened : List OpenDecl := [`FormalSystem.Syntax, `FormalSystem.ProofSystem,
    `FormalSystem.PlusLanguage, `BimodalLib].map (.simple · [])
  withTheReader Core.Context (fun c => { c with openDecls := opened ++ c.openDecls }) do
    return (← ppExpr e).pretty (width := 100000)

/-! ## The environment walk -/

/--
Every registered base-language countermodel row in the environment, as its declaration paired
with the entry **value**.

The walk shape is that of `BimodalLib.countermodelRows`: the two constant maps concatenated,
filtered by the entry type at arity 3, with the language read off the type's first argument because
`evalExpr` is monomorphic. What differs is the payload: the index needs printable rows, and the
lookup needs values, so this walk lifts each constant through `evalExpr` under `try` — a row
whose fields do not reduce is skipped rather than fatal, exactly as `BimodalLib.rowStatement?`
skips an unreducible registry row.

The declaration name is carried alongside because a hit must be reported against a row the user
can go and read, and `CountermodelEntry` does not record its own name.
-/
def registeredCountermodels : MetaM (List (Name × CountermodelEntry Formula)) := do
  let env ← getEnv
  let mut out := #[]
  for (n, ci) in env.constants.map₁.toList ++ env.constants.map₂.toList do
    unless ci.type.isAppOfArity ``CountermodelEntry 3 do continue
    unless ci.type.getAppArgs[0]!.constName? == some ``Formula do continue
    try
      out := out.push (n, ← unsafe evalExpr (CountermodelEntry Formula) ci.type (mkConst n))
    catch _ => continue
  return (out.qsort (fun a b => a.1.toString < b.1.toString)).toList

/-- The same walk over the extended language. One branch per language, for the reason
`BimodalLib.countermodelRows` records: `evalExpr` is monomorphic. -/
def registeredCountermodelsP : MetaM (List (Name × CountermodelEntry PlusFormula)) := do
  let env ← getEnv
  let mut out := #[]
  for (n, ci) in env.constants.map₁.toList ++ env.constants.map₂.toList do
    unless ci.type.isAppOfArity ``CountermodelEntry 3 do continue
    unless ci.type.getAppArgs[0]!.constName? == some ``PlusFormula do continue
    try
      out := out.push (n, ← unsafe evalExpr (CountermodelEntry PlusFormula) ci.type (mkConst n))
    catch _ => continue
  return (out.qsort (fun a b => a.1.toString < b.1.toString)).toList

/-! ## Reading the leaf -/

/-- A proof-mode leaf lifted to closed values, in one of the two object languages. -/
inductive DiagnosedLeaf where
  /-- A TM leaf: the object context and the conclusion, as `Formula` values. -/
  | base (premises : List Formula) (conclusion : Formula)
  /-- A TM⁺ leaf: the same, as `PlusFormula` values. -/
  | plus (premises : List PlusFormula) (conclusion : PlusFormula)

/--
The leaf of `judgment`, lifted to closed values, or `none` when it does not reduce to one.

`none` is the schematic case, and it is the common one: a fixture stated over
`variable (A B : Formula)` has free variables where the lift wants constructors, and a tactic
that crashed on it would be unusable in exactly the files the proof mode is tested in. The
caller reports the degradation instead.

Throws only on an object language this module does not know, which is a genuine gap rather than
a degradation: there is no lookup to miss in.
-/
def leafValue? (judgment : Judgment) : MetaM (Option DiagnosedLeaf) := do
  let context ← instantiateMVars judgment.context
  let formula ← instantiateMVars judgment.formula
  match judgment.formulaType.constName? with
  | some ``Formula =>
    try
      let listType := mkApp (mkConst ``List [Level.zero]) (mkConst ``Formula)
      let premises ← unsafe evalExpr (List Formula) listType context
      let conclusion ← unsafe evalExpr Formula (mkConst ``Formula) formula
      return some (.base premises conclusion)
    catch _ => return none
  | some ``PlusFormula =>
    try
      let listType := mkApp (mkConst ``List [Level.zero]) (mkConst ``PlusFormula)
      let premises ← unsafe evalExpr (List PlusFormula) listType context
      let conclusion ← unsafe evalExpr PlusFormula (mkConst ``PlusFormula) formula
      return some (.plus premises conclusion)
    catch _ => return none
  | _ =>
    throwError "lcountermodel knows the object languages Formula and PlusFormula; this goal is \
      a {judgment.formulaType} derivation, which the countermodel library has no rows for"

/--
The frame class the goal is stated at, as a value, or `none` when the goal's frame-class index
does not reduce to one of the four classes.

`none` is the schematic case again: a fixture stated over `variable {fc : FrameClass}` has a free
variable where the tableau wants a class, and the tableau is decided per class. The caller states
that rather than guessing `Base`.
-/
def frameClassValue? (judgment : Judgment) : MetaM (Option FrameClass) := do
  try
    return some (← unsafe evalExpr FrameClass (mkConst ``FrameClass)
      (← instantiateMVars judgment.frame))
  catch _ => return none

/-! ## Reach -/

/--
Whether a refutation filed at `row` bounds a goal stated at `goal`.

A row refutes its inference over the frames of `row`. Soundness carries a derivation at `goal`
to consequence over the frames of `goal`, and those include every frame of `row` exactly when
`goal ≤ row`. So the row obstructs the goal at `row` and at every class below it, and says
nothing at a class above it or incomparable with it.

A schematic goal class (`none`) is reached by every row: the goal is stated at a class variable,
and the row refutes the instance at its own class. `BimodalLib.reachNote` words that case as an
instance, not as a refutation at a class.
-/
def refutationReaches (goal : Option FrameClass) (row : FrameClass) : Bool :=
  match goal with
  | some g => decide (g ≤ row)
  | none => true

/--
The line a hit report adds when the goal's class is not the row's own, or `none` when it is.

Two cases need saying. A goal stated strictly below the row's class is refuted by transfer down
the order, which is `CountermodelEntry.transferLe`. A goal stated at a class variable is refuted
at one instance, and whether that obstructs the goal depends on what its context assumes of the
variable — which this diagnostic does not read.
-/
def reachNote (goal : Option FrameClass) (row : FrameClass) : Option String :=
  match goal with
  | none => some s!"reach: the goal's frame class is schematic. The row refutes the instance at \
      {frameClassLabel row} and at every class below it; it obstructs this goal only if nothing \
      in the goal's context keeps its class away from those."
  | some g =>
    if g == row then none
    else some s!"reach: the goal is stated at {frameClassLabel g}, and \
      {frameClassLabel g} ≤ {frameClassLabel row}: every {frameClassLabel row} frame is a \
      {frameClassLabel g} frame, so the refutation carries down by CountermodelEntry.transferLe."

/--
What a miss report says about the rows that have the leaf's shape and do not reach its class:
one sentence per row, each naming the row, the class it is filed at, and the comparison that
failed. Empty when there is no such row, so an ordinary miss reads exactly as it did.

Naming the row matters more than the miss does. A user who sees only "no registered countermodel"
on `GGp → Gp` at `Dense` learns nothing; one who is told the `ZTime` row exists and why it does
not apply learns that the formula's status depends on the class.
-/
def outOfReachNote (goal : FrameClass) (rows : List (Name × FrameClass)) : String :=
  String.join <| rows.map fun (decl, row) =>
    s!"\nA registered row has this leaf's shape and does not reach its class: {decl} refutes the \
      inference at {frameClassLabel row}, and {frameClassLabel goal} ≤ {frameClassLabel row} \
      does not hold, so the row says nothing about a goal at {frameClassLabel goal}."

/-! ## Reporting -/

/-- The fixed closing line of every hit report. The grade and the row are what vary; that a hit
is reported against the leaf and discharges nothing does not. -/
def diagnosticDisclaimer : String :=
  "A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and \
    assigns no proof term to the goal."

/-- The fixed explanation of a lookup miss on a leaf with a non-empty object context.

`BimodalLib.inferenceSameUpToRenaming` matches the premise list positionally, as one folded formula,
and every row landed today carries an empty premise list. A leaf with a non-empty context
therefore cannot hit — which is a fact about the registered corpus, and not the claim that the
library has nothing of the leaf's shape. -/
def premiseMatchingNote : String :=
  "The lookup matches premises positionally, as one folded inference, and every registered row \
    carries an empty premise list; a leaf with a non-empty object context therefore cannot hit \
    today, whatever the library holds."

/-- The report of a lookup hit: the row, the inference it refutes, the class the row is filed
at and — where that is not the goal's own — how the refutation reaches the goal, where its model
lives, what stands behind it, and the closing disclaimer. -/
def hitReport (decl : Name) (language inference frameClass grade : String)
    (model : Option String) (note : String) (reach : Option String := none) : MessageData :=
  let reachLine := match reach with
    | some r => m!"\n{r}"
    | none => m!""
  let modelLine := match model with
    | some m => m!"\nmodel: {m}"
    | none => m!""
  let noteLine := if note == "" then m!"" else m!"\nwhat the row shows: {note}"
  m!"lcountermodel: the countermodel library refutes this leaf, up to a renaming of its atoms.\n\
    row: {decl}\n\
    language: {language}\n\
    refuted inference: {inference}\n\
    frame class: {frameClass}{reachLine}\n\
    grade: {grade}{modelLine}{noteLine}\n\
    {diagnosticDisclaimer}"

/-! ## The tableau arm -/

/--
The nine conjuncts of `BimodalLib.gatesOK`, each paired with the name the tableau bridge's wire
format gives it, so that a heuristic verdict can name the gate that failed rather than reporting
a bare `false`.

Each conjunct is spelled here exactly as `gatesOK` spells it, `findUnexpanded`'s **default**
`fc := .Base` included: the bundle's conjunction is what the gate bridge consumes, and a flag
list computed at a different `fc` would name a different proposition. `BranchGates` in
`BimodalTools.TableauBridge` reports the last two as one `root_denied` field; they are separate
conjuncts of `gatesOK` and are kept separate here.
-/
def diagnosticGateFlags (φ : Formula) (fc : FrameClass) (b : Branch) (ord : TimeOrdering) :
    List (String × Bool) :=
  [ ("time_order_total", timeOrderTotal b ord)
  , ("box_anchored_check", boxAnchoredCheck b)
  , ("region_label_check", regionLabelCheck b ord)
  , ("temporal_witness_check", temporalWitnessCheck b ord)
  , ("branch_order_valid", branchOrderValid b ord)
  , ("saturated", (findUnexpanded b (timeOrd := ord)).isNone)
  , ("no_closure", (findClosure b fc).isNone)
  , ("root_denied", b.hasNegAt φ Label.initial)
  , ("root_world_known", b.knownWorlds.contains Label.initial.world) ]

/-- The gate flags as one line, `name=value` separated by spaces. -/
def gateFlagLine (flags : List (String × Bool)) : String :=
  String.intercalate " " (flags.map fun (n, v) => s!"{n}={v}")

/-- The names of the gate flags that came back `false`, as one comma-separated list. -/
def failedGateNames (flags : List (String × Bool)) : String :=
  String.intercalate ", " ((flags.filter (fun f => !f.2)).map (·.1))

/-- The standing note on a heuristic verdict at `ZTime`: the bundle is measured `false` there
even on a trivially invalid formula, so a heuristic verdict at that class is the expected
outcome and not a failure of this leaf. -/
def ztimeHeuristicNote : String :=
  "At ZTime the gate bundle is measured false even on a trivially invalid formula — \
    region_label_check and temporal_witness_check come back false on an open branch there — so a \
    heuristic verdict at that class is the expected outcome rather than a failure of this leaf. \
    That is a fact about today's .ZTime rules and not a theorem about them."

/--
The tableau arm's report on the folded leaf `φ` at the frame class `fc`.

The fold is what the arm runs on: `BimodalLib.inferenceAsFormula` turns the leaf's premises and
conclusion into one formula, and the tableau decides that. Four outcomes are distinguished, and
only one of them is a countermodel at a stated grade.
-/
def tableauVerdict (φ : Formula) (fc : FrameClass) : String :=
  match buildTableau φ (soundFuel φ) fc with
  | none =>
    s!"The in-repository tableau did not settle on the folded leaf at {frameClassLabel fc}: it \
      exhausted its fuel, or stayed unsaturated after the post-blocking pass. No countermodel is \
      reported, and no verdict either."
  | some (.allClosed _) =>
    s!"The in-repository tableau CLOSES the folded leaf at {frameClassLabel fc}: every branch \
      closed, so there is no countermodel to report. A leaf the tableau closes is one a leaf \
      closer should be able to prove — try lclose, and read a refusal from it as a gap in the \
      closer rather than as evidence against the leaf."
  | some (.hasOpen b ord _ _) =>
    let flags := diagnosticGateFlags φ fc b ord
    if gatesOK φ fc b ord then
      s!"The in-repository tableau refutes the folded leaf at {frameClassLabel fc}, at the GATED \
        TABLEAU grade: an open saturated branch passing every gate, so \
        not_genericConsequenceIn_of_gatesOK applies to it.\n\
        gates: {gateFlagLine flags}\n\
        No kernel term is constructed from this branch and no row is registered: bulk admission \
        of gated verdicts is the theorem library's own work. {diagnosticDisclaimer}"
    else
      s!"The in-repository tableau reports the folded leaf INVALID at {frameClassLabel fc}, and \
        the verdict is EXPLICITLY HEURISTIC: the gate bundle does not hold on the open branch, so \
        neither not_valid_of_hasOpen_int nor not_validZTime_of_hasOpen_int applies and no grade is \
        claimed.\n\
        gates: {gateFlagLine flags}\n\
        failed gates: {failedGateNames flags}\n\
        {ztimeHeuristicNote}"

/--
What the tableau arm has to say about an L⁺ leaf, which is that it has no arm there.

Two cases, and they are different in kind. A leaf naming `⊡` is **refused**, with the absent
`stab` tag named on both sides of the channel; a `⊡`-free leaf is told the one thing that is
true of it, that the tableau is stated for `Formula` and the leaf can be restated there.
-/
def plusTableauNote (premises : List PlusFormula) (conclusion : PlusFormula) : String :=
  if (inferenceProfile premises conclusion).stab then
    "This leaf names the stability modal ⊡, and the channel has no wire format for it on either \
      side: BimodalTools.CanonicalWire encodes Formula and carries no PlusFormula encoder or \
      decoder, and the ModelChecker's own tag vocabulary has no stab tag to decode into. Adding \
      one is a two-sided change that cannot be landed from this repository, so this is a stated \
      refusal and not an export. The one step that can serve such a leaf is the library lookup \
      above — BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox is the demonstration that it \
      can."
  else
    "The in-repository tableau is stated for Formula and takes no TM⁺ leaf, so there is no \
      tableau arm here. This leaf names no ⊡, so it is in the TM fragment: restate it in TM and \
      lcountermodel will reach the tableau arm on it."

/-! ## The tactic -/

/--
The body of `lcountermodel`: read the leaf off `goal`, look its inference up in the countermodel
half of the library, and, on a miss, run the in-repository tableau on the folded leaf and report
its verdict at a stated grade.

A hit is the first registered row, in declaration-name order, whose inference is the leaf's up to
a renaming of atoms **and** whose frame class reaches the goal's (`BimodalLib.refutationReaches`).
Rows of the leaf's shape that do not reach it are named in the miss report.

Exposed as an `MVarId → MetaM Unit` rather than written inline in the elaborator so that
`Tests/BimodalLibTest/DiagnoseTest.lean` can run it on a metavariable of its own and then assert
that the metavariable is still **unassigned** — which is the one property of this tactic that a
pinned message cannot establish.
-/
def diagnoseLeaf (goal : MVarId) : MetaM Unit := do
  let judgment ← requireJudgment goal
  let some leaf ← leafValue? judgment
    | logInfo m!"lcountermodel: this leaf does not reduce to a closed inference — its context or \
        its conclusion still mentions free variables, so there is nothing to look up. State the \
        leaf at concrete formulas to diagnose it.\n\
        leaf: {← ppDiagnosticExpr judgment.context} ⊢ \
        {← ppDiagnosticExpr judgment.formula}"
  let contextStr ← ppDiagnosticExpr (← instantiateMVars judgment.context)
  let conclusionStr ← ppDiagnosticExpr (← instantiateMVars judgment.formula)
  match leaf with
  | .base premises conclusion =>
    let inference := if premises.isEmpty then s!"⊭ {conclusionStr}"
      else s!"{contextStr} ⊭ {conclusionStr}"
    let rows ← registeredCountermodels
    let goalClass ← frameClassValue? judgment
    let shaped := rows.filter fun r =>
      inferenceSameUpToRenaming premises conclusion r.2.premises r.2.conclusion
    match shaped.find? fun r => refutationReaches goalClass r.2.frameClass with
    | some (decl, entry) =>
      logInfo (hitReport decl "L" inference (frameClassLabel entry.frameClass) entry.grade.name
        entry.model entry.note (reachNote goalClass entry.frameClass))
    | none =>
      let folded := inferenceAsFormula premises conclusion
      -- No row reaches, so every shaped row is out of reach, and `refutationReaches` holds at
      -- `none`: `shaped` is non-empty only where the goal's class reduced.
      let (tableau, outOfReach) := match goalClass with
        | some fc => (tableauVerdict folded fc,
            outOfReachNote fc (shaped.map fun r => (r.1, r.2.frameClass)))
        | none => ("The goal's frame class does not reduce to one of the four classes, so the \
            tableau arm cannot be run on this leaf: the tableau is decided per class.", "")
      logInfo m!"lcountermodel: no registered countermodel refutes this leaf, up to a renaming of \
        its atoms. {rows.length} base-language row(s) were compared.\n\
        leaf: {inference}\n\
        {premiseMatchingNote}{outOfReach}\n\
        {tableau}"
  | .plus premises conclusion =>
    let inference := if premises.isEmpty then s!"⊭ {conclusionStr}"
      else s!"{contextStr} ⊭ {conclusionStr}"
    let rows ← registeredCountermodelsP
    let goalClass ← frameClassValue? judgment
    let shaped := rows.filter fun r =>
      inferenceSameUpToRenamingP premises conclusion r.2.premises r.2.conclusion
    match shaped.find? fun r => refutationReaches goalClass r.2.frameClass with
    | some (decl, entry) =>
      logInfo (hitReport decl "L⁺" inference (frameClassLabel entry.frameClass) entry.grade.name
        entry.model entry.note (reachNote goalClass entry.frameClass))
    | none =>
      let outOfReach := match goalClass with
        | some fc => outOfReachNote fc (shaped.map fun r => (r.1, r.2.frameClass))
        | none => ""
      logInfo m!"lcountermodel: no registered countermodel refutes this leaf, up to a renaming of \
        its atoms. {rows.length} extended-language row(s) were compared.\n\
        leaf: {inference}\n\
        {premiseMatchingNote}{outOfReach}\n\
        {plusTableauNote premises conclusion}"

/-- `lcountermodel` reports a countermodel against the current proof-mode leaf and leaves the
goal open. It assigns nothing: a countermodel is a diagnostic and never closes a goal. -/
syntax (name := lcountermodel) "lcountermodel" : tactic

elab_rules : tactic
  | `(tactic| lcountermodel) => withMainContext do diagnoseLeaf (← getMainGoal)

-- linter.hashCommand: the `#allow_unused_tactic!` below is the sanctioned registration command
-- for `linter.unusedTactic`, which would otherwise report `'lcountermodel' tactic does nothing`
-- on every use and redden the `--wfail` build. It changes no goal BY DESIGN -- that is the whole
-- point of a diagnostic -- so the registration states the design rather than hiding a defect.
-- `FormalSystem/Automation/ProofMode/Display.lean` registers `lstate` the same way and for the
-- same reason.
set_option linter.hashCommand false in
#allow_unused_tactic! BimodalLib.lcountermodel

end BimodalLib
