# Implementation Summary: Task #969

- **Task**: 969 - proof_mode_views_tier
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T03:19:30Z
- **Completed**: 2026-11-28T08:05:00Z
- **Effort**: ~4.8 hours
- **Dependencies**: None hard. Sequencing (`proof_mode_split_shared_test_and_guide_files`, `proof_mode_views_report_swallowed_view_error`, `connective_signature_layer_shared_primitives`) all satisfied on `dev/m7-ladder-continuation`.
- **Artifacts**: plans/01_views-tier-completion.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The proof-mode views tier is complete at its measured location, `FormalSystem/Tactic/FormulaViews.lean`,
below the derivation tactics and importing none of them. All seven planned phases landed, each
closed on a green whole-library build. Every defined operator of TM and TM⁺ now has a registered
fold and unfold with a round-trip test in each direction; the registry holds **60 rows over 34
registration lines**, covering 29 of `Formula`'s 30 measured defined operators and 31 of
`PlusFormula`'s 32, the one gap in each being `reflectTime`. A views-only test module pins
`#print axioms` at *does not depend on any axioms*, three `run_elab` checks pin the registry
against the operator tables, negative tests pin both `throwError` messages, and
`docs/user-guide/formula-views.md` states the tier boundary.

## What Changed

### The signature and the two syntax modules

- `FormalSystem/Syntax/Connectives.lean` — new `abbrev Sig.iff`, making the biconditional a
  signature operator.
- `FormalSystem/Syntax/Formula.lean` — new `def Formula.iff`; **20** `_expand` theorems (4 refiled
  from the tactic module, 16 new), each immediately after the operator it expands, each `rfl`.
- `FormalSystem/PlusLanguage/Formula.lean` — `PlusFormula.iff` restated through `sig%`; **22**
  `_expand` theorems (5 refiled, 17 new), each `rfl`.
- `FormalSystem/Theorems/ModalS5.lean` — `def iff` deleted; its four code sites and two prose
  sites repointed at `Formula.iff`.
- `FormalSystem/Theorems/{ModalS4,Interaction}.lean`,
  `Tests/BimodalTest/Theorems/{ModalS4Test,ModalS5Test}.lean` — twelve further `iff` sites
  repointed; two `open ... (iff)` lines deleted.

### The views tier

- `FormalSystem/Tactic/FormulaViews.lean` — the `register_lview_sig` command, which resolves an
  operator's expansion equation at each formula type of the signature and registers it once per
  type that has one; `coreViews` and the `TM`/`TMPlus` namespaces deleted, so `allViews` reads the
  environment extension alone; an optional `(occs := ...)` clause on both tactics, threaded as a
  `Lean.Meta.Rewrite.Config` through `applyView`; `allViews` promoted to a public
  `registeredViews`; and `viewIsLinear`.
- `FormalSystem/Tactic/TemporalFormulaViews.lean` — rewritten as registrations only: 34
  `register_lview_sig` lines, replacing 20 `register_lview` lines and two private equations.
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` — new views-only test module: **84 round-trip
  examples**, 5 occurrence-selection tests, 2 `#guard_msgs` negative tests, 3 `run_elab`
  agreements, 3 `#print axioms` assertions.

### Collateral repairs this task's own edits forced

- Eight `FormalSystem/Metalogic/**` modules — 21 `Syntax/Formula.lean:NNN` citations repointed
  after inserting 33 theorems shifted their targets.
- `docs/user-guide/formula-views.md` (new), `docs/user-guide/README.md`,
  `docs/user-guide/derivation-proof-mode.md`, `records/proof-mode.md`,
  `records/proof-mode-architecture.md`, five `README.md` inventory blocks, `BimodalLib/INDEX.md`,
  `typst/generated/status.typ`.

## Decisions

- **All 34 registration lines live in `TemporalFormulaViews.lean`, none in `FormulaViews.lean`.**
  Measured impossible there: a standalone probe of `initialize` + `SimplePersistentEnvExtension` +
  a consuming command in one file aborts with ``cannot evaluate `[init]` declaration in the same
  module``. This is also the latent reason the pre-existing code used a static `coreViews` array
  rather than its own `register_lview`.
- **A round-trip example without `guard_target =ₛ` is vacuous**, so every one carries it. Measured:
  `example (p : Formula → Prop) (A : Formula) (h : p A.neg.box.neg) : p A.diamond := h` compiles
  with no tactic at all — a folded formula and its expansion are definitionally equal, so
  `exact h` alone cannot witness that the tactic fired.
- **The positional form is an occurrence index, not a named label.** A named label needs the object
  formula extracted from the goal, a judgment-level notion in the derivation tier.
- **Deliverable 3 is three checked agreements plus an exported linearity predicate**, not a
  derivation of `FormulaPositions.viewOperators` from the registry: widening
  `formulaViewOperators` fails `run_elab validateRewriteAdapters` in the derivation tier until a
  `Congruence` theorem exists per new position label.
- **Every expansion equation is `rfl`.** No `sorry`, no axiom, no deferral anywhere.

## Plan Deviations

- **Phase 1 Scope Hypothesis falsified on both halves** (3 in-file `iff` sites → 4; 0 external →
  12 across 4 files). Cause: every external reader reaches the declaration through an `open`, and
  a qualified-name grep (`git grep 'ModalS5\.iff'`) is structurally blind to that. The phase-end
  FULL build caught it while the scoped `ModalS5` build was green.
- **Phase 2 altered**: the four core `register_lview_sig` lines moved to `TemporalFormulaViews.lean`
  (14 lines there, not 10 + 4), forced by the `[init]`-same-module restriction above. All three
  invariants the step states are preserved and no lemma or decomposition changed.
- **Phases 3 and 4 altered, `top_expand` only**: the pinned statement
  `Formula.top = sig% Sig.top` **does not elaborate anywhere** — *typeclass instance problem is
  stuck / `HasImp ?m.1`*, measured inside `Formula.lean`, in a fresh importing module, and in the
  snapshotted `Challenge.lean` itself. `Sig.top` is the only nullary signature operator, so its
  implicit `L` has no argument to come from. Shipped `sig% Sig.top (L := Formula)`, the form Lean's
  own error hint recommends, measured to have a type identical to `(sig% Sig.top : Formula)`.
- **Phase 7, two Challenge identifiers renamed**: `Will_expand` → `Will.expand` and
  `Could_expand` → `Could.expand`. `check-module-invariants.sh` check C23 rejects an `Uppercase_x`
  declaration name and names the required form itself. The `UPPER_ALLOW` exemption route was
  examined and rejected as unjustifiable under the gate's own three documented classes. The
  propositions are unchanged and still `rfl`; `register_lview_sig` was taught to resolve
  `T.op.expand` beside `T.op_expand`. See **Challenge snapshot** below.
- `typst-sync-check.sh --fix` reported nothing to fix in Phases 1-4, so the plan's risk row
  predicting that the first Lean edit necessarily drifts `status.typ` is measured false for those
  phases; it did drift once, at the end of Phase 7.
- Phase 1 is two commits rather than one: `git-commit-scoped.sh --task 969`'s containment guard
  dropped four of the phase's fourteen real paths, because the task's declared `file_scope`
  inherited the same falsified scope hypothesis. Later phases commit with `--task` omitted and an
  explicit, manually reviewed file list.

## Challenge snapshot

Two advisory findings, neither a weakening, both recorded so a `--check` drift report is read
correctly:

1. `top_expand`'s pinned statement is **unelaborable as recorded** at both formula types. The
   snapshot stores text that was never compiled. The shipped proposition is identical.
2. `Will_expand` and `Could_expand` are pinned under names this repository's own naming gate
   forbids. The shipped declarations carry the identical statements under `Will.expand` and
   `Could.expand`.

`lean-plan-compliance-check.sh` reports `COMPLIANCE_CHECK: passed`, but its per-name grep cannot
distinguish `Will_expand` from `Will.expand`; the rename is reported here rather than relying on
that check to surface it.

## Verification

- Build: **Success** — `lake build FormalSystem BimodalTest` through the build guard: exit 0,
  3119 jobs, 0 `error:`, 0 `warning:` (CI builds `--wfail`), and `.olean` newer than source for
  every module this task touched. A full-library build closed each of the seven phases.
- Sorry count: **0**
- Vacuous count: 2 — **both pre-existing and both legitimate**, in files this task never touched:
  `FormalSystem/Examples/TemporalStructures.lean:495` (`int_domain_universal`, whose domain is
  genuinely universal) and `FormalSystem/Semantics/PointTransport.lean:215` (`AnyPoint`, a
  deliberately total relation). Both are present identically at the task's starting commit
  `a668929b5`. Attributable to this task: **0**.
- Axiom count: **14, unchanged** from the starting commit.
- Tests: Passed — 84 round-trips, 5 occurrence tests, 2 `#guard_msgs` negatives, 3 `run_elab`
  agreements, 3 `#print axioms` assertions.
- Files verified: Yes.

### `scripts/verify-all.sh`, read per check

| Check | Result |
|---|---|
| `check-evidence-probes.sh` | PASS (all 68 wired probes) |
| `check-module-invariants.sh` | PASS (57 PASS, 0 FAIL — the bare form, which runs C20 and C23) |
| `check-copyright-headers.sh --strict` | PASS |
| `check-header-attribution.sh --strict` | PASS |
| `check-metalogic-cycles.sh` | PASS |
| `typst-sync-check.sh` | PASS (full invocation, not only `--counts-only`) |
| `check-proof-mode-error-coverage.sh` | PASS |
| `mk_all --lib FormalSystem --check` | PASS |
| `lint-style` | PASS |
| `library-index.sh --check` | PASS |
| `readme-lint.sh` | **Criterion met.** 8 new-stale rows, every one inside the plan's recorded 9-row baseline; `FormalSystem/Tactic/README.md` is absent (its stamp was refreshed), as are `Theorems/README.md` and every path this task touched. Expected count was 8. |
| `check-paper-definitions.sh` | **FAIL, pre-existing, not this task.** It compares `docs/reference/paper-definitions-of-record.md` against a `.tex` source **outside this repository** (`~/Philosophy/Papers/PossibleWorlds/JPL/possible_worlds.tex`); 24 definitions drifted, with explicit `NEW CHANGE:` comments in the live text. This task touches no `.tex` and no paper record. The plan's `PASS` baseline for this one check is stale. |

### Scoped discharge under the batch directive

`verify-touched.sh --task-dir ... <7 Phase-7 paths>` ran as the narrowing form: 84 passed, 4 NEW
failed, all four diagnosed environmental — 11 `.gitkeep` placeholders under `specs/archive/**`
plus one stray file (`test-specs-artifact-corpus`), an agent-system library gap
(`test-return-meta-status-vocabulary`), and two suites that abort on missing
`agent-system/extensions/core/**` paths, matching the dispatch's own notice that extension `core`
is stale in this repo. The complete agent-system gate set is **deferred to the once-per-invocation
orchestration close, owed and not forgiven**. The eight `FormalSystem/Metalogic/**` citation
repairs that landed after that run are covered by `check-module-invariants.sh` (C20), run directly
and PASS.

## Impacts

- `lunfold` and `lfold` now reach every defined operator of both languages, which is what
  `proof_mode_always_sometimes_scopes` and `proof_mode_abstract_frontend_interface` were waiting
  on: the interface can state rules about defined operators directly.
- `Formula.iff` is a signature-derived operator of the object language rather than a theorem
  module's local definition, so the biconditional is available wherever `Formula` is.
- `registeredViews` and `viewIsLinear` let any consumer check its own operator table against the
  registry.
- The views tier can be used by a semantic mode: it is below the derivation tactics and the
  `assert_not_exists` guard keeps it there mechanically.

## Follow-ups

- **Owed, recorded in `records/proof-mode-architecture.md` under `## Owed by the views tier`**:
  positions for the nine linear-but-positionless rows (`kPlus`, `kMinus`, `sometimes`, `release`,
  `trigger`, `Will`, `will`, `Could`, `could`), blocked by `validateRewriteAdapters` needing a
  `Congruence` step per label; and a named-label form of the two tactics, blocked by needing
  judgment-level formula extraction.
- Correct the two Challenge snapshot rows named above (`top_expand` unelaborable; `Will_expand` /
  `Could_expand` under gate-forbidden names).
- `check-paper-definitions.sh`'s 24 drifted definitions, independent of this task.
- Relocating the nine `FormalSystem.Syntax.Formula.*_expand` theorems that still live in
  `FormalSystem/PlusLanguage/TemporalViews.lean` — a filing oddity, left alone because that file
  also carries `Formula.inclusiveUntil`/`inclusiveSince`, so the move is an import-graph change.
- `Sig.iff` adoption by the six other object languages carrying a literal `iff`.

## References

- `specs/969_proof_mode_views_tier/plans/01_views-tier-completion.md`
- `specs/969_proof_mode_views_tier/reports/01_views-tier-completeness.md`
- `specs/969_proof_mode_views_tier/handoffs/phase-{1..6}-handoff-*.md`
- `specs/969_proof_mode_views_tier/issues.jsonl`
- `docs/user-guide/formula-views.md`
- `records/proof-mode.md`, `records/proof-mode-architecture.md`
