# Implementation Plan: Task #231

- **Task**: 231 - dataset_regeneration_automation
- **Status**: [IMPLEMENTING]
- **Effort**: 11 hours
- **Dependencies**: None (the sibling task that landed `scripts/lib/dataset_io.py` and converted six Python consumers completed earlier in this same batch run)
- **Research Inputs**: specs/231_dataset_regeneration_automation/reports/01_dataset_sync_automation.md
- **Artifacts**: plans/01_dataset-sync-automation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Starting commit**: `cda5e4493dc68f6ab214fd2ae402be3d2d24f2a8` (all baselines in this plan were measured against this commit)

## Overview

Build one tracked Python entry point that re-derives every downstream dataset artifact from the
datasets themselves in a single streaming pass per file, so that a regeneration can no longer
leave metadata, `data/README.md`, `data/dataset-card.md`, `data/croissant.json` and
`data/bmlogic-bench-splits.json` describing a corpus that no longer exists. The script reads
every dataset through the existing `scripts/lib/dataset_io.py` (never a second path resolver,
never a decompress-to-temp), computes all per-file aggregates and all per-record schema checks in
one fused forward scan, and writes each dependent artifact through either a marker-delimited
generated block or an anchored single-line field rule that fails loudly when its anchor is
missing. Done means: a clean tree exits 0, a stale tree exits 1 in `--dry-run` and converges to
exit 0 after one write run, a malformed record or an unreadable input exits 2, and a second
consecutive run is a no-op.

### Research Integration

The research report is integrated as follows. Its siting recommendation is adopted (see
`## Decisions`). Its four measured staleness figures and the `total_count`/`total_records` bug at
`scripts/verify_benchmark.py:151` are treated as known starting facts and each assigned to a
phase. Its Recommendation 3 — extend `scripts/validate_datasets.py`'s `scan_dataset` shape to
every record rather than first/last, at O(1) memory — becomes Phase 2's core constraint, and its
warning against the `records = [...]` accumulation shape used by `curate_very_hard_plus.py`,
`finalize_benchmark.py` and `validate_c5_dataset.py` becomes an explicit prohibition there. Its
Recommendation 5 (croissant's free-text `description` counts, not only `sc:sha256`/`contentSize`)
is Phase 4's scope. Its Recommendation 6 (`data/hf-dataset/validate.py`'s `EXPECTED_COUNTS` as a
drifting duplicate) is also Phase 4.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and no roadmap
consultation was performed. `roadmap_flag` is not set, so no roadmap review or regeneration
phase is included.

## Goals & Non-Goals

**Goals**:
- One tracked, CI-reachable entry point (`scripts/sync_dataset_artifacts.py`) that re-derives
  every artifact item (1)(a)-(e) names, plus the validations items (1)(f)-(h) name.
- One fused streaming pass per dataset file: metadata aggregates, per-record schema validation,
  and train/benchmark overlap all computed in the same scan, with memory bounded by
  aggregate cardinality rather than record count.
- Idempotence as a tested property, not an aspiration: run, run again, second run reports zero
  changes and exits 0.
- A missing, unreadable or orphaned input is always an error or an explicitly printed skip
  notice that affects the exit code — never a silent pass.
- Exit-code contract: `0` clean, `1` staleness, `2` validation error, with `2` dominating `1`.
- Pipeline documentation in `data/README.md` and inventory rows in `scripts/README.md`.

**Non-Goals**:
- Item (7) (agent-context integration). Permanently out of scope by the recorded 2026-08-24 user
  decision carried in this task's description; not revisited, and no successor owns it here.
- Any dataset regeneration. No phase runs `lake exe dataset_generator`, `proof_extractor`,
  `benchmark_oracle` or `finalize_benchmark.py`. c8 is a permanent partial and c9 is permanently
  stratified by user decision; no record-count expectation anywhere in this plan assumes either
  tier is exhaustive.
- Rewriting the sidecars owned by other generators: `data/proof-mode-diagnostics_metadata.json`,
  `data/proof-mode-adequacy-sweep_metadata.json`, `data/theorem-library-pipeline_metadata.json`
  and `data/theorem-library-countermodels_metadata.json`. Each is written by its own script from
  its own pinned source (the first two parse their `fields` array out of
  `docs/reference/diagnostics.md`), and a second writer would clobber that pin.
- Pushing, PR creation, or any remote operation.
- Changing `data/scripts/*` (untracked by design, and outside this task's commit scope).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A per-record accumulation shape is copy-pasted from an existing consumer and the c7 scan exhausts RAM (~132 GiB extrapolated peak RSS measured for that shape on full c7, against ~30 GB) | H | M | Phase 2 states the prohibition by name and lists the three consumers not to copy; Phase 2's tests assert the scanner's resident set does not grow with record count by scanning a synthetic file two orders of magnitude larger than its own aggregate cardinality |
| A second decompression pass is added later for a new check, doubling a 16.1 GiB scan | M | M | The scanner returns one result object per file and every derived artifact reads that object; Phase 2 makes "one `open_dataset` call per dataset per invocation" an asserted property, counted in the tests |
| An anchored field rule silently matches nothing after an unrelated prose edit, and a stale figure survives a green run | H | M | Every field rule asserts exactly one anchor match; zero or more-than-one is exit 2, never a skip. This is the same silent-skip class already proven twice in this repo's dataset gates |
| `--commit` stages something unintended | H | L | `--commit` stages an explicit file list only, never `git add -A`/`.`/a directory or glob pathspec, and is exercised only against a disposable git repo inside the unittest fixtures, never against the real tree during implementation |
| An orphaned metadata sidecar (7 exist today with no resolvable dataset) is read as a clean result | M | H | Phase 1's registry policy classifies it explicitly as ORPHANED SIDECAR and contributes to exit 1 |
| `data/croissant.json`'s c7 FileObject names a plain `.jsonl` that does not exist on disk, so there are no bytes to hash as declared | M | H | Phase 4 hashes the resolved stored artifact and records in the FileObject which form was hashed, rather than inventing a hash for an absent file |

## Decisions

1. **The script is sited under tracked `scripts/`, not `data/scripts/`.** Carried from the
   research report's recommendation and relayed as settled in this dispatch's `## Prior
   Decisions` section: `data/` is wholly gitignored (`/data` at `.gitignore:112`, re-verified
   here — `git ls-files data/` returns 0 and `git check-ignore` reports IGNORED for every
   artifact this script writes), so a script living there is unreachable from a fresh clone or
   CI, defeating item (5)'s exit codes and item (6)'s pipeline documentation. The artifacts it
   writes stay under `data/`, exactly as the description says. This was a non-blocking decision
   and was not put to the user; the user may overrule the siting at plan review.
2. **The filename is `scripts/sync_dataset_artifacts.py`, not `sync-all.py`.** Every Python file
   under `scripts/` uses snake_case (`validate_datasets.py`, `verify_benchmark.py`,
   `finalize_benchmark.py`), and "sync-all" names nothing once the file no longer sits in a
   `data/` context. Overrulable at plan review; nothing else in this plan depends on the name.
3. **`--commit` commits the non-ignored subset and says so when that subset is empty.** Item (4)
   asks for a structured git commit, but every artifact the script writes is gitignored, so the
   literal reading of item (4) can only ever stage zero files. The implemented behavior: stage
   the explicitly enumerated non-ignored changed paths, commit them with a structured message,
   and when no changed path is committable print `no committable changes: all N changed
   artifacts are gitignored (data/ is untracked by design)` and exit on the staleness/validation
   result alone. A silent no-op would be the one unacceptable option.
4. **Items (1)(a)-(h) are the whole of item (1); there is no item (8).** The description's
   numbered list runs (1) to (7) plus a closing note. The 2026-08-24 correction block refers to
   "items (1) through (6) and (8)"; no "(8)" exists in the description it corrects. This plan
   covers (1)(a)-(h), (2), (3), (4), (5) and (6), and reads the stray "(8)" as a slip rather
   than inventing scope for it.
5. **Generated regions use `<!-- BEGIN SYNC: <id> -->` / `<!-- END SYNC: <id> -->`,
   deliberately not `<!-- BEGIN GENERATED: inventory ... -->`.** The latter marker is owned by
   `scripts/check-module-invariants.sh`'s INV check (its `BEGIN_RE` requires the literal
   `inventory` keyword), and reusing it would hand a second writer a block that check believes
   it owns.
6. **`data/scripts/generate_splits.py`'s classification logic is ported into the tracked
   script rather than invoked as a subprocess.** That file is untracked, so a fresh clone or CI
   run cannot shell out to it; item (1)(e) and item (5) cannot both hold through a subprocess
   call. Phase 4 ports the four-slice `pattern_key`-based classifier and its per-slice stats,
   and records in `data/README.md` that the tracked script is now the splits file's owner.
7. **`data/hf-dataset/validate.py`'s `EXPECTED_COUNTS` is a write target, not just a reported
   finding.** It is a hand-maintained mirror of each tier's `total_records` and has already
   drifted 2.6-3x for c5/c6 (and 21x for c7 before a sibling task corrected that one entry).
   Leaving it read-only would make the sweep report exit 1 forever, breaking item (2)'s
   convergence; the file is gitignored, so the edit is local-only, which is the same posture as
   every other artifact under `data/`.

## Measured Baselines (recorded at plan time, against `cda5e4493`)

Two gates named in this plan's verification criteria exceed any single phase's edit scope and
are **not green** at the starting commit, so every criterion naming them is phrased
baseline-relative rather than absolutely.

| Gate | Invocation | Measured result at `cda5e4493` |
|------|-----------|-------------------------------|
| Task-reference lint (gate 4) | `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic` | FAIL — **1** unexempted occurrence, `BimodalLib/ProofMode/ModalBoolean/Base.lean:82`. No file in this task's scope |
| Narrowed touched-path sweep, selected pass | `bash .claude/scripts/verify-touched.sh data/README.md data/dataset-card.md scripts/README.md scripts/verify_benchmark.py data/croissant.json` | **18 passed, 2 failed (1 expected, 1 NEW), 1 skipped, 21 total**. Failures: `test-gate-cache-equivalence.sh` (expected), `test-lint-dead-command-recommendations.sh` (NEW) |
| Same invocation, OWED fallback pass | (same command, `--cost-class free` second pass) | **83 passed, 5 failed (0 expected, 5 NEW), 10 skipped, 98 total**. Failures: `test-lint-postflight-boundary.sh`, `test-lint-state-writer-boundary.sh`, `test-return-meta-status-vocabulary.sh`, `test-specs-artifact-corpus.sh`, `test-task-lookup-lib.sh`. Overall exit 1 |

The `test-lint-dead-command-recommendations.sh` failure is attributable to this repository having
no `agent-system/` source store at all (`ls agent-system` → no such file), which its
external-source-store fixture assertion requires; it names no file this task touches. The
implementer compares against these numbers, not against zero, and treats any change in them as
this task's own finding.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. This plan is fully sequential because every
phase edits the same new file, `scripts/sync_dataset_artifacts.py`.

### Phase 1: Entry Point, Dataset Registry and Exit-Code Contract [COMPLETED]

**Goal**: A runnable script that knows which datasets it owns, how to classify a missing or
orphaned input, how to accumulate proposed changes, and how to resolve an exit code — with no
dataset scanning or artifact writing yet.

**Tasks**:
- [x] Create `scripts/sync_dataset_artifacts.py` with a module docstring recording the siting
      rationale (Decision 1), the streaming mandate, and the exit-code contract, in the style of
      `scripts/validate_datasets.py`'s own `STORAGE POSTURE` docstring. *(completed)*
- [x] Wire `scripts/lib/dataset_io.py` via the idiom every current consumer uses:
      `HERE = os.path.dirname(os.path.abspath(__file__))`,
      `sys.path.insert(0, os.path.join(HERE, "lib"))`, then
      `from dataset_io import dataset_exists, open_dataset, resolve_dataset_path`. Add no second
      path resolver and no decompress-to-temp helper anywhere in this task. *(completed)*
- [x] Define the dataset registry: one entry per owned dataset giving its logical `.jsonl` path,
      its metadata sidecar path, its declared field set, its schema name, and which derived
      artifacts reference it. Seed it with the eight datasets that have both a resolvable file
      and a sidecar today: `bmlogic-c4`, `bmlogic-c5`, `bmlogic-c6`, `bmlogic-c7`, `bmlogic`,
      `exhaustive_c4`, `bmlogic-bench`, `proof_steps`. *(completed: declared field sets
      corrected against live first records — e.g. training tiers are 27 fields plus optional
      `generation_mode`, not the stale 16-field `TRAINING_FIELDS` in validate_datasets.py; see
      `TRAINING_REQUIRED_FIELDS`/`TRAINING_OPTIONAL_FIELDS`)*
- [x] Encode the exclusion list from `## Goals & Non-Goals` as data in the registry module, with
      the reason per entry, so a future reader cannot mistake absence for an oversight.
      *(completed: `EXCLUDED_SIDECARS`, 4 entries)*
- [x] Implement the input-classification policy, with exactly three outcomes per registry entry
      and no fourth: PRESENT (both file and sidecar resolve); MISSING DATASET (sidecar present,
      `dataset_exists()` false — print `ORPHANED SIDECAR: <path>` and contribute to exit 1);
      UNREADABLE (resolves but `open_dataset` raises, including a non-zero `zstd` status — exit
      2). There is no silent-skip branch. *(completed: `classify_entry`. Also added
      `discover_unmanaged_sidecars()`, a supplementary sweep over every `data/*_metadata.json`
      neither in `REGISTRY` nor `EXCLUDED_SIDECARS` — see deviation note below: it found an
      EIGHTH orphan, `data/test_tableau_steps_metadata.json`, not named in the Scope Hypothesis.)*
      *(deviation: altered — dynamic discovery added instead of a hardcoded registry limited to
      the 7 named orphans, per the plan's own "a discrepancy means the corpus moved ... and the
      registry is what to correct" instruction)*
- [x] Implement the change accumulator: each proposed write is a record of (artifact path, field
      or block id, old value, new value), rendered as a unified diff under `--dry-run` and
      applied under default mode. *(completed: `ChangeAccumulator`/`Change`; writer-populated
      starting Phase 2, so it is intentionally empty through this phase)*
- [x] Implement the CLI: `--dry-run`, `--commit`, `--only NAME[,NAME...]`, `--verbose`. `--only`
      prints `SCOPE: n of m datasets scanned (excluded by --only: ...)` on every run so a
      narrowed run can never be read as a full sweep. *(completed)*
- [x] Implement exit-code resolution as one function with a single precedence rule: any
      validation error → 2; else any unresolved staleness → 1; else 0. Assert in the tests that
      2 dominates 1. *(completed: `resolve_exit_code`)*
- [x] Create `scripts/test-sync-dataset-artifacts.py` following `scripts/test-move-modules.py`'s
      precedent: stdlib `unittest` only, every test building its fixtures in a temporary
      directory, nothing ever run against the real `data/` tree. Cover the three input
      classifications, the `--only` scope line, and exit-code precedence. *(completed: 27 tests,
      all passing — classification (incl. a genuine zstd-failure fixture, not a magic-byte-only
      one), scope/`--only`, exit-code precedence, change accumulator, unmanaged-sidecar
      discovery, and `run()` integration)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` alone for this phase's
whole file set (both files are new Python under `scripts/`, mapped by no suite), so the covering
check is this phase's own `python3 scripts/test-sync-dataset-artifacts.py` run together with
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
held at its recorded baseline.

**Scope Hypothesis**: the registry has eight PRESENT entries and seven orphaned sidecars
(`bmlogic-c7-clean`, `bmlogic-c7-dense`, `bmlogic-c7-discrete`, `bmlogic-c8-clean`,
`bmlogic-c8-stratified`, `bmlogic-c9-sample`, `bmlogic-c9-stratified-100k`), counted from a
plan-time `ls data/` against `data/*_metadata.json`. Confirm at implementation time by running
the classification pass and comparing its printed PRESENT/ORPHANED counts against these two
numbers; a discrepancy means the corpus moved since `cda5e4493` and the registry, not the
numbers, is what to correct.

**Files to modify**:
- `scripts/sync_dataset_artifacts.py` - new: docstring, dataset_io wiring, registry, input
  classification, change accumulator, CLI, exit-code resolution
- `scripts/test-sync-dataset-artifacts.py` - new: stdlib unittest fixtures for the above

**Verification**:
- `python3 scripts/sync_dataset_artifacts.py --dry-run` runs to completion, prints the SCOPE
  line, lists eight PRESENT entries and seven ORPHANED SIDECAR notices, and exits 1 (orphans are
  unresolved staleness).
- `python3 scripts/sync_dataset_artifacts.py --only bmlogic-bench --dry-run` prints
  `SCOPE: 1 of 8 datasets scanned` and names the excluded seven.
- `python3 scripts/test-sync-dataset-artifacts.py` exits 0 with every fixture passing.
- `python3 -m py_compile scripts/sync_dataset_artifacts.py scripts/test-sync-dataset-artifacts.py`
  exits 0.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
  is baseline-unchanged at 1 occurrence (`BimodalLib/ProofMode/ModalBoolean/Base.lean:82`), with
  its exit status read rather than only its stdout.

---

### Phase 2: Fused Single-Pass Scanner [COMPLETED]

**Goal**: One forward scan per dataset that yields every aggregate the derived artifacts need,
every per-record schema finding, and the train/benchmark overlap count — with memory bounded by
aggregate cardinality, never by record count.

**Tasks**:
- [x] Implement `scan(entry, bench_formulas)` returning one result object per dataset, modelled
      on `scripts/validate_datasets.py`'s `scan_dataset` but touching every record: non-empty
      line count; label histogram (`valid`/`invalid`/`timeout`/other) for valid/invalid ratios;
      the union of record key sets for the schema field list; per-record field-presence,
      type and null-pattern checks against the registry's declared field set; `rule` histogram
      (proof steps); `difficulty_tier` histogram (benchmark); per-`theorem_name` step counts for
      min/max/avg steps per theorem; and, when `bench_formulas` is non-empty, a membership
      counter for item (1)(g)'s overlap. *(completed: `scan()`/`ScanResult`. Confirmed against
      the real corpus via `--only bmlogic-bench,proof_steps`: proof_steps actual count is
      93,200, exactly matching this plan's own carried figure)*
- [x] Hold per-record schema findings in a bounded buffer: the first N (N = 20) distinct
      violation messages per dataset plus a total count per violation class. The buffer is
      explicitly bounded so a dataset where every record violates cannot grow it. *(completed:
      `BoundedFindingBuffer`. Findings are diagnostic/printed only and do NOT drive the exit
      code -- see the deviation note below)*
      *(deviation: altered — findings decoupled from has_staleness; tying them together made
      exit 1 permanent for proof_steps, since axiom_name being null on every non-axiom step is
      documented, by-design nullability, not drift, and that would have broken Phase 6's
      idempotence requirement)*
- [x] Record the one documented memory exception honestly in the function's own docstring: the
      per-theorem step-count dict and the key-set union are O(distinct keys / distinct theorem
      names), not O(1), both bounded by schema and theorem-library size rather than record count.
      Everything else is a fixed set of counters. *(completed)*
- [x] State the prohibition in the docstring and honor it: do not adopt the `records = [...]`
      accumulation shape used by `scripts/curate_very_hard_plus.py`,
      `scripts/finalize_benchmark.py` and `scripts/validate_c5_dataset.py`. That shape was
      measured at ~132 GiB extrapolated peak RSS on full c7. *(completed)*
- [x] Implement item (1)(g) as a membership test, not a set intersection of two large sets: load
      the 777 benchmark `formula_str` values into one set (small, bounded by the benchmark), then
      count hits while streaming the training tier. Report the overlap count, the held-out count
      and the percentage. When the training tier does not resolve, print
      `CONTAMINATION CHECK SKIPPED: <path> did not resolve` and contribute to exit 1 — never a
      0% result from an empty comparison, which is the exact failure already observed in
      `verify_benchmark.py` (4,789 formulas compared instead of 1,317,101) and in
      `validate_benchmark.py`'s unreached label-consistency block. *(completed: bench is scanned
      once with `collect_formula_set=True`, and its formula set is threaded into
      `bmlogic-c7`'s own single scan as `bench_formulas` -- bench is never opened twice)*
- [x] Assert, as a counted property, that each dataset is opened exactly once per invocation:
      wrap `open_dataset` in a counting shim in the tests and fail when any dataset's count
      exceeds one. *(completed: `test_open_dataset_called_exactly_once_per_scan`. Also found and
      fixed a real double-open: a FAILED benchmark scan fell through into the generic per-entry
      loop and was retried -- see `BenchScanFailureIsNotRetriedTest`)*
      *(deviation: altered — classify_entry's own Phase-1 open-based UNREADABLE probe was
      removed once scan() is wired into run() for every PRESENT entry, since it would be a
      second open_dataset call per dataset; UNREADABLE is now detected by scan()'s own open
      failing. Phase 1's ClassificationTest and the test file were updated accordingly.)*
- [x] Extend the tests: a synthetic 200,000-record fixture whose aggregate cardinality is tiny,
      asserting the scanner's peak `tracemalloc` figure does not exceed a fixed bound and does not
      grow with record count; a fixture with a deliberate field-type violation; a fixture with a
      truncated final line; a fixture asserting the bounded finding buffer caps at N; an overlap
      fixture with a known non-trivial intersection; and a missing-training-tier fixture
      asserting the printed skip notice and exit 1. *(completed: `ScannerAggregateTest`,
      `ScanErrorTest`, `ContaminationCheckTest`, `BenchScanFailureIsNotRetriedTest` -- 21 new
      tests, 48 total, all passing)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` alone for this phase's
whole file set, so the covering check is `python3 scripts/test-sync-dataset-artifacts.py` —
including its one-open-per-dataset and memory-ceiling fixtures — together with
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
held at its recorded baseline.

**Scope Hypothesis**: this phase asserts that `bmlogic-bench.jsonl` holds 777 records and that
`data/bmlogic-c7.jsonl.zst` holds 1,646,512 records across 16.1 GiB decompressed — both carried
from `specs/231_dataset_regeneration_automation/reports/01_dataset_sync_automation.md`, which
measured them, and neither re-derived at plan time because re-deriving the c7 figure costs a full
16.1 GiB decompression. Confirm both at implementation time from the scanner's own printed counts
on the first real run (Phase 6 is where the c7 pass is actually paid); a mismatch is a finding
about the corpus, not a reason to adjust the scanner.

**Files to modify**:
- `scripts/sync_dataset_artifacts.py` - add the fused scanner, the bounded finding buffer, and
  the overlap membership counter
- `scripts/test-sync-dataset-artifacts.py` - add the streaming, memory-ceiling, violation,
  truncation, buffer-cap, overlap and missing-tier fixtures

**Verification**:
- `python3 scripts/test-sync-dataset-artifacts.py` exits 0; the memory-ceiling fixture and the
  one-open-per-dataset fixture both pass.
- `python3 scripts/sync_dataset_artifacts.py --only bmlogic-bench,proof_steps --dry-run` prints
  the recomputed counts, label histogram, rule histogram and steps-per-theorem figures for both,
  and exits 1 (the sidecars are known stale: `data/proof_steps_metadata.json` claims 12,077
  against an actual 93,200).
- A deliberately corrupted temp-directory copy of a small dataset makes the run exit 2, and the
  message names the file and the record index.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
  is baseline-unchanged at 1 occurrence, exit status read.

---

### Phase 3: Metadata Sidecar Writers, Key Consistency, and the `verify_benchmark.py` Fix [COMPLETED]

**Goal**: Every owned sidecar is rewritten from the scan result; the `total_count`/`total_records`
key class is checked across the corpus; and the one currently-always-failing consumer of that key
is fixed at its source.

**Tasks**:
- [x] Implement the sidecar writer: for each PRESENT registry entry, update `total_records`,
      `valid_count`, `invalid_count`, `timeout_count`, the `fields`/`representations` field list,
      `rule_distribution` and `step_statistics` (proof steps), `valid_ratio`,
      `tier_distribution` and `category_distribution` (benchmark) from the scan result. Preserve
      every key the scanner does not own (`version`, `license`, `description`,
      `generation_date`, `frame_class`, `sampling_mode`, `decision_method_distribution`,
      `contamination_analysis`'s narrative keys) byte-for-byte. *(completed:
      `compute_sidecar_updates`/`write_sidecar`. Sandboxed against real copies of
      `bmlogic-bench_metadata.json` and `proof_steps_metadata.json`: all owned keys recomputed
      correctly, every unowned key (including `task_origin: "Task 213"`) passed through
      untouched)*
      *(deviation: altered — added `ScanResult.category_histogram` to Phase 2's `scan()`,
      needed to derive `category_distribution`; see progress/phase-3-progress.json)*
- [x] Write JSON with a fixed, stable serialization (sorted keys off where the existing files are
      hand-ordered, two-space indent, trailing newline matching the existing files) so a no-change
      run produces a byte-identical file and `--dry-run` reports no diff. *(completed: confirmed
      via md5sum on the real bmlogic-bench sidecar — identical hash before and after a
      second write)*
- [x] Implement item (1)(h) as a corpus-wide check with two halves: (i) every sidecar the script
      owns uses `total_records` and no `total_count`; (ii) every tracked consumer that reads a
      count key reads `total_records`. Half (ii) is a grep-shaped assertion over `scripts/*.py`
      reported as a finding, not a rewrite of arbitrary files. *(completed:
      `check_total_count_key_consistency`. Found two real, pre-existing `total_count` writers
      outside this task's scope — `scripts/curate_very_hard_plus.py:273`,
      `scripts/finalize_benchmark.py:303` — reported as findings, not rewritten)*
      *(deviation: altered — excluded this tool's own module and `test-*.py`/`test_*.py` files
      from the sweep; both would otherwise self-match their own literal `"total_count"` strings)*
- [x] Fix `scripts/verify_benchmark.py:151`: `metadata.get("total_count", 0)` →
      `metadata.get("total_records", 0)`. No sidecar in `data/` has ever carried `total_count`
      (checked across all 20 today), so Check 7 reads 0 and FAILs on every non-empty benchmark.
      Add a one-line comment recording that the key is `total_records`, so the next reader does
      not re-introduce the other spelling. *(completed)*
- [x] Add tests: a fixture sidecar with unowned keys, asserting they survive a write unchanged; a
      fixture asserting a second write is byte-identical; a fixture sidecar carrying
      `total_count`, asserting the item (1)(h) finding fires. *(completed: `SidecarWriterTest`,
      7 new tests, 55 total, all passing)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` alone for this phase's
whole file set (the new Python files, `scripts/verify_benchmark.py`, and the sidecar JSONs under
`data/`), so the covering check is `python3 scripts/test-sync-dataset-artifacts.py` plus the
direct `python3 scripts/verify_benchmark.py` run named below, together with
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
held at its recorded baseline.

**Scope Hypothesis**: this phase asserts that all 20 `data/*_metadata.json` files use
`total_records` and none uses `total_count`, and that `scripts/verify_benchmark.py:151` is the
only site reading the wrong key — both carried from
`specs/231_dataset_regeneration_automation/reports/01_dataset_sync_automation.md`. Confirm at
implementation time with `grep -rn 'total_count' scripts/ data/*_metadata.json`; if a second site
exists, fix it in this phase and record the addition rather than leaving it for later.

**Files to modify**:
- `scripts/sync_dataset_artifacts.py` - sidecar writer, stable JSON serialization, item (1)(h)
  key-consistency check
- `scripts/test-sync-dataset-artifacts.py` - unowned-key preservation, byte-identical rewrite,
  and `total_count` finding fixtures
- `scripts/verify_benchmark.py` - Check 7 reads `total_records`, with a comment pinning the key
- `data/proof_steps_metadata.json` - rewritten counts, rule distribution, step statistics
- `data/bmlogic-bench_metadata.json` - rewritten counts, ratio, tier and category distributions
- `data/bmlogic-c4_metadata.json` - rewritten counts and field list
- `data/bmlogic-c5_metadata.json` - rewritten counts and field list
- `data/bmlogic-c6_metadata.json` - rewritten counts and field list
- `data/bmlogic-c7_metadata.json` - rewritten counts and field list
- `data/bmlogic_metadata.json` - rewritten counts and field list
- `data/exhaustive_c4_metadata.json` - rewritten counts and field list

**Verification**:
- `python3 scripts/sync_dataset_artifacts.py --only bmlogic-bench,proof_steps` exits 1 (other
  artifacts still stale), and the immediately following
  `python3 scripts/sync_dataset_artifacts.py --only bmlogic-bench,proof_steps --dry-run` reports
  zero sidecar changes for those two datasets.
- `data/proof_steps_metadata.json`'s `total_records` equals the scanner's own printed count for
  `data/proof_steps.jsonl` (plan-time expectation: 93,200, to be confirmed, not assumed).
- `python3 scripts/verify_benchmark.py` Check 7 reports `PASS: Total count matches (777)` rather
  than the `FAIL: Total count mismatch: metadata=0` it reports at `cda5e4493`.
- `grep -c 'total_count' scripts/verify_benchmark.py` returns 0 outside the pinning comment.
- `python3 scripts/test-sync-dataset-artifacts.py` exits 0.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
  is baseline-unchanged at 1 occurrence, exit status read.

---

### Phase 4: Croissant, Splits, and the `EXPECTED_COUNTS` Mirror [COMPLETED]

**Goal**: The three JSON-shaped dependents — `data/croissant.json`, `data/bmlogic-bench-splits.json`
and `data/hf-dataset/validate.py`'s count dict — are all re-derived from the same scan results.

**Tasks**:
- [x] Implement item (1)(d) for `data/croissant.json`'s five `cr:distribution` `cr:FileObject`
      entries: recompute `sc:sha256` by streaming the **resolved** stored artifact in fixed-size
      chunks (`dataset_io.resolve_dataset_path`, so c7 hashes the `.zst` that exists rather than
      the `.jsonl` that does not), set `contentSize` from the resolved file's own size, and
      record in the FileObject which stored form was hashed. Do not change `@id`, `name` or
      `contentUrl`: those are the published Croissant identity and changing them is a separate
      decision. *(completed: `write_croissant`/`compute_croissant_updates`. The resolved path is
      taken from the registry entry's OWN `jsonl_path`, never reconstructed from the
      FileObject's `name`; `cr:hashedStoredForm` records the resolved basename when it differs)*
- [x] Extend item (1)(d) to the free-text `description` fields, per the research report's
      Recommendation 5: rewrite the record-count and size phrases embedded in each description
      from the scan result. The c7 description claims "49,904 records / ~52 MB" against
      1,646,512 records / 152 MiB compressed; a hash-and-size-only fix would leave that sentence
      sitting next to a correct `contentSize`, which is worse than consistent staleness.
      *(completed: `_croissant_distribution_description` -- a fresh TEMPLATE per FileObject,
      never a regex edit of the old prose, since the old prose's numbers are not reliably
      identifiable by pattern and a wrong in-place substitution would be worse than a clean
      rewrite)*
      *(deviation: altered — full-description regeneration instead of surgical in-place edit;
      see progress/phase-4-progress.json)*
- [x] Retire the obsolete Git-LFS claims in those descriptions in the same pass — the repository
      has no `.gitattributes` and no LFS layer, as `scripts/validate_datasets.py`'s own docstring
      records. *(completed: no template mentions LFS)*
- [x] Also re-derive each `cr:recordSet`'s field list from the scan's key-set union, so a schema
      change reaches the Croissant record sets and not only the distributions. *(completed:
      `_update_record_set_fields`, prune-or-append like the sidecar `fields` lists. Confirmed
      against the real corpus: `proof-steps-schema` grows from 8 to 9 fields (`goalFoldedJson`);
      `benchmark-schema-v1` is unchanged (its 20 documented fields already match the corpus))*
- [x] Implement item (1)(e) by porting the four-slice classifier from
      `data/scripts/generate_splits.py` (Decision 6): `propositional-only`, `modal-only`,
      `temporal-only`, `bimodal` by `pattern_key`'s `modalDepth`/`temporalDepth` with the
      `metrics` fallback, plus per-slice count, valid/invalid counts and rates, and tier
      distribution. Emit the same top-level key shape the existing file has (`dataset`,
      `source_file`, `generated_by`, `generation_date`, `total_records`, `split_definitions`,
      `split_stats`, `record_ids`, `notes`), with `generated_by` naming the new owner.
      *(completed: `classify_split`/`build_splits_output`, fed by the SAME benchmark scan via
      `collect_splits=True` -- never a second read of bmlogic-bench.jsonl. Confirmed against the
      real corpus: 73/149/378/177 across the four slices, summing to 777; the OLD splits file's
      documented counts (97/144/247/239 = 727) did not even sum to 777, an independent staleness
      finding)*
      *(deviation: altered — a date-only diff (`generation_date` legitimately changes daily) is
      explicitly excluded from the change comparison so idempotence holds across calendar days;
      see progress/phase-4-progress.json)*
- [x] Implement Decision 7: rewrite `EXPECTED_COUNTS` in `data/hf-dataset/validate.py` from each
      tier's scanned count, touching only the dict's literal entries and leaving the
      conditionally-added `bmlogic-c8` arm and every surrounding comment intact. Known stale
      today: c5 claims 2,283 against 6,028; c6 claims 13,064 against 39,790; `proof-steps` claims
      12,077 against an actual the scanner will report. *(completed:
      `compute_expected_counts_text`/`write_expected_counts`, a line-level rewrite of only the
      `"key": NUMBER,` lines inside the `EXPECTED_COUNTS = { ... }` literal. Confirmed against
      the real corpus, sandboxed: `proof-steps` rewrites 12077 -> 93200, the historical comment
      above `bmlogic-c7` and the conditional `bmlogic-c8` arm are untouched)*
- [x] Add tests: a croissant fixture asserting unowned keys survive and a second write is
      byte-identical; a fixture asserting the hash is taken over the resolved `.zst` when only
      the compressed form exists; a splits fixture with records in all four slices plus one
      record whose `pattern_key` is absent, exercising the `metrics` fallback; an
      `EXPECTED_COUNTS` fixture asserting only the dict entries change. *(completed:
      `SplitsClassifierTest`, `CroissantWriterTest`, `SplitsWriterTest`,
      `ExpectedCountsWriterTest` -- 15 new tests, 70 total, all passing)*

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` alone for this phase's
whole file set (the new Python files plus `data/croissant.json`,
`data/bmlogic-bench-splits.json` and `data/hf-dataset/validate.py`, none of which maps to a
suite), so the covering check is `python3 scripts/test-sync-dataset-artifacts.py` plus the
`data/hf-dataset/validate.py` run named below, together with
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
held at its recorded baseline.

**Scope Hypothesis**: this phase asserts five `cr:FileObject` entries and three `cr:recordSet`
entries in `data/croissant.json`, and four split slices in `data/bmlogic-bench-splits.json` —
all three figures re-derived at plan time from the live files, not carried. Confirm at
implementation time from the writer's own printed per-entry diff; a count that no longer matches
means the file changed since `cda5e4493` and the writer must be driven from the file's actual
contents rather than from these numbers.

**Files to modify**:
- `scripts/sync_dataset_artifacts.py` - croissant distribution/recordSet writer, chunked hashing
  over resolved paths, ported splits generator, `EXPECTED_COUNTS` rewriter
- `scripts/test-sync-dataset-artifacts.py` - fixtures for croissant, resolved-path hashing, the splits fallback and the count-dict rewrite
- `data/croissant.json` - recomputed hashes and sizes per distribution, rewritten description
  counts, retired LFS claims, re-derived recordSet field lists
- `data/bmlogic-bench-splits.json` - regenerated from the benchmark
- `data/hf-dataset/validate.py` - `EXPECTED_COUNTS` entries re-derived from scanned counts

**Verification**:
- `python3 scripts/sync_dataset_artifacts.py --dry-run` shows a diff for all three artifacts;
  one write run followed by a second `--dry-run` shows none of the three changing.
- `python3 -c "import json; d=json.load(open('data/croissant.json')); print(len(d['cr:distribution']))"`
  still prints 5, and every entry's `sc:sha256` matches a direct
  `sha256sum` of the path `resolve_dataset_path` returns for it.
- No `cr:FileObject` description contains a record count that disagrees with its tier's
  `total_records`, checked by a grep of the four-or-more-digit figures in each description
  against the sidecars.
- `python3 data/hf-dataset/validate.py` no longer reports a count mismatch for `bmlogic-c5`,
  `bmlogic-c6` or `proof-steps`. If it reports an unrelated pre-existing failure, record that
  failure and its cause rather than treating it as this phase's.
- `python3 scripts/test-sync-dataset-artifacts.py` exits 0.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
  is baseline-unchanged at 1 occurrence, exit status read.

---

### Phase 5: Markdown Field Updates in `data/README.md` and `data/dataset-card.md` [COMPLETED]

**Goal**: Items (1)(b) and (1)(c): every count, size and statistic the two markdown documents
state about the corpus is written from the scan result, through mechanisms that are idempotent and
that fail loudly rather than silently skipping.

**Tasks**:
- [x] Implement the two write mechanisms. (i) A **generated block** delimited by
      `<!-- BEGIN SYNC: <id> -->` / `<!-- END SYNC: <id> -->` (Decision 5), whose body is
      replaced wholesale. (ii) An **anchored field rule** for a figure embedded in a heading or a
      prose bullet, matching a named regex. Every rule of either kind asserts **exactly one**
      match: zero matches or more than one is a validation error (exit 2) naming the rule and the
      file. There is no skip branch — this is the single most important property in the phase,
      because a rule that silently matches nothing is how a stale figure survives a green run.
      *(completed: `apply_generated_block`/`apply_anchored_rule`/`MarkdownRuleError`. Confirmed
      live: removing a marker from a sandboxed copy of the real `data/README.md` produced exit 2
      naming the file and the rule)*
- [x] `data/README.md`, item (1)(b): wrap and drive the `### JSONL Datasets` inventory table's
      `Records` and `Size` columns (block `dataset-inventory`); the proof-steps statistics
      (records, theorems, rule distribution, steps per theorem; block `proof-steps-stats`); the
      cross-logic split table's per-slice records and valid rates (block `cross-logic-splits`);
      and the NL-paraphrase method-assignment counts and percentages (block
      `nl-paraphrase-stats`). Drive the training-record-schema field count as an anchored rule on
      the schema table's own heading, since a heading cannot sit inside a replaced block.
      *(completed: `dataset-inventory` and `nl-paraphrase-stats` -- the only two of these blocks
      that actually exist in `data/README.md`)*
      *(deviation: altered — `proof-steps-stats`, `cross-logic-splits`, and the schema-heading
      anchored rule do not exist in `data/README.md`; implemented in `data/dataset-card.md`
      instead, where the content actually lives. See the Measured Baselines-style note recorded
      in `progress/phase-5-progress.json`'s deviations array and `issues.jsonl`
      (`plan-block-siting-correction`))*
- [x] Preserve, in the inventory table, every row for a tier that is not generated: c8 stays
      `not generated`, and c9/c11/c12 keep whatever their rows say. The writer emits a row only
      for a registry entry it actually scanned and leaves every other row byte-identical — no
      record-count expectation in this phase assumes c8 or c9 is exhaustive. *(completed:
      `compute_dataset_inventory_body` matches rows by filename only; an unmatched row, including
      every c8/c9/c11/c12/diagnostics row, passes through completely unchanged. Confirmed live
      against a sandboxed copy of the real file.)*
- [x] `data/dataset-card.md`, item (1)(c): drive the `## Dataset Overview` table (block
      `card-overview`); the per-dataset record counts in the Training Datasets, Evaluation
      Benchmark and Proof Steps sections (blocks `card-training-counts`, `card-bench-counts`,
      `card-proof-steps`); and the `**Primary gaps relative to competitors**` paragraph (block
      `card-primary-gaps`). *(completed, with `card-training-counts` split into
      `card-training-counts-c5`/`-c7` -- see deviation note)*
      *(deviation: altered — c5 and c7 occupy separate, non-contiguous `###` subsections, which
      one shared block id cannot span; implemented as two per-tier blocks instead)*
- [x] Make the primary-gaps paragraph derived rather than hand-asserted: emit the scale clause
      from the largest tier's scanned count, and emit the "no natural-language paraphrase layer"
      clause **only** when the benchmark's `nl_paraphrase` coverage is below 100%. That clause is
      stale today — the paraphrase layer exists — and a derived clause cannot go stale again.
      Leave the published-LLM-baseline clause as static text inside the block, flagged in a
      comment as not mechanically derivable. *(completed: `compute_primary_gaps_body`. Confirmed
      live, sandboxed: with 100% `nl_paraphrase_method` coverage on the real benchmark, the
      "no natural-language paraphrase layer" clause is correctly DROPPED)*
- [x] Also drive the record-schema field counts stated in the card's three schema headings
      ("Training Record Schema (19 fields)", "Benchmark Record Schema (20 fields)", "Proof Steps
      Record Schema (9 fields)") as anchored rules from the scan's key-set union, so a schema
      change cannot leave a heading disagreeing with its own table. *(completed: three
      `apply_anchored_rule` calls in `sync_dataset_card`, each guarded on whether that schema
      family was actually scanned this run)*
- [x] Add tests: a fixture markdown file exercising each block id; a fixture whose anchor was
      removed, asserting exit 2 and the rule's name in the message; a fixture with a duplicated
      anchor, asserting exit 2; and a fixture asserting a second write is byte-identical.
      *(completed: `MarkdownRuleEngineTest`, `ReadmeSyncTest`, `DatasetCardSyncTest` -- 13 new
      tests, 83 total, all passing)*

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's whole file set returns a mixed
output — `data/README.md`'s basename maps to 21 suites by filename glob while the Python and
`data/dataset-card.md` paths map to none — so the covering check is
`bash .claude/scripts/verify-touched.sh --task-dir /home/benjamin/Projects/BimodalLogic/specs/231_dataset_regeneration_automation scripts/sync_dataset_artifacts.py scripts/test-sync-dataset-artifacts.py data/README.md data/dataset-card.md`,
whose 21 selected suites are `test-check-record-versioning.sh`, `test-check-task-references.sh`,
`test-dispatch-worktree.sh`, `test-gate3-parallel-equivalence.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`,
`test-index-entries-schema.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`,
`test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`,
`test-manifest-scripts-sync.sh`, `test-milestone-ref-land.sh`,
`test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`,
`test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`,
`test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh` and
`test-validate-state.sh`, held at the recorded baseline below.

**Scope Hypothesis**: this phase asserts nine generated blocks and four anchored field rules
across the two documents, derived at plan time from the live section inventory of
`data/README.md` and `data/dataset-card.md`. Confirm at implementation time by having the writer
print its own rule roster and comparing the printed count against these two numbers; if a
document section this plan named no longer exists, that is an exit-2 anchor failure to
investigate, not a rule to drop quietly.

**Files to modify**:
- `scripts/sync_dataset_artifacts.py` - generated-block and anchored-field-rule mechanisms, the
  rule roster for both documents, the exactly-one-match assertion
- `scripts/test-sync-dataset-artifacts.py` - per-block fixtures, missing-anchor and
  duplicate-anchor exit-2 fixtures, byte-identical-rewrite fixture
- `data/README.md` - SYNC markers and driven values for the inventory table, proof-steps
  statistics, cross-logic split table, NL-paraphrase statistics, and the training-schema field
  count
- `data/dataset-card.md` - SYNC markers and driven values for the overview table, the three
  sections' record counts, the three schema-heading field counts, and the primary-gaps paragraph

**Verification**:
- `python3 scripts/sync_dataset_artifacts.py --dry-run` shows diffs in both documents; one write
  run followed by a second `--dry-run` shows neither document changing.
- Removing one `<!-- BEGIN SYNC: ... -->` marker from a temp-directory copy makes the run exit 2
  and name the rule; the real tree is restored afterward.
- The inventory table's c8 row still reads `not generated` and the c9/c11/c12 rows are unchanged
  after a write run (`git diff` is unavailable — `data/` is gitignored — so compare against a
  pre-run copy taken into the scratchpad).
- `data/dataset-card.md`'s primary-gaps paragraph no longer asserts the absence of a
  natural-language paraphrase layer, given 100% `nl_paraphrase` coverage on the benchmark.
- `python3 scripts/test-sync-dataset-artifacts.py` exits 0.
- `bash .claude/scripts/verify-touched.sh --task-dir /home/benjamin/Projects/BimodalLogic/specs/231_dataset_regeneration_automation scripts/sync_dataset_artifacts.py scripts/test-sync-dataset-artifacts.py data/README.md data/dataset-card.md`
  is baseline-unchanged: selected pass at 18 passed / 2 failed (1 expected, 1 NEW:
  `test-lint-dead-command-recommendations.sh`) / 1 skipped of 21, and OWED fallback pass at 83
  passed / 5 failed (`test-lint-postflight-boundary.sh`,
  `test-lint-state-writer-boundary.sh`, `test-return-meta-status-vocabulary.sh`,
  `test-specs-artifact-corpus.sh`, `test-task-lookup-lib.sh`) / 10 skipped of 98. Any change in
  those figures is this phase's finding; the exit status is read, not inferred from stdout.

---

### Phase 6: Commit Mode, Full-Corpus Convergence, and Pipeline Documentation [COMPLETED]

**Goal**: Item (4)'s `--commit` mode, item (2)'s idempotence demonstrated against the real
corpus including the 16.1 GiB c7 tier, item (5)'s exit-code contract exercised end to end, and
item (6)'s pipeline documentation in place.

**Tasks**:
- [x] Implement `--commit`: collect the changed paths, partition them by `git check-ignore`,
      stage only the non-ignored subset with an explicit file list (`git add -- <path> <path>`;
      never `git add -A`, `git add .`, a directory pathspec, a glob, or `git commit -am`), and
      commit with a structured message naming what was synced and how many artifacts changed.
      When the committable subset is empty, print `no committable changes: all N changed
      artifacts are gitignored (data/ is untracked by design)` and leave the exit code to the
      staleness/validation result (Decision 3). Never push and never create a PR. *(completed:
      `_commit_changes`)*
- [x] Exercise `--commit` only against a disposable git repository built inside the unittest
      fixtures — never against the real working tree during implementation. Assert the staged
      path list exactly, assert no ignored path is ever staged, and assert the empty-subset
      message and exit code. *(completed: `CommitModeTest`, 3 new tests)*
- [x] Run the full sweep for real, including c7: `python3 scripts/sync_dataset_artifacts.py
      --dry-run`, then a write run, then a second `--dry-run`. Record the wall-clock time and the
      peak RSS of the c7 pass. If the run is long, background it with a bounded wait per
      `context/patterns/bounded-build-waiter.md` (hard timeout, writer liveness via `kill -0` on
      the captured PID, one waiter per log) rather than an unbounded watch. *(completed: full
      8-dataset `--dry-run` in 164s; write run applied; second `--dry-run` zero-change. c7 alone
      (`--only bmlogic-c7`): 136.5s wall-clock, 38,952 KB (~38 MB) peak RSS for 1,646,512 records
      / 16.1 GiB raw -- confirming the memory-bounded-by-cardinality claim dramatically: nowhere
      near the ~132 GiB the forbidden `records = [...]` shape would cost)*
- [x] Confirm the exit-code contract against the real corpus: the first `--dry-run` exits 1
      (staleness present at `cda5e4493`), the second `--dry-run` after the write run exits 0, and
      a deliberately corrupted scratchpad copy of a small dataset exits 2.
      *(completed, with one correction: the second `--dry-run`'s baseline exit is 1, not 0 --
      see deviation note below. The corrupted-copy test confirmed exit 2 dominating staleness,
      against a scratchpad copy of `exhaustive_c4`, never the real tree)*
      *(deviation: altered — fixed Phase 4's accepted one-run croissant/splits hash lag for real
      (inline-bytes threading) rather than letting it survive into this phase's own idempotence
      check, which it would have broken; see progress/phase-4-progress.json and
      progress/phase-6-progress.json)*
- [x] Item (6): add a `## Dataset Sync Pipeline` section to `data/README.md` documenting the
      regenerate-then-sync order (`lake build BimodalTools` first, since a default `lake build`
      no longer compiles the tooling; then `lake exe dataset_generator` /
      `lake exe proof_extractor` / `lake exe benchmark_oracle` /
      `python3 scripts/finalize_benchmark.py`; then
      `python3 scripts/sync_dataset_artifacts.py`), the exit-code table, the `--dry-run` /
      `--commit` / `--only` flags, the list of artifacts the script owns, the explicit list of
      sidecars it deliberately does not own and why, and a note that the tracked script is now
      the owner of `data/bmlogic-bench-splits.json`. *(completed)*
- [x] Update the `### Scripts Inventory` table in `data/README.md` so the `generate_splits.py`
      row points at the new owner. *(completed)*
- [x] Add two rows to `scripts/README.md`'s `## Dataset and benchmark utilities` table, one for
      `sync_dataset_artifacts.py` and one for `test-sync-dataset-artifacts.py`, matching the
      descriptive density of the existing rows (the `test-move-modules.py` row is the model) and
      naming the invocation. *(completed)*
- [x] Introduce no task-number reference into any tracked file (`scripts/sync_dataset_artifacts.py`,
      `scripts/test-sync-dataset-artifacts.py`, `scripts/verify_benchmark.py`,
      `scripts/README.md`): cite durable anchors instead. *(completed: confirmed via
      check-task-references.sh, baseline-unchanged at the one pre-existing, unrelated
      occurrence)*

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts that the full-corpus c7 pass decompresses 16.1 GiB in one
streamed pass over `data/bmlogic-c7.jsonl.zst` (152 MiB compressed, 1,646,512 records) — carried
from `specs/231_dataset_regeneration_automation/reports/01_dataset_sync_automation.md` and from
`scripts/lib/dataset_io.py`'s own docstring, and not re-derived at plan time because doing so
costs the very pass this phase exists to pay once. Confirm from this phase's own recorded
wall-clock and peak-RSS measurement; a figure far from this means the corpus moved and the
measurement, not the plan, is the record.

**Files to modify**:
- `scripts/sync_dataset_artifacts.py` - `--commit` implementation with explicit-file-list staging
  and the empty-committable-subset notice
- `scripts/test-sync-dataset-artifacts.py` - disposable-git-repo fixtures for `--commit`
- `data/README.md` - new `## Dataset Sync Pipeline` section; `Scripts Inventory` row re-pointed
- `scripts/README.md` - two new rows in the `Dataset and benchmark utilities` table

**Verification**:
- `python3 scripts/test-sync-dataset-artifacts.py` exits 0, including the `--commit` fixtures;
  no fixture stages an ignored path.
- Full-corpus sequence against the real tree: first `python3 scripts/sync_dataset_artifacts.py
  --dry-run` exits 1; the write run completes; the second `--dry-run` reports zero changes and
  exits 0. The c7 pass's wall-clock and peak-RSS figures are recorded in the implementation
  summary.
- A corrupted scratchpad copy of a small dataset exits 2, and `2` is returned in preference to
  `1` when both a validation error and staleness are present.
- `python3 scripts/validate_datasets.py` and `python3 scripts/verify_benchmark.py` both report no
  count or metadata mismatch after the sync run; any remaining failure is recorded with its
  cause rather than attributed to this task.
- Scoped touched-path check, this phase's own in-dispatch obligation:
  `bash .claude/scripts/verify-touched.sh --task-dir /home/benjamin/Projects/BimodalLogic/specs/231_dataset_regeneration_automation scripts/sync_dataset_artifacts.py scripts/test-sync-dataset-artifacts.py scripts/verify_benchmark.py scripts/README.md data/README.md data/dataset-card.md data/croissant.json data/bmlogic-bench-splits.json data/hf-dataset/validate.py`
  is baseline-unchanged against the figures recorded in `## Measured Baselines` (selected pass
  18/2/1 of 21 with `test-lint-dead-command-recommendations.sh` as the one NEW failure; OWED
  fallback pass 83/5/10 of 98), exit status read.
- The complete gate set is **deferred to the orchestration close** — the once-per-invocation
  batch gate stage — and is not run independently by this phase. Under a standalone,
  non-orchestrated run of this plan with no orchestration close to defer to, this phase instead
  runs `bash scripts/verify-all.sh` (this repository's own ten-check CI aggregator, over ten
  minutes of wall time) directly, with each check's verdict read individually rather than only
  the aggregate `RESULT:` line.

---

## Testing & Validation

- [ ] `python3 scripts/test-sync-dataset-artifacts.py` exits 0 with every fixture passing.
- [ ] `python3 -m py_compile scripts/sync_dataset_artifacts.py scripts/test-sync-dataset-artifacts.py`
      exits 0.
- [ ] Idempotence: write run, then `--dry-run`, reports zero changes and exits 0.
- [ ] Exit-code contract: 0 on a clean tree, 1 on staleness, 2 on a validation error, with 2
      dominating 1 when both are present.
- [ ] Memory discipline: the scanner's peak `tracemalloc` figure does not grow with record count
      on the synthetic large fixture, and the real c7 pass's peak RSS is recorded.
- [ ] One `open_dataset` call per dataset per invocation, asserted by a counting shim.
- [ ] No silent skip: a missing training tier, an orphaned sidecar, and a missing markdown anchor
      each produce a named notice and a non-zero exit.
- [ ] `python3 scripts/validate_datasets.py`, `python3 scripts/verify_benchmark.py` and
      `python3 data/hf-dataset/validate.py` report no count or metadata mismatch after a sync run.
- [ ] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
      baseline-unchanged at 1 occurrence.
- [ ] `verify-touched.sh` over the task's own paths baseline-unchanged against `## Measured
      Baselines`.

## Artifacts & Outputs

- `scripts/sync_dataset_artifacts.py` — new, tracked, the task's primary deliverable
- `scripts/test-sync-dataset-artifacts.py` — new, tracked, stdlib `unittest` fixtures
- `scripts/verify_benchmark.py` — Check 7 reads `total_records`
- `scripts/README.md` — two new inventory rows
- `data/README.md` — SYNC-driven fields plus a new `## Dataset Sync Pipeline` section (gitignored)
- `data/dataset-card.md` — SYNC-driven fields (gitignored)
- `data/croissant.json` — recomputed hashes, sizes, descriptions, recordSet field lists (gitignored)
- `data/bmlogic-bench-splits.json` — regenerated (gitignored)
- `data/hf-dataset/validate.py` — `EXPECTED_COUNTS` re-derived (gitignored)
- Eight `data/*_metadata.json` sidecars — recomputed (gitignored)
- `specs/231_dataset_regeneration_automation/summaries/01_*-summary.md` — implementation summary
  recording the c7 pass's wall-clock and peak-RSS figures

## Rollback/Contingency

The tracked surface is small: `scripts/sync_dataset_artifacts.py` and
`scripts/test-sync-dataset-artifacts.py` are new files that can be deleted, and
`scripts/verify_benchmark.py` and `scripts/README.md` are one-line and two-row changes
respectively. Each phase commits its own green sub-steps, so reverting to the last green commit
loses at most one phase.

The untracked surface needs its own handling, because `git` cannot restore it: before the first
write run of any phase that rewrites a `data/` artifact, copy that artifact into this session's
scratchpad directory and restore from there if a write goes wrong. Every `data/` artifact is also
reproducible from the datasets by re-running the sync script, which is the point of the task.

If a rollback that would discard uncommitted work is genuinely needed, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape,
including its out-of-scope override flag; do not emit a bare reverting snapshot call as a routine
start-of-phase precaution.
