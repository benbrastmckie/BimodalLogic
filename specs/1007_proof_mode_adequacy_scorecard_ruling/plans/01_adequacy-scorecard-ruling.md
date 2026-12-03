# Implementation Plan: Task #1007

- **Task**: 1007 - Restate the proof-mode adequacy gates as a scorecard in records/proof-mode.md
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: specs/1007_proof_mode_adequacy_scorecard_ruling/reports/01_adequacy-scorecard-ruling.md
- **Artifacts**: plans/01_adequacy-scorecard-ruling.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false

## Overview

`records/proof-mode.md` states its adequacy gates in tactic-invocation count, a unit with zero
denominators and style dependence. This plan rewrites the `## Gates`, `## Milestones`,
`## Decisions` and `## Filed records` sections so the gates are a scorecard (brevity,
informativeness, utility) with a library-replay citation rule, a sampling protocol, the user's
ruled GO thresholds, and one milestone per record of the scorecard program. It then brings the
rest of the file and the sibling records' descriptions into agreement with the new Gates text.
Done when the four sections are rewritten, M12's criterion is restated against the scorecard in
the record and in `proof_mode_adoption_after_perpetuity_verdict`'s own description, and no later
record of the program contradicts the Gates text.

### Research Integration

From `reports/01_adequacy-scorecard-ruling.md`:

- The unit for BREVITY is leaves of the parsed syntax tree of the body after the first `:=`,
  doc comments excluded, one counter on both sides. Lean lexes a dotted chain as one identifier;
  the text must say so. The token unit is not fully style-invariant (`by exact t` adds two
  tokens), so the text must not claim invariance.
- Set equality of axiom-schema profiles is a poor criterion; containment of the reference's
  schema set in the built derivation's set is the stable reading, over evaluable entries only.
- Built nodes per token rewards bloat and content share is lower for scripts than references;
  both are reported only. Built over reference nodes is the informative cost column.
- Reach is computed against planned entries, never from the dataset alone.
- A non-win reference is "a reference that only composes lower lemmas", not "banned ancestors".
- Only M12 is still held; the fourteen-milestone hold list describes nothing else live.
- The program has fifteen records (listed in Phase 2).

**Premise re-validation (Carried-Figure Discipline).** The task description's figures were
checked against the research report, which re-measured them this session:

| Description claim | Result |
|---|---|
| 3 of 19 gate-one and 10 of 33 gate-two rows score 0 in invocations | confirmed |
| 0.23x with 16 of 19 wins (gate one) | not reproduced: 14 of 19 |
| 0.17x with 14 of 17 wins (gate two tier I) | not reproduced: 13 of 17 |
| every token non-win composes banned ancestors | false for 3 of 9; all 9 compose lower lemmas |

This plan did not re-run the probe. It does not need to: no measured figure is written into the
record (see Decisions), so the unreproduced figures have nowhere to land.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` places this task alone in Batch 1 of its roadmap milestone "M14: The adequacy
scorecard". That milestone's gate is this task's done-when. Note the naming collision: the
roadmap's M-numbers are its own and are unrelated to the M-numbers inside
`records/proof-mode.md`.

## Goals & Non-Goals

**Goals**:
- `## Gates` states the scorecard, the citation rule, the sampling protocol, GO and what it reopens.
- `## Milestones` and `## Filed records` carry one milestone per record of the scorecard program.
- `## Decisions` item 1 and M12's block state the adoption criterion as GO under the scorecard.
- No other section of the file, and no sibling record description, contradicts the Gates text.

**Non-Goals**:
- Writing measured figures into the record. They belong on the `docs/development/` adequacy
  pages, which `proof_mode_adequacy_baseline_under_scorecard` rewrites.
- Changing any Lean source, script, dataset or adequacy page.
- Fixing the draw size, seed or secondary strata; that is `proof_mode_adequacy_sampling_and_holdout`.
- Adding or removing a filed dependency edge.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The rewrite narrates its own history ("the gate used to count invocations") | M | H | Invocation count is stated as a rejected criterion on its merits; Phase 4 greps the diff for the forbidden phrasings in `.claude/rules/no-record-versioning-in-deliverables.md` |
| A task number leaks into the record | M | L | Records are cited by name only; gate 4 (task-reference lint) runs each phase and is green at the starting commit |
| The token unit in the record differs from what `diagnostics_style_free_measures` lands | M | M | The Gates text names the unit exactly, including the dotted-name behaviour |
| New milestone numbers collide with the roadmap's M-numbers in a reader's mind | L | M | Numbering continues the record's own sequence (M24 onward); the roadmap section is left to refer to records by name |
| Sections outside the four landing sections contradict the rewrite | M | H | Phase 3 sweeps `## Where it stands`, `## Dependency picture`, `## Lanes` and the roadmap section |
| A sibling description is rewritten more than needed | M | L | Phase 4 prepends one `REVISED` clause per record and leaves the rest of the description intact |
| Amending this task's own description would orphan the recorded ruling's fingerprint | M | L | Task 1007's own description is not edited |

## Decisions

- **The ruling is settled and is written verbatim.** GO, evaluated on the held-out set, requires
  all of: median token ratio at most 0.5; third quartile below 1.0; at least 2/3 of entries won;
  reach at least 90% of planned entries without a term-mode escape; reference schema set
  contained in the built set for at least 90% of evaluable entries. Content share and both node
  measures are reported only. Tactic-invocation count is kept as a raw per-entry column with no
  ratio, no aggregate and no win/tie/loss. Source: `.decisions.json`, answered 2026-12-03.
- **No measured figure goes into the record.** The Gates text carries definitions and
  thresholds. Development-set values stay in the research report and on the adequacy pages.
  This keeps the record free of figures that a later sweep would make stale.
- **Win, tie and loss are defined by the per-entry ratio**: below 1.0, equal to 1.0, above 1.0.
  The share-won clause counts wins only, so a replayed composition scoring 1.0 does not count.
- **Brevity clauses apply to independent rows.** A row whose rule descends from its own
  statement (tier II) is reported beside them and carries no brevity clause. The tier of a
  held-out row is read after its script exists and is not a stratum.
- **New milestones are numbered M24 to M38**, in the order of the list in Phase 2. Two of them
  (`proof_mode_metamorphic_tests`, `proof_mode_benchmark_reach_measurement`) are complete and
  are marked as landed in the form M21's heading already uses.
- **Hard versus sequencing edges come from each record's description.** An edge the description
  introduces with "Serialized after" is sequencing only; the others are hard.
- **Sibling descriptions are amended through `state-write.sh`**, the route
  `.claude/skills/skill-reviser/SKILL.md` names for a dispatched agent (its Stage 7 "For
  Description Update" block, with `--regen-todo`). `specs/state.json` and the generated
  `specs/TODO.md` are therefore written by that script and are not hand-edited; they are named
  in prose, not as path entries, in Phase 4's file list so they do not enter this task's
  `file_scope`.
- **"Restated against the scorecard" is read as both places**: M12's block and Decisions item 1
  in the record, and the adoption record's own description, which still says "Hard dependency:
  `proof_mode_reprove_perpetuity` with a GO verdict".

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

All four phases edit one file, so they run in sequence.

### Phase 1: Rewrite the Gates section [COMPLETED]

**Goal**: `## Gates` states the scorecard and everything GO is judged by.

**Tasks**:
- [x] Replace the gate-one paragraph and its three bullets with the scorecard. State each
  dimension with its definition, what is a criterion and what is reported only:
  - BREVITY: per-entry ratio of script tokens to reference tokens; a token is a leaf of the
    parsed syntax tree of the body after the first `:=`, doc comments excluded, one counter on
    both sides; a dotted name is one token. Reported as median, quartiles and win/tie/loss.
    Sums may appear in a table and are never a criterion.
  - INFORMATIVENESS: criterion is containment of the reference's axiom-schema set in the built
    derivation's, over evaluable entries, with the evaluable count reported beside it. Content
    share (identifier and literal leaves over all leaves) is reported only.
  - UTILITY: criterion is reach without a term-mode escape, against planned entries. Built
    nodes per token and built over reference nodes are reported only; say why nodes per token
    is not a criterion (it rises with derivation bloat). *(completed)*
- [x] State the invocation column: raw per-entry count, no ratio, no aggregate, no
  win/tie/loss. Give the reasons a ratio of invocations is rejected as a criterion (zero
  denominators for a term reference; dependence on term or tactic style; a long ascription
  counted the same as a one-word tactic), on their merits and in the present tense. *(completed)*
- [x] State the LIBRARY-REPLAY citation rule: a script may cite any declaration strictly below
  its statement in the reference dependency graph; it may not cite the statement, anything
  depending on it, or a mode rule descended from it; a one-term composition is a script and is
  not an escape. Keep the independent / descended partition and say what it guards. *(completed)*
- [x] State the SAMPLING protocol: a seeded sample of the registry's unscripted rows, stratified
  by library module and frame class, split once into a development set and a held-out set; the
  existing purposive selection is development; the held-out set is measured once per milestone;
  development and held-out figures are never folded. Leave draw size, seed and secondary strata
  to `proof_mode_adequacy_sampling_and_holdout`, named as such. *(completed)*
- [x] State GO with the five ruled thresholds from Decisions above, on the held-out set at one
  milestone's measurement. State that GO opens M12 and settles the contingent clause of
  Decisions item 1, and that without GO the report recommends changes and work stops for user
  review with M12 held. *(completed)*
- [x] Rewrite the gate-two paragraph, the "Nothing in this document weakens gate one" paragraph
  and the lists of milestones that do or do not wait, so they describe the present state: M12
  is the only milestone waiting on a verdict. Keep the re-run and regression paragraph. *(completed)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: The edit is markdown prose in a consumer-tree file that `bash .claude/scripts/verify-touched.sh records/proof-mode.md` maps to no suite, so the covering check is `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` plus the diff read-through.

**Files to modify**:
- `records/proof-mode.md` - `## Gates` rewritten

**Verification**:
- The section names all three dimensions, the citation rule, the sampling protocol, the five
  thresholds and the invocation column.
- `grep -n -E '0\.23|0\.17|16 of 19|14 of 17|banned ancestors' records/proof-mode.md` prints nothing.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` passes (green at starting
  commit `e52c2d20e`).

---

### Phase 2: Milestones and Filed records [COMPLETED]

**Goal**: One milestone block and one Filed-records row per record of the scorecard program,
and the existing gate milestones agree with the Gates text.

**Tasks**:
- [x] Add milestone blocks M24 to M38, each with the six fields the section's opening paragraph
  requires (Aim, Done when, Hard dependencies, Sequencing-only dependencies, Lane, Filed
  record), in this order:
  1. `proof_mode_adequacy_scorecard_ruling`
  2. `diagnostics_style_free_measures`
  3. `diagnostics_derived_outcome_and_refusal_records`
  4. `diagnostics_persistent_records_and_ci_sweep`
  5. `proof_mode_adequacy_baseline_under_scorecard`
  6. `proof_mode_adequacy_sampling_and_holdout`
  7. `proof_mode_metamorphic_tests` (landed)
  8. `proof_mode_benchmark_reach_measurement` (landed)
  9. `proof_mode_library_replay_citation`
  10. `proof_mode_boolean_entry_exit_ceremony`
  11. `proof_mode_scope_defaults_infer_and_carry_all`
  12. `proof_mode_congruence_all_operators_and_negation_tactics`
  13. `proof_mode_mirror_and_dual_generators`
  14. `proof_mode_rescore_after_redesign_and_holdout`
  15. `proof_mode_handshake_transition_system_case_study` *(completed)*
- [x] Take each block's Aim and Done-when from the record's description in `specs/state.json`,
  and its edges from the record's `dependencies` array mapped to milestone numbers. Drop any
  figure the research report marks as not reproduced. *(completed)*
- [x] Update the section's two opening sentences: the milestone count and range, and the
  sentence on which milestones have a filed record. *(completed)*
- [x] Restate M3's and M5's done-when so the report gives the scorecard's per-entry measurements
  in place of "an explicit GO or RE-PLAN verdict backed by per-entry measurements" and "the
  same measurements as gate one". *(completed)*
- [x] Restate M12's block: Aim and Hard dependencies name GO under the scorecard on the held-out
  set, recorded by `proof_mode_rescore_after_redesign_and_holdout`'s milestone, in place of "M3
  with a GO verdict". *(completed)*
- [x] Check M4's "Hard dependencies: M3 with a GO verdict" and M1's gate-one sentence against
  the Gates text and reword only where they contradict it. *(completed)*
- [x] Add fifteen rows to the `## Filed records` table. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: prose

**Scope Hypothesis**: The program has exactly fifteen records and the section has twenty-eight milestones before the edit, giving forty-three (M0 to M38) after. Confirm with `jq '[.active_projects[] | select(.topic == "proof-mode")] | length' specs/state.json` read against the list above, and `grep -c '^### M' records/proof-mode.md` before and after.

**Tier Justification**: Same file and edit class as Phase 1; `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` plus the diff read-through covers it, and no suite maps to the path.

**Files to modify**:
- `records/proof-mode.md` - `## Milestones` and `## Filed records`

**Verification**:
- `grep -c '^### M' records/proof-mode.md` rises by fifteen.
- Every one of the fifteen record names appears in a milestone block and in a Filed-records row.
- Every new block has all six fields.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` passes.

---

### Phase 3: Decisions and the rest of the file [COMPLETED]

**Goal**: `## Decisions` and every section outside the four landing sections agree with the
Gates text.

**Tasks**:
- [x] Decisions item 1: replace `lengthRatioMilli` with the scorecard's measures as what
  registration makes available, and restate "until there is a GO verdict and a missing-rule
  list" and "M12 hard-depends on a GO at gate one" as GO under the scorecard on the held-out
  set. Keep options A, B and C and their evidence. *(completed)*
- [x] Add a Decisions entry for the scorecard itself: what is a criterion and what is reported,
  with the rejected alternatives stated on their merits (invocation ratio as criterion; one
  aggregate over all entries; schema-set equality; nodes per token as criterion; dropping the
  invocation column). Name the ruling as the user's. *(completed)*
- [x] The four positions: reword "that a RE-PLAN verdict could change" in the M6a bullet only if
  it contradicts the Gates text. *(completed)*
- [x] `## Using this document with the roadmap`: change "listed under Open decisions" to name
  the `## Decisions` heading. *(completed)*
- [x] `## Dependency picture`: add the hard edges of M24 to M38 and M12's new hard predecessor;
  update the "No hard predecessor" list and the "What can run at once" paragraph where they
  name a GO verdict. *(completed)*
- [x] `## Lanes`: place M24 to M38 in the lanes table. *(completed)*
- [x] `## Where it stands` and `## Dimensions`: read for any statement of the gate criterion in
  invocations and reword it. If none is found, record that in the phase's notes and change
  nothing. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: prose

**Tier Justification**: Same file and edit class as Phase 1; `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` plus the diff read-through covers it, and no suite maps to the path.

**Files to modify**:
- `records/proof-mode.md` - the Decisions, Dependency picture, Lanes and roadmap-usage sections, and Where it stands if needed

**Verification**:
- `grep -n 'lengthRatioMilli\|Open decisions' records/proof-mode.md` prints nothing.
- `grep -n -i 'GO verdict\|RE-PLAN\|gate one' records/proof-mode.md` is read line by line and
  each hit agrees with `## Gates`.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` passes.

---

### Phase 4: Sibling records and closing check [COMPLETED]

**Goal**: No later record of the program contradicts the Gates text, and the whole file reads
as one current design.

**Tasks**:
- [x] Read the description of each of the fifteen program records and of
  `proof_mode_adoption_after_perpetuity_verdict` in `specs/state.json` against `## Gates`. List
  every contradiction. *(completed)*
- [x] For each record with a contradiction, prepend one clause of the form
  `REVISED (records/proof-mode.md, ## Gates): ...` to its description and leave the rest
  intact, using the `state-write.sh` object-merge call with `--regen-todo` from
  `.claude/skills/skill-reviser/SKILL.md`'s "For Description Update" block. Do not edit this
  task's own description. *(completed)*
- [x] Expected amendments (see Scope Hypothesis):
  - `proof_mode_adoption_after_perpetuity_verdict`: opens on GO under the scorecard on the
    held-out set, as recorded by `proof_mode_rescore_after_redesign_and_holdout`; not on the
    perpetuity report's verdict.
  - `proof_mode_adequacy_baseline_under_scorecard`: invocation count is retained as a raw
    column; the pages name entries whose reference only composes lower lemmas.
  - `proof_mode_library_replay_citation`: the non-win count is whatever the sweep reports, not
    ten; the ban being replaced is the `bannedNamespaces` list. *(deviation: altered — six descriptions amended, not three; `diagnostics_style_free_measures`, `diagnostics_derived_outcome_and_refusal_records` and `proof_mode_adequacy_sampling_and_holdout` also contradicted the Gates text)*
- [x] If a record named above does not exist in `specs/state.json` under that name, skip it and
  say so in the summary. *(completed)*
- [x] Read the full diff of `records/proof-mode.md` against the starting commit for
  record-versioning language (`no longer`, `previously`, `formerly`, `used to`, `supersedes`,
  version labels) introduced by this task, and remove any found. The one pre-existing "no
  longer" in M16's block is not this task's. *(completed)*
- [x] Check every relative link and every milestone number cited in the rewritten sections
  resolves to a heading in the file. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: Three descriptions need amending (the three listed). `proof_mode_boolean_entry_exit_ceremony` and `proof_mode_congruence_all_operators_and_negation_tactics` mention invocations only as descriptive counts of what a user types, which the retained raw column permits, so they are expected to need none. Confirm by reading all sixteen descriptions; amend whatever the reading finds, more or fewer.

**Files to modify**:
- `records/proof-mode.md` - closing corrections only
- State territory, written by `state-write.sh` and not by hand: the `description` field of the amended records in the task state file, and the generated task list regenerated by `--regen-todo` in the same call.

**Verification**:
- `jq -r '.active_projects[] | select(.project_name == "proof_mode_adoption_after_perpetuity_verdict") | .description' specs/state.json` begins with the `REVISED (records/proof-mode.md, ## Gates)` clause.
- `jq empty specs/state.json` exits 0, and `git diff --stat specs/state.json` shows only the amended records' lines changed.
- `git diff e52c2d20e -- records/proof-mode.md | grep '^+' | grep -n -i -E 'no longer|previously|formerly|used to|supersed'` prints nothing.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4` passes.
- Scoped touched-path check: `bash .claude/scripts/verify-touched.sh --task-dir specs/1007_proof_mode_adequacy_scorecard_ruling records/proof-mode.md`. The path is unmapped and resolves to the owed fallback set, which is not green at the starting commit. Baseline measured at `e52c2d20e` during planning: 83 passed, 6 failed, 10 skipped of 99. The criterion is that no suite fails other than these six: `test-lint-agent-contracts.sh`, `test-lint-postflight-boundary.sh`, `test-return-meta-status-vocabulary.sh`, `test-specs-artifact-corpus.sh`, `test-stall-reprompt-wiring.sh`, `test-task-lookup-lib.sh`.
- The complete gate set is deferred to the orchestration close under `/orchestrate`; this phase does not invoke the full battery itself. In a standalone run, run `bash .claude/scripts/verify-deploy.sh` directly and apply the same six-suite baseline.

## Testing & Validation

- [ ] All four landing sections are rewritten and name the scorecard consistently.
- [ ] The five GO thresholds in `## Gates` match `.decisions.json` word for word in substance.
- [ ] No measured adequacy figure appears in the record.
- [ ] Fifteen new milestone blocks, fifteen new Filed-records rows.
- [ ] No task number and no record-versioning phrasing introduced.
- [ ] Sixteen sibling descriptions read; every contradiction amended.
- [ ] Gate 4 passes; touched-path check shows no failure beyond the six-suite baseline.

## Artifacts & Outputs

- `records/proof-mode.md` (rewritten sections)
- Amended descriptions in `specs/state.json`, with `specs/TODO.md` regenerated
- `specs/1007_proof_mode_adequacy_scorecard_ruling/summaries/01_adequacy-scorecard-ruling-summary.md`

## Rollback/Contingency

Each phase is one commit touching `records/proof-mode.md`, so a bad phase is undone with
`git revert <sha>` of that commit. The description amendments are reverted the same way, or by a
second `state-write.sh` call restoring the earlier text from `git show e52c2d20e:specs/state.json`.
If uncommitted work must be discarded, follow the rollback rung of
`.claude/context/contracts/recovery.md` for the snapshot-then-rollback invocation.
