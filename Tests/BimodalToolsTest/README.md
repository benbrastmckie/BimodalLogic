# BimodalToolsTest

Tests for `BimodalTools` — the dataset, export and benchmark tooling. The counterpart of
`Tests/BimodalTest/`, which covers the published `FormalSystem` library only.

Built by `lake build BimodalToolsTest`, not by `lake test`: the package's `testDriver` is
`BimodalTest`, and the library/tooling split is mirrored here so that the library's own test
run stays free of tooling compile cost.

## What belongs here

A test that exercises dataset generation, JSON export, trace-certificate round-tripping or a
benchmark harness. A test that exercises the logic itself stays in `BimodalTest`. A test that
straddles the two is **divided**, not moved wholesale, so library coverage stays inside
`lake test`.

## Never import an executable root

A test importing an executable root inherits that root's root-namespace `main`, and two such
tests cannot share one environment. No test here does: each executable root whose logic a test
needs is split into a library module plus a thin `main` (`DatasetGenerator` /
`DatasetGeneratorMain`, `ContrastiveGenerator` / `ContrastiveGeneratorMain`,
`ProofFirstGenerator` / `ProofFirstGeneratorMain`), and the test imports the library half. Every
test module in this directory is therefore imported by `Tests/BimodalToolsTest.lean`, and none
is listed in `scripts/module-invariants-manifest.txt`. A new test that needs the body of a
`*Main` module should split that module the same way rather than import it.

## Contents

<!-- BEGIN GENERATED: inventory dir=Tests/BimodalToolsTest -->
| File | Lines | Description |
|------|------:|-------------|
| `C5SmokeTest.lean` | 250 | <!-- TODO: add description --> |
| `CanonicalWireTest.lean` | 222 | Defect guards and round-trip rows for the verified wire codec: one negative row per recorded parser defect, the canonical form's strictness rules, and the output line's `echo` key |
| `CertificateImportTest.lean` | 205 | Acceptance rows for `check_certificate`: the non-vacuity family accepted, the separation family rejected naming its obligation, structural rejection, and the wire-format round trips |
| `DatasetGeneratorTest.lean` | 595 | <!-- TODO: add description --> |
| `EnumeratorCountsTest.lean` | 91 | <!-- TODO: add description --> |
| `FormulaMutatorTest.lean` | 194 | <!-- TODO: add description --> |
| `InterestingnessTest.lean` | 354 | <!-- TODO: add description --> |
| `LeafExportTest.lean` | 174 | Acceptance rows for `lexport` and `lake exe leaf_export` against `Tests/fixtures/leaf-export-certificate.jsonl`, read with `include_str`: the exact query bytes for `p → □p` that the oracle was sent, the compact certificate accepted with `"acceptance":"entailment"`, the same certificate under a default `json.dumps` rejected with `expected a decimal numeral`, the tactic's report over a real goal, the TM⁺ and non-derivation-goal refusals, and the schematic-leaf degradation |
| `LeanSourceEmitTest.lean` | 278 | <!-- TODO: add description --> |
| `PipelineDiagnosticsTest.lean` | 306 | <!-- TODO: add description --> |
| `ProofFirstTests.lean` | 250 | <!-- TODO: add description --> |
| `ProofModeReachTest.lean` | 290 | Pins of the proof-mode reach harness against `Tests/fixtures/proof-mode-reach-sample.jsonl`, read with `include_str`: every one of the 33 rows' records (outcome, arm, refusal class, term size, kernel verdict) and the summary tables, with heartbeats zeroed; then hand-written rows for the hard failure on a closed `invalid` row, the unmapped frame class, the unparseable line, the row with no formula, the leaf ceiling (refused at 16 distinct leaves, not at 15) and a third label; and two TM theorems `lclose` refuses, each derived from modal T instances, with the refusal of `□□⊥ → ⊥` pinned |
| `SentenceCodecTest.lean` | 200 | Acceptance rows for `translate_sentence` and `Tests/fixtures/sentence-translation-fixtures.jsonl`: the fixture file is read with `include_str`, every row's translation checked against it, both codecs round-tripped, and the file's canonical form pinned byte for byte |
| `TableauBridgeTest.lean` | 165 | <!-- TODO: add description --> |
| `TraceCertificateTest.lean` | 225 | <!-- TODO: add description --> |
| `TraceExportTest.lean` | 162 | <!-- TODO: add description --> |
| `TraceExporterE2ETest.lean` | 139 | <!-- TODO: add description --> |
<!-- END GENERATED -->

*Last verified: 2026-12-02*
