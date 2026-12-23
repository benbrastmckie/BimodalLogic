# Testing Standards

This document states what a green run of the test suite and of each CI check certifies, the five
rules a new test or gate must meet, and where the existing suite stands against them.

The rules bind **new** tests and gates. The audit tables record the standing of what already
exists; a row that fails a rule is known debt, not a licence to add more of the same.

## 1. What a Green Run Certifies

`lakefile.toml` sets `testDriver = "BimodalTest"`, and `BimodalTest` is a library, not an
executable. `lake test` therefore builds that library and reports success when it elaborates.
Nothing is executed after the build. A test "runs" only in the sense that the elaborator reaches
it, so a test asserts something only if a wrong answer makes elaboration fail.

Three consequences:

- `lake test` covers `BimodalTest` alone. The other two test libraries, `BimodalToolsTest` and
  `BimodalLibTest`, are built by their own steps (`lake build BimodalToolsTest --wfail`,
  `lake build BimodalLibTest --wfail`), and those steps certify the same thing: the library
  elaborates with no warnings.
- A green build is not by itself evidence that any test asserted anything. An `#eval` that prints
  a failure tally, an `example` whose goal is `True`, and a test left as a comment all build
  green whatever the code under test does.
- The question to ask of every test is the one section 2 is organised around: which change to
  the code under test would turn this red?

The commands, as CI invokes them:

```bash
lake test                            # builds BimodalTest
lake build BimodalToolsTest --wfail
lake build BimodalLibTest --wfail
```

Every test module is reached from its library root (`Tests/BimodalTest.lean`,
`Tests/BimodalToolsTest.lean`, `Tests/BimodalLibTest.lean`). A test file that no root imports is
compiled by nothing; add the import in the same change that adds the file.

## 2. The Five Rules

Each rule names one place in the tree that meets it and one that does not, and says how a
reviewer checks a new test or gate against it.

### Rule 1: Derived over Declared

**Requirement.** The expected value of a check is computed from the source it guards, not typed
in beside it. Where an expectation has to be written by hand, the check also states where that
value comes from, so a reader can recompute it.

**Why.** A declared expectation is a second copy of a fact. It agrees with the first copy on the
day it is written and has no reason to keep agreeing. The same holds for the *scope* of a check:
a list of roots or files typed into an invocation leaves out whatever was added afterwards.

**Meets it.** `scripts/library-index.sh` with `--check` regenerates the index from the rows of
the library and fails on any difference from the committed `BimodalLib/INDEX.md`. No one
maintains the expected text.

**Does not.** `Tests/BimodalTest/Metalogic/Decidability/TableauConformance.lean` records, for
each formula, the verdict the engine produces beside the verdict semantics requires. The second
column is typed by hand, and nothing recomputes it.

**Review check.** For each expected value, ask where it came from. "Regenerated" or "computed by
an independent procedure" passes. "I ran it and copied the output" passes only for a pin whose
purpose is to detect change (see Rule 5), and then the test must say so.

### Rule 2: Negative Control Required

**Requirement.** Every check is shown to fire. A test that a tactic, command or function accepts
good input is paired with one showing it refuses bad input. A gate carries an input that must
fail, exercised on every run, or is built so that a missing finding is itself a failure.

**Why.** A check that cannot fail and a check that passes look the same in a build log. Without
a control, a filter that silently matches nothing reports the same green as a filter that
matched everything and found it clean.

**Meets it.** `Tests/BimodalLibTest/` tests each command of the library in both directions: that
it accepts what it should, and that it fails with a pinned message on what it should not. The
files under `Tests/BimodalLibTest/Fixtures/` exist to be rejected. Among the gates,
`scripts/check-metalogic-cycles.sh` asserts that the measured set of upward imports *equals* its
allowlist, so a shortfall fails as a surplus does, and it treats a cycle count of zero as a
finding. Several checks in `scripts/check-module-invariants.sh` run a fixture self-test before
the real scan and fail when a fixture is misjudged.

**Does not.** `Tests/BimodalTest/Semantics/SemanticPropertyTest.lean` and the other two property
files contain no property that is expected to be refuted, so nothing shows that the generator
reaches the inputs a property depends on. `scripts/readme-lint.sh` has no input that must fail.

**Review check.** Ask for the input on which the new check is red, and confirm it is exercised
by the build or by the gate's own run, not by hand.

The forms a control takes in a test file:

```lean
import FormalSystem.Syntax.Formula

open FormalSystem.Syntax

-- A refusal: the build fails if the rejected step starts to succeed.
example : True := by
  fail_if_success (have : Formula.bot = Formula.bot.box := rfl)
  trivial
```

An `example : True` is sound when, as here, the proof carries an assertion that can fail. It is
vacuous when the proof only binds terms and closes the goal (see Rule 5). For a command or
tactic that reports an error, pin the message with `#guard_msgs`.

A test that is known to fail is kept as a pinned expectation of that failure, not as a comment.
A commented-out test asserts nothing in either direction: when the underlying capability
changes, nothing notices.

### Rule 3: Generated or Sampled Inputs Where an Input Space Exists

**Requirement.** When the thing under test is a function or procedure over a type with many
inhabitants (formulas, contexts, codec payloads), hand-chosen rows are supplemented by generated
or sampled inputs. The sampled property is a property of a project definition, and it is not one
that holds by `rfl`.

**Why.** Hand-chosen rows cover the cases the author thought of. An input space has more.

**Meets it.** `Tests/BimodalTest/Syntax/FormulaPropertyTest.lean` samples `Formula` through the
generator in `Tests/BimodalTest/Property/Generators.lean` and checks properties of `complexity`
and `reflectTime` on each sample.

**Does not.** `Tests/BimodalTest/Semantics/SemanticPropertyTest.lean` samples `Int` and checks
arithmetic and order facts about it; no semantic definition of the project is under test.
`Tests/BimodalTest/Automation/ProofSearchTest.lean` exercises a search procedure over formulas on
hand-listed formulas only.

Sampling is the weaker tool where a proof is available. The round-trip law of the canonical wire
codec is a theorem (`BimodalTools/CanonicalWire/RoundTrip.lean`), and its test file instantiates
that theorem on chosen rows; a sampled round trip would add nothing there.

**Review check.** If the function under test takes a `Formula`, a `Context` or another generated
type, ask why the test does not sample it. If it does sample, check that the property mentions a
project definition and is not definitional.

`PROPERTY_TESTING_GUIDE.md` gives the mechanics: the generators that exist, the call shape, the
fixed seed, and the false-property control that Rule 2 requires of a property file.

### Rule 4: Ratchet over Allowlist

**Requirement.** A committed baseline or allowlist can only tighten. An entry that matches
no live finding fails the check, so the list cannot accumulate rows that silently
re-admit a finding later. An entry records an exact count or an exact identity, not a pattern.

**Why.** A list whose stale rows are merely reported grows in one direction. Each stale row is a
standing exemption for a finding that does not currently exist, and the next person to introduce
that finding inherits it without review.

**Meets it.** `scripts/debug-artifact-allowlist.txt`, enforced by check C27 of
`scripts/check-module-invariants.sh`: each entry carries an exact per-file count and a reason,
and an entry whose file has fewer directives than recorded, or none, fails.
`scripts/check-proof-mode-error-coverage.sh` is bidirectional in the same way: one reviewed row
per site, one site per row, and a stale row fails.

**Does not.** `scripts/readme-date-baseline.txt` under `scripts/readme-lint.sh`: a row that
matches no live finding is printed as a candidate for pruning and does not affect the exit
code.

**Review check.** Delete the finding an entry excuses and run the gate. It must go red until the
entry is removed.

### Rule 5: Output-Pinning over Success-Only

**Requirement.** A test fixes a property of what the code produced: a value, a message, an axiom
profile, a refusal. That the code elaborated, or ran to completion, is not a test result.

**Why.** Elaboration-only tests certify that names resolve and types line up. They keep passing
when the function returns a different answer.

**Meets it.** `Tests/BimodalTest/Metalogic/KTypeSummaryAxiomTest.lean` pins the axiom profile of
each headline theorem with `#guard_msgs` over `#print axioms`, so a profile that moves is a red
build. `Tests/BimodalTest/Metalogic/Decidability/TableauConformance.lean` pins the engine's
printed verdict tables, the known-wrong rows included, and its header states the principle: a
green build is not adequacy evidence for a calculus.

**Does not.** `Tests/BimodalTest/Automation/ProofSearchTest.lean` runs searches inside `#eval`
blocks that count failures, print the count and return; nothing reads the count.
`Tests/BimodalTest/Integration/ComplexDerivationTest.lean` states its tests as `example : True`,
binding derivations with `let` and closing the goal with no assertion about them.

**Review check.** Change the expected answer in your head. If the test would still pass, it pins
nothing.

The asserting forms, each of which fails the build on a wrong value:

```lean
import FormalSystem.Syntax.Formula

open FormalSystem.Syntax

-- A value pinned at elaboration time.
#guard (Formula.atomS "p").box.complexity == 2

-- A printed value pinned with its message.
/-- info: 2 -/
#guard_msgs in
#eval (Formula.atomS "p").box.complexity

-- An `IO` test over a table of rows: it throws when any row is wrong.
#eval show IO Unit from do
  let rows := [((Formula.atomS "p").box, 2), (Formula.bot, 1)]
  let failed := rows.filter fun (φ, n) => φ.complexity != n
  unless failed.isEmpty do
    throw (IO.userError s!"{failed.length} complexity row(s) wrong")
```

A bare `#eval` that prints is not on this list. Under `Tests/` it is the same defect as under
`FormalSystem/` (section 4): a changed value scrolls past in the log with the build green.

A benchmark is not a test. Timing output cannot be pinned, so a benchmark either pins its
non-timing outputs or is defined without being evaluated at elaboration time, as
`Tests/BimodalTest/ProofSystem/DerivationBenchmark.lean` is.

## 3. Organization and Naming

The test tree, by what each part holds:

```
Tests/
├── BimodalTest.lean          # root of the lake test library
├── BimodalToolsTest.lean     # root; built by its own CI step
├── BimodalLibTest.lean       # root; built by its own CI step
├── BimodalTest/
│   ├── Syntax/               # formulas, contexts, notation, sentence translation
│   ├── ProofSystem/          # axioms, derivations
│   ├── Semantics/            # frames, models, truth
│   ├── Metalogic/            # axiom-profile pins, decision procedures, conformance corpora
│   ├── Theorems/             # derived theorems at chosen instances
│   ├── Automation/           # tactics and proof search; ProofMode/ holds the proof-mode tests
│   ├── Integration/          # cross-module derivations
│   ├── Property/             # Plausible generators (no tests of its own)
│   └── ForMathlib/           # isolated-import smoke check for FormalSystem/ForMathlib/
├── BimodalToolsTest/         # codecs, exporters, dataset tooling
├── BimodalLibTest/           # the results library's commands, in both directions
└── fixtures/                 # committed data files read with include_str
```

Conventions for a new test file:

- A test file is named for the module or feature it tests with a `Test` suffix
  (`FormulaTest.lean`), and property files end in `PropertyTest.lean`. A module that is not a
  file of tests is named for what it is: a probe (`BoxSpreadProbe.lean`), a benchmark
  (`DerivationBenchmark.lean`), a fixture, or a helper.
- A test module imports the specific modules it tests (`import FormalSystem.Syntax.Formula`),
  not a library root.
- Tests live in a namespace under their library and area, for example
  `BimodalTest.Syntax` or `BimodalTest.Syntax.FormulaPropertyTest`.
- `example` takes no name. A test that needs a name, because another test refers to it or
  because `#print axioms` is applied to it, is a `theorem`.
- Each of the three test libraries sets `weak.linter.hashCommand = false` in `lakefile.toml`,
  because `#guard`, `#guard_msgs` and `#eval` are the content of a test file.
- A module docstring says what the file's tests certify. It does not claim a coverage figure:
  no coverage measurement exists in this repository.

A new test library needs a `lean_lib` table in `lakefile.toml` and its own build step in
`.github/workflows/ci.yml`; `Tests/README.md` gives the steps.

## 4. What May Stay in the Library

Library modules under `FormalSystem/` keep only what documents or guards a definition beside it:

- **May stay**: `example`s and `theorem`s that pin a design premise or a definitional fact next to
  the declaration it constrains (`rfl` pins, carrier gates, non-vacuity witnesses, worked
  instances), and usage examples inside docstrings.
- **Goes to `Tests/BimodalTest/`**: every executable probe — a bare `#eval`, a `#check` used as a
  smoke test, a `#guard_msgs in #eval` measurement, a `PASS`/`FAIL` string check, and any section
  labelled as tests or smoke tests. On the way, a bare `#eval` becomes an asserting `#guard`
  (or an `IO` test that throws on failure), pinning the value it actually produced.

A bare `#eval` asserts nothing: a changed value scrolls past in the build log with the build still
green. Check C27 of `scripts/check-module-invariants.sh` enforces the split for directives: every
live `#check`/`#eval`/`#print`/`#reduce`/`dbg_trace` line under `FormalSystem/` must be on
`scripts/debug-artifact-allowlist.txt` with an exact per-file count and a reason. The only entry
is the axiom-audit page `FormalSystem/MainResults.lean`. Probes for any library module belong
in a test module imported by `Tests/BimodalTest.lean`: the generated library root imports every
module under `FormalSystem/`, so no library module is outside the Lake build graph and
`scripts/module-invariants-manifest.txt` is empty.

The rule that a bare `#eval` asserts nothing applies under `Tests/` as well (Rule 5). C27 scans
`FormalSystem/` only, so under `Tests/` the rule is held by review and by this standard, not by
a gate.

## 5. Before Committing a Test

1. State, in the test's docstring or comment, what change to the code under test turns it red.
2. Check the test against the five rules in section 2.
3. Build the library the test belongs to with the command in section 1.
4. If the change adds a test directory or a CI step, add its row to the audit table in
   section 6 in the same change.

What CI runs, in what order and at what cost is documented in `CI_CD_PROCESS.md`.

## 6. Audit Tables

One row per test library area and one per CI stage or gate. A cell reads "not established" where
the audit did not settle the answer; it does not mean "no". The last column lists the rules of
section 2 the row does not currently meet.

The row populations are derived, so a missing row is detectable:

```bash
ls -d Tests/BimodalTest/*/ Tests/*/                        # library table
grep -nE '^\s+(- name|id): ' .github/workflows/ci.yml      # CI table
```

Every directory the first command prints has a row in the library table, and every step the
second prints has a row in the CI table. A change that adds a test directory or a CI step adds
its row.

### Test Libraries

`Tests/BimodalTest/Automation/ProofMode/` is not audited here; the Automation row covers the
rest of that directory.

| Area | A pass certifies | A pass cannot certify | Negative control | Inputs | Output-pinned | Rules not met |
|---|---|---|---|---|---|---|
| `Tests/BimodalTest/Syntax/` | Pinned values of formula functions and notation at chosen rows; the sampled properties of `FormulaPropertyTest.lean` on the samples drawn | Behaviour off the chosen rows and samples; four of the sampled properties are definitional unfoldings | None in the property file; disabled tests are kept as comments | Hand-chosen and sampled | Yes (`#guard`, `rfl`) | [2](#rule-2-negative-control-required), [3](#rule-3-generated-or-sampled-inputs-where-an-input-space-exists) |
| `Tests/BimodalTest/ProofSystem/` | Named axioms and rules type-check at chosen instances | That any non-theorem is underivable; `DerivationPropertyTest.lean` samples `List` subset and membership facts, not derivations | None | Hand-chosen; sampled `List` facts | Statement-pinned only | [2](#rule-2-negative-control-required), [3](#rule-3-generated-or-sampled-inputs-where-an-input-space-exists) |
| `Tests/BimodalTest/Semantics/` | The axiom profile of each pinned theorem; chosen truth evaluations | Anything about the semantics from `SemanticPropertyTest.lean`, which samples `Int` | None | Hand-chosen; sampled `Int` facts | Mixed: axiom profiles pinned, most examples statement-pinned only | [2](#rule-2-negative-control-required), [3](#rule-3-generated-or-sampled-inputs-where-an-input-space-exists) |
| `Tests/BimodalTest/Metalogic/` | The axiom profile of each pinned theorem; the printed verdict tables of the conformance corpora, known-wrong rows included | That the hand-typed "required" verdict is right; behaviour off the corpus | Partial: rows marked `[DEFECT]` pin known-wrong verdicts | Hand-chosen corpus | Yes (`#guard_msgs`) | [1](#rule-1-derived-over-declared), [3](#rule-3-generated-or-sampled-inputs-where-an-input-space-exists) |
| `Tests/BimodalTest/Automation/` (outside `ProofMode/`) | Tactics close chosen goals; refusals where `fail_if_success` is used | The search and benchmark results printed by bare `#eval` blocks in `ProofSearchTest.lean`, `EdgeCaseTest.lean`, `NormalizationTest.lean` and `ProofSearchBenchmark.lean`, which can go wrong with the build green | Where `fail_if_success` or an error pin is used; per file, not established | Hand-chosen | Mixed | [3](#rule-3-generated-or-sampled-inputs-where-an-input-space-exists), [5](#rule-5-output-pinning-over-success-only) |
| `Tests/BimodalTest/Integration/` | The terms and lemmas named in each test elaborate | That the derivation described in a test's docstring exists: tests stated as `example : True` assert nothing about the terms they bind; no `#guard` or `#guard_msgs` in the directory; disabled tests are kept as comments | None | Hand-chosen | No | [2](#rule-2-negative-control-required), [5](#rule-5-output-pinning-over-success-only) |
| `Tests/BimodalTest/Theorems/` | Each named theorem has the stated type at chosen instances | Anything beyond the statement; there is no computed output to pin | Not applicable to a statement pin | Hand-chosen | Statement-pinned | none recorded |
| `Tests/BimodalTest/ForMathlib/` | The modules under `FormalSystem/ForMathlib/` elaborate under an isolated import and each checked declaration resolves | Correctness of those declarations; that the test module keeps its single import (held by convention, no gate counts it) | None | Hand-chosen | Elaboration-only by design | [2](#rule-2-negative-control-required) |
| `Tests/BimodalTest/Property/` | The generators in `Generators.lean` elaborate | That a generator reaches the constructors a property depends on; the frame generator is constant | None | n/a (it is the generator) | No | [2](#rule-2-negative-control-required) |
| `Tests/BimodalToolsTest/` | Exact JSON and bytes of the codecs and exporters; fixture files byte-pinned through `include_str` | The datasets themselves: no workflow runs the dataset validators or the script tests `scripts/test-move-modules.py` and `scripts/test-sync-dataset-artifacts.py`; `EnumeratorCountsTest.lean` states its expected counts in a docstring beside a bare `#eval` | Yes for the codecs (one negative row per recorded parser defect) | Hand-chosen; round-trip laws are proved in `BimodalTools/` and instantiated here | Yes, with isolated bare `#eval` blocks | [5](#rule-5-output-pinning-over-success-only) |
| `Tests/BimodalLibTest/` | Each library command accepts what it should and rejects, with a pinned message, what it should not | That a command added later is tested (held by convention) | Yes, by design (`Tests/BimodalLibTest/Fixtures/`) | Hand-chosen fixtures | Yes | none recorded |
| `Tests/fixtures/` | Byte identity of the committed data files against the Lean-side expectations | That a consumer outside this repository still agrees | n/a | Hand-chosen | Yes | none recorded |

To recount a construct in an area, for example bare `#eval` lines:

```bash
grep -rnE '^#eval' Tests/BimodalTest/Automation --include='*.lean'
grep -rnE '^\s*example\s*:\s*True\b' Tests/BimodalTest/Integration --include='*.lean'
```

### CI Stages and Gates

Cost is the step duration on the GitHub runner, read from three runs of the workflow dated
2026-11-25 to 2026-12-02 and given as the range across them. Reproduce with:

```bash
gh run list --workflow ci.yml --limit 10 --json databaseId,conclusion,createdAt
gh run view <id> --json jobs          # each step carries startedAt and completedAt
```

| Stage or gate | A pass certifies | A pass cannot certify | Negative control | Baseline kind | Runner cost | Rules not met |
|---|---|---|---|---|---|---|
| lean-action: build (`--wfail`) | `FormalSystem` and `BimodalTest` elaborate with no warnings | Any behaviour not stated as a failing elaboration | n/a | none | 294-2479 s for build, test and lint together; the action is one step and the three are not separable; the spread tracks cache state | none recorded |
| lean-action: test | The same thing as build: `BimodalTest` compiled (section 1) | That any test asserted anything | n/a | none | included above | none recorded |
| lean-action: lint | No Batteries environment-linter finding outside `scripts/nolints.json` | The findings that file grandfathers | Not found | Grandfather list; whether a stale entry fails is not established | included above | [4](#rule-4-ratchet-over-allowlist) not established |
| Compile steps: `lean_exe` roots, `BimodalTools`, `BimodalToolsTest`, `BimodalLib`, `BimodalLibTest` | Each target elaborates; the four library builds with `--wfail` | That an executable links or runs; the `lean_exe` root step has no `--wfail` | n/a | none | 99-130 s, 5-6 s, 44-69 s, 62-87 s, 19-32 s | none recorded |
| `scripts/library-index.sh --no-build --check` | The committed `BimodalLib/INDEX.md` equals a regeneration | That the index content is right | Not found | Derived (regenerate and diff) | 12-18 s | [2](#rule-2-negative-control-required) |
| `scripts/check-evidence-probes.sh` | Each wired probe is tracked by git and compiles | That a probe still refutes what its record says; that every probe on disk is wired (the wired list is typed by hand) | Not found | Hand-maintained list; a wired path that is missing or untracked fails | 407-586 s, the most expensive check step | [1](#rule-1-derived-over-declared), [2](#rule-2-negative-control-required) |
| `scripts/check-module-invariants.sh` | Every check in the script (B0-B3, C1-C38) holds; `MODULE_INVARIANTS.md` catalogues them | Per check; the exit code conflates them, so read a failure by check id | Fixture self-tests in C27, C29-C34, C36-C38 and the declaration-span library; B0 self-tests the archive exclusion; not found for the rest | Mixed: C27, C37 and the certificate inventory fail on a stale row; C5, C11, C12, C13 and C20 report stale rows as "prune them" and pass | 29-53 s with `--no-build`; the full mode the workflow runs has no runner figure in those runs | [2](#rule-2-negative-control-required) (checks without a self-test), [4](#rule-4-ratchet-over-allowlist) (C5, C11, C12, C13, C20) |
| `scripts/check-copyright-headers.sh --strict` | Header shape on the four headed roots | Author identity | Not found | none | 13-17 s | [2](#rule-2-negative-control-required) |
| `scripts/check-header-attribution.sh --strict` | No unreviewed author candidate | That a waiver is right; co-authors recorded only in a commit trailer | Not found | Waiver rows keyed to a header stamp: a row whose header changed since review fails; a row for a pair that has stopped being a candidate is never visited | 5-8 s | [2](#rule-2-negative-control-required) |
| `scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` | README presence and link resolution under the three roots named | Anything under `Tests/`: the roots are typed into the invocation and `Tests` is not among them; `bash scripts/readme-lint.sh Tests` exits 1 | Not found | Date baseline; stale rows printed as pruning candidates, exit code unaffected | 12-17 s | [1](#rule-1-derived-over-declared), [2](#rule-2-negative-control-required), [4](#rule-4-ratchet-over-allowlist) |
| `scripts/check-metalogic-cycles.sh` | Exactly one directory cycle; the upward-import set equals the allowlist | The intent behind an allowlisted edge | Structural: surplus, shortfall, a stale row and a zero cycle count each fail | Equality | 0-1 s | none recorded |
| `scripts/typst-sync-check.sh` | Five checks on `typst/`: four drift checks against the Lean source (name resolution over non-comment text, count freshness, machine appendix, code environment) and the judged-adjudication ledger, whose rows must be well-formed, attached to a live reviewer prompt, and free of a `FAIL` on a blocking rule | That the prose is right; that a recorded verdict is correct; that every prompt has a verdict or that a verdict's text is unchanged (the ledger check runs without `--strict`, so `PENDING` and `STALE` are reported and do not fail) | Partial. Two fixtures run on every invocation and fail the check when misjudged: Check 1's comment-stripping fixture (a comment-only span must yield no candidate, a prose span one) and `scripts/typst-judged-ledger.sh`'s self-test (one fixture per state and per malformation, each asserting the state and the exit code). Name resolution itself and Checks 2-4 have no input that must fail | Derived (regenerate and diff); a name whitelist whose staleness handling is not established; ledger rows hashed against the content they judge, so an edited section reports `STALE` and a renamed heading `ORPHAN` | 15-23 s on the dated runs, which do not include the ledger check; that check takes under a second locally | [2](#rule-2-negative-control-required) |
| `scripts/check-paper-definitions.sh` | On the runner: that the record file parses. The paper lives in another repository, so the step prints `SKIP (neutral)` and exits 0 | Drift between the paper and the record, on the runner, ever | Manual only: `--against COMMIT` checks against a known-drifted commit; no step uses it | Pinned hashes in `docs/reference/paper-definitions-of-record.md` | 0 s | [2](#rule-2-negative-control-required) |
| `scripts/check-proof-mode-error-coverage.sh` | One reviewed manifest row per diagnostic site and one site per row | That a row's disposition is the right judgement | Structural: a stale row fails | Bidirectional manifest | not measured (the step is absent from those runs) | none recorded |
| `lake exe mk_all --lib FormalSystem --check` | The generated library root is current | — | Not established | Derived | 14-21 s | none recorded |
| `lake exe lint-style` and two shell guards | The Mathlib text linters report nothing; no Lean file is executable; no two paths differ only by case | What the Unicode linter would report (it is switched off) | Not established | `scripts/nolints-style.txt`, empty | 4-6 s | none recorded |

## References

- [Property Testing Guide](PROPERTY_TESTING_GUIDE.md)
- [CI/CD Process](CI_CD_PROCESS.md)
- [Module Invariants](MODULE_INVARIANTS.md)
- [LEAN Style Guide](LEAN_STYLE_GUIDE.md)
- [Module Organization](MODULE_ORGANIZATION.md)
- [Quality Metrics](QUALITY_METRICS.md)
