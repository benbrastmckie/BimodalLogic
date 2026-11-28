# Implementation Summary: Task #960

- **Task**: 960 - Proof mode: establish the operator-family layout
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T01:00:35Z
- **Completed**: 2026-11-28T02:05:00Z
- **Effort**: ~1 hour (phases 2, 7 and 8; phases 1, 3, 4, 5, 6 landed in earlier cycles)
- **Dependencies**: the purity-criterion and import-direction design ruling (task 1004, `[COMPLETED]`), whose record amendment is landed in `records/proof-mode-architecture.md`
- **Artifacts**: plans/02_operator-family-layout.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Completed the last three phases of the operator-family layout. Phase 2 moved the 23 closed
theorem schemata out of the proof-mode tree into the derived-theorem layer below it and deleted
`ProofMode/Temporal.lean`'s import of `ProofMode/TemporalBoolean.lean`, dissolving both named
import cycles. Phase 7 flattened `FormalSystem/Theorems/ProofMode/TemporalComposition/` into the
six flat family modules plus the TM⁺ base, deleting the directory and its aggregator. Phase 8
reconciled the path-keyed surfaces the two phases invalidated. No statement changed anywhere;
79 declarations moved, and exactly four proof terms were rewritten.

## What Changed

**Phase 2 — 23 closed schemata leave the proof-mode tree.**

- `FormalSystem/Theorems/TemporalDerived.lean` — gained 16 schemata (`reflectThm`, `gWeaken`
  beside `gImpliesGId`, `untilIntroRule`, `sinceIntroRule`, `futureCollapse`, `pastCollapse`,
  `futureConjunction`, `pastConjunction`, `futureBindRule`, `pastBindRule`, the four
  `leadsTo*Rule`, `nextOfAllFutureRule`, `prevOfAllPastRule`); 843 → 1,025 lines
- `FormalSystem/Theorems/DeductionTheorem.lean` — gained `closed2`, `closed3`
- `FormalSystem/Theorems/Propositional/Core.lean` — gained `casesRule`
- `FormalSystem/Theorems/DiscreteUnfolding.lean` — gained `untilContractRule`,
  `sinceContractRule`, `untilExpandRule`, `sinceExpandRule`
- `FormalSystem/Theorems/ProofMode/Temporal.lean` — `TemporalBoolean` import deleted, replaced by
  `FormalSystem.Theorems.TemporalDerived`
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` — its 6 closed schemata removed
- the three `TemporalComposition/` modules — 17 schemata removed, references re-pointed
- `Tests/BimodalTest/Automation/ProofMode/TemporalBooleanTest.lean` — one fully-qualified name
  re-pointed; the example itself unchanged

**Phase 7 — the flattening.**

- `ProofMode/Temporal.lean` — gained contextual time reflection, Until/Since introduction,
  temporal 4, and `futureMp`/`pastMp`; imports nothing from `ProofMode/`
- `ProofMode/TemporalBoolean.lean` — gained the eight leads-to and progress rules; now imports
  `ProofMode/Temporal.lean`, the one permitted direction
- `ProofMode/TemporalZTime.lean` — gained the eight adjacent-time contextual rules; added
  `ProofMode.Boolean` for `orCases`
- `ProofMode/PlusRules.lean` — gained the family-neutral `TemporalSchema` vocabulary
  (`atom`, `assign4`, `apply2`, `apply3`); `atom` merged into the former private `schemaAtom`
- `ProofMode/PlusTemporal.lean` — gained the TM⁺ reflection, introduction and temporal 4 rules;
  imports `ModalTemporalBoolean`
- `ProofMode/PlusTemporalBoolean.lean`, `ProofMode/PlusTemporalZTime.lean` — gained their TM⁺
  leads-to, contraction/expansion and adjacent-persistence rules
- `FormalSystem/Theorems/ProofMode/TemporalComposition/` and `TemporalComposition.lean` — deleted
- `ProofMode.lean`, `Automation/ProofMode/Temporal.lean`, `Automation/ProofMode/Carrying.lean` —
  aggregator import removed or replaced
- `scripts/header-attribution-baseline.txt` — the waiver row on the deleted path retired

**Phase 8 — reconciliation.**

- `BimodalLib/Theorems/Boolean/Base.lean`, `TemporalBoolean/Base.lean`, `TemporalBoolean/ZTime.lean`
  — 20 `register_theorem` rows added (registry 196 → 216 rows)
- `FormalSystem/Theorems/ProofMode/README.md` — `TemporalComposition/` section replaced by a
  "Where a relocated closed schema now lives" table naming the four destination modules; the
  seven receiving modules' prose updated; descriptions and `*Last verified*` re-supplied
- `scripts/readme-date-baseline.txt` — two rows pruned, as the lint recommended
- `specs/state.json` — this record's `file_scope` reconciled, 100 → 72 entries
- generated artifacts regenerated: `FormalSystem.lean`, `typst/generated/status.typ`, and the
  inventory blocks in five READMEs

## Decisions

- **Three qualification changes forced by the move were applied rather than worked around.**
  `closed2`/`closed3` land in `namespace FormalSystem.Metalogic.Core`, which every proof-mode
  module already opens, so their TM call sites needed no edit at all; only the TM⁺ sites, which
  spelled them `Theorems.ProofMode.closed{2,3}`, were re-pointed.
- **TM⁺ `untilIntro`/`sinceIntro` go through `transferBinary` over the TM contextual rules**,
  never over a TM closed schema, so the TM⁺ side never reaches below the tree for one. Verified:
  neither declaration mentions `untilIntroRule` or `sinceIntroRule`.
- **`TemporalSchema` is spelled qualified in the three `Plus` family modules** rather than opened,
  because each already declares its own `private def atom` and opening would collide.
  Deduplicating those three private copies was left out of scope.
- **`FormalSystem/README.md`'s `*Last verified*` stamp was deliberately not bumped**: it asserts
  `readme-lint.sh exit 0`, which is not currently true.
- **The `header-attribution-baseline.txt` waiver on the deleted path was retired, not re-pointed**,
  because both flattened destinations already name the contributor, so the declined candidate pair
  cannot arise there.

## Plan Deviations

- **Phase 2** altered: only two of the four `leadsTo*Rule` proof bodies needed a rewrite. The two
  `past*` mirrors route through `reflectThm` of the future schema, never through a contextual rule,
  so their bodies are byte-unchanged. A signature/body differ over `git show HEAD:` copies of all
  23 relocations measured 0 signature changes, 2 genuine proof-term rewrites, and 5
  qualification-only re-spellings.
- **Phase 2** altered: the declared `Files to modify` list under-enumerated by three files (one
  test file and two generated inventory READMEs), all annotated inline.
- **Phase 7** altered: `ProofMode.lean` and `Automation/ProofMode/Temporal.lean` needed the
  aggregator import DELETED, not re-pointed; only `Carrying.lean` needed replacements, and it
  needed two.
- **Phase 7** altered: the `TemporalSchema.atom`/`schemaAtom` merge was done by renaming 21 call
  sites onto one declaration rather than adding an alias.
- **Phase 7** altered: the `header-attribution-baseline.txt` waiver row was retired rather than
  re-pointed.
- **Phase 8** altered: three of five READMEs bumped, with `FormalSystem/README.md` deliberately
  excluded; two cleared baseline rows pruned.
- **Phase 8** skipped: the four-path `file_scope` extension was already satisfied.
- Full inline annotations are on the plan's own checklist items.

## Verification

- Build: Success — full `lake build` exit 0, 3025 jobs, 0 errors, through the guard. Every
  non-default lakefile root also builds clean: `BimodalLib` (3063 jobs) and
  `BimodalLibTest`/`BimodalTools`/`BimodalToolsTest` (2793 jobs), both exit 0.
- Sorry count: 0
- Vacuous count: 0 introduced. The repo-wide grep heuristic reports 2, both pre-existing and in
  files this task never touched (`FormalSystem/Semantics/PointTransport.lean:215`'s `AnyPoint`,
  an honest always-true relation, and `FormalSystem/Examples/TemporalStructures.lean:495`, whose
  goal genuinely unfolds to `True`). Identical to the `HEAD` baseline.
- Axiom count: 14, byte-identical to the `HEAD` baseline; no axiom introduced.
- Tests: Passed — `lake test` exit 0, 3110 jobs, 0 errors, every pre-existing example unchanged.
- Statement fidelity: 0 of 79 moved declarations changed signature. Phase 2's 23 and phase 7's 56
  were each diffed against `git show <pre-move-commit>:` copies of their source modules.
- `scripts/check-module-invariants.sh`: 52 PASS, **0 FAIL**, including C1, C5, C12, C13, C16
  (all three batches), C32, C33 and `PASS INV`.
- `scripts/check-header-attribution.sh`: exit 0, `unreviewed candidate pairs: 0`, measured after
  both commits landed.
- `python3 scripts/warning-budget.py` (C28): OK, at or below baseline.
- `scripts/readme-lint.sh FormalSystem`: 9 new stale dates, exactly the phase-6 standing baseline,
  every one outside this plan's file scope and named in the plan's phase-8 annotation.
- Import graph: read off the `^import` lines of all twelve proof-mode modules. `Temporal.lean`
  imports nothing from `ProofMode/`; `TemporalBoolean.lean → Temporal.lean` and not the reverse;
  `PlusTemporal.lean → ModalTemporalBoolean.lean` is the one edge outside the design's DAG and is
  acyclic because `ModalTemporalBoolean.lean`'s only intra-tree import is `PlusRules.lean`, which
  has none. `grep -rn TemporalComposition --include='*.lean' .` returns 0.
- Batch-stage deferral: phase 8's `full` tier was discharged against the scoped
  `verify-touched.sh` invocation over this phase's own declared paths, per the dispatch's batch
  gate directive; the complete gate set is deferred to the orchestration close, not independently
  run. That run reported 9 NEW failing suites, all under `.claude/scripts/tests/`; two were probed
  in isolation and classified as a concurrency artifact and a stale-deploy fixture failure
  respectively, neither touching any path in this diff.
- Plan compliance spot-check: `skipped` — the plan declares zero Lean goals, so its Goals bullets
  carry no declaration identifiers for the checker to resolve.
- Files verified: Yes

## Impacts

- The proof-mode tree's import graph is now acyclic *by construction* rather than by inspection:
  every intra-tree edge runs from a larger family index to a smaller one, and no module outside
  the family naming scheme survives under either `ProofMode` directory. Every downstream
  proof-mode record can now file its rules, tactics, tests and guide sections into this layout.
- 20 closed schemata became registered theorems of the published library, so the reference manual
  and the machine appendix now cite them.
- Three declarations became public (`futureMp`, `pastMp`, `apply3`) and eleven lost `private` on
  their way into the theorem library.

## Follow-ups

- **A layer move out of a deliberately excluded directory needs an explicit build of every
  non-default lakefile root.** `defaultTargets` is `FormalSystem` only, so a green `lake build`
  cannot see `BimodalLib`, whose `assert_registry_complete` requires a `register_theorem` row for
  every closed derivation under `FormalSystem.Theorems` *excluding* `ProofMode`. Phase 2 moved 20
  schemata across exactly that boundary and broke the root silently. Worth a standing check.
- `FormalSystem/Theorems/TemporalDerived.lean` is now 1,025 lines. Splitting it by polarity or
  operator is a later, independent decision this work does not prejudge.
- The TM⁺ derived-theorem layer remains unbuilt: `futureIteration`/`pastIteration` stay misfiled
  in `ProofMode/ModalTemporalBoolean.lean`, costing the one ugly (measured acyclic) edge.
- `ProofMode/TemporalZTime.lean`'s own `nextK`, `prevK`, `generalizedNextK`, `generalizedPrevK`,
  `forwardInvariantRule`, `pastInvariantRule`, `prevNext` and four private helpers are closed
  schemata the amended record's layer test would eventually send below the tree. Filing that
  residue is a follow-up.
- The three per-module `private def atom`/`assign`/`premiseL`/`premiseR`/`transferBinary` copies in
  `PlusTemporal.lean`, `PlusTemporalBoolean.lean` and `PlusTemporalZTime.lean` are now redundant
  with `PlusRules.TemporalSchema` and could be deduplicated.
- `scripts/readme-lint.sh FormalSystem` still exits 1 on nine baselined findings outside this
  plan's scope, which is why `FormalSystem/README.md`'s all-green stamp was not re-dated.

## References

- specs/960_proof_mode_split_shared_test_and_guide_files/plans/02_operator-family-layout.md
- specs/960_proof_mode_split_shared_test_and_guide_files/reports/01_operator-family-layout.md
- specs/960_proof_mode_split_shared_test_and_guide_files/reports/02_spawn-analysis.md
- specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md
- records/proof-mode-architecture.md (the amended purity criterion and layer test)
- specs/960_proof_mode_split_shared_test_and_guide_files/handoffs/
