# Implementation Plan: Task #1004

- **Task**: 1004 - Design the proof-mode purity and import-direction ruling for the Temporal/TemporalBoolean proof-device boundary
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None (this task's own completion unblocks task 960, whose `dependencies` array names 1004)
- **Research Inputs**: `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md`
- **Artifacts**: plans/02_purity-criterion-import-direction.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/no-record-versioning-in-deliverables.md
  - .claude/context/project/lean4/patterns/plan-authoring-gate-collisions.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

The design asked for by this task is settled in the research report named above: the purity
criterion (conclusion-keyed, not statement-wide), the schema/rule layer test that removes closed
implication schemata from the proof-mode tree entirely, the per-declaration classification table
for all three `TemporalComposition/` modules plus `gWeaken`, the six-file import DAG shown
acyclic three ways, and the exact replacement text for the architecture record. What remains is
execution, and it is small: apply that replacement text to `records/proof-mode-architecture.md`
(the only entry in this task's `file_scope`), then write the acceptance package that hands the
ruling — and the scope delta it imposes — to the parent record's blocked Phase 2. No Lean source
file is edited, so the plan carries no theorem deliverable.

Definition of done: the record's purity paragraph states the conclusion-keyed criterion and the
schema/rule layer test; its Interactions row for `TemporalBoolean` is byte-unchanged; the summary
names the accepted criterion, the definite `gWeaken` answer, the Phase 2 scope delta, and the two
out-of-scope follow-ups; and no `.lean` path is modified.

### Research Integration

Integrated from `reports/02_purity-criterion-import-direction.md`:

- **D1 (layer test)** — a declaration stated `⊢[fc] A` over the empty context is a closed theorem
  schema, filed below `FormalSystem/Theorems/ProofMode/`; one stated `Γ ⊢[fc] … → Γ ⊢[fc] …` is a
  contextual rule and is proof-mode content. The test is keyed on statement shape, deliberately
  not on "proof device" status, which the report shows is not a stable property
  (`untilContractRule` is simultaneously an exported capability and a proof device).
- **D2 (module test)** — a contextual rule's family index is the set of operator families named by
  the formula it *derives*. Foreign connectives in premises do not enter the index. Grounded in
  the landed precedent `ProofMode/Modal.lean:37`'s `diamondConsequence`, which takes a boxed
  implication as a hypothesis inside a pure Modal module and reaches *down* to `Theorems.ModalS5`
  for its schema.
- **D3 (acyclicity by construction)** — with D1 in force every intra-tree edge decreases family
  index, and index inclusion is a partial order. This is what candidate (b) could not deliver and
  is the reason the ruling generalises to the next interaction module.
- **D4 (`gWeaken`)** — definite yes, misfiled; and the parent plan's planned destination is also
  wrong. It belongs in `FormalSystem/Theorems/TemporalDerived.lean`, whose line 331 already holds
  `gImpliesGId`, literally `gWeaken a a`.
- **D5 (record amendment)** — lines 138–142 yes, line 213 no. Exact replacement text carried
  verbatim in Phase 1 below.
- **D6/D7** — the Phase 2 scope boundary (the TM⁺ derived-theorem layer stays out) and the
  restated `private` figure (14, split 11 schemata / 3 new proof-mode surfaces).

Both operator-rejected candidates stay rejected and are not re-adopted: (a) is superseded by D1,
which removes the schemata from the tree rather than relocating them within it, and is separately
underdetermined for `gWeaken` (two consumers in two different destination files); (b) is
superseded by D3, which removes the recurrence risk structurally instead of per-module, and by
D5's leaving line 213 standing.

### Prior Plan Reference

No prior plan for this task. The parent record's plan
(`specs/960_proof_mode_split_shared_test_and_guide_files/plans/01_operator-family-layout.md`) is
the *consumer* of this design, not a prior version of it, and is revised by the parent's own
dispatch rather than by this task.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and no roadmap flag is set,
so no roadmap phases are added. The task's `topic` is `proof-mode` and the parent record sits at
milestone M0 (stream layout) per the task description; alignment is inherited through the parent
rather than asserted here.

## Goals & Non-Goals

- **Goals**: zero Lean identifiers. This plan commits to no theorem deliverable; see Decisions,
  D-A, for the rationale and `## Lean Challenge Statements` for the declared marker.
  - Replace the purity paragraph at `records/proof-mode-architecture.md` lines 138–142 with the
    conclusion-keyed criterion plus the schema/rule layer test, verbatim as the research report
    fixes it.
  - Leave the `TemporalBoolean` Interactions row byte-unchanged, and decline the optional
    four-word clarification the report offers but does not recommend.
  - Hand the parent record's Phase 2 a written acceptance package: the criterion, the definite
    `gWeaken` destination, the enumerated scope delta, and the one call the report deferred to the
    planner.
  - Surface the two findings that are deliberately out of scope so neither is rediscovered.

- **Non-Goals**:
  - No Lean source file is edited: no declaration moves, no import line changes, no `private`
    removed, no proof term touched. The 23 schema relocations and the `Temporal.lean:7` import
    flip are the parent record's Phase 2 work, executed only after this design is accepted.
  - No second design report. The research report already is the design report this task's
    deliverable names; duplicating it would restate the same ruling in two places that can drift.
  - No TM⁺ derived-theorem layer, and no relocation of `futureIteration`/`pastIteration` out of
    `ModalTemporalBoolean.lean`. That is its own record.
  - No amendment to the record's Families table, frame-class table, or "Where the work sits" rows.
    The criterion was chosen so those come out true; leaving them alone is a result, not an
    omission.
  - No edit to the parent record's plan file. Its stale line-number citation is handled by the
    parent's own Phase 2 revision (see Risks).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The record has concurrent writers — a contributor PR has edited `records/proof-mode-architecture.md` before — so the paragraph may have moved or changed since the report measured it | M | M | Phase 1 opens with a byte-exact match of the five-line paragraph before any edit, and aborts to a re-read rather than editing by line number if it does not match. The anchors were re-confirmed live this dispatch (lines 138–142, line 213 exact). |
| The amendment adds net lines, so every citation of a line number below 142 in this record goes stale — `specs/960_.../plans/01_operator-family-layout.md:322` cites line 213 | L | H (certain) | Named, not silently inherited: that citation sits in the parent plan's own Phase 2 discussion, which the parent's `--implement` dispatch revises against this design anyway. No deliverable outside `specs/**` cites a line number in this record (swept this dispatch; the only out-of-task hit is `specs/reviews/.../pr10-review.md:189` citing line 97, above the edit). |
| An amendment to a prose record is where record-versioning language creeps in ("the principle previously read…") | M | L | The replacement text is quoted verbatim in Phase 1 and states the current design only — no supersession framing, no draft lineage, no task number. Phase 1 verifies this mechanically rather than by reading. |
| A reader takes the ruling as weakening the record's bolded purity principle rather than sharpening it | M | L | The replacement keeps a bolded principle in the same position and makes it stronger-stated, not softer: purity becomes a checkable property of a rule's conclusion plus a layer test, which is what both rejected candidates failed to supply. |
| The repo's shell-suite battery has two standing reds unrelated to this task | L | H (measured) | Enumerated at plan time rather than discovered: `tests/test-deploy-baseline-lib.sh` and `tests/test-orchestrate-batch-gate.sh` both fail NEW on the current tree (83 passed, 2 failed, 10 skipped, 95 total). Neither touches `records/` nor any path in this task's `file_scope`, so per `plan-authoring-gate-collisions.md` Condition 4 the touched-path criterion is scoped to this task's own files and those two are a recorded pre-existing baseline, not a blocker. |
| The parent's Phase 2 is materially larger than "flatten three files" and could be re-planned without that knowledge | H | M | The scope delta is written into the summary as an explicit, enumerated hypothesis for the parent's implementer to confirm, not left implicit in a 45 KB report. |

## Decisions

**D-A — Zero Lean goals, declared explicitly.** This task's non-goals forbid editing any Lean
source, so the plan has no theorem deliverable and `## Lean Challenge Statements` carries the
`<!-- lean-challenge-statements:none -->` marker with zero fenced blocks and zero identifiers
under `- **Goals**:`. The `task_type` stays `lean4` because the subject matter is this library's
Lean module layout; gating is binary on `task_type`, so the section is declared rather than
omitted.

**D-B — The research report is the design report; no duplicate is written.** The deliverable the
task description names ("a design report under this task's own `specs/` reports directory") is
discharged by `reports/02_purity-criterion-import-direction.md`, which carries all four
sub-questions settled, the per-declaration classification table, the import DAG and the exact
replacement text. The durable distillation for future readers is the record amendment itself —
that is what D5's text is for. A second report would be a third copy of the same ruling, free to
drift from both. The summary therefore cites the report rather than restating it.

**D-C — `futureMp`/`pastMp` are public rules in `Temporal.lean`, not inlined at their call
sites.** The report flagged this as a planner call and left it open; both options are acyclic, so
this is an ordinary planning judgment, not a research question. Decided for the public rules, on
three grounds: they are the contextual form of `gDistribution`, which makes them exactly as pure
under D2 as the landed `diamondConsequence` is in `Modal.lean`; inlining duplicates the same
`ctxMp` stack at four call sites, which is proof text a named rule exists to remove; and the
`TemporalBoolean.lean` → `Temporal.lean` edge they create is required anyway by `futureKeep`/
`pastKeep`, so inlining buys no structural simplification. Recorded here so the parent's Phase 2
does not re-litigate it.

**D-D — Line 213 is left byte-unchanged and the offered clarification is declined.** The report
recommends against it, and its reading of "distribution of `G` and `H`" is fixed by the parallel
with the `ModalBoolean` row directly above it. Declining keeps the amendment to one paragraph,
which is the smallest edit that settles the question.

**D-E — No coupled generated surface is in play.** Checked rather than assumed, because a Lean
line-count change in this repository trips two generated surfaces (the module-inventory blocks and
`typst/generated/status.typ`'s `formalsystem-line-count`), one of them commit-blocking via
`.githooks/pre-commit`. That hook fires only when the staged set touches a `.lean` path, and this
plan stages no `.lean` path, so both surfaces are fast no-ops. No surface in the repository derives
a quantity from `records/proof-mode-architecture.md` (swept this dispatch: no gate, generator or
`.typ` input reads it). No regeneration step is therefore owed, and none is scheduled.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Amend the purity paragraph in the architecture record [COMPLETED]

**Goal**: `records/proof-mode-architecture.md` states the conclusion-keyed purity criterion and
the schema/rule layer test, in place of the single bolded sentence that the report shows
contradicts four of the record's own filing rows.

**Tasks**:
- [x] Re-read `records/proof-mode-architecture.md` lines 136–144 and confirm the target paragraph
      matches this text byte-for-byte before editing anything:
      ```
      A pure rule is stated at the level of judgments, so it needs no connective from another family:
      scope introduction takes a context of `□`-facts to a `□`-conclusion and mentions no implication,
      where the axiom K mentions both. **A pure family module contains no implication in any
      statement.** Purity is a property of the statement. The proof of a pure rule uses whatever the
      calculus provides.
      ```
      If it does not match, stop and re-locate the paragraph by its text rather than by line
      number — the record has had concurrent writers — and report the divergence in the summary.
- [x] Replace exactly that paragraph (and nothing else) with the three-paragraph replacement text
      below, matching `Edit` on the unique old text rather than reconstructing the file from
      slices:
      ```
      A pure rule is stated at the level of judgments: it derives a formula built from its own
      family's operators, whatever its premises mention. Scope introduction takes a context of
      `□`-facts to a `□`-conclusion; possibility consequence consumes a boxed implication and still
      concludes `◇B`. Both are Modal. **A pure family module derives no formula naming a connective of
      another family: purity is a property of a rule's conclusion, and a foreign connective may appear
      freely in its premises.** The axiom K is filed under Modal with Boolean because it *is* the
      implication, not because it mentions one. A rule is filed by what it builds, which is principle
      1 read at the level of statements.

      **A closed theorem schema is not proof-mode content.** A declaration stated `⊢[fc] A`, a single
      object-language formula over the empty context, is a theorem of the calculus and is filed in the
      derived-theorem layer below `FormalSystem/Theorems/ProofMode/`, by the families its own statement
      names: `gWeaken` beside `gDistribution` and `gTransitivity` in `TemporalDerived`, the one-step
      Until and Since schemata in `DiscreteUnfolding`, the closure combinators beside
      `deductionTheorem`, a schema naming only `→` and `∨` with the propositional rules. A proof-mode
      module holds contextual rules, of the form `Γ ⊢[fc] … → Γ ⊢[fc] …`, and reaches *down* for the
      schemata they apply, never sideways to an interaction module.

      Together these keep the import graph acyclic by construction and not by inspection. A pure rule
      has no foreign-shaped formula to build, so it needs no rule of larger index; the foreign
      connectives it must handle arrive in its premises and are consumed by schemata from the layer
      below. Every edge inside the tree therefore runs from a larger family index to a smaller one,
      and family-index inclusion is a partial order. The import order is the order in which the
      interface classes extend one another.
      ```
- [x] Confirm the `TemporalBoolean` Interactions row is untouched: its cell still reads
      ``distribution of `G` and `H`, the connecting axioms, leads-to consequence, transitivity and
      cases``, with no added `over `∧``. Per D-D the offered clarification is declined.
- [x] Confirm no other paragraph, table row or heading changed *(deviation: altered — the plan's stated pre-edit heading count of 9 is wrong; the measured pre-edit count is 12, and the criterion was discharged as 12 before / 12 after)*, and that the record's nine `##`/
      `###` headings are all still present and in order.
- [x] Commit the single-file prose change with the scoped-staging flow
      (`git status --short`, then `git diff --staged` review, then an explicit single-path
      `git add --` through `.claude/scripts/git-commit-scoped.sh`).

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: the target paragraph is exactly five lines at 138–142 and the Interactions
row exactly one line at 213, in a 311-line file — confirmed live this dispatch by `grep -n` and
`wc -l`, but still a hypothesis at implementation time because this record has concurrent
writers. The implementer confirms it by the byte-exact match in the phase's first task and
re-locates by text, never by line number, if the match fails.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh records/proof-mode-architecture.md`
is the covering check, and `suite_selection_select` returns the sentinel `__FULL_SWEEP__` for this
path (run this dispatch) — no suite maps to this file, so none is claimed; the edit is confined to
prose in one markdown record with zero compile or elaboration surface.

**Files to modify**:
- `records/proof-mode-architecture.md` - replace the five-line purity paragraph with the
  three-paragraph conclusion-keyed criterion and schema/rule layer test; everything else, the
  `TemporalBoolean` Interactions row included, is left byte-unchanged

**Verification**:
- `grep -c 'A pure family module contains no implication in any' records/proof-mode-architecture.md`
  returns 0, and `grep -c 'A pure family module derives no formula naming a connective of'`
  returns 1.
- `grep -c 'A closed theorem schema is not proof-mode content' records/proof-mode-architecture.md`
  returns 1, and `grep -c 'acyclic by construction and not by inspection'` returns 1.
- `grep -n 'Temporal with Boolean | .TemporalBoolean.' records/proof-mode-architecture.md` shows
  the row's cell text unchanged, and `git diff -- records/proof-mode-architecture.md` shows the
  Interactions table in the unchanged context, not in the diff hunks.
- `git diff --stat -- records/proof-mode-architecture.md` shows exactly one file changed, and
  `git status --short` shows no `.lean` path modified (so the commit stages no `.lean` file and
  `.githooks/pre-commit` is the fast no-op D-E establishes).
- `bash .claude/scripts/check-task-references.sh records/proof-mode-architecture.md` reports no
  finding for the amended region (the replacement text cites durable anchors — filenames,
  declaration names, `principle 1` — and no task number).
- The replacement text introduces no record-versioning language: a read-through of the diff's
  added lines finds no "previously", "no longer", "formerly", "supersedes", or version label, per
  `rules/no-record-versioning-in-deliverables.md`.
- `grep -c '^#\{2,3\} ' records/proof-mode-architecture.md` returns 9, matching the pre-edit
  heading count.

---

### Phase 2: Write the acceptance package and close the design [COMPLETED]

**Goal**: the ruling, the figures it carries, the one deferred call it now settles, and the two
findings it deliberately excludes are all written where the parent record's Phase 2 revision will
read them — and this task closes having edited no Lean.

**Tasks**:
- [x] Write `summaries/02_purity-criterion-import-direction-summary.md` with the six required
      summary sections, carrying:
      - the accepted criterion in two sentences (D1's layer test, D2's conclusion-keyed purity),
        with the report path as its full statement;
      - the definite `gWeaken` answer: yes, misfiled, and the destination is
        `FormalSystem/Theorems/TemporalDerived.lean` — neither of the two `ProofMode/` files that
        the task description and the parent plan respectively proposed;
      - the record amendment actually applied, and the explicit decision not to amend the
        Interactions row;
      - the Phase 2 scope delta for the parent record, as an enumerated hypothesis to confirm
        against the live tree rather than as fact: 23 TM closed-schema relocations into four
        existing `Theorems/` modules (`TemporalDerived`, `DiscreteUnfolding`, `DeductionTheorem`,
        `Propositional/Core`); the `Temporal.lean:7` import flip, so that `TemporalBoolean.lean`
        imports `Temporal.lean` and not the reverse; four `leadsTo*Rule` proof rewrites where they
        currently route through contextual rules; the `private`-removal figure restated as 14,
        split into 11 schemata whose public status is a correction and 3 genuinely new proof-mode
        surfaces; and the `transferBinary`-over-`apply2` idiom for the TM⁺ mirrors;
      - D-C's decision on `futureMp`/`pastMp` with its three grounds, flagged as the one call the
        report left to the planner;
      - the two out-of-scope follow-ups, each with enough detail to be filed as its own record:
        the missing TM⁺ derived-theorem layer (no `Theorems/PlusTemporalDerived.lean`, which is why
        `futureIteration`/`pastIteration` sit misfiled in `ModalTemporalBoolean.lean:41,46` and
        would otherwise force `PlusTemporal.lean` to import the largest interaction module), and
        the possible `casesRule`/`orElimThm` de-duplication against
        `LinearityDerived.lean:76`;
      - the next step: `/orchestrate 960 --implement`, naming the report path as the design the
        revision is made against.
- [x] Record in the summary that the design was never built as a whole tree — every component
      dependency was compiled in isolation by the report's four probes, but no `lake build` of the
      rearranged layout exists, and the parent's Phase 2 owns that guarded build.
- [x] Confirm the task's non-goals held: `git status --short` and
      `git diff --name-only HEAD~1` (or the task's full commit range) name no `.lean` path, and no
      `sorry`, `def X := True` or other placeholder was written anywhere.
- [x] Run the scoped touched-path check over this task's own touched paths *(deviation: altered — run with this task's three explicit paths, not the directive's no-argument form, whose batch-derived touched set spanned five sibling tasks and selected 137 suites)* and record its verdict,
      enumerating the two standing suite reds named in Risks rather than treating them as this
      task's failures.
- [x] Commit the summary with the scoped-staging flow.

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: the scope-delta figures written into the summary (23 relocations, 4
destination modules, 4 proof rewrites, 14 `private` removals split 11/3) are the research report's
measurements, carried as a hypothesis for the parent's Phase 2 to confirm against the live tree —
not as facts this task re-measured. The summary must state them with that status attached, and
nothing in this phase re-counts them, since re-counting would require reading declarations this
phase does not touch.

**Files to modify**:
- `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/summaries/02_purity-criterion-import-direction-summary.md` - new; the acceptance package described above

**Verification**:
- The summary exists, carries all six required sections (`Overview`, `What Changed`, `Decisions`,
  `Impacts`, `Follow-ups`, `References`), and `bash .claude/scripts/validate-artifact.sh` accepts
  it as a summary.
- The summary names the report path, names `FormalSystem/Theorems/TemporalDerived.lean` as
  `gWeaken`'s destination, carries all five scope-delta items, carries D-C, and carries both
  follow-ups.
- `git status --short` shows no modified `.lean` path, and the task's commits touch only
  `records/proof-mode-architecture.md` and paths under this task's `specs/` directory.
- Scoped touched-path check: `bash .claude/scripts/verify-touched.sh records/proof-mode-architecture.md`
  runs green except for the two pre-existing reds enumerated in Risks
  (`tests/test-deploy-baseline-lib.sh`, `tests/test-orchestrate-batch-gate.sh`), neither of which
  names a path in this task's file scope — a recorded PASS for this phase under
  `plan-authoring-gate-collisions.md` Condition 4, with the pre-existing findings enumerated.
- The complete gate set for the repository is **deferred to the orchestration close** rather than
  invoked independently here: this phase's own in-dispatch obligation is the scoped touched-path
  check above, and the full battery is discharged once per orchestration invocation at Move 4.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no theorem deliverable: the task's non-goals forbid editing any Lean source file, so
no declaration is added, moved, restated or proved. The rationale is recorded under `## Decisions`
as D-A. The 23 schema relocations this design authorizes are the parent record's Phase 2 work and
will carry their own Challenge Statements there.

## Testing & Validation

- [ ] The amended purity paragraph is present and the superseded bolded sentence is absent
      (Phase 1 greps).
- [ ] The `TemporalBoolean` Interactions row is byte-unchanged.
- [ ] The record's heading structure and table structure are intact; the file remains valid
      Markdown with no broken table row.
- [ ] No `.lean` file is modified anywhere in the task's commit range; no `sorry` or placeholder
      is introduced.
- [ ] `check-task-references.sh` reports no task-number citation in the amended region of
      `records/proof-mode-architecture.md`.
- [ ] No record-versioning language appears in the added lines.
- [ ] The summary validates and carries all six required sections.
- [ ] The scoped touched-path check's only failures are the two enumerated pre-existing suite
      reds; the complete gate set is deferred to the orchestration close.

## Artifacts & Outputs

- `records/proof-mode-architecture.md` — amended purity paragraph (the only non-`specs/`
  deliverable this task produces; also the only entry in the task's `file_scope`).
- `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/summaries/02_purity-criterion-import-direction-summary.md`
  — the acceptance package.
- `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md`
  — the design report, already written; cited, not reproduced.
- Two follow-ups surfaced for separate records (the TM⁺ derived-theorem layer; the
  `casesRule`/`orElimThm` de-duplication), carried in the summary's `Follow-ups` section rather
  than created as tasks by this plan.

## Rollback/Contingency

The entire task is one prose paragraph in one markdown record plus artifacts under `specs/**`, so
rollback is cheap and needs no working-tree snapshot in the ordinary case: revert the single
commit that amended the record (`git revert <sha>`, which touches no other file) and the record
returns to its prior text with no Lean or generated surface affected. Because the commit stages no
`.lean` path, no inventory block or `typst/generated/status.typ` count moves in either direction,
so a revert needs no regeneration step either.

If the record must be restored while uncommitted work is present in the tree, that is a genuine
rollback scenario, not a precautionary checkpoint: take the snapshot first with the invocation
shape in `context/contracts/recovery.md`'s rollback rung (including its out-of-scope override flag
where the restore reaches beyond this task's declared file scope), then perform the discard. A
bare precautionary checkpoint before Phase 1, if one is wanted at all, uses
`bash .claude/scripts/git-snapshot.sh 1004 --no-revert`, which is durable without reverting the
working tree.

Contingency if the byte-exact match in Phase 1 fails because a concurrent writer has changed the
paragraph: do not edit by line number. Re-read the paragraph, re-check whether the research
report's premise still holds against the new text, and record the divergence — the replacement
text is a response to a specific sentence, and a changed sentence may need the ruling restated
rather than pasted.
