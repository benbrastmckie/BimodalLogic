# Implementation Plan: Task #963

- **Task**: 963 - proof_mode_nested_intro_patterns
- **Status**: [IMPLEMENTING]
- **Effort**: 9.75 hours
- **Dependencies**: None outstanding (947, 951, 954 completed; the Perpetuity adequacy gate's RE-PLAN verdict is resolved by the recorded decision in `.decisions.json`)
- **Research Inputs**: `specs/963_proof_mode_nested_intro_patterns/reports/02_nested-pattern-grammar-design.md` (primary), `specs/963_proof_mode_nested_intro_patterns/reports/01_nested-intro-patterns-research.md`
- **Artifacts**: plans/02_nested-pattern-elaboration.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `8d2c3af256f6981e45e5dc53fa8ba2957e981692` (branch `dev/m7-ladder-continuation`) — every measured gate baseline below was taken here

## Overview

Give `lcases` and `lintro` a recursive pattern grammar (`lpat`: a name, an anonymous `_`,
conjunction destructuring `⟨…⟩`, disjunction splitting `(… | …)`, nested to any depth) elaborating
entirely onto rules already in the tree — `andFst`/`andSnd`, `orCases`, `deductionTheorem`,
`nameProof` — and close the measured `lcases` defect in which a `▽` fact opens two nonsense
branches instead of refusing. The benefit claimed is **destructuring capability and a correct
refusal at the Boolean pattern boundary**, never script length: the adequacy gate's measured
finding is that composition, not the rule set, is the binding constraint, and nothing in this plan
claims otherwise.

The work is Boolean-pure by construction. Every source file it touches is the Boolean elaborator
module, the Boolean guide page, two test files under `Tests/BimodalTest/Automation/ProofMode/`, the
diagnostic-coverage manifest, two generated surfaces, and two records/docs files. No modal or
temporal source file is edited, and no modal or temporal operator is named by any new predicate.

### Research Integration

- The **grammar** is taken verbatim from the research report's compiled prototype: a
  `declare_syntax_cat lpat` with four productions, the legacy two-ident `lcases … as h₁ h₂` syntax
  retained beside a new nested alternative, and `lintro`'s `ident` slot widened in place. The
  prototype measured no parser ambiguity and correct dispatch for nine accepted forms.
- The **refusal predicate** is taken verbatim: accept when the formula's syntactic head is the
  operator's own declaration, else accept the unification fallback only when neither extracted
  argument is `bot`. It names `and`, `or` and `bot` and nothing else, which is what makes the
  refusal Boolean-family work.
- The research's **scope limit is load-bearing and honoured**: the predicate guards the `and`/`or`
  probes in the cases path only. `introduce` stays on plain `operatorArgs?`, because `◇A`, `¬A` and
  `▽A` each match `imp` with a `bot` consequent and the pinned `lintro hbox` scripts in
  `ModalTemporalBooleanTest` P2/P4/P5 depend on that match.
- The research reduced the conjectured six diagnostic sites to **four**: `⟨a⟩` and `(a)` are parse
  errors by construction, and `_` is meaningful in a disjunction branch. The plan budgets four.
- The research's **ordinal hazard** is honoured: `casesProof`'s two existing coverage ordinals
  (1 UNREACHABLE, 2 COVERED) must not move, so every new `throwError` lands in a new `private def`
  and no site is inserted into an existing declaration's body.

**One planning judgment call the research left open, resolved here.** The research recommends both
"refuse the degenerate match, guarding the `and`/`or` probes only" and "leave `casesProof`'s body
untouched" — which are in tension, because the measured defect is in the *legacy* `lcases` path and
a dedicated message naming `lsometimes cases` needs its own `throwError`. Resolution: the
degenerate check lands as its own new `private def` (`refuseDegenerateCases`) carrying the one new
site, and `casesProof` gains a *call* to it ahead of its `and`/`or` probes. A call adds no
`throwError` site, so `casesProof`'s ordinals stay fixed while both the legacy and the nested path
get the dedicated message.

### Prior Plan Reference

No prior plan. `plans/` was empty at authoring time; this is the task's first plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no roadmap flag is set, so no roadmap
consultation was performed. The milestone context this record sits in is
`records/proof-mode.md`'s M6b, which Phase 6 reconciles.

## Goals & Non-Goals

**Goals**:

- `lcases` accepts a nested `lpat` pattern — conjunction and disjunction destructuring to any
  depth, with an anonymous `_` form — beside its retained two-ident syntax.
- `lintro` accepts the same `lpat` pattern, its existing `lintro h` form unchanged.
- A `▽` fact (and a double negation) is **refused** at the `lcases` boundary with a message naming
  `lsometimes cases` as the route, instead of opening two nonsense branches.
- Four new `throwError` sites, each with a reviewed manifest row and a Tier-A `#guard_msgs` fixture,
  leaving `scripts/check-proof-mode-error-coverage.sh` at zero uncovered sites.
- Acceptance tests for every pattern shape, and a guide section on
  `docs/user-guide/proof-mode/boolean.md`.
- Every existing acceptance test passes unchanged.

**Non-Goals**:

- **Item 4's temporal brief** — the core `ltemporalIntro` accepting every scope kind the chain
  names, and `keeping` becoming the default. The recorded decision assigns it to a separate
  temporal-family record; Phase 6 files that record's *entry*, and nothing in this plan implements
  it.
- Any edit to a modal or temporal source file, or any predicate naming a modal or temporal operator.
- Extending the degenerate-branch refusal to `lintro`'s `imp` probe (measured to break
  `ModalTemporalBooleanTest` P2/P4/P5).
- Adding any derivation rule. Every pattern node elaborates onto rules that already exist.
- Creating the follow-up temporal task itself — that is a `/task` operation, outside a plan's remit.
  Phase 6 files its record entry so the task can be created against it.
- Any claim of a script-length or brevity benefit.
- Repairing the two pre-existing `check-module-invariants.sh` failures (C5, C16). They are outside
  this task's file scope; see Recorded Gate Baselines.

## Recorded Gate Baselines

Measured at the starting commit `8d2c3af25` during this planning dispatch. A criterion below is
absolute only where the gate was measured green here.

| Gate | Measured verdict at `8d2c3af25` | Criterion shape permitted |
|---|---|---|
| `bash scripts/typst-sync-check.sh --counts-only` | **green** — `MISMATCH_COUNT=0`, exit 0 | absolute |
| `bash scripts/check-proof-mode-error-coverage.sh` | **green** — `RESULT: PASS`, 185 sites, 127 COVERED / 57 UNREACHABLE / 1 DYNAMIC, **0 uncovered** | absolute, with the site total allowed to rise by the sites that phase adds |
| `bash scripts/check-module-invariants.sh --emit-inventory --check` | **green** — `PASS INV` | absolute |
| `bash scripts/check-module-invariants.sh` (full) | **RED** — exactly two FAIL groups: **C5** (4 unresolved module paths: `BimodalLib/INDEX.md:299`, `:305`, `:310`, and `docs/development/proof-mode-adequacy-perpetuity.md:291`) and **C16** (env_linter batch above the pinned ceiling in `scripts/c16-roots-baseline.txt`) | **per-check only**: the FAIL set is still exactly `{C5, C16}` and C5's unresolved count is still 4. Never a bare "the gate passes" |

The fourth row matters for Phase 6, which edits
`docs/development/proof-mode-adequacy-perpetuity.md` — a file already holding one of C5's four
findings, at line 291, far from the section Phase 6 touches. That finding is **expected to remain**;
do not repair it, and do not read its persistence as a regression.

## Coupled Generated Surfaces

Two generated surfaces derive from Lean line counts, and they are **not** equally deferrable.

- **`typst/generated/status.typ`** carries `formalsystem-line-count` and `tests-line-count`, and
  `.githooks/pre-commit` blocks any commit whose staged set touches a `.lean` path while it has
  drifted. It **cannot** be deferred to a reconciliation phase: every phase that moves a `.lean`
  line count declares it in that phase's own `Files to modify` and regenerates it in that same
  phase. This covers Phases 1, 2, 3 and 4 — including Phase 3, which touches only `Tests/`,
  because `tests-line-count` moves too.
- **`README.md`**'s generated inventory block (`dir=FormalSystem rows=totals`) carries the live
  file/line/comment totals and is checked later by `check-module-invariants.sh`'s `INV` check, not
  by the commit hook. It is declared and regenerated in the same phase as the change anyway, for
  Phases 1, 2 and 4 (the phases touching `FormalSystem/**`). Phase 3 does not move it.

Regeneration commands, in order, in a phase that moved Lean lines:

```bash
bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
bash scripts/typst-sync-check.sh --fix
bash scripts/check-module-invariants.sh --emit-inventory   # Phases 1, 2, 4 only
```

Never a bare `lake` call — `lean4.md` requires every `lake` invocation to route through the build
guard. Stage only the generated files this phase's own change moved; `BimodalTools/README.md` and
`Tests/BimodalToolsTest/README.md` were already dirty from a concurrent writer at the starting
commit and must not be staged by any phase here.

## Standing Constraints for Every Phase

- **No new rule.** Every pattern node elaborates onto `andFst`, `andSnd`, `orCases`,
  `deductionTheorem` and `nameProof`. If a node seems to need a new rule, stop and mark the phase
  `[BLOCKED]` rather than adding one.
- **`FormalSystem/Theorems/` must not import `FormalSystem/Automation/`.** Nothing in this plan adds
  an import in that direction; all elaborator work is inside `Automation/ProofMode/Boolean.lean`.
- **Native constructors only.** Nothing semantic may stand in for a derivation.
- **Ordinals are frozen.** Never insert a `throwError` into an existing declaration's body. Each new
  site lives in a new `private def`.
- **C26 naming.** New `def`s use lowerCamelCase with no non-trailing underscore; a trailing `?` is
  fine (`operatorArgs?` is the in-tree precedent).
- **Authorship headers need no edit.** `Boolean.lean`, `ErrorTest.lean` and `BooleanTest.lean` all
  already carry `Authors: Tanner Duve, Benjamin Brast-McKie`. Do not churn them.
- **No task-number references** in `records/**`, `docs/**`, `FormalSystem/**` or `Tests/**` — cite
  record slugs, filenames and section headings instead.
- **`--wfail`**: a linter warning is a CI failure. Treat warning and error identically when judging
  a phase green.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The degenerate-`bot` test is a structural proxy; a future derived operator could unfold to a genuine disjunction with a literal `⊥` branch | M | L | The syntactic-head arm exempts anything the user writes as `or`; for a derived operator refusal is the conservative direction. The research's namespace sweep is reproducible as a regression probe |
| `¬¬A` also changes from matching to refused, and no test exercises it, so a user script outside the tree could break | M | M | Name the double-negation case in the refusal message *and* in the guide section, so the change is discoverable from the diagnostic (Phases 1 and 5) |
| A nested `|` of depth *d* yields 2^*d* branch goals, making a deep pattern expensive and its failures hard to read | M | M | State the multiplication explicitly in the guide section; keep the engine depth-first left-to-right so `·` structure matches the pattern's shape (Phases 2, 5) |
| A new diagnostic appended later shifts a sibling site's ordinal within the same new declaration | H | L | One diagnostic per `private def`; re-run the coverage gate in the same phase as any site addition |
| `typst/generated/status.typ` drift blocks the commit of the phase that caused it | H | H if unscheduled | Declared and regenerated in-phase for Phases 1–4; see Coupled Generated Surfaces |
| Phase 5's guide prose introduces a new C5 unresolved-module-path finding by writing a dotted capitalized name that resolves to nothing | M | L | After the edit, re-run `check-module-invariants.sh` and confirm C5's count is still 4 and names no new file |
| Phase 6's edit to `proof-mode-adequacy-perpetuity.md` is misread as licence to adjust a measured figure | H | L | Phase 6 changes one record-pointer paragraph only. No table, count, or verdict is touched; the file's `## Verdict: RE-PLAN` line stays as it is |
| The legacy two-ident `lcases` form is desugared away "for cleanliness" | H | L | It is retained deliberately: its formula-directed polymorphism has no single nested-pattern equivalent, and leaving `casesProof` in place keeps its two ordinals stable. Plan-compliance rules forbid substituting an alternative decomposition |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 6 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 |
| 4 | 5 | 2, 4 |
| 5 | 7 | 1, 2, 3, 4, 5, 6 |

Phases within the same wave can execute in parallel. Note that 3 and 4 both regenerate
`typst/generated/status.typ`; if they are run in parallel, the later one re-runs `--fix` after the
other's Lean change has landed.

---

### Phase 1: Degenerate-match refusal at the `lcases` boundary [COMPLETED]

**Goal**: A `▽` fact (and a double negation) is refused by `lcases` with a message naming
`lsometimes cases`, instead of opening two nonsense branches. Every other formula shape any test
exercises keeps its current verdict.

**Tasks**:

- [x] Add `private def booleanOperatorArgs?` to `FormalSystem/Automation/ProofMode/Boolean.lean`,
      in the shape the research report records: accept when `formula.getAppFn.constName?` equals the
      operator's own declaration (the user wrote it); otherwise take `operatorArgs?`'s unification
      result and return `none` when either extracted argument's head constant is `bot`. It names
      `and`, `or` and `bot` and no other operator. It throws nothing.
- [x] Add `private def refuseDegenerateCases`, carrying the **one new `throwError` site** for this
      phase. It fires when the source formula's `and` and `or` probes both fail under
      `booleanOperatorArgs?` *but* plain `operatorArgs?` would have matched `or` with a `bot`
      argument — i.e. exactly the degenerate case. Its message names the `▽` route
      (`lsometimes cases`) **and** the double-negation case, per the Risks table.
      *(deviation: altered — the plan's two sentences conflict: a call sited ahead of the probes
      with only the plain-`or`-plus-`bot` test refuses a written `A ⋁ ⊥` (measured). The predicate
      now implements the plan's own stated firing condition — both `booleanOperatorArgs?` probes
      fail AND plain `operatorArgs?` matched `or` with a `bot` argument — which satisfies both
      sentences and restores the research report's measured verdict table)*
- [x] In `casesProof`, replace the two `operatorArgs? … \`and`/`\`or` probe calls with
      `booleanOperatorArgs?` calls, and insert a *call* to `refuseDegenerateCases` ahead of them.
      Add no `throwError` to `casesProof`'s body — its ordinals 1 and 2 must not move.
- [x] Leave `introduce` on plain `operatorArgs?`. Do not touch its `imp` probe.
- [x] Add the reviewed manifest row to `scripts/proof-mode-error-coverage-manifest.txt` in the
      six-field grammar: `Boolean.lean | refuseDegenerateCases | 1 | COVERED |
      Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean | <the message template>`.
- [x] Add the Tier-A fixture to `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`, preceded by
      `-- @site: Boolean.lean#refuseDegenerateCases#1`, pinning the exact message with
      `#guard_msgs` over an `lcases` on a `▽` fact.
- [x] Regenerate the two coupled surfaces per Coupled Generated Surfaces (guarded build, then
      `typst-sync-check.sh --fix`, then `--emit-inventory`).
      *(deviation: altered — `--emit-inventory` regenerates `FormalSystem/Automation/ProofMode/README.md`
      as well as `README.md`; both are its mechanical output and both are staged)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: `scripts/check-proof-mode-error-coverage.sh` is the specific covering check
— it resolves the new `@site` tag against the live source, asserts the pinned message still
fullmatches, and asserts `casesProof`'s two existing ordinals still resolve — and a scoped guarded
build of `BimodalTest.Automation.ProofMode` covers the pinned `△`/`iff`/`lintro hbox` behaviour that
this predicate could move; a `local` tier would check neither cross-file surface.

**Scope Hypothesis**: exactly two formula shapes change verdict (`▽φ` and `¬¬φ`), and no existing
test's verdict moves, because every `lcases` call site in the test tree is on `A.or B`, `A.and B`,
`A.always` or a bare atom. Confirm by (a) the scoped build of the whole
`BimodalTest.Automation.ProofMode` module passing with no edit to any existing test, and (b)
re-running the research report's own old-vs-new comparison probe over the ten shapes it tabulates.
Treat the "every call site" claim as a hypothesis: re-run
`grep -rn "lcases " --include=*.lean Tests/ FormalSystem/` and read each hit, rather than trusting
the authoring-time count of 9.

**Files to modify**:

- `FormalSystem/Automation/ProofMode/Boolean.lean` — add `booleanOperatorArgs?` and
  `refuseDegenerateCases`; swap `casesProof`'s two probe calls and add one call
- `scripts/proof-mode-error-coverage-manifest.txt` — one new COVERED row
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — one new tagged `#guard_msgs` fixture
- `typst/generated/status.typ` — regenerated `formalsystem-line-count` / `tests-line-count`
- `README.md` — regenerated inventory block

**Verification**:

- `bash scripts/check-proof-mode-error-coverage.sh` → `RESULT: PASS`, `uncovered: 0`, total in-scope
  sites `186` (185 baseline + 1 added here).
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode`
  → clean, with no edit to any pre-existing test body. `TemporalTest.lean`'s pinned `△` behaviour
  and `ModalTemporalBooleanTest.lean` P2/P4/P5 pass unchanged.
- A compiled probe shows `lcases` on a `▽` fact reporting the new message, and on a written
  `A ⋁ ⊥`, an `A.iff B` and a `△A` fact behaving exactly as before.
- `bash scripts/typst-sync-check.sh --counts-only` → `MISMATCH_COUNT=0` (green baseline, absolute).
- `bash scripts/check-module-invariants.sh --emit-inventory --check` → `PASS INV` (green baseline,
  absolute).
- `bash scripts/check-module-invariants.sh` → FAIL set still exactly `{C5, C16}`, C5's unresolved
  count still 4 (per-check, against the recorded baseline).

---

### Phase 2: `lpat` grammar and the nested `lcases` elaborator [COMPLETED]

**Goal**: `lcases` accepts a nested pattern to any depth, elaborating onto existing rules, with its
three remaining diagnostic sites covered. The legacy two-ident syntax still reaches `casesProof`
unchanged.

**Tasks**:

- [x] Declare the recursive category in `Boolean.lean`, all four productions together as the
      prototype measured them: `declare_syntax_cat lpat`; `ident`; `"_"`;
      `"⟨" lpat ", " lpat,+ "⟩"`; `"(" lpat " | " lpat,+ ")"`.
      *(deviation: altered — a bare `declare_syntax_cat` adds a `docBlame` finding C16 reports as
      NEW beyond `scripts/nolints.json`; the category carries a `/-- … -/` docstring, which clears
      it. The four productions are declared verbatim as specified)*
- [x] Add a second `lcases` syntax alternative (`lcasesNested`) taking a `term`, `" as "`, and an
      `lpat`, leaving the existing `lcases` declaration byte-for-byte unchanged beside it. Add its
      `elab_rules` arm. Confirm no ambiguity error and that `lcases d as hA hB` still reaches the
      legacy elaborator.
- [x] Add `private def checkDistinctPatternNames` — a pre-pass walking the pattern and collecting
      bound `ident`s, exempting `_`. It carries **one** new `throwError` site: a duplicate name
      within one pattern. This check is required because `nameProof` goes through `MVarId.note`,
      which shadows silently.
- [x] Add `private def conjunctionArgs` — probes the position's formula for `and` via
      `booleanOperatorArgs?` and carries **one** new `throwError` site:
      tuple-against-non-conjunction, interpolating the offending position and the formula found.
- [x] Add `private def disjunctionArgs` — the `or` counterpart, carrying **one** new `throwError`
      site: alternation-against-non-disjunction, same interpolation shape.
- [x] Add `private def applyPattern` — the depth-first worklist over `(goal, proof, pattern)`,
      recursing on the `lpat` syntax directly (no intermediate inductive). An `ident` node calls
      `nameProof`; a `_` node names nothing; a `⟨…⟩` node applies `andFst`/`andSnd` to the same
      proof and pushes two items in the **same** goal, right-nesting a flat tuple of three or more
      against a binary `and`; a `(… | …)` node applies `orCases` against two fresh synthetic mvars,
      replacing the goal with two, and recurses into each branch's goal under `withContext`,
      re-reading its judgment. Left-to-right depth-first ordering must reproduce `casesProof`'s
      current `[leftGoal, rightGoal]` order.
- [x] Add three reviewed manifest rows (one per new site), each anchored to `ErrorTest.lean`.
- [x] Add three Tier-A fixtures in `ErrorTest.lean`, each preceded by its own
      `-- @site: Boolean.lean#<declaration>#1` tag.
- [x] Confirm `⟨a⟩` and `(a)` are **parse** errors, needing no site, no row and no fixture.
      *(measured: "unexpected token '⟩'; expected ','" and "unexpected token ')'; expected '|'")*
- [x] Regenerate the two coupled surfaces.
      *(deviation: altered — `--emit-inventory` also regenerates
      `FormalSystem/Automation/ProofMode/README.md`; both outputs are staged)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Tier Justification**: the three new sites and their manifest rows and fixtures are only checkable
together by `scripts/check-proof-mode-error-coverage.sh`, whose standing obligation fails on a site
added without its row and fixture — that gate plus the scoped guarded build of
`BimodalTest.Automation.ProofMode` is the specific covering check, and a `local` tier would not run
the manifest resolution at all.

**Scope Hypothesis**: four `lpat` productions and exactly three new diagnostic sites suffice for the
nested `lcases` path — not the six originally conjectured — because `⟨a⟩` and `(a)` are
unparseable and `_` is meaningful in a disjunction branch. Confirm by (a) the coverage gate
returning `uncovered: 0` at a total of 189 sites, and (b) compiled probes showing `⟨a⟩` and `(a)`
failing at the parser with no elaborator message.

**Files to modify**:

- `FormalSystem/Automation/ProofMode/Boolean.lean` — `lpat` category and four productions, the
  `lcasesNested` syntax and `elab_rules` arm, `checkDistinctPatternNames`, `conjunctionArgs`,
  `disjunctionArgs`, `applyPattern`
- `scripts/proof-mode-error-coverage-manifest.txt` — three new COVERED rows
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — three new tagged fixtures
- `typst/generated/status.typ` — regenerated
- `README.md` — regenerated inventory block

**Verification**:

- `bash scripts/check-proof-mode-error-coverage.sh` → `RESULT: PASS`, `uncovered: 0`, total 189
  sites (186 after Phase 1 + 3). No "site key is not unique" finding; `casesProof`'s rows 1 and 2
  still resolve.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode`
  → clean. Every pre-existing `lcases`/`lintro` script in the test tree still compiles with no edit.
- Compiled probes: `lcases d as ⟨hA, hB⟩`, `⟨hA, hB, hC⟩`, `(hA | hB)`, `⟨hA, (hB | _)⟩` and a bare
  `h` all elaborate; `lcases d as hA hB` still reaches the legacy path; `⟨a⟩` and `(a)` fail at the
  parser.
- `bash scripts/typst-sync-check.sh --counts-only` → `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` → `PASS INV`.
- `bash scripts/check-module-invariants.sh` → FAIL set still exactly `{C5, C16}`, C5 count still 4.

---

### Phase 3: `lcases` acceptance tests [COMPLETED]

**Goal**: Every pattern shape has a positive, compiled acceptance test, including the branch-goal
ordering that `·`-structured scripts depend on.

**Tasks**:

- [x] Add acceptance examples to `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean`:
      conjunction destructuring `⟨hA, hB⟩`; a flat three-element tuple `⟨hA, hB, hC⟩` against
      `A ⋀ (B ⋀ C)`, demonstrating right-nesting; disjunction splitting `(hA | hB)`; a mixed nesting
      `⟨hA, (hB | _)⟩`; an anonymous `_` in a conjunction position; and an `_` in a disjunction
      branch whose goal closes by other means.
      *(deviation: altered — the anonymous conjunction component is written `⟨_, hB⟩` and the
      anonymous alternative `(hA | _)`; a whole-pattern bare `lcases h as _` is NOT added, because
      it fires the `unusedTactic` linter ("tactic does nothing"), which `--wfail` makes a failure)*
- [x] Add one example pinning **goal order**: a `(hA | hB)` pattern followed by two `·` blocks, in
      left-then-right order, confirming `applyPattern` reproduces `casesProof`'s ordering.
- [x] Add one example at depth 2 on the disjunction side, confirming the four branch goals open in
      depth-first left-to-right order.
- [x] Leave every pre-existing example in the file untouched.
- [x] Regenerate `typst/generated/status.typ` (`tests-line-count` moves).

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the edit adds only test bodies in one file, and a scoped guarded build of
`BimodalTest.Automation.ProofMode` is the specific covering check that every added example
elaborates and every pre-existing one still does; no public interface moves, so `interface` would
buy nothing here.

**Files to modify**:

- `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` — new acceptance examples only
- `typst/generated/status.typ` — regenerated

**Verification**:

- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode`
  → clean, with no `sorry` and no linter warning (`--wfail` makes a warning a failure).
- The goal-order example's two `·` blocks each close, confirming left-then-right ordering.
- `bash scripts/typst-sync-check.sh --counts-only` → `MISMATCH_COUNT=0`.

---

### Phase 4: Widen `lintro` to `lpat` [COMPLETED]

**Goal**: `lintro` takes the same nested pattern, via `deductionTheorem` followed by `applyPattern`
on the newly-named antecedent, with every existing `lintro h` call site unchanged.

**Tasks**:

- [x] Widen the single `lintro` syntax declaration's `ident` slot to `lpat` in place
      (`Boolean.lean:219`). Add no second alternative — `lpat` subsumes `ident`.
- [x] Update the `elab_rules` arm: apply `deductionTheorem` as `introduce` does today, then dispatch
      the pattern. A bare-`ident` pattern must take exactly the path `introduce` takes now, so the
      34-ish existing call sites keep their behaviour and not merely their parse.
      *(confirmed: the grep re-run at implementation time found 34 call sites before this phase's
      own additions, across 9 test files plus `Boolean.lean` — including
      `Tests/BimodalLibTest/PairingNoncomputableTest.lean`, outside the ProofMode test directory,
      built explicitly alongside `BimodalTest.Automation.ProofModeTest`. A bare-`ident` pattern is
      dispatched to `introduce` itself, so those sites take the same code path rather than a
      re-implementation of it)*
- [x] Run `checkDistinctPatternNames` on the `lintro` pattern too.
- [x] Keep `introduce`'s `imp` probe on plain `operatorArgs?`. Add no site to `introduce`'s body —
      its existing ordinal must not move.
- [x] Add acceptance examples to `BooleanTest.lean`: `lintro ⟨hA, hB⟩` on a goal whose antecedent is
      a conjunction, `lintro (hA | hB)` on a disjunctive antecedent, and `lintro _`.
- [x] Regenerate the two coupled surfaces.
      *(deviation: altered — `--emit-inventory` also regenerates
      `FormalSystem/Automation/ProofMode/README.md`; both outputs are staged)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: the widening changes a tactic's declared syntax that many call sites across
`Tests/` and `FormalSystem/` use, so the specific covering check is a scoped guarded build of every
module containing an `lintro` call site — not just the Boolean test module — which a `local` tier
would not reach.

**Scope Hypothesis**: every existing `lintro <ident>` call site parses *and elaborates* unchanged
after the widening (`grep -c` at authoring time found 34 across `Tests/` and `FormalSystem/`).
Confirm by re-running `grep -rn "lintro " --include=*.lean Tests/ FormalSystem/` at implementation
time — the count may have moved — and building every module that hit, rather than trusting 34.

**Files to modify**:

- `FormalSystem/Automation/ProofMode/Boolean.lean` — widened `lintro` syntax and its `elab_rules` arm
- `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` — new `lintro` acceptance examples
- `typst/generated/status.typ` — regenerated
- `README.md` — regenerated inventory block

**Verification**:

- A guarded build of every module holding an `lintro` call site (enumerated by the grep above)
  completes clean with no edit to any of those call sites.
- `bash scripts/check-proof-mode-error-coverage.sh` → `RESULT: PASS`, `uncovered: 0`, total still
  189 (this phase adds no site); `introduce`'s existing row still resolves.
- Compiled probes: `lintro hA`, `lintro ⟨hA, hB⟩`, `lintro (hA | hB)` and `lintro _` all elaborate;
  `ModalTemporalBooleanTest` P2/P4/P5 still pass.
- `bash scripts/typst-sync-check.sh --counts-only` → `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` → `PASS INV`.

---

### Phase 5: Guide section on the Boolean page [COMPLETED]

**Goal**: `docs/user-guide/proof-mode/boolean.md` documents the pattern grammar, satisfying the
DONE WHEN clause's "section in the basic guide page".

**Tasks**:

- [x] Add a third `##` section after *Named assertions and composition*, covering: the four `lpat`
      productions; `_` and what it means in a conjunction position versus a disjunction branch;
      right-nesting of a flat tuple against a right-associated `and`; the 2^*d* branch-goal
      multiplication for nested alternations and the depth-first left-to-right goal order; and the
      degenerate-match refusal, naming both the `▽` case (with `lsometimes cases` as the route) and
      the double-negation case.
      *(deviation: altered — the section also records, measured, that a flat alternation's
      additional alternatives are comma-separated after the first `|` (`(a | b, c)`), a direct
      consequence of the specified `"(" lpat " | " lpat,+ ")"` production that the plan did not
      name; documenting it rather than leaving it undiscoverable)*
- [x] Extend the existing command-table row (line 12, `` `lsplit`, `lcases d as h₁ h₂` ``) so the
      nested form appears beside the two-ident one, and the `lintro h` row (line 7) so the pattern
      form appears beside the plain one.
- [x] Include at least one checked example whose exact text is copied from a Phase 3 or Phase 4
      acceptance test, so the page's code cannot drift from a compiled fixture.
- [x] Claim no length or brevity benefit anywhere in the section. State the benefit as destructuring
      capability and a correct refusal.

**Timing**: 1 hour

**Depends on**: 2, 4

**Verification Tier**: prose

**Tier Justification**: the edit touches one markdown file and no `.lean` path, so the commit hook
is a fast no-op and no build is implicated; the specific covering check is
`check-module-invariants.sh`'s C5 and C9D (unresolved module paths in non-specs markdown, and
task-number citations under `docs/`), which is what a prose edit here can actually break.

**Scope Hypothesis**: the page is 50 lines with two `##` sections, the `lcases` command-table row
sits at line 12 and the `lintro` row at line 7 (read at authoring time). Confirm by reading the
file before editing — if the page has grown, locate the two rows by their text
(`` `lsplit`, `lcases d as h₁ h₂` `` and `` `lintro h` ``) rather than by line number.

**Files to modify**:

- `docs/user-guide/proof-mode/boolean.md` — one new `##` section, two table rows extended

**Verification**:

- `bash scripts/check-module-invariants.sh` → FAIL set still exactly `{C5, C16}`; C5's unresolved
  count still 4, naming no new file and specifically not `docs/user-guide/proof-mode/boolean.md`;
  `C9D` still `PASS` (zero task-number citations under `docs/`).
- The section's checked example is byte-identical to a compiled acceptance test added in Phase 3 or 4.
- A read-through confirms no length, brevity or node-count claim appears.
- `bash scripts/typst-sync-check.sh --counts-only` → unchanged and green (no `.lean` touched).

---

### Phase 6: Records reconciliation for the item-4 split [COMPLETED]

**Goal**: The records reflect the settled decision — this record stays Boolean-pure, and item 4's
temporal brief is filed as its own record under M1 rather than carried by M6b.

**Correction targets, confirmed present at authoring time** (if any has moved, record what was
found and amend the nearest equivalent heading rather than creating a new section):

- `records/proof-mode.md`'s `### M6b: Nested introduction patterns` entry — present at
  `records/proof-mode.md:310`.
- `records/proof-mode.md`'s `### M1: Bimodal scope core` entry, whose `**Filed record**` line names
  three completed records — present at `records/proof-mode.md:180`.
- `docs/development/proof-mode-adequacy-perpetuity.md`'s `## What each downstream record should
  change` section, whose nested-intro-patterns bullet currently reads "Item 4 above is its brief" —
  present at `docs/development/proof-mode-adequacy-perpetuity.md:436`.

**Tasks**:

- [x] Amend M6b's entry in `records/proof-mode.md`: align its `**Done when**` with the record's own
      DONE WHEN (both tactics accept nested patterns, acceptance tests, a negative test asserting
      the message for every malformed-pattern error, and a guide section), and state explicitly that
      the core `ltemporalIntro` brief is **not** part of M6b — M6b is Boolean-family and its scope
      does not reach modal or temporal operators.
- [x] Add a fourth filed record to M1's entry for item 4's temporal brief: the core `ltemporalIntro`
      accepting every scope kind the scope chain names, with `keeping` as the default rather than an
      extension. File it under M1 (Bimodal scope core), **not** M4 — M4 is Until/Since and
      linearity, and item 4 extends M1's scope chain, whose three filed records are completed.
      Give it a record slug in the file's existing `proof_mode_*` style and an aim/done-when in the
      surrounding entries' shape.
      *(deviation: altered — slug `proof_mode_core_temporal_intro_scope_kinds`. The milestone
      entries carry one Aim/Done-when per MILESTONE, not per filed record, so the brief lands as a
      clause appended to M1's own `**Done when**` plus a sequencing note under its
      `**Hard dependencies**`. The `## Filed records` table's M1 row is extended in the same edit,
      which the plan's file list did not name but which the file would otherwise contradict)*
- [x] Amend the adequacy report's nested-intro-patterns bullet so it points at the new temporal
      record for item 4, while keeping its own measured statement — that this is the record whose
      premise the measurement supports — intact. Change **no** table, count, figure or verdict; the
      `## Verdict: RE-PLAN` line stays exactly as it is.
- [x] Cite record slugs and section headings only — no task numbers (both files are deliverables
      outside `specs/**`).

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: the edit touches two markdown files and no `.lean` path; the specific
covering check is `check-module-invariants.sh`'s C5 and C9D plus a diff read confirming no measured
figure moved, which is the whole blast radius of a records-prose amendment.

**Scope Hypothesis**: M6b's entry does not currently mention item 4 at all (read at authoring time),
so the amendment is additive — it states an exclusion rather than removing a claim. Confirm by
reading the entry before editing; if it does name item 4, remove that naming as part of the same
amendment.

**Files to modify**:

- `records/proof-mode.md` — M6b entry amended, M1 entry gains a fourth filed record
- `docs/development/proof-mode-adequacy-perpetuity.md` — one bullet's record pointer

**Verification**:

- `bash scripts/check-module-invariants.sh` → FAIL set still exactly `{C5, C16}`; C5's unresolved
  count still **4**, still including `docs/development/proof-mode-adequacy-perpetuity.md:291`
  (expected to remain — it is a recorded pre-existing finding, not a regression); `C9D` still
  `PASS`.
- `git diff -- docs/development/proof-mode-adequacy-perpetuity.md` shows changes confined to the
  `## What each downstream record should change` section, with no numeric or table line altered.
- M1's entry now names four filed records; M6b's entry states the temporal exclusion.

---

### Phase 7: Final verification [COMPLETED]

**Goal**: Confirm the complete DONE WHEN clause is met and hand the full gate set to the
orchestration close.

**Tasks**:

- [x] Re-read the record's DONE WHEN clause against the tree and confirm each element: both tactics
      accept nested patterns; acceptance tests exist for every pattern shape; a negative test asserts
      the message for every malformed-pattern error; a guide section exists on the basic guide page.
- [x] Confirm no modal or temporal source file was edited, and that no new predicate names a modal
      or temporal operator: `git diff --name-only <starting commit>..HEAD` against the plan's
      declared file scope.
      *(confirmed: the only operators any new predicate names are `and`, `or`, `bot` and `imp`.
      A comment-stripped scan of `Boolean.lean` finds no modal or temporal operator identifier;
      the one apparent hit, `next`, is a local variable in `applyPattern`'s alternation loop)*
- [x] Confirm no derivation rule was added.
      *(confirmed: `git diff --name-only` against the starting commit touches no path under
      `FormalSystem/Theorems/`)*
- [x] Run the scoped touched-path check over every path this task modified.
- [x] Record the complete gate set as owed to, and discharged at, the orchestration close — do not
      invoke an independent full battery here.
      *(recorded: `records/full-sweep-owed.jsonl` carries the OWED rows; the narrowed battery
      reported 4 NEW failures, every one with inputs this task never touched — see the summary's
      Verification section)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4, 5, 6

**Verification Tier**: full

**Files to modify**:

- none (verification only)

**Verification**:

- `bash .claude/scripts/verify-touched.sh` over this task's touched paths → the scoped battery's
  findings either absent or enumerated as pre-existing, each with the evidence that the touched file
  passes individually. Under concurrent sibling dispatches, a nondeterministic gate-lock-timing
  failure in the orchestrate-batch suites is sibling contention, not a regression in a touched file
  — re-run standalone before treating it as one.
- `bash scripts/check-proof-mode-error-coverage.sh` → `RESULT: PASS`, `uncovered: 0`, total 189.
- `bash scripts/typst-sync-check.sh --counts-only` → `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` → `PASS INV`.
- `bash scripts/check-module-invariants.sh` → FAIL set still exactly `{C5, C16}`, C5 count still 4
  (per-check, against the Recorded Gate Baselines).
- A full guarded project build (`-- build`, no module) completes clean with no `sorry` and no linter
  warning.
- The complete gate set (including `scripts/verify-all.sh`) is **explicitly deferred to the
  orchestration close**, which owes it once per orchestration invocation. This phase does not stand
  in for it.

---

## Testing & Validation

- [ ] `lcases d as ⟨hA, hB⟩`, `⟨hA, hB, hC⟩`, `(hA | hB)`, `⟨hA, (hB | _)⟩`, `_` and a bare `h` all
      elaborate against formulas of the matching shape.
- [ ] `lintro ⟨hA, hB⟩`, `lintro (hA | hB)`, `lintro _` and `lintro hA` all elaborate.
- [ ] `lcases d as hA hB` (the legacy two-ident form) behaves exactly as before.
- [ ] Nested disjunction at depth 2 opens four branch goals in depth-first left-to-right order.
- [ ] A `▽` fact is refused with a message naming `lsometimes cases`; a double negation is refused
      with the same message's double-negation clause.
- [ ] Four `#guard_msgs` fixtures pin the four new messages, each bound to its site by an `@site`
      tag, and `⟨a⟩` / `(a)` fail at the parser with no fixture needed.
- [ ] Every pre-existing acceptance test passes with no edit to its body — in particular
      `TemporalTest.lean`'s pinned `△` behaviour and `ModalTemporalBooleanTest.lean` P2/P4/P5.
- [ ] `scripts/check-proof-mode-error-coverage.sh` reports zero uncovered sites.
- [ ] `typst/generated/status.typ` is clean at every commit that staged a `.lean` path.
- [ ] The guide section exists, documents the refusal and the branch multiplication, and claims no
      length benefit.

## Artifacts & Outputs

- `FormalSystem/Automation/ProofMode/Boolean.lean` — `lpat` category and four productions, nested
  `lcases` alternative, widened `lintro`, `booleanOperatorArgs?`, `refuseDegenerateCases`,
  `checkDistinctPatternNames`, `conjunctionArgs`, `disjunctionArgs`, `applyPattern`
- `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` — acceptance tests for every pattern shape
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — four tagged `#guard_msgs` fixtures
- `scripts/proof-mode-error-coverage-manifest.txt` — four reviewed COVERED rows
- `docs/user-guide/proof-mode/boolean.md` — pattern-grammar section and two extended table rows
- `records/proof-mode.md` — amended M6b entry, M1's fourth filed record
- `docs/development/proof-mode-adequacy-perpetuity.md` — one record-pointer bullet
- `typst/generated/status.typ`, `README.md` — regenerated generated surfaces
- `specs/963_proof_mode_nested_intro_patterns/summaries/02_*-summary.md` — completion summary

## Rollback/Contingency

Every phase is its own commit (Phases 1 and 2 as pre-declared atomic batches), so reverting a phase
is a single revert of that commit plus a re-run of the two generated-surface regenerations.

- **If the `lpat` grammar turns out to be ambiguous against the retained legacy `lcases` syntax**
  in a way the prototype did not surface, the contingency is a distinguishing leading token on the
  nested alternative, not deleting the legacy form. Mark the phase `[BLOCKED]` and raise it rather
  than desugaring the two-ident syntax.
- **If the degenerate-branch refusal moves a verdict the Scope Hypothesis did not predict**, revert
  Phase 1 only; Phases 2–4 depend on `booleanOperatorArgs?` and must be re-planned against the
  narrower predicate rather than landed on top of a reverted one.
- **If a new diagnostic cannot be placed without shifting an existing site's ordinal**, stop: a
  shifted ordinal silently invalidates both a manifest row and an `@site` tag. Mark the phase
  `[BLOCKED]`.
- **Do not discard uncommitted work to reach a passing build.** Fix forward; if a defensive
  checkpoint is wanted before risky work, use
  `bash .claude/scripts/git-snapshot.sh 963 --no-revert`.
