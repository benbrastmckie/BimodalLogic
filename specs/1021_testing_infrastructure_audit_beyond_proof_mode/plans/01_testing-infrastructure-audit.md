# Implementation Plan: Task #1021

- **Task**: 1021 - Audit the testing infrastructure outside the proof mode and revise the testing standard
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/1021_testing_infrastructure_audit_beyond_proof_mode/reports/01_testing-infrastructure-audit.md
- **Artifacts**: plans/01_testing-infrastructure-audit.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false

## Overview

The research report audited the three Lean test libraries and every CI stage against five
methodology rules and found all three landing documents materially stale. This plan turns that
audit into a rewritten `docs/development/TESTING_STANDARDS.md` (five rules, one in-repo exemplar
each, two audit tables), brings `docs/development/PROPERTY_TESTING_GUIDE.md` and
`Tests/README.md` into agreement with it, and renders a proposal packet of follow-up records
without filing any. The task edits documentation only: no test file, gate script, baseline or
workflow is changed. Done when the standard carries the five rules with an existing in-repo
example each, every test library area and every CI step has an audit-table row, and each packet
record names an edit target that exists on disk.

### Research Integration

Integrated from `reports/01_testing-infrastructure-audit.md`:

- The "six test libraries" in the task description is wrong: `lakefile.toml` declares six
  `lean_lib` targets, three of which are test libraries. Re-derived in this dispatch at
  `0d97c0e0a`: 6 `[[lean_lib]]` tables, `testDriver = "BimodalTest"`, 128 `.lean` files and
  38,380 lines under `Tests/`, `expected=12` in `.github/workflows/ci.yml`. All four agree with
  the report.
- The report's assertion census, the 72 print-only `#eval` figure, the 45-49 `example : True`
  figure and the "none found" negative-control entries each carry a `COVERAGE-UNVERIFIED` mark in
  the report. They are carried here unverified [CARRIED-UNVERIFIED: reports/01_testing-infrastructure-audit.md
  "Assertion census" and "Audit table: CI stages and gates"] and Phase 1 re-derives every one that
  the standard will quote.
- The report's rule/exemplar table, the two audit tables, the landing-document discrepancy lists
  and the 11-record packet are the content source for Phases 2-6.

Three plan-time measurements differ from, or add to, what the report recorded:

- `bash scripts/check-module-invariants.sh --no-build` exits 0 at `0d97c0e0a` (wall 1m23s on this
  workstation). The report did not run it; the carried Runtime Budget figure is about 23.6s.
- `gh run list --workflow ci.yml` works from this workstation, so runner-measured step durations
  are obtainable. The report states that no runner-measured gate cost is on record.
- The report's library table has seven `BimodalTest` area rows; `Tests/BimodalTest/` has nine
  subdirectories (`ForMathlib/` and `Property/` have no row).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied in this dispatch (`roadmap_path` absent, `roadmap_flag` absent).

## Goals & Non-Goals

**Goals**:
- Rewrite `docs/development/TESTING_STANDARDS.md` around five rules a new test or gate must meet,
  each with one exemplar path and one counter-example path that exist in the tree.
- Put an audit table in the standard with one row per test library area and one per CI stage or
  gate, answering the six audit questions.
- Make `docs/development/PROPERTY_TESTING_GUIDE.md` and `Tests/README.md` agree with the standard
  and with the tree (commands that exist, constructs the tree uses).
- Render a proposal packet, one record per library area or gate that fails a rule, each with a
  concrete edit target confirmed to exist.

**Non-Goals**:
- Editing any `.lean` test, any `scripts/` gate, any baseline or allowlist, or
  `.github/workflows/ci.yml`. Those are packet content.
- Filing the packet's records. The packet is rendered for the user.
- Auditing the proof-mode stack (`Tests/BimodalTest/Automation/ProofMode/`, the proof-mode
  sweep). It is a source of exemplars only.
- Editing any document outside the three landing files, including the stale sibling READMEs and
  the files the two concurrent sibling tasks own.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Quoted counts rot or were miscounted by the report's single-pass regexes | M | H | Phase 1 re-derives each; the standard cites the command beside any number it keeps, and prefers the command alone |
| The standard states rules most of the tree does not meet | M | H | The standard binds new tests and gates; each audit row states its current status; existing debt is the packet |
| A sibling task changes a file this plan cites as an exemplar (`Tests/BimodalTest/Automation/ProofModeTest.lean`, `MetamorphicTest.lean`) | L | M | Cite proof-mode files by path only, never by line number; re-read each landing file immediately before editing |
| Record-versioning or task-number language enters a `docs/` deliverable during a rewrite ("no longer", "previously", "the old section") | M | M | Both lints run per phase on the touched file; the standard describes the current design only |
| Rewriting section headings breaks inbound links | L | L | Measured at plan time: no file outside `specs/` links to an anchor inside either doc; C13 in `check-module-invariants.sh` catches a broken relative link |
| `gh` is unavailable or the last runs lack the needed steps at implementation time | L | M | Phase 1 falls back to locally measured times, labelled as such; the cost column never presents a local time as a runner time |

## Decisions

- **Three libraries, not six.** The audit table rows come from `lakefile.toml` and the directory
  listing, not from the description's count. The description's DONE WHEN ("every test library
  and CI gate has a row") is met on the corrected population.
- **Rows are derived, not carried.** The library rows are checked against
  `ls -d Tests/BimodalTest/*/` and the CI rows against the step `id:` lines of
  `.github/workflows/ci.yml`. This applies the standard's own first rule to its own table, and it
  is what exposes the missing `ForMathlib/` and `Property/` rows.
- **The packet lives in the task directory.** It is written to
  `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/proposal-packet.md` and
  reproduced in the implementation summary. A `specs/` file may name task records and edit
  targets freely; the `docs/` standard may not.
- **Stale documents outside the three landing files become a packet record**, not an edit. The
  report notes `Tests/BimodalTest/README.md` and `Tests/BimodalToolsTest/README.md` "for the
  packet" but its 11-row table omits them; Phase 6 adds the record.
- **Tier Justification wording.** `suite_selection_select`, run once over the three landing
  paths, returns the unmapped sentinel together with 21 agent-system shell suites, all attributed
  to `Tests/README.md`; none of them reads that file. The justifications below therefore name the
  commands that do check these paths (`verify-touched.sh`, the two deliverable lints, and the
  repository's own `check-module-invariants.sh`) and make no suite-list claim.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4, 5 | 3 |
| 5 | 6 | 4, 5 |

Phases within the same wave can execute in parallel.

**Recorded baselines** (measured in this plan dispatch at starting commit `0d97c0e0a`):

| Gate | Invocation | Result at `0d97c0e0a` |
|---|---|---|
| Module invariants, build-free | `bash scripts/check-module-invariants.sh --no-build` | exit 0 |
| Task-reference lint | `bash .claude/scripts/check-task-references.sh <file>` on each landing file | exit 0, 0 occurrences, all three |
| Record-versioning lint | `bash .claude/scripts/check-record-versioning.sh <file>` on each landing file | exit 0, 0 occurrences, all three |
| README lint over `Tests` | `bash scripts/readme-lint.sh Tests` | exit 1: 5 missing READMEs, 12 broken references, 5 new stale dates, 4 new missing dates; 4 finding lines name `Tests/README.md` (3 `NOT LISTED`, 1 `MISSING DATE`) |

The first three are green, so their criteria below are absolute. The fourth is not green and is
not run in CI over `Tests`; its criterion in Phase 5 is baseline-relative.

### Phase 1: Re-derive the audit evidence [COMPLETED]

**Goal**: Replace every carried figure the standard will quote with one re-derived at
implementation time, and settle the audit-table row populations, in one evidence record the later
phases read from.

**Tasks**:
- [x] Create `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/audit-evidence.md`.
  Record the commit it was measured at. *(completed)*
- [x] Row populations: list `ls -d Tests/BimodalTest/*/`, the three test-library roots in
  `lakefile.toml`, `Tests/fixtures/`, and every step `id:` in `.github/workflows/ci.yml` plus the
  lean-action and compile-only steps. State for each whether it gets its own audit row or is
  folded into a named row, with the reason. `ForMathlib/` and `Property/` must be assigned. *(completed)*
- [x] Assertion census: re-run the per-area counts with the report's regexes and a second,
  differently shaped pattern for each construct; record both and the command. Where they disagree
  record a range. *(completed: second classifier gives ranges; see evidence record section 3)*
- [x] Print-only `#eval` blocks: confirm by reading, per file, the blocks in the three largest
  files (`ProofSearchTest.lean`, `EdgeCaseTest.lean`, `ProofSearchBenchmark.lean`); record the
  remaining files' counts as heuristic candidates. *(completed: 62 print-only, not 72)*
- [x] `example : True`: resolve the report's 45 versus 49 discrepancy by listing the lines. *(completed: 45 live in Integration; the 4-line gap is commented-out examples)*
- [x] Negative controls: for each gate the report marks "none found", read the script's header
  and any `scripts/test-*` companion rather than relying on the keyword search; record found or
  not found with the file read. *(completed)*
- [x] Baseline kinds: for each gate with a committed baseline or allowlist, record from the
  script text whether a stale row fails or is only reported. *(completed)*
- [x] CI cost: run `gh run list --workflow ci.yml --limit 10 --json databaseId,conclusion,headBranch`,
  pick the most recent run in which the audited steps executed, and record per-step durations
  from `gh run view <id> --json jobs`. Record the run id. If `gh` fails or no run qualifies, say
  so and record local wall times for the build-free gates only, labelled local. *(completed: runner durations from runs 46835436072, 45964706775, 45520668388)*
- [x] Do not run `lake build`, the full `check-module-invariants.sh`, or `check-evidence-probes.sh`
  for timing; mark those "not measured locally". *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Scope Hypothesis**: Carried from the report and to be confirmed here: 10 library/area rows
growing to at most 12 once `ForMathlib/` and `Property/` are assigned; 16 CI rows (3 lean-action
stages, 1 combined compile row, 12 reported gates); `.github/workflows/ci.yml` has 13 `id:` lines
at `0d97c0e0a`. Confirm by the listings above; the evidence record's counts supersede these.

**Tier Justification**: The only file written is a `specs/**` record with no compile surface, so
the covering check is the diff read-through plus confirming each recorded command re-runs to the
recorded value.

**Files to modify**:
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/audit-evidence.md` - new evidence record

**Verification**:
- Every figure in the record sits beside the command that produced it and the commit measured.
- Every subdirectory of `Tests/BimodalTest/` and every CI step id appears in the row-population
  section with a row assignment.
- Each "negative control" and "baseline kind" entry names the file read.
- The cost section states its source per row: runner (with run id), local, or not measured.

---

### Phase 2: Rewrite the standard around the five rules [COMPLETED]

**Goal**: `docs/development/TESTING_STANDARDS.md` states what a green run certifies and the five
rules a new test or gate must meet, each with an exemplar and a counter-example from the tree,
with the stale material removed.

**Tasks**:
- [x] Re-read `docs/development/TESTING_STANDARDS.md` immediately before editing. *(completed)*
- [x] Write the opening section: what `lake test` certifies (`BimodalTest` compiles; the test
  driver is a library), what the two sibling test libraries' build steps certify, and that a green
  build is not by itself evidence a test asserted anything. *(completed)*
- [x] Write one section per rule, in this order: derived over declared; negative control required;
  generated or sampled inputs where an input space exists; ratchet over allowlist; output-pinning
  over success-only. Each states the rule as a requirement on a new test or gate, names one
  exemplar path and one counter-example path from the report's rule table, and says how a
  reviewer checks compliance. *(completed)*
- [x] Confirm each exemplar and counter-example against the file before citing it: open it and
  check that it does what the rule section says. Replace any that does not. *(completed)*
- [x] Keep the "What May Stay in the Library" subsection; add that the bare-`#eval` rule applies
  under `Tests/` as well, and that C27 enforces it for `FormalSystem/` only. *(completed)*
- [x] Correct the organization and naming sections against the tree: the directory tree lists
  only paths that exist and includes `Integration/`, `Property/`, `ForMathlib/` and the two
  sibling libraries; code samples use imports, names and tactics that occur in the tree;
  `example` carries no name. *(completed)*
- [x] Remove the percentage coverage tables, the quoted `ci.yml` fragment and
  `lake test -- --verbose`, the universally quantified theorems presented as property tests, and
  any TDD sample that introduces a declaration the tree does not have. Replace the CI section
  with a pointer to `docs/development/CI_CD_PROCESS.md` and to the audit table of Phase 3. *(completed: the TDD section and the testing-mistakes and test-documentation sections were removed outright; each cited declarations or coverage figures absent from the tree)*
- [x] Leave a clearly titled, empty-bodied placeholder heading for the audit tables only if Phase
  3 is not run in the same sitting; otherwise omit it. *(completed: placeholder omitted, Phase 3 runs in the same sitting)*
- [x] State the current design only: no task numbers, no account of what the document used to say. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: prose

**Scope Hypothesis**: Carried from the report's "Landing-document discrepancies": sections 1, 2,
4, 5 and 7 of the 447-line file are rewritten and section 3 corrected, with "What May Stay in the
Library" retained. Confirm by reading the file; sections 6, 8 and 9 are to be checked on the same
criteria and corrected where they cite something absent from the tree.

**Tier Justification**: A markdown-only edit to one `docs/` file, covered by
`bash .claude/scripts/verify-touched.sh docs/development/TESTING_STANDARDS.md` together with
`bash scripts/check-module-invariants.sh --no-build`, whose C5, C12 and C13 checks resolve the
module names, paths and links the document cites.

**Files to modify**:
- `docs/development/TESTING_STANDARDS.md` - rewrite around the five rules; exists at `0d97c0e0a`

**Verification**:
- Five rule sections are present, and every exemplar and counter-example path in them passes
  `test -e`.
- `grep -n 'import Bimodal$\|modal_auto\|lake test -- --verbose\|SoundnessTest\|CompletenessTest' docs/development/TESTING_STANDARDS.md`
  returns nothing.
- `bash scripts/check-module-invariants.sh --no-build` exits 0 (absolute; green at `0d97c0e0a`).
  Allow 2 minutes; run detached with a bounded wait if the tool ceiling is at risk.
- `bash .claude/scripts/check-task-references.sh docs/development/TESTING_STANDARDS.md` and
  `bash .claude/scripts/check-record-versioning.sh docs/development/TESTING_STANDARDS.md` each
  exit 0.

---

### Phase 3: Add the audit tables to the standard [COMPLETED]

**Goal**: The standard carries an audit table with a row for every test library area and every
CI stage or gate, answering the six audit questions from the Phase 1 evidence.

**Tasks**:
- [x] Re-read `docs/development/TESTING_STANDARDS.md` immediately before editing. *(completed)*
- [x] Add the library table: one row per population entry fixed in Phase 1. Columns: what a pass
  certifies; what it cannot; negative control; input provenance (generated, sampled, hand-chosen);
  output-pinned or elaboration-only; which rules the row currently fails. *(completed: 12 rows)*
- [x] Add the CI table: one row per stage or gate fixed in Phase 1. Columns: what a pass
  certifies; what it cannot; negative control; baseline kind (derived, equality, ratchet, one-way
  allowlist, none); cost with its source. *(completed: 16 rows; a Rules-not-met column added to this table as well, so each failing gate links its rule)*
- [x] Take cell content from the report's two audit tables, corrected by the Phase 1 evidence.
  Where the evidence left an entry unconfirmed, write "not established" rather than the report's
  guess. *(completed)*
- [x] State above the tables how each row population is derived (the two listing commands), so a
  reader can detect a missing row. *(completed: derivation loops report 0 misses)*
- [x] Record the two scope holes as row content, not commentary: `readme-lint.sh` is not invoked
  over `Tests`; `check-paper-definitions.sh` takes the skip path in CI. *(completed)*
- [x] Prefer a command over a number in any cell; where a number stays, the command is beside it. *(completed)*
- [x] Link each "fails rule" cell to the corresponding rule section. *(completed)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: prose

**Scope Hypothesis**: Row counts are those fixed by Phase 1's evidence record, not the report's
10 and 16. Confirm by the two derivation checks in Verification below.

**Tier Justification**: A markdown-only edit to one `docs/` file, covered by
`bash .claude/scripts/verify-touched.sh docs/development/TESTING_STANDARDS.md` together with
`bash scripts/check-module-invariants.sh --no-build` (C12 and C13 resolve the script and test
paths the table cells cite).

**Files to modify**:
- `docs/development/TESTING_STANDARDS.md` - add the two audit tables

**Verification**:
- For each directory printed by `ls -d Tests/BimodalTest/*/`, its name appears in the library
  table or in the stated fold-in note; likewise `BimodalToolsTest`, `BimodalLibTest` and
  `Tests/fixtures`.
- For each step `id:` in `.github/workflows/ci.yml`, the script or step it names appears in the
  CI table. Run this as a loop and record zero misses.
- No cost cell presents a local time as a runner time.
- `bash scripts/check-module-invariants.sh --no-build` exits 0.
- The two deliverable lints of Phase 2 each exit 0 on the file.

---

### Phase 4: Bring the property testing guide into agreement [COMPLETED]

**Goal**: `docs/development/PROPERTY_TESTING_GUIDE.md` describes property testing as the tree
does it and requires what the standard's rules require.

**Tasks**:
- [x] Re-read `docs/development/PROPERTY_TESTING_GUIDE.md` immediately before editing. *(completed: the guide was rewritten whole; every retained statement was checked against the tree)*
- [x] Replace `#test ∀ ...` with the construct the tree uses (`#eval Testable.check`), checking
  the exact call shape against `Tests/BimodalTest/Syntax/FormulaPropertyTest.lean`. *(completed)*
- [x] State which types have generators, read from `Tests/BimodalTest/Property/Generators.lean`. *(completed)*
- [x] Remove the examples that are not decidable or sampleable in the tree (validity of a
  formula, `Nonempty (Γ ⊢ φ)`, quantification over `DerivationTree` or `TaskModel`). *(completed)*
- [x] Add the two requirements that follow from the standard: a fixed `randomSeed` per property
  file, and one deliberately false property per generator expected to yield a counterexample.
  Say that no property file in the tree meets either yet, and link the standard's rule sections. *(completed)*
- [x] Add the point that a property true by `rfl` gains nothing from sampling. *(completed)*
- [x] State plainly what the three property files currently sample: project definitions in the
  syntax file, `List` facts in the derivation file, `Int` facts in the semantics file. *(completed)*
- [x] Delete the "Property Tests" workflow and the directory-argument `lake env lean` command;
  point at the standard for what CI runs. *(completed)*
- [x] Verify any Lean snippet that is new or changed by elaborating it with
  `mcp__lean-lsp__lean_run_code` (imports included); do not publish an unelaborated snippet as
  working code. If lean-lsp is unresponsive, copy snippets verbatim from an existing test file
  and cite the file. *(completed: the seeded check, the pinned false-property control and the rfl example were elaborated with lean_run_code, no errors)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: prose

**Scope Hypothesis**: Carried from the report: `#test` occupies roughly lines 148-353 of the
714-line file. Confirm with `grep -n '#test' docs/development/PROPERTY_TESTING_GUIDE.md`; the
grep result, not the range, defines the edit.

**Tier Justification**: A markdown-only edit to one `docs/` file, covered by
`bash .claude/scripts/verify-touched.sh docs/development/PROPERTY_TESTING_GUIDE.md` together with
`bash scripts/check-module-invariants.sh --no-build` for path and link resolution.

**Files to modify**:
- `docs/development/PROPERTY_TESTING_GUIDE.md` - align with the tree and the standard; exists at `0d97c0e0a`

**Verification**:
- `grep -c '#test' docs/development/PROPERTY_TESTING_GUIDE.md` is 0, or every remaining hit is
  inside a sentence saying the tree does not use it.
- Each new or changed Lean snippet was elaborated or is cited to an existing file.
- `bash scripts/check-module-invariants.sh --no-build` exits 0.
- `bash .claude/scripts/check-task-references.sh docs/development/PROPERTY_TESTING_GUIDE.md` and
  `bash .claude/scripts/check-record-versioning.sh docs/development/PROPERTY_TESTING_GUIDE.md`
  each exit 0.

---

### Phase 5: Bring Tests/README.md into agreement [COMPLETED]

**Goal**: `Tests/README.md` gives run commands that exist, states what `lake test` covers, and
defers to the standard for methodology.

**Tasks**:
- [x] Re-read `Tests/README.md` immediately before editing. *(completed)*
- [x] Remove `lake exe test`; give the commands that work: `lake test` for `BimodalTest`, and the
  `lake build` targets for `BimodalToolsTest` and `BimodalLibTest` as `ci.yml` invokes them. *(completed)*
- [x] State that `lake test` covers `BimodalTest` only. *(completed)*
- [x] In "Adding Tests for a New Theory", add the `weak.linter.hashCommand = false` option the
  three existing test libraries set (confirm in `lakefile.toml`) and the CI step a new library
  needs. *(completed)*
- [x] Link the standard's rules and audit table; do not restate them. *(completed)*
- [x] List the three library root files (`BimodalTest.lean`, `BimodalToolsTest.lean`,
  `BimodalLibTest.lean`) and add the date stamp in the form `scripts/readme-lint.sh` reads, taken
  from a README that passes its date check. *(completed: readme-lint over Tests names Tests/README.md in 0 finding lines; missing dates 4 to 3)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Scope Hypothesis**: The file is 49 lines at `0d97c0e0a` and all four `readme-lint.sh` finding
lines that name it are fixable inside it. Confirm by re-running the lint after the edit.

**Tier Justification**: A markdown-only edit to one README, covered by
`bash .claude/scripts/verify-touched.sh Tests/README.md` together with
`bash scripts/readme-lint.sh Tests` read against the recorded baseline.

**Files to modify**:
- `Tests/README.md` - correct commands, state the `lake test` boundary, link the standard; exists at `0d97c0e0a`

**Verification**:
- `grep -n 'lake exe test' Tests/README.md` returns nothing.
- `bash scripts/readme-lint.sh Tests`, baseline-relative to the recorded `0d97c0e0a` result: no
  finding line names `Tests/README.md` (baseline 4), and no summary count exceeds its baseline
  (5 missing READMEs, 12 broken references, 5 new stale dates, 4 new missing dates). The script
  still exits 1 on the findings in other files; that is expected and is packet content.
- `bash .claude/scripts/check-task-references.sh Tests/README.md` and
  `bash .claude/scripts/check-record-versioning.sh Tests/README.md` each exit 0.

---

### Phase 6: Cross-check agreement and render the proposal packet [COMPLETED]

**Goal**: The three documents agree with each other, the DONE WHEN conditions are checked
mechanically, and the proposal packet is rendered with a confirmed edit target per record.

**Tasks**:
- [x] Agreement pass: read the three landing files together. Every command, construct name and
  rule name that appears in more than one must match; the guide and the README link the standard
  rather than restating a rule. *(completed: no correction needed in the three landing files)*
- [x] Write `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/proposal-packet.md`:
  one record per library area or gate whose audit row fails a rule. Start from the report's 11
  records; add one for the stale documents outside this task's scope (`Tests/BimodalTest/README.md`,
  `Tests/BimodalToolsTest/README.md`, any `docs/development/CI_CD_PROCESS.md` rows Phase 1 found
  stale, and any referrer of the two docs that now disagrees with them); drop or amend any record
  Phase 1's evidence contradicts. *(completed: 15 records; the codec round-trip record was dropped for the wire codec, whose round trip is a theorem)*
- [x] Each record gives: subject, rule failed, concrete edit target path(s), the audit-table row
  it comes from, and a one-line description of the change. Run `test -e` on every target path. *(completed)*
- [x] Check the packet against the audit tables in both directions: every row marked as failing
  a rule is covered by a record, and every record points at a row. *(completed: 18 failing rows, each covered; record 15 is the only record without a row)*
- [x] Mark record 11 (stale baseline rows fail rather than report) as a ruling for the user,
  with the note that how many live stale rows it would turn red is unmeasured. *(completed)*
- [x] File nothing: no `/task`, no `specs/state.json` task entry, no edit outside the declared
  files. *(completed)*
- [x] Reproduce the packet in the implementation summary so the user sees it without opening a
  second file. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 4, 5

**Verification Tier**: full

**Scope Hypothesis**: 12 records (the report's 11 plus the out-of-scope stale documents). The
final count is whatever the both-directions check against the audit tables yields.

**Files to modify**:
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/proposal-packet.md` - new, the rendered packet
- `docs/development/TESTING_STANDARDS.md` - agreement corrections only, if the pass finds any
- `docs/development/PROPERTY_TESTING_GUIDE.md` - agreement corrections only, if the pass finds any
- `Tests/README.md` - agreement corrections only, if the pass finds any

**Verification**:
- DONE WHEN, checked: five rule sections each with an existing exemplar path; zero misses in the
  Phase 3 row-derivation loops, re-run now; every packet record's target passes `test -e`.
- Scoped touched-path check, this phase's own in-dispatch obligation:
  `bash .claude/scripts/verify-touched.sh docs/development/TESTING_STANDARDS.md docs/development/PROPERTY_TESTING_GUIDE.md Tests/README.md`,
  exit status checked, plus `bash scripts/check-module-invariants.sh --no-build` exiting 0.
- The complete gate set is deferred to the orchestration close under `/orchestrate`; this phase
  does not run it independently. In a standalone run, run `bash .claude/scripts/verify-deploy.sh`
  and `bash scripts/verify-all.sh` directly.
- `git status --short` shows no modified path outside the declared files and `specs/`.

## Testing & Validation

- [ ] `bash scripts/check-module-invariants.sh --no-build` exits 0 after each `docs/` phase.
- [ ] Task-reference and record-versioning lints exit 0 on all three landing files.
- [ ] `bash scripts/readme-lint.sh Tests` reports no finding naming `Tests/README.md` and no
  summary count above the recorded baseline.
- [ ] Row-derivation loops over `Tests/BimodalTest/*/` and the `ci.yml` step ids report zero
  misses against the audit tables.
- [ ] Every exemplar, counter-example and packet edit-target path exists.
- [ ] No `.lean`, `scripts/`, baseline, or workflow file is modified.

## Artifacts & Outputs

- `docs/development/TESTING_STANDARDS.md` - rewritten standard with five rules and two audit tables
- `docs/development/PROPERTY_TESTING_GUIDE.md` - revised guide
- `Tests/README.md` - revised README
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/audit-evidence.md` - re-derived evidence
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/records/proposal-packet.md` - rendered packet
- `specs/1021_testing_infrastructure_audit_beyond_proof_mode/summaries/01_testing-infrastructure-audit-summary.md` - implementation summary, reproducing the packet

## Rollback/Contingency

Each phase commits only its own file, so a bad phase is undone with `git revert <phase commit>`;
no other file depends on these documents at build time. If uncommitted work in a landing file
has to be discarded, follow the snapshot-then-rollback rung of
`.claude/context/contracts/recovery.md` rather than a bare `git checkout`; two sibling tasks share
this working tree, so never revert by directory or glob. If Phase 1 cannot re-derive a figure,
the standard omits the figure and cites the command; no phase is blocked on a count.
