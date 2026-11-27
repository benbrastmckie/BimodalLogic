# Implementation Summary: Task #986

- **Task**: 986 - Proof mode views report swallowed view error
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T00:00:00Z
- **Completed**: 2026-11-27T00:00:00Z
- **Effort**: ~2 hours
- **Dependencies**: None. Blocks 969 (`proof_mode_views_tier`).
- **Artifacts**: plans/01_report-swallowed-view-error.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`applyView`'s per-row `catch _ => saved.restore` discarded every caught error, so `lunfold` and
`lfold` reported `view <name> does not match a formula in this location` whatever actually failed.
The handler now classifies each caught failure structurally — re-running the `kabstract` +
`hasLooseBVars` test Lean's own `rewrite` uses to decide "wrong shape" — and reports the first
non-wrong-shape cause it caught, with the already-correct wrong-shape message frozen
byte-for-byte. Two `#guard_msgs` negative tests assert one message per case.

## What Changed

- `FormalSystem/Tactic/FormulaViews.lean` — added two private helpers beside `viewHead?`:
  `viewPattern?` (the side of a view equation `rewrite` keys its search on: the equation's `rhs`
  under `fold`, its `lhs` otherwise, via `mkConstWithFreshMVarLevels` +
  `forallMetaTelescopeReducing` + `matchEq?`) and `patternOccurs` (whether that pattern occurs in
  an `Expr`, by `kabstract` + `hasLooseBVars` inside `withoutModifyingState`, conservative —
  `true` when `viewPattern?` yields `none`, when `pattern.getAppFn.isMVar`, and from its own
  `catch _`). `applyView`'s loop now holds a `cause : Option MessageData`, re-throws non-`error`
  exceptions via `let .error _ message := ex | throw ex`, records the first cause only when
  `patternOccurs` says the pattern IS present, and runs to completion so a later row can still
  succeed. The final throw branches: `view {name} failed to apply:{indentD message}` with a
  cause, the frozen `view {name} does not match a formula in this location` without one.
  The `Authors:` header line gained `Benjamin Brast-McKie`
  (`.claude/rules/authorship-attribution.md`).
- `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` — the wrong-shape `#guard_msgs` test,
  the `probeReflexive` private theorem (`(A : Formula) : A = A := rfl`), its
  `register_lview reflProbe` row, and the other-failure `#guard_msgs` test carrying the measured
  three-line message.
- `typst/generated/status.typ` — `formalsystem-line-count` 423025 -> 423055 and
  `tests-line-count` 33180 -> 33199, each regenerated in the phase that moved it (the
  `.githooks/pre-commit` gate blocks a `.lean` commit against a stale field), plus the mechanical
  `stamp-commit` header.
- `FormalSystem/Tactic/README.md` — generated inventory row `FormulaViews.lean` 128 -> 158.
- `README.md` — generated `dir=FormalSystem rows=totals` aggregate, 228,864 -> 228,889 code lines
  and 144,572 -> 144,575 comment lines.

## Decisions

- The discriminator is structural, not textual: re-running `rewrite`'s own `kabstract` predicate
  needs no error-text matching, which matters because the pattern-not-found wording has been
  reworded between recent Lean releases.
- The pre-check runs only inside the catch handler, so the success path pays nothing for it.
- `patternOccurs` is conservative in all three directions — an unsettled or self-failing
  pre-check reports a cause rather than inventing a wrong-shape claim. The
  `pattern.getAppFn.isMVar` guard is load-bearing: `rewrite` rejects an mvar-headed pattern
  before it ever reaches `kabstract`, so without that guard the metavariable-pattern failure
  would be misclassified as wrong shape and the second test would assert the wrong message.
- The handler body was implemented verbatim from the research report's `[VERIFIED: PASS]` block
  rather than re-derived; the plan schedules that construction and the report had already
  measured it end to end.
- The expected message in the second test's docstring was measured by compiled probe before being
  written, not transcribed from the report. The measured text matched the report exactly.

## Plan Deviations

- **Phase 2 target path** altered: the plan's
  `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` no longer exists — sibling task 960
  renamed it to `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` between plan authoring
  and this dispatch. The renamed successor matches the plan's description exactly (four existing
  `#guard_msgs` tests at lines 31-49) and `specs/state.json`'s `file_scope` for this task already
  carries the new path, so the successor was edited rather than blocking the phase. 960 is
  `status=blocked`, so there was no live territory contention.
- **Phase 1 header line** altered: `FormalSystem/Tactic/FormulaViews.lean`'s `Authors:` line was
  extended per `.claude/rules/authorship-attribution.md`, which the plan's task list does not
  mention. No line-count effect.
- **Phase 3 scoped check** altered: `verify-touched.sh` was run with the renamed test path.

## Verification

- Build: Success — `lake build` (3029 jobs) and `lake build BimodalTest` (3115 jobs) both green
  through `lake-build-guard.sh`, guard exit 0, zero `error:` and zero `warning:` lines over both
  captured streams, and the `.olean` for both touched modules newer than its source. CI builds
  with `--wfail`, so zero warnings is the criterion that matters, not merely exit 0.
- `lake build BimodalTest.Automation.ProofMode.BooleanTest` green — which IS the two
  `#guard_msgs` assertions passing, since a mismatch is an elaboration error in that module.
- Sorry count: 0 (`lean-sorry-census.sh` over the resolved source roots).
- Vacuous count: 0 introduced by this task. The single-line grep reports 2 repository-wide hits —
  `FormalSystem/Semantics/PointTransport.lean:215` (`def AnyPoint ... : Prop := True`, a
  deliberate total relation) and `FormalSystem/Examples/TemporalStructures.lean:495`
  (`theorem int_domain_universal ... := trivial`, whose goal genuinely is trivially true for
  `Int`'s total domain). Both were confirmed present at the pre-task base `6ec1e13e9`, in files
  this task never touched.
- Axiom count: 0 new (`git diff 6ec1e13e9..HEAD -- '*.lean' | grep -c '^+axiom '` is 0;
  repository total unchanged at 14). `lean_verify` on
  `FormalSystem.Tactic.FormulaViews.applyView` and `...patternOccurs` reports
  `trust: standard`, `non_standard_axioms: []`.
- Behaviour, by compiled probe (scratch files outside the library tree, never committed), six
  measured behaviours all passing with a silent exit 0: `lunfold` success at a hypothesis closing
  with `lexact`; `lfold` success at the goal closing with `lexact`; wrong shape at a goal, at a
  hypothesis, and in the `fold` direction each emitting the frozen
  `view diamond does not match a formula in this location`; and the bare-variable `rfl` view
  emitting `view reflProbe failed to apply:` followed by its indented real cause.
- Negative control passed without any destructive git operation: a scratch-only replica of the
  pre-fix loop (`catch _ => saved.restore` plus the generic throw) over its own `register_lview`
  row emits `view reflProbeNeg does not match a formula in this location` for the identical
  bare-variable case. The second test therefore genuinely witnesses the fix rather than passing
  either way.
- `git diff FormalSystem/Tactic/FormulaViews.lean` shows the frozen wrong-shape string unchanged,
  character for character (single occurrence, line 146).
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports
  `PASS INV every generated inventory block is current, every hand-maintained one is exhaustive`.
  Only the two predicted rows moved; no row moved for a file this task never touched.
- Plan compliance spot-check: `COMPLIANCE_CHECK: passed`.
- Whole-task diff touches exactly the five declared paths plus `specs/**`.
- **Scoped discharge, full gate set deferred**: `bash .claude/scripts/verify-touched.sh` over the
  five touched paths reported 83 passed, 2 failed, 10 skipped of 95. Both failures are in
  `.claude/**` agent-system suites that read no file this task touched, and both are artefacts of
  running the suite inside the live orchestration it tests:
  `test-orchestrate-batch-gate.sh` cases 26-28 fail with
  `an outer holder already owns the specs/.gate-lock mutex (GATE_MUTEX_HELD=1 inherited)`, and
  `test-deploy-baseline-lib.sh`'s single failure is the warm-cache control
  (`a genuinely matching warm-cache entry was expected to skip gate 1 but did not`), which reads
  the same live `specs/.gate-cache` state. Recorded as a scoped PASS with findings enumerated,
  per the plan's own instruction. **The complete gate set was deferred to the orchestration close
  (`/orchestrate`'s once-per-invocation batch gate stage) rather than run as this phase's own
  criterion**, under this dispatch's Batch Gate Deferral directive; Phase 3's declared
  `**Verification Tier**: full` is unedited in the plan file.
- Tests: Passed. Files verified: Yes.

## Impacts

- `lunfold` and `lfold` now surface the real cause of any non-wrong-shape failure, so a user no
  longer reads a wrong-shape claim about a formula whose shape was never the problem.
- The wrong-shape message is byte-identical to the pre-task text, so 969
  (`proof_mode_views_tier`) can assert it without re-editing this task's test.
- The `reflProbe` row enters the views environment extension for every module importing
  `BimodalTest.Automation.ProofMode.BooleanTest`. Correcting the plan's risk note: that is one
  hop longer than the plan stated post-rename — `BooleanTest` is imported by
  `Tests/BimodalTest/Automation/ProofModeTest.lean`, which the `Tests/BimodalTest.lean`
  aggregator root imports, and nothing imports that root. The row stays inside the test library.
  No `allViews`/`views.getState` consumer outside `FormulaViews.lean` enumerates or counts rows
  (`viewHead?`'s only external use, in `FormalSystem/Automation/ProofMode/Temporal.lean`, looks
  up by `(name, formulaType)` and never sees `reflProbe`), and no deliverable outside `specs/**`
  cites either message text or a view-row count.

## Follow-ups

- **The language-aware message** (`same-state possibility requires TM⁺` for `lunfold dstab` on a
  TM goal) is not implementable in this file: `FormalSystem/Tactic/FormulaViews.lean:17-18`
  asserts the judgment layer absent, so `ProofMode`'s `Language` is unimportable here, and
  `Language.operatorName` — the helper the PR review names — does not exist anywhere in the tree.
  Route it to 969 or a record of its own.
- **The `motive is not type correct` failure class is untested.** It was not constructible at
  research time, so one plausible other-failure class has no probe. It is covered by
  construction, not by enumeration: the conservative default reports a cause for any class whose
  pattern is present. This is a test-coverage gap, not a behaviour gap.
- **Context extension recommended**, not created here (it lies outside this task's file scope and
  under the deployed-tree boundary): `context/project/lean4/patterns/tactic-exception-classes.md`,
  recording the `Core.tryCatch` / runtime-exception split — `Lean/CoreM.lean:783-800` re-throws
  interrupt and runtime exceptions before any handler runs, so `maxHeartbeats` and `maxRecDepth`
  already escape a bare `catch _` and resource exhaustion was never in this task's scope.

## References

- `specs/986_proof_mode_views_report_swallowed_view_error/plans/01_report-swallowed-view-error.md`
- `specs/986_proof_mode_views_report_swallowed_view_error/reports/01_report-swallowed-view-error.md`
- `specs/986_proof_mode_views_report_swallowed_view_error/handoffs/` — per-phase progressive handoffs
- `Lean/Meta/Tactic/Rewrite.lean:47-50` (v4.33.0-rc1) — the `unless eAbst.hasLooseBVars`
  wrong-shape predicate this handler re-runs
