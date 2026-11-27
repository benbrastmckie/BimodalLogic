# Implementation Plan: Task #960

- **Task**: 960 - Proof mode: establish the operator-family layout
- **Status**: [IMPLEMENTING]
- **Effort**: 10 hours
- **Dependencies**: None (the stated blocker, the temporal contribution, merged as PR #8)
- **Research Inputs**: specs/960_proof_mode_split_shared_test_and_guide_files/reports/01_operator-family-layout.md
- **Artifacts**: plans/01_operator-family-layout.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

Move every proof-mode rule, tactic, test and guide page into modules named by the operator
families their statements name, with no change to any statement, proof or tactic behaviour. About
half the layout already exists (the merged rewriting and temporal contributions landed their own
per-family modules); what remains is the four pre-split TM rule modules and their `Plus` mirrors,
two pre-split tactic modules, the 35-example aggregator test, the flat guide-page layout, both
ProofMode READMEs, three path-keyed gate baselines, and the `file_scope` of every open
`proof_mode_*` record. Done when `lake build` and `lake test` pass with every existing example
unchanged, every module name follows the family scheme, and every open proof-mode record's
`file_scope` names paths that exist or that the record will create.

### Research Integration

The research report settles three questions this plan is built on, and its figures were
re-derived at plan-authoring time rather than carried:

- **The purity test is read at the judgment level.** A rule is pure-family iff its premises and
  conclusion are derivability judgments and its conclusion's formula names no other family's
  connective; an object-language implication inside a premise's scoped formula does not break
  purity; a closed theorem schema whose conclusion is an object-language implication is an
  interaction rule. Warrant: the architecture record's Modal family row names "`◇` introduction
  and consequence" as Modal content while `diamondConsequence` names `.imp`. The literal reading
  ("contains no implication in any statement") empties `Temporal.lean` of all 22 declarations and
  contradicts the task's own instruction to split that file into two non-empty files.
- **There is no `ModalTemporal` module.** The architecture record's Interactions table has three
  rows (`ModalBoolean`, `TemporalBoolean`, `ModalTemporalBoolean`) and its text rejects a
  `ModalTemporal` module by name; the record binds over the task description wherever they differ.
  Scope conversions go to `ModalTemporalBoolean`.
- **Three path-keyed gate baselines and two generated surfaces break on the rename sweep** and
  are not self-healing. One of them (`typst/generated/status.typ`) is commit-blocking, which is
  what forces its regeneration into every `.lean`-touching phase rather than a reconciliation
  phase.

Re-derived at authoring time (all confirmed): 35 `example`s and 3 `#guard_msgs` in
`ProofModeTest.lean`; 12 declarations in `Basic.lean`, 22 in `Temporal.lean`, 11 in
`Discrete.lean`, 4 in `ScopeConversions.lean`; 7 flat guide pages; 2 ProofMode rows in
`scripts/c16-roots-baseline.txt` (lines 33-34); the full importer set of every module this plan
renames.

**One finding this plan adds to the report.** `scripts/header-attribution-baseline.txt` carries a
waiver row on `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalZTime.lean` (line 80)
in addition to the `FormalSystem/Automation/ProofMode/Discrete.lean` row the report named (line
45). Both are paths this plan removes, so both rows must be re-pointed; the report named only
one.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied with this dispatch and no roadmap flag was set; `specs/ROADMAP.md`
was not consulted and is not touched by this plan. The task description names milestone M0 of
`records/proof-mode.md`, stream "layout", and states that every other proof-mode record files its
work into the layout this one produces.

## Goals & Non-Goals

**Goals**:

- Every proof-mode rule module in `FormalSystem/Theorems/ProofMode/` is named for the operator
  families its statements name, with statements and proofs byte-identical to today's.
- Every elaborator module in `FormalSystem/Automation/ProofMode/` is named by the same scheme,
  with no tactic changing behaviour or syntax.
- Acceptance examples sit one file per family or interaction under
  `Tests/BimodalTest/Automation/ProofMode/`, every example unchanged, with
  `ProofModeTest.lean` surviving as an import-only aggregator.
- The user guide keeps `docs/user-guide/derivation-proof-mode.md` as index and foundations, with
  one page per family or interaction that has tactics under `docs/user-guide/proof-mode/`.
- Both ProofMode READMEs carry one bounded inventory section per module.
- Every open `proof_mode_*` record's `file_scope` names paths that exist or that the record will
  create.
- Every gate baseline, generated root and generated inventory block keyed on a path this plan
  moves is re-pointed in the same phase that moves it, or in the final reconciliation phase where
  the check is not commit-blocking.

**Non-Goals**:

- No new rule, tactic, test or theorem. This plan adds no mathematical content.
- No change to any statement, proof body or tactic syntax. A corrected misfiling moves a
  declaration between files; it does not edit the declaration.
- No `Stability` family and no `StabilityModal` module (the architecture record removed both);
  rules for `⊡` and `⟐` stay in the Modal modules.
- No `ModalTemporal` or `PlusModalTemporal` module.
- No purity gate. That is a separate open record's work.
- No split of `PlusRules.lean`, which the task description carves out explicitly as the TM⁺ base.
- No merge of `TemporalBooleanProgressTest.lean` into `TemporalBooleanTest.lean`, and no removal
  of the topical `CarryingTest.lean`: no check asserts a one-to-one family/test-file mapping, and
  three open records already declare topical test files in the same directory.
- No clearing of the 10 pre-existing `readme-lint.sh` stale-date findings outside this plan's own
  files.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Territory collision with sibling 986 on `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` | H | H | 986 is dispatched this same cycle and declares that exact file. Phase 4 re-reads the file immediately before moving it, stages only its own hunks, treats a foreign modification as 986's in-flight edit rather than a regression, and moves the other 8 test files first. If 986 is still open when phase 4 runs, leave this one file for last or defer it with an explicit note in the phase's verification record. |
| `typst/generated/status.typ` drift blocks the commit of the phase that caused it | H | H | `.githooks/pre-commit` fires on any staged `.lean` path. Every `.lean`-touching phase (1-4) runs `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ` before committing, and declares that file in its own `Files to modify`. Never deferred. |
| `readme-lint.sh FormalSystem` is already RED before any edit | M | H | Measured at research time: `RESULT: FAIL (12 new stale dates, 0 new missing dates)`. Recorded in this task's `issues.jsonl` as a pre-existing gate collision. Phase 6 bumps the two ProofMode `*Last verified*` stamps (clearing 2 of the 12) and states the remaining 10 as the standing baseline; the criterion is a delta against that baseline, never an absolute pass. |
| A rename sweep's near-equal `+`/`-` diff signature hides real edits | M | M | Declaration moves are genuine propagation and earn no new `Authors:` entry under `docs/development/LEAN_STYLE_GUIDE.md` §4. The exceptions that do alter file substance — the two corrected misfilings (`gWeaken`, the `ModalBoolean.lean` TM half) and the two module merges (`Automation/Discrete.lean` into `TemporalZTime.lean`, `TemporalComposition/` into the flat family files) — are judged per file, not per sweep. |
| C33 fails on a hand-edited library root | H | M | `FormalSystem.lean` is compared byte-for-byte against `lake exe mk_all --lib FormalSystem` and is enforced (`ENFORCE_C33=1`). Every phase that adds or removes a `FormalSystem/**` file regenerates it with that command in the same commit, never by hand. |
| `python3 scripts/c16_roots_baseline.py --update` blesses a regression | M | M | The baseline's own header warns that `--update` rewrites it wholesale from the handed-in logs. Phase 4 hand-edits rows 33-34 only. |
| Generated inventory descriptions are silently lost on rename | M | H | The generated block keys its description column on the file name, so a renamed module gets `<!-- TODO: add description -->`. Each phase that renames a module re-supplies the affected descriptions by hand immediately after `--emit-inventory`, then confirms with `--emit-inventory --check`. |
| Scope creep from work item 5 | M | M | "One bounded inventory section per module" is bounded explicitly: a short prose paragraph per module naming its rule or tactic groups, written OUTSIDE the `BEGIN GENERATED` markers and without an `<!-- INVENTORY: hand-maintained -->` registration, which would impose a stricter exhaustiveness contract than a prose inventory needs. Never a declaration-by-declaration table. |
| A prose-path break is caught only by a full invariants pass | M | M | C5, C12 and C13 need a build and are too slow to iterate against. Phase 6 enumerates the non-`specs/` referrers of the moved test modules and guide pages as explicit checklist items rather than relying on the gate to find them. |
| A phase leaves the tree unbuildable at its own commit boundary | H | M | Each of phases 1-4 updates every enumerated importer of the modules it deletes within that same phase, so `lake build` is green at every phase boundary. The importer sets are enumerated per phase below. |

## Decisions

- **The architecture record governs the task description wherever they differ**, as the
  description itself instructs: no `Stability` family, no `StabilityModal` module, and no
  `ModalTemporal` module despite the description listing one.
- **The purity test is read at the judgment level**, per the reading stated under Research
  Integration. The alternative was rejected on measurement, not preference.
- **`TemporalComposition/` is flattened into the sibling flat family modules; `Congruence/` is
  kept.** The architecture record names `Congruence/Modal.lean` explicitly as the home of
  `NecessityRules` and mentions `TemporalComposition` zero times, and
  `TemporalComposition/`'s three files are already family-named but nested under a non-family
  parent and hold both languages in one file.
- **TM⁺ gets `Plus`-prefixed sibling files, not shared two-namespace files**, per the task
  description's "the TM⁺ copies likewise with their `Plus` prefix", corroborated by two open
  records already declaring `PlusTemporalZTime.lean`, `PlusTemporalDense.lean` and
  `PlusTemporalRTime.lean`.
- **`ProofModeTest.lean` keeps its name as the import-only aggregator**, and
  `Tests/BimodalTest.lean` collapses its ten `ProofMode*` imports to that one. 15 open records
  name that exact path, and C8's aggregator convention does not reach `Tests/`.
- **`ProofModeAxioms.lean` becomes `ProofMode/AxiomAuditTest.lean`**, the path a completed record
  declared in its own `file_scope` — durable evidence of the intended name.
- **This plan has zero Lean goals.** It moves already-proved declarations and already-working
  elaborators between modules; no theorem is stated, so there is no signature to pin in a
  Challenge module. The zero-goal marker is declared explicitly under
  `## Lean Challenge Statements` rather than the section being omitted.
- **No sorry, no axiom and no placeholder is in prospect.** The zero-debt gate is not at risk
  from any step in this plan.
- **The generated inventory blocks are regenerated in each renaming phase, not deferred.** The
  INV check is not commit-blocking, so deferral would be permitted; regenerating per phase is
  chosen anyway because the lost-description repair is cheapest while the author still knows
  which module each description belonged to.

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

Phases within the same wave can execute in parallel. This plan is strictly sequential: each of
phases 1-4 invalidates a different mechanical check (C33 and INV for rules and tactics, C16 for
tests, C5/C12/C13 for the guide), and interleaving them makes a red gate unattributable.

### Phase 1: TM rule modules into family names [COMPLETED]

**Goal**: The TM-language rule modules in `FormalSystem/Theorems/ProofMode/` are named by the
family scheme, with every declaration moved to the module its statement names and no statement or
proof text changed.

**Tasks**:
- [ ] Create `Boolean.lean` holding `context_refl`, `context_nil`, `context_cons`,
  `context_weaken_head`, `substContext`, `nilContextProofs`, `consContextProofs`, `cut`,
  `andFst`, `andSnd`, `orCases` from `Basic.lean`, plus `doubleNegationIff` and
  `conjunctionSelfIff` moved out of `ModalBoolean.lean` (they name `¬`, `∧`, `↔` and no modal
  operator — a misfiling the merged contribution left).
- [ ] Create `Modal.lean` holding `diamondIntro` (from `Basic.lean`) and `diamondConsequence`
  (from `Possibility.lean`).
- [ ] Rewrite `Temporal.lean` to hold only `futureConsequence`, `pastConsequence`, `futureBind`,
  `pastBind`, `untilGuard`, `untilEvent`, `sinceGuard`, `sinceEvent`.
- [ ] Create `TemporalBoolean.lean` holding `futureCollapse`, `pastCollapse`,
  `futureConjunction`, `pastConjunction`, `futureBindRule`, `pastBindRule`, `futureAnd`,
  `pastAnd`, `progressTrans`, `pastProgressTrans` from `Temporal.lean`.
- [ ] Create `TemporalZTime.lean` holding `futureBackwardInduction`, `pastBackwardInduction`,
  `nextConsequence`, `prevConsequence` from `Temporal.lean`, plus all 11 declarations of
  `Discrete.lean`.
- [ ] Move `boxIteration`, `futureIteration`, `pastIteration` and `boxToStability` from
  `ScopeConversions.lean` into `ModalTemporalBoolean.lean` (the record files scope conversions
  there).
- [ ] Delete `Basic.lean`, `Possibility.lean`, `Discrete.lean` and `ScopeConversions.lean`.
- [ ] Update the import lines of every enumerated importer: `ProofMode.lean` (aggregator),
  `PlusModal.lean`, `PlusTemporal.lean`, `PlusDiscrete.lean`,
  `TemporalComposition/Temporal.lean`, and in `FormalSystem/Automation/ProofMode/`: `Meta.lean`,
  `Modal.lean`, `Discrete.lean`, `Rewriting.lean`, `Temporal.lean`.
- [ ] Regenerate the library root: `lake exe mk_all --lib FormalSystem`.
- [ ] Regenerate the generated inventory blocks with
  `bash scripts/check-module-invariants.sh --emit-inventory`, then hand re-supply the description
  column for every renamed or new module (the block keys descriptions on filename, so each
  renamed row arrives as `<!-- TODO: add description -->`).
- [ ] `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`
  before committing — `.githooks/pre-commit` blocks a `.lean`-staging commit whose count drift is
  unreconciled.
- [ ] Judge per file whether a corrected misfiling or merge earns an `Authors:` entry under
  `docs/development/LEAN_STYLE_GUIDE.md` §4; a pure declaration move does not.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's declared paths
(the selector was run over the whole set at authoring time; its output is mixed, so no suite-list
claim is made here) plus `lake build FormalSystem.Theorems.ProofMode
FormalSystem.Automation.ProofMode` covers the ten enumerated importers of the four deleted
modules, and nothing outside that one-hop set names them.

**Scope Hypothesis**: 12 declarations leave `Basic.lean`, 22 leave `Temporal.lean`, 11 leave
`Discrete.lean`, 4 leave `ScopeConversions.lean`, and 2 leave `ModalBoolean.lean` — all five
counts re-derived at authoring time by `grep -oP '^(theorem|lemma|def|abbrev|structure|instance)\s+\K...'`
over each file, not carried from the report. Confirm at implementation time by re-running that
grep on each source file before deleting it and reconciling the per-target counts to the same
total; a mismatch means a declaration was dropped, not reclassified.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Boolean.lean` - new; 11 Boolean rules from `Basic.lean` plus 2 from `ModalBoolean.lean`
- `FormalSystem/Theorems/ProofMode/Modal.lean` - new; `diamondIntro` and `diamondConsequence`
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - reduced to the 8 pure temporal rules
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` - new; 10 closed schemas from `Temporal.lean`
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - new; 4 frame-class rules plus all of `Discrete.lean`
- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` - gains the 4 scope conversions
- `FormalSystem/Theorems/ProofMode/ModalBoolean.lean` - loses 2 misfiled Boolean-only rules
- `FormalSystem/Theorems/ProofMode/Basic.lean` - deleted
- `FormalSystem/Theorems/ProofMode/Possibility.lean` - deleted
- `FormalSystem/Theorems/ProofMode/Discrete.lean` - deleted
- `FormalSystem/Theorems/ProofMode/ScopeConversions.lean` - deleted
- `FormalSystem/Theorems/ProofMode.lean` - aggregator imports re-pointed
- `FormalSystem/Theorems/ProofMode/PlusModal.lean` - import of `Possibility` re-pointed
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` - imports re-pointed to the split targets
- `FormalSystem/Theorems/ProofMode/PlusDiscrete.lean` - imports of `Discrete` and `Temporal` re-pointed
- `FormalSystem/Theorems/ProofMode/TemporalComposition/Temporal.lean` - imports of `Basic` and `ScopeConversions` re-pointed
- `FormalSystem/Automation/ProofMode/Meta.lean` - import of `Theorems.ProofMode.Basic` re-pointed
- `FormalSystem/Automation/ProofMode/Modal.lean` - import of `Theorems.ProofMode.Possibility` re-pointed
- `FormalSystem/Automation/ProofMode/Discrete.lean` - imports of `Discrete` and `PlusDiscrete` re-pointed
- `FormalSystem/Automation/ProofMode/Rewriting.lean` - import of `ScopeConversions` re-pointed
- `FormalSystem/Automation/ProofMode/Temporal.lean` - imports re-pointed to the split targets
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem` (C33, byte-for-byte)
- `typst/generated/status.typ` - `formalsystem-line-count` regenerated by `typst-sync-check.sh --fix` (commit-blocking)
- `README.md` - generated `dir=FormalSystem rows=totals` inventory block
- `FormalSystem/Theorems/README.md` - generated row for `ProofMode.lean` line count
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory block, descriptions re-supplied
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory block, line counts moved by the import edits

**Verification**:
- `lake build` passes.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports
  `PASS INV` (green before this plan started, so any INV failure here is this phase's own).
- `git diff` of each moved declaration shows the statement and proof text byte-identical to its
  pre-move form.
- `grep -rn 'ProofMode\.\(Basic\|Possibility\|Discrete\|ScopeConversions\)' --include='*.lean' .`
  returns nothing outside `FormalSystem.lean`'s regenerated content.

---

### Phase 2: TM⁺ rule modules and the TemporalComposition flattening [BLOCKED]

**Goal**: The TM⁺ rule modules follow the same family scheme with their `Plus` prefix, and
`TemporalComposition/`'s three files are flattened into the sibling flat family modules with a
TM/TM⁺ split.

**BLOCKER** (Phase 2):

- **What failed**: the `TemporalComposition/` flattening half of this phase. The TM⁺ half (the
  `PlusTemporal.lean` split, the `PlusDiscrete.lean` merge, and every import re-point) is done
  and green; the flattening is not executable as written, in either of two independent ways.
- **What was tried**: the declaration-level dependency graph of the three
  `TemporalComposition/` modules against the phase-1 classification already on disk, read off
  the sources (no tactic state is involved — this is a module-acyclicity fact, not a proof
  obligation). Two cycles, each forced by this plan's own explicit classification:
  - **Cycle 1.** Phase 1 (completed, committed) puts `futureBindRule`/`pastBindRule` in
    `TemporalBoolean.lean` and `futureBind`/`pastBind` in `Temporal.lean`, and
    `futureBind` applies `futureBindRule` — so `Temporal.lean` **must import**
    `TemporalBoolean.lean` (it does; see `Temporal.lean:48,54`). This phase sends
    `TemporalComposition/TemporalBoolean.lean` into `TemporalBoolean.lean`, but its
    `leadsToConsequenceRule` applies `futureConsequence`, `leadsToTransRule` applies
    `futureBind`, `progressConsequence`/`pastProgressConsequence` apply `futureKeep`/`pastKeep`,
    and `pastLeadsToConsequenceRule`/`pastLeadsToTransRule` apply `reflectThm` — five
    declarations this plan files in `Temporal.lean`. So `TemporalBoolean.lean` **must import**
    `Temporal.lean`. Lean rejects the cycle.
  - **Cycle 2 (independent).** `untilIntro`/`sinceIntro` are pure temporal (the architecture
    record's Temporal row: "Until and Since introduction"), so they go to `Temporal.lean`; they
    apply `untilIntroRule`/`sinceIntroRule`, closed schemata whose conclusions are
    object-language implications, so the judgment-level purity test files those in
    `TemporalBoolean.lean`; and `untilIntroRule` applies `gWeaken`, which this phase's own task
    list names explicitly as a `TemporalBoolean.lean` misfiling correction. Same cycle, reached
    without using Cycle 1's declarations at all.
  - A third, smaller obstacle sits underneath both: `untilIntroRule`, `sinceIntroRule`,
    `closed2`, `closed3`, `leadsToConsequenceRule`, `leadsToTransRule`, `casesRule`,
    `pastLeadsToConsequenceRule` and `pastLeadsToTransRule` are `private` and are referenced
    from the TM⁺ namespace of the *same file*. Any TM/TM⁺ flattening across two files requires
    dropping `private` from all nine. That is mechanical and would be fine on its own; it is
    recorded because it is part of the real cost of whichever resolution is chosen.
- **Why it's stuck**: the resolution is a layout decision, not an implementation detail. It
  fixes the import direction between a pure family module and its interaction module for the
  whole proof-mode tree, and every other open proof-mode record files its work into this
  layout. The two candidate resolutions, neither of which this plan authorises:
  1. **Proof devices follow their pure consumer.** A closed schema that exists only as the
     proof device for a pure rule stays in the pure module, so `Temporal.lean` keeps
     `futureCollapse`, `futureBindRule`, `pastBindRule`, `gWeaken`, `untilIntroRule` and
     `sinceIntroRule`, and `TemporalBoolean.lean` imports `Temporal.lean` one way. This
     contradicts the plan's explicit `gWeaken` instruction and phase 1's committed
     `futureBindRule`/`pastBindRule` placement, and softens "a pure family module contains no
     implication in any statement" to "no implication except the schemata its own pure rules
     are proved from".
  2. **A second TemporalBoolean-family module.** Keep every classification as written and put
     the leads-to content in its own module, which Lean then orders after `Temporal.lean`.
     `records/proof-mode-architecture.md:213` assigns "leads-to consequence, transitivity and
     cases" to `TemporalBoolean` by name, so this needs the record amended, not just the plan.
- **What is needed**: a ruling between resolution 1 and resolution 2 (or a third), recorded in
  `records/proof-mode-architecture.md`, then a revised phase 2.
- **Prohibited workarounds**: Do NOT use `sorry`, `def X := True`, or any vacuous placeholder.
  No proof body was altered to break either cycle, and none should be.

**Tasks**:
- [x] Split `PlusTemporal.lean` on the same classification as phase 1's `Temporal.lean`: pure
  temporal rules stay, closed schemas go to a new `PlusTemporalBoolean.lean`, frame-class rules
  go to a new `PlusTemporalZTime.lean`. *(deviation: altered — `PlusDiscrete.lean`'s 2-argument
  `private def assign` would collide with `PlusTemporal.lean`'s 3-argument one in the merged
  `PlusTemporalZTime.lean`, so the former lands as `private def assignPair`; `nextK` and `prevK`
  are its only two call sites and no statement changed.)*
- [x] Merge `PlusDiscrete.lean` into `PlusTemporalZTime.lean` and delete `PlusDiscrete.lean`.
- [x] Leave `PlusModal.lean` holding its four declarations and `PlusRules.lean` unsplit as the
  TM⁺ base (the task description's explicit carve-out).
- [ ] Flatten `TemporalComposition/Temporal.lean` into `Temporal.lean` (TM half) and
  `PlusTemporal.lean` (TM⁺ half); likewise `TemporalComposition/TemporalBoolean.lean` into
  `TemporalBoolean.lean` / `PlusTemporalBoolean.lean` and
  `TemporalComposition/TemporalZTime.lean` into `TemporalZTime.lean` /
  `PlusTemporalZTime.lean`. All three use exactly the two namespaces the flat modules use, with
  no name collisions against the flat files. *(deviation: blocked — see the BLOCKER above; both
  TM/TM⁺ halves of all three modules are one unit, because the TM⁺ halves reference `private`
  declarations in the TM halves.)*
- [ ] Move `gWeaken` (a closed schema whose conclusion names `.imp`, currently in
  `TemporalComposition/Temporal.lean`) into `TemporalBoolean.lean`, not `Temporal.lean` — the
  second misfiling the judgment-level purity test catches. *(deviation: blocked — this exact
  instruction is one half of Cycle 2 in the BLOCKER above.)*
- [ ] Delete the `TemporalComposition/` directory, its three modules, its `README.md` and the
  `TemporalComposition.lean` aggregator. *(deviation: blocked — the directory survives, so its
  `README.md` and aggregator do too.)*
- [ ] Re-point the `scripts/header-attribution-baseline.txt` waiver row on
  `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalZTime.lean` (line 80) to the
  flattened path that now carries that content. The gate's author scan is rename-aware
  (`git log --no-merges … --name-status -M`), so the waived candidate follows the content and the
  row must follow with it or the gate goes red on an unreviewed candidate. *(deviation: skipped
  — not owed: the path still exists because the flattening is blocked, and
  `bash scripts/check-header-attribution.sh` reports `unreviewed candidate pairs: 0` with the
  row untouched.)*
- [x] Update the import lines of every enumerated importer: `ProofMode.lean` (aggregator),
  `Congruence/Temporal.lean`, and in `FormalSystem/Automation/ProofMode/`: `Temporal.lean`,
  `Discrete.lean`, `Carrying.lean`. *(deviation: altered — `Carrying.lean` needed no edit (it
  imports `TemporalComposition`, which survives); `TemporalComposition/Temporal.lean` did,
  because it imported the deleted `PlusDiscrete.lean`. `Automation/ProofMode/Temporal.lean`
  gained `PlusTemporalBoolean` for `progressTrans`/`pastProgressTrans`.)*
- [x] `lake exe mk_all --lib FormalSystem`; then
  `bash scripts/check-module-invariants.sh --emit-inventory` with descriptions re-supplied by
  hand.
- [x] `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`
  before committing.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's declared paths
plus `lake build FormalSystem.Theorems.ProofMode FormalSystem.Automation.ProofMode` covers the
five enumerated importers of the deleted `PlusDiscrete` and `TemporalComposition` modules, which
are the only files naming them.

**Scope Hypothesis**: `TemporalComposition/`'s three modules total 607 lines across 3 files and
split into 6 flat-module destinations; `PlusTemporal.lean`'s 186 lines split into 3. Both figures
are from `wc -l` at authoring time. Confirm at implementation time by re-running `wc -l` on the
sources before deletion and checking that the sum of lines added to the destinations, less
per-file copyright headers and module docstrings, accounts for every source line.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` - reduced to pure TM⁺ temporal rules, gains the TM⁺ half of `TemporalComposition/Temporal.lean`
- `FormalSystem/Theorems/ProofMode/PlusTemporalBoolean.lean` - new; TM⁺ closed schemas
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` - new; TM⁺ frame-class rules plus all of `PlusDiscrete.lean`
- `FormalSystem/Theorems/ProofMode/PlusDiscrete.lean` - deleted
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - gains the TM half of `TemporalComposition/Temporal.lean`
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` - gains the TM half of `TemporalComposition/TemporalBoolean.lean` plus `gWeaken`
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - gains the TM half of `TemporalComposition/TemporalZTime.lean`
- `FormalSystem/Theorems/ProofMode/TemporalComposition/Temporal.lean` - deleted
- `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalBoolean.lean` - deleted
- `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalZTime.lean` - deleted
- `FormalSystem/Theorems/ProofMode/TemporalComposition/README.md` - deleted with its directory
- `FormalSystem/Theorems/ProofMode/TemporalComposition.lean` - deleted aggregator
- `FormalSystem/Theorems/ProofMode.lean` - aggregator imports re-pointed
- `FormalSystem/Theorems/ProofMode/Congruence/Temporal.lean` - import of `PlusDiscrete` re-pointed
- `FormalSystem/Automation/ProofMode/Temporal.lean` - imports of `PlusTemporal` and `TemporalComposition` re-pointed
- `FormalSystem/Automation/ProofMode/Discrete.lean` - import of `PlusDiscrete` re-pointed
- `FormalSystem/Automation/ProofMode/Carrying.lean` - import of `TemporalComposition` re-pointed
- `scripts/header-attribution-baseline.txt` - waiver row on the removed `TemporalComposition/TemporalZTime.lean` path re-pointed
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated by `typst-sync-check.sh --fix` (commit-blocking)
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem/Theorems/README.md` - generated row for `ProofMode.lean`
- `FormalSystem/Theorems/ProofMode/README.md` - generated block; `TemporalComposition/` row removed, descriptions re-supplied
- `FormalSystem/Automation/ProofMode/README.md` - generated block

**Verification**:
- `lake build` passes.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- `bash scripts/check-header-attribution.sh` names no unreviewed candidate on any path this phase
  touched; pre-existing findings on other paths are enumerated and attributed to the standing
  baseline, not to this phase.
- No `FormalSystem/Theorems/ProofMode/TemporalComposition` path survives, and
  `grep -rn 'TemporalComposition' --include='*.lean' .` returns nothing.

---

### Phase 3: Tactic modules into family names [COMPLETED]

**Goal**: The elaborator modules in `FormalSystem/Automation/ProofMode/` follow the family
scheme, with no tactic changing behaviour or syntax.

**Tasks**:
- [x] Rename `Basic.lean` to `Boolean.lean` (its nine tactics — `lstart`, `lintro`, `lexact`,
  `lapply`, `lhave`, `lsplit`, `lcases`, `lleft`, `lright` — are Boolean-family), statements and
  elaborator bodies unchanged.
- [x] Merge `Discrete.lean`'s three tactics (`lstep`, `linvariant`, `linduction`) into the
  existing `TemporalZTime.lean`, which already holds the temporal contribution's
  `luntil`/`lsince` expand/contract tactics and which `Discrete.lean` already imports. This is a
  merge of 129 lines into a 95-line file, not a rename; the two ZTime tactic sets are disjoint.
  Delete `Discrete.lean` afterward.
- [x] Leave `Meta.lean`, `Carrying.lean`, `Rewriting.lean`, `RuleRegistry.lean` and
  `Simplification.lean` named as they are: they are infrastructure, not family modules, and the
  task description says `Meta.lean` is unchanged.
- [x] Update the import lines of `FormalSystem/Automation/ProofMode.lean` (aggregator) and
  `FormalSystem/Automation/ProofMode/Modal.lean`, the only two importers of
  `Automation.ProofMode.Basic`, and of the aggregator, the only importer of
  `Automation.ProofMode.Discrete`. *(deviation: altered — the aggregator's `Discrete` import had
  to be RE-POINTED to `Automation.ProofMode.TemporalZTime`, not dropped: the deleted
  `Discrete.lean` was the only importer of `Automation.ProofMode.TemporalZTime`, so dropping the
  line silently removed `luntil`/`lsince`/`lstep`/`linvariant`/`linduction` from every test's
  scope. `lake build` stayed green because `FormalSystem.lean` imports every module; `lake test`
  caught it with 50 errors.)*
- [x] Re-point the `scripts/header-attribution-baseline.txt` waiver row on
  `FormalSystem/Automation/ProofMode/Discrete.lean` (line 45) to `TemporalZTime.lean`.
  *(deviation: altered — the row was DELETED rather than re-pointed.
  `Automation/ProofMode/TemporalZTime.lean` already names `Benjamin Brast-McKie` on its
  `Authors:` line, so no waiver is owed there, and the row's stamp (`Authors: Tanner Duve`) would
  not have matched that file's block anyway, which un-grandfathers a row.
  `check-header-attribution.sh` reports `unreviewed candidate pairs: 0` after the deletion.)*
- [x] Update the `/-! ## Negative tests: … `Discrete.lean` -/` comment in
  `Tests/BimodalTest/Automation/ProofModeTest.lean` (currently at line 242) to name
  `TemporalZTime.lean`. The comment names a module this phase deletes.
- [x] `lake exe mk_all --lib FormalSystem`; then
  `bash scripts/check-module-invariants.sh --emit-inventory` with descriptions re-supplied.
- [x] `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`
  before committing.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's declared paths
plus `lake build FormalSystem.Automation.ProofMode` and `lake test` covers the two enumerated
importers of the renamed and merged tactic modules and every acceptance example that elaborates
the merged tactics.

**Scope Hypothesis**: exactly two tactic modules are renamed or merged and five keep their names;
`Discrete.lean` is 129 lines and `TemporalZTime.lean` 95 (both `wc -l` at authoring time), and
their tactic-token sets are disjoint. Confirm at implementation time by re-running the
tactic-token extraction (`grep -oP '"\K[a-z][a-z_]*(?=\s*\")'`) over both files before the merge
and checking that the union has the same cardinality as the sum.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Boolean.lean` - new; `Basic.lean` renamed, contents unchanged
- `FormalSystem/Automation/ProofMode/Basic.lean` - deleted
- `FormalSystem/Automation/ProofMode/TemporalZTime.lean` - gains `Discrete.lean`'s three tactics
- `FormalSystem/Automation/ProofMode/Discrete.lean` - deleted
- `FormalSystem/Automation/ProofMode.lean` - aggregator imports re-pointed
- `FormalSystem/Automation/ProofMode/Modal.lean` - import of `Automation.ProofMode.Basic` re-pointed
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - negative-test section comment re-pointed to `TemporalZTime.lean`
- `scripts/header-attribution-baseline.txt` - `Automation/ProofMode/Discrete.lean` waiver row re-pointed
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated by `typst-sync-check.sh --fix` (commit-blocking)
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem/Automation/README.md` - generated row for `ProofMode.lean` line count
- `FormalSystem/Automation/ProofMode/README.md` - generated block, descriptions re-supplied

**Verification**:
- `lake build` and `lake test` pass.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- Every tactic token available before the phase is still available: the three `#guard_msgs`
  negative tests in `ProofModeTest.lean` produce byte-identical messages.
- `grep -rn 'Automation\.ProofMode\.\(Basic\|Discrete\)' --include='*.lean' .` returns nothing
  outside `FormalSystem.lean`'s regenerated content.

---

### Phase 4: Test split into one file per family [COMPLETED]

**Goal**: Acceptance examples sit one file per family or interaction under
`Tests/BimodalTest/Automation/ProofMode/`, every example unchanged, with `ProofModeTest.lean`
surviving as an import-only aggregator.

**Tasks**:
- [x] Re-read `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` immediately before
  touching it: sibling 986 is dispatched this same cycle and declares that exact file. Move the
  other 8 per-family test files first; treat a foreign modification as 986's in-flight edit, not
  a regression, and stage only this task's own hunks. *(measured: 986 is at `planned` in
  `specs/state.json` and had made no edit — `git status --short` showed the file clean — so no
  collision arose and all 9 files moved together.)*
- [x] Move the 9 existing per-family test files from
  `Tests/BimodalTest/Automation/ProofMode<Family>Test.lean` to
  `Tests/BimodalTest/Automation/ProofMode/<Family>Test.lean`, contents unchanged.
- [x] Rename `Tests/BimodalTest/Automation/ProofModeAxioms.lean` to
  `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean`, its `#guard_msgs` content
  untouched so the pinned cost-baseline rows measure the same thing. *(deviation: altered — two
  of the sixteen pinned rows (`discreteStep`, `introLadder5`) had to be re-wrapped. The
  longer namespace pushes `[propext, Classical.choice, Quot.sound]` past Lean's
  pretty-printer width, so the generated message now breaks across three lines. Every pinned
  axiom SET is byte-identical, which is what the rows measure.)*
- [x] Split `ProofModeTest.lean`'s 35 examples into the family files their tactics belong to,
  every example byte-identical, creating a new family file only where none exists; keep the 3
  `#guard_msgs` negative tests with the family whose diagnostics they exercise.
- [x] Reduce `ProofModeTest.lean` to an import-only aggregator over the files under
  `ProofMode/`. Keep the name: 15 open records declare that exact path.
- [x] Collapse `Tests/BimodalTest.lean`'s ten `BimodalTest.Automation.ProofMode*` imports
  (currently lines 70-79) to the single `import BimodalTest.Automation.ProofModeTest`. This file
  is hand-maintained; C33 covers only the `FormalSystem` library root.
- [x] Hand-edit `scripts/c16-roots-baseline.txt` rows 33-34 only: the first re-keys from
  `BimodalTest.Automation.ProofModeTemporalTest` to
  `BimodalTest.Automation.ProofMode.TemporalTest`, and the second drops to zero because an
  import-only aggregator declares nothing for `docBlame` to find. Do NOT run
  `python3 scripts/c16_roots_baseline.py --update`, which rewrites the file wholesale from the
  handed-in logs and would bless any regression along with it. *(deviation: altered — the
  `ProofModeTest` row did NOT drop to zero; it MOVED. Its single `docBlame` finding is the
  undocumented `opaque projectionContract`, which travels with its own example to
  `ProofMode/BooleanTest.lean`, so the row was re-keyed there. C16's roots batch went red on
  `NEW 1 BimodalTest.Automation.ProofMode.BooleanTest docBlame (no baseline entry)` until it
  was. The baseline total is unchanged at two rows.)*
- [x] Update `docs/development/proof-mode-cost-baseline.md` and `docs/reference/diagnostics.md`
  where they name the renamed test modules, and
  `Tests/BimodalTest/Automation/README.md`'s file references. *(deviation: altered — widened,
  because C12 and C13 went red on 8 paths, not 4: `records/proof-mode.md`, the four
  `docs/user-guide/proof-mode-*.md` pages, `ProofMode/AxiomAuditTest.lean`'s own module
  docstring and `ProofMode/TemporalTest.lean`'s in-file reference all name a moved test module
  too. All were re-pointed here so no commit boundary carries a red C12/C13; the four guide
  pages' relative DEPTH is still phase 5's to change when the pages move.)*
- [x] `lake build && lake test`, then
  `bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ` before
  committing.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's declared paths
plus `lake test` covers every moved module through the regenerated `Tests/BimodalTest.lean` root
and the `ProofModeTest.lean` aggregator, which are the only two importers of the moved test
modules.

**Scope Hypothesis**: 35 `example`s and 3 `#guard_msgs` blocks leave `ProofModeTest.lean`, 9
per-family test files move, and 1 is renamed — the 35/3 counts were re-derived at authoring time
with `grep -c` over the file, and the 9 by `ls`. Confirm at implementation time by counting
`example` and `#guard_msgs` occurrences across the destination files after the split and matching
35 and 3 exactly; a shortfall means an example was dropped rather than relocated. This phase
EXCLUDES any merge of `TemporalBooleanProgressTest.lean` into `TemporalBooleanTest.lean` and any
removal of the topical `CarryingTest.lean`; no task above requires either.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` - moved from `ProofModeBooleanTest.lean` (986 territory overlap; move last)
- `Tests/BimodalTest/Automation/ProofMode/ModalBooleanTest.lean` - moved from `ProofModeModalBooleanTest.lean`
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` - moved from `ProofModeModalTemporalBooleanTest.lean`
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` - moved from `ProofModeTemporalTest.lean`
- `Tests/BimodalTest/Automation/ProofMode/TemporalBooleanTest.lean` - moved from `ProofModeTemporalBooleanTest.lean`
- `Tests/BimodalTest/Automation/ProofMode/TemporalBooleanProgressTest.lean` - moved from `ProofModeTemporalBooleanProgressTest.lean`
- `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` - moved from `ProofModeTemporalZTimeTest.lean`
- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` - moved from `ProofModeCarryingTest.lean`
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` - moved from `ProofModeAxioms.lean`
- `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` - new; modal examples from the aggregator
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - reduced to an import-only aggregator
- `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeModalBooleanTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeModalTemporalBooleanTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeTemporalTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeTemporalBooleanTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeTemporalBooleanProgressTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeTemporalZTimeTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeCarryingTest.lean` - deleted after the move
- `Tests/BimodalTest/Automation/ProofModeAxioms.lean` - deleted after the rename
- `Tests/BimodalTest.lean` - ten `ProofMode*` imports collapsed to one
- `Tests/BimodalTest/Automation/README.md` - file references updated
- `scripts/c16-roots-baseline.txt` - rows 33-34 hand-edited
- `docs/development/proof-mode-cost-baseline.md` - `ProofModeAxioms` references re-pointed
- `docs/reference/diagnostics.md` - test-module references re-pointed
- `typst/generated/status.typ` - regenerated by `typst-sync-check.sh --fix` (commit-blocking)

**Verification**:
- `lake test` passes with the same example count: 35 `example`s and 3 `#guard_msgs` across the
  destination files.
- `bash scripts/check-module-invariants.sh` reports no C16 finding attributable to a ProofMode
  test root; pre-existing findings elsewhere are stated as the standing baseline.
- `grep -rn 'ProofMode[A-Z][A-Za-z]*Test\|ProofModeAxioms' --include='*.lean' --include='*.md' --include='*.txt' .`
  returns nothing outside `specs/**`.
- No test file under `ProofMode/` carries a README obligation: `readme-lint.sh` is invoked only on
  `FormalSystem BimodalTools BimodalLib`.

---

### Phase 5: Guide pages into docs/user-guide/proof-mode/ [COMPLETED]

**Goal**: `docs/user-guide/derivation-proof-mode.md` is the index and foundations, and every
family or interaction with tactics has its own page under `docs/user-guide/proof-mode/`.

**Tasks**:
- [x] Create `docs/user-guide/proof-mode/` and move the 7 flat pages into it, dropping the
  `proof-mode-` filename prefix: `boolean.md` (rewriting), `modal-boolean.md`,
  `modal-temporal-boolean.md`, `temporal.md`, `temporal-boolean.md`,
  `temporal-boolean-progress.md`, `temporal-ztime.md`.
- [x] Fix the relative depth of every outbound link in the moved pages: the four pages linking
  test files go from `../../Tests/…` to `../../../Tests/…` AND change filename, because phase 4
  moved and renamed those files. *(the filenames were already re-pointed in phase 4 to keep
  C12/C13 green at that commit boundary; this phase supplied the depth. Every page's
  `derivation-proof-mode.md` backlink also needed `../`.)*
- [x] Author `docs/user-guide/proof-mode/boolean.md`'s tactic content: the existing page covers
  Boolean rewriting only, and `lstart`/`lintro`/`lexact`/`lapply`/`lhave`/`lsplit`/`lcases`/
  `lleft`/`lright` are currently documented only in the index's tables. Move that content out of
  the index into this page.
- [x] Author `docs/user-guide/proof-mode/modal.md` from the index's tables for
  `lmodal_intro`/`lmodal_use`/`lmodal_cases`, the two families that have tactics but no page.
- [x] Rewrite the index: state the three tiers and the family scheme in a paragraph, link to
  `records/proof-mode-architecture.md` (verified tracked, not gitignored), and re-point its 7
  existing page links (currently at lines 84-86 and 137-140) to the 9 pages under
  `proof-mode/`. *(deviation: altered — there are EIGHT pages, not nine: 7 moved plus the new
  `modal.md`. The plan's own `Files to modify` list for this phase names exactly those eight.
  The index's two separate link lists (Temporal composition, and the rewriting section's) were
  merged into one `## Pages` section rather than left as two. Also widened: the index's
  remaining temporal scope rows were moved onto `temporal.md`, `temporal-ztime.md` and
  `temporal-boolean-progress.md` — the pages the family scheme files them under — because this
  phase's own Goal makes the index "index and foundations", and a per-family tactic table left
  in the index contradicts that. The shared scope-selection prose, the `lrewrite`/`lsimp`
  tables and the path vocabulary stay in the index: they are shared across every family.)*
- [x] Check `docs/user-guide/README.md:53`, which links the index rather than the pages, and
  update only if the index's own path changed (it does not). *(measured: the link is
  `[Derivation Proof Mode](derivation-proof-mode.md)` and that path is unchanged, so no edit
  was owed. C13 confirms it still resolves.)*

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: prose

**Tier Justification**: every path in this phase is markdown with no compile or elaboration
surface, so the covering check is `bash .claude/scripts/verify-touched.sh` over this phase's
declared paths (the selector was run over the whole set at authoring time; its output is mixed —
`docs/user-guide/README.md` maps to real suites while the guide pages themselves do not — so
neither a suite-list nor a sentinel claim is made here) together with the `prose` tier's diff
read-through confirming each changed hunk is prose.

**Scope Hypothesis**: 7 pages move, 2 are authored new, 7 index links are re-pointed, and 4 moved
pages carry outbound test-file links whose depth and filename both change. The 7-page count and
the flat filenames were re-derived at authoring time by `ls docs/user-guide/`; the link line
numbers are carried from the research report and must be re-located by grep at implementation
time rather than trusted, since phase 5 follows four phases of edits.

**Files to modify**:
- `docs/user-guide/derivation-proof-mode.md` - index: three tiers, family scheme, architecture-record link, 9 page links
- `docs/user-guide/proof-mode/boolean.md` - moved, plus the Boolean tactic content from the index
- `docs/user-guide/proof-mode/modal.md` - new; modal tactic content from the index
- `docs/user-guide/proof-mode/modal-boolean.md` - moved; outbound test links re-pointed
- `docs/user-guide/proof-mode/modal-temporal-boolean.md` - moved
- `docs/user-guide/proof-mode/temporal.md` - moved; outbound test links re-pointed
- `docs/user-guide/proof-mode/temporal-boolean.md` - moved; outbound test links re-pointed
- `docs/user-guide/proof-mode/temporal-boolean-progress.md` - moved
- `docs/user-guide/proof-mode/temporal-ztime.md` - moved
- `docs/user-guide/proof-mode-boolean.md` - deleted after the move
- `docs/user-guide/proof-mode-modal-boolean.md` - deleted after the move
- `docs/user-guide/proof-mode-modal-temporal-boolean.md` - deleted after the move
- `docs/user-guide/proof-mode-temporal.md` - deleted after the move
- `docs/user-guide/proof-mode-temporal-boolean.md` - deleted after the move
- `docs/user-guide/proof-mode-temporal-boolean-progress.md` - deleted after the move
- `docs/user-guide/proof-mode-temporal-ztime.md` - deleted after the move
- `docs/user-guide/README.md` - index link confirmed, updated only if its target path moved

**Verification**:
- Every link in the 9 pages and the index resolves: each relative target exists on disk.
- `grep -rn 'user-guide/proof-mode-' .` returns nothing outside `specs/**`.
- The index names the three tiers and the family scheme and links
  `records/proof-mode-architecture.md`.
- No `.lean` file is staged in this phase, so `.githooks/pre-commit` is a fast no-op and no
  `typst-sync-check.sh --fix` run is owed.

---

### Phase 6: READMEs, gate baselines, record scopes and final reconciliation [COMPLETED]

**Goal**: Both ProofMode READMEs carry one bounded inventory section per module, every remaining
path-keyed surface and prose referrer is reconciled, and every open `proof_mode_*` record's
`file_scope` names paths that exist or that the record will create.

**Tasks**:
- [x] Write one bounded inventory section per module in each ProofMode README: a short prose
  paragraph naming that module's rule or tactic groups. Place it OUTSIDE the `BEGIN GENERATED`
  markers and do NOT register it with `<!-- INVENTORY: hand-maintained (dir=…) -->`, which would
  impose a stricter "a row for every live file and subdirectory and no row for anything else"
  contract than a prose inventory needs. Never a declaration-by-declaration table.
- [x] Bump the `*Last verified*` stamps on `FormalSystem/Theorems/ProofMode/README.md` and
  `FormalSystem/Automation/ProofMode/README.md`, clearing 2 of the 12 pre-existing
  `readme-lint.sh` stale-date findings. State the remaining 10 as the standing baseline; they are
  outside this plan's scope and must not be attributed to it. *(deviation: altered — FOUR stamps
  were bumped, not two. Re-measured before editing: 11 new stale dates, not 12, and two of them
  (`Congruence/README.md`, `TemporalComposition/README.md`) were caused by THIS plan's own import
  re-points inside those directories, so they are this plan's to clear too. After the four bumps
  `readme-lint.sh FormalSystem` reports 9 new stale dates, every one of them on a path outside
  this plan's file scope: 6 under `FormalSystem/Metalogic/`, plus `NomicLanguage/`,
  `SourceLanguage/` and `FormalSystem/Tactic/`. Nine is the standing baseline, not ten.)*
- [x] *(measured exactly as predicted: 5 distinct paths, 10 occurrences, across records 945 and
  946, both still open at `not_started`. One re-point collided: record 946 already declared
  `ProofMode/ModalTemporalBooleanTest.lean`, so its `ModalTemporalTest.lean` entry was dropped
  rather than re-pointed, leaving no duplicate.)* Correct the 5 distinct forbidden `file_scope`
  paths — 10 entry occurrences across the two open records — that declare
  `FormalSystem/Theorems/ProofMode/ModalTemporal.lean`, `PlusModalTemporal.lean`,
  `FormalSystem/Automation/ProofMode/ModalTemporal.lean`,
  `Tests/BimodalTest/Automation/ProofMode/ModalTemporalTest.lean` and
  `docs/user-guide/proof-mode/modal-temporal.md` — all five name a module the architecture record
  forbids by name — re-pointing each to its `ModalTemporalBoolean` equivalent. Both records were
  confirmed present in `specs/state.json` at authoring time; if either has since been archived or
  abandoned, skip it and record that in the phase's verification notes rather than re-creating it.
- [x] Extend this record's own `file_scope` with the guide sources, `Tests/BimodalTest.lean`,
  `FormalSystem.lean`, both ProofMode READMEs, `typst/generated/status.typ` and the two gate
  baselines. Append via the sanctioned helper or `+=`; never a wholesale `.file_scope = [...]`
  assignment. *(measured: no append was owed. All 94 entries were already present, and every one
  of the 62 paths this dispatch actually touched outside `specs/` is among them — checked
  mechanically against `git diff --name-only` plus the working tree.)*
- [x] Re-check the 14 open records already written against the target layout and confirm each
  names a path that now exists; they need no edit, and that is the point of landing the layout
  first. *(deviation: altered — there are 26 open `proof_mode_*` records, not 16. All were
  scanned. Besides 945/946 above, one further record needed an edit the plan did not predict:
  986 declared `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean`, a path phase 4 moved,
  re-pointed to `ProofMode/BooleanTest.lean`. Every other open record's non-existent entries are
  paths that record will itself create, which the criterion admits. Record 960's own moved-away
  source paths are left in place: they are its territory, and it is not open once complete.)*
- [x] *(measured: `records/milestones.md` needed NO edit — its only ProofMode reference is
  `ProofModeTest.lean`, a path that survives. `docs/reference/diagnostics.md`,
  `docs/development/proof-mode-cost-baseline.md` and `Tests/BimodalTest/Automation/README.md`
  were already re-pointed in phase 4 to keep C12/C13 green at that commit boundary; what
  remained here was `records/proof-mode.md` and the two `specs/evidence/` files. One deliberate
  historical mention survives in `scripts/header-attribution-baseline.txt`: a waiver comment
  that names the OLD namespace as the measurement the waiver rests on.)* Sweep the non-`specs/`
  prose referrers of the moved modules and pages and re-point each:
  `records/milestones.md`, `records/proof-mode.md`, `FormalSystem/Automation/ProofMode/README.md`,
  `Tests/BimodalTest/Automation/README.md`, `docs/reference/diagnostics.md`,
  `docs/development/proof-mode-cost-baseline.md`. Also re-point
  `specs/evidence/proof-mode-cost-baseline/README.md` and
  `specs/evidence/proof-mode-cost-baseline/cost-probe.lean`, which are durable evidence records
  rather than task artifacts. `specs/ROADMAP.md` and `specs/TODO.md` are generated from
  `specs/state.json` and must not be hand-edited.
- [x] Run the full reconciliation pass:
  `bash scripts/check-module-invariants.sh --emit-inventory --check`, then
  `bash scripts/verify-all.sh`, and record every finding as either attributable to this plan's own
  touched files or as a pre-existing baseline finding, with the evidence for each classification.
  *(deviation: altered — `scripts/verify-all.sh` was NOT run. This dispatch is one of several
  `implement`-phase dispatches inside one multi-task `/orchestrate` batch, and its dispatch
  directive defers the complete gate set to the once-per-invocation batch stage at the end of the
  invocation; running it here would queue single-file behind Gate 8's `specs/.gate-lock` mutex and
  stall every sibling dispatch. The scoped discharge actually run is
  `bash .claude/scripts/verify-touched.sh` with no arguments, which derives the touched paths
  itself and runs the narrowed battery. `check-module-invariants.sh --emit-inventory --check` was
  run as written and reports `PASS INV`; the full `check-module-invariants.sh` reports 0 FAIL
  across every check including C1, C5, C12, C13, C16, C32 and C33.)*

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Scope Hypothesis**: 5 distinct forbidden paths appear as 10 `file_scope` entries across 2 open
records; 14 further open records are already written against the target layout and need no edit;
2 of the 12 pre-existing `readme-lint.sh` stale-date findings are clearable here, leaving 10 as
the standing baseline. The forbidden-path figures were re-derived at authoring time with a `jq`
scan over `specs/state.json`; the 14-record and 12-finding figures are carried from the research
report. Confirm all four at implementation time by re-running that `jq` scan and
`bash scripts/readme-lint.sh FormalSystem` before editing, and record the measured numbers rather
than these predictions if they differ — the record set moves as other proof-mode records are
dispatched.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/README.md` - bounded per-module prose inventory sections; `*Last verified*` bumped
- `FormalSystem/Automation/ProofMode/README.md` - bounded per-module prose inventory sections; `*Last verified*` bumped; test-module references re-pointed
- `Tests/BimodalTest/Automation/README.md` - module references re-pointed
- `records/milestones.md` - proof-mode module and test references re-pointed
- `records/proof-mode.md` - proof-mode module and test references re-pointed
- `docs/reference/diagnostics.md` - residual module references re-pointed
- `docs/development/proof-mode-cost-baseline.md` - residual references re-pointed
- `specs/evidence/proof-mode-cost-baseline/README.md` - test-module references re-pointed
- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` - test-module reference re-pointed
- `specs/state.json` - 5 forbidden `file_scope` entries on two open records corrected; this record's own `file_scope` extended
- `README.md` - generated `dir=FormalSystem rows=totals` block confirmed current
- `FormalSystem/Theorems/README.md` - generated block confirmed current
- `FormalSystem/Automation/README.md` - generated block confirmed current

**Verification**:
- `lake build` and `lake test` pass with every pre-existing example unchanged.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`, as it did
  before this plan started.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh` over this phase's declared paths, or
  `bash .claude/scripts/verify-deploy.sh --only-gate 4 --skip-unchanged .` — and the complete gate
  set is explicitly deferred to the orchestration close (the once-per-invocation batch gate
  stage), not independently run here. For a standalone, non-orchestrated run with no orchestration
  close to defer to, this phase instead runs the complete set directly:
  `bash scripts/verify-all.sh` plus `bash .claude/scripts/verify-deploy.sh`.
- `bash scripts/verify-all.sh` findings are each classified as this plan's own or as pre-existing,
  with evidence; a gate whose only failures are pre-existing and outside this plan's file scope is
  a recorded PASS for this phase, never grounds to edit an out-of-scope file to force an absolute
  zero.
- Every `file_scope` entry on every open `proof_mode_*` record names a path that exists on disk or
  that the record itself will create.

**Scoped discharge, measured.** `bash .claude/scripts/verify-touched.sh` derived 138 touched paths
and narrowed to 95 suites: **83 passed, 2 failed (both NEW), 10 skipped**. Both failures are
classified out of this plan's scope, with evidence:

| Suite | Classification | Evidence |
|---|---|---|
| `test-orchestrate-batch-gate.sh` | concurrency flake, not a defect | 65/65 PASS when re-run alone immediately afterwards. The failing cases are the `specs/.gate-lock` mutex ones, and this dispatch ran inside a multi-task batch with live siblings on the same working tree. |
| `test-deploy-baseline-lib.sh` | pre-existing, out of scope | Reproducible in isolation (29 passed, 1 failed), so not a flake — but its one failing case is `verify-deploy.sh`'s warm-gate-cache control inside a `/tmp` fixture, and its subjects are all under `.claude/scripts/` (`lib/deploy-baseline-lib.sh`, `lib/gate-verdict-extract-lib.sh`, `verify-deploy.sh`). This dispatch touched ZERO `.claude/**` and zero `scripts/lib/**` paths; its only `scripts/` touches are `c16-roots-baseline.txt` and `header-attribution-baseline.txt`, which that suite never reads. The dispatch's own deploy-freshness context states this repo's deployed `.claude/` tree is stale relative to the source store for core, filetypes, lean and literature, and the run log shows `rsync: change_dir ".../agent-system/extensions" failed: No such file or directory` — this repository has no local source store. |

Neither failure touches a path this plan modified, so neither is grounds to fail this phase.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no theorem deliverable. It relocates already-proved declarations and
already-working elaborators between modules and renames files; no statement is authored, so there
is no signature to pin in a Challenge module. The rationale is recorded under `## Decisions`
above. Correspondingly, no identifier is named under `- **Goals**:`.

## Testing & Validation

- [ ] `lake build` passes at every phase boundary, not only at the end.
- [ ] `lake test` passes with 35 `example`s and 3 `#guard_msgs` blocks present across the split
  test files, every one byte-identical to its pre-split form.
- [ ] The three `#guard_msgs` negative tests produce byte-identical diagnostic messages, which is
  the mechanical evidence that no tactic changed behaviour.
- [ ] `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- [ ] `FormalSystem.lean` matches `lake exe mk_all --lib FormalSystem` byte-for-byte (C33,
  enforced).
- [ ] `bash scripts/typst-sync-check.sh --counts-only` is clean after every `.lean`-touching
  commit.
- [ ] `bash scripts/check-header-attribution.sh` names no unreviewed candidate on any path this
  plan touched.
- [ ] C16 reports no finding attributable to a ProofMode test root.
- [ ] `bash scripts/readme-lint.sh FormalSystem` shows at most the 10 pre-existing stale-date
  findings outside this plan's files, down from 12.
- [ ] No module name outside the family scheme survives under `FormalSystem/Theorems/ProofMode/`
  or `FormalSystem/Automation/ProofMode/`, except the named infrastructure modules (`Meta.lean`,
  `Carrying.lean`, `Rewriting.lean`, `RuleRegistry.lean`, `Simplification.lean`) and the TM⁺ base
  `PlusRules.lean`.
- [ ] Every link in the guide index and the 9 family pages resolves to a path that exists.

## Artifacts & Outputs

- `specs/960_proof_mode_split_shared_test_and_guide_files/plans/01_operator-family-layout.md`
  (this plan)
- Family-named rule modules under `FormalSystem/Theorems/ProofMode/`: `Boolean.lean`,
  `Modal.lean`, `Temporal.lean`, `TemporalBoolean.lean`, `TemporalZTime.lean`,
  `ModalBoolean.lean`, `ModalTemporalBoolean.lean`, and the `Plus` mirrors `PlusModal.lean`,
  `PlusTemporal.lean`, `PlusTemporalBoolean.lean`, `PlusTemporalZTime.lean`, with
  `PlusRules.lean` as the unsplit TM⁺ base and `Congruence/` retained
- Family-named elaborator modules under `FormalSystem/Automation/ProofMode/`: `Boolean.lean`,
  `Modal.lean`, `ModalBoolean.lean`, `Temporal.lean`, `TemporalBoolean.lean`,
  `TemporalZTime.lean`, plus the retained infrastructure modules
- Per-family test files under `Tests/BimodalTest/Automation/ProofMode/`, with
  `Tests/BimodalTest/Automation/ProofModeTest.lean` as the import-only aggregator
- Guide pages under `docs/user-guide/proof-mode/` with
  `docs/user-guide/derivation-proof-mode.md` as index and foundations
- Updated `scripts/c16-roots-baseline.txt`, `scripts/header-attribution-baseline.txt`,
  `FormalSystem.lean`, `typst/generated/status.typ` and the generated inventory blocks
- Corrected `file_scope` on every open `proof_mode_*` record in `specs/state.json`
- `specs/960_proof_mode_split_shared_test_and_guide_files/summaries/01_operator-family-layout-summary.md`
  at completion, listing every rule classification decision as the task description requires

## Rollback/Contingency

Each phase is one commit whose whole content is a relocation, so reverting a single phase with
`git revert <sha>` restores a buildable tree without touching the others — the preferred
contingency, and the reason the phases are strictly sequential rather than interleaved.

If a phase must be abandoned mid-way with uncommitted work in the tree, take a durable,
non-reverting checkpoint first (`bash .claude/scripts/git-snapshot.sh --no-revert`) so nothing is
lost, then decide. Only a genuine rollback — discarding the uncommitted relocation to return to
the last green phase boundary — uses the snapshot-then-rollback recipe in
`context/contracts/recovery.md`'s rollback rung, whose invocation shape (including its
out-of-scope override flag) is stated there; never a bare precautionary snapshot in its default
reverting mode.

Two surfaces must be reconciled on any revert, because neither follows the Lean files
automatically: `FormalSystem.lean` is regenerated with `lake exe mk_all --lib FormalSystem`, and
`typst/generated/status.typ` with `bash scripts/typst-sync-check.sh --fix`. A revert that omits
either leaves C33 or the pre-commit hook red on a tree that is otherwise correct.

Because no statement, proof or tactic body changes anywhere in this plan, a full rollback
restores a tree mathematically identical to the starting one; nothing is at risk but the layout
itself.
