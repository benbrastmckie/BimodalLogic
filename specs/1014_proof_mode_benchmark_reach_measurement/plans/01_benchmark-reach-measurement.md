# Implementation Plan: Task #1014

- **Task**: 1014 - Measure proof-mode leaf-closer reach against the labelled benchmark
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: None
- **Research Inputs**: specs/1014_proof_mode_benchmark_reach_measurement/reports/01_benchmark-reach-measurement.md
- **Artifacts**: plans/01_benchmark-reach-measurement.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true

## Overview

The proof mode's closer `lclose` has never been run against the repository's labelled benchmark. This plan lands an elaboration-time harness (`BimodalTools/ProofModeReach.lean`) that reads benchmark rows, states each formula as a derivation goal at the row's frame class, runs `lclose`, kernel-checks every closed term and emits one record per row plus a closure-rate table; a committed 33-row seeded fixture and a `#guard_msgs` test exercise it without the gitignored dataset; and a new page `docs/development/proof-mode-reach-benchmark.md` reports the measured tables with their provenance. Done when one command reproduces the closure-rate table, a closed invalid row is a thrown error (and none occurs), and `lake build BimodalToolsTest` is green with the fixture test in its import closure.

### Research Integration

The research report prototyped the whole harness core (`specs/1014_proof_mode_benchmark_reach_measurement/evidence/ReachProbe.lean`, 90 lines) and measured it. Findings this plan is built on:

- **Measured result**: 369 of 369 valid rows closed (297 propositional arm, 72 builder arm), all kernel-accepted; 408 of 408 invalid rows refused; about 15 s wall clock for the 777-row file.
- **The task's "unbiased" premise is refuted.** A benchmark row is labelled `valid` only when the dataset oracle extracted a proof, and the oracle's fast path is the builder arm's own engine; `timeout` rows are filtered out by curation. The 100% is a selection ceiling. The page must report it as agreement with the oracle, with the selection mechanism stated beside the figure, and add the pre-curation pool's `timeout` stratum (281 rows: 268 closed, 13 refused) as the reach-relevant figure.
- **There is one closer with two arms**, not several closers. The per-row closer column is the arm, read off the built term.
- **All rows are at frame class `Base`.** The harness reads the field and refuses an unknown tag; no frame-class column is reported.
- **19 of 408 invalid rows have `countermodel: null`.** The harness must not require a countermodel.
- **Mechanics pitfall**: `Term.synthesizeSyntheticMVars (postpone := .no)` must run inside the `Tactic.run` block, or the propositional arm's rows come back with unassigned metavariables.
- **The complexity-4 corpus figure (17 of 29) must not be quoted** on the page: its valid labels come from an unverified structural prefilter.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

Not consulted: this dispatch carries no `roadmap_path` and no roadmap flag.

## Goals & Non-Goals

**Goals**:
- Land a library module that runs the shipped closer tactic itself on benchmark rows at elaboration time, with a per-row record (outcome, arm or refusal class, heartbeats, built term size, kernel verdict) and a summary table by fragment, modal depth and temporal depth.
- Make a closed invalid row, an unparseable row and an unknown frame-class tag each a thrown error, so schema drift cannot pass as zero closed invalid rows.
- Commit a seeded, stratified fixture of verbatim benchmark rows and a test pinning per-row outcomes, built by the tooling test library's aggregator target.
- Publish the reach page, linked from the development documentation index, with the one-command reproduction, the dataset checksum and surface commit, and the selection caveat beside the headline figure.

**Non-Goals**:
- Changing `lclose` or any file under `FormalSystem/`. The 13 refused pre-curation rows are reported as the closer's measured edge, not fixed.
- Re-deriving the complexity-4 corpus labels, or investigating why the stored `timeout` labels disagree with the closer.
- A compiled executable, a `scripts/` wrapper, or a staleness-pin mechanism in the manner of `scripts/proof-mode-adequacy-sweep.sh`.
- Regenerating or committing anything under `data/`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A commit staging a `.lean` file is refused by `.githooks/pre-commit` because `typst/generated/status.typ` no longer matches the live `tools-*` / `tests-*` file and line counts | H | H (certain without the step) | Phases 1 and 2 each carry the regeneration (`bash scripts/typst-sync-check.sh --fix`) and `typst/generated/status.typ` in their own `Files to modify`. The surface cannot be deferred to Phase 4. |
| Sibling tasks 1013 and 1021 run this same cycle on the same working tree; 1013 adds a `.lean` test file, so the live counts in `status.typ` include its uncommitted lines | M | M | Run `--fix` immediately before staging, stage only named files, and re-read `typst/generated/status.typ` before editing. If the count gate still refuses for a reason traceable to a sibling's uncommitted `.lean` file, stop and report; do not bypass the hook. |
| The generated inventory block in `Tests/BimodalToolsTest/README.md` and the hand-maintained Contents table in `BimodalTools/README.md` go stale when a file is added (`FAIL INV`) | M | H | Phase 1 adds the `BimodalTools/README.md` row by hand; Phase 2 runs `bash scripts/check-module-invariants.sh --emit-inventory` and fills the new row's description. |
| A per-module build is green while `lake build BimodalToolsTest` fails on a second root-namespace `main` | H | L | The harness declares no `main` and imports no `*Main` module; Phase 2's criterion is the aggregator target, never the per-module target. |
| The page's 369 of 369 reads as an unbiased reach figure | H | M | Phase 3 places the selection sentence in the same paragraph as the figure and titles no figure "unbiased reach". |
| `/data` is regenerated by the pipeline and the row counts drift from the report's | M | M | The harness summary prints row counts; the page records the dataset md5. Phase 3 measures afresh and reports what it measures, treating the report's figures as a hypothesis. |
| CI builds the tooling libraries with `--wfail`, so any linter warning in the new module or test is a failure | M | M | Every build criterion below uses `--wfail`. |
| The 16-leaf ceiling, TM-only and heartbeat refusal classes fire on no benchmark row, so the classifier's arms for them are untested by the fixture | L | H | Phase 2 pins each reachable class with a hand-written row in the test file, outside the seeded fixture. |
| `include_str` targets are invisible to Lake's rebuild hashing | L | M | Noted in `Tests/fixtures/README.md`; the two existing fixtures share the property. |

## Decisions

- **No theorem deliverable.** The work product is a metaprogram (a command elaborator and its helpers), a data fixture, a test of `#guard_msgs` pins and a documentation page. No statement is proved, so `## Lean Challenge Statements` carries the zero-goal marker and the Goals block names no identifiers.
- **Elaboration-time command, not a compiled executable.** A `lean_exe` could only call the closer's underlying functions under compiled evaluation, which measures a model of the tactic; heartbeats and built term size would not exist. The command runs `lclose` itself.
- **The benchmark stays the primary corpus, with the caveat stated.** The task names it and its done-when turns on it. The pre-curation `timeout` stratum is added as a second table. The task description's word "unbiased" is not reproduced on the page; this is a reporting correction supported by the report's provenance evidence, reversible page content, and raises no user decision.
- **Reproduction is a `lake env lean --stdin` one-liner run from the repository root**, not a new script. A `scripts/` wrapper is outside the task's declared file scope and the one-liner was measured to work on this toolchain.
- **Three label classes, not two.** The harness treats `valid` as expected-closed (reported, never an error when refused), `invalid` as must-refuse (a closed row throws), and any other label (the pre-curation pool's `timeout`) as report-only. This is what lets one command produce both of the page's tables.
- **`typst/generated/status.typ` is added to the plan's file scope** although the task record's `file_scope` omits it. The pre-commit count gate makes it a commit-blocking coupled surface of both `.lean`-adding phases.
- **Heartbeats are zeroed in the committed test** by an option on the harness, following `diagnostics.zeroTimings` in `BimodalLib/Diagnostics/Emit.lean`; they were stable across two runs on one machine, which is not evidence of stability across machines.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel.

**Starting commit and measured gate baselines** (taken by this plan's author at `0d97c0e0a`):
- `bash scripts/typst-sync-check.sh --counts-only`: exit 0, `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check`: exit 0, `PASS INV`.
- `bash scripts/check-module-invariants.sh` (bare): exit 0, 73 `PASS` rows, `ALL CHECKS PASSED`. It takes about 5 minutes; run it in the background with a bounded wait.
- `bash scripts/readme-lint.sh BimodalTools Tests docs`: **not green**, exit 1, `RESULT: FAIL (5 missing READMEs, 12 broken references, 5 new stale dates, 4 new missing dates)`. Every criterion below that names this gate is therefore baseline-relative: no finding names a file this task touched, and none of the four totals rises above 5 / 12 / 5 / 4. Re-measure the baseline at the phase's own start if `HEAD` has moved, since siblings edit `Tests/README.md` and two files under `docs/development/` this cycle.

### Phase 1: Reach harness module [COMPLETED]

**Goal**: `BimodalTools/ProofModeReach.lean` exists, builds warning-free inside `lake build BimodalTools`, and reproduces the prototype's figures on the benchmark from one command.

**Tasks**:
- [x] Re-read `specs/1014_proof_mode_benchmark_reach_measurement/evidence/ReachProbe.lean` (confirmed present at plan time) and port its core into `BimodalTools/ProofModeReach.lean` under a `BimodalTools.ProofModeReach` namespace: the `Formula` to `Expr` conversion, the `TermElabM` row runner (fresh goal `DerivationTree <frame class> [] φ`, `lclose` inside `Tactic.run` followed by `Term.synthesizeSyntheticMVars (postpone := .no)` inside the same block, `withCurrHeartbeats`, `tryCatchRuntimeEx`, `instantiateMVars`, kernel check by `addDecl` of an opaque definition under `withoutModifyingEnv`), and arm detection by `Expr.find?` on `buildCompositionalProof` / `tautologyDerivableFc'`. If the evidence file is absent, rebuild from the report's "Harness mechanics, as measured" section. *(deviation: altered — the kernel check calls `Environment.addDeclCore` directly instead of `addDecl` under `withoutModifyingEnv`: on this toolchain `addDecl` hands the check to a background task, so an ill-typed probe term was reported accepted and its kernel error logged later; measured with a `Nat := Bool.true` probe)*
- [x] Imports: `FormalSystem.Automation.ProofMode`, `BimodalTools.JsonParse`, and the `BimodalLib` diagnostics module only if its measures are reused directly. Declare no `main`; import no `*Main` module.
- [x] Row reader: parse each non-blank line with `Lean.Json.parse`; read `id`, `label`, `frame_class`, `formula_ast` (through `BimodalTools.JsonParse.pFormula` on the compressed text), `metrics.modalDepth`, `metrics.temporalDepth`. Do not read or require `countermodel`. Map `frame_class` `"Base"` to `FrameClass.Base`; throw on any other tag and on any row that fails to parse.
- [x] Refusal classifier keyed on `lclose`'s three messages (re-read them from `FormalSystem/Automation/ProofMode/Close.lean` rather than copying the prototype's substrings) plus `heartbeat_timeout`, `rec_depth`, `kernel_rejected` and `other`.
- [x] Per-row record: one JSON line per row via `logInfo` (id, label, fragment, modal depth, temporal depth, outcome, arm or refusal class, heartbeats in thousands, term size as `Expr.sizeWithoutSharing`, kernel verdict). Add a boolean option that zeroes the heartbeat field so records are byte-stable. *(deviation: altered — all rows are logged as ONE info message, records then summary, and arm and refusal class are two fields, `arm` and `refusal`, not one)*
- [x] Label policy: `valid` rows are reported whether closed or refused; a closed `invalid` row throws after the row's record is emitted, naming the row id; any other label is report-only.
- [x] Summary: after the rows, print row counts by label, then closure tables by fragment (propositional-only, modal-only, temporal-only, bimodal, from the two depths), by modal depth and by temporal depth, each with closed / propositional arm / builder arm for valid rows, refused for invalid rows, and closed / refused for other labels. Print the number of invalid rows actually checked.
- [x] Two commands sharing one implementation: one elaborating a `String` term and matching the string literal (for `include_str`), one taking a path literal and reading the file. The module itself contains no invocation of either and no reference to a `data/` path outside doc comments.
- [x] Module docstring and copyright header per the repository's header conventions; `def` names lowerCamelCase with no interior underscore.
- [x] Add `import BimodalTools.ProofModeReach` to `BimodalTools.lean` in sorted position.
- [x] Add a `ProofModeReach.lean` row to `BimodalTools/README.md`'s Contents table with the file's line count, and refresh that README's `Last verified` date. *(deviation: altered — that Contents table is a generated inventory block; the row was produced by `check-module-invariants.sh --emit-inventory` and its description filled by hand)*
- [x] Build: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTools --wfail`.
- [x] Reproduce on the dataset from the repository root: `printf 'import BimodalTools.ProofModeReach\n<path command> "data/bmlogic-bench.jsonl"\n' | lake env lean --stdin`, routed through the build guard as `-- env lean --stdin`. Save the output under the task's `evidence/` directory.
- [x] Regenerate the count surface: `bash scripts/typst-sync-check.sh --fix`, then confirm `bash scripts/typst-sync-check.sh --counts-only` exits 0. Stage `typst/generated/status.typ` with the phase's other files.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: the benchmark has 777 rows (369 valid, 408 invalid), all at frame class `Base`, and the harness closes 369 valid rows (297 propositional arm, 72 builder arm) and refuses 408 invalid rows, all kernel verdicts `ok`. These are the report's figures at dataset md5 prefix `06e16ef41c71`; confirm by comparing the harness summary against `evidence/bench-777.tsv` row by row. If the dataset's md5 differs, the counts are re-measured and the difference is recorded, not treated as a failure; a closed invalid row is a failure at any md5.

**Tier Justification**: the edit adds one module nothing else imports and one aggregator line, so `lake build BimodalTools --wfail` through `.claude/scripts/lake-build-guard.sh` elaborates every file the phase touches and every dependent of them.

**Files to modify**:
- `BimodalTools/ProofModeReach.lean` - new harness module
- `BimodalTools.lean` - aggregator import
- `BimodalTools/README.md` - Contents row, `Last verified` date
- `typst/generated/status.typ` - regenerated `tools-file-count` / `tools-line-count`

**Verification**:
- `lake build BimodalTools --wfail` through the build guard exits 0.
- The dataset run exits 0 and its summary matches the Scope Hypothesis, or the divergence is recorded with the dataset md5.
- A temporary copy of one closed valid row relabelled `invalid`, fed through the string command in a scratch file outside the repository tree, raises the hard failure naming that row.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 before the commit.
- `grep -n 'data/' BimodalTools/ProofModeReach.lean` shows matches only inside doc comments.

---

### Phase 2: Seeded fixture and test [COMPLETED]

**Goal**: the harness is exercised by a committed fixture inside `lake build BimodalToolsTest`, with per-row outcomes pinned and the hard failure tested.

**Tasks**:
- [x] Produce `Tests/fixtures/proof-mode-reach-sample.jsonl`: group benchmark rows by (fragment, label, arm), and for each group in sorted key order draw `min(3, n)` rows with Python `random.Random(1014).sample`, then sort the union by `id`. Rows are verbatim lines of `data/bmlogic-bench.jsonl`. The candidate at `specs/1014_proof_mode_benchmark_reach_measurement/evidence/sample-seed1014.jsonl` (confirmed present at plan time) may be copied only after confirming each of its lines occurs byte-for-byte in the dataset; otherwise regenerate from the recipe using Phase 1's per-row arm output.
- [x] Add a row for the fixture to `Tests/fixtures/README.md`'s Contents table (line count, reader, purpose) and a short section giving the sampling recipe and seed, noting that Lake does not rebuild a test when only its `include_str` target changes. Describe the seed as a seed only. Refresh `Last verified`.
- [x] Write `Tests/BimodalToolsTest/ProofModeReachTest.lean`: import `BimodalTools.ProofModeReach`; set the heartbeat-zeroing option; run the string command on `include_str "../fixtures/proof-mode-reach-sample.jsonl"` under `#guard_msgs`, pinning every row's record and the summary.
- [x] Add a negative test: one closed valid row relabelled `invalid`, given as an inline string, with `#guard_msgs` pinning the thrown hard failure.
- [x] Add hand-written inline rows pinning refusal classes the fixture cannot reach: an unknown `frame_class` tag (thrown error), an unparseable row (thrown error), and the 16-leaf ceiling refusal if a formula reaching it can be written at reasonable size. The heartbeat class may be left unpinned if it cannot be triggered deterministically; say so in the test's docstring. *(deviation: altered — the closer's limit is 15 distinct leaves, refused at 16; the test pins a 16-atom row as `leaf_ceiling` and a 15-atom control, corrected in Phase 3's commit. No `linter.style.longLine` suppression is carried: a deletion trial showed the pins build without one)*
- [x] Add `import BimodalToolsTest.ProofModeReachTest` to `Tests/BimodalToolsTest.lean`.
- [x] Regenerate the inventory block: `bash scripts/check-module-invariants.sh --emit-inventory`, then replace the new row's description placeholder in `Tests/BimodalToolsTest/README.md` and refresh its `Last verified` date. Confirm `--emit-inventory --check` exits 0.
- [x] Build the aggregator target, not the per-module target: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalToolsTest --wfail`.
- [x] Regenerate the count surface: `bash scripts/typst-sync-check.sh --fix`, confirm `--counts-only` exits 0, and stage `typst/generated/status.typ` with the phase's other files.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: the fixture has 33 rows (12 invalid, 12 closed on the propositional arm, 9 closed on the builder arm) and is about 44 KB. Confirm with `wc -l` and the test's own pinned summary; a different count under the same recipe means the dataset moved, and the fixture is then regenerated and its README row states the measured count.

**Tier Justification**: the edit adds one test module, one aggregator line and data it reads, so `lake build BimodalToolsTest --wfail` through `.claude/scripts/lake-build-guard.sh` elaborates all of it, and `bash scripts/check-module-invariants.sh --emit-inventory --check` covers the regenerated README block.

**Files to modify**:
- `Tests/fixtures/proof-mode-reach-sample.jsonl` - new seeded fixture
- `Tests/fixtures/README.md` - Contents row, sampling recipe, `Last verified` date
- `Tests/BimodalToolsTest/ProofModeReachTest.lean` - new test
- `Tests/BimodalToolsTest.lean` - aggregator import
- `Tests/BimodalToolsTest/README.md` - regenerated inventory block, row description, `Last verified` date
- `typst/generated/status.typ` - regenerated `tests-file-count` / `tests-line-count`

**Verification**:
- `lake build BimodalToolsTest --wfail` through the build guard exits 0.
- Every fixture line is found byte-for-byte in `data/bmlogic-bench.jsonl` (checked once at authoring of the fixture; the committed test does not depend on `data/`).
- The negative test's pinned message names the hard failure, and deleting the pin in a scratch copy makes the build fail.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` and `bash scripts/typst-sync-check.sh --counts-only` each exit 0 before the commit.

---

### Phase 3: Measurement run and reach page [COMPLETED]

**Goal**: `docs/development/proof-mode-reach-benchmark.md` reports freshly measured tables with provenance and the one-command reproduction, and is linked from `docs/development/README.md`.

**Tasks**:
- [x] Re-run the Phase 1 reproduction command on `data/bmlogic-bench.jsonl` and on `data/bmlogic-bench-validated.jsonl`; save both outputs under the task's `evidence/` directory; record each file's md5 and row count and the commit of `FormalSystem/Automation/ProofMode/Close.lean`'s last change.
- [x] Write the page with these sections: what was measured (one closer, two arms; the harness and what a closed row means, including the kernel check); Provenance (dataset md5s, row counts, surface commit, in the manner of `docs/development/proof-mode-adequacy-temporal.md`'s Provenance section); Reproduction (the one command, run from the repository root, and what its summary prints); the benchmark tables by fragment, modal depth and temporal depth with the arm split; the selection mechanism, stated in the same paragraph as the headline figure (valid labels require an extracted proof whose fast path is the builder arm's engine, and `timeout` rows are removed by `scripts/curate_benchmark.py`); the pre-curation pool table by oracle label; the refused `timeout` rows as the closer's measured edge, marking which are theorems by inspection and not machine-checked; the soundness reading (labelled-invalid rows checked, none closed); cost figures (heartbeats, term size); what the measurement does not cover (single frame class, refusal classes that never fired, the complexity-4 corpus left unquoted and why); the fixture and test; Related. *(deviation: altered — the two refused `timeout` families the report called theorems by inspection are machine-checked: their derivations landed in `Tests/BimodalToolsTest/ProofModeReachTest.lean`, amending the Phase 2 test in this phase; the other nine refused rows are marked not established)*
- [x] Correct the description's carried claim on the page: invalid rows do not all carry a countermodel.
- [x] State the current design only: no task numbers, no draft-history phrasing, no "unbiased reach" title.
- [x] Cite `data/` files as backticked paths only, never as markdown links: check C13 reports a link whose target exists only because it is gitignored as broken. Cite `Tests/` and `FormalSystem/` paths exactly as they exist on disk, since check C12 resolves each one.
- [x] Add a row for the page to `docs/development/README.md` beside the other `proof-mode-*` rows (re-read the file immediately before editing).
- [x] Run `bash scripts/check-module-invariants.sh` and read rows C12 and C13; run `bash scripts/readme-lint.sh BimodalTools Tests docs`; run `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4`. *(deviation: altered — the gate exits 1 on row C16 alone, a docBlame finding in a sibling task's `MetamorphicTest.lean`; C12 and C13 pass; recorded, not edited)*

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: prose

**Scope Hypothesis**: the pre-curation pool has 1,950 rows (516 valid all closed, 1,153 invalid all refused, 281 `timeout` with 268 closed and 13 refused) at md5 prefix `2cf1c21a4594`. Confirm against the harness summary and `evidence/validated-1950.tsv`; the page quotes what this phase measures, with the md5, and a divergence from the report is recorded rather than reconciled by hand.

**Tier Justification**: the phase edits two markdown files with no compile surface, so the covering checks are rows C12 and C13 of `bash scripts/check-module-invariants.sh` for every path and link the page cites and `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` for task-number references.

**Files to modify**:
- `docs/development/proof-mode-reach-benchmark.md` - new page
- `docs/development/README.md` - index row

**Verification**:
- Every figure on the page is traceable to a saved output under the task's `evidence/` directory from this phase's own runs.
- The reproduction command printed on the page, pasted verbatim into a shell at the repository root, reproduces the benchmark tables.
- `bash scripts/check-module-invariants.sh` exits 0, as it does at the starting commit; if it does not, rows C12 and C13 must pass and any other failing row is attributed either to a file this task touched (fix forward) or to a sibling's in-flight edit (record and report).
- `bash scripts/readme-lint.sh BimodalTools Tests docs` meets the baseline-relative criterion stated above; its exit status is expected to be 1 on the standing findings.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` reports no finding naming either touched file, and its exit status is checked.
- The headline paragraph contains the selection sentence; the string "unbiased" does not title any figure.

---

### Phase 4: Whole-task verification [COMPLETED]

**Goal**: all of the task's work is observed green together, at every library root and generated surface it touches.

**Tasks**:
- [x] Build every non-default root the task can affect, with warnings as failures: `bash .claude/scripts/lake-build-guard.sh build --timeout 3600 -- build BimodalTools BimodalToolsTest BimodalLib BimodalLibTest BimodalTest --wfail`. A bare `lake build` is not evidence for any of these.
- [x] Confirm the done-when from a clean elaboration: the reproduction command on `data/bmlogic-bench.jsonl` prints the page's tables and exits 0 with zero closed invalid rows.
- [x] Run `bash scripts/check-module-invariants.sh`, `bash scripts/typst-sync-check.sh --counts-only`, `bash scripts/readme-lint.sh BimodalTools Tests docs` and `bash scripts/check-copyright-headers.sh BimodalTools Tests`; compare each against the measured baseline above and attribute every finding to a touched file or to the baseline. *(deviation: altered — `check-module-invariants.sh` was run once, in Phase 3 after the last source edit, and not repeated: exit 1 on row C16 alone (docBlame in sibling task 1013's `MetamorphicTest.lean`), every other row PASS; `typst-sync-check.sh --counts-only` exit 0; `readme-lint.sh` at baseline 5/12/5/3 with no finding naming a touched file; `check-copyright-headers.sh` exit 0)*
- [x] Confirm no deliverable cites a task number or narrates draft history: read the diff of the page, both new Lean files' docstrings and the three READMEs.
- [x] Run the scoped touched-path check `bash .claude/scripts/verify-touched.sh --task-dir specs/1014_proof_mode_benchmark_reach_measurement` over the task's touched paths. The complete gate set is deferred to the orchestration close under `/orchestrate`; in a standalone run, run `bash .claude/scripts/verify-deploy.sh` directly instead. *(deviation: altered — `verify-touched.sh` ran over the 11 touched paths and exited 1: 83 suites passed, 6 agent-system self-tests failed on the deployed tree and on archived tasks' directories, none naming a touched file; the complete gate set is deferred to the batch close and was not run here)*
- [x] Fix forward any finding that names a file this task touched; record, and do not edit, a finding in a file outside the task's scope.

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Files to modify**:
- None planned. A fix-forward edit is confined to the files Phases 1 to 3 declare.

**Verification**:
- The five-root `--wfail` build exits 0.
- The reproduction command exits 0 and reports zero closed invalid rows.
- `bash .claude/scripts/verify-touched.sh` over the task's touched paths reports a passing verdict, and the complete gate set is explicitly deferred to the orchestration close (or `bash .claude/scripts/verify-deploy.sh` is run directly in a standalone run).
- `bash scripts/check-module-invariants.sh` and `bash scripts/typst-sync-check.sh --counts-only` each exit 0, as at the starting commit; `bash scripts/readme-lint.sh BimodalTools Tests docs` meets the baseline-relative criterion stated under the measured baselines; `bash scripts/check-copyright-headers.sh BimodalTools Tests` reports no finding naming either new Lean file (this gate was not measured at plan time, so capture its output at the phase's start before judging it).

## Lean Challenge Statements

This plan has no theorem deliverable: its Lean output is a command elaborator, its helpers and a test of pinned messages. The rationale is recorded under `## Decisions`.

<!-- lean-challenge-statements:none -->

## Testing & Validation

- [ ] `lake build BimodalTools --wfail` and `lake build BimodalToolsTest --wfail` exit 0 through the build guard.
- [ ] The reproduction one-liner prints the closure-rate tables for `data/bmlogic-bench.jsonl` and exits 0.
- [ ] No invalid row closes on either corpus measured; a relabelled row raises the hard failure in the committed negative test.
- [ ] The fixture test pins every row's outcome, arm or refusal class, and the summary, with heartbeats zeroed.
- [ ] `typst/generated/status.typ`, the `Tests/BimodalToolsTest/README.md` inventory block and the `BimodalTools/README.md` Contents table are current.
- [ ] The page's paths and links resolve, and it carries no task number and no draft-history phrasing.

## Artifacts & Outputs

- `BimodalTools/ProofModeReach.lean`
- `Tests/fixtures/proof-mode-reach-sample.jsonl`
- `Tests/BimodalToolsTest/ProofModeReachTest.lean`
- `docs/development/proof-mode-reach-benchmark.md`
- Edits to `BimodalTools.lean`, `BimodalTools/README.md`, `Tests/BimodalToolsTest.lean`, `Tests/BimodalToolsTest/README.md`, `Tests/fixtures/README.md`, `docs/development/README.md`, `typst/generated/status.typ`
- Measurement outputs under `specs/1014_proof_mode_benchmark_reach_measurement/evidence/`
- `specs/1014_proof_mode_benchmark_reach_measurement/summaries/01_benchmark-reach-measurement-summary.md`

## Rollback/Contingency

Every change is additive: four new files, and single-row or single-line additions to six existing ones plus a regenerated counts file. Each phase is one commit, so a phase is undone with `git revert` of that commit followed by `bash scripts/typst-sync-check.sh --fix` and `bash scripts/check-module-invariants.sh --emit-inventory` to bring the generated surfaces back in step. No destructive git operation on uncommitted work is called for; if one becomes necessary, follow the rollback rung of `.claude/context/contracts/recovery.md`.

If the harness cannot be made to build under `--wfail` inside the aggregator, the fallback is to keep `BimodalTools/ProofModeReach.lean` out of `BimodalTools.lean` and have the test import it directly; record that as a plan deviation. If a closed invalid row appears on the real dataset, stop after Phase 1: that is a soundness finding about the closer or the labels, and the page is not written until it is diagnosed.
