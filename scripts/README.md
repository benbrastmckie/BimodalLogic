# scripts/

Build gates, drift ratchets, and one-off/utility tooling for this repository. Every script and
non-script data file that lives directly under `scripts/` (plus its `lib/` helper modules) is
named below; nothing in this directory is undocumented.

## Gates and ratchets

These are the scripts the module-invariant and README harnesses invoke; a red result here blocks
the deliverable-hygiene bar this task holds green.

| Script | Purpose |
|--------|---------|
| `check-module-invariants.sh` | Phase-gate harness for the Lean source tree: runs the full C1-C38 invariant suite that keeps the reorganization from silently drifting. |
| `readme-lint.sh` | Checks README health across `FormalSystem/`: missing per-directory READMEs, stale dates, and broken relative file references. |
| `check-copyright-headers.sh` | Copyright-header checker for this project's Lean sources (Mathlib's `linter.style.header` cannot see this project). |
| `check-header-attribution.sh` | The identity half of the same contract: compares each headed file's `Authors:` line against its distinct `git log` authors, folded through `.mailmap`. Reports candidates, never verdicts, and is red only on candidates absent from `header-attribution-baseline.txt`. |
| `check-evidence-probes.sh` | Compile-checks the bi-lasso decision layer's "evidence probes" — sorry-free Lean files that refute a design the decision layer once proposed. |
| `check-metalogic-cycles.sh` | Three assertions behind one exit code: `FormalSystem/Metalogic/` contains exactly one directory-level import cycle; the library-wide upward import set equals a recorded 8-line allowlist (fails on a shortfall as well as a surplus, on a module under `FormalSystem/` with no layer row, and on a stale per-file row); and inside the three language directories no syntax module imports a semantics module. |
| `check-paper-definitions.sh` | Detects drift between the JPL paper's semantic definitions and the pinned record at `docs/reference/paper-definitions-of-record.md`. |
| `CheckInitImportsMain.lean` | Lean entry point (near-verbatim port of CSLib's `CheckInitImports.lean`) that asserts every file imports its own directory's `Init`/root module before any sibling. |
| `warning-budget.py` | Build-free compiler-warning ratchet: measures the all-target warning surface from Lake's trace store and compares it against the committed baseline (closes the gap C16's declaration-only linting leaves open). |
| `c16_roots_baseline.py` | Per-root `env_linter` ceiling for C16's second half: parses a sweep's `lake exe runLinter <root>` logs into `(root, module, linter)` counts, `--update` writes the committed baseline, and the default compare mode is the gate `check-module-invariants.sh` calls. A root named in `c16-roots-unmeasurable.txt` is excused, loudly, from the anti-silence exit-2 guard when its own build or lint cannot be measured. |
| `theorem-library-pipeline.sh` | The one named entry point for the theorem library's tableau pipeline: runs the five stages of `records/theorem-library.md` (enumerate, decide, extract, certify, admit) through `lake exe theorem_library_pipeline`, and writes the stage records, the certified refutations, a sidecar per dataset, and the generated theorem module. Reads its measured-surface pin from the records sidecar before measuring, refreshes the registry snapshot `ADMIT` filters against, holds `.lake/build-guard.lock` to exit with a bounded announced wait, and under `--json` zeroes `decision_time_ms` so two runs at the same bound and the same atom pool are byte-identical. `--atoms` is required: a yield figure without its atom pool is not reportable. |
| `library-index.sh` | Generates `BimodalLib/INDEX.md`, the index of the results library, by running the Lean command `library_index` over the rows of `BimodalLib`: registered theorems by fragment and frame class, second proofs, conjectures, and the laws with no declared dual. `--check` fails when the committed index is stale; `--no-build` skips the `lake build BimodalLib` it otherwise runs first. |
| `verify-all.sh` | Local aggregator that runs all ten checks `.github/workflows/ci.yml` runs, in the same order, continuing past every failure and reporting a per-check verdict plus an aggregate `RESULT:` line (source of record: `.github/workflows/ci.yml`). A full run takes over 10 minutes of wall time. |

## Dataset and benchmark utilities

Not gates — invoked on demand to (re)generate or validate the training/benchmark data pipeline.

| Script | Purpose |
|--------|---------|
| `proof-mode-cost-baseline.sh` | Reproduces every figure in `docs/development/proof-mode-cost-baseline.md` from one `lake env lean` over `specs/evidence/proof-mode-cost-baseline/cost-probe.lean`, writing `data/proof-mode-diagnostics.jsonl` and its sidecar. Checks the document's measured-surface pin before measuring anything and exits 3 on a mismatch; `--json` is build-free and zeroes the stamp and timing fields, so two runs are byte-identical. |
| `proof-mode-adequacy-sweep.sh` | Reproduces every figure in `docs/development/proof-mode-adequacy-perpetuity.md` — gate one's adequacy verdict — by re-elaborating each proof-mode entry module under `BimodalLib/ProofMode/` plus the sweep's own probe, writing `data/proof-mode-adequacy-sweep.jsonl` and its sidecar and printing the two length clauses per run. Same pin-before-measure order and exit codes as the cost baseline above, and the same `--json` determinism contract. It elaborates the entry modules rather than a mirrored probe, because the scripts it measures are themselves library modules carrying their own emitters; a mirror could drift from the scripts the verdict is about. |
| `export-training-data.sh` | Exports training data from BimodalLogic for sync to the external BimodalHarness project. |
| `run_dataset_generation.sh` | Runs production dataset generation for BMLogic training data at a given complexity tier. |
| `generate_dataset.py` | Converts a BimodalLogic JSON dataset to PyTorch tensors for ML training. |
| `validate_datasets.py` | Validates that all final datasets share a consistent field schema against the documented spec. |
| `validate_c5_dataset.py` | Validates a bmlogic JSONL dataset for well-formedness, field completeness, and an acceptable timeout rate. |
| `curate_benchmark.py` | BMLogic-Bench curation pipeline: loads production data and axiom instances, generates near-miss mutations, and stratified-samples the valid/invalid pools. |
| `curate_very_hard_plus.py` | Curates the very-hard-plus benchmark slice from the c9 dataset by difficulty heuristic. |
| `finalize_benchmark.py` | BMLogic-Bench finalization: stratified selection to target size/distribution, sequential ID assignment, and export. |
| `validate_benchmark.py` | BMLogic-Bench validation: oracle-result analysis, label-consistency checks against production data, and statistics. |
| `verify_benchmark.py` | BMLogic-Bench independent verification: parses every entry as valid JSON and re-checks the finished benchmark end to end. |
| `sync_dataset_artifacts.py` | Re-derives every dataset-dependent artifact (metadata sidecars, `data/croissant.json`, `data/bmlogic-bench-splits.json`, `data/hf-dataset/validate.py`'s `EXPECTED_COUNTS`, and marker-driven fields in `data/README.md`/`data/dataset-card.md`) from one fused streaming pass per dataset through `scripts/lib/dataset_io.py` — never a second path resolver, never a decompress-to-temp. Safe to run after any regeneration command; idempotent (a clean second run reports zero changes). `--dry-run` reports a diff without writing; `--commit` additionally stages the non-ignored changed paths (everything under `data/` is gitignored by design, so this is routinely a no-committable-changes notice) and creates one structured commit; `--only NAME[,NAME...]` narrows the run. Exit codes: `0` clean, `1` staleness, `2` a malformed record, an unreadable dataset, or a markdown anchor that matched zero or more than once. Run as `python3 scripts/sync_dataset_artifacts.py`. |
| `test-sync-dataset-artifacts.py` | Fixture tests for `sync_dataset_artifacts.py`: stdlib `unittest` only, every test building its own fixtures (datasets, sidecars, a disposable git repository for the `--commit` tests, small markdown documents for the generated-block/anchored-rule tests) in a temporary directory — nothing here ever runs against the real `data/` tree. Run as `python3 scripts/test-sync-dataset-artifacts.py`. |

## Typst synchronization utilities

| Script | Purpose |
|--------|---------|
| `typst-status-counts.sh` | Single-source-of-truth generator for the volatile counts cited in `typst/` (sorry totals, axiom-constructor count, rule count). |
| `typst-module-map.sh` | Build-free generator for the Automation "Module Map" table cited in `typst/chapters/p4-proof-automation.typ`. |
| `typst-machine-appendix.sh` | Single-source-of-truth generator for the shipped machine-readable axiomatization, rendered into a typst data file. |
| `typst-sync-check.sh` | Mechanical drift detector for `typst/`: name resolution, count freshness, and declared-divergence bookkeeping. `--counts-only` runs Check 2 alone (build-free); `--fix` regenerates `status.typ` on a Check 2 mismatch (needs a built library). |
| `install-git-hooks.sh` | Idempotent installer that points this clone's local `core.hooksPath` at `.githooks/`, activating the build-free pre-commit gate (`.githooks/pre-commit`) that blocks a `.lean`-touching commit on count drift; `--check` reports installation status read-only. |

## Other utilities

| Script | Purpose |
|--------|---------|
| `lake_targets.py` | The single reader every script and CI step uses to enumerate the Lake targets declared in `lakefile.toml`, applying Lake's own defaults. |
| `measure-refactor-partitions.py` | Regenerates every structural-partition number cited in `docs/development/PUBLICATION_REFACTOR.md` and ADR-011 from the live tree. |
| `move-modules.py` | Relocates Lean modules from one auditable `old.module -> new.module` mapping, rewriting imports, dotted and slash citations, namespace/FQN occurrences, the axiom baselines and relative links in moved markdown, then performing the `git mv` and running the invariant harness. |
| `test-move-modules.py` | Fixture tests for `move-modules.py`: stdlib `unittest` only, each test building a disposable git repository in a temporary directory and running the tool's `run()` against it in process, plus one dry-run replay of a real past move against an export of its pre-move commit (skipped when that commit is absent; about a minute). Run as `python3 scripts/test-move-modules.py`. |
| `readme-inventory.sh` | Deprecated shim: module-inventory tables are now machine-owned via a `<!-- BEGIN GENERATED: inventory dir=... -->` block rather than pasted in by hand. |
| `export-lean-citations.py` | Generates `lean-citation-manifest.json`: resolves every fully qualified declaration name in `lean-citation-seeds.txt` to its current file, keyword line and span, reusing `lib/lean_citations.py`'s `decl_spans`/`candidates` so it cannot disagree with C20 about where a declaration lives. Exists so a consuming repository's adequacy argument can cite declaration **names** and include a generated line-numbered view, instead of hand-maintaining `file.lean:NNN` citations that nothing checks — four of which had drifted by exactly +38 lines. Deterministic by construction (no timestamp, no absolute path, seed-file entry order), which is what makes the C35 freshness assertion possible; `--check` compares without writing, and a name that resolves to zero or to several declarations is a named error entry and a non-zero exit, never a silently omitted row. |
| `generate-decidability-inventory.sh` | Regenerates the decidability programme's PROVED / NOT ESTABLISHED / WITHDRAWN / REFUTED inventory on demand from three machine sources (`docs/theorem-index.md`'s Decidability table, `check-module-invariants.sh`'s C2/C14 axiom baselines, `check-evidence-probes.sh`'s `WIRED`/`WIRED_REPO` arrays, and `Correctness.lean`'s "Retired as vacuous" section), cross-checking every `pinned:` cell against the baseline its tag names (this task's one hard-failure condition) and diffing (`--diff`) against the committed baseline below. Not a gate — an on-demand review instrument; its `--strict` mode is a ready-made hook for a future gate. |

## Shared `.lake` build lock

Lake has no cross-process lock on `.lake/`. A process that reads the built library while another
rewrites it can catch an olean that has been removed and not yet rewritten, and Lean then reports
`object file '...' of module ... does not exist`. That is a failure of the environment, not a fact
about the code being checked, and it arrives on the same stderr a real failure would use. The
scripts here serialize on one advisory lock to keep that from being misread.

**The lock.** `<repo root>/.lake/build-guard.lock`, taken exclusively with `flock`. It is the path
`.claude/scripts/lake-build-guard.sh` publishes; an advisory lock is keyed on the path, so these
scripts and that guard exclude each other without any reference from this directory into
`.claude/`, and in a clone with no agent system deployed the lock is simply uncontended.

**The shape.** `flock -n` first; on contention, one stderr line naming the lock path and the
bound, then `flock -w <bound>` (600 s by default); the fd is held until the process exits, never
released with `flock -u`; when `flock` is not on `PATH`, one stderr notice and an unserialized
run. A lock timeout is reported as an environment failure, with exit status 1 and nothing read
or written. The working implementations are `check-module-invariants.sh`'s `C1: build` block,
which also records the rejected alternatives, and `check-evidence-probes.sh`'s `SHARED .lake
LOCK` block.

**Leaf-only.** The lock is taken by the script that invokes lake and by none of its callers. An
flock belongs to the open file description, not to the process tree: a child that re-opens the
lock file is excluded by its own lock-holding parent and waits out its whole bound. A delegating
script therefore takes no lock, and a locking script takes it after every build-free early exit
(`--json`, `--render-only`, `--dry-run`), so those modes never wait on a build.

**Subshell-scoped variant.** A script that runs for hours must not hold the lock to exit; that
would starve every guarded build on the tree. It runs `lake build <targets>` inside a subshell
that opens the lock fd, so the lock is released when the subshell exits, and then runs its
`lake exe` calls outside the lock with nothing left to rebuild.

**What the lock does not cover.** It is advisory. A bare `lake build` typed in a terminal, the
`lake serve` language server behind an editor, and the `lean_build` MCP tool do not take it. A
missing-object-file error can still occur; the locked scripts name it as an environment failure
and advise a re-run.

### Per-script determinations

| Script | Runtime use of lake / `.lake` | Determination |
|--------|-------------------------------|---------------|
| `check-module-invariants.sh` | `lake build`, `lake env lean`, `lake exe` in its build-requiring checks | **Locked**, held to exit, at `C1: build`; later checks inherit the hold. |
| `check-evidence-probes.sh` | `lake env lean` once per wired probe | **Locked**, held to exit. |
| `proof-mode-cost-baseline.sh` | `lake build BimodalLib` through the build guard, then one `lake env lean` over its probe | **Locked**, one hold covering the probe run, held to exit. `--json` is build-free but still takes the lock. |
| `proof-mode-adequacy-sweep.sh` | `lake build BimodalLib` through the build guard, then one `lake env lean` per entry module plus one over its probe | **Locked**, one hold covering every elaboration, held to exit. `--json` is build-free but still takes the lock. |
| `typst-status-counts.sh` | one `lake env lean` in the write path | **Locked**, held to exit, after the `--json` exit. `--json` takes no lock. |
| `typst-machine-appendix.sh` | `lake build` of the exporter, then `lake env lean --run`, in default mode | **Locked**, one hold covering both calls, after the `--json` and `--render-only` exits. Those two modes take no lock. |
| `export-training-data.sh` | `lake exe dataset_generator`, `lake exe proof_extractor` | **Subshell-scoped locked prebuild** of the binaries the run will execute. `--dry-run` takes no lock. |
| `run_dataset_generation.sh` | `lake exe dataset_generator` | **Subshell-scoped locked prebuild** of `dataset_generator`, for generation commands only. `--dry-run` and `help` take no lock. |
| `typst-sync-check.sh` | none; `--fix` calls `typst-status-counts.sh`'s write path | **No lock, and must not take one** (leaf-only): the child locks itself. |
| `generate-decidability-inventory.sh` | none; runs `check-evidence-probes.sh` as a child | **No lock** (leaf-only): the child locks itself. |
| `typst-module-map.sh` | none; reads Lean source text only | **No lock**: never reads `.lake`. |
| `check-copyright-headers.sh`, `move-modules.py`, `reanchor-lean-citations.py` | none; `lake` and `.lake` appear only in comments and directory prune lists | **No lock**: never read `.lake`. |
| `lake_targets.py` | none; parses `lakefile.toml` as text | **No lock**: never reads `.lake`. |
| `CheckInitImportsMain.lean`, `nolints-style.txt` | not scripts; `lake` appears in documentation text | Not applicable. |
| `.githooks/pre-commit` | none; runs `typst-sync-check.sh --counts-only` and prints a `lake build` hint | **No lock**: build-free. |
| `library-index.sh` | `lake build BimodalLib` (unless `--no-build`), then one `lake env lean` | **Locked**, one hold covering both calls, held to exit. |
| `verify-all.sh` | `lake exe mk_all --check`, `lake exe lint-style` directly, plus eight child scripts run in sequence | **No lock**: takes no lock of its own; each child script acquires and releases the shared lock on its own, and all ten checks run strictly sequentially. A full run takes over 10 minutes of wall time. |

Scripts deployed under `.claude/scripts/` are regenerated from a source store outside this
repository, so their determinations are recorded here and not in their own headers:

| Deployed script | Runtime use of lake / `.lake` | Determination |
|-----------------|-------------------------------|---------------|
| `lake-build-guard.sh` | the guard itself | Publishes and takes the lock. |
| `lean-sorry-census.sh` | `lake build` under its cross-check mode | Already serialized: routed through `lake-build-guard.sh`; bare only when the guard is absent. |
| `lean-comparator-run.sh` | `lake exe cache get` and `lake env` inside a private temporary worktree | **No lock on this tree**: reads and writes only its own clean-room `.lake`. |
| `lean-comparator-landrun-shim.sh` | resolves the `lake` binary path | **No lock**: no build and no library read on this tree. |
| `plan-file-scope-harvest.sh`, `claude-refresh.sh`, `lean-mcp-preflight-check.sh`, `lean-src-roots.sh` | none; a `.lake` prune entry, process-name matching, lakefile presence tests | **No lock**: never read `.lake`. |
| `dispatch-worktree.sh` | hard-link copy of `.lake` into a new worktree | **No lock**: not a verdict-producing reader; a copy that catches a mid-rewrite tree is repaired by the worktree's own next build. |

### Known unguarded readers

These read `.lake` without the lock. Each is a stated fact about the current tree, not a
determination that the lock is unnecessary.

- `.claude/scripts/lean-challenge-snapshot.sh` runs a bare `lake env lean` against this tree and
  maps a failure to a fatal exit. It carries the hazard described above. Its source lives in the
  agent-system source store, so the lock has to be added there.
- `warning-budget.py` walks `.lake/build/lib/lean/**/*.trace` directly. Under a full
  `check-module-invariants.sh` run it inherits the `C1` hold; under `--no-build`, or run alone, it
  is unguarded. Its header documents the quiescence requirement and the spurious `FAIL C28` a
  concurrent build produces.
- `check-module-invariants.sh`, when `C1` times out waiting for the lock: `C1` fails, and the
  later build-requiring checks still run, without the lock.

## `lib/` helper modules

Python modules imported by the scripts above; not invoked directly.

| Module | Purpose |
|--------|---------|
| `dataset_io.py` | The one place that knows a logical `data/*.jsonl` path may be stored as `.jsonl.zst`: `resolve_dataset_path`, `dataset_exists`, `open_dataset` and `count_records`, accepting `str` or `Path`. Exists because the large tiers outgrew the volume — `data/bmlogic-c7.jsonl` is 16.1 GiB raw against roughly 19 GB free, so it lives only as a 152 MiB `.zst` and every consumer that hardcoded the plain path broke at once. Streams through the `zstandard` package when present and the `zstd` CLI otherwise, never to a temporary file (the raw bytes have nowhere to land), and checks the child's exit status on close so a failed decompression raises instead of being read as a short dataset — accepting only `0` and the SIGPIPE codes (`-13`, `141`) a deliberate early `break` produces. |
| `import_graph.py` | The one place that turns a Lean file into its module name and a leading `import` block into edges; underlies `measure-refactor-partitions.py` and `check-metalogic-cycles.sh`. |
| `lean_debug_artifacts.py` | Comment-aware debug-artifact scanner for the module-invariant harness's C27, masking debug directives that appear only inside comments or docstrings. |
| `live_walk.py` | Shared Boneyard-excluding filesystem traversal used by every walk in `check-module-invariants.sh`, so the archive is filtered by directory name consistently everywhere. |
| `typst_axiom_report.py` | Renders `#print axioms` output as a typst `axiom-report-table` binding, using the display labels from `typst-axiom-report-modules.txt`. |

## Allowlists, manifests, and other data files

Not scripts — companion data consumed by the gates above.

| File | Purpose |
|------|---------|
| `boneyard-import-waivers.txt` | Archived import lines that C11 must not treat as repairable. |
| `c16-roots-baseline.txt` | Committed, generated-by-`--update` ceiling for C16's second half: one `<count> <root> <module> <linter>` row per env_linter finding across every non-`FormalSystem` lakefile root, pinned so a rise above it fails `ENFORCE_C16_ROOTS`. |
| `c16-roots-unmeasurable.txt` | Lakefile roots `c16_roots_baseline.py`'s sweep cannot currently measure, with the reason (the `module-invariants-manifest.txt`/C6 precedent); a listed root is excused from the sweep's anti-silence exit-2 guard, loudly, never silently. |
| `c20-residual-baseline.txt` | C20 companion: per-citer-file ceilings (`<count> <citer-path> <category>`) for the residual (no declaration name), unverifiable-declaration and unverifiable-filename sub-counts, gated via `ENFORCE_C20_RESIDUAL`. |
| `certificate-witness-inventory.txt` | C36 companion: one `witness` row per certifying predicate under `Metalogic/Decidability/` (the exhibited interesting witness, its clause kinds, closure term and interest expression) plus the `coverage-limit` rows naming the refutations the lasso-based class must keep in the tree. |
| `clause-shape-allowlist.txt` | C37 companion: every biconditional-bearing definition under the three certificate roots, one row per clause, with the reviewed verdict (`INTENDED` / `RESIDUAL` / `OUT-OF-SHAPE`) and a reason anchor the check re-resolves on every run. |
| `debug-artifact-allowlist.txt` | Live debug directives that C27 must not treat as unreviewed debug output. |
| `decidability-inventory-baseline.txt` | `generate-decidability-inventory.sh`'s committed, hand-verified baseline: one `STATUS<TAB>IDENTIFIER_OR_PATH<TAB>PROVENANCE` record per line, extracted once from the archived decidability-programme review's section 1 and diffed (`--diff`) against on every run; WITHDRAWN entries are carried forward from here, never re-derived. |
| `markdown-link-allowlist.txt` | C13 companion: markdown files whose relative links are not resolution-checked. |
| `markdown-slash-path-allowlist.txt` | C12 companion: slash-shaped source paths permitted not to resolve. |
| `module-invariants-allowlist.txt` | Dotted names in markdown that C5 must not treat as module paths. |
| `lean-citation-seeds.txt` | `export-lean-citations.py`'s input: the reviewable list of fully qualified declaration names a consuming repository's transcription audit cites, grouped and commented. A field row writes `Parent.Name#field`, since a structure field opens no declaration span. |
| `lean-citation-manifest.json` | Generated by `export-lean-citations.py`; **do not hand-edit**. The line-numbered view of the seeded declarations, and the artifact C35 re-derives and compares on every run. |
| `module-invariants-manifest.txt` | Known-unreachable live modules, waived from the C6 rot guard. |
| `nolint-attribute-allowlist.txt` | In-source `nolint` attributes that C26 must not treat as an unreviewed suppression. |
| `nolints-style.txt` | Mathlib text-based style linter's (`lake exe lint-style`) per-project exception file; `--`-commented, deliberately empty. |
| `nolints.json` | Machine-readable linter-suppression records consumed by the invariant harness. |
| `header-attribution-baseline.txt` | `check-header-attribution.sh` companion: reviewed attribution waivers as `<path>\|<identity>\|<stamp>` rows, where `<stamp>` is the file's line-4 `Authors:` string at review time, so editing the header un-grandfathers the row. Each row carries its measured reason as a preceding comment. |
| `readme-date-baseline.txt` | `readme-lint.sh` Check 4 companion: pinned `<class> <path> <stamp>` rows (`stale` or `missing`) for the README verification-date debt; a `stale` row matches only while the README still carries its recorded stamp, so a refresh permanently un-grandfathers it. |
| `typst-axiom-report-modules.txt` | Display module label for each declaration in `typst-status-counts.sh`'s axiom-declaration list. |
| `warning-budget.txt` | Committed compiler-warning baseline for C28, generated by `warning-budget.py`. |
