# Research Report: Task #1007

**Task**: 1007 - Restate the proof-mode adequacy gates as a scorecard in records/proof-mode.md
**Started**: 2026-12-03T22:10:00Z
**Completed**: 2026-12-03T22:17:35Z
**Effort**: 3h (rewrite of four sections, after the ruling)
**Dependencies**: None filed. The ruling in this report's Decisions section is needed before implementation.
**Sources/Inputs**:
- Record: `records/proof-mode.md` (`## Milestones`, `## Gates`, `## Decisions`, `## Filed records`, `## Using this document with the roadmap`)
- Data: `data/proof-mode-adequacy-sweep.jsonl` (108 records, stamped commit `5bfbfe23b`), `scripts/proof-mode-adequacy-baseline.json`
- Code: `BimodalLib/ProofMode/**`, `BimodalLib/ProofMode/Complete.lean`, `BimodalLib/Pairing.lean`, `BimodalLib/Registry.lean`, `BimodalLib/Diagnostics/{Size,Emit}.lean`
- Reports: `docs/development/proof-mode-adequacy-perpetuity.md`, `docs/development/proof-mode-adequacy-temporal.md`, `docs/development/proof-mode-reach-benchmark.md`
- State: `specs/state.json` (statuses and descriptions of the program's records)
- Own measurement: `specs/1007_proof_mode_adequacy_scorecard_ruling/probe/scorecard-probe.lean`, run this session
**Artifacts**:
- `specs/1007_proof_mode_adequacy_scorecard_ruling/reports/01_adequacy-scorecard-ruling.md` (this report)
- `specs/1007_proof_mode_adequacy_scorecard_ruling/probe/scorecard-probe.lean` (measuring probe)
- `specs/1007_proof_mode_adequacy_scorecard_ruling/probe/aggregate.py` (aggregation)
- `specs/1007_proof_mode_adequacy_scorecard_ruling/probe/probe-output.txt` (raw per-entry rows)
- `specs/1007_proof_mode_adequacy_scorecard_ruling/probe/aggregate-output.txt` (all aggregates and the per-entry table)
**Standards**: report-format.md, subagent-return.md
**Landing Target**: document-or-manual-section — `records/proof-mode.md`, sections `## Gates`, `## Milestones`, `## Decisions`, `## Filed records`. Resolved; no obstruction.

## Executive Summary

- The description's token figures are **not reproduced**. Counting syntax-tree leaves through Lean's own parser, gate one is **14 of 19** wins (not 16) and gate two tier I is **13 of 17** (not 14). The aggregate ratios are 0.36 and 0.25 (not 0.23 and 0.17). The direction holds: scripts are shorter in tokens for about three quarters of entries.
- The claim that every token non-win is a reference composing banned ancestors is **false for 3 of 9** independent-row non-wins. `classicalMerge`, `pairing` and `linearUntilLegacy` cite no lemma in a banned namespace. All 9 are short compositions of lower lemmas, so the library-replay rule still covers them.
- The invocation-count defects are confirmed from the dataset: 148 against 82 at gate one, 3 of 19 zero denominators there and 10 of 33 at gate two.
- Two of the proposed measures behave badly on the existing selection and should not carry a GO threshold:
  - **Built nodes per token** rewards bloat. Built derivations are a median 5.5 times the reference's node count on the independent rows, and up to 35 times (`perpetuity5`, 71,187 nodes against 2,046).
  - **Content share** is lower for scripts than references in 28 of 36 independent rows (median 0.40 against 0.51).
- Only **M12** remains held. Every other milestone in the RE-PLAN hold list has a completed record, so a GO under the scorecard reopens M12 alone.
- The GO thresholds and the fate of the invocation column need the user's ruling. Four candidates with their values on the existing selection are in Decisions; the recommendation is the moderate set with invocation count kept as a raw reported column.

## Context & Scope

The task rewrites four sections of `records/proof-mode.md` so that the adequacy gates are stated as a scorecard (brevity, informativeness, utility), with a citation rule, a sampling protocol, the meaning of GO, and one milestone per record of the scorecard program. Research was asked to present threshold candidates with measured values on the existing selection; the plan then stops for the ruling.

This is a first dispatch, so there is no prior artifact. The description's record was one day old and none of its figures had been re-verified. Every figure below was re-derived this session unless marked.

**What was measured, and how.** One probe, `lake env lean` on `probe/scorecard-probe.lean`, importing `BimodalLib.ProofMode.Complete`. For each pairing row it:

- re-parses the script's and the reference's own source range with `Lean.Parser.runParserCategory` and counts syntax leaves after the first `:=`, with doc comments excluded. A leaf is an atom, an identifier or a literal;
- grounds both declarations (schema variables at distinct atoms, the frame class at the first class that satisfies the statement's premise) and evaluates a compiled constructor-count fold over the `DerivationTree`, giving node counts by rule and by axiom schema;
- lists the library constants each reference's value cites directly.

**Enumeration.** The 52 run-A pairs come from `reproofPairs` (an environment walk over `BimodalLib.Reproofs.*`), with the two `RunB` variants and the negative control removed. This was cross-checked against a differently shaped source, the `tiers` maps of `scripts/proof-mode-adequacy-baseline.json`: 19 gate-one rows and 33 gate-two rows (17 tier I, 16 tier II), all 52 matched.

**Limits.**
- The 9 stability scripts are `PlusDerivationTree` judgments. Their tokens were not aggregated and their profiles were not measured.
- The invocation counts are read from the dataset at commit `5bfbfe23b`, not regenerated. The nine entry modules it covers changed by one two-line edit since (`git diff --stat 5bfbfe23b HEAD -- BimodalLib/ProofMode`).
- Token counts are of the working tree's sources against the built `.olean` ranges; all 104 slices parsed, which they would not if the ranges had drifted.

## Findings

### The invocation-count unit, confirmed

From `data/proof-mode-adequacy-sweep.jsonl`, run A:

| Group | n | Script | Hand | Zero-denominator rows | Win / tie / loss |
|---|--:|--:|--:|--:|---|
| Gate one | 19 | 148 | 82 | 3 | 4 / 2 / 13 |
| Gate two, tier I | 17 | 142 | 160 | 3 | 6 / 1 / 10 |
| Gate two, tier II | 16 | 118 | 89 | 7 | 3 / 1 / 12 |

The description's "10 of 33 gate-two rows, 3 of 19 gate-one rows" scored 0 is confirmed (3 + 7 = 10).

### Brevity in source tokens

Per-entry ratio, script tokens over reference tokens. No reference has a zero count; the smallest is 5 tokens.

| Group | n | Q1 | Median | Q3 | Win / tie / loss | Sum of tokens (not a criterion) |
|---|--:|--:|--:|--:|---|---|
| Gate one | 19 | 0.34 | 0.49 | 1.14 | 14 / 0 / 5 | 603 against 1,690 |
| Gate two, tier I | 17 | 0.15 | 0.41 | 0.67 | 13 / 0 / 4 | 603 against 2,457 |
| Gate two, tier II | 16 | 0.12 | 0.31 | 0.94 | 12 / 0 / 4 | 336 against 2,595 |
| Independent rows (gate one + tier I) | 36 | 0.19 | 0.46 | 0.93 | 27 / 0 / 9 | 1,206 against 4,147 |

**The description's figures were not reproduced.** It gives 0.23x with 16 of 19 wins at gate one and 0.17x with 14 of 17 at tier I. No script producing those figures exists in the tree, so the unit behind them could not be recovered. Two readings were tried:

| Reading | Gate one wins | Gate one aggregate | Tier I wins | Tier I aggregate |
|---|---|--:|---|--:|
| Syntax leaves (a dotted name is one token) | 14 of 19 | 0.36 | 13 of 17 | 0.25 |
| Dotted name counted per component | 14 of 19 | 0.27 | 14 of 17 | 0.20 |
| Description | 16 of 19 | 0.23 | 14 of 17 | 0.17 |

**The tokenizer choice is itself a decision.** Lean lexes `φ.neg.diamond.always.imp` as one identifier. The references write formulas in that dot-chain style, so a long ascription costs one token. The per-component variant moves the independent-row median from 0.46 to 0.40 and one entry (`bridge2`) from loss to win. "Lean's own tokenizer" should be written into the Gates text as "leaves of the parsed syntax tree", with the dotted-name behaviour stated, or the per-component variant chosen explicitly.

The token unit is not fully invariant under restyling either: a term body restyled as `by exact t` gains two tokens. That is small beside the invocation unit's swing from 0 to n, but the Gates text should not claim invariance.

### The non-wins, and the citation rule

The 9 non-wins among the independent rows, with what each reference cites directly:

| Entry | Script | Reference | Reference cites | Any citation in a banned namespace |
|---|--:|--:|---|---|
| `perpetuity5` | 76 | 11 | `impTrans`, `perpetuity4`, `persistence` | yes |
| `classicalMerge` | 32 | 5 | `Propositional.classicalMerge` | **no** |
| `temporalDualityNeg` | 40 | 15 | `alwaysDni`, `contraposition` | yes |
| `perpetuity6` | 167 | 63 | `perpetuity5`, `bridge1`, `bridge2`, `impTrans`, `doubleContrapose` | yes |
| `prevOfAllPastRule` | 39 | 22 | `reflectThm`, `nextOfAllFutureRule` | yes |
| `linearUntilLegacy` | 36 | 22 | `impTrans`, `DerivedAxioms.orAssocRev` | **no** |
| `perpetuity2` | 23 | 15 | `perpetuity1`, `contraposition` | yes |
| `pairing` | 16 | 11 | `Combinators.theoremApp2` | **no** |
| `bridge2` | 46 | 38 | `modalDualityNeg`, `alwaysMono`, `notNotIntro`, `impTrans` | yes |

Tier II adds four more: `sinceExpandRule`, `untilExpandRule`, `tempLinearityLegacy`, `untilIntroRule`.

- Every non-win reference is a composition of lemmas below it, in at most 63 tokens. That part of the description holds.
- "Banned from citing" holds for 6 of 9. For the other three the namespace ban in `bannedNamespaces` does not apply; the scripts simply did not cite. The Gates text should say "a reference that only composes lower lemmas", not "banned ancestors".
- A sibling record's description lists ten token non-wins across both gates; this measurement finds 13, adding `pairing`, `perpetuity2` and `bridge2`.

### Informativeness

**Content share**, taken as identifier and literal leaves over all leaves of the body:

| Group | Script median | Reference median | Script at or above its reference |
|---|--:|--:|---|
| Gate one | 0.40 | 0.51 | 4 of 19 |
| Gate two, tier I | 0.41 | 0.50 | 4 of 17 |
| Gate two, tier II | 0.44 | 0.54 | 1 of 16 |

Scripts carry a smaller share of content than references. The cause is visible in the sources: a script spends tokens on tactic names and bullets, a reference on formula ascriptions. This definition also counts an introduced hypothesis name as content, which is generous to scripts. A threshold of "at least the reference's share" fails on the existing selection under any reading tried.

**Axiom-schema profile**, on the entries where both derivations evaluate:

| Group | Evaluable | Same schema set | Reference set contained in built set | Jaccard median |
|---|--:|---|---|--:|
| Gate one | 15 of 19 | 7 | 13 | 0.86 |
| Gate two, tier I | 13 of 17 | 8 | 13 | 1.00 |
| Gate two, tier II | 15 of 16 | 15 | 15 | 1.00 |

- 9 scripts do not evaluate. The count equals the 9 entries that close with leaf automation, whose `reprove` lines are marked `noncomputable`; the one-to-one match was not checked row by row. A profile for them needs a different route than compiled evaluation.
- Containment fails twice: `modal5` (the reference uses `modal_t`, the script does not) and `tBoxToDiamond` (`ex_falso`). Both scripts found a derivation using fewer schemas.
- Where the built set is larger, the extra schemas are mostly `peirce` (7 entries), `modal_5_collapse` (7), `ex_falso` (6) and `right_mono_until` (6). These come from the rules the tactics emit, not from the author.
- Tier II agrees 15 of 15, as expected of a script that repackages its reference.

Set equality is therefore a poor criterion: it penalises both a leaner derivation and a rule that routes through a classical schema. Containment of the reference's set is the stable reading.

### Utility

**Reach without a term-mode escape.** All 52 landed entries close with escape size 0; 43 by rules alone and 9 with leaf automation. Planned against landed, from the baseline file: gate one 19 of 19, gate two 33 of 38 (`TemporalBoolean/Connect.lean` landed 3 of 7, `TemporalBoolean/ZTime.lean` 7 of 8). An entry that does not close emits no record, so reach must be computed against the planned count, never from the dataset alone.

**Built derivation nodes per token written:**

| Group | n | Built nodes per script token (Q1 / median / Q3) | Built over reference nodes (Q1 / median / Q3) | Built at or below reference |
|---|--:|---|---|---|
| Gate one | 15 | 6.1 / 11.8 / 345 | 1.4 / 2.8 / 33 | 2 of 15 |
| Gate two, tier I | 13 | 12.3 / 50.3 / 448 | 2.8 / 6.2 / 11.1 | 0 of 13 |
| Gate two, tier II | 15 | 34.3 / 78.2 / 110 | 1.04 / 1.18 / 2.2 | 1 of 15 |

- The measure as specified rewards bloat. `perpetuity5` scores 937 nodes per token because its script builds 71,187 nodes where the reference builds 2,046. `weakening` is 28% of built nodes against 18% of reference nodes, over the 43 entries that evaluate on both sides.
- Replacing built nodes by reference nodes does not rescue it: reference nodes per script token, divided by reference nodes per reference token, is the inverse of the token ratio. That column would restate brevity.
- The informative quantity is the ratio of built to reference nodes, read as a cost. It connects to the open cost question the record already names under "Trust, cost and diagnostics".

### Registry strata for the sampling protocol

219 base-language registry rows (matching the figure in the record's Decisions table), 52 paired:

| Library module | Frame class | Rows | Scripted | Unscripted |
|---|---|--:|--:|--:|
| `Boolean.Base` | Base | 40 | 8 | 32 |
| `ModalBoolean.Base` | Base | 25 | 5 | 20 |
| `ModalTemporalBoolean.Base` | Base | 29 | 11 | 18 |
| `TemporalBoolean.Base` | Base | 109 | 21 | 88 |
| `TemporalBoolean.ZTime` | ZTime | 16 | 7 | 9 |

The held-out set draws from the 167 unscripted rows. A proportional draw of 32 gives 6 / 4 / 3 / 17 / 2 across the five strata. The tier of an unscripted row is unknown until a script exists, so the tier cannot be a stratum; it is read after the fact.

### State of the held milestones

The Gates section lists fourteen milestones held on RE-PLAN. In `specs/state.json` the record of every one except M12 is `completed`: M4, M5, M6b, M6c, M7, M8, M9a, M10, M11, M14a, M14b, M15 and M21. M12's record, `proof_mode_adoption_after_perpetuity_verdict`, is `not_started` and depends on `proof_mode_rescore_after_redesign_and_holdout`. So the hold list in the current text describes nothing live except M12.

### The scorecard program's records

Fifteen records carry the `proof-mode` topic in the scorecard program:

`proof_mode_adequacy_scorecard_ruling`, `diagnostics_style_free_measures`, `diagnostics_derived_outcome_and_refusal_records`, `diagnostics_persistent_records_and_ci_sweep`, `proof_mode_adequacy_baseline_under_scorecard`, `proof_mode_adequacy_sampling_and_holdout`, `proof_mode_metamorphic_tests` (completed), `proof_mode_benchmark_reach_measurement` (completed), `proof_mode_library_replay_citation`, `proof_mode_boolean_entry_exit_ceremony`, `proof_mode_scope_defaults_infer_and_carry_all`, `proof_mode_congruence_all_operators_and_negation_tactics`, `proof_mode_mirror_and_dual_generators`, `proof_mode_rescore_after_redesign_and_holdout`, `proof_mode_handshake_transition_system_case_study`.

`testing_infrastructure_audit_beyond_proof_mode` was created the same day under the `code-quality` topic and is outside the program.

### Other text in the record that the rewrite touches

- `## Milestones` opens "Twenty-eight milestones, M0 to M23" and "Every milestone but M17 and M18 has a filed record". Both sentences change when fifteen milestones are added.
- `## Using this document with the roadmap` refers to "the four positions listed under Open decisions"; the heading is `## Decisions`. It is outside the four landing sections but contradicts them once they are rewritten.
- `## Decisions` item 1 names `lengthRatioMilli` as the measure registration makes available, and makes the example-module requirement contingent on "a GO verdict and a missing-rule list". Both need restating against the scorecard.
- M3's and M5's blocks say "GO or RE-PLAN verdict backed by per-entry measurements" and "the same measurements as gate one". These are in `## Milestones` and so in scope.
- The record is a deliverable under the no-record-versioning rule. The rewrite states the scorecard as the design and gives invocation count as a rejected alternative on its merits. It must not narrate that the gate "used to" count invocations.

## Decisions

Decisions made in research:

- The unit for BREVITY is measured as leaves of the parsed syntax tree after the first `:=`, doc comments excluded, by the same counter on both sides.
- The development set for candidate values is the 36 independent rows (gate one plus gate two tier I). Tier II is reported beside it and carries no brevity clause, as the temporal report already rules.
- Reach is computed against planned entries, not landed ones.
- The ruling is raised from research as a blocking `user_decision`, so the plan can be written against the ruling instead of stopping for it.

**Ruling needed: the GO thresholds, and the invocation column.** Under every candidate, GO is earned on the held-out set only; the values below are the development set's and are indicative.

| Clause | Lenient | Moderate (recommended) | Strict | Development-set value |
|---|---|---|---|---|
| Median token ratio | below 1.0 | at most 0.5 | at most 0.5 | 0.46 |
| Third-quartile token ratio | none | below 1.0 | at most 0.75 | 0.93 |
| Share of entries won | above 1/2 | at least 2/3 | at least 4/5 | 27 of 36 (75%) |
| Worst single loss | none | none | at most 2.0 | 6.91 (`perpetuity5`) |
| Reach without escape, of planned | at least 80% | at least 90% | at least 95% | 52 of 57 (91%) |
| Reference schema set contained in built set | reported | at least 90% of evaluable | at least 90% of evaluable | 26 of 28 (93%) |
| Content share | reported | reported | at least the reference median | 0.40 against 0.51 |
| Built nodes per token; built over reference nodes | reported | reported | built at most 10 times reference, median | median 5.5 times |
| Development set passes | yes | yes, with Q3 close to the line | no (four clauses fail) | |

On the invocation column, two options: keep it as a raw per-entry count beside the token columns, with no ratio, no aggregate and no win/tie/loss; or drop it. The recommendation is to keep the raw count. It is what a user types, the filed reports quote it, and the defects that sank it (zero denominators, style dependence) attach to the ratio, not the count.

## Recommendations

1. **Rule on thresholds before planning.** Adopt the moderate set and keep invocation count as a raw reported column. If the user prefers the strict set, note that the existing selection fails it on four clauses, three of which the library-replay rule is expected to move.
2. **Write BREVITY with the unit spelled out.** "Leaves of the parsed syntax tree of the body, by one counter on both sides", with the dotted-name behaviour stated. Report median, quartiles and win/tie/loss. Sums may appear in tables and never as a criterion.
3. **Give INFORMATIVENESS one criterion and one reported column.** The criterion is containment of the reference's axiom-schema set in the built derivation's. Content share is reported only, with its definition (which leaves count as content) fixed in the text.
4. **Restate UTILITY.** Keep reach against planned entries as the criterion. Report built over reference nodes as a cost column in place of, or beside, built nodes per token, and say in the text why nodes per token is not a criterion.
5. **State the LIBRARY-REPLAY rule in dependency-graph terms.** A script may cite any declaration strictly below its statement in the reference dependency graph; a one-term composition is a script and its outcome is not an escape. Keep the tier I / tier II partition: it guards the opposite direction (a rule descending from the statement) and the rule does not touch it. The effect on the 13 non-wins is not measured here [CORPUS-UNVERIFIED: the 52 run-A scripts under `BimodalLib/ProofMode/` / the library-replay citation rule, which no existing script was rewritten under].
6. **State the SAMPLING protocol with the strata above.** Seeded, stratified by library module and frame class, drawn from the 167 unscripted rows, split once into development and held-out; the 52 existing entries are declared development. Leave reference shape and token tercile as secondary strata for `proof_mode_adequacy_sampling_and_holdout` to fix, since they need the token measure landed first.
7. **State GO and what it reopens accurately.** GO is every criterion met on the held-out set at one milestone's measurement. It opens M12 and settles the contingent clause of Decisions item 1. Replace the fourteen-milestone hold list, which no longer describes open work.
8. **Add fifteen milestones and fifteen Filed-records rows**, one per program record, and update the two count sentences that open `## Milestones`. Fix the "Open decisions" reference in the roadmap section in the same change.
9. **Restate `proof_mode_adoption_after_perpetuity_verdict`'s criterion** in M12's block and in Decisions item 1 as "GO under the scorecard on the held-out set", replacing "a GO verdict at gate one" and `lengthRatioMilli`.
10. **Correct two sibling descriptions when they are next planned**: `proof_mode_library_replay_citation` (ten non-wins; measured 13, and the ban covers one namespace list, not only `Perpetuity`) and the wins figures wherever they were copied from this task's description.

## Risks & Mitigations

- **A threshold tuned on the development set.** The moderate Q3 clause passes at 0.93 against a line of 1.0. Mitigation: GO is earned on held-out entries only, measured once per milestone.
- **The token measure in the record and the one `diagnostics_style_free_measures` lands may differ.** Mitigation: the Gates text names the unit exactly; the probe here is a reference implementation to compare against.
- **Profiles are unmeasurable for the 9 `lclose` scripts.** The containment criterion is stated over evaluable entries, which excludes exactly the leaf-automation rows. Mitigation: say so in the text, and report the evaluable count beside the figure.
- **Library replay can turn losses into ties, not wins.** A script that copies a compositional reference scores about 1.0. Mitigation: win/tie/loss is reported as three numbers, and the share-won clause counts wins only.
- **Later records contradicting the Gates text.** The done-when requires none does. Mitigation: the plan should grep the fifteen program records' descriptions for the description's unreproduced figures and for "invocation" before closing.

## Context Extension Recommendations

none

## Appendix

**Reproduce.** From the repository root, with the library built:

```
lake env lean specs/1007_proof_mode_adequacy_scorecard_ruling/probe/scorecard-probe.lean > probe.out
python3 specs/1007_proof_mode_adequacy_scorecard_ruling/probe/aggregate.py probe.out --rows
```

The probe takes about a minute. The per-entry table for all 52 entries (script tokens, reference tokens, ratio, invocation counts, content share, built and reference nodes) is in `probe/aggregate-output.txt` and is not repeated here.

**Quartiles** are inclusive-method quartiles (`statistics.quantiles(..., method='inclusive')`).

**Search patterns used.** Pair enumeration: `BimodalLib.ProofMode.reproofPairs`, cross-checked against the `tiers` maps of `scripts/proof-mode-adequacy-baseline.json`. Registry rows: constants under `BimodalLib.Registry` of type `TheoremEntry`. Program records: `jq` over `specs/state.json` for `topic == "proof-mode"` or a name matching `proof_mode|theorem_library|scorecard|adequacy`.
