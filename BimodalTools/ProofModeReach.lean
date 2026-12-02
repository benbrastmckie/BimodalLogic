/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode
import BimodalTools.JsonParse

/-!
# Proof-mode reach against labelled benchmark rows

An elaboration-time harness that runs the proof mode's leaf closer, `lclose`, on rows of a
labelled formula corpus and reports what it closed. Each row's formula is stated as the native
judgment `DerivationTree fc [] φ` at the row's own frame class, the tactic itself is run on a
fresh goal of that type, and a term it builds counts as **closed** only after the kernel has
accepted it as a definition of that type.

The harness is a command elaborator rather than a compiled executable because the quantity being
measured is the tactic. A compiled driver could only call the functions underneath it, and the
heartbeats and the size of the built term do not exist outside elaboration.

## Commands

* `#proof_mode_reach t` — `t` is a term of type `String` that elaborates to a string literal
  (an inline literal, or `include_str "…"`); its lines are the rows.
* `#proof_mode_reach_file "path"` — reads the rows from a file. A relative path resolves against
  the directory `lake` was invoked from, so run it from the repository root:

  ```bash
  printf 'import BimodalTools.ProofModeReach\n#proof_mode_reach_file "data/bmlogic-bench.jsonl"\n' \
    | lake env lean --stdin
  ```

Both log ONE info message: a JSON record per row, then a summary. This module invokes neither.

## What a row must carry

A row is one JSON object per line with `id`, `label`, `frame_class`, `formula_ast` (the tag
format `BimodalTools.JsonParse.pFormula` reads) and `metrics.modalDepth` /
`metrics.temporalDepth`. No other field is read; in particular a row need not carry a
countermodel. A row that fails to parse, or whose `frame_class` is not a tag this harness maps,
is a thrown error rather than a skipped line, so a change of schema cannot pass as a clean run.

## Label policy

* `valid` — expected to close. A refusal is reported and counted, never an error: the closer's
  reach is the measurement.
* `invalid` — must be refused. A closed `invalid` row is a **hard failure**: the records so far
  are logged and an error naming the row is thrown. Since closed means kernel-accepted, such a
  row would be a checked derivation of a formula the corpus labels invalid.
* any other label — reported and counted, with no expectation either way.

## The per-row record

`id`, `label`, `fragment` (`propositional`, `modal`, `temporal` or `bimodal`, from the two
depths), `modal_depth`, `temporal_depth`, `outcome` (`closed` or `refused`), `arm`
(`propositional` or `builder` for a closed row, read off the built term; `none` otherwise),
`refusal` (`none` for a closed row, else a class from `RefusalClass`), `heartbeats_k`,
`term_size` (`Expr.sizeWithoutSharing` of the built term) and `kernel` (`ok`, `rejected` or
`not_run`).

`set_option proofModeReach.zeroHeartbeats true` reports `heartbeats_k` as 0, which makes the
whole message a function of the rows and the toolchain and so lets `#guard_msgs` pin it.

## Main definitions

* `formulaToExpr` — a `Formula` value as the `Expr` that denotes it
* `runRow` — one row through `lclose`, with the kernel check and the refusal classification
* `summaryLines` — the closure tables by fragment, modal depth and temporal depth
-/

set_option autoImplicit false

open Lean Meta Elab Command Term Tactic
open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTools.ProofModeReach

/-- When true, every record reports 0 heartbeats, so the output is byte-stable across runs. -/
register_option proofModeReach.zeroHeartbeats : Bool := {
  defValue := false
  descr := "Report 0 for heartbeats_k in every proof-mode reach record, so the output is \
byte-stable; set with `set_option proofModeReach.zeroHeartbeats true`."
}

/-! ## Formulas as expressions -/

/-- An `Atom` value as the `Expr` that denotes it. -/
def atomToExpr (a : Atom) : Expr :=
  let idx : Expr := match a.freshIndex with
    | none => mkApp (mkConst ``Option.none [Level.zero]) (mkConst ``Nat)
    | some n => mkApp2 (mkConst ``Option.some [Level.zero]) (mkConst ``Nat) (mkNatLit n)
  mkApp2 (mkConst ``Atom.mk) (mkStrLit a.base) idx

/-- A `Formula` value as the `Expr` that denotes it, constructor for constructor. -/
def formulaToExpr : Formula → Expr
  | .atom a => mkApp (mkConst ``Formula.atom) (atomToExpr a)
  | .bot => mkConst ``Formula.bot
  | .imp a b => mkApp2 (mkConst ``Formula.imp) (formulaToExpr a) (formulaToExpr b)
  | .box a => mkApp (mkConst ``Formula.box) (formulaToExpr a)
  | .untl a b => mkApp2 (mkConst ``Formula.untl) (formulaToExpr a) (formulaToExpr b)
  | .snce a b => mkApp2 (mkConst ``Formula.snce) (formulaToExpr a) (formulaToExpr b)

/-! ## Rows -/

/-- One parsed corpus row: what the harness reads and nothing else. -/
structure Row where
  /-- The row's identifier, quoted in every message about it. -/
  id : String
  /-- The corpus label: `valid`, `invalid`, or anything else (reported with no expectation). -/
  label : String
  /-- The row's frame class, as the `Expr` of a `FrameClass` constructor. -/
  frame : Expr
  /-- The row's formula. -/
  formula : Formula
  /-- `metrics.modalDepth`. -/
  modalDepth : Nat
  /-- `metrics.temporalDepth`. -/
  temporalDepth : Nat

/-- The fragment a pair of depths places a formula in. -/
def fragmentOf (modalDepth temporalDepth : Nat) : String :=
  if modalDepth == 0 && temporalDepth == 0 then "propositional"
  else if temporalDepth == 0 then "modal"
  else if modalDepth == 0 then "temporal"
  else "bimodal"

/-- The row's fragment. -/
def Row.fragment (row : Row) : String := fragmentOf row.modalDepth row.temporalDepth

/-- The `FrameClass` constructor a `frame_class` tag names, or an error for a tag this harness
does not map. Only `Base` is mapped: it is the only class any measured corpus uses, and an
unmapped tag is refused loudly so that a corpus at another class is not silently measured at the
wrong one. -/
def frameOfTag (tag : String) : Except String Expr :=
  if tag == "Base" then .ok (mkConst ``FrameClass.Base)
  else .error s!"unknown frame_class tag {tag.quote}; this harness maps \"Base\" only"

/-- Parse one JSON line into a `Row`. -/
def parseRow (line : String) : Except String Row := do
  let json ← Json.parse line
  let id ← json.getObjValAs? String "id"
  let label ← json.getObjValAs? String "label"
  let frame ← frameOfTag (← json.getObjValAs? String "frame_class")
  let ast ← json.getObjVal? "formula_ast"
  let (formula, _) ← JsonParse.pFormula (JsonParse.mkPState ast.compress)
  let metrics ← json.getObjVal? "metrics"
  let modalDepth ← metrics.getObjValAs? Nat "modalDepth"
  let temporalDepth ← metrics.getObjValAs? Nat "temporalDepth"
  return { id, label, frame, formula, modalDepth, temporalDepth }

/-! ## Running the closer -/

/-- What `lclose` did with one row. -/
structure Outcome where
  /-- Whether the closer built a term the kernel accepted. -/
  closed : Bool
  /-- `propositional` or `builder` for a closed row; `none` otherwise. -/
  arm : String := "none"
  /-- `none` for a closed row; otherwise the refusal class. -/
  refusal : String := "none"
  /-- The head of the message, kept only for the refusal class `other`. -/
  detail : String := ""
  /-- `Expr.sizeWithoutSharing` of the built term; 0 when no term was built. -/
  termSize : Nat := 0
  /-- `ok`, `rejected`, or `not_run` when the closer built no term to check. -/
  kernel : String := "not_run"
  /-- Heartbeats spent on the row, in thousands. -/
  heartbeats : Nat := 0

/-- Whether `needle` occurs in `msg`. -/
private def mentions (msg needle : String) : Bool := (msg.splitOn needle).length > 1

/-- The refusal class of a message thrown while closing a row.

The first three classes are `lclose`'s own three refusals in
`FormalSystem/Automation/ProofMode/Close.lean`, each keyed on a phrase of its message:

* `neither_arm` — the propositional skeleton is not a tautology and the builder declined too
* `leaf_ceiling` — more distinct opaque subformulas than the closer will reify
* `no_closer_for_calculus` — the goal's calculus has no propositional closer

`heartbeat_timeout` and `rec_depth` are runtime aborts, recognized by `runRow` from the
exception itself and not from its text; `kernel_rejected` is assigned by `runRow` when the
closer built a term the kernel refused. Anything else is `other`. -/
def classifyMessage (msg : String) : String :=
  if mentions msg "propositional skeleton is not a tautology" then "neither_arm"
  else if mentions msg "distinct opaque subformulas" then "leaf_ceiling"
  else if mentions msg "lclose closes TM goals only" then "no_closer_for_calculus"
  else "other"

/-- Name under which a built term is offered to the kernel. The declaration never survives:
`kernelRejection?` discards the environment the kernel returns. -/
private def kernelCheckName : Name := `BimodalTools.ProofModeReach.kernelCheckScratch

/-- Offer `value : type` to the kernel as an opaque definition and report its objection, if any.

The kernel is called directly through `Environment.addDeclCore`, and the environment it returns is
dropped. The elaborator's own `addDecl` is NOT used: it may hand the check to a background task,
in which case a rejection is logged later instead of thrown here, and the row would have been
recorded as accepted. -/
def kernelRejection? (type value : Expr) : TermElabM (Option String) := do
  let decl : Declaration := .defnDecl {
    name := kernelCheckName, levelParams := [], type, value,
    hints := .opaque, safety := .safe }
  let opts ← getOptions
  let checked : Except Kernel.Exception Environment := (← getEnv).addDeclCore
    (Core.getMaxHeartbeats opts).toUSize (maxRecDepth.get opts).toUSize decl none
  match checked with
  | .ok _ => return none
  | .error ex => return some (← (ex.toMessageData opts).toString)

/-- Run `lclose` on a fresh goal `DerivationTree fc [] φ` for the row.

The synthetic metavariables are synthesized INSIDE the `Tactic.run` block, which is required and
not a matter of style: the propositional arm elaborates its tautology proof as a postponed
`by decide`, and `Tactic.run` restores the pending list on exit, so a synthesis step outside the
block leaves that proof unassigned.

Each row gets its own heartbeat budget, and a heartbeat or recursion-depth abort is caught and
reported as a refusal class of its own rather than ending the run. -/
def runRow (row : Row) : TermElabM Outcome := do
  let nil := mkApp (mkConst ``List.nil [Level.zero]) (mkConst ``Formula)
  let type := mkApp3 (mkConst ``DerivationTree) row.frame nil (formulaToExpr row.formula)
  let start ← IO.getNumHeartbeats
  let outcome : Outcome ← withCurrHeartbeats <| tryCatchRuntimeEx
    (do
      let goal ← mkFreshExprMVar type
      let remaining ← Tactic.run goal.mvarId! do
        evalTactic (← `(tactic| lclose))
        Term.synthesizeSyntheticMVars (postpone := .no)
      unless remaining.isEmpty do
        throwError "lclose left {remaining.length} goals open"
      let value ← instantiateMVars goal
      if value.hasMVar then
        throwError "the term lclose built has unassigned metavariables"
      let builder := ``FormalSystem.Metalogic.Decidability.buildCompositionalProof
      let propositional := ``FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'
      let arm :=
        if (value.find? (·.isConstOf builder)).isSome then "builder"
        else if (value.find? (·.isConstOf propositional)).isSome then "propositional"
        else "unknown"
      let termSize := value.sizeWithoutSharing
      match ← kernelRejection? type value with
      | none => pure { closed := true, arm, termSize, kernel := "ok" }
      | some msg =>
        pure { closed := false, refusal := "kernel_rejected", termSize, kernel := "rejected",
               detail := (msg.take 160).toString })
    (fun ex => do
      if ex.isMaxHeartbeat then
        pure { closed := false, refusal := "heartbeat_timeout" }
      else if ex.isMaxRecDepth then
        pure { closed := false, refusal := "rec_depth" }
      else
        let msg ← ex.toMessageData.toString
        let refusal := classifyMessage msg
        pure { closed := false, refusal,
               detail := if refusal == "other" then (msg.take 160).toString else "" })
  let finish ← IO.getNumHeartbeats
  return { outcome with heartbeats := (finish - start) / 1000 }

/-! ## Records and summary -/

/-- The row's record, as one compact JSON line. -/
def recordLine (row : Row) (outcome : Outcome) (zeroHeartbeats : Bool) : String :=
  let base : List (String × Json) := [
    ("id", row.id),
    ("label", row.label),
    ("fragment", row.fragment),
    ("modal_depth", row.modalDepth),
    ("temporal_depth", row.temporalDepth),
    ("outcome", if outcome.closed then "closed" else "refused"),
    ("arm", outcome.arm),
    ("refusal", outcome.refusal),
    ("heartbeats_k", if zeroHeartbeats then 0 else outcome.heartbeats),
    ("term_size", outcome.termSize),
    ("kernel", outcome.kernel)]
  let fields :=
    if outcome.detail.isEmpty then base else base ++ [("detail", Json.str outcome.detail)]
  (Json.mkObj fields).compress

/-- Sort rank of a label in the summary: `valid`, then `invalid`, then everything else. -/
private def labelRank (label : String) : Nat :=
  if label == "valid" then 0 else if label == "invalid" then 1 else 2

/-- The closure table along one dimension: one line per (key, label) pair that occurs, giving
the row count, how many closed, the arm split of those, and how many were refused. `key` returns
a sort rank and a display name. -/
def tableLines (dimension : String) (key : Row → Nat × String)
    (results : Array (Row × Outcome)) : Array String := Id.run do
  let mut cells : Array ((Nat × String) × String) := #[]
  for (row, _) in results do
    let cell := (key row, row.label)
    unless cells.contains cell do cells := cells.push cell
  let before (a b : (Nat × String) × String) : Bool :=
    a.1.1 < b.1.1 || (a.1.1 == b.1.1 &&
      (labelRank a.2 < labelRank b.2 || (labelRank a.2 == labelRank b.2 && a.2 < b.2)))
  let mut lines := #[]
  for (k, label) in cells.qsort before do
    let here := results.filter fun (row, _) => key row == k && row.label == label
    let closed := here.filter (·.2.closed)
    let arm (name : String) := (closed.filter (·.2.arm == name)).size
    lines := lines.push <|
      s!"{dimension}={k.2} label={label} rows={here.size} closed={closed.size} " ++
      s!"propositional={arm "propositional"} builder={arm "builder"} " ++
      s!"refused={here.size - closed.size}"
  return lines

/-- Sort rank of a fragment name, in the order the tables print them. -/
private def fragmentRank (fragment : String) : Nat :=
  if fragment == "propositional" then 0 else if fragment == "modal" then 1
  else if fragment == "temporal" then 2 else 3

/-- The lines of the summary: row counts by label, the number of `invalid` rows actually checked
and how many of them closed, the closure tables overall and by fragment, modal depth and temporal
depth, and the refusal classes that fired. -/
def summaryLines (results : Array (Row × Outcome)) : Array String := Id.run do
  let count (p : Row × Outcome → Bool) := (results.filter p).size
  let valid := count (·.1.label == "valid")
  let invalid := count (·.1.label == "invalid")
  let invalidClosed := count fun r => r.1.label == "invalid" && r.2.closed
  let mut lines := #[
    s!"summary rows={results.size} valid={valid} invalid={invalid} " ++
      s!"other={results.size - valid - invalid}",
    s!"summary invalid_checked={invalid} invalid_closed={invalidClosed}"]
  lines := lines ++ tableLines "all" (fun _ => (0, "rows")) results
  lines := lines ++ tableLines "fragment" (fun row => (fragmentRank row.fragment, row.fragment))
    results
  lines := lines ++ tableLines "modal_depth" (fun row => (row.modalDepth, toString row.modalDepth))
    results
  lines := lines ++ tableLines "temporal_depth"
    (fun row => (row.temporalDepth, toString row.temporalDepth)) results
  let mut classes : Array (String × String) := #[]
  for (row, outcome) in results do
    let cell := (outcome.refusal, row.label)
    unless outcome.closed || classes.contains cell do classes := classes.push cell
  let before (a b : String × String) : Bool :=
    a.1 < b.1 || (a.1 == b.1 &&
      (labelRank a.2 < labelRank b.2 || (labelRank a.2 == labelRank b.2 && a.2 < b.2)))
  for (refusal, label) in classes.qsort before do
    let n := count fun r => !r.2.closed && r.2.refusal == refusal && r.1.label == label
    lines := lines.push s!"refusal={refusal} label={label} rows={n}"
  return lines

/-! ## The commands -/

/-- Run the closer over the given lines and log the records and the summary as one message.

Blank lines are skipped. A line that does not parse, a row at an unmapped frame class, and a
closed `invalid` row each throw; the records gathered before the throw are logged first, so the
row that caused it is the last record shown. -/
def runLines (lines : Array String) : CommandElabM Unit := do
  let zeroHeartbeats := proofModeReach.zeroHeartbeats.get (← getOptions)
  let mut records : Array String := #[]
  let mut results : Array (Row × Outcome) := #[]
  let mut lineNo : Nat := 0
  for line in lines do
    lineNo := lineNo + 1
    if line.trimAscii.isEmpty then continue
    let row ← match parseRow line with
      | .ok row => pure row
      | .error err =>
        unless records.isEmpty do logInfo ("\n".intercalate records.toList)
        throwError "proof-mode reach: line {lineNo} is not a usable row: {err}"
    let outcome ← liftTermElabM (runRow row)
    records := records.push (recordLine row outcome zeroHeartbeats)
    results := results.push (row, outcome)
    if row.label == "invalid" && outcome.closed then
      logInfo ("\n".intercalate records.toList)
      throwError "proof-mode reach: HARD FAILURE: row {row.id} is labelled invalid, and lclose \
        closed it with a kernel-accepted derivation ({outcome.arm} arm)"
  logInfo ("\n".intercalate (records ++ summaryLines results).toList)

/-- `#proof_mode_reach t` runs the proof mode's leaf closer on the corpus rows that are the
lines of the string `t`, which must elaborate to a string literal — an inline literal or
`include_str "…"`. It logs one record per row and a closure summary, and throws on a closed
`invalid` row. -/
syntax (name := proofModeReachCmd) "#proof_mode_reach " term : command

/-- `#proof_mode_reach_file "path"` is `#proof_mode_reach` on the lines of a file. A relative
path resolves against the directory `lake` was invoked from. -/
syntax (name := proofModeReachFileCmd) "#proof_mode_reach_file " str : command

@[command_elab proofModeReachCmd, inherit_doc proofModeReachCmd]
def elabProofModeReach : CommandElab
  | `(#proof_mode_reach $t:term) => do
    let value ← liftTermElabM do
      let e ← Term.elabTermEnsuringType t (mkConst ``String)
      Term.synthesizeSyntheticMVarsNoPostponing
      instantiateMVars e
    match value with
    | .lit (.strVal text) => runLines (text.splitOn "\n").toArray
    | _ => throwError "#proof_mode_reach expects a term that elaborates to a string literal, \
        such as `include_str \"…\"`"
  | _ => throwUnsupportedSyntax

@[command_elab proofModeReachFileCmd, inherit_doc proofModeReachFileCmd]
def elabProofModeReachFile : CommandElab
  | `(#proof_mode_reach_file $path:str) => do
    runLines (← IO.FS.lines path.getString)
  | _ => throwUnsupportedSyntax

end BimodalTools.ProofModeReach
