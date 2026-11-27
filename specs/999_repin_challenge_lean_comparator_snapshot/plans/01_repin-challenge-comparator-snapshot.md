# Implementation Plan: Task #999

- **Task**: 999 - Re-pin the stale Challenge.lean Comparator snapshot against the connective signature layer, and decide how a non-elaborating snapshot gets detected
- **Status**: [COMPLETED]
- **Effort**: 1 hour
- **Dependencies**: None
- **Research Inputs**: specs/999_repin_challenge_lean_comparator_snapshot/reports/01_repin-challenge-comparator-snapshot.md
- **Artifacts**: plans/01_repin-challenge-comparator-snapshot.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

Research answered both of the task's decision questions in the negative, and measured the
answers rather than argued them: re-pinning is not an available operation (the snapshot's
primary route reads the task's own plan, not the tree, and reproduces the stale bytes exactly),
and no new elaboration or staleness check belongs anywhere (the elaboration check already
exists, already catches this exact file, and would have passed at pin time). The stale
working-tree `Challenge.lean` is therefore documented residue, not a defect to repair. This plan
accordingly does **no** Lean work and touches no `.lean` file at all. Its in-repo deliverable is
a single `ORGANISATION.md` amendment that converts an apparent defect into a documented residue,
plus a durable cross-repository handoff record for the three remedies whose edit targets resolve
under the agent-system source store and so cannot be filed here.

### Research Integration

The plan is driven by the report's findings and its own recommendation set, with these findings
load-bearing on the phase structure:

- **F2 / D3** — `do_check` retrieves its anchor from `git show <manifest.commit>:<path>` and
  explicitly `continue`s past the working-tree copy when scanning the current tree, and performs
  no elaboration at all (regex header extraction, comment/whitespace normalisation, string
  equality). The premise that the stale file breaks the `--check` comparison is false. Nothing in
  this plan repairs the file.
- **F1** — `CHALLENGE_MODULE="Challenge"` is a hardcoded default and the observer passes no
  `--challenge-module`, so the one root path is serially overwritten by every lean4 plan cycle
  (seven snapshot commits on that path). Any hand-repair is erased by the next lean4 `planned`
  resting status, so a repair phase would be transient by construction.
- **F8 / R2** — No pinned statement was weakened: `release`/`trigger` are definitionally the
  pinned terms modulo a namespace move, and `[HasBot L]` is a *parameter* of `BotClause` rather
  than an added hypothesis. There is nothing to correct, and `plan-compliance.md` names a quiet
  re-pin to match the implementation as one of the two laundering moves it exists to catch. No
  `--force` re-pin phase appears here.
- **F11 / D2** — `--compile` is the elaboration check, is accepted only with `--dry-run` (so it
  is structurally unreachable on the writing path), and the module *did* compile at pin time: the
  signature refactor landed roughly twenty hours later. A pin-time gate would not have caught
  this. No new check phase appears here.
- **F6 / F9 / R3 / R4 / R7** — The real defects are a mute `--check` (a dotted child name
  harvesting as its bare parent, permanently exit `71`) and a discarded verdict
  (`run-task-observers.sh` captures observer output to a `mktemp` file and `rm -f`s it unread
  while the observer always exits `0`). Both edit targets, and the design record's own limitation
  ledger, resolve under `/home/benjamin/.config/nvim/agent-system/extensions/{lean,core}/`, so
  per `source-store-deploy-boundary.md`'s Task Siting subsection they must be tasks filed in the
  repository whose filesystem holds those `source_dir` paths — Phase 2 hands them off rather than
  attempting them.
- **F12** — The dispatch's deploy-staleness warning does not weaken any of this: the four scripts
  at issue were diffed byte-identical between `.claude/scripts/` and the source store, so every
  measurement is equally a measurement of the source store.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and `roadmap_flag` is not
set, so no roadmap consultation was performed and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:

- Amend the `Challenge.lean` row of ORGANISATION.md's "Everything else" table so it records the
  shared-path overwrite semantics, that the authoritative artifact is each snapshot's own
  manifest commit rather than the working copy, and that the working copy is consequently
  expected to be stale and expected not to elaborate.
- Record, durably and copy-pasteably under this task's own specs directory, the three remedies
  whose edit targets resolve under the agent-system source store, each with its resolved path,
  its measured evidence, and its verification, so each can be filed as a task in the repository
  that holds the relevant `source_dir`.
- Leave the working-tree snapshot module, every manifest, and every pinned statement exactly as
  they are, and record that non-action as a decision with its reasoning rather than as an
  omission.

**Non-Goals**:

- Hand-editing, deleting, relocating, or regenerating the working-tree `Challenge.lean`.
- Any `--force` re-pin of any task's snapshot manifest.
- Adding a staleness or elaboration check anywhere in this repository.
- Editing `lean-challenge-snapshot.sh`, `run-task-observers.sh`, `challenge-snapshot.md`, or any
  other source-store path — including via their deployed `.claude/**` mirrors, which
  `source-store-deploy-boundary.md` forbids as an edit target outright.
- Creating tasks in, or otherwise writing to, the repository that holds the agent-system source
  store. Phase 2 produces a handoff record here; it does not reach into that repository.
- Any `.lean` edit, any proof work, and any Lean build.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A future reader repeats the false premise that the stale file breaks the snapshot comparison and "fixes" it by hand-editing `Challenge.lean` | M | M | Phase 1 states the shared-path and expected-stale facts at the one place a reader who notices the root file will look, and states the non-elaboration as the documented normal state |
| The implementer treats the stale file as in-scope and repairs it anyway | M | L | The non-goals above name it explicitly; Phase 2's verification asserts the file is byte-unchanged (`git status --porcelain -- Challenge.lean` empty) |
| This task is itself `task_type: lean4`, so the snapshot observer fires at its own `planned` resting status and attempts a snapshot from this plan | L | H (fires certainly) | This plan carries a `## Lean Challenge Statements` section containing the literal `<!-- lean-challenge-statements:none -->` marker and no fenced `lean` block, and its `**Goals**:` bullets each lead with a prose word rather than a backticked identifier, so `extract_goal_names` harvests zero identifiers and the zero-goal route exits `72` with no Challenge, module, manifest, or commit produced |
| A sibling task's in-flight edit is mistaken for this task's own change, or vice versa | M | L | Three siblings are dispatched this same cycle; 988's declared scope (`scripts/readme-lint.sh`, `.github/workflows/ci.yml`, `scripts/readme-date-baseline.txt`) is disjoint from this plan's, and 997/1000 declare none. Each phase re-reads its target immediately before editing and stages only its own named file |
| The ORGANISATION.md amendment is wrongly believed to feed a generated surface and a regeneration step is omitted or invented | L | L | Measured at authoring time: the only ORGANISATION.md references in `scripts/` are to its **layer** table (`check-metalogic-cycles.sh` comments, `measure-refactor-partitions.py`'s `LANGUAGE_FILE_LAYERS`), which this plan does not touch; the "Everything else" table feeds nothing generated. `scripts/readme-lint.sh` and `scripts/readme-date-baseline.txt` contain no ORGANISATION.md entry, and the file carries no date stamp |
| The three source-store follow-ups are recorded and then lost, so the mute `--check` and discarded verdict persist unrecorded | M | M | Phase 2 writes them into a tracked `specs/**` artifact with resolved absolute edit-target paths and the measured evidence for each, and the dispatch's `next_steps` names them |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

Phases within the same wave can execute in parallel.

### Phase 1: Document the Challenge.lean Residue in ORGANISATION.md [COMPLETED]

**Goal**: Convert the root `Challenge.lean` from an apparent defect into a documented residue, by
extending its existing row in ORGANISATION.md's "Everything else" table with the four facts a
future reviewer needs: the path is shared and serially overwritten, the authoritative artifact is
each snapshot's own manifest commit, the working copy is therefore expected to be stale and
expected not to elaborate, and nothing reads it.

**Tasks**:

- [x] Re-read `ORGANISATION.md` immediately before editing (sibling tasks are live on this tree
      this cycle), and locate the `Challenge.lean` row of the `## Everything else` table —
      currently a single row beginning `| \`Challenge.lean\` | The committed, git-pinned statement
      set produced by the agent-system lean extension's \`lean-challenge-snapshot.sh\` Comparator
      snapshot step`. Confirm the row is present and is the only ORGANISATION.md occurrence of
      `Challenge.lean` before editing.
- [x] Extend that row (keeping it a single table row, and keeping the existing sentences about
      the pinning, the non-Lake-root status, and the intentional `sorry` bodies) so it
      additionally records:
      (a) the module name is a fixed default of the snapshot step, so the one root path is
      rewritten by every lean4 plan cycle and the working copy is simply the most recent writer's;
      (b) the authoritative artifact for any one snapshot is the commit its own manifest pins, not
      the working copy;
      (c) the working copy is consequently expected to be stale and expected **not** to elaborate
      — `lake env lean Challenge.lean` failing is the documented normal state, not a defect to
      repair;
      (d) nothing reads the working copy: the snapshot step's own `--check` comparison excludes
      that path by design and starts no Lean process, no Lake root reaches the module, and no CI
      step reads its contents;
      and keep the existing closing instruction to leave it in place and neither delete nor
      relocate it — now extended to "do not hand-edit" as well.
- [x] Write the row in durable-anchor prose only: name the snapshot script, the manifest, and the
      `--check` mode, and name **no** task numbers (`.claude/rules/no-task-references-in-deliverables.md`
      — ORGANISATION.md is a deliverable, outside the `specs/**` exemption) and no
      record-versioning or "no longer / previously" phrasing
      (`.claude/rules/no-record-versioning-in-deliverables.md`): state the current design only,
      with no reference to what the row said before.
- [x] Stage and commit `ORGANISATION.md` alone, by explicit single-file pathspec, via
      `bash .claude/scripts/git-commit-scoped.sh` — never a directory or glob add, and never
      alongside a sibling's hunks.

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `bash .claude/scripts/verify-touched.sh ORGANISATION.md` is the covering
check — run at authoring time, `suite_selection_select ORGANISATION.md` returned
`__FULL_SWEEP__` as its entire output (no suite covers this file), which per plan-format.md's
`__FULL_SWEEP__` sub-case (c) for a deploy-consumer-tree path outside `specs/**` makes the honest
gate subset `bash .claude/scripts/verify-deploy.sh --only-gate 4 /home/benjamin/Projects/BimodalLogic`
(the task-reference lint, the one real gate there; gate 3 correctly SKIPs outside the source
store) alongside the `prose` row's own diff read-through.

**Scope Hypothesis**: this phase is hypothesized to be a one-row, one-file edit — exactly one
occurrence of `Challenge.lean` in ORGANISATION.md, in the `## Everything else` table, feeding no
generated surface. The implementer confirms before editing with
`grep -n 'Challenge.lean' ORGANISATION.md` (expect a single hit) and
`grep -rn 'ORGANISATION' scripts/ .githooks/ .github/workflows/` (expect hits that name only the
**layer** table, which this phase does not touch). If either expectation fails, the phase stops
and reports rather than widening its own scope.

**Files to modify**:

- `ORGANISATION.md` - extend the `Challenge.lean` row of the `## Everything else` table with the
  shared-path, authoritative-commit, expected-stale/expected-non-elaborating, and
  nothing-reads-it facts.

**Verification**:

- Diff read-through confirming every changed hunk lies inside ORGANISATION.md prose (one table
  row), with no code, no `.lean` path staged, and no other row touched. The staged set touches no
  `.lean` file, so `.githooks/pre-commit`'s line-count gate is a fast no-op by its own documented
  trigger condition and no `typst/generated/status.typ` regeneration is owed.
- `grep -n 'Challenge.lean' ORGANISATION.md` shows the amended row, and the row still contains
  its original "Leave in place; do not delete or relocate" instruction.
- `bash .claude/scripts/check-task-references.sh` reports no new finding naming `ORGANISATION.md`
  (scoped to this phase's own touched file; any pre-existing finding elsewhere is recorded, not
  fixed here).
- `bash .claude/scripts/verify-touched.sh ORGANISATION.md` runs and its verdict is recorded
  verbatim, including its `__FULL_SWEEP__` classification.

---

### Phase 2: Record the Source-Store Handoff and Close [COMPLETED]

**Goal**: Produce the durable cross-repository handoff record for the three remedies that cannot
be filed here, record the two deliberate non-actions with their reasoning, and discharge this
task's closure verification — confirming in particular that the working-tree snapshot module and
every manifest are byte-unchanged.

**Tasks**:

- [x] Write the implementation summary at
      `specs/999_repin_challenge_lean_comparator_snapshot/summaries/01_repin-challenge-comparator-snapshot-summary.md`,
      carrying a dedicated `## Source-Store Follow-Ups (file in the repository holding the source_dir)`
      section with one entry per item below. Each entry states: the resolved absolute edit target,
      what to change, the measured evidence already in hand, and the verification that closes it.
      - **FU-1 — widen the snapshot step's identifier pattern.** Target:
        `/home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`,
        its `LEAN_IDENT_PATTERN` export. Change `[^\W\d][\w']*` to
        `[^\W\d][\w']*(?:\.[^\W\d][\w']*)*` so a dotted child name no longer harvests as its bare
        parent and collide with it. Measured: a scratchpad copy carrying exactly that pattern took
        `--check` on the pinned manifest from exit `71` (two ambiguity errors, no verdict) to exit
        `65` with a complete eight-identifier drift report, and the lean extension's own
        `test-lean-challenge-snapshot.sh` reported `41 passed, 0 failed, 0 skipped`, exit `0`,
        both before and after the patch. Carry forward that four of those eight findings are
        `variable`-block false positives (FU-3), and that the verdict is ADVISORY ONLY by standing
        ruling, so this strictly improves on a verdict that today conveys nothing at all.
      - **FU-2 — make the observer's verdict observable.** Target:
        `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/run-task-observers.sh`,
        which captures each observer's stdout+stderr to a `mktemp` file and `rm -f`s it unread
        while `lean-challenge-observe.sh` always `exit 0` by written contract — so no `--check`
        verdict has ever reached any reader, for any task. Cheapest shape: fold the captured
        output (or at least the `snapshot_rc` the observer already echoes to stderr) into the
        existing `task_observer_run` event's `detail_json`, which is already assembled and already
        persisted. Record that until this lands, adding any new staleness or elaboration check
        anywhere buys nothing — its verdict would land in the same deleted temp file.
      - **FU-3 — record the two new limitation classes and the shared-path fact in the design
        record.** Target:
        `/home/benjamin/.config/nvim/agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`.
        Add to its "Gate Strength: Advisory Only" ledger (which already lists one
        false-ambiguity defect as an open promotion precondition): the dotted-name collision, and
        the `variable`-block header divergence — the latter as a limitation a textual header
        comparison cannot fix at all, since a pinned header spelling binders explicitly can never
        textually match a live declaration inheriting them from a `variable` block. Add a short
        subsection stating the shared-path overwrite semantics and its consequence, which no
        reader can currently derive from the Manifest Schema section. Companion, core source
        store: state the observer stdout/stderr discard explicitly in
        `docs/guides/creating-extensions.md`'s Post-Task Observers contract, so the next author
        does not write a diagnostic that goes nowhere.
- [x] In the same summary, record the two deliberate non-actions as decisions with their
      reasoning, not as omissions: (i) the working-tree module is left untouched because nothing
      that needs it to elaborate reads it and the next lean4 plan cycle overwrites it regardless;
      (ii) no manifest is `--force` re-pinned because the four genuine drifts restate identical
      mathematical claims against the new class layout, so there is nothing to correct, and a
      forced re-pin would replace a completed task's trust anchor with bytes produced long after
      its implementation.
- [x] Record the structural observation that `lean-plan-compliance-check.sh` joins
      `manifest.project_root` with `manifest.challenge_path` into its must-exist `search_roots`,
      so a shared path contributes whatever the most recent snapshot left in the tree. No
      collision is observed on the current tree (the pinned name sets are disjoint); it is
      recorded as an observation, not a recommendation, and is explicitly out of scope here.
- [x] Run the closure verification below and record each verdict verbatim in the summary,
      including the explicit deferral of the complete gate set to the orchestration close.
- [x] Stage and commit the summary alone, by explicit single-file pathspec, via
      `bash .claude/scripts/git-commit-scoped.sh`.

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:

- `specs/999_repin_challenge_lean_comparator_snapshot/summaries/01_repin-challenge-comparator-snapshot-summary.md`
  - the implementation summary, carrying the source-store follow-up handoff section, the two
  recorded non-actions, and the recorded closure verdicts.

**Verification**:

- `git status --porcelain -- Challenge.lean` is empty, and `git diff --stat -- '*.lean'` is
  empty: no `.lean` file was touched by this task at all, and in particular the working-tree
  snapshot module is byte-unchanged.
- `git status --short` shows only this task's own named files, and `git diff --staged` is
  reviewed before each commit; any foreign uncommitted modification is reported rather than
  staged or dismissed.
- `bash .claude/scripts/validate-artifact.sh specs/999_repin_challenge_lean_comparator_snapshot/summaries/01_repin-challenge-comparator-snapshot-summary.md summary`
  passes — this is the honest covering check for a touched set lying entirely under `specs/**`
  (plan-format.md's `__FULL_SWEEP__` sub-case (a); `suite_selection_select` returned
  `__FULL_SWEEP__` as its entire output for this path at authoring time, and `--only-gate 3,4` is
  not the answer there, `specs/**` being the task-reference lint's own exempt tree by design).
- Scoped touched-path check: `bash .claude/scripts/verify-touched.sh ORGANISATION.md specs/999_repin_challenge_lean_comparator_snapshot/summaries/01_repin-challenge-comparator-snapshot-summary.md`,
  with its verdict and its `__FULL_SWEEP__` classification recorded verbatim.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is **explicitly deferred to the
  orchestration close** under `/orchestrate`, per plan-format.md's batch-aware deferral: this
  phase runs the scoped touched-path check above and states the deferral, and does not invoke an
  independent full battery as its own criterion. A gate red there whose findings name no file
  this task touched is pre-existing and is recorded, not fixed.

---

## Testing & Validation

- [x] No `.lean` file is modified, created, or deleted by this task; `git diff --stat -- '*.lean'`
      is empty across both phases.
- [x] `Challenge.lean` is byte-unchanged and still present at the repository root, neither
      deleted nor relocated.
- [x] No file under `.claude/**` is edited, and no source-store path under
      `/home/benjamin/.config/nvim/agent-system/` is edited or created from this repository.
- [x] No snapshot manifest is created, modified, or `--force` re-pinned; no invocation of
      `lean-challenge-snapshot.sh` in a writing (non-`--dry-run`, non-`--check`) mode occurs.
- [x] ORGANISATION.md's amended row names no task number and carries no record-versioning
      phrasing, per the two deliverable rules.
- [x] The summary's source-store follow-up section names all three items with resolved absolute
      edit-target paths.
- [x] Each phase's commit stages only that phase's own named file, by explicit pathspec.

## Artifacts & Outputs

- `ORGANISATION.md` — amended `Challenge.lean` row (Phase 1).
- `specs/999_repin_challenge_lean_comparator_snapshot/summaries/01_repin-challenge-comparator-snapshot-summary.md`
  — implementation summary carrying the three-item source-store handoff record, the two recorded
  non-actions, and the recorded closure verdicts (Phase 2).
- Two scoped commits, one per phase.
- No new or modified Lean source, no new or modified snapshot manifest, no new check anywhere.

## Rollback/Contingency

Both phases are single-file, additive prose edits under version control, so rollback is a revert
of the two scoped commits and nothing else; no generated surface, manifest, build artifact, or
`.lean` file is involved, so no regeneration is owed on revert. If Phase 1's
`grep -n 'Challenge.lean' ORGANISATION.md` returns anything other than the single expected row —
for instance because a sibling task has already amended it this cycle — the phase stops and
reports rather than editing, and the handoff record in Phase 2 proceeds independently, since it
does not depend on Phase 1's content. If an unexpected foreign commit or foreign uncommitted
modification is observed on this tree, stop and report after checking `git log` to confirm the
work is not this task's own, per the dispatch's concurrency note; do not run
`git-snapshot.sh` in its reverting default mode, and use `--no-revert` if a defensive checkpoint
is wanted at all.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan has no Lean deliverable: it adds, changes, and retires no declaration, and touches no
`.lean` file. The task's substance is tooling behaviour and documentation, and the ten
declarations its stale snapshot names are all already landed and proved in the library. The
marker above is therefore deliberate and the section carries no fenced `lean` block, so the
snapshot step's zero-goal route applies — no Challenge module, no manifest, and no commit is
produced on this plan's behalf.
