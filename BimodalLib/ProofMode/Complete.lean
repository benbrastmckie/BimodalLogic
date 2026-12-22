/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.ProofMode.Boolean.Base
import BimodalLib.ProofMode.Boolean.Linearity
import BimodalLib.ProofMode.ModalBoolean.Base
import BimodalLib.ProofMode.ModalBoolean.Stability
import BimodalLib.ProofMode.ModalTemporalBoolean.Base
import BimodalLib.ProofMode.ModalTemporalBoolean.Perpetuity
import BimodalLib.ProofMode.ModalTemporalBoolean.Stability
import BimodalLib.ProofMode.TemporalBoolean.Base
import BimodalLib.ProofMode.TemporalBoolean.Connect
import BimodalLib.ProofMode.TemporalBoolean.Perpetuity
import BimodalLib.ProofMode.TemporalBoolean.ZTime

/-!
# The proof-mode half, complete

Every proof-mode entry module is imported here, and the build invariant over the whole set runs
here. Importing this module brings every script into scope, which is what the index walk and the
measuring sweep want.

## `assert_no_reference_citation`

A second proof that cites the proof it is measured against is not a second proof, and nothing in
`reprove` prevents it: the command elaborates the script against the registered statement's
**type** and enforces nothing about the proof's provenance, while the reference declaration is
unavoidably in scope. `reprove X as Y := X` therefore compiles with no error and no warning, and
would be recorded as a measurement.

What separates the two cases is the elaborated value's constant set. An honest script's value is
built from derivation constructors, proved rules and the mode's own machinery, and the reference
declaration does not appear in it; a citing script's value is the reference, and it does. So the
check is `Lean.Expr.getUsedConstants` on each script's value, against two banned sets:

- the **paired statement** itself, read off the script's own pairing row -- `ReproofEntry` or
  `PlusReproofEntry`, both of which this module walks -- rather than matched by name, so a
  rename cannot slip past it; and
- every declaration under one of `bannedNamespaces`, the modules holding the statements the gates
  draw from together with the supporting lemmas that restate them. Citing a lemma that restates
  the reference is the same evasion as citing the reference.

The second set is deliberately narrower than "every declaration under `FormalSystem.Theorems`".
The proof mode's tactics assemble proved rules of their own, and those rules are free to cite the
derived-theorem library; a ban that wide would reject honest scripts for what their tactics emit
rather than for what their authors wrote. The narrow ban is the one the gates' own corpus needs,
and the two deliberate omissions from the list are recorded on `bannedNamespaces` itself.

## `report_reference_descent` — and what a green citation check does *not* certify

A green `assert_no_reference_citation` certifies exactly one thing: that the author cited
nothing. It does **not** certify that the derivation is independent of the reference proof,
because it reads **direct** constants only. A script whose tactic emits a proof-mode rule that
itself descends from the registered statement cites nothing and passes, while being a
repackaging of the very derivation it is measured against.

`report_reference_descent` measures that second question — transitively, over each script's whole
constant closure — and **reports** it rather than failing on it. Two tiers come out:

- **independent**: the closure does not reach the paired statement. The script is a second
  derivation, and its length comparison is an adequacy result.
- **ancestor**: the closure does reach it. The script measures how well the mode *packages* a
  derivation the library already has, which is a different and smaller claim.

An ancestor entry is deliberate, not a defect: several linear-time rules have no other registered
home, so a gate that refused them would leave those rules unexercised. That is why this command
logs and never throws — a `throwError` here would make the deliberate half of a selection
unlandable. `assert_reference_descent` is its negative control, in the same shape
`assert_reference_citation` has: a walk that silently stopped descending would report every script
as independent, and a report would read that as reach.

## `assert_reference_citation`

The negative control, and the reason it exists: a check that silently stopped firing — because
a refactor changed where the row's statement is read from, or because `getUsedConstants` stopped
seeing through some new layer — would pass as green, and every script would then be unverified
while the build stayed quiet. So the citing case is asserted to be *rejected*, on a declaration
that deliberately cites, and the positive sweep skips exactly that one declaration by name.

`reproofCitationViolations` is the single predicate both commands call, so the control tests the
check that runs rather than a reimplementation of it.

## Tags

proof-mode · reprove · invariant · no-citation · complete
-/

namespace BimodalLib.ProofMode

open Lean Meta Elab Command

/-- The namespaces whose declarations a script may not cite: the modules holding the statements
both gates draw from, and the supporting lemmas that restate them. Citing a lemma that restates
the reference is the same evasion as citing the reference.

`FormalSystem.Theorems.Propositional` is deliberately **absent**: `lleft` and `lright` emit
`Propositional.orIntroL` / `orIntroR` into a script's own value, so banning that module would
reject every honest disjunction script for what its tactic emitted rather than for what its
author wrote. `FormalSystem.ProofSystem.DerivedAxioms` is absent for the same class of reason —
the paired-statement ban already covers a script whose own registered statement lives there, and
the mode's rules legitimately carry axiom-derived helpers. -/
def bannedNamespaces : List Name :=
  [ `FormalSystem.Theorems.Perpetuity,
    `FormalSystem.Theorems.LinearityDerived,
    `FormalSystem.Theorems.ConnectDerived,
    `FormalSystem.Theorems.TemporalDerived,
    `FormalSystem.Theorems.DiscreteUnfolding,
    `FormalSystem.Theorems.Interaction,
    `FormalSystem.Theorems.DedekindDerived ]

/-- The pairing rows in scope, as the script declaration paired with the statement it is a
second proof of. BOTH row types are walked -- `ReproofEntry` over the base language and
`PlusReproofEntry` over the extended one -- because a script this check cannot see is a script
whose citations are unverified, and the `⊡` scripts are pairing rows of the second type. The two
rows hold the registry row in the same argument position, so the reader below is shared. Only
imported modules are scanned, exactly as the registry's own completeness check is. -/
def reproofPairs : CommandElabM (Array (Name × Name)) := do
  let env ← getEnv
  let mut out : Array (Name × Name) := #[]
  for (n, info) in env.constants.toList do
    unless BimodalLib.reproofPrefix.isPrefixOf n do continue
    unless info.type.isConstOf ``BimodalLib.ReproofEntry
        || info.type.isConstOf ``BimodalLib.PlusReproofEntry do continue
    let scriptName := n.replacePrefix BimodalLib.reproofPrefix .anonymous
    let some val := info.value? | continue
    let some entry := val.getAppArgs[0]? | continue
    let .const rowName _ := entry.getAppFn | continue
    unless BimodalLib.registryPrefix.isPrefixOf rowName do continue
    out := out.push (scriptName, rowName.replacePrefix BimodalLib.registryPrefix .anonymous)
  return out.qsort (fun a b => a.1.lt b.1)

/-- The citations a script makes that a second proof may not make: its own paired statement, and
anything under one of `bannedNamespaces`. Empty for an honest script. -/
def reproofCitationViolations (scriptName stmtName : Name) : CommandElabM (Array Name) := do
  let env ← getEnv
  let some info := env.find? scriptName | return #[]
  let some val := info.value? | return #[]
  let used := val.getUsedConstants
  return used.filter fun c => c == stmtName || bannedNamespaces.any (·.isPrefixOf c)

/-- Fuel for `reachesStatement`'s transitive walk, counted in **frontier pops** rather than in
distinct constants: a constant already visited still costs one pop, so the figure bounds the
total work and not the closure size. 500000 is some two orders of magnitude above the largest
closure measured over this library's scripts, and exhausting it is reported as its own outcome
(`DescentResult.exhausted`) rather than collapsing into `reached := false` — a silent `false`
from an exhausted walk would read as "independent" and so as an adequacy result. -/
def descentFuel : Nat := 500000

/-- What `reachesStatement` found. `exhausted` is the third outcome a boolean cannot carry: the
walk ran out of fuel before settling the question, which is neither "reached" nor "did not
reach". -/
structure DescentResult where
  /-- The paired statement was reached in the script's transitive constant closure. -/
  reached : Bool
  /-- The fuel ran out before the question was settled, so `reached` means nothing. -/
  exhausted : Bool
  /-- Distinct constants visited before the walk stopped. -/
  visited : Nat

/-- The transitive walk itself: pop a constant, and unless it has been seen, expand its own
value's used constants onto the frontier. Structurally recursive on the fuel, so it needs no
`partial` and its termination is the fuel's. -/
def descentLoop (env : Environment) (stmtName : Name) :
    Nat → List Name → NameSet → DescentResult
  | 0, _, visited => { reached := false, exhausted := true, visited := visited.size }
  | _, [], visited => { reached := false, exhausted := false, visited := visited.size }
  | fuel + 1, c :: rest, visited =>
    if c == stmtName then
      { reached := true, exhausted := false, visited := visited.size + 1 }
    else if visited.contains c then
      descentLoop env stmtName fuel rest visited
    else
      let visited := visited.insert c
      let next :=
        match env.find? c with
        | some ci => match ci.value? with
          | some v => v.getUsedConstants.toList
          | none => []
        | none => []
      descentLoop env stmtName fuel (next ++ rest) visited

/--
Whether `scriptName`'s elaborated value **transitively** reaches `stmtName` — the question
`reproofCitationViolations` cannot answer, because that predicate reads direct constants only.

A script is an *ancestor entry* when this is true: the rule its tactic emitted itself descends
from the registered statement the script is a second proof of, so the script is a repackaging of
the reference derivation rather than an independent second proof of it. That is a legitimate and
deliberate thing for an entry to be — several linear-time rules have no other registered home —
which is exactly why this is **reported and never thrown**.
-/
def reachesStatement (scriptName stmtName : Name) : CommandElabM DescentResult := do
  let env ← getEnv
  let some info := env.find? scriptName
    | return { reached := false, exhausted := false, visited := 0 }
  let some val := info.value?
    | return { reached := false, exhausted := false, visited := 0 }
  return descentLoop env stmtName descentFuel val.getUsedConstants.toList {}

/-- The one declaration the positive sweep skips: the negative control below, which cites on
purpose. Named here rather than detected, so the exemption is a line somebody has to write. -/
def negativeControlName : Name :=
  `BimodalLib.ProofMode.NegativeControl.perpetuity1Citing

/--
`assert_no_reference_citation` fails the build when a proof-mode script's elaborated value cites
the statement it is a second proof of, or any declaration under
`FormalSystem.Theorems.Perpetuity`. It logs how many scripts it checked. The negative control is
skipped by name.
-/
syntax (name := assertNoReferenceCitation) "assert_no_reference_citation" : command

/-- Elaborates `assert_no_reference_citation`. -/
@[command_elab assertNoReferenceCitation]
def elabAssertNoReferenceCitation : CommandElab := fun stx =>
  match stx with
  | `(assert_no_reference_citation) => do
    let pairs := (← reproofPairs).filter (·.1 != negativeControlName)
    let mut offenders : Array MessageData := #[]
    for (scriptName, stmtName) in pairs do
      let bad ← reproofCitationViolations scriptName stmtName
      unless bad.isEmpty do
        offenders := offenders.push
          m!"{scriptName}, a second proof of {stmtName}, cites {bad.toList}"
    logInfo m!"checked {pairs.size} proof-mode script(s) for reference citation"
    unless offenders.isEmpty do
      throwError "{offenders.size} proof-mode script(s) cite the proof they are measured \
        against, or a declaration that restates it; a script may use axioms, derivation \
        constructors, proof-mode rules and other scripts only:{indentD (MessageData.joinSep
          offenders.toList Format.line)}"
  | _ => throwUnsupportedSyntax

/--
`assert_reference_citation X` fails the build unless `X` is a second proof that *does* cite, which
is what the negative control needs: a check that stopped firing would otherwise pass as green.
-/
syntax (name := assertReferenceCitation) "assert_reference_citation " ident : command

/-- Elaborates `assert_reference_citation`. -/
@[command_elab assertReferenceCitation]
def elabAssertReferenceCitation : CommandElab := fun stx => do
  let some id := stx.getArgs[1]? | throwUnsupportedSyntax
  let scriptName := id.getId
  let pairs ← reproofPairs
  let some (_, stmtName) := pairs.find? (·.1 == scriptName)
    | throwError "assert_reference_citation: {scriptName} has no pairing row, so there is no \
        statement for it to cite; the negative control must be a `reprove`d declaration"
  let bad ← reproofCitationViolations scriptName stmtName
  if bad.isEmpty then
    throwError "assert_reference_citation: {scriptName} cites nothing banned, so the \
      no-citation check is no longer separating a citing script from an honest one. Either the \
      control stopped citing, or the check stopped looking -- the second is the failure this \
      control exists to catch."
  logInfo m!"negative control fires: {scriptName} cites {bad.toList}"

/--
`report_reference_descent` walks every paired script and logs, one line each, whether its
elaborated value transitively reaches the statement it is a second proof of — the
independent/ancestor partition, computed rather than maintained by hand — followed by a summary
count of ancestors against independents.

It **never** `throwError`s. An ancestor entry is intended: it is the only registered home several
linear-time rules have, and a failing build here would make the deliberate half of a gate's
selection unlandable. The partition is a measurement the report carries, not an invariant the
build enforces.
-/
syntax (name := reportReferenceDescent) "report_reference_descent" : command

/-- Elaborates `report_reference_descent`. -/
@[command_elab reportReferenceDescent]
def elabReportReferenceDescent : CommandElab := fun stx =>
  match stx with
  | `(report_reference_descent) => do
    let pairs := (← reproofPairs).filter (·.1 != negativeControlName)
    let mut ancestors : Nat := 0
    let mut independents : Nat := 0
    let mut exhausted : Nat := 0
    for (scriptName, stmtName) in pairs do
      let r ← reachesStatement scriptName stmtName
      if r.exhausted then
        exhausted := exhausted + 1
        logInfo m!"descent EXHAUSTED {scriptName} -> {stmtName} \
          (fuel {descentFuel} ran out after {r.visited} constant(s); the question is unsettled, \
          and this row is neither independent nor an ancestor until the fuel is raised)"
      else if r.reached then
        ancestors := ancestors + 1
        logInfo m!"descent ancestor    {scriptName} -> {stmtName} \
          (reached in a closure of {r.visited} constant(s))"
      else
        independents := independents + 1
        logInfo m!"descent independent {scriptName} -> {stmtName} \
          (not reached in a closure of {r.visited} constant(s))"
    logInfo m!"reference descent: {ancestors} ancestor(s), {independents} independent(s), \
      {exhausted} exhausted, over {pairs.size} paired script(s)"
  | _ => throwUnsupportedSyntax

/--
`assert_reference_descent X` fails the build unless `X`'s closure **does** reach its paired
statement. It is to `report_reference_descent` what `assert_reference_citation` is to
`assert_no_reference_citation`: a closure computation that silently stopped reaching through some
new layer would otherwise report every script as independent, and the report would read that as
adequacy.
-/
syntax (name := assertReferenceDescent) "assert_reference_descent " ident : command

/-- Elaborates `assert_reference_descent`. -/
@[command_elab assertReferenceDescent]
def elabAssertReferenceDescent : CommandElab := fun stx => do
  let some id := stx.getArgs[1]? | throwUnsupportedSyntax
  let scriptName := id.getId
  let pairs ← reproofPairs
  let some (_, stmtName) := pairs.find? (·.1 == scriptName)
    | throwError "assert_reference_descent: {scriptName} has no pairing row, so there is no \
        statement for its closure to reach"
  let r ← reachesStatement scriptName stmtName
  if r.exhausted then
    throwError "assert_reference_descent: the walk from {scriptName} ran out of fuel \
      ({descentFuel} pops, {r.visited} constant(s) visited) before settling whether it reaches \
      {stmtName}. An unsettled control is not a passing control; raise `descentFuel`."
  unless r.reached do
    throwError "assert_reference_descent: {scriptName} does not reach {stmtName} in a closure \
      of {r.visited} constant(s), so the descent walk is no longer separating an ancestor entry \
      from an independent one. Either this control stopped descending, or the walk stopped \
      seeing through a layer -- the second is the failure this control exists to catch."
  logInfo m!"descent control passes: {scriptName} reaches {stmtName} in a closure of \
    {r.visited} constant(s)"

end BimodalLib.ProofMode

/-! ### The negative control

A second proof of P1 whose proof is the reference declaration itself. It compiles, which is the
whole point: `reprove` enforces the type and not the provenance. The assertion below is that the
no-citation check rejects it. -/

namespace BimodalLib.ProofMode.NegativeControl

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

reprove FormalSystem.Theorems.Perpetuity.perpetuity1 as perpetuity1Citing :=
  FormalSystem.Theorems.Perpetuity.perpetuity1

end BimodalLib.ProofMode.NegativeControl

open BimodalLib.ProofMode in
assert_reference_citation BimodalLib.ProofMode.NegativeControl.perpetuity1Citing

open BimodalLib.ProofMode in
assert_reference_descent BimodalLib.ProofMode.NegativeControl.perpetuity1Citing

-- The second descent control, and the case the invariant exists for. Unlike the control above it
-- cites nothing directly -- `assert_no_reference_citation` passes it -- so it reaches its
-- statement only through the rule `llinearity cases` emitted. A walk that stopped descending
-- through a tactic's emitted rule would report this row as independent, and a report would read
-- that as reach.
open BimodalLib.ProofMode in
assert_reference_descent BimodalLib.ProofMode.TemporalBoolean.pmTempLinearity

open BimodalLib.ProofMode in
assert_no_reference_citation

open BimodalLib.ProofMode in
report_reference_descent
