# Phase 2 handoff — task 955

- **Phase**: 2, The three diagnostic sites — manifest rows and tagged `ErrorTest.lean` fixtures — [COMPLETED]
- **Dispatch**: seq 9, session `sess_1795839149_64c673`

## Immediate next action

Phase 3: create `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` with nine
`noncomputable example` acceptance fixtures, wire it into
`Tests/BimodalTest/Automation/ProofModeTest.lean` alphabetically between `CarryingTest` and
`ErrorTest`, add its row to `Tests/BimodalTest/Automation/README.md`, and add three pinned
`#print axioms` rows to `AxiomAuditTest.lean`.

## State

Three `COVERED` rows added to `scripts/proof-mode-error-coverage-manifest.txt` in a new
`# --- Close.lean ---` section between the `Carrying.lean` and `Meta.lean` sections. Three
`-- @site:`-tagged `#guard_msgs` fixtures added to `ErrorTest.lean` under a new
`/-! ## Propositional leaf closing (`Close.lean`) -/` section. `ErrorTest.lean` 568 → 599 lines.

## Gates at phase end

| Gate | Result |
|---|---|
| `check-proof-mode-error-coverage.sh` | `PASS (147 site(s): 93 COVERED, 53 UNREACHABLE, 1 DYNAMIC)`, `uncovered 0`, exit 0 — exactly the plan's predicted figure |
| `grep -c '^Close.lean' manifest` | 3 |
| `lake build BimodalTest.Automation.ProofMode.ErrorTest` | exit 0, no error, no warning |
| `lake build` (full) | exit 0, 3028 jobs, 0 errors |
| `typst-sync-check.sh --counts-only` | `MISMATCH_COUNT=0`; `tests-file-count = 117` (unmoved), `tests-line-count` 34026 → 34055 |
| `check-module-invariants.sh` | `ALL CHECKS PASSED` |

None of the three pinned messages is `decide`'s own "Tactic `decide` proved that the proposition
… is false" text, so the postponed-elaboration trap has not been reintroduced.
