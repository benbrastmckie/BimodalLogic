# Implementation Summary: Task #964

- **Task**: 964 - Proof mode: compact goal display
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T23:30:00Z
- **Completed**: 2026-11-30T00:45:00Z
- **Effort**: ~1.3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_compact-goal-display.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A compact proof-mode goal view now exists as `FormalSystem/Automation/ProofMode/Display.lean`,
exposed as the opt-in tactic `lstate` with a `lstate full` verbosity arm. A hypothesis's object
context is elided exactly when it is defeq to the goal's; a differing context is marked `(+N)`,
where N is the number of distinct formulas that would have to be weakened in — precisely why
`lexact` or `lapply` rejects that hypothesis in a new scope. Six `#guard_msgs` fixtures pin every
rendering case, and a guide page documents the view.

## What Changed

- `FormalSystem/Automation/ProofMode/Display.lean` — new module (147 lines). Row collector over
  the local context (judgment-typed locals in the goal's own language at a frame class defeq to
  the goal's), a distinct-formula `obstruction` count matching `List.Subset` semantics, a
  three-case renderer with an unenumerable-context fallback, the two-arm
  `syntax (name := lstate) "lstate" (" full")? : tactic` with both `elab_rules` arms, and the
  `#allow_unused_tactic!` registration under a declaration-scoped
  `set_option linter.hashCommand false in` carrying a C29-conforming reason comment. The module
  declares no theorem, builds no derivation term, assigns no metavariable, and raises no
  diagnostic of its own — a non-judgment goal is refused through `Meta.lean`'s already-covered
  `requireJudgment`.
- `FormalSystem/Automation/ProofMode.lean` — `Display` import added in alphabetical position.
- `FormalSystem.lean` — regenerated via `lake exe mk_all --lib FormalSystem`; 819 → 820 imports.
- `Tests/BimodalTest/Automation/ProofMode/DisplayTest.lean` — new test module with six
  `#guard_msgs` fixtures: (a) same-context elision, (b) differing-context `(+1)`, (c) `lstate
  full` printing `(source [A.box])` on the same state, (d) unenumerable abstract context printing
  `(source A :: Γ)` rather than `(+0)`, (e) duplicate-carrying context `[▽□φ, ¬□△φ, ▽□φ]`
  rendering `(+2)` not `(+3)`, (f) a TM⁺ `PlusDerivationTree` goal.
- `Tests/BimodalTest/Automation/ProofModeTest.lean` — `DisplayTest` import added, so the new
  module is inside the aggregator's import closure.
- `docs/user-guide/proof-mode/goal-display.md` — new guide page carrying the four worked
  renderings (verified byte-identical to the fixtures' expected messages), the elision rule, the
  meaning of N, and the unenumerable-context fallback.
- `docs/user-guide/derivation-proof-mode.md` — `## Pages` entry plus a display subsection placed
  beside the existing sentence about outer locals' source contexts rejecting assumptions in a new
  scope.
- `FormalSystem/Automation/ProofMode/README.md` — hand-written `Display.lean` paragraph,
  regenerated inventory row with its hand-written description, restamped `*Last verified:*`.
- `FormalSystem/Automation/README.md`, `FormalSystem/README.md`, `README.md` — regenerated
  inventory blocks.
- `Tests/BimodalTest/Automation/README.md` — `ProofMode/DisplayTest.lean` row.
- `typst/generated/status.typ` — regenerated in both `.lean`-touching phases (commit-blocking).

## Decisions

- **The `(+N)` marker variant, not the literal elision rule.** Re-measured on the real deepest
  gate-one goal state (`BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`'s P6 script,
  after `lmodal_intro necessity using [hbx] as hp`, eight judgment-typed locals and seven of them
  foreign): the compact view is 9 lines, **195 characters, widest line 28**, against Lean's own
  9 lines, **412 characters, widest line 91** — a 53% character cut. The research record's
  201/30 figure is confirmed within measurement noise.
- **Honest degradation on an unenumerable context.** `obstruction` propagates `contextEntries`'s
  throw rather than substituting the empty array; the renderer's third case catches it and falls
  through to the `full` rendering. A `(+0)` there would assert that nothing blocks a hypothesis
  that is in fact unusable. Fixture (d) makes that falsifiable.
- **`have := h` instead of a linter suppression.** A fixture pinning a `(+N>0)` rendering has, by
  construction, a hypothesis its own proof cannot reference, so `linter.unusedVariables` fires.
  Measured: neither `clear h` nor `fail_if_success lexact h` counts as an explicit reference;
  `have := h` does. Three fixtures carry that line after `lstate`, so it never appears in a pinned
  rendering, and no linter option was added anywhere.
- **The prototype was re-authored, not promoted.** `probes/P4.lean`'s file-level
  `set_option linter.unusedTactic false` (forbidden by C30 under `FormalSystem/`), its
  catch-and-substitute `obstruction`, and its missing docstrings were all corrected.

## Plan Deviations

- **Phase 3's inventory enumeration** altered: FOUR generated inventory blocks were stale, not
  the three the Scope Hypothesis asserted. `FormalSystem/README.md`'s `rows=loose` block carries a
  pinned `../FormalSystem.lean` row that moved 819 → 820, which the hypothesis had asserted would
  not move. The file is carried in Phase 3's commit; annotated inline on the plan checklist item.
- **Phase 1's line-count estimate** exceeded: 147 lines against the asserted 90-120. The overshoot
  is entirely docstring prose required by C16's `docBlame`/`tacticDocs` linters. The import-count
  half of the same hypothesis held exactly (820, confirmed by C33's own PASS line).

## Verification

- Build: Success — full `lake build` exit 0 with **0 errors and 0 warnings**; `lake build
  BimodalTest BimodalLib BimodalLibTest` likewise exit 0, 0 errors, 0 warnings, so every
  pre-existing `#guard_msgs` acceptance fixture passes unchanged (no expected message was edited
  outside `DisplayTest.lean`).
- Sorry count: 0 (`lean-sorry-census.sh` over all six source roots; C3 PASS independently).
- Vacuous count: 0 in this task's files. The repo-wide grep returns 2 hits
  (`FormalSystem/Semantics/PointTransport.lean:215`,
  `FormalSystem/Examples/TemporalStructures.lean:495`), both byte-identical to the task's starting
  commit `5d23c1630` and in files this task never touched.
- Axiom count: 14, unchanged from the starting commit. C2 PASS (all fifty pinned axiom sets match
  baseline).
- Tests: Passed — six new `#guard_msgs` fixtures, every pin the compiler's own message.
- Files verified: Yes.

Gate reconciliation against the plan's Recorded Baselines:

| Gate | Baseline at `5d23c1630` | Now | Verdict |
|------|-------------------------|-----|---------|
| `check-proof-mode-error-coverage.sh` | PASS, 189 sites / 131 COVERED / 57 UNREACHABLE / 1 DYNAMIC / 0 uncovered | identical | at baseline |
| `check-module-invariants.sh` | FAIL, exactly two groups (C5's four paths, C16 other-roots `BimodalLib.Diagnostics.Emit` `docBlame` 8) | FAIL, exactly the same two groups and no third; `INV`, `C33` (820), `C4`, `C16`'s FormalSystem batch, `C9`, `C9D`, `C12`, `C13`, `C32` all PASS | at baseline |
| `typst-sync-check.sh --counts-only` | PASS, `MISMATCH_COUNT=0` | PASS, `MISMATCH_COUNT=0` | at baseline |
| `check-metalogic-cycles.sh` | PASS | PASS, exit 0 | at baseline |
| `check-copyright-headers.sh` | PASS, 819 headed / 0 nonconforming | PASS, 820 headed / 0 nonconforming / 0 duplicate / 0 missing | at baseline |
| `check-header-attribution.sh` | PASS, 0 unreviewed | PASS, 0 unreviewed candidate pairs | at baseline |
| `readme-lint.sh` | FAIL, 11 new stale dates / 0 new missing | FAIL, **10** new stale / 0 new missing; the `FormalSystem/Automation/ProofMode/README.md` row is cleared by this task's restamp | better than baseline |

Scoped discharge under the batch-gate deferral: `verify-touched.sh --task-dir
specs/964_proof_mode_goal_display <this task's 13 touched paths>` was run as the narrowing form.
It exits 1 on four agent-system suites marked NEW — `test-lint-postflight-boundary`,
`test-return-meta-status-vocabulary`, `test-specs-artifact-corpus`, `test-task-lookup-lib` — none
of which references any path this task touched (grep for `Display.lean`, `goal-display` and
`ProofMode` across all four returns zero hits);
`test-lint-postflight-boundary`'s failure is a deploy-staleness symptom
(`skill-meta/SKILL.md` and `commands/task.md` not found at any candidate path), matching the
dispatch's own deploy-freshness warning. Several touched paths were classified OWED-NOT-PAID and
recorded in `records/full-sweep-owed.jsonl`: those are **deferred to the once-per-invocation
orchestration close, never forgiven**. The complete agent-system gate set was NOT independently
run here, per the batch deferral directive. `lean-plan-compliance-check.sh` reports
`COMPLIANCE_CHECK: skipped`, correct for a plan carrying
`<!-- lean-challenge-statements:none -->`.

Record Done-when clause, item by item:

- "the view is in place in a new module `FormalSystem/Automation/ProofMode/Display.lean`" — yes.
- "`#guard_msgs` tests pin the rendering for a same-context goal and for a goal with a
  differing-context hypothesis" — yes, fixtures (a) and (b), plus four more.
- "a guide page documents it" — yes, `docs/user-guide/proof-mode/goal-display.md`, linked from the
  derivation proof-mode guide's `## Pages` list and from a subsection beside the sentence stating
  the fact the marker makes visible.
- The record's elision constraint — "may be elided ONLY when it equals the goal's context; a
  hypothesis whose source context differs must stay visibly marked" — holds literally: elision is
  gated on `isDefEq row.context judgment.context` and nothing else, and every differing context
  renders either `(+N)` or `(source …)`.

## Impacts

- `lstate` is available to every module importing `FormalSystem.Automation.ProofMode`, and changes
  nothing for a script that does not call it: no delaborator, no `register_option`, no change to
  how `DerivationTree` prints in any existing message or generated document.
- The reading it gives is the one the deep gate-one scripts most need: at the P6 state a reader
  sees eight rows of 28 columns instead of 91, with each foreign hypothesis's obstruction count in
  place of its repeated context.
- `proof_mode_abstract_frontend_interface`, which rewrites every elaborator, now has one more
  module in scope.

## Follow-ups

- A symbolic formula renderer is the single largest remaining win (249 against 404 characters with
  the context still printed in full, and it composes with the marker). It is deliberately out of
  scope here — it must cover every operator in both object languages, handle open terms and
  metavariables, and carry its own fixtures — and is filed as its own usability-stream record.
- The four agent-system suite failures above and the deployed-tree staleness they point at are
  unrelated to this task's paths and are left for whoever owns that redeploy.

## References

- Plan: `specs/964_proof_mode_goal_display/plans/01_compact-goal-display.md`
- Research report: `specs/964_proof_mode_goal_display/reports/01_compact-goal-display.md`
- Prototype probes: `specs/964_proof_mode_goal_display/probes/P3.lean`, `P4.lean`, `P6.lean`
- Phase handoffs: `specs/964_proof_mode_goal_display/handoffs/`
- Issue log: `specs/964_proof_mode_goal_display/issues.jsonl`
