# Implementation Summary: Task #997

- **Task**: 997 - Make check-header-attribution.sh rename-aware and resolve C16's roots-batch ceiling, and rule on the --no-build blind spot that hides C14 and C16 from CI
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T06:30:00Z
- **Completed**: 2026-11-27T07:04:32Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_rename-awareness-c16-roots-ci-coverage.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

All four plan phases landed as scoped, each closed with its own green commit. Phase 1 made
`scripts/check-header-attribution.sh` rename-aware (a single `-M --name-status` pass plus a
guarded ancestor-chain walk) and named the residual out-of-roots rename hole as a fourth STATED
LIMIT. Phase 2 reconciled `scripts/c16-roots-baseline.txt`'s six over-ceiling entries with
hand-added, justified rows. Phase 3 flipped CI's "Check module invariants" step to full mode
(dropping `--no-build`) and reconciled `scripts/verify-all.sh` and
`docs/development/CI_CD_PROCESS.md` with the measured cost. Phase 4 retired every remaining
local/CI-asymmetry claim in `scripts/check-module-invariants.sh` and
`docs/development/MODULE_INVARIANTS.md`.

## What Changed

- `scripts/check-header-attribution.sh` — step 2 switched from `--name-only` to `-M
  --name-status`; new step 2b builds a guarded rename-ancestor chain (`renames.tsv`/
  `ancestors.tsv`, path-reuse and cycle guards); step 3 consults the ancestor map; step 4's
  import-only filter diffs each sha against its recorded (possibly ancestor) path via a new
  `sha=path` token; added a fourth STATED LIMIT bullet for the out-of-roots rename boundary and
  updated the PERFORMANCE note.
- `scripts/c16-roots-baseline.txt` — six rows added (four under the new
  `BimodalTools.TheoremLibraryPipelineMain` root, two genuinely new test-module findings); the
  `# Baseline total:` comment re-derived to `249 finding(s) across 17 root(s)`.
- `.github/workflows/ci.yml` — "Check module invariants" step now runs
  `scripts/check-module-invariants.sh` in full mode: dropped `--no-build` from the `run:`
  command, `::group::` echo, and step name; dropped the `if: ${{ !cancelled() }}` guard;
  replaced the false "duplicate work" comment and the stale "Compile lean_exe roots" step
  comment; updated the `report` label (line count unchanged, `expected=11` confirmed intact).
- `scripts/verify-all.sh` — mirrored the same flip (command, comment, report label).
- `docs/development/CI_CD_PROCESS.md` — pipeline listing, runtime note, "Check Module
  Invariants Step" section, Runtime Budget table and sum, "Known Not-in-CI Gaps" section (now
  states the measured, all-green full-mode result rather than a stale four-check gap list), and
  the "Running CI Locally" section all reconciled with the flip and the measured ~4m37s /
  ~4m14s-delta cost.
- `scripts/check-module-invariants.sh` — C16's header block, C28's and C33's header notes, and
  the C16-roots cross-reference rewritten to state the current full-mode CI invocation rather
  than the retired "local/CI asymmetry" framing.
- `docs/development/MODULE_INVARIANTS.md` — the same asymmetry paragraph, the C28/C33/C34b
  table-row claims, and the line-473 negative-test narrative reconciled likewise.

## Decisions

- Rename lines attribute their sha to the file's NEW path in `triples.tsv` (the path it carries
  as of that commit); the OLD path's own authorship comes unaided from earlier commits that
  touched the file under that name. `renames.tsv` keeps the first (most recent, since `git log`
  is newest-first) edge per new path.
- CI drops `--no-build` on every run per the already-settled Prior Decision (research's ruling,
  ~4m14s added per run); this task's own Phase 3 re-measured the full-mode run as green apart
  from Phase 2's six now-resolved entries, closing the obligation that decision named — CI
  itself, not a local invocation, now executes the `RUN_BUILD`-gated half of
  `check-module-invariants.sh` (structurally: the `ci.yml` step itself no longer passes
  `--no-build`; this sandbox cannot trigger an actual GitHub Actions run to observe it directly).
- Avoided record-versioning language ("previously", "no longer", "used to") when rewriting
  `CI_CD_PROCESS.md`'s "Known Not-in-CI Gaps" section per
  `no-record-versioning-in-deliverables.md` — it states only the current, measured gap set.

## Plan Deviations

- **Phase 1** (re-measurement, not a deviation in approach): the plan's Scope Hypothesis
  asserted 21 old-side rename paths are also live files; re-measured today at 19 (the other
  three carried figures — 404, 447, 439 — all reconfirmed exactly). Guard correctness is
  count-independent and was verified directly (0 ancestor/live-file overlaps).
- **Task 2.4** altered: the plan's provisional post-edit baseline totals (`237` findings / `16`
  roots) were both wrong — correct re-derived totals are `249` findings / `17` roots.
  `BimodalLibTest` is a wholly new root key (no prior baseline row at all), not merely a new
  module under the existing `BimodalTest` root, so two new root keys land, not one; the plan's
  own task text explicitly called for re-deriving rather than trusting the arithmetic, which is
  what was done, cross-checked against the live sweep's own `--list` total.
- **Task 3.4** altered: also corrected `ci.yml:85-91`'s stale "skips C25 (and C1, C24)" claim in
  the *different* "Compile lean_exe roots" step's comment (same already-declared file, not a new
  file), since it made the same now-false claim the targeted "duplicate work" comment made.
- **Task 4.1** altered: the re-grep found two further in-scope stale sites beyond the three the
  plan named (`check-module-invariants.sh`'s C33 header and C16-roots cross-reference;
  `MODULE_INVARIANTS.md`'s C28/C33/C34b rows and line-473 narrative), corrected in scope. One
  further stale site, `scripts/warning-budget.py:9-11`, falls outside this task's declared
  `file_scope` and was deliberately left unedited — logged as a non-blocking follow-up issue
  rather than corrected, to avoid scope creep; the phase's own exact-string verification grep
  does not match it (the stale phrase wraps across a line break in that file).

## Verification

- Build: N/A (no `.lean` edits; `bash -n` parse checks on every edited shell script passed)
- Tests: Phase-scoped verification all green — Phase 1's empty bucket-list diff plus the
  positive/guard probes; Phase 2's `c16_roots_baseline.py` gate exit 0; Phase 3's full-mode
  `check-module-invariants.sh` exit 0 with zero `FAIL` lines, YAML parse, `expected=11` intact;
  Phase 4's full-mode and `--no-build` runs both exit 0, C9D zero task-citations, and the
  asymmetry-claim grep returns nothing. The final-phase `verify-touched.sh` gate ran (per the
  Batch Gate Deferral directive) and surfaced two unrelated, pre-existing `.claude/scripts/tests`
  failures (neither references any file this task touched) — logged as a non-blocking issue, not
  a regression.
- Files verified: Yes (all 7 declared `file_scope` paths touched, matching the progress files'
  `files_touched` union exactly)

## Impacts

- `check-header-attribution.sh` now recovers in-roots rename ancestry at the same single-pass
  cost, closing an unlisted false-negative channel without a per-file `--follow` loop.
- `scripts/c16-roots-baseline.txt` is back to a passing ceiling with six justified new rows.
- CI now executes C1, C2, C6, C14's `#print axioms` half, C16 (both halves), C24, C25, and C36b
  on every push and pull request — the same blind spot that let a stale C14 declaration pin
  survive unnoticed (commit `9090a7e2b`) is closed. Typical CI runtime rises from ~7-10 minutes
  to ~11-15 minutes.
- Every local/CI-asymmetry claim in the two files this task's `file_scope` names now agrees with
  the flipped wiring.

## Follow-ups

- `scripts/warning-budget.py:9-11` still asserts the retired local/CI asymmetry ("CI invokes
  `--no-build`, ... C2/C6/C24 are consequently not run in CI at all"); outside this task's
  declared `file_scope`, logged as a non-blocking issue for a future task to reconcile.
- The two `.claude/scripts/tests` failures surfaced by the final-phase `verify-touched.sh` gate
  (`test-deploy-baseline-lib.sh`, `test-orchestrate-batch-gate.sh`) are unrelated to this task
  but worth a separate look: the former reproduces standalone on an unrelated warm-cache
  gate-skip code path.

## References

- Plan: `specs/997_gate_coverage_rename_awareness_and_c16_roots/plans/01_rename-awareness-c16-roots-ci-coverage.md`
- Research: `specs/997_gate_coverage_rename_awareness_and_c16_roots/reports/01_rename_awareness_c16_roots_blind_spot.md`
- Progress: `specs/997_gate_coverage_rename_awareness_and_c16_roots/progress/phase-{1,2,3,4}-progress.json`
- Handoffs: `specs/997_gate_coverage_rename_awareness_and_c16_roots/handoffs/phase-{1,2,3,4}-handoff-*.md`
