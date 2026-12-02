# Audit evidence: testing infrastructure outside the proof mode

Measured at commit `b99e269ea` (branch `dev/m7-ladder-continuation`), 2026-12-02. The plan's
baselines were taken at `0d97c0e0a`; `git diff --stat 0d97c0e0a b99e269ea -- Tests scripts .github docs lakefile.toml`
was not needed for the figures below because each one is re-measured here, not carried.

Every figure sits beside the command that produced it. Where two differently shaped patterns
disagree the cell is a range.

## 1. Row populations

### Test libraries and areas

Commands:

```
grep -n -A3 '^\[\[lean_lib\]\]' lakefile.toml      # 6 lean_lib tables
grep -n 'testDriver' lakefile.toml                 # testDriver = "BimodalTest"
ls -d Tests/*/ Tests/BimodalTest/*/
```

Result: `lakefile.toml` declares six `lean_lib` targets (`FormalSystem`, `BimodalTest`,
`BimodalTools`, `BimodalLib`, `BimodalToolsTest`, `BimodalLibTest`). Three are test libraries
(`srcDir = "Tests"`). `Tests/` has four subdirectories; `Tests/BimodalTest/` has nine.

| Population entry | Audit row | Reason |
|---|---|---|
| `Tests/BimodalTest/Syntax/` | own row | |
| `Tests/BimodalTest/ProofSystem/` | own row | |
| `Tests/BimodalTest/Semantics/` | own row | |
| `Tests/BimodalTest/Metalogic/` | own row | |
| `Tests/BimodalTest/Automation/` | own row, excluding `ProofMode/` | `Automation/ProofMode/` (18 files) is the proof-mode stack, out of scope; the row says so |
| `Tests/BimodalTest/Integration/` | own row | |
| `Tests/BimodalTest/Theorems/` | own row | |
| `Tests/BimodalTest/ForMathlib/` | own row | one file, `SmokeTest.lean`; a distinct claim (isolated import) |
| `Tests/BimodalTest/Property/` | own row | holds `Generators.lean` only, no test; the row records that nothing checks the generators |
| `Tests/BimodalToolsTest/` | own row | |
| `Tests/BimodalLibTest/` | own row | |
| `Tests/fixtures/` | own row | data, not a library; read by `include_str` |

12 library rows. The research report had 10 (no `ForMathlib/`, no `Property/`).

### CI stages and gates

Commands:

```
grep -cE '^\s+id: ' .github/workflows/ci.yml       # 13
grep -n 'expected=' .github/workflows/ci.yml       # expected=12
grep -nE '^\s+- name:' .github/workflows/ci.yml
```

13 step ids: `lean-action` plus the 12 the `Report results` step counts (`library-index`,
`evidence-probes`, `module-invariants`, `copyright-headers`, `header-attribution`, `readme-lint`,
`metalogic-cycles`, `typst-sync`, `paper-definitions`, `proof-mode-error-coverage`,
`mk-all-check`, `lint-style`). Five further steps have no id (the compile-only steps).

| Population entry | Audit row | Reason |
|---|---|---|
| `lean-action` | three rows: build, test, lint | the action reports three statuses and they certify different things |
| five id-less compile steps (`lean_exe` roots, `BimodalTools`, `BimodalToolsTest`, `BimodalLib`, `BimodalLibTest`) | one combined row naming all five | same claim (the target elaborates); the row states the one difference (`--wfail` absent on the exe-root step) |
| each of the 12 reported ids | own row | |

16 CI rows. `check-proof-mode-error-coverage.sh` gets a row as a CI gate (what a pass certifies,
baseline kind, cost); its internals belong to the proof-mode stack and are not audited.

## 2. Size

```
find Tests -name '*.lean' | wc -l                               # 128
find Tests -name '*.lean' -print0 | xargs -0 cat | wc -l        # 38380
```

## 3. Assertion census

Two patterns per construct over `--include='*.lean'`: A is line-anchored (`^\s*<construct>`),
B is unanchored (any occurrence, so it also counts mentions in comments and docstrings). The
live count lies between A and B, nearer A. Loop: for each area,
`grep -rhE "<pattern>" <area> --include='*.lean' | wc -l`.

| Area | Files | `#guard` A/B | `#guard_msgs` A/B | `example` A/B | `#print axioms` A/B | `fail_if_success` A/B | `^\s*#eval` |
|---|---:|---:|---:|---:|---:|---:|---:|
| BimodalTest/Automation (incl. ProofMode) | 28 | 46/45 | 216/230 | 786/870 | 43/47 | 20/27 | 68 |
| BimodalTest/ForMathlib | 1 | 0/0 | 0/0 | 8/8 | 0/0 | 0/0 | 0 |
| BimodalTest/Integration | 7 | 0/0 | 0/0 | 129/146 | 0/0 | 0/0 | 0 |
| BimodalTest/Metalogic | 22 | 90/90 | 793/821 | 19/32 | 547/559 | 0/0 | 246 |
| BimodalTest/ProofSystem | 4 | 0/0 | 0/0 | 71/83 | 0/0 | 0/0 | 9 |
| BimodalTest/Property | 1 | 0/0 | 0/0 | 0/0 | 0/0 | 0/0 | 0 |
| BimodalTest/Semantics | 17 | 3/3 | 63/77 | 234/243 | 67/84 | 0/0 | 6 |
| BimodalTest/Syntax | 8 | 55/55 | 15/16 | 346/374 | 3/4 | 0/0 | 16 |
| BimodalTest/Theorems | 4 | 0/0 | 0/0 | 118/121 | 0/0 | 0/0 | 0 |
| BimodalToolsTest | 16 | 299/297 | 14/14 | 41/46 | 1/3 | 0/0 | 83 |
| BimodalLibTest | 15 | 34/34 | 50/51 | 85/85 | 6/6 | 2/2 | 4 |

(Pattern B for `#guard` requires a following space or parenthesis, which is why it can be below
A.) The report's single-pass figures fall inside these ranges in every cell except
`BimodalTest/Automation` `example` (report 850; here 786-870) and the ProofSystem `#eval`
count below.

The standard quotes none of these numbers; it cites the command.

## 4. Property checks

```
grep -cE '^\s*#eval\s+Testable\.check' <file>
```

| File | Live `#eval Testable.check` | All `Testable.check` mentions |
|---|---:|---:|
| `Tests/BimodalTest/Syntax/FormulaPropertyTest.lean` | 16 | 54 |
| `Tests/BimodalTest/ProofSystem/DerivationPropertyTest.lean` | 5 | 10 |
| `Tests/BimodalTest/Semantics/SemanticPropertyTest.lean` | 6 | 15 |

Read in full: all six live checks in the semantics file quantify over `Int` only (`x + 0 = x`,
associativity, commutativity, `<` transitivity, irreflexivity, trichotomy). The derivation file's
live checks quantify over `Context` and state `List` subset and membership facts (read to line
200; the first two are `[] ⊆ Γ` and `Γ ⊆ Γ`). The syntax file's 16 quantify over `Formula` and
call `complexity`, `reflectTime`, `diamond`, `neg`, `and`, `or`, `box`, `allPast`, `allFuture`,
`imp`. Of those 16, four are definitional unfoldings (`diamond`, `neg`, `and`, `or`).

`randomSeed`: `grep -rn randomSeed Tests FormalSystem --include='*.lean'` returns nothing. The
word occurs in `Tests/BimodalTest/Property/README.md` and
`docs/development/PROPERTY_TESTING_GUIDE.md` only.

Generators, read from `Tests/BimodalTest/Property/Generators.lean`: `Arbitrary Formula`
(`genFormula`), `Shrinkable Formula`, `SampleableExt (FrameOver intOrder)` (constant: always
`natFrame`), helper generators `genFormulaOfSize`, `genNonEmptyContext`, `genAtom`,
`genPropFormula`. `Context` is `List Formula` and gets its instance from `List`. The `TaskModel`
generators are commented out. `genFormula` produces `atomS`, `bot`, `imp`, `box`, `allPast`,
`allFuture`; it never produces `untl` or `snce` directly (`allPast`/`allFuture` are derived
operators, so those constructors are reached only through them).

Elaborated in this dispatch with `lean_run_code` (imports `FormalSystem.Syntax.Formula`,
`BimodalTest.Property.Generators`, `Plausible`):

- `#eval Testable.check (∀ φ : Formula, φ.complexity ≥ 1) { numInst := 100, maxSize := 50, randomSeed := some 257 }`
  reports "Unable to find a counter-example".
- The false property `∀ φ : Formula, φ.complexity < 3` with the same configuration raises an
  error with a counterexample (`imp (atom …) bot`, "3 shrinks"), and the message is stable under
  the fixed seed: a `#guard_msgs (whitespace := lax) in` pin of that exact message elaborates
  with no diagnostics.
- `Testable.checkIO` on the same bare `∀` fails instance synthesis, so the control has to use
  `Testable.check` under `#guard_msgs`.

## 5. `#eval` blocks that assert nothing

Classifier: `records/eval-block-classifier.py` in this task directory (a copy of the script
run). It takes each column-0 `#eval` outside a block comment, extends the block to the next
column-0 command, and files it as `property` (contains `Testable.check`), `pinned` (preceded by
`#guard_msgs`), `throws` (body contains `throw`, `IO.userError`, `assert!`, `panic!`,
`throwError` or `guard`), else `printonly`. This is a second, differently shaped classifier from
the report's (which cut blocks at the first blank line and did not skip block comments).

Totals: 260 pinned, 73 throws, 27 property, **62 print-only**. The report's 72 over-counted by
including `#eval` lines inside docstrings.

| File | Print-only blocks | Confirmed by reading |
|---|---:|---|
| `Tests/BimodalTest/Automation/ProofSearchTest.lean` | 37 | yes: the file has 0 lines matching the throw pattern and 0 `#guard_msgs`; lines 58-81 read in full (tallies `failed`, prints it, returns) |
| `Tests/BimodalTest/Automation/EdgeCaseTest.lean` | 10 | yes: same two zero counts; lines 58-75 read in full |
| `Tests/BimodalTest/Automation/ProofSearchBenchmark.lean` | 6 | yes: same two zero counts; lines 427-458 read in full. Lines 20-25 are `#eval` inside the module docstring, not live |
| `Tests/BimodalTest/Automation/NormalizationTest.lean` | 6 | same two zero counts; blocks not read |
| `Tests/BimodalToolsTest/EnumeratorCountsTest.lean` | 1 (line 46) | read: expected counts stated only in the docstring above |
| `Tests/BimodalToolsTest/FormulaMutatorTest.lean` | 1 (line 179) | heuristic candidate |
| `Tests/BimodalToolsTest/ProofFirstTests.lean` | 1 (line 158) | heuristic candidate |

Corrections to the report: `Tests/BimodalTest/ProofSystem/DerivationBenchmark.lean` has **no**
live `#eval` (its four are in the module docstring, which says the module "deliberately runs
nothing at elaboration time"); `Tests/BimodalToolsTest/LeanSourceEmitTest.lean` line 259 is
likewise inside a docstring.

## 6. `example : True`

```
grep -rnE 'example\s*:\s*True\b' Tests --include='*.lean' | awk -F: '{print $1}' | sort | uniq -c
```

57 lines in 12 files. Under `Tests/BimodalTest/Integration/`: 49 by this unanchored pattern, 45
by the line-anchored one. The four-line difference is four commented-out examples
(`TemporalIntegrationTest.lean` lines 214, 237, 452; `AutomationProofSystemTest.lean` line 640).
So **45 live** in `Integration/`: `BimodalIntegrationTest` 15, `TemporalIntegrationTest` 12,
`ComplexDerivationTest` 10, `AutomationProofSystemTest` 3, `ProofSystemSemanticsTest` 4,
`EndToEndTest` 1. Outside `Integration/`: `Automation/LemmaDBTest.lean` 3,
`Automation/ProofMode/ErrorTest.lean` 1, `Theorems/ModalS4Test.lean` 1,
`BimodalToolsTest/LeafExportTest.lean` 1, `BimodalLibTest/DiagnoseTest.lean` 1,
`BimodalLibTest/EdgeTableTest.lean` 1 (not read; an `example : True` can be a legitimate carrier
for a tactic-level assertion, so these eight are not classified).

## 7. Quarantined tests

`grep -rci quarantin Tests --include='*.lean' | grep -v ':0'`: 72 occurrences in 10 files
(`FormulaPropertyTest` 38, `SemanticPropertyTest` 9, `AutomationProofSystemTest` 8,
`DerivationPropertyTest` 7, `TemporalIntegrationTest` 3, `TacticsTest` 2, `Generators` 2, and one
each in `ProofSystemSemanticsTest`, `AxiomsTest`, `TacticsTest_Simple`). Matches the report.

## 8. Negative controls, per gate

"Found" means the script or a committed companion exercises the check on an input that must
fail. Each entry names what was read.

| Gate | Negative control | Read |
|---|---|---|
| lean-action lint | not found | `ci.yml` step comment |
| `library-index.sh --check` | not found | whole header (lines 1-30); 89-line script, keyword grep over all of it |
| `check-evidence-probes.sh` | not found | header lines 1-60; keyword grep over all 3426 lines (the many `fixture` hits are descriptions of probe content, not a planted failing probe) |
| `check-module-invariants.sh` | found for C27, C29, C30, C31, C32, C33, C34, C36, C37, C38 and the declaration-span library (fixture self-tests that run before the scan and fail the check when misjudged); B0 is a self-test of the archive exclusion. Not found for the remaining checks | `grep -niE 'self-?test' scripts/check-module-invariants.sh` (lines 8, 972, 3566, 5586, 5893, 5901, 6064, 6234, 6442, 6582, 7042, 7426, 7729, 8020) |
| `check-copyright-headers.sh` | not found | header lines 1-50; keyword grep |
| `check-header-attribution.sh` | not found | header lines 1-60; lines 283-335 |
| `readme-lint.sh` | not found | header lines 1-60; lines 386-415 |
| `check-metalogic-cycles.sh` | structural: the upward-import set must equal the allowlist, so a surplus, a shortfall and a stale per-file row each fail; the cycle count must be exactly one. No planted fixture | header lines 16-107; lines 255-280 |
| `typst-sync-check.sh` | not found | header lines 1-60; keyword grep over all 993 lines |
| `check-paper-definitions.sh` | manual only: `--against COMMIT` checks the paper as of a commit and is documented for testing against a known-drifted SHA. Not exercised by any step | header lines 17-37 |
| `check-proof-mode-error-coverage.sh` | structural: bidirectional manifest, a stale row fails | header lines 18-112; lines 826-861 |
| `mk_all --check`, `lint-style` | not established (upstream executables, source not read) | `ci.yml` step comments |

Script tests: `ls scripts/test-*` gives `test-move-modules.py` and
`test-sync-dataset-artifacts.py`. Neither targets a gate, and
`grep -rn 'dataset_validator\|validate_\|test-move\|test-sync' .github/workflows/` returns
nothing: no workflow runs them or any dataset validator.

## 9. Baseline kinds, from the script text

| Gate | Baseline | A stale row |
|---|---|---|
| lean-action lint | `scripts/nolints.json` (grandfather list read by `runLinter`) | not established here (upstream behaviour) |
| `library-index.sh --check` | none: regenerate and diff | n/a |
| `check-evidence-probes.sh` | hand-maintained `WIRED` / `WIRED_REPO` arrays | a wired path that is missing or untracked fails (`FAIL (missing…)`, `FAIL (untracked…)`); a probe on disk that is not wired is not detected |
| `check-module-invariants.sh` C27 | `scripts/debug-artifact-allowlist.txt`, exact per-file count | fails (line 5567: "no longer present, is a stale entry and also fails") |
| `check-module-invariants.sh` C37, certificate inventory | allowlist / inventory | fails (lines 7546, 7550, 7840) |
| `check-module-invariants.sh` C5, C11, C12, C13 | allowlists and waivers | reported only: `inf(...)` "no longer occur; prune them" (lines 1490, 1783, 1962, 2017) |
| `check-module-invariants.sh` C20 | declaration and residual baselines | reported only: `inf(...)` "prune them" (lines 3655, 3740) |
| `check-header-attribution.sh` | `scripts/header-attribution-baseline.txt` waiver rows keyed on a header stamp | a row whose file header changed since review is un-grandfathered and counted as an unreviewed candidate, so it **fails** under `--strict` (lines 290-294, 332). A row for a pair that is no longer a candidate at all is never visited. This corrects the report ("stale rows counted, not failed") |
| `readme-lint.sh` | `scripts/readme-date-baseline.txt` | reported only: "reported, never failed" `PRUNE:` lines (lines 386-415) |
| `check-metalogic-cycles.sh` | in-script allowlist of upward imports | fails (equality) |
| `typst-sync-check.sh` | regenerate and diff, plus a name whitelist for check 1 | whitelist staleness not established |
| `check-paper-definitions.sh` | pinned hashes in `docs/reference/paper-definitions-of-record.md` | fails when the paper is present; skipped in CI |
| `check-proof-mode-error-coverage.sh` | `scripts/proof-mode-error-coverage-manifest.txt` | fails (`STALE ROW`) |
| `lint-style` | `scripts/nolints-style.txt`, empty | n/a |

## 10. Scope holes

- `readme-lint.sh` is invoked as `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`
  in `ci.yml` (step `readme-lint`) and in `scripts/verify-all.sh` line 104. `Tests` is not in
  either invocation. Plan-recorded baseline at `0d97c0e0a`: `bash scripts/readme-lint.sh Tests`
  exits 1 (5 missing READMEs, 12 broken references, 5 new stale dates, 4 new missing dates).
- `check-paper-definitions.sh`: the `ci.yml` step comment states the runner takes the
  skip-and-report-neutral path because the paper is in another repository. The report measured
  exit 1 locally; not re-run here.

## 11. CI cost

Source: `gh run list --workflow ci.yml --limit 10 --json databaseId,conclusion,headBranch,createdAt,event`
then `gh run view <id> --json jobs`, step duration = `completedAt - startedAt`, whole seconds.
Three runs read:

- **A** = run `46835436072`, 2026-12-02, pull request, head `7b08b413d`
- **B** = run `45964706775`, 2026-11-27, push to `main`, head `f0ea79bbc`
- **C** = run `45520668388`, 2026-11-25, push to `main`, head `72a375eea`

| Step | A (s) | B (s) | C (s) |
|---|---:|---:|---:|
| Build, test, and lint with Lean (lean-action; one step, not separable into build/test/lint) | 1676 | 2479 | 294 |
| Compile `lean_exe` roots | 99 | 130 | 104 |
| Compile BimodalTools | 5 | 6 | 5 |
| Compile BimodalToolsTest | 44 | 69 | 56 |
| Compile BimodalLib | 62 | 87 | 70 |
| Compile BimodalLibTest | 19 | 32 | 24 |
| `library-index.sh --no-build --check` | 12 | 18 | 15 |
| `check-evidence-probes.sh` | 407 | 586 | 499 |
| `check-module-invariants.sh --no-build` | 29 | 53 | 43 |
| `check-copyright-headers.sh --strict` | 13 | 17 | 15 |
| `check-header-attribution.sh --strict` | 5 | 8 | (step absent) |
| `readme-lint.sh` | 12 | 17 | 12 |
| `check-metalogic-cycles.sh` | 1 | 0 | 0 |
| `typst-sync-check.sh` | 15 | 23 | 20 |
| `check-paper-definitions.sh` | 0 | 0 | 0 |
| `mk_all --lib FormalSystem --check` | 14 | 21 | 17 |
| `lint-style` | 4 | 6 | 6 |

Facts that bound what these figures mean:

- The lean-action step ranges from 294 s to 2479 s across the three runs. The spread is cache
  state (a warm build cache versus a rebuild), which was not confirmed from the logs.
- In all three runs the module-invariants step ran with `--no-build`. `ci.yml` at `b99e269ea`
  runs it in full mode. **No runner-measured figure for the full mode was found in these runs.**
  `docs/development/CI_CD_PROCESS.md` "Runtime Budget" carries about 4m37s, locally measured
  [CARRIED-UNVERIFIED: docs/development/CI_CD_PROCESS.md "Runtime Budget"]. The plan measured
  `--no-build` at 1m23s wall on this workstation.
- `check-proof-mode-error-coverage.sh` appears in none of the three runs (the step postdates
  them). Runner cost: not measured. The report measured 0.14 s locally.
- `check-evidence-probes.sh` is the most expensive check step in every run (407-586 s), more than
  all other check steps combined.
- Runs A and B concluded `failure` at `Report results`; the per-step durations are still those of
  steps that ran to completion.
- Not measured locally in this dispatch, by plan instruction: `lake build`, the full
  `check-module-invariants.sh`, `check-evidence-probes.sh`.

This contradicts the report's statement that no gate has a runner-measured cost on record: the
runner record exists and was read; it is `docs/development/CI_CD_PROCESS.md` whose
"Actions-measured" column is unfilled.

## 12. Stale documents outside the three landing files (packet input)

- `docs/development/CI_CD_PROCESS.md`: "Typical CI runtime: 7-10 minutes" for build/test/lint is
  below runs A and B (28 and 41 minutes for that step) and above run C (5 minutes); its Runtime
  Budget "Actions-measured" column reads `(pending)`; the report notes its copyright-header step
  description shows a one-root command that `ci.yml` does not run.
- `Tests/BimodalTest/README.md`, `Tests/BimodalToolsTest/README.md`: carried from the report, not
  re-read here [CARRIED-UNVERIFIED: reports/01_testing-infrastructure-audit.md "Landing-document discrepancies"].
