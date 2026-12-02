# Tests

This directory contains the test libraries for the formal logic theories and the data files they
read.

The methodology is in [`docs/development/TESTING_STANDARDS.md`](../docs/development/TESTING_STANDARDS.md):
what a green run certifies, the five rules a new test must meet, and an audit table with a row
for every directory below. Read its section 2 before adding a test. Property-based tests follow
[`docs/development/PROPERTY_TESTING_GUIDE.md`](../docs/development/PROPERTY_TESTING_GUIDE.md).

## Structure

| Path | Description |
|------|-------------|
| `BimodalTest.lean` | Root module of the `BimodalTest` library; imports every module under `BimodalTest/` |
| `BimodalTest/` | Tests for Bimodal TM logic |
| `BimodalToolsTest.lean` | Root module of the `BimodalToolsTest` library |
| `BimodalToolsTest/` | Tests for the `BimodalTools` library (dataset tooling, the canonical wire codec, the source-sentence codec) |
| `BimodalLibTest.lean` | Root module of the `BimodalLibTest` library |
| `BimodalLibTest/` | Tests for the `BimodalLib` library (fragments, the theorem registry and its check, pairing, the index, the conservativity-edge table, the proof-fragment check) |
| `fixtures/` | Committed data files a test reads with `include_str`, or that a consumer outside this repository compares against. Distinct from the repository-root `data/`, which is gitignored in its entirety and so cannot hold a shared artifact — see `fixtures/README.md` |

## BimodalTest

Tests for the `FormalSystem` library, by area:

- `Syntax/` - Formula, context and notation tests
- `ProofSystem/` - Axiom and derivation tests
- `Semantics/` - Frame, model and truth tests
- `Metalogic/` - Axiom-profile pins, decision procedures, conformance corpora
- `Theorems/` - Derived theorems at chosen instances
- `Automation/` - Tactic and proof-search tests
- `Integration/` - Cross-module derivations
- `Property/` - Plausible generators used by the property tests
- `ForMathlib/` - Isolated-import smoke check for `FormalSystem/ForMathlib/`

## Running Tests

```bash
lake test                            # builds BimodalTest
lake build BimodalToolsTest --wfail
lake build BimodalLibTest --wfail
```

`lake test` covers `BimodalTest` only. `lakefile.toml` names that library as the test driver, so
the command builds it and succeeds when it elaborates; nothing is executed afterwards. The other
two libraries are outside the test driver and are built by their own commands, which is how
`.github/workflows/ci.yml` invokes them.

A test therefore asserts something only if a wrong answer makes elaboration fail. See section 1
of the standard.

## Adding Tests for a New Theory

1. Create `Tests/NewTheoryTest/` directory
2. Create `Tests/NewTheoryTest.lean` as the root module, importing every test module
3. Add a `lean_lib` table for `NewTheoryTest` to `lakefile.toml`. The
   `weak.linter.hashCommand = false` option is required: `#guard`, `#guard_msgs` and `#eval`
   are the content of a test file, and the three existing test libraries all set it.
   ```toml
   [[lean_lib]]
   name = "NewTheoryTest"
   srcDir = "Tests"
   leanOptions = {pp.unicode.fun = true, autoImplicit = false, weak.linter.hashCommand = false}
   ```
4. Add a build step to `.github/workflows/ci.yml`. `lake test` does not reach a new library, so
   without this step nothing in CI compiles it:
   ```yaml
   - name: Compile NewTheoryTest
     run: |
       set -euo pipefail
       lake build NewTheoryTest --wfail
   ```
5. Add a row for the new directory to the audit table in the standard.

*Last verified: 2026-12-02*
