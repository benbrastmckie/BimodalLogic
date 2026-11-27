# Implementation Summary: Task #960

- **Task**: 960 - Proof mode: establish the operator-family layout
- **Status**: [IN PROGRESS]
- **Started**: 2026-11-27T10:05:00Z
- **Completed**: 2026-11-27T11:40:00Z
- **Effort**: ~1.6 hours
- **Dependencies**: None (the stated blocker, the temporal contribution, merged as PR #8)
- **Artifacts**: plans/01_operator-family-layout.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Five of the plan's six phases landed: every proof-mode rule module, tactic module, acceptance
test and guide page outside `FormalSystem/Theorems/ProofMode/TemporalComposition/` is now named
for the operator families its statements name, with every statement, proof and tactic body
byte-identical to its pre-move form. Phase 2's `TemporalComposition/` flattening is `[BLOCKED]`:
the plan's own classification forces a Lean import cycle between `Temporal.lean` and
`TemporalBoolean.lean` twice over, and the resolution is a layout ruling for
`records/proof-mode-architecture.md` rather than an implementation choice.

## What Changed

### Rule modules (`FormalSystem/Theorems/ProofMode/`)

- `Boolean.lean` — new (from `Basic.lean`): the 11 Boolean rules plus `doubleNegationIff` and
  `conjunctionSelfIff`, moved out of `ModalBoolean.lean` as a corrected misfiling.
- `Modal.lean` — new (from `Possibility.lean`): `diamondIntro` (from `Basic.lean`) and
  `diamondConsequence`.
- `Temporal.lean` — reduced to the 8 pure temporal rules; now imports `TemporalBoolean.lean`.
- `TemporalBoolean.lean` — new: the 10 closed schemata whose conclusions name an implication or a
  conjunction.
- `TemporalZTime.lean` — new (from `Discrete.lean`): its 11 declarations plus the 4 frame-class
  rules from `Temporal.lean`.
- `ModalTemporalBoolean.lean` — gained `ScopeConversions.lean`'s 4 scope conversions; the two
  files' identical `private def atom` collapsed to one.
- `PlusTemporal.lean` — reduced to its 8 pure TM⁺ temporal rules.
- `PlusTemporalBoolean.lean`, `PlusTemporalZTime.lean` — new; the latter absorbed all 10
  declarations of `PlusDiscrete.lean`.
- Deleted: `Basic.lean`, `Possibility.lean`, `Discrete.lean`, `ScopeConversions.lean`,
  `PlusDiscrete.lean`.

### Tactic modules (`FormalSystem/Automation/ProofMode/`)

- `Basic.lean` renamed to `Boolean.lean`, contents unchanged.
- `Discrete.lean`'s `lstep`, `linvariant` and `linduction` merged into `TemporalZTime.lean`
  (129 lines into 95, now 215); `Discrete.lean` deleted. No tactic changed behaviour or syntax.

### Tests (`Tests/BimodalTest/Automation/`)

- 8 per-family test files plus `ProofModeAxioms.lean` moved into `ProofMode/`, the last renamed
  `AxiomAuditTest.lean`; each file's `namespace`/`end` pair retargeted to its new module path.
- `ProofMode/ModalTest.lean` created. All 35 `example`s and 3 `#guard_msgs` blocks from
  `ProofModeTest.lean` relocated byte-identically, classified by the Automation module their
  tactics live in: Boolean 7, Modal 8 + 2 negative, Temporal 10, TemporalBoolean 1,
  TemporalZTime 6 + 1 negative.
- `ProofModeTest.lean` reduced to a 10-line import-only aggregator, name kept;
  `Tests/BimodalTest.lean`'s ten `ProofMode*` imports collapsed to one.

### Guide (`docs/user-guide/`)

- 7 flat pages moved into `proof-mode/`, the `proof-mode-` prefix dropped; `modal.md` authored
  new; `boolean.md` gained the Boolean tactic content.
- `derivation-proof-mode.md` is now index plus shared foundations: a three-tier table, an
  operator-families paragraph naming `records/proof-mode-architecture.md`, one `## Pages` section
  with 8 links, the shared scope-selection prose, and the shared `lrewrite`/`lsimp` section.

### READMEs, baselines and record scopes

- Both ProofMode READMEs carry a `## Module inventory` section: one bounded prose paragraph per
  module, outside the `BEGIN GENERATED` markers and unregistered, naming each module's rule or
  tactic groups. Four `*Last verified*` stamps bumped.
- `scripts/c16-roots-baseline.txt`: the two ProofMode rows re-keyed.
- `scripts/header-attribution-baseline.txt`: the obsolete `Automation/ProofMode/Discrete.lean`
  row deleted, four namespace-rename-only waiver rows added with their measurements.
- `specs/state.json`: the 5 forbidden `ModalTemporal*` `file_scope` paths re-pointed on records
  945 and 946 (10 occurrences, one dropped as a duplicate), and 986's moved test path re-pointed.

## Rule classification decisions

The task description asks for every classification to be listed. The test is read at the
judgment level: a rule is pure-family iff its premises and conclusion are derivability judgments
and its conclusion's formula names no other family's connective.

| Declaration | From | To | Why |
|---|---|---|---|
| `doubleNegationIff`, `conjunctionSelfIff` | `ModalBoolean.lean` | `Boolean.lean` | Name `¬`, `∧`, `↔` and no modal operator — a misfiling the merged contribution left |
| `diamondIntro` | `Basic.lean` | `Modal.lean` | Conclusion names `◇` |
| `diamondConsequence` | `Possibility.lean` | `Modal.lean` | Contextual, conclusion names `◇`; the boxed implication is a premise |
| `futureCollapse`, `pastCollapse`, `futureConjunction`, `pastConjunction`, `futureBindRule`, `pastBindRule` | `Temporal.lean` | `TemporalBoolean.lean` | Closed schemata whose conclusions are object-language implications |
| `futureAnd`, `pastAnd` | `Temporal.lean` | `TemporalBoolean.lean` | Conclusion names `∧` |
| `progressTrans`, `pastProgressTrans` | `Temporal.lean` | `TemporalBoolean.lean` | Conclusion is a `G`/`H`-scoped implication |
| `futureBackwardInduction`, `pastBackwardInduction` | `Temporal.lean` | `TemporalZTime.lean` | Explicit `FrameClass.ZTime ≤ fc` premise |
| `nextConsequence`, `prevConsequence` | `Temporal.lean` | `TemporalZTime.lean` | Adjacent-point rules; filed with the frame class the record assigns them |
| all 11 of `Discrete.lean` | `Discrete.lean` | `TemporalZTime.lean` | Each carries the ZTime certificate or is derived at `FrameClass.ZTime` |
| `boxIteration`, `futureIteration`, `pastIteration`, `boxToStability` | `ScopeConversions.lean` | `ModalTemporalBoolean.lean` | Scope conversions; the record files them there and rejects a `ModalTemporal` module by name |
| `futureAnd`, `pastAnd`, `progressTrans`, `pastProgressTrans` (TM⁺) | `PlusTemporal.lean` | `PlusTemporalBoolean.lean` | Same test, TM⁺ mirror |
| `futureBackwardInduction`, `pastBackwardInduction`, `nextConsequence`, `prevConsequence` (TM⁺) | `PlusTemporal.lean` | `PlusTemporalZTime.lean` | Same test, TM⁺ mirror |
| all 10 of `PlusDiscrete.lean` | `PlusDiscrete.lean` | `PlusTemporalZTime.lean` | Same test, TM⁺ mirror |

`gWeaken`, which the plan assigns to `TemporalBoolean.lean`, was NOT moved: that instruction is
one half of the blocked cycle. It stays in `TemporalComposition/Temporal.lean`.

## Decisions

- **`Temporal.lean` imports `TemporalBoolean.lean`.** `futureBind`/`pastBind` are pure temporal
  but apply `futureBindRule`/`pastBindRule`, which the purity test files as TemporalBoolean. A
  pure family module importing its interaction module is therefore expected here, not an error.
- **The five `private` TM⁺ transfer helpers are duplicated per file.** `private` is file-scoped,
  so a three-way split cannot share them; duplication matches this tree's existing convention
  (`PlusDiscrete.lean` and `PlusTemporal.lean` already each carried their own `atom`/`assign`, as
  do `ModalBoolean.lean` and `ModalTemporalBoolean.lean`).
- **`PlusDiscrete.lean`'s 2-argument `private def assign` became `assignPair`** to avoid a
  same-name clash with `PlusTemporal.lean`'s 3-argument helper in the merged
  `PlusTemporalZTime.lean`. `nextK` and `prevK` are its only two call sites; no statement changed.
- **Four `*Last verified*` stamps bumped, not two.** Two of the `readme-lint.sh` findings
  (`Congruence/README.md`, `TemporalComposition/README.md`) were caused by this plan's own import
  re-points inside those directories.
- **Record 960's own moved-away source paths stay in its `file_scope`.** They are its territory,
  and the DONE-WHEN criterion binds only records that are still open.
- **No sorry, no axiom, no placeholder.** Nothing in this plan states a theorem.

## Plan Deviations

Every deviation is annotated inline on the plan's own checklist items. Summarised:

- **Phase 2 is `[BLOCKED]`** on the `TemporalComposition/` flattening. Its TM⁺ half (the
  `PlusTemporal.lean` split, the `PlusDiscrete.lean` merge, every import re-point) is complete
  and green. Four phase-2 items are annotated blocked or skipped; see the next section.
- **Phase 2** altered: `PlusDiscrete.lean`'s `assign` landed as `assignPair`.
- **Phase 2** skipped: the `TemporalComposition/TemporalZTime.lean` attribution waiver re-point is
  not owed — the path survives, and the gate is green with the row untouched.
- **Phase 3** altered: the aggregator's `Discrete` import had to be RE-POINTED to
  `Automation.ProofMode.TemporalZTime`, not dropped. The deleted `Discrete.lean` was the sole
  importer of `TemporalZTime`, so dropping the line silently removed five tactics from every
  test's scope while `lake build` stayed green. Only `lake test` caught it, with 50 errors.
- **Phase 3** altered: the `Automation/ProofMode/Discrete.lean` waiver row was DELETED rather than
  re-pointed — the merge target already names `Benjamin Brast-McKie`, so no waiver is owed, and
  the row's stamp would not have matched that file's `Authors:` block.
- **Phase 4** altered: two of sixteen pinned `#print axioms` rows in `AxiomAuditTest.lean` were
  re-wrapped. The longer namespace pushes `[propext, Classical.choice, Quot.sound]` past Lean's
  pretty-printer width. Every pinned axiom SET is byte-identical.
- **Phase 4** altered: the `c16-roots-baseline.txt` `ProofModeTest` row did not drop to zero, it
  MOVED. Its single `docBlame` finding is the undocumented `opaque projectionContract`, which
  travels with its own example to `ProofMode/BooleanTest.lean`.
- **Phase 4** widened: C12/C13 went red on 8 paths, not 4, so `records/proof-mode.md`, the four
  guide pages, `AxiomAuditTest.lean`'s own docstring and `TemporalTest.lean`'s in-file reference
  were re-pointed too, keeping no commit boundary red.
- **Phase 5** altered: there are 8 pages under `proof-mode/`, not the 9 the plan states twice.
  Widened: the index's remaining per-family temporal rows moved onto their family pages, so the
  index is genuinely index plus shared foundations.
- **Phase 6** altered: 4 stamps bumped and 9 (not 10) remain as the standing baseline; 26 open
  `proof_mode_*` records scanned, not 16; record 986 needed an unpredicted re-point; and
  `scripts/verify-all.sh` was not run — see Verification.

## Verification

- Build: Success. `lake build` green at every phase boundary and at the end
  (3029/3030 jobs, 0 `error:` occurrences, guard exit 0).
- Tests: Passed. `lake test` green (3114 jobs, 0 errors). 35 `example`s and 3 `#guard_msgs`
  blocks verified present across the destination files and byte-identical to their pre-split
  form, checked mechanically against `git show HEAD:` of the pre-split aggregator.
- Sorry count: 0 (`lean-sorry-census.sh` over the resolved source roots).
- Vacuous count: 0.
- Axiom count: 0 new `axiom` declarations.
- `scripts/check-module-invariants.sh`: 0 FAIL across every check, including C1, C2, C3, C5,
  C12, C13, C16 (both halves), C32, C33 and INV.
- `scripts/check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib`:
  `unreviewed candidate pairs: 0`.
- `scripts/typst-sync-check.sh`: PASS on `status.typ`, the module map and the machine appendix.
- `scripts/readme-lint.sh FormalSystem`: 9 new stale dates, every one on a path outside this
  plan's file scope. Standing baseline, not attributable to this plan.
- **The complete gate set was DEFERRED, not run.** This dispatch is one of several
  `implement`-phase dispatches inside one multi-task `/orchestrate` batch; its directive defers
  `scripts/verify-all.sh` plus `verify-deploy.sh` to the once-per-invocation batch stage at the
  end of the invocation. The scoped discharge run here instead is
  `bash .claude/scripts/verify-touched.sh` (no arguments), over 138 derived touched paths.
- Files verified: Yes.

## Impacts

- Every other open `proof_mode_*` record now files its work into a layout whose module, test and
  guide-page names exist on disk, which is the point of landing this record first.
- `FormalSystem/Theorems/ProofMode/TemporalComposition/` is the one directory still outside the
  scheme. Until the layout ruling lands, a contributor adding a leads-to rule should add it
  there, not to `TemporalBoolean.lean`.
- `Tests/BimodalTest.lean` now reaches every proof-mode fixture through one import. A new
  per-family test file must be added to `ProofModeTest.lean`'s import list or it is never built.
- Any future module deletion in this tree must check whether the deleted module was the sole
  importer of something else: `lake build` cannot see that breakage, because `FormalSystem.lean`
  imports every module directly.

## Follow-ups

- **The phase-2 blocker needs a ruling** in `records/proof-mode-architecture.md` on the import
  direction between a pure family module and its interaction module, then a revised phase 2. Two
  candidate resolutions, with their costs, are recorded in the plan's `**BLOCKER** (Phase 2)`
  entry.
- Nine `readme-lint.sh` stale-date findings remain outside this plan's scope.
- `records/proof-mode-architecture.md`'s own Interactions table assigns "leads-to consequence,
  transitivity and cases" to `TemporalBoolean` by name; resolution 2 of the blocker would need
  that line amended.

## References

- `specs/960_proof_mode_split_shared_test_and_guide_files/plans/01_operator-family-layout.md`
- `specs/960_proof_mode_split_shared_test_and_guide_files/reports/01_operator-family-layout.md`
- `records/proof-mode-architecture.md`, `records/proof-mode.md`
- `docs/development/LEAN_STYLE_GUIDE.md` §4 (Copyright-Header Authorship)
- Phase handoffs under `specs/960_proof_mode_split_shared_test_and_guide_files/handoffs/`
