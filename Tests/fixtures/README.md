# Tests/fixtures/

Committed data files that a test reads with `include_str`, or that a consumer outside this
repository compares against.

The distinction from `data/` matters: `data/` is gitignored in its entirety (the datasets it holds
are large and are distributed through Hugging Face Hub instead), so nothing in it can serve as a
shared artifact. A conformance fixture has to be obtainable from git by whoever is conforming to it,
so it lives here.

**A shared artifact that cannot be obtained from git is not a shared artifact.** The ignore rules
are `data/*.jsonl` and `/data`; between them nothing under `data/` is trackable, so a fixture
placed there could never have been committed, however the plan that placed it was worded. The
alternative of punching a hole in the ignore rule — adding a negation so that one named file under
`data/` becomes trackable — was considered and **rejected**. The ignore rule is shared
configuration read by everyone who adds a file under `data/`, and an exemption buried in it is
invisible at exactly that moment: the next person to drop a dataset beside the exempted path gets
no signal that the directory is no longer uniformly ignored. A tracked path beside its reader
costs nothing by comparison, and it makes the fixture's audience — a consumer outside this
repository — legible from the location alone. A cross-repository fixture therefore lives here,
beside the test that reads it, and never under `data/`.

## Contents

| File | Lines | Read by | Purpose |
|------|------:|---------|---------|
| `leaf-export-certificate.jsonl` | 2 | `../BimodalToolsTest/LeafExportTest.lean` | The leaf-export round trip's inward half, as measured data: one witness-family certificate the ModelChecker's oracle returned when sent the exported leaf `p → □p`, in both serializations. The certificate's own `target` is `¬¬p → □p` (see below). Line 1 is compact and is accepted with `"acceptance":"entailment"`; line 2 is the same certificate under a default `json.dumps` and is rejected with `expected a decimal numeral`. The two lines together are what make the compaction requirement a tested fact rather than a documented caveat; the certificate schema is in `../../BimodalTools/README.md` |
| `sentence-translation-fixtures.jsonl` | 26 | `../BimodalToolsTest/SentenceCodecTest.lean` | The source-sentence elimination's cross-repository conformance list: `surface`, `kind`, `sentence`, `formula` per line. The wire schema and the hand-off contract are in `../../BimodalTools/README.md`; the elimination table is in `../../FormalSystem/SourceLanguage/README.md` |

## Where `leaf-export-certificate.jsonl` came from

It is **measured**, not generated here: line 1 is the `countermodel.certificate` field of what the
ModelChecker's oracle returned for the query
`{"tag":"imp","left":{"tag":"atom","name":"p"},"right":{"tag":"box","child":{"tag":"atom","name":"p"}}}`
— the bytes `BimodalTools.LeafExport.leafQuery` emits for `p → □p`, pinned in
`../BimodalToolsTest/LeafExportTest.lean` — re-serialized with compact separators. Line 2 is the
same object re-serialized with Python's `json.dumps` defaults.

The certificate records its own `target`, and that is not the query's bytes: its one conclusion
is `((p → ⊥) → ⊥) → □p`, that is `¬¬p → □p` — classically the exported leaf, and not
syntactically it. `BimodalTools.LeafExport.checkLeafCertificateLine` verifies a certificate
against the target the certificate records and takes no leaf to compare it with, so the accepted
verdict on line 1 is a countermodel to `¬¬p → □p`. `LeafExportTest.lean` pins that target, so the
difference between what was sent and what was certified is an asserted fact about this file.

Refreshing it means running the oracle again, which needs the companion repository; the test
deliberately does not, which is why the certificate is stored rather than fetched. A refreshed
line 1 changes the `echo` field of the accepted verdict but not the two assertions the test makes
about it, both of which are about the verdict's leading fields.

## Regenerating `sentence-translation-fixtures.jsonl`

The file is **generated**, never hand-edited: every line's `sentence` and `formula` fields are the
output of `FormalSystem.SourceLanguage.Sentence.toJson` and `Formula.toJson` on the same term, so
the file is byte-canonical with respect to those two serializers by construction, and
`SentenceCodecTest.lean` asserts exactly that (its Row 5 rebuilds each line from the parsed parts
and compares bytes).

To add a row, extend the fixture list and re-emit with `Sentence.toJson` / `Formula.toJson` rather
than writing JSON by hand, then update the count `#guard` in `SentenceCodecTest.lean`.

---

*Last verified: 2026-11-30*
