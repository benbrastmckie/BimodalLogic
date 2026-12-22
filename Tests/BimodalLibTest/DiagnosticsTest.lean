/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import FormalSystem.Automation.ProofMode

/-!
# The diagnostics emitters, in both directions

`#reprove_record` and `#compare_record` have twelve `throwError` paths between them. This file
pins nine of them with their exact message, and says below why the remaining three are not
pinnable rather than leaving them unaccounted for. The count is not a target: it is
`grep -c 'throwError' BimodalLib/Diagnostics/Emit.lean` less its prose occurrences, and a path
added there without a row here is the gap this file exists to prevent.

The pinned paths, in the order they appear below:

1. an unknown declaration name (the single `resolveDeclName` gate),
2. a declaration that holds no value to measure (an `axiom`, an `opaque`, a constructor),
3. a stage string outside the closed list,
4. an outcome string outside the closed list,
5. a failure-class string outside the closed list,
6. a reference-kind string outside the closed list,
7. a failure class supplied against an outcome that admits none,
8. a failure class omitted against an outcome that requires one,
9. a declaration with no declaration range, whose length cannot be derived.

Paths 7 and 8 are the schema's nullability rule — `failure_class` is null exactly on
`closed_by_rules` — enforced at the emitter rather than discovered downstream in a collected
record. Path 9 is the first of the four paths the derived length unit added.

The three unpinned paths, and why:

- **No source file for the declaring module.** Reachable only from an environment whose
  `LEAN_SRC_PATH` omits a module it has the `.olean` for. Constructing that from inside a
  `lake build` would mean unsetting the path the build itself runs under.
- **A declaration range that does not re-parse.** Reachable only if `findDeclarationRanges?`
  and the module's own source disagree, i.e. if the `.olean` is stale against the `.lean`.
  A build that reached this file has already rebuilt both.
- **The length-ratio nullability rule failing.** A defensive assertion, not a reachable
  branch: the ratio and the invariant are computed from the same two inputs in the same
  elaborator, so no caller can make them disagree. It is asserted anyway, because the thing
  it guards is the figure the adequacy verdict rests on, and an invariant with no call site is
  what `CompareRecord.lengthRatioWellFormed` was before this.

A fourth addition is not a `throwError` path at all: `tactic_count`, `distinct_tactics`,
`script_length` and `hand_proof_length` are now derived from syntax rather than supplied, so
the commands no longer take a `tactics` or a `lengths` argument.

Two positive smoke records sit at the top, so that a green run is distinguishable from a run that
emitted nothing at all, and so that the schematic and closed cases are both exercised: a schematic
mirror has no closed instance to evaluate, so its `derivation_size` and `derivation_height` are
null, while a closed mirror reports both. The positive rows pin only the fields that are stable
for a fixed toolchain. Heartbeats and wall-clock milliseconds are deliberately **not** pinned
anywhere: neither is stable across a Lean or Mathlib bump, and a `#guard_msgs` on either would be
a brittle test dressed up as a measurement. The figures live in
`docs/development/proof-mode-cost-baseline.md` instead.
-/

-- Zeroing the two volatile timing fields is what makes a whole record pinnable: everything else
-- in a record is a function of the commit and the toolchain.
set_option diagnostics.zeroTimings true

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalLibTest.DiagnosticsTest

/-! ### Fixtures

Two atoms and two mirrors: one schematic in its formulas, one closed. A hand-built reference
derivation gives `#compare_record` something real to compare against.
-/

/-- A closed atom, so that a closed mirror can be stated. -/
def p : Formula := .atom ⟨"p", none⟩

/-- A second closed atom. -/
def q : Formula := .atom ⟨"q", none⟩

/-- A schematic mirror: abstracting over its formulas, so it has no closed instance. -/
def schematicMP (A B : Formula) : [A.imp B, A] ⊢ B := by
  lstart hAB hA
  lapply hAB
  lexact hA

/-- A closed mirror of the same script, whose derivation measures can be evaluated. -/
def closedMP : [p.imp q, p] ⊢ q := by
  lstart hAB hA
  lapply hAB
  lexact hA

/-- A hand-built reference derivation of the same judgment. -/
def referenceMP : [p.imp q, p] ⊢ q :=
  .modus_ponens [p.imp q, p] p q
    (.assumption [p.imp q, p] (p.imp q) (by simp))
    (.assumption [p.imp q, p] p (by simp))

/-- A reference with no tactic invocation anywhere in it: the zero-denominator case. Its two
membership proofs are terms rather than `by simp`, which is the difference between this and
`referenceMP`. -/
def termOnlyRef : [p.imp q, p] ⊢ q :=
  .modus_ponens [p.imp q, p] p q
    (.assumption [p.imp q, p] (p.imp q) (.head _))
    (.assumption [p.imp q, p] p (.tail _ (.head _)))

/-! ### Positive: one record per implemented stage

The stamp options are unset in a plain `lake build`, so `commit` and `command` read `unstamped`.
That is the point of the sentinel: a record produced without a stamp is identifiable as unstamped
rather than looking like a stamped record whose stamp was lost.
-/

/--
info: {"axioms":["propext"],"command":"unstamped","commit":"unstamped","derivation_height":null,"derivation_size":null,"distinct_tactics":["lstart","lapply","lexact"],"elab_ms":0,"escape_size":0,"failure_class":null,"fragment":"unregistered","frame_class":"Base","heartbeats":0,"outcome":"closed_by_rules","stage":"reprove","statement":"unregistered:BimodalLibTest.DiagnosticsTest.smokeSchematic","tactic_count":3,"term_size":99}
-/
#guard_msgs in
#reprove_record smokeSchematic stage "reprove" outcome "closed_by_rules"
  failure "none" escape 0 in
def smokeSchematic (A B : Formula) : [A.imp B, A] ⊢ B := by
  lstart hAB hA
  lapply hAB
  lexact hA

/--
info: {"built_derivation_size":3,"command":"unstamped","commit":"unstamped","fragment":"unregistered","frame_class":"Base","hand_proof_length":2,"length_ratio":1.5,"proof_fragment":"unregistered","reference_derivation_size":3,"reference_kind":"hand","script_length":3,"stage":"compare","statement":"unregistered:BimodalLibTest.DiagnosticsTest.closedMP","statement_fragment":"unregistered"}
-/
#guard_msgs in
#compare_record closedMP referenceMP kind "hand"

-- A length ratio is not meaningful against an extracted reference, and is recorded null.
/--
info: {"built_derivation_size":3,"command":"unstamped","commit":"unstamped","fragment":"unregistered","frame_class":"Base","hand_proof_length":2,"length_ratio":null,"proof_fragment":"unregistered","reference_derivation_size":3,"reference_kind":"extracted","script_length":3,"stage":"compare","statement":"unregistered:BimodalLibTest.DiagnosticsTest.closedMP","statement_fragment":"unregistered"}
-/
#guard_msgs in
#compare_record closedMP referenceMP kind "extracted"

-- A term-mode reference has no tactic invocation, so its length is 0 in this unit and the ratio
-- is null for the second of the two reasons. The record still says which reason: `reference_kind`
-- is `hand` and `hand_proof_length` is `0`, so the null is a measured loss and not a gap. This is
-- the row a majority count must read through the two lengths rather than through the ratio.
/--
info: {"built_derivation_size":3,"command":"unstamped","commit":"unstamped","fragment":"unregistered","frame_class":"Base","hand_proof_length":0,"length_ratio":null,"proof_fragment":"unregistered","reference_derivation_size":3,"reference_kind":"hand","script_length":3,"stage":"compare","statement":"unregistered:BimodalLibTest.DiagnosticsTest.closedMP","statement_fragment":"unregistered"}
-/
#guard_msgs in
#compare_record closedMP termOnlyRef kind "hand"

/-! ### Negative path 1: an unknown declaration name -/

/-- error: diagnostics: unknown declaration `noSuchDeclaration` -/
#guard_msgs in
#compare_record noSuchDeclaration referenceMP kind "hand"

/-! ### Negative path 2: a declaration that holds no value -/

-- `Nat` is an inductive type, so the constant is in the environment and holds no value. A fixture
-- `axiom` would do as well, but it would also add a row to this repository's own axiom census,
-- which is exactly the kind of drift the audit module next door exists to catch.
/-- error: diagnostics: declaration `Nat` has no value to measure -/
#guard_msgs in
#compare_record Nat referenceMP kind "hand"

/-! ### Negative path 3: a stage outside the closed list -/

/--
error: diagnostics: `bogus_stage` is not a stage; expected one of [enumerate,
 decide,
 extract,
 certify,
 admit,
 reprove,
 compare]
-/
#guard_msgs in
#reprove_record closedMP stage "bogus_stage" outcome "closed_by_rules"
  failure "none" escape 0 in
def unreachedByBadStage : Nat := 1

/-! ### Negative path 4: an outcome outside the closed list -/

/--
error: diagnostics: `bogus_outcome` is not an outcome; expected one of [closed_by_rules,
 closed_with_leaf_automation,
 closed_with_term_escape,
 not_closed]
-/
#guard_msgs in
#reprove_record closedMP stage "reprove" outcome "bogus_outcome"
  failure "none" escape 0 in
def unreachedByBadOutcome : Nat := 1

/-! ### Negative path 5: a failure class outside the closed list -/

/--
error: diagnostics: `bogus_failure` is not a failure class; expected `none` or one of [missing_rule,
 missing_tactic,
 automation_too_weak,
 script_too_awkward,
 too_slow,
 defect_in_mode]
-/
#guard_msgs in
#reprove_record closedMP stage "reprove" outcome "not_closed"
  failure "bogus_failure" escape 0 in
def unreachedByBadFailure : Nat := 1

/-! ### Negative path 6: a reference kind outside the closed list -/

/-- error: diagnostics: `bogus_kind` is not a reference kind; expected one of [hand, extracted] -/
#guard_msgs in
#compare_record closedMP referenceMP kind "bogus_kind"

/-! ### Negative path 7: a failure class against an outcome that admits none -/

/--
error: diagnostics: outcome `closed_by_rules` admits no failure class, but `too_slow` was given
-/
#guard_msgs in
#reprove_record closedMP stage "reprove" outcome "closed_by_rules"
  failure "too_slow" escape 0 in
def unreachedBySurplusFailure : Nat := 1

/-! ### Negative path 8: no failure class against an outcome that requires one -/

/--
error: diagnostics: outcome `not_closed` requires a failure class, but `none` was given
-/
#guard_msgs in
#reprove_record closedMP stage "reprove" outcome "not_closed"
  failure "none" escape 0 in
def unreachedByMissingFailure : Nat := 1

/-! ### Negative path 9: a declaration whose length cannot be derived

A constant added straight to the environment has no declaration range, so there is no source to
re-parse and no length to derive. Zero is the term-mode figure and must not be reachable by a
measurement that failed, so this is an error rather than a zero. -/

run_cmd
  Lean.Elab.Command.liftCoreM <| Lean.addDecl <| .defnDecl
    { name := `BimodalLibTest.DiagnosticsTest.noRangeRef, levelParams := []
      type := Lean.mkConst ``Nat, value := Lean.mkNatLit 1
      hints := .abbrev, safety := .safe
      all := [`BimodalLibTest.DiagnosticsTest.noRangeRef] }

/--
error: diagnostics: no declaration range for noRangeRef; the length unit is derived from source and cannot be measured without it
-/
#guard_msgs in
#compare_record closedMP noRangeRef kind "hand"

/-! ### The reserved stages are reserved, not empty

A record schema whose unimplemented stages carry no field list is a gap rather than a
reservation, so the five reserved stages' key lists are asserted here too: the tableau pipeline
builds against these names.
-/

/-- info: true -/
#guard_msgs in
#eval BimodalLib.Diagnostics.Stage.all.length == 7

/-- info: true -/
#guard_msgs in
#eval (BimodalLib.Diagnostics.Stage.all.filter
  (fun s => BimodalLib.Diagnostics.Stage.isImplemented s)).length == 2

/-- info: true -/
#guard_msgs in
#eval BimodalLib.Diagnostics.Stage.all.all
  (fun s => !(BimodalLib.Diagnostics.Stage.reservedKeys s).isEmpty)

/-- info: true -/
#guard_msgs in
#eval BimodalLib.Diagnostics.Stage.all.all
  (fun s => BimodalLib.Diagnostics.Stage.ofKey? (BimodalLib.Diagnostics.Stage.key s) == some s)

end BimodalLibTest.DiagnosticsTest
