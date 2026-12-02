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

/-! ## Reporting -/

/-- The fixed closing line of every hit report. The grade and the row are what vary; that a hit
is reported against the leaf and discharges nothing does not. -/
def diagnosticDisclaimer : String :=
  "A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and \
    assigns no proof term to the goal."

/-- The fixed explanation of a lookup miss on a leaf with a non-empty object context.

`BimodalLib.lookupCountermodel?` matches the premise list positionally, as one folded formula,
and every row landed today carries an empty premise list. A leaf with a non-empty context
therefore cannot hit — which is a fact about the registered corpus, and not the claim that the
library has nothing of the leaf's shape. -/
def premiseMatchingNote : String :=
  "The lookup matches premises positionally, as one folded inference, and every registered row \
    carries an empty premise list; a leaf with a non-empty object context therefore cannot hit \
    today, whatever the library holds."

/-- The report of a lookup hit: the row, the inference it refutes, where its model lives, what
stands behind it, and the closing disclaimer. -/
def hitReport (decl : Name) (language inference frameClass grade : String)
    (model : Option String) (note : String) : MessageData :=
  let modelLine := match model with
    | some m => m!"\nmodel: {m}"
    | none => m!""
  let noteLine := if note == "" then m!"" else m!"\nwhat the row shows: {note}"
  m!"lcountermodel: the countermodel library refutes this leaf, up to a renaming of its atoms.\n\
    row: {decl}\n\
    language: {language}\n\
    refuted inference: {inference}\n\
    frame class: {frameClass}\n\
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
    match lookupCountermodel? (rows.map (·.2)) premises conclusion with
    | some entry =>
      -- `lookupCountermodel?` is `List.find?` on this very predicate over the same list in the
      -- same order, so re-running it on the named list recovers the row the lookup matched.
      let decl := (rows.find? fun r =>
        inferenceSameUpToRenaming premises conclusion r.2.premises r.2.conclusion).map (·.1)
      logInfo (hitReport (decl.getD `unknown) "L" inference
        (frameClassLabel entry.frameClass) entry.grade.name entry.model entry.note)
    | none =>
      let folded := inferenceAsFormula premises conclusion
      let tableau ← match (← frameClassValue? judgment) with
        | some fc => pure (tableauVerdict folded fc)
        | none => pure "The goal's frame class does not reduce to one of the four classes, so the \
            tableau arm cannot be run on this leaf: the tableau is decided per class."
      logInfo m!"lcountermodel: no registered countermodel refutes this leaf, up to a renaming of \
        its atoms. {rows.length} base-language row(s) were compared.\n\
        leaf: {inference}\n\
        {premiseMatchingNote}\n\
        {tableau}"
  | .plus premises conclusion =>
    let inference := if premises.isEmpty then s!"⊭ {conclusionStr}"
      else s!"{contextStr} ⊭ {conclusionStr}"
    let rows ← registeredCountermodelsP
    match lookupCountermodelP? (rows.map (·.2)) premises conclusion with
    | some entry =>
      let decl := (rows.find? fun r =>
        inferenceSameUpToRenamingP premises conclusion r.2.premises r.2.conclusion).map (·.1)
      logInfo (hitReport (decl.getD `unknown) "L⁺" inference
        (frameClassLabel entry.frameClass) entry.grade.name entry.model entry.note)
    | none =>
      logInfo m!"lcountermodel: no registered countermodel refutes this leaf, up to a renaming of \
        its atoms. {rows.length} extended-language row(s) were compared.\n\
        leaf: {inference}\n\
        {premiseMatchingNote}\n\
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
