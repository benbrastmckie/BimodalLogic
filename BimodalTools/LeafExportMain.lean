/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalTools.LeafExport

/-!
# The leaf-export round trip: the executable root

The root of `lake exe leaf_export`: `main`, and nothing else. It reads one witness-family
certificate as JSON on stdin — the `countermodel.certificate` field of what the ModelChecker's
oracle returned for an exported leaf — and prints one JSON line on stdout. The fold, the wire
emission, the checking and the stamp are `BimodalTools.LeafExport` in
`BimodalTools/LeafExport.lean`; the certificate schema is in `BimodalTools/README.md`.

The split exists because an executable root declares a root-namespace `main`, and two of those
cannot share one environment — so a test module could not import the codec if the logic lived
here. This mirrors the `SentenceExport` / `TranslateSentenceMain`, `CertificateImport` /
`CheckCertificateMain` and `TableauBridge` / `TableauBridgeMain` pairs.

## This driver never invokes the oracle

It reads a certificate and checks it. That is what makes the round trip reproducible from this
repository alone: `Tests/fixtures/leaf-export-certificate.jsonl` holds one real oracle
certificate in both serializations, and `Tests/BimodalToolsTest/LeafExportTest.lean` runs the
whole inward half over it with no network, no Python and no companion checkout.

## Re-serialize compactly first

The canonical parser admits no interior whitespace. The same certificate under a default
`json.dumps` is answered `{"status":"error","message":"expected a decimal numeral"}`, which reads
like a malformed-number bug and is not one. See `BimodalTools/LeafExport.lean`'s header.

## Usage

```bash
# the outward half is the `lexport` tactic, inside a proof; the inward half is this binary
python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin)["countermodel"]["certificate"],
  separators=(",",":")))' < oracle-output.json | lake exe leaf_export
```
-/

/-- Main entry point for `leaf_export`. Reads one witness-family certificate on stdin, prints one
stamped verdict line on stdout. Ignores command-line arguments. -/
def main (_args : List String) : IO Unit := do
  let stdin ← IO.getStdin
  let input ← stdin.readToEnd
  IO.println (BimodalTools.LeafExport.checkLeafCertificateLine input)
