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
4. If the change adds a gate, add its row to the audit table in the same change.

What CI runs, in what order and at what cost is documented in `CI_CD_PROCESS.md`.

## References

- [Property Testing Guide](PROPERTY_TESTING_GUIDE.md)
- [CI/CD Process](CI_CD_PROCESS.md)
- [Module Invariants](MODULE_INVARIANTS.md)
- [LEAN Style Guide](LEAN_STYLE_GUIDE.md)
- [Module Organization](MODULE_ORGANIZATION.md)
- [Quality Metrics](QUALITY_METRICS.md)
