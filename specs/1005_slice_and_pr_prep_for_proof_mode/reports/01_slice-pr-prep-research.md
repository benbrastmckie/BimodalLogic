# Research Report: Task #1005

**Task**: 1005 - Prepare the proof-mode work for review slices and pull requests
**Started**: 2026-12-01T14:39:14Z
**Completed**: 2026-12-01T14:48:04Z
**Effort**: 4-6 hours of implementation (plan file authoring, per-prefix build verification, record rewrite)
**Dependencies**: None inside this repository; three tool repairs belong to the agent-system source store
**Sources/Inputs**: - Codebase at `b11c54f16` on `dev/m7-ladder-continuation`; `specs/state.json`; `.claude/scripts/review-stack-prepare.sh`, `.claude/scripts/slice-series.sh`, `.claude/commands/slice.md` (deployed copies, read only); `gh pr list` (read only); dry runs of both tools. No web search was needed.
**Artifacts**: - specs/1005_slice_and_pr_prep_for_proof_mode/reports/01_slice-pr-prep-research.md; evidence under specs/1005_slice_and_pr_prep_for_proof_mode/evidence/
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All four blockers in the task description reproduce at `b11c54f16`. Three of the description's supporting claims need correction (see "Corrections to the task description").
- **The route to reviewable units is a hand-authored plan file, not the cut.** `/slice` reads `.slice-plans/<series>.json` and uses it in place of milestone derivation. A draft plan covering all 280 non-specs paths passes `slice-series.sh check`: 33 slices, 32 at or under the 1,500-line / 30-file bar, one over (a single 2,085-line file). The draft is saved as evidence.
- **The draft passes the size bar but not yet buildability.** A per-prefix import check shows 3 to 25 unresolved project imports at most intermediate prefixes. Per-slice buildability has not been tested with `lake build` and is the main open work.
- **The M4 order cycle is an artifact of unit fusion, not a dependency error.** The chain 956 -> 957 -> 967 is acyclic; 956 and 967 are fused into one 30-task unit through hub files while 957 stays outside. `--merge 957+956` resolves it (verified by dry run). `dependencies[]` should not be edited.
- **Closed milestones**: `cut --tasks <list> --stack-id <id>` is the selection path that works today; it resolves but still fuses 30 tasks into one unit, so it selects without making anything reviewable.
- **`records/milestones.md` is stale against GitHub** (pull requests 6, 7, 8, 10, 11 merged; 9 closed; none open). No deployed tool reads it, so the staleness is a reader-facing defect, not a mechanical slicing input.
- `.slice-plans/` is outside the task's declared file scope and needs adding.

## Context & Scope

Researched: the four blockers, the two deployed tools' actual behaviour, and whether a plan can
meet the size bar. Constraints honoured: no deployed script was edited (an instrumented copy ran
from the scratch directory); nothing was pushed; `/slice` was not invoked; only `--dry-run` cuts
and the read-only `slice-series.sh check` were run. No ref, manifest or tracked file outside
this task directory was written.

Re-measured starting position (the description's figures were taken at `293983e8b`; HEAD is now
`b11c54f16`, one task-creation commit later; `origin/main` is `f0ea79bbc` as of the last fetch,
no fetch was run):

| Figure | Description | Re-measured |
|---|---|---|
| Commits ahead of `origin/main` | 446 | 448 |
| Files / insertions, whole diff | 764 / +107,117 | 764 / +107,202 |
| Non-specs surface | 280 files / +36,429 | 280 files / +36,456 |
| `specs/**` paths held back | 480 | 484 |

## Findings

### Blocker 1: the M4 order cycle

`cut --milestone M4 --dry-run` refuses with `order_cycle` naming `999/957/968/997`. Those four
numbers are the union-find **roots** of the four units in the component, not the members of the
cycle. The instrumented run printed the units and their base-of edges:

| Unit root | Member tasks | Base-of edge |
|---|---|---|
| 999 | 30 tasks: 298, 944-956 (less 957), 960, 962-964, 966, 967, 969, 974, 977, 984, 986, 987, 989, 996, 999, 1002 | 957 (because task 967 depends on 957) |
| 957 | 957 | 999 (because task 957 depends on 956) |
| 968 | 968 | 999 |
| 997 | 997 | none |

The cycle is unit 999 <-> unit 957. The underlying task edges are 957 -> 956 and 967 -> 957, a
plain chain. Both are in `specs/state.json` and both are true to how the work was done. The
cycle exists only because 956 and 967 were fused into one unit by `shared_paths` while 957,
whose landing proof names no shared path, was not. Tasks 968 and 997 are bystanders.

Verified remedy: `cut --milestone M4 --merge 957+956 --dry-run` resolves three units (a 31-task
unit, then 968, then 997). The merge argument is the right standing answer for the cut; editing
`dependencies[]` would falsify a true edge to work around a grouping effect.

### Blocker 2: closed milestones carry no task ids

Confirmed: M0, M2, M3 and M13 have `batches: []`. `cut --milestone` on M2, M13 and M0 each
refuses `selection_empty`. `cut --tasks 944,945,946,947,954,955,960,961,962,969,986,1001,1002,1003
--stack-id M3 --dry-run` resolves four units.

From reading `rsp_milestone_task_ids` (not run): it takes the union of `batches[].task_ids` with
no filter on `progress.status`, so a closed milestone that kept its batches would be selectable
by `--milestone`. The emptying happens in the roadmap generator, which is source-store code.

The four handoff files are written by `milestone-review-handoff.sh`, called from
`orchestrate-conclusion-roadmap.sh`. A hand-added section in M4's file is at risk when M4 closes
and the file is regenerated; M2, M3 and M13 are already closed.

### Blocker 3: hub files fuse the stack

Confirmed, with one count corrected: unit 03 of the M3 cut holds **30** tasks, not 29. Nineteen
tasks are pulled in through README.md (13), `.github/workflows/ci.yml` (2),
`typst/generated/status.typ` (2), `ORGANISATION.md` (1) and `Tests/BimodalLibTest.lean` (1).
`review-stack-prepare.sh` has no path-exclusion flag.

The hub files are tiny in the diff, which is why assigning each to one slice costs nothing:

| Hub file | Added lines vs `origin/main` |
|---|---|
| README.md | 3 |
| FormalSystem/README.md | 3 |
| typst/generated/status.typ | 9 |
| .github/workflows/ci.yml | 32 |
| ORGANISATION.md | 1 |
| Tests/BimodalLibTest.lean | 2 |
| FormalSystem.lean (root import list) | 26 |

**The plan-file route.** `.claude/commands/slice.md` STEP 4 lists `<plan_dir>/*.json`; one
document whose `work_ref.name` resolves to the current work ref and whose target matches is used
as the proposal, and milestone derivation is skipped. `plan_dir` is the declared
`slice_plan_dir`, defaulting to `.slice-plans` at the repository root (tracked, not under
`specs/.orchestration/`). `.claude-extensions.json` declares none, so the path is
`.slice-plans/<series_id>.json`. STEP 1's maturity gate currently passes: the candidate is M4
and `milestone_maturity_evaluate` returns `ready`.

**Draft plan, validated.** `evidence/candidate-series.json` assigns every non-specs path.
`slice-series.sh check` output (`evidence/slice-check-output.txt`): `OK`, `assigned=280
unassigned=0 in_two_slices=0`, 484 specs paths held back by the standing rule.

| Group | Slices | Largest (files / lines) |
|---|---|---|
| Syntax, views, supporting theorems, deduction theorems | 01, 02, 02b, 03 | 13 / 1,298 |
| Proof-mode rules and instances (`Theorems/ProofMode`) | 04-08 | 7 / 1,423 |
| Proof-mode tactics and layout removal (`Automation/ProofMode`) | 09-11 | 21 / 1,269 |
| Tests and error-coverage gate | 12, 13, 13b, 14, 15, 16 | 2 / 1,414 |
| User guide | 17 | 20 / 1,322 |
| `BimodalLib` and leaf export | 18-23 | 13 / 1,484 |
| Reports and reference-manual chapter | 24-26 | 4 / 1,320 |
| Dataset tooling (not proof mode) | 27-29 | 1 / 2,085 (over) |
| Gates, CI, root imports, READMEs, records | 30, 31 | 14 / 720 |

Slice 27 is `scripts/sync_dataset_artifacts.py` alone and takes the accepted
`over_bar_reason: "single_file"`. Slices 01-26 are the proof-mode work; 27-31 are the rest of the
branch, included because every difference path must be in a slice or held back.

The description's "roughly 13 slices" was an estimate for the 131-file proof-mode subset. The
whole non-specs surface needs 33 at this bar.

**Buildability is not established.** The draft orders slices along the import graph, but
`evidence/prefix-import-closure.txt` shows unresolved project imports at intermediate prefixes
(count per prefix, of which 1 is a pre-existing stray under `specs/evidence/`):

| Prefixes | Unresolved imports | Cause |
|---|---|---|
| 01, 02 | 1 | baseline only |
| 02b-10 | 3-4 | `FormalSystem.lean` (slice 31) still names the two moved `Metalogic/Conservativity` modules; `Congruence/Temporal.lean` imports `Instances` two slices early |
| 11-30 | 15-25 | slice 11 deletes the old layout while `FormalSystem.lean`, `Tests/BimodalTest.lean` and the old test files still import it |
| 31 | 1 | baseline only: the full stack is closed |

This is a necessary condition only; it does not detect a changed signature. Three structural
facts make the proof-mode core hard to split into buildable prefixes:

1. `Automation/ProofMode/Meta.lean` imports `Theorems/ProofMode/Instances`, which imports nearly
   every rule module. Every tactic sits above the whole rule layer.
2. A path lands in exactly one slice, so a root import file cannot be updated step by step. It
   must sit in the slice that performs the deletions and after every module it newly names.
3. The rule layer was rewritten in place (`Temporal.lean` +449/-187; `Basic.lean` replaced by
   `Boolean.lean`). Old tactic files on `main` importing the new rule files may not compile.

CI (`.github/workflows/ci.yml`) runs on pull requests whose base is `main` only. A stacked pull
request based on another slice branch gets no CI until it is restacked onto `main`, at which
point that prefix must build.

**Two tool behaviours that constrain how paths are written** (both measured):

- A rename source cannot be named literally. `check` lists difference paths with rename
  detection on, so the 8 rename sources are absent and a literal entry refuses `glob_empty`. If
  no glob covers a source, the old file stays in the built tree.
- Assignment uses bash pattern matching, where `*` crosses `/`; the bar is measured with git
  `:(glob)`, where it does not. `docs/user-guide/proof-mode*` assigned 18 paths and measured
  7 files / 0 lines. A path matching two globs of the same slice also refuses
  `path_in_two_slices`.

Forms that work under both semantics, used in the draft: literal paths; `dir/**`; and one
`dir/**/*Suffix` glob per rename family (for example
`Tests/BimodalTest/Automation/**/*BooleanTest.lean`, which forces the four Boolean-family test
files into one slice).

### Blocker 4: records/milestones.md

GitHub, measured with `gh pr list --state all`:

| PR | Branch | State | Date |
|---|---|---|---|
| 6 | `feature/compositional-proof-mode` | merged | 2026-11-18 |
| 7 | `feat/proof-mode-rewriting` | merged | 2026-11-22 |
| 11 | `feat/pointed-semantic-lemmas` | merged | 2026-11-23 |
| 9 | `feat/proof-mode-semantics` | closed | 2026-11-24 |
| 10 | `docs/semantic-proof-mode-record` | merged | 2026-11-24 |
| 8 | `feat/proof-mode-temporal` | merged | 2026-11-25 |

No pull request is open. Stale passages in the record:

- "Where it stands": the opening sentence and four of five table rows (Temporal, Semantic
  lemmas, Semantic record say Open; Semantic mode says "Open, recommended for closure").
- "Three facts", item 1: the derivation programme no longer waits on the temporal contribution.
- "What to do next", items 1 and 2 are done. Item 4 (agree the semantic record) needs checking
  against the merged file: whether the three requested additions are present was not verified.
- Goal tables: A2 and C1 are reached. A3 (family layout) is done on this branch and unmerged;
  whether C2 is reached depends on the same check as item 4.
- "Order within each channel": the first phase row is past.
- Open decision 2 is settled by events: the temporal contribution merged first.

`records/milestones.md` is byte-identical on `origin/main` and this branch. Rewriting it adds a
new difference path that the plan file must then assign.

### Corrections to the task description

| Claim | Finding |
|---|---|
| Unit 03 absorbs 29 tasks | 30 |
| The cycle is among the units carrying 999, 957, 968 and 997 | Those are unit roots; the cycle is 956 -> 957 -> 967 across two units |
| A stale `records/milestones.md` shapes the slices mechanically | Not confirmed. No file under `.claude/commands`, `scripts`, `skills` or `agents` reads it; `/slice` reads `roadmap_milestones` in `specs/state.json` and the plan directory |
| File scope is `state.json`, the record and four handoffs | The plan file lives at `.slice-plans/<series>.json`, outside that scope |

## Recommendations

1. **Author `.slice-plans/proof-mode.json`** from `evidence/candidate-series.json`, with
   `over_bar_reason: "single_file"` on slice 27, and re-run `check` as the last step after every
   other edit (the record rewrite and the plan file itself both change the difference).
2. **Make each prefix build before calling the plan done.** Use
   `evidence/partition-check.py` as a fast first gate (target: baseline count at every prefix),
   then `lake build` on prefix trees built by git plumbing into a scratch directory. Expected
   repairs: move `FormalSystem.lean`, `Tests/BimodalTest.lean`, both ProofMode umbrella files and
   every deletion into one layout slice placed after the last new module; move
   `Congruence/Temporal.lean` after `Instances`. Where a prefix cannot build, merge adjacent
   slices into the smallest unit that does and leave it over the bar for sign-off at `/slice`'s
   approve prompt. See "Decisions" for the choice this rests on.
3. **Record the M4 standing cut** in `specs/milestones/M4-review-handoff.md`:
   `review-stack-prepare.sh cut --milestone M4 --merge 957+956`, with the reason above. Leave
   `dependencies[]` alone.
4. **Record the closed-milestone path** in the M2, M3 and M13 handoff files as the literal
   `cut --tasks <list> --stack-id <id>` command, and state beside it that the plan file is the
   route to pull requests. Only M3's list was dry-run here; M2's and M13's need the same check.
5. **Rewrite `records/milestones.md`** against the table above, stating the current position
   only (the repository's rule against draft-history phrasing applies to this file). Check the
   merged `records/semantic-proof-mode.md` before marking C2 or item 4.
6. **File three repairs in the agent-system repository**, not here: a path-exclusion flag for the
   cut; retaining `task_ids` on milestone close; and the rename-source and glob-semantics
   mismatches in `slice-series.sh check`. The cycle refusal naming unit roots is a fourth, minor.

## Decisions

- The plan file, not the cut, is treated as the deliverable that meets the size bar. The cut
  cannot split hub-fused units with any argument it accepts.
- The M4 cycle is classified as a grouping artifact. The remedy is the merge argument.
- The series covers the whole non-specs surface. Holding the non-proof-mode paths back would
  land hub files whose content refers to files that did not land.
- **Open, for the user**: whether every slice must build on its own. Recorded as a non-blocking
  `user_decision`; the recommended route is buildability first, accepting an over-bar layout
  slice if the build forces one.

## Risks & Mitigations

- **A buildable partition may not fit the bar.** The rule and tactic layers total about 9,500
  added lines and may form one atomic unit. Mitigation: measure with real builds before
  committing to a slice count; an over-bar slice is reported, not refused.
- **The plan goes stale on any new commit touching a non-specs path.** `/slice` then prints the
  refusal and stops. Mitigation: validate last; note the validated commit in the handoff.
- **M4's handoff file is regenerated when M4 closes.** Mitigation: keep the standing cut
  argument in the plan phase's own summary as well.
- **The maturity gate.** `/slice` stops before the plan lookup if the first open milestone is
  not ready. M4 is ready now; a new unfinished member added to M4 would block it.
- **`origin/main` was not fetched.** All figures are against the last fetch.
- **The deployed `.claude/` tree is flagged stale** against the source store for the core
  extension. Tool behaviour reported here is the deployed copy's.

## Context Extension Recommendations

- **Topic**: authoring a `/slice` plan file by hand
- **Gap**: no context file states the path forms that are safe under both the bash assignment
  match and the git bar measurement, or how to cover a rename source
- **Recommendation**: add a short pattern note beside the slice command's documentation in the
  source store

## Appendix

Commands run (all read-only or dry-run):

- `review-stack-prepare.sh cut --milestone {M4,M2,M13,M0} --dry-run`
- `review-stack-prepare.sh cut --milestone M4 --merge 957+956 --dry-run`
- `review-stack-prepare.sh cut --tasks 944,...,1003 --stack-id M3 --dry-run`
- `slice-series.sh check` on probe documents and on the candidate
- `gh pr list --state all`; `git diff --numstat / --name-status origin/main HEAD`

Enumeration method for the 280 paths: `git diff --name-only origin/main HEAD` less `specs/`,
cross-checked by `check`'s own `assigned=280` and by `--no-renames` (288 = 280 + 8 rename
sources).

Evidence files in `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/`:

- `candidate-series.json`: the validated draft plan
- `partition-rules.py`, `partition-check.py`: the rules and the generator / prefix import check
  (they read import listings from a scratch directory and need those regenerated to re-run)
- `slice-check-output.txt`, `prefix-import-closure.txt`: outputs
- `cut-debug-dump.inc`: the debug function added to the scratch copy of the cut
