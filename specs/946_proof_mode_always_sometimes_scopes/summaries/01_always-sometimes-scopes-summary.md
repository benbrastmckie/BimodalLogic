# Implementation Summary: Task #946

- **Task**: 946 - Proof mode: scopes for always and sometimes
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T20:00:00Z
- **Completed**: 2026-11-28T22:30:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: `proof_mode_cross_modal_scopes_mf_tf` (hard, satisfied); `proof_mode_views_tier` (satisfied)
- **Artifacts**: plans/01_always-sometimes-scopes.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`△φ = Hφ ∧ (φ ∧ Gφ)` and `▽φ = ¬△¬φ` now have proof-mode rules and a scope of their own, in TM
and in TM⁺. All seven plan phases landed: 42 declarations (26 distinct names across the two
language namespaces), one `Scope` constructor, one `carryRules` row, two `operatorSymbol` rows, a
three-way widening of `ltemporal_intro`'s direction keyword, and a new `lsometimes` tactic family.
Each of the six perpetuity principles `perpetuity1` … `perpetuity6` is re-derived by a short
proof-mode script in the acceptance tests, citing nothing under `FormalSystem/Theorems/Perpetuity/`
and using no pure rule that restates one of them.

## What Changed

- `FormalSystem/Theorems/TemporalDerived.lean` — the eleven closed TM `△`/`▽` schemata:
  `alwaysKDist`, `dniUnderFuture`, `dniUnderPast`, `dneUnderFuture`, `dneUnderPast`,
  `negFutureToAllFutureNeg`, `negPastToAllPastNeg`, `pastToSometimes`, `futureToSometimes`, and
  `sometimesToOr`/`orToSometimes` in a new `SometimesDisjunction` section. The two halves of the
  `▽φ ↔ Pφ ∨ (φ ∨ Fφ)` equivalence are pure rules, deliberately **not** registered as views.
- `FormalSystem/Theorems/GeneralizedNecessitation.lean` — `alwaysNecessitation` and
  `generalizedAlwaysK`, the fourth copy of the module's induction, plus a `private
  alwaysKDistLocal` that exists only to break a circular import (see Decisions).
- `FormalSystem/Theorems/ProofMode/Temporal.lean` — the eight TM contextual rules in a new
  `Always and sometimes` section: `alwaysPast`, `alwaysPresent`, `alwaysFuture`, `alwaysMp`,
  `sometimesIntro`, `sometimesPastIntro`, `sometimesFutureIntro`, `sometimesCases`.
- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` — `boxAlwaysKeep`, the `(□, △)`
  scope rule, in the existing scope-rule section.
- `FormalSystem/Theorems/ProofMode/{PlusRules,PlusTemporal,PlusModalTemporalBoolean}.lean` — the
  twenty TM⁺ mirrors: nine `ofTMSubst` schema transfers, the native `alwaysNecessitation`,
  `generalizedAlwaysK` as the fifth `liftContext` instance, the eight contextual rules, and the
  TM⁺ `boxAlwaysKeep`.
- `FormalSystem/Automation/ProofMode/Modal.lean` — `Scope.always` plus its `Scope.operator` arm
  and both `Scope.rule` arms; no new `throwError` arm, both languages having a rule.
- `FormalSystem/Automation/ProofMode/Meta.lean` — two `operatorSymbol` rows (`△`, `▽`).
- `FormalSystem/Automation/ProofMode/Carrying.lean` — the appended `(□, △)` row (eleventh) and
  its module-docstring table row.
- `FormalSystem/Automation/ProofMode/Temporal.lean` — `futureOrPast` widened from `TacticM Bool`
  to `TacticM Scope`, `introduceKeeping` retyped to take a `Scope`, and the `lsometimes` family
  (bare-keyword introduction and three-way `cases`) with its elaborators.
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` — the `△`/`▽` family fixtures and
  the `lsplit`/`lcases` coexistence pin; the `futureOrPast` message pin updated.
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` — the six P-scripts.
- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` — the extended `#guard` key list and
  two `(□, △)` per-row fixtures.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — four `-- @site:`-tagged `#guard_msgs`
  fixtures, one per new diagnostic site.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — two new family rows.
- `scripts/proof-mode-error-coverage-manifest.txt` — four reviewed rows, the `futureOrPast`
  template update, and the `carriedFacts | 5` justification correction (both copies of its prose).
- `docs/user-guide/proof-mode/temporal.md`, `docs/user-guide/proof-mode/modal-temporal-boolean.md`,
  `docs/user-guide/derivation-proof-mode.md` — the new capability, its two documented limitations
  and its one known trap.
- `FormalSystem/Theorems/ProofMode/README.md`, `FormalSystem/Automation/ProofMode/README.md`,
  `FormalSystem/Theorems/README.md`, `Tests/BimodalTest/Automation/README.md`, `README.md` —
  prose, filing-table rows and regenerated inventory blocks.
- `typst/generated/status.typ` — regenerated line counts at every Lean-touching phase.

## Decisions

- **`generalizedAlwaysK` reaches a `private alwaysKDistLocal`, not the public schema.**
  `TemporalDerived.lean` imports `GeneralizedNecessitation.lean`, so citing
  `TemporalDerived.alwaysKDist` from the latter would be circular. The module's own
  `tempKDistLocal` exists for the identical reason and says so; this follows that precedent. Both
  pinned declarations land at their pinned signatures and the helper is `private`.
- **Two intra-file forward references were resolved by writing the route out rather than citing
  it.** `negFutureToAllFutureNeg`/`negPastToAllPastNeg` sit in `TemporalDuality`, which precedes
  the `TemporalContraposition` section holding `dneUnderFuture`/`dneUnderPast`; and `alwaysKDist`
  sits in `DistributionVariants`, which precedes the `ConjunctionElimination` section holding the
  three `△` projections. Both keep their planned section placement and pinned signatures.
- **`lsometimes` is its own tactic family, not an `ltemporal_cases` arm.** A `▽` fact opens three
  body goals where an `F`/`P` eventuality opens one, and the existing `as` name-count check would
  read wrongly. `△` introduction added no syntax: `ltemporal_intro`'s direction was already a
  `colGt ident`.
- **The elimination wraps each body goal in the deduction theorem itself.** `sometimesCases` takes
  three object-language implications, so the elaborator opens each body goal in the context
  extended by its own witness and closes it with `deductionTheorem` before the rule receives it —
  the shape `lcases` already uses for a disjunction. No new contextual rule was added for this.
- **No new pure rule was added for P6.** Its two bridging schemata are inline terms. A first draft
  factored one out as a `private def boxDni`; it was inlined precisely because a named rule whose
  only client is P6 is the integrity-constraint-(a) violation the plan's Risks table names.

## Plan Deviations

- **Phase 1, `alwaysKDist`** altered: the three `△` projections are inline `let`-bound
  `lceImp`/`rceImp` compositions rather than citations of `alwaysImpAllPast`/`alwaysToPresent`/
  `alwaysImpAllFuture`, which are declared in a later section of the same file.
- **Phase 1, `negFutureToAllFutureNeg`/`negPastToAllPastNeg`** altered — **REVIEW ITEM**. The plan
  asks for a route through the `TemporalDuality` section's existing duality lemmas. Those two
  (`fNegG`, `pNegH`) are pure double-negation *introduction* and cannot supply the `F`/`P`-monotone
  image of double-negation *elimination* these statements need, so both are
  `contraposition (someFutureMono (Propositional.doubleNegation φ))` and its past mirror — the same
  route `dneUnderFuture`/`dneUnderPast` take, written out because those live in a later section.
- **Phase 1, `generalizedAlwaysK`** altered — **REVIEW ITEM**: reaches `private alwaysKDistLocal`
  rather than `TemporalDerived.alwaysKDist`, to avoid a circular import. See Decisions.
- **Phase 1 Scope Hypothesis overrun**: `TemporalDerived.lean` grew +210 lines against a predicted
  +90 and `GeneralizedNecessitation.lean` +82 against +40, the excess being docstrings and a new
  module-docstring inventory block. Both remain far under the 1500-line `longFile` ceiling.
- **Phase 4** altered: the two new `△` diagnostic messages were changed from
  `{operatorSymbol \`sometimes}` interpolation to the literal `▽`, so the manifest's recorded
  template is a literal the coverage checker can fullmatch. No behavioural difference.
- **Phase 5 criterion missed for P5**: the plan asks that each script be shorter than the
  corresponding `Perpetuity/` proof's **own body**. Met for P1-P4 (3/5/4/8 against 38/28/30/56),
  missed for P5 (13 against 5) — that reference body being the single composition
  `impTrans (perpetuity4 φ) (persistence φ)` over a 176-line closure.
- **Phase 5, D5 prediction contradicted**: both new audit rows measure
  `[propext, Classical.choice, Quot.sound]`, including the TM⁺ one, where D5 predicted the lighter
  TM⁺ profile. The rows pin what is measured. See Impacts.
- **Phase 6** altered — **REVIEW ITEM**: the script uses `Propositional.contraposition`,
  `Propositional.impOfNegImpNeg`, `Combinators.mp`/`thmIn`/`ctxMp`, `Axiom.modal_k_dist` and
  `DerivationTree.necessitation` beyond the plan's narrower enumeration, and `lmodal_intro` rather
  than `generalizedAlwaysK` directly. Every one is an axiom, a native constructor or a general
  propositional rule, so integrity constraint (b) holds; the deviation is from the enumeration.
- **Phase 6 budget read two ways**: 29 tactic lines (within the declared 40) inside 43 physical
  source lines (over it), the difference being continuation lines of two multi-line `lexact` terms.
- **`check-module-invariants.sh` was not re-run per phase**, per this dispatch's Batch Gate
  Deferral directive; the tier-`full` phase-close gate was discharged by the whole-project
  `lake build` plus `lake build BimodalTest` at every phase end, and the invariants gate ran once
  at Phase 7 against the finished tree.

## Verification

- Build: Success. Whole-project `lake build` exit 0 (3029 jobs) and `lake build BimodalTest`
  exit 0 (3118 jobs), both zero-warning, at every one of the seven phase closes.
- Sorry count: 0 (`lean-sorry-census.sh` over the resolved source roots)
- Vacuous count: 0
- Axiom count: 0 new `axiom` declarations; every one of the 42 new declarations measures inside
  `[propext, Classical.choice, Quot.sound]`, with no `Lean.ofReduceBool` anywhere
- Tests: Passed. `lake build BimodalTest.Automation.ProofModeTest` exit 0, zero warnings, so every
  `#guard_msgs` fixture matches and every pre-existing fixture still passes
- Files verified: Yes

Gate results at Phase 7, against the plan's recorded baselines:

| Gate | Result |
|---|---|
| `check-proof-mode-error-coverage.sh` | `RESULT: PASS`, exit 0, 151 sites (97 COVERED, 53 UNREACHABLE, 1 DYNAMIC), `uncovered: 0` — baseline 147/93 plus exactly the four new sites |
| `typst-sync-check.sh --counts-only` | `MISMATCH_COUNT=0`, exit 0 |
| `check-metalogic-cycles.sh` | exit 0, all assertions PASS |
| `check-copyright-headers.sh --strict` | exit 0, `missing: 0`, `nonconforming: 0`, `total: 810` |
| `check-header-attribution.sh --strict` | exit 0, 804 clean, 6 waived, `unreviewed candidate pairs: 0` |
| `lake exe mk_all --lib FormalSystem --check` | exit 0, "No update necessary" |
| `readme-lint.sh` | exit 1 with **8 new stale dates, 0 new missing** — identical to the recorded baseline, and no README this change touched is newly stale. The only two touched READMEs reported stale (`FormalSystem/Automation/README.md`, `FormalSystem/README.md`) carry grandfathered baseline rows, so neither stamp was bumped and no baseline row was pruned |
| `check-module-invariants.sh --emit-inventory --check` | no generated inventory block stale |

Integrity constraints:

- **(a)** No declaration added states `□φ → △φ`, `▽φ → ◇φ`, `□φ → □△φ`, `◇▽φ → ◇φ`, `◇▽φ → △◇φ`
  or `▽□φ → □△φ`, checked per statement where each lands. `boxAlwaysKeep`'s schema is
  `⊢ □P → △□P`, which is none of them; `pastToSometimes`/`futureToSometimes` each have a client
  other than a principle (the contextual `▽` introductions). No helper was added to shorten a
  script, and the one that was drafted for P6 was inlined rather than named.
- **(b)** A `run_cmd` probe over `env.header.moduleNames` reports an **empty**
  `FormalSystem.Theorems.Perpetuity*` module set for every `FormalSystem/` module this change
  edits. A grep for
  `lrewrite|lsimp|Perpetuity|perpetuity[1-6]|persistence|bridge[12]|alwaysDni|alwaysDne|alwaysMono|doubleContrapose|boxToPresent`
  over the P-scripts' bodies returns zero hits; the only hits in that section are inside its own
  documentation prose (the cost table, and the comment saying why those names are not used).

Cost comparison for the adequacy gate that follows, measured at implementation time:

| Principle | Script | Reference body | Reference closure |
|---|---|---|---|
| `perpetuity1` | 3 | 38 | — |
| `perpetuity2` | 5 | 28 | + `perpetuity1` 38 |
| `perpetuity3` | 4 | 30 | + `boxToBoxPast` 22 |
| `perpetuity4` | 8 | 56 | + `perpetuity3` 30 |
| `perpetuity5` | 13 | 5 | + `persistence` 115 + `perpetuity4` 56 |
| `perpetuity6` | 43 (29 tactic) | 97 | ~573 across `Perpetuity/` |

## Impacts

- Every downstream proof-mode user can now enter an `△` scope, carry a `□` fact into it, and
  introduce or eliminate `▽` without leaving the mode. `generalizedAlwaysK` is additionally
  available below the tree as the fourth whole-context lift, beside the modal, future and past
  copies, in both languages.
- `carryRules` has eleven rows and `Scope` five constructors. Any tool keying on either count, or
  on `operatorSymbol`'s eight-row table, reads a changed figure.
- **A measured asymmetry worth carrying forward**: the TM⁺ `boxAlwaysKeep` measures
  `[propext, Quot.sound]` on its own, but any TM⁺ *scope* script measures
  `[propext, Classical.choice, Quot.sound]`, because `ltemporal_intro always` applies
  `generalizedAlwaysK` = `liftContext` over the TM⁺ deduction theorem. The TM⁺/TM axiom asymmetry
  `AxiomAuditTest.lean` documents is a fact about the rule copies, not about scripts that use a
  scope tactic. Eighteen of the twenty new TM⁺ declarations measure the classical set for the same
  structural reason: they are `ofTMSubst` transfers of TM schemata whose routes pass through
  `deductionTheorem`.
- The `lcases`-on-`▽` defect is now documented as a known trap in the user guide, with
  `lsometimes cases` named as the sanctioned elimination. The defect itself is in `Boolean.lean`
  and belongs to the error-coverage stream.

## Follow-ups

- `lcases` on a `▽` fact succeeds and yields nonsense: `▽φ = (△¬φ) → ⊥` unifies with
  `A ∨ B = (¬A) → B` at `B := ⊥`. Documented as a trap, not fixed; the fix belongs to the module
  that owns `lcases`.
- `ltime_reflect` does not fold through `△` (the reflection is conjunct-swapped, so the fold is
  lost). Documented as a limitation; not owed by this milestone.
- No `(△, △)` carrying row was added: `△P → △△P` was not verified and no P-script needs one.
- No rows were added to `docs/theorem-index.md`.
- The P5 script is longer than its reference proof's own one-line body. If the adequacy gate reads
  that clause strictly rather than against the closure, P5 is the entry to revisit.

## References

- `specs/946_proof_mode_always_sometimes_scopes/plans/01_always-sometimes-scopes.md` — the plan,
  with per-phase verification notes and deviation annotations recorded in place
- `specs/946_proof_mode_always_sometimes_scopes/reports/01_always-sometimes-scopes.md` — the
  research report
- `specs/946_proof_mode_always_sometimes_scopes/issues.jsonl` — the issue log for this run
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` — the six P-scripts and
  their recorded cost table
