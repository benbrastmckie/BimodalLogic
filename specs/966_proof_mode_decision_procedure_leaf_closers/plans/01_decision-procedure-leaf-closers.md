# Implementation Plan: Task #966

- **Task**: 966 - Proof mode: leaf closers from the decision procedures
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: Hard: `proof_mode_close_leaves_with_automation` (landed — `lclose` exists at `FormalSystem/Automation/ProofMode/Close.lean`). Sequencing-only: `proof_mode_abstract_frontend_interface`, which rewrites this elaborator.
- **Research Inputs**: `specs/966_proof_mode_decision_procedure_leaf_closers/reports/01_decision-procedure-leaf-closers.md`
- **Artifacts**: plans/01_decision-procedure-leaf-closers.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `27d549607d396924b611eb288569da90d244b82c`

## Overview

`lclose` today reifies `□`, `Until` and `Since` subformulas as opaque variables, decides the
remaining implication/`⊥` skeleton with the kernel, and refuses anything that needs a modal or
temporal step. The research measured that exactly one non-propositional procedure in the tree is
reachable from a proof term — `ProofExtraction.buildCompositionalProof`, which is structurally
recursive, so `(buildCompositionalProof φ fuel).get (by rfl)` reduces in the kernel, where every
search- and tableau-backed entry point is stuck inside `WellFounded.fix`. The plan adds that
procedure to `lclose` as a **fallback arm entered only after the propositional route declines**,
with a ground-reification transport (fresh concrete atoms, build, `DerivationTree.substNil`,
`lift` by `FrameClass.base_le`) that removes the schema-variable blocker, and re-throws the
existing non-tautology refusal verbatim when the builder declines too. It then pins the new
capability with acceptance and axiom-audit fixtures, and carries the research's per-entry-point
classification table into the guide's closing page.

### Research Integration

Five findings from the report shape the phases rather than merely informing them:

- **Term-reachability, not "returns a derivation", is the dividing line.** The dispatch's starting
  position named `extractProof`/`findProofCombined`; both are measured stuck
  (`WellFounded.fix`), with `decide` reporting the reduction as stuck at the `Decidable` instance
  rather than timed out. `buildCompositionalProof` beneath them is cheap and reduces. The plan
  therefore builds on the builder alone and files the search-backed closer as out of scope.
- **A reifier is mandatory.** `(buildCompositionalProof (A.imp B) 60).isSome` reduces to neither
  `true` nor `false` when `A`/`B` are fvars, because `DecidableEq Formula` cannot reduce on an
  `fvar`, and every existing proof-mode fixture is schematic. The transport through concrete
  atoms plus `DerivationTree.substNil` is measured working, with `substF σ φ₀` landing *defeq* on
  the schematic target so no `simp` step is needed — only a type ascription, which `lclose`
  already does through `mkExpectedTypeHint`.
- **Fuel, not heartbeats, is the binding limit.** `□⁵⁰(p → p)` and a 50-link implication chain
  both close at fuel 60 under the default heartbeat budget, while `□²⁰` declines at fuel 20. So
  the arm needs no resource-ceiling guard and therefore no new `throwError` site, which is what
  keeps `scripts/check-proof-mode-error-coverage.sh` green with no new manifest row.
- **Arm order is forced, not preferred.** Putting the builder first reroutes
  `AxiomAuditTest.lean`'s three pinned rows off `tautologyDerivableFc'`, dropping their profile
  from `[propext, Classical.choice, Quot.sound]` to `[propext, Quot.sound]`. The dispatch requires
  the existing acceptance tests to pass unchanged, so the builder is strictly a fallback.
- **No procedure serves TM⁺, mechanically.** `PlusDerivationTree` occurs zero times under
  `FormalSystem/Metalogic/Decidability/`. The existing TM⁺ refusal stands unchanged and for an
  unchanged reason; the new arm is TM-only for a second, independent reason (it consumes
  `DerivationTree` over `Formula`).

### Prior Plan Reference

No prior plan for this task. The predecessor record
`specs/955_proof_mode_close_leaves_with_automation/plans/01_close-leaves-with-automation.md` built
the closer this plan extends; two of its calibrations are carried forward rather than re-derived —
its zero-Lean-goal declaration shape for an elaborator-plus-fixtures deliverable (see Decision 5
below), and its treatment of the generated inventory blocks as a non-commit-blocking
reconciliation surface.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is absent, so no roadmap phases
are added. `records/proof-mode.md` § M14a is the milestone record this work answers to; its gate
("it is established which procedures return a derivation and not only a validity verdict; and for
each that does, the leaf closer uses it and yields a native derivation, with tests and no
`native_decide`") is discharged by Phase 2 (tests) and Phase 3 (the classification table).

## Goals & Non-Goals

**Goals**:

- Extend the closing tactic with one fallback arm that closes a non-propositional leaf through
  `ProofExtraction.buildCompositionalProof`, entered only after the propositional route declines,
  so the existing propositional path, its message and its axiom profile are untouched.
- Keep the arm's output native derivation data throughout: a kernel-reduced `Option.get`, then
  `DerivationTree.substNil`, `DerivationTree.lift` by `FrameClass.base_le`, and the closer's
  existing `weakening` + `modus_ponens` tail. No `native_decide`, no `Lean.ofReduceBool`, no new
  axiom, and nothing semantic standing in for a derivation.
- Leave the closer at exactly three refusal paths with byte-identical messages, so
  `scripts/proof-mode-error-coverage-manifest.txt` needs no new row and
  `scripts/check-proof-mode-error-coverage.sh` stays at 0 uncovered.
- Close at least one genuinely modal and one genuinely temporal leaf in the acceptance fixtures —
  each one a goal the pre-change closer refuses — and pin the arm's measured axiom profile with
  one new `#print axioms` row.
- Carry the per-entry-point classification table (returns / term-reachable / fragment / language)
  into the guide's closing page, and correct the three claims on that page that the new arm
  falsifies.
- Leave every existing `ProofMode/` acceptance, error and audit fixture passing unchanged.

**Non-Goals**:

- A tableau-backed or search-backed closer. Reaching `findProofCombined`, `extractProof` or
  `DecisionProcedure.decide` from a tactic needs a compiled-evaluation oracle over a
  non-dependent mirror of `DerivationTree` plus a `ToExpr` instance and a rebuilder, none of which
  exist. Measured FAIL on the kernel route; filed as its own milestone question.
- A TM⁺ closer. No procedure under `FormalSystem/Metalogic/Decidability/` mentions
  `PlusDerivationTree`; the TM⁺ refusal keeps its current instance-absence mechanism.
- Completeness of proof extraction. Owned by `discharge_proof_extraction_completeness`; a closer
  needs soundness-by-construction and a clear failure message, not completeness.
- Any new diagnostic site, message, or manifest row. The measured absence of a heartbeat ceiling
  on the builder removes the only candidate, and the existing non-tautology message is already
  correct for the declining case.
- Reordering the closer's arms, widening the `maxDistinctLeaves` ceiling, or raising
  `maxHeartbeats` anywhere.
- Editing `docs/user-guide/derivation-proof-mode.md`'s index bullet to match the retitled page.
  That file is in a concurrent sibling's declared territory; see Decision 4.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A new `throwError` or a reordered one breaks `check-proof-mode-error-coverage.sh` (201 sites, 0 uncovered, measured PASS at the starting commit) | H | M | Phase 1 carries a Scope Hypothesis fixing the site count at three in unchanged source order with byte-identical templates, confirmed by `grep -c` plus an unchanged manifest and a re-run gate |
| Putting the builder arm before the propositional route silently reroutes `AxiomAuditTest.lean`'s three pinned profiles | H | L | The arm is inserted strictly in the `else` branch of the existing `isTaut` verdict test; Phase 1's verification builds `AxiomAuditTest` unchanged |
| The ground reifier maps two occurrences of one subterm to different fresh atoms, so `□(A → A)` becomes an unprovable `□(q₀ → q₁)` | H | M | Dedup by structural `Expr` equality after `whnf`, exactly as `PropDecide.reify` already does; Phase 1's first fixture is `□(A → A)`, which fails loudly under a non-deduplicating reifier |
| `Close.lean`'s line-count change makes `typst/generated/status.typ` stale, and that surface is enforced by `.githooks/pre-commit` — it blocks the commit of the phase that caused it | M | H | Phases 1 and 2 declare `typst/generated/status.typ` and regenerate it in the same phase via `lake build && bash scripts/typst-sync-check.sh --fix` before staging; measured green (`MISMATCH_COUNT=0`) at the starting commit |
| `FormalSystem/Automation/ProofMode/README.md`'s generated inventory block carries `Close.lean`'s own line count (195) and that file is in concurrent sibling 953's declared `file_scope` | M | H | Phase 4 regenerates it, re-reading immediately beforehand and staging only the two blocks this task's own edits drift; a third drifted README is a sibling's and stays unstaged and reported |
| `scripts/check-module-invariants.sh --emit-inventory` rewrites every registered block repo-wide, so a sibling's in-flight drift could be pulled into this task's commit | M | M | Phase 4 runs `git status --short` after the regeneration and stages only `README.md` and `FormalSystem/Automation/ProofMode/README.md` by explicit path |
| `scripts/proof-mode-cost-baseline.sh` pins the commit of the measured surface (which includes `FormalSystem/Automation/ProofMode`) and fails staleness-first with exit 3 | L | H | Expected, not a regression. Phase 4 refreshes it by the script's own route under a bounded wait; the script is in no CI workflow, not in `scripts/verify-all.sh`, and in no git hook (all three checked at plan time), so a stale pin is owed work, never a red gate |
| The added import closure (`ProofExtraction` → six `Decidability` modules + `Syntax.SubformulaClosure.Closure`) lands on every proof-mode consumer through the `ProofMode.lean` aggregator | M | M | Measured acyclic and reaching neither `Metalogic/Soundness` nor `Metalogic/Completeness`; `Automation` and `Metalogic` are both layer 3 in `scripts/measure-refactor-partitions.py`'s `LAYERS`, so the edge is intra-layer and contributes nothing to `check-metalogic-cycles.sh` assertion B's upward set. If the weight still proves too heavy, the arm can move to a `Close`-adjacent module only the aggregator pulls in |
| `proof_mode_abstract_frontend_interface` will rewrite this elaborator, and the arm is intrinsically TM-specific (it consumes `Formula`-typed `Metalogic` functions) | M | M | Gate the arm on the **existing** `Judgment.propositionalClosure?` instance test, which already functions as "this goal is TM" and already fires first, so the frontend rewrite carries no second capability class; state the TM-specificity in the arm's docstring rather than engineering around it |
| CI builds with `--wfail`, so any linter warning is a hard failure | M | M | No `show` tactic, no unused variable or argument in the new code; new `def` names are lowerCamelCase with no non-trailing underscore (`check-module-invariants.sh` C26 exempts `theorem` but not `def`) |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: The Compositional-Builder Fallback Arm [COMPLETED]

**Goal**: `lclose` closes a non-propositional TM leaf through `buildCompositionalProof` when the
propositional route declines, with no new refusal message and no change to the propositional
path's behaviour or axiom profile.

**Tasks**:

- [x] Re-read `FormalSystem/Automation/ProofMode/Close.lean` immediately before editing (a
      concurrent sibling shares this subtree's README).
- [x] Add `import FormalSystem.Metalogic.Decidability.ProofExtraction` beside the existing
      `Metalogic.Decidability.Propositional.Tactic` import, and extend the module docstring's
      existing note on why an `Automation → Metalogic` edge is legitimate here to cover the second
      edge. *(deviation: altered — a THIRD import, `FormalSystem.ProofSystem.Substitution`, was
      also required: `DerivationTree.substNil` is not in `Automation.ProofMode`'s existing
      closure, measured by an `Unknown constant` error on the first probe. `ProofSystem` is below
      `Automation`, so it is a downward edge and not a third `Automation → Metalogic` one; the
      docstring note says so explicitly.)*
- [x] Add a private `builderFuel : Nat := 60` with its measurement recorded in the docstring the
      way `maxDistinctLeaves` records its own ceiling: `□⁵⁰(p → p)` and a 50-link implication
      chain both close at fuel 60 under the default heartbeat budget; `□²⁰(p → p)` declines at
      fuel 20; fuel, not heartbeats, is the binding limit. State it as a measurement on this
      toolchain, not a theorem.
- [x] Add a private `groundReify` (lowerCamelCase; C26 flags a non-trailing underscore in a `def`
      name) with the shape `PropDecide.reify` already has, but with `box`/`untl`/`snce` moved from
      the opaque case into the recursive case: `whnf` the expression, recurse through all six
      primitive constructors (`atom`, `bot`, `imp`, `box`, `untl`, `snce`), and abstract every
      maximal non-constructor subterm — **including `Formula.atom` applications** — to a fresh
      `Atom.mk "<reserved base>" (some i)`, deduplicating by structural `Expr` equality after
      `whnf`. Abstracting the atoms too is what makes collision impossible: no original atom
      survives into the ground formula. `whnf` is also what unfolds the derived connectives
      (`neg`, `and`, `or`, `allFuture`, `allPast`) that `matchAxiom`/`matchDerived` need in
      primitive form.
- [x] Add the companion substitution builder: an `Atom → Formula` lambda as a nested `ite` chain
      over the fresh concrete atoms with `Formula.atom q` as the final fallthrough — the shape
      `BimodalLib/Theorems/Enumerated/Base.lean`'s generated `enumerated0Subst` already uses.
- [x] Restructure the existing `isTaut` verdict test from `unless … do throwError` into an
      `if verdict.isConstOf ``Bool.true then <existing propositional tail> else <new arm>`,
      moving no code out of the propositional tail and changing no part of it.
- [x] In the new arm: ground-reify the implication chain, `whnf` the
      `Option.isSome (buildCompositionalProof φ₀ builderFuel)` application, and on anything other
      than `Bool.true` throw the **existing** non-tautology message, byte-identical, as the third
      and last `throwError` in the declaration. A ground decline reduces promptly to `false` by
      `rfl` (measured), so the arm reports rather than aborts.
- [x] On `Bool.true`, assemble the term: `Option.get` applied to the builder result and an
      `Eq.refl`-shaped proof of `isSome … = true` carried through a type ascription — prefer the
      direct refl term with `mkExpectedTypeHint` over `elabTermEnsuringType (by rfl)`, for the
      reason the module docstring already records about `PropDecide.mkIsTautProof` (a postponed
      tactic's failure is logged and a placeholder substituted, rather than thrown). Then
      `DerivationTree.substNil σ`, then `.lift (FrameClass.base_le _)` — `by decide` is not
      available at an abstract frame class — then **reuse the existing** `weakening` and
      `modus_ponens` tail unchanged.
- [x] Ascribe the transported term at the goal's own derivation type. `substF σ φ₀` is
      definitionally the schematic target, because `σ` is an `if`-chain over concrete atoms whose
      `DecidableEq` reduces, so no `simp only [substF, …, reduceIte]` step is needed.
- [x] Correct the module docstring's now-false sentence ("`□`, `Until` and `Since` subformulas are
      reified as opaque variables, so a leaf whose proof needs a modal or temporal step is not a
      leaf this closer can close"), the `closeLeaf` docstring, and the `lclose` syntax docstring,
      so each states the two-arm order. State in the arm's own docstring that the arm is TM-only
      intrinsically, gated on the existing `Judgment.propositionalClosure?` test, and that the
      `maxDistinctLeaves` ceiling fires before either arm.
- [x] Add nothing to the `Authors:` header line — it already names this contributor.
- [x] Build the module and the three pinned test modules, then regenerate the commit-blocking
      counts surface and stage it with the Lean hunk:
      `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode BimodalTest.Automation.ProofMode.CloseTest BimodalTest.Automation.ProofMode.ErrorTest BimodalTest.Automation.ProofMode.AxiomAuditTest`,
      then `bash scripts/typst-sync-check.sh --fix`, then
      `bash scripts/typst-sync-check.sh --counts-only`.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: `closeLeaf` ends this phase with exactly three `throwError` occurrences, in
unchanged source order, each template byte-identical to the one
`scripts/proof-mode-error-coverage-manifest.txt` lines 139-141 record; and the added import
closure is six `Decidability` modules plus `Syntax.SubformulaClosure.Closure`. Confirm, do not
assume: `grep -c "throwError" FormalSystem/Automation/ProofMode/Close.lean` reports 3,
`git diff -- scripts/proof-mode-error-coverage-manifest.txt` is empty, and
`bash scripts/check-proof-mode-error-coverage.sh` reports the same 201 in-scope sites and 0
uncovered it reported at the starting commit.

**Scope Hypothesis — measured outcome**: CONFIRMED on the refusal half, PARTLY FALSIFIED on the
import half.

- `grep -c "throwError" FormalSystem/Automation/ProofMode/Close.lean` → `3`, in unchanged source
  order, templates byte-identical; `git diff -- scripts/proof-mode-error-coverage-manifest.txt`
  empty; `bash scripts/check-proof-mode-error-coverage.sh` → `RESULT: PASS`, 0 uncovered.
- The in-scope site COUNT is 210, not the hypothesised 201: nine sites were added by work that
  landed between the plan's starting commit `27d549607` and this dispatch's HEAD `e19d084ed`
  (which also grew `ErrorTest.lean` by 64 lines and the manifest by 18 rows). The 0-uncovered
  verdict, which is what the criterion is actually about, holds absolutely.
- The added import closure is 15 modules, not seven: the hypothesised six `Decidability` modules
  (`Closure`, `ProofExtraction`, `Saturation`, `SignedFormula`, `Tableau`, `TraceCertificate`)
  and `Syntax.SubformulaClosure.Closure`, PLUS `Automation.ProofSearch.Core`,
  `Automation.SuccessPatterns`, `ProofSystem.Substitution`, `Syntax.Subformulas`,
  `Mathlib.Data.Finset.Lattice.Fold`, `Mathlib.Data.List.Basic`, `Std.Data.HashMap` and
  `Std.Data.HashSet`. The mitigation's load-bearing claim survives this: none of the fifteen
  reaches `Metalogic/Soundness` or `Metalogic/Completeness`, and
  `bash scripts/check-metalogic-cycles.sh` reports `PASS  upward import set is exactly the
  recorded 10 line(s)` — the wider closure added nothing to assertion B's upward set.

**Tier Justification**: `interface` rather than `local` because the one surface that can observe a
changed message, axiom profile or fixture outcome is the three pinned ProofMode test modules
(`CloseTest`, `ErrorTest`, `AxiomAuditTest`), and a scoped `lake build` of exactly those three
plus `FormalSystem.Automation.ProofMode` covers it; `full` buys nothing further here because no
surface outside the proof-mode subtree and the two declared generated files is touched.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Close.lean` - the new import plus builderFuel, groundReify,
  the substitution builder, the restructured verdict test, the new arm, and the three docstring
  corrections
- `typst/generated/status.typ` - coupled generated surface: `formalsystem-line-count` moves with
  this phase's Lean lines, and `.githooks/pre-commit` BLOCKS this phase's own commit on drift, so
  it is regenerated and staged in this phase, never deferred
- `README.md` - coupled generated surface: the dir=FormalSystem rows=totals inventory block's
  live-lines figures. Declared here because this phase moves its input; regenerated in Phase 4,
  because the INV check is not commit-blocking
- `FormalSystem/Automation/ProofMode/README.md` - coupled generated surface: the
  dir=FormalSystem/Automation/ProofMode block's per-file Lines row for Close.lean (195 at the
  starting commit). Same disposition as the root README above, and in concurrent sibling 953's
  declared file scope — re-read immediately before any write

**Verification**:
- The scoped build above completes with `exit_status=0` from the guard. Measured green at the
  starting commit `27d549607` for all three test modules (761 jobs, exit 0), so an absolute
  criterion is honest here rather than baseline-relative.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS` with 0 uncovered.
  Measured at the starting commit: PASS, 201 in-scope sites, 131 COVERED, 69 UNREACHABLE,
  1 DYNAMIC, 0 uncovered.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0` after the `--fix`
  run. Measured at the starting commit: `MISMATCH_COUNT=0`.
- `grep -n "native_decide\|ofReduceBool" FormalSystem/Automation/ProofMode/Close.lean` matches
  nothing.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` and `AxiomAuditTest.lean` are unmodified
  (`git diff --stat` names neither) and both still build.

---

### Phase 2: Acceptance Rows and the Builder Route's Axiom Profile [COMPLETED]

**Goal**: at least one genuinely modal and one genuinely temporal leaf close through the new arm
and yield a native derivation, with the route's axiom profile pinned.

**Tasks**:

- [x] Re-read `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` and `AxiomAuditTest.lean`
      immediately before editing.
- [x] **Before** adding each new fixture, confirm the pre-change closer refuses its goal, so the
      fixture is a capability assertion rather than a restatement: the research's three
      `#guard_msgs` probes recorded that `⊢[fc] □(B → B)`, `[A] ⊢[fc] □(B → B)` and
      `⊢[fc] □B → G(□B)` all receive the pinned *"its propositional skeleton is not a tautology"*
      message at the starting commit. Re-derive, do not inherit, by checking out the goal shapes
      against the arm disabled or by reading the arm's own branch.
- [x] Add to `CloseTest.lean` a new `## Non-propositional leaves` section with, at minimum: a
      modal necessitation leaf (`⊢[fc] (A.imp A).box`), the same leaf under a discharged
      assumption (`[A] ⊢[fc] (B.imp B).box`, which exercises the builder's `A → B` strategy plus
      the shared `weakening`/`modus_ponens` tail), and a temporal leaf
      (`⊢[fc] A.box.imp (A.box.allFuture)`, the TF derived theorem `matchDerived` admits). Each was
      measured closing end to end through the ground-reify/`substNil`/`lift` transport.
- [x] Write the new fixtures **without** `noncomputable`, and only if that compiles: the builder
      route does not reach `tautologyDerivableFc'`, `buildCompositionalProof` is computable, and
      `matchDerived` admits only computable derived theorems (measured). If a fixture does require
      the keyword, that is a finding about the arm's route, not a formatting detail — record it
      and say which declaration forced it.
- [x] Extend `CloseTest.lean`'s module docstring: its "Why every fixture carries `noncomputable`"
      and "The opaque-leaf reading these fixtures depend on" sections both become false as
      universal claims once the builder arm lands. Restate each as holding of the propositional
      arm, and name the builder arm's own reading beside it.
- [x] Add one new `AxiomAuditTest.lean` row for the builder route — a named declaration beside
      `closeTheorem`/`closeLeafMP`/`introThenClose`, on a genuinely modal goal — with a
      `#guard_msgs`-pinned `#print axioms`. Pin the profile the run **actually emits**, including
      its exact line wrapping, not the predicted one.
- [x] Extend `AxiomAuditTest.lean`'s module docstring note that "the closing family is classical on
      every entry path" — it is now classical on every *propositional* entry path, and the new row
      is the measured boundary.
- [x] Rebuild the three test modules and regenerate the counts surface:
      `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.CloseTest BimodalTest.Automation.ProofMode.ErrorTest BimodalTest.Automation.ProofMode.AxiomAuditTest`,
      then `bash scripts/typst-sync-check.sh --fix`, then `--counts-only`.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: the builder route's axiom profile is `[propext, Quot.sound]` — lighter than
`lclose`'s propositional `[propext, Classical.choice, Quot.sound]`, and a subset of the project's
permitted set with no `Lean.ofReduceBool`. This is a hypothesis about a measurement, not a fact to
assert: the implementer pins whatever `#print axioms` emits and, if it differs, records the
divergence as a finding and checks it is still a subset of `{propext, Classical.choice,
Quot.sound}` before proceeding.

**Scope Hypothesis — measured outcome**: CONFIRMED exactly. `#print axioms closeBuilderBox`
emits `[propext, Quot.sound]`, with no `Lean.ofReduceBool` and nothing outside the permitted set.
The three new `CloseTest.lean` fixtures also compile WITHOUT `noncomputable`, as the plan's
`noncomputable` task predicted, which is the second half of the same measurement: the builder
route reaches `tautologyDerivableFc'` on no path.

**Tier Justification**: `interface` for the same reason as Phase 1 — the scoped build of
`CloseTest`, `ErrorTest` and `AxiomAuditTest` is the check that observes every `#guard_msgs` pin
this phase adds or could break, and nothing outside those three modules plus the one declared
generated file changes.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` - the new non-propositional fixtures and
  the two corrected docstring sections
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` - the one new pinned profile row and
  its docstring note
- `typst/generated/status.typ` - coupled generated surface: `tests-line-count` moves with this
  phase's Lean lines, and the pre-commit hook blocks on drift, so it is regenerated and staged in
  this phase. The two markdown inventory blocks declared in Phase 1 are **not** affected by this
  phase: the only registered blocks over these paths would be under `Tests/`, and the single
  `Tests/` inventory block covers `Tests/BimodalToolsTest` (checked at plan time)

**Verification**:
- The scoped build above completes with `exit_status=0`; every `#guard_msgs` in the three modules
  passes, which includes `ErrorTest.lean`'s three refusal pins unchanged.
- `git diff --stat -- Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` is empty.
- The new audit row's `#print axioms` output contains neither `Lean.ofReduceBool` nor any axiom
  outside `{propext, Classical.choice, Quot.sound}`.
- At least one new fixture's goal has a `□` or an `allFuture` outside the scope of any
  implication-only skeleton — i.e. is not closable by the propositional arm — demonstrated by the
  pre-change refusal check in this phase's second task.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 3: The Classification Table and the Guide's Three Corrections [COMPLETED]

**Goal**: the guide's closing page classifies every decision procedure and states the two-arm
closer accurately.

**Tasks**:

- [x] Add the per-entry-point classification table to
      `docs/user-guide/proof-mode/closing.md`, with the four columns the milestone gate names —
      **Returns** (the declared result type), **Term-reachable** (whether a proof term can consume
      it with no compiled-evaluation oracle and no new axiom), **Fragment**, **Language** — and one
      row per entry point, not per module. Keep the two first columns separate: folding them would
      make the table assert that `findProofCombined` is usable, which is measured false.
- [x] State the dividing line in prose above the table: a `def` returning `Option Data` is
      consumable by `(·).get (by rfl)` iff its recursion is structural; a `termination_by`
      definition compiles to `WellFounded.fix`, which the kernel does not unfold, so the `Option`
      never reduces to a constructor; and `decide`'s "stuck at the `Decidable` instance" message is
      what distinguishes this from a heartbeat budget problem.
- [x] State the TM⁺ answer as the measurement it is: `PlusDerivationTree` occurs zero times under
      `FormalSystem/Metalogic/Decidability/`, and the three TM⁺ subtrees are refutation-semantic by
      their own READMEs' accounts, so no procedure serves a TM⁺ goal and the existing refusal
      stands for an unchanged reason.
- [x] Correct the page's title, which claims the closer is propositional-only.
      *(deviation: altered — a FOURTH false claim was found and corrected, beyond the three the
      plan named. The page's "Compare: `⊢ A.box.imp A` is not closed here, because the step from
      `□A` to `A` is a modal rule, not a propositional one" is now false: the builder arm matches
      `□A → A` as the modal T axiom instance through `matchAxiom`, and a `#guard_msgs` probe
      pinning the refusal FAILED with an empty actual, so the goal closes. Both that goal and
      `[A.box] ⊢ A` were added as builder-arm capability examples instead, and a genuinely
      refused pair — `[A.box, B.box] ⊢ (A.and B).box`, refused by both arms and provable with
      `lmodal_intro`/`lsplit`/`lmodal_use` — replaces it as the limitation example. Both were
      measured. Also corrected: the page wrote `A.not.not` for a member that is actually
      `A.neg.neg`.)*
- [x] Correct the `lclose` effect row in the command table to name both arms and their order.
- [x] Correct the sentence in "The three refusals" that reads *"including every leaf that needs a
      modal or temporal step"*, and the "Modal and temporal subformulas are opaque" section, which
      is now true of the propositional arm only. The refusal **count** stays three.
- [x] Add a short subsection for the builder arm: the fragment it covers (the union of five
      strategies, stated as the union it is rather than as a characterized class), the measured
      fuel figure 60 with the measurements beside it, the lighter axiom profile Phase 2 pins, and
      the honest limitation that the `maxDistinctLeaves` ceiling fires before either arm, so a
      ≥16-leaf goal is refused even where the builder could close it.
- [x] Add a `## Fixtures must be noncomputable` carve-out: the keyword is required of the
      propositional arm's fixtures and not of the builder arm's, with the reason (the builder route
      does not reach `tautologyDerivableFc'`).
- [x] Keep every relative link in the page resolving, and add no slash-shaped source path that does
      not exist on disk.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `local` rather than `prose` because this phase's edit does have a
mechanical covering check — `check-module-invariants.sh` C12 (slash-shaped source paths resolve)
and C13 (relative markdown links resolve) range over `docs/` — and `local` rather than `interface`
because no Lean line moves, so neither generated Lean surface is touched and no test module can
observe this edit (the pre-commit counts hook fires only when the staged set touches a `.lean`
path, checked at plan time).

**Files to modify**:
- `docs/user-guide/proof-mode/closing.md` - the classification table, the reachability prose, the
  TM⁺ measurement, and the four corrections

**Verification**:
- `bash .claude/scripts/verify-touched.sh --task-dir specs/966_proof_mode_decision_procedure_leaf_closers --session sess_1796069617_4e0fde_966 --dispatch-seq 5 docs/user-guide/proof-mode/closing.md`
  reports its own narrowed verdict; an `OWED` or `NO-SUITE-BY-CLASS` classification for a markdown
  path is the expected outcome, not a failure, and the owed record it writes is the honest
  accounting.
- Every relative link in the edited page resolves on disk (`C12`/`C13`'s own predicate, checked
  per-file rather than as a repo-wide absolute: the full
  `bash scripts/check-module-invariants.sh` run was **not** measured at the starting commit, so a
  bare "the gate passes" criterion is not available here).

**Measured outcome**:
- Per-file C12/C13 predicate re-implemented and run over the edited page: zero unresolved
  relative markdown links, and zero unresolved slash-shaped source paths matching C12's own
  `\b(?:FormalSystem|Boneyard|Tests|Logos|Bimodal)/…` regex (read from the script). The
  subtree names the new table uses (`WitnessFamily/`, `Verified/`, …) do not match that regex
  and are therefore out of C12's scope; each was nonetheless confirmed to exist under
  `FormalSystem/Metalogic/Decidability/`, and a sentence above the table now states that the
  left column is read inside that directory.
- The page states exactly three refusals and quotes all three byte-identically with
  `ErrorTest.lean`'s pins (compared line by line).
- No row of the classification table asserts term-reachability for `findProofCombined`,
  `extractProof`, `enhancedSearch`, `boundedSearchWithProof`, `buildTableau`, or any
  `DecisionProcedure` entry point. `buildTableau` has no row of its own; it is named in
  `extractProof`'s and `DecisionProcedure.decide`'s Term-reachable cells as the reason both are
  unreachable.
- `PlusDerivationTree` occurrences under `FormalSystem/Metalogic/Decidability/`: **0**,
  re-measured rather than inherited.
- `verify-touched.sh … docs/user-guide/proof-mode/closing.md` classified the path **OWED**
  ("no map row and no class row; ran the --cost-class free fallback set") and wrote the record to
  this task's own `records/full-sweep-owed.jsonl`. That fallback battery reported 4 failing
  suites, all pre-existing and none naming a path this task touched; see `issues.jsonl`.
- The page states exactly three refusals and quotes each message byte-identically with
  `ErrorTest.lean`'s pins.
- No row of the classification table asserts term-reachability for `findProofCombined`,
  `extractProof`, `enhancedSearch`, `boundedSearchWithProof`, `buildTableau`, or any
  `DecisionProcedure` entry point.

---


#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| The `docs/development/proof-mode-cost-baseline.md` refresh (pin + every figure the re-measurement moves) | The staleness PREDATES this task by nine surface-moving commits from tasks 953 and 956, so every moved figure is mostly their drift, not this task's. A PARTIAL refresh is the worst outcome by the document's own standard ("a figure measured against different code is worse than no figure"), and a full one additionally requires re-deriving the 109-positive-script denominator and five per-module non-mirrored counts in the acceptance-corpus prose — a separate derivation. The script is in no `.github/workflows/` file, not in `scripts/verify-all.sh` and in no `.githooks/` hook (all three re-checked this dispatch), so a stale pin is a refusal to measure rather than a wrong figure. | `proof-mode-cost-baseline.sh` exits 3 with `pinned ae5f0158af33…` vs current surface head; `git log --oneline ae5f0158..e19d084ed -- <surface>` lists 9 commits from tasks 953/956. A FULL measurement run was nonetheless completed (exit 0, 75 records, `--pin`/`--stamp-commit dde4421a8` `--stamp-date 2026-12-01`) and every new figure is recorded in `issues.jsonl` for whoever discharges it: `lintro` law `5n² + 27n + 41`, nested-rewrite delta `+924`, corpus 49 scripts, term min/median/max `15/467/9641`, heartbeats `29/124/791`, axiom buckets 18/26/5. |
| `FormalSystem/Automation/ProofMode/README.md`'s `Close.lean` *description* text (only its generated `Lines` figure was updated) | The file is in concurrent sibling 953's declared `file_scope`, and this plan's own Decision 4 takes exactly this posture for sibling-territory descriptive text: leave the one-line update to whichever record owns the file next rather than manufacturing a territory overlap the orchestrator's admission avoided. | Dispatch `## Territory` block; plan Decision 4. The row now reads `\| Close.lean \| 359 \| Propositional leaf closing …` — figure current, description narrow. Named under Follow-ups in the summary. |

**Scope Hypothesis — measured outcome**: CONFIRMED exactly. `--emit-inventory` reported
`rewrote 2 file(s)` — `README.md` and `FormalSystem/Automation/ProofMode/README.md`, precisely the
two of the four harvested ancestor-chain READMEs the hypothesis named. `FormalSystem/README.md`
and `FormalSystem/Automation/README.md` did not drift. The run did **not** touch the sibling's two
foreign files either (`md5sum -c` on `docs/README.md` and `docs/development/README.md`: both OK
before and after), so no sibling drift was pulled into this task's commit.
**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: the builder route's axiom profile is `[propext, Quot.sound]` — lighter than
`lclose`'s propositional `[propext, Classical.choice, Quot.sound]`, and a subset of the project's
permitted set with no `Lean.ofReduceBool`. This is a hypothesis about a measurement, not a fact to
assert: the implementer pins whatever `#print axioms` emits and, if it differs, records the
divergence as a finding and checks it is still a subset of `{propext, Classical.choice,
Quot.sound}` before proceeding.

**Scope Hypothesis — measured outcome**: CONFIRMED exactly. `#print axioms closeBuilderBox`
emits `[propext, Quot.sound]`, with no `Lean.ofReduceBool` and nothing outside the permitted set.
The three new `CloseTest.lean` fixtures also compile WITHOUT `noncomputable`, as the plan's
`noncomputable` task predicted, which is the second half of the same measurement: the builder
route reaches `tautologyDerivableFc'` on no path.

**Tier Justification**: `interface` for the same reason as Phase 1 — the scoped build of
`CloseTest`, `ErrorTest` and `AxiomAuditTest` is the check that observes every `#guard_msgs` pin
this phase adds or could break, and nothing outside those three modules plus the one declared
generated file changes.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` - the new non-propositional fixtures and
  the two corrected docstring sections
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` - the one new pinned profile row and
  its docstring note
- `typst/generated/status.typ` - coupled generated surface: `tests-line-count` moves with this
  phase's Lean lines, and the pre-commit hook blocks on drift, so it is regenerated and staged in
  this phase. The two markdown inventory blocks declared in Phase 1 are **not** affected by this
  phase: the only registered blocks over these paths would be under `Tests/`, and the single
  `Tests/` inventory block covers `Tests/BimodalToolsTest` (checked at plan time)

**Verification**:
- The scoped build above completes with `exit_status=0`; every `#guard_msgs` in the three modules
  passes, which includes `ErrorTest.lean`'s three refusal pins unchanged.
- `git diff --stat -- Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` is empty.
- The new audit row's `#print axioms` output contains neither `Lean.ofReduceBool` nor any axiom
  outside `{propext, Classical.choice, Quot.sound}`.
- At least one new fixture's goal has a `□` or an `allFuture` outside the scope of any
  implication-only skeleton — i.e. is not closable by the propositional arm — demonstrated by the
  pre-change refusal check in this phase's second task.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 3: The Classification Table and the Guide's Three Corrections [COMPLETED]

**Goal**: the guide's closing page classifies every decision procedure and states the two-arm
closer accurately.

**Tasks**:

- [x] Add the per-entry-point classification table to
      `docs/user-guide/proof-mode/closing.md`, with the four columns the milestone gate names —
      **Returns** (the declared result type), **Term-reachable** (whether a proof term can consume
      it with no compiled-evaluation oracle and no new axiom), **Fragment**, **Language** — and one
      row per entry point, not per module. Keep the two first columns separate: folding them would
      make the table assert that `findProofCombined` is usable, which is measured false.
- [x] State the dividing line in prose above the table: a `def` returning `Option Data` is
      consumable by `(·).get (by rfl)` iff its recursion is structural; a `termination_by`
      definition compiles to `WellFounded.fix`, which the kernel does not unfold, so the `Option`
      never reduces to a constructor; and `decide`'s "stuck at the `Decidable` instance" message is
      what distinguishes this from a heartbeat budget problem.
- [x] State the TM⁺ answer as the measurement it is: `PlusDerivationTree` occurs zero times under
      `FormalSystem/Metalogic/Decidability/`, and the three TM⁺ subtrees are refutation-semantic by
      their own READMEs' accounts, so no procedure serves a TM⁺ goal and the existing refusal
      stands for an unchanged reason.
- [x] Correct the page's title, which claims the closer is propositional-only.
      *(deviation: altered — a FOURTH false claim was found and corrected, beyond the three the
      plan named. The page's "Compare: `⊢ A.box.imp A` is not closed here, because the step from
      `□A` to `A` is a modal rule, not a propositional one" is now false: the builder arm matches
      `□A → A` as the modal T axiom instance through `matchAxiom`, and a `#guard_msgs` probe
      pinning the refusal FAILED with an empty actual, so the goal closes. Both that goal and
      `[A.box] ⊢ A` were added as builder-arm capability examples instead, and a genuinely
      refused pair — `[A.box, B.box] ⊢ (A.and B).box`, refused by both arms and provable with
      `lmodal_intro`/`lsplit`/`lmodal_use` — replaces it as the limitation example. Both were
      measured. Also corrected: the page wrote `A.not.not` for a member that is actually
      `A.neg.neg`.)*
- [x] Correct the `lclose` effect row in the command table to name both arms and their order.
- [x] Correct the sentence in "The three refusals" that reads *"including every leaf that needs a
      modal or temporal step"*, and the "Modal and temporal subformulas are opaque" section, which
      is now true of the propositional arm only. The refusal **count** stays three.
- [x] Add a short subsection for the builder arm: the fragment it covers (the union of five
      strategies, stated as the union it is rather than as a characterized class), the measured
      fuel figure 60 with the measurements beside it, the lighter axiom profile Phase 2 pins, and
      the honest limitation that the `maxDistinctLeaves` ceiling fires before either arm, so a
      ≥16-leaf goal is refused even where the builder could close it.
- [x] Add a `## Fixtures must be noncomputable` carve-out: the keyword is required of the
      propositional arm's fixtures and not of the builder arm's, with the reason (the builder route
      does not reach `tautologyDerivableFc'`).
- [x] Keep every relative link in the page resolving, and add no slash-shaped source path that does
      not exist on disk.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `local` rather than `prose` because this phase's edit does have a
mechanical covering check — `check-module-invariants.sh` C12 (slash-shaped source paths resolve)
and C13 (relative markdown links resolve) range over `docs/` — and `local` rather than `interface`
because no Lean line moves, so neither generated Lean surface is touched and no test module can
observe this edit (the pre-commit counts hook fires only when the staged set touches a `.lean`
path, checked at plan time).

**Files to modify**:
- `docs/user-guide/proof-mode/closing.md` - the classification table, the reachability prose, the
  TM⁺ measurement, and the four corrections

**Verification**:
- `bash .claude/scripts/verify-touched.sh --task-dir specs/966_proof_mode_decision_procedure_leaf_closers --session sess_1796069617_4e0fde_966 --dispatch-seq 5 docs/user-guide/proof-mode/closing.md`
  reports its own narrowed verdict; an `OWED` or `NO-SUITE-BY-CLASS` classification for a markdown
  path is the expected outcome, not a failure, and the owed record it writes is the honest
  accounting.
- Every relative link in the edited page resolves on disk (`C12`/`C13`'s own predicate, checked
  per-file rather than as a repo-wide absolute: the full
  `bash scripts/check-module-invariants.sh` run was **not** measured at the starting commit, so a
  bare "the gate passes" criterion is not available here).

**Measured outcome**:
- Per-file C12/C13 predicate re-implemented and run over the edited page: zero unresolved
  relative markdown links, and zero unresolved slash-shaped source paths matching C12's own
  `\b(?:FormalSystem|Boneyard|Tests|Logos|Bimodal)/…` regex (read from the script). The
  subtree names the new table uses (`WitnessFamily/`, `Verified/`, …) do not match that regex
  and are therefore out of C12's scope; each was nonetheless confirmed to exist under
  `FormalSystem/Metalogic/Decidability/`, and a sentence above the table now states that the
  left column is read inside that directory.
- The page states exactly three refusals and quotes all three byte-identically with
  `ErrorTest.lean`'s pins (compared line by line).
- No row of the classification table asserts term-reachability for `findProofCombined`,
  `extractProof`, `enhancedSearch`, `boundedSearchWithProof`, `buildTableau`, or any
  `DecisionProcedure` entry point. `buildTableau` has no row of its own; it is named in
  `extractProof`'s and `DecisionProcedure.decide`'s Term-reachable cells as the reason both are
  unreachable.
- `PlusDerivationTree` occurrences under `FormalSystem/Metalogic/Decidability/`: **0**,
  re-measured rather than inherited.
- `verify-touched.sh … docs/user-guide/proof-mode/closing.md` classified the path **OWED**
  ("no map row and no class row; ran the --cost-class free fallback set") and wrote the record to
  this task's own `records/full-sweep-owed.jsonl`. That fallback battery reported 4 failing
  suites, all pre-existing and none naming a path this task touched; see `issues.jsonl`.
- The page states exactly three refusals and quotes each message byte-identically with
  `ErrorTest.lean`'s pins.
- No row of the classification table asserts term-reachability for `findProofCombined`,
  `extractProof`, `enhancedSearch`, `boundedSearchWithProof`, `buildTableau`, or any
  `DecisionProcedure` entry point.

---

### Phase 4: Generated-Surface Reconciliation and Final Verification [COMPLETED WITH EXCLUSIONS]

**Goal**: the two non-commit-blocking generated inventory blocks are current, the cost baseline's
pin is dealt with honestly, and the task's own touched paths verify.

**Tasks**:

- [ ] `git status --short` first, and `git log --oneline -5`, to establish what in the tree is this
      task's and what a sibling's before regenerating anything.
- [ ] Run `bash scripts/check-module-invariants.sh --emit-inventory`. It rewrites **every**
      registered block repo-wide, so afterwards run `git status --short` again and stage only
      whichever of the four harvested ancestor-chain READMEs actually drifted, by explicit path
      (expected: the root `README.md` and `FormalSystem/Automation/ProofMode/README.md`; see this
      phase's Scope Hypothesis). Re-read `FormalSystem/Automation/ProofMode/README.md` immediately
      before staging: it is in sibling 953's declared `file_scope`.
- [ ] If a third markdown file shows as drifted, do not stage it, do not revert it, and report it:
      it is a sibling's drift, not this task's. Record it with
      `bash .claude/scripts/issue-record.sh --task-dir specs/966_proof_mode_decision_procedure_leaf_closers --kind issue --class "concurrency/territory" --severity minor --what-happened "..." --phase implement --dispatch-seq 5`.
- [ ] Confirm `bash scripts/check-module-invariants.sh --emit-inventory --check` reports
      `PASS INV`.
- [ ] Run `bash scripts/proof-mode-cost-baseline.sh`. A stale-baseline report (exit 3) is
      **expected**, because `FormalSystem/Automation/ProofMode` is part of the script's measured
      surface and Phase 1 moved it — treat it as expected work, never as a regression. Refresh by
      the script's own documented route (a full measurement run, then the `Measured surface commit`
      pin in `docs/development/proof-mode-cost-baseline.md` and any figure the run moves). Do
      **not** set the pin with `--pin <sha>` alone without re-measuring: that would leave figures
      measured against different code looking like current measurements, which the script's own
      header calls worse than no figure.
- [ ] Bound that measurement run: detach it as a shell-level background job and block on it with
      the bounded single-call idiom (see `context/patterns/bounded-build-waiter.md`), hard timeout
      900s. If it does not finish, leave the baseline stale, record it as owed via
      `issue-record.sh`, and state it explicitly in the completion summary. The script is in no
      `.github/workflows/` file, not in `scripts/verify-all.sh`, and in no `.githooks/` hook (all
      three checked at plan time), so a stale pin is owed work, not a red gate.
- [ ] Run the task-scoped touched-path verification:
      `bash .claude/scripts/verify-touched.sh --task-dir specs/966_proof_mode_decision_procedure_leaf_closers --session sess_1796069617_4e0fde_966 --dispatch-seq 5`.
- [ ] Run the full-project build once as the last Lean check:
      `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build`, detached and blocked
      on with the bounded idiom.
- [ ] Defer the complete gate battery to the orchestration close rather than invoking it as this
      phase's own criterion; record in the summary which gates this phase measured directly.

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Scope Hypothesis**: `plan-file-scope-harvest.sh` appends the whole ancestor chain of
generated-inventory READMEs for a touched Lean path, so four are in this plan's harvested
`file_scope`: the root `README.md`, `FormalSystem/README.md`, `FormalSystem/Automation/README.md`
and `FormalSystem/Automation/ProofMode/README.md`. The hypothesis is that exactly **two** of them
drift from this task's own edits — the root block's live-lines figures
(`dir=FormalSystem rows=totals`) and the ProofMode block's per-file `Lines` row for `Close.lean`
(195 at the starting commit) — because the `dir=FormalSystem/Automation` block renders
`ProofMode/` with `—` rather than a line count, and the `dir=FormalSystem rows=loose` block lists
top-level loose `.lean` files only, in neither of which `Close.lean` appears (both read at plan
time). Confirm by `git status --short` after `--emit-inventory`, not by assumption: stage every
one of those four that actually drifted and only those. A drifted file outside that set of four
is a sibling's and stays unstaged and reported.

**Files to modify**:
- `README.md` - regenerate the `dir=FormalSystem rows=totals` inventory block
- `FormalSystem/Automation/ProofMode/README.md` - regenerate the
  dir=FormalSystem/Automation/ProofMode inventory block (sibling 953's declared territory —
  re-read immediately before writing, stage only this hunk)
- `docs/development/proof-mode-cost-baseline.md` - refresh the `Measured surface commit` pin and
  any figure the re-measurement moves
- `data/proof-mode-diagnostics.jsonl` - the re-measured dataset
- `data/proof-mode-diagnostics_metadata.json` - its sidecar

**Verification**:
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`. Measured
  green at the starting commit (`PASS INV`, exit 0), so an absolute criterion is honest.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, 0 uncovered, with the
  same 201 in-scope sites measured at the starting commit.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` reports
  `exit_status=0`.
- `bash .claude/scripts/verify-touched.sh --task-dir … --session … --dispatch-seq 5` completes and
  its verdict is recorded verbatim in the summary, including any `OWED` classification and the
  record it writes under `records/full-sweep-owed.jsonl`.
- **Scoped, not absolute, for the remaining battery**: `scripts/verify-all.sh` was **not** measured
  at the starting commit (only three of its sub-checks were: `check-proof-mode-error-coverage.sh`,
  `typst-sync-check.sh --counts-only`, and `check-module-invariants.sh --emit-inventory --check`,
  all green). Its other checks are therefore read **per-check against the pre-task commit
  `27d549607`**: a finding that names none of this task's touched paths is a recorded pre-existing
  baseline finding, not a blocker, and is not grounds to edit an out-of-scope file to force an
  absolute pass.
- **Deferral, stated explicitly**: this phase's own in-dispatch obligation is the scoped
  touched-path check above plus this deferral. The complete gate set is owed once per
  `/orchestrate` invocation and is discharged at the orchestration close, never forgiven and never
  invoked here as an independent full battery.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no theorem deliverable, so it declares zero Lean goals. Its Lean artifacts are an
elaborator arm and two `MetaM`-valued helpers in `Close.lean` (meta code, whose content is a
tactic's behaviour rather than a stated proposition), three or more `example` acceptance fixtures
whose bodies are tactic scripts, and one `#print axioms` audit mirror whose assertion lives in its
`#guard_msgs` pin rather than in its signature. None of them states a proposition a signature pin
could protect, and the property that actually matters — that the new fixtures' goals are ones the
pre-change closer refuses — is enforced by Phase 2's second task and by the phase's own
verification criteria, which is both narrower and stronger than a signature snapshot. The
rationale is Decision 5 below.

## Decisions

1. **The builder arm is a fallback, and the ordering is forced rather than preferred.** Two
   independent pins rule out putting it first: `ErrorTest.lean`'s three byte-pinned messages and
   `AxiomAuditTest.lean`'s three pinned profiles, which would drop from
   `[propext, Classical.choice, Quot.sound]` to `[propext, Quot.sound]` if the three existing rows
   were rerouted. The dispatch's "existing acceptance tests must keep passing unchanged" is the
   third.
2. **No new diagnostic site.** The arm re-throws the existing non-tautology message verbatim when
   the builder declines, which is already the message those goals receive today. The measured
   absence of a heartbeat ceiling on the builder (fuel is the binding limit) removes the only
   candidate for a new refusal, and reusing the existing site keeps
   `check-proof-mode-error-coverage.sh` green with no manifest row and no new `#guard_msgs`
   fixture.
3. **Rows are added to the three existing test files; no new test file is created.** Adding a new
   file under `Tests/BimodalTest/Automation/ProofMode/` would require editing
   `Tests/BimodalTest/Automation/ProofModeTest.lean` to satisfy the error-coverage gate's
   import-closure assertion, and that aggregator is in concurrent sibling 953's declared
   `file_scope`.
4. **`docs/user-guide/derivation-proof-mode.md`'s index bullet is left alone.** The
   page's own H1 is retitled in Phase 3, but the index link text that names it
   (`docs/user-guide/derivation-proof-mode.md:51`) is in sibling 953's declared `file_scope`, and
   `check-module-invariants.sh` C12/C13 check link *resolution*, not title agreement (checked at
   plan time), so the link keeps resolving. The one-line link-text update is deliberately left as
   follow-up work for whichever record owns that file next, rather than manufacturing a territory
   overlap the orchestrator's admission avoided.
5. **Zero Lean goals is declared deliberately, not by omission.** See the
   `## Lean Challenge Statements` section above for the full rationale. The predecessor record
   that built this closer declared zero goals on the same grounds, for the same kinds of artifact.
6. **The `maxDistinctLeaves` ceiling keeps its position, ahead of both arms.** Moving the builder
   attempt in front of it would change the message a ≥16-leaf goal receives and break
   `ErrorTest.lean`'s pinned 16-leaf refusal; the pinned goal (`f1 → ⋯ → f16`) is not
   builder-closable anyway. The resulting limitation — a ≥16-leaf goal is refused even where the
   builder could close it — is recorded in the guide rather than engineered around.
7. **Fuel 60 is recorded as a measurement, not a constant to trust.** It is stated with the
   measurements beside it, the way `maxDistinctLeaves` records its own ceiling, so a later reader
   on a different toolchain can re-derive rather than inherit it.

## Testing & Validation

- [x] `BimodalTest.Automation.ProofMode.CloseTest`, `ErrorTest` and `AxiomAuditTest` all build
      green, with every `#guard_msgs` passing (measured: `exit_status=0`, **811** jobs; the
      pre-change baseline re-measured at this dispatch's HEAD `e19d084ed` was `exit_status=0`,
      779 jobs — not the plan's 761 at `27d549607`).
- [x] `ErrorTest.lean` is byte-unchanged and its three refusal pins still fire.
- [x] `AxiomAuditTest.lean`'s three existing profiles are byte-unchanged.
- [x] At least one modal and one temporal non-propositional leaf close through the new arm, each a
      goal the pre-change closer refuses.
- [x] No `native_decide`, no `Lean.ofReduceBool`, and no axiom outside
      `{propext, Classical.choice, Quot.sound}` anywhere in the new code or its pinned profiles.
- [x] `bash scripts/check-proof-mode-error-coverage.sh` — `RESULT: PASS`, 0 uncovered, **210**
      sites (139 COVERED, 70 UNREACHABLE, 1 DYNAMIC). The plan's 201 predates nine sites added
      between its starting commit and this dispatch's HEAD; the 0-uncovered verdict is absolute.
- [x] `bash scripts/typst-sync-check.sh --counts-only` — `MISMATCH_COUNT=0`.
- [x] `bash scripts/check-module-invariants.sh --emit-inventory --check` — `PASS INV`.
- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` — `exit_status=0`.
- [x] `bash .claude/scripts/verify-touched.sh --task-dir … --session … --dispatch-seq 12` — verdict
      recorded verbatim (`85 passed, 4 failed (0 expected, 4 NEW), 10 skipped, 99 total`;
      `touched-path narrowed via verify-touched.sh, NOT a full-battery pass`), with four OWED
      classifications written to `records/full-sweep-owed.jsonl` and the four failing suites
      established as pre-existing findings naming none of this task's paths. `--dispatch-seq` is
      12, not the 5 the plan wrote at planning time.

## Artifacts & Outputs

- `FormalSystem/Automation/ProofMode/Close.lean` — the ground reifier, the substitution builder,
  `builderFuel`, the builder fallback arm, and three corrected docstrings.
- `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` — new non-propositional acceptance rows.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — one new pinned axiom profile.
- `docs/user-guide/proof-mode/closing.md` — the per-entry-point classification table and the four
  corrections.
- `typst/generated/status.typ`, `README.md`, `FormalSystem/Automation/ProofMode/README.md` —
  regenerated coupled surfaces.
- `docs/development/proof-mode-cost-baseline.md`, `data/proof-mode-diagnostics.jsonl`,
  `data/proof-mode-diagnostics_metadata.json` — refreshed cost baseline, or a recorded owed item.
- `specs/966_proof_mode_decision_procedure_leaf_closers/summaries/01_decision-procedure-leaf-closers-summary.md`
  — the completion summary.

## Rollback/Contingency

- **Per-phase**: every phase commits per green sub-step, so reverting one phase is
  `git revert` of its own commits; no phase leaves a half-applied edit.
- **Phase 1 fails to produce a reducing term**: if the `Option.get` proof cannot be built as an
  ascribed `Eq.refl` (for instance because `Option.get`'s hypothesis shape differs on this
  toolchain), do not substitute `by decide` or `native_decide` — `by decide` was measured stuck on
  the search procedures and `native_decide` is a hard stop. Try the `by rfl` route through
  `elabTermEnsuringType` with the postponement hazard the module docstring records explicitly
  checked (confirm the assigned term holds no placeholder), and if neither works, mark the phase
  `[BLOCKED]`, record the goal state reached, and escalate. Do not weaken the arm to a semantic
  step.
- **The transport is not defeq after all**: if `substF σ φ₀` does not land definitionally on the
  schematic target for some goal shape, the fallback is the generated library's own route — a
  `simp only [substF, …, reduceIte]` rewrite, as `BimodalLib/Theorems/Enumerated/Base.lean` uses —
  but that is a plan deviation on a `.lean` file, so mark the phase `[BLOCKED]` and raise it
  rather than substituting silently (`.claude/rules/plan-compliance.md`).
- **A sibling's commit or build appears mid-phase**: stop, check `git log` to confirm the work is
  not this task's, and report it rather than proceeding or dismissing it
  (`context/contracts/territory.md`, Cross-Task Territory).
- **Whole-task rollback**: `bash .claude/scripts/git-snapshot.sh 966` first (the reverting default
  form is for a genuine rollback only), then revert this task's commits. For an ordinary defensive
  checkpoint before the Phase 1 elaborator edit, use `--no-revert` instead.
