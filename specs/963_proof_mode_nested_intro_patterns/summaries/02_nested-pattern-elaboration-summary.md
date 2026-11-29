# Implementation Summary: Task #963

- **Task**: 963 - proof_mode_nested_intro_patterns
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T22:20:00Z
- **Completed**: 2026-11-29T23:30:00Z
- **Effort**: ~1.2 hours
- **Dependencies**: None outstanding (947, 951, 954 completed; the adequacy gate's RE-PLAN verdict resolved by the recorded decision in `.decisions.json`)
- **Artifacts**: plans/02_nested-pattern-elaboration.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`lcases` and `lintro` now take a recursive introduction pattern — a name, an anonymous `_`,
conjunction destructuring `⟨…⟩`, disjunction splitting `(… | …)`, nested to any depth — elaborating
entirely onto rules already in the tree. The measured `lcases` defect is closed: a `▽` fact and a
double negation are refused with a message naming `lsometimes cases`, instead of opening two
nonsense branches. All seven plan phases are complete.

The work is Boolean-pure as filed: the only operators any new predicate names are `and`, `or`,
`bot` and `imp`, and no modal or temporal source file was edited.

## What Changed

- `FormalSystem/Automation/ProofMode/Boolean.lean` — `booleanOperatorArgs?` (two-tier read:
  syntactic head first, then the unification fallback with a `bot`-argument rejection);
  `refuseDegenerateCases`; the `lpat` category and its four productions; `patternChildren`,
  `patternNames`, `checkDistinctPatternNames`, `conjunctionArgs`, `disjunctionArgs`,
  `alternationBranches`, `applyPattern`, `casesPattern`, `introducePattern`; the `lcasesNested`
  syntax alternative beside the retained legacy two-ident `lcases`; `lintro`'s `ident` slot
  widened to `lpat` in place. `casesProof` gains a `refuseDegenerateCases` call and has its two
  `and`/`or` probes swapped to `booleanOperatorArgs?`; its diagnostic ordinals 1 and 2 do not move,
  nor does `introduce`'s.
- `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` — twelve acceptance examples under a
  new `## Nested introduction patterns` section: one per pattern shape, two pinning branch-goal
  order (depth 1 and depth 2) by naming in each `·` block a binder bound in exactly one branch, and
  three for `lintro`. Every pre-existing example untouched.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — four Tier-A `#guard_msgs` fixtures, each
  with its own `-- @site:` tag.
- `scripts/proof-mode-error-coverage-manifest.txt` — four reviewed COVERED rows.
- `docs/user-guide/proof-mode/boolean.md` — a new `## Introduction patterns` section with a
  `### The refusal at the pattern boundary` subsection; the `lintro` and `lcases` command-table rows
  extended.
- `records/proof-mode.md` — M6b's `**Done when**` aligned with the record's own DONE WHEN plus a
  `**Not in scope**` bullet; M1 gains item 4's clause and a fourth filed record,
  `proof_mode_core_temporal_intro_scope_kinds`, in both its entry and the `## Filed records` table.
- `docs/development/proof-mode-adequacy-perpetuity.md` — the nested-intro-patterns bullet points at
  that new record for item 4. No table, count, figure or verdict touched.
- `typst/generated/status.typ`, `README.md`, `FormalSystem/Automation/ProofMode/README.md` —
  regenerated generated surfaces.

## Decisions

- **The refusal predicate implements the plan's stated firing condition, not a bare plain-probe
  test.** The plan's two sentences about `refuseDegenerateCases` conflict: a call sited ahead of the
  `and`/`or` probes carrying only the plain-`operatorArgs?`-plus-`bot` test refuses a written
  `A ⋁ ⊥`, measured by the ten-shape probe. The predicate therefore requires both halves — both
  `booleanOperatorArgs?` probes failing AND plain `operatorArgs?` matching `or` with a `bot`
  argument — which satisfies both sentences and restores the research report's verdict table.
- **A non-implication goal under a nested `lintro` pattern is delegated back to `introduce`.** That
  keeps the condition on `introduce`'s one existing diagnostic site rather than opening a second
  one, which is why Phase 4 added no site. Measured: `lintro h` and `lintro ⟨hA, hB⟩` report the
  same message.
- **A bare-`ident` `lintro` pattern is dispatched to `introduce` itself**, so the 34 pre-existing
  call sites take the same code path rather than a re-implementation of it.
- **`applyPattern` carries no diagnostic of its own.** Its exhaustive-match fallback is
  `throwUnsupportedSyntax`, not a `throwError`: the four productions are exhaustive and a non-`lpat`
  node cannot reach the engine, so there is no user-facing message to pin.
- **The legacy two-ident `lcases` syntax is retained, not desugared**, as the plan requires: its
  formula-directed polymorphism has no single nested-pattern equivalent, and `casesProof` staying in
  place is what keeps its two coverage ordinals stable.

## Plan Deviations

- **Phase 1** altered: `refuseDegenerateCases`'s firing condition, per the decision above.
- **Phases 1, 2, 4** altered: `check-module-invariants.sh --emit-inventory` regenerates
  `FormalSystem/Automation/ProofMode/README.md` as well as `README.md`; both are its mechanical
  output and both are staged. The plan's file lists named only `README.md`.
- **Phase 2** altered: the `lpat` category carries a `/-- … -/` docstring. A bare
  `declare_syntax_cat` adds a `docBlame` finding that C16 reports as NEW beyond
  `scripts/nolints.json`'s baseline; a module-level `/-! … -/` comment does not clear it. The four
  productions are declared verbatim as specified.
- **Phase 3** altered: the anonymous forms are written `⟨_, hB⟩` and `(hA | _)`. A whole-pattern
  bare `lcases h as _` was NOT added as an acceptance test — it fires the `unusedTactic` linter
  ("tactic does nothing"), which `--wfail` makes a build failure.
- **Phase 5** altered: the guide section additionally records, measured, that a flat alternation's
  further alternatives are comma-separated after the first `|` (`(a | b, c)`) — a direct consequence
  of the specified `"(" lpat " | " lpat,+ ")"` production that the plan did not name.
- **Phase 6** altered: the milestone entries carry one Aim/Done-when per milestone rather than per
  filed record, so item 4's brief lands as a clause on M1's own `**Done when**` plus a sequencing
  note; the `## Filed records` table's M1 row is extended in the same edit, which the plan's file
  list did not name but which the file would otherwise contradict.
- **Verification-command correction (all phases)**: the plan names the scoped build target
  `BimodalTest.Automation.ProofMode`, which is not a module. The real aggregator is
  `Tests/BimodalTest/Automation/ProofModeTest.lean` → `BimodalTest.Automation.ProofModeTest`.

## Verification

- Build: **Success** — full guarded `lake build`, 3038 jobs, `exit_status=0`, 0 `error:`,
  0 `warning:`, no `sorry`. `.olean` confirmed newer than source for every touched module.
- Sorry count: **0**
- Vacuous count: **2**, both pre-existing and unchanged from the starting commit
  (`FormalSystem/Semantics/PointTransport.lean:215`,
  `FormalSystem/Examples/TemporalStructures.lean:495`) — neither file touched here.
- Axiom count: **14**, identical to the starting commit. No axiom added.
- `scripts/check-proof-mode-error-coverage.sh`: `RESULT: PASS`, 189 sites, 131 COVERED /
  57 UNREACHABLE / 1 DYNAMIC, **0 uncovered**. Baseline was 185; the four added sites are the four
  the plan budgeted.
- `scripts/typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`.
- `scripts/check-module-invariants.sh --emit-inventory --check`: `PASS INV`.
- `scripts/check-module-invariants.sh` (full): FAIL set still exactly `{C5, C16}`; C5's unresolved
  count still 4, at the same four locations including
  `docs/development/proof-mode-adequacy-perpetuity.md:291` (the recorded pre-existing finding);
  `C9D PASS`; `C12`/`C13` PASS.
- Compiled probes: the ten-shape old-versus-new comparison (only `▽A` and `¬¬A` change verdict; the
  written `A ⋀ B`, `A ⋁ B`, `A ⋁ ⊥`, `A.iff B`, the test-pinned `△A` and the `□A`/`◇A`/`GA` controls
  are unchanged); the nine accepted pattern forms plus legacy dispatch; depth-2 branch ordering;
  `⟨a⟩` and `(a)` failing at the parser ("unexpected token '⟩'; expected ','" and
  "unexpected token ')'; expected '|'"), so neither needs a site, row or fixture.
- Tests: **Passed** — `BimodalTest.Automation.ProofModeTest` and
  `BimodalLibTest.PairingNoncomputableTest` both clean.
- Files verified: Yes.
- **Full gate set deferred, not forgiven.** Per the dispatch's Batch Gate Deferral directive,
  Phase 7's `full` tier was discharged by the narrowing
  `verify-touched.sh --task-dir … <PATH…>` invocation over this task's own ten deliverable paths,
  not by an independent full battery. Result: 84 passed, 4 failed (all NEW), 10 skipped. All four
  failures have inputs this task never touched —
  `test-lint-postflight-boundary` and `test-task-lookup-lib` cannot run because
  `agent-system/extensions/core/` does not exist in this repository;
  `test-return-meta-status-vocabulary` wants extension terminal statuses absent from the deployed
  library (the stale-deploy condition the dispatch itself announced for core/lean/literature);
  `test-specs-artifact-corpus` reports 12 of 8499 corpus files zero-length, all `.gitkeep`
  placeholders plus one stray `state.json` under `specs/archive/**`. Paths reached by no narrowing
  form were recorded as OWED in `records/full-sweep-owed.jsonl` and are deferred to the
  once-per-batch close.

## Impacts

- Every proof-mode script may now destructure a Boolean fact or antecedent in one step to arbitrary
  depth, with branch goals opening depth-first left to right so `·` structure mirrors the pattern.
- `lcases` on a `▽` fact or a double negation is a refusal with a route rather than two unusable
  branches. Ten derived operators whose `and`/`or` match projects real sub-structure — `iff`,
  `always`, `before`, `weakPast`, `weakFuture`, `co`, `weakUntil`, `weakSince`, `inclusiveUntil`,
  `inclusiveSince` — keep working, as does a written `A ⋁ ⊥`.
- `proof_mode_abstract_frontend_interface`, which rewrites every elaborator, now has four more
  pattern-layer declarations plus two tactic syntaxes in its scope.
- The records now file item 4's temporal brief as its own M1 record,
  `proof_mode_core_temporal_intro_scope_kinds`, so a task can be created against it.

## Follow-ups

- `proof_mode_core_temporal_intro_scope_kinds` has a record entry but no task. Creating the task is
  a `/task` operation, outside a plan's remit.
- The research report's Context Extension Recommendation stands unactioned: a short
  `context/project/lean4/patterns/derived-operator-matching.md` naming the two-tier read and the
  degenerate-`⊥` signature of the `A ∨ B := (¬A) → B` encoding. It belongs in the repository whose
  filesystem holds the lean extension's source store, which this one does not.
- The two pre-existing `check-module-invariants.sh` failures (C5's four unresolved module paths,
  C16's root-baseline ceiling) are untouched and outside this task's file scope.

## References

- `specs/963_proof_mode_nested_intro_patterns/plans/02_nested-pattern-elaboration.md`
- `specs/963_proof_mode_nested_intro_patterns/reports/02_nested-pattern-grammar-design.md`
- `specs/963_proof_mode_nested_intro_patterns/reports/01_nested-intro-patterns-research.md`
- `specs/963_proof_mode_nested_intro_patterns/.decisions.json`
- `specs/963_proof_mode_nested_intro_patterns/handoffs/phase-{1..6}-handoff-*.md`
- `specs/963_proof_mode_nested_intro_patterns/issues.jsonl`
- `docs/development/proof-mode-adequacy-perpetuity.md`, `records/proof-mode.md`
