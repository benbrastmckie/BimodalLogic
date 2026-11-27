# Blocker Analysis: Task #960

**Parent Task**: #960 - Proof mode: establish the operator-family layout
**Generated**: 2026-11-27
**Blocker**: Phase 2's `TemporalComposition/` flattening is not executable under the plan's own
judgment-level purity classification: it forces a real Lean import cycle between
`Temporal.lean` (pure family) and `TemporalBoolean.lean` (interaction) in two independent ways,
and the operator has ruled that neither of the two candidate fixes may be adopted — a dedicated
design task must settle the purity criterion and the proof-device placement rule first.

## Root Cause

Five landed phases of task #960 stand (`a0121eecc`, `a69c86ab4`, `3ad75299d`, `1960af18f`,
`dec786a39`); `lake build` and `lake test` are green at that state. Only Phase 2's
`TemporalComposition/` flattening remains, and it is blocked for a reason that is architectural,
not mechanical.

**The committed classification already crosses the boundary it is trying to keep closed.**
Phase 1 (completed, committed) put `futureBindRule`/`pastBindRule` in `TemporalBoolean.lean`
(closed schemata, object-language implication conclusions) and `futureBind`/`pastBind` in
`Temporal.lean` (pure, judgment-level), because `futureBind` applies `futureBindRule` in its
proof. That forces `Temporal.lean` to import `TemporalBoolean.lean` — confirmed on disk,
`FormalSystem/Theorems/ProofMode/Temporal.lean:7`. `TemporalBoolean.lean` itself imports only
`FormalSystem.Theorems.TemporalDerived` (`TemporalBoolean.lean:7`), so this half of the DAG is
currently acyclic (80 + 118 lines, confirmed by `wc -l`).

Phase 2 proposes to fold three more modules into these two (plus `TemporalZTime.lean`):
`TemporalComposition/Temporal.lean` (169 lines), `TemporalComposition/TemporalBoolean.lean`
(229 lines, importing `TemporalComposition/Temporal.lean` — confirmed at line 7) and
`TemporalComposition/TemporalZTime.lean` (210 lines, also importing
`TemporalComposition/Temporal.lean`). Flattening these onto the two flat files reproduces the
cycle the blocker names, independently twice:

- **Cycle 1**: `TemporalComposition/TemporalBoolean.lean`'s `leadsToConsequenceRule` applies
  `futureConsequence`, `leadsToTransRule` applies `futureBind`, and two more declarations apply
  `futureKeep`/`reflectThm` — all four filed in `Temporal.lean` by this same plan. So the
  flattened `TemporalBoolean.lean` **must import** `Temporal.lean`, while `Temporal.lean`
  **must import** `TemporalBoolean.lean` already (above). Lean rejects the cycle.
- **Cycle 2** (independent of Cycle 1): `untilIntro`/`sinceIntro` are pure temporal content
  (the architecture record's Temporal row names "Until and Since introduction" explicitly) and
  are filed in `Temporal.lean`; they apply `untilIntroRule`/`sinceIntroRule`, closed schemata
  whose conclusions are object-language implications, so the judgment-level purity test files
  those in `TemporalBoolean.lean`; and `untilIntroRule` applies `gWeaken`, which the plan's own
  task list names as a `TemporalBoolean.lean` misfiling correction. Same cycle, reached without
  touching any Cycle-1 declaration.

**Two candidate fixes were surfaced and both were rejected by the operator as under-researched**
(recorded in `specs/960_proof_mode_split_shared_test_and_guide_files/.decisions.json`):

1. *Proof devices follow their pure consumer.* Keeps `futureBindRule`, `gWeaken`,
   `untilIntroRule`/`sinceIntroRule` in `Temporal.lean` alongside their consumers, so
   `TemporalBoolean.lean` imports `Temporal.lean` one way. Rejected: it contradicts the plan's
   own explicit `gWeaken` instruction and Phase 1's already-committed `futureBindRule` placement,
   and it softens the architecture record's bolded purity principle ("a pure family module
   contains no implication in any statement", `records/proof-mode-architecture.md:140`) to "no
   implication except the schemata its own pure rules are proved from" — a textual change to a
   bolded principle, not a filing choice.
2. *A second `TemporalBoolean`-family module.* Keeps every classification and gives the leads-to
   content a module Lean can order after `Temporal.lean`. Rejected: `records/proof-mode-
   architecture.md:213` names "leads-to consequence, transitivity and cases" as `TemporalBoolean`
   content by name in the Interactions table, so this needs that row amended, not just the plan,
   and amending it without a settled criterion risks re-opening the same conflict for the next
   interaction module.

**Why this is a design gap, not an implementation gap.** The architecture record's purity
principle is stated at the level of what a statement's *conclusion* names (judgment-level vs.
formula-level — already the subject of one re-derivation at this plan's own authoring time, per
`plans/01_operator-family-layout.md`'s Research Integration section). That principle says
nothing about where a closed schema that exists **only** as an internal proof device for a pure
rule should be filed, nor about module import order, which is a fact about the Lean dependency
graph, not about which family a statement's conclusion names. The current classification treats
every closed-implication schema as interaction content regardless of whether anything outside
its one calling pure rule ever uses it directly — and that is precisely what produces a
back-edge into the pure module whenever the schema's own proof needs something the pure module
holds. The ruling the operator asked for must settle this placement question in a way that
closes every such back-edge, not just the two instances already found, since fourteen other open
proof-mode records file their own work into whatever layout results
(`roadmap_annotation` on task #960: "the operator-family layout 944, 954 and 955 file into").

A third, smaller, non-blocking fact travels with whichever resolution is chosen: `untilIntroRule`,
`sinceIntroRule`, `closed2`, `closed3`, `leadsToConsequenceRule`, `leadsToTransRule`,
`casesRule`, `pastLeadsToConsequenceRule` and `pastLeadsToTransRule` are currently `private` and
referenced across TM/TM⁺ namespaces within the same file; any flattening across files drops
`private` from all nine. Mechanical, but part of the real cost and worth stating once rather than
re-discovering per candidate.

## Proposed New Tasks

### New Item 1: Design the purity criterion and import-direction ruling for the Temporal/TemporalBoolean proof-device boundary

- **Effort**: 3-5 hours
- **Task Type**: lean4
- **Rationale**: This is the single research/design deliverable the operator ruling calls for —
  a dedicated task that settles, with no implementation-cost constraint, the criterion that
  Phase 2 of task #960 needs to resume. No other new task is needed: task #960 itself resumes
  Phase 2 once this design is accepted, and no code changes are in scope for this task (it is a
  classification-and-record design, not an implementation).
- **Depends on**: None.

## Dependency Reasoning

Only one task is proposed, so there is no dependency graph to reason about. The reason a second
task (e.g. a follow-up implementation task to actually perform the flattening) is **not**
proposed: the operator's own ruling names the destination explicitly — "resume the parent task
#960 via `/orchestrate 960 --implement`" once the design lands — so the flattening itself is
Phase 2 work that belongs to the parent task's existing plan, not a new task. Splitting the
design from its own application into two tasks would not reduce coupling: the implementer of a
second task would need every decision the design task reaches anyway, with no independent
value in staging them separately (Task Minimization Principle, Sequentiality clause: the two
would share every implementation detail, not just a completion dependency).

## After Completion

Once the spawned task is complete, resume the parent task #960 via `/orchestrate 960
--implement`.

The blocker will be resolved because: the spawned task's deliverable is exactly what Phase 2
needs to become executable — a purity/placement criterion with no remaining import back-edge
between `Temporal.lean` and `TemporalBoolean.lean` (and their ZTime/Plus mirrors), a
per-declaration classification for every one of the three `TemporalComposition/` modules'
declarations plus `gWeaken` stating its destination file, the resulting acyclic import DAG, and
(if the design changes the purity principle's wording or the Interactions table's
`TemporalBoolean` content row) the exact amendment text for
`records/proof-mode-architecture.md`. Task #960's Phase 2 can then be revised against that
accepted design and executed without hitting either of the two already-ruled-out resolutions.
