# Implementation Plan: Task #986

- **Task**: 986 - Proof mode views report swallowed view error
- **Status**: [COMPLETED]
- **Effort**: 3 hours
- **Dependencies**: None. Blocks 969 (`proof_mode_views_tier`), which edits the same file and then
  tests the message this task leaves.
- **Research Inputs**: `specs/986_proof_mode_views_report_swallowed_view_error/reports/01_report-swallowed-view-error.md`
- **Artifacts**: plans/01_report-swallowed-view-error.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

`applyView`'s per-row `catch _ => saved.restore` discards every caught error, so `lunfold` and
`lfold` report `view <name> does not match a formula in this location` whatever actually failed.
The repair replaces that bare catch with a structural classifier: after `saved.restore`, re-run
the one test Lean's own `rewrite` uses to decide "wrong shape" (`kabstract` leaving no loose
bvars) against the failed row's pattern side, and report the caught message as the cause whenever
that test does not positively say the pattern is absent. The already-correct wrong-shape message
is frozen byte-for-byte; two `#guard_msgs` negative tests then assert one message per case. The
handler lands first (Phase 1), its tests second (Phase 2), and the non-blocking generated
inventory blocks reconcile last (Phase 3).

### Research Integration

The research report settles the design and measured it end to end before recommending it; this
plan schedules that construction rather than re-deriving it. Four findings shape the phases:

- **The discriminator is structural, not textual.** `Lean/Meta/Tactic/Rewrite.lean:47-50`
  (v4.33.0-rc1) decides wrong-shape by `unless eAbst.hasLooseBVars` after
  `kabstract e lhs config.occs`. Re-running that predicate needs no error-text matching, which
  matters because the pattern-not-found wording was reworded between recent Lean releases.
- **The swallowed set is narrower than the task description's "ANY error".**
  `Lean/CoreM.lean:783-800`'s `Core.tryCatch` re-throws interrupt and runtime exceptions before
  any handler runs, so `maxHeartbeats` and `maxRecDepth` already escape the catch (measured).
  What is swallowed is exactly the non-runtime `Exception.error` values from
  `rewriteTarget`/`rewriteLocalDecl`. Resource exhaustion is therefore not in scope.
- **Exactly one non-wrong-shape class is reachable and testable today**: the
  metavariable-pattern rejection, reachable through a `rfl` view whose pattern side is a bare
  variable, which `register_lview`'s gate accepts. That is the vehicle for the second test, and
  it is total — no `sorry`, no new axiom.
- **The pattern side depends on `fold`.** `rewriteTarget equation fold` passes `fold` as `symm`,
  and `symm := true` swaps `lhs`/`rhs`, so the pre-check reads the equation's `rhs` under `fold`
  and its `lhs` otherwise.

The report's two helper bodies and loop rewrite carry a `[VERIFIED: PASS]` mark covering six
measured behaviours (success path silent; wrong shape at a goal; wrong shape at a hypothesis; a
two-row cross-type registry in both directions; the `fold` direction; a genuine other failure
reporting its real cause). Phase 1 implements that measured body; it does not re-open the design.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_path` was not provided in this dispatch's delegation context, so no roadmap consultation
was performed. `specs/ROADMAP.md` does list this record as a blocker of 969
(`proof_mode_views_tier`, "owes an extraction of #8's twenty view rows"), which is the ordering
this plan's Dependencies field already states.

## Goals & Non-Goals

**Goals**:
- `applyView` distinguishes a formula of the wrong shape from every other failure, and reports
  the latter with the cause it caught.
- The wrong-shape message stays byte-identical to today's text, so 969 can assert it without
  re-editing this task's own test.
- One `#guard_msgs` negative test per case, asserting the exact message.
- Non-`error` exceptions (`Exception.internal`: an aborted tactic, `unsupportedSyntax`) are
  re-thrown rather than folded into a cause string.
- The two coupled generated surfaces a Lean line-count change moves are left current.

**Non-Goals**:
- A language-aware message (`same-state possibility requires TM⁺` for `lunfold dstab` on a TM
  goal). `FormalSystem/Tactic/FormulaViews.lean:17-18` asserts the judgment layer absent, so
  `ProofMode`'s `Language` is unimportable here, and `Language.operatorName` — the helper the PR
  review names — does not exist anywhere in the tree. Route it to 969 or a record of its own.
- Any change to `lunfold`/`lfold` surface syntax, to `applyView`'s signature, or to any
  statement.
- The unknown-view and unknown-hypothesis paths, which are already correct (both throw before the
  loop; both measured).
- The `proof_mode_error_message_coverage` checker and the `FormalSystem/Tactic/` throwError-site
  census, which belong to their own record.
- Any edit under `FormalSystem/Automation/ProofMode/`, `FormalSystem/Theorems/ProofMode/`, or the
  ProofMode test tree — sibling task 960's declared territory, dispatched this same cycle.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `typst/generated/status.typ` contention with sibling 960, which also edits `.lean` files this cycle and whose plan very likely harvests the same surface | M | H | Run `--fix` immediately before staging, never earlier; stage `status.typ` with this task's own `.lean` hunks in the same commit; if `--counts-only` drift is attributable to a sibling's *uncommitted* `.lean` file (not this task's edit), the hook's own documented out is `--no-verify` with CI's Check 2 as backstop — use it only after confirming the drifted field moved in a direction this task did not cause, and record the bypass in the issue log |
| The `Invalid rewrite argument: ...` text baked into the Phase 2 docstring is a Lean-version dependency | M | L | Accepted: the same exposure every `#guard_msgs` test here already carries. Phase 2 confirms the text by compiled probe before writing it, rather than transcribing the report; a toolchain bump breaks it loudly and locally |
| `kabstract` in the failure path adds work | L | M | It runs only after a row has already failed, is bounded by the traversal `rewrite` just performed, and is wrapped in `withoutModifyingState` |
| `withoutModifyingState` interleaved with `saveState`/`restore` leaves stale metavariables | M | L | The pre-check runs strictly after `saved.restore`; `withoutModifyingState` discards what it allocates. Phase 1's success-path probe closes with `lexact`, which fails if the restored state is unusable |
| `register_lview reflProbe` in Phase 2 enters a persistent environment extension | L | M | Nothing imports `ProofModeBooleanTest` except the `Tests/BimodalTest.lean` aggregator root, which nothing imports in turn. No non-`specs/**` file cites a view-row count that would go stale (checked). The name is self-describing if it ever surfaces |
| `motive is not type correct` was not constructible, so one plausible other-failure class is untested | L | M | Covered by construction, not by enumeration: the conservative default reports a cause for any class whose pattern is present. This is a test-coverage gap, not a behaviour gap — state it in the summary rather than inventing a probe for it |
| CI builds with `--wfail`, so any new linter warning is a hard failure | M | M | Every phase's build criterion is "green with no new warning", not "exits 0". Keep new handler lines under 100 characters; both new helpers carry doc comments |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is a strict chain: Phase 2's
second test is red until Phase 1's handler exists, and Phase 3 reconciles the line counts both
earlier phases move.

---

### Phase 1: Classify the caught failure in `applyView` [COMPLETED]

**Goal**: `applyView` reports the first non-wrong-shape cause it caught, and keeps the wrong-shape
message byte-identical, with the library and test library both building green.

**Tasks**:
- [x] Re-read `FormalSystem/Tactic/FormulaViews.lean` immediately before editing. Sibling 960 is
      dispatched this same cycle with a disjoint declared scope, but the territory rule is
      re-read-before-edit regardless. Confirm the swallowing `catch` is still at lines 113-115
      and the generic throw at 116 by name, not by trusting these numbers.
- [x] Capture the two generated-surface baselines before any edit:
      `bash scripts/typst-sync-check.sh --counts-only` and
      `bash scripts/check-module-invariants.sh --emit-inventory --check`. Both were measured
      green at plan-authoring time on HEAD `a65e8d3c4` (`MISMATCH_COUNT=0`; `PASS INV`). Record a
      pre-existing red rather than attributing it to this phase.
- [x] Add two private helpers beside `viewHead?`, each with a doc comment: `viewPattern?`, which *(deviation: altered — also appended `Benjamin Brast-McKie` to the file's `Authors:` header line, required by `.claude/rules/authorship-attribution.md` for a material declaration edit; no line-count effect)*
      returns the side of a view equation `rewrite` keys its search on (`rhs` under `fold`, `lhs`
      otherwise, via `mkConstWithFreshMVarLevels` + `forallMetaTelescopeReducing` + `matchEq?`);
      and `patternOccurs`, which answers whether that pattern occurs in a given `Expr` by
      `kabstract` + `hasLooseBVars`, inside `withoutModifyingState`.
- [x] Make `patternOccurs` conservative in all three directions: `return true` when
      `viewPattern?` yields `none`, when `pattern.getAppFn.isMVar`, and from its own `catch _`.
      The mvar guard is load-bearing — `rewrite` rejects an mvar-headed pattern *before* reaching
      `kabstract`, so without it the metavariable-pattern failure would be misclassified as wrong
      shape and Phase 2's second test would assert the wrong message.
- [x] Rewrite the loop: hold a `cause : Option MessageData`; on a caught exception,
      `saved.restore`, then `let .error _ message := ex | throw ex` so non-`error` exceptions
      propagate; record `message` as the cause only when `cause.isNone` and `patternOccurs`
      says the pattern IS present, reading the subject from `id.getDecl).type` or `getMainTarget`
      according to `localId`. Let the loop run to completion so a later row can still succeed.
- [x] Branch the final throw: `view {name} failed to apply:{indentD message}` when a cause was
      recorded, and the existing `view {name} does not match a formula in this location`
      otherwise. The second string is copied, not retyped.
- [x] Probe three behaviours before committing, via `lean_run_code` or a scratch file outside the
      library tree (never a committed probe): a success path that closes with `lexact`; wrong
      shape at a goal and at a hypothesis yielding the frozen message; and a bare-variable `rfl`
      view yielding its real cause.
- [x] `lake build` and `lake build BimodalTest`, both green with no new linter warning.
- [x] Regenerate the commit-blocking surface last: `bash scripts/typst-sync-check.sh --fix`, then
      confirm `bash scripts/typst-sync-check.sh --counts-only` is green, then
      `git diff typst/generated/status.typ` and confirm the only moved field is
      `formalsystem-line-count` (currently `422934`). A field moving that this phase did not
      cause is a sibling's drift — do not fold it in silently; record it.
- [x] Commit `FormalSystem/Tactic/FormulaViews.lean` and `typst/generated/status.typ` together,
      by explicit file list, reviewing `git status --short` and `git diff --staged` first.
      Confirm `specs/state.json`'s `file_scope` for this task carries
      `typst/generated/status.typ` (the plan-harvest pipeline adds it from the block below); if
      it does not, `git-commit-scoped.sh`'s V10 containment guard silently DROPS that pathspec
      and the regenerated file is left uncommitted — check the commit actually contains both
      files rather than assuming it does.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: one handler rewrite of roughly 25 lines plus two new private helpers, in
one file, with `applyView`'s signature and the `lunfold`/`lfold` syntax untouched; and
`formalsystem-line-count` as the only `status.typ` field this phase moves. Confirm by
`git diff --stat` on `FormulaViews.lean` (one file, no other `FormalSystem/` path) and by the
`git diff typst/generated/status.typ` read the task list already requires, not by asserting the
figures here.

**Tier Justification**: the covering check for the Lean half is `lake build` plus
`lake build BimodalTest` — a whole-library and whole-test-library elaboration, strictly wider
than this tier's one-hop dependent set and therefore covering every `lunfold`/`lfold` call site —
together with `bash scripts/typst-sync-check.sh --counts-only` for the commit-blocking generated
surface and `bash .claude/scripts/verify-touched.sh` over this phase's declared paths, for which
`suite_selection_select` returns the 21 real suites `test-check-record-versioning.sh`,
`test-check-task-references.sh`, `test-dispatch-worktree.sh`,
`test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`,
`test-gate-cache-equivalence.sh`, `test-index-entries-schema.sh`, `test-lean-src-roots.sh`,
`test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`,
`test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`,
`test-milestone-ref-land.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`,
`test-record-version-patterns.sh`, `test-script-inventory.sh`, `test-slice-series.sh`,
`test-validate-artifact.sh` and `test-validate-state.sh` (21 of 215, measured over the declared
set plus the generated surfaces `plan-file-scope-harvest.sh` appends; `FormulaViews.lean` itself
maps to no suite).

**Files to modify**:
- `FormalSystem/Tactic/FormulaViews.lean` - add the two private helpers named in the task list
  above, beside `viewHead?`, then rewrite `applyView`'s loop to classify each caught failure,
  keep the first real cause, re-throw non-`error` exceptions, and branch the final throw
- `typst/generated/status.typ` - regenerate `formalsystem-line-count`, which this phase's line
  delta moves. The `.githooks/pre-commit` gate BLOCKS any commit staging a `.lean` path while
  this field is stale, so the regeneration belongs in this phase and cannot be deferred to
  Phase 3
- `FormalSystem/Tactic/README.md` - declared here because this phase's line delta moves its
  generated `FormulaViews.lean` inventory row, but NOT edited here: the `INV` check that detects
  the drift is not commit-blocking, so the regeneration is Phase 3's work
- `README.md` - declared on the same ground: this phase's line delta moves the aggregate in its
  generated `dir=FormalSystem rows=totals` block, regenerated in Phase 3, not edited here

**Verification**:
- `lake build` and `lake build BimodalTest` are both green with no new linter warning (CI builds
  with `--wfail`, so a warning is a failure, not a note).
- A compiled probe shows all three behaviours: success path silent and closing with `lexact`;
  wrong shape at a goal and at a hypothesis emitting
  `view <name> does not match a formula in this location`; a bare-variable `rfl` view emitting
  `view <name> failed to apply:` followed by its indented real cause.
- `git diff FormalSystem/Tactic/FormulaViews.lean` shows the frozen wrong-shape string unchanged,
  character for character.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- The commit contains exactly `FormalSystem/Tactic/FormulaViews.lean` and
  `typst/generated/status.typ` — confirmed by `git show --stat` on it, not by the staging intent.

---

### Phase 2: Assert one message per case with `#guard_msgs` [COMPLETED]

**Goal**: Two negative tests in `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean`, one per
case, each asserting its message exactly, both passing only against Phase 1's handler.

**Tasks**:
- [x] Re-read `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` immediately before editing *(deviation: altered — that path no longer exists; sibling 960 renamed it to `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean`, which `specs/state.json`'s `file_scope` for this task already carries. The renamed successor is the file edited, and it matches the plan's description exactly: four existing `#guard_msgs` tests at lines 31-49)*
      (51 lines at plan-authoring time, four existing `#guard_msgs` tests following the
      `/-- error: ... -/` + `#guard_msgs in` + `example` shape at lines 31-49).
- [x] Add the wrong-shape test: `/-- error: view diamond does not match a formula in this
      location -/`, `#guard_msgs in`, `example : Γ ⊢[fc] A.imp A := by lunfold diamond`. The
      message text is the frozen one, so this assertion survives 969 untouched.
- [x] Add the probe view for the other-failure case: a `private theorem` whose statement is
      `(A : Formula) : A = A` proved by `rfl`, then `register_lview` on it under a
      self-describing name (`reflProbe`). `register_lview`'s gate accepts it — a `Formula`-typed
      equality with no `Prop` premise — so the test is total: no `sorry`, no new axiom.
- [x] Measure the expected message by compiled probe FIRST, then write the docstring from that
      output. Do not transcribe the report's three-line text on faith: it is a Lean-version
      dependency, and the whole point of the test is that it reflects what the user actually sees.
- [x] Add the other-failure test with the measured multi-line `/-- error: ... -/` docstring and
      the matching `example`. A multi-line expected message is admissible here, and
      `linter.style.longLine` does not fire inside a `#guard_msgs` doc comment (measured at
      research time on a 119-character line), but keep each line as short as the real message
      allows.
- [x] `lake build BimodalTest.Automation.ProofModeBooleanTest` green — a `#guard_msgs` mismatch is
      an elaboration error in this module, so a green build of it IS the assertion passing. Then
      `lake build BimodalTest` green, to confirm the new registry row disturbs no other test
      module.
- [x] Regenerate and confirm the commit-blocking surface exactly as in Phase 1:
      `--fix`, then `--counts-only` green, then read `git diff typst/generated/status.typ` and
      confirm `tests-line-count` (currently `33145`) is the only moved field.
- [x] Commit the test file and `typst/generated/status.typ` together, by explicit file list,
      after reviewing `git status --short` and `git diff --staged`.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole `Files to modify` set
returns the real suites `test-plan-file-scope-harvest.sh` and `test-validate-artifact.sh`
(mapped from `typst/generated/status.typ`; the test module itself is unmapped), and the covering
check for the Lean half is the single-module elaboration
`lake build BimodalTest.Automation.ProofModeBooleanTest` — which is exactly where a `#guard_msgs`
mismatch surfaces — plus `bash scripts/typst-sync-check.sh --counts-only` for the generated
surface.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` - add the wrong-shape `#guard_msgs`
  test, the probe view (a `private theorem` plus its `register_lview` row), and the
  other-failure `#guard_msgs` test
- `typst/generated/status.typ` - regenerate `tests-line-count`, which this phase's line delta
  moves; same commit-blocking `.githooks/pre-commit` gate as Phase 1, so again not deferrable

**Verification**:
- `lake build BimodalTest.Automation.ProofModeBooleanTest` is green with no new linter warning,
  which is the two `#guard_msgs` assertions passing.
- `lake build BimodalTest` is green: the new registry row breaks no other test module.
- Reverting Phase 1's handler locally (scratch only, never committed, never via a tree-wide
  destructive git operation) turns the second test red with the generic message — the test
  genuinely witnesses the fix rather than passing either way. Skip this check if it cannot be
  done without a destructive git operation on a dirty shared tree; say so in the summary instead.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- The commit contains exactly the test file and `typst/generated/status.typ`.

---

### Phase 3: Reconcile the inventory blocks and close [COMPLETED]

**Goal**: The non-blocking generated inventory blocks reflect the two phases' line deltas, and the
task's own verification is complete and attributable.

**Tasks**:
- [x] `bash scripts/check-module-invariants.sh --emit-inventory` to rewrite the generated blocks,
      then `--emit-inventory --check` to confirm it reports `PASS INV`.
- [x] Read `git diff` on the regenerated files and confirm the only moved rows are
      `FormalSystem/Tactic/README.md`'s `FormulaViews.lean` line count (currently `128`) and
      `README.md`'s `dir=FormalSystem rows=totals` aggregate. A row moving for a file this task
      never touched is a sibling's delta, not this task's — report it rather than claiming it.
- [x] Confirm no deliverable file outside `specs/**` cites either message text or a view-row
      count that this task has made stale: `grep -rn "does not match a formula in this location"`
      and a `register_lview` count sweep both returned nothing outside `specs/**` at authoring
      time; re-run both.
- [x] Run the scoped touched-path check:
      `bash .claude/scripts/verify-touched.sh FormalSystem/Tactic/FormulaViews.lean Tests/BimodalTest/Automation/ProofModeBooleanTest.lean typst/generated/status.typ README.md FormalSystem/Tactic/README.md`. *(deviation: altered — ran with the renamed test path; 83 passed / 2 failed / 10 skipped of 95, both failures in `.claude/**` agent-system suites that read no file this task touched: see the summary's Verification section)*
      Report a red that names only files this task did not touch, or only pre-existing findings,
      as a recorded PASS with the findings enumerated — not as a blocker, and never as grounds to
      edit an out-of-scope file.
- [x] State explicitly, in both the summary and the handoff, that the complete gate set is
      deferred to the orchestration close (`/orchestrate`'s once-per-invocation batch gate stage)
      rather than run as this phase's own criterion.
- [x] Carry two follow-ups into the summary and handoff: the language-aware message
      (`same-state possibility requires TM⁺`), blocked here by `FormulaViews.lean`'s
      `assert_not_exists` on the judgment layer and routed to 969 or its own record; and the
      untested `motive is not type correct` class, covered by the conservative default but not by
      a test.
- [x] Recommend the context-extension the research report asks for —
      `context/project/lean4/patterns/tactic-exception-classes.md`, recording the
      `Core.tryCatch` / runtime-exception split — as a follow-up. Do not create it here: it lies
      outside this task's file scope and under the deployed-tree boundary.
- [x] Commit `README.md` and `FormalSystem/Tactic/README.md` by explicit file list.

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `FormalSystem/Tactic/README.md` - regenerated inventory row for `FormulaViews.lean`
- `README.md` - regenerated `dir=FormalSystem rows=totals` aggregate

**Verification**:
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports
  `PASS INV every generated inventory block is current, every hand-maintained one is exhaustive`
  (the baseline it reported at plan-authoring time on HEAD `a65e8d3c4`, so a red here is this
  task's).
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `lake build` and `lake build BimodalTest` are both green with no new linter warning.
- `bash .claude/scripts/verify-touched.sh` over the five touched paths passes, or its red is
  recorded with each finding shown to name a path outside this task's own set.
- The summary and the handoff both state that the complete gate set is deferred to the
  orchestration close, and both carry the two follow-ups and the context-extension
  recommendation.
- `git diff` across the whole task touches only the five declared paths plus `specs/**`.

## Testing & Validation

- [x] `lake build` green, no new linter warning.
- [x] `lake build BimodalTest` green, no new linter warning.
- [x] `lake build BimodalTest.Automation.ProofModeBooleanTest` green — both `#guard_msgs`
      assertions pass.
- [x] The wrong-shape message is byte-identical to the pre-task text.
- [x] A bare-variable `rfl` view reports its real cause, not the wrong-shape message.
- [x] The success path of `lunfold`/`lfold` is unchanged, with the restored state still usable
      (a probe closing with `lexact`).
- [x] No `sorry` and no new axiom introduced.
- [x] `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- [x] `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- [x] No file outside the five declared paths and `specs/**` is modified.

## Artifacts & Outputs

- `FormalSystem/Tactic/FormulaViews.lean` — `viewPattern?` and `patternOccurs` added;
  `applyView`'s loop classifying each caught failure and branching its final throw.
- `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` — two `#guard_msgs` negative tests and
  one `register_lview` probe view.
- `typst/generated/status.typ` — `formalsystem-line-count` and `tests-line-count` regenerated.
- `README.md`, `FormalSystem/Tactic/README.md` — regenerated inventory blocks.
- `specs/986_proof_mode_views_report_swallowed_view_error/summaries/01_report-swallowed-view-error-summary.md`
  — implementation summary, carrying the deferred-gate statement, the two follow-ups, and the
  context-extension recommendation.
- `specs/986_proof_mode_views_report_swallowed_view_error/.orchestrator-handoff.json` — carrying
  the same follow-ups.

## Rollback/Contingency

All work is confined to two Lean files and three generated files, so rollback is a path-scoped
revert of exactly those paths: `git checkout HEAD -- <path>` per file once the tree is otherwise
clean, or `git revert` of this task's commits if they have landed. Sibling 960 shares this working
tree, so the revert must be path-scoped and must never be a tree-wide `git reset --hard` or
`git clean -fd`. If a genuine rollback is needed while the tree is dirty, take a snapshot first
with `bash .claude/scripts/git-snapshot.sh 986` and then retry the path-scoped revert; for an
ordinary defensive checkpoint before the Phase 1 rewrite, use
`bash .claude/scripts/git-snapshot.sh 986 --no-revert`, which is durable without reverting the
working tree.

Partial-progress contingency by phase:
- **Phase 1 interrupted mid-rewrite** (helpers added, loop not, or the build red): do not commit.
  Revert `FormalSystem/Tactic/FormulaViews.lean` path-scoped and restart Phase 1 from its
  baseline capture. A half-rewritten loop is the one state that can make `lunfold` wrong rather
  than merely uninformative.
- **Phase 1 green but `--counts-only` red for a field this phase did not move**: this is a
  sibling's uncommitted `.lean` drift, not this task's. Commit with `--no-verify` only after
  confirming that attribution from the drifted field's direction, record the bypass in the issue
  log, and note it in the summary — CI's Check 2 remains the backstop.
- **Phase 2 interrupted**: Phase 1's commit stands on its own — the handler is correct and the
  build is green; only the assertions are missing. Resume at Phase 2 rather than reverting
  Phase 1.
- **Phase 2's measured message disagrees with the research report's three-line text**: write the
  measured text, not the report's. Record the divergence in the issue log and the summary; a
  toolchain-driven rewording is expected exposure, not a planning error.
- **Phase 3 finds an inventory row moved for an untouched file**: do not widen scope to chase it.
  Regenerate as instructed, report the extra row as a sibling's delta in the summary, and leave
  it.
