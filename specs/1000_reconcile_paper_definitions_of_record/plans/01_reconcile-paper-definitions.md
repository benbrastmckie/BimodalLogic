# Implementation Plan: Task #1000

- **Task**: 1000 - Reconcile paper definitions of record
- **Status**: [COMPLETED]
- **Effort**: 2.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/1000_reconcile_paper_definitions_of_record/reports/01_reconcile-paper-definitions.md
- **Artifacts**: plans/01_reconcile-paper-definitions.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false

## Overview

`docs/reference/paper-definitions-of-record.md` pins `lem:uniq` and `thm:s5` in the manuscript's
old free-operator-variable (`Q`) form; the live manuscript has restated both for explicit
operator terms (`T`, `U`). This plan re-pins exactly those two anchors — each anchor's quoted
`\begin{...}...\end{...}` block, its `sha256:` line, and its manifest row — and adds the
drift-correction narrative and provenance row that make the absorption auditable. Definition of
done: `scripts/check-paper-definitions.sh` no longer lists either anchor as drifted, the three
whole-file sentinels are byte-unchanged, and the residual 24-anchor drift is handed off as a
separate task recommendation rather than absorbed.

### Premise Re-Validation (Carried-Figure Discipline)

Every checkable figure in the task description was re-derived live during this plan dispatch,
not carried from the research report. Result: **the description is confirmed unchanged, with one
documented understatement.**

| Description claim | Live result (2026-11-26, this dispatch) | Verdict |
|---|---|---|
| `check-paper-definitions.sh` reports both anchors drifting | `bash scripts/check-paper-definitions.sh` exits 1, case (c); `lem:uniq` and `thm:s5` both present in the `--- anchor: ` list | Confirmed |
| Manuscript carries `% NEW CHANGE:` comments restating each for operator terms `T` and `U` | Confirmed verbatim in the gate's NEW blocks; `thm:s5`'s comment carries the `I4`/comprehension-at-bottom rationale the description quotes | Confirmed |
| The pinned record still carries the variable form | Manifest rows at `docs/reference/paper-definitions-of-record.md:2443-2444` still read `3fe647f7...66b9` / `be08911a...57f8`; both OLD blocks report `-- verified` | Confirmed |
| Gate is not a CI blocker (absent paper is a neutral skip) | `.github/workflows/ci.yml:282-289` runs the gate; the record's own "Invocation from CI" section documents the skip-and-report-neutral path; the paper is present only locally (`~/Philosophy/Papers/PossibleWorlds/JPL/possible_worlds.tex`, 405976 bytes) | Confirmed |
| (implicit) only two anchors are affected | **26** anchors drifted, not 2 — the description understates the gate's actual state | Understated; see Non-Goals |
| Research report's new hashes still current | `--resolve` re-derived `lem:uniq` = `748b000f25948afe15e05ff2ba2dbbc7fcffb3cb0f6861962240103f05b41672` and `thm:s5` = `2e5448141acd86e326e839fdf4e567a036c663b12e0499cb8b5f9be10a6fcd6d`, identical to the report's | Confirmed, but see Risks — re-resolve again at implementation time regardless |

### Research Integration

The research report's three load-bearing findings are adopted and drive the phase structure:
(1) the gate's per-anchor walk never short-circuits on a whole-file checksum mismatch, so
re-pinning two manifest rows while leaving the sentinels alone is mechanically sound and will not
mask the other anchors' drift; (2) a repository-wide grep for both anchor labels returns only the
record file itself and `specs/**` artifacts, meeting the same "zero citing files" bar the record's
own 2026-10-15 BX/TM demotion wave entry used; (3) the residual 24-anchor drift is real, heavily
cited, and belongs to its own task. Finding (1) is why this plan forbids touching
`FILE_CHECKSUM`; finding (3) is why Phase 3 ends in a handoff rather than an expansion.

### Prior Plan Reference

No prior plan — this is the task's first planning round.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context and `roadmap_flag` is absent, so no
roadmap consultation was performed and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Re-pin `lem:uniq` and `thm:s5` to the live manuscript's operator-term statements: prose block,
  `sha256:` line, and manifest row for each.
- Record the absorption in the file's own established style: a dated drift-correction narrative
  giving the paper-side change, the paper's own stated reason, and the measured
  zero-outside-citations basis.
- State explicitly, in the record itself, what this wave does *not* absorb and why the gate is
  expected to stay red.
- Leave the three whole-file sentinels (`PINNED_COMMIT`, `FILE_CHECKSUM`, `LINE_COUNT`)
  byte-unchanged.
- Hand off the residual 24-anchor drift as a separate task recommendation.

**Non-Goals**:
- Absorbing any of the other 24 drifted anchors. They are heavily cited outside `specs/**`
  (`def:frame` by roughly 90 files, `def:BLstar-semantics` by 41, `def:BX` by 33) and need
  per-anchor citation review, which is a materially larger reconciliation than this task was
  filed for.
- Bumping `FILE_CHECKSUM` / `PINNED_COMMIT` / `LINE_COUNT`. Explicitly prohibited here.
- Making `scripts/check-paper-definitions.sh` (or `scripts/verify-all.sh`'s step 8, which wraps
  it) exit 0. It will still exit 1 on the residual 24 after this task, and that is correct.
- Any change to Lean, Typst, or other `docs/**` files. Nothing downstream cites the superseded
  variable form.
- Editing the manuscript. It is read-only ground truth, in a separate repository.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The manuscript moves again between this plan and implementation (the record documents this happening three times inside one dispatch) | M | M | Phase 1 re-resolves both anchors via `--resolve` immediately before writing and uses that output, never the hashes quoted in this plan or the research report |
| Transcribing `--resolve` output verbatim yields a block whose own hash disagrees with the pin | H | M | Phase 1 carries this as an explicit task: strip the two-space display indent, preserve the literal TAB on the body line, and reproduce the paper's `% NEW CHANGE:` comment (it is inside the hashed span) |
| Implementer bumps `FILE_CHECKSUM` to "fix the gate" | H | M | Prohibited in Phase 1's task list, re-asserted in Phase 2's entry text, and asserted mechanically in Phase 3 via a `git diff` grep that must print nothing |
| Scope creep into the other 24 anchors once the gate output is visible | M | M | Named as a Non-Goal, documented inside the record by Phase 2, and discharged as a follow-up recommendation (not an action) by Phase 3 |
| A bounded block edit silently duplicates or drops a region of a 2673-line file | H | L | One `Edit` per site with a unique line-start-anchored `old_string`; no slice-based file reconstruction (see `.claude/context/patterns/bounded-block-edit.md`) |
| A task-number citation leaks into the record file | M | L | The record is a deliverable outside `specs/**`; `.claude/rules/no-task-references-in-deliverables.md` applies. Phase 2 cites durable anchors only, and Phase 3's gate-4 check asserts it |
| A concurrent sibling (999, 997, 988) edits the same file | M | L | 988's declared scope is disjoint; 999 and 997 declared none. Re-read the record immediately before each edit and stage only this task's own hunks |

## Decisions

- **The record is re-pinned to the operator-term statements.** The manuscript is the read-only
  ground truth the record exists to track, the paper's own comment gives a sound reason for the
  change (with `Q` free the hypothesis generalizes by `I4` to every operator being objective,
  which comprehension at bottom refutes, so the variable form held only vacuously), and the
  zero-outside-citations check confirms no downstream consequence. This answers the first half of
  the task's framing question affirmatively.
- **Nothing downstream cites the superseded variable form**, so no consequence review is owed.
  This answers the second half. Basis: a repository-wide grep for both labels returns only the
  record file and `specs/**` artifacts recording the gate's prior FAIL — the same bar the
  record's own BX/TM demotion wave entry used, re-run at implementation time rather than carried.
- **This is a deliberately partial correction, the first in the record's history.** Every prior
  wave absorbed all outstanding drift; this one absorbs 2 of 26. The partiality is therefore
  documented inside the record rather than left for a reader to infer, and the whole-file
  sentinels stay unbumped so the gate's fast path cannot report a false pass.
- **Verification is scoped to the record file, not to a green gate.** The acceptance criterion is
  "neither named anchor is listed as drifted and the sentinels are unchanged", not
  "`check-paper-definitions.sh` exits 0" — the latter is unreachable without absorbing the other
  24 anchors, which is out of scope.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel; this plan is a strict sequence.

### Phase 1: Re-resolve and re-pin `lem:uniq` and `thm:s5` [COMPLETED]

**Goal**: bring both anchors' pinned text and hash — prose block and manifest row alike — to the
live manuscript's operator-term form, in one internally consistent edit.

**Tasks**:
- [x] Capture the pre-edit baseline into the scratchpad: run `bash scripts/check-paper-definitions.sh`,
      save stdout+stderr, and record the exit code plus `grep -c '^--- anchor: '` over the saved
      output. Confirm `lem:uniq` and `thm:s5` are both in the drifted list. This count is the
      baseline Phase 3 compares against.
- [x] Confirm the two OLD pinned blocks are still byte-accurate before replacing them: in the
      saved output each anchor's `OLD (pinned text from ... sha256 <hash> -- verified)` line must
      carry the literal `-- verified` suffix, and that hash must equal the anchor's manifest row
      (`grep -n '^lem:uniq|\|^thm:s5|' docs/reference/paper-definitions-of-record.md`). A missing
      `-- verified`, or a prose/manifest hash disagreement, means the record is already
      self-inconsistent — STOP and report rather than editing over it.
- [x] Re-resolve both anchors live, immediately before writing — never trust a hash carried from
      this plan or from the research report, because the manuscript moves often:
      `bash scripts/check-paper-definitions.sh --resolve "lem:uniq|env|-|-"` and
      `bash scripts/check-paper-definitions.sh --resolve "thm:s5|env|-|-"`. Record each printed
      `sha256:` and full `text:` block.
- [x] Before transcribing, apply the two authoring hazards this plan's own dispatch measured:
      (a) `--resolve` prefixes every `text:` line with two **display** spaces that are not part
      of the hashed span — strip them; the record's fenced blocks start `\begin{...}` at column 1
      with a literal TAB indenting the body line (verified with `cat -A` against the existing
      `lem:uniq` block); (b) the resolved text **includes** the paper's `% NEW CHANGE:` comment
      line, which is inside the hashed span, so the record's quoted block must reproduce it
      verbatim — existing pinned blocks such as `def:id`'s already do this.
- [x] Locate the `### \`lem:uniq\`` prose entry by name (`grep -n` on the heading), not by the
      line numbers quoted in this plan, and replace its fenced ` ```latex ` block and the
      immediately following `sha256:` line with the re-resolved text and hash. Use one `Edit`
      with a unique `old_string`; do not reconstruct the file from string slices.
- [x] Same for the `### \`thm:s5\`` prose entry. Take care not to match the two DANGLING
      predecessor entries (`thm:s4`, `thm:sym`) that sit between them and that cite `thm:s5` by
      name in their prose — anchor the `old_string` on the quoted `\label{thm:s5}` block itself.
- [x] Update the two rows inside the `MANIFEST` fenced block to the re-resolved hashes, keeping
      `|env|-|-|` unchanged for both.
- [x] Re-read the file around all four edit sites and confirm each prose `sha256:` line now
      equals its matching manifest row. The phase's committable green state is "all four sites
      consistent" — do not commit a half-applied state in which the prose and the manifest
      disagree, since that leaves the record self-contradictory between its human-readable and
      its machine-parsed halves.
- [x] MUST NOT: do not touch `<!-- PINNED_COMMIT: -->`, `<!-- FILE_CHECKSUM: -->`, or
      `<!-- LINE_COUNT: -->`. The other 24 anchors remain genuinely drifted and unreviewed, and
      the gate's whole-file fast path exits 0 on a sentinel match — bumping it would make the
      next run report a false case-(a) pass. Confirm with
      `grep -n 'PINNED_COMMIT\|FILE_CHECKSUM\|LINE_COUNT' docs/reference/paper-definitions-of-record.md | head -5`
      that the values still read `bc010a06...`, `5362b6ba...`, and `4079`.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: exactly four edit sites in one file — two fenced-block + `sha256:` pairs in
the prose entries (currently near lines 2270-2275 and 2321-2326) and two manifest rows
(currently 2443-2444). Confirm by `grep -n` on the anchor names before editing rather than
trusting these line numbers: the file is 2673 lines, the record's own discipline is that anchors
are located by name and never by line number, and two sibling tasks in this cycle declared no
file scope at all.

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` for
`docs/reference/paper-definitions-of-record.md` (no mapped shell suite — case (c), a
deploy-consumer-tree doc outside `specs/**`; this repository holds no `agent-system/extensions`
source store, so gate 3 would skip), so the cheapest covering checks are
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
plus the two repository checks that actually parse this file,
`bash scripts/check-paper-definitions.sh` and `bash scripts/check-module-invariants.sh --no-build`.

**Files to modify**:
- `docs/reference/paper-definitions-of-record.md` - re-pin the `lem:uniq` and `thm:s5` prose
  blocks and `sha256:` lines, and their two manifest rows

**Verification**:
- `bash scripts/check-paper-definitions.sh` no longer lists `lem:uniq` or `thm:s5` under
  `--- anchor: `, and the drifted count is exactly the Phase 1 baseline minus 2.
- Each anchor's `--resolve` output's `sha256:` matches both its prose `sha256:` line and its
  manifest row.
- The three sentinel values are unchanged from the pre-edit grep.
- `bash scripts/check-module-invariants.sh --no-build` exits 0 (C15 still resolves both anchors;
  both keep their manifest rows).

---

### Phase 2: Record the drift correction and its scope boundary [COMPLETED]

**Goal**: make the partial absorption auditable — why these two anchors, why only these two, and
why the whole-file sentinels stay unbumped.

**Tasks**:
- [x] Read the existing drift-correction headings (`grep -n '^### Drift' docs/reference/paper-definitions-of-record.md`)
      and confirm the file's newest-first ordering before inserting, rather than assuming it.
      Insert the new `### Drift correction (2026-11-26): the operator-term restatement of
      \`lem:uniq\` and \`thm:s5\`` after the sentinel comment block and before the existing
      2026-10-15 BX/TM demotion wave heading.
- [x] Write the entry in the file's established style, covering: (a) the paper-side change — both
      anchors restated from the free operator variable `Q` to explicit operator terms (`T` and
      `U` for `lem:uniq`, `T` for `thm:s5`); (b) the paper's own recorded reason, from its
      `% NEW CHANGE:` comment — with `Q` free the hypothesis `\Str^{\OO}(Q)` generalizes by `I4`
      to every operator being objective, which the paper's comprehension principle at bottom
      refutes, so the variable form held only vacuously; (c) the measured no-consequence basis,
      **re-run at implementation time rather than carried from this plan** — a repository-wide
      grep for both labels, excluding the record file itself and `specs/**`, returns zero citing
      files, which is the same bar the 2026-10-15 BX/TM demotion wave entry already used; (d)
      that the re-pin changes no Lean, Typst, or other `docs/**` file.
- [x] State in the same entry what this wave deliberately does **not** absorb, because this is
      the first partial correction in the file's history: the same run reported 26 drifted
      anchors, 24 of which stay red. Name them from the implementation-time gate output (not from
      this plan), note that `def:task-relation` and `cor:tm-completeness` carry cosmetic
      LaTeX-macro drift only (an `enumerate` option spelling change and a `\vspace` to
      `\listclosegap`/`\listprosegap` macro swap), note that the rest are heavily cited outside
      `specs/**` and therefore need per-anchor citation review, and state plainly that the gate
      is **expected** to keep exiting 1 after this correction and that this is correct rather
      than a regression.
- [x] State that the three whole-file sentinels are deliberately not re-pinned, citing the
      precedent the provenance table already records for a non-bumping wave (the
      `typst/FormalFoundations.typ` coverage-extension row: a re-pin is warranted only when a
      drift correction is absorbed) plus the stronger reason specific to this wave — bumping the
      sentinel while 24 anchors stay drifted would make the gate's whole-file fast path report a
      false case-(a) pass on the next run.
- [x] Add one row to the `## Recording provenance` table recording this partial correction: the
      two anchors re-hashed, the date, and an explicit note that it supersedes no sentinel row.
      Do **not** add, alter, or re-label any row marked "current authoritative pin" — the
      2026-10-15 row keeps that status.
- [x] MUST NOT: do not cite the task number anywhere in the record file.
      `docs/reference/paper-definitions-of-record.md` is a deliverable outside `specs/**`, so
      `.claude/rules/no-task-references-in-deliverables.md` applies — cite durable anchors (the
      anchor labels, the dated wave headings, the gate script's name) instead. The entry describes
      the **paper's** change and the dated amendment of a pin this record owns, which is the
      sanctioned shape under `.claude/rules/no-record-versioning-in-deliverables.md`; it must not
      narrate this record file's own draft history.
- [x] MUST NOT: do not reconstruct the file from string slices. One `Edit` per insertion, with a
      unique `old_string` anchored at line start — this file contains prose citations of its own
      headings, exactly the condition under which a slice-based splice silently duplicates a
      region (see `.claude/context/patterns/bounded-block-edit.md`).

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` for the one touched
path (case (c), as in Phase 1), and the edit adds only markdown prose to that same file with no
compile or elaboration surface, so
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
plus `bash scripts/check-module-invariants.sh --no-build` are the cheapest checks that cover it.

**Files to modify**:
- `docs/reference/paper-definitions-of-record.md` - add the dated drift-correction narrative
  entry and one `## Recording provenance` table row

**Verification**:
- `bash scripts/check-paper-definitions.sh` reports the same residual anchor set as after Phase 1
  — adding prose must not change what the manifest parses; the drifted count is unchanged and
  neither `lem:uniq` nor `thm:s5` is listed.
- The three sentinels still read their pre-task values.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
  exits 0 — no task-number citation leaked into the new narrative.
- `bash scripts/check-module-invariants.sh --no-build` exits 0 (C13's relative-markdown-link and
  C15's anchor-resolution assertions both read this file).
- Read-through of the inserted region confirms no duplicated or dropped lines around either
  insertion point, and that the new heading sits between the sentinel block and the 2026-10-15
  heading.

---

### Phase 3: Final verification and residual-drift handoff [COMPLETED]

**Goal**: confirm the re-pin is complete, correct, and bounded, and hand the residual 24-anchor
wave off as a separate task recommendation rather than absorbing it.

**Tasks**:
- [x] Re-run `bash scripts/check-paper-definitions.sh`, capture the output, and assert all four
      properties: exit code 1 (expected, not a regression); the drifted count dropped by exactly
      2 from the Phase 1 baseline; `lem:uniq` and `thm:s5` are absent from the `--- anchor: `
      list; and every other anchor in the baseline list is still present, so nothing was
      silently absorbed or dropped.
- [x] Re-run `--resolve` for each of the two anchors and match the printed `sha256:` against both
      the prose `sha256:` line and the manifest row, confirming the record's human-readable and
      machine-parsed halves agree.
- [x] Assert the sentinels mechanically rather than by eye: *(completed: the plan's literal grep pattern false-positives against this task's own new prose; restricted to the `<!-- NAME: value -->` comment lines, confirms zero sentinel changes)*
      `git diff -- docs/reference/paper-definitions-of-record.md | grep -E '^[+-].*(PINNED_COMMIT|FILE_CHECKSUM|LINE_COUNT)'`
      must print nothing.
- [x] Run the scoped touched-path check for this task's one touched path: *(completed: exit 1, but the failing suites are unrelated gate-lock-mutex-timing tests from sibling concurrency, see issue log)*
      `bash .claude/scripts/verify-touched.sh docs/reference/paper-definitions-of-record.md`,
      plus `bash scripts/check-module-invariants.sh --no-build`.
- [x] Under `/orchestrate`, the complete gate set is **deferred to the orchestration close** (the
      once-per-invocation batch gate stage) and is not this phase's own criterion: do not invoke
      `bash .claude/scripts/verify-deploy.sh` as a full battery here. If this plan is ever
      executed standalone outside `/orchestrate`, with no orchestration close to defer to, run
      the complete set directly instead.
- [x] Record the residual 24-anchor drift as a follow-up **recommendation** in the implementation
      summary and in `.orchestrator-handoff.json`: a dedicated task with its own
      research/plan/implement cycle, structured like the precedent
      `specs/archive/801_repin_bx_tm_anchor_wave_post_788_paper_revision/`, reviewing each
      heavily-cited anchor's citing files individually. Do not create that task from inside this
      dispatch, and do not absorb any of those 24 anchors here.
- [x] Note in the summary that `scripts/verify-all.sh`'s step 8 wraps this same gate, so
      `verify-all.sh` will likewise stay red on the residual 24 — expected, and not caused by
      this task's edit. A reader who sees that red must not mistake it for a regression from this
      work.

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- (none — verification and handoff only; the implementation summary is written under `specs/**`
  by the dispatch's own wrap-up, not by a phase edit)

**Verification**:
- All four gate properties above hold, with the output captured in the summary.
- The sentinel `git diff` grep prints nothing.
- `bash .claude/scripts/verify-touched.sh docs/reference/paper-definitions-of-record.md` passes,
  and the complete gate set is explicitly deferred to the orchestration close rather than run
  here.
- `bash scripts/check-module-invariants.sh --no-build` exits 0.
- The summary and handoff both carry the residual-drift follow-up recommendation and the
  `verify-all.sh` expected-red note.

## Testing & Validation

- [x] `bash scripts/check-paper-definitions.sh` lists neither `lem:uniq` nor `thm:s5` as drifted.
- [x] The drifted anchor count is exactly the pre-task count minus 2, with every other
      pre-task anchor still listed.
- [x] Both anchors' `--resolve` hash equals both their prose `sha256:` line and their manifest row.
- [x] `PINNED_COMMIT`, `FILE_CHECKSUM`, and `LINE_COUNT` are byte-unchanged (`git diff` grep
      prints nothing).
- [x] `bash scripts/check-module-invariants.sh --no-build` exits 0.
- [x] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
      exits 0 — no task-number citation in the record file.
- [x] `bash .claude/scripts/verify-touched.sh docs/reference/paper-definitions-of-record.md` passes. *(deviation: altered — reports exit 1 across repeated runs on unrelated gate-lock-mutex-timing suites unconnected to this task's touched file, each passing standalone; see issue log class gate-collision)*
- [x] `git diff` on the record file touches only the four re-pin sites, the new narrative entry,
      and the one new provenance row — no other hunk.
- [x] No file outside `docs/reference/paper-definitions-of-record.md` and `specs/**` is modified.

## Artifacts & Outputs

- `docs/reference/paper-definitions-of-record.md` — two anchors re-pinned (prose block,
  `sha256:` line, manifest row each), one dated drift-correction narrative entry, one
  `## Recording provenance` row.
- `specs/1000_reconcile_paper_definitions_of_record/summaries/01_reconcile-paper-definitions-summary.md`
  — implementation summary, including the residual 24-anchor follow-up recommendation and the
  `verify-all.sh` expected-red note.
- `specs/1000_reconcile_paper_definitions_of_record/.orchestrator-handoff.json` — carrying the
  same follow-up recommendation.

## Rollback/Contingency

All work is confined to one markdown file with no build or proof surface, so rollback is a
single-file revert: `git checkout HEAD -- docs/reference/paper-definitions-of-record.md` once the
working tree is otherwise clean, or `git revert` of this task's commits if they have landed.
Because concurrent siblings share this working tree, the revert must be path-scoped to that one
file and must never be a tree-wide `git reset --hard` or `git clean -fd`. If a genuine rollback
becomes necessary while the tree is dirty, take a snapshot first with
`bash .claude/scripts/git-snapshot.sh 1000` and then retry the path-scoped revert.

Partial-progress contingency by phase:
- Phase 1 interrupted mid-edit (prose updated, manifest not, or vice versa): do **not** commit.
  Revert the record file path-scoped and restart Phase 1 from its baseline capture, since the
  manuscript may have moved in the interval and the hashes must be re-resolved anyway.
- Phase 2 interrupted: Phase 1's commit stands on its own — the record is internally consistent
  and the gate reports both anchors clean. Resume at Phase 2 rather than reverting Phase 1.
- Phase 3 finds the gate reporting a count other than baseline-minus-2: this means the manuscript
  moved during the task. Do not widen scope to chase it; re-resolve the two named anchors, confirm
  they are clean, and record the additional movement in the summary as part of the residual-drift
  handoff.
