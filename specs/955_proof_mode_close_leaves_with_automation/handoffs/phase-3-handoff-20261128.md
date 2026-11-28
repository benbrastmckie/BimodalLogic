# Phase 3 handoff — task 955

- **Phase**: 3, `CloseTest.lean` acceptance fixtures, aggregator wiring, and the axiom-audit rows — [COMPLETED]
- **Dispatch**: seq 9, session `sess_1795839149_64c673`

## Immediate next action

Phase 4: create `docs/user-guide/proof-mode/closing.md`, add one `## Pages` bullet to
`docs/user-guide/derivation-proof-mode.md`, then discharge the scoped batch gate with
`verify-touched.sh --task-dir ... <the two doc paths>` and record the full-sweep deferral.

## State

- `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` — new, 95 lines, 9
  `noncomputable example` fixtures (six leaf shapes, three interleavings), mode `100644`.
- `Tests/BimodalTest/Automation/ProofModeTest.lean` — one import, between `CarryingTest` and
  `ErrorTest`.
- `Tests/BimodalTest/Automation/README.md` — one per-file row, with its `ProofMode/` siblings.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — three pinned rows
  (`closeTheorem`, `closeLeafMP`, `introThenClose`), all
  `[propext, Classical.choice, Quot.sound]`, plus the docstring note and a section preamble
  recording that the closing family is classical on *every* entry path.

## Gates at phase end

| Gate | Result |
|---|---|
| `lake build BimodalTest.Automation.ProofModeTest` | exit 0, no error, no warning (763 jobs) |
| `lake build` (default target `FormalSystem`) | exit 0, 3028 jobs, 0 errors |
| `lake build BimodalTest` (whole test library) | exit 0, 3116 jobs, 0 errors |
| `check-proof-mode-error-coverage.sh` | `PASS (147 site(s): 93 COVERED, 53 UNREACHABLE, 1 DYNAMIC)` — import-closure sub-check passes, so `CloseTest.lean` is reachable from the aggregator |
| `grep -c 'noncomputable example' CloseTest.lean` | 9 |
| `grep -c '#print axioms' AxiomAuditTest.lean` | 22 (was 19) |
| `typst-sync-check.sh --counts-only` | `MISMATCH_COUNT=0`; `tests-file-count = 118`, `tests-line-count` 34055 → 34205 |
| `check-copyright-headers.sh --strict` | `missing 0 / duplicate 0`, total 1009 (was 1008) |
| `check-header-attribution.sh --strict` | `unreviewed candidate pairs: 0` |
| `check-module-invariants.sh` | `ALL CHECKS PASSED`; `--emit-inventory --check` PASS |

## Gotcha for the next editor of `AxiomAuditTest.lean`

A `#print axioms` expectation's line wrapping depends on the declaration name's length.
`closeTheorem` and `introThenClose` wrap across three lines; `closeLeafMP` fits on one and fails
against the wrapped form. Write one, read the build's diff, transcribe.
