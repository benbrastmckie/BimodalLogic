# Implementation Summary: Task #944

- **Task**: 944 - Proof mode: S5-aware box scopes
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T04:55:00Z
- **Completed**: 2026-11-28T05:45:00Z
- **Effort**: ~50 minutes
- **Dependencies**: `proof_mode_split_shared_test_and_guide_files` (file layout only; already landed)
- **Artifacts**: plans/01_s5-aware-box-scopes.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A `□` scope opened by `lmodal_intro necessity` previously admitted a hypothesis only by stripping
the scope's own operator, so a `□A` or `◇A` fact could not enter a `□` body intact. This task
states modal 4 and 5 once over a necessity operator given as a parameter, instantiates them at TM
`□`, TM⁺ `□` and TM⁺ `⊡`, adds four rows to the already-merged carrying table, and gives
`lmodal_intro necessity`/`settled` and `lmodal_cases` the same `keeping [...]` clause the temporal
family already carries. All six phases closed `[COMPLETED]` on a green full-library build.

## What Changed

- `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` — `diamond5` (modal 5 as a closed TM
  schema, derived from `modal_5_collapse` at `¬A`); the `NecessityS5` structure over the
  congruence `Kit`, a sibling of `NecessityRules` rather than an extension of it, with `operator`,
  `dual`, `four` and `five`; and its three instances `tmBoxS5`, `plusBoxS5`, `plusStabS5`. No
  import added.
- `FormalSystem/Theorems/ProofMode/Modal.lean` — the generic contextual wrappers `universalKeep`
  and `existentialKeep`, and the TM entries `boxKeep` and `diamondKeep` in a `□`-only section.
  One import added (`…ProofMode.Congruence.Modal`).
- `FormalSystem/Theorems/ProofMode/PlusModal.lean` — the TM⁺ wrappers, `boxKeep` and
  `diamondKeep` in the `□` section, then `stabKeep` and `dstabKeep` in a `⊡`/`⟐` section of their
  own, from the primitive `stab_4` and `stab_5`.
- `FormalSystem/Automation/ProofMode/Carrying.lean` — `CarryRule.rule` widened to
  `Option Name × Name` with a `CarryRule.ruleFor` accessor; the four temporal rows rewritten with
  `some` on their TM slot and nothing else changed; four new rows `(box, box)`, `(diamond, box)`,
  `(stab, stab)`, `(dstab, stab)`, all `framed := false`; `carryRule?` made language-aware, the
  skip placed BEFORE `operatorArgs?`; the rejection message's source list filtered by language;
  the docstring table extended. One import added (`…Theorems.ProofMode.PlusModal`).
- `FormalSystem/Automation/ProofMode/Meta.lean` — `operatorSymbol` rows for `diamond` (`◇`) and
  `dstab` (`⟐`).
- `FormalSystem/Automation/ProofMode/Modal.lean` — `introduceKeeping`; the `keeping` clause on
  `possibilityCases`; the amended name-count message; the `lmodalIntroKeeping` syntax (mandatory
  `keeping`, optional trailing `as`); an optional `keeping` in place on `lmodalCases`; both new
  `elab_rules` arms; a `## keeping` docstring section. One import added
  (`…Automation.ProofMode.Carrying`).
- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` — the eight-row `#guard` inventory
  pin, a `continue` on a `none` `ruleFor` slot in the `run_meta` audit, and the amended closing
  comment recording the new unreachable arm.
- `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` — a `## Carrying facts into a scope`
  section (TM `□` and `◇`, the TM⁺ `⊡` and `⟐` mirror, the mixed `using`+`keeping` order, the
  `lmodal_cases` form) and three `#guard_msgs`-pinned negative fixtures.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — `modalKeeping` and
  `plusModalKeeping`, each a NEW named `def` with its own pinned `#print axioms` row; no existing
  row widened.
- `docs/user-guide/proof-mode/modal.md` — a `## keeping` section, two amended command-table rows,
  the name order, the stripping-stays-default statement, and one worked example.
- `FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Theorems/ProofMode/README.md`,
  `FormalSystem/Theorems/ProofMode/Congruence/README.md` — updated descriptions and inventory
  paragraphs.
- `README.md`, `typst/generated/status.typ` — regenerated counts.

### Theorems and definitions landed

| Declaration | Namespace | Axioms |
|---|---|---|
| `diamond5` | `…Theorems.ProofMode.Congruence` | `[propext]` |
| `NecessityS5`, `tmBoxS5` | `…Theorems.ProofMode.Congruence` | `[propext]` |
| `plusBoxS5`, `plusStabS5` | `…Theorems.ProofMode.Congruence` | `[propext, Quot.sound]` |
| `universalKeep`, `existentialKeep`, `boxKeep`, `diamondKeep` | `FormalSystem.Theorems.ProofMode` | `[propext]` |
| `universalKeep`, `existentialKeep`, `boxKeep`, `diamondKeep`, `stabKeep`, `dstabKeep` | `FormalSystem.PlusLanguage.ProofMode` | `[propext, Quot.sound]` |

Every profile is inside `AxiomAuditTest.lean`'s permitted set. All seven pinned
`## Lean Challenge Statements` signatures were checked for fidelity by compiling an `example` at
each pinned type against the real declaration; all seven type-check.

## Decisions

- **The shared-statement route was taken, not the recorded fallback.** The plan's contingency 1
  (six concrete per-language rules with no shared structure) was never reached: `NecessityS5` and
  all three instances elaborated with no new import to `Congruence/Modal.lean`, so 4 and 5 are
  stated once over a parameter as `records/proof-mode-architecture.md` requires.
- **`NecessityS5` is a sibling of `NecessityRules`, not an extension.** Extending the K core would
  force every K-core instance to supply 4 and 5 before any caller asks for them.
- **The language check in `carryRule?` precedes the source probe, and this is forced rather than
  defensive.** `operatorArgs? Language.tm.formulaType \`stab 1 …` THROWS "operator stab is not
  available at FormalSystem.Syntax.Formula" rather than returning `none`, so a TM⁺-only row must
  be filtered on its language slot first. The second half of the guard — binding
  `scope.rule judgment.language` before `carriedFacts` in `introduceKeeping` — makes the scope's
  own `settledness requires the TM⁺ language` error fire first either way, and that message is now
  pinned.
- **The Perpetuity condition was enforced as a citation condition, measured, not assumed.** A
  Shape 1 forward-transitive-closure probe from `diamond5` and each of the six entries reports
  closures of 430-678 constants and `Perpetuity hits = 0`, with 58
  `FormalSystem.Theorems.Perpetuity` constants visible in the probe's own environment so the
  prefix filter cannot be vacuously clean, and an existence pre-check on every target name.
- **`readme-lint.sh` was read baseline-relative, as the plan requires.** It is RED at the starting
  commit; it reports exactly `9 new stale dates, 0 new missing dates` after this task, and no
  ProofMode README appears in the stale list at all, so no stamp was bumped and the two
  grandfathered rows were left un-grandfathered.
- **Three imports were added that the plan's task lists did not enumerate.** Each is mechanically
  forced by a prescribed step rather than a substitution for one; see `## Plan Deviations`.

## Plan Deviations

- **Phase 3** altered: one import, `FormalSystem.Theorems.ProofMode.PlusModal`, added to
  `FormalSystem/Automation/ProofMode/Carrying.lean`. The four new rows' rule names were `Unknown
  constant` without it. Acyclic: `Carrying.lean` is imported only by
  `Automation/ProofMode/Temporal.lean` and `Theorems/**` never imports `Automation/**`;
  `check-metalogic-cycles.sh` re-run green (3 PASS, 0 FAIL).
- **Phase 4** altered: one import, `FormalSystem.Automation.ProofMode.Carrying`, added to
  `FormalSystem/Automation/ProofMode/Modal.lean`. `carriedFacts` lives there and that module did
  not previously import it; the task description's own architecture names `Carrying.lean` as "a
  module both tactic families import".
- **Phase 2** also added one import to `FormalSystem/Theorems/ProofMode/Modal.lean`, but that one
  the plan's task list prescribed explicitly, so it is not a deviation.
- **Phase 6**: two tasks turned out to be no-ops and are annotated as such in the plan rather than
  silently ticked — `--emit-inventory` rewrote nothing (no `.lean` line count moved in a
  documentation-only phase), and no `Last verified` stamp needed bumping.

No deviation weakened a recorded Challenge statement, and no phase was closed on a substituted
step. Both import additions are annotated inline on their phases' own `Files to modify` entries.

## Verification

- Build: Success — `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build`
  (unscoped, full library) exit 0, "Build completed successfully (3027 jobs)", 0 `error:` and 0
  `warning:` lines over both captured streams, `.olean` newer than source for every touched
  module. Run green at the close of every phase, 1 through 6, not only at the end.
- Sorry count: 0 (`lean-sorry-census.sh` over the resolved source roots: `sorry_count: 0`)
- Vacuous count: 0 introduced. The two `:= True`/`:= trivial` grep hits
  (`FormalSystem/Semantics/PointTransport.lean:215`,
  `FormalSystem/Examples/TemporalStructures.lean:495`) both pre-exist at starting commit
  `a2e8560af`, in files this task does not touch.
- Axiom count: 14, identical to the starting commit's 12 + 2. No increase.
- Tests: Passed — `BimodalTest.Automation.ProofModeTest` (the aggregator importing every ProofMode
  fixture) exit 0 with zero warnings; `CarryingTest.lean`'s `#guard` row inventory and `run_meta`
  row audit both pass with eight rows; every pre-existing `#guard_msgs` fixture passes unchanged,
  and both test-file diffs are additions only (zero removed lines).
- Repository gates: `check-module-invariants.sh` `ALL CHECKS PASSED` exit 0 and
  `--emit-inventory --check` `PASS INV` exit 0; `check-metalogic-cycles.sh` 3 PASS / 0 FAIL exit 0;
  `typst-sync-check.sh --counts-only` `MISMATCH_COUNT=0` exit 0; `readme-lint.sh` exactly at its
  recorded 9-row baseline (exit 1 at baseline, read per check, never as "exits 0").
- Files verified: Yes
- **Full gate set deferred, not forgiven.** Per this dispatch's Batch Gate Deferral directive, the
  complete gate set was NOT independently run. The narrowing
  `verify-touched.sh --task-dir … <PATH…>` form ran over Phase 6's own four markdown paths and
  exited 1 with 4 NEW failing agent-system shell suites. All four are provably outside this task's
  edit scope, which touched zero `.claude/**` and zero `agent-system/**` paths:
  `test-lint-postflight-boundary.sh` and `test-task-lookup-lib.sh` fail because
  `agent-system/extensions/core` does not exist in this repository at all (a deploy-only target,
  the source store absent by design); `test-specs-artifact-corpus.sh`'s 12 zero-length files are
  11 pre-existing `specs/archive/**/.gitkeep` placeholders plus one stray archived `state.json`,
  none of them this task's; `test-return-meta-status-vocabulary.sh` is a repo-level
  enum-completeness check. This is exactly the misdescription the plan's `## Decisions` predicted
  for these suites, which are reached only by the generic markdown mapping and cover no Lean
  content. `docs/user-guide/proof-mode/modal.md` was additionally classified OWED (no map row) and
  recorded in this task's own `records/full-sweep-owed.jsonl`, deferred to the once-per-batch
  orchestration close.

## Impacts

- `lmodal_intro necessity`/`settled` and `lmodal_cases` now accept `keeping [...]`. Stripping via
  `using [...]` stays the default, so every existing script keeps its meaning exactly — confirmed
  by the unchanged pre-existing fixtures.
- The carrying table is now the single mechanism for both tactic families, with eight rows. Its
  `rule` field is a per-language slot, so a later contribution can add a row that exists in only
  one language; `CarryingTest.lean`'s `run_meta` audit is the acceptance gate for any new row.
- `NecessityS5` is available to any future necessity-like operator: supplying `operator`, `dual`,
  `four` and `five` yields the contextual carrying rules through `universalKeep`/`existentialKeep`
  without restating 4 or 5.
- `Carrying.lean`'s import closure now reaches `Theorems.ProofMode.PlusModal`, and
  `Automation/ProofMode/Modal.lean`'s reaches `Carrying.lean`. Both edges are downward and the
  import-layering gate is green.

## Follow-ups

- The `(box, stab)` and `(diamond, stab)` rows stay deferred, as the plan records. Both are
  derivable, and the `□`-to-`⊡` inclusion is filed in `records/proof-mode-architecture.md` as its
  own pure Modal rule rather than a carrying row. Available to
  `proof_mode_cross_modal_scopes_mf_tf`.
- `universalKeep` and `existentialKeep` are declared once per language with identical bodies. The
  duplication is what `proof_mode_abstract_frontend_interface` is for; it was not collapsed here
  because the plan explicitly keeps the generic wrappers out of the pinned Challenge set.
- No T member was added to `NecessityS5`, per the plan's Non-Goals. A future operator needing T
  adds it as a further sibling member rather than widening this structure.
- `lean-challenge-snapshot.sh --check` will report drift because `boxKeep` and `diamondKeep` each
  name two declarations in different namespaces. Pre-existing in kind — the merged temporal rows
  use the same short name in both namespaces — and ADVISORY ONLY per `rules/plan-compliance.md`.

## References

- `specs/944_proof_mode_s5_aware_box_scopes/plans/01_s5-aware-box-scopes.md`
- `specs/944_proof_mode_s5_aware_box_scopes/reports/01_s5-aware-box-scopes.md`
- `specs/944_proof_mode_s5_aware_box_scopes/handoffs/phase-{1..6}-handoff-*.md`
- `specs/944_proof_mode_s5_aware_box_scopes/records/full-sweep-owed.jsonl`
- `FormalSystem/Automation/ProofMode/Carrying.lean` (the shared carrying table)
- `docs/development/stability-operator-family.md`, `records/proof-mode-architecture.md`
