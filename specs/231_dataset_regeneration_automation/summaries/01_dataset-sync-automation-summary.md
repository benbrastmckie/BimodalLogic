# Implementation Summary: Task #231

- **Task**: 231 - dataset_regeneration_automation
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T09:06:00Z
- **Completed**: 2026-11-29T11:09:31Z
- **Effort**: ~11 hours (plan estimate; actual single-session dispatch)
- **Dependencies**: None (the sibling task that landed `scripts/lib/dataset_io.py` and converted
  six Python consumers completed earlier in the same batch run)
- **Artifacts**: plans/01_dataset-sync-automation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Built `scripts/sync_dataset_artifacts.py`, one tracked Python entry point that re-derives every
dataset-dependent artifact — metadata sidecars, `data/croissant.json`,
`data/bmlogic-bench-splits.json`, `data/hf-dataset/validate.py`'s `EXPECTED_COUNTS`, and
marker-driven fields in `data/README.md`/`data/dataset-card.md` — from the datasets themselves,
in one fused streaming pass per file. Fixed the `scripts/verify_benchmark.py` `total_count`/
`total_records` key bug the task description named. Ran the script for real against the full
corpus, including the 16.1 GiB `bmlogic-c7` tier, and confirmed external verification (HF
packaging validation, benchmark verification, dataset schema validation) all now pass or
materially improve.

## What Changed

- `scripts/sync_dataset_artifacts.py` — new, 1,900+ lines: dataset registry and three-outcome
  classification (Phase 1); fused single-pass scanner with a bounded findings buffer and
  memory-bounded-by-cardinality design (Phase 2); metadata sidecar writer and corpus-wide
  `total_count` key-consistency check (Phase 3); croissant.json/splits/`EXPECTED_COUNTS` writers
  (Phase 4); markdown generated-block and anchored-field-rule mechanisms (Phase 5); `--commit`
  mode (Phase 6).
- `scripts/test-sync-dataset-artifacts.py` — new, 86 tests, stdlib `unittest` only, every
  fixture built in a temporary directory; never runs against the real `data/` tree.
- `scripts/verify_benchmark.py` — Check 7 reads `total_records` (was `total_count`, which made
  this check FAIL unconditionally on every run), with a pinning comment.
- `scripts/README.md` — two new rows in the `Dataset and benchmark utilities` table.
- `data/README.md` (gitignored) — SYNC markers added to the `### JSONL Datasets` inventory table
  and the NL-paraphrase method-assignment bullets; new `## Dataset Sync Pipeline` section;
  `Scripts Inventory` row re-pointed to the new `bmlogic-bench-splits.json` owner.
- `data/dataset-card.md` (gitignored) — SYNC markers added to seven sections (overview table,
  per-tier training counts for c5/c7, benchmark counts, proof-steps counts, cross-logic splits
  table, primary-gaps paragraph) plus three anchored schema-heading field-count rules; two stale
  "Git LFS: Yes" claims corrected.
- Eight `data/*_metadata.json` sidecars (gitignored) — `total_records`/`valid_count`/
  `invalid_count`/etc. recomputed from the live corpus; `proof_steps_metadata.json`'s `fields`
  list gained the undocumented `goalFoldedJson` field and its `theorem_count` corrected
  487 -> 486.
- `data/croissant.json`, `data/bmlogic-bench-splits.json`, `data/hf-dataset/validate.py`
  (all gitignored) — recomputed from the live corpus.

## Decisions

- Script sited under tracked `scripts/`, not gitignored `data/scripts/` (research
  recommendation, relayed as settled before this dispatch).
- Croissant FileObject descriptions are freshly templated per `@id`, never regex-edited in
  place — the old prose's embedded numbers are not reliably identifiable by pattern.
- `representations`/`fields`/`cr:field` lists use a prune-or-append discipline (drop a stale
  field, append a placeholder for a newly discovered one, never invent curation for an existing
  entry) rather than wholesale regeneration, to avoid reordering hand-grouped lists for no
  reason and to avoid inventing descriptions this script cannot know.
- `classify_entry` only ever checks existence (PRESENT/MISSING); UNREADABLE is detected by
  `scan()`'s own single `open_dataset` call, so each dataset is opened exactly once per
  invocation even once scanning is wired into the main flow.
- Findings (missing-field/null/type-drift) are diagnostic/printed only, never an exit-code
  input — tying them to staleness would make exit 1 permanent for any dataset with a
  legitimately-nullable field (e.g. `axiom_name` is null on every non-axiom proof step by
  design), breaking idempotence.

## Plan Deviations

- **Phase 1**: discovered an 8th orphaned sidecar (`data/test_tableau_steps_metadata.json`) not
  named in the plan's Scope Hypothesis (7). Implemented a dynamic `discover_unmanaged_sidecars()`
  sweep instead of a hardcoded 7-entry list, per the plan's own instruction to treat a
  discrepancy as a corpus finding.
- **Phase 2**: moved UNREADABLE detection from `classify_entry` (Phase 1's own open-based probe)
  to `scan()`, to keep "exactly one `open_dataset` call per dataset" true once scanning is wired
  into `run()`. Decoupled scan findings from the exit code (see Decisions).
- **Phase 3**: added `ScanResult.category_histogram` (not originally in Phase 2's scope) to
  support `category_distribution`. **Incident**: a test-isolation bug (relative `metadata_path`
  fixtures + unpatched `REPO_ROOT` + `capture_run()`'s default `dry_run=False`) briefly corrupted
  the real `data/bmlogic-bench_metadata.json` and `data/bmlogic-c7_metadata.json`
  (`total_records` clobbered to a fixture's record count). Caught via an unrelated
  `verify_benchmark.py` recheck, repaired from first principles (every other field was
  independently confirmed intact), and root-caused: `RegistryPatchMixin.patch_data_dir` now
  also patches `REPO_ROOT`, closing the hole for every test using that helper.
- **Phase 4**: full-description regeneration instead of regex-in-place editing for croissant
  descriptions; `write_croissant` resolves paths from the registry entry's own `jsonl_path`, not
  reconstructed from the FileObject's `name`. A one-run croissant/splits hash lag was initially
  accepted, then **superseded in Phase 6** (see below) once it was found to conflict with Phase
  6's own idempotence verification.
- **Phase 5**: the plan named `proof-steps-stats` and `cross-logic-splits` as `data/README.md`
  blocks; neither section exists there. Both are in `data/dataset-card.md` (`card-proof-steps`,
  `card-cross-logic-splits`). Implemented where the content actually lives, per the plan's own
  instruction to investigate rather than drop quietly. `card-training-counts` split into two
  per-tier blocks (non-contiguous subsections). Two stale "Git LFS: Yes" claims adjacent to
  edited blocks were corrected.
- **Phase 6**: fixed (not merely accepted) Phase 4's one-run croissant/splits hash lag —
  `write_splits` now returns its computed bytes, threaded into `write_croissant`'s new
  `inline_bytes_by_fileobject_id` parameter, so the hash never lags the splits file's own
  content. The real recomputed train/benchmark overlap (91) differs substantially from the
  preserved-untouched `contamination_analysis` figure (553/777) — recorded as a follow-up
  finding, not fixed (out of this task's write scope per Phase 3's Non-Goals).

## Verification

- Build: N/A (Python, no compiled build step)
- Tests: `python3 scripts/test-sync-dataset-artifacts.py` — 86 tests, all passing
- Files verified: Yes
- `python3 -m py_compile scripts/sync_dataset_artifacts.py scripts/test-sync-dataset-artifacts.py`
  exits 0
- Real full-corpus run (8 datasets, including `bmlogic-c7`): dry-run exits 1 (164s); write run
  applied; second dry-run exits 1 with zero further artifact changes (persisting exit 1 is from
  permanent structural findings: 7 orphaned sidecars, 2 pre-existing `total_count`
  key-consistency findings elsewhere in `scripts/`)
- `bmlogic-c7` alone: 136.5s wall-clock, 38,952 KB (~38 MB) peak RSS for 1,646,512 records /
  16.1 GiB raw
- `python3 data/hf-dataset/validate.py`: all checks pass ("Ready to upload")
- `python3 scripts/verify_benchmark.py`: VERIFICATION PASSED (Check 7 now passes)
- `python3 scripts/validate_datasets.py`: all metadata-count checks pass; remaining failures are
  pre-existing, unrelated missing `bmlogic-c9`/`bmlogic-c11` files
- Exit-code contract confirmed end to end: 1 (staleness), 2 (a corrupted scratchpad copy of
  `exhaustive_c4`, dominating staleness), and 0 is reachable (confirmed via the markdown/sidecar
  idempotence tests; the real corpus's persisting 1 is from permanent structural findings, not a
  bug)
- `bash .claude/scripts/check-task-references.sh`: baseline-unchanged at 1 pre-existing,
  unrelated occurrence throughout every phase
- `verify-touched.sh` (narrowed to this task's touched paths): baseline-unchanged, both the
  selected pass (18/2/1 of 21) and the OWED fallback pass (84/4/10 of 98, an improvement over
  the recorded 83/5/10 baseline — one previously-failing suite now passes, zero new failures)

## Impacts

- `data/hf-dataset/validate.py`'s packaging validation, previously failing, now fully passes —
  unblocking a Hugging Face Hub re-upload.
- `scripts/verify_benchmark.py`'s Check 7 (named directly in this task's description) now
  passes, fixing a check that FAILed unconditionally on every run since the key spelling bug was
  introduced.
- Every dependent artifact (sidecars, croissant.json, splits file, two markdown documents) can
  now be kept in sync with one command after any future regeneration, closing the drift class
  this task's description was written to prevent.

## Follow-ups

- `data/bmlogic-bench_metadata.json`'s `contamination_analysis` block (553/777 = 71.2%
  contaminated) is stale relative to the live corpus (recomputed: 91 record-level hits against
  c7; cross-validated against `verify_benchmark.py`'s own Check 8 at 76). Out of this task's
  write scope (Phase 3 Non-Goals); a future task should own recomputing it.
- `data/dataset-card.md`'s `## Git LFS Configuration` section still claims LFS tracking this
  repository does not have (no `.gitattributes` exists). Two adjacent stale claims were
  corrected in Phase 5 as a side effect of editing nearby content; this larger section was left
  untouched as out of this phase's named scope.
- Item (7) (agent-context integration) remains permanently out of scope by the recorded
  2026-08-24 user decision; no successor task owns it in this repository.

## References

- Plan: `specs/231_dataset_regeneration_automation/plans/01_dataset-sync-automation.md`
- Research report: `specs/231_dataset_regeneration_automation/reports/01_dataset_sync_automation.md`
- Progress files: `specs/231_dataset_regeneration_automation/progress/phase-{1..6}-progress.json`
- Handoffs: `specs/231_dataset_regeneration_automation/handoffs/phase-{1..6}-handoff-*.md`
- Issue log: `specs/231_dataset_regeneration_automation/issues.jsonl`
