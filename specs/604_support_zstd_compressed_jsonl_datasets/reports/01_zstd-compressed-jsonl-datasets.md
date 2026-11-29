# Research Report: Task #604

**Task**: 604 - support_zstd_compressed_jsonl_datasets
**Started**: 2026-11-28T21:06:30Z
**Completed**: 2026-11-28T21:18:00Z
**Effort**: Medium (implementation: one shared Python helper, ~8 call-site edits, one shell
compression step, no Lean source change strictly required)
**Dependencies**: 631 (complete — both named scripts confirmed deleted), 632 (complete —
`BimodalTools/` relocation confirmed)
**Sources/Inputs**:
- Codebase sweep: `scripts/*.py`, `scripts/*.sh`, `BimodalTools/*.lean`,
  `Tests/BimodalToolsTest/`, `lakefile.toml`, `data/hf-dataset/`, `data/*_metadata.json`,
  `.gitignore`
- Compiled Lean probes via lean-lsp `lean_run_code` (zstd subprocess, read and write)
- Measured shell/Python probes against `data/bmlogic-c7.jsonl.zst`
- `specs/298_fix_c7_labeling_bug_and_regenerate_dataset/logs/driver.log`
**Artifacts**:
- `specs/604_support_zstd_compressed_jsonl_datasets/reports/01_zstd-compressed-jsonl-datasets.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The compressed artifact is complete and sound, and the data-integrity defect this repo still
  documents as live is already resolved.** Measured in this session:
  `zstd -dc data/bmlogic-c7.jsonl.zst | wc -l` = **1,646,512**, exit 0, exactly matching
  `data/bmlogic-c7_metadata.json` `.total_records` = 1,646,512. `zstd -l` reports 1 frame,
  16.1 GiB uncompressed, 108.705x ratio, XXH64 checksum. The compressed file is the finished
  output of the c7 regeneration, not a snapshot of a truncated one.
- **No Lean executable reads a large `.jsonl` dataset.** The Lean side is writer-only for big
  data. Every Lean reader found (`BenchmarkOracleMain`, `TheoremLibraryPipelineMain`,
  `FormulaEnumerator`'s marker file, `DatasetGeneratorMain`'s checkpoint) reads a small file by
  whole-file `IO.FS.readFile`. **Item (3) of the task description collapses: no Lean decompression
  work is required at all.** Streaming through a `zstd` subprocess nonetheless works in both
  directions — proven by compiled probes below — and is available if a future reader needs it.
- **One shared Python helper, measured working, is the whole Python story.** A prototype
  `open_dataset()` that transparently resolves `path` -> `path + ".zst"` and streams through
  either the optional `zstandard` package or the `zstd` CLI passed `validate_datasets.py`'s own
  acceptance gate against the compressed c7 in **11.6 seconds for one pass over 16.1 GiB**.
- **No new Python dependency is needed.** `zstd` CLI v1.5.7 is on PATH; the `zstandard` package
  is absent; Python is 3.13.15, which predates the stdlib `compression.zstd` module (3.14+) —
  `import compression` fails. The subprocess path is the dependency-free default, with
  `zstandard` as an optional fast path if it ever appears.
- **Disk capacity, not compatibility, is the binding constraint.** 19 GB free on a 96%-full
  457 GB volume against a 16.1 GiB decompressed c7. Decompress-to-temp-file is not viable and
  neither is regenerating c7 as a plain `.jsonl`. **Streaming is mandatory, not preferred.**
- **Recommended approach**: `scripts/dataset_io.py` exposing `open_dataset()`,
  `resolve_dataset_path()`, `dataset_exists()`, `count_records()`; route the 6 Python consumers
  and the 2 `data/hf-dataset/` tools through it; add a post-validation `zstd` step to
  `run_dataset_generation.sh` keeping Lean's plain-`.jsonl` append-resume intact; repair the two
  dangling `data/hf-dataset/data/` symlinks; and strip `validate_datasets.py`'s pre-existing,
  zstd-unrelated Git LFS / not-gitignored assertions, which task 257 already invalidated.

## Context & Scope

`data/bmlogic-c7.jsonl` was compressed to `data/bmlogic-c7.jsonl.zst` (16.1 GiB -> 152 MiB) to
reclaim disk. Consumers hardcoding the plain path are broken. The research questions set by the
dispatch were: (1) inventory every `.jsonl` dataset reader/writer; (2) choose the Python approach
and how its dependency is provided; (3) decide how Lean executables handle compressed data;
(4) reconcile with the Hugging Face Hub storage migration.

Scope boundary established by this research: only the **large generated training datasets** are
compression candidates. The small committed/generated `.jsonl` artifacts
(`typst/generated/machine-appendix.jsonl`, `data/registry-statements.jsonl`,
`data/proof-mode-*.jsonl`, `data/theorem-library-*.jsonl`, `data/axiom-instances.jsonl`,
`data/bmlogic-bench*.jsonl`) are kilobytes-to-megabytes, are consumed by sync checks that diff
their exact bytes, and are explicitly **out of scope**.

### Premise corrections against the live tree

The task record was last written 73 days before this dispatch. Four of its premises are false
against live code, each re-derived in this session:

| Description premise | Live state |
|---|---|
| "path fields in `data/*_metadata.json`" | **No such fields exist.** All 20 `data/*_metadata.json` files were parsed; none has any key containing `path` or `file`. Nothing to update here. |
| "`lakefile.lean`" | The repo has **`lakefile.toml`**. Its only `data/` mentions are seven `# Run with: ...` comments, not consumed paths. |
| "`Tests/BimodalTest/Automation/ProofFirstTests.lean`" (now `Tests/BimodalToolsTest/`) | Writes and probes `/tmp/pf_cli.jsonl`. Reads **no** dataset. Not a consumer. |
| "`typst-machine-appendix.sh`, `typst-sync-check.sh`" | Both touch only `typst/generated/machine-appendix.jsonl`, a committed byte-diffed artifact. **Not dataset consumers.** |

Confirmed as expected from dependency 631: `scripts/migrate_schema_v2.py` and
`scripts/standardize_metadata.py` are both absent.

## Findings

### Codebase Patterns

#### Inventory — Python consumers of large datasets (6 files, all plain `open()`)

| File | Role | Large-dataset touchpoints |
|---|---|---|
| `scripts/validate_datasets.py` | Schema/count gate | `DATASETS` list `path` entries (lines 50, 57, 64, 71, 78, 85); readers `count_lines` (L101), `read_first_last` (L112); `final_datasets` gitignore list (L245-250) |
| `scripts/curate_benchmark.py` | Benchmark curation | `load_jsonl` (L64-67); defaults `--medium`/`--deep` (L552, L554); `os.path.exists` guards (L81-83) |
| `scripts/verify_benchmark.py` | Benchmark verification | `deep_path` default (L41); readers L58, L179 |
| `scripts/validate_benchmark.py` | Benchmark validation | `--production-deep` default (L41); readers L50, L96 |
| `scripts/curate_very_hard_plus.py` | c9 curation | `load_jsonl` (L37-44); `--input` default (L107) |
| `scripts/validate_c5_dataset.py` | c5 validation | positional path; reader L59 |

`scripts/finalize_benchmark.py` reads/writes only the small `bmlogic-bench*` files — included for
completeness, not a compression target.

**Naming hazard**: `scripts/generate_dataset.py:47` already defines a function named
`load_dataset`. The new helper must not reuse that name; `open_dataset` is free.

#### Inventory — Shell consumers

| File | Role | Disposition |
|---|---|---|
| `scripts/run_dataset_generation.sh` | Primary generation driver | **In scope.** `run_c7()` L413 hardcodes `data/bmlogic-c7.jsonl`; `wc -l` L403/L437; `validate_output` L240-253 uses `head -1`/`tail -1` piped to `python3 -m json.tool`; `detect_resume` reads the partial output and passes `RESUME_FROM` for append-mode resume |
| `scripts/export-training-data.sh` | c5/c7 export wrapper | **In scope.** `run_dataset_tier()` L257 builds `data/bmlogic-${t}.jsonl`; `validate_jsonl` L181-204 uses `wc -l`, `head -1`, `tail -1` |
| `scripts/theorem-library-pipeline.sh`, `proof-mode-adequacy-sweep.sh`, `proof-mode-cost-baseline.sh`, `typst-machine-appendix.sh`, `typst-sync-check.sh` | Small generated artifacts | **Out of scope** (see Context & Scope) |

#### Inventory — Lean, `lakefile.toml`, tests

Every `IO.FS` call site in `BimodalTools/` and `Tests/BimodalToolsTest/` was enumerated.

**Readers** (all small files, all whole-file `IO.FS.readFile`):

| Site | Reads | Size |
|---|---|---|
| `BimodalTools/BenchmarkOracleMain.lean:285` | `data/bmlogic-bench-candidates.jsonl` (default, L266) | 1.8 MB |
| `BimodalTools/TheoremLibraryPipelineMain.lean:229,245` | `data/registry-statements.jsonl`, pipeline records | 157 KB, 20 MB |
| `BimodalTools/FormulaEnumerator.lean:1700` | enumeration marker file | tiny |
| `BimodalTools/DatasetGeneratorMain.lean:1040` | `<output>.checkpoint` | tiny |

**Writers**: `DatasetGeneratorMain.lean` (streaming `IO.FS.Handle`, L359/L1126, mode selected for
append-resume), `ProofExtractorMain`, `TableauProofStepsMain`, `BenchmarkAnchorsMain`,
`ContrastiveGenerator`, `ProofFirstGenerator`, `MachineAppendixMain`,
`TheoremLibraryPipelineMain`.

`BimodalTools/DatasetValidatorMain.lean` (the `dataset_validator` exe) performs **zero file IO** —
it enumerates and labels in memory.

No Lean source references `bmlogic-c5`/`c6`/`c7` as an input path. `lakefile.toml` references
`data/` only in comments.

#### Inventory — `data/hf-dataset/` tooling (both already broken, independently of zstd)

- `data/hf-dataset/data/bmlogic-c7.jsonl` and `bmlogic-c8-clean.jsonl.partial` are **dangling
  symlinks** (`ls -L` reports "No such file or directory"). `upload.py` resolves
  `base_dir / config["file"]` with `base_dir = get_script_dir()`, i.e. through exactly those
  symlinks, so `upload.py` and `validate.py` already fail for c7.
- `upload.py:103` declares `"expected_records": 77272` for c7 — stale by 21x against the measured
  1,646,512.
- `upload.py:262-270` accumulates **every record into one Python list** before
  `Dataset.from_list(records)`. At 1.65 M records x 28 fields this is a pre-existing
  out-of-memory design, unrelated to compression and not fixable by a streaming reader alone.
- `data/hf-dataset/requirements.txt` pins `datasets`, `huggingface_hub`, `pyarrow`, `pyyaml` —
  and is the **only** Python dependency manifest in the repo. There is no root
  `requirements.txt`, `pyproject.toml`, `setup.py`, `flake.nix`, or `shell.nix`.

#### Pre-existing staleness that the implement phase will collide with

`scripts/validate_datasets.py` cannot pass today for reasons that have nothing to do with zstd:

- L245-262 asserts the final datasets are **NOT** gitignored. `.gitignore` carries both
  `data/*.jsonl` (L69) and `/data` (L108), so every one of them **is** ignored. Each becomes a
  `FAIL`.
- L278-305 asserts Git LFS tracks four dataset paths. There is **no `.gitattributes` file**;
  task 257's summary records clearing all four LFS lines. Four more `FAIL`s.

These two blocks were invalidated by the deliberate move to Hugging Face Hub storage. They must
be removed or inverted as part of this work, or "verify every updated consumer" is unsatisfiable.

`data/README.md:18` describes c7 as "~14,000 records, ~39 MB" — stale by ~118x.

#### Environment measurements

| Probe | Result |
|---|---|
| `zstd --version` | `v1.5.7`, at `/run/current-system/sw/bin/zstd` |
| `python3 --version` | `3.13.15` |
| `import zstandard` | `ModuleNotFoundError` |
| `import compression.zstd` | `ModuleNotFoundError: No module named 'compression'` (stdlib zstd is 3.14+) |
| `df -h .` | 457 G total, 415 G used, **19 G available, 96%** |
| `zstd -l data/bmlogic-c7.jsonl.zst` | 1 frame, 0 skips, 152 MiB -> 16.1 GiB, 108.705x, XXH64 |

The single-frame layout means the file is **neither seekable nor appendable**: no random access,
and no way to add records without rewriting the frame. `zstd -l` does read the uncompressed size
straight from the frame header, so a size check needs no decompression.

#### Compiled Lean probes (run this session via lean-lsp `lean_run_code`)

Both directions work; Lean needs no native zstd binding.

**Write** — `IO.Process.spawn` with `stdin := .piped`, then `takeStdin` (dropping the handle is
what makes `zstd` see EOF), then `child.wait`:

```
exit=0 stderr=
```
Verified externally: `zstd -dc` of the probe output yields exactly 1000 lines, last record
`{"id": 999, "label": "invalid"}` intact, `zstd -l` shows a valid single frame with XXH64.

**Read** — `IO.Process.spawn` of `zstd -dcq -- <path>` with `stdout := .piped`, consumed by a
`child.stdout.getLine` loop:

```
exit=0 lines=1000 first={"id": 0, "label": "invalid"}
```

Toolchain note surfaced by the probe: on Lean v4.33.0-rc1 `String.trim` is deprecated in favour
of `String.trimAscii`, whose return type is `String.Slice`, not `String`.

### External Resources

- `zstd` CLI 1.5.7 flags relevant here: `-dcq` (decompress to stdout, quiet), `-f` (overwrite),
  `-o PATH`, `-l` (frame listing), `--rm` (remove source after success), `-T0` (all cores),
  `--long=27` (long-range matching, valuable at this 108x redundancy), `--adapt`.
- `zstandard` (python-zstd bindings) exposes `ZstdDecompressor().stream_reader(fh)`, wrappable in
  `io.TextIOWrapper` — the optional fast path, avoiding a subprocess hop.
- PEP 784 added `compression.zstd` to the Python stdlib in 3.14. Not available on 3.13.15.
- Mathlib / lean-lsp searches were not applicable: this task contains no theorem-proving content.
  `lean_run_code` was used instead as a compiled probe harness, which is the appropriate
  evidence tier for an IO/subprocess question.

### Recommendations

**R1. Add `scripts/dataset_io.py` with `open_dataset()` / `resolve_dataset_path()` /
`dataset_exists()` / `count_records()`, subprocess-first with `zstandard` as an optional fast
path, and route all 6 Python dataset consumers through it.**
[VERIFIED: PASS — a prototype of exactly this helper was run against
`data/bmlogic-c7.jsonl.zst` under `validate_datasets.py`'s own acceptance gate (its
`check_fields` against `TRAINING_FIELDS`, plus the metadata-count cross-check). Result:
`records: 1646512`, `metadata.total_records: 1646512`, `count match: True`,
`field errors: []`, `GATE: PASS`, in `single-pass seconds: 11.6`. The twelve enrichment fields
present in the records surface as `NOTE ... Extra fields`, which `check_fields` treats as
warnings, not errors. The prototype's plain-`.jsonl` path was separately confirmed against
`data/bmlogic-c4.jsonl`, and the early-`break` SIGPIPE path (exit `-13`) was confirmed not to
raise.]

The measured contract the implementation should preserve:

```python
resolve_dataset_path("data/bmlogic-c7.jsonl")  # -> "data/bmlogic-c7.jsonl.zst"
dataset_exists("data/bmlogic-c7.jsonl")        # -> True
with open_dataset("data/bmlogic-c7.jsonl") as f:   # line-iterable text stream
    ...
```

Plain `.jsonl` keeps working unchanged (the dispatch's standing requirement): `open_dataset`
returns a bare `open()` handle when the resolved path does not end in `.zst`. Call sites keep
naming the logical `.../bmlogic-c7.jsonl` path, so no default argument, no `--deep` flag, and no
`DATASETS` entry needs its spelling changed — only its `open()`/`os.path.exists` call swapped.

**R2. Do not add `zstandard` as a required dependency.**
[No compiled gate applicable — this is a dependency-provisioning preference, not a claim the
corpus can refute. The facts it rests on are measured above: `zstd` 1.5.7 on PATH, `zstandard`
absent, Python 3.13.15 without stdlib zstd, and no root dependency manifest in which to declare
one.] Guard the `zstandard` import with `try/ImportError` and fall back to the CLI; raise a clear
error only when both are missing. If `zstandard` is ever wanted, `data/hf-dataset/requirements.txt`
is the only existing manifest, and adding it there would wrongly couple local dataset reading to
the HF upload path — prefer the CLI.

**R3. Make no Lean source change for decompression. Keep `dataset_generator` writing plain
`.jsonl` and compress as a separate post-validation step in `run_dataset_generation.sh`.**
[VERIFIED: PASS — the premise was checked, not assumed. Every `IO.FS` reader in `BimodalTools/`
and `Tests/BimodalToolsTest/` was enumerated; none reads a large dataset, and
`BimodalTools/DatasetValidatorMain.lean` does no file IO at all. The capability was separately
proven available but unneeded: the write probe exited 0 with 1000 records verified by `zstd -dc`,
and the read probe exited 0 with `lines=1000`.]

Writing `.jsonl.zst` directly from Lean is **technically proven but should be rejected**: `zstd
-l` confirms the format is a single non-appendable frame, which would destroy
`DatasetGeneratorMain`'s checkpoint plus append-mode resume (`detect_resume` /`RESUME_FROM`) — the
exact mechanism that let the 9-hour c7 run survive to completion. Compressing after
`validate_output` succeeds keeps resume intact and keeps the uncompressed bytes available for the
`head -1`/`tail -1`/`wc -l` validation that already exists.

**R4. Teach `run_dataset_generation.sh` and `export-training-data.sh` to validate through
`zstd -dc` when only a `.zst` exists, and to compress on success with `zstd --rm`.**
[VERIFIED: PASS — the validation primitives these scripts use were run against the compressed
artifact: `zstd -dc data/bmlogic-c7.jsonl.zst | wc -l` returned `1646512` with exit 0, and
`zstd -dc ... | head -1` parsed as JSON with the expected 28 keys. `zstd -l` supplies the
uncompressed size with no decompression at all.]

Shape: a `dataset_path()` resolver mirroring R1's, so `validate_output`/`validate_jsonl` read via
`zstd -dcq -- "$f"` for a `.zst` and plain redirection otherwise. **Capacity caveat the plan must
carry**: with 19 GB free against 16.1 GiB decompressed, a fresh c7 generation plus compression
step leaves under 3 GB headroom. If disk is not freed first, the `IO.Process`-piped direct-write
path proven in the Lean probe becomes the only way to regenerate c7 at all — at the cost of
resume. That is a capacity decision, not a design one.

**R5. Strip `validate_datasets.py`'s Git LFS block (L278-305) and invert its not-gitignored
assertion (L245-262).**
[VERIFIED: FAIL — measured against the live tree, these assertions cannot pass:
`.gitignore` contains both `data/*.jsonl` (L69) and `/data` (L108), so the `final_datasets`
loop's "is NOT ignored (correct)" branch is unreachable and all six paths `FAIL`; and no
`.gitattributes` file exists, so `git lfs track` names none of the four paths and all four
`FAIL`. Revised to: remove the LFS block outright and invert the gitignore check to assert the
datasets ARE ignored, matching the deliberate Hugging Face Hub storage posture. Without this,
"verify every updated consumer" is unsatisfiable for reasons unrelated to compression.]

Note for the plan: `.gitignore`'s `data/*.jsonl` pattern does not itself match `.jsonl.zst`;
`/data` covers it, so there is no live leak, but extending the explicit pattern to
`data/*.jsonl.zst` documents the intent.

**R6. Repair the two dangling `data/hf-dataset/data/` symlinks and correct `upload.py`'s c7
`expected_records`.**
[VERIFIED: PASS — `ls -L data/hf-dataset/data/` reports "No such file or directory" for
`bmlogic-c7.jsonl` and `bmlogic-c8-clean.jsonl.partial`, and `upload.py:103` reads
`"expected_records": 77272` against the measured 1,646,512.] Point the c7 symlink at
`../../bmlogic-c7.jsonl.zst` (and have `validate.py`/`upload.py` resolve through R1's helper), or
drop the symlink layer and resolve from the repo root. Either way, flag — do not silently fix —
`upload.py`'s accumulate-all-records-in-memory design (L262-270): streaming the reader does not
make `Dataset.from_list` of 1.65 M enriched records viable, and that is a separate decision.

**R7. Update `data/README.md`'s c7 row and record the `.zst`-as-canonical convention there.**
[No compiled gate applicable — documentation text.] Current row reads "~14,000 | ~39 MB" against
the measured 1,646,512 records / 16.1 GiB (152 MiB compressed).

## Decisions

1. **Scope limited to large generated training datasets.** The small committed `.jsonl`
   artifacts are excluded: `typst-sync-check.sh` byte-diffs
   `typst/generated/machine-appendix.jsonl`, and compressing it would break that check for no
   space gain.
2. **Transparent path resolution over an explicit format flag.** Call sites keep naming
   `data/bmlogic-c7.jsonl`; the helper resolves to `.zst` when only that exists. This confines
   the edit at each of ~8 call sites to the `open()`/`exists()` line and keeps plain `.jsonl`
   working with no flag plumbing.
3. **Subprocess-first, `zstandard`-optional.** Driven by the measured environment, not
   preference: the CLI is present, the package is not, Python 3.13 has no stdlib zstd, and the
   repo has no root dependency manifest.
4. **Lean stays uninvolved in decompression; generators keep writing plain `.jsonl`.** Grounded
   in the enumerated absence of any large-dataset Lean reader, and in preserving
   `DatasetGeneratorMain`'s append-resume against a non-appendable single-frame format.
5. **Task 257 reconciliation — local `.zst` is the canonical local store; HF Hub remains the
   canonical remote.** Task 257 is `blocked` on an external prerequisite (an HF account, org and
   write token), so it cannot be the near-term answer to local disk pressure. The two are
   complementary: `.gitignore` already removes datasets from git, and R1's helper is what a
   future `upload.py` would stream from. Nothing in this task should wait on 257, and nothing in
   it forecloses 257.
6. **`open_dataset`, not `load_dataset`**, as the helper name — `scripts/generate_dataset.py:47`
   already binds `load_dataset`.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| **Concurrent sibling task 298 declares `data/bmlogic-c7.jsonl` in its `file_scope`, and its resume instructions say to re-launch a ~9-hour regeneration "if it vanished with no terminal line".** It must not. | Verified in this session: `specs/298_.../logs/driver.log` ends `SUCCESS: c7 regenerated with 1646512 records, no stall at 13,750` at 2026-08-25T05:06:49, with the label distribution 49,327 valid / 1,378,213 invalid / 218,972 timeout — matching `bmlogic-c7_metadata.json` field for field. No `dataset_generator` process is running and no `data/*.bak` exists. The absent plain `.jsonl` is **this** task's compression, not a failed run. Task 298's Phase 4 is done in fact and its only remaining action is the status transition. A re-launch would burn 9 hours and need 16 GiB against 19 GB free. |
| 19 GB free, 96% full; 16.1 GiB decompressed c7 | Streaming only — never decompress to a temp file. `proof_steps.jsonl` (1.65 GB) and `bmlogic-c6.jsonl` (151 MB) are the next compression candidates if headroom is needed; `zstd -l`'s 108x ratio on this data shape makes that attractive. |
| Repeated full passes are expensive at 11.6 s each | `validate_datasets.py` currently makes two passes (`count_lines`, then `read_first_last`). Fold them into one pass while editing; the prototype gate did exactly that and read first record, last record and count in 11.6 s total. |
| Silent `zstd` subprocess failure read as a short/empty dataset | Always check the child exit status. The prototype raises on any code other than 0 or `-13` (SIGPIPE from a deliberate early `break`), which is the failure mode a naive `Popen` wrapper would swallow as "end of file". |
| Single-frame format gives no random access | Accepted. No consumer seeks; every reader is a forward line scan. If seeking is ever needed, `zstd --format=zstd` with a seekable-frame index (or `t2sz`) is the migration, not a redesign of the helper. |
| `validate_datasets.py`'s LFS/gitignore blocks fail for unrelated reasons, masking real zstd regressions | R5: fix them in the same change, so a green run means something. |

## Tactic Survey Results

- Not applicable (no tactic survey performed). This task contains no proof goals; the Lean work
  is `IO`-level subprocess plumbing. The compiled-probe evidence that would otherwise live here
  is reported under "Compiled Lean probes" in Findings.

## Context Extension Recommendations

- **Topic**: Compressed dataset access across the Python/shell/Lean boundary.
  **Gap**: No context file records that `zstd` is the project's dataset compression format, that
  the CLI (not a Python package) is the sanctioned access path, or that Lean reaches zstd only
  through `IO.Process.spawn`.
  **Recommendation**: add `context/project/lean4/patterns/compressed-dataset-io.md` once this
  task lands, carrying the two measured `IO.Process` idioms (the `takeStdin`-drops-to-signal-EOF
  write pattern and the `child.stdout.getLine` read loop) and the non-appendable-single-frame
  constraint that rules out direct `.zst` writing from a resumable generator.
- **Topic**: Dataset storage posture after the Hugging Face migration.
  **Gap**: `scripts/validate_datasets.py` still encodes the pre-migration posture (datasets
  committed, LFS-tracked, not gitignored) 
  while `.gitignore` and the absent `.gitattributes` encode the post-migration one. Nothing
  records which is intended.
  **Recommendation**: state the posture in `data/README.md` — datasets are gitignored, held
  locally as `.jsonl` or `.jsonl.zst`, and published to HF Hub — so the next reader does not
  re-litigate it from the stale gate.

## Appendix

### Measured probes run in this session

```
zstd -dc data/bmlogic-c7.jsonl.zst | wc -l          -> 1646512   (exit 0)
zstd -l  data/bmlogic-c7.jsonl.zst                  -> 1 frame, 152 MiB -> 16.1 GiB, 108.705x, XXH64
zstd --version                                      -> v1.5.7
python3 --version                                   -> 3.13.15
python3 -c 'import zstandard'                       -> ModuleNotFoundError
python3 -c 'import compression.zstd'                -> ModuleNotFoundError (no 'compression')
df -h .                                             -> 457G total / 415G used / 19G avail / 96%
ls -L data/hf-dataset/data/                         -> bmlogic-c7.jsonl: No such file or directory
                                                       bmlogic-c8-clean.jsonl.partial: likewise
ls scripts/migrate_schema_v2.py scripts/standardize_metadata.py -> both absent (dependency 631)
tail specs/298_.../logs/driver.log                  -> SUCCESS: c7 regenerated with 1646512 records
pgrep -af 'bin/dataset_generator'                   -> no generator process
```

### Prototype gate run (R1's evidence)

Prototype helper and gate driver:
`/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/7cbc323d-fe94-4967-8308-38cb67501873/scratchpad/proto_dataset_io.py`
and `.../scratchpad/gate_c7.py`. The gate imports `scripts/validate_datasets.py` and calls its
real `check_fields` against `TRAINING_FIELDS`. Output:

```
NOTE first record: Extra fields (not in spec): ['countermodel_consistent', 'decision_method',
  'enriched_countermodel', 'formula_folded_json', 'formula_folded_sexpr', 'formula_folded_str',
  'generation_mode', 'interestingness_score', 'interestingness_tier',
  'proof_reconstruction_method', 'rule_profile', 'semantic_countermodel']
NOTE last record: Extra fields (not in spec): [... same 12 ...]
single-pass seconds: 11.6
records: 1646512
metadata.total_records: 1646512
count match: True
field errors: []
GATE: PASS
```

### Search queries and tools used

- `grep -rn "bmlogic-c7"` across `*.py *.sh *.lean *.json *.toml *.md *.typ`
- `grep -rln "jsonl"` over `scripts/*.py`, `scripts/*.sh`, and all `*.lean` outside `.lake/`
- `grep -nE "IO\.FS|IO\.Process"` over `BimodalTools/*.lean` and `Tests/BimodalToolsTest/*.lean`
- Per-file Python parse of all 20 `data/*_metadata.json` for any `path`/`file` key
- lean-lsp `lean_run_code` x3 (one syntax iteration, then the write and read probes)
- `specs/state.json` query for the statuses of the dataset-cluster tasks
