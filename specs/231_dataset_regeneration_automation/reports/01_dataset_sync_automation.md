# Research Report: Task #231

**Task**: 231 - dataset_regeneration_automation
**Started**: 2026-11-29T01:00:00Z
**Completed**: 2026-11-29T01:30:00Z
**Effort**: medium
**Dependencies**: None (sibling task 604, in the same orchestrate batch, already landed
`scripts/lib/dataset_io.py` and converted six Python consumers to use it)
**Sources/Inputs**: Codebase exploration (data/, scripts/, scripts/lib/dataset_io.py,
data/hf-dataset/, .gitignore, lakefile.toml, .github/workflows/), live record counts against
metadata, `.dispatch/11.md`
**Artifacts**: This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Item (7) is confirmed permanently out of scope per the dispatch file's own recorded user
  decision (2026-08-24); this report does not revisit it.
- `data/` is wholly gitignored (`/data` at `.gitignore:112`, plus the explicit `data/*.jsonl` /
  `data/*.jsonl.zst` lines) and zero files under `data/` are tracked (`git ls-files data/`
  returns nothing). Siting `sync-all.py` at `data/scripts/sync-all.py` as item (1) literally
  names would make the automation script itself unreachable from a fresh clone or CI — the
  opposite of what items (2) and (5) need. **Recommendation: site the script at
  `scripts/sync-dataset-artifacts.py`** (or similarly named, under tracked `scripts/`, alongside
  `scripts/lib/dataset_io.py` which the plan should reuse, not duplicate), with a
  `scripts/README.md` inventory row — the same pattern `dataset_io.py` and the task's other
  named consumers (`validate_datasets.py`, `verify_benchmark.py`, …) already use. The targets
  it *writes* (`data/README.md`, `data/dataset-card.md`, `data/croissant.json`,
  `data/bmlogic-bench-splits.json`) stay under `data/` and stay gitignored/uncommitted — that
  part of the task's design is correct as written and does not need to change, only the script's
  own home does.
- Confirmed, by direct measurement, that staleness in this pipeline is real and large, not
  speculative: `data/proof_steps_metadata.json` claims `total_records: 12077` against an actual
  `wc -l data/proof_steps.jsonl` of 93,200 (7.7x off); `data/hf-dataset/validate.py`'s hardcoded
  `EXPECTED_COUNTS` for `bmlogic-c5` (2283) and `bmlogic-c6` (13064) are stale against both the
  live metadata files and the actual line counts (6,028 and 39,790 respectively) — `bmlogic-c7`'s
  entry in the same dict was already corrected by the sibling task and carries a comment
  recording the fix. `croissant.json`'s `cr:distribution` entries (sha256 + contentSize, 5
  FileObjects) describe `bmlogic-c7.jsonl` at "49,904 records" / "52 MB", nowhere near its current
  1,646,512 records / 152 MiB compressed form.
- Confirmed, by reading the code, a concrete metadata-key bug matching item (1h)'s own framing:
  `scripts/verify_benchmark.py`'s "Check 7: Metadata consistency" reads
  `metadata.get("total_count", 0)` (`scripts/verify_benchmark.py:151`), but every metadata JSON in
  `data/` uses the key `total_records`, never `total_count`. This means Check 7 always reports
  `meta_total=0` and therefore always FAILs ("Total count mismatch: metadata=0, actual=N")
  whenever the benchmark is non-empty — a second instance of the same silent-failure shape the
  orchestrator notes already flagged for the contamination-check and label-consistency gates.
  `sync-all.py` should fix the read at the source and/or treat `total_count`-style drift as
  exactly the class of defect item (1h) exists to catch.
- `scripts/validate_datasets.py` (already converted to `dataset_io`, per sibling task 604) is the
  closest existing precedent for item (1f)'s "validate all JSONL records against declared
  schemas": it streams each file in one pass (`scan_dataset`) but only inspects the *first and
  last* record's fields, not every record, and does not check types or null patterns. It is a
  correct streaming-memory template to build on, not a substitute for item (1f)'s stronger ask.

## Context & Scope

Researched what `data/scripts/sync-all.py` needs to do and where it needs to live, given: (a)
item (7) is already dropped from scope by recorded decision, (b) a shared streaming reader
(`scripts/lib/dataset_io.py`) now exists and several named consumers already use it, (c) the
largest tier (`bmlogic-c7.jsonl.zst`, 152 MiB compressed / 16.1 GiB raw, 1,646,512 records) cannot
be decompressed to a temp file on this volume, and (d) `data/` is entirely gitignored, which is in
real tension with items (1b)-(1e)'s targets, item (5)'s CI framing, and item (6)'s documentation
ask. Did not re-investigate item (7) (permanently out of scope) or re-derive dataset_io.py's own
internals (already built and documented in-file by the sibling task).

## Findings

### Codebase Patterns

**Gitignore / tracked-file boundary** (`.gitignore:67-73,112`; `git ls-files data/` → 0 files):
`data/` is categorically untracked. Every file item (1) asks `sync-all.py` to update —
`data/README.md`, `data/dataset-card.md`, `data/croissant.json`, `data/bmlogic-bench-splits.json`
— is also untracked. This is consistent with the project's existing storage posture (Hugging Face
Hub is canonical for the data itself; see `scripts/validate_datasets.py`'s own docstring, "STORAGE
POSTURE" section) and is not itself a defect to fix. The defect-shaped issue is narrower: only the
*script's own path* needs to be reachable from a fresh clone/CI, and `data/scripts/` is not.

**`scripts/` as the existing home for dataset tooling**: `scripts/validate_datasets.py`,
`scripts/validate_benchmark.py`, `scripts/validate_c5_dataset.py`, `scripts/verify_benchmark.py`,
`scripts/finalize_benchmark.py`, `scripts/curate_benchmark.py`, `scripts/curate_very_hard_plus.py`,
`scripts/lib/dataset_io.py`, and `scripts/run_dataset_generation.sh` are all tracked and all
operate on `data/*.jsonl` inputs/outputs while living under `scripts/`. `scripts/README.md` already
carries a "Dataset and benchmark utilities" table documenting several of these by name
(`scripts/README.md:28-42`) — this is the live precedent for item (6)'s "pipeline documentation"
ask, and the natural place to add `sync-all.py`'s own row rather than writing a second,
unreachable doc under `data/`.

**Streaming reader now shared** (`scripts/lib/dataset_io.py`): exposes
`resolve_dataset_path`, `dataset_exists`, `open_dataset`, `count_records`, checks the
decompressor's exit status on close (accepts only `0`, `-13`, `141` — the latter two being
deliberate early-break SIGPIPE, not failure), and is already imported by six consumers
(`scripts/validate_c5_dataset.py`, `scripts/validate_benchmark.py`,
`scripts/curate_very_hard_plus.py`, `scripts/curate_benchmark.py`,
`scripts/validate_datasets.py`, `scripts/verify_benchmark.py`). `sync-all.py` must import this
module (`sys.path.insert(0, os.path.join(HERE, "lib"))` then `from dataset_io import ...`, the
pattern every current consumer uses) rather than opening `data/*.jsonl` paths directly or
reimplementing `.zst` resolution.

**Streaming-validation precedent and its gap** (`scripts/validate_datasets.py:114-141`): the
`scan_dataset` function does line count + first/last record in one pass, O(1) memory regardless
of file size. This is the right shape for item (1a)'s metadata recomputation and item (1f)'s
schema validation over `bmlogic-c7.jsonl.zst`'s 1.6M records — but `validate_datasets.py` itself
only checks first/last, not every record's field presence/types/nulls, so it is a starting
pattern, not a finished implementation of item (1f).

**Metadata key shape across the corpus** (checked all 20 `data/*_metadata.json` files): every
tier-generation metadata file (`bmlogic-c4` through `bmlogic-c9` variants, `bmlogic`,
`exhaustive_c4`) uses `total_records`, `valid_count`, `invalid_count`, `timeout_count`,
`avg_complexity`, `include_duals`. `bmlogic-bench_metadata.json` additionally carries
`valid_ratio`, `tier_distribution`, `category_distribution`, `contamination_analysis`, `fields`.
None use `total_count` anywhere — confirming `verify_benchmark.py`'s read of that key is a pure
bug, not a legitimate alternate schema it needs to tolerate.

**croissant.json structure**: top-level key is `cr:distribution` (not `distribution`), an array
of 5 `cr:FileObject` entries, each with `@id`, `name`, `description` (free text that embeds
record counts and sizes — e.g. "49,904 records... Tracked via Git LFS (~52 MB)" for c7, both
stale and the LFS claim itself outdated, since `scripts/validate_datasets.py`'s docstring records
that Git LFS was removed from this repo entirely), `contentUrl`, `encodingFormat`, `contentSize`,
and `sc:sha256`. Item (1d)'s "recompute SHA-256 hashes and contentSize" must also account for the
free-text `description` fields carrying their own stale counts, which a hash/size recompute alone
will not fix.

**`bmlogic-bench-splits.json` structure**: top-level keys are `dataset`, `source_file`,
`generated_by`, `generation_date`, `total_records`, `split_definitions`, `split_stats`,
`record_ids`, `notes` — generated today by `data/scripts/generate_splits.py` (untracked, under
`data/scripts/`, consistent with the rest of that directory's generation/curation scripts, as
distinct from the tracked `scripts/` validation/finalization scripts).

**Measured staleness (not hypothetical)**:
| Artifact | Claims | Actual | Delta |
|---|---|---|---|
| `data/proof_steps_metadata.json` `total_records` | 12,077 | 93,200 (`wc -l`) | 7.7x |
| `data/hf-dataset/validate.py` `EXPECTED_COUNTS["bmlogic-c5"]` | 2,283 | 6,028 | 2.6x |
| `data/hf-dataset/validate.py` `EXPECTED_COUNTS["bmlogic-c6"]` | 13,064 | 39,790 | 3x |
| `croissant.json` c7 FileObject description | "49,904 records... 52 MB" | 1,646,512 records / 152 MiB (.zst) | ~33x |

By contrast `EXPECTED_COUNTS["bmlogic-c7"]` (1,646,512) is already correct, with an in-file
comment recording that the sibling task's work fixed it from a prior value that was itself 21x
low — direct evidence that this class of drift recurs whenever a tier is regenerated and nothing
mechanically re-syncs the dependents, which is exactly the problem item (1) is meant to solve
permanently rather than one field at a time.

**Lake target relocation** (already recorded in the dispatch, independently confirmed):
`lakefile.toml:104,118,139` still names `dataset_generator`, `proof_extractor`, `benchmark_oracle`
as lake exe targets; their source now lives under `BimodalTools/` (e.g.
`BimodalTools/DatasetGenerator.lean`), confirmed on disk. Command lines in the task description
(`lake exe dataset_generator`, etc.) remain correct; a default `lake build` no longer compiles
them (`lake build BimodalTools` is required first).

### External Resources

No external documentation was needed for this task — it is pure repository-internal tooling
(JSONL/JSON file manipulation, no third-party API). MLCommons Croissant 1.0's schema (the
`cr:FileObject` / `cr:distribution` shape already in use) is internally self-consistent and
needs no external re-verification; the existing file is a valid, if stale, instance of that
schema.

## Recommendations

1. **Site the script under `scripts/`, not `data/scripts/`.** Recommend
   `scripts/sync-dataset-artifacts.py` (exact name is a planning-phase naming call; `sync-all.py`
   is acceptable too, but note `data/scripts/` already has an unrelated, informally-named file
   set — `enrich_benchmark.py`, `generate_splits.py`, etc. — so collision is not a concern either
   way). This resolves the gitignore/CI/documentation tension the dispatch flags for items (5) and
   (6) without dropping any of items (1)-(6)/(8): the script lives where a clone or CI can reach
   it; the artifacts it regenerates stay under `data/`, gitignored, exactly as today.
2. **Reuse `scripts/lib/dataset_io.py` for every dataset read**; do not add a second resolver.
   Follow the same `sys.path.insert` + `from dataset_io import ...` idiom every current consumer
   uses.
3. **Design item (1a)/(1f) as a single streaming pass per file**, following
   `scripts/validate_datasets.py`'s `scan_dataset` shape but extended to touch every record (not
   just first/last) for field presence, type, and null-pattern checks, with O(1) memory —
   non-negotiable given `bmlogic-c7.jsonl.zst`'s 16.1 GiB raw size against ~17 GB free disk and a
   96%-full volume. Do not reuse the in-memory-accumulation shape `curate_very_hard_plus.py`,
   `finalize_benchmark.py`, and `validate_c5_dataset.py` use for smaller tiers — none of those
   three touch `data/bmlogic-c7.jsonl.zst` directly today, but a sync-all pass that *does* scan
   c7 must not borrow their `records = [...]` accumulation pattern.
4. **Fix the `total_count`/`total_records` key bug directly** in
   `scripts/verify_benchmark.py:151` as part of this task (or flag it to whichever task owns that
   file, if planning decides sync-all.py should not touch files outside its own footprint) — it is
   a one-line, already-diagnosed, currently-always-failing check, and item (1h) explicitly targets
   this exact key mismatch.
5. **Treat `croissant.json`'s free-text `description` fields as part of item (1d)'s scope**, not
   just the mechanical sha256/contentSize fields — a hash recompute alone leaves "49,904 records"
   sitting next to a correct `contentSize`, which is worse than leaving both stale consistently.
6. **Have `sync-all.py` become the single source of truth `data/hf-dataset/validate.py`'s
   `EXPECTED_COUNTS` dict reads from** (or at minimum, flag the dict as a duplicate of each
   tier's own `_metadata.json` `total_records` that drifts independently) — this is the same
   recurrence pattern the c7 in-file comment already documents once.

## Decisions

- Item (7) remains out of scope, per the dispatch file's own recorded 2026-08-24 user decision;
  not revisited here.
- No decision was made in this research pass about `sync-all.py`'s exact final filename/path —
  that is deferred to planning, per the Recommendations above and the open decision flagged below.

## Risks & Mitigations

- **Risk**: planning or implementation defaults to the task description's literal
  `data/scripts/sync-all.py` path without registering that it is unreachable from a clone/CI.
  **Mitigation**: this report's `user_decision` flag (below) surfaces the siting choice
  explicitly for the planning phase rather than letting it pass silently.
- **Risk**: a full single-pass schema/metadata scan over `bmlogic-c7.jsonl.zst` is implemented
  with per-record accumulation (copy-pasting an existing consumer's `records = [...]` pattern)
  and OOMs or exhausts disk, matching the ~132 GiB extrapolated peak RSS the orchestrator notes
  already measured for other consumers. **Mitigation**: Recommendation 3 above, and the concrete
  `scan_dataset` streaming template already in the codebase to build from.
- **Risk**: fixing `verify_benchmark.py`'s metadata-key bug inside a task whose stated deliverable
  is `sync-all.py` could be read as scope creep onto an unrelated file. **Mitigation**: flagged
  explicitly as a planning-phase choice (fix in place vs. hand off), not silently done either way.

## Context Extension Recommendations

none — this is a `general` task type with no durable `.claude/context/` gap identified; the one
candidate extension point (agent-context integration) is item (7), already permanently out of
scope by recorded decision.

## Appendix

- Search queries / commands used: `git ls-files data/`, `grep -n -i "data" .gitignore`,
  `ls -la data/ data/scripts/ data/hf-dataset/`, `grep -rln dataset_io --include=*.py .`,
  `python3 -c "import json; ..."` against every `data/*_metadata.json`, `wc -l
  data/proof_steps.jsonl data/bmlogic-c5.jsonl data/bmlogic-c6.jsonl`, `grep -n EXPECTED_COUNTS
  data/hf-dataset/validate.py`, `grep -n -i dataset .github/workflows/*.yml`, `grep -n
  dataset_generator proof_extractor benchmark_oracle lakefile.toml`.
- Referenced files: `.gitignore`, `scripts/lib/dataset_io.py`, `scripts/validate_datasets.py`,
  `scripts/verify_benchmark.py`, `scripts/validate_benchmark.py`, `scripts/README.md`,
  `data/README.md`, `data/dataset-card.md`, `data/croissant.json`,
  `data/bmlogic-bench-splits.json`, `data/hf-dataset/validate.py`,
  `data/proof_steps_metadata.json`, `lakefile.toml`, `.github/workflows/ci.yml`.
