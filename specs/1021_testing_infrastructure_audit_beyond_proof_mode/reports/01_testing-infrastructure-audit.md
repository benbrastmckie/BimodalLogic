# Research Report: Task #1021

**Task**: 1021 - Testing infrastructure audit beyond the proof mode
**Started**: 2026-12-02T22:33:53Z
**Completed**: 2026-12-02T22:45:00Z
**Effort**: 5h (implementation estimate; unchanged)
**Dependencies**: None
**Sources/Inputs**: - `lakefile.toml`, `.github/workflows/ci.yml`, `Tests/**`, `scripts/*.sh` headers, `scripts/verify-all.sh`, `docs/development/{TESTING_STANDARDS,PROPERTY_TESTING_GUIDE,CI_CD_PROCESS}.md`, `Tests/**/README.md`; seven build-free gates executed locally. No web sources.
**Artifacts**: - specs/1021_testing_infrastructure_audit_beyond_proof_mode/reports/01_testing-infrastructure-audit.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The description's size figures hold (128 `.lean` files, 38,380 lines under `Tests/`; 12 reported
  CI gates). Its "six test libraries" does not: `lakefile.toml` declares six `lean_lib` targets, of
  which **three** are test libraries (`BimodalTest`, `BimodalToolsTest`, `BimodalLibTest`). The
  audit table should carry three library rows, with `BimodalTest` split by subdirectory because its
  areas differ sharply in what a pass certifies.
- The strongest failures of the five rules are in `BimodalTest`: **72 print-only `#eval` blocks**
  (64 in `Automation/`, 4 in `ProofSystem/`, 4 in `BimodalToolsTest`) compute a pass/fail tally,
  print it, and never throw, so a failing row leaves the build green; **45 `example : True`** tests
  in `Integration/` conclude a vacuous goal; **72 "quarantined" mentions across 10 files** record
  known failures as commented-out code rather than as pinned expectations.
- The three property-test files do not test what their names say. `SemanticPropertyTest.lean`'s
  six properties are all `Int` arithmetic/order facts; `DerivationPropertyTest.lean`'s five are
  all `List` subset/membership facts. Only `FormulaPropertyTest.lean` (16 properties) exercises
  project definitions. No property test sets `randomSeed`, so runs are not reproducible. The
  Formula generator is used nowhere outside these three files.
- CI gates: of the 12, three are bidirectional (equality) checks, the rest gate one direction and
  only *report* stale baseline rows as "prune them". Only `check-module-invariants.sh` carries
  in-script self-tests, and only for 11 of its ~41 checks. Two gates have a measured scope hole:
  `readme-lint.sh` is invoked without `Tests` (a local run over `Tests` fails), and
  `check-paper-definitions.sh` always takes the neutral-skip path in CI while exiting 1 locally.
- All three landing documents are materially stale (non-existent files and commands, an invented
  CI workflow, unmeasurable coverage percentages). The revision is a rewrite of
  `TESTING_STANDARDS.md` sections 1, 2, 4, 5 and 7, not an addendum.
- Recommended approach: rewrite the standard around the five rules with the in-repo exemplars
  listed under Findings, insert the audit table below, and render the 11-record proposal packet.

## Context & Scope

Audited: the three Lean test libraries, `Tests/fixtures/`, the lean-action build/test/lint stage,
the five compile-only CI steps, and the 12 steps counted by `ci.yml`'s `Report results` step,
against six questions (what a pass certifies; negative control; input provenance; ratchet vs
allowlist; output-pinning vs elaboration-only; CI cost). Out of scope: the proof-mode stack
(`Tests/BimodalTest/Automation/ProofMode/`, `check-proof-mode-error-coverage.sh` internals,
`proof-mode-adequacy-sweep.sh`), which sibling records own; it appears below only as a source of
exemplars.

Evidence tiers used in this report:

- **Measured**: counted by a script over the live tree, or a gate executed in this dispatch.
- **Read**: taken from a script's header comment or a doc, not executed.
- `check-evidence-probes.sh`, `check-module-invariants.sh`, `library-index.sh`, `mk_all --check`,
  `lint-style`, and every `lake build` were **not executed** here; their pass/fail status and
  costs are Read, not Measured.

## Findings

### Premise corrections

| Description claim | Live result | How derived |
|---|---|---|
| 128 files, about 38,000 lines | 128 files, 38,380 lines | `find Tests -name '*.lean'` + `wc -l` |
| "six test libraries" | 3 test libraries (6 `lean_lib` in total) | `lakefile.toml` `[[lean_lib]]` tables |
| `lake test` passes when `BimodalTest` compiles | Confirmed: `testDriver = "BimodalTest"` is a library, not an executable | `lakefile.toml` |
| property tests for syntax, semantics, derivations only | Confirmed by location; by content only the syntax file tests project definitions | `grep 'Testable.check'` |
| twelve bash gates | 12 reported steps; 9 are bash scripts, 2 are `lake exe` (`mk_all`, `lint-style`), 1 is `library-index.sh` driving a Lean command | `ci.yml` `expected=12` |
| BimodalTools carries its own dataset validators | `BimodalTools/DatasetValidatorMain.lean` and `scripts/validate_*.py` exist; **none is invoked by any workflow** (0 matches in `.github/workflows/`) | `grep` over workflows |

Every test module is reached from its library root (95/95, 17/17, 16/16 including roots), so no
test file is silently uncompiled. Pattern: transitive walk of `import` lines from each root;
cross-check: per-library `find` count. This closes the "uncompiled test" question for all three
libraries.

### Assertion census (Measured)

Counts by regex over `Tests/**/*.lean` (line-anchored `#guard`, `#guard_msgs`, `example`,
`#print axioms`, `fail_if_success`, `Testable.check`). They are occurrence counts, including a
small number inside comments. [COVERAGE-UNVERIFIED: single regex pass per construct / no second
differently-shaped pattern was run, and commented-out occurrences were not subtracted]

| Area | Files | `#guard` | `#guard_msgs` | `example` | `#print axioms` | `fail_if_success` | property checks |
|---|---:|---:|---:|---:|---:|---:|---:|
| BimodalTest/Automation | 28 | 46 | 230 | 850 | 47 | 27 | 0 |
| BimodalTest/Metalogic | 22 | 90 | 821 | 30 | 559 | 0 | 0 |
| BimodalTest/Syntax | 8 | 55 | 16 | 346 | 4 | 0 | 16 |
| BimodalTest/Semantics | 17 | 3 | 77 | 235 | 84 | 0 | 6 |
| BimodalTest/Integration | 7 | 0 | 0 | 134 | 0 | 0 | 0 |
| BimodalTest/Theorems | 4 | 0 | 0 | 119 | 0 | 0 | 0 |
| BimodalTest/ProofSystem | 4 | 0 | 0 | 75 | 0 | 0 | 5 |
| BimodalTest/ForMathlib | 1 | 0 | 0 | 8 | 0 | 0 | 0 |
| BimodalToolsTest | 16 | 299 | 14 | 41 | 3 | 0 | 0 |
| BimodalLibTest | 15 | 34 | 51 | 85 | 6 | 2 | 0 |

`#eval` blocks not under `#guard_msgs` and not property checks: 145, of which 73 contain a
`throw`/`IO.userError` in the block body (assertion by exception; almost all in
`BimodalToolsTest`) and **72 are print-only**: `ProofSearchTest.lean` 38, `EdgeCaseTest.lean` 10,
`ProofSearchBenchmark.lean` 10, `NormalizationTest.lean` 6, `DerivationBenchmark.lean` 4, and one
each in `EnumeratorCountsTest`, `FormulaMutatorTest`, `ProofFirstTests`, `LeanSourceEmitTest`.
The classifier is a heuristic (block = lines up to the first blank line; "throws" = the words
`throw`, `assert!`, `panic` or `IO.userError` appear), so the 72 is an upper-bound candidate list
to be confirmed per block. [COVERAGE-UNVERIFIED: one heuristic block classifier / blocks containing
interior blank lines are truncated and may be misfiled as print-only]

Concrete instance, read in full: `Tests/BimodalTest/Automation/ProofSearchTest.lean` line 58
builds a list of non-axioms, increments `failed` when the search wrongly succeeds, prints
`✗ ... should be rejected` and `Negative tests: {passed} passed, {failed} failed`, and returns.
Nothing reads `failed`. `Tests/BimodalToolsTest/EnumeratorCountsTest.lean` line 46 states its
expected result only in the docstring above it ("valid=0, invalid=50, timeout=0").

Vacuous conclusions: 53 `example : True` (45 in `Integration/`: `BimodalIntegrationTest` 15,
`TemporalIntegrationTest` 15, `ComplexDerivationTest` 10, `AutomationProofSystemTest` 4,
`ProofSystemSemanticsTest` 4, `EndToEndTest` 1 -- that per-file list is a plain `grep -c` and
sums to 49, against 45 from the line-anchored count that skips block comments; the four-line
difference was not traced, so read the figure as 45-49). These bodies bind terms with `let` and close `True`; they certify
that the bound terms elaborate, not that the derivation named in the docstring exists.

### Property tests (Measured)

| File | Properties | Subject actually tested |
|---|---:|---|
| `Syntax/FormulaPropertyTest.lean` | 16 | `Formula.complexity`, `reflectTime`, definitional unfoldings of `diamond`/`neg`/`and`/`or`, constructor injectivity |
| `ProofSystem/DerivationPropertyTest.lean` | 5 | `[] ⊆ Γ`, `Γ ⊆ Γ`, subset transitivity, append/cons membership -- `List` facts over `Context` |
| `Semantics/SemanticPropertyTest.lean` | 6 | `x + 0 = x`, associativity, commutativity, `<` transitivity/irreflexivity/trichotomy on `Int` |

- Several syntax properties are definitional (`φ.neg = φ.imp ⊥`, `φ.diamond = φ.neg.box.neg`):
  true by `rfl` for every input, so sampling adds nothing over one `example ... := rfl`.
- `Testable.check` does fail the build on a counterexample (it `throwError`s; read in
  `.lake/packages/plausible/Plausible/Testable.lean`), so these are real gates on what they state.
- `randomSeed` is set in no `.lean` file (one occurrence, in `Property/README.md`). A CI failure
  would not be reproducible from the log alone.
- 38 "Quarantined" comment blocks in these three files are the disabled `Testable` instance
  checks; they are inert.
- No property test has a negative control (a deliberately false property expected to produce a
  counterexample), so nothing shows the generator reaches the constructors a property depends on.
- Generated inputs are unused where an input space plainly exists: the tableau/decision procedure
  (`Metalogic/Decidability/`), the proof search (`Automation/ProofSearchTest`), the wire and
  sentence codecs (`BimodalToolsTest/CanonicalWireTest`, `SentenceCodecTest` round trips), and
  soundness of concrete derivations.

### Audit table: test libraries

Cost: `BimodalTest` is compiled inside the lean-action stage (CI_CD_PROCESS.md gives 7-10 minutes
for build+test+lint together; no per-library figure exists). The other two libraries are separate
`lake build ... --wfail` steps with no recorded time.
[CARRIED-UNVERIFIED: docs/development/CI_CD_PROCESS.md "Typical CI runtime"]

| Library / area | A pass certifies | A pass cannot certify | Negative control | Inputs | Output-pinned? |
|---|---|---|---|---|---|
| BimodalTest/Syntax | Pinned values of formula functions; parser/notation round trips (`guard_expr`-style: 90) | Anything about inputs outside the hand rows and the 16 sampled properties | None for the property tests | Hand-chosen + sampled (16) | Yes (`#guard`, `rfl`) |
| BimodalTest/ProofSystem | Named axioms and rules type-check at chosen instances | That any non-theorem is underivable; 4 benchmark `#eval`s assert nothing | None | Hand-chosen; 5 sampled `List` facts | Mostly elaboration-only |
| BimodalTest/Semantics | Axiom profiles of named theorems (84 `#print axioms` pins); chosen truth evaluations | The "semantic properties" file tests `Int`, not the semantics | None | Hand-chosen | Mixed: axiom pins yes, 235 examples elaboration-only |
| BimodalTest/Metalogic | Axiom profile of each pinned theorem (559 pins); tableau verdict tables incl. `[DEFECT]` rows (10 lines mention `DEFECT`); decision outputs | That the hand-declared "required" verdict column is itself right; behaviour off-corpus | Partial: `[DEFECT]` rows pin known-wrong verdicts | Hand-chosen corpus | Yes (821 `#guard_msgs`) |
| BimodalTest/Automation (outside ProofMode) | Tactics close chosen goals; 27 `fail_if_success` refusals | 64 print-only `#eval`s (search results, benchmarks) can go wrong silently | Yes where `fail_if_success`/`#guard_msgs error` is used | Hand-chosen | Mixed |
| BimodalTest/Integration | Terms and named lemmas elaborate | 45 of 134 examples conclude `True`; 0 `#guard`, 0 `#guard_msgs`; quarantined cases are comments | None | Hand-chosen | No (elaboration-only) |
| BimodalTest/Theorems | Each named theorem still has its stated type at chosen instances | Nothing beyond elaboration; 0 pins | None | Hand-chosen | No (elaboration-only) |
| BimodalToolsTest | Exact JSON/bytes of codecs and exporters (299 `#guard`, 69 throwing `#eval`s); fixture files byte-pinned via `include_str` | Datasets themselves: the validators (`dataset_validator`, `scripts/validate_*.py`) and `scripts/test-*.py` run in no workflow | Yes for codecs ("one negative row per recorded parser defect") | Hand-chosen; round trips not generated | Yes |
| BimodalLibTest | Each library command accepts and rejects with a pinned message ("tested in both directions", per its README) | Coverage of commands added later is by convention only | Yes, by design (fixtures `UnregisteredDerivation`, `UnrecordedProofFragment`) | Hand-chosen fixtures | Yes |
| Tests/fixtures | Byte-identity of two committed JSONL files against Lean-side expectations | That the external consumer still agrees | n/a | Hand-chosen | Yes |

### Audit table: CI stages and gates

Local times marked M were measured in this dispatch (single run, warm disk, this workstation);
others are carried from `docs/development/CI_CD_PROCESS.md`'s Runtime Budget table, whose
"Actions-measured" column is `(pending)` in every row -- **no gate has a runner-measured cost on
record**, and five of the twelve (`evidence-probes`, `header-attribution`, `metalogic-cycles`,
`proof-mode-error-coverage`, `library-index`) have no row in that table at all.

| Gate | A pass certifies | A pass cannot certify | Negative control | Baseline kind | Local cost |
|---|---|---|---|---|---|
| lean-action build `--wfail` | `FormalSystem` + `BimodalTest` elaborate with zero warnings | Any behavioural property not stated as a failing elaboration | n/a | none | 7-10 min for build+test+lint (carried) |
| lean-action test | Same as above: `BimodalTest` compiled | That any test *ran* in a sense distinct from compiling | n/a | none | included |
| lean-action lint | No new Batteries env-linter finding | The 217 grandfathered `unusedArguments` in `scripts/nolints.json` | none found | allowlist (grandfather file) | included |
| Compile exe roots / BimodalTools / BimodalToolsTest / BimodalLib / BimodalLibTest (5 steps, hard stops) | Those targets elaborate, `--wfail` on the four library builds | Executables link or run; exe-root step has no `--wfail` | n/a | none | not recorded |
| `library-index.sh --check` | Committed `BimodalLib/INDEX.md` equals a regeneration | That the index content is right | none found | derived (regenerate-and-diff) | not recorded |
| `check-evidence-probes.sh` | Each wired probe is tracked and compiles | That a probe still refutes what its record says | none found; has three diagnostic classes | hand-maintained `WIRED` list | not recorded |
| `check-module-invariants.sh` | ~41 checks (B0-B3, C1-C38) | Per-check; exit code conflates all | In-script self-tests for C27, C29-C34, C36-C38 and the citation library (11 checks by grep); B0 is a self-test of the exclusion | Mixed: C27, C37 and the certificate inventory fail on stale rows; C5, C11, C12, C13, C20 only *report* stale rows ("prune them") | ~4m37s full, ~23.6s `--no-build` (carried) |
| `check-copyright-headers.sh --strict` | Header shape on four roots | Author identity | none found | none | 18.2s M (10.98s carried) |
| `check-header-attribution.sh --strict` | No *unreviewed* author candidate | Correctness of any waiver; trailer-only co-authors | none found | waiver baseline (96 rows); stale rows counted, not failed | 6.0s M |
| `readme-lint.sh` | README presence and link resolution under `FormalSystem BimodalTools BimodalLib` | **`Tests/`**: not in the invocation; a local run over `Tests` reports FAIL (5 missing READMEs, 12 broken references, 5 new stale dates, 4 new missing dates) | none found | date baseline (73 rows); stale rows reported as prune candidates only | 12.2s M (7.34s carried) |
| `check-metalogic-cycles.sh` | Exactly one directory cycle; upward-import set *equals* the allowlist | Intent of the allowlisted edges | Structural: fails on surplus and on shortfall | equality (bidirectional) | 0.27s M |
| `typst-sync-check.sh` | Four drift checks between `typst/` and Lean source | Prose correctness | none found | derived (regenerate-and-diff) + a name whitelist | 23.2s M (13.6s carried) |
| `check-paper-definitions.sh` | In CI: only that the record file parses -- the paper is absent, so it prints `SKIP (neutral)` and exits 0 | Drift, in CI, ever | `--against COMMIT` exists for testing against a known-drifted SHA (manual) | pinned hashes | 0.9s M; **exit 1 locally** (recorded definition blocks drifted) |
| `check-proof-mode-error-coverage.sh` | One reviewed row per diagnostic site and one site per row; COVERED rows message-matched | Disposition judgement | Structural: stale rows fail | manifest (bidirectional) | 0.14s M |
| `mk_all --lib FormalSystem --check` | Generated library root is current | -- | n/a | derived | 0.84s (carried) |
| `lint-style` + 2 shell guards | Mathlib text linters at 0 findings; no exec bit; no case collisions | Unicode linter (permanent opt-out) | none found | empty exception file | 4.1s (carried) |

The "none found" entries rest on one keyword search of each script
(`self-test|selftest|fixture|known-bad|known-drifted|planted|synthetic|--inject|mutation`).
[COVERAGE-UNVERIFIED: that keyword grep over `scripts/*.sh` / a gate could carry a negative control
under other wording, or in a separate test file; only `scripts/test-move-modules.py` and
`scripts/test-sync-dataset-artifacts.py` exist as script tests and neither targets a gate]

Two timings disagree with the carried table by more than noise (copyright headers 18.2s vs 10.98s;
typst sync 23.2s vs 13.6s). The carried figures date from 2026-09 and the copyright-header run
now covers four roots instead of one; the CI_CD_PROCESS.md step description still shows the
one-root `--exclude '*/Boneyard/*' FormalSystem` command, which is not what `ci.yml` runs.

### Rules and in-repo exemplars (one each, as DONE WHEN requires)

| Rule | Exemplar that meets it | Counter-example that fails it |
|---|---|---|
| Derived over declared | `scripts/library-index.sh --check` (and `mk_all --check`): expected value is regenerated from source and diffed | `TableauConformance.lean`'s "verdict semantics requires" column is typed by hand |
| Negative control required | `Tests/BimodalLibTest/` -- each command "tested in both directions", with fixtures that must fail; `check-metalogic-cycles.sh` treating zero cycles as a finding | The three property files; nine of twelve gates |
| Generated or sampled inputs where an input space exists | `Tests/BimodalTest/Syntax/FormulaPropertyTest.lean` over `Property/Generators.lean` | `SemanticPropertyTest.lean` (samples `Int`, not models); codec round trips in `BimodalToolsTest` on fixed rows |
| Ratchet over allowlist | `scripts/debug-artifact-allowlist.txt` under C27 (exact per-file count; a stale entry fails); `check-proof-mode-error-coverage.sh` ("a stale row fails too") | `scripts/readme-date-baseline.txt`, C5/C11/C12/C13 allowlists: stale rows are informational |
| Output-pinning over success-only | `Tests/BimodalTest/Metalogic/KTypeSummaryAxiomTest.lean` (`#guard_msgs` + `#print axioms`); `TableauConformance.lean` pinning printed verdict tables, defects included | `ProofSearchTest.lean` line 58 (prints a failure tally); `Integration/` `example : True` |

`TableauConformance.lean`'s header ("A sorry-free green build is not adequacy evidence") is the
best existing prose statement of the output-pinning rule and can be quoted by path.

### Landing-document discrepancies

`docs/development/TESTING_STANDARDS.md`:

- Section 1 tree names `Metalogic/SoundnessTest.lean` and `Metalogic/CompletenessTest.lean`,
  which do not exist (9 of the other listed files do); it omits `Integration/`, `Property/`,
  `ForMathlib/` and both sibling libraries.
- Code samples use `import Bimodal`, `Derivable.modus_ponens`, `Derivable.axiom`, and a tactic
  `modal_auto`; none of `import Bimodal` or `modal_auto` occurs in any `.lean` file.
- Section 2 "Property Tests" shows universally quantified *theorems*, which are proofs, not tests.
- Section 4 sets percentage coverage targets; no coverage measurement exists in `scripts/` or
  `ci.yml` (grep for `coverage` finds only the proof-mode sweep and docstring coverage).
- Section 5 quotes a `ci.yml` fragment (`run: lake test`, `run: lake lint`) that is not in the
  workflow, and `lake test -- --verbose`, which has no meaning for a library test driver.
- Section 3 shows `#guard test_formula_complexity_atom` / `example test_... :` -- `example` takes
  no name.
- The "What May Stay in the Library" subsection is current and should be kept; it already states
  the bare-`#eval` rule that `Tests/` itself violates 72 times (C27 covers `FormalSystem/` only).

`docs/development/PROPERTY_TESTING_GUIDE.md`:

- Uses `#test ∀ ...` throughout (lines 148-353) while the tree uses `#eval Testable.check` and
  records that bare `∀` no longer has a `Testable` instance.
- Presents `#test ∀ φ, ⊨ (φ.box.imp φ)`, `Nonempty (Γ ⊢ φ)` and quantification over
  `DerivationTree`/`TaskModel` as testable; none is decidable or sampleable in the tree.
- "CI/CD Integration" shows a `Property Tests` workflow that does not exist, and
  `lake env lean Tests/BimodalTest/Semantics/` (a directory argument).
- Recommends `randomSeed` for reproducibility; no test sets it.

`Tests/README.md`:

- `lake exe test`: no `lean_exe` named `test` exists.
- Does not say that `lake test` covers `BimodalTest` only, which both sibling READMEs state.
- "Adding Tests for a New Theory" omits `weak.linter.hashCommand = false`, which all three
  existing test libraries set, and omits the CI step a new library needs.

`Tests/BimodalTest/README.md` (not in `file_scope`, noted for the packet): states the suite
contains `sorry` placeholders in `PropositionalTest.lean` and `PerpetuityTest.lean`; a grep finds
`sorry` in test `.lean` files only inside comments and docstrings.
`Tests/BimodalToolsTest/README.md`: 11 of 16 rows read `<!-- TODO: add description -->`.

## Decisions

- Audit rows are derived from `lakefile.toml` (three test libraries) rather than from the
  description's "six"; `BimodalTest` is split into eight area rows.
- The compile-only CI steps and the three lean-action stages get rows alongside the 12 reported
  gates, since "what does a pass certify" applies to them most of all.
- Proof-mode tests and the proof-mode sweep are treated as exemplar sources only.
- No gate script, test file, baseline or workflow is proposed for edit by this task; those go to
  the proposal packet, per the description ("rendered for the user and not filed by this record").
- Costs are reported as carried or locally measured, never as CI cost: no runner-measured figure
  exists in the repository.

## Recommendations

1. **Rewrite `docs/development/TESTING_STANDARDS.md`** with this structure: (a) what `lake test`
   and each CI stage certify; (b) the five rules, each with the exemplar and counter-example
   paths from the table above; (c) the two audit tables; (d) the retained "What May Stay in the
   Library" subsection, extended to say that the bare-`#eval` rule applies under `Tests/` too;
   (e) naming/namespace conventions, corrected. Drop the percentage coverage table and the TDD
   section's invented axiom, or replace them with claims the tree can check.
2. **Revise `PROPERTY_TESTING_GUIDE.md`**: replace `#test` with `#eval Testable.check`; state
   which types have generators (Formula, Context); remove the undecidable examples; require a
   fixed `randomSeed` and one false-property control per generator; delete the fictional workflow
   and point at the lean-action stage; state plainly that the semantics and derivation files
   currently sample `Int` and `List`.
3. **Revise `Tests/README.md`**: correct the run commands, state the `lake test` boundary, link
   the standard's audit table rather than restating it.
4. **Re-derive, at implementation time, every count quoted into the standard** (the census
   figures here are single-pass regex counts carrying the marks above), and prefer citing the
   command over the number so the document does not rot.
5. **Render the proposal packet below** in the implementation summary; do not file it.

### Proposal packet (follow-up records; one per failing library or gate)

| # | Subject | Rule failed | Concrete edit target |
|---|---|---|---|
| 1 | Print-only `#eval` tallies | Output-pinning | `Tests/BimodalTest/Automation/ProofSearchTest.lean` (38), `EdgeCaseTest.lean` (10), `NormalizationTest.lean` (6): throw when `failed > 0` or wrap in `#guard_msgs`; then extend C27 in `scripts/check-module-invariants.sh` to `Tests/` |
| 2 | Benchmarks inside the test libraries | Output-pinning | `Tests/BimodalTest/Automation/ProofSearchBenchmark.lean`, `Tests/BimodalTest/ProofSystem/DerivationBenchmark.lean`, `Tests/BimodalToolsTest/EnumeratorCountsTest.lean` line 46: pin the non-timing outputs or move out of the test roots |
| 3 | Vacuous integration tests | Output-pinning | `Tests/BimodalTest/Integration/{BimodalIntegration,TemporalIntegration,ComplexDerivation}Test.lean`: restate each `example : True` with the derivation as its type |
| 4 | Quarantined tests as comments | Negative control | `Tests/BimodalTest/Integration/AutomationProofSystemTest.lean` and the other 9 files matching `quarantin`: convert to `fail_if_success` / pinned-error expectations so a capability change is noticed |
| 5 | Misnamed property files | Generated inputs | `Tests/BimodalTest/Semantics/SemanticPropertyTest.lean`, `Tests/BimodalTest/ProofSystem/DerivationPropertyTest.lean`: replace `Int`/`List` facts with properties of project definitions; add a seed and a false-property control in `Tests/BimodalTest/Property/Generators.lean` |
| 6 | Tableau verdicts declared by hand | Derived over declared; generated inputs | `Tests/BimodalTest/Metalogic/Decidability/TableauConformance.lean`: add a generated cross-check (engine verdict vs an independent evaluator on sampled formulas) beside the hand corpus |
| 7 | Codec round trips on fixed rows | Generated inputs | `Tests/BimodalToolsTest/CanonicalWireTest.lean`, `SentenceCodecTest.lean`: sampled `decode ∘ encode = id` |
| 8 | Dataset validators and script tests outside CI | Negative control (the checks never run) | `.github/workflows/ci.yml`: a step running `scripts/test-move-modules.py`, `scripts/test-sync-dataset-artifacts.py`, and `dataset_validator` on a committed fixture under `Tests/fixtures/` |
| 9 | `readme-lint.sh` scope omits `Tests` | Derived over declared (roots are a hand list) | `.github/workflows/ci.yml` step `readme-lint` and `scripts/verify-all.sh` line 104: add `Tests`, after fixing or baselining the 26 findings |
| 10 | `check-paper-definitions.sh` never executes its check in CI and is red locally | Negative control | `docs/reference/paper-definitions-of-record.md` (re-pin), and `scripts/check-paper-definitions.sh`: a committed drifted-paper fixture exercised on every run so the CI step is not skip-only |
| 11 | One-way baselines and missing gate self-tests | Ratchet over allowlist; negative control | `scripts/readme-lint.sh` (prune candidates), `scripts/check-header-attribution.sh` (stale rows), C5/C11/C12/C13/C20 in `scripts/check-module-invariants.sh`: fail on stale rows; add a fixture-based self-test to each gate lacking one; add the five missing rows to the Runtime Budget table in `docs/development/CI_CD_PROCESS.md` |

Record 11 is deliberately broad; the user may prefer it split per script. Whether stale baseline
rows should *fail* (as opposed to report) was evidently a deliberate choice in several scripts
("reported for pruning and never fails"), so that record proposes a ruling, not a bug fix.
[CORPUS-UNVERIFIED: the five baselines named in record 11 / how many live stale rows a fail-on-stale
rule would turn red was not measured -- `check-module-invariants.sh` was not run in this dispatch;
`readme-lint.sh` reported zero prune candidates on the `Tests` run only]

## Risks & Mitigations

- **The standard states rules the tree does not meet.** Mitigation: the audit table marks each
  row's status honestly, and the standard binds *new* tests and gates; existing debt is the packet.
- **Counts rot.** Mitigation: Recommendation 4.
- **Heuristic classifications** (72 print-only evals, negative-control search) may misfile
  individual items. Mitigation: the marks above; records 1 and 11 should begin by confirming
  their own lists.
- **Concurrent siblings** (1013, 1014) edit proof-mode test files and
  `docs/development/README.md`; none overlaps this task's three files. `Tests/fixtures/README.md`
  belongs to 1014 and should not be touched here.
- **`docs/` deliverable rules**: the revised standard must not cite task numbers or narrate its
  own revision history; cite scripts and files by path.

## Context Extension Recommendations

- **Topic**: project testing methodology (the five rules).
- **Gap**: `.claude/context/` has no entry describing what a green build certifies in this
  repository, so agents default to "it compiles" as test evidence.
- **Recommendation**: once the standard lands, add a short context pointer to
  `docs/development/TESTING_STANDARDS.md` rather than a second copy.

## Appendix

- Gates executed locally (exit, wall time): copyright-headers 0, 18.2s; header-attribution 0,
  6.0s; readme-lint (three CI roots) 0, 12.2s; metalogic-cycles 0, 0.27s; typst-sync 0, 23.2s;
  paper-definitions **1**, 0.9s; proof-mode-error-coverage 0, 0.14s
  (`RESULT: PASS (210 site(s): 139 COVERED, 70 UNREACHABLE, 1 DYNAMIC)`).
- `bash scripts/readme-lint.sh Tests` -> `RESULT: FAIL (5 missing READMEs, 12 broken references,
  5 new stale dates, 4 new missing dates)`.
- Search patterns: import-closure walk over `Tests/`; assertion regexes listed under "Assertion
  census"; `grep -rci quarantin Tests --include=*.lean` (72 in 10 files);
  `grep 'Testable.check'`; `grep randomSeed`; the gate keyword search quoted above.
- Issues recorded to the task's `issues.jsonl` during this dispatch: the "six test libraries"
  premise, the paper-definitions local-red/CI-skip split, and the `readme-lint` scope hole.
