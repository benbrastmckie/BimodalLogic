# Implementation Plan: Proof mode leads-to and invariance library

- **Task**: 956 - Proof mode: leads-to and invariance library
- **Status**: [IMPLEMENTING]
- **Effort**: 10.5 hours
- **Dependencies**: 948, 950, 952, 953 (all `completed` in `specs/state.json`; none blocks this task)
- **Research Inputs**: `specs/956_proof_mode_leads_to_invariance_library/reports/01_leads-to-invariance-library.md`
- **Artifacts**: plans/01_leads-to-invariance-library.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true
- **Starting commit**: `e91c8985bdab55c76adc86405b7d456e9cd470e1` (`task 956: complete research`) — every gate baseline recorded below was measured against this commit.

## Overview

Extend the strict leads-to layer that pull request #8 contributed into the full TLA/UNITY safety
and liveness rule set in its present-inclusive form: invariance, leads-to reflexivity,
implication-to-leads-to, transitivity, disjunction, consequence, and finite well-founded
progress — each a pure derivation-producing rule stated once over the abstract `Tense` interface,
with a `liveness` tactic family, acceptance tests and a guide page. Both definitional points the
task record deferred to the plan are settled under `## Decisions` below, each on a compiled
measurement rather than a reading. The strict rules are NOT re-proved; they become the layer
underneath, reached by the stated bridge rule `leadsToOfStrict`.

Done when: the sixteen declarations pinned under `## Lean Challenge Statements` exist and
elaborate, the `liveness` tactics apply them at TM and TM⁺, `Tests/BimodalTest/Automation/ProofMode/LivenessTest.lean`
carries worked examples in both directions at both languages plus a `#guard_msgs` fixture per new
`throwError` site, and `docs/user-guide/proof-mode/liveness.md` states the leads-to definition.

### Research Integration

The research report's five compiled probes settle the definitional core, and this plan carries
their declaration list forward rather than re-deriving it. Integrated findings:

- Present-inclusive leads-to is `weakAll t (φ → weakEv t ψ)` over a generic `Tense L D`, with
  `weakAll t A = Sig.and A (t.all A)` and `weakEv t A = Sig.or A (t.ev A)`. At TM, `weakAll
  tmFutureTense A` is `Formula.weakFuture A` by `rfl`; the present-inclusive *eventually* has no
  named operator at either language (Probe 5).
- Present-inclusive transitivity needs `ev (A ∨ B) → (ev A ∨ ev B)`, which needs the duality
  `¬ ev ¬A → all A`. `Tense` deliberately carries no duality (`Temporal.lean:57-59`). The schema
  already exists, supplied at all four `Tense` values of TM and TM⁺ (Probe 3; re-verified live
  below).
- Finite well-founded progress is a head-greatest `List L` recursion with a `Type`-valued premise
  bundle whose `fc` is EXPLICIT — the implicit-`fc` form does not elaborate (Probe 4, recorded
  FAIL).
- Present-inclusive invariance is a repackaging of `Discrete.invariantRule`, not a new induction
  (Probe 6).
- The declared `file_scope` is short; this plan declares the full set per phase.

### Prior Plan Reference

No prior plan. This is the task's first plan round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap phases are added. The task record files this work under milestone
M10, stream "specification reasoning", per `records/proof-mode.md`.

### Premise Re-Validation

The dispatch flagged the task description's architecture/coordination paragraph as carrying
trigger-class claims. Each was re-checked against live state at the starting commit; results,
including the ones that only confirm the description:

| Claim | Verdict |
|---|---|
| PRs #7, #8 merged; #9 open | **#7 and #8 CONFIRMED merged** (2026-11-22, 2026-11-25). **#9 is CLOSED, not open and not merged**; it was re-proposed as #10, merged 2026-11-24. `gh pr list --state all` re-run at this commit, agreeing with the research report. |
| #8 supplies the strict rules on `G(A → F B)` | CONFIRMED. `TemporalBoolean.{leadsToConseq, leadsToConseqFormula, leadsToCompose, progressConseq, progressDisj, progressCompose}` present in `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` (lines 121-202); `lprogress using/cases/consequence/trans` present in `FormalSystem/Automation/ProofMode/TemporalBoolean.lean`. Not re-proved by this plan. |
| Expected new modules: `Liveness.lean` in each ProofMode directory | **PARTLY FALSE.** Only `FormalSystem/Automation/ProofMode/Liveness.lean` is created. There is NO `FormalSystem/Theorems/ProofMode/Liveness.lean`: the architecture record files these rules under Temporal-with-Boolean and Temporal-at-ZTime, which are existing modules, and the declared `file_scope` agrees. |
| Test layout "BasicTest, ModalTest, TemporalTest, DiscreteTest" | **FALSE as a description of the tree.** The live convention is module-keyed, one file per tactic MODULE: 17 files under `Tests/BimodalTest/Automation/ProofMode/`, including `TemporalBooleanProgressTest.lean` (the `lprogress` file). `LivenessTest.lean` is consistent with that convention; the four names quoted in the description are not present. |
| Guide is an index plus one page per family | CONFIRMED. `docs/user-guide/derivation-proof-mode.md:40-53` lists 13 pages under `docs/user-guide/proof-mode/`. |
| Dependencies as filed | CONFIRMED: 948, 950, 952, 953 all `completed`. The removed edge on `proof_mode_instances_other_languages` is absent from the record's `dependencies` array. |
| `DiscreteStep.allOfNotEv`'s "this bundle is its only consumer" | CONFIRMED present at `TemporalZTime.lean:106-115`, and this task makes it FALSE. Corrected in Phase 3. |

### Measured Gate Baselines (at the starting commit)

Recorded here, not inherited from dispatch prose, because three of these gates are NOT green at
the starting commit and every criterion naming them below is phrased relative to these numbers.

| Gate | Baseline | Note |
|---|---|---|
| `bash scripts/check-module-invariants.sh` | **FAIL (exit 1), exactly 2 failing groups** | C5: 4 unresolved module paths (`BimodalLib/INDEX.md:320,329,334`, `docs/development/proof-mode-adequacy-perpetuity.md:309`). C16: 1 entry above the `scripts/c16-roots-baseline.txt` ceiling — `BimodalLib.Diagnostics.Emit docBlame` count 8, no baseline entry. **Every other group PASSes**, including INV, C6, C15, C23, C26, C33, C38, C9D. Both failures are outside this task's file scope. |
| `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` | **FAIL (exit 1): 10 new stale dates, 0 new missing dates** | Neither ProofMode README is among them; both are stamped `2026-11-30`. |
| `bash scripts/check-proof-mode-error-coverage.sh` | **PASS**: 201 sites — 131 COVERED, 69 UNREACHABLE, 1 DYNAMIC, 0 uncovered | Absolute criteria are legitimate here (green at the starting commit). |
| `bash scripts/typst-sync-check.sh --counts-only` | **PASS**, `MISMATCH_COUNT=0` | Absolute criteria legitimate. |
| `bash scripts/check-metalogic-cycles.sh` | **PASS** | Absolute criteria legitimate. |
| `bash scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib` | **PASS**, 0 unreviewed candidate pairs | Absolute criteria legitimate. |

Secondary measurements used below, all at the starting commit:

- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`: **354 lines**. `TemporalZTime.lean`: **865 lines**.
- **No `set_option linter.style.longFile` baseline is declared in either `ProofMode` directory**, and none is needed: the `longFile` linter's `candidate` for an 865-line file is `max(1500, 1000) = 1500`, so the ceiling is not approached by this task's additions (gate-collisions Condition 7 is measured inapplicable, not merely assumed so).
- `FormalSystem.lean` is the generated root with **821 import lines** (C33), one per `.lean` under `FormalSystem/`.
- `docs/theorem-index.md` contains **zero** `ProofMode` rows, so gate-collisions Condition 9's C15 `Paper:`-line obligation does not reach this task's new declarations.

## Goals & Non-Goals

**Goals**:
- `weakAll`, `weakEv`, `leadsTo` -- the present-inclusive operators and the named leads-to abbreviation, stated generically over `Tense`.
- `weakAllIntro`, `leadsToRefl`, `leadsToOfImp`, `leadsToOfStrict` -- introduction, reflexivity, implication-to-leads-to, and the bridge from the strict form `lprogress` uses.
- `evDisj`, `weakEvBind`, `leadsToTransW`, `leadsToDisj`, `leadsToConseqW` -- eventuality disjunction, the inclusive bind, transitivity, disjunction and consequence.
- `disj`, `WFPremises`, `wfProgress` -- finite well-founded progress over a head-greatest family.
- `weakInvariant` -- present-inclusive invariance at integer time.

**Non-Goals**:
- Re-proving any strict leads-to rule contributed by #8. `leadsToOfStrict` relates the two layers; no second copy is proved.
- A `Fin n`-indexed or ordinal-indexed well-founded progress schema. The object language has no quantifiers; the finite-family rule is the whole of it.
- New per-language named operators (`Formula.weakSomeFuture`, `PlusFormula.weakFuture`) or new `register_lview_sig` rows. Those are owed by the views tier, not by this task — see Decision 5. `FormalSystem/Syntax/Formula.lean`, `FormalSystem/PlusLanguage/Formula.lean` and `FormalSystem/Tactic/TemporalFormulaViews.lean` stay untouched.
- Any new field on `Tense` or on any existing class, and any supply of the duality at TM⁻, TM* or TM▷ — see Decision 3.
- Repairing the two pre-existing `check-module-invariants.sh` failures (C5, C16) or the 10 pre-existing stale README dates. All are outside this task's file scope and stay at baseline.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A `.lean` line-count change blocks the commit via `.githooks/pre-commit` (gate-collisions Condition 1, surface (b)) | H | H (certain) | Every phase that stages a `.lean` path declares `typst/generated/status.typ` in its own `Files to modify` and runs `lake build` then `bash scripts/typst-sync-check.sh --fix` then stages that file, in the SAME phase. `--fix` needs a built library; the scoped build in each phase supplies it. |
| `--wfail` turns a lint warning into a build failure (Condition 8) | H | M | The one warning the probes produced was `unusedVariables` on `wfProgress`'s bound head; bind it `_a`. Treat every warning as a failure when judging a phase green. |
| The module-inventory blocks and library root go stale when a file is added (Condition 9: C33, `FAIL INV`) | M | H (certain) | Phase 4 runs `lake exe mk_all --lib FormalSystem` in the same phase as the new file; Phase 6 runs `bash scripts/check-module-invariants.sh --emit-inventory` and declares every block file it rewrites. INV is checked at verification time, not commit time, so the regeneration may legitimately sit in Phase 6 while the declaration is owed earlier. |
| `TemporalZTime.lean` imports `Temporal`, NOT `TemporalBoolean`, so `weakAll` is unreachable there | M | H (certain) | Phase 3 states invariance's conclusion UNFOLDED as `Sig.and A (t.all A)`, which is `TemporalBoolean.weakAll t A` by `rfl` (`weakAll` is a plain `def`). **No new import edge is added**, so `check-metalogic-cycles.sh` Assertion B (equality against a frozen allowlist, fails on surplus — Condition 5) is not disturbed. |
| A new `throwError` site fails `check-proof-mode-error-coverage.sh` on arrival | H | H (certain) | Phase 4 is `atomic-batch`: each new site gets its manifest row in `scripts/proof-mode-error-coverage-manifest.txt` AND a Tier-A tagged fixture (`-- @site: Liveness.lean#<decl>#<ordinal>`) in `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` in the same commit as the site itself. Tier A, not Tier B: Tier B additionally requires the template to fullmatch exactly one site corpus-wide, which a new wording cannot be assumed to do. |
| `check-proof-mode-error-coverage.sh` check 6 (import closure) fails when `LivenessTest.lean` is added | M | H (certain) | Phase 5 adds the `import BimodalTest.Automation.ProofMode.LivenessTest` line to `Tests/BimodalTest/Automation/ProofModeTest.lean` in the same phase as the new test file. |
| A bare `lake build` proves nothing about the new tests (`defaultTargets = ["FormalSystem"]`, `lakefile.toml:34`) | H | H (certain) | Every criterion touching `Tests/**` names `lake build BimodalTest` as a SECOND guarded invocation, never only the bare form. |
| A repo-wide gate's pre-existing findings are read as this task's regressions (Condition 4) | M | M | Every criterion naming `check-module-invariants.sh` is PER-CHECK against the baselines table above; every criterion naming `readme-lint.sh` is scoped to the two ProofMode READMEs plus a non-increase of the recorded 10-stale-date count. |
| `readme-lint.sh` Check 4 marks a ProofMode README stale once the implementation commit lands on a later date | M | M | Phase 6 bumps both `Last verified` stamps to the date of the commit that lands the change (currently `2026-11-30` in both files). |
| C38 is assumed to police the edited files and is scheduled for | L | L | **It does not.** C38's purity check reads only `ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean`; `TemporalBoolean.lean` and `TemporalZTime.lean` are outside its file set unless `C38_FILES` is overridden. No C38 work is scheduled, deliberately. |
| C26 fails on a verbatim probe promotion (Condition 6) | L | L | Every name pinned under `## Lean Challenge Statements` is lowerCamelCase or a capitalized Type-valued `def` (`WFPremises`), with no non-trailing underscore. The promotion is NOT verbatim where a probe used a snake_case name. |

## Decisions

Both definitional points the task record deferred to the plan are settled here, together with the
one siting choice the research report left explicitly open and two scope rulings.

**Decision 1 — present-inclusive leads-to is defined generically over `Tense`, not per language.**
`weakAll t A := Sig.and A (t.all A)`, `weakEv t A := Sig.or A (t.ev A)`,
`leadsTo t φ ψ := weakAll t (HasImp.imp φ (weakEv t ψ))`, all in
`FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`. Grounds: every rule must hold for TM and
TM⁺, which is what the abstract frontend interface exists for, and the generic form is measured
to carry every rule. The strict form `lprogress` uses is related to it by `leadsToOfStrict`, which
takes the strict guarantee's present instance alongside its persistent form — the irreflexivity
the task record names is exactly what that extra premise supplies.

**Decision 2 — finite well-founded progress is a head-greatest `List L` recursion.** `disj` folds
`Sig.or` over the family with `⊥` at the empty family; `WFPremises` is a `Type`-valued recursion,
`PUnit` at `[]` and `D fc Γ (leadsTo t a (Sig.or ψ (disj l))) × WFPremises … l` at `a :: l`;
`wfProgress` recurses on the list. Grounds: with a head-greatest family, "strictly lower than
`a`" is literally the tail, so the rule needs no index arithmetic and no `<`-decidability, and
`⊥` as the empty disjunction makes the base case the closed `⊥ → weakEv ψ`. `fc` is an EXPLICIT
parameter of `WFPremises`: the implicit form cannot elaborate (`don't know how to synthesize
implicit argument fc`, measured). No `Fin n` form is added.

**Decision 3 — the duality is an explicit rule hypothesis, reached by the tactics from the
existing `DiscreteStep.allOfNotEv` field. No interface member is added.** This is the one open
siting choice the research report identified, and it is decided against both options that report
weighed. The pure rules that need `¬ ev ¬A → all A` (`evDisj` and everything above it) take it as
an explicit argument of its schema type, exactly as `Discrete.*` rules take a `DiscreteStep`
bundle as a parameter; the rules therefore stay frame-polymorphic. The `liveness` tactics obtain
it per language from `DiscreteStep.allOfNotEv` through the existing `judgment.discreteStep?`
accessor. Grounds, in order of weight:

1. **Zero interface change.** No new class, no new field, no edit to any existing instance.
2. **A field on the `TemporalBoolean` class would force a supply at TM⁻, where it is not free.**
   `MinusFormula.someFuture φ = (φ.neg.allFuture).neg` (`FormalSystem/MinusLanguage/Formula.lean:134`),
   so `¬ ev ¬A` there is `¬¬(G ¬¬A)`, not `G A` — a real double-negation derivation, unmeasured,
   and outside a done-state that names TM and TM⁺ only. At TM and TM⁺ the schema is already
   supplied and is the identity (`Instances/TM.lean:556,571`; `Instances/Plus.lean:385,410`).
3. **A field on `Tense` would contradict that structure's own stated design** (`Temporal.lean:57-59`:
   "the existential operator is supplied rather than computed").

The accepted cost, stated rather than hidden: the `liveness` TACTICS are available only at a
language with integer-time data, where the RULES they apply hold at every frame class. This is
recorded in the guide page and in the `Liveness.lean` module docstring as a tactic-level
residual, and it is strictly additive — a later record adding a dedicated duality bundle can
re-point the tactics without touching a single rule. `DiscreteStep.allOfNotEv`'s docstring claim
that "this bundle is its only consumer" becomes false and is corrected in Phase 3.

**Decision 4 — `wfProgress` is filed under Temporal-with-Boolean, not at ZTime.** The task
record's architecture paragraph files "invariance and well-founded progress" at
`TemporalZTime`. That filing was written before the measurement and is not followed for
well-founded progress: the rule is built from `leadsToRefl`, `leadsToDisj` and inclusive
transitivity alone and holds at EVERY frame class, and the architecture record files a rule at a
frame class only when it holds only there. Only `weakInvariant` goes in `TemporalZTime.lean`,
because it consumes the ZTime-gated `Discrete.invariantRule`. Both files are already members of
the declared `file_scope`, so this changes no scope.

**Decision 5 — no new per-language operator names or view rows.** Stating the definition as
`G'(φ → F'ψ)` with per-language named operators would require `Formula.weakSomeFuture` /
`weakSomePast` plus `_expand` theorems and `register_lview_sig` lines, and — for TM⁺ —
`PlusFormula.weakFuture` / `weakPast`, none of which exist. `records/proof-mode-architecture.md`'s
"Where the work sits" table files "inclusive forms" and the weak/dual temporal view registry
under `proof_mode_views_tier`, which is NOT a dependency of this task. The guide therefore states
the definition with the generic operators this plan defines, naming `Formula.weakFuture` only
where it already exists. This keeps three files and their generated-surface churn out of scope.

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

Phases within the same wave can execute in parallel. This plan is fully sequential by design:
Phases 1-5 each stage `typst/generated/status.typ`, so two of them running concurrently would
collide on that one generated file.

### Phase 1: Present-Inclusive Operators and the Base Rules [COMPLETED]

**Goal**: `weakAll`, `weakEv` and `leadsTo` exist generically over `Tense`, with introduction,
reflexivity, implication-to-leads-to and the bridge to the strict form, all elaborating.

**Tasks**:
- [x] In `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`, open a new `### Present-inclusive leads-to` section after the existing strict leads-to rules, with a section docstring stating the definition and naming `leadsToOfStrict` as the bridge to the strict layer.
- [x] Add `weakAll`, `weakEv`, `leadsTo` with the signatures pinned under `## Lean Challenge Statements`. Record in `weakAll`'s docstring the measured `rfl` identification with `Formula.weakFuture` / `Formula.weakPast` at TM, and that the present-inclusive *eventually* has no named per-language operator at either language (Decision 5).
- [x] Add `weakAllIntro`, `leadsToRefl`, `leadsToOfImp`, `leadsToOfStrict`, promoting the research report's Probe 1 bodies rather than re-deriving them. Rename any probe-local snake_case `def` to lowerCamelCase before promotion (gate-collisions Condition 6: `theorem` is exempt from C26, `def` is not). *(deviation: altered — `leadsToOfImp` carries `[ConjElim L D]` as an explicit instance binder, which the pinned Challenge block omits; the probe bodies the plan promotes use `Boolean.conjElimL`/`conjElimR`, the pin's `sorry` bodies did not force the instance, the plan's own sibling `Discrete` block carries it, and all five language instances supply it)*
- [x] Use `Boolean.impPost` / `Boolean.impCompose` or `Temporal.scopeMp` for the leads-to composition steps, as `progressConseq` and `progressDisj` already do. Do NOT reach for `Boolean.impTransFormula` under `modusPonens`: the report records that it composes in the opposite order from what these steps need.
- [x] Append `Benjamin Brast-McKie` to the file header's `Authors:` line if absent (it is present today; verify rather than assume). *(completed — verified present, not assumed: `Authors: Tanner Duve, Benjamin Brast-McKie`)*
- [x] Run `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalBoolean`.
- [x] Run `bash scripts/typst-sync-check.sh --fix`, then stage `typst/generated/status.typ` together with the Lean file.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase adds 7 declarations in 1 Lean file, estimated at roughly 120-160 added lines. Confirm at implementation time by `wc -l FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` against the plan-recorded 354-line baseline; a materially larger figure means a rule was re-derived rather than promoted from the probe, and is a signal to re-read the report's Appendix before continuing. The 7-declaration count and the 354-line baseline are both carried from the research report's probe list and re-measured here at the starting commit.

**Tier Justification**: the scoped `lake-build-guard.sh` build of this one module covers the Lean surface the edit actually moves, since no existing signature changes and only new declarations are added, and `bash .claude/scripts/verify-touched.sh` over this phase's harvested paths covers the declared shell-side set, which `suite_selection_select` was run over and returns these 22 suites for (the repository-root README enters the harvested set through the harvester's ancestor-chain inventory-README expansion, which is what widens the output beyond the two suites a bare Lean path alone yields): test-check-record-versioning.sh, test-check-task-references.sh, test-dispatch-worktree.sh, test-gate-cache-equivalence.sh, test-gate3-parallel-equivalence.sh, test-gate3-strict-equivalence.sh, test-index-entries-schema.sh, test-lean-src-roots.sh, test-lint-agent-contracts.sh, test-lint-dead-command-recommendations.sh, test-lint-extension-readme-table.sh, test-manifest-scripts-sync.sh, test-milestone-ref-land.sh, test-milestone-review-handoff.sh, test-orchestrate-batch-admit.sh, test-plan-file-scope-harvest.sh, test-record-version-patterns.sh, test-script-inventory.sh, test-slice-greenness.sh, test-slice-series.sh, test-validate-artifact.sh, test-validate-state.sh.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` - the three definitions and the four base rules, in a new section
- `typst/generated/status.typ` - coupled generated surface: the FormalSystem line count moves, and the pre-commit hook BLOCKS the commit on drift, so regeneration is same-phase
- `FormalSystem/Theorems/ProofMode/README.md` - coupled generated surface: its inventory block carries this file's line count; INV is a verification-time check, not commit-blocking, so the regeneration itself lands in Phase 6
- `FormalSystem/Theorems/README.md` - coupled generated surface: its subdirectory inventory block carries the ProofMode row's line count; regenerated in Phase 6
- `FormalSystem/README.md` - coupled generated surface named by the harvester's ancestor-chain expansion; its block is rows=loose and may well not move, so it is declared conservatively and regenerated in Phase 6
- `README.md` - coupled generated surface: the repository-root block carries the live FormalSystem line totals; regenerated in Phase 6

**Verification**:
- The scoped `lake-build-guard.sh` build of `FormalSystem.Theorems.ProofMode.TemporalBoolean` exits 0 with zero diagnostics, warnings included (`--wfail` makes a warning a failure).
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0` (absolute criterion: this gate is measured PASS at the starting commit).
- `git commit` of the staged set succeeds, i.e. the pre-commit hook does not block.

---

### Phase 2: Inclusive Transitivity, Disjunction, Consequence and Finite Well-Founded Progress [COMPLETED]

**Goal**: the duality-consuming rules and the finite well-founded progress family exist and
elaborate, completing the pure rule set in `TemporalBoolean.lean`.

**Tasks**:
- [x] Add the internal helpers `evEv`, `evDisj`, `evWeakEv`, `weakEvBindFormula`, `allWeakAll` in that order, promoting Probe 2's bodies. `evEv` needs NO duality (it follows from `four` and `bind`); `evDisj` and everything above it take the duality as the explicit hypothesis `dual` of the schema type pinned under `## Lean Challenge Statements` (Decision 3). *(deviation: altered — landed order is `evEv`, `evDisj`, `evWeakEv`, `weakEvBind`, `weakEvBindFormula`, `allWeakAll`, since declaration-before-use forbids `weakEvBindFormula` preceding the `weakEvBind` it applies; same declaration set, same decomposition)*
- [x] Add `weakEvBind`, `leadsToTransW`, `leadsToDisj`, and derive `leadsToConseqW` from `leadsToTransW` and `leadsToOfImp` rather than re-proving it. *(deviation: altered — `weakEvBind` was implemented at its PINNED signature, which takes `hφ` and concludes `weakEv t ψ`, not at the probe's implication-returning form; the probe's form is recovered as `weakEvBindFormula`, and `leadsToTransW`'s `present` step routes through it)*
- [x] Add `disj`, the `botImp` helper, `WFPremises` and `wfProgress` (Decision 2). `fc` is an EXPLICIT parameter of `WFPremises`. Bind `wfProgress`'s step-case head as `_a`: the probe's `a` produced an `unusedVariables` warning, which is a CI failure under `--wfail`.
- [x] Discharge each nested deduction's context-membership obligation with `by simp [Γ]` over the local `let`-bound context names, as the surrounding rules in this file already do. Do not name a `let` `scoped`: it is a reserved token.
- [x] Run the scoped build, then `bash scripts/typst-sync-check.sh --fix`, then stage `typst/generated/status.typ` with the Lean file.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase adds 13 declarations (5 helpers, 4 inclusive rules, 4 well-founded-progress members) in the same 1 Lean file, estimated at roughly 180-230 added lines on top of Phase 1's result. Confirm by re-measuring the file's line count at phase end; the running total must stay far below the 1500-line `longFile` ceiling, whose inapplicability at these magnitudes is measured in `### Measured Gate Baselines` above. The declaration list is carried from the research report's Probes 2 and 4.

**Tier Justification**: the scoped build of this single module covers the edit, which adds declarations to one file and changes no existing signature and no import edge, and `bash .claude/scripts/verify-touched.sh` over this phase's harvested paths covers the declared shell-side set, which `suite_selection_select` was run over and returns these 22 suites for (the same harvested set as Phase 1): test-check-record-versioning.sh, test-check-task-references.sh, test-dispatch-worktree.sh, test-gate-cache-equivalence.sh, test-gate3-parallel-equivalence.sh, test-gate3-strict-equivalence.sh, test-index-entries-schema.sh, test-lean-src-roots.sh, test-lint-agent-contracts.sh, test-lint-dead-command-recommendations.sh, test-lint-extension-readme-table.sh, test-manifest-scripts-sync.sh, test-milestone-ref-land.sh, test-milestone-review-handoff.sh, test-orchestrate-batch-admit.sh, test-plan-file-scope-harvest.sh, test-record-version-patterns.sh, test-script-inventory.sh, test-slice-greenness.sh, test-slice-series.sh, test-validate-artifact.sh, test-validate-state.sh.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` - the duality-consuming rules and the well-founded progress family
- `typst/generated/status.typ` - coupled generated surface, commit-blocking, same-phase regeneration
- `FormalSystem/Theorems/ProofMode/README.md` - coupled generated surface: its inventory block carries this file's line count; INV is a verification-time check, not commit-blocking, so the regeneration itself lands in Phase 6
- `FormalSystem/Theorems/README.md` - coupled generated surface: its subdirectory inventory block carries the ProofMode row's line count; regenerated in Phase 6
- `FormalSystem/README.md` - coupled generated surface named by the harvester's ancestor-chain expansion; its block is rows=loose and may well not move, so it is declared conservatively and regenerated in Phase 6
- `README.md` - coupled generated surface: the repository-root block carries the live FormalSystem line totals; regenerated in Phase 6

**Verification**:
- The scoped `lake-build-guard.sh` build of `FormalSystem.Theorems.ProofMode.TemporalBoolean` exits 0 with zero diagnostics INCLUDING warnings; specifically, no `unusedVariables` warning on `wfProgress`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
- Every one of the 15 `TemporalBoolean`-namespace identifiers pinned under `## Lean Challenge Statements` resolves in the file, checked by name (an exact-name sweep, never a shared prefix — gate-collisions Condition 3(b)).

---

### Phase 3: Present-Inclusive Invariance at Integer Time [COMPLETED]

**Goal**: `Discrete.weakInvariant` exists in `TemporalZTime.lean`, and
`DiscreteStep.allOfNotEv`'s now-false uniqueness claim is corrected.

**Tasks**:
- [x] Add `Discrete.weakInvariant` to `FormalSystem/Theorems/ProofMode/TemporalZTime.lean`, mirroring `Discrete.invariant`'s existing signature (line 793) with the conclusion strengthened to `Sig.and A (t.all A)`. Body: `Boolean.conjIntro` over `hInit` and `Discrete.invariant ds dsOpp hFrame Γ hInit hNow hScope`.
- [x] State in the declaration's docstring that `Sig.and A (t.all A)` IS `TemporalBoolean.weakAll t A` by `rfl`, and that it is written unfolded here because `TemporalZTime` imports `Temporal` and not `TemporalBoolean`, so adding the name would require a new import edge this plan deliberately does not add. **Add no `import` line to this file.**
- [x] Correct `DiscreteStep.allOfNotEv`'s docstring (`TemporalZTime.lean:106-115`): the sentence "this bundle is its only consumer" is now false. Replace it with a statement that the bundle remains the only per-language SOURCE of the schema and that the `liveness` tactics are a second consumer, reaching it through `judgment.discreteStep?` — this is a target that exists today, verified at this plan's starting commit; if the sentence has been reworded by the time this phase runs, correct whatever the live wording asserts about uniqueness rather than searching for the exact string. *(completed — the live wording was corrected rather than string-matched; the replacement avoids the literal phrase this phase's own criterion greps for)*
- [x] Run the scoped build of `FormalSystem.Theorems.ProofMode.TemporalZTime`, then `bash scripts/typst-sync-check.sh --fix`, then stage `typst/generated/status.typ`.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase adds exactly 1 declaration and edits 1 docstring in 1 Lean file, estimated at under 30 added lines against the plan-recorded 865-line baseline of `TemporalZTime.lean`. The phase deliberately EXCLUDES any new `import` line in that file; confirm at implementation time that `git diff` of this file touches no line in its import block, and that the conclusion is written unfolded as `Sig.and A (t.all A)` rather than as `weakAll` — the task list above requires exactly that and nothing it excludes.

**Tier Justification**: the scoped build of this one module covers the edit, which adds one declaration and no import edge, leaving `check-metalogic-cycles.sh`'s surplus-sensitive Assertion B untouched, and `bash .claude/scripts/verify-touched.sh` over this phase's harvested paths covers the declared shell-side set, which `suite_selection_select` was run over and returns these 22 suites for: test-check-record-versioning.sh, test-check-task-references.sh, test-dispatch-worktree.sh, test-gate-cache-equivalence.sh, test-gate3-parallel-equivalence.sh, test-gate3-strict-equivalence.sh, test-index-entries-schema.sh, test-lean-src-roots.sh, test-lint-agent-contracts.sh, test-lint-dead-command-recommendations.sh, test-lint-extension-readme-table.sh, test-manifest-scripts-sync.sh, test-milestone-ref-land.sh, test-milestone-review-handoff.sh, test-orchestrate-batch-admit.sh, test-plan-file-scope-harvest.sh, test-record-version-patterns.sh, test-script-inventory.sh, test-slice-greenness.sh, test-slice-series.sh, test-validate-artifact.sh, test-validate-state.sh.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - the weakInvariant declaration, and the allOfNotEv docstring correction
- `typst/generated/status.typ` - coupled generated surface, commit-blocking, same-phase regeneration
- `FormalSystem/Theorems/ProofMode/README.md` - coupled generated surface: its inventory block carries this file's line count; INV is a verification-time check, not commit-blocking, so the regeneration itself lands in Phase 6
- `FormalSystem/Theorems/README.md` - coupled generated surface: its subdirectory inventory block carries the ProofMode row's line count; regenerated in Phase 6
- `FormalSystem/README.md` - coupled generated surface named by the harvester's ancestor-chain expansion; its block is rows=loose and may well not move, so it is declared conservatively and regenerated in Phase 6
- `README.md` - coupled generated surface: the repository-root block carries the live FormalSystem line totals; regenerated in Phase 6

**Verification**:
- The scoped `lake-build-guard.sh` build of `FormalSystem.Theorems.ProofMode.TemporalZTime` exits 0 with zero diagnostics, warnings included.
- `bash scripts/check-metalogic-cycles.sh` exits 0 (absolute criterion: measured PASS at the starting commit, and this phase adds no import edge).
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
- `grep -n "only consumer" FormalSystem/Theorems/ProofMode/TemporalZTime.lean` returns nothing, and the docstring names the `liveness` tactics as a consumer.

---

### Phase 4: The `liveness` Tactic Family [COMPLETED]

**Goal**: `FormalSystem/Automation/ProofMode/Liveness.lean` exists and its tactics apply the
Phase 1-3 rules at TM and TM⁺, with every new `throwError` site reviewed and pinned.

**Tasks**:
- [x] Create `FormalSystem/Automation/ProofMode/Liveness.lean` importing `FormalSystem.Automation.ProofMode.TemporalZTime` (which transitively supplies `Temporal`'s `Judgment` helpers and `discreteStep?`), with the Mathlib-shaped copyright header and a module docstring that states the leads-to definition and records the tactic-level residual from Decision 3.
- [x] Implement the tactic surface, following `Automation/ProofMode/TemporalBoolean.lean`'s private-`MetaM`-helper-then-`syntax`-then-`elab_rules` shape: `lleadsto refl`, `lleadsto of_imp`, `lleadsto of_strict using <term>`, `lleadsto trans using <term>`, `lleadsto cases`, `lleadsto consequence using <term>`, `linvariant weak` (or the equivalent extension of the existing `linvariant`), and `lprogress wf using [<term>,…]`. Each assembles native `DerivationTree` / `PlusDerivationTree` constructors and the proved rules only — nothing semantic may stand in for a derivation.
- [x] Obtain the duality per language via `judgment.discreteStep? past` and project `allOfNotEv` from it; where the bundle is absent, reuse the existing refusal wording rather than inventing a second message for the same condition. *(deviation: altered — the bundle-absence refusal reuses the existing integer-time wording as instructed, but the duality is eta-expanded over `{fc'}` and `A` via `withLocalDecl`/`mkLambdaFVars` so the rules receive the unapplied ∀-schema rather than one instance of it)*
- [x] For EVERY new `throwError` / `throwErrorAt` site: add one row to `scripts/proof-mode-error-coverage-manifest.txt` in the live `basename | declaration | ordinal | DISPOSITION | ANCHOR | template` format, and add a Tier-A tagged fixture to `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — a `-- @site: Liveness.lean#<declaration>#<ordinal>` comment immediately above a `/-- error: … -/` + `#guard_msgs in` + `example` block whose pinned message fullmatches the site's template. Tier A, not Tier B (Risks table). *(deviation: altered — nine sites, not twelve: the three ways a present-inclusive universal goal can fail were folded into one `Option`-returning reader, and the `future`/`past` word is refused at the PARSER, because a reader would have carried the same template as `TemporalZTime.lean#pastDirection#1`, whose untagged Tier-B credit requires its template to fullmatch exactly one site corpus-wide)*
- [x] Add `import FormalSystem.Automation.ProofMode.Liveness` to `FormalSystem/Automation/ProofMode.lean`, in the alphabetical position its neighbours use.
- [x] Run `lake exe mk_all --lib FormalSystem` and stage the regenerated `FormalSystem.lean` (C33: the root must be byte-for-byte the generated file; its import count moves from the recorded 821 to 822).
- [x] Run `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem` and then `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` — the second is REQUIRED: `lakefile.toml:34` sets `defaultTargets = ["FormalSystem"]`, so the first elaborates no acceptance test and says nothing about the `ErrorTest.lean` fixtures.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase creates 1 new Lean module estimated at 180-260 lines and asserts that the whole declared 6-file set lands in ONE commit. The count of new `throwError` sites is NOT predicted here — it falls out of the tactic surface the implementer writes — so confirm it at implementation time by running `bash scripts/check-proof-mode-error-coverage.sh` and reading its own site enumeration for `Liveness.lean`, and add exactly one manifest row and one Tier-A fixture per enumerated site. The 821-import and 201-site figures this phase moves are both measured at the starting commit in `### Measured Gate Baselines` above.

**Tier Justification**: the two guarded builds, `FormalSystem` plus the enumerated direct dependent `BimodalTest`, cover the one-hop blast radius of the new module and the changed library root, which is what `interface` requires and no cheaper tier reaches, and `bash .claude/scripts/verify-touched.sh` over this phase's harvested paths covers the declared shell-side set, which `suite_selection_select` was run over and returns these 22 suites for: test-check-record-versioning.sh, test-check-task-references.sh, test-dispatch-worktree.sh, test-gate-cache-equivalence.sh, test-gate3-parallel-equivalence.sh, test-gate3-strict-equivalence.sh, test-index-entries-schema.sh, test-lean-src-roots.sh, test-lint-agent-contracts.sh, test-lint-dead-command-recommendations.sh, test-lint-extension-readme-table.sh, test-manifest-scripts-sync.sh, test-milestone-ref-land.sh, test-milestone-review-handoff.sh, test-orchestrate-batch-admit.sh, test-plan-file-scope-harvest.sh, test-record-version-patterns.sh, test-script-inventory.sh, test-slice-greenness.sh, test-slice-series.sh, test-validate-artifact.sh, test-validate-state.sh.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Liveness.lean` - NEW: the `liveness` tactic family
- `FormalSystem/Automation/ProofMode.lean` - one import line for the new module
- `FormalSystem.lean` - the generated library root, regenerated because a file was added (C33); the regenerating command is named in this phase's task list
- `scripts/proof-mode-error-coverage-manifest.txt` - one reviewed row per new diagnostic site
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - one Tier-A tagged guard_msgs fixture per new diagnostic site
- `typst/generated/status.typ` - coupled generated surface: the FormalSystem file count, the FormalSystem line count and the tests line count all move; commit-blocking, so regeneration is same-phase
- `FormalSystem/Automation/ProofMode/README.md` - coupled generated surface: its inventory block gains the new file's row; INV is verification-time, not commit-blocking, so the regeneration lands in Phase 6
- `FormalSystem/Automation/README.md` - coupled generated surface: its subdirectory inventory block carries the ProofMode row's file and line counts; regenerated in Phase 6
- `FormalSystem/README.md` - coupled generated surface named by the harvester's ancestor-chain expansion; declared conservatively and regenerated in Phase 6
- `README.md` - coupled generated surface: the repository-root block carries the live FormalSystem file count and line totals; regenerated in Phase 6

**Verification**:
- Both guarded builds exit 0 with zero diagnostics, warnings included: `-- build FormalSystem` AND `-- build BimodalTest`.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered : 0` and a site total of 201 plus the number of new sites this phase added (absolute criterion: measured PASS at the starting commit with 201 sites, 0 uncovered).
- `bash scripts/check-copyright-headers.sh --strict FormalSystem Tests BimodalTools BimodalLib` exits 0 — the new file carries a conforming header.
- `bash scripts/check-module-invariants.sh` is read PER-CHECK, not by exit code: C33 PASS (822 import lines, byte-for-byte generated), C26 PASS, C5 baseline-unchanged at exactly the 4 findings recorded above, C16 baseline-unchanged at exactly the 1 `BimodalLib.Diagnostics.Emit docBlame` entry. `FAIL INV` is EXPECTED here and is reconciled in Phase 6.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 5: Acceptance Tests [COMPLETED]

**Goal**: `Tests/BimodalTest/Automation/ProofMode/LivenessTest.lean` carries worked examples for
every new tactic in both directions at both TM and TM⁺, and is reachable from the aggregator.

**Tasks**:
- [x] Create `Tests/BimodalTest/Automation/ProofMode/LivenessTest.lean` following `TemporalBooleanProgressTest.lean`'s shape: Mathlib-shaped header, `import FormalSystem.Automation.ProofMode`, a module docstring stating the coverage matrix, `open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage`, `namespace BimodalTest.Automation.ProofMode.LivenessTest`, and a `variable` line for the formula and context binders.
- [x] Write worked examples covering: reflexivity; implication-to-leads-to; the bridge from a strict `G(A → F B)` guarantee; transitivity; disjunction of sources; consequence; present-inclusive invariance; and finite well-founded progress over a concrete three-member head-greatest family. Each in the future and the past direction, at TM and at TM⁺. *(completed — all 32 cells present: 8 rule groups x 2 directions x 2 languages, none deferred by comment)*
- [x] Add `import BimodalTest.Automation.ProofMode.LivenessTest` to `Tests/BimodalTest/Automation/ProofModeTest.lean`, in the alphabetical position its neighbours use. This is required by `check-proof-mode-error-coverage.sh` check 6 (import closure), not merely conventional.
- [x] Confirm the existing acceptance tests still pass UNCHANGED: no edit to any pre-existing test file other than the one `ErrorTest.lean` addition Phase 4 made and this one aggregator import line.
- [x] Run `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest`, then `bash scripts/typst-sync-check.sh --fix`, then stage `typst/generated/status.typ`.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts a coverage matrix of 8 rule groups × 2 directions × 2 languages, estimated at 200-280 lines in 1 new test file plus 1 import line in the aggregator. Confirm at implementation time that every cell either has an example or carries an inline comment naming the cell and why it is deliberately not repeated — the live `TemporalBooleanProgressTest.lean` sets that precedent for a cell covered elsewhere. The 17-file test-directory figure and the module-keyed naming convention are carried from the research report and re-verified live in `### Premise Re-Validation`.

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` is the one check that actually elaborates the new fixtures, since a bare `lake build` elaborates no acceptance test at all, and `bash .claude/scripts/verify-touched.sh` over this phase's harvested paths covers the declared shell-side set, which `suite_selection_select` was run over and returns exactly test-plan-file-scope-harvest.sh and test-validate-artifact.sh for; this phase declares no `FormalSystem/**` path, so no ancestor-chain inventory README enters the harvested set and the output stays narrow.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/LivenessTest.lean` - NEW: the acceptance-test fixtures
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - one `import` line, required by the import-closure check
- `typst/generated/status.typ` - coupled generated surface: the tests line count moves; commit-blocking, so regeneration is same-phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with zero diagnostics, warnings included — this is the criterion that the new fixtures and every pre-existing acceptance test both elaborate.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0, with check 6 reporting every `Tests/BimodalTest/Automation/ProofMode/*.lean` imported by the aggregator.
- `git diff --stat` against the Phase 4 commit touches no pre-existing test file other than `ProofModeTest.lean`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 6: Guide Page, READMEs and Generated-Surface Reconciliation [COMPLETED]

**Goal**: the user guide states the leads-to definition, both ProofMode READMEs describe the new
module and rules, and every generated inventory block is current.

**Tasks**:
- [x] Create `docs/user-guide/proof-mode/liveness.md` following `temporal-boolean-progress.md`'s shape: a short prose statement of the definition — `φ ↝ ψ := G'(φ → F'ψ)` with `G'A = A ∧ GA` and `F'A = A ∨ FA`, and the past mirror with `H'` and `P'` — the relation to the strict form `lprogress` uses, a command/obligations table with one row per new tactic, a statement of the finite-family form of well-founded progress, the tactic-level residual from Decision 3, and a back-link to `../derivation-proof-mode.md`.
- [x] Add the page's line to `docs/user-guide/derivation-proof-mode.md`'s `## Pages` list, placed after the `temporal-boolean-progress.md` line.
- [x] Extend `FormalSystem/Automation/ProofMode/README.md`'s hand-written `## Module inventory` section with a paragraph for `Liveness.lean`, and `FormalSystem/Theorems/ProofMode/README.md`'s corresponding paragraphs for `TemporalBoolean.lean` and `TemporalZTime.lean` with the new rule groups. Do NOT hand-edit either file's `<!-- BEGIN GENERATED: inventory … -->` table.
- [x] Bump the `Last verified:` stamp in both READMEs to the date of the commit that lands this phase (`FormalSystem/Theorems/ProofMode/README.md:212` and `FormalSystem/Automation/ProofMode/README.md:167`, both `2026-11-30` today). `readme-lint.sh` Check 4 dates each directory against its last commit, so a stamp older than the commit date is a new stale finding. *(completed — verified rather than bumped: both stamps already read `2026-11-30`, which IS the date the phase commit lands)*
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory` to regenerate every generated inventory block, then `git status --short` to see exactly which files it rewrote, and stage each one. The declared list below is a hypothesis; stage whatever the regeneration actually touched. *(completed — rewrote exactly the 5 files INV named, which CORRECTS the Scope Hypothesis in both directions: `FormalSystem/README.md` did drift, `FormalSystem/Theorems/README.md` did not)*
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` if it drifted. *(completed — `status.typ` did not drift in this phase, so it was not staged)*

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that `bash scripts/check-module-invariants.sh --emit-inventory` rewrites at most the six generated-block files declared below, and that two of the six very likely do NOT move: `FormalSystem/README.md` carries a rows=loose block that a subdirectory change should not touch, and it plus `FormalSystem/Theorems/README.md` are declared because the harvester's ancestor-chain expansion names them, not because either was measured to drift. The set was derived by reading the BEGIN GENERATED inventory headers at the starting commit; `FormalSystem/Metalogic/README.md` carries seven blocks, none of which cover ProofMode, and is deliberately excluded. Confirm by reading `git status --short` after the regeneration, stage exactly what it rewrote, and declare any file outside this set that it touched; the phase succeeds on the actual set, not on this prediction.

**Files to modify**:
- `docs/user-guide/proof-mode/liveness.md` - NEW: the guide page stating the leads-to definition
- `docs/user-guide/derivation-proof-mode.md` - one line in the Pages list
- `FormalSystem/Automation/ProofMode/README.md` - hand-written paragraph added for Liveness.lean; Last verified stamp bumped; inventory table regenerated
- `FormalSystem/Theorems/ProofMode/README.md` - hand-written paragraphs extended for the new rule groups; Last verified stamp bumped; inventory table regenerated
- `FormalSystem/Automation/README.md` - regenerated subdirectory inventory block (the ProofMode row's file and line counts moved)
- `README.md` - regenerated inventory block: the repository-root block for dir=FormalSystem rows=totals, whose live .lean file count moves from 821 to 822 and whose line totals move
- `FormalSystem/Theorems/README.md` - regenerated subdirectory inventory block (the Theorems/ProofMode row's line counts moved)
- `FormalSystem/README.md` - regenerated inventory block, declared conservatively: its block is rows=loose and a subdirectory change should not move it
- `typst/generated/status.typ` - coupled generated surface, staged if it drifted

**Verification**:
- `bash scripts/check-module-invariants.sh` read PER-CHECK, not by exit code (this gate is measured FAIL at the starting commit): **INV PASS** — every generated inventory block current, every hand-maintained one exhaustive; **C33 PASS**; **C6, C15, C23, C26, C38, C9D PASS**; **C5 baseline-unchanged** at exactly the 4 findings recorded in `### Measured Gate Baselines`; **C16 baseline-unchanged** at exactly the 1 `BimodalLib.Diagnostics.Emit docBlame` entry.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports **no stale or missing finding naming either ProofMode README**, and its `N new stale dates` figure does not exceed the plan-recorded baseline of 10 (this gate is measured FAIL at the starting commit; the criterion is baseline-relative, and its exit status is read alongside the finding list rather than a stdout diff alone).
- `bash scripts/typst-sync-check.sh` (the full, bare form, not `--counts-only`) exits 0 — Check 1 additionally resolves every backticked span this phase added to the guide and READMEs.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered : 0`.
- Both guarded builds exit 0 with zero diagnostics: `-- build FormalSystem` and `-- build BimodalTest`.
- **In-dispatch obligation under `/orchestrate`**: run `bash .claude/scripts/verify-touched.sh` over this phase's own touched paths as the scoped touched-path check, and record explicitly that the complete gate set — `bash scripts/verify-all.sh`'s twelve checks and `bash .claude/scripts/verify-deploy.sh` — is DEFERRED to the orchestration close's once-per-invocation batch gate stage, not independently run here. Under a standalone, non-orchestrated run with no orchestration close to defer to, run `bash scripts/verify-all.sh` directly instead, reading its `check-module-invariants.sh` and `readme-lint.sh` rows per-check against the baselines above.

## Lean Challenge Statements

Every signature below was compiled against the live tree at the starting commit (`lake env lean`,
exit 0, warnings limited to the expected `declaration uses 'sorry'` on each of the sixteen
declarations). The `dual` hypothesis is the duality schema taken as an explicit argument, per
Decision 3 — no new interface member appears in any statement.

```lean
import FormalSystem.Theorems.ProofMode.TemporalBoolean
import FormalSystem.Theorems.ProofMode.TemporalZTime

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace TemporalBoolean

section Challenge

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}

/-- The present-inclusive universal operator, `G'A = A ∧ G A`. -/
def weakAll (t : Tense L D) (A : L) : L := sorry

/-- The present-inclusive existential operator, `F'A = A ∨ F A`. -/
def weakEv (t : Tense L D) (A : L) : L := sorry

/-- Present-inclusive leads-to, `φ ↝ ψ := G'(φ → F'ψ)`. -/
def leadsTo (t : Tense L D) (φ ψ : L) : L := sorry

def weakAllIntro (t : Tense L D) (Γ : List L) {A : L}
    (hNow : D fc Γ A) (hAll : D fc Γ (t.all A)) :
    D fc Γ (weakAll t A) := sorry

def leadsToRefl (t : Tense L D) (Γ : List L) (φ : L) :
    D fc Γ (leadsTo t φ φ) := sorry

def leadsToOfImp (t : Tense L D) (Γ : List L) {φ ψ : L}
    (h : D fc Γ (weakAll t (HasImp.imp φ ψ))) :
    D fc Γ (leadsTo t φ ψ) := sorry

def leadsToOfStrict (t : Tense L D) (Γ : List L) {φ ψ : L}
    (hNow : D fc Γ (HasImp.imp φ (t.ev ψ)))
    (hAll : D fc Γ (t.all (HasImp.imp φ (t.ev ψ)))) :
    D fc Γ (leadsTo t φ ψ) := sorry

def evDisj (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (φ ψ : L) :
    D fc [] (HasImp.imp (t.ev (Sig.or φ ψ)) (Sig.or (t.ev φ) (t.ev ψ))) := sorry

def weakEvBind (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ ψ : L}
    (h : D fc Γ (leadsTo t φ ψ)) (hφ : D fc Γ (weakEv t φ)) :
    D fc Γ (weakEv t ψ) := sorry

def leadsToTransW (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ ψ χ : L}
    (h₁ : D fc Γ (leadsTo t φ ψ)) (h₂ : D fc Γ (leadsTo t ψ χ)) :
    D fc Γ (leadsTo t φ χ) := sorry

def leadsToDisj (t : Tense L D) (Γ : List L) {φ₁ φ₂ ψ : L}
    (h₁ : D fc Γ (leadsTo t φ₁ ψ)) (h₂ : D fc Γ (leadsTo t φ₂ ψ)) :
    D fc Γ (leadsTo t (Sig.or φ₁ φ₂) ψ) := sorry

def leadsToConseqW (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ' φ ψ ψ' : L}
    (hPre : D fc Γ (weakAll t (HasImp.imp φ' φ)))
    (hPost : D fc Γ (weakAll t (HasImp.imp ψ ψ')))
    (h : D fc Γ (leadsTo t φ ψ)) :
    D fc Γ (leadsTo t φ' ψ') := sorry

/-- The finite disjunction of a family, `⊥` at the empty family. -/
def disj (l : List L) : L := sorry

/-- The premise bundle of finite well-founded progress, recursive on a head-greatest family. -/
def WFPremises (fc : FrameClass) (t : Tense L D) (Γ : List L) (ψ : L) : List L → Type := sorry

def wfProgress (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) (ψ : L) (family : List L)
    (premises : WFPremises fc t Γ ψ family) :
    D fc Γ (leadsTo t (disj family) ψ) := sorry

end Challenge

end TemporalBoolean

namespace Discrete

section Challenge

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  [ConjElim L D] {fc : FrameClass}
  {t t' : Tense L D} {s : StrictTense L D t} {s' : StrictTense L D t'}

def weakInvariant (ds : DiscreteStep L D t t' s s') (dsOpp : DiscreteStep L D t' t s' s)
    (hFrame : FrameClass.ZTime ≤ fc) (Γ : List L) {A : L}
    (hInit : D fc Γ A) (hNow : D fc Γ (HasImp.imp A (step s A)))
    (hScope : D fc Γ (t.all (HasImp.imp A (step s A)))) :
    D fc Γ (Sig.and A (t.all A)) := sorry

end Challenge

end Discrete

end FormalSystem.Theorems.ProofMode
```

## Testing & Validation

- [x] All sixteen pinned declarations exist with the pinned signatures and elaborate with zero diagnostics, warnings included (`--wfail`).
- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem` exits 0.
- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 — the separate invocation the acceptance tests require.
- [x] Every pre-existing acceptance test passes unchanged; the only pre-existing test files touched are `ProofModeTest.lean` (one import line) and `ErrorTest.lean` (new Tier-A fixtures).
- [x] `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered : 0`, every new `throwError` site carrying a reviewed manifest row and a message-asserting fixture.
- [x] `bash scripts/typst-sync-check.sh` (full form) exits 0.
- [x] `bash scripts/check-module-invariants.sh` read per-check: INV, C6, C15, C23, C26, C33, C38, C9D PASS; C5 and C16 baseline-unchanged at the recorded findings.
- [x] `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` reports no finding naming either ProofMode README, and no increase above the recorded 10-new-stale-date baseline.
- [x] `bash scripts/check-copyright-headers.sh --strict FormalSystem Tests BimodalTools BimodalLib` and `bash scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib` both exit 0.
- [x] Worked examples cover every new tactic in both directions at both TM and TM⁺, or carry an inline comment naming the cell covered elsewhere.
- [x] The guide page states the leads-to definition explicitly, as the task's done-when requires.

## Artifacts & Outputs

- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` — the present-inclusive definitions and fifteen rules (Phases 1-2)
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` — `Discrete.weakInvariant` and the corrected `allOfNotEv` docstring (Phase 3)
- `FormalSystem/Automation/ProofMode/Liveness.lean` — the `liveness` tactic family (Phase 4)
- `FormalSystem/Automation/ProofMode.lean`, `FormalSystem.lean` — import and generated library root (Phase 4)
- `scripts/proof-mode-error-coverage-manifest.txt`, `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — one reviewed row and one Tier-A fixture per new diagnostic site (Phase 4)
- `Tests/BimodalTest/Automation/ProofMode/LivenessTest.lean`, `Tests/BimodalTest/Automation/ProofModeTest.lean` — acceptance tests and the aggregator import (Phase 5)
- `docs/user-guide/proof-mode/liveness.md`, `docs/user-guide/derivation-proof-mode.md` — the guide page and its index line (Phase 6)
- `FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Theorems/ProofMode/README.md`, `FormalSystem/Automation/README.md`, `FormalSystem/Theorems/README.md`, `FormalSystem/README.md`, `README.md` -- hand-written paragraphs, `Last verified` stamps and regenerated inventory blocks (Phase 6; the last two are declared conservatively and may not move)
- `typst/generated/status.typ` — regenerated in every `.lean`-touching phase (Phases 1-6)

## Rollback/Contingency

Every phase lands as its own commit against the recorded starting commit
`e91c8985bdab55c76adc86405b7d456e9cd470e1`, so reverting is a `git revert` of the phase commits
in reverse order; no phase leaves a pre-existing declaration altered, and the only pre-existing
declaration touched at all is a docstring (Phase 3). Nothing in this plan needs the working tree
discarded.

Should a phase need a genuine rollback of uncommitted work, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape,
including its out-of-scope override flag — not a bare precautionary checkpoint. An ordinary
defensive checkpoint before a long Phase 2 or Phase 4 session uses
`bash .claude/scripts/git-snapshot.sh 956 --no-revert`, which is durable without reverting the
working tree.

Two contingency branches worth naming in advance:

- **If `evDisj` cannot be derived from the duality hypothesis as Probe 2 recorded**, the fallback
  is NOT to add a `Tense` field: mark the phase `[BLOCKED]` and raise it, since the pinned
  Challenge statement would then be wrong and `rules/plan-compliance.md` forbids quietly editing
  either side. Transitivity, consequence and well-founded progress all sit downstream of it;
  reflexivity, implication-to-leads-to, the strict bridge, disjunction and invariance do not, and
  those five plus the three definitions are a coherent partial landing.
- **If the duality turns out to be unreachable from `judgment.discreteStep?` in the elaborator**
  (Phase 4), the rules from Phases 1-3 are unaffected and already satisfy the pure-rule half of
  the done-state. Record the tactic-level gap as a Reasoned Exclusion rather than reaching for an
  interface change outside this plan's scope.
