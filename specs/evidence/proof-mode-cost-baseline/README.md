# Proof-mode cost baseline: measurement conditions

This directory holds the probe that produces every figure in
[docs/development/proof-mode-cost-baseline.md](../../../docs/development/proof-mode-cost-baseline.md).
It measures how expensive the derivation proof mode's scripts are — not whether they are correct,
which the acceptance fixtures and
[Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean](../../../Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean)
already settle.

## What the file is

| file | role |
|------|------|
| `cost-probe.lean` | 74 `#reprove_record` invocations plus 1 `#compare_record` — **75 emitted records**: 48 acceptance-script mirrors, the `lintro` ladder at depth 1–16, the nested logical rewrite at 0–4 scopes, two simplifier rows, two views rows, and the `Compare` namespace's own `scriptMP` reprove record |

The arithmetic, stated so it can be checked rather than trusted:
48 + 16 + 5 + 2 + 2 + 1 (`scriptMP`) = **74** `#reprove_record`, plus 1 `#compare_record` =
**75** emitted records. `scriptMP` is the easy one to drop: it is the one script measured twice,
once by `#reprove_record` for its cost and once by `#compare_record` against a hand-built
derivation of the same statement, and an enumeration that counts only its compare record
undercounts the reprove total by one. Verify with
`grep -c '^#reprove_record' cost-probe.lean` (74) and `grep -c '^#compare_record' cost-probe.lean`
(1), and cross-check against `data/proof-mode-diagnostics_metadata.json`'s own
`records_by_stage` (`{reprove: 74, compare: 1}`).

The probe is driven by `scripts/proof-mode-cost-baseline.sh`, which is the one command the
baseline document names as its reproduction route.

## It is deliberately not wired into `scripts/check-evidence-probes.sh`

A wall-clock elaboration-time measurement is not a compile-check invariant. Wiring the probe would
oblige that gate to keep compiling 48 mirrored acceptance scripts forever — for an assertion the
acceptance fixtures already make, in the library where they belong. The probe's own run under
`scripts/proof-mode-cost-baseline.sh` is what exercises it, and that script's first action is a
staleness re-probe against the commit the baseline document pins, so a moved head reports a stale
baseline rather than a wrong figure.

That gate reads an explicit `WIRED` allowlist rather than globbing, so leaving the probe out is an
omission by decision, not by accident. This paragraph is the record of that decision; a reader
should not have to infer it from the absence of an entry.

## 48 mirrors, of 109 positive acceptance scripts

Only **positive** scripts are mirrored: a `#guard_msgs`-guarded negative fixture is asserted to
fail, and a script asserted to fail has no cost worth recording. Mirroring one would also put a
deliberately-failing declaration into a probe that is supposed to elaborate clean.

The reproduction sweep, which is what to run rather than a glob:

```
grep -c '^example' Tests/BimodalTest/Automation/ProofModeTest.lean \
                   Tests/BimodalTest/Automation/ProofMode/*.lean
```

At the measured surface that reports **213** `^example` declarations, of which **109 are
positive** and **104 are `#guard_msgs`-guarded**. Measured breakdown, positive against guarded,
per module:

| module | positive | guarded | total | mirrored by the probe |
|--------|---------:|--------:|------:|---|
| `ProofModeTest.lean` | 0 | 0 | 0 | — (now a pure import aggregator; see the caveat below) |
| `ProofMode/AxiomAuditTest.lean` | 0 | 0 | 0 | not a script corpus; it pins axiom sets |
| `ProofMode/BooleanTest.lean` | 9 | 6 | 15 | 2 mirrors |
| `ProofMode/CarryingTest.lean` | 13 | 5 | 18 | **no** |
| `ProofMode/CloseTest.lean` | 0 | 0 | 0 | — |
| `ProofMode/ErrorTest.lean` | 0 | 65 | 65 | **no** (all guarded negatives) |
| `ProofMode/ModalBooleanTest.lean` | 4 | 0 | 4 | 4 mirrors |
| `ProofMode/ModalTemporalBooleanTest.lean` | 14 | 1 | 15 | 6 mirrors |
| `ProofMode/ModalTest.lean` | 14 | 5 | 19 | **no** |
| `ProofMode/TemporalBooleanProgressTest.lean` | 15 | 8 | 23 | **no** |
| `ProofMode/TemporalBooleanTest.lean` | 6 | 0 | 6 | 5 mirrors |
| `ProofMode/TemporalTest.lean` | 22 | 11 | 33 | **no** |
| `ProofMode/TemporalZTimeTest.lean` | 12 | 3 | 15 | **no** |
| **total** | **109** | **104** | **213** | **48 mirrors** |

So the probe measures **48 of 109** positive acceptance scripts, and the five unmirrored modules
carrying positive scripts hold **76** between them: `CarryingTest.lean` (13), `ModalTest.lean`
(14), `TemporalBooleanProgressTest.lean` (15), `TemporalTest.lean` (22) and
`TemporalZTimeTest.lean` (12). A cost claim made from the baseline document is a claim about the
48, never about the 109.

**A stale attribution inside the mirrored set.** 31 of the 48 mirrors carry the probe's own
source comment `-- source: ProofModeTest.lean`, and that module now holds zero `^example`
declarations: the test-suite split redistributed its fixtures into the `ProofMode/`
subdirectory modules. The 48 measured scripts are the probe's own copies and still elaborate
clean, so no figure is affected — but for 31 of them the source attribution no longer resolves
to a live fixture location, and re-attributing them is open work rather than something this
record can state.

## Measurement discipline

- **Commit and toolchain pinned.** The probe records the commit through the
  `diagnostics.commit` option, stamped from outside by
  `lake env lean -Ddiagnostics.commit=<sha>`, so the tracked file stays stamp-free and no figure
  can be attributed to the wrong tree. Toolchain: the `lean-toolchain` pin, Mathlib tag
  `v4.33.0-rc1`.
- **Zero rebuild.** The library is built to completion before any timing run. Every run is one
  `lake env lean` elaboration against one unchanged build, so no figure includes compilation of
  anything the probe imports.
- **Serialized.** The driving script takes the shared `.lake/build-guard.lock` once and holds it
  to exit, so no concurrent build competes for cores while a wall-clock figure is being taken.
- **Arms interleaved.** The rows of a ladder are elaborated in one file in source order, so
  machine load moves them together rather than biasing one depth against another.
- **Per-site attribution.** `set_option profiler true` makes Lean report
  `tactic execution of ... took` and `type checking took` per declaration, in source order. That
  output is the cross-check on each record's own `elab_ms`, which the emitter measures directly
  around the declaration it wraps.
- **`maxHeartbeats 0` is correct here and nowhere in the library.** A heartbeat cap would convert
  a slow script into a failure and destroy the measurement. It is set at file scope in the probe
  rather than inside `#reprove_record`, so that the measurement's conditions are visible in the
  file a reader is looking at.
- **`profiler true` and `maxHeartbeats 0` are both out of `check-module-invariants.sh` C30's
  scope.** C30 scans `FormalSystem/`, `Tests/` and `scripts/`. The probe is sited under
  `specs/evidence/`, which is where the identical pattern already lives in
  `../phase5-hoist-kernel-ab/ab-new.lean` with the same header note.

## The two timing figures, and which to quote

Each record carries both `heartbeats` and `elab_ms`.

`heartbeats` is deterministic for a fixed toolchain and library, so it is the figure a gate can
quote and a check can compare. It is **not** comparable across instruments: a figure taken by
`#reprove_record` includes the wrapper's own record assembly, and is consistently larger than the
same script measured by Mathlib's `#count_heartbeats in`. What is instrument-independent is the
*shape* — linear, quadratic — and that is what the baseline document states.

`elab_ms` is wall clock, which is what "elaboration time" literally asks for, and is
machine-dependent. It is reported so the figures are legible to a human, never so that two
machines' numbers are compared.

Neither figure is pinned by a `#guard_msgs` anywhere. Only axiom sets are, in the test library.

## Mirrors are a second copy, by necessity

`Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` already holds named mirrors of a
representative script per tactic family. The probe's mirrors duplicate that idea, and the
duplication is forced by the instrument: a heartbeat count can only be taken of an elaboration the
counter performs itself, so the probe cannot read already-elaborated declarations out of an
import. It must re-elaborate. Each file's header says so.

Each mirror is mechanically derived from its fixture — the `example` keyword replaced by
`def m<NN>`, nothing else in the body touched — so the figure measured is the acceptance script's
own cost. No fixture is edited; `git diff --stat <base> -- Tests/BimodalTest/Automation/ProofModeTest.lean Tests/BimodalTest/Automation/ProofMode/`
is empty for every commit of the baseline work itself. (It is **not** empty across the repository's
history since: the test-suite split and later records have both moved fixtures, which is a
different claim from the probe editing one.)

---

*Last verified: 2026-11-28*
