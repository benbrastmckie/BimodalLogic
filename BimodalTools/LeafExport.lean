/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Countermodel.Diagnose
import BimodalTools.CanonicalWire
import BimodalTools.CertificateImport

/-!
# Exporting a proof-mode leaf to the ModelChecker, and checking what comes back

`lexport` emits the current proof-mode leaf in the form the ModelChecker's CLI accepts, and
`BimodalTools.LeafExport.checkLeafCertificateLine` checks the certificate that comes back. The
two halves together are the round trip documented on the proof mode's closing page.

## The outward half folds the leaf, and why

The oracle's CLI (`oracle/bimodal_logic/cli.py` in the companion repository) takes **one
positional formula** and has no premises input: the `target.premises` and `target.conclusions`
fields appear only on the certificate it *returns*, populated from its own semantics objects. So
a leaf with an object context is folded, `Γ.foldr Formula.imp σ`, and one formula is sent. The
fold is not forced by the Lean side — `FormalSystem.Metalogic.Decidability.Compression`'s
`decidableSemanticConsequenceZTime` covers an arbitrary finite context — it is forced by the
oracle's input surface.

## The inward half never invokes the oracle

`checkLeafCertificateLine` reads a certificate and nothing else. That is what makes the round
trip reproducible from this repository alone: a stored certificate under `Tests/fixtures/`
exercises the whole inward half with no network, no Python and no companion checkout.

## The compaction requirement is a property of the BYTES, not of the object

The canonical parser admits **no interior whitespace at all**. A producer that re-serializes the
oracle's `countermodel.certificate` field with its language's default separators — Python's
`json.dumps` defaults are `", "` and `": "` — gets
`{"status":"error","message":"expected a decimal numeral"}`, which reads like a malformed-number
bug and is not one. Re-serializing compactly is what makes the same certificate accepted. Both
halves of that asymmetry are fixtures in `Tests/fixtures/leaf-export-certificate.jsonl` and are
pinned in `Tests/BimodalToolsTest/LeafExportTest.lean`, so the requirement is a tested fact
rather than a documented caveat.

## What `lexport` does not do

It assigns nothing and closes no goal — the same discipline `BimodalLib.lcountermodel` keeps, and
for the same reason: a countermodel is a diagnostic. It is invocable on **any** TM leaf, not only
on one the in-repository tableau cannot grade, so that a user can inspect the bytes that would be
sent without first having to provoke an ungradable leaf.

TM⁺ is refused rather than exported, and the refusal names the gap on both sides: this
repository's canonical wire codec encodes `Formula` and has no `PlusFormula` encoder, and the
oracle's own tag vocabulary has no `stab` tag.

## Main definitions

* `BimodalTools.LeafExport.foldedLeaf`: the leaf as one formula.
* `BimodalTools.LeafExport.leafQuery`: the canonical bytes of the folded leaf — the oracle's
  positional argument.
* `BimodalTools.LeafExport.checkLeafCertificateLine`: the inward half, as a pure
  `String → String`, so a test exercises it without the executable.
* `BimodalTools.LeafExport.exportLeaf`: the tactic's whole body, as an `MVarId → MetaM Unit`.

## References

* `BimodalTools/README.md` — the certificate protocol and the `Formula` wire format
* `docs/user-guide/proof-mode/closing.md` — the round trip, the precedence and its limits
* `docs/development/proof-mode-transition-systems.md` — the division of labour

## Tags

export · countermodel · model-checker · round-trip · proof-mode · wire
-/

set_option autoImplicit false

namespace BimodalTools.LeafExport

open Lean Meta Elab Tactic
open FormalSystem.Syntax
open FormalSystem.Automation.ProofMode
open BimodalTools.CanonicalWire

/-! ## The outward half -/

/-- The leaf as one formula: `γ₁ → ⋯ → γₙ → σ`.

The same fold `BimodalLib.inferenceAsFormula` performs, and deliberately a separate declaration:
that one is the library lookup's matching unit, this one is the oracle's input, and the two
having the same shape today is a fact rather than a constraint. -/
def foldedLeaf (premises : List Formula) (conclusion : Formula) : Formula :=
  premises.foldr Formula.imp conclusion

/-- The canonical bytes of the folded leaf: exactly the positional argument the oracle's CLI
takes. `encodeFormula` is the frozen tag codec and `printCanonical` admits no interior
whitespace, so these bytes are canonical by construction. -/
def leafQuery (premises : List Formula) (conclusion : Formula) : String :=
  printCanonical (encodeFormula (foldedLeaf premises conclusion))

/-! ## The inward half -/

/-- The field this driver stamps its output with, so a stored verdict names the driver that
produced it. It is prepended to the checker's own line rather than replacing any of it: every
field `check_certificate` prints is still there, unchanged and in the same order. -/
def roundTripStamp : String := "{\"round_trip\":\"leaf-export\","

/--
The inward half of the round trip: re-verify one certificate and report the verdict, stamped.

`BimodalTools.CertificateImport.checkLineToJson` is the whole of the checking; this adds the
stamp and nothing else, which is why the `"acceptance"` field on the accepting path and the
`"message"` field on the rejecting path are byte-identical to what `check_certificate` prints.

The verdict is about the target the certificate itself records. This function takes the
certificate and no leaf, so it does not establish that the certificate answers the leaf
`leafQuery` exported: a valid certificate for any formula is accepted. The two need not even
agree byte for byte when the certificate does answer the query — the stored fixture was returned
for `p → □p` and records the target `¬¬p → □p`. A caller that needs the binding reads the
verdict's `"echo"` field, which re-prints the certificate, target included.
-/
def checkLeafCertificateLine (line : String) : String :=
  roundTripStamp ++ (BimodalTools.CertificateImport.checkLineToJson line).drop 1

/-! ## The tactic -/

/--
The body of `lexport`: read the leaf off `goal`, fold it, and report the canonical bytes that
would be sent to the oracle.

Exposed as an `MVarId → MetaM Unit` for the reason `BimodalLib.diagnoseLeaf` is: a test runs it on
a metavariable of its own and reads `isAssigned` back, which is the one property a pinned message
cannot establish.

The leaf lift is `BimodalLib.leafValue?`, reused rather than copied. `BimodalTools -> BimodalLib`
is the sanctioned direction of that edge (`lakefile.toml`'s header records it; the converse is
forbidden), and three `BimodalTools` modules already carry it.
-/
def exportLeaf (goal : MVarId) : MetaM Unit := do
  let judgment ← requireJudgment goal
  let some leaf ← BimodalLib.leafValue? judgment
    | logInfo m!"lexport: this leaf does not reduce to a closed inference — its context or its \
        conclusion still mentions free variables, so there are no bytes to emit. State the leaf \
        at concrete formulas to export it.\n\
        leaf: {← BimodalLib.ppDiagnosticExpr judgment.context} ⊢ \
        {← BimodalLib.ppDiagnosticExpr judgment.formula}"
  match leaf with
  | .base premises conclusion =>
    let frameClass := match (← BimodalLib.frameClassValue? judgment) with
      | some fc => BimodalLib.frameClassLabel fc
      | none => "(not a concrete class)"
    logInfo m!"lexport: the folded leaf, in the form the ModelChecker's CLI accepts.\n\
      query: {leafQuery premises conclusion}\n\
      goal frame class: {frameClass}\n\
      The oracle serves ZTime and refuses every other class, so a leaf stated elsewhere is \
      exported as a ZTime question or not at all. The premises are folded into the conclusion \
      because the CLI takes one positional formula and has no premises input. Pipe what comes \
      back through `lake exe leaf_export` to re-verify it here; re-serialize it COMPACTLY first, \
      or the canonical parser answers `expected a decimal numeral`.\n\
      Nothing is assigned to the goal: an exported leaf is a question, not a proof."
  | .plus _ _ =>
    throwError "lexport exports TM leaves only; this is a TM⁺ leaf, and the channel has no wire \
      format for the extended language on either side: BimodalTools.CanonicalWire encodes \
      Formula and carries no PlusFormula encoder, and the oracle's own tag vocabulary has no \
      stab tag. Use lcountermodel, whose library lookup does serve a TM⁺ leaf"

/-- `lexport` prints the current proof-mode leaf in the form the ModelChecker's CLI accepts and
leaves the goal open. It assigns nothing: an exported leaf is a question, not a proof. -/
syntax (name := lexport) "lexport" : tactic

elab_rules : tactic
  | `(tactic| lexport) => withMainContext do exportLeaf (← getMainGoal)

-- linter.hashCommand: the `#allow_unused_tactic!` below is the sanctioned registration command
-- for `linter.unusedTactic`, which would otherwise report `'lexport' tactic does nothing` on
-- every use and redden the `--wfail` build. It changes no goal BY DESIGN, exactly as
-- `BimodalLib.lcountermodel` and `FormalSystem.Automation.ProofMode.lstate` do.
set_option linter.hashCommand false in
#allow_unused_tactic! BimodalTools.LeafExport.lexport

end BimodalTools.LeafExport
