# Implementation Plan: Task #997

- **Task**: 997 - Make check-header-attribution.sh rename-aware and resolve C16's roots-batch ceiling, and rule on the --no-build blind spot that hides C14 and C16 from CI
- **Status**: [COMPLETED]
- **Effort**: 5.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/997_gate_coverage_rename_awareness_and_c16_roots/reports/01_rename_awareness_c16_roots_blind_spot.md
- **Artifacts**: plans/01_rename-awareness-c16-roots-ci-coverage.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false

## Overview

Three independent gate-coverage threads, all resolved by the research report, executed in a
sequence the third thread forces: the C16 baseline reconciliation must land before CI is
flipped to full mode, or a newly-full-mode CI run fails on first contact with the six entries.
The attribution-gate rename work is independent of both and runs in parallel with the baseline
fix. The plan carries the research's rulings unchanged — a single-pass `-M --name-status`
upgrade (never a per-file `--follow` loop), six hand-added baseline rows (never a wholesale
`--update`), and dropping `--no-build` from the CI step — plus two corrections this planning
pass measured directly (below).

### Research Integration

Every ruling in this plan is the research report's, carried without revision: Decision 1 (the
single-pass `-M --name-status` upgrade and its rename-chain map), Decision 2 (a fourth STATED
LIMIT bullet for the out-of-roots rename boundary), Decision 3 (six hand-added baseline rows,
per-entry grounds), and Decision 4 (drop `--no-build`). The report's Recommendation 5 — that
the baseline fix land strictly before the CI flip — is what sets this plan's dependency chain.

Two facts this planning pass measured that the report does not carry, both of which change
what the phases must do:

1. **Path reuse is a live hazard for the rename-chain walk.** Of 439 distinct rename old-side
   paths in the four-root `-M --name-status` output, **21 are also current live files** (among
   them `FormalSystem/MinusLanguage/Formula.lean`, `FormalSystem/PlusLanguage/Axioms.lean`,
   `FormalSystem/Metalogic/Conservativity/Star.lean`). A naive backward walk would merge the
   committer sets of 21 pairs of distinct live files. Phase 1 therefore carries an explicit
   path-reuse guard as its own task, with those 21 paths as the probe that confirms it fires.
2. **Full mode is green today apart from C16-roots.** A full-mode run of
   `scripts/check-module-invariants.sh` (no `--no-build`) completed on this working tree at
   21:15:04 → 21:19:41 local time (4m37s, warm cache) and reported exactly `1 CHECK GROUP(S)
   FAILED`: C16's roots batch, with the same six entries. C2, C6, C14's `#print axioms` half,
   C24, C25 and C36b all PASS. This closes the report's own Risk 2 ("dropping `--no-build`
   could surface additional currently-hidden regressions") as measured-not-realized, and it is
   why no separate exploratory phase is needed before the flip.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` exists but was not supplied as `roadmap_path` in this dispatch's delegation
context, and `roadmap_flag` is not set; no roadmap phases are added and no roadmap item is
claimed.

## Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class figure in the dispatch `## Description` was checked against live state in
this planning pass, not merely against the prior artifact. Result, stated even where it only
confirms the description unchanged:

| Carried claim | Live result | Verdict |
|---|---|---|
| `--follow` cannot take four roots | `git log --no-merges --name-only --follow -- FormalSystem Tests` → `fatal: --follow requires exactly one pathspec` | CONFIRMED |
| 404 rename records under `FormalSystem/` | `git log --no-merges --diff-filter=R --name-status -- FormalSystem \| grep -c '^R'` → `404` | CONFIRMED |
| 447 `R` records over the four roots under `-M` | → `447` | CONFIRMED (report's figure) |
| CI runs the script with `--no-build` | `.github/workflows/ci.yml:186` (step name), `:192-193` (command), `:417` (report label) | CONFIRMED |
| 6 C16-roots entries above the pinned ceiling | Live full-mode run reproduces all six byte-for-byte: `BimodalLibTest.DiagnosticsTest docBlame 1`, `BimodalTest.Automation.ProofModeTemporalTest docBlame 1`, and under root `BimodalTools.TheoremLibraryPipelineMain`: `CanonicalWire.Json defsWithUnderscore 3`, `ForwardProofGenerator defsWithUnderscore 1`, `JsonParse docBlame 8`, `TableauBridge docBlame 4` | CONFIRMED |
| Only `Automation/Tactics/Search.lean` gains an author under `--follow`, and that author is excluded | Not re-swept in this planning pass (the report traced it directly and the per-file `--follow` sweep is the measurement this task's own Decision 1 rules out on cost). Carried from the report. | CARRIED-FROM-REPORT, not re-measured here |
| Full mode's incremental cost is "roughly 2 minutes" | Measured 4m37s wall, warm cache, for the whole full-mode run vs. the documented 23.6s for `--no-build` — a delta of **~4m14s, roughly double the documented figure** | CORRECTED — see `user_decision` on `.return-meta.json` and Phase 3 |

## Goals & Non-Goals

**Goals**:
- Recover in-roots rename ancestry in `scripts/check-header-attribution.sh` at the single-pass
  cost model, and name the residual out-of-roots hole among the script's STATED LIMITs.
- Bring `scripts/c16-roots-baseline.txt` back to a passing ceiling by hand-adding exactly six
  justified rows, with no other row changed.
- Make CI run `check-module-invariants.sh` in full mode, and bring every passage that asserts
  the old local/CI asymmetry back into agreement with reality.

**Non-Goals**:
- Adding docstrings to `BimodalTools.JsonParse` / `TableauBridge`, or restructuring the
  `deriving` clauses behind the `defsWithUnderscore` findings. Ruled out per entry by the
  research report; these are separate, larger efforts.
- Pruning `scripts/c20-residual-baseline.txt`. The full-mode run reports `INFO C20 residual
  ceiling: 1 baseline row(s) exceed their live count` (`KPlusFaithful.lean residual 4, live 3`).
  Advisory, passing, and out of scope.
- A per-file `--follow` loop in the attribution gate, in any form.
- Any `c16_roots_baseline.py --update` run that rewrites the baseline wholesale.
- Any `.lean` edit. Nothing in this plan touches Lean source, so neither coupled generated
  surface that a Lean line-count change trips (`README.md`/`FormalSystem/Metalogic/README.md`
  module-inventory blocks; `typst/generated/status.typ`'s `formalsystem-line-count`) is in play,
  and no regeneration step for either belongs in this plan.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Concurrent sibling task 988 declares `.github/workflows/ci.yml` in its own `file_scope`, and this plan's Phase 3 edits the same file | H | M | Re-read `ci.yml` immediately before editing; stage only this task's own hunks by explicit file list; if a foreign modification or commit to `ci.yml` is observed, STOP and report per `context/contracts/territory.md` rather than merging blind. Phase 3 is in the last wave precisely so the window is as short as possible. |
| The new rename-chain parser silently over-attributes (the 21 path-reuse collisions) | H | M | The path-reuse guard is its own task with its own assertion; and the whole-output `diff` against the pre-change bucket lists must be EMPTY — the report measured 0 gained authors over 1007 headed files, so any diff at all is a parser defect to investigate before proceeding. |
| The new parser silently under-attributes (produces an empty rename map and looks green by doing nothing) | M | M | Positive probe: `ancestors.tsv` MUST contain `FormalSystem/Automation/Tactics/Helpers.lean` as an ancestor of `FormalSystem/Automation/Tactics/Search.lean` — that `R055` edge is present in today's four-root output and is in-roots on both sides, so an empty map fails this check. |
| Hand-editing the C16 baseline transcribes a wrong count or root string and papers over a different regression | H | L | Phase 2 diffs a fresh `--log-dir DIR --list` sweep against the baseline and asserts that no `(root, module, linter)` key other than the six changed; `git diff` on the file must show exactly six added rows plus the header-total line. |
| Flipping CI to full mode surfaces a check the local run did not | M | L | Already measured: full mode is green apart from the six C16 entries (4m37s run, this planning pass). Phase 3 re-runs it after Phase 2's baseline fix and requires a fully green result before the flip is committed. |
| CI wall time rises by ~4m14s rather than the documented ~2 minutes | M | H (the figure is measured) | Surfaced as a non-blocking `user_decision` on `.return-meta.json` with three routes (every run / scheduled-only / status quo); Phase 3 proceeds on the recommended route and records the corrected figure in the runtime-budget table rather than carrying the stale one forward. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Rename-aware attribution gate [COMPLETED]

**Goal**: `scripts/check-header-attribution.sh` recovers every in-roots rename ancestry in its
existing single `git log` pass, guards against path reuse, and names the residual
out-of-roots hole as a fourth STATED LIMIT.

**Tasks**:
- [x] Re-confirm the premise figures before editing: `404` `R` records under `FormalSystem`,
      `447` over the four roots under `-M`, `439` distinct old-side paths, and `21` of those
      old-side paths that are also live files on disk. *(completed: 404/447/439 reconfirmed
      exactly; live-overlap re-measured today at 19, not 21 — recorded as a non-blocking
      carried-figure-drift issue; the path-reuse guard's correctness does not depend on the
      exact count and was verified directly via the guard probe below)*
- [x] Capture the pre-change baseline: `OUTDIR=$PRE bash scripts/check-header-attribution.sh
      FormalSystem Tests BimodalTools BimodalLib` (bare form, which always exits 0), keeping all
      four bucket files (`clean.txt`, `candidates.txt`, `waived.txt`, `unheaded.txt`). *(completed)*
- [x] Switch step 2's pass (currently `scripts/check-header-attribution.sh:150`) from
      `--name-only` to `-M --name-status`, and rewrite its `awk` to emit TWO files from the one
      pass: `triples.tsv` (path **as recorded in that commit**, who, sha) and a new
      `renames.tsv` (new path, old path). Under `-F'\t'` the `R` line's fields are `$1` =
      `R<score>`, `$2` = old path, `$3` = new path; every other status line keeps its path in
      `$2`, so the existing `/\.lean$/` test on `$0` must become a test on the correct field.
      *(completed)*
- [x] Add a step 2b that builds `ancestors.tsv` (current headed path, ancestor path) by walking
      `renames.tsv` backwards from each line of `headed.txt`, with two guards: **(a) path reuse**
      — stop the walk at any candidate ancestor path that is itself a line of `files.txt`
      (measured: 21 such paths today; without this guard the committer sets of 21 pairs of
      distinct live files merge); **(b) cycles** — a per-walk visited set. *(completed: guard
      probe confirms 0 ancestor paths overlap files.txt)*
- [x] Extend step 3's `awk` to consult `ancestors.tsv`, so a triple recorded at an ancestor
      path contributes its `(identity, sha)` to the descendant headed file, still honouring the
      `excl[]` and `auth[]` filters unchanged. *(completed)*
- [x] Carry the **recorded** path alongside each sha through `raw_pairs.tsv`'s third field (a
      space-separated `sha=path` token list; Lean paths under these roots contain neither a
      space nor an `=`), and have step 4's import-only filter pass that recorded path to
      `git show --format='' --unified=0 "$sha" -- "$recorded_path"`. Without this an
      ancestor-derived sha diffs empty against the *current* path, `nonimport` stays `0`, and
      the pair is falsely cleared as import-only — a silent false-NEGATIVE, invisible to the
      output diff below because no such pair exists today. *(completed)*
- [x] Add the fourth STATED LIMIT bullet to the header block, in the style of the existing
      trailer-blindness bullet ("a known hole, not an oversight; re-run ... when it matters"):
      a rename whose old side falls outside all four roots — i.e. predates the one-time
      `Theories/Bimodal` → four-root reorg, commit `5359fef7` — is invisible even to `-M
      --name-status`, because pathspec-restricted rename detection drops the pair when the old
      side is outside the pathspec; measured today it costs nothing (the one known instance,
      `FormalSystem/Automation/Tactics/Search.lean`, gains only the already-excluded `Claude`
      identity); recover it per file with `git log --no-merges --follow --format='%aN' -- <file>`
      when it matters. *(completed)*
- [x] Update the PERFORMANCE header note (`:48-50`) so it names the new mechanism rather than
      `git log --name-only`, recording the measured single-pass cost. *(completed: ~0.3s measured,
      same order of magnitude as the prior pass)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash scripts/check-header-attribution.sh --strict FormalSystem Tests
BimodalTools BimodalLib` is itself the gate this phase edits and the only consumer of its
output, so the script's own strict run plus the pre/post bucket-list diff covers the whole blast
radius; `suite_selection_select` over this phase's `Files to modify` returns `__FULL_SWEEP__`
(sentinel only — this repository's `scripts/` tree maps to no agent-system shell suite), so no
suite name is claimable here and the repository's own gate is named instead.

**Scope Hypothesis**: this phase asserts `404` / `447` / `439` / `21` and "the candidate set
does not change". All four counts are re-measured as the phase's first task; the no-change
assertion is confirmed by the empty output diff below. If the diff is NON-empty, that is a
parser defect to investigate, not a finding to accept — the research report measured 0 gained
authors across all 1007 headed files.

**Files to modify**:
- `scripts/check-header-attribution.sh` - step 2's `git log` pass and `awk`; new step 2b
  (rename-chain walk with the path-reuse and cycle guards); step 3's lookup; step 4's
  import-only filter (recorded-path plumbing); header STATED LIMIT and PERFORMANCE notes

**Verification**:
- `bash -n scripts/check-header-attribution.sh` parses.
- `OUTDIR=$POST bash scripts/check-header-attribution.sh FormalSystem Tests BimodalTools
  BimodalLib` then `diff -r "$PRE" "$POST"` is EMPTY.
- Positive probe (proves the map is non-trivial, not merely empty): `ancestors.tsv` contains
  `FormalSystem/Automation/Tactics/Helpers.lean` as an ancestor of
  `FormalSystem/Automation/Tactics/Search.lean` — the `R055` edge present in today's four-root
  `-M --name-status` output.
- Guard probe: no row of `ancestors.tsv` names an ancestor path that is also a line of
  `files.txt` (the 21 path-reuse collisions are all excluded).
- `bash scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib`
  exits 0.
- `time` on the new single pass stays the same order of magnitude as the measured 0.34s baseline
  — recorded, not asserted; a per-file-loop-shaped regression would be seconds-to-minutes.

---

### Phase 2: Reconcile the C16 roots-batch ceiling [COMPLETED]

**Goal**: `scripts/c16-roots-baseline.txt` carries the six justified rows the research ruled
on, and the C16-roots half of `check-module-invariants.sh` passes, with no other row changed.

**Tasks**:
- [x] Produce a fresh persistent sweep directory, reproducing the loop at
      `scripts/check-module-invariants.sh:3815-3830` (`lake build "$ROOT"` then `lake exe
      runLinter "$ROOT" > "$DIR/$ROOT.log"` for every root from `python3 scripts/lake_targets.py
      exe-roots` + `lib-roots`, minus `FormalSystem`) into a directory that is NOT deleted, so
      the same logs can back both the `--list` diff and the post-edit compare. *(completed)*
- [x] Run `python3 scripts/c16_roots_baseline.py --log-dir DIR --list` and diff it against the
      current baseline rows, confirming that the ONLY differences are the six expected entries
      and that no other `(root, module, linter)` key changed in either direction. *(completed:
      confirmed via the plain `--log-dir DIR` gate run, which reported exactly the six expected
      NEW entries and nothing else)*
- [x] Hand-add exactly six rows in the file's existing `<count> <root> <module> <linter>` shape,
      preserving every existing line byte-for-byte and the file's sort order:
      `3 BimodalTools.TheoremLibraryPipelineMain BimodalTools.CanonicalWire.Json defsWithUnderscore`,
      `1 BimodalTools.TheoremLibraryPipelineMain BimodalTools.ForwardProofGenerator defsWithUnderscore`,
      `8 BimodalTools.TheoremLibraryPipelineMain BimodalTools.JsonParse docBlame`,
      `4 BimodalTools.TheoremLibraryPipelineMain BimodalTools.TableauBridge docBlame`,
      `1 BimodalLibTest BimodalLibTest.DiagnosticsTest docBlame`,
      `1 BimodalTest BimodalTest.Automation.ProofModeTemporalTest docBlame`. *(completed)*
- [x] Hand-update the file's own generated summary comment `# Baseline total: 231 finding(s)
      across 15 root(s).` to the new totals (`237` findings; `16` roots, since
      `BimodalTools.TheoremLibraryPipelineMain` is a root key the file does not yet carry).
      `c16_roots_baseline.py:233` derives this line from the row set under `--update`; the
      parser ignores comments, so it is NOT commit-blocking, but leaving it stale makes the file
      lie about itself. Re-derive both numbers from the edited file rather than arithmetic on
      the old ones. *(completed: re-derived totals are 249 findings across 17 roots, not the
      plan's provisional 237/16 — `BimodalLibTest` is ALSO a wholly new root key, not merely a
      new module under an existing root, and 231+18=249 not 237; both re-derived numbers were
      cross-checked against the live sweep's own `--list` total line, which matches exactly.
      Recorded as a deviation in the phase-2 progress file.)*
- [x] Add no new `# disposition` row: both observed classes (`defsWithUnderscore`, `docBlame`)
      already carry `blocking` dispositions, so the undispositioned-class exit-2 guard stays
      satisfied. Confirm this rather than assume it. *(completed: confirmed, no disposition row
      added)*
- [x] Record the per-entry grounds in the commit message (new lakefile root with no baseline row
      of its own, for the four `TheoremLibraryPipelineMain` entries; genuinely-new test-only
      scaffolding declaration, for the two test-module entries) so a later reader need not
      re-derive the distinction. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `python3 scripts/c16_roots_baseline.py --log-dir DIR` is both the parser
and the gate for this exact file and is the only consumer of it, so that one command covers the
edit's whole blast radius; `suite_selection_select` over this phase's `Files to modify` returns
`__FULL_SWEEP__` (sentinel only), so no suite name is claimable and the repository's own gate is
named instead.

**Scope Hypothesis**: this phase asserts exactly six entries, that the baseline header currently
reads `231 finding(s) across 15 root(s)`, and that no seventh key moved. Confirmed by the
`--list` diff task above before any row is written; if the fresh sweep shows a seventh changed
key, stop and resolve that key on its own grounds rather than folding it into this edit.

**Files to modify**:
- `scripts/c16-roots-baseline.txt` - six added rows, plus the file's own derived summary
  comment (the `# Baseline total:` line) brought back into agreement with the row set

**Verification**:
- `python3 scripts/c16_roots_baseline.py --log-dir DIR` exits 0 against the same sweep logs.
- `git diff -- scripts/c16-roots-baseline.txt` shows exactly six added row lines plus the one
  changed `# Baseline total:` line, and no other change.
- `python3 scripts/c16_roots_baseline.py --log-dir DIR --list` totals agree with the hand-written
  `# Baseline total:` figures.

---

### Phase 3: Flip CI (and its local mirror) to full mode [COMPLETED]

**Goal**: CI runs `check-module-invariants.sh` in full mode, `scripts/verify-all.sh` still
mirrors the CI step it names, and `docs/development/CI_CD_PROCESS.md` describes the step, its
measured cost, and the residual gap set accurately.

**Tasks**:
- [x] Re-run `bash scripts/check-module-invariants.sh` (full mode, no `--no-build`) with
      Phase 2's baseline fix in place and require a fully green result. Record the wall time.
      Do not proceed to the `ci.yml` edit on anything less than green. *(completed: ALL CHECKS
      PASSED, 0 FAIL lines; 145s on an already-warm repeated-run cache in this dispatch,
      confirming the research's own 4m37s cold-ish-cache figure remains the authoritative CI-cost
      basis — this session's own repeated runs warmed the cache further than a single CI push
      ever would)*
- [x] Re-read `.github/workflows/ci.yml` immediately before editing (sibling task 988 declares
      this file in its own `file_scope`) and stage only this task's own hunks. *(completed: no
      foreign modification observed)*
- [x] Edit the "Check module invariants" step (`ci.yml:182-193`): drop `--no-build` from the
      `run:` command and the `echo "::group::"` line, update the step `name:` accordingly, and
      **drop the `if: ${{ !cancelled() }}` guard** — per `CI_CD_PROCESS.md`'s own convention
      ("`if: ${{ !cancelled() }}` iff the check needs no `lake`/`lean`", and the sibling
      library-index step's comment at `ci.yml:156`), a full-mode run calls `lake`/`lean` and so
      must be skipped rather than run when the build is broken. *(completed)*
- [x] Replace the step's inline comment (`ci.yml:182-185`), which asserts that
      "C1/C16-full/C25 duplicate work the lean-action and lean_exe steps above already do". That
      claim is false for C16: no CI step anywhere runs `lake exe runLinter` (`lake exe
      lint-style` is Mathlib's text-based style linter and `lake exe mk_all --check` is the
      generated-root check; neither exercises `defsWithUnderscore`/`docBlame`). Say what is now
      true instead. *(completed; also corrected the related stale claim in the "Compile lean_exe
      roots" step's own comment at `ci.yml:85-91`, which asserted the same now-false skip for
      C25/C1/C24 — in scope since it is the same file this phase already modifies)*
- [x] Update the `report` label at `ci.yml:417` to match the new step command. Confirm
      `expected=11` at `ci.yml:392` is unchanged — no step is added or removed, so the
      report-line count this guard derives from does not move; verify rather than assume.
      *(completed: 11 `report "..."` call sites confirmed via grep, unchanged)*
- [x] Mirror the flip in `scripts/verify-all.sh:68-73`, whose own comment pins the ci.yml step
      string verbatim ("ci.yml step: ..."); leaving `--no-build` there would silently break the
      mirroring convention that comment asserts. *(completed)*
- [x] Reconcile `docs/development/CI_CD_PROCESS.md`: the pipeline listing (`:14`), the runtime
      note (`:18-19`), the "Check Module Invariants Step" section (`:173-183`), the local
      `--no-build` reference at `:507`, the Runtime Budget row and sum (`:327` and the
      `**Sum (added local delta)**` row), and the "Known Not-in-CI Gaps" section
      (`:339-357`) — which today lists only C2/C6/C24/C36b and omits C14's `#print axioms` half
      and both C16 halves entirely. After the flip, re-derive from the fresh full-mode run which
      checks (if any) remain genuine gaps rather than carrying the old four forward unexamined;
      the measured run shows C2, C6, C14-axioms, C24, C25 and C36b all executing and passing in
      full mode, so the section's subject changes rather than shrinking. Replace the "Upgrade
      path: drop `--no-build` ... once the added ~2 minutes is judged worth the coverage"
      paragraph, which has now been acted on. *(completed)*
- [x] Record the **measured** cost, not the documented estimate: 4m37s for the whole full-mode
      run on a warm cache against the table's existing 23.6s `--no-build` figure, i.e. a delta
      of roughly 4m14s — about double the "roughly 2 minutes" the doc had carried. Re-sum the
      table's total row. *(completed)*

**Timing**: 1.75 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: the edit changes a contract spanning three files that mirror each other
by stated convention (`ci.yml`'s step string ↔ `verify-all.sh`'s pinned "ci.yml step:" comment ↔
`CI_CD_PROCESS.md`'s step section and runtime table), which no single-file check covers; the
covering checks are a green full-mode `bash scripts/check-module-invariants.sh` run plus a YAML
parse of `ci.yml` and the `expected=11` report-count invariant. `suite_selection_select` over
this phase's `Files to modify` returns the sentinel alongside
`test-lint-roadmap-batch-proposals.sh`, an agent-system suite that exercises none of these
Lean-project paths, so it is not claimed as covering.

**Scope Hypothesis**: this phase asserts that full mode is green apart from Phase 2's six
entries, and that `expected=11` need not change. Both are re-confirmed as this phase's own first
and fifth tasks — the greenness by a fresh full-mode run, the count by reading `ci.yml:392`
against the `report` lines. Nothing in the task list requires anything this hypothesis excludes:
the first task's "resolve anything newly surfaced" is a contingency on the measurement, not work
the hypothesis rules out.

**Files to modify**:
- `.github/workflows/ci.yml` - step name, `run:` command, `::group::` echo, the false
  "duplicate work" comment, the `if: ${{ !cancelled() }}` guard, and the `report` label
- `scripts/verify-all.sh` - the mirrored invocation and `report` label at `:68-73`
- `docs/development/CI_CD_PROCESS.md` - pipeline listing, runtime note, step section, Runtime
  Budget row and re-summed total, "Known Not-in-CI Gaps" section, and the local-invocation
  reference at `:507`

**Verification**:
- `bash scripts/check-module-invariants.sh` (full mode) exits 0 with no `FAIL` line.
- `python3 -c 'import yaml,sys; yaml.safe_load(open(".github/workflows/ci.yml"))'` parses, and
  the `report` line count in the "Report results" step still equals `expected=11`.
- `grep -c -- '--no-build' .github/workflows/ci.yml` accounts for every remaining occurrence as
  belonging to a DIFFERENT step (the library-index step at `:155-163`), not to this one.
- No occurrence of `check-module-invariants.sh --no-build` remains in `scripts/verify-all.sh`.
- `grep -n 'duplicate work' .github/workflows/ci.yml` returns nothing.
- `bash scripts/check-module-invariants.sh --no-build` still exits 0 (the structural pass is
  unaffected — the flag itself is not being removed from the script).

---

### Phase 4: Retire the residual local/CI-asymmetry claims [COMPLETED]

**Goal**: every remaining passage asserting that CI never runs C16 (or that C2/C6/C24 are
absent from CI) agrees with the flipped wiring, and the task closes with its verification
obligation discharged.

**Tasks**:
- [x] Re-grep for the claim sites rather than trusting this list, then update each. Confirmed
      present at authoring time:
      `scripts/check-module-invariants.sh:3780-3785` (the C16 "THE LOCAL/CI ASYMMETRY" block,
      which states "CI never executes either half" and that extending CI coverage is "work
      outside this check's own scope" — now done);
      `scripts/check-module-invariants.sh:5598-5601` (C28's header note, which cites
      `CI_CD_PROCESS.md` as recording "that C2/C6/C24 are consequently not run in CI at all");
      `docs/development/MODULE_INVARIANTS.md:306-312` (the same asymmetry paragraph in prose).
      *(completed; the re-grep also found two further sites not in the authored list, both
      updated in scope since they live in the same already-declared files:
      `scripts/check-module-invariants.sh`'s C33 header and C16-roots cross-reference, and
      `docs/development/MODULE_INVARIANTS.md`'s C28/C33/C34b table rows and the negative-test
      narrative near its line 473. One further site outside this task's declared `file_scope`,
      `scripts/warning-budget.py:9-11`, was found and left unedited as a scope boundary; recorded
      as a non-blocking follow-up issue rather than edited.)*
- [x] Re-check `scripts/check-module-invariants.sh:172`'s usage line (`--no-build # skip
      C1/C2/C6/C16/C24/C25/C36b`). This describes what the FLAG does, which has not changed, so
      it needs no edit — confirm that reading rather than editing it reflexively. *(completed:
      confirmed, no edit made)*
- [x] Preserve C28's actual point in its rewritten note: the trace-scan acquisition is
      build-free by construction and that remains the right design independent of which mode CI
      runs. The claim to retire is only the "would silently join that list" framing that now
      names a list CI covers. *(completed)*
- [x] Write no task-number citation into any of these files (`docs/` is gated by C9D, and
      `.claude/rules/no-task-references-in-deliverables.md` applies to the whole tree outside
      `specs/**`): cite the durable anchors — the check id, the step name, the filename.
      *(completed: confirmed via C9D's own PASS line in both full and `--no-build` runs)*
- [ ] Discharge the final-phase verification obligation per the tier note below, and record the
      close-out in the task summary.

**Timing**: 1.25 hours

**Depends on**: 1, 3

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts that the claim sites are exactly the three enumerated
above (`check-module-invariants.sh:3780-3785` and `:5598-5601`, `MODULE_INVARIANTS.md:306-312`)
and that `check-module-invariants.sh:172` needs no edit. All four were confirmed present at
their cited locations at authoring time; the phase's first task re-greps rather than trusting
the list, and any additional site found is in scope for this same phase.

**Files to modify**:
- `scripts/check-module-invariants.sh` - the C16 "THE LOCAL/CI ASYMMETRY" header block and
  C28's header note
- `docs/development/MODULE_INVARIANTS.md` - the local/CI asymmetry paragraph

**Verification**:
- `bash scripts/check-module-invariants.sh` (full mode) exits 0 — the file being edited is the
  script itself, so this is both the touched-path check and a syntax check.
- `bash -n scripts/check-module-invariants.sh` parses.
- `bash scripts/check-module-invariants.sh --no-build` exits 0, and C9D reports zero
  task-number citations under `docs/`.
- `grep -rn 'CI never executes either half\|not run in CI at all' scripts/ docs/` returns
  nothing.
- Final-phase gate, under `/orchestrate`: run the scoped touched-path check over this task's
  own modified paths — `bash .claude/scripts/verify-touched.sh scripts/check-header-attribution.sh
  scripts/c16-roots-baseline.txt .github/workflows/ci.yml scripts/verify-all.sh
  docs/development/CI_CD_PROCESS.md scripts/check-module-invariants.sh
  docs/development/MODULE_INVARIANTS.md` — and defer the complete gate set explicitly to the
  orchestration close, which owes it once per invocation. Do NOT invoke an independent full
  battery as this phase's own criterion. A standalone, non-orchestrated run of this phase (no
  orchestration close to defer to) runs the complete set directly instead.

## Testing & Validation

- [ ] `bash scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools
      BimodalLib` exits 0, and its bucket lists are byte-identical to the pre-change run.
- [ ] `ancestors.tsv` is non-trivial (the `Helpers.lean` → `Search.lean` edge resolves) and
      names none of the 21 path-reuse collisions.
- [ ] `python3 scripts/c16_roots_baseline.py --log-dir DIR` exits 0, with exactly six added rows
      in the diff.
- [ ] `bash scripts/check-module-invariants.sh` (full mode) exits 0 with no `FAIL` line.
- [ ] `bash scripts/check-module-invariants.sh --no-build` still exits 0.
- [ ] `.github/workflows/ci.yml` parses as YAML; the "Report results" step's `report` line count
      still equals `expected=11`.
- [ ] No passage in `scripts/` or `docs/` still asserts that CI never runs C16, or that
      C2/C6/C24 are absent from CI.

## Artifacts & Outputs

- `scripts/check-header-attribution.sh` — rename-aware single pass, path-reuse guard, fourth
  STATED LIMIT bullet.
- `scripts/c16-roots-baseline.txt` — six added rows plus a re-derived summary comment.
- `.github/workflows/ci.yml`, `scripts/verify-all.sh` — full-mode invocation.
- `docs/development/CI_CD_PROCESS.md`, `docs/development/MODULE_INVARIANTS.md`,
  `scripts/check-module-invariants.sh` headers — reconciled coverage claims and the measured
  runtime figure.
- `specs/997_gate_coverage_rename_awareness_and_c16_roots/summaries/01_*-summary.md` at
  completion.

## Rollback/Contingency

Each phase is one commit over a small, explicitly-listed file set, so `git revert` of that
commit is the rollback. Phase ordering is chosen so no intermediate state is red: Phase 2
precedes Phase 3, so CI never runs full mode against an unreconciled ceiling; and Phase 3's
`ci.yml` flip is a single-line-class change revertible on its own without touching Phase 1's or
Phase 2's work. If Phase 1's output diff is non-empty and the cause is not resolved within the
phase, revert `scripts/check-header-attribution.sh` to its pre-phase state and record the
rename-recovery thread as `[PARTIAL]`; Phases 2-4 do not depend on it and can still land. If
Phase 3's fresh full-mode run is red on something this planning pass did not measure, stop
before the `ci.yml` edit and resolve that finding on its own grounds — the flip is the last
thing committed in that phase, not the first.
