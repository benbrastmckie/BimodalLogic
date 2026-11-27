# Implementation Summary: Task #1004

- **Task**: 1004 - Design the proof-mode purity and import-direction ruling for the Temporal/TemporalBoolean proof-device boundary
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T15:34:00Z
- **Completed**: 2026-11-27T15:52:00Z
- **Effort**: ~0.4 hours
- **Dependencies**: None (this task's completion unblocks task 960, whose `dependencies` array names 1004)
- **Artifacts**: plans/02_purity-criterion-import-direction.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The design this task was created to produce is settled in
`reports/02_purity-criterion-import-direction.md`: a two-question filing criterion that
dissolves the Temporal/TemporalBoolean import cycle structurally rather than by relocating
declarations within the proof-mode tree. This dispatch executed the design's one deliverable
edit — the purity-principle paragraph in `records/proof-mode-architecture.md` — and wrote the
acceptance package that hands the ruling, and the scope delta it imposes, to the parent record's
blocked Phase 2. No Lean source file was touched: no declaration moved, no import line changed,
no `private` removed, no proof term written.

## What Changed

- `records/proof-mode-architecture.md` — the five-line purity paragraph (lines 138–142) replaced
  by three paragraphs: the conclusion-keyed purity principle, the schema/rule layer test, and the
  acyclicity-by-construction consequence. Single diff hunk `@@ -138,5 +138,24 @@`; file 311 → 330
  lines. The `TemporalBoolean` Interactions row is byte-unchanged (it moved from line 213 to 232
  under the +19 shift, and does not appear in the diff at all).
- `specs/1004_.../summaries/02_purity-criterion-import-direction-summary.md` — created; this file.

No `.lean` file was modified. No theorem, lemma, definition or instance was added, moved or
proved by this task, and no `sorry`, `def X := True` or other placeholder was written anywhere.

### The accepted criterion

**Two questions, asked in order.** First: is the declaration a *closed schema* or a *contextual
rule*? A declaration stated `⊢[fc] A` — a single object-language formula over the empty context —
is a theorem of the calculus and belongs in the derived-theorem layer **below**
`FormalSystem/Theorems/ProofMode/`, filed by the families its own statement names. A declaration
stated `Γ ⊢[fc] … → Γ ⊢[fc] …` is a contextual rule and is proof-mode content. This decides
*layer*. Second, for a contextual rule only: its family index is the set of operator families
named by the formula it **derives**; foreign connectives in its premises do not enter the index.
This decides *module*.

The test is deliberately **not** keyed on "proof device" status, which the report shows is not a
stable property of a declaration — `untilContractRule` is simultaneously an exported library
capability and an internal proof device. The question the dispatch posed as "how does a closed
implication schema that exists only as an internal proof device differ from ordinary interaction
content" is answered by refusing the premise: such a schema is not interaction content *or*
pure-family content, because it is not proof-mode content at all. Its filing is settled by its
statement, not by who consumes it.

The conclusion-keyed half is grounded in landed precedent rather than invented:
`ProofMode/Modal.lean:37`'s `diamondConsequence` takes a boxed implication `Γ ⊢[fc] (A.imp B).box`
as a premise inside a pure Modal module and reaches *down* to `Theorems.ModalS5` for the schema it
applies. Confirmed on disk this dispatch.

### `gWeaken`: the definite answer

**Yes, `gWeaken` is misfiled — and the parent plan's planned destination is also wrong.** Its
statement is `⊢[fc] φ.allFuture.imp (ψ.imp φ).allFuture` (`TemporalComposition/Temporal.lean:51`,
confirmed on disk): a closed implication schema over the empty context. Under the layer test it
leaves the proof-mode tree entirely, so neither `ProofMode/Temporal.lean` (its current site) nor
`ProofMode/TemporalBoolean.lean` (the parent layout plan's correction) is right.

Its destination is `FormalSystem/Theorems/TemporalDerived.lean`, whose line 331 already holds
`gImpliesGId : ⊢[fc] a.allFuture.imp (a.imp a).allFuture` — statement-identical to `gWeaken a a`,
verified on disk this dispatch. The report's probe compiled `gWeaken` against `TemporalDerived`
plus sub-`ProofMode` imports with zero diagnostics, and compiled
`example (a : Formula) : ⊢[fc] a.allFuture.imp (a.imp a).allFuture := gWeaken a a`.

This also disposes of `gWeaken`'s two-consumer split (`TemporalComposition/Temporal.lean:59` and
`TemporalComposition/TemporalZTime.lean:84`, both confirmed on disk), which is what made the
rejected candidate (a) underdetermined: once `gWeaken` is below the tree, neither consumer's
location matters.

### The record amendment applied, and the one declined

- **Applied** — the purity paragraph. The superseded bolded sentence ("A pure family module
  contains no implication in any statement") is gone; the replacement's bolded principle sits in
  the same position and is stronger-stated, not softer: purity becomes a checkable property of a
  rule's conclusion plus a layer test. Four of the record's own filing rows contradicted the old
  sentence read literally — `TemporalZTime.lean`'s `untilContractRule` is the existing
  counterexample.
- **Declined** — the `TemporalBoolean` Interactions row. Left byte-unchanged per the report's own
  recommendation (R7) and the plan's D-D. After this ruling the proof-mode `TemporalBoolean.lean`
  holds `leadsToConsequence`, `leadsToTrans`, `progressConsequence`, `progressCases` and their four
  past mirrors — "leads-to consequence, transitivity and cases", in both polarities, exactly as the
  row says. Its other item, "distribution of `G` and `H`", reads in parallel with the
  `ModalBoolean` row directly above it. The optional four-word clarification the report offers but
  does not recommend was not applied; declining keeps the amendment to one paragraph, the smallest
  edit that settles the question.

### Import DAG over the six destination files

With the closed schemata below the tree, the TM-side edges are:

| Importer | Imports | Driver |
|---|---|---|
| `Temporal.lean` | `Boolean.lean` + derived-theorem layer only | `fMono`, `gTransitivity`, `futureBindRule`, `untilIntroRule`, `reflectThm`, `reverseDeduction` — all below |
| `TemporalBoolean.lean` | **`Temporal.lean`**, `TemporalDerived` | `futureKeep`, `pastKeep`, `futureMp`, `pastMp` |
| `TemporalZTime.lean` | `Temporal.lean`, `Boolean.lean`, `DiscreteUnfolding` | `futureKeep`/`pastKeep`, `orCases`, contract/expand schemata |

TM⁺ side (`PlusTemporal.lean` → `PlusRules.lean` + `Temporal.lean`; `PlusTemporalBoolean.lean` →
`PlusRules.lean` + `TemporalBoolean.lean`; `PlusTemporalZTime.lean` → `PlusTemporal.lean` +
`TemporalZTime.lean`) — all three edges already present in the tree today.

Acyclic, confirmed three ways in the report: by construction (every intra-tree edge decreases
family index, and index inclusion is a partial order), by inspection (`Temporal.lean` has
out-degree zero into the proof-mode tree, so it lies on no cycle), and by the removal of the one
edge that caused the problem — `Temporal.lean:7`'s import of `TemporalBoolean` (confirmed live at
line 7 this dispatch) disappears because its two causes, `futureBindRule` and `pastBindRule`,
compile below.

Both dispatch-named cycles resolve at the same arrow. Cycle (1) breaks because both bind schemata
go below, so `Temporal.lean` stops importing `TemporalBoolean.lean` and only the permitted
direction survives. Cycle (2) breaks because `untilIntroRule`, `sinceIntroRule` and `gWeaken` all
go below, so `Temporal.lean`'s `untilIntro` reaches down rather than sideways.

### Phase 2 scope delta for the parent record — hypothesis, not measured fact

These are the research report's measurements, carried forward for the parent's Phase 2 to confirm
against the live tree. This dispatch did not re-count them; re-counting would require reading
declarations this task's non-goals forbid it to touch.

1. **23 TM closed-schema relocations** out of the proof-mode tree into four existing modules:
   `TemporalDerived.lean`, `DiscreteUnfolding.lean`, `DeductionTheorem.lean`,
   `Propositional/Core.lean`. The report compiled 16 of the 23 verbatim against sub-`ProofMode`
   imports with zero diagnostics; of the 7 not probed directly, 4 already compile today in the
   flat `TemporalBoolean.lean` (whose sole import is `TemporalDerived`) and 3 are
   `DiscreteUnfolding….lift` wrappers structurally identical to the measured `untilContractRule`.
2. **The `Temporal.lean:7` import flip**: delete
   `import FormalSystem.Theorems.ProofMode.TemporalBoolean` from `Temporal.lean`, add
   `import FormalSystem.Theorems.ProofMode.Temporal` to `TemporalBoolean.lean`.
3. **Four `leadsTo*Rule` proof rewrites** where they currently route through contextual rules.
4. **The `private`-removal figure is 14, not 9**, and splits into two kinds that should not be
   reported as one: **eleven** closed schemata becoming public theorem-library declarations
   (`untilIntroRule`, `sinceIntroRule`, `closed2`, `closed3`, `casesRule`,
   `leadsToConsequenceRule`, `leadsToTransRule`, `pastLeadsToConsequenceRule`,
   `pastLeadsToTransRule`, `nextOfAllFutureRule`, `prevOfAllPastRule`) — public because every
   sibling in the theorem library is public, which is a correction of their status rather than a
   cost of flattening; and **three** genuinely new public proof-mode surfaces (`futureMp`,
   `pastMp`, `apply3`).
5. **Write the TM⁺ mirrors through `transferBinary`, not `TemporalSchema.apply2`**, so the TM⁺
   side consumes TM *contextual rules* rather than TM closed schemata. The report compiled TM⁺
   `untilIntro`/`sinceIntro` this way with zero diagnostics and no reference to
   `untilIntroRule`/`sinceIntroRule`. This also removes the cross-namespace pressure that
   motivated the original `private` figure.

**The rearranged tree has never been built as a whole.** Every component dependency was compiled
in isolation by the report's four `lean_run_code` probes, but no `lake build` of the rearranged
layout exists, because producing one requires editing source that this task's non-goals forbid.
The parent record's Phase 2 owns that guarded build, and it is the one thing the design does not
come with evidence for.

## Decisions

- **The criterion is keyed on statement shape, not on consumer or on "proof device" status.**
  "Proof device" is not a stable property of a declaration, so a criterion keyed on it would have
  to be re-litigated per declaration — which is exactly the failure mode that produced this task.
- **`futureMp`/`pastMp` become public rules in `Temporal.lean` rather than being inlined at their
  call sites.** This is the one call the report explicitly deferred to the planner; both options
  are acyclic, so it is a planning judgment, not a research question. Decided for the public rules
  on three grounds: they are the contextual form of `gDistribution`, which makes them exactly as
  pure under the conclusion-keyed test as the landed `diamondConsequence` is in `Modal.lean`;
  inlining duplicates the same `ctxMp` stack at four call sites, which is proof text a named rule
  exists to remove; and the `TemporalBoolean.lean → Temporal.lean` edge they create is required
  anyway by `futureKeep`/`pastKeep`, so inlining buys no structural simplification. Recorded here
  so the parent's Phase 2 does not re-open it.
- **No second design report was written.** The research report already carries all four
  sub-questions settled, the per-declaration classification table, the import DAG and the exact
  replacement text; the durable distillation for future readers is the record amendment itself. A
  second report would be a third copy of one ruling, free to drift from both.
- **Both operator-rejected candidates stay rejected, and neither is re-adopted.** Candidate (a)
  is superseded because the layer test removes the schemata from the tree rather than relocating
  them within it — and (a) was separately underdetermined for `gWeaken`, which has two consumers
  in two different destination files. Candidate (b) is superseded because acyclicity now holds by
  construction rather than per-module, so the recurrence risk that motivated (b)'s rejection is
  removed structurally; and line 213 is left standing, which was (b)'s other cost.

## Plan Deviations

- **Phase 1, "confirm no other paragraph, table row or heading changed"** altered: the plan's
  verification criterion asserts `grep -c '^#\{2,3\} '` returns 9 as the pre-edit heading count.
  The measured pre-edit count is **12**. The criterion was discharged against the measured value
  (12 before, 12 after) rather than the plan's stale figure. Every other Phase 1 criterion passed
  as written.
- **Phase 2, Verification Tier `full`** discharged against the dispatch's Batch Gate Deferral
  directive rather than independently: see `## Verification` below.

## Verification

- Build: **N/A** — no `.lean` path was modified by this task, so no Lean elaboration surface
  exists to build. `git status --short` and the task's commit range name zero `.lean` paths.
- Sorry count: **0** (`lean-sorry-census.sh` over the resolved source roots; no proof term touched).
- Vacuous count: **0** — no `def X := True` / `:= Unit` / `:= trivial` pattern written.
- Axiom count: **unchanged** — no `axiom` declaration added.
- Tests: N/A for Lean; see the scoped gate discharge below.
- Files verified: Yes.

Phase 1 criteria, all green as written except the heading-count figure noted under Plan
Deviations: superseded sentence absent (0 hits); new bolded principle present (1); layer-test
heading present (1); acyclicity paragraph present (1); `TemporalBoolean` Interactions row absent
from the diff entirely; single diff hunk `@@ -138,5 +138,24 @@`; `git diff --stat` one file
changed; zero `.lean` paths staged, so `.githooks/pre-commit`'s `.lean`-gated inventory and
`typst/generated/status.typ` line-count surfaces are both fast no-ops;
`check-task-references.sh records/proof-mode-architecture.md` → `PASS: 0 unexempted task-reference
occurrences`, exit 0; no record-versioning language in the added lines (swept for *previously*,
*no longer*, *formerly*, *used to*, *supersede*, *withdrawn*, *carried forward*, version labels —
none).

**Scoped gate discharge, full set deferred to the batch stage.** Per this dispatch's Batch Gate
Deferral directive, Phase 2's declared `**Verification Tier**: full` was discharged against the
narrowing invocation rather than by independently running the complete gate set, and the full set
is deferred to the single batch-stage sweep at the end of this `/orchestrate` invocation, where it
is attributed back to this task by its own `modified_files`.

The scoped run (`verify-touched.sh` over this task's three touched paths) passed preflight and
returned **83 passed, 2 failed (0 expected, 2 NEW), 10 skipped, 95 total** — reproducing the
plan's authoring-time baseline figure exactly, with the two failures being precisely the two
standing reds the plan enumerated (`tests/test-deploy-baseline-lib.sh`,
`tests/test-orchestrate-batch-gate.sh`). Neither names a path in this task's file scope — both
are shell suites for the agent system's own scripts, and this task touched one markdown record
plus `specs/**` artifacts — so this is a recorded PASS for the phase with pre-existing findings
enumerated, per `plan-authoring-gate-collisions.md` Condition 4.

**One directive correction worth carrying.** The Batch Gate Deferral directive prescribes the
no-argument `verify-touched.sh`, which derives touched paths "from the working tree plus the
committed diff against its own determined base". Under a multi-task batch that derived set is the
**union over every sibling task's artifacts**, not this dispatch's own: run here it enumerated
`specs/` paths from tasks 960, 986, 988, 997 and 999 and selected **137** suites — effectively the
broad sweep the same directive exists to prevent. It was stopped and re-run with this task's
explicit paths, which selected 95. The no-argument form is correctly scoped only for a
single-task invocation; under a batch, the plan's explicit-path form is the right one. (It does
not stall siblings either way — a `--only`-narrowed run does not touch `specs/.gate-lock` — but
it does spend the time.)

Separately, the known tooling defect recorded in this session's memory context —
`suite-selection-map.data:37` naming a `test-verification-scope-lib.sh` that did not exist,
failing `verify-touched.sh` at preflight with exit 2 for any touched-path set — is **resolved**:
that suite file now exists and preflight passed. Checked before running rather than assumed.

### Premise re-validation (Carried-Figure Discipline)

Every figure the dispatch description and the research report carry was checked against live
state before any edit. Confirmed exactly: the five file line counts (`ProofMode/Temporal.lean` 80,
`ProofMode/TemporalBoolean.lean` 118, `TemporalComposition/Temporal.lean` 169,
`TemporalComposition/TemporalBoolean.lean` 229, `TemporalComposition/TemporalZTime.lean` 210);
`Temporal.lean:7`'s import of `FormalSystem.Theorems.ProofMode.TemporalBoolean`, at line 7
exactly; `gWeaken` at `TemporalComposition/Temporal.lean:51` with the stated closed-schema
statement and two consumers in two different files; `gImpliesGId` at `TemporalDerived.lean:331`
statement-identical to `gWeaken a a`; `diamondConsequence` at `ProofMode/Modal.lean:37` with the
boxed-implication premise and the reach down to `ModalS5`; `futureIteration`/`pastIteration` at
`ModalTemporalBoolean.lean:41,46`; `orElimThm` at `LinearityDerived.lean:76`; no
`Theorems/PlusTemporalDerived.lean` on disk; the target purity paragraph byte-exact at lines
138–142 and the Interactions row byte-exact at line 213, in a 311-line file.

One description figure is **wrong and corrected**: the description states nine `private`
declarations across the three `TemporalComposition/` modules. The live count is **14**
(`TemporalBoolean.lean` 10, `TemporalZTime.lean` 2, `Temporal.lean` 2), matching the research
report's figure rather than the description's. The report's 14 is adopted, with the 11/3 split
recorded above.

## Impacts

- The parent record's Phase 2 is **unblocked**, and is materially larger than "flatten three
  files": it now carries 23 schema relocations into four modules outside the proof-mode tree, an
  import flip, four proof rewrites and a TM⁺ idiom change. That delta is written out above as an
  enumerated hypothesis so the parent's implementer confirms it against the live tree rather than
  rediscovering it.
- `records/proof-mode-architecture.md` now classifies any future declaration without
  re-litigating this case, and the criterion was chosen so that the record's Families table,
  frame-class table and "Where the work sits" rows all come out true unamended. Leaving them
  alone is a result, not an omission.
- Line numbers in that record below 142 have shifted by +19. The parent plan's citation of line
  213 (`specs/960_proof_mode_split_shared_test_and_guide_files/plans/01_operator-family-layout.md:322`)
  is now stale; it sits in the parent's own Phase 2 discussion, which the parent's `--implement`
  dispatch revises against this design anyway. No deliverable outside `specs/**` cites a line
  number in this record.
- The proof-mode tree gains a structural guarantee it did not have: with the layer test in force,
  acyclicity holds by construction, so the next interaction module cannot reproduce this conflict.
  That is the property neither rejected candidate could supply, and it is why the ruling
  generalises.

## Follow-ups

- **The missing TM⁺ derived-theorem layer.** There is no `FormalSystem/Theorems/PlusTemporalDerived.lean`
  (confirmed absent on disk). This is why `futureIteration`/`pastIteration` sit misfiled in
  `ProofMode/ModalTemporalBoolean.lean:41,46`, and why a literal application of the layer test to
  the TM⁺ side would force `PlusTemporal.lean` to import the largest interaction module. Kept out
  of Phase 2 deliberately: Phase 2 keeps the Plus mirror schemata in their Plus `ProofMode`
  modules, which is sound because an `.ofTMSubst`-transferred schema depends only on its TM source
  — now below the tree — and so adds no intra-tree edge wherever it sits. Worth its own record.
- **Possible `casesRule`/`orElimThm` de-duplication.** `LinearityDerived.lean:76` already holds
  `orElimThm`, the hypothetical-premise form of `casesRule` (confirmed on disk). Flagged, not
  asserted — the two statements were not proved interderivable by this task.
- **Next step**: `/orchestrate 960 --implement`, which revises the parent record's Phase 2 against
  the design in `reports/02_purity-criterion-import-direction.md`.

## References

- `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md`
  — the design report: all four sub-questions settled (D1–D5), the per-declaration classification
  table for all three `TemporalComposition/` modules plus `gWeaken`, the six-file import DAG, the
  scope boundary (D6), the restated `private` figure (D7), and the exact record replacement text.
- `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/plans/02_purity-criterion-import-direction.md`
  — this task's plan.
- `records/proof-mode-architecture.md` — the amended record.
- `FormalSystem/Theorems/ProofMode/Modal.lean:37` — `diamondConsequence`, the landed precedent for
  conclusion-keyed purity.
- `FormalSystem/Theorems/TemporalDerived.lean:331` — `gImpliesGId`, `gWeaken`'s destination
  neighbour.
- `FormalSystem/Theorems/ProofMode/TemporalComposition/Temporal.lean:51` — `gWeaken` as declared.
- `specs/960_proof_mode_split_shared_test_and_guide_files/plans/01_operator-family-layout.md`
  — the parent record's plan, whose Phase 2 consumes this design.
