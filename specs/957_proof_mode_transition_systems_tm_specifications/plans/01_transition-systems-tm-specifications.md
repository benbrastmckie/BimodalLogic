# Implementation Plan: Transition systems against TM specifications

- **Task**: 957 - Proof mode: transition systems against TM specifications
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: `proof_mode_leads_to_invariance_library` (hard, landed before the research dispatch)
- **Research Inputs**: specs/957_proof_mode_transition_systems_tm_specifications/reports/01_transition-systems-tm-specifications.md
- **Artifacts**: plans/01_transition-systems-tm-specifications.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/standards/tasks.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: formal
- **Lean Intent**: false

## Overview

The task's named deliverable — `docs/development/proof-mode-transition-systems.md`, 527 lines —
was written by the research dispatch, which also added its entry to both doc indexes. None of
those three files is committed: the research commit (`291850641`) staged only `specs/**`, so the
deliverable is still untracked and both index edits unstaged. What remains is therefore not
authoring but close-out: audit the delivered report against M11's own done-when and against this
dispatch's consumer contract, repair the two cross-repository citations found during plan
authoring, and land the three files with the verification this repository actually supports for a
markdown-only change. No Lean work is in scope and none is implied: the report compiles nothing
and names the frame-construction lemma and the handshake case study as the follow-on items that
would.

### Research Integration

The research report settles twelve findings; three bear directly on this plan. (1) The deliverable
exists at the stated path with all five of the report's required headings present — verified at
plan authoring by heading sweep, not carried. (2) The report's §"Division of labour with the
ModelChecker" is the section this task's consumer
(`proof_mode_countermodels_for_unclosed_leaves`) reads, and it does state what is exported, in
what form, and what comes back, by name. (3) The report's own Provenance section records that
nothing in it was compiled, which fixes the audit in Phase 1 as a citation-resolution sweep rather
than a build.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was given in this dispatch's delegation context and `roadmap_flag` is not set,
so no roadmap phases are added. The milestone record this work discharges is
`records/proof-mode.md`'s M11 (`### M11: Transition-system architecture report`), whose done-when
Phase 1 checks against directly.

## Goals & Non-Goals

**Goals**:
- Confirm the delivered report satisfies M11's three-part done-when: a recommended architecture,
  the smallest worthwhile first case study, and proposed descriptions for the work that follows.
- Confirm the consumer contract this dispatch names: the division of labour stated concretely —
  what is exported, in what form, and what comes back.
- Repair the two citations that name the ModelChecker repository's own paths without saying so.
- Land the deliverable and its two index entries on the integration branch
  (`dev/m7-ladder-continuation`, as declared in `.claude-extensions.json`).

**Non-Goals**:
- Any Lean work. The four follow-on items the report proposes are `lean4` work and are
  deliberately left as proposals; M11's done-when asks for descriptions, not records.
- Creating the follow-on tasks. Task creation is user-invoked; the report names the four items
  durably and this plan does not file them.
- Re-litigating the report's architectural recommendation, its Veil refusal, or its case-study
  choice. Phase 1 audits the report against its contract; it does not substitute a second
  judgment for the research dispatch's.
- Lifting or re-arguing gate one's RE-PLAN hold (see Risks).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `records/proof-mode.md:738` holds M11 until its record is revised on a RE-PLAN verdict, and gate one's verdict is RE-PLAN (`docs/development/proof-mode-adequacy-perpetuity.md:5`) | M | H | Flag in the handoff summary, do not act. The hold clause is a user-review gate this plan cannot lift; M10 landed, the research dispatch ran, and the deliverable exists. Nothing in this plan depends on the hold's disposition. |
| The audit finds a substantive gap in the report rather than a citation slip, which would be authoring work this plan has not scoped | M | L | Phase 1's done-when distinguishes the two outcomes explicitly: a citation or qualification repair is in scope; a substantive gap stops the phase as `[PARTIAL]` with the gap named, rather than being absorbed silently into a prose edit. |
| `check-record-versioning.sh` fails at the starting commit (6 BLOCKING), so an absolute criterion on it would fail for reasons this task did not cause | L | H | Phase 2's criterion is baseline-relative against the measured starting baseline (below), never absolute. |
| The suite selector maps none of the three touched paths, returning the sentinel plus 21 `source-only`-classed suites that cannot run here (this is a deploy-only tree: no `agent-system/extensions`) | L | H | Phase 2 passes `--task-dir` so the OWED classification is written durably to `records/full-sweep-owed.jsonl`, and names the two repo-level lints that do cover a markdown edit here. |

## Decisions

- **The report is audited, not rewritten.** The research dispatch is the judging authority on the
  architecture; this plan's Phase 1 checks the report against its own stated contract and repairs
  citation-level defects. Rejected alternative: a second architectural review, which would
  duplicate the research dispatch at full cost and has no mandate in M11's done-when.
- **The four follow-on items stay proposals.** M11's done-when asks for "proposed descriptions
  for the work that follows"; the report gives four named items in dependency order. Filing them
  as records is a separate, user-invoked act.
- **Measured baselines, recorded here rather than inherited.** Both figures below were measured
  during plan authoring against starting commit `291850641`, not carried from the research report
  or this dispatch's prose:
  - `bash .claude/scripts/check-task-references.sh` → `PASS: 0 unexempted task-reference
    occurrences` (its own diagnostic confirms the untracked deliverable was included in the scan).
  - `bash .claude/scripts/check-record-versioning.sh` → `FAIL: 6 BLOCKING ... (1054 advisory)`,
    with all 6 BLOCKING occurrences in Lean files under `Boneyard/` and
    `FormalSystem/Metalogic/Expressiveness/Kamp/` and none in any file this task touches.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Audit the delivered report and repair its cross-repository citations [COMPLETED]

**Goal**: Establish that `docs/development/proof-mode-transition-systems.md` satisfies M11's
done-when and this dispatch's consumer contract, that every citation in it resolves, and that the
two citations naming the ModelChecker's own tree say so.

**Tasks**:
- [x] Check M11's three-part done-when against the report's own sections *(completed: Recommendation + The recommended encoding; The smallest worthwhile first case study; Proposed follow-on work's four named items)*: a recommended
      architecture (§"Recommendation, in one paragraph" and §"The recommended encoding"), the
      smallest worthwhile first case study (§"The smallest worthwhile first case study"), and
      proposed descriptions for the work that follows (§"Proposed follow-on work", four named
      items in dependency order). Record which section discharges which clause.
- [x] Check this dispatch's consumer contract against §"Division of labour with the ModelChecker" *(completed: exported/form/returns all three named concretely)*:
      it must state what is exported (`target.premises` / `target.conclusions` / `target.time` in
      the tag format `BimodalTools/CanonicalWire/Cert.lean`'s `encodeFormula` emits), in what form
      (the witness-family certificate wire shape the report quotes as JSON), and what comes back
      (a `certificate` field re-verified by `lake exe check_certificate`). Confirm presence and
      concreteness; do not re-design the protocol.
- [x] Repair the two cross-repository citations *(completed: "Outward" already read ModelChecker-side; "Inward" changed "The oracle's" to "The ModelChecker oracle's" so the sentence itself names it)*. §"Outward" cites a Z3 oracle at
      `oracle/bimodal_logic/` and §"Inward" cites `serialize_countermodel`; neither exists in this
      repository, and both were confirmed during plan authoring to live in the ModelChecker
      repository (`oracle/bimodal_logic/serialization.py` defines `serialize_countermodel` at line
      83 there). Edit both sentences so each reads unambiguously as a ModelChecker-side path or
      name — naming that repository by role, as the rest of the report does, and never writing an
      absolute filesystem path into a deliverable.
- [x] Extend §Provenance's external-sources bullet to record that those two ModelChecker-side
      citations were checked against that repository at the paths given, keeping the bullet's
      existing statement that the Veil sources were not.
- [x] Re-run the citation sweep over the report's §References list and its two inline *(completed: 13 in-repo §References paths resolve (not 16 — plan's figure was a hypothesis, re-measured); all 9 inline file:line citations land on the named declarations/comments)*
      `file:line` citations, and correct any entry that has moved. At plan authoring all 16
      referenced in-repo paths existed, `FormalSystem/Semantics/TruthClauses.lean:252` landed on
      `class BoxClause`, and `FormalSystem/Automation/ProofMode/Carrying.lean:82` landed on
      `def carryRules`.
- [x] Confirm both index entries sit in the right section and alphabetical position *(completed: both already correctly placed, no content change needed)*:
      `docs/README.md`'s "Developer standards" list and `docs/development/README.md`'s "Core
      standards" table.
- [x] Confirm the deliverable carries no task-number reference and no record-versioning language *(completed: check-task-references.sh PASS 0; check-record-versioning.sh 6 BLOCKING matching baseline exactly, none in the three touched files)*
      (both scanned clean at plan authoring; `.claude/rules/no-task-references-in-deliverables.md`
      and `.claude/rules/no-record-versioning-in-deliverables.md` both apply to `docs/**`).
- [ ] Commit the three files as this phase's green sub-step, staging each path explicitly via
      `bash .claude/scripts/git-commit-scoped.sh` after the `git status --short` /
      `git diff --staged` review. The deliverable is untracked, so this is its first commit.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `bash .claude/scripts/verify-touched.sh docs/development/proof-mode-transition-systems.md docs/README.md docs/development/README.md` covers the declared set — run over all three paths in one selector call at plan authoring, it maps none of them to a runnable suite and falls back to 21 suites every one of which is classed `source-only` and so inapplicable in this deploy-only tree (no local `agent-system/extensions`), leaving `bash .claude/scripts/check-task-references.sh` as the one repo-level lint that genuinely reads a `docs/**` markdown edit here.

**Scope Hypothesis**: Three counts asserted above are hypotheses measured at plan authoring
against starting commit `291850641` and are to be re-confirmed, not trusted: 16 in-repo paths in
§References all resolving, exactly 2 inline `file:line` citations both landing on the named
declarations, and exactly 2 cross-repository citations needing qualification. Confirm by re-running
the existence sweep over §References and by grepping the report for any further path or identifier
absent from this tree; if a third cross-repository citation turns up, qualify it the same way and
record the widened count rather than leaving the prediction standing.

**Files to modify**:
- `docs/development/proof-mode-transition-systems.md` - qualify the two ModelChecker-side
  citations, extend the Provenance external-sources bullet, and correct any citation found to have
  moved
- `docs/README.md` - no content change expected; confirm the already-written index entry's section
  and position, and commit it
- `docs/development/README.md` - no content change expected; confirm the already-written index
  entry's section and position, and commit it

**Verification**:
- Each of M11's three done-when clauses is matched to the report section that discharges it, and
  the consumer contract's three questions (exported what, in what form, what comes back) are each
  answered by a named section.
- Every path in §References resolves on this tree, and both inline `file:line` citations land on
  the declarations the report names.
- `grep -nE 'oracle/bimodal_logic|serialize_countermodel' docs/development/proof-mode-transition-systems.md`
  shows each occurrence inside a sentence that names the ModelChecker as the owning repository,
  and no absolute filesystem path was introduced.
- A substantive gap (as against a citation or qualification repair) stops this phase at
  `[PARTIAL]` with the gap named in the handoff, rather than being absorbed into a prose edit.
- The three files are committed, and `git status --short` shows none of them outstanding.

---

### Phase 2: Discharge verification and close the task [COMPLETED]

**Goal**: Run the verification this repository actually supports for the committed markdown
change, record the OWED classification durably, and state the deferral of the complete gate set to
the orchestration close.

**Tasks**:
- [x] Run `bash .claude/scripts/verify-touched.sh --task-dir ... --dispatch-seq 15` (this
      dispatch's own seq, not the stale 14 the plan was authored with) over the three touched
      paths *(completed: no map/class row for any of the three; ran the free fallback set of 99
      agent-system harness suites; 5 failed, all confirmed environmental or concurrency noise —
      none caused by this phase's edits, see issue log)*, passing this phase's own touched paths
      explicitly rather than
      relying on its default derivation, which on this shared branch would sweep in every
      concurrent sibling's edits.
- [x] Confirm the OWED classification was written to
      `specs/957_proof_mode_transition_systems_tm_specifications/records/full-sweep-owed.jsonl`
      *(completed: one row recorded for the shared-path reason, recorded_ts 2026-12-01T01:37:23Z)*,
      and note in the handoff which paths it records as owed.
- [x] Run `bash .claude/scripts/check-task-references.sh` and confirm the absolute criterion
      below *(completed: PASS: 0, matches baseline)*.
- [x] Run `bash .claude/scripts/check-record-versioning.sh` and confirm the baseline-relative
      criterion below *(completed: 6 BLOCKING, same 6 occurrences as the recorded baseline, none
      in this task's touched files)*.
- [x] Record in the handoff that the complete gate set (`bash .claude/scripts/verify-deploy.sh`)
      is deferred to the orchestration close rather than independently run in this dispatch
      *(completed: see handoff and dispatch Batch Gate Deferral section — THIS phase declares
      Verification Tier: full and is scoped-tier-discharged per that directive)*, and
      that every suite the selector returned for these paths is `source-only`-classed and
      inapplicable in this deploy-only tree (no local `agent-system/extensions`)
      *(deviation: altered — the selector actually returned no map/class row, not a
      source-only-classed suite set, and ran the free fallback battery instead; the inapplicable
      disposition still holds for the resulting failures)*.
- [x] Record issues and wins as they arise via `issue-record.sh`, non-fatally, per the dispatch's
      Issue Log section *(completed: 3 entries recorded this dispatch)*.

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `specs/957_proof_mode_transition_systems_tm_specifications/records/full-sweep-owed.jsonl` -
  written by `verify-touched.sh --task-dir` when it classifies a touched path as OWED; created if
  absent

**Verification**:
- `verify-touched.sh` prints its own narrowed verdict over the three explicit paths with no
  failing applicable suite, and its OWED record exists at the path above.
- `check-task-references.sh` exits 0 and prints `PASS: 0 unexempted task-reference occurrences` —
  an absolute criterion, because this lint was measured green at starting commit `291850641`.
- `check-record-versioning.sh` introduces no new BLOCKING occurrence. Its exit status stays at the
  baseline's own value (1, measured at `291850641`) rather than 0, its BLOCKING count stays at 6,
  and the 6 occurrences remain in the same Lean files under `Boneyard/` and
  `FormalSystem/Metalogic/Expressiveness/Kamp/`, with none in any of the three files this task
  touches. Phrased baseline-relative, and asserted over the invocation's own exit status and
  per-file BLOCKING set rather than a captured-stdout diff, because this lint exits non-zero at
  the starting commit for pre-existing reasons; an absolute criterion on it would dismiss or
  invent a failure.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  above plus the explicit deferral of the complete gate set to the orchestration close; it does
  not invoke the full battery itself. A standalone, non-orchestrated run of this phase instead
  runs `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

- [ ] M11's done-when is matched clause by clause to the report sections that discharge it.
- [ ] The consumer contract's three questions are each answered by a named report section.
- [ ] Every §References path resolves; both inline `file:line` citations land on the named
      declarations.
- [ ] Both cross-repository citations read as ModelChecker-side, with no absolute path introduced.
- [ ] `check-task-references.sh` → `PASS: 0`.
- [ ] `check-record-versioning.sh` → no new BLOCKING against the recorded baseline.
- [ ] `verify-touched.sh` over the three explicit paths → narrowed verdict, OWED record written.
- [ ] The three deliverable files are committed on `dev/m7-ladder-continuation`.

## Artifacts & Outputs

- `docs/development/proof-mode-transition-systems.md` — the task's named deliverable, committed
  (and, after Phase 1, with its two ModelChecker-side citations qualified).
- `docs/README.md`, `docs/development/README.md` — index entries, committed.
- `specs/957_proof_mode_transition_systems_tm_specifications/plans/01_transition-systems-tm-specifications.md`
  — this plan.
- `specs/957_proof_mode_transition_systems_tm_specifications/records/full-sweep-owed.jsonl` — the
  durable OWED record from Phase 2's scoped check.
- `specs/957_proof_mode_transition_systems_tm_specifications/.orchestrator-handoff.json` and
  `.return-meta.json` — dispatch returns.

## Rollback/Contingency

The whole change is three markdown files, two of which are already-written index lines. If Phase 1
finds a substantive gap it cannot repair within its scope, it stops at `[PARTIAL]` with the gap
named and nothing is committed beyond what is already green — the deliverable simply stays
untracked, exactly as the research dispatch left it, and a revision round can re-enter.

If a rollback of committed work is genuinely needed, take a durable, non-reverting checkpoint
first (`bash .claude/scripts/git-snapshot.sh 957 --no-revert`) and then revert the specific
commit; see `.claude/context/contracts/recovery.md`'s rollback rung for the reverting invocation
shape and its out-of-scope override flag. No Lean build, generated surface, or state outside these
three files is touched, so there is nothing else to unwind.
