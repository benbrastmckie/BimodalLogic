# Implementation Summary: Task #999

- **Task**: 999 - Re-pin the stale Challenge.lean Comparator snapshot against the connective signature layer, and decide how a non-elaborating snapshot gets detected
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T21:40:00-08:00
- **Completed**: 2026-11-26T21:52:00-08:00
- **Effort**: ~20 minutes
- **Dependencies**: None
- **Artifacts**: plans/01_repin-challenge-comparator-snapshot.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Both of the task's decision questions were answered in the negative by research and are
discharged here as documentation rather than repair: re-pinning is not an available operation,
and no new elaboration or staleness check belongs anywhere in this repository. The stale
working-tree `Challenge.lean` is documented residue, not a defect. Accordingly this task touched
no `.lean` file, created and modified no snapshot manifest, ran no Lean build, and added no check:
its one in-repository deliverable is an `ORGANISATION.md` amendment converting an apparent defect
into a documented residue, plus the durable cross-repository handoff record below for the three
remedies whose edit targets resolve under the agent-system source store.

## What Changed

- `ORGANISATION.md` — extended the `Challenge.lean` row of the `## Everything else` table (one
  row, one line, the file's only occurrence of that path) with the four facts a future reviewer
  needs: the module name is a fixed default of the snapshot step so the one root path is rewritten
  by every lean4 plan cycle; the authoritative artifact for any one snapshot is the commit that
  snapshot's own manifest pins, not the working copy; the working copy is therefore expected to be
  stale and expected **not** to elaborate, with `lake env lean Challenge.lean` reporting errors
  being the documented normal state rather than a defect to repair; and nothing reads the working
  copy — the `--check` comparison takes its anchor from the manifest's pinned commit and excludes
  that path by design and starts no Lean process, no Lake root reaches the module, and no CI step
  reads its contents. The pre-existing sentences on the pinning, the non-Lake-root status, and the
  intentional `sorry` bodies are retained, and the closing instruction is retained and extended to
  "do not hand-edit, delete or relocate".
- No Lean source changed. No theorem, lemma, definition, or instance was added, altered, or
  retired; no `sorry` was introduced or discharged; no axiom was added. `git diff --stat -- '*.lean'`
  is empty across both phases, and `Challenge.lean` itself is byte-unchanged.

## Source-Store Follow-Ups (file in the repository holding the source_dir)

These three remedies are the task's real findings, and none of them can be filed here: every edit
target resolves under this repository's declared `source_dir` values
(`/home/benjamin/.config/nvim/agent-system/extensions/{lean,core}`), so per
`source-store-deploy-boundary.md`'s Task Siting subsection each must be filed as a task in the
repository whose own filesystem holds that path. All four target files were confirmed present on
disk at authoring time.

### FU-1 — widen the snapshot step's identifier pattern

- **Edit target**: `/home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`,
  its `LEAN_IDENT_PATTERN` export (line 227 at authoring time, confirmed reading
  `export LEAN_IDENT_PATTERN="[^\W\d][\w']*"`; the pattern is consumed by three separate embedded
  Python stages, at lines 309, 474 and 603, all of which read the one exported variable).
- **What to change**: `[^\W\d][\w']*` to `[^\W\d][\w']*(?:\.[^\W\d][\w']*)*`, so a dotted child
  name no longer harvests as its bare parent and then collides with it.
- **Measured evidence already in hand**: a scratchpad copy carrying exactly that pattern took
  `--check` against the pinned manifest from exit `71` (two ambiguity errors, no verdict at all)
  to exit `65` with a complete eight-identifier drift report. The lean extension's own
  `test-lean-challenge-snapshot.sh` reported `41 passed, 0 failed, 0 skipped`, exit `0`, both
  before and after the patch.
- **Carry forward**: four of those eight findings are `variable`-block false positives (see FU-3),
  and the verdict is ADVISORY ONLY by standing ruling — so this strictly improves on a verdict
  that today conveys nothing whatsoever.
- **Verification that closes it**: `test-lean-challenge-snapshot.sh` still green, and `--check`
  against an existing pinned manifest reaching a reported verdict rather than exit `71`.

### FU-2 — make the observer's verdict observable

- **Edit target**: `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/run-task-observers.sh`.
- **What to change**: it captures each observer's stdout and stderr to a `mktemp` file and
  `rm -f`s that file unread, while `lean-challenge-observe.sh` always exits `0` by written
  contract. The consequence is that no `--check` verdict has ever reached any reader, for any
  task. Cheapest shape: fold the captured output — or at minimum the `snapshot_rc` the observer
  already echoes to stderr — into the existing `task_observer_run` event's `detail_json`, which is
  already assembled and already persisted.
- **Why it gates the others**: until this lands, adding any new staleness or elaboration check
  anywhere buys nothing, because its verdict would land in the same deleted temp file. This is the
  load-bearing reason the task's second decision question is answered "no check belongs anywhere"
  rather than "add one".
- **Verification that closes it**: after a lean4 task reaches its `planned` resting status, the
  observer's exit code or captured output is readable from `specs/events.jsonl`'s
  `task_observer_run` record.

### FU-3 — record the two new limitation classes and the shared-path fact in the design record

- **Edit target**: `/home/benjamin/.config/nvim/agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`.
- **What to change**: add to its "Gate Strength: Advisory Only" ledger — which already lists one
  false-ambiguity defect as an open promotion precondition — both the dotted-name collision
  (FU-1) and the `variable`-block header divergence. The latter belongs there as a limitation a
  textual header comparison cannot fix at all: a pinned header that spells its binders explicitly
  can never textually match a live declaration that inherits them from a `variable` block. Add a
  short subsection stating the shared-path overwrite semantics and its consequence, which no
  reader can currently derive from the Manifest Schema section.
- **Companion edit, core source store**:
  `/home/benjamin/.config/nvim/agent-system/extensions/core/docs/guides/creating-extensions.md`,
  its Post-Task Observers contract — state the observer stdout/stderr discard explicitly, so the
  next author does not write a diagnostic that goes nowhere.
- **Verification that closes it**: the ledger names both classes, and the shared-path subsection
  is derivable by a reader who has only that document.

## Decisions

Two deliberate non-actions, recorded as decisions with their reasoning rather than as omissions:

- **The working-tree snapshot module is left untouched.** Nothing that needs it to elaborate ever
  reads it: `do_check` retrieves its anchor from `git show <manifest.commit>:<path>` and
  explicitly `continue`s past the working-tree copy when scanning the current tree, performing no
  elaboration at all (regex header extraction, comment and whitespace normalisation, string
  equality). The premise that the stale file breaks the `--check` comparison is therefore false.
  And because `CHALLENGE_MODULE="Challenge"` is a hardcoded default that the observer never
  overrides, the next lean4 plan cycle overwrites that one root path regardless — any hand-repair
  is erased by construction, which is why no repair phase was planned.
- **No manifest is `--force` re-pinned.** No pinned statement was weakened: `release`/`trigger` are
  definitionally the pinned terms modulo a namespace move, and `[HasBot L]` is a *parameter* of
  `BotClause` rather than an added hypothesis. The four genuine drifts restate identical
  mathematical claims against the new class layout, so there is nothing to correct — and
  `plan-compliance.md` names a quiet re-pin to match the implementation as one of the two
  laundering moves it exists to catch. A forced re-pin would replace a completed task's trust
  anchor with bytes produced long after its implementation.

A third decision, on the task's own second question: **no new elaboration or staleness check is
added anywhere in this repository.** The elaboration check already exists (`--compile`), already
catches this exact file, and is accepted only together with `--dry-run`, making it structurally
unreachable on the writing path. More decisively, the module *did* compile at pin time — the
connective signature refactor landed roughly twenty hours later — so a pin-time gate would not
have caught this. And per FU-2, any new check's verdict would be discarded unread.

## Plan Deviations

- **Phase 1 / Phase 2 phase-end full `lake build` gate** altered: discharged as vacuous rather
  than run. The lean implementation agent's generic phase-end gate mandates a full-library
  `lake build`, but this task touches no `.lean` file, no Lean source, and no Lake root, and the
  plan's non-goals exclude any Lean build outright. The covering checks are the scoped tiers
  recorded under `## Verification`, per the dispatch's batch gate deferral directive. No build was
  started, so none could pass or fail.
- Otherwise the implementation followed the plan. Both phases' scope hypotheses held exactly as
  stated, and no phase was skipped, widened, or deferred.

## Verification

- Build: N/A — no `.lean` file was modified, created, or deleted, so no Lean build is owed. The
  staged set touches no `.lean` file, so `.githooks/pre-commit`'s line-count gate is a no-op by
  its own documented trigger condition and no `typst/generated/status.typ` regeneration is owed.
- Sorry count: 0 introduced (no Lean source changed).
- Vacuous count: 0 (no Lean source changed).
- Axiom count: unchanged (no Lean source changed).
- Tests: N/A for Lean; harness suites recorded below.
- Files verified: Yes.

Recorded verdicts, verbatim:

- `git status --porcelain -- Challenge.lean` — empty. `git diff --stat -- '*.lean'` — empty. The
  working-tree snapshot module is byte-unchanged and still present at the repository root,
  neither deleted nor relocated.
- `bash .claude/scripts/check-task-references.sh` — exit `0`,
  `PASS: 0 unexempted task-reference occurrences`. No finding names `ORGANISATION.md`.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4 --skip-unchanged /home/benjamin/Projects/BimodalLogic`
  — exit `0`, `[PASS] task-reference lint reports no findings`, `PASS -- 1 check(s), 0 failure(s)`.
  This is the honest gate subset named by Phase 1's Tier Justification.
- `bash .claude/scripts/verify-touched.sh ORGANISATION.md` — exit `1`. Resolution summary:
  `SELECT: (none)`; the path classified `OWED (fallback set: --cost-class free)` with its owed
  record written to
  `specs/999_repin_challenge_lean_comparator_snapshot/records/full-sweep-owed.jsonl`. The
  classification is the successor to the `__FULL_SWEEP__` collapse the plan recorded at authoring
  time: no suite covers `ORGANISATION.md`, and the fallback now runs a declared cost-class subset
  rather than the whole battery. Fallback run result:
  `83 passed, 2 failed (0 expected, 2 NEW), 10 skipped, 95 total`.
- The two reds are `test-deploy-baseline-lib.sh` (`control: a genuinely matching warm-cache entry
  was expected to skip gate 1 but did not`) and `test-orchestrate-batch-gate.sh` (Cases 26, 27 and
  28, all gate-lock mutex observation cases). Both are pre-existing with respect to this task and
  name no file it touched: `grep -c ORGANISATION` returns `0` for each suite, and both concern
  deploy-cache and gate-lock mutex state rather than repository prose. Cases 26-28 failing on
  mutex observation is consistent with running inside a live multi-task `/orchestrate` batch,
  where the mutex they expect to observe is contended by sibling dispatches. Recorded in this
  task's `issues.jsonl`, not fixed: both suites live under `.claude/scripts/tests/`, a deploy
  artifact that this plan's non-goals and `source-store-deploy-boundary.md` both forbid as an edit
  target.
- `bash .claude/scripts/validate-artifact.sh specs/999_repin_challenge_lean_comparator_snapshot/summaries/01_repin-challenge-comparator-snapshot-summary.md summary`
  — exit `0`, `[PASS] summary artifact is valid (0 warning(s))`. This is the honest covering check
  for a touched set lying entirely under `specs/**`.
- `bash .claude/scripts/verify-touched.sh ORGANISATION.md specs/999_repin_challenge_lean_comparator_snapshot/summaries/01_repin-challenge-comparator-snapshot-summary.md`
  — exit `1`. Resolution summary: `SELECT: (none)`; **both** paths classified
  `OWED (fallback set: --cost-class free)`, confirming that no suite covers either of this task's
  two touched files. Fallback run result: `83 passed, 2 failed (0 expected, 2 NEW), 10 skipped,
  95 total` — byte-identical to the Phase 1 run, including the same two failing suite names. That
  stability across two runs separated by this task's own second edit is itself the evidence that
  neither red is caused by this task: adding the summary path to the touched set changed neither
  the count nor the identities.
- **Complete gate set explicitly deferred.** `bash .claude/scripts/verify-deploy.sh` was **not**
  independently run: under this multi-task `/orchestrate` batch it is deferred to the
  orchestration close, per `plan-format.md`'s batch-aware deferral and the dispatch's own batch
  gate directive. The scoped discharges above stand in its place for this task, and the full set
  runs exactly once for the whole batch with its result attributed back by `modified_files`. A
  gate red there whose findings name no file this task touched is pre-existing and is recorded,
  not fixed.

## Impacts

- A future reviewer who notices the root `Challenge.lean` failing to elaborate now finds the
  expected-stale and expected-non-elaborating facts stated at the one place they will look,
  rather than reading the file as a defect and hand-repairing it — a repair the next lean4 plan
  cycle would overwrite regardless.
- No library-facing impact whatsoever: no declaration is added, changed, or retired, so no
  downstream module's available theorems change. The ten declarations the stale snapshot names
  were already landed and proved (`release_iff_forall` and `trigger_iff_forall` in
  `FormalSystem/Semantics/TemporalIntervals.lean`, the two persistence lemmas in
  `FormalSystem/Semantics/TemporalRules.lean`, and the rest in
  `FormalSystem/Semantics/PointTransport.lean`).
- A structural observation, recorded rather than recommended and explicitly out of scope here:
  `lean-plan-compliance-check.sh` joins `manifest.project_root` with `manifest.challenge_path`
  into its must-exist `search_roots`, so a shared path contributes whatever the most recent
  snapshot happened to leave in the tree. No collision is observed on the current tree — the
  pinned name sets are disjoint.

## Follow-ups

- FU-1, FU-2 and FU-3 above, each to be filed as a task in the repository whose filesystem holds
  the relevant `source_dir`. FU-2 is the one that gates the value of any future check: until an
  observer verdict is readable at all, no new gate anywhere can be observed.
- The two harness suite reds recorded under `## Verification` are untriaged with respect to their
  own owners. They are flagged `NEW` against the expected-failure baseline, which is worth a look
  by whoever owns `.claude/scripts/tests/` in the source store; this task could not edit them.

## References

- `specs/999_repin_challenge_lean_comparator_snapshot/plans/01_repin-challenge-comparator-snapshot.md`
- `specs/999_repin_challenge_lean_comparator_snapshot/reports/01_repin-challenge-comparator-snapshot.md`
- `specs/999_repin_challenge_lean_comparator_snapshot/handoffs/` — the Phase 1 handoff record
- `specs/999_repin_challenge_lean_comparator_snapshot/issues.jsonl`
- `specs/999_repin_challenge_lean_comparator_snapshot/records/full-sweep-owed.jsonl`
- `ORGANISATION.md` — the amended `Challenge.lean` row
- `.claude/rules/source-store-deploy-boundary.md` — the Task Siting subsection governing FU-1/2/3
