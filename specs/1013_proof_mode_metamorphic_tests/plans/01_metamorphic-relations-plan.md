# Implementation Plan: Task #1013

- **Task**: 1013 - Add metamorphic tests for the derivation proof mode
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: None
- **Research Inputs**: specs/1013_proof_mode_metamorphic_tests/reports/01_metamorphic-relations-research.md
- **Artifacts**: plans/01_metamorphic-relations-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true

## Overview

Add `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean`, imported by the `ProofModeTest.lean` aggregator. The file defines one `metamorphic` command that takes a statement and a script, elaborates the script against transformed statements under five relations (time reflection, substitution, renaming, calculus parity, frame monotonicity), prints one result matrix as an info message, and throws when a relation is violated. Each call is pinned with `#guard_msgs`. The command is ported from the compiled prototype in `specs/1013_proof_mode_metamorphic_tests/scratch/`, with the two corrections research identified (a separate "not expressible" parity outcome, and several substitutions per call). The work is one new test module; nothing under `FormalSystem/` changes.

### Research Integration

The plan takes these measured results from the research report as its design:

- The command generates `noncomputable example` variants, runs each against a cleared message log, and counts logged errors. A runner that only catches exceptions reports false passes.
- Reflection is two checks: the mirrored script on the mirrored statement, and `ltime_reflect` followed by the original script with letters replaced by their reflections.
- Mirroring swaps syntax node kinds through an explicit pair table (seven pairs measured), plus a component map for direction identifiers and name components.
- Renaming compares the instantiated derivation terms with `==` and prints the node count.
- Frame monotonicity is relative to a declared base (`at <class>`, default `Base`).
- Parity takes an `in [...]` list and has three outcomes per calculus: closes, refused (first message line pinned), not expressible.
- Statements stay in dot notation (`A.untl B`, `.top`) so they elaborate at every calculus that has the operator.
- Findings to pin, not repair: `△` scope under the `ltime_reflect` route; `lsometimes cases` under both reflection routes; four TM⁻ wrong-shape refusals (`ltemporal_cases`, `lprogress`, `ldense`, `llinearity cases`); Boolean and necessity/`G`/`H` scope reach beyond what `docs/user-guide/proof-mode/languages.md` states.

Premises re-checked at plan time against commit `0d97c0e0a`:

- 18 files under `Tests/BimodalTest/Automation/ProofMode/`: confirmed by `ls`.
- `ProofModeTest.lean` is an import-only aggregator with 18 sorted import lines: confirmed by reading it.
- `scripts/check-proof-mode-error-coverage.sh` check 6 requires every file in that directory to be imported by the aggregator: confirmed in the script header. The script passes at this commit (210 sites: 139 COVERED, 70 UNREACHABLE, 1 DYNAMIC).
- "about 650 cases" and "none is generated or relational" were re-measured by research (659 by two overlapping greps; `CarryingTest.lean` has one generated row audit; none relational). Not re-run here; neither figure is a work list.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap path was given in this dispatch.

## Goals & Non-Goals

**Goals**:
- A test module with a metamorphic command covering the five relations, built by the test driver.
- At least one script per operator family run under all five relations, each call pinned.
- One negative control per relation showing the command throws on a violating script.
- Every relation the mode does not satisfy kept in the file as a finding with its pinned refusal.

**Non-Goals**:
- Any change under `FormalSystem/`. Findings are recorded, not fixed.
- Correcting the stale reach statements in `docs/user-guide/proof-mode/languages.md` or `FormalSystem/Automation/ProofMode/README.md`.
- New rows in `scripts/proof-mode-error-coverage-manifest.txt`. The command raises no diagnostic under the two in-scope source directories.
- Generating statements or scripts at random. Each script is hand-chosen; only the variants are generated.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no theorem deliverable. The reason is recorded under Decisions.

## Decisions

- **Zero Lean goals.** The deliverable is a test command and its pinned calls. Every Lean declaration it produces is an anonymous generated `example`, so there is no named statement to pin.
- **The command lives in the test file.** The task says so, and it keeps the error-coverage site count unchanged.
- **"Size of the built derivation" means the instantiated derivation term**, compared up to binder names by `==`. The node count is printed beside it.
- **Frame monotonicity is relative to a declared base.** Read literally (closing at `FrameClass.Base`), the relation excludes the ZTime, Dense and RTime families, for which no script closes at `Base`.
- **A wrong-shape refusal at a calculus is a finding.** The matrix pins it with a one-line comment. The command does not treat it as a violation, because the task says an unsatisfied relation is recorded with a pinned refusal.
- **The matrix prints non-default lines only**: refusals, findings, "not expressible" entries and the node count, plus one summary line. A full matrix is about fifteen lines per call.
- **Refusal text is the first line of the message.** `failed to synthesize` messages carry a hint line that can change with the toolchain.
- **`typst/generated/status.typ` is regenerated in every phase that changes a `.lean` file.** It carries `tests-file-count` and `tests-line-count`, and `.githooks/pre-commit` refuses a commit that stages a `.lean` path while it has drifted. The task's recorded `file_scope` names only the two Lean files; this plan's `Files to modify` blocks are the fuller list.
- **One README row.** `Tests/BimodalTest/Automation/README.md` lists the ProofMode test files in a table. It is not registered as an exhaustive inventory, so the row is housekeeping, done in the last phase.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A sibling task's uncommitted `.lean` file moves other fields in `status.typ` when `--fix` runs on the shared tree | M | M | After `--fix`, read the `status.typ` diff. Only `tests-file-count` (plus one, first phase only) and `tests-line-count` should move. If another field moved, do not commit that delta: follow the hook's own printed guidance for a concurrent writer, record it with `issue-record.sh`, and report it in the handoff |
| A pinned `error:` expectation fullmatches a site template and changes the error-coverage Tier B result | M | L | Matrix output is `info:`; control errors carry the prefix `metamorphic relation violated:`. Run `scripts/check-proof-mode-error-coverage.sh` in the last phase and compare against the measured baseline |
| Pinned Lean-internal message text drifts with the toolchain | L | M | Pin the first line only |
| Mirror tables miss a tactic kind added later | M | L | A completeness check in the file fails when an `luntil*`/`lsince*` kind has no pair |
| `lclose` refuses a substituted goal with 16 or more distinct leaves | L | M | Keep `lclose` scripts to few letters; if a substitution still hits the limit, pin the refusal as a finding |
| Build time grows with the number of calls | L | M | About 14 variants per call; research measured roughly one minute for 16 calls. Keep the module to 20-25 calls |
| A lint warning in the new file fails CI, which builds with `--wfail` | M | M | Treat any warning from the module build as a failure. Do not use `show` to exploit a definitional equality. Scope any `set_option linter.* false` with `in` |
| The scratch prototype is copied with a defect research already found | M | L | Phase 2 replaces the prototype's parity refusal handling with the statement-alone pre-elaboration; Phase 3 pins TM⁻ `untl`/`prev` rows as "not expressible" |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel.

All four phases edit the same file, so the plan is a sequence.

**Shared build and gate commands** (run from the repository root):

- Module build: `bash .claude/scripts/lake-build-guard.sh build --timeout 900 -- build BimodalTest.Automation.ProofMode.MetamorphicTest`
- Count regeneration: `bash scripts/typst-sync-check.sh --fix`, checked by `bash scripts/typst-sync-check.sh --counts-only`
- Narrowed shell check: `bash .claude/scripts/verify-touched.sh --task-dir specs/1013_proof_mode_metamorphic_tests PATH...` over the phase's whole `Files to modify` set in one call

**Measured baseline for the narrowed shell check** (commit `0d97c0e0a`, one call over the four paths this plan touches, before any edit): 84 passed, 5 failed, 10 skipped, 99 total. The two Lean paths classify as OWED and fall back to the free cost class. The five failing suites are `test-lint-postflight-boundary.sh`, `test-lint-state-writer-boundary.sh`, `test-return-meta-status-vocabulary.sh`, `test-specs-artifact-corpus.sh` and `test-task-lookup-lib.sh`. Every criterion below that names this check is relative to that set. Other gates measured green at the same commit: `typst-sync-check.sh --counts-only` (MISMATCH_COUNT=0), `check-module-invariants.sh --emit-inventory --check` (PASS INV), `check-proof-mode-error-coverage.sh` (PASS, 210 sites).

### Phase 1: Command core, substitution and renaming [COMPLETED]

**Goal**: A compiling `MetamorphicTest.lean` whose `metamorphic` command runs the substitution and renaming relations on Boolean scripts, wired into the aggregator.

**Tasks**:
- [x] Re-read `Tests/BimodalTest/Automation/ProofModeTest.lean` immediately before editing, then add `import BimodalTest.Automation.ProofMode.MetamorphicTest` in sorted position (between `ModalTest` and `TemporalBooleanProgressTest`). *(deviation: altered — sorted position is after `LivenessTest`, before `ModalBooleanTest`; the parenthetical named the wrong neighbours)*
- [x] Create `MetamorphicTest.lean` with the repository copyright header (copy the shape from `InstancesTest.lean`) and a module docstring stating the five relations, the three parity outcomes and what a finding is.
- [x] Port the surface syntax from `scratch/metamorphic-prototype.lean`: `metamorphic [at <class>] [in [<calculi>]] <letters> : [<context>] ⟹ <conclusion> := by <script>`. Parse `at` and `in` now; they are used in Phase 2.
- [x] Write the variant runner: build a `noncomputable example` for a variant, save and clear the message log, elaborate, collect logged errors, restore the log. A variant closes only when no error was logged and no exception was thrown. Return the first line of the first error otherwise.
- [x] Write letter substitution over the statement and the script. A letter inside a dotted identifier (`A.imp`) is rebuilt as `(t).imp`. Run three substitutions per call: all-implication, all-conjunction, and a modal/temporal mix (`P.imp Q.box` for even letters, `P.allFuture.and Q` for odd).
- [x] Write renaming: collect bound hypothesis names from `lstart`, `lintro`, `lhave` and every identifier after an `as` atom; rename only those. Elaborate `fun letters => (by script : statement)` for both scripts and compare with `==`. Report the node count.
- [x] Emit one info message per call: a summary line, then non-default lines only. Throw `metamorphic relation violated: <relation>: <detail>` when a relation fails.
- [x] Add the two Boolean family calls (`lapply`/`lexact`, and `lclose`), each under `#guard_msgs`.
- [x] Run the module build. Fix any warning as an error.
- [x] Run `bash scripts/typst-sync-check.sh --fix`, read the `status.typ` diff per the Risks table, and stage it with the two Lean files.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The module build `bash .claude/scripts/lake-build-guard.sh build --timeout 900 -- build BimodalTest.Automation.ProofMode.MetamorphicTest` covers the edit, because the new file is a leaf with no importer except the import-only aggregator; `verify-touched.sh` run once over this phase's path set at `0d97c0e0a` selects no suite that reads a Lean path and reports the five pre-existing failures named above.

**Scope Hypothesis**: The prototype's runner, substitution and renaming code port with only the changes listed here. Confirm by building; where the prototype and this task list disagree, the task list governs.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` - new file: header, command syntax, runner, substitution, renaming, two Boolean calls
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - one import line
- `typst/generated/status.typ` - regenerated `tests-file-count` and `tests-line-count`

**Verification**:
- The module build exits 0 with no warning.
- Both Boolean calls pass their `#guard_msgs` pins; the `lclose` call reports zero renamed names.
- `bash scripts/typst-sync-check.sh --counts-only` reports MISMATCH_COUNT=0.
- `verify-touched.sh` over the three paths reports no failing suite outside the five named in the baseline.

---

### Phase 2: Reflection, frame monotonicity and calculus parity [COMPLETED]

**Goal**: The command runs all five relations, with the mirror tables, the frame-class ladder and the three-outcome parity check.

**Tasks**:
- [x] Reflection, mirrored route: add the syntax-kind pair table (`luntil`/`lsince` and their `Intro`, `Contract`, `Expand`, `Induction`, `Gap` forms, plus `linvariantWeakFuture`/`linvariantWeakPast`) and the component map for direction identifiers (`future`/`past`, `next`/`prev`) and name components (`allFuture`, `someFuture`, `untl`, `kPlus` and their mirrors). Mirror both the statement and the script; the mirrored script must close the mirrored statement.
- [x] Reflection, `ltime_reflect` route: prefix the script with `ltime_reflect`, replace each letter in script terms by its reflection (`B.reflectTime`) using the Phase 1 substitution, and run it against the mirrored statement.
- [x] Add a completeness check for the kind table: enumerate the tactic syntax kinds whose name begins `luntil` or `lsince` (and the two `linvariantWeak*` kinds) from the environment and fail when one has no pair. Use the grep in the report's appendix (`syntax|declare_syntax_cat|^elab|^macro` over `FormalSystem/Automation/ProofMode/*.lean`) to confirm the table against the source before pinning it.
- [x] Frame monotonicity: honour `at <class>`. Check that the script closes at every concrete class above the base, closes at an abstract class carrying a `base ≤ fc` certificate, and, when the base is above `Base`, is refused below the base. The below-base refusal goes in the matrix.
- [x] Calculus parity: honour `in [...]` (default all five). For each of TM, TM⁺, TM⁻, TM⋆, TM▷, first elaborate the statement type alone; if that fails, report "not expressible". Otherwise run the script and report "closes" or the first refusal line. Throw when a listed calculus does not close or an unlisted one does.
- [x] Re-run the two Boolean calls under all five relations and update their pins.
- [x] Add one modal call (`lmodal_intro necessity`) and one temporal call (`luntil intro`) as the first non-Boolean pins, with their `in [...]` lists taken from the report's parity table.
- [x] Run the module build, then `typst-sync-check.sh --fix`, and stage `status.typ` with the Lean file.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The same single-module build covers the edit, since this phase changes only the leaf test file; `verify-touched.sh` over this phase's two paths selects no suite that reads a Lean path.

**Scope Hypothesis**: Seven kind pairs suffice, and the five calculi and the frame-class ladder are as the prototype names them. Confirm the pairs with the completeness check and the appendix grep; confirm the calculi and classes by the build. A pair or class the check finds beyond these is added to the table, not ignored.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` - reflection, frame and parity relations; kind-table completeness check; modal and temporal calls
- `typst/generated/status.typ` - regenerated `tests-line-count`

**Verification**:
- The module build exits 0 with no warning.
- The `luntil intro` call closes under the mirrored route, which fails without the kind table.
- The `luntil intro` matrix reports TM⁻ as "not expressible", not as a refusal.
- The kind-table completeness check passes.
- `bash scripts/typst-sync-check.sh --counts-only` reports MISMATCH_COUNT=0.

---

### Phase 3: Family scripts and pinned findings [COMPLETED]

**Goal**: One pinned call per operator family under all five relations, with every finding recorded where it occurs.

**Tasks**:
- [x] Add the remaining family calls from the report's family table, following the family scheme in `records/proof-mode-architecture.md`: Temporal (`ltemporal_cases`, `llinearity cases`, `ltemporal_intro always`, `lsometimes cases`), ModalBoolean (`lfold diamond`), TemporalBoolean (`lprogress using`, `lleadsto of_imp`), ModalTemporalBoolean (`ltemporal_intro future keeping [□]`), TemporalZTime (`lstep past`, `at ZTime`), TemporalDense (`ldense future`, `at Dense`), TemporalRTime (`luntil gap`, `at RTime`). Take the scripts from `scratch/metamorphic-prototype.lean` and `scratch/metamorphic-prototype-more-cases.lean`.
- [x] Add the `lcases` pattern call (`⟨a, b⟩` and `(a | b)`), which research ran at TM⋆ and TM▷ only; run it at all five calculi and pin what is measured.
- [x] Pin each call's matrix with `#guard_msgs`. Take each refusal line from the build output of this phase, not from the report: the report's lines are the expectation to compare against, and a difference is recorded with `issue-record.sh`.
- [x] Mark each finding with a one-line comment above its call naming what the mode does not satisfy:
  - `ltemporal_intro always`: `ltime_reflect` route refuses (`the goal does not have the requested universal modality`); the mirrored route closes.
  - `lsometimes cases`: both routes fail. The tactic opens branches in past, present, future order, which mirroring does not reverse.
  - `ltemporal_cases`, `lprogress using`, `ldense future`, `llinearity cases` at TM⁻: a goal-shape message where the task expects an instance-absence message.
  - Boolean scripts at all five calculi and necessity/`G`/`H` scope scripts at TM⁻: closes, beyond what `docs/user-guide/proof-mode/languages.md` states.
- [x] Give the command a way to accept a known finding without throwing, so a finding call stays green while its refusal is pinned. A relation failure outside the declared findings still throws.
- [x] Add a short section docstring listing the findings in one place.
- [x] Run the module build, then `typst-sync-check.sh --fix`, and stage `status.typ` with the Lean file.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: The same single-module build covers the edit, since this phase adds calls and pins to the leaf test file only; `verify-touched.sh` over this phase's two paths selects no suite that reads a Lean path.

**Scope Hypothesis**: The report's family table (15 rows) and parity table give the outcome of every call. Confirm each by the build; a call whose measured outcome differs from the report is pinned at the measured value and recorded as an issue, and a newly failing relation is added as a finding.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` - family calls, pinned matrices, finding comments, findings docstring
- `typst/generated/status.typ` - regenerated `tests-line-count`

**Verification**:
- The module build exits 0 with no warning.
- Every family named in `records/proof-mode-architecture.md` has at least one call that runs under all five relations. Check by listing the calls against that file's "Families" section.
- Each of the findings listed above appears with a pinned refusal line and a comment.
- `bash scripts/typst-sync-check.sh --counts-only` reports MISMATCH_COUNT=0.

---

### Phase 4: Negative controls and acceptance gates [COMPLETED]

**Goal**: A control per relation proving the command throws on a violation, and the task's DONE-WHEN bar met.

**Tasks**:
- [x] Add five negative controls, each a `metamorphic` call under `#guard_msgs` whose pinned output is the command's own `metamorphic relation violated:` error:
  - Reflection: `lapply (ConnectDerived.connectPast A)`, which cites a one-direction library fact.
  - Substitution: `fail_if_success lsplit` before `lexact`, on a goal that is a bare letter.
  - Renaming: a `run_tac` that looks a hypothesis up by the name literal `` `hA ``.
  - Calculus parity: the `lfold diamond` script with `in [TM]`, which closes at the unlisted TM⁺.
  - Frame monotonicity: `exact (identity A : ⊢ A.imp A)`, which does not lift; beside it the positive twin with `lexact`, which closes at every class. *(deviation: altered — stated over the empty context with `in [TM]`, so only the frame relation fails)*
- [x] Confirm each control fails for the stated reason by reading the pinned message, not only that it throws.
- [x] Add one row for `ProofMode/MetamorphicTest.lean` to the table in `Tests/BimodalTest/Automation/README.md`. Re-read the file immediately before editing.
- [x] Run the module build, then `typst-sync-check.sh --fix`.
- [x] Run `bash scripts/check-proof-mode-error-coverage.sh`. Expected: PASS with the same 210 sites and dispositions as the baseline. If the site total differs for a reason outside this task's files, compare against a re-run on the starting commit before treating it as this task's change.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory --check`.
- [x] Run `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- test` and confirm the test driver builds the new module.
- [x] Run `verify-touched.sh` once over this plan's four paths.

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` - five negative controls and the frame positive twin
- `Tests/BimodalTest/Automation/README.md` - one table row
- `typst/generated/status.typ` - regenerated `tests-line-count`

**Verification**:
- All five controls are pinned and each pinned message names its relation.
- `lake test` exits 0 and its log shows `BimodalTest.Automation.ProofMode.MetamorphicTest` built.
- `check-proof-mode-error-coverage.sh` exits 0, including its import-closure check.
- `check-module-invariants.sh --emit-inventory --check` and `typst-sync-check.sh --counts-only` exit 0.
- `verify-touched.sh` over `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean`, `Tests/BimodalTest/Automation/ProofModeTest.lean`, `Tests/BimodalTest/Automation/README.md` and `typst/generated/status.typ` reports no failing suite outside the five named in the baseline.
- The complete gate set is deferred by name to the orchestration close. Under a standalone run with no orchestration close, run `bash .claude/scripts/verify-deploy.sh` here and report only findings that name this plan's four paths as this task's. *(this dispatch: deferred to the batch close per the Batch Gate Deferral directive; scoped discharge was `verify-touched.sh` over the four paths, with the two Lean paths recorded as owed in `records/full-sweep-owed.jsonl`)*

## Testing & Validation

- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- test` exits 0 and builds the new module.
- [x] At least one call per operator family runs under all five relations.
- [x] Five negative controls, one per relation, each throw with a pinned message.
- [x] Every finding is in the file with a pinned refusal and a comment.
- [x] `scripts/check-proof-mode-error-coverage.sh` passes with the baseline's 210 sites.
- [x] `git diff --stat 0d97c0e0a -- FormalSystem/` is empty for this task's commits.

## Artifacts & Outputs

- `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` (new, estimated 350-450 lines; well under the 1500-line `longFile` ceiling)
- `Tests/BimodalTest/Automation/ProofModeTest.lean` (one import line)
- `Tests/BimodalTest/Automation/README.md` (one table row)
- `typst/generated/status.typ` (regenerated counts)
- `specs/1013_proof_mode_metamorphic_tests/summaries/01_metamorphic-relations-summary.md`

## Rollback/Contingency

Each phase leaves a building module, so the work can stop after any phase with the relations done so far pinned. To withdraw the task entirely, remove the import line from `ProofModeTest.lean`, delete `MetamorphicTest.lean`, remove the README row, and re-run `bash scripts/typst-sync-check.sh --fix`; nothing else depends on the file. Revert by new commits, not by resetting history, since sibling tasks commit on the same branch.

If a relation cannot be implemented as designed (for example the abstract-class certificate does not elaborate), keep the part that works, pin the failing part as a finding with its message, and say so in the summary. If the module build cannot be made warning-free within the phase, stop with the phase marked `[PARTIAL]` and the failing output recorded, instead of suppressing a linter file-wide.
