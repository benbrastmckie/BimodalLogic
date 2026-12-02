# Proposal packet: follow-up records from the testing-infrastructure audit

Rendered for the user. **Nothing here is filed**: no task was created and `specs/state.json`
carries no entry for any record below.

Each record names the audit-table row it comes from (in
`docs/development/TESTING_STANDARDS.md` section 6), the rule of section 2 that row does not
meet, and a concrete edit target. Every target path was checked with `test -e` at commit
`b2ea0f66d`. Evidence for each is in `records/audit-evidence.md`.

Rules: 1 derived over declared; 2 negative control required; 3 generated or sampled inputs;
4 ratchet over allowlist; 5 output-pinning over success-only.

## Records

### 1. Print-only `#eval` tallies in the proof-search tests

- **Row**: `Tests/BimodalTest/Automation/` (outside `ProofMode/`)
- **Rule**: 5
- **Targets**: `Tests/BimodalTest/Automation/ProofSearchTest.lean`,
  `Tests/BimodalTest/Automation/EdgeCaseTest.lean`,
  `Tests/BimodalTest/Automation/NormalizationTest.lean`, then
  `scripts/check-module-invariants.sh` (check C27)
- **Change**: make each tallying block throw when its failure count is non-zero (or pin its
  output with `#guard_msgs`); then extend C27's scan from `FormalSystem/` to `Tests/` so a bare
  `#eval` cannot return.
- **Evidence**: 53 blocks across the three files; each file has no `throw` and no `#guard_msgs`.

### 2. Benchmarks and isolated bare `#eval` blocks

- **Rows**: `Tests/BimodalTest/Automation/`, `Tests/BimodalToolsTest/`
- **Rule**: 5
- **Targets**: `Tests/BimodalTest/Automation/ProofSearchBenchmark.lean` (6 live blocks),
  `Tests/BimodalToolsTest/EnumeratorCountsTest.lean` (line 46),
  `Tests/BimodalToolsTest/FormulaMutatorTest.lean` (line 179),
  `Tests/BimodalToolsTest/ProofFirstTests.lean` (line 158)
- **Change**: pin the non-timing outputs, or define the benchmark without evaluating it at
  elaboration time as `Tests/BimodalTest/ProofSystem/DerivationBenchmark.lean` does. The last two
  targets are heuristic candidates: confirm by reading before editing.
- **Note**: the research report listed `DerivationBenchmark.lean` here; it has no live `#eval`
  and is the model, not a target.

### 3. Vacuous integration tests

- **Row**: `Tests/BimodalTest/Integration/`
- **Rule**: 5
- **Targets**: `Tests/BimodalTest/Integration/BimodalIntegrationTest.lean`,
  `Tests/BimodalTest/Integration/TemporalIntegrationTest.lean`,
  `Tests/BimodalTest/Integration/ComplexDerivationTest.lean`,
  `Tests/BimodalTest/Integration/AutomationProofSystemTest.lean`,
  `Tests/BimodalTest/Integration/ProofSystemSemanticsTest.lean`,
  `Tests/BimodalTest/Integration/EndToEndTest.lean`
- **Change**: restate each `example : True` with the derivation it describes as its type.
- **Evidence**: 45 live instances in the directory.

### 4. Disabled tests kept as comments

- **Rows**: `Tests/BimodalTest/Syntax/`, `Tests/BimodalTest/Integration/`
- **Rule**: 2
- **Targets**: `Tests/BimodalTest/Integration/AutomationProofSystemTest.lean`,
  `Tests/BimodalTest/Integration/TemporalIntegrationTest.lean`,
  `Tests/BimodalTest/Integration/ProofSystemSemanticsTest.lean`,
  `Tests/BimodalTest/ProofSystem/AxiomsTest.lean`,
  `Tests/BimodalTest/Automation/TacticsTest.lean`,
  `Tests/BimodalTest/Automation/TacticsTest_Simple.lean`
- **Change**: convert each commented-out test to a pinned expectation of its failure
  (`fail_if_success`, or `#guard_msgs` on the error), or delete it where the statement is false.
  The commented `Testable` instance checks in the three property files go with record 5.

### 5. Property files: seed, control, and subject

- **Rows**: `Tests/BimodalTest/Syntax/`, `Tests/BimodalTest/ProofSystem/`,
  `Tests/BimodalTest/Semantics/`, `Tests/BimodalTest/Property/`
- **Rules**: 2, 3
- **Targets**: `Tests/BimodalTest/Syntax/FormulaPropertyTest.lean`,
  `Tests/BimodalTest/ProofSystem/DerivationPropertyTest.lean`,
  `Tests/BimodalTest/Semantics/SemanticPropertyTest.lean`,
  `Tests/BimodalTest/Property/Generators.lean`
- **Change**: set `randomSeed` on every check; add one pinned false-property control per
  generator (the form in `docs/development/PROPERTY_TESTING_GUIDE.md` section 6 elaborates
  today); replace the `Int` and `List` facts with properties of project definitions; turn the
  four definitional properties into `rfl` examples; remove or make real the constant frame
  generator.

### 6. Tableau verdicts declared by hand

- **Row**: `Tests/BimodalTest/Metalogic/`
- **Rules**: 1, 3
- **Target**: `Tests/BimodalTest/Metalogic/Decidability/TableauConformance.lean`
- **Change**: beside the hand corpus, add a cross-check on sampled formulas of the engine's
  verdict against an independent evaluator, so the "required" column is computed for at least
  part of the input space.

### 7. Proof search exercised on hand-listed formulas only

- **Row**: `Tests/BimodalTest/Automation/`
- **Rule**: 3
- **Target**: `Tests/BimodalTest/Automation/ProofSearchTest.lean`
- **Change**: add a sampled agreement property over `Formula` (for example: whenever `search`
  reports found, the formula is accepted by the decision procedure).
- **Note**: the research report proposed sampled codec round trips here instead. That record is
  dropped for the canonical wire codec: its round-trip law is a theorem in
  `BimodalTools/CanonicalWire/RoundTrip.lean`. Whether the sentence codec
  (`Tests/BimodalToolsTest/SentenceCodecTest.lean`) has the same was not established.

### 8. Dataset validators and script tests run in no workflow

- **Row**: `Tests/BimodalToolsTest/` ("cannot certify" cell)
- **Rule**: 2 (a check that never runs cannot fire)
- **Targets**: `.github/workflows/ci.yml`; the checks to wire are
  `scripts/test-move-modules.py`, `scripts/test-sync-dataset-artifacts.py` and the
  `dataset_validator` executable (`BimodalTools/DatasetValidatorMain.lean`) on a committed
  fixture under `Tests/fixtures/`
- **Change**: one CI step running the two script tests and the validator; add its row to the
  audit table and its `report` line to the `Report results` step.

### 9. `readme-lint.sh` is not run over `Tests`

- **Row**: `scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`
- **Rule**: 1 (the roots are a hand list)
- **Targets**: `.github/workflows/ci.yml` (step `readme-lint`), `scripts/verify-all.sh` (line 104)
- **Change**: add `Tests` to both invocations, after fixing or baselining the findings a run
  over `Tests` reports (5 missing READMEs, 12 broken references, 5 new stale dates, 3 new
  missing dates after this task's edit to `Tests/README.md`).

### 10. `check-paper-definitions.sh` never executes its check on the runner

- **Row**: `scripts/check-paper-definitions.sh`
- **Rule**: 2
- **Targets**: `scripts/check-paper-definitions.sh`, `docs/reference/paper-definitions-of-record.md`
- **Change**: commit a small drifted-paper fixture and exercise the drift check on it in every
  run, so the step is not skip-only; re-pin the record (the research report measured exit 1
  locally; not re-run in this dispatch).

### 11. RULING REQUESTED: should a stale baseline row fail?

- **Rows**: `scripts/check-module-invariants.sh`, `scripts/readme-lint.sh ...`,
  lean-action lint, `scripts/check-header-attribution.sh --strict`
- **Rule**: 4
- **Targets**: `scripts/check-module-invariants.sh` (C5, C11, C12, C13, C20: the `inf(...)`
  "prune them" lines), `scripts/readme-lint.sh` (the `PRUNE:` block),
  `scripts/check-header-attribution.sh` (a baseline row for a pair that has stopped being a
  candidate is never visited), `scripts/nolints.json` (establish first whether `runLinter` fails
  on a stale entry)
- **Change**: turn each "reported for pruning" into a failure.
- **This is a ruling for the user, not a defect report.** Several of these scripts state the
  report-only behaviour as a deliberate choice. **How many live stale rows a fail-on-stale rule
  would turn red is unmeasured**; the record should begin by measuring it.

### 12. Gates with no negative control

- **Rows**: `scripts/library-index.sh --no-build --check`,
  `scripts/check-copyright-headers.sh --strict`, `scripts/check-header-attribution.sh --strict`,
  `scripts/readme-lint.sh ...`, `scripts/typst-sync-check.sh`, `scripts/check-module-invariants.sh`
- **Rule**: 2
- **Targets**: `scripts/library-index.sh`, `scripts/check-copyright-headers.sh`,
  `scripts/check-header-attribution.sh`, `scripts/readme-lint.sh`, `scripts/typst-sync-check.sh`,
  `scripts/check-module-invariants.sh` (the checks without a fixture self-test)
- **Change**: give each a fixture that must fail, exercised on every run, on the pattern of the
  C27 and C29-C38 self-tests. May be split per script.

### 13. Evidence probes: the wired list is typed by hand

- **Row**: `scripts/check-evidence-probes.sh`
- **Rules**: 1, 2
- **Target**: `scripts/check-evidence-probes.sh`
- **Change**: fail on a `.lean` file under `specs/evidence/` that is in neither `WIRED` nor a
  stated exclusion list, so an unwired probe is detected; add a probe fixture that must be
  reported as not compiling. This step is also the most expensive check on the runner
  (407-586 s), which a record touching it should weigh.

### 14. `ForMathlib` smoke test: the single-import property is unguarded

- **Row**: `Tests/BimodalTest/ForMathlib/`
- **Rule**: 2
- **Targets**: `Tests/BimodalTest/ForMathlib/SmokeTest.lean`, `scripts/check-module-invariants.sh`
- **Change**: a check that the module has exactly one `import` line, since that isolation is
  the claim the module makes.

### 15. Stale documents outside this task's three files

- **Row**: none (documentation; found while auditing)
- **Rule**: 1 (documents restating facts the tree has moved away from)
- **Targets**:
  - `Tests/BimodalTest/README.md`: 9 of the 12 broken references `readme-lint.sh` reports over
    `Tests`, including its links to the standard; the research report also records a claim of
    `sorry` placeholders it could not find [CARRIED-UNVERIFIED: reports/01_testing-infrastructure-audit.md]
  - `Tests/BimodalToolsTest/README.md`: placeholder descriptions [CARRIED-UNVERIFIED: same]
  - `Tests/BimodalTest/Integration/README.md`, `Tests/BimodalTest/Property/README.md`: broken
    references (measured, `readme-lint.sh Tests`); the second also recommends `randomSeed`,
    which no test sets
  - `docs/development/CI_CD_PROCESS.md`: "Typical CI runtime" and the Runtime Budget table
    disagree with the runner (the "Actions-measured" column is unfilled; runner durations are
    obtainable with `gh run view`); five gates have no row
  - `docs/README.md` (line 142) and `docs/development/README.md` (line 23) describe the standard
    as carrying "coverage targets", which it does not
  - `docs/project-info/test-coverage.md`: cites the standard; not read
- **Change**: bring each into agreement with the tree and the standard.

## Coverage check

Every audit row with a "Rules not met" entry, and the record that covers it:

| Audit row | Rules not met | Record(s) |
|---|---|---|
| `Tests/BimodalTest/Syntax/` | 2, 3 | 4, 5 |
| `Tests/BimodalTest/ProofSystem/` | 2, 3 | 5 |
| `Tests/BimodalTest/Semantics/` | 2, 3 | 5 |
| `Tests/BimodalTest/Metalogic/` | 1, 3 | 6 |
| `Tests/BimodalTest/Automation/` | 3, 5 | 1, 2, 7 |
| `Tests/BimodalTest/Integration/` | 2, 5 | 3, 4 |
| `Tests/BimodalTest/ForMathlib/` | 2 | 14 |
| `Tests/BimodalTest/Property/` | 2 | 5 |
| `Tests/BimodalToolsTest/` | 5 | 2, 8 |
| lean-action lint | 4 (not established) | 11 |
| `scripts/library-index.sh` | 2 | 12 |
| `scripts/check-evidence-probes.sh` | 1, 2 | 13 |
| `scripts/check-module-invariants.sh` | 2, 4 | 11, 12 |
| `scripts/check-copyright-headers.sh` | 2 | 12 |
| `scripts/check-header-attribution.sh` | 2 | 11, 12 |
| `scripts/readme-lint.sh` | 1, 2, 4 | 9, 11, 12 |
| `scripts/typst-sync-check.sh` | 2 | 12 |
| `scripts/check-paper-definitions.sh` | 2 | 10 |

Rows with "none recorded" (`Theorems/`, `BimodalLibTest/`, `fixtures/`, lean-action build and
test, the compile steps, `check-metalogic-cycles.sh`, `check-proof-mode-error-coverage.sh`,
`mk_all`, `lint-style`) have no record. Record 15 is the one record with no row.
