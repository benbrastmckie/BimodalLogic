# Implementation Summary: Task #282

- **Task**: 282 - exhaustive_enumeration_by_default
- **Status**: [BLOCKED]
- **Started**: 2026-11-28T21:50:00-08:00
- **Completed**: 2026-11-28T22:15:00-08:00
- **Effort**: ~25 minutes
- **Dependencies**: 274 (bottleneck sweep — completed/archived)
- **Artifacts**: plans/01_exhaustive-enumeration-plan.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Ran the deferred c9 feasibility probe (plan Phase 2) and acted on its verdict. The probe
returned **NO-GO for c9 and, unexpectedly, NO-GO for c8 as well**: exhaustive enumeration at
either complexity exceeds this machine's RAM during the enumeration step itself, before any
labeling or disk write. The script's and both READMEs' stale feasibility claims were replaced
with the measured record, `run_c9` stays stratified as a settled choice, and the three
regeneration/publication phases are escalated as blocked rather than deferred again.

No Lean source was modified. The probe ran against the already-built
`.lake/build/bin/dataset_generator`.

### Items 1-4 re-validated at current locations

This summary replaces the 2026-07-14 one, whose Phase 1 citations are now stale: the tooling was
relocated out of `Theories/Bimodal/Automation/` (that directory no longer exists) into the
root-level `BimodalTools` library. Re-checked this dispatch:

- **0-sentinel defaults**: `BimodalTools/DatasetGeneratorMain.lean:509` (`maxFormulas : Nat := 0`)
  and `BimodalTools/FormulaEnumerator.lean:751` (same, doc "0 means no limit").
- **Guarded cap sites**: `BimodalTools/FormulaEnumerator.lean:1660, 1817, 1860, 1917` — every
  `.take params.maxFormulas` is gated on `params.maxFormulas == 0`. The earlier inventory listed
  five site groups ending at `:2299/:2302`; the file is now 2019 lines and the surviving four are
  the complete set (`grep -n '\.take'` audited in full).
- **Script tiers**: `run_c4`..`run_c8` all `--mode exhaustive` with no `--max-formulas`;
  c9/c11/c12 stratified with caps. Unchanged.
- **Help text**: `BimodalTools/DatasetGeneratorMain.lean:55` ("default: 0 = no limit") and `:959`
  prints "unlimited" when the cap is 0.

## What Changed

- `scripts/run_dataset_generation.sh` — `run_c9`'s NOTE replaced with the full measured
  feasibility record (per-level populations, the measured dedup pipeline, three walls with
  numbers). `run_c8`'s comment, banner, the file-header usage block, and the `--help` usage line
  all corrected: the tier's "~1.7M formulas at level 8, 60-90 min" premise is wrong by more than
  an order of magnitude, and c8 is now labelled NOT CURRENTLY RUNNABLE with the measured RSS
  requirement. The generator invocations themselves are byte-for-byte unchanged — c8 is still
  `--mode exhaustive` uncapped, c9 still stratified with quotas `8:30000,9:70000`.
- `data/README.md` — tier-table c8 row (`~500K+` / `~1-2 GB` → `not generated` / not runnable),
  the tier-mode note (now carries the measurement instead of "believed feasible … pending a
  probe"), the quickstart `c8` command line, and the generation-section c9 comment. Two
  task-number references in deliverable prose were removed in passing as a rules violation.
- `data/hf-dataset/README.md` — the `bmlogic-c8` row's "(partial)" label was **kept**, not
  dropped, and a note added explaining that c8 is a permanent partial slice and why. The step as
  planned assumed a successful regeneration would make the label obsolete.
- `specs/282_exhaustive_enumeration_by_default/plans/01_exhaustive-enumeration-plan.md` — phase
  markers and per-item deviation annotations.

**Not tracked by git**: `data/**` is entirely gitignored (`/data` at `.gitignore:108`; the prior
summary cited `:82`, which has since shifted), so both README edits above are local-only. The
2026-07-14 pass recorded this same constraint, so it is a standing condition of this task rather
than a new discovery. See Follow-ups.

## Decisions

- **Probe by reading the generator's own instrumentation, not by extending the benchmark
  harness.** Plan Phase 2 offered both branches. The direct probe was chosen because `file_scope`
  had been narrowed to exclude `BimodalTools/`, and because `EnumBenchmarkMain`'s
  `benchmarkExactComplexity` accumulates every level into one array — it would hit the same
  memory wall it was being asked to measure. Cost: 13 seconds.
- **The probe's own RSS cap kill is the finding, not a failed run.** The probe was launched with a
  7 GiB resident cap, a 15 GiB free-disk floor and a 40-minute wall. It tripped the RSS cap during
  level 7. That is the measurement: enumeration cannot reach level 8 on this hardware.
- **c9 retention is closed, not deferred.** Prior passes framed stratified c9 as a placeholder
  awaiting a probe. The probe has now run and the obstacle is hardware, not scheduling, so the
  documentation says settled rather than pending.
- **No estimate was adjusted to make a run look feasible, and the partial c8 was not relabelled
  exhaustive.**

## Plan Deviations

- **Phase 2, task 1** altered: ran a bounded direct probe instead of extending
  `EnumBenchmarkMain.lean`; the plan's own second branch. No `.lean` file modified.
- **Phase 2, task 2** altered: `--dry-run c9` only prints the command and cannot report a
  population. Ran the generator itself, bounded, and read its `[enum]` output.
- **Phase 2, task 3** altered: level 8 could not be enumerated at all, so L8/L9 populations are
  projected from the measured 8.96x per-level ratio rather than timed directly.
- **Phase 3** blocked: c8 exhaustive regeneration cannot start (see blocker entry in the plan).
- **Phase 4, GO branch** skipped: Phase 2 returned NO-GO.
- **Phase 5** excluded by its own conditional gate, exactly as the plan directs on NO-GO.
- **Phase 6, hf-dataset item** altered: "(partial)" kept and explained rather than dropped.
- **Phase 7** blocked: gate closed (no regenerated dataset), and external publication requires
  explicit user approval regardless.

## Verification

- Build: N/A — zero `.lean` files changed (`git diff --name-only HEAD -- '*.lean'` = 0). The
  probe exercised the existing `dataset_generator` binary directly.
- Sorry count: 0
- Vacuous count: 2 — `FormalSystem/Examples/TemporalStructures.lean:495` and
  `FormalSystem/Semantics/PointTransport.lean:215`, both pre-existing and untouched; this phase
  changed no Lean source, so the count is the unchanged baseline.
- Axiom count: 14 — likewise the unchanged baseline, not increased.
- Shell: `bash -n scripts/run_dataset_generation.sh` clean; `shellcheck -S warning` clean.
- Smoke: `--dry-run c8` still emits `--mode exhaustive` with no `--max-formulas`; `--dry-run c9`
  still emits stratified with quotas `8:30000,9:70000`. Behavior unchanged.
- Scoped gate (batch deferral): `verify-touched.sh --task-dir … scripts/run_dataset_generation.sh
  data/README.md data/hf-dataset/README.md` → 84 passed, 4 failed, 10 skipped. All four failures
  were inspected individually and none is attributable to this phase's touched paths:
  `test-lint-postflight-boundary` fails because `skill-meta/SKILL.md` and `commands/task.md` are
  absent (the stale `core` deploy this dispatch was warned about); `test-specs-artifact-corpus`
  flags 12 zero-length files, all `.gitkeep` placeholders under `specs/archive/**`;
  `test-return-meta-status-vocabulary` reports a missing extension-status registry entry
  (`assembled consulted`); `test-task-lookup-lib` is a harness-library suite untouched here. The
  full gate set is deferred to the once-per-batch close, not forgiven.
- Files verified: Yes

## Impacts

- Anyone reading `scripts/run_dataset_generation.sh`, `data/README.md` or the HF card now gets
  measured numbers instead of a stale estimate, and will not launch `c8` expecting a 60-90 minute
  run that cannot complete.
- The task's headline goal — "exhaustive enumeration by default" — is confirmed **already met in
  code** (0-sentinel default, guarded `.take` sites, no `--max-formulas` on exhaustive tiers) and
  re-validated at drifted locations after the tooling relocation. What is not achievable is
  *running* the exhaustive high tiers, which is a hardware limit, not a default-setting one.
- c8 is now documented as permanently partial, which changes what the published dataset card
  claims about its own coverage.

## Follow-ups

- **User decision required** before any further progress: accept partial c8 permanently; or
  re-engineer the enumerator to stream level-by-level to disk (and write compressed output) so
  peak RSS is one level rather than all of them; or run on a ≥96 GiB-RAM, ~300 GiB-free host; or
  convert c8 to stratified like c9. Options and measurements are in the Phase 3 blocker entry.
- `data/**` is gitignored, so this task's `data/README.md` and `data/hf-dataset/README.md` edits
  are untracked and will not reach a collaborator, CI, or a fresh clone. This has now been
  recorded by two consecutive passes of this task without being resolved; whether
  `data/README.md` should be tracked is a repository-policy call, not an implementation one.
- The c4-c7 record counts in the script's usage text and `data/README.md`'s tier table
  (`~500`/`~1,700`/`~5,000`/`~14,000`) are stale against the shipped metadata
  (806/6,028/39,790/1,646,512) by up to two orders of magnitude. Left alone deliberately: outside
  this task's subject and not settled by anything measured here.
- `sampleRandom` (`BimodalTools/FormulaEnumerator.lean:989`) does `deduped.take targetCount` with
  `targetCount := params.maxFormulas` and no 0-sentinel guard, so it would yield nothing under the
  unlimited default. Unreachable in exhaustive mode (random/stratified callers always pass an
  explicit cap), so it is a latent trap rather than a live bug.
- `dataset_generator` has no `--help` handler and its parser silently skips unrecognised flags, so
  `--help` starts a full default generation run writing to `data/bmlogic.jsonl`. This cost a
  clobbered local scratch file during this phase (recorded in `issues.jsonl`).

## References

- `specs/282_exhaustive_enumeration_by_default/plans/01_exhaustive-enumeration-plan.md`
- `specs/282_exhaustive_enumeration_by_default/reports/01_exhaustive-enumeration-default.md`
- `specs/282_exhaustive_enumeration_by_default/handoffs/phase-1-6-handoff-20260714.md`
- `scripts/run_dataset_generation.sh` — `run_c9`'s NOTE holds the measurement of record
