# Implementation Summary: Task #604

- **Task**: 604 - support_zstd_compressed_jsonl_datasets
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T07:35:00Z
- **Completed**: 2026-11-29T09:05:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 631 (complete), 632 (complete)
- **Artifacts**: plans/01_zstd-dataset-io-support.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`data/bmlogic-c7.jsonl` exists on disk only as `data/bmlogic-c7.jsonl.zst` (152 MiB compressed,
16.1 GiB raw, 1,646,512 records), so every consumer that hardcoded the plain path was broken.
One shared helper — `scripts/lib/dataset_io.py` — now resolves a logical `.jsonl` path to
whichever of `.jsonl`/`.jsonl.zst` exists and streams it with the decompressor's exit status
actually checked; six Python consumers, two `data/hf-dataset/` tools and two shell drivers are
routed through it or through its inline shell counterpart. Nothing decompresses to a temporary
file: 17-19 GB free on a 96%-full volume cannot hold the raw bytes. All six phases are complete;
Phase 5 carries two reasoned exclusions.

The headline numbers: `scripts/validate_datasets.py` went from 19 errors to **7** bare and from
11 to **1** with `--skip-missing`, matching the plan's per-class target residues exactly, with c7
newly validated through the `.zst`. No Lean source was changed, by design.

## What Changed

Committed (`scripts/**`, `.gitignore`, `specs/**`):

- `scripts/lib/dataset_io.py` — **new**. `resolve_dataset_path`, `dataset_exists`,
  `open_dataset`, `count_records`, accepting `str` or `Path`. Guarded `zstandard` import, `zstd`
  CLI fallback, and an exit-status check on close that accepts only `0` and the SIGPIPE codes
  (`-13`, `141`) a deliberate early `break` produces.
- `scripts/README.md` — one row in the `## lib/ helper modules` table.
- `scripts/validate_datasets.py` — helper-routed at all four dataset-level sites; `count_lines` +
  `read_first_last` folded into one streamed `scan_dataset` pass; the gitignore assertion
  inverted (a final dataset BEING ignored is correct); the Git LFS block deleted outright; the
  `expected_files` inventory made `.zst`-aware via `resolve_dataset_path`; storage posture
  recorded in the module docstring.
- `scripts/curate_benchmark.py`, `scripts/verify_benchmark.py`, `scripts/validate_benchmark.py`,
  `scripts/curate_very_hard_plus.py`, `scripts/validate_c5_dataset.py` — all 16 dataset-level
  read/exists sites routed through the helper (4/4/4/2/2, matching the plan's Scope Hypothesis
  exactly). Three of them carry a new comment flagging their accumulate-every-record memory
  shape.
- `scripts/run_dataset_generation.sh` — inline `dataset_resolve`/`dataset_stream`/`dataset_scan`;
  single-pass `validate_output`; `.zst`-aware `detect_resume` that treats a compressed artifact
  as COMPLETE; a refusal to regenerate over one without `--force-compressed-overwrite`; a
  verified post-validation `compress_output` step reached through a new `finalize_output` that
  replaced eight duplicated `validate_output`/`cleanup_checkpoint` pairs.
- `scripts/export-training-data.sh` — the same inline helpers; single-pass `validate_jsonl`; the
  bare `wc -l < data/proof_steps.jsonl` in `write_version_file` resolved too.
- `.gitignore` — explicit `data/*.jsonl.zst` beside the existing `data/*.jsonl`.
- `specs/604_.../records/context-followup.md` — **new**. The source-store context-file follow-up.

Performed on disk but **carried by no commit** — `data/` is gitignored at `.gitignore:112:/data`
and `git ls-files data/hf-dataset/` is empty, so none of this reaches CI or a clone:

- `data/hf-dataset/upload.py` — c7 `expected_records` 77272 → 1646512; `load_config` routed;
  the `Dataset.from_list` memory shape flagged; the `bmlogic-c8` partial config arm retired.
- `data/hf-dataset/validate.py` — c7 expected count corrected; `check_jsonl_file` and the YAML
  frontmatter data-file check routed; the `bmlogic-c8` partial arm retired.
- `data/hf-dataset/README.md` — the `bmlogic-c8` partial entry removed from the YAML frontmatter.
- `data/hf-dataset/data/bmlogic-c7.jsonl.zst` — **new** symlink → `../../bmlogic-c7.jsonl.zst`,
  replacing the dangling `bmlogic-c7.jsonl`.
- `data/hf-dataset/data/bmlogic-c8-clean.jsonl.partial` — dangling symlink removed.
- `data/README.md` — c7 row corrected to 1,646,512 / 152 MiB / 16.1 GiB; a Storage Posture
  section added; two further stale c7 figures (`~14K formulas, ~1 min`, `49,904 records`)
  corrected.

## Decisions

- **`-f` on every `zstd -dc` invocation is required, not defensive.** `zstd` refuses to read a
  symbolic link — `Warning : <path> is a symbolic link, ignoring`, exit 1 — even for `-dc` where
  no output file exists, and `data/hf-dataset/data/` is built entirely from symlinks. The
  `zstandard` Python route has no such restriction, so the defect lives in the CLI alone, which
  is the only route available on this host.
- **The c7 symlink is named `bmlogic-c7.jsonl.zst`, not `bmlogic-c7.jsonl`.** The helper
  dispatches on the resolved path's suffix, so the plan's literal suggestion — a `.jsonl`-named
  symlink pointing at zstd bytes — resolves to itself, takes the plain-open branch and reads
  compressed bytes as UTF-8. Demonstrated before correcting (`UnicodeDecodeError`, 0xb5 at
  position 1). Every config's `file` field stays spelled `data/bmlogic-c7.jsonl`.
- **Compression verifies before it deletes.** The plan specified `zstd ... --rm`, which deletes
  the source within the same invocation. Implemented instead as: compress, stream the archive
  back, compare against the pre-compression count, and remove the plain file only then. Tested by
  forcing a count mismatch — the plain file survived and the bad archive was removed.
- **Compression is threshold-gated** (`COMPRESS_MODE` auto/always/never, 1 GiB default, with
  `--compress`/`--no-compress`). Unconditional compression would silently delete small plain
  tiers like the 20 MB `data/bmlogic-c5.jsonl`, which the disk pressure does not call for.
- **The roadmap gate's "Lean executables reaching compressed data" clause is discharged by
  absence.** No Lean executable reads a large dataset, so there is nothing for one to reach. The
  capability was separately proven available (compiled `IO.Process` probes) and deliberately not
  used; generators keep writing plain `.jsonl` so their checkpoint and append-resume survive a
  non-appendable single frame.

## Plan Deviations

- **Phase 2 timing criterion** altered: the plan's "~12 s" for a c7 pass is a *strip-only* pass.
  A parse-and-validate pass measures **158.7 s**. The criterion was discharged as ONE pass of
  158.7 s against the old two-pass shape's ~317 s. (The 12 s figure turned out to be exactly
  right for the shell/awk pass that Phase 4 uses — measured at 12 s.)
- **Phase 2 `grep -c 'git lfs track'` criterion**: the comment left in place of the deleted block
  originally quoted that command literally and tripped the grep. Reworded to say the same thing
  without the literal string; the criterion now reads 0 and no LFS invocation remains.
- **Phase 3 `--help` criterion** altered: the premise is false. `verify_benchmark.py` and
  `validate_c5_dataset.py` contain no argparse — the first ignores `argv` entirely and `--help`
  falls through into a full read-only verification run, the second reads `argv[1]` as a filename.
  Discharged instead by executing all five module bodies via `importlib` and asserting the helper
  names are bound. All five pass.
- **Phase 3 full-c7 `validate_c5_dataset.py` criterion** altered: unmeetable for a memory reason
  the plan did not notice. Three of the five consumers accumulate every record into a Python
  list — the same shape the plan already flags for `upload.py`. Measured 4.0 GiB peak RSS for
  50,000 real c7 records, extrapolating to ~132 GiB for 1,646,512, against 30 GB RAM + 31 GB
  swap. Discharged on a `.zst`-only logical path carrying 50,000 real c7 records (resolution,
  streaming and parsing all succeeded, all 25 fields present, no "file not found"); the
  1,646,512 count is independently verified by `count_records` and `validate_datasets.py`.
- **Phase 3 `curate_benchmark.py` real-input run** altered: discharged via a direct `load_pools`
  probe, because its real `--deep` input is c7 (same accumulate shape) and it WRITES
  `data/bmlogic-bench-candidates.jsonl`, so a verification run would overwrite a curated artifact.
- **Phase 4 compression step** altered: `--rm` replaced by verify-then-delete, and compression
  threshold-gated rather than unconditional (both under Decisions above). One addition beyond the
  plan's task list: the bare `wc -l < data/proof_steps.jsonl` in `export-training-data.sh`'s
  `write_version_file`, which records a count into `data/VERSION` where a silent 0 would be
  believed.
- **Phase 5** is `[COMPLETED WITH EXCLUSIONS]`, with a `#### Reasoned Exclusions` table in the
  plan: `validate.py`'s stale `expected_records` for c5 (2283 vs actual 6028), c6 (13064 vs
  39790) and proof-steps (12077 vs 93200) are left uncorrected as the same out-of-scope
  data-integrity judgment the plan's Non-Goals already make about proof_steps; and all
  `data/hf-dataset/**` work is uncommittable rather than unperformed.
- **Phase 5 symlink repair** altered: `.zst`-named symlink rather than the plan's literal
  `.jsonl`-named one (under Decisions above).

## Verification

- **Build**: Success. `lake-build-guard.sh build --timeout 1800 -- build`, detached with a
  bounded `kill -0` waiter: guard exit **0**, `Build completed successfully (3029 jobs)`, **0**
  `error:` occurrences across the captured streams. The `.olean`-newer-than-source module check
  is vacuous for this task: it touched no Lean module, so there is none of its own to check.
- **Sorry count**: 0 (`lean-sorry-census.sh` over all twelve resolved source roots).
- **Vacuous count**: 2 — unchanged from the starting commit `9f2bd0abc` (re-derived there via
  `git grep`), and pre-existing: this task changed no `.lean` file.
- **Axiom count**: 14 — likewise unchanged from `9f2bd0abc`. Not increased.
- **Lean changes**: none. The three `.lean` files in the `9f2bd0abc..HEAD` range diff
  (`BimodalTools/DatasetGenerator.lean`, `BimodalTools/DatasetGeneratorMain.lean`,
  `Tests/BimodalToolsTest/DatasetGeneratorTest.lean`) belong to sibling task 298's commit
  `05b464732`, not to any of this task's five phase commits, each of which touches only
  `scripts/**`.
- **Shellcheck**: `-S warning` clean on both edited drivers, and equally clean on the same two
  files at `9f2bd0abc` — no new findings.
- **Dataset integrity, end to end**: `sha256sum data/bmlogic-c7.jsonl.zst` =
  `7bf1c20404bb203052523d144568743f8f6fb6ea76a020b3656efbc5ab846a51`, identical at the start and
  the end of the dispatch; `data/bmlogic-c7.jsonl` absent throughout. `zstd -t` passes
  (17,327,268,637 bytes). Free space moved only 19G → 17G across the whole dispatch, from
  concurrent sibling activity — never the GiB-scale drop a temporary decompression would show.
- **Cross-consumer pass** (one run, Phase 6): `validate_datasets.py --skip-missing` → exactly 1
  error (the `proof_steps` count mismatch) with c7 at `Record count: 1646512`;
  `validate_datasets.py` bare → exactly 7 errors, 0 of them matching `c7|ignored by git|LFS`;
  `run_dataset_generation.sh --dry-run c7` → exit 0 with the COMPLETE verdict;
  `export-training-data.sh --dry-run c7` → exit 0, 0 "does not exist" mentions;
  `data/hf-dataset/validate.py --config bmlogic-c7` → exit 0, `PASS: Record count = 1646512` and
  `PASS: YAML frontmatter valid (5 configs)`.
- **Real-mode guard**: `bash scripts/run_dataset_generation.sh c7` exits 1 with the refusal and
  never reaches the generator (0 occurrences of `lake exe dataset_generator` in its output).
- **In-dispatch scoped check**: `verify-touched.sh --task-dir <task> data/README.md .gitignore
  specs/604_.../records/context-followup.md` → `84 passed, 4 failed (0 expected, 4 NEW), 10
  skipped, 98 total`, exit 1. The identical 4-failure set appeared on the Phase 1 run over
  entirely different paths, so it is invariant across this task's edits: two suites fail because
  `agent-system/extensions/` does not exist in this repository at all, one on missing
  `assembled consulted` extension terminal statuses in the stale deployed `core`, one on 12
  zero-length files that are all `.gitkeep` placeholders under `specs/archive/`. None reads this
  task's file set.
- **Deferral**: the complete gate set is DEFERRED to the orchestration close per this dispatch's
  Batch Gate Deferral directive, not independently run here. `verify-touched.sh` recorded an
  OWED row for `scripts/lib/dataset_io.py` in this task's own
  `records/full-sweep-owed.jsonl` ("no map row and no class row"), picked up by the
  once-per-batch close. Also noted at plan time and confirmed: `scripts/verify-all.sh` takes over
  10 minutes and no check it runs reads this plan's file set.
- **Files verified**: Yes.

## Impacts

- **Two dataset gates that were silently dead now run.** `verify_benchmark.py`'s training-set
  contamination check compared the benchmark against 4,789 training formulas before this change
  and **1,317,101** after, because `os.path.exists('data/bmlogic-c7.jsonl')` was False and the c7
  arm of its loop was skipped — the gate was passing over roughly 0.4% of the training corpus.
  `validate_benchmark.py`'s entire production label-consistency block was not reached at all
  (its guard is `exists(medium) and exists(deep)`), and now reports 3 real label mismatches.
  Neither effect was anticipated by the plan, which framed Phase 3 as call-site routing only.
- `scripts/validate_datasets.py` is a meaningful acceptance gate again: a green run now means
  something, where before 10 of its 19 errors were migration debris.
- Compressing further tiers (`data/proof_steps.jsonl` at 1.65 GB, `data/bmlogic-c6.jsonl` at
  151 MB) needs no further code change — which is the point of the helper.
- The generation path can no longer silently restart a multi-hour run over a finished compressed
  dataset.

## Follow-ups

- **`validate.py`'s three remaining stale `expected_records`** (c5 2283 vs 6028, c6 13064 vs
  39790, proof-steps 12077 vs 93200) and the matching
  `data/proof_steps_metadata.json` count discrepancy. Deciding which of each pair is
  authoritative is a data-integrity question; all four are the same judgment.
- **`upload.py`'s accumulate-then-`from_list` shape**, flagged in place at ~132 GiB extrapolated
  peak for c7. The remedy is a streaming or sharded push (`Dataset.from_generator`, or per-shard
  `push_to_hub`), which is a design decision. The same shape sits in `validate_c5_dataset.py`,
  `curate_benchmark.py` and `curate_very_hard_plus.py`.
- **The context file** `context/project/lean4/patterns/compressed-dataset-io.md` belongs to a
  task filed in the repository that owns the lean extension's source store
  (`/home/benjamin/.config/nvim/agent-system/extensions/lean`), which is not on this filesystem.
  See `records/context-followup.md` for the three measured facts it should carry.
- **All `data/hf-dataset/**` repairs are uncommittable** and will not survive a fresh clone.
  Whether that tooling should live outside the gitignored `data/` tree is a separate question.
- **`verify_benchmark.py` and `validate_c5_dataset.py` have no argparse**, so `--help` is not a
  flag there; in `verify_benchmark.py` it silently starts a full verification run. Read-only, so
  nothing is destroyed, but worth a `--help` arm.

## References

- `specs/604_support_zstd_compressed_jsonl_datasets/plans/01_zstd-dataset-io-support.md`
- `specs/604_support_zstd_compressed_jsonl_datasets/reports/01_zstd-compressed-jsonl-datasets.md`
- `specs/604_support_zstd_compressed_jsonl_datasets/records/context-followup.md`
- `specs/604_support_zstd_compressed_jsonl_datasets/records/full-sweep-owed.jsonl`
- `specs/604_support_zstd_compressed_jsonl_datasets/issues.jsonl`
- Phase commits: `a42ccb967`, `25c2e193b`, `719d40ac8`, `a4db5c0d3`, `b89d88e37`, `8f311bbe9`
