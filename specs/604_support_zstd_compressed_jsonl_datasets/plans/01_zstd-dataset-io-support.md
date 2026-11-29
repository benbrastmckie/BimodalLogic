# Implementation Plan: Task #604

- **Task**: 604 - support_zstd_compressed_jsonl_datasets
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: 631 (complete), 632 (complete)
- **Research Inputs**: specs/604_support_zstd_compressed_jsonl_datasets/reports/01_zstd-compressed-jsonl-datasets.md
- **Artifacts**: plans/01_zstd-dataset-io-support.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

`data/bmlogic-c7.jsonl` now exists on disk only as `data/bmlogic-c7.jsonl.zst` (152 MiB
compressed, 16.1 GiB raw), so every consumer that hardcodes the plain path is broken. The fix is
one shared Python helper (`scripts/lib/dataset_io.py`) that transparently resolves
`path -> path + ".zst"` and streams through the `zstd` CLI, plus a parallel resolve-and-stream
idiom in the two shell drivers; the six Python consumers, the two `data/hf-dataset/` tools, and
the two shell drivers are then routed through it. No Lean source changes at all: research
enumerated every `IO.FS` reader under `BimodalTools/` and `Tests/BimodalToolsTest/` and found
none that reads a large dataset. Done means every named consumer runs against
`data/bmlogic-c7.jsonl.zst`, plain `.jsonl` still works unchanged, and
`scripts/validate_datasets.py --skip-missing` is down from its recorded 11-error baseline to the
one pre-existing, out-of-scope error.

Streaming is mandatory rather than preferred: 19 GB free on a 96%-full volume cannot hold a
16.1 GiB decompression, so no step in this plan may decompress to a temporary file.

### Research Integration

The research report's six actionable recommendations map onto the phases below: R1 (shared
helper) is Phase 1, R5 (`validate_datasets.py` post-migration staleness) is Phase 2, R1's
call-site routing is Phase 3, R4 (shell drivers) is Phase 4, R6 (`data/hf-dataset/` repair) is
Phase 5, and R7 (documentation) is Phase 6. R2 (do not add `zstandard` as a required dependency)
and R3 (no Lean change; generators keep writing plain `.jsonl`) are design constraints carried
into Phases 1 and 4 rather than phases of their own.

Four premises in the task description were refuted by research against the live tree and are
therefore absent from this plan's scope: there are no `path`/`file` fields in any
`data/*_metadata.json`; the repo has `lakefile.toml`, whose only `data/` mentions are comments;
`Tests/BimodalToolsTest/ProofFirstTests.lean` reads no dataset; and
`typst-machine-appendix.sh`/`typst-sync-check.sh` touch only the byte-diffed
`typst/generated/machine-appendix.jsonl`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

This task heads Batch 2 of the repository-hygiene milestone ("Close the residual hygiene
backlog: dataset readers that work on compressed data..."). That milestone's gate reads: "One
shared reader opens both .jsonl and .jsonl.zst **with the Lean executables reaching compressed
data**." The first clause is exactly Phase 1's deliverable. The second clause is satisfied
vacuously rather than by work: no Lean executable reads a large dataset, so there is nothing for
a Lean executable to reach. The gate's wording presumes Lean-side decompression work that the
enumerated absence of any large-dataset Lean reader removes; the Lean capability was separately
proven available (compiled `IO.Process` read and write probes, both exit 0) and deliberately not
used. A future reader of that gate should read the second clause as discharged by that finding,
not skipped.

## Goals & Non-Goals

**Goals**:

- One shared Python helper resolving and streaming both plain and zstd-compressed JSONL datasets,
  with no new required Python dependency.
- All six Python dataset consumers, both `data/hf-dataset/` tools, and both shell drivers reading
  `data/bmlogic-c7.jsonl.zst` transparently while plain `.jsonl` keeps working unchanged.
- The dataset acceptance gate `scripts/validate_datasets.py` made meaningful again: its
  post-Hugging-Face-migration assertions (Git LFS tracking, datasets-not-gitignored) repaired so
  a green run means something.
- A post-validation compression step in `scripts/run_dataset_generation.sh` that preserves the
  generator's plain-`.jsonl` append-resume path.
- Corrected documentation in `data/README.md`, with the storage posture recorded there:
  compressed `.jsonl.zst` is the canonical LOCAL store; Hugging Face Hub remains the canonical
  REMOTE.

**Non-Goals**:

- No Lean source change. Writing `.jsonl.zst` directly from `dataset_generator` is technically
  proven but rejected: the single non-appendable frame would destroy the checkpoint plus
  append-mode resume that carried the 9-hour c7 run to completion.
- No regeneration of any dataset. In particular, nothing in this plan re-runs c7 generation.
- `zstandard` is not added to any dependency manifest. It stays an optional fast path behind a
  guarded import.
- `data/hf-dataset/upload.py`'s accumulate-every-record-then-`Dataset.from_list` design
  (a pre-existing out-of-memory shape at 1.65 M enriched records) is FLAGGED in place, not fixed.
  Streaming the reader does not make it viable, and the remedy is a separate design decision.
- The pre-existing `data/proof_steps_metadata.json` count discrepancy (metadata says 12,077; the
  file holds 93,200 records) is out of scope and stays in the recorded baseline. Which of the two
  numbers is correct is a data-integrity question unrelated to compression.
- The absent `data/bmlogic-c9.jsonl` and `data/bmlogic-c11.jsonl` tiers are not generated. They
  were never generated, and generating them needs disk this volume does not have.
- Compressing further datasets (`data/proof_steps.jsonl` at 1.65 GB,
  `data/bmlogic-c6.jsonl` at 151 MB) is deliberately out of scope. The helper makes it possible
  later with no further code change, which is the point.
- The context file the research report recommends
  (`context/project/lean4/patterns/compressed-dataset-io.md`) is NOT authored here. Its real edit
  target resolves through `.claude-extensions.json` to
  `/home/benjamin/.config/nvim/agent-system/extensions/lean`, a different repository whose source
  store is not on this filesystem; per `rules/source-store-deploy-boundary.md`'s Task Siting
  subsection, that work belongs to a task filed in the repository that owns the source store.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A `zstd` subprocess failure is read as a short or empty dataset | H | M | Always check the child's exit status. Accept only 0 and the SIGPIPE codes (`-13` from `Popen.returncode`, `141` through a shell pipe) raised by a deliberate early `break`; raise on anything else. This is the failure a naive `Popen` wrapper swallows as end-of-file. |
| Sibling task 298 declares `data/bmlogic-c7.jsonl` in its `file_scope` and its resume note says to re-launch a ~9-hour regeneration "if it vanished with no terminal line" | H | L | It must not. The absent plain `.jsonl` is this task's compression, not a failed run: the compressed stream holds 1,646,512 records, matching `data/bmlogic-c7_metadata.json`'s `total_records` exactly (both re-derived at plan time, below). No phase of this plan writes, deletes, or declares `data/bmlogic-c7.jsonl`, so there is no file-scope overlap with 298. |
| `detect_resume` silently restarts a 9-hour run when only a `.zst` exists | H | M | Phase 4 makes a `.zst`-only artifact mean COMPLETE, never resumable: the single frame is not appendable, so resume is structurally impossible. The generation path declines rather than silently restarting. |
| 19 GB free on a 96%-full volume against a 16.1 GiB decompressed c7 | H | H | Stream only; never decompress to a temp file. No phase here needs the raw bytes on disk. |
| Repeated full passes are expensive (~4.7 s per raw `zstd -dcq \| wc -l` pass; ~11.6 s for a parse-and-validate pass) | M | H | Fold `validate_datasets.py`'s two passes (`count_lines`, then `read_first_last`) into one, and give the shell validators a single streamed pass that yields first line, last line, and count together. |
| The single-frame format gives no random access | L | H | Accepted. Every reader is a forward line scan; no consumer seeks. If seeking is ever needed, a seekable-frame index is the migration, not a redesign of the helper. |
| `validate_datasets.py`'s LFS and gitignore blocks fail for reasons unrelated to zstd, masking a real regression | H | H | Phase 2 repairs them in the same change, against the baseline measured below, so a green run means something. |

## Decisions

1. **The helper lives at `scripts/lib/dataset_io.py`, not `scripts/dataset_io.py`.** The research
   report recommended the top-level path. `scripts/README.md`'s `## lib/ helper modules` section
   defines `scripts/lib/` as the home for "Python modules imported by the scripts above; not
   invoked directly", and `scripts/export-lean-citations.py` establishes the import idiom
   (`sys.path.insert(0, os.path.join(HERE, "lib"))` followed by a bare module import with a
   `# noqa: E402` marker). The helper is exactly that shape, so repo convention wins over the
   report's suggestion.
2. **`open_dataset`, never `load_dataset`.** `scripts/generate_dataset.py` already binds
   `load_dataset` at module scope (confirmed on disk at plan time); reusing the name invites a
   shadowing bug at the one call site that imports both.
3. **Transparent path resolution over an explicit format flag.** Call sites keep naming the
   logical `data/bmlogic-c7.jsonl`; the helper resolves to the `.zst` sibling when only that
   exists. This confines each call-site edit to its `open()`/`exists()` line and leaves every
   default argument, every CLI flag, and every `DATASETS` entry spelled as it is today.
4. **Subprocess-first, `zstandard`-optional.** Measured, not preferred: `zstd` 1.5.7 is on PATH,
   the `zstandard` package is absent, Python is 3.13.15 (the stdlib `compression.zstd` module
   arrives in 3.14), and the repo has no root dependency manifest in which to declare a new
   requirement.
5. **Lean stays uninvolved in decompression, and generators keep writing plain `.jsonl`.**
   Grounded in the enumerated absence of any large-dataset Lean reader, and in preserving
   `DatasetGeneratorMain`'s append-resume against a non-appendable single-frame format.
6. **Task 257 reconciliation: local `.zst` is the canonical local store; Hugging Face Hub remains
   the canonical remote.** The two are complementary, not competing. 257 is blocked on an
   external prerequisite (an account, org, and write token), so it cannot be the near-term answer
   to local disk pressure; nothing here waits on it, and nothing here forecloses it. Phase 1's
   helper is what a future streaming `upload.py` would read from.
7. **This plan has no Lean theorem deliverable**, which is why `## Lean Challenge Statements`
   below carries the zero-goal marker. The task is `IO`-level path resolution and subprocess
   plumbing across Python and shell; the only Lean question it posed — how Lean executables read
   compressed data — was answered by research as "none of them do", so there is no proof
   obligation to pin.

### Recorded baseline (measured at plan time, against the task's starting commit)

**Starting commit: `9f2bd0abc`** (`task 604: complete research`).

`scripts/validate_datasets.py` is a gate whose scope exceeds any single phase's edit scope and it
is NOT green at that commit. Both invocation shapes were run at plan time and are recorded here
so the implementer compares against a number this plan committed to:

| Invocation | Exit | Errors |
|---|---|---|
| `python3 scripts/validate_datasets.py` | 1 | **19** |
| `python3 scripts/validate_datasets.py --skip-missing` | 1 | **11** |

The 19 bare-mode errors, by class:

| Class | Count | In scope here? |
|---|---|---|
| `File not found: data/bmlogic-c7.jsonl` | 1 | YES — Phase 2 resolves it to the `.zst` |
| `File not found:` c9, c11 | 2 | No — never generated |
| `Metadata count mismatch: data/proof_steps_metadata.json says 12077, actual JSONL has 93200 records` | 1 | No — pre-existing, unrelated |
| `is ignored by git` (bench, c5, c7, c9, c11, proof_steps) | 6 | YES — Phase 2 inverts the assertion |
| `is NOT tracked by LFS` (c7, c9, c11, proof_steps) | 4 | YES — Phase 2 removes the block |
| `Expected file missing from data/`: `bmlogic-c7.jsonl` | 1 | YES — Phase 2 makes the inventory `.zst`-aware |
| `Expected file missing from data/`: c9/c11 `.jsonl` and `_metadata.json` | 4 | No — never generated |

**Target residues this plan commits to**, stated per-class rather than as an absolute exit code:

- Bare mode: exactly **7** errors, and they are exactly the 2 c9/c11 file-not-found, the 4 c9/c11
  expected-file-missing, and the 1 `proof_steps` count mismatch. Zero errors naming `c7`,
  `gitignore`, or `LFS`.
- `--skip-missing` mode: exactly **1** error, the `proof_steps` count mismatch. c7 is no longer
  skipped: it is VALIDATED through the `.zst` path and reports `Record count: 1646512` with
  `Metadata count: PASS`.

Two further figures re-derived at plan time rather than carried from the research report:

- `zstd -dcq -- data/bmlogic-c7.jsonl.zst | wc -l` = **1,646,512**, exit 0, 4.7 s.
- `jq -r '.total_records' data/bmlogic-c7_metadata.json` = **1,646,512**. The two agree.
- `zstd -l data/bmlogic-c7.jsonl.zst` = 1 frame, 0 skips, 152 MiB -> 16.1 GiB, 108.705x, XXH64.
  One frame is why the artifact is neither seekable nor appendable.

### Gates this plan's file set does NOT touch

Checked at plan time so the implementer does not schedule reconciliation work that is not owed:

- `.githooks/pre-commit` fires only when the staged set contains a `.lean` path
  (`git diff --cached --diff-filter=ACMRD -- '*.lean'`). This plan stages no `.lean` file, so the
  hook is a fast no-op and `typst/generated/status.typ` needs no regeneration in any phase.
- `scripts/typst-sync-check.sh` contains no `data/` reference at all.
- `scripts/readme-lint.sh` is invoked by CI as
  `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`, so neither
  `data/README.md` nor `scripts/README.md` is in its scan scope.
- `.github/workflows/ci.yml` runs no shellcheck and no Python lint; its ten checks are
  Lean-centric plus README health, typst sync, and paper definitions. No CI gate reads this
  plan's file set.
- `.claude-extensions.json` declares neither `verification_scope` nor
  `coupled_generated_surfaces`, so no declaration-resolved project gate and no declared coupled
  surface applies.
- `scripts/lib/suite-selection-lib.sh`'s `suite_selection_select` returns `__FULL_SWEEP__` — the
  sentinel, with no mapped suite — for every `.py` and `.sh` path in this plan's file set
  (measured per-path at plan time). The markdown and `.gitignore` paths DO map to real suites, so
  Phase 6's touched set produces a mixed selector output; its criteria name
  `verify-touched.sh` with explicit paths rather than asserting a suite list.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 4, 5 | 1 |
| 3 | 6 | 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phases 2, 3, 4, and 5 touch pairwise
disjoint file sets, so the wave is genuinely parallel rather than nominally so.

### Phase 1: Shared Python Dataset-IO Helper [COMPLETED]

**Goal**: One importable module that resolves a logical `.jsonl` path to whichever of
`.jsonl`/`.jsonl.zst` exists and hands back a line-iterable text stream, with the subprocess exit
status actually checked.

**Tasks**:

- [ ] Create `scripts/lib/dataset_io.py` exposing exactly four public names:
  `resolve_dataset_path(path)`, `dataset_exists(path)`, `open_dataset(path)`, and
  `count_records(path)`. Accept both `str` and `pathlib.Path` for every `path` argument —
  `scripts/validate_c5_dataset.py` passes a `Path`, the other five pass `str`.
- [ ] `resolve_dataset_path`: return `path` unchanged when it exists; otherwise return
  `str(path) + ".zst"` when THAT exists; otherwise return `path` unchanged so the caller's own
  "file not found" message still names the path the user asked for.
- [ ] `open_dataset`: return a bare `open(path)` handle when the resolved path does not end in
  `.zst`. For a `.zst`, prefer a guarded `import zstandard`
  (`ZstdDecompressor().stream_reader(fh)` wrapped in `io.TextIOWrapper`) and fall back on
  `ImportError` to `subprocess.Popen(["zstd", "-dcq", "--", resolved], stdout=PIPE, text=True)`.
  Raise a clear, single error naming both routes only when neither is available.
- [ ] Return a context manager from `open_dataset` in both branches, so every call site can keep
  its existing `with open_dataset(path) as f:` shape.
- [ ] On close, check the child's exit status. Accept `0` and the SIGPIPE results (`-13` from
  `Popen.returncode`, `141` when the stream passes through a shell pipe) that a deliberate early
  `break` produces; raise `RuntimeError` naming the resolved path and the code otherwise. This is
  the whole point of the helper over a naive `Popen` wrapper.
- [ ] `count_records`: count non-empty lines in one streamed pass, with the same exit-status
  check.
- [ ] Add a `| `scripts/lib/dataset_io.py` | ... |` row to `scripts/README.md`'s
  `## lib/ helper modules` table. That file's own opening paragraph asserts "nothing in this
  directory is undocumented", so the row is owed by the file's own claim, not by a gate.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The covering check is `bash .claude/scripts/verify-touched.sh
scripts/lib/dataset_io.py scripts/README.md` together with three direct probes of the new module
(plain-path `count_records` on `data/bmlogic-c4.jsonl`, the same against `data/bmlogic-c7.jsonl`
resolving to the `.zst`, and an early-`break` iteration confirming no raise), which is complete
because the module is new and imported by nothing until Phases 2-5 land.

**Files to modify**:

- `scripts/lib/dataset_io.py` - new module: the four public helpers, guarded `zstandard` import, `zstd` CLI fallback, exit-status checking
- `scripts/README.md` - one new row in the `## lib/ helper modules` table

**Verification**:

- `python3 -c` probe: `resolve_dataset_path("data/bmlogic-c7.jsonl")` returns
  `"data/bmlogic-c7.jsonl.zst"`, and `dataset_exists("data/bmlogic-c7.jsonl")` returns `True`.
- `count_records("data/bmlogic-c7.jsonl")` returns exactly **1,646,512** (the plan-time
  re-derived figure above), in a single pass, with no temporary file created — confirm with
  `df -h .` before and after showing no multi-GiB drop.
- `count_records("data/bmlogic-c4.jsonl")` returns the same value as
  `wc -l < data/bmlogic-c4.jsonl`, proving the plain path is unchanged.
- A loop over `open_dataset("data/bmlogic-c7.jsonl")` that `break`s after 5 lines exits cleanly,
  raising nothing — the SIGPIPE path.
- A probe with `PATH` stripped of `zstd` AND `zstandard` absent raises the single clear error
  naming both routes, rather than returning an empty stream.
- `grep -c 'dataset_io' scripts/README.md` is at least 1.

---

### Phase 2: Repair `validate_datasets.py` — Helper Routing and Post-Migration Posture [COMPLETED]

**Goal**: The repository's dataset acceptance gate reads c7 through the `.zst` and stops failing
for reasons the Hugging Face migration already settled, so a green run means something.

**Tasks**:

- [ ] Add the `sys.path.insert(0, os.path.join(HERE, "lib"))` import block and import
  `dataset_exists`, `open_dataset`, `resolve_dataset_path` (per
  `scripts/export-lean-citations.py`'s established idiom).
- [ ] Route the four dataset-level sites through the helper: the `open()` in `count_lines`, the
  `open()` in `read_first_last`, the `os.path.exists(path)` existence guard in
  `validate_dataset`, and the `--skip-missing` existence guard in `main`. Leave the
  metadata-JSON `open()`/`exists()` calls alone — those read small `data/*_metadata.json` files
  that are not compressed.
- [ ] Fold `count_lines` and `read_first_last` into one streamed pass returning
  `(first, last, count)`, so a c7 validation costs one 16.1 GiB pass instead of two.
- [ ] Invert the `final_datasets` gitignore assertion: a final dataset BEING gitignored is now
  correct (post-migration posture), and a dataset that is NOT ignored is the finding. Update the
  printed messages to match the inverted sense.
- [ ] Delete the Git LFS tracking block outright. There is no `.gitattributes` file in this repo
  and `git lfs track` names none of the four paths; the migration to Hub storage is what removed
  them.
- [ ] Make the `expected_files` data-directory inventory check `.zst`-aware: a required
  `bmlogic-cN.jsonl` is satisfied by `bmlogic-cN.jsonl.zst`. Reuse `resolve_dataset_path` rather
  than open-coding the suffix test.
- [ ] Record in the script's module docstring that datasets are gitignored and held locally as
  `.jsonl` or `.jsonl.zst`, so the next reader does not re-litigate the posture from the gate.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The covering check is running this one standalone CLI script itself, in
both invocation shapes, against the recorded baseline above — it exports no symbol any other
module imports, and `suite_selection_select` returns `__FULL_SWEEP__` for it, so no deploy-tree
suite covers it and none is claimed here.

**Scope Hypothesis**: Four dataset-level `open()`/`exists()` sites in this file (the `count_lines`
open, the `read_first_last` open, the `validate_dataset` existence guard, and the
`--skip-missing` guard), enumerated by grep at plan time; the other four `open()`/`exists()`
occurrences in the file are metadata-JSON reads and stay unchanged. Confirm at implementation
time by re-grepping `open\(|os\.path\.exists` and checking that every remaining hit names a
`*_metadata.json` path.

**Files to modify**:

- `scripts/validate_datasets.py` - helper import and routing, single-pass fold, inverted gitignore assertion, LFS block removed, `.zst`-aware inventory check, docstring posture note

**Verification**:

- `python3 scripts/validate_datasets.py --skip-missing` reports **exactly 1 error** — the
  `data/proof_steps_metadata.json` count mismatch and nothing else — against the recorded
  11-error baseline at `9f2bd0abc`. Exit code is still 1 because of that one pre-existing error;
  the criterion is the per-class residue, not the exit code.
- That same run's c7 section shows `Record count: 1646512`, `Metadata count: PASS (1646512 ==
  1646512)`, and a `Schema check: PASS` or only `NOTE ... Extra fields` lines (the twelve
  enrichment fields are warnings, not errors, in `check_fields`).
- `python3 scripts/validate_datasets.py` (bare) reports **exactly 7 errors**, and they are
  exactly the enumerated pre-existing set: 2 c9/c11 file-not-found, 4 c9/c11
  expected-file-missing, 1 `proof_steps` count mismatch. No error line matches
  `grep -E 'c7|ignored by git|LFS'`.
- `grep -c 'git lfs track' scripts/validate_datasets.py` is 0.
- A timing check confirms the single-pass fold. *(deviation: altered — the plan's ~12 s figure was a strip-only pass; a parse-and-validate pass over c7 measures 158.7 s, so the criterion was discharged as ONE pass of 158.7 s against the old shape's two at ~317 s.)*

---

### Phase 3: Route the Remaining Five Python Consumers Through the Helper [COMPLETED]

**Goal**: Every other Python script that reads a large dataset opens it through the shared
helper, so none of them cares whether the bytes are compressed.

**Tasks**:

- [ ] `scripts/curate_benchmark.py`: route the `load_jsonl` `open()` and the three
  `os.path.exists` guards for the medium/deep/axiom inputs. Leave the output `open(..., "w")`
  alone — this plan writes no compressed output from Python.
- [ ] `scripts/verify_benchmark.py`: route the `bench_path` existence guard and `open()`, and the
  second existence-guarded `open()` in the production-comparison block. Leave the `meta_path`
  metadata read alone.
- [ ] `scripts/validate_benchmark.py`: route the `args.input` `open()` and the
  `production_medium`/`production_deep` existence guards plus their `open()`.
- [ ] `scripts/curate_very_hard_plus.py`: route the `load_jsonl` `open()` and the `args.input`
  existence guard. Leave the append-mode bench write, the metadata read/write, and the output
  write alone.
- [ ] `scripts/validate_c5_dataset.py`: route the `Path(path).exists()` guard and the `open()`.
  This is the one caller that passes a `pathlib.Path`, so it exercises Phase 1's
  `str`-or-`Path` acceptance.
- [ ] Add the same `sys.path.insert` import block to each of the five files.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The covering check is invoking each of the five standalone CLI scripts
directly against `data/bmlogic-c7.jsonl` and a plain dataset — they import nothing from each
other, export no shared symbol, and `suite_selection_select` returns `__FULL_SWEEP__` for all
five, so no deploy-tree suite covers them and none is claimed here.

**Scope Hypothesis**: Approximately **16** dataset-level read/exists sites across these five
files — 4 in `curate_benchmark.py`, 4 in `verify_benchmark.py`, 4 in `validate_benchmark.py`,
2 in `curate_very_hard_plus.py`, 2 in `validate_c5_dataset.py` — enumerated by grep at plan
time. This supersedes the research report's carried estimate of "~8 call-site edits" across all
six consumers, which undercounted by not separating `exists()` guards from `open()` calls.
Confirm at implementation time by re-grepping `open\(|os\.path\.exists|\.exists\(` in each file
and checking that every remaining dataset-path hit is intentional (metadata reads and output
writes).

**Files to modify**:

- `scripts/curate_benchmark.py` - helper import; `load_jsonl` open and three input existence guards
- `scripts/verify_benchmark.py` - helper import; bench existence guard and open, production-comparison open
- `scripts/validate_benchmark.py` - helper import; `args.input` open and production existence guards
- `scripts/curate_very_hard_plus.py` - helper import; `load_jsonl` open and `args.input` existence guard
- `scripts/validate_c5_dataset.py` - helper import; `Path.exists()` guard and open (the `Path`-passing caller)

**Verification**:

- `python3 scripts/validate_c5_dataset.py data/bmlogic-c7.jsonl` completes against the `.zst`,
  reporting a record count of 1,646,512, and does not report "file not found".
  *(deviation: altered — not run against the full tier. This script accumulates every record
  into a Python list: measured 4.0 GiB peak RSS for 50,000 real c7 records, extrapolating to
  ~132 GiB for 1,646,512, against 30 GB RAM + 31 GB swap on this host. A full run would be
  OOM-killed and would thrash swap under three concurrent sibling dispatches. Discharged
  instead on a `.zst`-only logical path carrying 50,000 real c7 records: resolution, streaming
  and parsing all succeeded, all 25 fields present, no "file not found". The 1,646,512 count
  itself is independently verified by `count_records` and by `validate_datasets.py`. The
  accumulate shape is flagged in place, as the plan does for `upload.py`.)*
- The same script against `data/bmlogic-c5.jsonl` behaves exactly as before the change, proving
  the plain path is untouched. *(verified: output byte-identical to the same script at
  `9f2bd0abc`, both exit 1.)*
- `python3 scripts/verify_benchmark.py --help` and the other three scripts' `--help` all exit 0,
  confirming no import-time breakage from the `sys.path` block.
  *(deviation: altered — the premise is false. `verify_benchmark.py` and
  `validate_c5_dataset.py` contain no argparse at all: the first ignores `argv` entirely and
  `--help` falls through into a full read-only verification run, the second reads `argv[1]` as a
  filename. Discharged instead by executing each of the five module bodies via
  `importlib` and asserting the helper names are bound — a direct test of the thing the
  criterion was reaching for. All five pass.)*
- Each of the five scripts, run on its real inputs, produces output that does not name a missing
  `data/bmlogic-c7.jsonl`. *(verified for four; `curate_benchmark.py` discharged via a direct
  `load_pools` probe rather than a full run, because its real `--deep` input is c7 — the same
  accumulate shape — and because it WRITES `data/bmlogic-bench-candidates.jsonl`, so a
  verification run would overwrite a curated artifact.)*
- `grep -L 'dataset_io' scripts/curate_benchmark.py scripts/verify_benchmark.py
  scripts/validate_benchmark.py scripts/curate_very_hard_plus.py scripts/validate_c5_dataset.py`
  prints nothing — every one of the five imports the helper.

---

### Phase 4: Teach the Two Shell Drivers to Resolve, Stream, and Compress [COMPLETED]

**Goal**: `run_dataset_generation.sh` and `export-training-data.sh` validate through `zstd -dcq`
when only a `.zst` exists, compress after a successful validation, and never silently restart a
multi-hour run because the plain file is gone.

**Tasks**:

- [ ] Add a small resolve-and-stream idiom to both scripts (a `dataset_resolve()` returning
  whichever of `$f`/`$f.zst` exists, and a `dataset_stream()` emitting the decompressed or plain
  bytes on stdout). Keep it inline in each script rather than adding a new `scripts/lib/*.sh`
  module: `scripts/lib/` holds Python modules only today, and two short functions do not justify
  changing that.
- [ ] Rewrite `validate_output()` in `run_dataset_generation.sh` as a SINGLE streamed pass that
  yields the line count, the first line, and the last line together, then validates the first and
  last through `python3 -m json.tool`. Check the producer's status via `PIPESTATUS`, treating the
  SIGPIPE code `141` from a deliberate early read as success and any other non-zero as failure —
  today's `wc -l` / `head -1` / `tail -1` shape would otherwise cost three 16.1 GiB passes and
  swallow a `zstd` failure as an empty file.
- [ ] Apply the same single-pass rewrite to `validate_jsonl()` in `export-training-data.sh`.
- [ ] Make `detect_resume()` recognise a `.zst`-only artifact as COMPLETE, not resumable: report
  that a compressed artifact is present with nothing to resume, set `RESUME_FROM=0`, and do NOT
  enter the partial-output/truncate-last-line branch. The single frame is not appendable, so
  resume is structurally impossible rather than merely inadvisable.
- [ ] Make the generation path REFUSE to overwrite an existing `.zst` artifact unless an explicit
  flag is passed. Silently restarting a 9-hour c7 run over a complete compressed dataset is the
  specific dangerous failure this guard exists to prevent.
- [ ] Add a post-validation compression step to `run_dataset_generation.sh`: after
  `validate_output` succeeds and `cleanup_checkpoint` runs, compress with
  `zstd -T0 --long=27 --rm -f -o "$output_file.zst" -- "$output_file"`, then re-verify by
  comparing `zstd -l`'s uncompressed size and a streamed line count against the pre-compression
  count. Ordering is load-bearing: the generator keeps writing plain `.jsonl` so its checkpoint
  and append-resume survive, and the uncompressed bytes stay available for validation until
  validation has passed.
- [ ] Leave `run_dataset_tier()`'s plain-`.jsonl` output path in `export-training-data.sh`
  unchanged — that script exports, it does not own the compression step.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The covering check is `bash -n` on each script plus each script's own
`--dry-run` entry point, which exercises `detect_resume` and the validator without running a
generator — the two scripts share no sourced library, and `suite_selection_select` returns
`__FULL_SWEEP__` for both, so no deploy-tree suite covers them and none is claimed here.

**Files to modify**:

- `scripts/run_dataset_generation.sh` - resolve/stream helpers, single-pass `validate_output`, `.zst`-aware `detect_resume`, overwrite guard, post-validation compression step
- `scripts/export-training-data.sh` - resolve/stream helpers, single-pass `validate_jsonl`

**Verification**:

- `bash -n scripts/run_dataset_generation.sh` and `bash -n scripts/export-training-data.sh` both
  exit 0.
- `bash scripts/run_dataset_generation.sh --dry-run c7` exits 0 and its `detect_resume` output
  states that a complete compressed artifact is present with nothing to resume. It does NOT print
  the truncate-last-line or start-fresh branches, and it does NOT invoke `lake exe
  dataset_generator` for real.
- `bash scripts/run_dataset_generation.sh --dry-run c5` still takes the ordinary plain-`.jsonl`
  path, proving the uncompressed case is unchanged.
- `bash scripts/export-training-data.sh --dry-run c7` exits 0 with no "does not exist" warning
  for c7.
- A direct exercise of the new validation idiom against the compressed artifact — one streamed
  pass yielding count 1,646,512 with a valid-JSON first and last line, and
  `${PIPESTATUS[0]}` in `{0, 141}` — matching the plan-time measured count.
- `data/bmlogic-c7.jsonl.zst` is byte-identical before and after this phase
  (`sha256sum` compared), and `data/bmlogic-c7.jsonl` is still absent: this phase edits scripts,
  never data.

---

### Phase 5: Repair the `data/hf-dataset/` Tooling [COMPLETED WITH EXCLUSIONS]

**Goal**: The Hub upload and validation tools stop failing on dangling symlinks and a 21x-stale
record count, and read datasets through the shared helper.

**Tasks**:

- [ ] Repoint `data/hf-dataset/data/bmlogic-c7.jsonl` at `../../bmlogic-c7.jsonl.zst`, or drop
  the symlink layer for c7 and resolve from the repository root. Either is acceptable; the
  symlink repair is the smaller change and keeps `get_script_dir()`-relative resolution working.
  Both `bmlogic-c7.jsonl` and `bmlogic-c8-clean.jsonl.partial` were confirmed dangling at plan
  time via `ls -L data/hf-dataset/data/`; if either target has since appeared, say so and skip
  that repair rather than inventing one.
- [ ] Retire the `bmlogic-c8-clean.jsonl.partial` symlink. Its target does not exist and no
  `.zst` sibling exists either, so there is nothing to repoint it at — remove the symlink and the
  config entry that gates on it, rather than leaving a dangling link in the tree.
- [ ] Correct `upload.py`'s c7 `expected_records` from `77272` to `1646512`, the plan-time
  re-derived count that matches `data/bmlogic-c7_metadata.json`.
- [ ] Route `load_config`'s dataset read in `upload.py` and `check_jsonl_file`'s read in
  `validate.py` through the shared helper, importing it by a relative path from
  `data/hf-dataset/` to `scripts/lib/`.
- [ ] Add an in-code comment at `upload.py`'s `Dataset.from_list(records)` recording that
  accumulating 1.65 M enriched records into one Python list is a pre-existing out-of-memory
  shape, that streaming the reader does not fix it, and that the remedy is a separate design
  decision. FLAG only — do not restructure it here.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The covering check is `ls -L data/hf-dataset/data/` plus running
`python3 data/hf-dataset/validate.py` directly — these two tools are invoked only by hand and
import nothing from the rest of the repo, and `suite_selection_select` returns `__FULL_SWEEP__`
for both, so no deploy-tree suite covers them and none is claimed here.

**Files to modify**:

- `data/hf-dataset/upload.py` - c7 `expected_records` corrected to 1646512, `load_config` routed through the helper, `from_list` memory shape flagged in a comment
- `data/hf-dataset/validate.py` - `check_jsonl_file` routed through the helper
- `data/hf-dataset/data/bmlogic-c7.jsonl` - symlink repointed at `../../bmlogic-c7.jsonl.zst`
- `data/hf-dataset/data/bmlogic-c8-clean.jsonl.partial` - dangling symlink removed

**Verification**:

- `ls -L data/hf-dataset/data/` reports no "No such file or directory" for any remaining entry.
- `python3 data/hf-dataset/validate.py` reaches c7 and reports a record count of 1,646,512
  matching the corrected `expected_records`, rather than a missing-file error.
- `grep -n 'expected_records' data/hf-dataset/upload.py` shows `1646512` for the c7 config and no
  remaining `77272`.
- `grep -n 'from_list' data/hf-dataset/upload.py` shows the flagging comment immediately above it.
- No upload is attempted: `upload.py` is not run against the Hub in this phase. Task 257 is
  blocked on an account token, and this phase changes local resolution only.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `validate.py`'s stale `expected_records` for `bmlogic-c5` (2283), `bmlogic-c6` (13064) and `proof-steps` (12077) | Out of scope by this plan's own Non-Goals, which rule the `proof_steps` count discrepancy out as "a data-integrity question unrelated to compression". Deciding which of the two numbers is authoritative for c5 and c6 is the same judgment, and nothing about compression bears on it. Only c7 was in scope. | `python3 data/hf-dataset/validate.py` reports actual 6028 / 39790 / 93200 against those three expectations, and `[PASS] Config: bmlogic-c7` with `Record count = 1646512`. |
| Every edit under `data/hf-dataset/**` and the two symlink operations | Uncommittable, not unperformed. `data/` is gitignored at `.gitignore:108:/data`, and `git ls-files data/hf-dataset/` is empty, so none of this phase's `data/` work is carried by any commit or reachable from a clone. | `git check-ignore -v data/hf-dataset/upload.py` → `.gitignore:108:/data`. The committable part of this phase (the `zstd -f` fix across three `scripts/` files) landed as `b89d88e37`. |

---

### Phase 6: Documentation, Posture Record, and Cross-Consumer Verification [COMPLETED]

**Goal**: The stale documentation is corrected, the storage posture is written down where the
next reader will find it, and every consumer touched by Phases 2-5 is verified together against
the compressed artifact.

**Tasks**:

- [ ] Correct `data/README.md`'s c7 row from "~14,000 records, ~39 MB" to the measured
  1,646,512 records / 16.1 GiB raw / 152 MiB compressed.
- [ ] Record the storage posture in `data/README.md`: datasets are gitignored, held locally as
  `.jsonl` or `.jsonl.zst` with `.zst` canonical for the large tiers, and published to Hugging
  Face Hub as the canonical remote. Name `scripts/lib/dataset_io.py` as the sanctioned read path
  and `zstd -d data/bmlogic-c7.jsonl.zst` as the manual restore.
- [ ] Add an explicit `data/*.jsonl.zst` line to `.gitignore` beside the existing
  `data/*.jsonl`. The broader `/data` rule already covers it (confirmed at plan time via
  `git check-ignore -v data/bmlogic-c7.jsonl.zst`, which names `.gitignore:108:/data`), so this
  documents intent rather than closing a leak.
- [ ] Re-run every consumer touched in Phases 2-5 in one pass and record each verdict, so the
  task closes on observed results rather than per-phase recollection.
- [ ] Record, as a follow-up note in this task's `records/` directory, that the research report's
  recommended context file (`context/project/lean4/patterns/compressed-dataset-io.md`) belongs to
  a task filed in the repository that owns the lean extension's source store, carrying the two
  measured `IO.Process` idioms and the non-appendable-single-frame constraint.

**Timing**: 1 hour

**Depends on**: 2, 3, 4, 5

**Verification Tier**: full

**Files to modify**:

- `data/README.md` - c7 row corrected; storage-posture paragraph added
- `.gitignore` - explicit `data/*.jsonl.zst` line beside the existing `data/*.jsonl`
- `specs/604_support_zstd_compressed_jsonl_datasets/records/context-followup.md` - new: the source-store context-file follow-up note

**Verification**:

- `python3 scripts/validate_datasets.py --skip-missing` reports exactly 1 error (the
  `proof_steps` count mismatch) and c7 validates at 1,646,512 records — the per-class target
  residue recorded in this plan's baseline section, against the 11-error baseline at `9f2bd0abc`.
- `python3 scripts/validate_datasets.py` (bare) reports exactly 7 errors, all of them the
  enumerated pre-existing c9/c11 and `proof_steps` set, with no error line matching
  `grep -E 'c7|ignored by git|LFS'`.
- `python3 scripts/validate_c5_dataset.py data/bmlogic-c7.jsonl` and
  `python3 data/hf-dataset/validate.py` both reach c7 and both report 1,646,512.
- `bash scripts/run_dataset_generation.sh --dry-run c7` and
  `bash scripts/export-training-data.sh --dry-run c7` both exit 0 with no missing-c7 warning.
- `grep -n '1,646,512\|1646512' data/README.md` matches, and `grep -c '14,000' data/README.md`
  is 0.
- `git check-ignore -v data/bmlogic-c7.jsonl.zst` exits 0.
- `sha256sum data/bmlogic-c7.jsonl.zst` is unchanged from its value at this task's start, and
  `data/bmlogic-c7.jsonl` is still absent — this whole task reads the dataset and never rewrites
  it.
- **In-dispatch scoped check**: `bash .claude/scripts/verify-touched.sh` passed this phase's own
  touched paths explicitly (`data/README.md .gitignore` plus the `records/` note), never the
  no-argument form, which under a shared working tree would sweep in sibling task 298's edits.
  Record the verdict it prints.
- **Deferral**: the complete gate set is DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not independently run in this dispatch. Record in
  this phase's verification notes that the full set was deferred to the batch stage rather than
  run here. Note for the implementer that `scripts/verify-all.sh` (the repo's own ten-check CI
  aggregator) takes over 10 minutes and that no check it runs reads this plan's file set, per the
  plan-time gate audit above.

---

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no Lean theorem deliverable. The task is `IO`-level path resolution and subprocess
plumbing across Python and shell; research enumerated every `IO.FS` reader under `BimodalTools/`
and `Tests/BimodalToolsTest/` and found none that reads a large dataset, so the one Lean question
the task description posed is answered by an absence rather than by a proof obligation. See
`## Decisions` item 7 for the full rationale.

## Testing & Validation

- [ ] `scripts/lib/dataset_io.py` resolves, streams, and counts both `data/bmlogic-c7.jsonl`
      (via the `.zst`) and `data/bmlogic-c4.jsonl` (plain), with a matching count on each.
- [ ] A deliberate early `break` over an `open_dataset` stream raises nothing (SIGPIPE path).
- [ ] A missing `zstd` CLI with `zstandard` absent raises one clear error naming both routes.
- [ ] `validate_datasets.py --skip-missing`: exactly 1 error, c7 validated at 1,646,512 records.
- [ ] `validate_datasets.py` bare: exactly 7 errors, all pre-existing c9/c11/`proof_steps`.
- [ ] All five remaining Python consumers import the helper and run against c7 without a
      missing-file error; each still behaves unchanged on a plain `.jsonl`.
- [ ] `bash -n` clean on both shell drivers; `--dry-run c7` and `--dry-run c5` both exit 0 with
      the expected resume verdict.
- [ ] `ls -L data/hf-dataset/data/` reports no dangling symlink; `validate.py` reaches c7.
- [ ] `data/README.md` carries the corrected c7 figures and the storage-posture paragraph.
- [ ] `sha256sum data/bmlogic-c7.jsonl.zst` unchanged end-to-end; `data/bmlogic-c7.jsonl` absent
      throughout.
- [ ] No step at any point decompressed to a temporary file (`df -h .` headroom never drops by
      GiB).

## Artifacts & Outputs

- `scripts/lib/dataset_io.py` — new shared helper (`resolve_dataset_path`, `dataset_exists`,
  `open_dataset`, `count_records`).
- `scripts/validate_datasets.py` — helper-routed, single-pass, post-migration posture repaired.
- `scripts/curate_benchmark.py`, `scripts/verify_benchmark.py`, `scripts/validate_benchmark.py`,
  `scripts/curate_very_hard_plus.py`, `scripts/validate_c5_dataset.py` — helper-routed.
- `scripts/run_dataset_generation.sh` — resolve/stream, `.zst`-aware resume, overwrite guard,
  post-validation compression step.
- `scripts/export-training-data.sh` — resolve/stream, single-pass validation.
- `data/hf-dataset/upload.py`, `data/hf-dataset/validate.py` — helper-routed, c7
  `expected_records` corrected, memory shape flagged.
- `data/hf-dataset/data/bmlogic-c7.jsonl` — symlink repointed;
  `bmlogic-c8-clean.jsonl.partial` — removed.
- `data/README.md` — corrected c7 row and storage-posture record.
- `.gitignore` — explicit `data/*.jsonl.zst` line.
- `scripts/README.md` — `lib/` table row for the new helper.
- `specs/604_support_zstd_compressed_jsonl_datasets/records/context-followup.md` — the
  source-store context-file follow-up note.

## Rollback/Contingency

Every change in this plan is a source edit plus two symlink operations; no dataset bytes are
written, so the only data at risk is the symlink layer under `data/hf-dataset/data/`, which is
reconstructible from its targets.

- **Per-phase**: each phase is independently revertible by `git revert` of its own commit. Phases
  2-5 touch pairwise disjoint files, so reverting one does not disturb the others. Reverting
  Phase 1 requires reverting Phases 2-5 first, since they import the helper.
- **If a consumer cannot be made to read the `.zst`**: fall back to leaving that one consumer on
  the plain path and recording it as a reasoned exclusion with the measured failure, rather than
  decompressing c7 to disk — 19 GB free against 16.1 GiB makes a temporary decompression a
  failure mode of its own, not a fallback.
- **If the working tree must be reverted wholesale**: this is a genuine rollback, so take the
  snapshot first per `context/contracts/recovery.md`'s rollback rung (including its
  out-of-scope override flag for the deliberate whole-tree case) and only then run the
  destructive command. Do not emit a bare `git-snapshot.sh 604` as a routine start-of-phase
  precaution; use `--no-revert` for an ordinary defensive checkpoint.
- **Sibling-concurrency contingency**: task 298 is dispatched on this same working tree with
  `data/bmlogic-c7.jsonl` in its `file_scope`. No phase here declares, writes, or deletes that
  path. If a foreign commit or a foreign uncommitted modification appears in this plan's file
  set, STOP and report it after checking `git log` to confirm the work is not this task's own,
  per `context/contracts/territory.md`'s Cross-Task Territory section.
