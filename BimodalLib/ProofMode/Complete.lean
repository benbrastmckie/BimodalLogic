/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.ProofMode.Boolean.Base
import BimodalLib.ProofMode.ModalBoolean.Base
import BimodalLib.ProofMode.ModalTemporalBoolean.Perpetuity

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

- the **paired statement** itself, read off the script's own `ReproofEntry` row rather than
  matched by name, so a rename cannot slip past it; and
- every declaration under `FormalSystem.Theorems.Perpetuity`, which is where the statements of
  this gate's largest fragment and the supporting lemmas that restate them both live. Citing a
  lemma that restates the reference is the same evasion as citing the reference.

The second set is deliberately narrower than "every declaration under `FormalSystem.Theorems`".
The proof mode's tactics assemble proved rules of their own, and those rules are free to cite the
derived-theorem library; a ban that wide would reject honest scripts for what their tactics emit
rather than for what their authors wrote. The narrow ban is the one the gate's own corpus needs.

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

/-- The namespace whose declarations a script may not cite: the statements of the Perpetuity
section and the supporting lemmas that restate them. -/
def bannedNamespace : Name := `FormalSystem.Theorems.Perpetuity

/-- The `ReproofEntry` rows in scope, as the script declaration paired with the statement it is
a second proof of. Only imported modules are scanned, exactly as the registry's own completeness
check is. -/
def reproofPairs : CommandElabM (Array (Name × Name)) := do
  let env ← getEnv
  let mut out : Array (Name × Name) := #[]
  for (n, info) in env.constants.toList do
    unless BimodalLib.reproofPrefix.isPrefixOf n do continue
    unless info.type.isConstOf ``BimodalLib.ReproofEntry do continue
    let scriptName := n.replacePrefix BimodalLib.reproofPrefix .anonymous
    let some val := info.value? | continue
    let some entry := val.getAppArgs[0]? | continue
    let .const rowName _ := entry.getAppFn | continue
    unless BimodalLib.registryPrefix.isPrefixOf rowName do continue
    out := out.push (scriptName, rowName.replacePrefix BimodalLib.registryPrefix .anonymous)
  return out.qsort (fun a b => a.1.lt b.1)

/-- The citations a script makes that a second proof may not make: its own paired statement, and
anything under `bannedNamespace`. Empty for an honest script. -/
def reproofCitationViolations (scriptName stmtName : Name) : CommandElabM (Array Name) := do
  let env ← getEnv
  let some info := env.find? scriptName | return #[]
  let some val := info.value? | return #[]
  let used := val.getUsedConstants
  return used.filter fun c => c == stmtName || bannedNamespace.isPrefixOf c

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
assert_no_reference_citation
