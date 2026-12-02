# Research Report: Task #1014

**Task**: 1014 - Measure proof-mode leaf-closer reach against the labelled benchmark
**Started**: 2026-12-02T22:33:50Z
**Completed**: 2026-12-02T22:44:41Z
**Effort**: 6h implementation (unchanged from the task record; the harness core is already prototyped)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `FormalSystem/Automation/ProofMode/Close.lean`, `Meta.lean`, `FormalSystem/Metalogic/Decidability/DecisionProcedure.lean`, `FormalSystem/ProofSystem/Axioms.lean`, `BimodalTools/JsonParse.lean`, `BimodalTools/DatasetGenerator.lean`, `BimodalTools/BenchmarkOracleMain.lean`, `BimodalLib/Diagnostics/`, `scripts/curate_benchmark.py`, `scripts/proof-mode-adequacy-sweep.sh`, `lakefile.toml`
- Docs: `docs/user-guide/proof-mode/closing.md`, `docs/development/proof-mode-adequacy-temporal.md`, `records/proof-mode.md` (M14a), `Tests/fixtures/README.md`
- Data (gitignored, read in this session): `data/bmlogic-bench.jsonl`, `data/bmlogic-bench-validated.jsonl`, `data/bmlogic-c4.jsonl`, their `_metadata.json` sidecars
- Compiled probes: four `lake env lean` elaborations of a prototype harness, each through `.claude/scripts/lake-build-guard.sh`
**Artifacts**:
- `specs/1014_proof_mode_benchmark_reach_measurement/reports/01_benchmark-reach-measurement.md` (this report)
- `specs/1014_proof_mode_benchmark_reach_measurement/evidence/ReachProbe.lean` (the prototype harness that produced every figure below)
- `specs/1014_proof_mode_benchmark_reach_measurement/evidence/bench-777.tsv`, `validated-1950.tsv`, `c4-3087.tsv` (per-row probe output)
- `specs/1014_proof_mode_benchmark_reach_measurement/evidence/sample-seed1014.jsonl` (a 33-row candidate fixture)
**Standards**: report-format.md, subagent-return.md
**Landing Target**: document — `docs/development/proof-mode-reach-benchmark.md` (linked from `docs/development/README.md`), with the library module `BimodalTools/ProofModeReach.lean`, the fixture `Tests/fixtures/proof-mode-reach-sample.jsonl` and the test `Tests/BimodalToolsTest/ProofModeReachTest.lean`

## Executive Summary

- **The measurement the task asks for has been taken, by prototype.** On `data/bmlogic-bench.jsonl`, `lclose` closes **369 of 369** valid rows (297 on the propositional arm, 72 on the compositional-builder arm), every closed term passes a kernel check, and **408 of 408** invalid rows are refused, all with the "neither arm applies" message. One elaboration takes about 15 seconds wall clock and its heartbeat figures were byte-identical across two runs.
- **That 100% is not an unbiased reach figure, and the page must not present it as one.** A benchmark row is labelled `valid` only when the dataset oracle extracted a derivation, the oracle's first two fast paths are `tryAxiomProof` and `buildCompositionalProof` — the builder arm's own engine — and every row the oracle could not extract a proof for is labelled `timeout` and removed by `scripts/curate_benchmark.py`'s `filter_timeouts`. The corpus was filtered by a superset of the closer.
- **Two neighbouring corpora show the real shape of reach.** On the 1,950-row pre-curation pool (`data/bmlogic-bench-validated.jsonl`), `lclose` closes 268 of the 281 rows the oracle labelled `timeout` and refuses 13, among them `□□⊥ → ⊥` and `□p → ¬□¬□p`, which are TM theorems by inspection. On the exhaustive complexity-4 enumeration (`data/bmlogic-c4.jsonl`, 3,087 rows) it closes 17 of the 29 rows labelled `valid` and refuses 12.
- **Every row of all three corpora is at `frame_class: "Base"`.** "At its row's frame class" is therefore a single class in practice; the harness should still read the field and refuse an unknown tag, but no frame-class column can be reported.
- **There is one closer, not several.** `lclose` is the only closing tactic in `FormalSystem/Automation/ProofMode/`; the "decision-procedure closers" of milestone M14a landed as `lclose`'s second arm. The harness should report the arm, read off the built term, as the per-row closer column.
- **Recommended approach**: an elaboration-time command in `BimodalTools/ProofModeReach.lean` that takes the JSONL contents as a string, runs `lclose` per row in `TermElabM`, kernel-checks each closed term, and hard-fails on a closed invalid row; the page reports the benchmark table with the selection caveat stated beside it, plus the pre-curation `timeout` stratum as the honest denominator.

## Context & Scope

The task asks for a reach figure for the proof mode's leaf closers measured on a corpus not selected for the mode, a per-row record (closed or refused, refusal class, heartbeats, built term size), a closure-rate table by fragment, modal depth and temporal depth, a hard failure on any closed invalid row, a committed seeded fixture, and a one-command reproduction.

Research covered: the benchmark's schema and provenance; the closer's entry points and refusal messages; whether a tactic can be run on run-time data at all and how; the measurement itself; the fixture and test mechanism; and the surrounding conventions (fixtures, aggregators, diagnostics measures).

Constraints that bind the implementation:
- `/data` is gitignored, so no library module may contain an invocation that reads it; `lake build BimodalTools` must stay green on a fresh clone.
- `BimodalTools` may import `FormalSystem` and `BimodalLib`; the converse edges are forbidden (`lakefile.toml` header).
- `Tests/BimodalToolsTest.lean`'s environment already holds one root-namespace `main`; the new module must declare none.
- `lake build` alone verifies none of this: `defaultTargets = ["FormalSystem"]`, so the gate is `lake build BimodalTools BimodalToolsTest`.

The description's two carried claims were re-derived: the benchmark has 777 rows (measured: 369 valid, 408 invalid), and `docs/development/proof-mode-adequacy-temporal.md` does carry the section "The measured absence of tableau-admitted temporal entries" (line 450). One carried claim is **false as worded**: "valid rows with proof traces and invalid rows with countermodels" — all 369 valid rows have a `proof_trace`, but 19 of the 408 invalid rows have `countermodel: null` (15 `anchor-invalid`, 4 `sampled-invalid`). The harness must not require a countermodel.

## Findings

### Codebase Patterns

**The closer.** `lclose` (`FormalSystem/Automation/ProofMode/Close.lean`) discharges the object context into an implication chain and tries two arms in a fixed order: a kernel-decided propositional skeleton through `tautologyDerivableFc'`, then `buildCompositionalProof` at fuel 60 on a ground image, lifted from `FrameClass.Base` by `FrameClass.base_le`. It has exactly three refusal messages: the TM-only refusal, the 16-leaf ceiling, and "its propositional skeleton is not a tautology". `grep` for closing tactics under `FormalSystem/Automation/ProofMode/` returns `lclose` alone. `docs/user-guide/proof-mode/closing.md`'s table states that no other derivation-returning procedure is term-reachable, so there is no third closer to run.

**The benchmark schema.** 20 fields per row. The ones the harness needs: `id`, `label` (`valid`/`invalid`), `frame_class` (always `"Base"`), `formula_ast` (tags `atom`, `bot`, `imp`, `box`, `untl`, `snce`; atoms `p`, `q`, `r` only), and `metrics.modalDepth` (0–2) / `metrics.temporalDepth` (0–3). `scripts/sync_dataset_artifacts.py`'s split definitions give the fragment partition: propositional-only (both depths 0), modal-only, temporal-only, bimodal.

**An existing formula reader.** `BimodalTools.JsonParse.pFormula` parses `formula_ast` into `Formula`, with the `untl`/`snce` argument order already right (`Formula.untl guard event`). The prototype reuses it by parsing the row with `Lean.Json.parse` and handing `formula_ast`'s compressed text to `pFormula`.

**Measures already defined.** `BimodalLib/Diagnostics/Emit.lean` takes `term_size` as `Lean.Expr.sizeWithoutSharing` and heartbeats as an `IO.getNumHeartbeats` delta divided by 1000, and carries a `diagnostics.zeroTimings` option so a record is byte-stable. The reach harness should use the same two measures and the same zeroing idea, so its figures are comparable with the adequacy sweep's.

**Fixtures.** `Tests/fixtures/README.md` states the convention: a committed data file "that a test reads with `include_str`", with a row in that README's Contents table. Both existing consumers (`LeafExportTest.lean`, `SentenceCodecTest.lean`) use `include_str "../fixtures/<file>"`.

**How valid labels are made** (the provenance finding). `DecisionProcedure.decide` returns `.valid` only with a `⊢ φ` witness, trying in order `tryAxiomProof`, `buildCompositionalProof φ 10`, `boundedSearchWithProof`, then tableau plus `extractProof`. `BimodalTools/DatasetGenerator.lean` maps both `.fuelExhausted` and `.extractionFailed` to label `timeout`, and `scripts/curate_benchmark.py` drops every `timeout` row before sampling. So "valid" in the benchmark means "the repository's proof extractor succeeded", not "valid".

### Measured results

All figures below were produced in this session by `evidence/ReachProbe.lean`, run as `lake env lean` through the build guard, at commit `b24c2de3` with `Close.lean` last changed at `19245013`. Dataset md5 prefixes: bench `06e16ef41c71`, validated `2cf1c21a4594`, c4 `f0b9dcfe79a3`.

**`data/bmlogic-bench.jsonl`, 777 rows.**

| Fragment | Valid | Closed | Propositional arm | Builder arm | Invalid | Refused |
|---|--:|--:|--:|--:|--:|--:|
| propositional-only | 41 | 41 | 41 | 0 | 32 | 32 |
| modal-only | 89 | 89 | 73 | 16 | 60 | 60 |
| temporal-only | 172 | 172 | 120 | 52 | 206 | 206 |
| bimodal | 67 | 67 | 63 | 4 | 110 | 110 |
| **all** | **369** | **369** | **297** | **72** | **408** | **408** |

| Modal depth | Valid | Closed (prop / builder) | Invalid refused |
|---|--:|---|--:|
| 0 | 213 | 213 (161 / 52) | 238 |
| 1 | 122 | 122 (113 / 9) | 134 |
| 2 | 34 | 34 (23 / 11) | 36 |

| Temporal depth | Valid | Closed (prop / builder) | Invalid refused |
|---|--:|---|--:|
| 0 | 130 | 130 (114 / 16) | 92 |
| 1 | 178 | 178 (152 / 26) | 191 |
| 2 | 61 | 61 (31 / 30) | 121 |
| 3 | 0 | — | 4 |

- Every one of the 369 closed terms was added to the environment as a definition under `withoutModifyingEnv` and accepted by the kernel.
- All 408 refusals carry the third message (neither arm applies). The leaf ceiling and the TM-only refusal never fire on this corpus.
- By benchmark category: `sampled-valid` 288 propositional / 25 builder; `anchor-valid` 9 propositional / 47 builder. The builder arm's share is mostly the axiom-instance anchors.
- Cost: heartbeats (thousands) median 28, maximum 485 on valid rows; median 23.5, maximum 352 on invalid rows. Term size (`sizeWithoutSharing`) 101–641 on the propositional arm (median 205) and 155–3,077 on the builder arm (median 1,125). Per-row wall time median 3 ms, maximum 54 ms; the whole file elaborates in about 15 s including imports.
- Two consecutive runs agreed on every column including heartbeats (777 of 777 rows identical).

**`data/bmlogic-bench-validated.jsonl`, 1,950 rows (the pre-curation pool).**

| Oracle label | Rows | Closed | Refused |
|---|--:|--:|--:|
| valid | 516 | 516 (410 prop / 106 builder) | 0 |
| invalid | 1,153 | 0 | 1,153 |
| timeout | 281 | 268 (10 prop / 258 builder) | 13 |

- The 268 closed `timeout` rows are kernel-checked derivations of formulas the stored labels say were undecided, for example `□(□⊥ → ⊥)`, `□(□p → p)`, `□(p → (q → p))`. Either the stored labels predate the builder's present strength or the oracle's fuel-10 fast path misses what `lclose`'s fuel 60 reaches; this was not investigated further.
- The 13 refused `timeout` rows: `p → □p` (three atom variants), `□□⊥ → ⊥`, `U(⊤,⊥) → ⊥`, `□(□(p → ⊥) → ⊥) → p` (three), `□p → (□(□p → ⊥) → ⊥)` (three), `(□p → □q) → □(p → q)` (two). Of these, `□□⊥ → ⊥` (two applications of modal T) and `□p → ¬□¬□p` (the contrapositive of modal T at `¬□p`) are TM theorems by inspection — not machine-checked in this session — so they are valid formulas of complexity 5 and 10 that the closer refuses.

**`data/bmlogic-c4.jsonl`, 3,087 rows (exhaustive enumeration at complexity 4).**

| Oracle label / method | Rows | Closed | Refused |
|---|--:|--:|--:|
| valid | 29 | 17 (10 prop / 7 builder) | 12 |
| invalid | 2,931 | 0 | 2,931 |
| timeout, `adaptive_extraction_failed` | 10 | 4 | 6 |
| timeout, `adaptive_timeout` / `wallclock_timeout` | 117 | 0 | 117 |

- The 12 refused valid rows are all temporal: `¬F⊥`, `F⊥ → p`, `¬P⊥`, `P⊥ → p`, `¬¬F⊤`, `¬¬P⊤`, `¬X⊥`, `X⊥ → p`, `¬Y⊥`, `Y⊥ → p`, and `Gp → p`, `Hp → p`.
- **Caveat on this corpus's labels.** 28 of its 29 valid rows are labelled by a structural prefilter and carry no proof trace. Two of them, `Gp → p` and `Hp → p` (method `structural_subsumption_gt` / `_ht`), look wrong for a strict future operator; whether they are was not checked. The "17 of 29" figure is therefore indicative only and should not be quoted on the page without re-deriving the labels.

### What the three corpora say together

- On the curated benchmark the closer is at ceiling by construction; the figure measures agreement between `lclose` and the dataset oracle on the rows the oracle could prove, which is a useful **regression pin** and a real **soundness check** (2,931 + 1,153 + 408 labelled-invalid rows across the three files, none closed), but not reach.
- Reach has a visible edge just outside the curated set: valid formulas that need a temporal necessitation or a chained modal step are refused at complexity 4–10.
- The honest denominator for "valid" is one the closer did not help select. Candidates already on disk: the pre-curation pool's `timeout` stratum, and an enumeration corpus's `adaptive_extraction_failed` rows, which are tableau-closed (so valid on the tableau's verdict) with no extracted proof.

### Harness mechanics, as measured

- **A tactic can be run on run-time data at elaboration time.** Build the formula as an `Expr` from the parsed `Formula`, form `DerivationTree FrameClass.Base [] φ`, create a fresh metavariable, and run `lclose` with `Lean.Elab.Tactic.run`. `requireJudgment` recognises the goal as built.
- **Pitfall, measured.** The propositional arm's `PropDecide.mkIsTautProof` elaborates `by decide` as a postponed synthetic metavariable. Without `Term.synthesizeSyntheticMVars (postpone := .no)` run **inside** the `Tactic.run` block, the 297 propositional-arm rows come back with unassigned metavariables (the kernel reports "declaration has metavariables"). Calling `synthesizeSyntheticMVarsNoPostponing` or `withSynthesize` outside the block does not fix it, because `Tactic.run` saves and restores the synthetic-metavariable list.
- **Per-row isolation.** `withCurrHeartbeats` gives each row its own budget and `tryCatchRuntimeEx` catches a heartbeat or recursion-depth abort as a refusal class of its own; neither fired on any of the 5,814 rows probed.
- **Arm detection.** The built term contains the constant `buildCompositionalProof` on the builder arm and `tautologyDerivableFc'` on the propositional arm; `Expr.find?` separates them with no change to `Close.lean`.
- **Kernel check.** `addDecl` of an opaque definition inside `withoutModifyingEnv`, after `instantiateMVars`. This is what makes "no invalid row closes" a statement about checked derivations and not about metavariable assignments.
- **Fixture by `include_str`.** `include_str "…"` elaborates to a string literal `Expr`, so a command of the shape `#cmd <term>` can elaborate its argument at type `String` and match `.lit (.strVal s)` with no `unsafe` evaluation. Measured on a 44 KB, 33-row sample.
- **One-command reproduction without a committed driver file.** `printf 'import …\n#eval …\n' | lake env lean --stdin` works on this toolchain (measured with a `BimodalTools` import), so the reproduction can be a single shell line.
- **Lake does not set a working directory for `lean`** (`Lake/Build/Actions.lean` contains no `cwd`), so a path-reading command resolves relative paths against wherever `lake` was invoked. That is acceptable for the manual reproduction, which is run from the repository root, and is a reason the committed test should use `include_str` instead.

### External Resources

- No Mathlib declarations are needed. The Lean core API used: `Lean.Elab.Tactic.run`, `Lean.Elab.Term.synthesizeSyntheticMVars`, `Lean.Meta.withCurrHeartbeats`, `tryCatchRuntimeEx`, `Lean.addDecl`, `Lean.Elab.Command.withoutModifyingEnv`, `Lean.Expr.sizeWithoutSharing`, `IO.getNumHeartbeats`, `Lean.Json.parse`. All compile on Lean v4.33.0-rc1 in the prototype.
- lean-lsp search tools were not needed; evidence is compiled probes throughout.

### Recommendations

1. **Land `BimodalTools/ProofModeReach.lean` as an elaboration-time command module with the prototype's core**: `Formula → Expr`, a `TermElabM` row runner (fresh goal at the row's frame class, `lclose` inside `Tactic.run` with `synthesizeSyntheticMVars (postpone := .no)`, `withCurrHeartbeats`, `tryCatchRuntimeEx`, kernel check, arm detection), a refusal classifier keyed on the three `lclose` messages plus `heartbeat_timeout`, `rec_depth`, `kernel_rejected` and `other`, one JSON record per row, and a closing summary table. Two commands: one taking a string term (for `include_str`), one taking a path (for the dataset). The module declares no `main` and contains no invocation that reads `data/`. [VERIFIED: PASS — `lake env lean evidence/ReachProbe.lean` through the build guard, exit 0, 777 rows, 369 closed and kernel-accepted, 408 refused; the module under its final name and `lake build BimodalTools` were not run]
2. **Make a closed invalid row a thrown error, not a logged line**, and make an unparseable row or an unknown `frame_class` tag a thrown error too, so a schema drift cannot pass as "0 invalid rows closed". The summary should print the invalid-row count it actually checked. [VERIFIED: PASS — a fixture row relabelled `invalid` (`bmlogic-bench-00071`) was reported `invalid / closed / builder / kernel ok` by the probe, confirming the condition is detectable; the throw itself is not in the prototype]
3. **Commit `Tests/fixtures/proof-mode-reach-sample.jsonl` as a stratified seeded sample of verbatim benchmark rows**: up to 3 rows per (fragment, label, arm) stratum, Python `random.Random(1014)`, sorted by id — 33 rows, 44 KB, 12 invalid, 12 propositional-arm, 9 builder-arm. Record the sampling recipe in `Tests/fixtures/README.md` so the file can be regenerated. Verbatim rows keep the test on the same reader path as the dataset. [VERIFIED: PASS — the 33-row sample at `evidence/sample-seed1014.jsonl` elaborated with 12 refused, 12 closed propositional, 9 closed builder, all kernel-accepted; `lake build BimodalToolsTest` not run because the test file does not exist yet]
4. **Write `Tests/BimodalToolsTest/ProofModeReachTest.lean` to read the fixture with `include_str` and pin per-row outcome, arm and refusal class under `#guard_msgs`, with timings zeroed**, plus one negative test that a relabelled-invalid row raises the hard failure. Add the import to `Tests/BimodalToolsTest.lean`. Verify with `lake build BimodalToolsTest`, not the per-module target, because of the aggregator's root-`main` constraint. [VERIFIED: PASS — `include_str` reduced to a string literal and was matched by a command elaborator in `lake env lean`; the `#guard_msgs` pins themselves are not prototyped]
5. **On the page, report the benchmark table as agreement with the dataset oracle and state the selection mechanism beside it**; do not title any figure "unbiased reach". Add the pre-curation `timeout` stratum (281 rows: 268 closed, 13 refused) as the reach-relevant figure, and list the refused rows that are theorems by inspection as the closer's measured edge. [No compiled gate applicable]
6. **Report the arm as the closer column**, since there is one closer with two arms, and say so on the page in place of "the decision-procedure closers". [No compiled gate applicable]
7. **Give the one-command reproduction as a `lake env lean --stdin` line run from the repository root**, with the dataset's md5 and the surface commit recorded on the page in the manner of `proof-mode-adequacy-temporal.md`'s Provenance section. If the planner prefers a `scripts/` wrapper modelled on `proof-mode-adequacy-sweep.sh` (staleness pin, guard routing), that is a file outside the declared `file_scope`. [VERIFIED: PASS — `printf 'import BimodalTools.JsonParse\n#eval (1+1 : Nat)\n' | lake env lean --stdin` printed `2`; the final command line is not yet writable because the module does not exist]
8. **Do not quote the complexity-4 "17 of 29" figure on the page** until its prefilter labels are re-derived. [CORPUS-UNVERIFIED: `data/bmlogic-c4.jsonl` valid labels / validity of `Gp → p` and `Hp → p` at `Base` not checked]
9. **Extend the declared scope** by the files the conventions require: `BimodalTools.lean` (aggregator import), `BimodalTools/README.md` (module inventory, checked by `scripts/readme-lint.sh`), `Tests/BimodalToolsTest.lean` (aggregator import) and `Tests/BimodalToolsTest/README.md`. [No compiled gate applicable]

## Decisions

- **Elaboration-time command, not a compiled executable.** A `lean_exe` could only call `PropForm.isTaut` and `buildCompositionalProof` directly, which measures a model of the closer under compiled evaluation and not the tactic the mode ships; heartbeats and built term size would not exist. The command form runs `lclose` itself.
- **The benchmark stays the primary corpus, as the task specifies, with the caveat stated.** Replacing it would abandon the task's deliverable; presenting its 100% without the selection mechanism would misreport. The pre-curation `timeout` stratum is added as a second table, not as a replacement.
- **No user decision is raised.** The corpus question is settled by the provenance evidence, and the added table is reversible page content.
- **Kernel-check every closed row.** At a measured 15 s for the whole file there is no cost reason to skip it.
- **Reuse `JsonParse.pFormula`** over writing a second formula reader.
- **Heartbeats are reported but zeroed in the committed test**, following `diagnostics.zeroTimings`; they were stable across two runs on one machine, which is not evidence of stability across machines.

## Risks & Mitigations

- **The page's headline reads as a triumph.** 369 of 369 invites quoting. Mitigation: recommendation 5; put the selection sentence in the same paragraph as the figure.
- **Dataset drift.** `/data` is regenerated by the pipeline, and a stored memory already records the metadata's contamination block as stale. Mitigation: record the dataset md5 and row counts on the page, and have the summary print both so a reader can tell a re-measurement from a reproduction.
- **Fixture staleness is invisible to Lake.** Lake hashes the `.lean` file and its imports, not an `include_str` target, so editing the fixture alone does not rebuild the test. Mitigation: note it in `Tests/fixtures/README.md`; the existing two fixtures share the property.
- **Import weight.** `BimodalTools/ProofModeReach.lean` imports `FormalSystem.Automation.ProofMode`, a new edge for the tooling library (sanctioned direction). Adding it to the `BimodalTools.lean` aggregator lengthens `lake build BimodalTools`. Mitigation: measure the build once at implementation; all needed `.olean` files already exist.
- **The 16-leaf ceiling and the heartbeat budget never fired**, so their refusal classes are untested by any benchmark row. Mitigation: pin each class with a hand-written row in the test file, outside the seeded fixture.
- **Concurrent siblings** (tasks 1013, 1021) touch `Tests/BimodalTest/Automation/ProofMode/` and `docs/development/TESTING_STANDARDS.md`, `PROPERTY_TESTING_GUIDE.md`, `Tests/README.md`; none overlaps this task's files. `docs/development/README.md` is not in either sibling's scope.
- **Deliverable-file rules.** The page, module docstrings and READMEs must cite no task number and narrate no draft history; the seed value should be described as a seed only.

## Tactic Survey Results

Only the proof mode's own closer is in scope; general-purpose tactics do not apply to a `DerivationTree` goal.

| Goal | Tactic | Result | Premises/Config |
|------|--------|--------|-----------------|
| 369 benchmark valid rows, `⊢ φ` at `Base` | `lclose` | success (297 propositional arm, 72 builder arm) | default options, kernel-checked |
| 408 benchmark invalid rows | `lclose` | fail, "neither arm applies" on all | default options |
| 281 pre-curation `timeout` rows | `lclose` | 268 success, 13 fail | default options |
| `□□⊥ → ⊥` | `lclose` | fail | theorem by inspection; outside the builder's strategy union |
| `□p → (□(□p → ⊥) → ⊥)` | `lclose` | fail | theorem by inspection |

## Context Extension Recommendations

- **Topic**: running a tactic on run-time data from a command elaborator.
- **Gap**: nothing under `.claude/context/project/lean4/` records that `Tactic.run` saves and restores synthetic metavariables, so a postponed `by decide` inside the tactic's term must be synthesized inside the block.
- **Recommendation**: a short pattern note beside `patterns/dependency-tracing.md`.

## Appendix

- Probe invocation, for each corpus: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 --no-share -- env lean <probe>.lean`, with the probe's last line naming the corpus path.
- TSV columns in `evidence/*.tsv`: id, label, outcome, arm or refusal class, heartbeats (thousands), term size, kernel verdict, wall ms.
- Sampling recipe for `evidence/sample-seed1014.jsonl`: group rows by (fragment, label, arm); for each group in sorted key order draw `min(3, n)` rows with `random.Random(1014).sample`; sort the union by `id`.
- No lean-lsp search queries were issued.
