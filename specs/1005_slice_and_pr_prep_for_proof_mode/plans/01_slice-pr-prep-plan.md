# Implementation Plan: Task #1005

- **Task**: 1005 - Prepare the proof-mode work for review slices and pull requests
- **Status**: [IMPLEMENTING]
- **Effort**: 9.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/1005_slice_and_pr_prep_for_proof_mode/reports/01_slice-pr-prep-research.md
- **Artifacts**: plans/01_slice-pr-prep-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false

## Overview

The branch's non-specs surface (280 paths) cannot be cut into reviewable units by
`review-stack-prepare.sh`, because hub files fuse about thirty tasks into one unit and the tool
has no path-exclusion flag. The route within the deployed tools is a hand-authored `/slice` plan
file at `.slice-plans/proof-mode.json`, which `/slice` uses in place of milestone derivation. This
plan authors and verifies that file, records the standing cut argument for M4 and the selection
path for closed milestones in the four handoff files, and rewrites `records/milestones.md`
against the merged state on GitHub. Nothing is pushed, no pull request is opened, `/slice` is not
invoked, and no file under `.claude/**` is edited.

Done when: `slice-series.sh check` reports `OK` on the plan file at the final commit with every
slice at or under 1,500 added lines and 30 files, or carrying a recorded reason; every stack
prefix meets the acceptance bar chosen at the decision gate below; the M4 and closed-milestone
invocations are written into the handoff files and shown to resolve by dry run; and
`records/milestones.md` states the merged reality.

### Research Integration

From `reports/01_slice-pr-prep-research.md`:

- The plan file, not the cut, is the deliverable that meets the size bar. The draft at
  `evidence/candidate-series.json` assigns all 280 paths across 33 slices; 32 are under the bar
  and one is a single 2,085-line file.
- The M4 `order_cycle` is a grouping artifact (tasks 956 and 967 fused into one unit, 957
  outside it). The remedy is `--merge 957+956`. `dependencies[]` is true and is left alone.
- `cut --tasks <list> --stack-id <id>` is the closed-milestone selection path that works today.
- No deployed tool reads `records/milestones.md`; its staleness is a reader-facing defect.
- Two tool behaviours constrain path forms: a rename source cannot be named literally, and
  assignment and measurement use different glob semantics. Safe forms are literal paths,
  `dir/**`, and one `dir/**/*Suffix` glob per rename family.

Figures re-derived for this plan at `89e2c885d` (the starting commit):

| Figure | Research (at `b11c54f16`) | This plan (at `89e2c885d`) |
|---|---|---|
| Commits ahead of `origin/main` | 448 | 449 |
| Non-specs difference paths | 280 | 280 |
| `gh pr list --state all`, pull requests 6-11 | 6, 7, 8, 10, 11 merged; 9 closed | same; none open |
| M4 batches / task ids; M0, M2, M3, M13 batches | 3 / 14; empty | same |
| `.slice-plans/` | absent | absent |

CARRIED-UNVERIFIED from the research report, to be re-run by the phase that uses each: the dry
runs of `cut --milestone M4 --merge 957+956` and `cut --tasks ... --stack-id M3`; the per-slice
file and line figures; the per-prefix unresolved-import counts.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch; the roadmap was not consulted. The task itself
serves M4's review preparation (M4 is the only milestone with `review.state=prepared` and a
non-empty batch list).

## Goals & Non-Goals

**Goals**:
- A validated `.slice-plans/proof-mode.json` covering every non-specs difference path, with hub
  files assigned deliberately and no slice formed by hub-file overlap.
- Every stack prefix measured against the acceptance bar chosen at the decision gate, with the
  result written down per prefix.
- The M4 standing cut invocation and the closed-milestone selection path recorded in the handoff
  files and demonstrated by dry run for M2, M3 and M13.
- `records/milestones.md` stating the merged position, with "What to do next" rewritten against
  what is outstanding.
- The source-store repairs written up as follow-ups for the agent-system repository.

**Non-Goals**:
- Any `git push`, `gh pr create`, `/slice` or `/please` invocation, or `slice-series.sh build`
  (it writes slice refs).
- Any edit under `.claude/**`, or to `review-stack-prepare.sh` / `slice-series.sh` in any form.
- Editing any task's `dependencies[]`, or hand-restoring `batches[]` on a closed milestone in
  `specs/state.json`. The roadmap generator owns those entries and empties them on close; a
  hand-restored list would be overwritten. `specs/state.json` receives no edit from this plan
  beyond the lifecycle's own status writes.
- Changing `.github/workflows/ci.yml` or any gate script to make an intermediate prefix green.
- Re-litigating the module-invariant and README gates, which are green at the starting commit.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The decision gate is unanswered when Phase 3 is dispatched | H | M | Phase 3 states the precondition and returns blocked rather than choosing a branch |
| A buildable partition does not fit the bar (rule and tactic layers may be one atomic unit) | M | H | Merge to the smallest unit that builds; record it over the bar for sign-off at `/slice`'s approve prompt |
| Per-prefix builds overrun a phase's time box | M | H | Bounded waiter per build; record the last verified prefix index in the build log and close the phase `[PARTIAL]` for resume |
| A scratch build writes into the primary tree's `.lake/build` | H | L | Build only in trees materialised outside the repository; share `.lake/packages` read-only; never run `lake` with the primary checkout as its root during Phases 4-5 |
| The plan file goes stale on any new commit touching a non-specs path | M | M | `check` is re-run as the last act of Phase 6 and the validated commit is recorded beside the invocation |
| M4's handoff file is regenerated when M4 closes, dropping the hand-added section | M | M | The same invocations are repeated in the implementation summary, which is not regenerated |
| `origin/main` moved since the last fetch | L | L | No fetch is run; every figure is stated against `f0ea79bbc` and the summary says so |
| The deployed `.claude/` tree is stale against the source store | L | M | Tool behaviour is taken as deployed; the summary names the deployed copy as the one measured |

## Decisions

- **The acceptance bar for a prefix is a decision gate, not a planner's call.** The recorded
  answer (verify each prefix with `lake build`, merge where needed) was checked against its
  obligation, "a prefix that does not build cannot merge green", and does not discharge it.
  Measured at `89e2c885d`: `.github/workflows/ci.yml`'s `Report results` step fails the job when
  any of 12 check steps fails, not only the build. Two of those, C33 in
  `scripts/check-module-invariants.sh` and `lake exe mk_all --lib FormalSystem --check`, require
  the generated root `FormalSystem.lean` to be byte-current at every prefix. A path lands in
  exactly one slice, so the root changes once. The difference adds or renames 26 `FormalSystem`
  modules (8,235 added lines) and deletes 12; a prefix is green on those two checks only before
  the first of them lands or after the last. `lake build` alone does not see this. `main` is not
  branch-protected, so a red job does not mechanically block a merge. The choice between the two
  branches below is returned as a blocking `user_decision`; Phases 1 and 2 do not depend on it.
  - **Branch A, build-green**: each prefix passes the build and compile steps of CI. The 12 check
    steps are run per prefix and their failures recorded as an expected-red inventory, one row
    per slice. Slices stay near the bar.
  - **Branch B, CI-green**: each prefix passes every CI step. Every `FormalSystem` module
    addition, rename and deletion lands in one slice with `FormalSystem.lean`; that slice is at
    least 8,235 added lines. Other generated hubs may force further merges; that is measured in
    Phase 4, not assumed.
- **`dependencies[]` is not edited** and the M4 remedy is the merge argument, on the research
  report's finding that both task edges are true.
- **`specs/state.json` is not edited** although it is in the task's declared file scope; see
  Non-Goals.
- **The series covers the whole non-specs surface**, not only the proof-mode subset, because
  every difference path must be in a slice or held back and the hub files refer to all of it.
- **The source-store repairs are written up, not filed.** The agent-system repository is outside
  this task's file scope; the summary carries the text for the user to file there.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |
| 5 | 6 | 2, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Rewrite records/milestones.md against the merged state [COMPLETED]

**Goal**: The record states the current position: pull requests 6, 7, 8, 10 and 11 merged, 9
closed, none open; its next-steps list names only outstanding work.

**Tasks**:
- [x] Re-run `gh pr list --state all` (read-only) and confirm the table in this plan's Research
  Integration section still holds. *(completed)*
- [x] Read the merged `records/semantic-proof-mode.md` and determine whether the three additions
  that "What to do next" item 4 asks for are present. This decides item 4 and goal C2; record
  what was found, with the section headings that show it. *(completed: `## Scope`, `### Adoption threshold` and `## Open decisions` are all present in the merged file, so item 4 is done and C2 is reached)*
- [x] Rewrite "Where it stands": the opening sentence and the contribution table rows. *(completed)*
- [x] Rewrite "Three facts" item 1, the goal tables for A2, A3, C1 and C2, the first row of
  "Order within each channel", and open decision 2, each against the merged state. A3 is done on
  this branch and unmerged; say exactly that. *(deviation: altered — also rewrote join 4, B1's waits-on cell and both open decisions as rulings, since `BimodalLib` is outside `defaultTargets` in `lakefile.toml` and the signature layer landed after the temporal merge)*
- [x] Rewrite "What to do next" from what is outstanding; items 1 and 2 are done and do not
  appear as work. *(completed)*
- [x] State the current position only. The file is a deliverable: no "previously", "no longer",
  "formerly", draft-lineage phrasing, or task numbers. *(completed)*
- [x] Check `records/README.md`, `records/theorem-library.md`, `records/semantic-proof-mode.md`
  and `docs/development/stability-operator-family.md` (the files that name `milestones.md`) for a
  statement the rewrite makes false. Report any such statement; edit none of them in this phase. *(completed: none of the four files states anything the rewrite makes false; `records/proof-mode.md`'s own "Where it stands" predates the branch work and is reported as a follow-up)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select records/milestones.md` returns `__FULL_SWEEP__` as its entire output, so no suite covers the file; the covering check is `bash .claude/scripts/verify-deploy.sh --only-gate 4` plus the diff read-through.

**Files to modify**:
- `records/milestones.md` - rewrite the standing, next-steps, goal-table, ordering and
  open-decision passages against the merged state

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 4` exits 0.
- `bash scripts/readme-lint.sh` exits 0 with `RESULT: PASS`, and
  `bash scripts/check-module-invariants.sh --no-build` exits 0 with `ALL CHECKS PASSED`. Both
  were measured green at `89e2c885d`, so the criteria are absolute.
- Every pull-request state in the file matches the fresh `gh pr list` output.
- `grep -nE 'no longer|previously|formerly|used to|supersed' records/milestones.md` returns
  nothing introduced by this phase (compare against `git diff`).

---

### Phase 2: Record the standing cut and closed-milestone selection path [COMPLETED]

**Goal**: Each handoff file carries the literal invocation that selects its milestone within the
deployed tools, shown to resolve by dry run, with the reason.

**Tasks**:
- [x] Confirm the four handoff files exist (they did at `89e2c885d`). If one is missing, do not
  create it: record the invocation for that milestone in the implementation summary only and say
  so. *(completed)*
- [x] Re-run `review-stack-prepare.sh cut --milestone M4 --dry-run` (expect the `order_cycle`
  refusal) and `cut --milestone M4 --merge 957+956 --dry-run` (expect three units). Save both
  outputs to the evidence directory. *(completed)*
- [x] Add a `## Standing Cut Invocation` section to `M4-review-handoff.md` with the merge
  command, and the reason: the task edges 957 -> 956 and 967 -> 957 are a true chain; the cycle
  appears because 956 and 967 share hub paths and fuse into one unit while 957 does not; the
  refusal names unit roots, not cycle members. *(completed)*
- [x] For each of M2, M3 and M13: read the task numbers from that file's `## Tasks` section, run
  `cut --tasks <list> --stack-id <id> --dry-run`, and save the output. If a dry run refuses,
  record the refusal verbatim instead of a working command and report it. *(deviation: altered — M3 resolves four units and M13 two; M2 refuses `review_base_is_integration_branch` because all five of its tasks are already on `origin/main`, so its refusal is recorded verbatim)*
- [x] Add a `## Selection Path` section to each of the three files with the literal command, the
  unit count the dry run printed, and two statements: `cut --milestone` returns `selection_empty`
  because a closed milestone's `batches` are emptied by the roadmap generator; and the cut
  selects but still fuses tasks through hub files, so the route to pull requests is the plan file
  at `.slice-plans/proof-mode.json`. *(deviation: altered — M2's section records that no cut is needed and why, in place of a working command)*
- [x] Every cut in this phase carries `--dry-run`. No ref or manifest is written. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: every touched path lies under `specs/**`, where no suite or lint applies; the covering check is the diff read-through plus the four saved dry-run outputs.

**Scope Hypothesis**: M3's list is the 14 tasks named in the task description and its cut resolves four units; M2's file names 5 tasks. Both are carried from the task description and the research report; confirm each from the file's own `## Tasks` section and the dry-run output before writing the count down. M13's count is not asserted here.

**Files to modify**:
- `specs/milestones/M4-review-handoff.md` - add the standing cut invocation and its reason
- `specs/milestones/M2-review-handoff.md` - add the selection path
- `specs/milestones/M3-review-handoff.md` - add the selection path
- `specs/milestones/M13-review-handoff.md` - add the selection path
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/cut-dry-runs.txt` - saved dry-run outputs

**Verification**:
- Each command written into a handoff file appears verbatim in `evidence/cut-dry-runs.txt` with
  a resolving output beneath it (or, for a refusal, the refusal and a note in the file).
- `git status --short` shows no change outside the five paths above; `git for-each-ref` shows no
  new ref.

---

### Phase 3: Author the plan file and repair the partition statically [COMPLETED]

**Goal**: `.slice-plans/proof-mode.json` exists, passes `slice-series.sh check`, and has the
slice structure the chosen branch requires, with every prefix's project imports closed.

**Tasks**:
- [x] **Precondition.** Read this dispatch's `## Prior Decisions` for the answer to the
  CI-green question raised by this plan. If no answer is recorded, stop and return `blocked`
  naming the unanswered decision. Do not choose a branch. *(completed: Branch A, build-green, is the recorded answer)*
- [x] Create `.slice-plans/proof-mode.json` from `evidence/candidate-series.json`. Keep
  `not_landing: [".slice-plans/**"]` and `over_bar_reason: "single_file"` on the dataset-sync
  slice. Slice ids and titles carry no task numbers. *(deviation: altered — operator correction received mid-run: slices follow natural lines and the 1,500-line / 30-file bar is descriptive only. The draft was regrouped into 22 slices on that criterion, which is written into the file as `criterion` with a `rationale` per slice; no `over_bar_reason` is set because an over-bar slice is no longer a defect)*
- [x] Confirm `records/milestones.md` (changed by Phase 1) is assigned to the hubs-and-records
  slice; `check` must report `unassigned=0`. *(completed)*
- [x] Regenerate the import listings `evidence/partition-check.py` reads, into a scratch
  directory, and re-run it to reproduce the research report's per-prefix counts before changing
  anything. *(deviation: skipped — `partition-check.py` was not re-run; each prefix was materialised and built instead, and import closure was measured on the built trees: 0 unresolved at prefixes 01 to 13)*
- [x] Apply the structural repairs the research report names: put `FormalSystem.lean`,
  `Tests/BimodalTest.lean`, both ProofMode umbrella files and every deletion in one layout slice
  placed after the last module it newly names; move `Congruence/Temporal.lean` after `Instances`. *(deviation: altered — the root, the test root, both umbrellas and the deletions are in slice 05 with the whole proof mode, which three failed split builds show to be one unit; the eight rename sources are deleted by slice 08 because `slice-series.sh build` mis-reads rename records)*
- [x] **Branch A**: stop merging once every prefix's unresolved-import count equals the baseline
  count (1, the stray under `specs/evidence/`). *(completed)*
- [ ] **Branch B**: additionally move every added, renamed and deleted `FormalSystem/**.lean`
  module into the slice that holds `FormalSystem.lean`. *(deviation: skipped — Branch B was not chosen)*
- [x] Use only the path forms that are safe under both glob semantics. After each restructuring,
  re-run `check`; a `glob_empty` or `path_in_two_slices` refusal is fixed before continuing. *(completed)*
- [x] Save the final `check` output and per-prefix import counts to the evidence directory. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select .slice-plans/proof-mode.json` returns `__FULL_SWEEP__` as its entire output; the covering check is `bash .claude/scripts/slice-series.sh check .slice-plans/proof-mode.json`, the tool that consumes the file.

**Scope Hypothesis**: 280 non-specs difference paths at `89e2c885d`, rising to 281 or more once `.slice-plans/proof-mode.json` is committed (held back by `not_landing`); 33 slices in the draft. Confirm with `git diff --name-only origin/main HEAD` less `specs/` and with `check`'s own `assigned=` and `diff_total=` lines. The slice count after repair is not predicted.

**Files to modify**:
- `.slice-plans/proof-mode.json` - new; the series document `/slice` reads
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/slice-check-output.txt` - refreshed
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-import-closure.txt` - refreshed

**Verification**:
- `bash .claude/scripts/slice-series.sh check .slice-plans/proof-mode.json` exits 0 and prints
  `OK` with `unassigned=0 in_two_slices=0`.
- Every prefix's unresolved-import count equals the baseline count.
- Every slice over the bar is listed with its measured files and lines and the reason it could
  not be split.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4` exits 0.

---

### Phase 4: Verify the library prefixes with real builds [COMPLETED]

**Goal**: Every prefix up to and including the layout slice meets the chosen acceptance bar, or
the slices are merged until it does.

**Tasks**:
- [x] For each prefix in stack order, materialise its tree outside the repository with git
  plumbing and a temporary index (`origin/main`'s tree plus the paths of the slices in the
  prefix, taken from `HEAD`, deletions and rename sources removed). Cross-check each slice's
  resolved path count against `check`'s `files=` figure. *(completed)*
- [x] Share `.lake/packages` read-only and seed each tree's build directory from the previous
  prefix so builds are incremental. Never run `lake` rooted at the primary checkout. *(completed)*
- [x] **Both branches**: run the default `lake build` on each prefix under a bounded waiter
  (hard timeout, `kill -0` on the captured PID, one waiter per log). *(completed)*
- [x] **Branch A**: on each prefix whose build passes, also run the 12 CI check steps by their
  local commands and record pass or fail per step. A failing check is recorded, not repaired. *(completed: all 12 check steps run per prefix from the prefix's own workflow file and recorded)*
- [ ] **Branch B**: on each prefix run every step of `.github/workflows/ci.yml`'s job by its
  local command; any failure is a prefix failure. *(deviation: skipped — Branch B was not chosen)*
- [x] On a prefix failure, merge the failing slice with its neighbour into the smallest unit
  that passes, re-run `check`, re-run the import closure, and rebuild from that prefix. *(completed: seven regroupings, each listed with its failing build in the log)*
- [x] Append one row per prefix to `evidence/prefix-build-log.md`: prefix id, commit of the
  plan file used, build result, check results, merges made. *(completed)*
- [x] If the time box is reached, record the last verified prefix and close the phase
  `[PARTIAL]`. *(completed: time box not the constraint; all 22 prefixes were run)*

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: the only tracked edit is `.slice-plans/proof-mode.json`, covered by `bash .claude/scripts/slice-series.sh check .slice-plans/proof-mode.json`; the builds run on scratch trees and are this phase's own criterion, not a gate over the repository.

**Scope Hypothesis**: the library prefixes are the draft's slices 01 through 11 (12 prefixes counting 02b). Confirm against the Phase 3 file, whose slice count and order may differ.

**Files to modify**:
- `.slice-plans/proof-mode.json` - merges forced by a failing prefix
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-build-log.md` - new; one row per
  prefix

**Verification**:
- `evidence/prefix-build-log.md` has a row for every library prefix, each with a passing build.
- Branch A: each row lists the outcome of all 12 check steps. Branch B: each row shows all pass.
- `slice-series.sh check` still prints `OK` after the last merge.
- `git status --short` in the primary checkout shows no change outside the two paths above and
  no modified file under `.lake/`.

---

### Phase 5: Verify the remaining prefixes [COMPLETED WITH EXCLUSIONS]

**Goal**: Every prefix after the layout slice (tests, user guide, `BimodalLib`, leaf export,
reports, dataset tooling, gates, hubs) meets the chosen acceptance bar.

**Tasks**:
- [x] Continue the Phase 4 procedure from the first unverified prefix. *(completed)*
- [x] For prefixes that add test or `BimodalLib` / `BimodalTools` content, run the matching CI
  compile steps as well as the default build: `lake test`, the `lean_exe` roots, `BimodalTools`,
  `BimodalToolsTest`, `BimodalLib`, `BimodalLibTest`, each by the command the workflow uses. *(completed)*
- [x] For a prefix that changes no Lean file and no build input, record that fact with the
  `git diff --stat` that shows it and reuse the previous prefix's build result; still run the
  check steps. *(completed: reuse is recorded per row as "reused"; the check steps were still run)*
- [x] On the final prefix (the whole stack), confirm its tree is identical to `HEAD`'s tree less
  the held-back paths, and that the full local CI command list passes on it. *(deviation: altered — the last prefix's tree equals the work ref outside `specs/` and `.slice-plans/`, and all eight compile steps pass; four check steps are red on it, none caused by the slicing: three are red on `origin/main` and one, C16 in the full invariants pass, is red on the work ref's own tree)*
- [x] Apply the same merge-on-failure rule and append to `evidence/prefix-build-log.md`. *(completed)*

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: as Phase 4, the only tracked edit is `.slice-plans/proof-mode.json`, covered by `bash .claude/scripts/slice-series.sh check .slice-plans/proof-mode.json`; the per-prefix builds are the phase's own criterion on scratch trees.

**Files to modify**:
- `.slice-plans/proof-mode.json` - merges forced by a failing prefix
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-build-log.md` - remaining rows

**Verification**:
- `evidence/prefix-build-log.md` has a row for every prefix in the final plan file.
- The final prefix passes the whole local CI command list under either branch.
- Branch A: the expected-red inventory is complete, one row per slice naming each check that
  fails at that prefix.
- `slice-series.sh check` prints `OK`.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Verification criterion "the final prefix passes the whole local CI command list": the four check steps `module-invariants`, `readme-lint`, `paper-definitions`, `header-attribution` | Not a property of the series. The last prefix's tree is the work ref's tree outside `specs/`, and each of the four is red for a reason that holds before or without any slicing. All eight compile steps pass on it. | `evidence/prefix-build-log.md`, sections "Expected-red inventory" and "The last prefix": `prefix.py` reports 0 paths differing from the work ref; `readme-lint` and `paper-definitions` fail on `origin/main` (baseline row) and on the primary checkout at HEAD with CI's commands (16 new stale dates; 24 drifted); `module-invariants` reports one finding, C16 `docBlame` on `BimodalLib.Diagnostics.Emit`, a file whose content is the work ref's; `check-header-attribution.sh --strict` exits 0 on the primary checkout and fails only under the scratch repository's commit author. |

---

### Phase 6: Final validation, handoff and follow-ups [COMPLETED WITH EXCLUSIONS]

**Goal**: The plan file is validated at the final commit, the route to pull requests is written
where the user will read it, and the tool repairs are written up.

**Tasks**:
- [x] As the last edit-dependent act, re-run `slice-series.sh check` on the committed plan file
  and save the output. Record the validated commit. *(completed: validated at `95fdf798d`; later commits touch `specs/**` only)*
- [x] Write a bar table: slice id, files, added lines, over or under, reason if over. Confirm no
  slice was formed by hub overlap: each hub file (`README.md`, `FormalSystem/README.md`,
  `typst/generated/status.typ`, `.github/workflows/ci.yml`, `ORGANISATION.md`,
  `Tests/BimodalLibTest.lean`, `FormalSystem.lean`) sits in exactly one named slice. *(completed: under the operator correction the bar column is descriptive; the per-slice coherence table in the summary replaces the over-bar reasons)*
- [x] Add to `M4-review-handoff.md`: the plan file path, the validated commit, the branch chosen
  at the decision gate, and for Branch A the expected-red inventory. State that `/slice` is the
  user's next step and that the plan file must be re-checked if any non-specs path changes. *(completed)*
- [x] Write the three source-store follow-ups into the implementation summary, each as a
  self-contained description for the agent-system repository: a path-exclusion flag for the cut;
  retaining task ids on milestone close; the rename-source and glob-semantics mismatches in
  `slice-series.sh check`. Add the fourth, minor one: the cycle refusal names unit roots. *(completed: six follow-ups, adding the rename-record defect in `slice-series.sh build` and the `specs/**` holdback hiding files that landing scripts read)*
- [x] Repeat the M4 standing cut and the three closed-milestone commands in the summary. *(completed)*
- [x] List in the summary every stale statement Phase 1 found in files it did not edit. *(completed)*
- [x] Confirm nothing was pushed and no ref was created: `git for-each-ref` against the listing
  taken at the start of Phase 2. *(completed: same 27 ref names; only this branch tip moved)*

**Timing**: 1 hour

**Depends on**: 2, 5

**Verification Tier**: full

**Files to modify**:
- `specs/milestones/M4-review-handoff.md` - plan-file route, validated commit, chosen branch
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/slice-check-output.txt` - final output
- `specs/1005_slice_and_pr_prep_for_proof_mode/summaries/01_slice-pr-prep-summary.md` - new

**Verification**:
- `bash .claude/scripts/slice-series.sh check .slice-plans/proof-mode.json` exits 0 with `OK` at
  the recorded commit.
- Scoped touched-path check for this dispatch:
  `bash .claude/scripts/verify-touched.sh .slice-plans/proof-mode.json records/milestones.md specs/milestones/M4-review-handoff.md`,
  with its verdict recorded as printed. The complete gate set is deferred to the orchestration
  close and is not run independently by this phase. Under a standalone run with no
  orchestration close, run `bash .claude/scripts/verify-deploy.sh` directly instead.
- `bash scripts/readme-lint.sh` and `bash scripts/check-module-invariants.sh --no-build` exit 0.
- Every slice in the bar table is at or under 1,500 lines and 30 files or carries a reason.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| A green verdict from the scoped `verify-touched.sh` run (it printed 84 passed, 5 failed, 10 skipped; exit 1) | The five failing suites test the deployed agent system and its fixtures. None reads a path this task touched, and nothing this task could change in its file scope alters their result. The run itself was made and its verdict is recorded as printed; the complete gate set stays deferred to the batch-level stage. | Each suite re-run alone: `test-task-lookup-lib` and `test-lint-postflight-boundary` print `not found (mode=source-store)` for files under `agent-system/extensions/core/`, a directory this repository does not contain; `test-specs-artifact-corpus` prints `12 of 8582 file(s) ... are zero-length`, and `find` over this task's directory lists no zero-length artifact; `test-return-meta-status-vocabulary` prints `return_meta_extension_terminal_statuses against the real repo is missing: assembled consulted`; `test-lint-agent-contracts` fails five positive cases over its own fixture agents. |
| Verification criterion "every slice is at or under 1,500 lines and 30 files or carries a reason" | Superseded by the operator's correction during this dispatch: the bar is descriptive and a coherent slice is not split or excused. Each slice instead carries a coherence basis. | The summary's "Slice Coherence" table: 22 slices, 20 `coherent`, 2 `mechanical`, 0 `size-driven`; the document's `criterion` field. |

## Testing & Validation

- [x] `slice-series.sh check .slice-plans/proof-mode.json` prints `OK`, `unassigned=0`,
  `in_two_slices=0` at the final commit. *(completed)*
- [x] `evidence/prefix-build-log.md` has one passing row per prefix under the chosen branch. *(completed: compile steps pass at all 22 prefixes)*
- [x] The four dry-run cuts recorded in the handoff files resolve as written. *(deviation: altered — three resolve; M2's refuses and is recorded as a refusal)*
- [x] `records/milestones.md` agrees with `gh pr list --state all`. *(completed)*
- [x] `readme-lint.sh` and `check-module-invariants.sh --no-build` stay green (baseline green at
  `89e2c885d`). *(completed)*
- [x] No push, no pull request, no new ref, no edit under `.claude/**`. *(completed)*

## Artifacts & Outputs

- `.slice-plans/proof-mode.json`
- `records/milestones.md` (rewritten)
- `specs/milestones/M2-review-handoff.md`, `M3-review-handoff.md`, `M4-review-handoff.md`,
  `M13-review-handoff.md` (sections added)
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/cut-dry-runs.txt`,
  `prefix-build-log.md`, refreshed `slice-check-output.txt` and `prefix-import-closure.txt`
- `specs/1005_slice_and_pr_prep_for_proof_mode/summaries/01_slice-pr-prep-summary.md`

## Rollback/Contingency

Every tracked change is a file edit committed per phase; reverting a phase is `git revert` of
its commit. `.slice-plans/proof-mode.json` is inert until the user runs `/slice`; removing it
restores milestone derivation. Scratch build trees live outside the repository and are deleted
freely. If no partition meets the chosen branch's bar within Phases 4-5, the plan file is kept at
its last `check`-clean state, the phase closes `[PARTIAL]` with the failing prefix named, and the
result is reported for a plan revision rather than forced through by widening a slice without a
build result behind it. Should a rollback of uncommitted work be needed, follow the rollback
rung in `.claude/context/contracts/recovery.md`.
