# Implementation Summary: Task #1007

- **Task**: 1007 - Restate the proof-mode adequacy gates as a scorecard in records/proof-mode.md
- **Status**: [COMPLETED]
- **Started**: 2026-12-03T22:27:11Z
- **Completed**: 2026-12-03T22:42:10Z
- **Effort**: 20 minutes
- **Dependencies**: None
- **Artifacts**: plans/01_adequacy-scorecard-ruling.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`records/proof-mode.md` now states its adequacy gates as a scorecard with the user's ruled GO
thresholds, a library-replay citation rule and a sampling protocol. The record carries one
milestone per record of the scorecard program (M24 to M38), M12 opens on GO at M37, and six
sibling record descriptions that contradicted the new Gates text were amended. All four plan
phases completed.

## What Changed

- `records/proof-mode.md`, `## Gates` — rewritten in eight subsections: Brevity,
  Informativeness, Utility, Invocation count, Citation: library replay, Sampling, GO, and The
  sweeps and what waits. GO requires five criteria on the held-out set: median token ratio at
  most 0.5, third quartile below 1.0, at least two thirds of entries won, reach of at least 90%
  of planned entries with no term-mode escape, schema containment for at least 90% of evaluable
  entries. Content share, both node measures and the raw invocation count carry no threshold.
- `records/proof-mode.md`, `## Milestones` — fifteen blocks added (M24 to M38), each with six
  fields; M30 and M31 marked landed. M3 and M5 report the scorecard's per-entry measurements
  and carry no GO. M4's hard dependency is M3. M12's hard dependency is M37 with GO, and its
  sequencing field names its filed edge on M3. The count sentence reads forty-three, M0 to M38.
- `records/proof-mode.md`, `## Decisions` — item 1 restated against the scorecard
  (`lengthRatioMilli` removed); item 2 added, recording the ruling and six rejected
  alternatives on their merits.
- `records/proof-mode.md`, `## Filed records` — fifteen rows added.
- `records/proof-mode.md`, other sections — `## Dependency picture` gains the scorecard
  program's hard edges, its filed-edge list and its no-predecessor entries; `## Lanes` places
  M24 to M38; the roadmap section names `## Decisions`; wording that had a gate "hold" a record
  or cited a gate-one "verdict" was reworded in the Milestones opening and in M6b, M7, M17 and
  M21.
- `specs/state.json` (through `state-write.sh`, with `specs/TODO.md` regenerated) — a
  `REVISED (records/proof-mode.md, ## Gates)` clause prepended to six descriptions:
  `proof_mode_adoption_after_perpetuity_verdict`, `diagnostics_style_free_measures`,
  `diagnostics_derived_outcome_and_refusal_records`,
  `proof_mode_adequacy_baseline_under_scorecard`, `proof_mode_adequacy_sampling_and_holdout`,
  `proof_mode_library_replay_citation`.

## Decisions

- The citation rule is stated as governing what a script names, and the independent/descended
  partition as governing what its tactics rest on. This lets the rule forbid citing a mode rule
  descended from the statement while descended (tier II) entries are still reported.
- Gate one and gate two are described as sweeps of development selections. Neither carries GO;
  the only verdict is M37's, on the held-out set.
- Edges in the new blocks follow each record's description: "Serialized after" is sequencing
  only, every other filed edge is hard.
- No measured adequacy figure was written into the record.
- `## Where it stands` and `## Dimensions` were read and needed no change.

## Plan Deviations

- **Task 4.3** altered: six descriptions were amended, not the three the scope hypothesis
  expected. The three extra contradicted the Gates text on the content-token definition
  (`diagnostics_style_free_measures`), on a one-term composition being classed as an escape
  (`diagnostics_derived_outcome_and_refusal_records`), and on the primary strata and the
  development/held-out split (`proof_mode_adequacy_sampling_and_holdout`).

## Verification

- Build: N/A (markdown and task-state text only)
- Tests: the task-reference gate (`verify-deploy.sh --skip-slow --only-gate 4`) passed after
  every phase. The scoped touched-path check
  (`verify-touched.sh --task-dir <task dir> records/proof-mode.md`) ran the owed fallback set
  for the unmapped path: 84 passed, 5 failed, 10 skipped of 99. All five failures are in the
  plan's six-suite baseline at the starting commit (`test-lint-agent-contracts.sh`,
  `test-lint-postflight-boundary.sh`, `test-return-meta-status-vocabulary.sh`,
  `test-specs-artifact-corpus.sh`, `test-task-lookup-lib.sh`); the sixth baseline suite,
  `test-stall-reprompt-wiring.sh`, passed.
- The complete gate set was not run in this dispatch. Under the dispatch's Batch Gate Deferral
  it is deferred to the batch-level close.
- Files verified: Yes. `grep -c '^### M'` went from 28 to 43; each of the fifteen record names
  appears once as a block's filed record and once as a table row; every relative link and cited
  milestone number resolves; the diff against `e52c2d20e` introduces no record-versioning
  phrasing; `jq empty specs/state.json` exits 0 and the state diff is twelve lines.
- Premise re-validation: the description's figures (0.23x, 0.17x, 16 of 19, 14 of 17, "banned
  ancestors") were checked against the research report, which did not reproduce them. None
  appears in the record. The zero-denominator counts (3 of 19, 10 of 33) were confirmed by
  research and are also not written into the record.
- No `.plan-revised.json` sentinel existed at any phase's pre-write check.

## Impacts

- `proof_mode_adoption_after_perpetuity_verdict` now waits on GO at
  `proof_mode_rescore_after_redesign_and_holdout`, not on the gate-one report's verdict.
- `diagnostics_style_free_measures` must count content tokens as identifier and literal leaves,
  and tokens as syntax-tree leaves with a dotted name as one token.
- `proof_mode_adequacy_sampling_and_holdout` takes library module and frame class as primary
  strata and splits its draw once into development and held-out sets.

## Follow-ups

- This task's own description still carries the unreproduced token figures. It was left
  unedited so the recorded ruling's fingerprint stays valid.
- `records/milestones.md` (row A6, "the report opens with GO or RE-PLAN") and
  `records/proof-mode-architecture.md` still speak of a gate-one verdict. They are outside this
  task's `file_scope` and were not edited.
- M12's record has filed edges on `proof_mode_instances_other_languages`,
  `proof_mode_leads_to_invariance_library` and `publication_examples_and_demo` that its block
  does not list. This predates the task and was left as found.
- The hard/sequencing classification of M27 on M26, M36 on M35 and M37 on M31 follows the
  "Serialized after" rule only; those records' own plans may refine it.

## References

- specs/1007_proof_mode_adequacy_scorecard_ruling/plans/01_adequacy-scorecard-ruling.md
- specs/1007_proof_mode_adequacy_scorecard_ruling/reports/01_adequacy-scorecard-ruling.md
- specs/1007_proof_mode_adequacy_scorecard_ruling/.decisions.json
- records/proof-mode.md
