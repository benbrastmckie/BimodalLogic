# Implementation Summary: Task #282

- **Task**: 282 - exhaustive_enumeration_by_default
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T21:50:00-08:00
- **Completed**: 2026-11-28T23:40:00-08:00
- **Effort**: ~25 minutes probe + ~20 minutes closure
- **Dependencies**: 274 (bottleneck sweep — completed/archived)
- **Artifacts**: plans/01_exhaustive-enumeration-plan.md, summaries/01_exhaustive-enumeration-summary.md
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

### Terminal closure (2026-11-28, second dispatch)

The blocking decision the probe raised has been answered: accept the shipped partial c8 and
stratified c9 as **permanent**, with zero further work. The three alternative routes the probe
identified — re-engineering the enumerator to stream level-by-level to disk, running on a host
with >= 96 GiB RAM and ~300 GiB free, or converting c8 to stratified like c9 — were explicitly not
chosen, are each new scope this task never carried, and none was absorbed. Nothing was
regenerated, no enumerator change was made, and c8 was not converted to stratified.

Plan Phases 3 and 7 are therefore closed as `[COMPLETED WITH EXCLUSIONS]` with full
`#### Reasoned Exclusions` records (Phase 5, already exclusion-closed by the probe dispatch, gained
the record its marker requires but lacked). All seven phases are now terminal and the task has no
residual work a future dispatch would resume — which is the defining difference between a reasoned
exclusion and a deferral.

**Carried-figure check.** The dispatch's premise-re-validation extracted one line from the task
description: the 2026-09-28 SCOPE NARROWED note claiming `file_scope`'s three directory-wide
entries were dropped and `scripts/run_dataset_generation.sh` added. Checked against live
`specs/state.json`: `file_scope` is exactly
`["scripts/run_dataset_generation.sh", "data/README.md", "data/bmlogic-c8.json",
"data/bmlogic-c9.json", "data/hf-dataset/README.md"]` — five entries, the script present, and no
`BimodalTools/`, `FormalSystem/Automation/` or `Tests/BimodalToolsTest/` entry. The description is
confirmed accurate and unchanged. This matters for one decision below: the `--help` defect lives in
`BimodalTools/DatasetGeneratorMain.lean`, outside that scope, so it is recorded as a follow-up
rather than fixed here.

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
  markers and per-item deviation annotations. The closure dispatch additionally: flipped Phases 3
  and 7 from `[BLOCKED]` to `[COMPLETED WITH EXCLUSIONS]` with full `#### Reasoned Exclusions`
  tables; added the record Phase 5's existing marker required; added a TERMINAL OUTCOME paragraph
  to the Overview so the plan's own definition-of-done no longer contradicts its phase closures;
  and repaired a latent phase-accounting defect (below).
- **Phase-heading accounting repair** (same file): three headings carried a parenthetical *after*
  the status marker (`### Phase 3: ... [BLOCKED] (long-running)`). Measured against the committed
  plan, `update-task-status.sh`'s `count_plan_phases()` saw `TOTAL=4 DONE=4` for a seven-phase
  plan, and `nonconforming_phase_headings()` flagged all three — a combination that makes the
  count INCONCLUSIVE and would have refused the `[IMPLEMENTING]` -> `[COMPLETED]` write. Moving
  each parenthetical before the marker gives `TOTAL=7 DONE=7` with zero non-conforming headings.
  `validate-artifact.sh ... plan` now reports `[PASS] ... (0 warning(s))`, down from 7; the
  five phases that lacked `**Verification Tier**` and the one that lacked `**Files to modify**`
  were filled in from their own recorded edit footprints.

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
- **Exclusion-closure rather than a fourth marker.** With the blocker made permanent by decision,
  `[BLOCKED]` became the wrong marker (it reads as "stalled, resumable") and `[COMPLETED]` would
  have been false. `[COMPLETED WITH EXCLUSIONS]` is exactly right: this plan is a textbook
  decision-gate/contingency-branch shape — Phase 2 is the gate, Phase 4 the contingency that ran,
  Phases 3/5/7 the bypassed branch — and all five admission conditions hold (deliberate decision,
  enumerated items, stated reasons, measured evidence, no residual work). The measurements landed
  in the Evidence column rather than dissolving into prose.
- **The `--help` defect is recorded, not fixed.** It lives in
  `BimodalTools/DatasetGeneratorMain.lean`, outside this task's five-entry `file_scope`, and this
  task's whole remaining act was an honest closure. Fixing a parser in a module this task never
  declared would be scope creep at the exact moment the task is being closed for scope reasons.
  Full detail in Follow-ups, with the file, the construct, and the symptom.

## Plan Deviations

- **Phase 2, task 1** altered: ran a bounded direct probe instead of extending
  `EnumBenchmarkMain.lean`; the plan's own second branch. No `.lean` file modified.
- **Phase 2, task 2** altered: `--dry-run c9` only prints the command and cannot report a
  population. Ran the generator itself, bounded, and read its `[enum]` output.
- **Phase 2, task 3** altered: level 8 could not be enumerated at all, so L8/L9 populations are
  projected from the measured 8.96x per-level ratio rather than timed directly.
- **Phase 3** exclusion-closed: c8 exhaustive regeneration cannot start on this hardware
  (~65 GiB resident required, measured) and the project has accepted the shipped partial as
  permanent. Four items enumerated with reasons and evidence in the plan's Phase 3
  `#### Reasoned Exclusions`. Previously `[BLOCKED]`.
- **Phase 4, GO branch** skipped: Phase 2 returned NO-GO.
- **Phase 5** excluded by its own conditional gate, exactly as the plan directs on NO-GO; the
  closure dispatch added the `#### Reasoned Exclusions` record its marker requires.
- **Phase 6, hf-dataset item** altered: "(partial)" kept and explained rather than dropped.
- **Phase 7** exclusion-closed: gate closed (no regenerated dataset exists or will exist), and
  external publication requires explicit user approval regardless. Previously `[BLOCKED]`.
- **Plan heading grammar** altered in passing: three phase headings were reordered to put the
  status marker last, repairing the phase-accounting defect described under What Changed. Not a
  plan step — a defect found while editing those same headings.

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
- Scoped gate (batch deferral), probe dispatch: `verify-touched.sh --task-dir …
  scripts/run_dataset_generation.sh data/README.md data/hf-dataset/README.md` → 84 passed,
  4 failed, 10 skipped. All four failures were inspected individually and none is attributable to
  that phase's touched paths: `test-lint-postflight-boundary` fails because `skill-meta/SKILL.md`
  and `commands/task.md` are absent (the stale `core` deploy that dispatch was warned about);
  `test-specs-artifact-corpus` flags 12 zero-length files, all `.gitkeep` placeholders under
  `specs/archive/**`; `test-return-meta-status-vocabulary` reports a missing extension-status
  registry entry (`assembled consulted`); `test-task-lookup-lib` is a harness-library suite
  untouched there.
- Scoped gate (batch deferral), closure dispatch: `verify-touched.sh --task-dir … ` over this
  dispatch's four touched paths (`plans/01_exhaustive-enumeration-plan.md`,
  `summaries/01_exhaustive-enumeration-summary.md`, `.return-meta.json`,
  `.orchestrator-handoff.json`) → **18 passed, 7 failed (0 expected, 7 NEW), 5 skipped, 30 total**,
  exit 1. Each failure was opened individually and **none is attributable to this dispatch's
  touched paths**, all four of which lie under `specs/282_exhaustive_enumeration_by_default/`:
  - Four (`test-gate-out-repair-reporting`, `test-orchestrate-build-dispatch`,
    `test-postflight-deploy-gate`, `test-redeploy-checkpoint-promotion`) fail with
    `ERROR: <file> not found (mode=source-store): .../agent-system/extensions/core/...`. This
    repository has no local `agent-system/extensions/` tree — `.claude-extensions.json` resolves
    core's `source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`. Five
    sibling suites with the identical dependency correctly emit `[SKIP]` ("requires a local
    `agent-system/extensions/` source store"); these four lack that guard. Recorded in
    `issues.jsonl` as a harness gap in the core extension's own suites, not fixable from here.
  - `test-lint-postflight-boundary`: same class — `skill-meta/SKILL.md` and `commands/task.md`
    not found at any candidate path.
  - `test-specs-artifact-corpus`: the failing assertion is "12 of 8439 files … are zero-length",
    and all 12 are `.gitkeep` placeholders or one stray `state.json` under `specs/archive/**`.
    This suite *does* read this dispatch's paths, and the assertion that covers them —
    "all 129 declared artifact path(s) in `specs/state.json` exist on disk" — **passed**, as did
    both JSON/JSONL parse assertions over active task directories.
  - `test-return-meta-status-vocabulary`: a missing extension-status registry entry
    (`assembled consulted`), unchanged from the probe dispatch; 43 of 44 assertions pass.
  No new OWED row was written to `records/full-sweep-owed.jsonl` for this dispatch, so every
  touched path was reached by the narrowing form. The full gate set is deferred to the
  once-per-batch close, not forgiven.
- Plan artifact: `validate-artifact.sh … plan` → `[PASS] plan artifact is valid (0 warning(s))`.
  Phase accounting `TOTAL=7 DONE=7`, zero non-conforming headings (was `TOTAL=4 DONE=4` with three
  non-conforming on the committed plan — see What Changed).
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

- ~~User decision required~~ **RESOLVED (2026-11-29T06:59:52Z,
  `specs/282_exhaustive_enumeration_by_default/.decisions.json` cycle 3)**: accept the shipped
  partial c8 and stratified c9 as permanent, zero further work. This is a closure, not a deferral
  — the other three routes (stream-to-disk enumerator rewrite, >= 96 GiB host, c8 to stratified)
  were considered and declined, and none should be revived under this task's number. Should the
  project later want exhaustive high tiers, that is a new task with new scope, and the measured
  numbers in the plan's Phase 2 and Phase 3 records are its starting evidence.
- `data/**` is gitignored, so this task's `data/README.md` and `data/hf-dataset/README.md` edits
  are untracked and will not reach a collaborator, CI, or a fresh clone. Re-confirmed this
  dispatch: `git check-ignore -v data/README.md data/hf-dataset/README.md` → `.gitignore:108:/data`
  for both, and `git status --short -- data/` is empty. This is the repository's own
  configuration, not a staging failure — those two edits are real on disk and will never appear in
  a commit, so no commit from this task should be read as having landed them. Of Phase 6's three
  realignment targets only `scripts/run_dataset_generation.sh` is committable, and it landed at
  `21c689835`. Three consecutive passes of this task have now recorded the constraint without
  resolving it; whether `data/README.md` should be tracked is a repository-policy call, not an
  implementation one.
- The c4-c7 record counts in the script's usage text and `data/README.md`'s tier table
  (`~500`/`~1,700`/`~5,000`/`~14,000`) are stale against the shipped metadata
  (806/6,028/39,790/1,646,512) by up to two orders of magnitude. Left alone deliberately: outside
  this task's subject and not settled by anything measured here.
- `sampleRandom` (`BimodalTools/FormulaEnumerator.lean:989`) does `deduped.take targetCount` with
  `targetCount := params.maxFormulas` and no 0-sentinel guard, so it would yield nothing under the
  unlimited default. Unreachable in exhaustive mode (random/stratified callers always pass an
  explicit cap), so it is a latent trap rather than a live bug.
- **`dataset_generator` argument-parser defect — carried forward, with the exact site.** Not
  fixed here: the file is outside this task's five-entry `file_scope` (see the carried-figure check
  in the Overview), and this task's remaining act was a closure.
  - **File**: `BimodalTools/DatasetGeneratorMain.lean`.
  - **Construct 1 — silent catch-all**: `parseCLIArgs`'s inner `go` ends with
    `| _ :: rest, acc => go rest acc`, which discards any unrecognised token and continues rather
    than erroring. A typo'd flag is therefore indistinguishable from a correct one at the CLI.
  - **Construct 2 — no help case**: `go` has no `"--help"` or `"-h"` arm, so `--help` falls
    through construct 1 into `main`'s generation path.
  - **Symptom**: `dataset_generator --help` starts a full default run — `maxComplexity := 5`,
    `mode := .exhaustive`, `maxFormulas := 0` (unlimited) — and writes to `CLIArgs.output`'s
    default `data/bmlogic.jsonl`, truncating whatever is there (`IO.FS.Handle.mk outputPath .write`
    in `writeDatasetJSONL`). It clobbered that untracked local scratch file during the probe
    dispatch. Recorded in `issues.jsonl`.
  - **Aggravating factor**: the module docstring already documents the full CLI surface
    (`## CLI Usage`, including the `--output PATH … (default: data/bmlogic.jsonl)` line), so the
    help text a `--help` arm should print exists — it simply has no way to be reached.
  - **Fix shape** (for whoever takes it): add a `"--help" :: _, acc` arm that prints the usage
    block and exits, and change construct 1 to fail loudly on an unrecognised token instead of
    skipping it. Both are confined to that one file.

## References

- `specs/282_exhaustive_enumeration_by_default/plans/01_exhaustive-enumeration-plan.md`
- `specs/282_exhaustive_enumeration_by_default/reports/01_exhaustive-enumeration-default.md`
- `specs/282_exhaustive_enumeration_by_default/handoffs/phase-1-6-handoff-20260714.md`
- `scripts/run_dataset_generation.sh` — `run_c9`'s NOTE holds the measurement of record
