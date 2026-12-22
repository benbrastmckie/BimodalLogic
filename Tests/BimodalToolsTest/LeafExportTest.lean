/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalTools.LeafExport

/-!
# Tests of the leaf-export round trip

Both halves are pinned here, against a real certificate the ModelChecker's oracle produced.

## The outward half

The bytes `lexport` emits for `p → □p` are pinned exactly. They are not a guess at the oracle's
input format: they are the bytes that were sent to the oracle to obtain the certificate the
inward half below checks, so the pin and the fixture are two ends of one measured round trip.

## The inward half, in both directions

`Tests/fixtures/leaf-export-certificate.jsonl` holds the certificate the oracle returned for that
query, twice: line 1 compact, line 2 under a default `json.dumps`. The compact line is accepted
with `"acceptance":"entailment"` — the stronger of the two documented verdicts, meaning Lean
constructed a `WitnessFamily.Refutes` term rather than merely deciding four conditions. The
spaced line is rejected with the exact message `expected a decimal numeral`.

The verdict is about the target the certificate records, which is `¬¬p → □p` and not the
query's `p → □p`: `checkLeafCertificateLine` takes no leaf, and compares none. The target is
pinned below, so what was certified is asserted here and not inferred from what was sent.

The second and third rows together are what make the compaction requirement a **tested fact**
rather than a documented caveat: a consumer who forgets it gets a message that reads like a
malformed-number bug, and the pin here is what stops that asymmetry from being quietly lost.

## The fixture file is read, not duplicated

`include_str`, for the reason `SentenceCodecTest.lean` records: a test that restated the bytes in
Lean could drift from the committed artifact silently and still pass.

## No oracle is invoked

Nothing here runs Python, opens a socket or needs the companion checkout. The certificate is
stored; the checking is this repository's own.
-/

namespace BimodalToolsTest.LeafExportTest

open FormalSystem.Syntax FormalSystem.ProofSystem
open BimodalTools.LeafExport

/-! ## Fixtures -/

/-- The atom the exported query names. -/
def atomP : Atom := Atom.mkBase "p"

/-- The leaf the round trip was measured on: `p → □p`, which is not derivable. -/
def leafPBoxP : Formula := .imp (.atom atomP) (.box (.atom atomP))

/-- The committed certificate fixture, verbatim. -/
def fixtureFile : String := include_str "../fixtures/leaf-export-certificate.jsonl"

/-- The fixture file's non-empty lines: the compact certificate, then the spaced one. -/
def fixtureLines : List String :=
  (fixtureFile.splitOn "\n").filter (fun l => l != "")

-- Two lines, no more and no fewer. A third would make the row indices below silently wrong.
#guard fixtureLines.length = 2

/-- The compact serialization, which the canonical parser accepts. -/
def compactCertificate : String := fixtureLines[0]!

/-- The same certificate under a default `json.dumps`, which it rejects. -/
def spacedCertificate : String := fixtureLines[1]!

-- The two lines really are two serializations of the same thing and not two certificates: the
-- compact one is what you get by deleting the spaced one's interior `", "` and `": "`
-- separators.
#guard (spacedCertificate.replace ", " ",").replace ": " ":" == compactCertificate

/-! ## Row (a): the outward half emits the bytes the oracle was actually sent -/

-- The folded leaf of an empty context is the conclusion itself.
#guard foldedLeaf [] leafPBoxP = leafPBoxP

-- A leaf with an object context folds right, premises first.
#guard foldedLeaf [.atom atomP] .bot = Formula.imp (.atom atomP) .bot

-- The exact bytes: the oracle's positional `formula_json` argument for `p → □p`.
#guard leafQuery [] leafPBoxP =
  "{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p\"}," ++
    "\"right\":{\"tag\":\"box\",\"child\":{\"tag\":\"atom\",\"name\":\"p\"}}}"

/-! ## Row (b): the inward half accepts the compact certificate

`"acceptance":"entailment"` is the claim that a term was constructed. The `"echo"` field follows
and is not pinned here: it is the whole certificate re-printed, and pinning it would duplicate
the fixture in the assertion.
-/

/-- The target the stored certificate records, byte for byte: no premises, the one conclusion
`((p → ⊥) → ⊥) → □p`, at time `-2`. This is what the accepted verdict below is a countermodel
to. It is not `leafQuery [] leafPBoxP`, the formula that was sent. -/
def certifiedTarget : String :=
  "{\"target\":{\"premises\":[],\"conclusions\":[{\"tag\":\"imp\"," ++
    "\"left\":{\"tag\":\"imp\",\"left\":{\"tag\":\"imp\"," ++
    "\"left\":{\"tag\":\"atom\",\"name\":\"p\"},\"right\":{\"tag\":\"bot\"}}," ++
    "\"right\":{\"tag\":\"bot\"}}," ++
    "\"right\":{\"tag\":\"box\",\"child\":{\"tag\":\"atom\",\"name\":\"p\"}}}]," ++
    "\"time\":-2}"

#guard compactCertificate.startsWith certifiedTarget

/-- The verdict's leading fields, byte for byte, stamp included. -/
def acceptedPrefix : String :=
  "{\"round_trip\":\"leaf-export\",\"status\":\"countermodel\",\"time\":-2," ++
    "\"acceptance\":\"entailment\",\"echo\":"

#guard (checkLeafCertificateLine compactCertificate).startsWith acceptedPrefix

/-! ## Row (c): the inward half rejects the spaced certificate, with that exact message

This is the compaction requirement, asserted. The message is the whole line: a protocol error
carries no echo.
-/

/-- The exact rejecting line. -/
def rejectedLine : String :=
  "{\"round_trip\":\"leaf-export\",\"status\":\"error\"," ++
    "\"message\":\"expected a decimal numeral\"}"

#guard checkLeafCertificateLine spacedCertificate = rejectedLine

-- And the message itself, named on its own, so a reworded wrapper cannot hide it.
#guard ((checkLeafCertificateLine spacedCertificate).splitOn
  "expected a decimal numeral").length == 2

/-! ## Row (d): the tactic, over a real goal

The leaf is stated as a hypothesis and discharged from it after the tactic has run, so the goal
surviving `lexport` is part of the assertion: were the tactic to assign it, `exact h` would fail
with "no goals".
-/

/--
info: lexport: the folded leaf, in the form the ModelChecker's CLI accepts.
query: {"tag":"imp","left":{"tag":"atom","name":"p"},"right":{"tag":"box","child":{"tag":"atom","name":"p"}}}
goal frame class: ZTime
The oracle serves ZTime and refuses every other class, so a leaf stated elsewhere is exported as a ZTime question or not at all. The premises are folded into the conclusion because the CLI takes one positional formula and has no premises input. Pipe what comes back through `lake exe leaf_export` to re-verify it here; re-serialize it COMPACTLY first, or the canonical parser answers `expected a decimal numeral`.
Nothing is assigned to the goal: an exported leaf is a question, not a proof.
-/
#guard_msgs in
example (h : ⊢[FrameClass.ZTime] leafPBoxP) : ⊢[FrameClass.ZTime] leafPBoxP := by
  lexport
  exact h

/-! ## Row (e): the refusals

Two `throwError` paths. The TM⁺ refusal is this module's own; the non-derivation-goal refusal is
`requireJudgment`'s, reached through this tactic.
-/

/-- error: expected a native derivation goal -/
#guard_msgs in
example : True := by
  lexport

/--
error: lexport exports TM leaves only; this is a TM⁺ leaf, and the channel has no wire format for the extended language on either side: BimodalTools.CanonicalWire encodes Formula and carries no PlusFormula encoder, and the oracle's own tag vocabulary has no stab tag. Use lcountermodel, whose library lookup does serve a TM⁺ leaf
-/
#guard_msgs in
example : ⊢⁺[FrameClass.Base]
    (FormalSystem.PlusLanguage.PlusFormula.imp (.atom atomP) (.stab (.atom atomP))) := by
  lexport

/-! ## Row (f): the schematic leaf

A leaf stated over `Formula` variables has no bytes to emit. The tactic says so and leaves the
goal alone.
-/

/--
info: lexport: this leaf does not reduce to a closed inference — its context or its conclusion still mentions free variables, so there are no bytes to emit. State the leaf at concrete formulas to export it.
leaf: [] ⊢ A
-/
#guard_msgs in
example {fc : FrameClass} (A : Formula) (h : ⊢[fc] A) : ⊢[fc] A := by
  lexport
  exact h

end BimodalToolsTest.LeafExportTest
