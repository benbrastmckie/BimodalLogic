# Implementation Plan: Task #964

- **Task**: 964 - Proof mode: compact goal display
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None hard. Sequenced after the usability-stream predecessor and, through it,
  after the Perpetuity adequacy gate that supplies the real scripts.
- **Research Inputs**: specs/964_proof_mode_goal_display/reports/01_compact-goal-display.md
- **Artifacts**: plans/01_compact-goal-display.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

Land a compact proof-mode goal view as a new module `FormalSystem/Automation/ProofMode/Display.lean`,
exposed as the opt-in tactic `lstate` (with a `lstate full` verbosity arm), pinned by `#guard_msgs`
fixtures in a new `Tests/BimodalTest/Automation/ProofMode/DisplayTest.lean`, and documented in the
derivation proof-mode guide. The view elides a hypothesis's object context only when it is defeq to
the goal's, and marks a differing context with a bounded obstruction count `(+N)` — the number of
distinct formulas that would have to be weakened in — with the full source context one word away
behind `lstate full`. Done when the module, the fixtures and the guide page are in place, the
existing acceptance tests still pass unchanged, and the four mechanical gates this deliverable
touches are at or better than their plan-recorded baselines.

### Research Integration

The research report's measurements decide the design, not just inform it:

- The record's elision rule implemented **literally** renders 417 characters against Lean's own
  404 on the deepest real gate-one goal state (`BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean:231`),
  i.e. 3% *larger*, because every hypothesis in those scripts concludes the head of its own object
  context — printing the formula and then the context prints the formula twice. The `(+N)` marker
  variant renders 201 characters at widest line 30. This plan implements the marker variant.
- A delaborator is rejected on two grounds: the elision criterion is relative to *the goal's*
  context, which an app delaborator on `DerivationTree` cannot see; and a delaborator changes
  rendering in every message and generated document, against "the existing acceptance tests must
  keep passing unchanged".
- A `register_option` for the verbosity switch aborts the compiler in the declaring module
  (`cannot evaluate [init] declaration ... in the same module`); the switch is carried in the
  tactic's own syntax instead.
- `linter.unusedTactic` reports `'lstate' tactic does nothing` and reddens the `--wfail` build;
  `#allow_unused_tactic!` under a declaration-scoped `set_option linter.hashCommand false in`
  suppresses it persistently and needs no new import. Both measured, with a negative control.
- The prototype's catch-and-substitute handling of an unenumerable context printed a measured
  falsehood (`(+0)` for a hypothesis that is in fact unusable); this plan implements the revised
  behaviour — fall through to the `full` rendering on an unenumerable context — and pins it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no ROADMAP.md was loaded.
The task's own milestone anchor is `records/proof-mode.md` § "M6c: Goal display", whose Done-when
clause ("a goal view elides a hypothesis's object context only when it equals the goal's context,
keeps a differing context visibly marked, and is documented in the guide") is re-read at plan time
and matches this plan's scope exactly.

## Goals & Non-Goals

**Goals**:

- A new proof-mode display module under `FormalSystem/Automation/ProofMode/`, exposing an opt-in
  state-printing tactic with a two-arm verbosity syntax, wired into the proof-mode aggregator.
- Compact rendering that elides a hypothesis's object context exactly when it is defeq to the
  goal's, and marks a differing context with the count of distinct formulas obstructing weakening.
- Honest degradation on a context the metaprogram cannot enumerate: print the source context
  verbatim rather than a count that would assert a falsehood.
- Six `#guard_msgs` fixtures in a new test module, imported by the proof-mode test aggregator so
  the diagnostic-coverage gate's import-closure assertion holds.
- A guide page carrying the worked renderings, linked from the derivation proof-mode guide's
  `## Pages` list, plus a short display subsection beside the sentence that already states the
  fact the marker makes visible.
- Every coupled generated surface this work moves reconciled, and every gate at or better than
  its plan-recorded baseline.

**Non-Goals**:

- A symbolic formula renderer. It is the single largest remaining win (249 against 404 characters
  with the context still printed in full, and it composes with the marker) but it must cover every
  operator in both object languages, handle open terms and metavariables, and carry its own
  fixtures. It is filed as its own usability-stream record, not folded in here.
- A delaborator, a `ProofWidgets` goal view, or any change to how `DerivationTree` prints outside
  this tactic.
- Any change to an existing acceptance fixture's expected message.
- Grouping hypotheses by shared context class — measured at 620 characters, worse than the
  baseline, because the seven foreign hypotheses in the real scripts sit at seven distinct
  contexts.
- Clearing the two pre-existing `check-module-invariants.sh` failures (C5's four unresolved
  markdown module paths, C16's `BimodalLib.Diagnostics.Emit` `docBlame` finding) or the eleven
  pre-existing `readme-lint.sh` stale dates outside this task's own touched files.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The view is judged "not compact" because the literal elision rule was implemented | H | L | Implement the `(+N)` marker variant; Phase 2's verification carries the character/width figure as a measured criterion, not an impression |
| `linter.unusedTactic` reddens the `--wfail` build on a tactic that changes no goal | H | H | `#allow_unused_tactic!` under a declaration-scoped `set_option linter.hashCommand false in` with a C29 reason comment naming the linter (measured green, with a negative control) |
| A file-level `set_option linter.unusedTactic false` is reached for as the fallback | M | M | C30 admits only the declaration-scoped `... in` form under `FormalSystem/`, `Tests/` and `scripts/`, with a zero baseline; the prototype's own file-level form must NOT be promoted verbatim |
| `(+0)` printed for an unenumerable context, asserting a falsehood | H | M | On an unenumerable context fall through to the `full` rendering; Phase 2 pins that case |
| The `tacticDocs` / `docBlame` env linters fire on an undocumented `syntax` or `def` | M | H | C16's FormalSystem batch (which includes both) is PASS at the starting commit; every declaration in the new module carries a docstring, the `syntax` declaration included |
| TM⁺ goals render wrongly or crash | M | M | `judgment?` handles both `DerivationTree` and `PlusDerivationTree` and the prototype filters on `source.language == judgment.language`, but this is the one recommended behaviour in the research record with **no** compiled evidence; Phase 2 adds a TM⁺ fixture and Phase 2's Scope Hypothesis names it as the confirmation point |
| `#guard_msgs` pins prove brittle under name padding | L | M | Decision below: keep the padding, keep each fixture small and self-contained so no unrelated edit can reflow a pinned row |
| The pre-commit hook refuses a `.lean`-touching commit because `typst/generated/status.typ` drifted | H | H | Both `.lean`-touching phases regenerate `status.typ` in-phase via `scripts/typst-sync-check.sh --fix` and carry it in their own file lists; it is never deferred |
| `FormalSystem.lean` not regenerated after adding a file (C33) | M | H | `lake exe mk_all --lib FormalSystem` is a named Phase 1 step with the root in Phase 1's file list |
| A new upward import edge reddens `check-metalogic-cycles.sh` Assertion B (which asserts equality, so it fails on surplus) | M | L | The new module imports only `FormalSystem.Automation.ProofMode.Meta`, a same-layer module; the gate is green at the starting commit and is re-run in Phase 4. If an edge does appear, extend `_SRC`/`ALLOWLIST` in the same phase and carry `scripts/check-metalogic-cycles.sh` in that phase's file scope |
| A new `throwError` adds an uncovered diagnostic site | M | L | The module raises nothing of its own, refusing a non-judgment goal through `Meta.lean`'s already-COVERED `requireJudgment`; if a raise becomes unavoidable it owes a reviewed manifest row plus a `-- @site:`-tagged fixture in `ErrorTest.lean`, and that is a Phase 2 scope change to be recorded, not absorbed silently |

## Decisions

- **The deliverable is a goal-view renderer behind an opt-in tactic, not a delaborator.** Grounds:
  capability (the elision criterion needs the goal's context, which a `DerivationTree` app
  delaborator never sees, and `MessageData.ofGoal` renders lazily so threaded ambient state is not
  reliably live at render time) and blast radius (a delaborator changes every message and every
  generated document, against the record's unchanged-acceptance-tests constraint).
- **The record's "elide when equal, mark when differing" is implemented with a bounded marker.**
  The stated rule is satisfied exactly — the context is elided only on equality, a differing
  context is visibly marked — and the mark is an obstruction count rather than the context itself,
  because printing the context is measurably what defeats the aim. `lstate full` keeps the source
  context one word away, so nothing is removed from the user's reach.
- **Obstruction is counted over distinct formulas**, matching `List.Subset`, which is what
  `Meta.lean`'s `inclusionProof` actually proves. A duplicate-carrying context (`[▽□φ, ¬□△φ, ▽□φ]`
  in the real scripts) therefore counts 2, not 3, and a fixture pins that.
- **The verbosity switch lives in the tactic's syntax, not in a `register_option`.** A
  `register_option` declared and read in the same module aborts the compiler, the same
  compilation-unit constraint `FormalSystem/Tactic/README.md` records for `register_simp_attr`;
  `FormalSystem/Tactic/Attr.lean`, the one module that exists for that constraint, states a policy
  of attribute and simp-set declarations only.
- **The display module raises no diagnostic of its own**, refusing a non-judgment goal through
  `requireJudgment`. This keeps the diagnostic-coverage manifest at zero new rows.
- **Name padding is KEPT.** The research record left this as an explicit plan-time choice: pad
  hypothesis names to the widest name (so rows align and the view reads as a table), accepting
  that adding a hypothesis to a fixture reflows that fixture's pinned rows. It is kept because
  alignment is most of what makes the compact form readable, and the reflow risk is bounded by
  keeping each fixture small and self-contained — no fixture shares a goal state with another, so
  no unrelated edit can reflow a pinned row.
- **Zero Lean theorem goals.** This deliverable is a metaprogram and a set of `#guard_msgs` pins;
  it declares no theorem, lemma or proved rule, so the `## Lean Challenge Statements` section below
  carries the zero-goal marker rather than a fenced block. Nothing semantic stands in for a
  derivation anywhere in it: the tactic only reads a judgment off the goal type and prints, and it
  constructs no proof term at all.
- **The prototype is a reference, not a promotion target.** `specs/964_proof_mode_goal_display/probes/P4.lean`
  is green but carries a file-level `set_option linter.unusedTactic false` that C30 forbids under
  `FormalSystem/`, a catch-and-substitute `obstruction` that prints a measured falsehood on an
  abstract context, and no docstrings. Phase 1 re-authors it with those three corrections rather
  than copying it.

## Recorded Baselines

Measured at plan time against the task's starting commit **`5d23c16304a241f35f7026a59803fcf77877b8e8`**
(`dev/m7-ladder-continuation`). Every criterion below that names one of these gates is phrased
relative to these figures, per plan-format.md's "Baseline-relative criteria for a gate that is not
green at the starting commit".

| Gate | Command | Verdict at `5d23c1630` |
|------|---------|------------------------|
| Diagnostic coverage | `bash scripts/check-proof-mode-error-coverage.sh` | **PASS**, exit 0 — 189 in-scope sites: 131 COVERED, 57 UNREACHABLE, 1 DYNAMIC, **0 uncovered** |
| Module invariants | `bash scripts/check-module-invariants.sh` | **FAIL**, exit 1 — exactly **two** failing groups: `C5` (4 unresolved module paths in non-specs markdown: `BimodalLib/INDEX.md:299,305,310` and `docs/development/proof-mode-adequacy-perpetuity.md:291`) and `C16` (env_linter over the other lakefile roots: `BimodalLib.Diagnostics.Emit` `docBlame` 8, no baseline entry). `INV`, `C33`, `C4`, `C5`'s remainder and C16's **FormalSystem** batch (`defsWithUnderscore`, `docBlame`, `simpNF`, `structureInType`, `tacticDocs`, `unusedArguments`) all PASS |
| Typst count freshness | `bash scripts/typst-sync-check.sh --counts-only` | **PASS**, exit 0 — `MISMATCH_COUNT=0` |
| Metalogic cycles | `bash scripts/check-metalogic-cycles.sh` | **PASS**, exit 0 |
| Copyright headers | `bash scripts/check-copyright-headers.sh` | **PASS**, exit 0 — 819 headed files, 0 nonconforming / duplicate / missing |
| Header attribution | `bash scripts/check-header-attribution.sh` | **PASS**, exit 0 — 0 unreviewed candidate pairs |
| README lint | `bash scripts/readme-lint.sh` | **FAIL**, exit 1 — **11** new stale dates, 0 new missing. `FormalSystem/Automation/ProofMode/README.md` (stamped 2026-11-28, directory last changed 2026-11-29) is one of the 11 and is cleared by this task's own restamp |

Two further plan-time measurements the phases below depend on:

- `typst/generated/automation-module-map.typ` is **not** affected: its rows are globbed over
  `FormalSystem/Automation/{Tactics,ProofSearch}/*.lean` and `SuccessPatterns.lean` only, never
  `ProofMode/` (0 `ProofMode` occurrences in the generated file). Check 2b is therefore not a
  coupled surface for this work.
- The tactic names `lstate`, `lshow` and `lgoal` are free: a grep over `FormalSystem/`,
  `BimodalLib/`, `Tests/` and `docs/` (`.lean` and `.md`) returns zero hits. Evidence tier: grep
  over source text, not an LSP-backed absence — `lean_local_search` reported `index: error`
  throughout the research dispatch.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Display Module and Proof-Mode Wiring [COMPLETED]

**Goal**: `FormalSystem/Automation/ProofMode/Display.lean` exists, compiles clean under the
package's linter set, exposes `lstate` and `lstate full`, is reachable from the proof-mode
aggregator, and the commit-blocking count surface is reconciled.

**Tasks**:

- [x] Create `FormalSystem/Automation/ProofMode/Display.lean` with the Mathlib-shaped copyright
      header (`Copyright (c) 2026 ... All rights reserved.` / `Released under Apache 2.0 ...` /
      `Authors:` naming the contributor doing the work) and a module docstring, importing
      `FormalSystem.Automation.ProofMode.Meta` and nothing else.
- [x] Implement the row collector over the local context: skip implementation-detail decls, read
      each decl's type with `judgment?`, keep a row only when `source.language == judgment.language`
      and `source.frame` is defeq to the goal's frame. Record name, conclusion formula and source
      context per row.
- [x] Implement `obstruction : Expr → Expr → MetaM (Array Expr)` returning the formulas of the
      source context with no defeq match in the target, **de-duplicated** (set semantics, matching
      `List.Subset`). It must NOT catch an unenumerable-context throw and substitute the empty
      array — see the next task.
- [x] Implement the renderer with three per-row cases, in this order: context defeq to the goal's →
      print `name : formula` with the context elided; `full` arm requested → print
      `name : formula  (source <context>)`; otherwise → print `name : formula  (+N)` where N is the
      obstruction size. **On a context `contextEntries` cannot enumerate, fall through to the
      `full` rendering** (print the source context verbatim) rather than to a count: a `(+0)` there
      asserts that nothing blocks a hypothesis that is in fact unusable. Close with the goal row
      `⊢ formula    (Γ = <context>)`.
- [x] Pad row names to the widest name in the view (the kept-padding decision above).
- [x] Declare the two-arm syntax `syntax (name := lstate) "lstate" (" full")? : tactic` with a
      docstring on the `syntax` declaration itself (the `tacticDocs` env linter is live in C16's
      FormalSystem batch), and two `elab_rules : tactic` arms that `logInfo` the rendered view.
      Give every `def`/`structure` in the module a docstring too (`docBlame`), and keep every name
      lowerCamelCase with no non-trailing underscore (C26 / `defsWithUnderscore`).
- [x] Register the tactic on the unused-tactic allowlist, with a C29-conforming `--` reason comment
      directly above the site that NAMES the suppressed linter:
      `set_option linter.hashCommand false in` / `#allow_unused_tactic! <fully qualified lstate>`.
      Do **not** use a file-level `set_option linter.unusedTactic false` — C30 admits only the
      declaration-scoped `... in` form under `FormalSystem/`, at a zero baseline.
- [x] Add `import FormalSystem.Automation.ProofMode.Display` to
      `FormalSystem/Automation/ProofMode.lean`, in the existing alphabetical position (after
      `Close`, before `Frame`). Append the contributor to that file's `Authors:` line only if the
      edit crosses the `docs/development/LEAN_STYLE_GUIDE.md` §4 threshold — an import-list edit
      alone does not.
- [x] Regenerate the library root: `lake exe mk_all --lib FormalSystem` (C33 has no soft window).
- [x] Regenerate the commit-blocking count surface **in this phase**:
      `bash scripts/typst-sync-check.sh --fix`, then confirm
      `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`. The pre-commit
      hook refuses any commit staging a `.lean` path while this file has drifted, so this cannot be
      deferred.
- [x] Do not reference task numbers in any file created or edited in this phase (they all live
      outside `specs/**`).

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: The aggregator edit changes no existing signature — it adds one import
line — so the one-hop dependent set is exactly its 24 grep-enumerated direct importers, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
plus `... -- build BimodalLib BimodalTest BimodalLibTest FormalSystem.Automation` builds the
changed module and every one of them.

**Scope Hypothesis**: The module is estimated at 90-120 lines including header, docstrings and the
allowlist registration (the research prototype is 105 lines for a superset that also carries three
`#guard_msgs` pins and a probe, which this module does not). The import-count figure carried from
the baseline table — `FormalSystem.lean` holding 819 import lines, one per `.lean` file under
`FormalSystem/`, re-derived at plan time from `check-module-invariants.sh`'s own C33 line — becomes
820 after this phase. Confirm both at implementation time: `wc -l` on the new module, and C33's own
PASS line naming the new count.

**Files to modify**:

- `FormalSystem/Automation/ProofMode/Display.lean` - new module: row collector, distinct-formula obstruction count, three-case renderer with unenumerable-context fallback, two-arm `lstate` syntax, allowlist registration
- `FormalSystem/Automation/ProofMode.lean` - add the `Display` import in alphabetical position
- `FormalSystem.lean` - regenerated library root (`lake exe mk_all --lib FormalSystem`), C33
- `typst/generated/status.typ` - coupled generated surface: `formalsystem-file-count` and `formalsystem-line-count` move; COMMIT-BLOCKING via `.githooks/pre-commit`, so regenerated in this same phase
- `README.md` - coupled generated surface: the `dir=FormalSystem rows=totals` inventory block's live-file and live-line totals move; advisory-only (`INV`, no commit-time refusal), so declared here and reconciled in Phase 3
- `FormalSystem/Automation/README.md` - coupled generated surface: the inventory row for `ProofMode.lean` moves (28 lines becomes 29); advisory-only, reconciled in Phase 3
- `FormalSystem/Automation/ProofMode/README.md` - coupled generated surface: the inventory block gains a `Display.lean` row; advisory-only, reconciled in Phase 3

**Verification**:

- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
  exits 0 with no warning (CI builds with `--wfail`, so a warning is a failure, not a note).
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib BimodalTest BimodalLibTest FormalSystem.Automation`
  exits 0 with no warning: the full one-hop dependent set of the aggregator.
- A scratch probe (outside `FormalSystem/`, not committed) elaborating `lstate` and `lstate full`
  on a goal with one same-context and one differing-context hypothesis prints the elided row, the
  `(+N)` row and the `(source ...)` row respectively.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
- `bash scripts/check-copyright-headers.sh` exits 0 with 0 nonconforming / duplicate / missing,
  against the recorded baseline of 819 headed files (now 820).
- `bash scripts/check-module-invariants.sh`: read **per-check**, not by exit code — `C33` and
  `C16`'s FormalSystem batch PASS; `C5` and `C16`'s other-roots group baseline-unchanged at the two
  recorded failures and no third group newly failing. (`INV` is expected to report the three
  inventory blocks stale here; it is reconciled in Phase 3 and is not a Phase 1 failure.)

---

### Phase 2: `#guard_msgs` Fixtures and the Import-Closure Assertion [COMPLETED]

**Goal**: Six fixtures pin the rendering, including the two the record mandates, and the new test
module is inside the proof-mode test aggregator's import closure so the coverage gate's assertion
holds.

**Tasks**:

- [x] Create `Tests/BimodalTest/Automation/ProofMode/DisplayTest.lean` with the Mathlib-shaped
      copyright header and a module docstring, importing `FormalSystem.Automation.ProofMode`.
- [x] Fixture (a) — **same-context goal**: a goal whose single judgment-typed local sits at the
      goal's own context; pin the elided rendering. (Record's mandated case 1.)
- [x] Fixture (b) — **differing-context hypothesis**: a goal reached through a scope introduction
      so one local's source context is strictly larger; pin the `(+N)` rendering. (Record's
      mandated case 2.)
- [x] Fixture (c) — **`lstate full` on the same state as (b)**: pin the `(source [...])` rendering,
      demonstrating that the full context stays reachable.
- [x] Fixture (d) — **unenumerable abstract context**: a goal with an abstract `Γ` and a hypothesis
      at `A :: Γ`; pin that the bare `lstate` arm prints the source context verbatim, NOT `(+0)`.
      This is the fixture that makes the honest-degradation decision falsifiable.
- [x] Fixture (e) — **duplicate-carrying context**: a hypothesis whose source context repeats a
      formula (the `hs` shape, `[▽□φ, ¬□△φ, ▽□φ]`, from the real scripts); pin `(+2)`, not `(+3)`.
      This is what fixes set-counting over multiset-counting.
- [x] Fixture (f) — **TM⁺ goal**: a `PlusDerivationTree` goal with a same-context and a
      differing-context local; pin the rendering. This is the one behaviour in the research record
      with no compiled evidence behind it.
- [x] Add `import BimodalTest.Automation.ProofMode.DisplayTest` to
      `Tests/BimodalTest/Automation/ProofModeTest.lean`, in the existing alphabetical position
      (after `CloseTest`, before `ErrorTest`). Without it the new file is never compiled and
      `check-proof-mode-error-coverage.sh`'s import-closure assertion fails.
- [x] Re-measure the compactness claim on the real deepest state: render `lstate` at the goal state
      of `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`'s P6 script (eight
      judgment-typed locals, seven of them foreign) in a scratch probe and record the newline-joined
      character count and widest line.
- [x] Regenerate the commit-blocking count surface **in this phase**:
      `bash scripts/typst-sync-check.sh --fix` (this phase stages `.lean` paths and moves
      `tests-file-count` / `tests-line-count`), then confirm `--counts-only` reports
      `MISMATCH_COUNT=0`.
- [x] If any fixture forces a `throwError` into `Display.lean` after all, stop and record it: it
      owes a reviewed row in `scripts/proof-mode-error-coverage-manifest.txt` plus a `-- @site:`
      tagged fixture in `ErrorTest.lean`, which is a scope change to this phase, not something to
      absorb silently.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The edit is confined to one new test module plus a single added import line
in an import-only aggregator, so
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
compiles both and every `#guard_msgs` pin in the family, and
`bash scripts/check-proof-mode-error-coverage.sh` is the specific check that covers the
import-closure membership.

**Scope Hypothesis**: Six fixtures are asserted — the record mandates two, the research record
recommends four, and (e) and (f) are added here. Two are hypotheses rather than facts and are
confirmed by compiling: fixture (f), because the research record states explicitly that TM⁺
rendering was **not measured** on a `PlusDerivationTree` goal; and fixture (e)'s expected `(+2)`,
whose duplicate-carrying context was read off the real scripts but never rendered through a
prototype. Fixtures (a), (b) and (c) are carried from `probes/P4.lean`, which was measured green
through `lake-build-guard.sh ... -- env lean`, exit 0, all three pins matching. Fixture (d) was
measured but not pinned there. Confirm each by compiling the module; a mismatch is corrected by
re-pinning the expected message, never by weakening a fixture to whatever the code happens to
print.

**Files to modify**:

- `Tests/BimodalTest/Automation/ProofMode/DisplayTest.lean` - new test module: fixtures (a)-(f)
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - add the `DisplayTest` import in alphabetical position
- `typst/generated/status.typ` - coupled generated surface: `tests-file-count` and `tests-line-count` move; COMMIT-BLOCKING via `.githooks/pre-commit`, so regenerated in this same phase

**Verification**:

- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with no warning; every `#guard_msgs` in the family matches, so no pre-existing acceptance
  fixture changed.
- Each of the six fixtures is present and its expected message is the message the compiler
  produced, with the three carried-from-prototype pins ((a), (b), (c)) unchanged in substance.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 and reports **0 uncovered** against the
  recorded baseline (189 sites: 131 COVERED, 57 UNREACHABLE, 1 DYNAMIC); the new test file is
  inside the aggregator's import closure.
- The re-measured real-state rendering is recorded with its character count and widest line, and
  is materially shorter than Lean's own 404-character / 91-column baseline for that state. A result
  that is not shorter is a finding to record and escalate, not something to round off.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 3: Guide Page, Guide Section and Generated-Inventory Reconciliation [COMPLETED]

**Goal**: The view is documented where a reader will find it, and every advisory generated surface
Phases 1 and 2 moved is reconciled.

**Tasks**:

- [x] Create `docs/user-guide/proof-mode/goal-display.md` following the sibling pages' shape (an
      `# Title`, a `## What <tactic> does` section, a `| Command | Effect |` table, then the worked
      renderings). Carry the three worked renderings — same-context, `(+N)`, `(source ...)` — copied
      from the Phase 2 fixtures so page and pins cannot drift, and state the elision rule, the
      meaning of N (distinct formulas that would have to be weakened in, i.e. exactly why `lexact`
      / `lapply` reject the hypothesis in a new scope), and the unenumerable-context fallback.
- [x] Add the page to `docs/user-guide/derivation-proof-mode.md`'s `## Pages` list, in the existing
      list order.
- [x] Add a short display subsection to `docs/user-guide/derivation-proof-mode.md` beside the
      existing `## Selecting what a scope captures` sentence "The source contexts of outer Lean
      locals remain in their types: `lexact` and `lapply` reject unavailable assumptions inside a
      new scope" — that sentence states the fact the marker makes visible, so the display belongs
      next to it rather than in an unrelated section.
- [x] Add the hand-written per-module paragraph for the new module to
      `FormalSystem/Automation/ProofMode/README.md`'s `## Module inventory` section and restamp its
      `*Last verified:*` line.
- [x] Add a `ProofMode/DisplayTest.lean` row to `Tests/BimodalTest/Automation/README.md`'s
      `## Contents` table. (That table is not a registered hand-maintained inventory — only
      `FormalSystem/Semantics/README.md` carries the `<!-- INVENTORY: hand-maintained ... -->`
      marker `INV` checks for exhaustiveness — so this is repo hygiene, not a gate requirement.)
- [x] Regenerate every generated inventory block in one pass: *(deviation: altered — FOUR blocks were stale, not three; `FormalSystem/README.md`'s `rows=loose` block carries a pinned `../FormalSystem.lean` row that moved 819 → 820, which this phase's Scope Hypothesis asserted would not happen. The file is carried in this phase's commit.)*
      `bash scripts/check-module-invariants.sh --emit-inventory`. This is the live command;
      `scripts/readme-inventory.sh` is a deprecated shim that points at it. `INV` is PASS at the
      starting commit, so no unrelated block is stale and the rewrite touches only the three blocks
      this task moved.
- [x] Verify no module path named in the new or edited markdown is unresolvable (C5 matches a
      dotted, all-capitalized name shape and cannot tell a declaration name from a module path);
      reference the new module as `FormalSystem.Automation.ProofMode.Display`, which resolves once
      Phase 1 has landed.
- [x] Do not reference task numbers anywhere in these files; cite the guide section heading or the
      module path as the durable anchor instead.

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: prose

**Tier Justification**: Every changed hunk is markdown with no compile or elaboration surface, and
`bash scripts/check-module-invariants.sh --emit-inventory --check` is the specific check covering
the three regenerated inventory blocks, with C5's module-path resolution and C9D's docs-tree
task-reference scan covering the new prose.

**Scope Hypothesis**: Three generated inventory blocks are asserted to move — `README.md`'s
`dir=FormalSystem rows=totals` block, `FormalSystem/Automation/README.md`'s block (the
`ProofMode.lean` row), and `FormalSystem/Automation/ProofMode/README.md`'s block (a new
`Display.lean` row) — and no fourth. The claim rests on a plan-time enumeration of every
`<!-- BEGIN GENERATED: inventory -->` block in the tree against the directories this work touches.
The library-level FormalSystem README's own block is `rows=loose` (loose files directly under
`FormalSystem/` only) and is asserted NOT to move. Confirm by running `--emit-inventory` and
reading `git status --short`:
exactly those three files, and no other, should show a diff from the regeneration.

**Files to modify**:

- `docs/user-guide/proof-mode/goal-display.md` - new guide page with the three worked renderings
- `docs/user-guide/derivation-proof-mode.md` - `## Pages` entry plus a display subsection beside the scope-capture sentence
- `FormalSystem/Automation/ProofMode/README.md` - hand-written module paragraph, regenerated inventory row, restamped `*Last verified:*`
- `README.md` - regenerated `dir=FormalSystem rows=totals` inventory block
- `FormalSystem/Automation/README.md` - regenerated inventory row for `ProofMode.lean`
- `Tests/BimodalTest/Automation/README.md` - `ProofMode/DisplayTest.lean` row in the `## Contents` table

**Verification**:

- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0: every generated
  inventory block is current.
- `bash scripts/readme-lint.sh`: the stale-date count does **not** increase above the recorded
  baseline of 11, and the `FormalSystem/Automation/ProofMode/README.md` row is cleared by this
  phase's restamp (so 10 or fewer, with 0 new missing dates). The remaining rows are pre-existing
  and outside this task's file scope.
- `bash scripts/check-module-invariants.sh`, read per-check: `C5` reports the same four unresolved
  module paths as the recorded baseline and no fifth, and `C9D` reports zero task-number citations
  under `docs/`.
- Every relative link added to `docs/user-guide/derivation-proof-mode.md` resolves to a file on
  disk.
- The three worked renderings on the new page are byte-identical to the corresponding expected
  messages in `DisplayTest.lean`.

---

### Phase 4: Full Verification and Gate Reconciliation [COMPLETED]

**Goal**: The whole deliverable is green at the repository's own full scope, every gate is at or
better than its plan-recorded baseline, and the once-per-invocation complete gate set is
accounted for.

**Tasks**:

- [x] Full project build: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build`,
      detached as a shell-level background job and blocked on with the bounded single-call idiom
      (`context/patterns/bounded-build-waiter.md`) if it does not plausibly fit one foreground call.
      Zero errors and zero warnings — CI builds with `--wfail`.
- [x] `bash scripts/check-proof-mode-error-coverage.sh` — must be PASS with 0 uncovered.
- [x] `bash scripts/check-module-invariants.sh` — read per-check against the recorded baseline.
- [x] `bash scripts/check-metalogic-cycles.sh` — must exit 0 (green at the starting commit, so an
      absolute criterion is correct here).
- [x] `bash scripts/typst-sync-check.sh --counts-only` — `MISMATCH_COUNT=0`.
- [x] `bash scripts/check-copyright-headers.sh` and `bash scripts/check-header-attribution.sh` —
      both exit 0, 0 unreviewed candidate pairs.
- [x] `bash scripts/readme-lint.sh` — stale-date count at or below the recorded baseline of 11.
- [x] Confirm the record's own Done-when clause item by item: the view is in place in the new
      module; `#guard_msgs` pins exist for a same-context goal and for a goal with a
      differing-context hypothesis; a guide page documents it.
- [x] Scoped touched-path check for this phase's own in-dispatch obligation:
      `bash .claude/scripts/verify-touched.sh <this task's touched paths>`, and record explicitly
      that the complete agent-system gate set is deferred to the orchestration close
      (`context/contracts/batch-gate-stage.md`) rather than independently run here.
- [x] Record any gate whose verdict differs from the recorded baseline, in either direction, in the
      task's `issues.jsonl` via `issue-record.sh`.

**Timing**: 0.75 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Files to modify**:

- `specs/964_proof_mode_goal_display/plans/01_compact-goal-display.md` - phase status markers as phases close
- `specs/964_proof_mode_goal_display/issues.jsonl` - any gate-verdict deviation recorded as it arises

**Verification**:

- The full `lake build` exits 0 with zero warnings.
- Every gate in the Recorded Baselines table is re-run and its verdict recorded. Absolute criteria
  where the gate is green at the starting commit (diagnostic coverage, typst counts, metalogic
  cycles, copyright headers, header attribution). Baseline-relative criteria where it is not:
  `check-module-invariants.sh` read per-check (`C5` and the `C16` other-roots group
  baseline-unchanged at exactly the two recorded failures, every other group PASS, `INV` and `C33`
  PASS), and `readme-lint.sh` at or below 11 stale dates with the ProofMode README row cleared.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above plus the explicit deferral statement; the complete gate set is owed once per invocation and
  discharged at the orchestration close, never forgiven. A standalone, non-orchestrated run of this
  phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.

---

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no theorem deliverable: the work is a metaprogram (a `MetaM` renderer plus a two-arm
tactic syntax) and a set of `#guard_msgs` fixtures. It declares no theorem, lemma, or proved rule,
so there is no signature to pin. The rationale is recorded under `## Decisions` above ("Zero Lean
theorem goals").

## Testing & Validation

- [x] `FormalSystem.Automation.ProofMode` and the full one-hop dependent set build clean with no
      warning (`--wfail` posture).
- [x] Six `#guard_msgs` fixtures in `DisplayTest.lean`, covering: same-context elision,
      differing-context `(+N)` marker, `lstate full` source-context rendering, unenumerable abstract
      context falling through to the full rendering, duplicate-carrying context counting distinct
      formulas, and a TM⁺ goal.
- [x] Every pre-existing `#guard_msgs` fixture under `Tests/BimodalTest/Automation/ProofMode/`
      passes unchanged (no expected message edited anywhere outside `DisplayTest.lean`).
- [x] `DisplayTest.lean` is inside `ProofModeTest.lean`'s import closure
      (`check-proof-mode-error-coverage.sh`'s own assertion).
- [x] Zero new uncovered diagnostic sites.
- [x] The compactness claim is re-measured on the real deepest gate-one goal state and recorded.
- [x] Full project build green; every gate at or better than its recorded baseline.

## Artifacts & Outputs

- `FormalSystem/Automation/ProofMode/Display.lean` — the display module
- `Tests/BimodalTest/Automation/ProofMode/DisplayTest.lean` — six `#guard_msgs` fixtures
- `docs/user-guide/proof-mode/goal-display.md` — the guide page
- Edits: `FormalSystem/Automation/ProofMode.lean`, `FormalSystem.lean`,
  `Tests/BimodalTest/Automation/ProofModeTest.lean`,
  `docs/user-guide/derivation-proof-mode.md`, `FormalSystem/Automation/ProofMode/README.md`,
  `FormalSystem/Automation/README.md`, `README.md`,
  `Tests/BimodalTest/Automation/README.md`, `typst/generated/status.typ`
- A recorded re-measurement of the compact view's character count and widest line on the real P6
  goal state
- `specs/964_proof_mode_goal_display/summaries/01_compact-goal-display-summary.md` at completion

## Rollback/Contingency

The deliverable is additive: one new library module, one new test module, one new guide page, plus
an import line in two aggregators and three regenerated surfaces. Reverting means removing the two
new `.lean` files and the guide page, dropping the two import lines, then re-running
`lake exe mk_all --lib FormalSystem`, `bash scripts/typst-sync-check.sh --fix` and
`bash scripts/check-module-invariants.sh --emit-inventory` to put every generated surface back.
Nothing in the existing proof mode is modified, so no existing proof or fixture can regress from a
revert.

If a revert of uncommitted work is ever actually needed, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung (which names the exact invocation shape, including
its out-of-scope override flag) and then run the destructive command. For an ordinary defensive
checkpoint before risky work — not a rollback — use `git-snapshot.sh --no-revert`, which is durable
without reverting the working tree.

Per-phase contingency:

- **Phase 1**, if the `#allow_unused_tactic!` route fails in-tree despite the measured prototype:
  mark the phase `[BLOCKED]` and raise it rather than reaching for a file-level
  `set_option linter.unusedTactic false`, which C30 forbids at a zero baseline under both
  `FormalSystem/` and `Tests/`.
- **Phase 2**, if the TM⁺ fixture reveals that `judgment?`'s `PlusDerivationTree` path renders
  wrongly: fix the renderer's language filter in `Display.lean` (a Phase 1 file, so the phase
  boundary is crossed deliberately and recorded), and keep the fixture.
- **Phase 2**, if a fixture forces a `throwError` into `Display.lean`: that is a scope change —
  record it, add the reviewed manifest row and the `-- @site:`-tagged `ErrorTest.lean` fixture the
  diagnostic-coverage gate requires, and do not let the gate go red silently.
