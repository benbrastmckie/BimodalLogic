# Implementation Plan: Task #960

- **Task**: 960 - Proof mode: establish the operator-family layout
- **Status**: [IMPLEMENTING]
- **Effort**: 17 hours (10 landed across phases 1, 3, 4, 5, 6 and the TM⁺ half of phase 2; 7
  remaining across phases 2, 7 and 8)
- **Dependencies**: the purity-criterion and import-direction design ruling (task 1004,
  `[COMPLETED]`), whose record amendment is landed in `records/proof-mode-architecture.md`
- **Research Inputs**:
  - specs/960_proof_mode_split_shared_test_and_guide_files/reports/01_operator-family-layout.md
  - specs/960_proof_mode_split_shared_test_and_guide_files/reports/02_spawn-analysis.md
  - specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md
  - specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/summaries/02_purity-criterion-import-direction-summary.md
- **Artifacts**: plans/02_operator-family-layout.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

Move every proof-mode rule, tactic, test and guide page into modules named by the operator
families their statements name. Five of the six original phases landed: the rule modules, tactic
modules, acceptance tests, guide pages and the bookkeeping sweep are all in the family layout,
and `lake build` / `lake test` are green there. What remains is the half of phase 2 that blocked
on an import cycle between `ProofMode/Temporal.lean` and `ProofMode/TemporalBoolean.lean`: that
cycle is now dissolved by an accepted design ruling, which is amended into
`records/proof-mode-architecture.md` and re-scopes the remaining work from "flatten three files"
into a layer move (23 closed theorem schemata leave the proof-mode tree), a flattening, and a
reconciliation pass. Done when `lake build` and `lake test` pass with every existing example
unchanged, no module name outside the family scheme survives under either ProofMode directory,
and every open proof-mode record's `file_scope` names paths that exist or that the record will
create.

### Research Integration

Three inputs land in this revision beyond the original research report.

**The blocker analysis** (`reports/02_spawn-analysis.md`) established that the two cycles are
architectural rather than mechanical and that neither candidate resolution surfaced at
implementation time may be adopted. It is fully superseded by the design that followed; its
durable contribution is the enumeration of both cycles, which the revised phases must keep
closed.

**The accepted design ruling** (the purity-criterion report and acceptance package listed under
**Research Inputs**) supplies the criterion and the per-declaration classification this revision
is built on:

- **Purity is conclusion-keyed.** A contextual rule's family index is the set of operator
  families named by the formula it *derives*; foreign connectives in its premises do not enter
  the index. The landed precedent is `ProofMode/Modal.lean:37`'s `diamondConsequence`, which
  takes a boxed implication as a premise inside a pure Modal module.
- **A closed theorem schema is not proof-mode content at all.** A declaration stated `⊢[fc] A` —
  one object-language formula over the empty context — is a theorem of the calculus and is filed
  in the derived-theorem layer *below* `FormalSystem/Theorems/ProofMode/`, by the families its own
  statement names. A proof-mode module holds contextual rules and reaches *down* for the schemata
  they apply, never sideways to an interaction module.
- **Acyclicity therefore holds by construction**, not by inspection: every surviving intra-tree
  edge runs from a larger family index to a smaller one, and family-index inclusion is a partial
  order. Both named cycles break at the same arrow, because `futureBindRule`, `pastBindRule`,
  `untilIntroRule`, `sinceIntroRule` and `gWeaken` all go below.
- **`gWeaken` is misfiled, and the original plan named the wrong destination.** It is a closed
  schema, so neither `ProofMode/Temporal.lean` (its site) nor `ProofMode/TemporalBoolean.lean`
  (the original phase 2 instruction) is right; it belongs in
  `FormalSystem/Theorems/TemporalDerived.lean`, whose line 331 already holds `gImpliesGId`,
  statement-identical to `gWeaken a a`.
- **Scope boundary.** The TM⁺ derived-theorem layer is explicitly *not* built here. The Plus
  mirror schemata stay in their Plus `ProofMode` modules, which is sound because an
  `.ofTMSubst`-transferred schema depends only on its TM source — now below the tree — and so adds
  no intra-tree edge wherever it sits.

**The record amendment is landed, so the ruling binds rather than merely advising.** Confirmed on
disk at revision time: `records/proof-mode-architecture.md` lines 139-161 carry the three
replacement paragraphs (the conclusion-keyed principle, the schema/rule layer test, and the
acyclicity-by-construction consequence), and the single-sentence form the blocker was argued
against is absent from the file. The `TemporalBoolean` Interactions row is byte-unchanged, so no
phase below needs to amend it.

**Re-measured at revision time** rather than carried from either report:

- `ProofMode/Temporal.lean:7` still imports `ProofMode.TemporalBoolean` — the one edge phase 2
  deletes.
- `private` declarations across the three `TemporalComposition/` modules: **14** exactly
  (`TemporalBoolean.lean` 10, `Temporal.lean` 2, `TemporalZTime.lean` 2), confirming the design's
  figure over the blocker analysis's 9.
- The 23 relocations **decompose 17 + 6**, a split neither report states: 17 closed schemata sit
  inside the three `TemporalComposition/` modules, and 6 more (`futureCollapse`, `pastCollapse`,
  `futureConjunction`, `pastConjunction`, `futureBindRule`, `pastBindRule`) sit in the already-flat
  `ProofMode/TemporalBoolean.lean`. Derived by inventorying both sites; it is what makes the
  "import flip" and the "layer move" one phase rather than two.
- **Destination counts, corrected.** `TemporalDerived.lean` gains **16** declarations (10 from
  `TemporalComposition/`, 6 from the flat `TemporalBoolean.lean`), not the design report's "~13";
  `DeductionTheorem.lean` gains 2, `Propositional/Core.lean` 1, `DiscreteUnfolding.lean` 4.

**Three findings this revision adds to the design.**

1. **The `TemporalDerived.lean` destination needs no new imports, and cannot cycle.** It already
   reaches `Propositional/Core` through `Propositional/Connectives` and `DeductionTheorem` through
   `ConnectDerived`, which is the import set the design's probes compiled the incoming schemata
   against; and no file in the derived-theorem layer imports `TemporalDerived` except
   `DiscreteUnfolding` and `LinearityDerived`, which sit above it. Measured by reading the import
   lines of all six candidate modules.
2. **The one edge the design flagged as a worry without resolving is acyclic.**
   `PlusTemporal.lean` must import `ProofMode/ModalTemporalBoolean.lean` to reach
   `futureIteration`/`pastIteration`, which the design deliberately leaves misfiled there. That
   edge is safe: `ModalTemporalBoolean.lean`'s only intra-tree import is `PlusRules.lean`, and
   `PlusRules.lean` imports nothing from `ProofMode/`. So the deferral of the TM⁺ schema layer
   costs an ugly edge, not a cycle.
3. **One import must NOT be carried over by the flattening.**
   `TemporalComposition/Temporal.lean` imports `ProofMode.Congruence`, and
   `Congruence/Temporal.lean` imports `ProofMode.PlusTemporalZTime`, which reaches
   `PlusTemporal.lean` and so `Temporal.lean`. Carrying that import onto the flattened
   `Temporal.lean` would itself be a cycle. It is not needed: the `reflect_time_*` rewrite lemmas
   the reflection declarations use are in `FormalSystem/Syntax/Formula.lean` (lines 666, 717) and
   `FormalSystem/PlusLanguage/Formula.lean` (lines 236, 270), both below the tree. The module's
   other three `ProofMode` imports (`Boolean`, `PlusTemporalZTime`, `ModalTemporalBoolean`) are
   likewise not needed by its TM half.

### Prior Decision Obligation — Discharged

The recorded operator ruling (`.decisions.json`) obliges that phase 2 not be implemented "until
the dedicated layout-ruling research task has produced an accepted design; the five landed phases
stand". Checked against this phase's own artifacts rather than assumed: the design task is
`[COMPLETED]`, its design report and acceptance package exist at the paths named under **Research
Inputs**, and its one deliverable edit is live in `records/proof-mode-architecture.md` (verified
on disk, above). Both operator-rejected candidates stay rejected and neither is re-adopted: the
layer test removes the schemata from the tree rather than relocating them within it, and the
`TemporalBoolean` Interactions row is left standing. The obligation is discharged, so this
revision proceeds without a new `user_decision`.

The same condition is the lift condition named in this record's `hold_reason`. Lifting the hold
is a state operation for postflight, not for this plan; it is noted here only so the next
dispatch does not read the stale reason as still binding.

### Prior Plan Reference

The prior plan is `plans/01_operator-family-layout.md`. Phases 1, 3, 4, 5 and 6 are carried
forward with their content and their `[COMPLETED]` markers unchanged, including every inline
deviation annotation recorded at implementation time. Phase 2 is rewritten against the accepted
design; its `BLOCKER` record is retired because the ruling it asked for exists. Phases 7 and 8
are new, and exist because the ruling makes the remaining work larger than one phase: the layer
move and the flattening are separately buildable, and the enlarged footprint re-opens bookkeeping
that phase 6 closed against the smaller one.

### Roadmap Alignment

No `roadmap_path` was supplied with this dispatch and no roadmap flag was set; `specs/ROADMAP.md`
was not consulted and is not touched by this plan. The task description names milestone M0 of
`records/proof-mode.md`, stream "layout", and states that every other proof-mode record files its
work into the layout this one produces.

## Goals & Non-Goals

**Goals**:

- Every proof-mode rule module in `FormalSystem/Theorems/ProofMode/` is named for the operator
  families its statements name, and holds contextual rules only — every closed theorem schema it
  used to hold sits in the derived-theorem layer below it.
- `ProofMode/Temporal.lean` has out-degree zero into the proof-mode tree apart from
  `Boolean.lean`, so it lies on no cycle; `ProofMode/TemporalBoolean.lean` imports it, in the one
  permitted direction.
- `FormalSystem/Theorems/ProofMode/TemporalComposition/` does not exist, and its contextual rules
  sit in the six flat family modules with the TM/TM⁺ split the family scheme requires.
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

- No new rule, tactic, test or theorem. This plan adds no mathematical content. Three declarations
  do become public (`futureMp`, `pastMp`, `apply3`) and eleven lose `private` on their way into the
  theorem library, but every statement they carry exists in the tree today.
- **No statement changes anywhere.** Proof *bodies* change in exactly six places, all measured:
  the four `leadsTo*Rule` schemata, whose proofs currently route through contextual rules that
  will sit above them once they move below, and the two TM⁺ `untilIntro`/`sinceIntro`
  declarations, rewritten through `transferBinary` instead of `TemporalSchema.apply2`. This
  narrows the original plan's blanket "no proof body changes": a relocated schema cannot keep
  routing through a rule that is now above it, and that is a consequence of the ruling rather
  than a choice available at implementation time.
- No `Stability` family and no `StabilityModal` module (the architecture record removed both);
  rules for `⊡` and `⟐` stay in the Modal modules.
- No `ModalTemporal` or `PlusModalTemporal` module.
- **No TM⁺ derived-theorem layer.** `FormalSystem/Theorems/PlusTemporalDerived.lean` is not
  created, and `futureIteration`/`pastIteration` are not relocated out of
  `ProofMode/ModalTemporalBoolean.lean`. The design rules this out of scope explicitly, and the
  edge it costs is measured acyclic.
- **No relocation of the closed schemata that the design's classification does not cover.**
  `ProofMode/TemporalZTime.lean`'s own `nextK`, `prevK`, `generalizedNextK`, `generalizedPrevK`,
  `forwardInvariantRule`, `pastInvariantRule`, `prevNext` and its four private helpers are closed
  schemata that the amended record's layer test would eventually send below, but they are not
  among the design's 23 and no phase here touches them. Filing the residue is a follow-up.
- No purity gate. That is a separate open record's work.
- No split of `PlusRules.lean` beyond receiving the family-neutral schema infrastructure
  (`TemporalSchema.atom`, `assign4`, `apply2`, `apply3`); the task description carves it out as
  the TM⁺ base and it stays that.
- No merge of `TemporalBooleanProgressTest.lean` into `TemporalBooleanTest.lean`, and no removal
  of the topical `CarryingTest.lean`.
- No clearing of the pre-existing `readme-lint.sh` stale-date findings outside this plan's own
  files.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **The rearranged tree has never been built as a whole.** Every component dependency was compiled in isolation by the design's four probes; no `lake build` of the new layout exists. | H | H | This is the one thing the design does not come with evidence for, and it is stated rather than papered over. Phase 2 and phase 7 are separately buildable by construction — phase 2 leaves `TemporalComposition/` in place and only moves schemata below, phase 7 moves contextual rules between modules whose edges are already fixed — so a red build is attributable to one of the two, not to both. Each phase runs the guarded `lake build` before committing. |
| A relocated schema needs a declaration that is still above it | H | M | The four known cases are the `leadsTo*Rule` proofs, and the design measured their rewrite (probe 2, zero diagnostics). For any further case found at implementation time, the admissible fixes are to inline the needed step from the layer below, or to move the needed declaration below too if it is itself a closed schema. Re-filing a schema back into the proof-mode tree is NOT admissible: it reinstates the cycle. If neither fix applies, mark the phase `[BLOCKED]` with the declaration named. |
| Carrying `TemporalComposition/Temporal.lean`'s `Congruence` import onto the flattened `Temporal.lean` reinstates a cycle through `PlusTemporalZTime` | H | M | Measured and called out in Research Integration finding 3: none of that module's four `ProofMode` imports is needed by its TM half. Phase 7 adds imports only as elaboration demands them, starting from none, and never by copying the source module's import block. |
| `typst/generated/status.typ` drift blocks the commit of the phase that caused it | H | H | `.githooks/pre-commit` fires on any staged `.lean` path. Phases 2 and 7 run `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ` before committing, and declare that file in their own `Files to modify`. Never deferred. |
| `TemporalDerived.lean` grows from 843 lines to roughly 1000 | L | H | Accepted: every incoming declaration is a closed temporal schema whose siblings are already there, and `gWeaken` generalises a theorem on line 331. Splitting that file by polarity or operator is a later, independent decision this plan does not prejudge. |
| Dropping `private` from eleven schemata widens the public theorem-library surface | M | H | Intended, not conceded: every sibling in the theorem library is public, so this corrects their status rather than surrendering encapsulation. The three genuinely new public proof-mode surfaces are `futureMp`, `pastMp` and `apply3`, and the first two were decided for the public form in the acceptance package on recorded grounds — do not re-open them. |
| C33 fails on a hand-edited library root | H | M | `FormalSystem.lean` is compared byte-for-byte against `lake exe mk_all --lib FormalSystem` and is enforced (`ENFORCE_C33=1`). Every phase that adds or removes a `FormalSystem/**` file regenerates it with that command in the same commit, never by hand. |
| Generated inventory descriptions are silently lost on rename or deletion | M | H | The generated block keys its description column on the file name. Each phase that renames or deletes a module re-supplies the affected descriptions by hand immediately after `--emit-inventory`, then confirms with `--emit-inventory --check`. |
| `readme-lint.sh FormalSystem` is already RED before any edit | M | H | The standing baseline after phase 6 is nine new stale dates, every one on a path outside this plan's file scope. Phase 8's criterion is a delta against that baseline, never an absolute pass. |
| A rename sweep's near-equal `+`/`-` diff signature hides real edits | M | M | Declaration moves are propagation and earn no new `Authors:` entry under `docs/development/LEAN_STYLE_GUIDE.md` §4. The exceptions that do alter substance — the six proof-body rewrites, and the four `Theorems/` destination modules that gain declarations — are judged per file, not per sweep. |
| The `header-attribution-baseline.txt` waiver row on the deleted `TemporalComposition/TemporalZTime.lean` path goes stale | M | H | The gate's author scan is rename-aware (`git log … --name-status -M`), so the waived candidate follows the content. Phase 7 re-points the row in the same commit that deletes the path, and phase 8 confirms `unreviewed candidate pairs: 0`. |
| Territory collision with a sibling dispatch on `specs/state.json` | M | M | Phase 8's `file_scope` edits append via the sanctioned helper or `+=` and never a wholesale `.file_scope = [...]` assignment; a foreign concurrent edit is treated as a sibling's in-flight work, re-read, and merged rather than overwritten. |

## Decisions

- **The amended architecture record governs, and it governs the task description too.** The
  description's phase-2 instruction to move `gWeaken` into `TemporalBoolean.lean` is superseded by
  the record's layer test, which sends it out of the proof-mode tree entirely. Likewise no
  `Stability` family, no `StabilityModal` module, and no `ModalTemporal` module despite the
  description listing one.
- **Purity is conclusion-keyed, and a closed schema is not proof-mode content.** This is the
  criterion in force, quoted in Research Integration from the record. The earlier reading that
  filed every closed implication schema as interaction content is what produced the import cycle,
  and it is not the criterion this plan executes against.
- **The layer move and the flattening are separate phases.** They were one phase while the
  flattening was the whole job. The layer move is independently buildable and leaves
  `TemporalComposition/` in place, which makes a red build attributable; collapsing them back into
  one phase would forfeit that, and the enlarged footprint is the reason the ruling exists.
- **`futureMp` and `pastMp` land as public rules in `Temporal.lean` rather than inlined at their
  four call sites.** Decided in the design's acceptance package on three recorded grounds (they are
  the contextual form of `gDistribution`, inlining duplicates one `ctxMp` stack four times, and
  the edge they create is required anyway by `futureKeep`/`pastKeep`). Recorded here so this phase
  does not re-open it.
- **The TM⁺ mirrors are written through `transferBinary`, not `TemporalSchema.apply2`.** The
  idiom `PlusTemporal.lean` already uses transfers a TM *contextual* rule, so the TM⁺ side never
  reaches for a TM closed schema, which is what created the cross-namespace `private` pressure in
  the first place. Measured: the design's third probe compiled both declarations this way with
  zero diagnostics.
- **`TemporalComposition/` is flattened; `Congruence/` is kept.** The architecture record names
  `Congruence/Modal.lean` explicitly and mentions `TemporalComposition` zero times.
- **TM⁺ gets `Plus`-prefixed sibling files, not shared two-namespace files**, per the task
  description's "the TM⁺ copies likewise with their `Plus` prefix".
- **This plan has zero Lean goals.** It relocates already-proved declarations and already-working
  elaborators; no theorem is stated, so there is no signature to pin in a Challenge module. The
  six proof-body rewrites re-derive existing statements by a shorter route and introduce no new
  obligation. The zero-goal marker is declared explicitly under `## Lean Challenge Statements`.
- **No sorry, no axiom and no placeholder is in prospect.** The zero-debt gate is not at risk from
  any step in this plan, and a cycle is never to be broken by weakening a proof.
- **The generated inventory blocks are regenerated in each relocating phase, not deferred.** The
  INV check is not commit-blocking, so deferral would be permitted; regenerating per phase is
  chosen anyway because the lost-description repair is cheapest while the author still knows which
  module each description belonged to.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |
| 5 | 6 | 5 |
| 6 | 2 | 1, and the accepted design ruling |
| 7 | 7 | 2 |
| 8 | 8 | 2, 7 |

Phase numbering is preserved from the prior plan so that the landed commits stay traceable to
their phase, which is why the remaining work is numbered 2, 7, 8 rather than renumbered 7, 8, 9.
The landed order was 1, 3, 4, 5, 6 — phase 2's TM⁺ half landed inside wave 1's window and its
flattening half blocked — so the `Depends on: 2` fields recorded on the completed phases 3 through
6 state their authoring-time intent, not the order in which they actually ran. They are preserved
unchanged.

No two remaining phases can run in parallel: phase 7 moves declarations whose destination imports
phase 2 establishes, and phase 8 reconciles surfaces both of them invalidate.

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

### Phase 2: Closed schemata below the proof-mode tree, and the import flip [COMPLETED]

**Goal**: Every one of the 23 TM closed theorem schemata the amended architecture record places in
the derived-theorem layer sits below `FormalSystem/Theorems/ProofMode/`, and
`ProofMode/Temporal.lean` no longer imports `ProofMode/TemporalBoolean.lean`. The
`TemporalComposition/` directory survives this phase unchanged in shape — only its schemata leave
— so the phase is independently buildable and a red gate is attributable to it alone.

The TM⁺ half of the original phase 2 (the `PlusTemporal.lean` split, the `PlusDiscrete.lean`
merge, and every import re-point) landed and is green; those task lines are retained below with
their recorded deviations and are not re-run.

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
- [x] Update the import lines of every enumerated importer of the deleted `PlusDiscrete.lean`:
  `ProofMode.lean` (aggregator), `Congruence/Temporal.lean`, and in
  `FormalSystem/Automation/ProofMode/`: `Temporal.lean`, `Discrete.lean`. *(deviation: altered —
  `Carrying.lean` needed no edit; `TemporalComposition/Temporal.lean` did, because it imported
  the deleted `PlusDiscrete.lean`. `Automation/ProofMode/Temporal.lean` gained
  `PlusTemporalBoolean` for `progressTrans`/`pastProgressTrans`.)*
- [x] **Re-confirm the 23 before moving anything.** Inventory both sites with
  `grep -nE '^(private )?(def|theorem|abbrev) ' ` over the three `TemporalComposition/` modules
  and `ProofMode/TemporalBoolean.lean`, and classify each by statement shape: a declaration whose
  statement is `⊢[fc] A` over the empty context is a closed schema and moves; a declaration of
  the form `Γ ⊢[fc] … → Γ ⊢[fc] …` is a contextual rule and stays for phase 7. Record the
  measured count against the predicted 17 + 6 and proceed on the measurement, not the prediction.
- [x] Move the 6 closed schemata out of `ProofMode/TemporalBoolean.lean` into
  `FormalSystem/Theorems/TemporalDerived.lean`, statements byte-identical: `futureCollapse`,
  `pastCollapse`, `futureConjunction`, `pastConjunction`, `futureBindRule`, `pastBindRule`. That
  module's sole import is already `TemporalDerived`, so the live build already demonstrates they
  elaborate there.
- [x] Move the 10 `TemporalComposition/`-sited schemata whose destination is
  `FormalSystem/Theorems/TemporalDerived.lean`: `reflectThm`, `gWeaken`, `untilIntroRule`,
  `sinceIntroRule` (from `TemporalComposition/Temporal.lean`); `leadsToConsequenceRule`,
  `leadsToTransRule`, `pastLeadsToConsequenceRule`, `pastLeadsToTransRule` (from
  `TemporalComposition/TemporalBoolean.lean`); `nextOfAllFutureRule`, `prevOfAllPastRule` (from
  `TemporalComposition/TemporalZTime.lean`). `gWeaken` lands beside `gImpliesGId` at line 331,
  which is `gWeaken a a`.
- [x] Move `closed2` and `closed3` into `FormalSystem/Theorems/DeductionTheorem.lean`, beside
  `deductionTheorem`; move `casesRule` into `FormalSystem/Theorems/Propositional/Core.lean`, whose
  content it matches (it names only `→` and `∨`).
- [x] Move `untilContractRule`, `sinceContractRule`, `untilExpandRule` and `sinceExpandRule` into
  `FormalSystem/Theorems/DiscreteUnfolding.lean`, whose `unfoldBackward`/`unfoldForward` they
  already `.lift` from.
- [x] Drop `private` from the eleven schemata that become public theorem-library declarations:
  `untilIntroRule`, `sinceIntroRule`, `closed2`, `closed3`, `casesRule`,
  `leadsToConsequenceRule`, `leadsToTransRule`, `pastLeadsToConsequenceRule`,
  `pastLeadsToTransRule`, `nextOfAllFutureRule`, `prevOfAllPastRule`. Every sibling in each
  destination module is public; this is a correction of their status, not a cost of the move.
- [x] Rewrite the four `leadsTo*Rule` proof bodies, whose statements do not change. They
  currently route through the contextual `futureConsequence`/`futureBind`, which will sit above
  them; inline those to their one-line `ctxMp` stacks over `fMono`/`futureBindRule`. The design's
  second probe compiled all four this way with zero diagnostics. *(deviation: altered — only
  `leadsToConsequenceRule` and `leadsToTransRule` needed a rewrite; the two `past*` mirrors route
  through `reflectThm` of the future schema and never through a contextual rule, so their bodies
  are byte-unchanged. Measured, not assumed: a signature/body differ over `git show HEAD:` copies
  of all 23 relocations reports 0 signature changes, 2 genuine proof-term rewrites, and 5
  qualification-only re-spellings — `casesRule` (`Propositional.orElim` becomes unqualified,
  `closed2`/`deductionTheorem` become `FormalSystem.Metalogic.Core`-qualified) and the four
  contract/expand schemata (`DiscreteUnfolding.unfold*` becomes unqualified, `reflectThm` becomes
  `TemporalDerived.reflectThm`).)*
- [x] Add NO new import to `TemporalDerived.lean`, `DeductionTheorem.lean`,
  `Propositional/Core.lean` or `DiscreteUnfolding.lean` unless elaboration demands one.
  `TemporalDerived.lean` already reaches `Propositional/Core` through `Propositional/Connectives`
  and `DeductionTheorem` through `ConnectDerived`, which is the import set the incoming schemata
  were compiled against; an added import here is the one place this phase could create a cycle in
  the layer below, so each one must be justified by a named missing declaration.
- [x] Delete `import FormalSystem.Theorems.ProofMode.TemporalBoolean` from
  `ProofMode/Temporal.lean:7` and add only what its content now needs from the layer below (the
  design's DAG names `ProofMode.Boolean`, `TemporalDerived`, `DeductionTheorem`,
  `GeneralizedNecessitation`). Do NOT add the reverse `TemporalBoolean → Temporal` edge in this
  phase: its consumers (`futureKeep`, `pastKeep`, `futureMp`, `pastMp`) arrive in phase 7, and an
  unused import is a lint finding.
- [x] Re-point the three `TemporalComposition/` modules at the relocated names, qualified where
  their existing `open` lines do not already reach them (`TemporalComposition/Temporal.lean`
  already opens `FormalSystem.Theorems.TemporalDerived`).
- [x] `lake exe mk_all --lib FormalSystem`; then
  `bash scripts/check-module-invariants.sh --emit-inventory` with descriptions re-supplied by
  hand.
- [x] `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`
  before committing.

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: the relocations change the public surface of four `Theorems/` modules and
delete an import edge inside the proof-mode tree, so the blind spot is a downstream module that
named a now-moved declaration. `bash .claude/scripts/verify-touched.sh` over this phase's declared
paths plus a guarded `lake build` of `FormalSystem.Theorems.ProofMode` and
`FormalSystem.Automation.ProofMode` covers every importer of the four destination modules and of
the two modules whose schemata leave. A `full` tier would add nothing a build does not already
catch, since no test file and no guide page is touched.

**Scope Hypothesis**: 23 declarations leave the proof-mode tree, distributed 16 to
`TemporalDerived.lean`, 2 to `DeductionTheorem.lean`, 1 to `Propositional/Core.lean` and 4 to
`DiscreteUnfolding.lean`; 11 of the 23 lose `private`; exactly 4 proof bodies are rewritten and 0
statements change; `TemporalDerived.lean` grows from 843 lines to roughly 1000. The 23 and the
14-private figures were re-derived at revision time by inventorying all four source modules; the
16/2/1/4 split is this plan's own arithmetic over the design's per-declaration table. Confirm at
implementation time by re-running the inventory greps before editing and by checking that every
declaration removed from a source module appears exactly once in a destination module.

**Files to modify**:
- `FormalSystem/Theorems/TemporalDerived.lean` - gains 16 closed temporal schemata, `gWeaken` beside `gImpliesGId`
- `FormalSystem/Theorems/DeductionTheorem.lean` - gains the two closure combinators closed2 and closed3
- `FormalSystem/Theorems/Propositional/Core.lean` - gains `casesRule`
- `FormalSystem/Theorems/DiscreteUnfolding.lean` - gains the four one-step contract/expand schemata
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - `TemporalBoolean` import deleted; derived-layer imports added as elaboration demands
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` - its 6 closed schemata removed; contextual rules only
- `FormalSystem/Theorems/ProofMode/TemporalComposition/Temporal.lean` - 4 schemata removed, references re-pointed
- `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalBoolean.lean` - 7 schemata removed, 4 proof bodies rewritten, references re-pointed
- `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalZTime.lean` - 6 schemata removed, references re-pointed
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated by `typst-sync-check.sh --fix` (commit-blocking)
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem/Theorems/README.md` - generated rows for the four destination modules
- `FormalSystem/Theorems/ProofMode/README.md` - generated block, descriptions re-supplied
- `Tests/BimodalTest/Automation/ProofMode/TemporalBooleanTest.lean` - *(measured addition to this
  list: line 45's fully-qualified `FormalSystem.Theorems.ProofMode.futureCollapse` re-pointed to
  `FormalSystem.Theorems.TemporalDerived.futureCollapse`; the example itself is unchanged)*
- `FormalSystem/Theorems/ProofMode/TemporalComposition/README.md`, `FormalSystem/Theorems/Propositional/README.md` -
  *(measured additions: both are generated inventory blocks that `--emit-inventory` re-wrote for
  line-count drift)*

**Verification**:
- `lake build` passes, and `lake test` passes with every pre-existing example unchanged.
- `grep -n 'import FormalSystem.Theorems.ProofMode.TemporalBoolean' FormalSystem/Theorems/ProofMode/Temporal.lean`
  returns nothing.
- Each of the 23 relocated names resolves from its new module and from no other: for each,
  `grep -rn '^\(private \)\?\(def\|theorem\|abbrev\) <name>' --include='*.lean' FormalSystem/`
  returns exactly one hit, under `FormalSystem/Theorems/` and not under
  `FormalSystem/Theorems/ProofMode/`.
- No statement changed: for each relocated declaration, its signature in the destination is
  byte-identical to its signature in the source, checked against the pre-edit `git show HEAD:` copy.
- Exactly four proof bodies differ from their pre-edit form (`leadsToConsequenceRule`,
  `leadsToTransRule`, `pastLeadsToConsequenceRule`, `pastLeadsToTransRule`), and no other
  declaration's body appears in the diff except as whitespace or relocation.
- Zero `sorry`, zero `axiom`, and no vacuous placeholder in the diff.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV` and the
  full `check-module-invariants.sh` reports 0 FAIL, including C33.
- `bash scripts/check-header-attribution.sh` exits 0 and names no unreviewed candidate on any path
  this phase touched; pre-existing findings elsewhere are enumerated and attributed to the
  standing baseline.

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


---

### Phase 7: Flatten TemporalComposition/ into the flat family modules [COMPLETED]

**Goal**: The three `TemporalComposition/` modules' contextual rules sit in the six flat family
modules with the TM/TM⁺ split, the directory and its aggregator are gone, and the proof-mode
tree's import graph matches the design's DAG exactly.

With every closed schema below the tree after phase 2, each of these three modules holds
contextual rules and family-neutral infrastructure only, and each destination's import edge is
already fixed: `TemporalBoolean.lean → Temporal.lean`, `TemporalZTime.lean → Temporal.lean`, and
the three Plus edges that exist in the tree today.

**Tasks**:
- [x] Move the TM half of `TemporalComposition/Temporal.lean` into
  `ProofMode/Temporal.lean`: `reflectContext`, `reflectContext_involution`, `reflectGoal`,
  `untilIntro`, `sinceIntro`, `futureKeep`, `pastKeep`. Carry over **none** of the source
  module's four `ProofMode` imports. In particular do not carry
  `import FormalSystem.Theorems.ProofMode.Congruence`: `Congruence/Temporal.lean` imports
  `PlusTemporalZTime`, which reaches `PlusTemporal.lean` and so `Temporal.lean`, so that import is
  itself a cycle. The `reflect_time_*` rewrite lemmas these declarations use are in
  `FormalSystem/Syntax/Formula.lean`, below the tree.
- [x] Move `futureMp` and `pastMp` from `TemporalComposition/TemporalBoolean.lean` into
  `ProofMode/Temporal.lean` as public rules, per the recorded decision above. Their conclusions
  (`Γ ⊢ B.allFuture`, `Γ ⊢ B.allPast`) name only temporal operators, so they are pure under the
  conclusion-keyed test.
- [x] Move the eight TM contextual leads-to and progress rules from
  `TemporalComposition/TemporalBoolean.lean` into `ProofMode/TemporalBoolean.lean`:
  `leadsToConsequence`, `leadsToTrans`, `progressConsequence`, `progressCases`,
  `pastLeadsToConsequence`, `pastLeadsToTrans`, `pastProgressConsequence`, `pastProgressCases`.
  Add `import FormalSystem.Theorems.ProofMode.Temporal` to that module — the one permitted
  direction, required by `futureKeep`/`pastKeep`/`futureMp`/`pastMp`.
- [x] Move the eight TM contextual rules from `TemporalComposition/TemporalZTime.lean` into
  `ProofMode/TemporalZTime.lean`: `untilContract`, `sinceContract`, `untilExpandCases`,
  `sinceExpandCases`, `nextOfAllFuture`, `prevOfAllPast`, `nextKeep`, `prevKeep`. That module
  already imports `ProofMode.Temporal` and `DiscreteUnfolding`; add `ProofMode.Boolean` only if
  elaboration demands it for `orCases`.
- [x] Move the family-neutral schema infrastructure into `ProofMode/PlusRules.lean`:
  `TemporalSchema.atom`, `TemporalSchema.assign4`, `TemporalSchema.apply2` (from
  `TemporalComposition/Temporal.lean`) and `apply3` (from
  `TemporalComposition/TemporalBoolean.lean`), merging `atom` with the existing
  `PlusRules.schemaAtom` if they coincide rather than declaring a second spelling. `apply3`
  becomes public. *(deviation: altered — the merge was
  performed by making `TemporalSchema.atom` the single declaration and renaming all 21
  `schemaAtom` occurrences in `PlusRules.lean` to it, rather than keeping `schemaAtom` and adding
  an alias; `atom`/`schemaAtom` were confirmed byte-identical bodies first. The three per-module
  `private def atom` copies in `PlusTemporal.lean`/`PlusTemporalBoolean.lean`/`PlusTemporalZTime.lean`
  are NOT deduplicated — out of scope — so the moved TM⁺ rules spell their uses
  `TemporalSchema.atom`/`.assign4`/`.apply2`/`.apply3` qualified instead of opening the namespace,
  which would collide with those private copies.)*
- [x] Move the TM⁺ half of `TemporalComposition/Temporal.lean` into `ProofMode/PlusTemporal.lean`:
  `reflectContext`, `reflectContext_involution`, `reflectGoal`, `untilIntro`, `sinceIntro`,
  `futureKeep`, `pastKeep`. Write `untilIntro` and `sinceIntro` through `PlusTemporal.lean`'s
  existing `transferBinary` over the TM contextual `ProofMode.untilIntro`/`sinceIntro`, **not**
  through `TemporalSchema.apply2` over the TM closed schemata: the statements do not change, and
  the design's third probe compiled both this way with zero diagnostics (the namespace
  `FormalSystem.PlusLanguage.ProofMode` must be open, which its first attempt showed).
- [x] Add `import FormalSystem.Theorems.ProofMode.ModalTemporalBoolean` to
  `ProofMode/PlusTemporal.lean` for the `futureIteration`/`pastIteration` schemata that TM⁺
  `futureKeep`/`pastKeep` consume. Measured acyclic: `ModalTemporalBoolean.lean`'s only intra-tree
  import is `PlusRules.lean`, which imports nothing from `ProofMode/`. Do **not** relocate those
  two schemata; the TM⁺ derived-theorem layer is an explicit non-goal and a follow-up.
- [x] Move the eight TM⁺ contextual leads-to and progress rules from
  `TemporalComposition/TemporalBoolean.lean` into `ProofMode/PlusTemporalBoolean.lean`, and the
  Plus ZTime schemata (`untilContractRule`, `sinceContractRule`, `untilExpandRule`,
  `sinceExpandRule`, all `.ofTMSubst` transfers) plus the eight Plus ZTime contextual rules from
  `TemporalComposition/TemporalZTime.lean` into `ProofMode/PlusTemporalZTime.lean`. The Plus
  schemata stay inside their Plus `ProofMode` module by the design's scope boundary, which is
  sound because an `.ofTMSubst`-transferred schema depends only on its TM source — now below the
  tree — and so adds no intra-tree edge wherever it sits.
- [x] Delete `FormalSystem/Theorems/ProofMode/TemporalComposition/` with its three modules and its
  `README.md`, and delete the `FormalSystem/Theorems/ProofMode/TemporalComposition.lean`
  aggregator.
- [x] Re-point the three non-generated referrers of the deleted aggregator, enumerated at revision
  time: `FormalSystem/Theorems/ProofMode.lean:12`,
  `FormalSystem/Automation/ProofMode/Temporal.lean:15`, and
  `FormalSystem/Automation/ProofMode/Carrying.lean:8`. `FormalSystem.lean:801-804` is regenerated,
  not hand-edited. *(deviation: altered — `ProofMode.lean` and
  `Automation/ProofMode/Temporal.lean` needed the import DELETED, not re-pointed: both already
  import every flat family module the deleted aggregator reached. Only
  `Automation/ProofMode/Carrying.lean` needed a replacement, and it needed two
  (`ProofMode.TemporalZTime` and `ProofMode.PlusTemporalZTime`), since the aggregator was its sole
  route to both the TM and TM⁺ carrying rules.)*
- [x] Re-point the `scripts/header-attribution-baseline.txt` waiver row on
  `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalZTime.lean` (line 80 at revision
  time) to the flattened path that now carries that content, in this same commit. The gate's
  author scan is rename-aware, so the waived candidate follows the content and the row must follow
  with it or the gate goes red on an unreviewed candidate. *(deviation: altered — the row is RETIRED
  rather than re-pointed, with the measurement recorded in place of it. The content split across
  two destinations (`ProofMode/TemporalZTime.lean` for the TM half, `ProofMode/PlusTemporalZTime.lean`
  for the TM⁺ half, which is the half the waived diff's `.ofTMSubst (assign4 …)` lines belong to),
  and both already name Benjamin Brast-McKie on their `Authors:` line, so the candidate pair the
  waiver existed to decline cannot arise at either. Re-pointing would have asserted a waiver for a
  candidate that does not exist; `check-header-attribution.sh` reports
  `unreviewed candidate pairs: 0`.)*
- [x] `lake exe mk_all --lib FormalSystem`; then
  `bash scripts/check-module-invariants.sh --emit-inventory` with descriptions re-supplied by
  hand, including removal of the `TemporalComposition/` row.
- [x] `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`
  before committing.

**Timing**: 3 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: this phase deletes four modules and moves 40-odd declarations between
eight files; the blind spot is a referrer of a deleted module path, and `lake build` plus
`bash .claude/scripts/verify-touched.sh` over the declared paths reaches every one of them
(the three enumerated `.lean` referrers, the regenerated library root, and the two generated
inventory blocks). The guide pages and test files that `full` would add are untouched here and
were already reconciled in phases 4 and 5.

**Scope Hypothesis**: 608 lines across the three `TemporalComposition/` modules (169 + 229 + 210,
re-measured at revision time) distribute into six flat destinations plus `PlusRules.lean`, less
the 23 schema lines phase 2 already removed; the TM halves contribute 7 + 10 + 8 declarations and
the TM⁺ halves 7 + 8 + 12, with 4 infrastructure declarations landing in `PlusRules.lean`. Exactly
one new import edge is created inside the proof-mode tree
(`TemporalBoolean.lean → Temporal.lean`) and one outside the design's DAG
(`PlusTemporal.lean → ModalTemporalBoolean.lean`, measured acyclic). Confirm at implementation
time by `wc -l` on the three sources before deletion and by checking that the sum of lines added
to the destinations, less per-file copyright headers and module docstrings, accounts for every
source line.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - gains the TM reflection, Until/Since introduction, temporal-4 and modus-ponens rules
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` - gains the eight TM leads-to and progress rules; imports `ProofMode.Temporal`
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - gains the eight TM adjacent-time contextual rules
- `FormalSystem/Theorems/ProofMode/PlusRules.lean` - gains the family-neutral schema infrastructure: atom, assign4, apply2 and apply3
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` - gains the TM⁺ reflection and introduction rules; `untilIntro`/`sinceIntro` written through `transferBinary`; imports `ModalTemporalBoolean`
- `FormalSystem/Theorems/ProofMode/PlusTemporalBoolean.lean` - gains the eight TM⁺ leads-to and progress rules
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` - gains the Plus ZTime schemata and contextual rules
- `FormalSystem/Theorems/ProofMode/TemporalComposition/Temporal.lean` - deleted
- `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalBoolean.lean` - deleted
- `FormalSystem/Theorems/ProofMode/TemporalComposition/TemporalZTime.lean` - deleted
- `FormalSystem/Theorems/ProofMode/TemporalComposition/README.md` - deleted with its directory
- `FormalSystem/Theorems/ProofMode/TemporalComposition.lean` - deleted aggregator
- `FormalSystem/Theorems/ProofMode.lean` - aggregator imports re-pointed
- `FormalSystem/Automation/ProofMode/Temporal.lean` - import of `TemporalComposition` re-pointed
- `FormalSystem/Automation/ProofMode/Carrying.lean` - import of `TemporalComposition` re-pointed
- `scripts/header-attribution-baseline.txt` - waiver row on the removed path re-pointed
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated by `typst-sync-check.sh --fix` (commit-blocking)
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem/Theorems/README.md` - generated row for `ProofMode.lean`
- `FormalSystem/Theorems/ProofMode/README.md` - generated block; `TemporalComposition/` row removed, descriptions re-supplied
- `FormalSystem/Automation/ProofMode/README.md` - generated block

**Verification**:
- `lake build` passes and `lake test` passes with every pre-existing example unchanged.
- `grep -rn 'TemporalComposition' --include='*.lean' .` returns nothing, and no
  `FormalSystem/Theorems/ProofMode/TemporalComposition` path survives on disk.
- The proof-mode tree's import graph matches the design's DAG: `ProofMode/Temporal.lean` imports
  nothing from `ProofMode/` except `Boolean.lean`; `TemporalBoolean.lean` imports `Temporal.lean`
  and not the reverse; the three Plus edges are unchanged apart from
  `PlusTemporal.lean → ModalTemporalBoolean.lean`. Checked by reading the `^import` lines of all
  eight modules, which is a complete check because Lean imports are declared, not inferred.
- No statement changed: every moved declaration's signature is byte-identical to its pre-move
  form, checked against `git show HEAD:` copies of the three deleted modules.
- Exactly two proof bodies differ from their pre-move form (TM⁺ `untilIntro`, `sinceIntro`), and
  neither references `untilIntroRule` or `sinceIntroRule`.
- Zero `sorry`, zero `axiom`, and no vacuous placeholder in the diff.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV` and the
  full `check-module-invariants.sh` reports 0 FAIL, including C33.
- `bash scripts/check-header-attribution.sh` exits 0 and reports `unreviewed candidate pairs: 0`.

---

### Phase 8: Reconciliation against the enlarged footprint [COMPLETED]

**Goal**: Every path-keyed surface, generated block, README section, prose referrer and open-record
`file_scope` entry that phases 2 and 7 invalidated is reconciled, and the gate set is green
against the standing baseline.

Phase 6 closed this bookkeeping against the smaller footprint the original phase 2 would have
produced; the ruling added four `Theorems/` destination modules and a deleted directory, so the
same surfaces need one more pass. Nothing phase 6 did is undone.

**Tasks**:
- [x] Add one bounded prose inventory section per newly-receiving module where the README does not
  already carry one, and update the sections for `Temporal.lean`, `TemporalBoolean.lean`,
  `TemporalZTime.lean`, `PlusRules.lean` and the three Plus mirrors to name their new rule groups.
  Place every section OUTSIDE the `BEGIN GENERATED` markers and do not register it with
  `<!-- INVENTORY: hand-maintained (dir=…) -->`. Never a declaration-by-declaration table.
- [x] Remove the `TemporalComposition/` prose inventory section from
  `FormalSystem/Theorems/ProofMode/README.md` and state the four `Theorems/` destination modules
  as the derived-theorem homes of the relocated schemata, so a reader of the proof-mode README can
  find a schema that is no longer there.
- [x] Bump the `*Last verified*` stamps on every README this plan's remaining phases touched, and
  re-measure `bash scripts/readme-lint.sh FormalSystem`. The criterion is a delta against the
  nine-finding standing baseline recorded in phase 6, never an absolute pass; any finding on a
  path outside this plan's file scope is attributed to that baseline with its path named. *(deviation: altered — three of the
  five READMEs this plan touched were bumped (`Theorems/README.md`,
  `Theorems/Propositional/README.md`, `Automation/ProofMode/README.md`, plus
  `Theorems/ProofMode/README.md` already bumped). `FormalSystem/README.md` was deliberately NOT
  bumped: its stamp carries a multi-claim prose block asserting `readme-lint.sh exit 0`, which is
  not currently true (the gate exits 1 on the nine baselined findings), so re-dating it would
  re-assert a claim this dispatch cannot verify. Measured: the new-stale-date count held at
  exactly 9, every one outside this plan's file scope
  (`FormalSystem/Metalogic/{Conservativity,Conservativity/Star,Expressiveness,Expressiveness/SeparationZ,SoundnessLemmas,WeakCanonical}/README.md`,
  `FormalSystem/NomicLanguage/README.md`, `FormalSystem/SourceLanguage/README.md`,
  `FormalSystem/Tactic/README.md`), confirming the phase-6 baseline unchanged. The two baseline
  rows the bumps cleared were pruned from `scripts/readme-date-baseline.txt`, as the lint itself
  recommended.)*
- [x] Sweep the non-`specs/` prose referrers of `TemporalComposition` and of the 23 relocated
  declaration names with `grep -rn`, excluding `specs/` and the deliberate historical mention in
  `scripts/header-attribution-baseline.txt`'s waiver comment, and re-point each. Candidate
  surfaces: `records/proof-mode.md`, `records/proof-mode-architecture.md`,
  `docs/reference/diagnostics.md`, `docs/development/proof-mode-cost-baseline.md`,
  `docs/user-guide/proof-mode/temporal.md`, `docs/user-guide/proof-mode/temporal-boolean.md`,
  `docs/user-guide/proof-mode/temporal-ztime.md`. `specs/ROADMAP.md` and `specs/TODO.md` are
  generated from `specs/state.json` and must not be hand-edited.
- [x] Re-audit `file_scope` on every open `proof_mode_*` record with a `jq` scan over
  `specs/state.json` for `TemporalComposition` paths and for the moved declaration names, and
  re-point or drop each. A record that will itself create a named path needs no edit; that is the
  criterion phase 6 established. *(measured: this record was the ONLY open
  record declaring a `TemporalComposition` path, and it held exactly the five the Scope Hypothesis
  predicted; records 987 and 996 also hold such paths but are `completed`, so the criterion does
  not reach them. The audit also surfaced a finding the task list did not predict and phase 6 had
  left open: 23 FURTHER entries on this record named pre-rename source paths that phases 1, 3, 4
  and 5 had already renamed away (`ProofMode/Basic.lean`, `ProofMode/Discrete.lean`,
  `Tests/.../ProofModeTemporalTest.lean`, `docs/user-guide/proof-mode-temporal.md` and so on). All
  23 destinations were verified present on disk AND already present in `file_scope`, so dropping
  the 23 dead names is a lossless re-point rather than a loss of coverage. `file_scope` went
  100 -> 72 entries, and all 72 now name a path that exists. Every other open `proof_mode_*`
  record's nonexistent entries were checked and are all paths that record will itself create,
  which the criterion permits.)*
- [x] Extend this record's own `file_scope` with the four `Theorems/` destination modules
  (`TemporalDerived.lean`, `DeductionTheorem.lean`, `Propositional/Core.lean`,
  `DiscreteUnfolding.lean`). Append via the sanctioned helper or `+=`; never a wholesale
  `.file_scope = [...]` assignment, which would silently discard the 94 entries already there. *(deviation: skipped — already satisfied. All
  four (`TemporalDerived.lean`, `DeductionTheorem.lean`, `Propositional/Core.lean`,
  `DiscreteUnfolding.lean`) were measured already present in this record's `file_scope`, so the
  append is a no-op. One path genuinely absent and touched by this dispatch,
  `scripts/readme-date-baseline.txt`, is routed through `proposed_file_scope` in
  `.return-meta.json` — the sanctioned append-only path — rather than hand-added, since
  `specs/state.json` has a concurrent sibling writer.)*
- [x] Re-check `scripts/c16-roots-baseline.txt` rows 33-34 against the live ProofMode roots and
  hand-edit only those rows if a root moved. Do not run
  `python3 scripts/c16_roots_baseline.py --update`, which rewrites the file wholesale from the
  handed-in logs and can bless a regression. *(measured: no edit needed. Rows 33-34
  are `BimodalTest BimodalTest.Automation.ProofMode.BooleanTest docBlame` and
  `... .TemporalTest docBlame`; both roots exist on disk and this dispatch touched neither.
  `check-module-invariants.sh` reports `PASS C16 env_linter batch over every other lakefile root
  is at or below its pinned ceiling`, so the ceiling holds without a hand edit.
  `--update` was not run.)*
- [x] Run the reconciliation pass: `bash scripts/check-module-invariants.sh --emit-inventory
  --check`, then the full `bash scripts/check-module-invariants.sh`, and record every finding as
  either attributable to this plan's own touched files or as a pre-existing baseline finding, with
  the evidence for each classification.

**Timing**: 1.5 hours

**Depends on**: 2, 7

**Verification Tier**: full

**Tier Justification**: this is the plan's last phase and the only one whose subject matter is the
cross-cutting gate surfaces themselves — generated blocks, path-keyed baselines, prose referrers
and `specs/state.json`. The blind spot of every narrower tier is exactly a check this phase
exists to run, so the complete set is the tier, subject to the orchestration-close deferral below.

**Scope Hypothesis**: the open-record `file_scope` audit touches only records that declare a
`TemporalComposition` path; at revision time this record's own `file_scope` holds five such
entries and no other open record was re-measured, so the count is explicitly unpredicted and the
`jq` scan is the measurement. Four paths are appended to this record's own `file_scope`.
`readme-lint.sh FormalSystem` is expected to hold at nine findings outside this plan's scope.
Confirm all three at implementation time and record the measured numbers rather than these
predictions if they differ — the record set moves as other proof-mode records are dispatched.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/README.md` - `TemporalComposition/` section removed; per-module prose updated; `*Last verified*` bumped
- `FormalSystem/Automation/ProofMode/README.md` - references re-pointed; `*Last verified*` bumped
- `FormalSystem/Theorems/README.md` - generated block confirmed current
- `README.md` - generated `dir=FormalSystem rows=totals` block confirmed current
- `records/proof-mode.md` - module and declaration references re-pointed
- `docs/reference/diagnostics.md` - residual references re-pointed
- `docs/development/proof-mode-cost-baseline.md` - residual references re-pointed
- `docs/user-guide/proof-mode/temporal.md` - schema-location references re-pointed
- `docs/user-guide/proof-mode/temporal-boolean.md` - schema-location references re-pointed
- `docs/user-guide/proof-mode/temporal-ztime.md` - schema-location references re-pointed
- `scripts/c16-roots-baseline.txt` - rows 33-34 re-checked, hand-edited only if a root moved
- `specs/state.json` - open-record `file_scope` entries re-pointed; this record's own `file_scope` extended by append

**Verification**:
- `lake build` and `lake test` pass with every pre-existing example unchanged.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`, and the
  full `check-module-invariants.sh` reports 0 FAIL including C1, C5, C12, C13, C16, C32 and C33.
- `bash scripts/check-header-attribution.sh` exits 0 with `unreviewed candidate pairs: 0`.
- `bash scripts/readme-lint.sh FormalSystem` shows no finding on a path inside this plan's file
  scope; every remaining finding is named with its path and attributed to the standing baseline.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh` over this phase's declared paths — and the complete
  gate set is explicitly deferred to the orchestration close (the once-per-invocation batch gate
  stage), not independently run here. Pass this phase's own paths explicitly rather than using the
  no-argument form: under a multi-task batch the derived set is the union over every sibling task's
  artifacts, which selects an order of magnitude more suites than this phase owns.
- For a standalone, non-orchestrated run with no orchestration close to defer to, this phase
  instead runs the complete set directly: `bash scripts/verify-all.sh` plus
  `bash .claude/scripts/verify-deploy.sh`.
- `bash scripts/verify-all.sh` findings are each classified as this plan's own or as pre-existing,
  with evidence; a gate whose only failures are pre-existing and outside this plan's file scope is
  a recorded PASS for this phase, never grounds to edit an out-of-scope file to force an absolute
  zero.
- Every `file_scope` entry on every open `proof_mode_*` record names a path that exists on disk or
  that the record itself will create.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no theorem deliverable. It relocates already-proved declarations and
already-working elaborators between modules and renames files; no statement is authored, so there
is no signature to pin in a Challenge module. The six proof-body rewrites phases 2 and 7 carry
re-derive existing statements by a shorter route — the route the relocated schema's new position
makes available — and introduce no new proof obligation. The rationale is recorded under
`## Decisions` above. Correspondingly, no identifier is named under `- **Goals**:`.

## Testing & Validation

- [ ] `lake build` passes at every phase boundary, not only at the end.
- [ ] `lake test` passes with 35 `example`s and 3 `#guard_msgs` blocks present across the split
  test files, every one byte-identical to its pre-split form.
- [ ] The three `#guard_msgs` negative tests produce byte-identical diagnostic messages, which is
  the mechanical evidence that no tactic changed behaviour.
- [ ] Every relocated declaration's signature is byte-identical to its pre-move form, checked
  against the pre-edit `git show HEAD:` copy of its source module.
- [ ] Exactly six proof bodies differ from their pre-move form across the whole plan: the four
  `leadsTo*Rule` schemata in phase 2 and TM⁺ `untilIntro`/`sinceIntro` in phase 7.
- [ ] No module under `FormalSystem/Theorems/ProofMode/` declares a closed theorem schema among
  the design's 23, and `ProofMode/Temporal.lean` imports nothing from `ProofMode/` except
  `Boolean.lean`.
- [ ] `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- [ ] `FormalSystem.lean` matches `lake exe mk_all --lib FormalSystem` byte-for-byte (C33,
  enforced).
- [ ] `bash scripts/typst-sync-check.sh --counts-only` is clean after every `.lean`-touching
  commit.
- [ ] `bash scripts/check-header-attribution.sh` exits 0 and names no unreviewed candidate on any
  path this plan touched.
- [ ] C16 reports no finding attributable to a ProofMode test root.
- [ ] `bash scripts/readme-lint.sh FormalSystem` shows no finding on a path inside this plan's
  file scope, against the nine-finding standing baseline.
- [ ] Zero `sorry`, zero `axiom` and no vacuous placeholder anywhere in the plan's diff.
- [ ] No module name outside the family scheme survives under `FormalSystem/Theorems/ProofMode/`
  or `FormalSystem/Automation/ProofMode/`, except the named infrastructure modules (`Meta.lean`,
  `Carrying.lean`, `Rewriting.lean`, `RuleRegistry.lean`, `Simplification.lean`), the retained
  `Congruence/` subtree, and the TM⁺ base `PlusRules.lean`.
- [ ] Every link in the guide index and the family pages resolves to a path that exists.

## Artifacts & Outputs

- `specs/960_proof_mode_split_shared_test_and_guide_files/plans/02_operator-family-layout.md`
  (this plan)
- Family-named rule modules under `FormalSystem/Theorems/ProofMode/` holding contextual rules
  only: `Boolean.lean`, `Modal.lean`, `Temporal.lean`, `TemporalBoolean.lean`,
  `TemporalZTime.lean`, `ModalBoolean.lean`, `ModalTemporalBoolean.lean`, and the `Plus` mirrors
  `PlusModal.lean`, `PlusTemporal.lean`, `PlusTemporalBoolean.lean`, `PlusTemporalZTime.lean`,
  with `PlusRules.lean` as the TM⁺ base and `Congruence/` retained; no `TemporalComposition/`
- The 23 relocated closed theorem schemata in the derived-theorem layer:
  `FormalSystem/Theorems/TemporalDerived.lean` (16),
  `FormalSystem/Theorems/DeductionTheorem.lean` (2),
  `FormalSystem/Theorems/Propositional/Core.lean` (1),
  `FormalSystem/Theorems/DiscreteUnfolding.lean` (4)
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
- `specs/960_proof_mode_split_shared_test_and_guide_files/summaries/02_operator-family-layout-summary.md`
  at completion, listing every rule classification decision as the task description requires,
  including the schema/rule layer classification for all 23 relocations

## Rollback/Contingency

Each remaining phase is one commit whose whole content is a relocation, so reverting a single
phase with `git revert <sha>` restores a buildable tree without touching the others — the
preferred contingency, and the reason phases 2, 7 and 8 are strictly sequential rather than
interleaved. Phase 2 is deliberately shaped to be revertible on its own: it leaves
`TemporalComposition/` in place, so reverting it does not strand a deleted directory.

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

Because no statement changes anywhere in this plan and the six proof-body rewrites re-derive
their own existing statements, a full rollback restores a tree mathematically identical to the
starting one; nothing is at risk but the layout itself.
