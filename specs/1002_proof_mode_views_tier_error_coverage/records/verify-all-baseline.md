# `scripts/verify-all.sh` per-check baseline

- **Captured**: 2026-11-28T13:28:37-08:00
- **Measured at commit**: `554c035d45788ae1644c47e152b08a951c4ab2a8` (the tree this dispatch started from)
- **Plan's named starting commit**: `e120d4841f2acdb0fedce429213072fb16ac286c`
- **Working tree at capture**: no edit of this record's own work had landed; the only
  modifications were task-management files under `specs/**`
- **Why not the plan's starting commit**: concurrent sibling dispatches landed commits on the
  shared working tree between plan authoring and this dispatch (`554c035d4`, `768cadbc8`, and
  their phase commits). The baseline that matters is the one the final state is compared
  against, so it is captured against the tree actually being edited and the divergence is
  recorded here rather than silently carried.

## Per-check verdict

| # | Check | Verdict at capture |
|---|-------|--------------------|
| 1 | `check-evidence-probes.sh` | PASS |
| 2 | `check-module-invariants.sh` | PASS |
| 3 | `check-copyright-headers.sh --strict` | PASS |
| 4 | `check-header-attribution.sh --strict` | PASS |
| 5 | `readme-lint.sh` | **FAIL** (exit 1) -- `RESULT: FAIL (12 new stale dates, 0 new missing dates)` |
| 6 | `check-metalogic-cycles.sh` | PASS |
| 7 | `typst-sync-check.sh` | PASS |
| 8 | `check-paper-definitions.sh` | **FAIL** (exit 1) -- drift against the manuscript working tree at `/home/benjamin/Philosophy/Papers/PossibleWorlds/JPL/possible_worlds.tex`, a repository this one does not contain |
| 9 | `check-proof-mode-error-coverage.sh` | PASS -- `RESULT: PASS (151 site(s): 97 COVERED, 53 UNREACHABLE, 1 DYNAMIC)` |
| 10 | `mk_all --lib FormalSystem --check` | PASS |
| 11 | `lint-style (+ executable-bit + case-collision)` | PASS |
| 12 | `library-index.sh --check` | **FAIL** (exit 1) -- `BimodalLib/INDEX.md is stale; run scripts/library-index.sh`; the diff is entirely new `BimodalLib` schemata rows (`alwaysKDist` and siblings) added by a concurrent record |

Aggregate line: `RESULT: FAIL (3 failed, 9 passed, 0 skipped)`.

## Corrections to the plan's recorded expectations

The plan's `## Testing & Validation` section named two pre-existing findings, taken from a
tracked in-repo record rather than from a measured run. Neither survived to this capture, and a
third and fourth appeared:

- **The module-invariants C16 `unusedArguments` finding is GONE.** Check 2 is PASS here, and
  `C16` reports `has no un-nolisted finding` in its own line. The plan predicted a standing
  finding at `FormalSystem/Metalogic/Decidability/RaySummary/LadderChain.lean`.
- **`check-paper-definitions.sh` still FAILs**, as the plan predicted, for the reason the plan
  gave.
- **`readme-lint.sh` FAILs and the plan did not predict it** (12 new stale dates).
- **`library-index.sh --check` FAILs and the plan did not predict it** (a stale
  `BimodalLib/INDEX.md`, with a diff of `BimodalLib` rows this record never touches).

All four findings are outside this record's edit scope: nothing here writes to
`BimodalLib/`, to any `README.md`, or to `docs/reference/paper-definitions-of-record.md`.

## The gate baseline this record is measured against

`scripts/check-proof-mode-error-coverage.sh` is GREEN at capture with **151** in-scope sites,
not the **147** the plan recorded at its starting commit: a concurrent record added four COVERED
sites under `FormalSystem/Automation/ProofMode/`. Every absolute total this record reports is
therefore 151-based, and the load-bearing figure stays the plan's -- a `FormalSystem/Tactic/`
contribution of exactly 19 sites.

## Verbatim run

The full captured output of the run, including every check's own body, is preserved in this
dispatch's scratchpad log and summarised above check by check. The three FAIL bodies are quoted
in the table where they are short enough to quote; the `check-paper-definitions.sh` body is a
multi-hundred-line manuscript diff and is not reproduced.
