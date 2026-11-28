# Implementation Plan: Task #962

- **Task**: 962 - Proof mode: deduction theorems for the Star and Open calculi
- **Status**: [IMPLEMENTING]
- **Effort**: 10 hours
- **Dependencies**: None
- **Research Inputs**: specs/962_proof_mode_deduction_theorems_star_open/reports/01_deduction-theorems-star-open.md
- **Artifacts**: plans/01_deduction-theorems-star-open.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `a4ea9281197e75bf3a804cb5e393d901ada580a7` (branch `dev/m7-ladder-continuation`)

## Overview

`StarDerivationTree` (`FormalSystem/StarLanguage/Derivation.lean`) and `OpenDerivationTree`
(`FormalSystem/OpenLanguage/OpenDerivation.lean`) have no deduction theorem, no generalized K
rule, and no context substitution. This plan lands all three for each calculus as two new
layer-0 modules beside the calculus they serve — `FormalSystem/StarLanguage/StarDeduction.lean`
and `FormalSystem/OpenLanguage/OpenDeduction.lean` — each importing only that language's own
`Derivation` module, with no `sorry`, no new axiom declaration, and no semantic or completeness
detour. Star lands first, then Open, as the record directs. The one negative result is scoped
and secondary: Star's register modalities `↑ⁱ`/`↓ⁱ` cannot carry a generalized K rule, and the
obstruction is written into `FormalSystem/StarLanguage/README.md` rather than left as a blocked
phase. Done when both modules compile sorry-free and axiom-declaration-free, the sixteen named
declarations exist with the signatures pinned below, and the register obstruction is recorded.

### Research Integration

Every result this plan schedules was compiled against the live tree during research
(`reports/01_deduction-theorems-star-open.md`, Appendix: seven `lean_run_code` probes, probes 1,
2, 3, 4, 4b and 5 all `{"success":true,"diagnostics":[]}`). The findings this plan is built on:

- `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean`'s `deductionOfSubset` — a
  generalization over `Γ' ⊆ A :: Γ` that makes the `weakening` case a direct recursive call with
  no height measure — is the deduction-theorem template for both calculi, not
  `PlusRules.lean`'s `mapUnderImp`. All three trees share the same seven constructors
  (`axiom`, `assumption`, `modus_ponens`, `necessitation`, `temporal_necessitation`,
  `time_reflection`, `weakening`) with MN/TN/TR confined to `[]`, so every arm transcribes.
- `PlusRules.lean`'s `liftContext` is the operator-generic generalized-K engine: given
  empty-context necessitation for an operator and a K-distribution theorem for it, each
  generalized K rule is one line. Star gets four (`□`, `G`, `H`, `⊡`); Open gets six
  (`□`, `G`, `H`, `⊡`, `▷`, `◁`), because `ofut_k`/`opast_k` are axioms and
  `ofutNecessitation`/`opastNecessitation` already exist in `OpenDerivation.lean`.
- `G`-distribution is not an axiom in either language and has no transfer route: no
  `substStar`/`substOpen` exists and `ofPlus` reaches only the embedded fragment. It is
  re-derived natively from `right_mono_until` (BX3) plus propositional contraposition, following
  `FormalSystem/Theorems/TemporalDerived.lean`'s route. `H`-distribution and past necessitation
  then follow by time reflection.
- Open lacks `reflect_time_allFuture`/`_allPast`, so its `H`-side proofs unfold the derived
  operators in the `simpa only` set instead. Its `hDistribution` additionally needs `(fc := fc)`
  pinned on both `time_reflection` and the transported theorem (measured failure, probe 4a).
- Star's `↑ⁱ`/`↓ⁱ` have no necessitation rule — a named, deliberate omission in
  `StarLanguage/Derivation.lean`'s own module docstring — and the store/recall axiom block
  contains no `□φ → ↑ⁱφ`-shaped bridge, no axiom placing a register outside an `untl`/`snce`, and
  nothing about `↑ⁱ⊥`/`↓ⁱ⊥`. `⊢⋆ ↑ⁱ⊤` and `⊢⋆ ↑ⁱ(A → A)` *are* derivable (probe 4), so the
  boundary is specific.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied with this dispatch and no roadmap flag is set, so no roadmap was
consulted. The record's own placement (MILESTONE M9b, STREAM metatheory,
`records/proof-mode.md`) is carried in the task description: this record is independent of every
other proof-mode record and of both adequacy gates, and its consumer is
`proof_mode_instances_other_languages`.

## Goals & Non-Goals

- **Goals**:
  - `starDeductionTheorem`, `starDeductionConverse` -- the deduction theorem for TM⋆ and its converse.
  - `starSubstContext` -- context substitution for TM⋆.
  - `starGeneralizedModalK`, `starGeneralizedTemporalK`, `starGeneralizedPastK`, `starGeneralizedStabK` -- the four generalized K rules for TM⋆'s universal operators `□`, `G`, `H`, `⊡`.
  - `openDeductionTheorem`, `openDeductionConverse` -- the deduction theorem for the L^▷ calculus and its converse.
  - `openSubstContext` -- context substitution for the L^▷ calculus.
  - `openGeneralizedModalK`, `openGeneralizedTemporalK`, `openGeneralizedPastK`, `openGeneralizedStabK`, `openGeneralizedOfutK`, `openGeneralizedOpastK` -- the six generalized K rules for the L^▷ calculus's universal operators `□`, `G`, `H`, `⊡`, `▷`, `◁`.
- **Non-Goals**:
  - A generalized K rule for Star's register modalities `↑ⁱ`/`↓ⁱ`. The record's obligation is
    "per universal operator"; `store_k` and `recall_k` are biconditionals, the axiom-level record
    that each register is functional and self-dual rather than a necessity. The disposition is a
    written obstruction in `FormalSystem/StarLanguage/README.md` (Phase 3), which the DONE WHEN
    explicitly admits.
  - A formal underivability proof for register necessitation. The rule is *sound*; a genuine
    underivability result would need a non-standard model or a normalisation argument, neither of
    which exists in this tree and neither of which the record asks for. The README note claims
    "no derivation by the available routes" and no more.
  - A register-necessitation rule added to `StarDerivationTree`. Adding one would break the
    exact seven-rule mirror that `StarDerivationTree.ofPlusTree` and the soundness companion
    recursion depend on.
  - Adding `reflect_time_allFuture`/`_allPast` to `FormalSystem/OpenLanguage/Formula.lean`. It is
    the cleaner long-run move and is recorded as such, but that file is read by three other
    records sharing the `FormalSystem/OpenLanguage.lean` aggregator; the unfold route keeps this
    task inside its own new file.
  - A proof-mode interface (tactic layer, typeclass extraction) and the per-language accounting
    in the usage guide. M9b is independent of the interface, and the accounting belongs to
    `proof_mode_instances_other_languages`.
  - New rows in `docs/theorem-index.md`. The DONE WHEN does not ask for them, and C15 checks only
    rows that are present.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The `.githooks/pre-commit` gate refuses any commit staging a `.lean` path while `typst/generated/status.typ` has drifted | H | H | Every Lean-touching phase carries `typst/generated/status.typ` in its own `Files to modify` and runs `bash scripts/typst-sync-check.sh --fix` after a green build, in that same phase. `--fix` itself needs a successful build (it reads `#print axioms`), so the order is build then `--fix` then stage. |
| `measure-refactor-partitions.py`'s `layer_of` raises for a language-directory file with no `LANGUAGE_FILE_LAYERS` row, and a row whose file does not exist is reported stale and fails `check-metalogic-cycles.sh` assertion B | H | H | The row and the file land in the same atomic-batch commit. `"StarDeduction": 0` under `"StarLanguage"`, `"OpenDeduction": 0` under `"OpenLanguage"`. |
| `check-metalogic-cycles.sh` assertion B asserts the upward import set EQUALS a frozen 10-line allowlist and fails on surplus as well as deficit | H | L | Both new modules import ONLY their own language's `Derivation` module (layer 0 to layer 0), so no upward edge is created and the allowlist is untouched. Any `FormalSystem.Theorems.*` import would require an allowlist extension in the same phase — the plan forbids such an import instead, which is why `G`-distribution is derived natively. |
| `--emit-inventory` rewrites every registered inventory block tree-wide, so a concurrent writer's drift can land in this task's commit | M | M | Run it, then `git status --short` and stage only this task's own README paths. A new file's row arrives with `<!-- TODO: add description -->`; the hand-written description is carried across later regenerations, so write it in the same phase. |
| Refreshing a README `Last verified` stamp permanently un-grandfathers its row in `scripts/readme-date-baseline.txt`, after which `readme-lint.sh` holds it to refresh-on-touch | M | M | Bump each language README's stamp as the LAST edit this task makes to that directory, set to the commit's own date, prune the matching baseline row in the same commit, and re-run `readme-lint.sh` in-phase. Phase 7 re-checks and re-bumps if a later-dated commit touched the directory again. |
| CI builds with `--wfail`, so any linter warning is a hard failure, and C28's budget is 0 warnings across 0 files | M | M | No `show` tactic (it is linted here); no unused variables; a docstring on every declaration (C19's refined floor is 90%, currently 90.63%); `theorem`/`def` only, never `lemma` (C23); camelCase `def` names only (C26). `MinusDeduction.lean`'s own shape already satisfies all of these and is the template. |
| `fc` inference fails in the TR-transport step of `hDistribution` | M | H (Open) | Pin `(fc := fc)` on both `OpenDerivationTree.time_reflection` and the transported `gDistribution` inside the `have`. Measured: without the pin, probe 4a reported four cascading errors from this one cause. |
| Both new modules sit at layer 0, so each change rebuilds that language's semantic modules and the Conservativity trees above them | M | H | Per-phase verification uses a scoped guarded build (`lake-build-guard.sh build --timeout 1800 -- build FormalSystem.StarLanguage` / `FormalSystem.OpenLanguage`); the unscoped build is reserved for Phase 7. |
| `FormalSystem/OpenLanguage.lean` is shared with `open_language_subformula_closure`, `open_language_substitution_closure` and `open_modal_invariance_ray_agreement_lifting` | M | M | The orchestrator serializes on the shared aggregator. Within the phase, the two-line aggregator edit is the LAST edit, not the first. |
| The Open half is demoted by the user ruling of 2026-11-05 and is not to be dispatched ahead of L-plus critical-path work | M | M | Star (Phases 1-3) is independently complete and shares no declaration with the Open half. If the Open half must yield, close Phases 4-6 `[COMPLETED WITH EXCLUSIONS]` with a `#### Reasoned Exclusions` record citing the ruling, and read Phase 7's criteria over the Star half alone. See Rollback/Contingency. |
| `readme-lint.sh` is already RED at the starting commit | L | H | Its criterion is phrased baseline-relative throughout, against the two counts measured below. It is never phrased as "exits 0". |

## Decisions

- **Star-prefixed and Open-prefixed declaration names, following `MinusDeduction.lean`'s own
  convention** (`minusDeductionTheorem`, `minusImpTrans`, `minusThmIn`, `minusContrapos`), not
  `PlusRules.lean`'s unprefixed-inside-`ProofMode` convention. Two reasons, both mechanical: the
  two new modules would otherwise each declare a bare `substContext` and a bare
  `generalizedModalK`, and `lean-challenge-snapshot.sh` keys its identifier set on the bare
  declaration name, so two same-named declarations in the assembled Challenge module collapse to
  one set entry; and `lean-plan-compliance-check.sh`'s Goals spot-check greps the source roots
  for a matching declaration, where a bare `substContext` would be satisfied by
  `PlusRules.lean`'s existing one.

- **`MinusDeduction.lean`'s `deductionOfSubset`, not `PlusRules.lean`'s `mapUnderImp`, is the
  template.** Both work; the former is shorter, needs no height measure, handles `weakening` by a
  direct recursive call, and lands all three empty-context rules in a single `deductionThm` arm.
  Decided on structure in research, then confirmed by compiling it for both calculi.

- **`G`-distribution is derived natively in each language rather than transferred.** Forced, not
  chosen: no `substStar`/`substOpen` exists, and `StarAxiom.ofPlusAxiom`/`OpenAxiom.ofPlus` reach
  only `ofPlus`-shaped formulas. Building a substitution transfer for either language would be a
  far larger piece of work than the four-step BX3 route and is needed for nothing else here. It
  is also what keeps `check-metalogic-cycles.sh`'s allowlist untouched.

- **Open's `H`-side proofs unfold the derived operators rather than adding two
  `reflect_time_*` lemmas to `OpenLanguage/Formula.lean`.** Keeps the Open phases inside their own
  new file and off a `Formula.lean` three other records read. Recorded as the cheaper of two
  correct routes, not as the better one.

- **The register result is a README obstruction note, not a `[BLOCKED]` phase.** The registers
  fall outside the record's "per universal operator" wording, the DONE WHEN explicitly admits a
  written obstruction, and all three named results succeed for both calculi.

- **Three figures carried from the research report were re-derived at plan time and two did not
  hold.** Recorded here because each one would have changed a phase's work:
  - Research risk item 3 states that "a commit to the directory without bumping the stamp
    creates exactly one [new stale finding]" for `StarLanguage/README.md` and
    `OpenLanguage/README.md`. Measured FALSE: both READMEs already carry rows in
    `scripts/readme-date-baseline.txt` pinned at their exact current stamps
    (`stale FormalSystem/StarLanguage/README.md 2026-09-21`,
    `stale FormalSystem/OpenLanguage/README.md 2026-10-14`), so each is already a grandfathered
    *info* finding and another commit to the directory does not create a new one. The stamp bump
    in Phases 3 and 6 is therefore elective hygiene — taken because both READMEs receive
    substantive new prose — and it carries its own un-grandfathering hazard, mitigated above.
  - Research recommendation 6 states that
    `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean` "already carries a `## TM⋆
    (StarLanguage/Derivation.lean)` section and imports `FormalSystem.StarLanguage.Derivation`"
    and, in the Executive Summary, that it "already has TM⋆ and L^▷ sections". The TM⋆ half is
    correct. The L^▷ half is FALSE: the file has exactly three sections — `## TM⁻`, `## TM⁺`,
    `## TM⋆` — so Phase 5 creates the L^▷ section rather than extending one.
  - Research recommendation 7 states that `measure-refactor-partitions.py`'s parenthetical about
    a prefix rule "becomes wrong for two files". Measured imprecise: `OpenLanguage/` already
    holds three prefixed layer-0 files (`OpenAxioms`, `OpenDerivation`, `OpenErasure`), so the
    parenthetical is already inaccurate before this task touches anything. Phase 7 corrects it to
    the re-derived statement rather than to the carried one.

- **Recorded gate baselines, measured at plan time against starting commit `a4ea9281`.** Four of
  five are green, so their criteria below are absolute; the fifth is red, so its criterion is
  baseline-relative, per `plan-format.md`'s "Baseline-relative criteria for a gate that is not
  green at the starting commit".
  | Gate | Invocation | Measured at `a4ea9281` | Criterion shape |
  |------|------------|------------------------|-----------------|
  | module invariants | `bash scripts/check-module-invariants.sh` | `ALL CHECKS PASSED`, exit 0 (57 PASS lines) | absolute |
  | inventory freshness | `bash scripts/check-module-invariants.sh --emit-inventory --check` | `PASS INV`, exit 0 | absolute |
  | import layering | `bash scripts/check-metalogic-cycles.sh` | all three assertions PASS, exit 0; upward set exactly the recorded 10 lines | absolute |
  | typst counts | `bash scripts/typst-sync-check.sh --counts-only` | `MISMATCH_COUNT=0`, exit 0 | absolute |
  | README health | `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` | `RESULT: FAIL (13 new stale dates, 0 new missing dates)`; bare `readme-lint.sh` (FormalSystem only) gives 9 new / 0 new | **baseline-relative** |
  The 9 new stale rows under the bare invocation are
  `FormalSystem/Metalogic/Conservativity/README.md`,
  `FormalSystem/Metalogic/Conservativity/Star/README.md`,
  `FormalSystem/Metalogic/Expressiveness/README.md`,
  `FormalSystem/Metalogic/Expressiveness/SeparationZ/README.md`,
  `FormalSystem/Metalogic/SoundnessLemmas/README.md`,
  `FormalSystem/Metalogic/WeakCanonical/README.md`,
  `FormalSystem/NomicLanguage/README.md`, `FormalSystem/SourceLanguage/README.md` and
  `FormalSystem/Tactic/README.md` — none of them under `StarLanguage/` or `OpenLanguage/`, so
  none is this task's to clear.

- **The `**Tier Justification**:` lines below name this repository's own project gates, never a
  shell-suite subset.** `suite_selection_select` was run once over this plan's whole touched-path
  set and returned a MIXED output: the sentinel for every `.lean` path and for
  `scripts/measure-refactor-partitions.py`, alongside real agent-system shell-suite basenames
  reached only by the generic markdown and generated-file mappings for
  `FormalSystem/StarLanguage/README.md` and `typst/generated/status.typ`. Those suites exercise
  the agent system's own scripts and cover no Lean content, so naming them would misdescribe what
  covers these phases. The covering checks named instead are the guarded `lake` build and the
  repository scripts in the baseline table above — `plan-format.md`'s project-gate rung — and the
  complete agent-system gate set is deferred to the orchestration close.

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

Phases within the same wave can execute in parallel. This plan is fully sequential: the Star
half must land before the Open half (the record directs "Star first"), and within each half the
module must exist before its README is reconciled. Phases 1-3 and Phases 4-6 touch four files in
common (`scripts/measure-refactor-partitions.py`, `FormalSystem.lean`,
`typst/generated/status.typ`, `README.md`), which is a second, independent reason not to run the
two halves concurrently even though no declaration is shared.

---

### Phase 1: TM⋆ deduction theorem and context substitution [COMPLETED]

**Goal**: `FormalSystem/StarLanguage/StarDeduction.lean` exists, compiles, and carries the
deduction theorem for TM⋆, its converse, and context substitution, with the module registered
everywhere the five mechanical gates require.

**Tasks**:
- [x] Create `FormalSystem/StarLanguage/StarDeduction.lean` with the Mathlib-shaped copyright
      header (`Authors: Benjamin Brast-McKie`), a module docstring naming the template it
      transcribes and the four axioms it needs (`prop_k`, `prop_s`, `ex_falso`, `peirce`), and
      `namespace FormalSystem.StarLanguage.ProofMode`.
- [x] Import **only** `FormalSystem.StarLanguage.Derivation`. Do not import any
      `FormalSystem.Theorems.*` module (see Risks: `check-metalogic-cycles.sh` assertion B).
- [x] Transcribe the five deduction case helpers from
      `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` as `starDeductionAxiom`,
      `starDeductionThm`, `starDeductionAssumptionSame`, `starDeductionAssumptionOther`,
      `starDeductionMp`, each with its own docstring.
- [x] Transcribe `deductionOfSubset` as `starDeductionOfSubset`, generalized over
      `Γ' ⊆ A :: Γ`, with the `assumption` arm closing by
      `simp only [List.mem_cons]` then `Or.resolve_left`, the three empty-context rules landing
      in `starDeductionThm`, and `weakening` a direct recursive call.
- [x] Declare `starDeductionTheorem` and `starDeductionConverse` at the signatures pinned in
      `## Lean Challenge Statements`.
- [x] Declare `starThmIn` (weaken a theorem into a context) and `starCtxMp` (modus ponens in a
      context).
- [x] Declare `starSubstContext` by structural recursion, transcribing `PlusRules.lean`'s
      `substContext` arm for arm.
- [x] Add `"StarDeduction": 0` to `LANGUAGE_FILE_LAYERS["StarLanguage"]` in
      `scripts/measure-refactor-partitions.py`.
- [x] Add `import FormalSystem.StarLanguage.StarDeduction` and a matching `## Modules` bullet to
      `FormalSystem/StarLanguage.lean`. Make this the LAST source edit of the phase.
- [x] Run `lake exe mk_all --lib FormalSystem` to regenerate `FormalSystem.lean` (C33 asserts it
      byte-for-byte; it carried 806 import lines at `a4ea9281`).
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`. `--fix` reads `#print axioms` and needs a successful build
      first, so this is the last step before the commit.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that exactly five files beyond the new module are
touched (`scripts/measure-refactor-partitions.py`, `FormalSystem/StarLanguage.lean`,
`FormalSystem.lean`, `typst/generated/status.typ`) — four, plus the new file itself — and that
`FormalSystem.lean` grows by exactly one import line. Confirm by running `git status --short`
before staging and comparing against the `Files to modify` list; if `--emit-inventory` or
`--fix` touched anything else, report it rather than staging it. The figure "806 import lines" is
carried from this plan's own plan-time measurement of
`bash scripts/check-module-invariants.sh` at `a4ea9281`; re-read C33's own PASS line rather than
trusting it.

**Tier Justification**: the new module is an import leaf whose only externally visible effect is
one additive `import` line in `FormalSystem/StarLanguage.lean`, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.StarLanguage`
elaborates the aggregator together with the new module, which is the whole blast radius.

**Files to modify**:
- `FormalSystem/StarLanguage/StarDeduction.lean` - new layer-0 module: the five deduction case helpers plus starDeductionOfSubset / starDeductionTheorem / starDeductionConverse / starThmIn / starCtxMp / starSubstContext
- `scripts/measure-refactor-partitions.py` - `"StarDeduction": 0` row under `"StarLanguage"`
- `FormalSystem/StarLanguage.lean` - one additive import line and one `## Modules` bullet
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; the `.githooks/pre-commit` gate refuses this phase's commit otherwise

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.StarLanguage`
  exits 0 with zero warnings (CI builds `--wfail`, so a warning is a failure).
- `grep -n 'sorry' FormalSystem/StarLanguage/StarDeduction.lean` finds nothing, and
  `grep -nE '^\s*axiom ' FormalSystem/StarLanguage/StarDeduction.lean` finds nothing.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with all three assertions PASS and the upward
  import set still exactly the recorded 10 lines (absolute: green at `a4ea9281`).
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0` (absolute: green at
  `a4ea9281`).

---

### Phase 2: TM⋆ propositional combinators, G/H distribution, and the four generalized K rules [COMPLETED]

**Goal**: `StarDeduction.lean` carries native `G`- and `H`-distribution, past necessitation,
`starLiftContext`, and the four generalized K rules, with acceptance examples in the test suite.

**Tasks**:
- [x] Add the propositional combinators the BX3 route needs, each discharged through
      `starDeductionTheorem`: `starImpTrans`, `starContraposeImp` (the internalised
      `(A → B) → (¬B → ¬A)`), `starContraposition`.
- [x] Derive `G`-distribution natively, transcribing
      `FormalSystem/Theorems/TemporalDerived.lean`'s four-step route through
      `right_mono_until` (BX3) at `χ := ⊤`: `starNegContrapositiveImpNeg`,
      `starFNegContraImpFNeg`, `starGImpToGContra`, `starGContraToGK`, then
      `starGDistribution`. `StarFormula.allFuture φ` is `(someFuture φ.neg).neg`
      definitionally, so the two contraposition steps go through by `rfl`-level unfolding.
- [x] Declare `starPastNecessitation` as `time_reflection ∘ temporal_necessitation ∘
      time_reflection`, closed by
      `simpa only [StarFormula.reflect_time_all_future, StarFormula.reflect_time_involution]`.
- [x] Declare `starHDistribution` by TR transport of `starGDistribution` at reflected
      arguments, closed by `simpa only [...]` with `StarFormula.reflectTime` added to the set.
      Pin `(fc := fc)` on both `StarDerivationTree.time_reflection` and the transported
      `starGDistribution` inside the `have`.
- [x] Declare `starLiftContext` taking an operator, an empty-context necessitation rule for it,
      and a K-distribution theorem for it, transcribing `PlusRules.lean`'s `liftContext`.
- [x] Declare the four generalized K rules at the signatures pinned in
      `## Lean Challenge Statements`: `starGeneralizedModalK` (over `necessitation` and
      `StarAxiom.modal_k_dist`), `starGeneralizedTemporalK` (over `temporal_necessitation` and
      `starGDistribution`), `starGeneralizedPastK` (over `starPastNecessitation` and
      `starHDistribution`), `starGeneralizedStabK` (over the existing
      `StarLanguage.stabNecessitation` and `StarAxiom.stab_k`).
- [x] Add a `/-! ## TM⋆ deduction and generalized K (`StarLanguage/StarDeduction.lean`) -/`
      subsection to the existing `section StarLanguage` in
      `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean`, importing
      `FormalSystem.StarLanguage.StarDeduction`: the deduction theorem and its converse at
      `FrameClass.RTime`, each of the four generalized K rules at a two-formula context, and
      `starSubstContext` discharging one assumption.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that Star needs exactly FOUR generalized K rules, one
per universal operator (`□`, `G`, `H`, `⊡`), and that the registers `↑ⁱ`/`↓ⁱ` are deliberately
EXCLUDED. Confirm at implementation time by checking that no task in this phase names a register
operator — none does; the register disposition is Phase 3's README note, not a rule. Confirm the
count against `records/proof-mode.md`'s TM⁺ benchmark and `PlusRules.lean`'s own four
`generalized*K` declarations.

**Tier Justification**: the edit adds declarations to one module and one test module, changing no
existing signature, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.StarLanguage BimodalTest.Syntax.LanguageDerivationTest`
builds both modules, which is the whole blast radius.

**Files to modify**:
- `FormalSystem/StarLanguage/StarDeduction.lean` - propositional combinators plus starGDistribution and its four-step BX3 route / starPastNecessitation / starHDistribution / starLiftContext / the four generalized K rules
- `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean` - one additive import and a TM⋆ deduction/generalized-K acceptance subsection
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.StarLanguage BimodalTest.Syntax.LanguageDerivationTest`
  exits 0 with zero warnings.
- All seven Star identifiers named under `- **Goals**:` resolve with the signatures pinned in
  `## Lean Challenge Statements` — confirmed by `#check` on each landed declaration against that
  block, not by a name-existence grep (see `rules/plan-compliance.md`, "Statement Fidelity").
- `grep -n 'sorry' FormalSystem/StarLanguage/StarDeduction.lean` finds nothing.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 3: Star README — inventory, declaration roster, and the register obstruction note [COMPLETED]

**Goal**: `FormalSystem/StarLanguage/README.md` records the new module, names its declarations,
and carries the written obstruction the DONE WHEN asks for; the generated inventory blocks are
current.

**Tasks**:
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`. This regenerates the
      block at `FormalSystem/StarLanguage/README.md:38` and the repository-root
      `README.md:19` block (`inventory dir=FormalSystem rows=totals desc=no`), whose
      StarLanguage totals row moves when a file is added to that directory. *(deviation: altered — three registered blocks were regenerated, not two: `FormalSystem/README.md` also carries an `inventory dir=FormalSystem rows=loose` block, whose `../FormalSystem.lean` and `StarLanguage.lean` row counts are both this task's own change. Staged, and reported here rather than silently absorbed.)*
- [x] Replace the `<!-- TODO: add description -->` placeholder in the new `StarDeduction.lean`
      row with a one-line description in the voice of the rows beside it. The description column
      is hand-written and carried across later regenerations, so a placeholder left here is
      permanent.
- [x] Name the new declarations in the README prose (this also clears their C17
      dead-declaration rows, which are informational and never a failure).
- [x] Add a `## The registers carry no generalized K rule` subsection stating, and claiming no
      more than, these four things: (a) `StarDerivationTree` has no register-necessitation rule,
      and the mirror-preservation reason its own module docstring gives for the omission;
      (b) the store/recall axiom block (`StarLanguage/Axioms.lean`) contains no `□φ → ↑ⁱφ`-shaped
      bridge of the kind that rescues `⊡` via `box_stab`, no axiom placing `↑ⁱ`/`↓ⁱ` outside an
      `untl`/`snce`, and nothing about `↑ⁱ⊥`/`↓ⁱ⊥`, so no inward-pushing derivation terminates;
      (c) `store_k` and `recall_k` are biconditionals — the axiom-level record that each register
      is functional and self-dual — which is why the registers fall outside "universal operator";
      (d) the evidence tier: no derivation by the available routes, **not** a proved
      underivability, and `⊢⋆ ↑ⁱ⊤` and `⊢⋆ ↑ⁱ(A → A)` at arbitrary `A` are derivable, so the
      failure is specific to `U`/`S` and to `⊥` under a register. State (b) as a reading of the
      axiom block, since that is what it is.
- [x] Bump `FormalSystem/StarLanguage/README.md`'s `*Last verified*` line (currently
      `2026-09-21`) to this commit's own date.
- [x] Delete the row `stale FormalSystem/StarLanguage/README.md 2026-09-21` from
      `scripts/readme-date-baseline.txt` — the file only ever shrinks, and refreshing a stamp
      permanently un-grandfathers the row, so leaving it makes it a dangling pruning candidate.
      Confirmed present at plan time.
- [x] `git status --short`; stage only the paths below. If `--emit-inventory` rewrote any other
      README, report it rather than staging it.

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: prose

**Scope Hypothesis**: this phase asserts that `--emit-inventory` changes exactly two files —
`FormalSystem/StarLanguage/README.md` and the repository-root `README.md` — because those are the
only two registered blocks whose `dir=` covers `FormalSystem/StarLanguage`. Confirm with
`git status --short` immediately after the run; a third changed file is concurrent drift, not
this phase's work.

**Tier Justification**: every edit is markdown prose, a generated markdown block, or one text row
in `scripts/readme-date-baseline.txt`, with no Lean source touched — so the `.lean`-triggered
pre-commit gate is a no-op here — and
`bash scripts/check-module-invariants.sh --emit-inventory --check` together with
`bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` covers the whole edit.

**Files to modify**:
- `FormalSystem/StarLanguage/README.md` - regenerated inventory row with a hand-written description, the declaration roster in prose, the `## The registers carry no generalized K rule` subsection, and a refreshed `*Last verified*` stamp
- `README.md` - regenerated `inventory dir=FormalSystem rows=totals desc=no` block
- `scripts/readme-date-baseline.txt` - remove the now-un-grandfathered `stale FormalSystem/StarLanguage/README.md 2026-09-21` row

**Verification**:
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0 with `PASS INV`
  (absolute: green at `a4ea9281`).
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports no MORE than
  **13 new stale dates and 0 new missing dates** — the counts recorded at `a4ea9281` — and
  `FormalSystem/StarLanguage/README.md` appears in neither the new-stale list nor the
  "Baseline rows no longer matching a live finding" list. Read per-count, not by exit code: this
  gate fails at the starting commit and will still fail afterwards for the nine pre-existing rows
  enumerated under `## Decisions`.
- A diff read-through confirming every changed hunk is prose, a generated block, or the one
  deleted baseline row.

---

### Phase 4: L^▷ deduction theorem and context substitution [COMPLETED]

**Goal**: `FormalSystem/OpenLanguage/OpenDeduction.lean` exists, compiles, and carries the
deduction theorem for the L^▷ calculus, its converse, and context substitution, with the module
registered everywhere the five mechanical gates require.

**Tasks**:
- [x] Create `FormalSystem/OpenLanguage/OpenDeduction.lean` with the Mathlib-shaped copyright
      header (`Authors: Benjamin Brast-McKie`), a module docstring naming the template and the
      four axioms it needs, and `namespace FormalSystem.OpenLanguage.ProofMode`.
- [x] Import **only** `FormalSystem.OpenLanguage.OpenDerivation`. No
      `FormalSystem.Theorems.*` import.
- [x] Transcribe the five deduction case helpers as `openDeductionAxiom`, `openDeductionThm`,
      `openDeductionAssumptionSame`, `openDeductionAssumptionOther`, `openDeductionMp`, each with
      its own docstring.
- [x] Transcribe `deductionOfSubset` as `openDeductionOfSubset`.
- [x] Declare `openDeductionTheorem` and `openDeductionConverse` at the signatures pinned in
      `## Lean Challenge Statements`.
- [x] Declare `openThmIn`, `openCtxMp`, and `openSubstContext`.
- [x] Add `"OpenDeduction": 0` to `LANGUAGE_FILE_LAYERS["OpenLanguage"]` in
      `scripts/measure-refactor-partitions.py`.
- [x] Add `import FormalSystem.OpenLanguage.OpenDeduction` and a matching `## Modules` bullet to
      `FormalSystem/OpenLanguage.lean`. Make this the LAST source edit of the phase — three other
      records share this aggregator.
- [x] Run `lake exe mk_all --lib FormalSystem`.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that `OpenFormula` and `OpenAxiom` supply everything the
deduction theorem needs with no addition to `FormalSystem/OpenLanguage/Formula.lean` — namely
`DecidableEq` on `OpenFormula` and the four propositional axioms `prop_k`, `prop_s`, `ex_falso`,
`peirce` in `OpenAxiom`. Confirm by `#check`/`lean_hover_info` on those five before writing the
recursion; if any is absent, stop and report rather than editing `Formula.lean`, which is a
declared Non-Goal.

**Tier Justification**: the new module is an import leaf whose only externally visible effect is
one additive `import` line in `FormalSystem/OpenLanguage.lean`, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.OpenLanguage`
elaborates the aggregator together with the new module, which is the whole blast radius.

**Files to modify**:
- `FormalSystem/OpenLanguage/OpenDeduction.lean` - new layer-0 module: the five deduction case helpers plus openDeductionOfSubset / openDeductionTheorem / openDeductionConverse / openThmIn / openCtxMp / openSubstContext
- `scripts/measure-refactor-partitions.py` - `"OpenDeduction": 0` row under `"OpenLanguage"`
- `FormalSystem/OpenLanguage.lean` - one additive import line and one `## Modules` bullet
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.OpenLanguage`
  exits 0 with zero warnings.
- `grep -n 'sorry' FormalSystem/OpenLanguage/OpenDeduction.lean` finds nothing, and
  `grep -nE '^\s*axiom ' FormalSystem/OpenLanguage/OpenDeduction.lean` finds nothing.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with the upward import set still exactly the
  recorded 10 lines (absolute: green at `a4ea9281`).
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 5: L^▷ G/H distribution and the six generalized K rules [COMPLETED]

**Goal**: `OpenDeduction.lean` carries native `G`- and `H`-distribution, past necessitation,
`openLiftContext`, and all six generalized K rules, with acceptance examples in the test suite.

**Tasks**:
- [x] Add `openImpTrans`, `openContraposeImp`, `openContraposition`, each discharged through
      `openDeductionTheorem`.
- [x] Derive `G`-distribution natively by the same BX3 route: `openNegContrapositiveImpNeg`,
      `openFNegContraImpFNeg`, `openGImpToGContra`, `openGContraToGK`, then
      `openGDistribution`.
- [x] Declare `openPastNecessitation`. Open exports no `reflect_time_allFuture`/`_allPast`, so
      close it by unfolding the derived operators:
      `simpa only [OpenFormula.allFuture, OpenFormula.allPast, OpenFormula.someFuture,
      OpenFormula.somePast, OpenFormula.neg, OpenFormula.top, OpenFormula.reflectTime,
      OpenFormula.reflect_time_involution]`.
- [x] Declare `openHDistribution` by TR transport of `openGDistribution`, with the same unfold
      set. **Pin `(fc := fc)` on both `OpenDerivationTree.time_reflection` and the transported
      `openGDistribution` inside the `have`**: without the pin the elaborator cannot synthesize
      `fc` from the `variable` binder and reports four cascading errors from that one cause
      (measured, research probe 4a).
- [x] Declare `openLiftContext`.
- [x] Declare the six generalized K rules at the signatures pinned in
      `## Lean Challenge Statements`: `openGeneralizedModalK`, `openGeneralizedTemporalK`,
      `openGeneralizedPastK`, `openGeneralizedStabK`, `openGeneralizedOfutK` (over the existing
      `OpenLanguage.ofutNecessitation` and `OpenAxiom.ofut_k`), `openGeneralizedOpastK` (over
      `OpenLanguage.opastNecessitation` and `OpenAxiom.opast_k`).
- [x] Add a new `/-! ## L^▷ (`OpenLanguage/OpenDeduction.lean`) -/` section with its own
      `section OpenLanguage` block to
      `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean`, importing
      `FormalSystem.OpenLanguage.OpenDeduction`, and update that file's module docstring, which
      currently says "the three extended proof systems TM⁻, TM⁺ and TM⋆". The file has no L^▷
      section today — see `## Decisions` for the re-derivation. Contents: the deduction theorem
      and its converse at a non-`Base` frame class, each of the six generalized K rules at a
      two-formula context, and `openSubstContext` discharging one assumption.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that the L^▷ calculus needs exactly SIX generalized K
rules, two more than Star, because `OpenAxiom` carries `ofut_k` and `opast_k` and
`OpenDerivation.lean` already declares `ofutNecessitation` and `opastNecessitation`. Confirm by
`#check` on those four names before writing the two extra rules; if either necessitation rule is
absent, the operator joins Star's registers as a written obstruction rather than a rule, and the
Goals/Challenge identifier set must then be revised rather than silently reduced.

**Tier Justification**: the edit adds declarations to one module and one test module, changing no
existing signature, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.OpenLanguage BimodalTest.Syntax.LanguageDerivationTest`
builds both modules, which is the whole blast radius.

**Files to modify**:
- `FormalSystem/OpenLanguage/OpenDeduction.lean` - propositional combinators plus openGDistribution and its BX3 route / openPastNecessitation / openHDistribution with the (fc := fc) pins / openLiftContext / the six generalized K rules
- `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean` - one additive import, a new L^▷ acceptance section, and a module-docstring correction
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.OpenLanguage BimodalTest.Syntax.LanguageDerivationTest`
  exits 0 with zero warnings.
- All nine Open identifiers named under `- **Goals**:` resolve with the signatures pinned in
  `## Lean Challenge Statements`, confirmed by `#check` on each landed declaration.
- `grep -n 'sorry' FormalSystem/OpenLanguage/OpenDeduction.lean` finds nothing.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 6: Open README — inventory and declaration roster [COMPLETED]

**Goal**: `FormalSystem/OpenLanguage/README.md` records the new module and names its
declarations; the generated inventory blocks are current.

**Tasks**:
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, regenerating the block at
      `FormalSystem/OpenLanguage/README.md:50` and the repository-root `README.md` totals block. *(deviation: altered — three registered blocks regenerated, not two: `FormalSystem/README.md` also carries an `inventory dir=FormalSystem rows=loose` block, whose `../FormalSystem.lean` 807 -> 808 and `OpenLanguage.lean` 145 -> 149 rows are both this task's own change. Same refinement as Phase 3.)*
- [x] Replace the `<!-- TODO: add description -->` placeholder in the new `OpenDeduction.lean`
      row with a one-line description in the voice of the rows beside it.
- [x] Name the new declarations in the README prose, and record in one sentence that all three
      proof-mode prerequisites hold for this calculus with no obstruction — the counterpart of
      Phase 3's Star note, so a reader of either README reaches the same verdict.
- [x] Bump `FormalSystem/OpenLanguage/README.md`'s `*Last verified*` line (currently
      `2026-10-14`) to this commit's own date.
- [x] Delete the row `stale FormalSystem/OpenLanguage/README.md 2026-10-14` from
      `scripts/readme-date-baseline.txt`. Confirmed present at plan time.
- [x] `git status --short`; stage only the paths below.

**Timing**: 0.75 hours

**Depends on**: 5

**Verification Tier**: prose

**Scope Hypothesis**: this phase asserts that `--emit-inventory` changes exactly two files —
`FormalSystem/OpenLanguage/README.md` and the repository-root `README.md`. Confirm with
`git status --short` immediately after the run.

**Tier Justification**: every edit is markdown prose, a generated markdown block, or one text row
in `scripts/readme-date-baseline.txt`, with no Lean source touched, and
`bash scripts/check-module-invariants.sh --emit-inventory --check` together with
`bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` covers the whole edit.

**Files to modify**:
- `FormalSystem/OpenLanguage/README.md` - regenerated inventory row with a hand-written description, the declaration roster in prose, the no-obstruction sentence, and a refreshed `*Last verified*` stamp
- `README.md` - regenerated `inventory dir=FormalSystem rows=totals desc=no` block
- `scripts/readme-date-baseline.txt` - remove the now-un-grandfathered `stale FormalSystem/OpenLanguage/README.md 2026-10-14` row

**Verification**:
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0 with `PASS INV`.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports no more than
  **13 new stale dates and 0 new missing dates**, and neither language README appears in the
  new-stale list or the pruning-candidates list. Read per-count, not by exit code.
- A diff read-through confirming every changed hunk is prose, a generated block, or the one
  deleted baseline row.

---

### Phase 7: Reconciliation, zero-debt evidence, and the full gate [COMPLETED]

**Goal**: the whole tree is green at the task's own standard, the no-`sorry`/no-new-axiom claim
is evidenced per declaration rather than asserted, and the one stale prose line this task
falsifies is corrected.

**Tasks**:
- [x] Correct the parenthetical in `scripts/measure-refactor-partitions.py`'s
      `LANGUAGE_FILE_LAYERS` comment that a prefix rule "would be right for all files but that
      one". Re-derived at plan time: `OpenLanguage/` already holds three prefixed layer-0 files
      (`OpenAxioms`, `OpenDerivation`, `OpenErasure`), and this task adds `StarDeduction` and
      `OpenDeduction`. State the corrected fact — the table is explicit precisely because neither
      a prefix rule nor its converse holds — rather than the carried "wrong for two files"
      figure. The comment exists and was read at plan time; if it has since been rewritten so the
      claim is already correct, record that and skip the edit.
- [x] Run the unscoped guarded build:
      `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build`.
- [x] Run `lake exe mk_all --lib FormalSystem --check` (verify-all check 9's form) and confirm
      `FormalSystem.lean` needs no regeneration.
- [x] Evidence the zero-debt claim per declaration: `lean_verify` (or `#print axioms`) on each of
      the sixteen identifiers named under `- **Goals**:`, confirming the axiom set is within
      `[propext, Classical.choice, Quot.sound]` and contains no `StarDeduction`- or
      `OpenDeduction`-declared axiom. Record the per-name result. Note the standing caveat from
      `context/project/lean4/patterns/dependency-tracing.md`: `#print axioms` answers soundness,
      not dependency — which is exactly the question "no new axiom" asks, so it is the right probe
      here, but it is not evidence about which declarations are used.
- [x] Re-run `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`. If either
      language README now shows a NEW stale date because a later-dated commit touched its
      directory after the stamp was set, bump that stamp again in this phase. *(deviation: skipped — the conditional re-bump did not fire, as the Scope Hypothesis predicted: neither language README appears in ANY finding list of the re-run.)*
- [x] Run `bash .claude/scripts/verify-touched.sh` with this task's own touched paths passed
      explicitly as `PATH...` arguments (never the no-argument form, whose default derivation
      sweeps every sibling's edits on a shared tree).
- [x] Record in the handoff that the complete agent-system gate set is DEFERRED to the
      orchestration close (`context/contracts/batch-gate-stage.md`), not independently run in
      this dispatch.

**Timing**: 1 hour

**Depends on**: 6

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts that only ONE file needs editing — the
`measure-refactor-partitions.py` comment — and that the two README re-bumps are conditional and
expected NOT to fire, because Phases 3 and 6 each set their stamp as the last edit to their own
directory. Confirm by running `readme-lint.sh` first and editing a README only if it names one of
the two in its new-stale list. The three counts this phase reads back — sixteen named
identifiers, the 10-line upward import allowlist, and the 13-new-stale-date README baseline — are
this plan's own plan-time measurements against `a4ea9281` recorded under `## Decisions`, not
forward estimates; re-read each gate's own output rather than trusting the number here.

**Files to modify**:
- `scripts/measure-refactor-partitions.py` - correct the prefix-rule parenthetical in the `LANGUAGE_FILE_LAYERS` comment
- `FormalSystem/StarLanguage/README.md` - conditional: re-bump `*Last verified*` only if the re-run shows a new stale finding
- `FormalSystem/OpenLanguage/README.md` - conditional: re-bump `*Last verified*` only if the re-run shows a new stale finding

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  warnings across the whole library.
- `bash scripts/check-module-invariants.sh` prints `ALL CHECKS PASSED` and exits 0 — absolute,
  because this gate was green at `a4ea9281`. Read it per-check all the same: INV, C2, C15, C16,
  C19, C23, C26, C28 and C33 must each PASS by name.
- `bash scripts/check-metalogic-cycles.sh` exits 0, with the upward import set still exactly the
  recorded 10 lines (no surplus from either new module).
- `bash scripts/typst-sync-check.sh` reports Check 2 green.
- `bash scripts/check-copyright-headers.sh --strict FormalSystem Tests BimodalTools BimodalLib`
  and `bash scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib`
  each exit 0 with no unreviewed attribution candidate.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports no more than
  **13 new stale dates and 0 new missing dates** (baseline-relative; this gate fails at the
  starting commit for nine pre-existing rows enumerated under `## Decisions`).
- `grep -rn 'sorry' FormalSystem/StarLanguage/StarDeduction.lean FormalSystem/OpenLanguage/OpenDeduction.lean`
  finds nothing, and the per-declaration axiom evidence above is recorded for all sixteen names.
- Scoped touched-path discharge for this phase:
  `bash .claude/scripts/verify-touched.sh <this task's touched paths>` with the paths passed
  explicitly. The complete agent-system gate set is owed once per invocation and is DEFERRED to
  the orchestration close, not run independently here.

---

## Lean Challenge Statements

The sixteen signatures below were compiled standalone against the live tree at starting commit
`a4ea9281` with `lake env lean`: every declaration elaborated, with `declaration uses 'sorry'` as
the only diagnostic. They are the contract — a same-named but weaker restatement is a
plan-compliance defect, not a deviation (`rules/plan-compliance.md`, "Statement Fidelity").

```lean
import FormalSystem.StarLanguage.Derivation
import FormalSystem.OpenLanguage.OpenDerivation

namespace FormalSystem.StarLanguage.ProofMode

open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.StarLanguage

def starDeductionTheorem {fc : FrameClass} (Γ : StarContext) (A B : StarFormula)
    (d : (A :: Γ) ⊢⋆[fc] B) : Γ ⊢⋆[fc] A.imp B := sorry

def starDeductionConverse {fc : FrameClass} (Γ : StarContext) (A B : StarFormula)
    (d : Γ ⊢⋆[fc] A.imp B) : (A :: Γ) ⊢⋆[fc] B := sorry

def starSubstContext {fc : FrameClass} {Γ : StarContext} {φ : StarFormula}
    (d : Γ ⊢⋆[fc] φ) {Δ : StarContext}
    (hs : ∀ ψ, ψ ∈ Γ → Δ ⊢⋆[fc] ψ) : Δ ⊢⋆[fc] φ := sorry

def starGeneralizedModalK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) : (Γ.map StarFormula.box) ⊢⋆[fc] StarFormula.box φ := sorry

def starGeneralizedTemporalK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) :
    (Γ.map StarFormula.allFuture) ⊢⋆[fc] StarFormula.allFuture φ := sorry

def starGeneralizedPastK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) :
    (Γ.map StarFormula.allPast) ⊢⋆[fc] StarFormula.allPast φ := sorry

def starGeneralizedStabK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) : (Γ.map StarFormula.stab) ⊢⋆[fc] StarFormula.stab φ := sorry

end FormalSystem.StarLanguage.ProofMode

namespace FormalSystem.OpenLanguage.ProofMode

open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.OpenLanguage

def openDeductionTheorem {fc : FrameClass} (Γ : OpenContext) (A B : OpenFormula)
    (d : (A :: Γ) ⊢▷[fc] B) : Γ ⊢▷[fc] A.imp B := sorry

def openDeductionConverse {fc : FrameClass} (Γ : OpenContext) (A B : OpenFormula)
    (d : Γ ⊢▷[fc] A.imp B) : (A :: Γ) ⊢▷[fc] B := sorry

def openSubstContext {fc : FrameClass} {Γ : OpenContext} {φ : OpenFormula}
    (d : Γ ⊢▷[fc] φ) {Δ : OpenContext}
    (hs : ∀ ψ, ψ ∈ Γ → Δ ⊢▷[fc] ψ) : Δ ⊢▷[fc] φ := sorry

def openGeneralizedModalK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.box) ⊢▷[fc] OpenFormula.box φ := sorry

def openGeneralizedTemporalK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) :
    (Γ.map OpenFormula.allFuture) ⊢▷[fc] OpenFormula.allFuture φ := sorry

def openGeneralizedPastK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) :
    (Γ.map OpenFormula.allPast) ⊢▷[fc] OpenFormula.allPast φ := sorry

def openGeneralizedStabK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.stab) ⊢▷[fc] OpenFormula.stab φ := sorry

def openGeneralizedOfutK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.ofut) ⊢▷[fc] OpenFormula.ofut φ := sorry

def openGeneralizedOpastK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.opast) ⊢▷[fc] OpenFormula.opast φ := sorry

end FormalSystem.OpenLanguage.ProofMode
```

## Testing & Validation

- [ ] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
      warnings (CI builds `--wfail`).
- [ ] `bash scripts/check-module-invariants.sh` prints `ALL CHECKS PASSED`, read per-check: INV,
      C2, C15, C16, C19 (refined floor 90%), C23, C26, C28 (warning budget), C33.
- [ ] `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0.
- [ ] `bash scripts/check-metalogic-cycles.sh` exits 0, upward import set unchanged at the
      recorded 10 lines.
- [ ] `bash scripts/typst-sync-check.sh` reports Check 2 green.
- [ ] `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`: no more than 13 new
      stale dates, 0 new missing dates.
- [ ] `bash scripts/check-copyright-headers.sh --strict FormalSystem Tests BimodalTools BimodalLib`
      and `bash scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib`
      exit 0.
- [ ] Zero `sorry` and zero `axiom` declarations in both new modules, with per-declaration axiom
      evidence recorded for all sixteen named identifiers.
- [ ] The acceptance examples in `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean` elaborate:
      the deduction theorem and its converse at a non-`Base` frame class per language, each
      generalized K rule at a two-formula context, and context substitution discharging one
      assumption.

## Artifacts & Outputs

- `FormalSystem/StarLanguage/StarDeduction.lean` - TM⋆'s deduction theorem, context
  substitution, and four generalized K rules
- `FormalSystem/OpenLanguage/OpenDeduction.lean` - the L^▷ calculus's deduction theorem, context
  substitution, and six generalized K rules
- `FormalSystem/StarLanguage/README.md` - the register obstruction note (the DONE WHEN's written
  obstruction) plus the module roster
- `FormalSystem/OpenLanguage/README.md` - the module roster and the no-obstruction verdict
- `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean` - acceptance examples for both calculi
- `specs/962_proof_mode_deduction_theorems_star_open/summaries/01_deduction-theorems-star-open-summary.md`

## Rollback/Contingency

- **A phase whose build goes red**: fix forward. Correct the source until the scoped guarded
  build is green; never discard uncommitted work to reach a passing build
  (`context/contracts/recovery.md`'s ladder, and `rules/git-workflow.md`'s "No Destructive Git on
  Uncommitted Work"). If a rollback is genuinely needed, take a snapshot first per
  `context/contracts/recovery.md`'s rollback rung, then revert.
- **If a result that research compiled will not land**: mark that phase `[BLOCKED]` and raise it
  rather than substituting a weaker same-named statement or a different decomposition
  (`rules/plan-compliance.md`). A `sorry`-bearing placeholder and a vacuous `def X := True` are
  both prohibited.
- **If the Open half must yield to L-plus critical-path work** (the user ruling of 2026-11-05
  demotes the L^▷ line): the Star half is complete and independent at the end of Phase 3 — the
  two modules share no declaration. Close Phases 4, 5 and 6 `[COMPLETED WITH EXCLUSIONS]`, each
  with a `#### Reasoned Exclusions` record whose Evidence column cites that ruling and this
  plan's own finding that nothing in the Star half depends on the Open half, and read Phase 7's
  criteria over the Star half alone. Record the Open half as a named follow-up so
  `proof_mode_instances_other_languages` can cite the deferral rather than a silent gap.
- **Reverting the whole task**: both new modules are import leaves reached only through their
  language aggregator, so the revert set is the files enumerated per phase above — the two new
  `.lean` files, two `LANGUAGE_FILE_LAYERS` rows, two aggregator import lines, the regenerated
  `FormalSystem.lean` and `typst/generated/status.typ`, the two language READMEs and the
  repository-root README's totals block, two `scripts/readme-date-baseline.txt` rows, and the
  test module's additions. Nothing else in the library imports them.
