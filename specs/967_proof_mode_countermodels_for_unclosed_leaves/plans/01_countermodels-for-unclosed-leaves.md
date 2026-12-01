# Implementation Plan: Countermodels for unclosed proof-mode leaves

- **Task**: 967 - proof_mode_countermodels_for_unclosed_leaves
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: Hard — `theorem_library_countermodels` (complete), `proof_mode_transition_systems_tm_specifications` (complete). Sequencing — after `proof_mode_decision_procedure_leaf_closers` (complete).
- **Research Inputs**: `specs/967_proof_mode_countermodels_for_unclosed_leaves/reports/01_countermodels-for-unclosed-leaves.md`
- **Artifacts**: plans/01_countermodels-for-unclosed-leaves.md (this file)
- **Standards**:
  - `.claude/context/formats/plan-format.md`
  - `.claude/context/standards/status-markers.md`
  - `.claude/context/standards/artifact-management.md`
  - `.claude/rules/artifact-formats.md`
  - `.claude/rules/plan-compliance.md`
  - `.claude/context/project/lean4/patterns/plan-authoring-gate-collisions.md`
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `96bf87733` (every baseline figure below was measured against this commit)

## Overview

A proof-mode leaf that no closer proves is answered with a countermodel under a fixed precedence:
the countermodel half of `BimodalLib` by its own lookup; failing that, the in-repository tableau at
a stated grade; and, for a leaf the tableau cannot grade, the ModelChecker channel. The diagnostic
is a new tactic that leaves the goal open and assigns nothing — never an extension of `lclose`,
whose three refusal messages are pinned and credited by a passing coverage gate. The import lattice
splits the work across two libraries: the lookup and tableau arms can only live at or above
`BimodalLib`, and the wire codec only in `BimodalTools`. Done when the export command exists with a
test on a non-derivable leaf and `docs/user-guide/proof-mode/closing.md` documents the round trip.

### Research Integration

The report at `reports/01_countermodels-for-unclosed-leaves.md` is integrated in full. Its
load-bearing findings, and what each one fixes in this plan:

- **The two halves of the channel are exactly complementary.** The in-repository tableau's gate
  bundle is `gated: true` at `Base`, `Dense` and `RTime` and `gated: false` at `ZTime`; the oracle
  supports `ZTime` and nothing else. Re-measured at plan time (see the gate table under
  Baselines) — the figure is not carried.
- **The full round trip works and was run**, with one measured obstacle: the oracle's certificate
  must be re-serialized with compact separators before `check_certificate` accepts it. Under
  `json.dumps` defaults the same bytes return `{"status":"error","message":"expected a decimal
  numeral"}`. Phase 3 pins both halves of that asymmetry as fixtures.
- **The stability-modal arm has no wire format on either side**, so step (3) is unreachable for an
  L⁺ leaf naming `⊡`. Phase 2 lands a stated refusal naming the absent tag instead of an export.
- **Layering forces the siting**: `FormalSystem/Automation/ProofMode/` can host none of the three
  steps. This plan follows that, with one amendment to the report's proposed landing target — see
  Decisions.
- **`lclose` must not be touched.** No phase of this plan modifies
  `FormalSystem/Automation/ProofMode/Close.lean`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided to this dispatch and `roadmap_flag` is not set; `specs/ROADMAP.md`
was not consulted. The task's own milestone anchor is `records/proof-mode.md`'s M14b block, stream
"closure automation / dual verification".

### Premise Re-Validation

The dispatch flagged the task description's own `## Description` line for carried-figure checking.
Each claim in it that this plan acts on was checked against live state at plan time; the result is
stated whether or not it changed anything:

| Description claim | Result at `96bf87733` |
|---|---|
| The countermodel half of `BimodalLib` has a lookup | CONFIRMED — `BimodalLib/Countermodel/Lookup.lean` declares `lookupCountermodel?` and `lookupCountermodelP?`, both returning `Option (CountermodelEntry _)` |
| The in-repository tableau reports at a stated grade | CONFIRMED — `BimodalLib/Countermodel.lean` declares `Grade` with `semantic`, `certificate` and `gatedTableau`; `BimodalLib/Countermodel/Gates.lean` carries `gatesOK` |
| Existing export tooling in `BimodalTools/` has a formula serialization to reuse | CONFIRMED — `BimodalTools/CanonicalWire/Cert.lean` declares `encodeFormula : Formula → CJson`; `BimodalTools/CanonicalWire/Json.lean` declares `printCanonical : CJson → String`. The report named the inner `printCJson`; `printCanonical` is the `String`-returning entry point this plan uses |
| `docs/development/proof-mode-transition-systems.md` exists and is to be read first | CONFIRMED — present, 34,569 bytes |
| `FormalSystem/Theorems/` must not import `FormalSystem/Automation/` | UNCHANGED as a constraint, and not exercised: no phase of this plan writes under `FormalSystem/` at all |
| Every new `throwError` path gets a `#guard_msgs` negative test | ACCEPTED as binding. Measured consequence: `scripts/check-proof-mode-error-coverage.sh`'s `SITE_DIRS` is exactly `FormalSystem/Automation/ProofMode` and `FormalSystem/Tactic`, so this plan's new diagnostic sites are outside the gate's denominator and the pins must be hand-written |
| The existing acceptance tests must keep passing unchanged | ACCEPTED as binding; no phase edits an existing test file's assertions |

One figure is explicitly NOT re-derived and is marked: the report's `CARRIED-UNVERIFIED` registry
census (13 registered countermodels, 11 `semantic` / 1 `certificate` / 1 `gated tableau`) is read
off the generated `BimodalLib/INDEX.md` rather than off the environment. No phase of this plan
depends on the row count; Phase 1's lookup arm walks the environment directly and is correct at any
census.

## Baselines (measured at `96bf87733`)

Recorded here, at plan time, so the implementer compares against a number this plan committed to
rather than one discovered mid-phase. Four of these gates are RED at the starting commit, which is
why the phase criteria below are phrased per-check and baseline-relative rather than as "the gate
passes".

| Gate | Verdict at `96bf87733` | Figures |
|---|---|---|
| `bash scripts/check-proof-mode-error-coverage.sh` | **PASS** | 210 in-scope sites; 139 COVERED, 70 UNREACHABLE, 1 DYNAMIC, 0 uncovered |
| `bash scripts/typst-sync-check.sh --counts-only` | **PASS** | `MISMATCH_COUNT=0` |
| `bash scripts/library-index.sh --check` | **PASS** | `BimodalLib/INDEX.md is current` |
| `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` | **FAIL (exit 1)** | 0 broken refs; 10 new stale dates, 0 new missing dates; 64 stale / 4 missing / 76 not-listed reported as info |
| `bash scripts/check-module-invariants.sh` | **FAIL (exit 1)**, 3 check groups | C5: 4 unresolved module paths. C20 tier 2: 9 `file.lean:NNN` citations in one file, `docs/development/proof-mode-transition-systems.md`; C20 residual ceiling: that same file live 7 > pinned 0. C16 roots: 1 entry above the ceiling in `scripts/c16-roots-baseline.txt` — `NEW 8 BimodalLib BimodalLib.Diagnostics.Emit docBlame (no baseline entry)`. Every other check group PASSES, including C3 (zero structural sorries), C6, C16's FormalSystem batch, C37, C38 and C9D |

Already-stale READMEs inside this task's own blast radius, read off the same run: `BimodalLib/README.md`
(stamped 2026-11-28), `BimodalLib/ProofMode/README.md`, `BimodalTools/README.md` (stamped
2026-09-27). `BimodalLib/Countermodel/README.md` (stamped 2026-11-24) and
`Tests/BimodalLibTest/README.md` (stamped 2026-11-23) are **not** on the stale list, so a phase that
adds a file to either directory without bumping its stamp creates a NEW Check 4 finding — a real
new failure, not a pre-existing one.

**The four-row gate table, re-measured at plan time** (not carried from the report), by piping four
`tableau_decide` requests on `p → ⊥` through the prebuilt `./.lake/build/bin/tableau_bridge`:

| Frame class | `status` | `region_label_check` | `temporal_witness_check` | `gated` |
|---|---|---|---|---|
| `Base` | `invalid` | true | true | **true** |
| `Dense` | `invalid` | true | true | **true** |
| `ZTime` | `invalid` | **false** | **false** | **false** |
| `RTime` | `invalid` | true | true | **true** |

**Honest caveat on that measurement, and the one thing it does not establish**: the binary used is
dated 2026-10-14, so these four rows describe the code as of that build, not `96bf87733`. The table
is reproducible evidence that the complementarity the whole plan turns on is real, and it is not
evidence about HEAD. Phase 5 re-runs it against a freshly built `tableau_bridge` for exactly this
reason.

## Goals & Non-Goals

**Goals**:

- A diagnostic tactic in `BimodalLib` that reports a countermodel against an unclosed proof-mode
  leaf, following the precedence lookup-then-tableau, and that assigns nothing to the goal.
- A stated, pinned refusal for an L⁺ leaf naming the stability modal, naming the one absent wire tag
  on each side of the channel.
- An export command in `BimodalTools` that emits the folded leaf in the form the ModelChecker's CLI
  accepts, with a fixture-driven round-trip test over a stored certificate.
- A round-trip section on the proof mode's closing page, plus the two corrections the research
  report identified in its neighbours.

**Non-Goals**:

- Closing any goal with a countermodel. A countermodel is a diagnostic; nothing in this plan
  assigns a proof term from one.
- Any edit to `FormalSystem/Automation/ProofMode/Close.lean`, to `lclose`'s three refusal messages,
  or to any existing acceptance test's assertions.
- Registering a new `CountermodelEntry` row, or constructing a kernel term from a gated tableau
  verdict. The `gatedTableau` grade is reported, not registered; bulk admission is the theorem
  library's own work.
- Adding a `stab` tag to either side's wire format. That is a two-sided change which cannot be
  landed from this repository, and is filed as its own follow-up rather than attempted here.
- Invoking the live ModelChecker oracle from any test. The in-repository test is fixture-driven.
- Any change under `FormalSystem/`, so no new upward import, no `mk_all --lib FormalSystem`
  regeneration, and no `formalsystem-line-count` movement.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `BimodalLib/ProofMode/` is inside `scripts/proof-mode-adequacy-sweep.sh`'s `SURFACE` array, so committing a new file there moves the measured-surface head and makes that sweep report a stale measurement (exit 3) until a full re-measure and provenance-pin update | M | H if sited there | Site the tactic in `BimodalLib/Countermodel/` instead, which is not in `SURFACE`. See Decisions |
| The pre-commit hook blocks any commit staging a `.lean` path while `typst/generated/status.typ` has drifted | H | H | Every Lean-touching phase carries `typst/generated/status.typ` in its own file scope and runs the regeneration in-phase, never deferred |
| A new public `def` in `BimodalLib`/`BimodalTools` without a doc comment raises `docBlame` in C16's roots batch, whose ceiling is already exceeded by one entry | M | H | Every new declaration carries a doc comment. The criterion is read against the recorded one-entry baseline, so a second entry is a real regression |
| The corrections in `docs/development/proof-mode-transition-systems.md` are to a file already 7 citations over its pinned C20 residual ceiling of 0 | M | M | Cite declaration names, never `file.lean:NNN`, in every line this plan adds to that file; assert the residual does not increase |
| `BimodalLib` is absent from `defaultTargets`, so a bare `lake build` compiles neither the tactic nor any test of it | M | H | Every phase's build step names its library explicitly (`lake build BimodalLib BimodalLibTest`, `lake build BimodalTools BimodalToolsTest`); no criterion is satisfiable by a bare `lake build` |
| Under `--wfail` a linter warning is a build failure, and an `unusedTactic`/`unusedVariables` warning on a new tactic module reads as cosmetic but is not | M | M | Treat warning and error as the same thing when judging a phase green; `unusedArguments` specifically is a ledger-row remedy in `scripts/nolints.json`, never a `set_option` |
| The `ZTime` gate failure is a fact about today's `.ZTime` rules, not a theorem; if those rules change the complementarity changes with them | M | L | Phase 5 re-runs the four-row table against a freshly built binary rather than citing this plan's copy |
| The lookup matches premises positionally, and every landed row has an empty premise list, so a leaf with a non-empty context can only miss on step (1) today | L | H | State it in the miss message, so a user does not read a miss as "the library has nothing like this" |
| A schematic leaf whose formulas mention local `Formula` fvars will not reduce to a closed value | L | M | The `evalExpr` lift is wrapped in `try`/`catch` and degrades to a stated message, following `BimodalLib/Subsumption.lean`'s existing shape |

## Decisions

- **The tactic lands in `BimodalLib/Countermodel/`, not `BimodalLib/ProofMode/`** — amending the
  research report's proposed `BimodalLib/ProofMode/Countermodel.lean` target. Two measured reasons.
  First, `scripts/proof-mode-adequacy-sweep.sh` lists the whole `BimodalLib/ProofMode` directory in
  its `SURFACE` array and computes the measured-surface head as `git log -1 -- "${SURFACE[@]}"`, so
  a committed file there makes the sweep report a stale measurement against the pin in
  `docs/development/proof-mode-adequacy-perpetuity.md` and
  `docs/development/proof-mode-adequacy-temporal.md` until both are re-measured. Second, that
  directory's content is reproof entry modules, enumerated by a fixed `MEASURED` list and
  aggregated by `BimodalLib/ProofMode/Complete.lean`, whose own header states that every
  proof-mode entry module is imported there; a tactic module is not an entry module and does not
  belong in that set. `BimodalLib/Countermodel/` already holds `Lookup.lean`, `Gates.lean` and
  `Transfer.lean`, is absent from `SURFACE`, and has its own README. The sweep is not part of
  `scripts/verify-all.sh` or CI, so the collision would have been a degraded tool rather than a red
  gate — the siting is chosen anyway, because the cheaper home is also the more accurate one.

- **Compiled evaluation is admitted in the diagnostic and only there.** `buildTableau` is
  `termination_by`-recursive and kernel-irreducible, and the proof mode's refusal of compiled
  evaluation (`docs/user-guide/proof-mode/closing.md`) is a rule about what may stand in for a
  derivation. A diagnostic that assigns no proof term puts nothing in the trust base. This must be
  stated in the new module's header rather than left implicit.

- **Step (3)'s trigger is "a leaf the tableau cannot grade", and the export command is additionally
  user-invocable on any TM leaf.** This is the route recorded in
  `specs/967_proof_mode_countermodels_for_unclosed_leaves/.decisions.json` (cycle 10). Checked
  against this plan's own artifacts, it discharges its stated obligation: the plan-time gate table
  above measures `gated: false` at `ZTime` and `gated: true` at the other three classes, and the
  oracle serves `ZTime` alone, so under the narrow reading the one working channel would never fire
  while every `ZTime` leaf fell to a heuristic verdict. The route amends the precedence
  `records/proof-mode.md` M14b states, which the user owns; Phase 4 records that amendment on the
  closing page so the amendment is visible where the precedence is documented, rather than living
  only in a dispatch sidecar.

- **The plan declares zero Lean goals.** This task's deliverables are elaborator and tooling
  surface plus documentation: a diagnostic tactic, an export command, an executable root, fixtures
  and a guide section. It discharges no proof obligation and proves no theorem, so
  `## Lean Challenge Statements` carries the zero-goal marker and `- **Goals**:` names no
  identifiers, per `plan-format.md`'s "Zero Lean Goals" subsection.

- **Each non-final phase's Tier Justification names this repository's own gate commands, not a
  `run-all.sh --only` suite subset.** Measured at plan time: `suite_selection_select` over each
  phase's `Files to modify` set returns a mixed output — the `__FULL_SWEEP__` sentinel alongside
  between 2 and 25 agent-system shell suites (`test-validate-artifact.sh`,
  `test-plan-file-scope-harvest.sh`, `test-lean-src-roots.sh` and similar), none of which invokes
  `lake` or any script under this repository's `scripts/`. The selected suites therefore do not
  reach the edits these phases make, which is the "Unmappable criterion" case in `plan-format.md`'s
  Batch-aware deferral section: the implementer runs the named repository check directly and
  records that direct run as the scoped discharge. No phase below asserts a suite list or the
  sentinel as its covering claim.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan is deliberately a single chain:
every Lean-touching phase stages `typst/generated/status.typ` and a library root import list, so two
phases run in parallel would contend on the same two files and on the commit-blocking regeneration
step.

---

### Phase 1: The library-lookup arm of the diagnostic [COMPLETED]

**Goal**: A new tactic in `BimodalLib/Countermodel/Diagnose.lean` reads an unclosed proof-mode leaf
off the goal, looks its inference up in the countermodel half of the library, and reports a hit or a
stated miss with `logInfo`, assigning nothing to the goal.

**Tasks**:

- [x] Create `BimodalLib/Countermodel/Diagnose.lean` with the Mathlib-shaped copyright header and a
      module docstring that states, explicitly: that this tactic never closes a goal and assigns
      nothing; that compiled evaluation is admitted here because no proof term is produced; and that
      `scripts/check-proof-mode-error-coverage.sh`'s `SITE_DIRS` does not reach this file, so its
      diagnostics are pinned by hand in `Tests/BimodalLibTest/` and are neither counted by nor
      creditable to that gate.
- [x] Add a meta-code helper that walks the environment for constants whose type is
      `CountermodelEntry` and returns the entry **values**, not the printable rows. Reuse the walk
      shape `BimodalLib/Index.lean`'s `countermodelRows` already uses (`env.constants.map₁.toList ++
      env.constants.map₂.toList`, filtered by `ci.type.isAppOfArity ``CountermodelEntry 3`), and the
      `unsafe evalExpr` / `try`-`catch` lift shape `BimodalLib/Subsumption.lean` already uses.
      Branch on the two languages as `Index.lean` does.
- [x] Read the goal with `FormalSystem.Automation.ProofMode.requireJudgment`, taking
      `judgment.context` and `judgment.formula` and lifting both to values through the same
      `evalExpr` shape. On a failure to reduce, report the schematic-leaf degradation as a stated
      message rather than crashing or ground-reifying.
- [x] Call `lookupCountermodel?` (or `lookupCountermodelP?` for an L⁺ leaf) on the walked entry
      values and the lifted leaf. On a hit, report the entry's frame class, grade, model field and
      note, and state that the hit is reported against the leaf and does not discharge it. On a
      miss, state that the premises are matched positionally and that every landed row carries an
      empty premise list, so a leaf with a non-empty context cannot currently hit.
- [x] Give every new declaration a doc comment, and use lowerCamelCase for every `def`/`abbrev`
      name with no non-trailing underscore in its last component (C26 and the `defsWithUnderscore`
      arm of C16's roots batch both apply to `BimodalLib`).
- [x] Add the module's import line to `BimodalLib.lean`, in sorted position.
- [x] Create `Tests/BimodalLibTest/DiagnoseTest.lean` with `#guard_msgs in` pins for the hit report
      and the miss report, and `#guard_msgs(error) in` pins for every `throwError` path the module
      introduces (at minimum: a non-derivation goal, and the schematic-leaf case if it is raised
      rather than logged). Follow the idiom already in `Tests/BimodalLibTest/CountermodelTest.lean`.
- [x] Add the test module's import line to `Tests/BimodalLibTest.lean`, in sorted position.
- [x] Add a row for `Diagnose.lean` to `BimodalLib/Countermodel/README.md`'s module table and bump
      its `Last verified` stamp; do the same for `Tests/BimodalLibTest/README.md`. Both are
      currently absent from `readme-lint.sh`'s stale list, so omitting this creates a new finding.
- [x] Build explicitly: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
      BimodalLib BimodalLibTest`. A bare `lake build` compiles neither target.
- [x] Regenerate the coupled count surface in this same phase: `bash scripts/typst-sync-check.sh
      --fix`, then stage `typst/generated/status.typ`. This is commit-blocking and cannot be
      deferred — `.githooks/pre-commit` fires on any staged `.lean` path, and this phase moves
      `tests-file-count` and `tests-line-count`. `--fix` is build-requiring, so it runs after the
      build step above.

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts that exactly two library-root import lists
(`BimodalLib.lean`, `Tests/BimodalLibTest.lean`) and two READMEs need editing, and that the only
`status.typ` fields this phase moves are `tests-file-count` and `tests-line-count` — because
`scripts/typst-status-counts.sh` counts `FormalSystem`, `Tests` and `BimodalTools` and **not**
`BimodalLib`. Confirm at implementation time by reading `typst-sync-check.sh --counts-only`'s
mismatch list after the edits and before the `--fix`, and by checking that C6 reports zero
unreachable live modules after the root edit.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
BimodalLib BimodalLibTest` builds the changed module plus its one enumerated dependent (the test
library), which is the full set of targets that can see this phase's new declarations; no
`FormalSystem` signature changes, so nothing beyond those two libraries can break.

**Files to modify**:

- `BimodalLib/Countermodel/Diagnose.lean` - new: the diagnostic tactic's lookup arm, the environment walk returning entry values, and the goal reader
- `BimodalLib.lean` - add the new module's import line in sorted position
- `BimodalLib/Countermodel/README.md` - add the module-table row; bump `Last verified`
- `Tests/BimodalLibTest/DiagnoseTest.lean` - new: the `#guard_msgs` pins for the hit, miss and error paths
- `Tests/BimodalLibTest.lean` - add the new test module's import line in sorted position
- `Tests/BimodalLibTest/README.md` - add the test-module row; bump `Last verified`
- `typst/generated/status.typ` - regenerate: this phase moves `tests-file-count` and `tests-line-count`, and the drift is commit-blocking

**Verification**:

- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib BimodalLibTest`
  exits 0 with no warning. Under `--wfail` a warning is a failure, so a `linter.unusedTactic` or
  `unusedVariables` note counts as red here.
- Every `#guard_msgs` block in `Tests/BimodalLibTest/DiagnoseTest.lean` elaborates without a
  mismatch, which the build of `BimodalLibTest` above is what establishes.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, matching the recorded
  baseline. This is an absolute criterion because the gate is green at `96bf87733`.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`: the new-stale-date count does
  not exceed the recorded baseline of 10, and neither `BimodalLib/Countermodel/README.md` nor
  `Tests/BimodalLibTest/README.md` appears as a stale finding. Read baseline-relative, not as an
  exit-0 claim: the gate exits 1 at the starting commit.
- `bash scripts/check-module-invariants.sh`, read per-check rather than by exit code: C3, C6 and
  C26 PASS; C16's roots batch reports no entry above baseline other than the recorded
  `BimodalLib.Diagnostics.Emit docBlame` row; C5 and C20 are baseline-unchanged. The script exits 1
  at the starting commit and is expected to keep doing so.
- `git diff --stat` names no path under `FormalSystem/`.

---

### Phase 2: The tableau arm, the grades, and the stability-modal refusal [COMPLETED]

**Goal**: On a lookup miss, the same tactic runs the in-repository tableau and the gate bundle,
reporting at the `gatedTableau` grade when the bundle holds and as an explicitly heuristic verdict
when it does not; and an L⁺ leaf naming the stability modal receives a stated refusal naming the one
absent wire tag on each side instead of a verdict.

**Tasks**:

- [x] Extend `BimodalLib/Countermodel/Diagnose.lean`: on a lookup miss and a TM goal, run
      `buildTableau` and `BimodalLib.gatesOK` as ordinary compiled Lean inside `MetaM` — no
      `evalExpr` is needed once the leaf is a value.
- [x] Report at the `gatedTableau` grade when the bundle is `true`, printing the gate flags and
      naming `not_genericConsequenceIn_of_gatesOK` as the bridge that licenses the claim. Construct
      no kernel term and register no entry.
- [x] When the bundle is `false`, report the verdict as **explicitly heuristic**, naming which gate
      flags came back false. State in the message that at `ZTime` the bundle is measured false even
      on a trivially invalid formula, so a heuristic verdict there is the expected outcome rather
      than a failure of this leaf.
- [x] Add the stability-modal arm: an L⁺ leaf naming `⊡` that misses the L⁺ lookup gets a stated
      refusal naming the absent `stab` tag on both sides — this repository has no `PlusFormula`
      encoder or decoder, and the ModelChecker's own tag vocabulary has no `stab` — and pointing the
      reader at the library lookup as the one step that can serve such a leaf (the row
      `Countermodels.ModalBoolean.Base.cmStabBox` is the demonstration).
- [x] Add a `#guard_msgs` pin per new report and per new `throwError` path to
      `Tests/BimodalLibTest/DiagnoseTest.lean`: a gated verdict, a heuristic verdict, and the
      stability-modal refusal.
- [x] Doc-comment every declaration added in this phase, same C16/C26 constraints as Phase 1.
- [x] Build `BimodalLib BimodalLibTest` through the build guard, then run
      `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts that the tableau arm needs no new import edge beyond what
Phase 1's module already carries, and that `gatesOK` is callable directly from `BimodalLib` without
reaching into `BimodalTools.TableauBridge`'s duplicate bundle (the duplicate exists precisely
because `BimodalLib -> BimodalTools` is forbidden). Confirm at implementation time by checking that
no import line is added to `BimodalLib/Countermodel/Diagnose.lean` naming a `BimodalTools.*` module,
and that C16's B3 check still passes.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
BimodalLib BimodalLibTest` covers the edit, because this phase adds declarations to one module and
pins in one test module, with no change to any signature outside those two libraries.

**Files to modify**:

- `BimodalLib/Countermodel/Diagnose.lean` - add the tableau arm, the grade reporting, the heuristic arm and the stability-modal refusal
- `Tests/BimodalLibTest/DiagnoseTest.lean` - add the gated-verdict, heuristic-verdict and stability-modal-refusal pins
- `typst/generated/status.typ` - regenerate: this phase moves `tests-line-count`, and the drift is commit-blocking

**Verification**:

- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib BimodalLibTest`
  exits 0 with no warning.
- A `#guard_msgs` pin exists for the gated verdict, the heuristic verdict and the stability-modal
  refusal, and each elaborates without a mismatch.
- `grep -nE '^import[[:space:]]+BimodalTools' BimodalLib/Countermodel/Diagnose.lean` returns
  nothing — `BimodalLib -> BimodalTools` is forbidden.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh`, read per-check: B2, B3, C3 and C26 PASS; C16's roots
  batch reports no entry above baseline beyond the recorded `BimodalLib.Diagnostics.Emit docBlame`
  row; C5 and C20 baseline-unchanged.
- `bash scripts/check-proof-mode-error-coverage.sh` still reports 210 sites and 0 uncovered,
  unchanged from the recorded baseline — this plan adds no site inside that gate's two `SITE_DIRS`,
  so the figure must not move at all.

---

### Phase 3: The export command, its executable root, and the round-trip fixture [COMPLETED]

**Goal**: A `BimodalTools` tactic emits the folded leaf in the form the ModelChecker's CLI accepts,
a `lean_exe` root drives the inward half over a stored certificate, and a fixture test pins both the
accepted compact bytes and the rejected pretty-printed ones.

**Tasks**:

- [x] Create `BimodalTools/LeafExport.lean`: fold the leaf as `Γ.foldr Formula.imp σ` — the oracle's
      CLI takes one positional formula and has no premises input, so the fold is what the wire
      needs — and print it through `BimodalTools.CanonicalWire`'s `encodeFormula` and
      `printCanonical`. Add a tactic that reads the goal with `requireJudgment`, lifts the leaf, and
      reports the emitted query with `logInfo`, assigning nothing. Make the tactic invocable on any
      TM leaf, per the recorded route in Decisions.
- [x] Create `BimodalTools/LeafExportMain.lean` as the executable root, carrying `main` and nothing
      else, mirroring the `SentenceExport` / `TranslateSentenceMain` and `TableauBridge` /
      `TableauBridgeMain` split. The driver reads a certificate on stdin and never invokes the
      oracle itself, so the test is reproducible without the companion repository.
- [x] Add the matching `[[lean_exe]]` block to `lakefile.toml`, with `supportInterpreter = true` and *(deviation: altered — one row was also added to `scripts/c16-roots-baseline.txt`, a file not in this phase's declared scope. A new `lean_exe` root is a new C16 roots-batch key, so the three pre-existing `defsWithUnderscore` findings in `BimodalTools/CanonicalWire/Json.lean` surface under it with no baseline row. The row added is `3 BimodalTools.LeafExportMain BimodalTools.CanonicalWire.Json defsWithUnderscore`, identical in count, module and linter to the existing `CheckCertificateMain` and `TheoremLibraryPipelineMain` rows. Added by hand rather than by `--update`, which rewrites the file wholesale and would have blessed the recorded `BimodalLib.Diagnostics.Emit docBlame` finding the plan deliberately leaves red.)*
      a comment in the style of its neighbours naming the usage line.
- [x] Create a fixture file under `Tests/fixtures/` holding one real certificate in **both**
      serializations: the compact form `check_certificate` accepts, and the pretty-printed form it
      rejects. Add its row to `Tests/fixtures/README.md`.
- [x] Create `Tests/BimodalToolsTest/LeafExportTest.lean` pinning: the emitted query bytes for a
      known non-derivable leaf; the accepted certificate's verdict; and the rejected
      pretty-printed bytes' exact message, `expected a decimal numeral`. The second and third
      together are what make the compaction requirement a tested fact rather than a documented
      caveat.
- [x] Add a `#guard_msgs(error) in` pin for every `throwError` path the new tactic introduces.
- [x] Doc-comment every new declaration; lowerCamelCase `def` names with no non-trailing underscore.
- [x] Add import lines to `BimodalTools.lean` and `Tests/BimodalToolsTest.lean`, in sorted position. *(deviation: altered — only `BimodalTools.LeafExport` is added to `BimodalTools.lean`, not `LeafExportMain`. The root's own header records that `*Main` modules are deliberately absent because each declares a root-namespace `main` and two cannot share one environment; adding it would break the build. This follows the same task's own instruction two bullets earlier to mirror the `SentenceExport` / `TranslateSentenceMain` split, which imports exactly one of the pair.)*
- [x] Add rows for the two new modules to `BimodalTools/README.md` and the test module to
      `Tests/BimodalToolsTest/README.md`, and bump both `Last verified` stamps. `BimodalTools/README.md`
      is already on the stale list at baseline; `Tests/BimodalToolsTest/README.md` is not reached by
      `readme-lint.sh`'s roots at all, but is updated for accuracy.
- [x] Build explicitly: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
      BimodalTools BimodalToolsTest`, then `lake exe` the new root once against the fixture to
      confirm the round trip end to end.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`: this
      phase moves `tools-file-count`, `tools-line-count`, `tests-file-count` and
      `tests-line-count`, and the drift is commit-blocking.

**Timing**: 2.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts that one new `[[lean_exe]]` block and two new `BimodalTools`
modules suffice, and that no existing `BimodalTools` module needs editing because
`encodeFormula`/`printCanonical` are already public. Confirm at implementation time by checking that
`git diff --stat` names no existing file under `BimodalTools/CanonicalWire/`, and that
`bash scripts/lake_targets.py` (or the scripts that read it) still resolves every declared target
after the `lakefile.toml` edit.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
BimodalTools BimodalToolsTest` plus one `lake exe` run of the new root over the fixture covers the
edit: the changed modules are two new files in one library, their one enumerated dependent is the
tooling test library, and the executable root is exercised directly.

**Files to modify**:

- `BimodalTools/LeafExport.lean` - new: the fold, the canonical-wire emission, and the export tactic
- `BimodalTools/LeafExportMain.lean` - new: the executable root, `main` only
- `BimodalTools.lean` - add both new modules' import lines in sorted position
- `lakefile.toml` - add the `[[lean_exe]]` block for the new driver
- `BimodalTools/README.md` - add the two module rows and the wire-schema note; bump `Last verified`
- `Tests/BimodalToolsTest/LeafExportTest.lean` - new: the emitted-query, accepted-certificate and rejected-pretty-bytes pins
- `Tests/BimodalToolsTest.lean` - add the new test module's import line in sorted position
- `Tests/BimodalToolsTest/README.md` - add the test-module row; bump `Last verified`
- `Tests/fixtures/README.md` - add the new fixture's row
- `typst/generated/status.typ` - regenerate: this phase moves the `tools-*` and `tests-*` counts, and the drift is commit-blocking

Note on the fixture data file itself: it lands under `Tests/fixtures/` beside
`sentence-translation-fixtures.jsonl`, and its exact filename is the implementer's to fix once the
certificate's content is known. It is a new file, so no correction-target existence obligation
attaches to it.

**Verification**:

- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTools BimodalToolsTest`
  exits 0 with no warning.
- The new `lake exe` root, run on the fixture's compact certificate, returns an `acceptance` field —
  the stronger of the two documented values per `BimodalTools/README.md`, meaning Lean constructed
  the refutation term rather than merely deciding four conditions.
- The same root, run on the fixture's pretty-printed bytes, returns the exact message
  `expected a decimal numeral`, and the test asserts that string.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh`, read per-check: B3, C3, C6 and C26 PASS; C16's roots
  batch reports no entry above baseline beyond the recorded one; C5 and C20 baseline-unchanged.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`: no new broken file reference
  (the baseline is 0 and this is an absolute criterion, the sub-check being green at the starting
  commit), and the new-stale-date count does not exceed the recorded 10.

---

### Phase 4: The closing page's round trip, and the two corrections [NOT STARTED]

**Goal**: `docs/user-guide/proof-mode/closing.md` documents the round trip, the precedence and its
recorded amendment, the frame-class complementarity, the compaction requirement and the
stability-modal refusal; and two claims the research report identified in neighbouring documents are
corrected.

**Tasks**:

- [ ] Add a section to `docs/user-guide/proof-mode/closing.md` stating: the three-step precedence and
      that step (3)'s trigger is read as "a leaf the tableau cannot grade", naming that this amends
      the precedence `records/proof-mode.md`'s M14b block states; the frame-class complementarity
      (the tableau grades `Base`, `Dense` and `RTime`; the oracle serves `ZTime` alone); the
      compaction requirement, stated in the same sentence as the certificate field name, with the
      exact message a caller gets when they forget it; the stability-modal refusal and why it is a
      refusal rather than an export; and that a countermodel is a diagnostic that never closes a
      goal.
- [ ] State two honest limits in the same section: that the live-oracle run is a documented manual
      step and not a test, and that `BimodalLib` and `BimodalTools` are absent from `defaultTargets`,
      so the diagnostic and the export command are not available to someone who runs a bare
      `lake build`.
- [ ] Correct the claim in `closing.md`'s "Which decision procedures can close a leaf" table that
      lists `Compression.decidableValidZTime` without recording that it is not reachable by `decide`
      at any size — the recursion-depth exhaustion was measured twice, at the default
      `maxRecDepth` and at `maxRecDepth 100000`.
- [ ] Correct the empty-premises claim in `docs/development/proof-mode-transition-systems.md`:
      `decidableSemanticConsequenceZTime` covers `SemanticConsequenceIn FrameClass.ZTime Γ σ` at
      arbitrary finite `Γ`, so the fold is the right thing to send to the oracle because the oracle's
      CLI takes one formula, not because the Lean procedure requires it. Cite the declaration by
      **name** only. That file is 7 citations over its pinned C20 residual ceiling of 0, so a new
      `file.lean:NNN` citation anywhere in this edit is a real new finding.
- [ ] Also record in that same file that the tableau cannot grade a `ZTime` leaf, which is what makes
      its own division-of-labour section incomplete rather than wrong.
- [ ] Add the `Diagnose.lean` row to `BimodalLib/README.md`'s module table and bump its
      `Last verified` stamp. That README is already on the stale list at baseline, so this is an
      accuracy repair rather than a new-finding avoidance.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Scope Hypothesis**: this phase asserts that both correction targets exist and carry the claims
named. Both were confirmed present at plan time: `docs/user-guide/proof-mode/closing.md` (306 lines,
with a `## Which decision procedures can close a leaf` heading) and
`docs/development/proof-mode-transition-systems.md` (34,569 bytes). If either file's relevant claim
is absent when the phase runs — because another record amended it first — the implementer records
that the correction was already landed and does not invent a substitute target.

**Tier Justification**: every hunk in this phase is markdown prose with no compile or elaboration
surface, and a diff read-through confirming each changed hunk lies in prose is the covering check;
`bash scripts/check-module-invariants.sh`'s C5 and C20 checks are what catch the one failure mode
prose can still produce here, a broken module path or a bare `file.lean:NNN` citation.

**Files to modify**:

- `docs/user-guide/proof-mode/closing.md` - add the round-trip section; correct the decision-procedure table's `decidableValidZTime` row
- `docs/development/proof-mode-transition-systems.md` - correct the empty-premises claim; record the tableau's `ZTime` gate failure
- `BimodalLib/README.md` - add the `Diagnose.lean` row; bump `Last verified`

**Verification**:

- Diff read-through confirms every changed hunk lies inside markdown prose; no `.lean` path is
  staged in this phase, so `.githooks/pre-commit` is a fast no-op and no `status.typ` regeneration is
  owed.
- `grep -nE '[A-Za-z0-9_/]+\.lean:[0-9]+' docs/development/proof-mode-transition-systems.md | wc -l`
  does not exceed 9, the recorded baseline for that file, and
  `bash scripts/check-module-invariants.sh`'s C20 residual row for it reports no more than the
  recorded live 7.
- `bash scripts/check-module-invariants.sh`, read per-check: C5's unresolved-module-path count does
  not exceed the recorded 4; C20 tier 2's count does not exceed the recorded 9; C9D (zero
  task-number citations under `docs/`) PASSES.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports 0 broken file
  references — absolute, since that sub-check is green at the starting commit — and a new-stale-date
  count not exceeding the recorded 10.

---

### Phase 5: Re-measure the complementarity and close the task [NOT STARTED]

**Goal**: The gate table the whole plan turns on is re-measured against a freshly built binary
rather than a two-month-old one, every repository gate is read per-check against this plan's recorded
baselines, and the generated surfaces are confirmed reconciled.

**Tasks**:

- [ ] Build the bridge binary fresh and re-run the four-row gate table on `p → ⊥` at `Base`,
      `Dense`, `ZTime` and `RTime`: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 --
      build BimodalTools`, then pipe the four `tableau_decide` requests through
      `lake exe tableau_bridge`. Record the measured table.
- [ ] Compare the measured table against this plan's Baselines table. If `gated` at `ZTime` has
      become `true`, the complementarity the plan's Decisions rest on has changed: record that
      finding explicitly in the implementation summary and state which of the plan's reported
      verdicts it affects, rather than quietly re-running the phase work.
- [ ] Confirm the two hand-pinned refusal surfaces still hold: `bash scripts/check-proof-mode-error-coverage.sh`
      reports the unchanged 210 sites / 0 uncovered, and
      `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` is untouched by this task's diff.
- [ ] Confirm the generated surfaces are reconciled: `bash scripts/typst-sync-check.sh --counts-only`
      and `bash scripts/library-index.sh --check` both green; if `BimodalLib/INDEX.md` has drifted,
      regenerate it and stage the result.
- [ ] Run the repository gate battery and read it per-check against the recorded baselines:
      `bash scripts/check-module-invariants.sh` and
      `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`.
- [ ] Run the scoped touched-path check over this task's own touched paths:
      `bash .claude/scripts/verify-touched.sh <this task's touched paths>`, and record its verdict.
      Under `/orchestrate`, the complete gate set is deferred to the orchestration close rather than
      invoked independently here.
- [ ] Record, as a closing note in the implementation summary: that the stability-modal wire
      extension is a two-sided change filed as its own follow-up and not attempted here, and that
      `scripts/check-proof-mode-error-coverage.sh` does not reach this task's new diagnostic sites,
      so their pins are hand-maintained.

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts that `BimodalLib/INDEX.md` has not drifted, on the ground
that this task registers no `TheoremEntry` and no `CountermodelEntry` row, and that the index is
generated from the registered-entry walk. Confirm by running `bash scripts/library-index.sh --check`
and regenerating if it reports otherwise; the file is declared below for exactly that case.

**Files to modify**:

- `BimodalLib/INDEX.md` - regenerate only if `library-index.sh --check` reports drift; this task registers no new entry row, so no drift is expected
- `typst/generated/status.typ` - regenerate only if `--counts-only` reports residual drift after Phases 1-3

**Verification**:

- The freshly measured four-row gate table is recorded, and either matches this plan's Baselines
  table or its divergence is stated explicitly with the affected verdicts named.
- `bash scripts/check-proof-mode-error-coverage.sh` reports 210 sites and 0 uncovered, identical to
  the recorded baseline — absolute, since the gate is PASS at the starting commit and this task adds
  no site in its scope.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`; `bash scripts/library-index.sh --check`
  reports the index current. Both absolute, both green at the starting commit.
- `bash scripts/check-module-invariants.sh`, read per-check against the recorded baselines: C5 does
  not exceed 4 unresolved paths; C20 tier 2 does not exceed 9 citations and the residual row for
  `docs/development/proof-mode-transition-systems.md` does not exceed live 7; C16's roots batch
  reports no entry above baseline beyond `BimodalLib.Diagnostics.Emit docBlame`; every other check
  group PASSES, including C3's zero structural sorry inventory. The script's exit code is expected
  to stay 1 and is not the verdict.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`: 0 broken file references, and
  the new-stale-date count does not exceed 10.
- `bash .claude/scripts/verify-touched.sh <touched paths>` runs over this task's own paths and its
  verdict is recorded; the complete gate set is deferred to the orchestration close under
  `/orchestrate`, per `plan-format.md`'s Batch-aware deferral section.
- `git diff --stat` against `96bf87733` names no path under `FormalSystem/`, and does not name
  `FormalSystem/Automation/ProofMode/Close.lean` or
  `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This task's deliverables are elaborator surface, tooling surface, fixtures and documentation. It
proves no theorem and discharges no proof obligation, so there is no statement to pin. The rationale
is recorded under `## Decisions` above, per `plan-format.md`'s "Zero Lean Goals" subsection.

## Testing & Validation

- [ ] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib BimodalLibTest`
      exits 0 with no warning (under `--wfail`, a warning is a failure).
- [ ] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTools BimodalToolsTest`
      exits 0 with no warning.
- [ ] Every new `throwError` path carries a `#guard_msgs(error) in` pin asserting its message, and
      every new report carries a `#guard_msgs in` pin.
- [ ] The round trip is pinned in both directions: the compact certificate is accepted with an
      `acceptance` verdict, and the pretty-printed bytes are rejected with the exact message
      `expected a decimal numeral`.
- [ ] No existing acceptance test's assertions are edited;
      `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` is untouched.
- [ ] The diagnostic assigns nothing: a test confirms the goal is still open after the tactic runs.
- [ ] `bash scripts/check-proof-mode-error-coverage.sh` reports 210 sites and 0 uncovered.
- [ ] `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- [ ] `bash scripts/library-index.sh --check` reports the index current.
- [ ] `bash scripts/check-module-invariants.sh` read per-check against the baselines recorded above.
- [ ] `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` read baseline-relative.

## Artifacts & Outputs

- `BimodalLib/Countermodel/Diagnose.lean` — the diagnostic tactic: the lookup arm, the tableau arm
  with its grades and heuristic fallback, and the stability-modal refusal.
- `BimodalTools/LeafExport.lean` and `BimodalTools/LeafExportMain.lean` — the export tactic and its
  executable root, plus the matching `[[lean_exe]]` block in `lakefile.toml`.
- `Tests/BimodalLibTest/DiagnoseTest.lean` and `Tests/BimodalToolsTest/LeafExportTest.lean` — the
  `#guard_msgs` pins for every report and every refusal.
- A certificate fixture under `Tests/fixtures/`, carrying one certificate in both the accepted
  compact and the rejected pretty-printed serialization.
- A round-trip section in `docs/user-guide/proof-mode/closing.md`, plus the two corrections in
  `closing.md` and `docs/development/proof-mode-transition-systems.md`.
- Updated module tables and `Last verified` stamps in `BimodalLib/README.md`,
  `BimodalLib/Countermodel/README.md`, `BimodalTools/README.md`, `Tests/BimodalLibTest/README.md`,
  `Tests/BimodalToolsTest/README.md` and `Tests/fixtures/README.md`.
- Regenerated `typst/generated/status.typ`.

## Rollback/Contingency

Every phase is additive: four new Lean modules, two new test modules, one new fixture, one
`lakefile.toml` block, and prose added to three markdown files. Nothing existing is deleted and no
existing declaration is renamed, so reverting a phase is reverting its own commit.

Before any work that genuinely needs a working-tree rollback, take a durable checkpoint that does
**not** revert the tree: `bash .claude/scripts/git-snapshot.sh 967 --no-revert`. The reverting form
belongs only to an actual rollback — see `.claude/context/contracts/recovery.md`'s rollback rung for
the invocation shape, including its out-of-scope override flag — and is never a routine
start-of-phase precaution.

Two contingencies are specific to this task:

- **If the freshly measured gate table in Phase 5 shows `gated: true` at `ZTime`**, the
  complementarity the plan's step-(3) trigger rests on has changed. Do not re-scope silently: record
  the finding, state which reported verdicts it affects, and raise it. The export command and its
  fixture test remain correct and the task's DONE WHEN remains satisfied either way.
- **If `typst-sync-check.sh --fix` cannot run because the library is not built**, the remedy is the
  build, not `--no-verify`. Bypassing the hook defers the collision to CI's unbypassable Check 2
  rather than avoiding it.
