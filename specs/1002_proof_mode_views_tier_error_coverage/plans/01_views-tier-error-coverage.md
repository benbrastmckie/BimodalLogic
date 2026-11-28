# Implementation Plan: Task #1002

- **Task**: 1002 - proof_mode_views_tier_error_coverage
- **Status**: [NOT STARTED]
- **Effort**: 11.5 hours
- **Dependencies**: 954 (`proof_mode_error_message_coverage`), 969 (`proof_mode_views_tier`), 986 (`proof_mode_views_report_swallowed_view_error`) — all three completed and verified satisfied on the live tree
- **Research Inputs**: specs/1002_proof_mode_views_tier_error_coverage/reports/01_views-tier-error-coverage.md
- **Artifacts**: plans/01_views-tier-error-coverage.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting Commit**: e120d4841f2acdb0fedce429213072fb16ac286c

## Overview

Extend the already-landed proof-mode diagnostic coverage gate so that its corpus includes the
three `FormalSystem/Tactic/` modules that host the views tier and the position/polarity planner,
then disposition every site that widening exposes. The gate is `scripts/check-proof-mode-error-coverage.sh`
with its companion `scripts/proof-mode-error-coverage-manifest.txt`; no second checker is built.
Done when every newly in-scope site is either pinned by a negative `#guard_msgs` test or carries a
compiled-probe-established non-COVERED row, the site count is reported, and a deliberately added
uncovered site is shown to turn the gate red.

### Research Integration

The research report's measurements supersede the task description's figures and this plan quotes
the report's, not the description's. The three findings that shape every phase below:

1. **The in-scope corpus is 19 sites, not 15**: `FormulaViews.lean` 10, `FormulaPositions.lean` 6,
   `FormulaSyntax.lean` 3. All 10 `FormulaViews.lean` sites use `throwErrorAt`; the matcher already
   recognises both forms, so no matcher work is owed. The sibling corpus is 147, not 142.
2. **Three coordinated script edits, measured green together**: generalize `SITE_DIR` to a
   two-element `SITE_DIRS` across all three of its consumers (the enumerator, the bare-name anchor
   walk, the `--list-sites` banner), drop `"FormalSystem/Tactic"` from `EXCLUDED_DIRS`, and
   decouple the expectation corpus from the import-closure root with a new `EXPECTATION_ROOTS`.
   The report measured `PASS (166 sites: 97 COVERED, 68 UNREACHABLE, 1 DYNAMIC)` on a patched copy
   with 19 candidate rows, and zero collateral findings against the 147 pre-existing rows.
3. **The false-green trap**: repointing the enumerator without lifting `EXCLUDED_DIRS` yields
   0 sites and a green PASS. Both edits are required together, and the widening is verified by the
   site COUNT moving, never by the exit code alone.

Re-derived at plan time against the starting commit above rather than carried: the gate's own
baseline (`PASS (147 sites: 93 COVERED, 53 UNREACHABLE, 1 DYNAMIC)`, `uncovered: 0`), the four
scope constants at `scripts/check-proof-mode-error-coverage.sh:114-123`, the orphan-tag refusal at
`:729-735`, the import-closure walk at `:644-665`, and `typst-sync-check.sh --counts-only`
(`MISMATCH_COUNT=0`).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied to this dispatch and the task carries no roadmap annotation.

## Goals & Non-Goals

**Goals**:

- Widen the single existing proof-mode diagnostic coverage gate to cover the three in-scope Tactic
  modules, in one coordinated script change whose effect is confirmed by the site count moving.
- Pin, with negative tests, every newly exposed diagnostic message whose trigger is constructible
  from user syntax.
- Record a compiled-probe-established reason for every newly exposed site whose trigger is not
  constructible.
- Report the resulting site count, and demonstrate that the widened gate turns red on a
  deliberately added uncovered site.
- Close the ordinal-drift gap the widening concentrates, by validating a recorded message template
  on non-COVERED rows rather than only on COVERED ones.

**Non-Goals**:

- Changing any diagnostic message. The dependency that rewrote `applyView` has landed; this plan
  asserts the messages it left and edits no `FormalSystem/Tactic/` source except for one
  deliberately reverted negative-control probe.
- Building a second checker, or bringing `FormalSystem/Automation/Tactics/` into scope — that
  directory stays in `EXCLUDED_DIRS` and belongs to a separate coverage record.
- Switching the manifest's bare-basename first column to path-relative keys. No basename is shared
  between the two source directories among files that carry sites, so no key collides today; the
  collision is recorded as a risk instead of paid for with 147 row rewrites.
- Adding the research report's recommended "check for a second filter" subsection to the lean
  extension's plan-authoring gate-collision guidance. That file's real home is a source store on
  another repository's filesystem, so the change must be filed as its own task there (see
  Decisions).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| An `@site` tag is written before the widening lands and turns the gate red | H | H | The gate refuses a tag naming no enumerated site. Every fixture is authored UNTAGGED in Phases 1-4 and the tags are added only in Phase 5, in the same commit as the widening. This is stated in each fixture phase's task list. |
| The widening and the 19 rows are split across commits | H | M | Either half alone is red: widening without rows reports 19 unreviewed sites; rows without widening reports 19 stale rows. Phase 5 is declared `Commit Mode: atomic-batch` for exactly this reason. |
| A new `.lean` file under `Tests/` drifts `status.typ`'s `tests-file-count`/`tests-line-count` and the pre-commit hook refuses the commit | M | H | The hook is blocking, not auto-regenerating, and fires on any staged `.lean` path. Every phase that stages a `.lean` file declares `typst/generated/status.typ` and schedules its regeneration in that same phase. |
| Sibling concurrency on `Tests/BimodalTest/Automation/ProofModeTest.lean` | M | M | That file is in a concurrent sibling's declared `file_scope` this same cycle. Phase 1 re-reads it immediately before editing, adds exactly one import line, and stages an explicit file list — never a directory or glob. |
| A sibling adds a `throwError` under `FormalSystem/Automation/ProofMode/` and moves the gate's total | M | M | Every count in this plan is a hypothesis. The durable criteria are `RESULT: PASS`, `uncovered: 0`, and a Tactic contribution of 19 sites read from `--list-sites`; the absolute 166 is recorded as a hypothesis, not a gate. |
| A Class-C fixture is enormous or slow to elaborate | M | M | The traversal bounds (512 nodes, depth 64) are not user-settable — the `lsimp` budget syntax exposes only `maxSteps`, `maxAttempts`, `maxScopes`, so there is no smaller-budget shortcut. Write the deep formula with a recursive term abbreviation or macro rather than a literal, and start from the cheapest trigger (65 nested `.box`). |
| The `primitiveSize` bounds are shadowed and no fixture can reach them | L | M | Both call sites run after a traversal whose depth bound is 64x tighter than `primitiveSize`'s fuel, so the shadow is plausible — but `primitiveSize` calls `whnf`, so a shallow surface formula can have a deep expansion the traversal never measured. The manifest requires an UNREACHABLE reason established by a compiled probe, so Phase 4 probes it rather than arguing it. |
| Ordinal drift silently re-points a non-COVERED row | M | M | `FormulaViews.lean` has three `elab_rules` blocks collapsed into one nameless ordinal bucket, and most newly exposed sites are UNREACHABLE candidates sharing it. The gate validates a recorded template only on COVERED rows today. Phase 7 extends the reader so a non-COVERED row's template is validated too; until then, prefer COVERED with a tagged fixture over UNREACHABLE wherever a trigger is constructible, because a tag is keyed and checked. |
| A fixture for the already-registered-view case mutates the test module's environment | L | M | It needs a successful prior registration, which persists. Register a throwaway view name used by nothing else and place the pair at the end of the fixture module. |
| The `Meta.lean` basename collision becomes real | L | L | `FormalSystem/Tactic/Meta.lean` carries zero sites today. If it ever gains one, the gate's own non-unique-key finding fires loudly, so the failure mode is a red gate rather than silent mis-crediting. Phase 5 records the hazard in the manifest preamble. |
| A template collision blocks untagged credit | M | H (already measured) | `operatorConst#1` and `operatorProbe#1` share one template, so any expectation matching it fullmatches two in-scope sites and Tier-B credit is mechanically impossible for both. Phase 4 mandates a tagged Tier-A fixture for either one marked COVERED. |

## Decisions

- **Extend the single checker rather than fork it.** Every inherited mechanism — the enumerator,
  the site key, `throwErrorAt` support, the template matcher, the anchor resolver, and both credit
  tiers — works unchanged against the second source directory. The only genuinely new concept is
  decoupling the expectation corpus from the import-closure root.
- **Fixtures land untagged first, tags land with the widening.** This is forced, not stylistic: the
  gate fails on a tag naming no enumerated site, so a tagged fixture cannot precede the widening.
  Landing the fixtures untagged in earlier phases keeps every intermediate commit green and shrinks
  the atomic phase to script edits, tag lines, manifest rows and prose.
- **Do not widen the import-closure root to reach the Syntax-tree pins.** The report measured that
  route red: the import-closure directory, the aggregator, and the fixture file are all derived
  from that root by path join, so widening it relocates the closure check to a directory that does
  not exist. A separate expectation-roots tuple is the measured-green route.
- **Keep the manifest's bare-basename first column.** See Non-Goals.
- **No theorem deliverable.** This task adds negative `#guard_msgs` fixtures, a shell/Python gate
  change, and a manifest; nothing here proves a proposition, so the plan declares zero Lean goals
  via the `## Lean Challenge Statements` marker. No sorry, no axiom, and no proof obligation is in
  play, and the zero-debt gate is satisfied trivially.
- **The context-extension recommendation is filed elsewhere, not here.** The report recommends a
  new subsection in the lean extension's plan-authoring gate-collision guidance. That file's
  deployed copy under `.claude/` is a disposable deploy artifact, and its source store resolves to
  a directory on another repository's filesystem (`/home/benjamin/.config/nvim/agent-system/extensions/lean`),
  which this repository does not contain. Per the source-store task-siting rule, that change is
  created as its own task in the repository holding that source directory; this plan records the
  recommendation and does not act on it.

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

The chain is strictly serial by construction, not by omission: Phases 1-4 all edit the same new
fixture module, Phase 5 cannot run before its fixtures exist, and Phases 6 and 7 both operate on
the gate (one invoking it, one editing it) so they cannot share a wave. No phases run in parallel.

---

### Phase 1: Fixture Module and the Five View-Registration Elaborator Fixtures [NOT STARTED]

**Goal**: Create the fixture module that will hold every Tactic-tier negative test, wire it into
the proof-mode aggregator so the import-closure check stays green, and pin the five malformed
`register_lview` diagnostics with untagged `#guard_msgs` fixtures.

**Tasks**:

- [ ] FIRST, before any edit of this task lands: capture the twelve-check aggregator's per-check
      baseline against the starting commit named in this plan's metadata. Run
      `bash scripts/verify-all.sh` and write its full per-check verdict verbatim to
      `specs/1002_proof_mode_views_tier_error_coverage/records/verify-all-baseline.md`, noting the
      commit it was measured at. This is the fixed comparison point Phase 8 reads; see
      `## Testing & Validation` for why it is captured here rather than at plan time. If the run
      blocks on the shared Lean build lock, wait for it under the bounded-waiter discipline
      (`context/patterns/bounded-build-waiter.md`) rather than skipping the capture.
- [ ] Re-read `scripts/check-proof-mode-error-coverage.sh:700-760` and confirm, before writing any
      fixture, that a tag naming no enumerated site is still a FAIL — this is why every fixture in
      Phases 1-4 is authored WITHOUT an `-- @site:` comment.
- [ ] Create `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` with the repository's
      Mathlib-shaped copyright header (`Authors: Benjamin Brast-McKie`) and a module docstring that
      states what the file holds (negative fixtures for the views tier and the position/polarity
      planner), why it sits under the Automation tree rather than the Syntax tree (the coverage
      gate's import-closure and Tier-A tag reader both walk the Automation tree), and that every
      `example` body is expected to FAIL elaboration — that failure and its exact message are the
      assertion.
- [ ] Import `FormalSystem.Automation.ProofMode` so the views-tier commands are in scope.
- [ ] Write five `#guard_msgs`-pinned negative cases driven through `register_lview <view>
      <equation>` with a deliberately malformed equation declaration, one per shape: not an
      equality; an equality at a non-constant type; an equality at a type other than the two
      supported formula types; a proof premise in the telescope; a second registration of an
      already-registered view/type pair. The five messages are thrown from the first `elab_rules`
      block of `FormalSystem/Tactic/FormulaViews.lean` (confirmed at authoring time at lines
      119, 121, 123, 126 and 130, the last interpolating the formula type) — read each one off the
      live source before pinning it, never transcribe it from this plan.
- [ ] Place the already-registered case LAST in the file and give its successful prior registration
      a throwaway view name used by nothing else, so the environment mutation it needs cannot
      perturb a later declaration.
- [ ] Re-read `Tests/BimodalTest/Automation/ProofModeTest.lean` immediately before editing it (a
      concurrent sibling declares it in its own file scope this cycle) and add exactly one line,
      `import BimodalTest.Automation.ProofMode.ViewsErrorTest`, in the existing alphabetical
      position. Change nothing else in that file.
- [ ] Build: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`.
- [ ] Regenerate the coupled count surface: `bash scripts/typst-sync-check.sh --fix`, then confirm
      `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- [ ] Stage an explicit three-file list and commit. Never a directory or glob pathspec.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: five distinct malformed-equation shapes reach the five distinct elaborator
diagnostics one each (the first five ordinals of the nameless `elab_rules` bucket in
`FormulaViews.lean`), and no two fixtures produce the same message. Confirm at implementation time
by checking that all five `#guard_msgs` blocks pass with five different pinned strings; if two
shapes collapse onto one message, record which and carry the surplus site into Phase 4's
probe-decided set rather than inventing a shape.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
is the complete covering check for the fixtures (a `#guard_msgs` block IS its own assertion and
elaborates only in this module), and the single cross-cutting surface the edit moves — the
`tests-file-count`/`tests-line-count` fields — is covered by `bash scripts/typst-sync-check.sh --counts-only`,
the same check the blocking pre-commit hook runs.

**Files to modify**:

- `specs/1002_proof_mode_views_tier_error_coverage/records/verify-all-baseline.md` - new file; the twelve-check aggregator's per-check verdict at the starting commit, captured before any edit lands
- `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` - new file; header, module docstring, five untagged negative fixtures
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - exists (verified at authoring time); add one import line. If the file is absent when this phase runs, STOP and report it rather than creating it — its absence would mean a sibling moved the aggregator and this phase's premise is gone
- `typst/generated/status.typ` - regenerated; `tests-file-count` and `tests-line-count` move because a `.lean` file is added

**Verification**:

- The scoped build is green and all five `#guard_msgs` blocks pass.
- Each pinned string matches the live source message character for character — read it off
  `FormalSystem/Tactic/FormulaViews.lean`, do not transcribe it from this plan.
- `bash scripts/check-proof-mode-error-coverage.sh` still reports `RESULT: PASS` with
  `uncovered: 0` and an unchanged in-scope total (baseline 147 at the starting commit; a different
  total means a sibling moved the Automation corpus, which is not a regression in this phase).
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
- `git status --short` shows only this phase's three files modified before staging.

---

### Phase 2: Position-Planner Path Fixtures [NOT STARTED]

**Goal**: Pin the two `selectOccurrence` diagnostics — the unavailable-path-component message and
the no-registered-positions message — with untagged `#guard_msgs` fixtures driven through real user
syntax.

**Tasks**:

- [ ] Re-read `FormalSystem/Automation/ProofMode/Rewriting.lean` around the `(path := [ident,*])`
      clause and its `selectOccurrence` call site, and confirm that clause is still live user
      syntax before building a fixture on it.
- [ ] Add a fixture that supplies a bogus path component to a formula that does have registered
      positions, pinning `path component {name} is unavailable; available components: {...}` —
      read the live interpolation off `FormalSystem/Tactic/FormulaPositions.lean`.
- [ ] Add a fixture that supplies a path component at a leaf (an atom position, where the position
      children list is empty), pinning `cannot follow path component {name}; no registered
      positions at {current}`.
- [ ] Confirm the two fixtures produce two DIFFERENT messages; if the leaf case is shadowed by the
      unavailable-component case on every reachable path, stop constructing it and carry
      `selectOccurrence#1` into Phase 4's probe-decided set with the shadowing transcript.
- [ ] Build, regenerate `status.typ`, stage an explicit file list, commit.

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: both `selectOccurrence` ordinals are reachable from the `(path := ...)` user
clause, differing only in the target formula. Confirm by observing two distinct pinned messages;
record a shadowing finding and reclassify rather than forcing a second fixture if they collapse.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ViewsErrorTest`
covers the whole edit (the fixtures elaborate only in this one module and change no signature), and
`bash scripts/typst-sync-check.sh --counts-only` covers the one derived surface the added lines
move.

**Files to modify**:

- `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` - add two untagged position-path fixtures
- `typst/generated/status.typ` - regenerated; `tests-line-count` moves

**Verification**:

- Scoped build green; both new `#guard_msgs` blocks pass with two distinct messages.
- Each pinned message read off `FormalSystem/Tactic/FormulaPositions.lean`, not from this plan.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, `uncovered: 0`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 3: Traversal-Bound Fixtures [NOT STARTED]

**Goal**: Pin the two `visitOccurrences` bound-exhaustion diagnostics, using generated rather than
hand-written formulas.

**Tasks**:

- [ ] Re-read the traversal's node and depth bounds and their only caller in
      `FormalSystem/Automation/ProofMode/Simplification.lean`, and re-confirm from the `lsimp`
      budget syntax that the node and depth bounds have no user spelling — only step, attempt and
      scope limits do. If a user-settable spelling for either bound now exists, use it and note the
      cheaper route rather than generating a large formula.
- [ ] Add a recursive term abbreviation (or a macro) in the fixture module that builds a nested
      formula to a given depth, and a second that builds a balanced conjunction of a given depth,
      so neither fixture is a hand-written literal.
- [ ] Pin the depth-bound message first (the cheaper trigger: nesting one step past the depth
      bound), then the node-bound message (a balanced conjunction whose node count passes the node
      bound while its depth stays inside the depth bound).
- [ ] Measure the elaboration cost of each new fixture. If either makes the module's build
      materially slower, record the figure and reduce the formula to the smallest size that still
      trips the bound.
- [ ] Build, regenerate `status.typ`, stage an explicit file list, commit.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: the depth bound is reachable by nesting one modal constructor past it, and
the node bound by a balanced conjunction of roughly twice the node bound at a depth inside the
depth bound. Both figures are the report's, read from `FormalSystem/Tactic/FormulaPositions.lean`
and `Simplification.lean`; confirm the live bound values at implementation time before sizing
either formula, and record the sizes actually used.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ViewsErrorTest`
covers the edit entirely — the generated-formula abbreviations are private to this module and the
two `#guard_msgs` blocks are their own assertions — with
`bash scripts/typst-sync-check.sh --counts-only` covering the derived count surface.

**Files to modify**:

- `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` - add the formula-generating abbreviations and two untagged traversal-bound fixtures
- `typst/generated/status.typ` - regenerated; `tests-line-count` moves

**Verification**:

- Scoped build green; both new `#guard_msgs` blocks pass.
- The recorded elaboration time for the module is noted, so a later slowdown is attributable.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, `uncovered: 0`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 4: Compiled Probes and Dispositions for the Judgement-Dependent Sites [NOT STARTED]

**Goal**: Settle, by compiled probe rather than by reading the source, the disposition of the six
sites whose reachability is genuinely open, and write the fixture or the probe-established reason
each one earns.

**Tasks**:

- [ ] Probe the size-calculation shadowing hypothesis. Both size-calculation call sites run after
      the traversal, whose depth bound is far tighter than the size calculation's fuel, so the
      traversal's depth diagnostic may always fire first — but the size calculation reduces to weak
      head normal form, so a shallow surface formula can have a deep expansion the traversal never
      measured. Construct both experiments (shallow-surface/deep-expansion and plain deep), record
      which message actually surfaces in each, and decide the two size-calculation ordinals from
      that transcript.
- [ ] Probe the view-occurrence-list site. Its match is over a syntax category with exactly one
      production, so anything else should be a parse error that never reaches the elaborator.
      Confirm by compiling a malformed occurrence list and recording that a parse error surfaces
      instead of the elaborator message.
- [ ] Probe the operator-arity site, whose own docstring records that a mismatch signals a caller
      bug rather than a genuinely absent operator. Establish by probe whether any surface syntax
      can choose the arity; record the transcript either way.
- [ ] Construct a fixture for the operator-not-available-at-type diagnostic. Note that this message
      is shared by two sites in the same module and is the only intra-module template collision, so
      untagged credit is mechanically impossible for both: whichever of the two is marked COVERED
      requires a tagged Tier-A fixture, added in Phase 5.
- [ ] Write every untagged fixture the probes justify into the fixture module.
- [ ] Write `specs/1002_proof_mode_views_tier_error_coverage/records/tactic-site-dispositions.md`:
      one entry per probed site with the probe command, its output, and the disposition the output
      establishes — plus, for every site dispositioned in Phases 1-3, the one-line credit route
      (Tier A tagged fixture, or Tier B with the anchor file).
- [ ] Build, regenerate `status.typ`, stage an explicit file list, commit.

**Timing**: 1.75 hours

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: six sites are judgement-dependent (two size-calculation ordinals, the
view-occurrence-list site, the operator-arity site, and the two colliding
operator-not-available-at-type sites), of which the report expects most to resolve UNREACHABLE.
That split is the report's expectation, not a measurement: confirm each one against its own probe
transcript, and record the actual COVERED/UNREACHABLE split rather than this prediction. The
dispositions record is the carrier for any correction.

**Tier Justification**: the probes are compiled experiments whose own output is the evidence, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ViewsErrorTest`
covers every fixture the probes justify; `bash scripts/typst-sync-check.sh --counts-only` covers
the derived count surface, and the dispositions record under `specs/**` has no compile surface at
all.

**Files to modify**:

- `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` - add whichever untagged fixtures the probes justify
- `specs/1002_proof_mode_views_tier_error_coverage/records/tactic-site-dispositions.md` - new file; per-site probe transcript, disposition, and credit route
- `typst/generated/status.typ` - regenerated; `tests-line-count` moves if any fixture is added

**Verification**:

- Every probe's command and output is recorded verbatim in the dispositions record; no disposition
  rests on a reading of the source alone, which is what the manifest's admission bar requires.
- Scoped build green; every added `#guard_msgs` block passes.
- The dispositions record accounts for all 19 newly in-scope sites with no gaps.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, `uncovered: 0`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 5: Land the Scope Widening — Script, Tags and Manifest Rows in One Commit [NOT STARTED]

**Goal**: Widen the gate's corpus to both source directories, decouple the expectation corpus from
the import-closure root, tag every fixture written in Phases 1-4, and add one reviewed manifest row
per newly in-scope site — all in one commit, because no half of it is green alone.

**Tasks**:

- [ ] Re-read the four scope constants and all three consumers of the site directory (the
      enumerator, the bare-declaration-name anchor walk, and the `--list-sites` banner) before
      editing. A tuple-valued constant must reach all three or the anchor walk raises on a tuple.
- [ ] Generalize the single site directory to a two-element tuple naming both
      `FormalSystem/Automation/ProofMode` and `FormalSystem/Tactic`, and update all three consumers.
- [ ] Drop `"FormalSystem/Tactic"` from `EXCLUDED_DIRS`, leaving
      `"FormalSystem/Automation/Tactics"` in place. Doing only one of these two edits yields a gate
      that measures zero Tactic sites and reports PASS, so verify the pair by the site COUNT
      moving, never by the exit code.
- [ ] Add a new expectation-roots tuple naming both `Tests/BimodalTest/Automation` and
      `Tests/BimodalTest/Syntax`, consumed by the expectation-corpus walk only. Leave the test
      root, the proof-mode test directory, the aggregator and the fixture-file constant pinned to
      the Automation tree — widening the test root itself was measured red, because the
      import-closure directory is derived from it by path join.
- [ ] Update the checker's own header prose so its scope sentence and its standing-obligation
      sentence name both source directories rather than one.
- [ ] Add one `-- @site:` tag line immediately above each fixture written in Phases 1-4, naming
      that fixture's site key.
- [ ] Add one manifest row per newly in-scope site, in the six-field row grammar, using the
      dispositions record from Phase 4 as the source of each disposition and anchor. Mark the two
      `applyView` sites whose messages are already pinned in the Boolean acceptance file COVERED
      against that file (untagged Tier-B credit, measured injective by the report), and the two
      sites already pinned in the Syntax-tree views test COVERED against that file — their credit
      becomes visible only once the expectation-roots change lands, which is why both land here.
- [ ] Update the manifest preamble: the scope sentence to name both directories, and a short note
      recording the basename-collision hazard (a future diagnostic site in the same-named file of
      the other directory would collide, and the gate's own non-unique-key finding is what catches
      it).
- [ ] Run `bash scripts/check-proof-mode-error-coverage.sh --list-sites` and confirm the Tactic
      modules contribute 19 sites across the three files; then run the gate itself.
- [ ] Regenerate `status.typ` (the tag lines move `tests-line-count`), stage an explicit file list,
      and commit once.

**Timing**: 1.75 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: 19 rows are added and the gate's total rises to 166 sites with `uncovered: 0`
— the report's measured figure on a patched copy, which this plan carries rather than re-deriving
(re-deriving it would require making the very edit this phase lands). Confirm at implementation
time from the gate's own banner. The 19 is the load-bearing half and is independently checkable
from `--list-sites`; the 166 total additionally depends on the sibling Automation corpus holding at
147, which a concurrent sibling may legitimately move.

**Tier Justification**: `bash scripts/check-proof-mode-error-coverage.sh` and its `--list-sites`
mode together are the complete covering check for the script and manifest edits — the gate's own
output enumerates every site, every row, every anchor and every credit decision the change can
affect, so a collateral regression surfaces as one of its own findings — with
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ViewsErrorTest`
covering the tag-comment edits and `bash scripts/typst-sync-check.sh --counts-only` covering the
derived count surface.

**Files to modify**:

- `scripts/check-proof-mode-error-coverage.sh` - exists (verified at authoring time); generalize the site directory across its three consumers, lift the Tactic exclusion, add the expectation-roots tuple, update the header scope prose. If absent when this phase runs, STOP and report it — the whole task is an extension of this file
- `scripts/proof-mode-error-coverage-manifest.txt` - exists (verified at authoring time); add one row per newly in-scope site and update the preamble scope sentence plus the basename-collision note. If absent when this phase runs, STOP and report it rather than authoring a fresh manifest
- `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` - add one `-- @site:` tag line above each fixture
- `typst/generated/status.typ` - regenerated; `tests-line-count` moves with the tag lines

**Verification**:

- `bash scripts/check-proof-mode-error-coverage.sh --list-sites` shows the three Tactic modules
  contributing 19 sites, and the enumeration names both source directories.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS` with `uncovered: 0`, no
  finding naming any pre-existing Automation row, and no orphan-tag finding.
- The gate's in-scope total exceeds its starting-commit baseline of 147 by exactly 19. A larger
  excess means a sibling added Automation sites, which is that sibling's row to add, not a failure
  here — state which, with the sibling's commit, if it happens.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ViewsErrorTest`
  is green; no tag line perturbed a fixture's pinned message.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
- Exactly one commit covers this phase's four files; no intermediate state is committed.

---

### Phase 6: Negative Control — the Widened Gate Turns Red on an Uncovered Site [NOT STARTED]

**Goal**: Demonstrate, not assert, that the widened gate fails on a deliberately added uncovered
diagnostic site in a Tactic module, and leave the tree exactly as it was.

**Tasks**:

- [ ] Copy the chosen Tactic module's current contents to the session scratchpad first, so the
      probe can be undone by writing the saved contents back. Do NOT plan to undo it with a git
      discard: a destructive git operation on a dirty tree is blocked, and this phase's whole point
      is to make the tree dirty on purpose.
- [ ] Add one `throwError` with a distinctive literal message inside a named declaration in
      `FormalSystem/Tactic/FormulaPositions.lean`.
- [ ] Run `bash scripts/check-proof-mode-error-coverage.sh` and capture its output. Confirm it
      exits non-zero and reports the new site as an unreviewed diagnostic site, naming the site key
      (file basename, enclosing declaration, ordinal).
- [ ] Note, in the record, whether the insertion also re-pointed any ordinal in the same
      declaration — this is the drift hazard Phase 7 closes, and the control is the cheapest place
      to observe it.
- [ ] Restore the module by writing the saved contents back, then confirm `git status --short`
      shows that file unmodified and `bash scripts/check-proof-mode-error-coverage.sh` is back to
      `RESULT: PASS` with `uncovered: 0`.
- [ ] Write `specs/1002_proof_mode_views_tier_error_coverage/records/negative-control.md` with the
      inserted line, the gate's verbatim failing output, the restoration evidence, and the
      post-restore PASS banner. Stage and commit only that record.

**Timing**: 0.75 hours

**Depends on**: 5

**Verification Tier**: local

**Scope Hypothesis**: one inserted `throwError` produces exactly one new finding. If it produces
more than one (an ordinal shift re-pointing sibling rows in the same declaration), that is itself
the result worth recording — report the full finding set rather than trimming it to match this
prediction.

**Tier Justification**: the control's entire assertion is `bash scripts/check-proof-mode-error-coverage.sh`'s
own exit status and finding text before and after the insertion, and the only committed file is a
record under `specs/**` with no compile surface; the probe edit to the Lean module is reverted
within the phase and never committed, so no build surface outlives it.

**Files to modify**:

- `specs/1002_proof_mode_views_tier_error_coverage/records/negative-control.md` - new file; the control's insertion, failing output, restoration evidence and post-restore PASS banner
- `FormalSystem/Tactic/FormulaPositions.lean` - exists (verified at authoring time); temporarily receives one deliberately uncovered `throwError`, restored from a scratchpad copy within this same phase and NEVER committed. If absent when this phase runs, STOP and report it

**Verification**:

- The gate exits non-zero with the insertion present and names the new site key in its finding.
- After restoration, `git status --short` lists no modification to `FormalSystem/Tactic/FormulaPositions.lean`.
- `bash scripts/check-proof-mode-error-coverage.sh` is back to `RESULT: PASS`, `uncovered: 0`, at
  the same total Phase 5 established.
- The committed diff contains the record file only.

---

### Phase 7: Validate a Recorded Template on Non-COVERED Rows [NOT STARTED]

**Goal**: Close the ordinal-drift gap the widening concentrates, by letting a non-COVERED row carry
its site's message template and validating it the way a COVERED row's is already validated.

**Tasks**:

- [ ] Re-read the manifest row reader's field-count check and the template-validation block, and
      confirm the six-field count is pinned in exactly one place before editing. The report
      measured that a seven-field row is rejected today with `expected 6 |-separated fields, found 7`.
- [ ] Extend the reader to accept an OPTIONAL seventh field on a non-COVERED row, holding that
      site's whitespace-normalized message template, while every existing six-field row continues
      to parse unchanged.
- [ ] Extend template validation so a non-COVERED row carrying the optional field is checked
      against the live source message exactly as a COVERED row's recorded template is.
- [ ] Populate the optional field on every non-COVERED row this task added. Do not retrofit the
      pre-existing Automation rows — that is a separate, larger change and is out of scope here.
- [ ] Update the manifest preamble's row-grammar section to document the optional seventh field and
      what it buys (ordinal drift on a non-COVERED row becomes a finding instead of silence).
- [ ] Prove detection: corrupt one new non-COVERED row's recorded template, confirm the gate FAILS
      naming that row, restore the row, and confirm PASS. Record the two outputs in the dispositions
      record.
- [ ] Stage an explicit file list and commit.

**Timing**: 1.5 hours

**Depends on**: 6

**Verification Tier**: local

**Scope Hypothesis**: the six-field grammar is pinned in exactly one place in the reader, so the
optional seventh field is one reader change rather than several. Confirm by grepping the script for
its field-count logic before editing; if the count is pinned in more than one place, enumerate
every site and state the revised count.

**Tier Justification**: `bash scripts/check-proof-mode-error-coverage.sh` is the complete covering
check — the reader change's entire blast radius is the gate's own parse of its own manifest, and
the deliberate-corruption probe in this phase's task list is what shows the new validation actually
fires rather than passing vacuously; nothing outside the script and its manifest is touched, and no
`.lean` file is staged, so no derived count surface moves.

**Files to modify**:

- `scripts/check-proof-mode-error-coverage.sh` - exists (verified at authoring time); accept an optional seventh template field on a non-COVERED row and validate it. If absent when this phase runs, STOP and report it
- `scripts/proof-mode-error-coverage-manifest.txt` - exists (verified at authoring time); populate the optional field on this task's own non-COVERED rows and document the field in the row-grammar preamble. If absent when this phase runs, STOP and report it
- `specs/1002_proof_mode_views_tier_error_coverage/records/tactic-site-dispositions.md` - exists once Phase 4 has run; append the corruption probe's failing and restored outputs. If Phase 4 did not create it, create it here with those outputs rather than skipping the record

**Verification**:

- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, `uncovered: 0`, at the
  same total Phase 5 established — so all 147 pre-existing six-field rows still parse.
- With one new non-COVERED row's template deliberately corrupted, the gate exits non-zero and names
  that row; restored, it returns to PASS. Both outputs are recorded.
- No pre-existing Automation row is edited; the committed diff touches only rows this task added
  plus the preamble's row-grammar section.

---

### Phase 8: Full Verification and Count Report [NOT STARTED]

**Goal**: Run the repository's complete gate set against the finished state, confirm every result
against the baselines this plan recorded at the starting commit, and report the site count the
task's done-when clause requires.

**Tasks**:

- [ ] Run `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` (full project),
      then `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- test`.
- [ ] Run `bash scripts/verify-all.sh` and read its verdict PER CHECK against
      `specs/1002_proof_mode_views_tier_error_coverage/records/verify-all-baseline.md` (captured in
      Phase 1 at the starting commit), not by its single exit code.
- [ ] Run `bash scripts/check-proof-mode-error-coverage.sh` and `--list-sites`, and record the
      final counts: total in-scope sites, COVERED, UNREACHABLE, DYNAMIC, uncovered, and the Tactic
      contribution broken down per module.
- [ ] Write `specs/1002_proof_mode_views_tier_error_coverage/records/coverage-count-report.md`: the
      final counts, the per-module Tactic breakdown, the COVERED/UNREACHABLE split with each
      non-COVERED row's probe-established reason named, and a one-line statement of what the gate
      now asserts that it did not before.
- [ ] Confirm every done-when clause explicitly: every in-scope site covered by a message-asserting
      negative test or carrying a reasoned non-COVERED row; the count reported; the gate shown to
      fail on a deliberately added uncovered site (cite the Phase 6 record).
- [ ] Record, in this phase's verification notes, that under `/orchestrate` the complete gate set is
      deferred to the orchestration close rather than independently re-run here, naming the scoped
      touched-path discharge that was run instead.
- [ ] Stage an explicit file list and commit.

**Timing**: 1 hour

**Depends on**: 7

**Verification Tier**: full

**Scope Hypothesis**: the final total is the starting-commit baseline of 147 plus 19, i.e. 166
sites with `uncovered: 0` — a figure carried from the research report's probe on a patched copy,
not re-derived at plan time. Confirm from the gate's own banner and record the actual figure; a
larger total is legitimate if a concurrent sibling added Automation sites, and the count report
names that sibling's commit rather than quietly adopting the new number.

**Files to modify**:

- `specs/1002_proof_mode_views_tier_error_coverage/records/coverage-count-report.md` - new file; the final counts, the per-module breakdown, the disposition split and the done-when confirmation

**Verification**:

- `lake build` (full project) and `lake test` are both green.
- `bash scripts/verify-all.sh` read per check against Phase 1's captured baseline record: every
  check that was PASS at the starting commit is PASS now, and every check that carried a
  pre-existing finding is unchanged at that baseline. A check that moves in either direction is
  named explicitly with its output; the script's single exit code is never the verdict.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS` with `uncovered: 0` and
  a total exceeding the starting-commit baseline of 147 by 19 (plus any site a concurrent sibling
  legitimately added, named if present).
- Under `/orchestrate`: the scoped touched-path discharge is recorded, and the complete gate set is
  explicitly deferred to the orchestration close rather than claimed as independently run here. A
  standalone, non-orchestrated run instead discharges the complete set directly in this phase.
- The count report accounts for all 19 newly in-scope sites with no gaps and names a
  probe-established reason for every non-COVERED one.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This task has no theorem deliverable. Every Lean artifact it lands is a negative `#guard_msgs`
fixture whose assertion is that elaboration FAILS with a specific message; no declaration here
proves a proposition, so there is no signature to pin. See `## Decisions` for the rationale.

## Testing & Validation

**Baselines measured at plan time against starting commit `e120d4841f2acdb0fedce429213072fb16ac286c`.**
These are the comparison points Phase 8 reads per check; an absolute criterion is used only where
the baseline is green.

| Gate | Baseline at the starting commit | Phase 8 criterion |
|------|---------------------------------|-------------------|
| `bash scripts/check-proof-mode-error-coverage.sh` | GREEN — `RESULT: PASS (147 sites: 93 COVERED, 53 UNREACHABLE, 1 DYNAMIC)`, `uncovered: 0` | absolute: `PASS`, `uncovered: 0`, total = 147 + 19 (+ any sibling-added Automation site, named) |
| `bash scripts/typst-sync-check.sh --counts-only` | GREEN — `MISMATCH_COUNT=0` | absolute: exits 0, `MISMATCH_COUNT=0` |
| `bash scripts/verify-all.sh` | NOT GREEN, and NOT fully measured at plan time — see the note below | per-check against the baseline Phase 1 captures: every PASS still PASS; every pre-existing finding unchanged |

**The twelve-check aggregator's per-check baseline was not captured inside this plan dispatch, and
this plan does not pretend otherwise.** A run was started against the starting commit above and
blocked on the shared Lean build lock held by a concurrent sibling dispatch in the same cycle; it
had not reached a verdict when planning closed (recorded in this task's issue log). Two
pre-existing findings are known from a tracked in-repo record rather than from that run and are
named here so a NEW failure cannot be dismissed as one of them: the module-invariants C16 group
reports one `unusedArguments` finding at
`FormalSystem/Metalogic/Decidability/RaySummary/LadderChain.lean`, last touched by an unrelated
commit; and `scripts/check-paper-definitions.sh` exits 1 on manuscript drift in a repository this
one does not contain. Neither is this task's to fix.

Because an unmeasured baseline must not become a baseline the implementer discovers and
rationalizes mid-phase, **Phase 1's first task captures it** — one `bash scripts/verify-all.sh`
run against the starting commit named above, BEFORE any edit of this task lands, written verbatim
to `specs/1002_proof_mode_views_tier_error_coverage/records/verify-all-baseline.md`. That file is
the fixed comparison point Phase 8 reads per check. If the capture run itself blocks on the build
lock, wait for it under the bounded-waiter discipline rather than skipping it; a skipped capture
makes Phase 8's per-check criterion unmeetable, so report it as a blocker instead of proceeding
without it.

Beyond the gate comparison, Phase 8 confirms:

- [ ] Full-project `lake build` green and `lake test` green.
- [ ] Every one of the 19 newly in-scope sites has exactly one manifest row.
- [ ] Every COVERED row earns its credit: a tagged fixture whose pinned message fullmatches the
      site's template, or a named anchor file holding a message-injective expectation.
- [ ] Every non-COVERED row's reason is established by a compiled probe recorded in the
      dispositions record, never by a reading of the source.
- [ ] No orphan-tag finding: every `-- @site:` tag in the expectation corpus names an enumerated
      site.
- [ ] The gate fails on a deliberately added uncovered site (Phase 6's record).
- [ ] A corrupted template on a non-COVERED row is detected (Phase 7's probe).

## Artifacts & Outputs

- `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` — the Tactic-tier negative fixture
  module, tagged to its sites.
- `Tests/BimodalTest/Automation/ProofModeTest.lean` — one added import line.
- `scripts/check-proof-mode-error-coverage.sh` — two-directory corpus, decoupled expectation roots,
  optional template validation on non-COVERED rows.
- `scripts/proof-mode-error-coverage-manifest.txt` — one reviewed row per newly in-scope site, plus
  updated scope, row-grammar and hazard prose.
- `typst/generated/status.typ` — regenerated count fields.
- `specs/1002_proof_mode_views_tier_error_coverage/records/verify-all-baseline.md` — the
  twelve-check aggregator's per-check verdict at the starting commit.
- `specs/1002_proof_mode_views_tier_error_coverage/records/tactic-site-dispositions.md` — per-site
  probe transcripts, dispositions and credit routes.
- `specs/1002_proof_mode_views_tier_error_coverage/records/negative-control.md` — the
  uncovered-site control.
- `specs/1002_proof_mode_views_tier_error_coverage/records/coverage-count-report.md` — the final
  count report.

## Rollback/Contingency

Each phase commits independently except Phase 5, which is one atomic commit by declaration, so the
cheapest rollback is a forward revert of the phases that landed, in reverse order.

- **Phases 1-4 (fixtures only)**: the fixture module and its aggregator import are additive. Reverting
  means deleting the module, removing the one import line, and regenerating `status.typ`. The gate
  is unaffected either way, because the Tactic corpus is not yet in scope.
- **Phase 5 (the widening)**: the one place a partial state is dangerous. Reverting the script edits
  without the manifest rows (or the reverse) leaves the gate red, so the revert is the same atomic
  unit as the landing: script, tags, rows and prose together.
- **Phases 6-7**: Phase 6 commits only a record and reverts its own probe inside the phase, so there
  is nothing to roll back. Phase 7's reader change is additive — reverting it leaves every
  six-field row parsing exactly as before.
- **If the working tree must be discarded rather than reverted forward**, take the snapshot first:
  see `context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
  out-of-scope override flag. Do not emit a bare reverting snapshot as a routine precaution; an
  ordinary defensive checkpoint before risky work uses the non-reverting mode instead.
- **Concurrency caveat on any rollback**: a concurrent sibling shares this cycle's working tree and
  one of its declared files. Never discard the whole tree to undo this task's work — restore this
  task's own files explicitly, and if a foreign commit or foreign uncommitted modification is
  observed, STOP and report it after checking `git log` to confirm the work is not this task's own.
