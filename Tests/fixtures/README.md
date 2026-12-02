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
| `leaf-export-certificate.jsonl` | 2 | `../BimodalToolsTest/LeafExportTest.lean` | The leaf-export round trip's inward half, as measured data: one witness-family certificate the ModelChecker's oracle produced for the exported leaf `p → □p`, in both serializations. Line 1 is compact and is accepted with `"acceptance":"entailment"`; line 2 is the same certificate under a default `json.dumps` and is rejected with `expected a decimal numeral`. The two lines together are what make the compaction requirement a tested fact rather than a documented caveat; the certificate schema is in `../../BimodalTools/README.md` |
| `sentence-translation-fixtures.jsonl` | 26 | `../BimodalToolsTest/SentenceCodecTest.lean` | The source-sentence elimination's cross-repository conformance list: `surface`, `kind`, `sentence`, `formula` per line. The wire schema and the hand-off contract are in `../../BimodalTools/README.md`; the elimination table is in `../../FormalSystem/SourceLanguage/README.md` |
| `proof-mode-reach-sample.jsonl` | 33 | `../BimodalToolsTest/ProofModeReachTest.lean` | A seeded, stratified sample of the labelled benchmark for the proof-mode reach harness in `../../BimodalTools/ProofModeReach.lean`: 12 rows labelled `invalid`, 12 `valid` rows the closer's propositional arm closes and 9 it closes on the builder arm. Every line is a verbatim benchmark row, so the test reads it through the same reader as the dataset. The measurement it samples is reported in `../../docs/development/proof-mode-reach-benchmark.md` |

## Where `leaf-export-certificate.jsonl` came from

It is **measured**, not generated here: line 1 is the `countermodel.certificate` field of what the
ModelChecker's oracle returned for the query
`{"tag":"imp","left":{"tag":"atom","name":"p"},"right":{"tag":"box","child":{"tag":"atom","name":"p"}}}`
— the bytes `BimodalTools.LeafExport.leafQuery` emits for `p → □p`, pinned in
`../BimodalToolsTest/LeafExportTest.lean` — re-serialized with compact separators. Line 2 is the
same object re-serialized with Python's `json.dumps` defaults.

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

## Regenerating `proof-mode-reach-sample.jsonl`

The file is **sampled**, never hand-edited: each line is a line of `data/bmlogic-bench.jsonl`,
byte for byte. The recipe needs that dataset and one run of the harness over it:

1. Run `#proof_mode_reach_file "data/bmlogic-bench.jsonl"` and read each row's `fragment`,
   `label` and `arm` from its record (`arm` is `none` for a refused row).
2. Group the rows by the triple (`fragment`, `label`, `arm`), keeping dataset order inside each
   group.
3. With one generator, Python's `random.Random(1014)`, visit the groups in sorted key order and
   draw `min(3, n)` rows from each with `sample`.
4. Sort the drawn rows by `id` and write them one per line.

On the dataset with md5 `06e16ef41c7162f94e410aa1bfc33369` this gives eleven groups and 33 rows.
`1014` is the generator's seed and carries no other meaning. A regenerated dataset can change
the groups, and with them the sample; the test pins every row's record, so a changed sample
shows up as a failed pin and not as a silent change of coverage.

Lake does not hash an `include_str` target: editing this file alone does not rebuild
`ProofModeReachTest.lean`. Touch the test, or rebuild it explicitly, after replacing the fixture.
The two other fixtures here share that property.

---

*Last verified: 2026-12-02*
