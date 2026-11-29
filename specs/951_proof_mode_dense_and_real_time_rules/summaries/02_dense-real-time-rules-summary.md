# Implementation Summary: Task #951

- **Task**: 951 - Proof mode: dense and real-time rules
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T21:11:57Z
- **Completed**: 2026-11-29T21:40:47Z
- **Effort**: ~0.5 hours
- **Dependencies**: 947 (`proof_mode_reprove_perpetuity`, verdict RE-PLAN, admitted under the settled route in `.decisions.json`), 950 (`proof_mode_split_shared_test_and_guide_files`)
- **Artifacts**: plans/02_dense-real-time-rules.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The derivation proof mode carried frame-specific rules at `ZTime` only. This task lands six pure
derivation-producing rules — DN and its past mirror at `Dense`, and CO, PU, PS and SEP at `RTime` —
in both TM and TM⁺, five goal-directed tactics over them, one shared `frameGate` helper holding
the single local-certificate policy that `lstep`, `linvariant` and the five new tactics all read,
plus the acceptance matrix, diagnostic-manifest rows, guide pages and README inventories the
repository's own gates require. All seven plan phases are `[COMPLETED]`.

**Coverage criterion met, stated as coverage rather than brevity** (the route settled in
`.decisions.json`). Six of the seven tabulated Dense/RTime-gated statements are now reachable from
a proof-mode script, where zero were:

| Statement | Rule (TM and TM⁺) | Tactic | Acceptance example |
|---|---|---|---|
| `LinearityDerived.density` | `denseAllFuture` | `ldense future` | `TemporalDenseTest.lean`, concrete `FrameClass.Dense` and `FrameClass.RTime` |
| past density (derived here) | `denseAllPast` | `ldense past` | `TemporalDenseTest.lean`, concrete `FrameClass.Dense` |
| `DedekindDerived.coDerived` | `continuity` | `lcontinuity` | `TemporalRTimeTest.lean`, concrete `FrameClass.RTime` |
| `Axiom.prior_U_gap` | `priorUGap` | `luntil gap` | `TemporalRTimeTest.lean`, concrete `FrameClass.RTime` |
| `DerivedAxioms.priorSGap` | `priorSGapRule` | `lsince gap` | `TemporalRTimeTest.lean`, concrete `FrameClass.RTime` |
| `Axiom.sep` | `separation` | `lseparate` | `TemporalRTimeTest.lean`, concrete `FrameClass.RTime` |

`Axiom.dense_indicator` remains the one tabulated statement unreached, exactly as the plan's
Non-Goals declare: none of DN, PU, SEP or CO exposes it.

## What Changed

- `FormalSystem/Automation/ProofMode/Frame.lean` — new. `FrameGateOutcome` (resolved /
  undetermined / incompatible / opaque) and `frameGate`, the one local-certificate policy, with
  zero diagnostic site of its own.
- `FormalSystem/Automation/ProofMode/Temporal.lean` — `integerTimeGate` reduced to a match over
  `frameGate`'s outcome, its three `throwError` lines unmoved in source order with byte-identical
  templates.
- `FormalSystem/Automation/ProofMode/TemporalDense.lean` — new. `denseGate`, and the `ldense
  future`/`ldense past` elaborator.
- `FormalSystem/Automation/ProofMode/TemporalRTime.lean` — new. `realTimeGate`, `lcontinuity`,
  `luntil gap`, `lsince gap`, `lseparate`, and the `separationPrincipal` destructure helper.
- `FormalSystem/Theorems/ProofMode/TemporalDense.lean` — new. `denseAllFuture`, `denseAllPast`,
  and the `private densityPast` reflection of DN.
- `FormalSystem/Theorems/ProofMode/PlusTemporalDense.lean` — new. Both TM⁺ copies.
- `FormalSystem/Theorems/ProofMode/TemporalRTime.lean` — new. `continuity`, `priorUGap`,
  `priorSGapRule`, `separation`, with the purity exception recorded in the module docstring.
- `FormalSystem/Theorems/ProofMode/PlusTemporalRTime.lean` — new. All four TM⁺ copies.
- `Tests/BimodalTest/Automation/ProofMode/TemporalDenseTest.lean` — new. 17 examples: the
  four-shape matrix per direction, in TM and TM⁺.
- `Tests/BimodalTest/Automation/ProofMode/TemporalRTimeTest.lean` — new. 26 examples: the
  four-shape matrix per tactic, in TM and TM⁺, with both refuting concrete tags.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — nine new Tier-A `-- @site:` fixtures
  pinning every new `COVERED` diagnostic.
- `scripts/proof-mode-error-coverage-manifest.txt` — eleven new rows (`TemporalDense.lean` 5,
  `TemporalRTime.lean` 6). No existing row edited.
- `docs/user-guide/proof-mode/temporal-dense.md`, `temporal-rtime.md` — new family pages;
  `docs/user-guide/derivation-proof-mode.md` — two index entries and an extended certificate
  paragraph.
- `FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Theorems/ProofMode/README.md` —
  table descriptions and prose paragraphs for all seven new modules.
- Regenerated: `FormalSystem.lean`, `typst/generated/status.typ`, the two ancestor-chain README
  rollups, and the top-level `README.md` rollup. Aggregator imports added to
  `FormalSystem/Automation/ProofMode.lean`, `FormalSystem/Theorems/ProofMode.lean` and
  `Tests/BimodalTest/Automation/ProofModeTest.lean`.

## Decisions

- **`frameGate` classifies; each family's wrapper reports.** This is why the measured gate
  collision never fired: every diagnostic stayed textually inside its own family's gate
  declaration, so no manifest row moved and the recorded 174-site baseline held through Phase 1.
- **Each family's determined-frame refusal got distinct wording** (`integer-time` keeps its text;
  `dense reasoning requires …`, `real-time reasoning requires …`), preserving Tier-B injectivity
  for the existing frame-gate rows.
- **`denseDirection`'s refusal is worded "dense reasoning expects `future` or `past`"** rather than
  reusing "expected `future` or `past`", which the manifest already records as non-injective across
  `Modal.lean#elab_rules#3` and `TemporalZTime.lean#pastDirection#1`. A third copy would have
  widened that defect.
- **All five tactics are goal-directed with no term argument.** The plan's decision gate — fall
  back to an explicit `term` where a goal layer resists `operatorArgs?` — was never reached.
- **The SEP three-layer destructure is one `Option`-valued helper**, so the user-reachable refusal
  is one diagnostic site rather than three sharing a message. One site likewise serves both gap
  directions.
- **TM⁺ `denseAllPast` transfers the public TM rule applied to an assumption** rather than a TM⁺
  copy of `densityPast`, which keeps `densityPast` `private` as the plan specifies.
- **Every `UNREACHABLE` disposition rests on a compiled probe**, not a reading of the source:
  `decide` closes `Dense ≤ Dense`, `Dense ≤ RTime`, `¬(Dense ≤ Base)`, `¬(Dense ≤ ZTime)`,
  `RTime ≤ RTime`, `¬(RTime ≤ Base)`, `¬(RTime ≤ Dense)` and `¬(RTime ≤ ZTime)`, establishing the
  `Decidable` instances are synthesizable at all four `FrameClass` constructors.

## Plan Deviations

- None. Three figures came in above their `Scope Hypothesis`, each inside that hypothesis's own
  declared escape clause and recorded in the phase notes: Phase 4 landed 5 diagnostic sites
  against a hypothesised 3, Phase 5 landed 6 against "3 plus at most one per tactic", and Phase 6's
  `--emit-inventory` rewrote 6 generated blocks against a hypothesised 3 (the two extras being the
  `FormalSystem/Automation/` and `FormalSystem/Theorems/` ancestor-chain rollups, staged and
  recorded rather than reverted).

## Verification

- Build: Success. `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exit 0,
  zero `error:`, zero `warning` (CI builds `--wfail`). Verdict read across all three tiers: guard
  exit code, the success line plus a zero error count over both captured streams, and an
  `.olean`-newer-than-source check confirming all nine modules this task added are FRESH. A full
  build was run at the end of every phase, not only here.
- Sorry count: 0 (`lean-sorry-census.sh` over all six resolved source roots).
- Vacuous count: 2, byte-identical to the baseline at starting commit
  `3d5d867387d825fc780cb6bd47ec04b9926f0a4b` — both in `FormalSystem/Semantics/PointTransport.lean`
  and `FormalSystem/Examples/TemporalStructures.lean`, neither touched by this task. Zero in this
  task's own files.
- Axiom count: 14 grep hits, byte-identical to the same baseline, and every one a false positive
  (a docstring line beginning with the word "axiom" after a wrap). Zero real `axiom` declarations
  anywhere, and zero in this task's own files.
- `#print axioms` on all twelve new public declarations: every profile inside
  `{propext, Quot.sound, Classical.choice}`. No `sorryAx`. `lean_verify` agrees
  (`trust: standard`, `non_standard_axioms: []`).
- `bash scripts/check-proof-mode-error-coverage.sh`: exit 0,
  `RESULT: PASS (185 site(s): 127 COVERED, 57 UNREACHABLE, 1 DYNAMIC)` — the recorded 174-site
  baseline plus exactly this task's eleven. Zero uncovered, no `STALE ROW`, no
  `UNREVIEWED DIAGNOSTIC SITE`, no unimported-test-file finding.
- `bash scripts/check-module-invariants.sh --no-build`, read per-check against the plan's recorded
  baseline: `INV`, `C7`, `C12`, `C13`, `C26`, `C33`, `C37` and `C38` all PASS, plus every other
  check. The single FAIL is `C5` at exactly 4 unresolved paths — 3 in `BimodalLib/INDEX.md`, 1 in
  `docs/development/proof-mode-adequacy-perpetuity.md` — the same 4 as the baseline, no finding
  naming a file this task touched. `C38`'s scope was not widened.
- `bash scripts/check-module-invariants.sh --emit-inventory --check`: exit 0, `PASS INV`. Zero
  `<!-- TODO: add description -->` remaining in either ProofMode README.
- `bash scripts/typst-sync-check.sh --counts-only`: exit 0, `MISMATCH_COUNT=0`.
  `bash scripts/check-metalogic-cycles.sh`: exit 0.
- Signature fidelity: all six TM declarations were printed and read against the plan's
  `## Lean Challenge Statements` block — exact match, no added hypothesis and no specialisation.
  The six TM⁺ copies were read against their counterparts in the Phase 2/3 task bullets.
- Tests: Passed. `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
  BimodalTest.Automation.ProofModeTest` exit 0, zero warnings; every pre-existing acceptance
  example passes unchanged, with no edit to any existing fixture, assertion or expected message.
- Scoped touched-path discharge, with the full gate set deferred: this dispatch ran
  `bash .claude/scripts/verify-touched.sh --task-dir … <25 explicit paths>`, the narrowing form
  the batch directive prescribes. 84 passed, 4 failed, 10 skipped of 98. All four failures are
  pre-existing or environmental, reproduce standalone, and touch no file this task edited:
  `test-lint-postflight-boundary.sh` and `test-task-lookup-lib.sh` fail because
  `agent-system/extensions/core/**` does not exist on this machine's filesystem;
  `test-return-meta-status-vocabulary.sh` fails on a missing extension status-vocabulary constant;
  `test-specs-artifact-corpus.sh` fails on 12 zero-length files, every one a `.gitkeep` placeholder
  under `specs/archive/**`. Zero Lean suites failed. The run recorded an `OWED` classification to
  `records/full-sweep-owed.jsonl` for the paths no narrowing form reaches; the complete gate set is
  owed once per orchestration invocation and deferred to the orchestration close, not independently
  re-run here.
- Files verified: Yes.

## Impacts

- Five new tactics are available to every proof-mode script: `ldense future`/`past`,
  `lcontinuity`, `luntil gap`/`lsince gap` and `lseparate`, in both TM and TM⁺.
- Twelve new rule identifiers are available to downstream theory modules, six per language, each
  carrying its own frame certificate rather than assuming one.
- `Frame.lean` gives the next frame-indexed family a one-line gate wrapper instead of a fourth
  copy of the certificate policy. `proof_mode_abstract_frontend_interface`, which depends on this
  record so the interface is extracted having seen a Dense and an RTime rule, now has both.
- The diagnostic corpus grew from 174 to 185 reviewed sites with zero uncovered.

## Follow-ups

- The settled route's first mechanical step — a `/revise` rewriting the task description's
  GO-verdict-only sentence in `specs/state.json` — has not been applied. The route's substance is
  discharged here (the falsified brevity clause is replaced by the coverage criterion, tabulated
  above), but the description still carries the old sentence. Recorded as an owed edit on the
  durable record, not a blocker: no phase depended on it.
- `Axiom.dense_indicator` remains unreached by any proof-mode rule. Exposing it would need a rule
  none of DN, PU, SEP or CO provides, and is outside this record.
- Manifest row `Temporal.lean | integerTimeGate | 3`'s REASON prose says "the guard one line
  above", which after the Phase 1 refactor is inside `frameGate` rather than one line above. The
  row was left unedited because Phase 1's own criterion requires an empty manifest diff; the
  statement is still true of the mechanism, only not of the line geometry.

## References

- `specs/951_proof_mode_dense_and_real_time_rules/plans/02_dense-real-time-rules.md`
- `specs/951_proof_mode_dense_and_real_time_rules/reports/02_dense-real-time-rules-coverage.md`
- `specs/951_proof_mode_dense_and_real_time_rules/handoffs/phase-{1..6}-handoff-*.md`
- `specs/951_proof_mode_dense_and_real_time_rules/records/full-sweep-owed.jsonl`
- `docs/development/proof-mode-adequacy-perpetuity.md` (the coverage criterion's source)
