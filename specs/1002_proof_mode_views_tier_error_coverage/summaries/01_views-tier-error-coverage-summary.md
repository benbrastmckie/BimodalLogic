# Implementation Summary: Task #1002

- **Task**: 1002 - proof_mode_views_tier_error_coverage
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T13:05:00Z
- **Completed**: 2026-11-28T13:55:00Z
- **Effort**: ~0.8 hours
- **Dependencies**: 954 (`proof_mode_error_message_coverage`), 969 (`proof_mode_views_tier`), 986 (`proof_mode_views_report_swallowed_view_error`) — all three satisfied on the live tree
- **Artifacts**: plans/01_views-tier-error-coverage.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The proof-mode diagnostic coverage gate excluded `FormalSystem/Tactic/` by name, leaving the 19
`throwError`/`throwErrorAt` sites of the views tier, the position and polarity planner, and the
operator resolver free to drift silently — all on the measured path of a proof-mode invocation.
This work widened that single gate to cover both source directories, dispositioned all 19 newly
exposed sites (18 COVERED by a message-asserting `#guard_msgs` expectation, 1 UNREACHABLE with a
compiled-probe reason), demonstrated the widened gate red on a deliberately added uncovered site,
and closed the ordinal-drift gap the widening concentrates by letting a non-COVERED row carry and
validate its site's message template.

## What Changed

- `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` — NEW. 14 tagged, negative
  `#guard_msgs` fixtures covering all three in-scope Tactic modules, plus two generating
  `local macro`s and two `def`-wrapped probe formulas. Every `example` body is expected to FAIL
  elaboration; that failure and its exact message is the assertion. No theorem is proved here.
- `Tests/BimodalTest/Automation/ProofModeTest.lean` — one added import line, in alphabetical
  position, so the gate's own import-closure check stays green.
- `scripts/check-proof-mode-error-coverage.sh` — four coordinated scope edits plus the Phase 7
  reader extension: `SITE_DIR` generalized to the two-element `SITE_DIRS` across all THREE of its
  consumers; `"FormalSystem/Tactic"` dropped from `EXCLUDED_DIRS`; a new `EXPECTATION_ROOTS`
  tuple decoupling the expectation corpus from the tag-reader root; header prose updated; and the
  manifest row reader taught to accept and validate an OPTIONAL seventh template field on a
  non-COVERED row.
- `scripts/proof-mode-error-coverage-manifest.txt` — 19 new reviewed rows (18 COVERED,
  1 UNREACHABLE), a widened scope sentence, a new basename-collision section, and a rewritten
  row-grammar section documenting the optional seventh field.
- `typst/generated/status.typ` — regenerated at each phase that staged a `.lean` file.

### The 19 sites, as the gate keys them

`FormulaViews.lean#elab_rules#1-6`, `#applyView#1-3`, `#viewOccsIndices#1`;
`FormulaPositions.lean#selectOccurrence#1-2`, `#visitOccurrences#1-2`, `#primitiveSize#1-2`;
`FormulaSyntax.lean#operatorConst#1`, `#operatorProbe?#1`, `#operatorProbe#1`.

## Decisions

- **One checker, extended — not a second one.** Every inherited mechanism (the enumerator, the
  site key, `throwErrorAt` support, the template matcher, the anchor resolver, both credit tiers)
  works unchanged against the second source directory. `FormalSystem/Automation/Tactics/` stays
  in `EXCLUDED_DIRS` as a separate record's territory.
- **Fixtures landed untagged first; tags landed with the widening.** Forced, not stylistic: the
  gate FAILs on a tag naming no enumerated site, so a tagged fixture cannot precede the widening.
  Every intermediate commit is green as a result.
- **The widening is verified by the site COUNT moving, never by the exit code.** Repointing the
  enumerator without lifting `EXCLUDED_DIRS` (or the reverse) measures ZERO Tactic sites and
  reports PASS — the false-green trap. Both edits landed in one atomic commit and the count moved
  151 → 170.
- **`EXPECTATION_ROOTS` rather than widening `TEST_ROOT`.** The proof-mode test directory, the
  aggregator and the fixture-file constant are all derived from `TEST_ROOT` by path join, so
  widening it would relocate the import-closure check to a directory that does not exist.
- **The manifest's bare-basename first column is KEPT**, and the collision hazard recorded in the
  preamble instead of paid for with 151 row rewrites. `Meta.lean` is the only shared basename and
  `FormalSystem/Tactic/Meta.lean` carries zero sites, so no key collides; the failure mode if one
  ever does is the gate's own LOUD "site key is not unique" finding, which fires during
  enumeration before any credit is decided.
- **The three `FormulaSyntax.lean` sites are pinned with `#guard_msgs in run_meta`.** No surface
  syntax reaches them — `lunfold dstab` at a `Formula` goal is rejected by the views registry,
  which filters rows by view NAME, before any operator resolution — so the fixtures drive the
  metaprogramming API, which still surfaces the throw as a real diagnostic.
- **No theorem deliverable.** The plan declares zero Lean goals via
  `<!-- lean-challenge-statements:none -->`; nothing here proves a proposition.

## Plan Deviations

- **Phase 4's Scope Hypothesis is CORRECTED by measurement** (which is what the hypothesis itself
  asked for): the research report expected *most* of the six judgement-dependent sites to resolve
  UNREACHABLE. Five of the six are reachable, so the split is 18 COVERED / 1 UNREACHABLE rather
  than the predicted majority-UNREACHABLE. Recorded in `records/tactic-site-dispositions.md`.
- **Phase 5 and 8's absolute total of 166 is restated as 170.** The gate's Automation baseline had
  moved from the plan's starting-commit 147 to 151 before this dispatch began — a concurrent
  record added four COVERED Automation sites. The load-bearing half (a Tactic contribution of
  exactly 19, independently checkable from `--list-sites`) is unchanged, and per-file Automation
  counts confirm the extra 4 are the sibling's.
- **Phase 6 ran a SECOND negative control beyond the plan's single required one.** Control 1
  landed in `planPath`, a declaration with no prior sites, so it could not observe the
  ordinal-drift hazard the plan asked to be noted. Control 2 inserted at ordinal 1 of
  `selectOccurrence` and produced the drift transcript Phase 7's whole design rests on. An
  addition, not a substitution: Control 1 ran exactly as specified and its output is unmodified.
- **Phase 7 ran two extra corruption probes** (a COVERED row given a seventh field; an eight-field
  row) beyond the plan's single required one, to show the new grammar is bounded on both sides.
- **The Phase 1 `verify-all.sh` baseline was captured against this dispatch's HEAD, not the
  plan's named starting commit**, because concurrent siblings had already landed commits on the
  shared tree. The divergence is recorded in `records/verify-all-baseline.md` rather than carried
  silently, and it is what surfaced two pre-existing failures the plan had not predicted.

## Verification

- Build: Success — `lake build` (full project) exit 0, `Build completed successfully (3029 jobs)`,
  zero `error:` lines. Run at the end of EVERY phase that staged a `.lean` file, not only at the
  end.
- Tests: Passed — `lake test` exit 0, every `BimodalTest` module built including
  `BimodalTest.Automation.ProofMode.ViewsErrorTest`. All 14 `#guard_msgs` blocks pass.
- Sorry count: 0
- Vacuous count: 0 added by this work. The repository-wide census reports 2, both pre-existing in
  untouched `FormalSystem/` files; this task's diff adds zero lines matching the pattern.
  (`private theorem notAnEquality : True := trivial` in the new fixture file is a deliberately
  malformed REGISTRATION INPUT whose rejection is the assertion, not a placeholder for an
  unimplemented result — and it does not match the vacuity pattern, which admits no `private`
  prefix.)
- Axiom count: 0 added by this work; the task's diff contains zero added `^axiom ` lines.
- Coverage gate: `bash scripts/check-proof-mode-error-coverage.sh` →
  `RESULT: PASS (170 site(s): 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC)`, `uncovered: 0`, zero
  findings — no orphan tag, and no finding naming any pre-existing Automation row.
- `bash scripts/typst-sync-check.sh --counts-only` → exit 0, `MISMATCH_COUNT=0`.
- `scripts/verify-all.sh` read PER CHECK against the Phase 1 baseline: every one of its twelve
  checks whose input corpus this task's paths reach (2, 3, 4, 7, 9, 11, plus 10) was run
  individually and is exit 0. The three checks carrying a pre-existing finding at the baseline
  (`readme-lint.sh`, `check-paper-definitions.sh`, `library-index.sh --check`) are all outside
  this task's reach. The aggregator's single exit code was never used as the verdict. Full table
  in `records/coverage-count-report.md`.
- Files verified: Yes

### Batch deferral

This dispatch is one `implement` phase of a multi-task batch, so Phase 8's declared `full` tier
was discharged against a SCOPED tier — `verify-touched.sh --task-dir <task-dir> <PATH...>` over
this task's own five code paths — and the complete `.claude` gate set is deferred to the
orchestration close, never forgiven. Two mapped suites PASSED; four touched paths resolved to no
suite and were recorded OWED, widening the run to the free-cost-class battery (84 passed, 4
failed, 10 skipped). All four failures have subjects under `.claude/scripts/**` or
`agent-system/extensions/core/**`, and this task touched no path under either — the overlap with
its `modified_files` is zero, proven mechanically rather than argued. Detail in
`records/coverage-count-report.md`.

## Impacts

- Every diagnostic message the views tier, the position/polarity planner and the operator resolver
  can show a user is now pinned by a test that fails on a rewording, or recorded as unreachable
  with a compiled-probe reason. A NEW `throwError` site in any of the three modules fails the
  build until it carries both a reviewed row and its fixture — the standing obligation now reaches
  both source directories.
- A non-COVERED manifest row may now record its site's message template as an optional seventh
  field, validated against live source exactly as a COVERED row's is. Ordinal drift re-pointing
  such a row was previously silent and is now a `STALE ROW` finding. The pre-existing Automation
  rows are deliberately not retrofitted; the preamble records that as a separate change.
- The gate's expectation corpus is decoupled from its tag-reader root, so a message pinned in
  `Tests/BimodalTest/Syntax/` carries real coverage credit while the tag reader and the
  import-closure check stay anchored to the Automation tree.
- The fixture module demonstrates a reusable technique for reaching a bound that sits behind a
  cheaper one: `positionChildren` compares head constants without unfolding while `primitiveSize`
  reduces to weak head normal form, so a `def`-wrapped formula is one leaf node to the traversal
  and a deep tree to the size calculation.

## Follow-ups

- Retrofitting the optional seventh template field onto the 151 pre-existing Automation
  non-COVERED rows is out of scope here and is the obvious next increment; until it lands, those
  rows' ordinal drift stays silent.
- The research report recommended a new "check for a second filter" subsection in the lean
  extension's plan-authoring gate-collision guidance (the false-green trap this work navigated).
  That file's source store resolves to a directory on another repository's filesystem, which this
  repository does not contain, so under the source-store task-siting rule it must be filed as its
  own task there. Recorded, not acted on.
- Three `verify-all.sh` checks carry pre-existing findings outside this work's scope:
  `readme-lint.sh` (12 stale dates), `check-paper-definitions.sh` (drift against an external
  manuscript repository), and `library-index.sh --check` (a stale `BimodalLib/INDEX.md` whose diff
  is new `BimodalLib` schemata rows from a concurrent record).
- Four agent-system test suites fail branch-wide, independently of this work:
  `test-task-lookup-lib.sh` (expects a source store this repository does not contain),
  `test-return-meta-status-vocabulary.sh`, `test-lint-postflight-boundary.sh`, and
  `test-specs-artifact-corpus.sh` (12 `.gitkeep` placeholders under `specs/archive/**`).

## References

- `specs/1002_proof_mode_views_tier_error_coverage/plans/01_views-tier-error-coverage.md`
- `specs/1002_proof_mode_views_tier_error_coverage/reports/01_views-tier-error-coverage.md`
- `specs/1002_proof_mode_views_tier_error_coverage/records/verify-all-baseline.md`
- `specs/1002_proof_mode_views_tier_error_coverage/records/tactic-site-dispositions.md`
- `specs/1002_proof_mode_views_tier_error_coverage/records/negative-control.md`
- `specs/1002_proof_mode_views_tier_error_coverage/records/coverage-count-report.md`
- `scripts/check-proof-mode-error-coverage.sh`, `scripts/proof-mode-error-coverage-manifest.txt`
