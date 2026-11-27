# Implementation Summary: Task #988

- **Task**: 988 - Fix scripts/readme-lint.sh reporting PASS in CI without checking stale dates
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T05:42:00Z
- **Completed**: 2026-11-27T06:20:00Z
- **Effort**: ~0.75 hours
- **Dependencies**: None
- **Artifacts**: plans/01_shallow-clone-skip-annotation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

All three deliverables from the task description are now satisfied. Two were already true on
this branch before this dispatch began and were verified, not re-implemented; the third —
making a shallow-clone `RESULT: PASS` lexically distinguishable from a full-history `RESULT:
PASS` — was implemented in `scripts/readme-lint.sh`, and `docs/development/CI_CD_PROCESS.md` was
corrected to match the gate's actual (already-correct) behavior, which it had been describing
incorrectly.

## What Changed

- `scripts/readme-lint.sh` — computes `SHALLOW_NOTE` once above the terminal gate
  (`" [stale-date check SKIPPED: shallow clone]"` when `SHALLOW_CLONE=1`, empty otherwise) and
  appends it to all three terminal `RESULT:` echo sites (both `FAIL` variants and `PASS`); the
  header comment's exit-code note documents the annotation.
- `docs/development/CI_CD_PROCESS.md` — corrected the "Check README Health Step" section's gating
  claim (Check 4 affects the exit code for a *new*, non-baseline finding, not merely
  informationally) and the Check 4 "distorted in CI" paragraph (the `build` job now checks out
  full history via `fetch-depth: 0`, so Check 4 runs there exactly as locally); replaced two stale
  hand-recorded counts with a pointer to the script's own summary block.

## Decisions

- Deliverables (1) (`fetch-depth: 0` on the `build` job) and (2) (the three named READMEs'
  `Last verified` stamps) were re-verified by direct measurement rather than inherited from the
  research report, per the plan's own re-validation requirement.
- `specs/state.json`'s `file_scope` for task 988 already included
  `docs/development/CI_CD_PROCESS.md` before this dispatch began; the plan's file_scope-widening
  task was satisfied vacuously and recorded as such.
- The shallow-clone positive/negative tests were run against a `git clone --depth 1 --no-local`
  fixture built in the session scratchpad, with the working-tree edited (uncommitted) script
  copied in before running — a plain `git clone` of a local repository only reflects committed
  objects, so testing the actual edit required this substitution.
- Stale hand-recorded counts in the CI/CD doc were replaced with a pointer to the script's own
  summary block rather than re-pinned numbers, since a pointer cannot drift out of date.

## Plan Deviations

- **Task 1.7** (commit `specs/state.json`) altered: no commit was made since `file_scope` already
  carried the required entry from an earlier commit; nothing new to stage.
- No other deviations; all phases followed the plan as written.

## Verification

- Build: N/A (shell script and prose only)
- Tests: `bash -n scripts/readme-lint.sh` exits 0; full-history run on this tree prints a bare
  `RESULT: PASS`; a genuinely shallow clone (scratchpad fixture) prints `RESULT: PASS
  [stale-date check SKIPPED: shallow clone]`; the same clone with a forced missing-date finding
  prints `RESULT: FAIL (0 new stale dates, 1 new missing dates) [stale-date check SKIPPED:
  shallow clone]`. `grep -niE "task [0-9]+|previously|no longer|used to|formerly"` over the
  edited doc returns no match.
- Files verified: Yes
- Scoped verification (Batch Gate Deferral, `verify-touched.sh`): 83 passed, 2 failed (NEW), 10
  skipped, 95 total. Both NEW failures attributed away as unrelated to this task's touched files
  — `test-orchestrate-batch-gate.sh` passed 65/65 on an immediate isolated re-run (a
  concurrency-induced flake against this shared multi-task batch's `specs/.gate-lock` mutex);
  `test-deploy-baseline-lib.sh` failed deterministically on 3 separate runs but on a gate1
  warm-cache-skip control case outside gate1's declared `.claude/{scripts,hooks,context}/...`
  corpus, which excludes both touched files — a standing, task-independent defect, recorded via
  `issue-record.sh` rather than fixed (out of this task's scope). The complete gate battery is
  deferred to the batch-level close per this dispatch's directive, not run independently here.

## Impacts

- A CI run whose checkout step is ever reduced below full history will now print a visibly
  annotated `RESULT:` line rather than a `RESULT: PASS` indistinguishable from a full pass,
  closing the structural blind spot the task description identified.
- `docs/development/CI_CD_PROCESS.md` now matches the gate's actual, already-correct behavior
  instead of actively reproducing the confusion this task existed to remove.

## Follow-ups

- None required by this task. A `README_LINT_REQUIRE_HISTORY=1` opt-in (hard-fail on a shallow
  clone rather than skip-and-annotate) was considered and deliberately excluded as a non-goal; it
  would re-open `.github/workflows/ci.yml` and belongs in its own task if wanted.
- `test-deploy-baseline-lib.sh`'s gate1 warm-cache-skip control-case failure is a standing,
  task-independent defect unrelated to this task's changes; it may be worth its own task if it
  persists.

## References

- Plan: `specs/988_readme_lint_stale_date_check_on_shallow_clones/plans/01_shallow-clone-skip-annotation.md`
- Research report: `specs/988_readme_lint_stale_date_check_on_shallow_clones/reports/01_shallow-clone-stale-date-fix.md`
- Progress: `specs/988_readme_lint_stale_date_check_on_shallow_clones/progress/phase-1-progress.json`,
  `phase-2-progress.json`, `phase-3-progress.json`
