# Implementation Plan: Task #954

- **Task**: 954 - Proof mode: error-message coverage
- **Status**: [IMPLEMENTING]
- **Effort**: 16 hours
- **Dependencies**: Sequencing only -- `proof_mode_split_shared_test_and_guide_files` (test layout), verified landed at commit `a69c86ab4`. Hard: none.
- **Research Inputs**: `specs/954_proof_mode_error_message_coverage/reports/01_error-message-coverage-mapping.md`
- **Artifacts**: plans/01_error-coverage-manifest-and-check.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true
- **Starting commit**: `e8b25d847` (`task 954: complete research`)

## Overview

The 144 `throwError`/`throwErrorAt` sites under `FormalSystem/Automation/ProofMode/` are 32
covered and 112 uncovered by message-asserting negative tests, and nothing in the tree records
which test covers which site. This plan builds that record as a declared per-site manifest,
introduces a lake-free check that validates the manifest bidirectionally (rather than inferring
the mapping, which measurement showed is impossible for 5 sites), backfills a `#guard_msgs`
fixture for every reachable uncovered site into
`Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`, and wires the check into both the local
aggregator and CI. Done when every in-scope site is COVERED, UNREACHABLE with a reason, or
DYNAMIC with a reason; the count is reported by the check itself; and the check is demonstrated
to fail in both directions (a deliberately added uncovered site, and a deliberately stale row).

### Premise Re-Validation (dispatch-required)

The dispatch's `## Premise Re-Validation` section flagged the whole `## Description` as a
carried-figure trigger. Every figure in it was re-derived at this plan's own starting commit
`e8b25d847`, not inherited from the research report's prose. Results, stated explicitly even
where they only confirm:

| Description claim | Re-derived at `e8b25d847` | Verdict |
|---|---|---|
| 142 `throwError` sites in `FormalSystem/Automation/ProofMode/` | **144** (`grep -cE 'throwError\b\|throwErrorAt\b'` per file, summed) | **SUPERSEDED** -- confirms the report |
| Per-file split naming `Basic` 14 and `Discrete` 4 | `Basic.lean` and `Discrete.lean` do not exist; `Boolean.lean` carries 14, `TemporalZTime.lean` carries 5 | **SUPERSEDED** -- `a69c86ab4` renamed/merged them |
| `Modal` 26, `Carrying` 4 | `Modal.lean` **27**, `Carrying.lean` **5** | **SUPERSEDED** |
| `Rewriting` 35, `Temporal` 26, `Simplification` 11, `Meta` 10, `TemporalBoolean` 9, `RuleRegistry` 2 | identical | **CONFIRMED UNCHANGED** |
| 15 sites under `FormalSystem/Tactic/` are out of scope | **16** (`FormulaViews` 8, `FormulaPositions` 6, `FormulaSyntax` 2) | **SUPERSEDED**; still out of scope |
| 8 sites across the two trees use `throwErrorAt` | **1** in scope (`Simplification.lean:162`); the other 8 are all in out-of-scope `FormulaViews.lean` | **SUPERSEDED**; the matcher still recognizes both forms |
| `Tests/BimodalTest/Automation/` carries 56 `#guard_msgs` and 21 `fail_if_success` across 11 files | 56 blocks / 57 individual messages (one `---`-split block), of which 41 `error:`-kind and 16 `info:`-kind; 21 `fail_if_success` | **CONFIRMED** on the raw counts; the 56 figure is not a coverage figure |
| Per-file assertion counts (`ProofModeAxioms 16`, `ProofModeTest 3+2`, ...) | Those filenames no longer exist; `ProofMode/AxiomAuditTest.lean` carries 18, `ProofMode/BooleanTest.lean` 6+2, and `ProofModeTest.lean` is now an import-only aggregator with zero assertions | **SUPERSEDED** |
| `Tests/BimodalTest/Automation/ProofMode/` exists and the path must not be flattened | Directory exists with ten family-named files | **CONFIRMED** |
| "which assertion covers which site is unknown" | Re-derived: **32 covered / 112 uncovered of 144**, 2 irreducible ambiguity classes covering 5 sites | **CONFIRMED** as the gap; now measured |
| `scripts/verify-all.sh` is the local verification aggregator to wire into | `scripts/verify-all.sh:34` `expected=11`; `.github/workflows/ci.yml:394` an independent `expected=11` | **CONFIRMED**; both counters must move together |

The 32/144 numerator was re-derived, not carried: the research dispatch's final anchored matcher
prototype was still present in this session's shared scratchpad and was re-run against the
working tree at `e8b25d847`, reproducing 32 covered / 112 uncovered with the identical per-file
split and the identical 2 ambiguity classes. `git diff --name-only 92964d3d6..HEAD -- '*.lean'`
is empty and `git status --porcelain -- '*.lean'` is empty, so no Lean source moved between the
research measurement and this plan's starting commit.

### Research Integration

The report settles four things this plan is built on, and each is adopted rather than re-litigated:

1. **Anchored full-template matching, not substring matching.** Four matcher designs were
   prototyped against the real corpus; the naive ones produced 3 measured false positives and 1
   measured false negative. The sound design is brace-aware literal scanning, backslash
   line-continuation joining, `---`-split of multi-message docstrings, `error:`-kind filtering,
   backslash-escape expansion, and `re.fullmatch` of the whole interpolation-wildcarded template
   against the whole expected message.
2. **A declared manifest, not an inferred mapping.** Even under the sound matcher, message text
   is non-injective for 5 sites in 2 classes (`TemporalTest.lean:194` fullmatches both
   `Meta.lean:162` and `Temporal.lean:418`; `TemporalTest.lean:219` fullmatches `Modal.lean:318`,
   `Temporal.lean:485` and `TemporalZTime.lean:204`). A check that infers would credit three
   sites on one test.
3. **`#guard_msgs` has teeth; `fail_if_success` is message-blind.** Confirmed by compiled probe:
   a deliberately wrong pinned message produces `Docstring on #guard_msgs does not match
   generated message`, while `fail_if_success lintro hx` and `fail_if_success lsplit` both
   succeed on the same goal.
4. **Line numbers are not stable anchors.** `(file, enclosing declaration, message template)`
   resolves for 144/144 sites and is unique for 140; 4 keys collide over 8 sites, so an
   occurrence ordinal within the bucket is required.

The report's own open risk -- that `check-module-invariants.sh` was never run against a candidate
`ErrorTest.lean` -- is carried into Phase 3's verification and into Risks below.

### How a Site Is Matched to Its Test

The record requires this to be stated in the plan. The mapping is **declared and
mechanically validated in two tiers**, never inferred:

**The site key.** A site is identified by the 4-tuple `(source file, enclosing declaration,
occurrence ordinal within that bucket, message template)`. The ordinal is the 1-based index of
the site among the sites sharing the same `(file, declaration, message template)` bucket, in
source order. No line number appears in any key, because line numbers move on every edit.

**Tier A -- tagged fixtures (every new fixture).** Each `#guard_msgs` fixture added to
`ErrorTest.lean` is immediately preceded by a machine-readable tag comment:

```
-- @site: Boolean.lean#start#1
```

The check parses each tag, resolves it against the enumerated site set, and asserts the tagged
fixture's expected `error:` message fullmatches that site's template. A tag naming no real site
is a FAIL; a site whose manifest row is `COVERED` with no tag and no Tier-B credit is a FAIL.
This tier is exact and injective by construction: one tag, one site, regardless of how many
sites share a message.

**Tier B -- message-injective legacy credit (the 32 already-covered sites only).** The ten
existing family test files must keep passing unchanged, so they carry no tags. A `COVERED` row
in this tier names the covering test file, and the check asserts (i) that file contains a
`#guard_msgs` `error:` expectation fullmatching this site's template, **and** (ii) that
expectation fullmatches exactly one site in the whole in-scope corpus. Condition (ii) is what
makes untagged credit sound; it is precisely the condition the 5 ambiguity-class sites fail,
which is why those 5 are re-pinned with their own Tier-A fixtures in Phase 3 rather than left to
untagged credit.

**Bidirectionality, in the established `scripts/*-allowlist.txt` style.** Every enumerated site
has exactly one manifest row; every row resolves to a real site; every row's anchor still
resolves on the tree; a stale row is a FAIL, not a silent pass. The check reports the counts
(total sites, COVERED, UNREACHABLE, DYNAMIC) on every run and never infers a disposition -- the
disposition column is recorded human judgement, exactly as `scripts/clause-shape-allowlist.txt`
states for its own VERDICT column.

### Measured Baselines at `e8b25d847`

Recorded here so the implementer compares against numbers this plan committed to, rather than
numbers discovered mid-phase.

**In-scope site inventory** (re-derived; this is the denominator every later count is read against):

| File | Sites | Covered | Uncovered |
|---|---|---|---|
| `Rewriting.lean` | 35 | 2 | 33 |
| `Modal.lean` | 27 | 6 | 21 |
| `Temporal.lean` | 26 | 10 | 16 |
| `Boolean.lean` | 14 | 0 | 14 |
| `Simplification.lean` | 11 | 1 | 10 |
| `Meta.lean` | 10 | 1 | 9 |
| `TemporalBoolean.lean` | 9 | 8 | 1 |
| `Carrying.lean` | 5 | 2 | 3 |
| `TemporalZTime.lean` | 5 | 2 | 3 |
| `RuleRegistry.lean` | 2 | 0 | 2 |
| `ModalBoolean.lean` | 0 | -- | -- |
| **TOTAL** | **144** | **32** | **112** |

Out of scope, to be excluded explicitly by the matcher's file filter rather than by accident of
glob: `FormalSystem/Tactic/` (16 sites) and `FormalSystem/Automation/Tactics/` (20 sites).

**Gate baselines**, measured at `e8b25d847`:

| Gate | Baseline |
|---|---|
| `scripts/typst-sync-check.sh --counts-only` | **PASS**, `MISMATCH_COUNT=0` |
| `scripts/typst-sync-check.sh` (full, 4 checks) | **PASS** (all 4 green) |
| `scripts/check-copyright-headers.sh --strict FormalSystem Tests BimodalTools BimodalLib` | **PASS**, `conforming 1006 / nonconforming 0 / missing 0` |
| `scripts/check-header-attribution.sh --strict ...` | **PASS**, `unreviewed candidate pairs: 0` (8 waived pairs recorded) |
| `scripts/check-metalogic-cycles.sh` | **PASS** |
| `scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` | **FAIL (rc 1)** -- `RESULT: FAIL (13 new stale dates, 0 new missing dates)`. `Tests` is not among its roots, so this task cannot move it. |
| `scripts/check-paper-definitions.sh` | **FAIL (rc 1)** -- `drift detected against docs/reference/paper-definitions-of-record.md`. Unrelated to this task's surface. |
| `scripts/check-evidence-probes.sh` | **PASS** -- `all 68 wired probe(s) compile` (one probe reports an in-script `SKIP (deferred: ...)`, which is a script-internal result, not a failure). Slow: exceeds 240s, so budget for it. |
| `scripts/check-module-invariants.sh` | **NOT MEASURED** at plan time -- lake-dependent, and a concurrent sibling task in this session holds the build. |
| `lake exe mk_all --lib FormalSystem --check`, `lake exe lint-style`, `scripts/library-index.sh --check` | **NOT MEASURED** at plan time -- lake-dependent. |

**Consequence for every criterion naming `scripts/verify-all.sh`**: the aggregator is RED at the
starting commit (at minimum checks 5 and 8), so no phase may assert an absolute "`verify-all.sh`
exits 0". Each such criterion is a **per-check** assertion against the table above, and a gate
whose only findings are pre-existing and outside this task's file scope is a recorded PASS for
the phase with those findings enumerated.

**Coupled generated surface**: `typst/generated/status.typ` carries `tests-file-count = 116` and
`tests-line-count = 33455`. Both are in `scripts/typst-sync-check.sh`'s `scalar_fields` list and
are therefore compared by Check 2, and `.githooks/pre-commit` **blocks** any commit whose staged
set touches any `.lean` path when Check 2 has drifted. Every phase that stages a `.lean` change
therefore runs `bash scripts/typst-sync-check.sh --fix` and stages
`typst/generated/status.typ` in that same phase. This is this repository's instance of
`context/project/lean4/patterns/plan-authoring-gate-collisions.md` Condition 1, surface (b); the
research report did not identify it, having reasoned only about `FormalSystem/` line counts.

**Aggregator wiring points**: `scripts/verify-all.sh:34` `expected=11`, and
`.github/workflows/ci.yml:394` an independent `expected=11`. `verify-all.sh`'s own header states
`ci.yml` is the source of record and wins on disagreement, so both move in the same change.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no roadmap phases are required. The record's
own milestone context (M6a, usability stream) lives in `records/proof-mode.md`, which this plan
consults and does not modify.

## Goals & Non-Goals

**Goals**:

- Establish a declared, per-site coverage manifest over all 144 in-scope diagnostic sites,
  anchored on `(file, enclosing declaration, occurrence ordinal, message template)`.
- Add a message-asserting `#guard_msgs` fixture for every reachable in-scope site that lacks one,
  in `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`.
- Record each unreachable or structurally un-pinnable site as a reviewed manifest row carrying
  its reason and a resolving anchor.
- Introduce `scripts/check-proof-mode-error-coverage.sh`, a lake-free regression check that
  validates the manifest bidirectionally, reports the counts, and fails on an uncovered site.
- Wire that check into `scripts/verify-all.sh` and `.github/workflows/ci.yml`, moving both
  `expected=11` counters to 12 in the same change.
- Demonstrate the check fails in both directions: on a deliberately added uncovered site, and on
  a deliberately stale manifest row.

**Non-Goals**:

- The 16 sites under `FormalSystem/Tactic/` and the 20 under
  `FormalSystem/Automation/Tactics/`. Both are explicitly out of scope and belong to separate
  records; the matcher excludes both directories by name.
- Altering any error message, any rule, or any tactic. No message is given a site code or tag to
  force injectivity.
- Changing any existing acceptance test. The ten family files under `ProofMode/` and the six
  loose files under `Automation/` are read, never edited (the one exception is the single import
  line added to the `ProofModeTest.lean` aggregator, and the one row added to
  `Tests/BimodalTest/Automation/README.md`).
- Nested intro patterns and goal display, which stack on this record and sit outside its scope.
- A shared-context pattern file recording the five matcher properties for reuse by the sibling
  `FormalSystem/Tactic/` record. Its home is the lean extension's source store, which does not
  live on this repository's filesystem, so it must be filed as its own task in the repository
  that holds that source directory.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| A site has no constructible user-syntax trigger, discovered only mid-backfill | M | H | The disposition column admits `UNREACHABLE` with a reason established by compiled probe, following the two in-source precedents at `ModalTest.lean:166-177` and `Temporal.lean:130-134`. Every backfill phase is pre-authorized to move a site to `UNREACHABLE` rather than stall, provided the reason is a probe result and not a reading. |
| A site's message is shadowed by an earlier, longer message on every reachable path (measured: `Modal.lean:102` reports `Meta.lean:160`'s message instead) | M | M | Shadowing is itself the unreachability reason; the row records which site shadows it. |
| `ErrorTest.lean` crosses the package-level `longFile` 1500-line ceiling | M | M | At ~7 lines per fixture and ~113 fixtures the projection is ~870 lines, under the ceiling. If a phase crosses it, that phase adds `set_option linter.style.longFile N` directly after the module docstring with `N` computed from that phase's own line count as `max(1500, (lines/100)*100 + 200)` or that value minus 100, and each later phase re-tightens to its own candidate -- an early bump to a final expected value is itself a new warning. CI builds with `--wfail`, so a warning here is a hard failure. |
| `check-module-invariants.sh` was never run against a candidate `ErrorTest.lean`; its C29/C30/C31 checks reach `Tests/` | M | M | Phase 3 runs it once, after the file first lands, before the phase closes. Read per-check against the baseline, since the script was not measured at plan time. |
| `typst/generated/status.typ` drift blocks the commit of any `.lean`-staging phase | H | H | Every `.lean`-staging phase carries `typst/generated/status.typ` in its own `Files to modify` and runs `--fix` in-phase. Never deferred -- the pre-commit hook refuses the commit outright. |
| The new test file is silently never compiled (neither `mk_all --check` nor `readme-lint.sh` covers the `Tests` root) | H | M | The check itself asserts every `Tests/BimodalTest/Automation/ProofMode/*.lean` file is imported by `ProofModeTest.lean`. Cheap, lake-free, and closes the same gap for all ten sibling files. |
| A concurrent record (the bimodal scope chain, the leaf closer) adds an in-scope `throwError` site mid-task, moving the denominator | M | M | The check computes both counts at run time and never hard-codes them. A new site arriving without a row FAILs the check, which is the intended behaviour: whichever record lands second leaves the check green by adding its own row. |
| The counter bump lands in only one of the two files, so the aggregator exits 1 on the count mismatch rather than on a real finding | M | M | Phase 9 treats the two `expected=` edits and the two new `report` call sites as one atomic batch, with a grep asserting both files read 12. |
| A manifest or script anchor cites a task number or a `specs/` path | L | M | The admission bar in the manifest header forbids both, matching `scripts/clause-shape-allowlist.txt`'s own rule, and `.claude/rules/no-task-references-in-deliverables.md` applies to `scripts/**`. |

## Decisions

1. **The denominator is 144, and the file filter is `FormalSystem/Automation/ProofMode/*.lean`
   exactly**, excluding `FormalSystem/Automation/Tactics/` and `FormalSystem/Tactic/` by name.
   Excluding by glob accident would let the denominator grow by 36 silently.
2. **Coverage means a `#guard_msgs` block whose expected `error:` message fullmatches the site's
   message template.** Not "a `fail_if_success` exists", and not "some test mentions the tactic".
   Settled by the compiled probe showing `fail_if_success` discriminates nothing.
3. **The check validates a declared mapping; it never discovers one.** Forced by the measured
   5-site / 2-class residual ambiguity, and consistent with
   `scripts/clause-shape-allowlist.txt`'s explicit precedent that the recorded judgement is human.
4. **No error message is altered to force injectivity.** 32 sites' messages are pinned verbatim
   today and the existing acceptance tests must keep passing unchanged. The ordinal anchor plus
   the Tier-A tag achieve uniqueness without touching the tactic surface.
5. **One manifest file, not a manifest plus a separate unreachable allow-list.** The record asks
   for "a short allow-list of unreachable sites, each with its reason"; that is satisfied by the
   `UNREACHABLE` rows inside the single per-site manifest. Two files would require their own
   cross-consistency check and could disagree.
6. **Unreachable reasons cite the existing in-source reasoning rather than restating it.**
   `ModalTest.lean:166-177` and `Temporal.lean:130-134` already argue two of these cases in the
   exact register the manifest wants; a second copy would drift from the source.
7. **The new check is check 9 in `verify-all.sh`, placed before the lake-dependent block, and
   the existing lake-dependent trio's comment headers renumber from 9/10/11 to 10/11/12.** The
   check is lake-free, so placing it inside the `if command -v lake` block would wrongly report
   it SKIPPED when `lake` is absent; and it takes no `SKIPPED` mirror in the `else` branch. The
   numbering lives only in comments and in the `expected=` total -- no mechanical consumer reads
   a check's number -- so renumbering is comment churn, not a contract change.
8. **The tests live in one file, `ErrorTest.lean`, as the record mandates.** The path is correct
   as written and is not flattened to `Tests/BimodalTest/Automation/`; the directory exists.
9. **This plan has no theorem deliverable.** Nothing here proves a goal or closes a proof
   obligation: the Lean deliverable is a file of `#guard_msgs` negative fixtures, whose
   `example` bodies are expected to FAIL elaboration by construction. Hence the zero-goal marker
   under `## Lean Challenge Statements`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |
| 7 | 7 | 6 |
| 8 | 8 | 7 |
| 9 | 9 | 8 |

Phases within the same wave can execute in parallel. This plan is fully sequential: phases 3
through 8 all write the same file (`ErrorTest.lean`), so none of them may run concurrently with
another.

---

### Phase 1: Site Enumerator and Template Matcher [COMPLETED]

**Goal**: `scripts/check-proof-mode-error-coverage.sh` enumerates the in-scope site set and the
test corpus's expected messages correctly, and can report them, before any manifest exists.

**Tasks**:
- [x] Create `scripts/check-proof-mode-error-coverage.sh` as a bash wrapper around an embedded
      `python3` body, following `scripts/typst-sync-check.sh`'s established shape in this
      repository; set its mode to `100755`, matching every sibling script.
- [x] Write the explanatory header: what the check asserts, what it does NOT assert (it never
      infers a disposition), the file filter, and the admission bar for a new row. No task number
      and no `specs/` path appears anywhere in the file.
- [x] Implement the site enumerator over `FormalSystem/Automation/ProofMode/*.lean`, recognizing
      both `throwError` and `throwErrorAt`, with the out-of-scope directories excluded by name.
- [x] Implement brace-aware message-literal scanning: a quote inside an interpolation must not
      terminate the literal (measured to truncate at `Carrying.lean:110` and
      `Temporal.lean:312` otherwise). Join backslash line-continuations before scanning.
- [x] Implement enclosing-declaration attribution and the 1-based occurrence ordinal within each
      `(file, declaration, template)` bucket. *(deviation: altered -- the ordinal is scoped to
      `(file, declaration)`, not to the `(file, declaration, template)` bucket. A bucket-scoped
      ordinal makes the plan's own 3-component tag grammar `<file>#<decl>#<ordinal>` ambiguous:
      measured, `Boolean.lean#applyDerivationProof` holds 5 distinct-message sites, every one of
      which would be ordinal 1. Declaration-scoped ordinals are jointly unique over all 144
      sites (verified: zero duplicate keys), so the tag resolves exactly, and the message
      template moves from an identifying component to a VALIDATED one -- the check now reports a
      row stale when its recorded template no longer matches the source, which is strictly
      stronger than the planned design.)*
- [x] Implement the test-corpus reader over `Tests/BimodalTest/Automation/**/*.lean`: capture
      each `/-- ... -/` docstring immediately preceding `#guard_msgs`, split it on `---`
      separator lines, and keep only `error:`-kind messages.
- [x] Implement the template matcher: expand backslash escapes (`\n`, `\t`) in the site literal,
      replace each top-level `{...}` interpolation with a non-greedy wildcard, and require
      `re.fullmatch` of the whole template against the whole expected message. Substring matching
      is explicitly rejected.
- [x] Add a `--list-sites` mode printing the per-file site counts and the full site list keyed by
      the 4-tuple.
- [x] Add the import-closure sub-check: every `Tests/BimodalTest/Automation/ProofMode/*.lean`
      file is imported by `Tests/BimodalTest/Automation/ProofModeTest.lean`.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the enumerator finds exactly **144** in-scope sites with
the per-file split recorded in the Measured Baselines table above, **1** of them `throwErrorAt`,
and **143** with a literal message against **1** dynamic. Those figures were re-derived at
`e8b25d847` by independent grep and by re-running the research dispatch's matcher prototype;
confirm at implementation time by `--list-sites` against that table, and if the totals differ,
record the live numbers and continue rather than forcing the old ones.

**Tier Justification**: `shellcheck scripts/check-proof-mode-error-coverage.sh` plus this phase's
own `bash scripts/check-proof-mode-error-coverage.sh --list-sites` run is the covering check --
the phase adds one new, not-yet-wired shell script and touches no Lean source, no generated
surface, and no existing script.

**Files to modify**:
- `scripts/check-proof-mode-error-coverage.sh` - new; site enumerator, test-corpus reader, template matcher, `--list-sites` mode, import-closure sub-check

**Verification**:
- `bash -n scripts/check-proof-mode-error-coverage.sh` exits 0.
- `shellcheck scripts/check-proof-mode-error-coverage.sh` exits 0 (`shellcheck` is on PATH in
  this environment; if it is absent at implementation time, record that and rely on `bash -n`).
- `bash scripts/check-proof-mode-error-coverage.sh --list-sites` reports 144 sites across 10
  files, matching the Measured Baselines table row for row.
- `--list-sites` output shows `Simplification.lean` contributing the single `throwErrorAt` site
  and `Boolean.lean`'s `applyDerivationProof` contributing the single dynamic site with no
  literal.
- `ls -l scripts/check-proof-mode-error-coverage.sh` shows mode `-rwxr-xr-x`.
- `grep -nE 'task [0-9]|specs/' scripts/check-proof-mode-error-coverage.sh` returns nothing.

---

### Phase 2: Generate and Review the 144-Row Manifest [COMPLETED]

**Goal**: `scripts/proof-mode-error-coverage-manifest.txt` carries one reviewed row per in-scope
site, and the check validates the manifest bidirectionally and reports the counts.

**Tasks**:
- [x] Create `scripts/proof-mode-error-coverage-manifest.txt` with a header in the established
      `scripts/*-allowlist.txt` convention: what the file is, what the companion check asserts
      and does not assert, the disposition vocabulary, the admission bar (an anchor must be a
      declaration name, a file-qualified `<path>#<name>`, or a file path -- never a task number
      and never a `specs/` path), and the `|`-separated row grammar.
- [x] Fix the row grammar as
      `<source file> | <declaration> | <ordinal> | COVERED|UNREACHABLE|DYNAMIC | <anchor> | <reason or message template>`,
      with a `#` reason comment line directly above each non-`COVERED` row.
- [x] Generate the 144 rows mechanically from `--list-sites`, seeding each disposition from the
      matcher: `COVERED` where a legacy expectation fullmatches, otherwise a placeholder the
      check rejects, so no row is silently accepted unreviewed. *(deviation: altered -- an
      uncovered row is seeded `COVERED` with its template and the `ErrorTest.lean` anchor, which
      the check rejects as "no expectation fullmatches" until its Tier-A fixture lands. That is
      the rejecting placeholder the task asks for, reached without a disposition value outside
      the three-value vocabulary.)*
- [x] Review and set the four non-`COVERED` dispositions that are already established:
      `Boolean.lean`'s `applyDerivationProof` re-throw (DYNAMIC -- rethrows a captured message
      and has no literal of its own, so no message-template scheme can match it);
      `Modal.lean`'s `scopedGuarantees` "expected a native derivation" and `Meta.lean`'s
      `proofJudgment` "expected a native derivation" (UNREACHABLE -- anchor
      `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean#166-177`'s prose block, which
      records both as established by compiled probe); and `Temporal.lean`'s `integerTimeGate`
      catch arm (UNREACHABLE -- anchor the in-source argument in `Temporal.lean` that
      `FrameClass` has exactly four constructors and the `Decidable` instance is synthesizable
      at every one).
- [x] Mark the 5 ambiguity-class sites as requiring Tier-A re-pins: `Meta.lean`'s and
      `Temporal.lean`'s two sites sharing "different object languages; supply an explicit
      derivation embedding", and `Modal.lean`'s, `Temporal.lean`'s and `TemporalZTime.lean`'s
      three sites sharing "expected `future` or `past`".
- [x] Implement the manifest reader and the bidirectional assertions in the check: every site has
      exactly one row; every row resolves to a real site; a stale row is a FAIL; every `COVERED`
      row is validated by Tier A (its tag resolves and its expected message fullmatches) or
      Tier B (its named legacy file holds a fullmatching expectation that fullmatches exactly one
      site in the corpus); every non-`COVERED` row carries a reason and a resolving anchor.
- [x] Implement the count report printed on every run: total sites, COVERED, UNREACHABLE,
      DYNAMIC, and the remaining uncovered list.
- [x] Add the `--strict`-free exit contract: nonzero when any site is uncovered, any row is
      stale, any anchor fails to resolve, any `COVERED` row fails its tier's validation, or any
      `ProofMode/*.lean` test file is unimported.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the manifest has exactly **144** rows, of which **32**
are `COVERED` at entry (5 of them flagged for Tier-A re-pin), **3** are `UNREACHABLE`, **1** is
`DYNAMIC`, and **108** remain to be backfilled.

**Measured at implementation time**: 144 rows / **27** COVERED / 3 UNREACHABLE / 1 DYNAMIC /
**113** uncovered, exit 1. The 32-vs-27 and 108-vs-113 gaps are the same 5 sites, and the
divergence is definitional rather than a change in the tree: 32 counts the sites whose message
some legacy expectation fullmatches, while 27 counts those that pass Tier-B condition (ii),
message-injectivity. The 5 ambiguity-class sites fail (ii) by construction -- that is why this
plan already requires Tier-A re-pins for them -- so the check declines their untagged credit and
tallies them uncovered. The fixture total is unchanged: 113 = the plan's own 108 + 5. Confirmed
reproduced: `TemporalTest.lean:194` fullmatches 2 in-scope sites and `TemporalTest.lean:219`
fullmatches 3, exactly the two classes the research measured. The 32/112 split was re-derived at `e8b25d847`;
the 3/1 split is read from the four established cases named in the task list. Confirm at
implementation time from the check's own count report, and if the numbers differ, record the live
ones -- a concurrent record may legitimately have moved the denominator.

**Tier Justification**: `bash scripts/check-proof-mode-error-coverage.sh` over the new manifest
plus `shellcheck` on the script is the covering check -- the phase adds one plain-text data file
and extends the same not-yet-wired script, touching no Lean source and no generated surface.

**Files to modify**:
- `scripts/proof-mode-error-coverage-manifest.txt` - new; 144 reviewed rows, header, admission bar, row grammar
- `scripts/check-proof-mode-error-coverage.sh` - manifest reader, bidirectional assertions, count report, exit contract

**Verification**:
- `bash scripts/check-proof-mode-error-coverage.sh` prints a count report reading 144 total /
  32 COVERED / 3 UNREACHABLE / 1 DYNAMIC / 108 uncovered, and exits nonzero on the uncovered
  count (expected red for coverage, green for mechanism).
- Deleting one row and re-running reports that site as having no row and exits nonzero;
  restoring it restores the previous report.
- Adding a row naming a nonexistent declaration and re-running reports a stale row and exits
  nonzero; removing it restores the previous report.
- `shellcheck scripts/check-proof-mode-error-coverage.sh` exits 0.
- `grep -nE 'task [0-9]|specs/' scripts/proof-mode-error-coverage-manifest.txt scripts/check-proof-mode-error-coverage.sh`
  returns nothing.

---

### Phase 3: ErrorTest.lean Scaffold, Boolean, RuleRegistry, and the Ambiguity Re-Pins [COMPLETED]

**Goal**: `ErrorTest.lean` exists, is compiled, is documented, and carries the first 20 Tier-A
fixtures; the established acceptance gates for a new `.lean` file are all run against it once.

**Tasks**:
- [x] Create `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` with the standard
      Mathlib-shaped copyright header matching the ten sibling files under `ProofMode/`, a module
      docstring, `import FormalSystem.Automation.ProofMode`, the sibling `open` and `namespace`
      lines, and the shared `variable` block.
- [x] Document the `-- @site: <file>#<declaration>#<ordinal>` tag convention in the module
      docstring, so a later author can add a fixture without reading the check script.
- [x] Add `import BimodalTest.Automation.ProofMode.ErrorTest` to
      `Tests/BimodalTest/Automation/ProofModeTest.lean`, alphabetically between `CarryingTest`
      and `ModalBooleanTest`.
- [x] Add one row for `ProofMode/ErrorTest.lean` to `Tests/BimodalTest/Automation/README.md`'s
      hand-maintained per-file table, placed with its `ProofMode/` siblings.
- [x] Backfill the 13 reachable `Boolean.lean` sites as tagged `#guard_msgs` fixtures, each
      pinning the message the site actually throws. *(deviation: altered -- 10 of the 13 are
      pinned; the other 3 proved unreachable and were moved to `UNREACHABLE` under this plan's
      standing pre-authorization, each by compiled probe, not by reading: `introduce#2`
      "unexpected deduction-rule premises" (the deduction theorem has exactly one derivation
      premise, so `goal.apply` always returns exactly one goal -- measured: `lintro h` on an
      implication goal succeeds and leaves the single body goal); `casesProof#1` "expected a
      derivation" (shadowed by `adaptProof` one line earlier, which performs the same
      `judgment?` lookup -- measured: `lcases trivial as x y` reports adaptProof's message);
      `applyDerivationProof#4` "the applied rule produced an incompatible judgment" (the
      defensive arm whose own in-source comment records the measurement -- reproduced: a
      frame-class mismatch is rejected one step earlier by `adaptProof`).)*
- [x] Backfill the 2 `RuleRegistry.lean` sites.
- [x] Add Tier-A re-pin fixtures for the 5 ambiguity-class sites, so no `COVERED` row depends on
      a non-injective legacy expectation.
- [x] Flip each backfilled row to `COVERED` with its tag anchor; move any site that proves to
      have no constructible trigger to `UNREACHABLE` with a probe-established reason.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`
      alongside the `.lean` changes in the same commit. The pre-commit hook blocks otherwise.
- [x] If the file crosses 1500 lines, add `set_option linter.style.longFile N` directly after the
      module docstring with `N` computed from this phase's own line count; otherwise add nothing.
      *(203 lines at phase end -- nothing added, as projected.)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts 20 new fixtures (13 `Boolean.lean` + 2
`RuleRegistry.lean` + 5 ambiguity re-pins) and projects `ErrorTest.lean` at roughly 200 lines at
~7 lines per fixture plus a ~60-line preamble -- well under the 1500-line ceiling, so no
`longFile` baseline is expected. Confirm by `wc -l` at phase end; the ceiling obligation above
fires only if the projection is wrong. It also asserts `tests-file-count` moves 116 -> 117;
confirm from `--fix`'s own diff.

**Measured at implementation time**: **20 sites dispositioned**, exactly as asserted, but as
**17 tagged fixtures + 3 `UNREACHABLE`** rather than 20 fixtures -- the 3 are the `Boolean.lean`
sites named in the altered task above, each established by compiled probe. The check moved from
27/3/1/113 to **44 COVERED / 6 UNREACHABLE / 1 DYNAMIC / 93 uncovered**: COVERED +17,
UNREACHABLE +3, uncovered -20. `ErrorTest.lean` is **203 lines**, matching the ~200-line
projection, so no `longFile` baseline was added. `tests-file-count` moved **116 -> 117** and
`tests-line-count` **33455 -> 33659**, confirmed from the `--fix` diff.

The plan's recorded open risk -- that `check-module-invariants.sh` had never been run against a
candidate `ErrorTest.lean` -- is **closed green**: the script exits 0 with `ALL CHECKS PASSED`,
so there are no pre-existing findings to enumerate and none naming any file in this task's scope.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ErrorTest`
plus `bash scripts/typst-sync-check.sh --counts-only` covers the two surfaces this phase moves --
the one new leaf test module's elaboration, which nothing but the aggregator imports, and the
commit-blocking test file/line counts -- and `check-module-invariants.sh` is run once here for
the one-time new-`.lean`-file acceptance question rather than in every later backfill phase.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - new; header, docstring, tag convention, 20 tagged fixtures
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - one import line added
- `Tests/BimodalTest/Automation/README.md` - one table row added
- `scripts/proof-mode-error-coverage-manifest.txt` - 20 rows flipped to COVERED with tag anchors
- `typst/generated/status.typ` - regenerated `tests-file-count` and `tests-line-count` (coupled generated surface, commit-blocking)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ErrorTest`
  succeeds with no error and no warning (CI builds with `--wfail`, so a warning is a failure).
- `bash scripts/check-proof-mode-error-coverage.sh` reports COVERED risen by 20 from the Phase 2
  figure and still exits nonzero on the remaining uncovered sites.
- The check's import-closure sub-check passes, confirming `ErrorTest.lean` is reachable from
  `ProofModeTest.lean` and thus actually compiled.
- `bash scripts/check-copyright-headers.sh --strict FormalSystem Tests BimodalTools BimodalLib`
  reports `nonconforming 0 / missing 0` with `total` risen by 1 from the recorded 1006.
- `bash scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib`
  reports `unreviewed candidate pairs: 0`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0` after the `--fix`
  run, matching the recorded green baseline.
- `bash scripts/check-module-invariants.sh` read per-check: its `Tests`-reaching checks (import
  hygiene, linter-option scope, docstring and path citations) report no finding naming
  `ErrorTest.lean`, `ProofModeTest.lean`, or `Automation/README.md`. Findings naming other files
  are pre-existing, enumerated, and a recorded PASS for this phase -- this gate was not measured
  at plan time.
- `git ls-files -s -- Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` shows mode `100644`,
  not `100755`.

---

### Phase 4: Meta, Carrying, and Simplification Backfill [COMPLETED WITH EXCLUSIONS]

**Goal**: all 21 reachable uncovered sites in `Meta.lean`, `Carrying.lean` and
`Simplification.lean` carry tagged fixtures.

**Tasks**:
- [x] Backfill the 8 reachable `Meta.lean` sites (the `proofJudgment` site stays `UNREACHABLE`).
- [x] Backfill the 3 `Carrying.lean` sites, taking care that the two `carriedFacts` sites sharing
      "no carrying rule enters the ... scope" are distinguished by their ordinal, not by message.
- [x] Backfill the 10 `Simplification.lean` sites, including the one `throwErrorAt` site in
      `elab_rules`.
- [x] Flip each backfilled row to `COVERED`; move any site with no constructible trigger to
      `UNREACHABLE` with a probe-established reason.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with
      the `.lean` change in the same commit.
- [x] Re-tighten or add `set_option linter.style.longFile N` only if this phase's line count
      crosses 1500.

**Timing**: 1.75 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: 21 new fixtures (8 + 3 + 10), projecting `ErrorTest.lean` to roughly 350
lines. Confirm from the check's count report and `wc -l`.

**Measured at implementation time**: **21 sites dispositioned**, exactly as asserted, but as
**9 tagged fixtures + 12 `UNREACHABLE`** rather than 21 fixtures. The check moved from
44/6/1/93 to **53 COVERED / 18 UNREACHABLE / 1 DYNAMIC / 72 uncovered**: COVERED +9,
UNREACHABLE +12, uncovered -21. `ErrorTest.lean` is **274 lines**, under the ~350 projection and
far under the 1500 ceiling, so no `longFile` baseline was added. `tests-line-count` moved
**33659 -> 33730**.

The 12 exclusions are recorded below. Three of the four source files turned out to be dominated
by defensive and internally-caught arms rather than user-reachable ones: `Carrying.lean`'s three
remaining sites are all structurally excluded by `carryRule?`'s own filter or by the range of
`Scope.operator`, and six of `Simplification.lean`'s ten are either consumed by the simplifier's
own rule-skipping `catch` or defensive checks on a certificate the same function built one line
earlier.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `Meta.lean#derivationRule#1` | All five in-tree call sites pass one of the five registered rule names. | Call sites enumerated by grep: four in `Meta.lean`, one in `Modal.lean`, each a literal `lift`/`weakening`/`assumption`/`modus_ponens`/`axiom`. |
| `Meta.lean#modusPonens#1` | Both call sites pass an implication by construction. | Measured: `lapply h` with `h` proving a non-implication reports "lapply conclusion does not match the goal" from the chain walk, one step earlier. |
| `Carrying.lean#carriedFacts#2` | `sources` is empty only for target `stab` in TM, which `Scope.rule` rejects first; in TM⁺ every target has a rule. | Measured: `lmodal_intro settled using [] keeping [h]` on a TM goal reports "settledness requires the TM⁺ language". |
| `Carrying.lean#carriedFacts#4` | Unreachable by construction: `carryRule?` filters out rows whose `ruleFor` is `none` before returning. | Structural -- the filter is the exact negation of this arm's condition, and `carryRule?` is the row's only producer. |
| `Carrying.lean#carriedFacts#5` | Framed rows target `next`/`prev`, reached only from `TemporalZTime`'s `adjacent`, which always passes the certificate. | Call sites enumerated: `Modal.lean` ×2 and `Temporal.lean` ×2 pass `none` with a `Scope.operator` target, which ranges over `box`/`stab`/`allFuture`/`allPast` only. |
| `Simplification.lean#nativeSimp#1` | Shadowed by `adaptProof` one line earlier, same `judgment?` lookup. | Measured: `lsimp only [rule] at trivial as hx` reports adaptProof's message. |
| `Simplification.lean#nativeSimp#2` | `visits` is the only `SimpBudget` field with no `lSimpOption` key, so its 4096 ceiling cannot be lowered, and the accumulated count does not reach it. | Measured over four escalating probes with attempt, scope and step budgets all raised: 20, 60 and 120 accepted reductions over 295-, 375- and 1047-node formulas all completed below 4096 visits. |
| `Simplification.lean#nativeSimp#4` | Thrown inside the per-attempt `try` whose `catch` IS the rule-skipping mechanism. | The enclosing `catch error => trace ...; attemptState.restore` is what makes a non-applying rule a skip; when every rule skips the run ends at "lsimp made no decreasing change with the supplied rules". |
| `Simplification.lean#nativeSimp#5` | Same enclosing catch as the row above. | Measured the same way: neither message appeared anywhere in the simplifier probe battery. |
| `Simplification.lean#nativeSimp#7` | Every accepted step strictly decreases the primitive constructor count, enforced one line earlier; a strictly decreasing measure cannot revisit a state. | Measured: the reversed rule -- the one orientation that could grow a formula -- is rejected by the primitive-count guard. |
| `Simplification.lean#nativeSimp#8` | Defensive check on a certificate built one line earlier from the same judgment, evidence and occurrence. | No trigger surfaced across the probe battery: fact mode via `at ... as`, goal mode, step/attempt/scope exhaustion, reversed orientation, 120-reduction run. |
| `Simplification.lean#nativeSimp#9` | Goal-mode counterpart of the row above, defensive for the same reason. | Same probe battery, same absence. |

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ErrorTest`
plus `bash scripts/typst-sync-check.sh --counts-only` covers the only two surfaces this phase
moves -- one leaf test module nothing else imports, and the commit-blocking test line count.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - 21 tagged fixtures appended
- `scripts/proof-mode-error-coverage-manifest.txt` - 21 rows flipped to COVERED
- `typst/generated/status.typ` - regenerated `tests-line-count` (coupled generated surface, commit-blocking)

**Verification**:
- The scoped build of `BimodalTest.Automation.ProofMode.ErrorTest` succeeds with no error and no
  warning.
- `bash scripts/check-proof-mode-error-coverage.sh` reports COVERED risen by 21 and no stale row.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 5: Modal Backfill [COMPLETED WITH EXCLUSIONS]

**Goal**: all 20 reachable uncovered `Modal.lean` sites carry tagged fixtures.

**Tasks**:
- [x] Backfill the `introduceScopeFromProofs` (3) and `modalUse` (4) sites.
- [x] Backfill the `introducePossibility` (2) sites, including the `settled possibility requires
      TM⁺` site, which needs a TM-frame goal rather than a TM⁺ one to fire.
- [x] Backfill the `possibilityCases` (8) sites, distinguishing the two pairs that share a
      message ("possibility cases require a possibility conclusion", "expected a native
      derivation") by ordinal rather than text.
- [x] Backfill the 3 `elab_rules` sites, distinguishing the two that share
      "expected `necessity` or `settled`" by ordinal.
- [x] Flip each backfilled row to `COVERED`; move any shadowed site to `UNREACHABLE`, recording
      which site's message shadows it.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with
      the `.lean` change in the same commit.
- [x] Re-tighten or add the `longFile` baseline only if this phase's line count crosses 1500.

**Timing**: 1.75 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: 20 new fixtures, projecting `ErrorTest.lean` to roughly 490 lines. The
`scopedGuarantees` site is already `UNREACHABLE` and is not among the 20. Confirm from the
check's count report.

**Measured at implementation time**: **20 sites dispositioned**, exactly as asserted, as
**11 tagged fixtures + 9 `UNREACHABLE`**. The check moved from 53/18/1/72 to **64 COVERED /
27 UNREACHABLE / 1 DYNAMIC / 52 uncovered**. `ErrorTest.lean` is **359 lines**, under the ~490
projection, so no `longFile` baseline was added.

All four shadowing claims below were confirmed by pinning the PREDICTED shadowing message and
building: every one matched on the first attempt, which is positive evidence that the named
earlier site fires rather than merely negative evidence that this one does not.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `introduceScopeFromProofs#2` | The `proofs` array reaches this loop only from `scopedGuarantees` (same `judgment?` lookup, own rejection first) or `carriedFacts` (routes each term through `adaptProof` and `proofJudgment`). | Both producers enumerated: `introduceScope` and `introduceKeeping` are the only callers, and each builds `proofs` from one or both. |
| `introduceScopeFromProofs#3` | Shadowed by `scopedGuarantees`, which probes the same operator on the same proof one step earlier. | Measured: `lmodal_intro necessity using [h]` with an unscoped `h` reports "selected guarantee must have the matching □ scope". |
| `introduceScopeFromProofs#5` | Defensive: the lifted proof is `mkAppM` of the rule over the checked guarantee formulas and the goal's own body formula. | No trigger across the modal probe battery: both scope parsers, the `keeping` and `using` paths, matched and mismatched guarantee scopes, and a mismatched body formula. |
| `modalUse#1` | Shadowed by `adaptProof` one line earlier, same `judgment?` lookup. | Measured: `lmodal_use trivial` reports adaptProof's message. |
| `possibilityCases#3` | Shadowed by `adaptProof` one line earlier. | Measured: `lmodal_cases trivial as x` on a possibility goal reports adaptProof's message. |
| `possibilityCases#5` | `guarantees` is the concatenation of `scopedGuarantees`' and `carriedFacts`' results, both of which have already established a judgment per element. | Same two producers, and the only ones. |
| `possibilityCases#6` | Shadowed by `scopedGuarantees`, same scope-operator probe one step earlier. | Measured: `lmodal_cases h using [g] as x y` with an unscoped `g` reports "selected guarantee must have the matching □ scope". |
| `possibilityCases#8` | Defensive check on a term built one line earlier: `implication` is `mkAppM` of the deduction theorem, whose result type is a derivation by construction. | No trigger across the modal probe battery. |
| `possibilityCases#9` | Defensive: the proof is assembled from the checked mapping and checked event derivation against the goal's own possibility conclusion. | No trigger across the battery, on both the TM `◇` and TM⁺ `⟐` paths. |

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ErrorTest`
plus `bash scripts/typst-sync-check.sh --counts-only` covers the only two surfaces this phase
moves -- one leaf test module nothing else imports, and the commit-blocking test line count.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - 20 tagged fixtures appended
- `scripts/proof-mode-error-coverage-manifest.txt` - 20 rows flipped to COVERED
- `typst/generated/status.typ` - regenerated `tests-line-count` (coupled generated surface, commit-blocking)

**Verification**:
- The scoped build succeeds with no error and no warning.
- `bash scripts/check-proof-mode-error-coverage.sh` reports COVERED risen by 20 and no stale row,
  and each of the four same-message pairs is credited to a distinct tagged fixture.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 6: Temporal, TemporalBoolean, and TemporalZTime Backfill [COMPLETED WITH EXCLUSIONS]

**Goal**: all 19 reachable uncovered sites in the three temporal files carry tagged fixtures.

**Tasks**:
- [x] Backfill the 15 reachable `Temporal.lean` sites across `temporalGoal`, `finishTemporal`,
      `compositionRule`, `eventualityCases`, `temporalUse`, `binaryTemporal`, `reflectView` and
      `reflectedType` (the `integerTimeGate` catch arm stays `UNREACHABLE`).
- [x] Backfill the 1 `TemporalBoolean.lean` site in `progressRule`.
- [x] Backfill the 3 `TemporalZTime.lean` sites in `oneStepRule`, `invariant` and `induction`.
- [x] Flip each backfilled row to `COVERED`; move any site with no constructible trigger to
      `UNREACHABLE` with a probe-established reason.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with
      the `.lean` change in the same commit.
- [x] Re-tighten or add the `longFile` baseline only if this phase's line count crosses 1500.

**Timing**: 1.75 hours

**Depends on**: 5

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: 19 new fixtures (15 + 1 + 3), projecting `ErrorTest.lean` to roughly 625
lines. Confirm from the check's count report.

**Measured at implementation time**: **19 sites dispositioned**, exactly as asserted, as
**11 tagged fixtures + 8 `UNREACHABLE`**. The check moved from 64/27/1/52 to **75 COVERED /
35 UNREACHABLE / 1 DYNAMIC / 33 uncovered**. `ErrorTest.lean` is **434 lines**, under the ~625
projection, so no `longFile` baseline was added.

Five of the eight exclusions were already argued IN SOURCE, on the arm itself, before this task
began -- `compositionRule`, `reflectView`, `reflectedType`, `oneStepRule` and `progressRule` each
carry a comment stating the arm is deliberately unpinned and why. Those rows cite the in-source
argument rather than restating it, per this plan's Decision 6. The `TemporalBoolean.lean` site
the task list expected to pin turned out to be one of them.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `Temporal.lean#finishTemporal#1` | The shared type-check guard of eleven callers, each of which has already validated the goal's shape and assembled its proof from the goal's own context and conclusion. | All eleven call sites enumerated (5 `Temporal.lean`, 4 `TemporalBoolean.lean`, 2 `TemporalZTime.lean`); no trigger surfaced from any across the temporal probe battery. |
| `Temporal.lean#compositionRule#1` | Unreachable from parsed syntax: `rule` comes from this module's own elaborators, and every value they pass is matched above. | The arm's own in-source comment records this and states it is deliberately unpinned. |
| `Temporal.lean#eventualityCases#2` | Shadowed by `scopedGuarantees`, same scope-operator probe one step earlier. | Measured: `ltemporal_cases h using [g] as x y` with an unscoped `g` reports "selected guarantee must have the matching G scope". |
| `Temporal.lean#reflectView#1` | All eight `viewPairs` targets are registered by `register_lview` for both `Formula` and `PlusFormula`, so `viewHead?` cannot return `none` for a matched source. | The arm's own in-source comment records the registration argument. |
| `Temporal.lean#reflectedType#1` | Defensive: `reflectionPairs` mirrors `reflectTime`'s structural recursion and each view pair agrees by its `register_lview` expand equation. | The arm's own comment records a probe across the three structurally distinct classes, all reflecting defeq. |
| `TemporalZTime.lean#oneStepRule#1` | Unreachable from parsed syntax: `rule` is supplied by the elaborator at its two call sites. | In-source comment plus both call sites enumerated, each passing a registered literal. |
| `TemporalZTime.lean#induction#2` | Defensive: the proof is `mkAppM` of the backward-induction rule over the gate certificate and two premises typed from the goal's own universal formula. | Measured: `linduction future` on a concrete `ZTime` goal with a `G`-headed conclusion succeeds, leaving the step and eventuality premises. |
| `TemporalBoolean.lean#progressRule#1` | Unreachable from parsed syntax: `rule` comes from this module's elaborators. | In-source comment plus all four call sites enumerated, each passing a registered literal. |

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ErrorTest`
plus `bash scripts/typst-sync-check.sh --counts-only` covers the only two surfaces this phase
moves -- one leaf test module nothing else imports, and the commit-blocking test line count.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - 19 tagged fixtures appended
- `scripts/proof-mode-error-coverage-manifest.txt` - 19 rows flipped to COVERED
- `typst/generated/status.typ` - regenerated `tests-line-count` (coupled generated surface, commit-blocking)

**Verification**:
- The scoped build succeeds with no error and no warning.
- `bash scripts/check-proof-mode-error-coverage.sh` reports COVERED risen by 19 and no stale row.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 7: Rewriting Backfill, Evidence and Scope Half [COMPLETED WITH EXCLUSIONS]

**Goal**: the 17 uncovered `Rewriting.lean` sites in the evidence-reading and scope-conversion
machinery carry tagged fixtures.

**Tasks**:
- [x] Backfill `onePosition` (1), `readRewriteEvidence` (3) and `evidenceArrow` (1).
- [x] Backfill `liftClosed` (2) and `scopeConvert` (3).
- [x] Backfill `rewriteReplacement` (2) and `rewriteCertificate` (2), noting that the two
      "missing scoped rewrite evidence" sites have different interpolations and therefore
      different templates.
- [x] Backfill `resolveRuleParameters` (3).
- [x] Flip each backfilled row to `COVERED`; move any site with no constructible trigger to
      `UNREACHABLE` with a probe-established reason.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with
      the `.lean` change in the same commit.
- [x] Re-tighten or add the `longFile` baseline only if this phase's line count crosses 1500.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: 17 new fixtures, projecting `ErrorTest.lean` to roughly 745 lines. These
sites sit behind the rewrite planner and certificate machinery, so a larger per-fixture setup
cost than the 7-line average is plausible; if the projection exceeds 1500, this phase owns its
own `longFile` baseline per the ceiling obligation. Confirm by `wc -l` and the count report.

**Measured at implementation time**: **17 sites dispositioned**, exactly as asserted, as
**7 tagged fixtures + 10 `UNREACHABLE`**. The check moved from 75/35/1/33 to **82 COVERED /
45 UNREACHABLE / 1 DYNAMIC / 16 uncovered**. `ErrorTest.lean` is **504 lines**, well under the
~745 projection and the 1500 ceiling, so no `longFile` baseline was added. The predicted
higher-than-average setup cost did materialize, but as two shared private schemas (`oneWay` and
`gatedScopedMono`) rather than per-fixture bulk.

The phase's hardest fixture was `resolveRuleParameters#3`: it needs a rewrite rule carrying a
genuine, load-bearing `FrameClass.ZTime ≤ fc` premise, and no such rule with a rewritable
conclusion exists in `FormalSystem/Theorems/ProofMode/`. `gatedScopedMono` constructs one by
feeding the gate to `nextNecessitation`, which consumes it to move a closed implication to the
next point -- so the premise cannot be dropped and the fixture is not resting on an unused
hypothesis.

Three of the ten exclusions (`scopeConvert#1`, `#2`, `#3`) fall to a single structural argument:
`supportedScopeConversion` is exactly the disjunction of `scopeConvert`'s three handled branches
and gates both of its call sites, so every one of its fallthrough arms is dead. Note that
`rewriteCertificate` throws its OWN copy of `scopeConvert#3`'s message in the unsupported case --
that copy IS reachable and is pinned, which is precisely the non-injectivity the manifest exists
to disambiguate.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `onePosition#1` | Unreachable by compile-time construction: `validateRewriteAdapters` builds a `pathCertificate` for every position of every `formulaViewOperators` operator, in both languages, at module elaboration. | Its `run_elab` call site is the proof -- a position with no checked congruence would fail `Rewriting.lean`'s own build. |
| `readRewriteEvidence#1` | Shadowed at all three call sites, each performing the same `judgment?` lookup first. | Measured: `lrewrite trivial` reports `prepareRewriteRule`'s "expected a native rewrite rule". All three call sites enumerated. |
| `liftClosed#1` | Structurally excluded: the user-reachable call site invokes it only under `e.word.isEmpty && closed`, while `next`/`prev` enter the planned word only when the evidence word already carries one. | Measured: a closed empty-word rule rewriting under a `next` scope succeeds. The other caller passes only the four `box`/`G`/`H`/`⊡` scopes. |
| `liftClosed#2` | Defensive: the proof enters as a judgment-typed premise and each iteration replaces it with `mkAppM` of a scope rule. | No trigger across the rewriting probe battery. |
| `scopeConvert#1` | Guarded by `supportedScopeConversion`, whose box branch admits only `allFuture`/`allPast`/`stab`; box-to-box returns early on `source == target`. | Both call sites enumerated; each is gated by the pre-check or by a fixed supported-routes table. |
| `scopeConvert#2` | Guarded by the same pre-check, whose iteration branch admits exactly `box`/`allFuture`/`allPast`. | Same two call sites; the pre-check is the disjunction of the handled branches. |
| `scopeConvert#3` | The fallthrough of all three handled branches, and the pre-check is precisely their disjunction. | `rewriteCertificate`'s own copy of this message is the reachable one and is pinned. |
| `rewriteCertificate#2` | Defensive cross-check of two independently built demands in the expose branch, derived from the same step. | No trigger across the battery, including the expose route. |
| `resolveRuleParameters#1` | Shadowed by two earlier pipeline stages: `readRewriteEvidence` and `rewriteReplacement` both reject undetermined parameters first. | Measured: every under-applied-rule probe reported one of those two messages. |
| `resolveRuleParameters#2` | Shadowed by `rewriteReplacement`, which rejects an undetermined replacement first. | Measured: `lrewrite oneWay at provider as g`, the canonical undetermined-data-parameter case, reports rewriteReplacement's message. |

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ErrorTest`
plus `bash scripts/typst-sync-check.sh --counts-only` covers the only two surfaces this phase
moves -- one leaf test module nothing else imports, and the commit-blocking test line count.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - 17 tagged fixtures appended
- `scripts/proof-mode-error-coverage-manifest.txt` - 17 rows flipped to COVERED
- `typst/generated/status.typ` - regenerated `tests-line-count` (coupled generated surface, commit-blocking)

**Verification**:
- The scoped build succeeds with no error and no warning.
- `bash scripts/check-proof-mode-error-coverage.sh` reports COVERED risen by 17 and no stale row.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 8: Rewriting Backfill, Occurrence and Adapter Half [COMPLETED WITH EXCLUSIONS]

**Goal**: the remaining 16 uncovered `Rewriting.lean` sites carry tagged fixtures, and the
manifest has no uncovered row left.

**Tasks**:
- [x] Backfill `prepareRewriteRule` (2) and `checkRewriteHoles` (1).
- [x] Backfill `chooseRewriteOccurrence` (3), including the ambiguous-occurrence site whose
      message interpolates a mapped candidate path list.
- [x] Backfill `finishRewrite` (3) and `nativeRewrite` (2).
- [x] Backfill the `elab_rules` site (1) and `validateScopeAdapters` (1).
- [x] Backfill `validateRewriteAdapters` (3).
- [x] Flip each backfilled row to `COVERED`; move any site with no constructible trigger to
      `UNREACHABLE` with a probe-established reason.
- [x] Confirm the check reports zero uncovered sites and now exits 0.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with
      the `.lean` change in the same commit.
- [x] Re-tighten or add the `longFile` baseline only if this phase's line count crosses 1500.

**Timing**: 2 hours

**Depends on**: 7

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: 16 new fixtures, projecting `ErrorTest.lean` to roughly 860 lines and the
manifest to 144 rows with zero uncovered -- the sum of this plan's per-phase fixture counts is
20 + 21 + 20 + 19 + 17 + 16 = 113, which is the 108 reachable uncovered sites plus the 5
ambiguity re-pins. The adapter-validation sites are elaboration-time `register_` failures and may
need their own private declarations rather than an `example`, so a larger setup cost is plausible
here too. Confirm from the check's count report, which is the authority, not this arithmetic.

**Measured at implementation time**: **16 sites dispositioned**, exactly as asserted, as
**8 tagged fixtures + 8 `UNREACHABLE`**. The check now reports **144 total / 90 COVERED /
53 UNREACHABLE / 1 DYNAMIC / 0 uncovered** and **exits 0**. `ErrorTest.lean` is **570 lines**,
well under the ~860 projection and the 1500 ceiling, so no `longFile` baseline was added.

The Scope-Hypothesis arithmetic was right about the denominator and wrong about its split: the
113 figure is the number of sites that needed dispositioning, but only **58** of them took a
fixture, because **55** turned out to have no constructible trigger. The plan treated "uncovered"
as "needs a fixture"; the measurement separates it into "needs a fixture" and "is not reachable
from user syntax at all". That distinction is the real finding of the backfill.

The adapter-validation prediction was also wrong in an instructive way: `validateScopeAdapters`
and `validateRewriteAdapters` are not `register_`-style user commands but `run_elab`
**compile-time assertions** over the library's own adapter tables. They have no user syntax
whatsoever, and a failure in any of them would stop `Rewriting.lean` from compiling -- so the
module's own successful build is their verification, and four sites fall to one argument.

**A finding the check made about itself**: with every row in place, the check's first run failed
on its own anchor resolver -- `Carrying.lean#carryRule?` would not resolve, because `\b` after a
`?` never matches and Lean admits `?`, `!` and `'` in identifiers. The resolver now delimits on
Lean's own identifier continuation set instead (`.` deliberately excluded, so a bare member name
still resolves inside its dotted declaration). The bidirectional design found a real defect in
its own tooling before any reviewer did.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `checkRewriteHoles#1` | The `pending` list passed in is exactly `parameterGoals ++ sideGoals`, the complete set of metavariables `resolveRuleParameters` and `rewriteCertificate` left unassigned; the fresh goal/fact metavariable is created after the check. | No trigger across the rewriting probe battery: goal and fact roles, explicit paths, undetermined data parameters, abstract and concrete frame gates, and the expose route. |
| `finishRewrite#1` | Shadowed by `rewriteReplacement`, which applies the same `hasExprMVar` test to the same value earlier. | Measured: the canonical case reports rewriteReplacement's wording ("supply its arguments explicitly"), not this arm's ("supply the rule arguments"). The two differ only in that tail -- exactly why the manifest must distinguish sites by key rather than by message text. |
| `finishRewrite#2` | Defensive (fact role): certificate and planned replacement both come from `rewriteCertificate`, built from the same judgment, evidence and occurrence. | No trigger across the battery's fact-role cases. |
| `finishRewrite#3` | Defensive (goal role), same reason; the fresh goal is created from the same planned replacement. | No trigger across the battery's goal-role cases. |
| `validateScopeAdapters#1` | A `run_elab` compile-time assertion over a fixed routes table, not a user-facing diagnostic. | Its `run_elab` call site is the whole of its reachability; the module builds, so the assertion holds. |
| `validateRewriteAdapters#1` | A `run_elab` compile-time assertion on every positional builder's telescope. | Same call site; the module builds. |
| `validateRewriteAdapters#2` | A `run_elab` compile-time assertion on each closed scope lift's telescope. | Same call site; the module builds. |
| `validateRewriteAdapters#3` | A `run_elab` compile-time assertion on each iff projection's telescope. | Same call site; the module builds. |

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ErrorTest`
plus `bash scripts/typst-sync-check.sh --counts-only` covers the only two surfaces this phase
moves -- one leaf test module nothing else imports, and the commit-blocking test line count.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - 16 tagged fixtures appended
- `scripts/proof-mode-error-coverage-manifest.txt` - 16 rows flipped to COVERED; final dispositions settled
- `typst/generated/status.typ` - regenerated `tests-line-count` (coupled generated surface, commit-blocking)

**Verification**:
- The scoped build succeeds with no error and no warning.
- `bash scripts/check-proof-mode-error-coverage.sh` exits **0** and reports every in-scope site
  as COVERED, UNREACHABLE or DYNAMIC, with zero uncovered.
- Every `UNREACHABLE` and `DYNAMIC` row carries a reason and an anchor that the check resolves.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 9: Aggregator Wiring, Two-Direction Acceptance Test, and Close [COMPLETED]

**Goal**: the check runs as part of both the local aggregator and CI, is demonstrated to fail in
both directions, and the task's whole surface is verified against the recorded baselines.

**Tasks**:
- [x] Insert the new check into `scripts/verify-all.sh` as check 9, immediately after check 8 and
      **before** the `if command -v lake` block, with its own `report` call and the standard
      `rc=0; bash scripts/check-proof-mode-error-coverage.sh || rc=$?` guard shape. It takes no
      `SKIPPED` mirror in the `else` branch, because it is lake-free.
- [x] Renumber the existing lake-dependent trio's comment headers from 9/10/11 to 10/11/12 in
      `scripts/verify-all.sh`, and update the two prose mentions of "eleven checks" in its header
      and its startup echo to twelve.
- [x] Change `scripts/verify-all.sh:34` from `expected=11` to `expected=12`.
- [x] Add a matching step to `.github/workflows/ci.yml` with its own `id:` and
      `continue-on-error: true`, placed with the other non-lake check steps; add its `report`
      line to the Report results step; and change that step's `expected=11` to `expected=12`.
- [x] Acceptance test, direction 1 (uncovered site): add a throwaway `throwError` to an in-scope
      file, run the check, confirm it FAILs naming the new site as having no row, then revert the
      throwaway edit and confirm the check returns to exit 0.
- [x] Acceptance test, direction 2 (stale row): add a manifest row naming a declaration that does
      not exist, run the check, confirm it FAILs naming the stale row, then revert it and confirm
      the check returns to exit 0.
- [x] Record the final counts (total in-scope sites, COVERED, UNREACHABLE, DYNAMIC) from the
      check's own report, as the record's DONE WHEN requires.
- [x] Confirm the manifest header states the standing admission bar, so a later proof-mode record
      adding an error site is told to add its row and its fixture at the time it adds the site.

**Timing**: 1.5 hours

**Depends on**: 8

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts exactly two `expected=` edits (`scripts/verify-all.sh:34`
and `.github/workflows/ci.yml:394`, both re-read at `e8b25d847` as `expected=11`) and exactly two
new `report` call sites. Confirm by grepping both files for `expected=12` and by counting
`report ` lines: `scripts/verify-all.sh` must have 15 total (12 live-path plus 3 in the
lake-unavailable `else` branch) and `.github/workflows/ci.yml`'s Report results step must have 12.

**Measured at implementation time: every figure confirmed exactly.** `grep -n 'expected=12'`
returns one hit in each file; `grep -c 'expected=11'` returns **0** in both; `verify-all.sh` has
**15** `report` lines and `ci.yml`'s Report results step has **12**. `ci.yml` parses as YAML and
`shellcheck` is clean on both scripts. The aggregator ran with no out-of-sync error, so
`seen == expected == 12`.

**Final counts, from the check's own report** (the record's DONE WHEN requirement):
**144 total in-scope sites / 90 COVERED / 53 UNREACHABLE / 1 DYNAMIC / 0 uncovered**, exit 0.

**Both acceptance directions demonstrated, both recovered on revert:**

1. *Uncovered site.* A throwaway `throwError` in `RuleRegistry.lean` moved the denominator to
   **145** on its own -- the check computes it at run time and never hard-codes it -- and failed
   with `UNREVIEWED DIAGNOSTIC SITE -- RuleRegistry.lean#validateRewriteDeclaration#3 (line 45)`,
   exit 1. After revert: `RESULT: PASS (144 site(s))`, exit 0.
2. *Stale row.* A row naming a removed declaration failed with
   `STALE ROW -- Modal.lean#thisDeclarationWasRemoved#1 resolves to no enumerated site`, exit 1.
   After revert: exit 0.

**`scripts/verify-all.sh` read per-check against the Measured Baselines table** (run once, as the
functional test of this phase's own wiring, not as a gate sweep):

| # | Check | Result | Read against baseline |
|---|---|---|---|
| 1 | `check-evidence-probes.sh` | PASS | Matches recorded green baseline (`all 68 wired probe(s) compile`). |
| 2 | `check-module-invariants.sh` | PASS | `ALL CHECKS PASSED`; not measured at plan time, green now, no finding naming any file in scope. |
| 3 | `check-copyright-headers.sh --strict` | PASS | `conforming 1007 / nonconforming 0 / missing 0`; total risen by 1 from the recorded 1006, as predicted. |
| 4 | `check-header-attribution.sh --strict` | PASS | `unreviewed candidate pairs: 0`, matching baseline. |
| 5 | `readme-lint.sh` | FAIL | **Baseline-unchanged**: `13 new stale dates, 0 new missing dates`, identical to the recorded baseline. `Tests` is not among its roots, so this task cannot move it. |
| 6 | `check-metalogic-cycles.sh` | PASS | Matches baseline. |
| 7 | `typst-sync-check.sh` | PASS | All 4 checks green, matching baseline. |
| 8 | `check-paper-definitions.sh` | FAIL | **Baseline-unchanged**: drift against `docs/reference/paper-definitions-of-record.md`, unrelated to this task's surface. |
| **9** | **`check-proof-mode-error-coverage.sh`** | **PASS** | The new check. `RESULT: PASS (144 site(s): 90 COVERED, 53 UNREACHABLE, 1 DYNAMIC)`. |
| 10 | `mk_all --lib FormalSystem --check` | PASS | Not measured at plan time; green. This task added no `FormalSystem/` file, so its corpus is untouched. |
| 11 | `lint-style (+ executable-bit + case-collision)` | PASS | Not measured at plan time; green. Confirms no `.lean` file carries the executable bit, including `ErrorTest.lean`. |
| 12 | `library-index.sh --check` | FAIL | Not measured at plan time. Sole finding: `BimodalLib/INDEX.md is stale`. **Not this task's**: this task touched nothing under `BimodalLib/` in either the committed diff since `e8b25d847` or the working tree, and names no file in scope. |

All three FAILs are pre-existing and name no file in this task's scope, so this phase is a
recorded PASS with those findings enumerated, per the plan's own per-check reading rule.

**Scoped discharge.** `verify-touched.sh --task-dir ... <this phase's 8 touched paths>` was run.
None of those paths carries a suite-map row, so it fell back to the `--cost-class free` battery
and recorded them as **OWED** in `records/full-sweep-owed.jsonl` -- the dispatch's sanctioned
OWED-NOT-PAID path, deferred to the once-per-batch close and never forgiven. That battery
reported 84 passed / 4 failed (all NEW) / 10 skipped; all four were attributed and none is this
task's (two suites require an `agent-system/extensions/core` source store absent from this
repository's filesystem, one is an agent-system status-vocabulary gap, and one counts 12
zero-length files that are all `.gitkeep` placeholders under `specs/archive/` -- none under
`specs/954_*`, whose smallest artifact is 273 bytes). The complete gate set is deferred to the
orchestration close.


**Files to modify**:
- `scripts/verify-all.sh` - new check 9 before the lake block, lake trio comment headers renumbered to 10/11/12, header prose, `expected=12`
- `.github/workflows/ci.yml` - new check step with its own `id:`, new `report` line, `expected=12`
- `scripts/proof-mode-error-coverage-manifest.txt` - standing admission-bar wording confirmed in the header
- `typst/generated/status.typ` - regenerated if the acceptance test's throwaway `.lean` edit is staged at any point; otherwise unchanged

**Verification**:
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 and prints the final count report.
- Direction 1 demonstrated: with a throwaway in-scope `throwError` present the check exits
  nonzero naming that site; after revert it exits 0.
- Direction 2 demonstrated: with a stale manifest row present the check exits nonzero naming that
  row; after revert it exits 0.
- `grep -n 'expected=12' scripts/verify-all.sh .github/workflows/ci.yml` returns one hit in each
  file, and `grep -c 'expected=11'` returns 0 in both.
- `python3 -I -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]))' .github/workflows/ci.yml`
  exits 0, confirming the new step parses.
- `shellcheck scripts/verify-all.sh scripts/check-proof-mode-error-coverage.sh` exits 0.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` succeeds with no error
  and no warning.
- **Scoped in-dispatch discharge under `/orchestrate`**: this phase's own obligation is the
  touched-path-scoped run of the checks named above over `scripts/verify-all.sh`,
  `scripts/check-proof-mode-error-coverage.sh`,
  `scripts/proof-mode-error-coverage-manifest.txt`, `.github/workflows/ci.yml`,
  `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`,
  `Tests/BimodalTest/Automation/ProofModeTest.lean`,
  `Tests/BimodalTest/Automation/README.md` and `typst/generated/status.typ`. This repository
  declares no `verification_scope` in `.claude-extensions.json` and holds no
  `agent-system/extensions` source store, so `verify-touched.sh` maps none of these paths and no
  narrowing form reaches them; the named repository checks are therefore run directly, scoped to
  these paths, and recorded as the scoped discharge. The complete gate set is **deferred to the
  orchestration close**, not run independently here and not forgiven.
- `bash scripts/verify-all.sh` read **per-check against the Measured Baselines table**, never by
  its exit code: the new check 9 PASSes; checks 3, 4, 6 and 7 PASS; checks 5 (`readme-lint.sh`)
  and 8 (`check-paper-definitions.sh`) are **baseline-unchanged** -- check 5 still reporting
  `13 new stale dates, 0 new missing dates` and check 8 still reporting drift against
  `docs/reference/paper-definitions-of-record.md`, neither naming any file in this task's scope;
  check 1 (`check-evidence-probes.sh`) PASSes, matching its measured green baseline; and checks
  2, 10, 11 and 12 report no finding naming any file in this task's scope, their other findings
  enumerated as pre-existing since none of those four was measured at plan time. The
  aggregator's `seen` equals its `expected` of 12.

---

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no theorem deliverable. Its Lean output is a file of `#guard_msgs` negative
fixtures whose `example` bodies are expected to fail elaboration by construction -- there is no
goal to prove and no proof obligation to close. See Decision 9.

## Testing & Validation

- [x] `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with every in-scope site
      dispositioned, and prints the total / COVERED / UNREACHABLE / DYNAMIC counts.
- [x] The check fails on a deliberately added uncovered in-scope site, and recovers on revert.
- [x] The check fails on a deliberately stale manifest row, and recovers on revert.
- [x] The check's import-closure sub-check passes, so no `ProofMode/*.lean` test file is silently
      uncompiled.
- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` succeeds with no
      error and no warning (`--wfail` makes a warning a failure).
- [x] Every existing acceptance test still passes unchanged: no file under
      `Tests/BimodalTest/Automation/` other than `ErrorTest.lean` (new), `ProofModeTest.lean`
      (one import line) and `README.md` (one row) appears in `git diff --stat`.
- [x] `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0` after every
      `.lean`-staging commit.
- [x] `bash scripts/verify-all.sh` read per-check against the Measured Baselines table, with
      `seen == expected == 12`.

## Artifacts & Outputs

- `scripts/check-proof-mode-error-coverage.sh` (new, mode `100755`) -- the regression check.
- `scripts/proof-mode-error-coverage-manifest.txt` (new) -- 144 reviewed per-site rows.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` (new, mode `100644`) -- the backfilled
  tagged `#guard_msgs` fixtures.
- `Tests/BimodalTest/Automation/ProofModeTest.lean` -- one import line.
- `Tests/BimodalTest/Automation/README.md` -- one table row.
- `scripts/verify-all.sh` -- new check 9, renumbered lake trio comments, `expected=12`.
- `.github/workflows/ci.yml` -- new check step, new report line, `expected=12`.
- `typst/generated/status.typ` -- regenerated `tests-file-count` and `tests-line-count`.
- `specs/954_proof_mode_error_message_coverage/summaries/01_error-coverage-manifest-and-check-summary.md`
  -- completion summary reporting the final counts.

## Rollback/Contingency

Every phase commits its own green sub-steps, so a failed phase is reverted by reverting that
phase's commits; nothing in this plan edits a rule, a tactic, or an error message, so no
behavioural surface can be left half-changed.

Two phase-local contingencies:

- **A phase's fixtures will not elaborate.** The sites are dispositioned `UNREACHABLE` with a
  probe-established reason rather than left uncovered, and the phase closes
  `[COMPLETED WITH EXCLUSIONS]` with a `#### Reasoned Exclusions` record enumerating them. This
  is the sanctioned outcome, not a failure.
- **A commit is refused by `.githooks/pre-commit`.** That means `typst/generated/status.typ`
  drifted: run `bash scripts/typst-sync-check.sh --fix` and stage the regenerated file with the
  `.lean` change. `--no-verify` defers the collision to CI rather than avoiding it and must not
  be used.

If the working tree must be discarded to recover -- the only case in this plan where that could
arise is a mis-applied bulk edit to `ErrorTest.lean` -- take a snapshot first and use the rollback
rung's invocation shape, including its out-of-scope override flag where the revert genuinely
reaches beyond this task's declared file scope; see `context/contracts/recovery.md`. A routine
defensive checkpoint before a large edit uses the non-reverting `--no-revert` form instead.
