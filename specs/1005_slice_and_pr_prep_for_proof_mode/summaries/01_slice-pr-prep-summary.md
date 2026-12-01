# Implementation Summary: Task #1005

- **Task**: 1005 - Prepare the proof-mode work for review slices and pull requests
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T07:07:15-08:00
- **Completed**: 2026-12-01T19:25:50Z
- **Effort**: about 6 hours, most of it wall time on per-prefix builds
- **Dependencies**: None
- **Artifacts**: plans/01_slice-pr-prep-plan.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The branch's non-specs difference against `origin/main` (284 paths) is divided into 22 review
slices in `.slice-plans/proof-mode.json`, which `/slice` reads in place of milestone derivation.
Every stack prefix was materialised outside the checkout and passes the eight compile steps of
CI. The M4 standing cut, the selection path for closed milestones and the merged state of the
six pull requests are recorded in the handoff files and `records/milestones.md`. Nothing was
pushed, no pull request was opened, `/slice` was not run, no ref was created and no file under
`.claude/` was edited.

Two things did not come out as the task record asked, and both are stated here first.

- **The last prefix is build-green, not CI-green.** Four of the twelve check steps are red on
  it. None is caused by the slicing: `readme-lint` and `paper-definitions` are red on
  `origin/main` and on this branch with CI's own commands; `module-invariants` in its full pass
  reports one C16 finding on the branch's own tree; `header-attribution` is red only in the
  scratch repository and passes on this checkout. See "Verification".
- **One slice is 15,484 added lines.** Slice 05 is the whole proof mode. Three splits were built
  and each failed. See "Why slice 05 is one unit".

### The operative criterion

An operator correction arrived during Phase 1: coherence beats size. The 1,500-line / 30-file
bar is reported and not enforced; each slice is one unit a reviewer can read as one idea; no
unit may absorb an unrelated task through hub-file overlap. That criterion replaced the bar in
the task record's done-when clause. It is written into the series document's `criterion` field,
with a `rationale` per slice, and into the plan's Phase 3 checklist.

## What Changed

- `.slice-plans/proof-mode.json` — new; the series document: 22 slices, 284 paths, each hub file
  in one named slice
- `records/milestones.md` — rewritten against the merged state: pull requests 6, 7, 8, 10 and 11
  merged, 9 closed, none open; "What to do next" lists landing the branch as slices, the
  evaluator, adoption, and the semantic mode
- `specs/milestones/M4-review-handoff.md` — added "Standing Cut Invocation" and "Review Slices"
- `specs/milestones/M3-review-handoff.md`, `M13-review-handoff.md` — added "Selection Path"
- `specs/milestones/M2-review-handoff.md` — added "Selection Path": no cut is needed
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/cut-dry-runs.txt` — new; every dry-run cut with its output
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-build-log.md` — new; one row per prefix, the regroupings the builds
  forced, the expected-red inventory
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-import-closure.txt`, `slice-check-output.txt` — refreshed
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-tools/` — new; the scripts that materialised and built the prefixes

`specs/state.json` received no edit from this work beyond the lifecycle's own status writes.

## The Series

| Slice | Files | Added lines | Against the bar |
|---|---|---|---|
| 01-signature-layer | 5 | 151 | under |
| 02-theorems-metalogic | 34 | 676 | over |
| 03-deduction-star-open | 8 | 981 | under |
| 04-views-tier | 6 | 1112 | under |
| 05-proof-mode | 89 | 15484 | over |
| 06-error-coverage | 2 | 1584 | over |
| 07-user-guide | 16 | 1363 | under |
| 08-retire-moved-files | 19 | 1 | under |
| 09-lib-registry-pairing | 7 | 612 | under |
| 10-lib-stability-countermodels | 8 | 958 | under |
| 11-lib-unclosed-leaves | 18 | 1576 | over |
| 12-lib-proof-mode-entries | 17 | 2998 | over |
| 13-lib-index-roots | 8 | 670 | under |
| 14-adequacy-sweeps | 6 | 2478 | over |
| 15-cost-baseline | 4 | 336 | under |
| 16-transition-systems-report | 1 | 549 | under |
| 17-reference-manual-chapter | 3 | 771 | under |
| 18-dataset-sync | 2 | 3427 | over |
| 19-dataset-tooling | 12 | 912 | under |
| 20-gates-ci | 15 | 727 | under |
| 21-records | 4 | 253 | under |
| 22-hubs | 8 | 177 | under |

## Slice Coherence

Count: **22 slices. 20 `coherent`, 2 `mechanical`, 0 `size-driven`.** No slice exists, and no
boundary between two slices stands, because of the 1,500-line / 30-file bar.

| # | Slice | The one idea | Why these paths and not others | Basis | Hub files claimed, and why here |
|---|---|---|---|---|---|
| 01 | signature-layer | The derived connectives are defined once on a connective signature, with `Formula` and `PlusFormula` as instances. | Directory boundary: every changed file under `FormalSystem/Syntax/` and `FormalSystem/PlusLanguage/`, and nothing else. It is the bottom of the import graph; everything later reads it. | `coherent` | none |
| 02 | theorems-metalogic | New derived theorems at layer 2, with the metalogic lines that cite them and the library registry row each new theorem must have. | Layer boundary: the changed modules of `FormalSystem/Theorems/` outside `ProofMode/`, the one-to-five-line `FormalSystem/Metalogic/` edits that follow their renamed declarations, and three `BimodalLib/Theorems/` files of registry rows. The rows are in this slice because `BimodalLib/Theorems/Complete.lean` fails to build while a closed derivation under `FormalSystem/Theorems/` has no row (measured: 31 unregistered derivations without them). | `coherent` | none |
| 03 | deduction-star-open | A deduction theorem and generalized K for the star and the open calculus. | Directory boundary: `FormalSystem/StarLanguage/`, `FormalSystem/OpenLanguage/`, their two umbrella files, the one test file that exercises both, and `scripts/measure-refactor-partitions.py`, whose whole difference is the layer row each of the two new modules must have (without it the `metalogic-cycles` step is red from this slice on). | `coherent` | none |
| 04 | views-tier | One view table for the defined operators, with `lunfold` and `lfold` over it. | The two view modules, their README, their test file and their guide page. `FormalSystem/Tactic/FormulaSyntax.lean` sits in the same directory and is not here: it removes `Language.ruleName`, which the tactic modules on `main` call, so it lands with slice 05 (measured: with it here, `FormalSystem.Automation.ProofMode.Meta` fails to build). | `coherent` | none |
| 05 | proof-mode | The proof mode re-founded on one interface: each rule proved once, an instance per language, the tactics by operator family above the instances, and the tests that assert the tactics' behaviour. | Three directories whole: `FormalSystem/Theorems/ProofMode/`, `FormalSystem/Automation/ProofMode/`, `Tests/BimodalTest/Automation/ProofMode/`, with their umbrella files, the L⁻ derivation modules the Minus instance imports, and the two root files. It is the smallest unit that builds and tests green on `main`; see "Why slice 05 is one unit". | `coherent` | `FormalSystem.lean`: the generated root import list; of the 40 import lines that change in it, 38 name modules this slice adds or removes (the other two are the deduction modules of slice 03), and the root has to change in the same commit as the modules it stops naming. `Tests/BimodalTest.lean`: its whole difference is the nine proof-mode test imports it drops and the views test it adds. |
| 06 | error-coverage | Every error site in the proof-mode elaborators has a reviewed manifest row, checked against the tests. | One mechanism, two files: the manifest and the script that reads it. The workflow step that runs the script is one stanza of `ci.yml` and lands with the workflow in slice 20. | `coherent` | none |
| 07 | user-guide | The proof-mode user guide, filed by operator family. | Document boundary: `docs/user-guide/proof-mode/`, the guide's front page and its README. | `coherent` | none |
| 08 | retire-moved-files | Delete the eight files the family layout moved, and the flat test files and guide pages it replaced. | Deletions only, plus one comment line in `MinusCanonicalFrame.lean`. | `mechanical` — rename-source handling. `slice-series.sh build` reads a rename record as a (status, path) pair when it is three fields; a slice whose paths cover both the old and the new name of a moved file is built with files missing. So the new names land in 05 and 07 as additions and the old names are deleted here. Without that defect these deletions belong in 05 and 07. | none |
| 09 | lib-registry-pairing | `BimodalLib` can register TM⁺ theorems and pair an entry with its proof-mode re-proof. | Import boundary: `Registry.lean`, `Registry/Complete.lean`, `Fragment.lean`, `Pairing.lean` and their three tests. Every later library slice imports these (measured: `Pairing.lean` in a later slice than `Registry.lean`'s use fails with `Unknown identifier PlusTheoremEntry`). | `coherent` | none |
| 10 | lib-stability-countermodels | The library's entries for the stability operator: its laws, the countermodels that bound them, and one conjecture. | Content boundary: the two `Stability.lean` entry modules, `BimodalLib/Countermodels/`, `BimodalLib/Conjectures/`, the completeness module that wires them and the countermodel test. | `coherent` | none |
| 11 | lib-unclosed-leaves | A leaf the mode cannot close is diagnosed against the countermodel library, recorded, and exported to the ModelChecker. | One mechanism across two libraries: `Countermodel/Diagnose.lean`, `Diagnostics/`, `BimodalTools/LeafExport*.lean` (which imports `Diagnose`), their tests, fixture and reference page. | `coherent` | `lakefile.toml`: its whole difference is the `leaf_export` executable. `BimodalTools.lean` and `Tests/BimodalToolsTest.lean`: one import line each, for the leaf export. |
| 12 | lib-proof-mode-entries | Library theorems re-proved in the proof mode, filed by fragment. | Directory boundary: `BimodalLib/ProofMode/`, whole. | `coherent` | none |
| 13 | lib-index-roots | The library index, regenerated over the entries of slices 09 to 12. | `Index.lean`, the generated `INDEX.md`, the library README and reference pages, and the two root files. | `coherent` | `BimodalLib.lean` and `Tests/BimodalLibTest.lean`: each names modules added by slices 10 to 12 and lands once, so it lands after the last of them. |
| 14 | adequacy-sweeps | The adequacy sweep of the mode over the library: the script, its baseline and its three reports. | One measurement: the sweep script, the baseline it writes, the reports that state its results, and `specs/evidence/proof-mode-adequacy-sweep/`, the probe file the sweep and the evidence check compile. The probe is under `specs/`, which the series otherwise holds back; it is named because a script that lands reads it (measured: without it the `evidence-probes` step fails at slice 20). | `coherent` | none |
| 15 | cost-baseline | The proof-mode cost baseline, re-measured. | One measurement: the script, its report, and `specs/evidence/proof-mode-cost-baseline/`, the probe the script compiles. | `coherent` | none |
| 16 | transition-systems-report | A worked route from a transition system to a TM derivation. | One document. | `coherent` | none |
| 17 | reference-manual-chapter | The reference manual's chapter on the proof mode. | One chapter, its include line and the chapter index. | `coherent` | none |
| 18 | dataset-sync | Dataset artifact synchronisation, with its tests. | One script and its test file. Not proof-mode work; in the series because every difference path lands or is held back. | `coherent` | none |
| 19 | dataset-tooling | Readers and generators that work on compressed datasets. | The dataset generator, the shared reader `scripts/lib/dataset_io.py` and the scripts converted to it. Not proof-mode work. | `coherent` | none |
| 20 | gates-ci | The repository's gate scripts, their baselines and the workflow that runs them. | `scripts/check-*.sh` and their baseline files, `scripts/warning-budget.py` (read by the workflow and by the invariants script), the workflow, and the development pages that document them. | `coherent` | `.github/workflows/ci.yml`: its difference is the full-mode invariants step and the error-coverage step, both gate changes. |
| 21 | records | The records brought to the current position. | Directory boundary: `records/`, whole. | `coherent` | none |
| 22 | hubs | The root documents and generated status, stating the tree once everything has landed. | Eight files each touched by many tasks, none owned by one. | `mechanical` — hub-file assignment and stack ordering. Each of these files summarises the whole tree, lands once, and is true only after the last slice it describes. | `README.md`, `FormalSystem/README.md`, `ORGANISATION.md`, `typst/generated/status.typ`: counts and inventories of the whole tree. `docs/README.md`, `.gitignore`, `docs/reference/paper-definitions-of-record.md`, `Challenge.lean`: one-task edits to shared files that fit no slice above; `Challenge.lean` imports proof-mode modules and so cannot precede slice 05. |

### Why slice 05 is one unit

Slice 05 is 89 files and 15,484 added lines. Three splits were tried on scratch trees; each
failed a compile step.

| Split tried | Result |
|---|---|
| Rule layer first, tactics after (old rule files deleted with the rules) | `lake build` fails: the tactic modules on `main` import `Theorems.ProofMode.Basic`, which the rule layer replaces. |
| New and modified rule files first, old rule files kept until the tactics land | `lake build` fails: the rule files on `main` that are due for deletion (`PlusTemporal`, `Discrete`) call declarations the rewritten `Temporal.lean` no longer has, and `Automation.ProofMode.Modal` fails with them. |
| Rules and tactics first, tests after | `lake build` passes; `lake test` fails: three test files on `main` assert messages and names the new tactics changed (`ProofModeCarryingTest`, `ProofModeTemporalTest`, `ProofModeTemporalBooleanTest`). |

The test root lands once and imports the test umbrella, which imports every family test file, so
no test file can follow the slice that replaces the umbrella.

### Merges and re-cuts against the 33-slice draft

Size-driven splits in the draft, now merged: supporting theorems and metalogic touch-ups (02,
02b); the eight rule, instance and tactic slices and the five test slices (04 to 14, which the
builds show to be one unit in any case); diagnostics and leaf export (19, 20); the two halves of
the library's proof-mode entries (21, 22); the dataset sync script and its tests (27, 28).

Re-cuts made on coherence, not size: the views tier is separated from the signature layer; the
library is ordered along its own import graph (registry, entries, leaves, proof-mode entries,
index); the cost baseline is separated from the adequacy sweep; the transition-systems report
from the manual chapter; the records from the root documents.

## Decisions

- **The series document, not the cut, is the route to pull requests.** `review-stack-prepare.sh
  cut` fuses about thirty tasks into one unit through hub files and has no path-exclusion flag.
- **The M4 order cycle is a grouping artifact.** The task edges 957 -> 956 and 967 -> 957 are a
  true chain; 956 and 967 fuse into one unit and 957 does not. The remedy is `--merge 957+956`;
  no `dependencies[]` entry was edited.
- **Closed milestones are selected with `cut --tasks <list> --stack-id <id>`**, the list read
  from the handoff file's `## Tasks` section. `batches` were not restored by hand in
  `specs/state.json`: the roadmap generator owns them and empties them on close.
- **M2 needs no cut.** Its five tasks are ancestors of `origin/main`.
- **Build-green is the acceptance bar** (the recorded answer to the decision gate). The route was
  checked against its obligation: the log shows, for every prefix, the build result and the
  outcome of all twelve check steps, so every red check is listed in advance.
- **A record marks a milestone "Reached" only when it is on `main`.** Work implemented on the
  integration branch is described as such in `records/milestones.md`.
- **Two `specs/evidence/` directories land with slices 14 and 15.** The standing rule holds
  `specs/**` back; a slice's own path wins over it, and landing scripts read these two.

## Plan Deviations

- **Task 1.4** altered: join 4, B1's waits-on cell and both open decisions of
  `records/milestones.md` were rewritten as well, since `BimodalLib` is outside `defaultTargets`
  and the signature layer landed after the temporal merge.
- **Task 2.4, 2.5** altered: the M2 dry run refuses (`review_base_is_integration_branch`); the
  refusal and its reason are recorded in place of a working command.
- **Task 3.2** altered: the draft was regrouped on the natural-lines criterion (operator
  correction); 22 slices, not 33, and no `over_bar_reason`.
- **Task 3.4** skipped: `partition-check.py` was not re-run; every prefix was built instead and
  import closure measured on the built trees.
- **Task 3.5** altered: the root, the test root, both umbrellas and the deletions are in slice
  05; rename sources are deleted by slice 08.
- **Tasks 3.7, 4.5** skipped: Branch B was not chosen.
- **Task 5.4** altered: the last prefix passes every compile step but not every check step; see
  "Verification".

## Verification

- Build: every one of the 22 prefixes passes `lake build --wfail`, `lake test`, `lake lint`, the
  17 executable roots, and `lake build` of `BimodalTools`, `BimodalToolsTest`, `BimodalLib` and
  `BimodalLibTest`. Built on scratch trees; no `lake` command ran in the primary checkout.
- Tests: `lake test` passes at every prefix.
- `slice-series.sh check .slice-plans/proof-mode.json` at `95fdf798d`: `OK`, `assigned=284
  unassigned=0 in_two_slices=0`. Later commits touch `specs/**` only.
- Check steps per prefix: in `evidence/prefix-build-log.md`. Summary of what is red:

  | Check step | Red at prefixes | Turns green at |
  |---|---|---|
  | `mk-all-check` | 03 to 07 | 08 |
  | `library-index` | 02 to 12 | 13 |
  | `typst-sync` | 01 to 21 | 22 |
  | `module-invariants` | 01 to 22 | not within the series |
  | `readme-lint`, `paper-definitions` | all, and `origin/main` | not within the series |
  | `header-attribution` | all, in the scratch repository only | not measured for real slice commits |

- **Not green, and why it is not the series.** On the last prefix `module-invariants` (full
  pass, which the workflow runs from slice 20) reports one finding: C16, `docBlame` on
  `BimodalLib.Diagnostics.Emit`, 8 entries with no row in `scripts/c16-roots-baseline.txt`. The
  last prefix's tree is this branch's tree outside `specs/`, so the finding is the branch's. It
  was not confirmed by a full run in the primary checkout, which would have run `lake` there.
  With CI's commands on the primary checkout at HEAD: `readme-lint.sh FormalSystem BimodalTools
  BimodalLib` fails (16 new stale dates); `check-paper-definitions.sh` fails (24 drifted);
  `check-header-attribution.sh --strict ...` passes. The task record's "gates are green" was
  true as measured there: `check-module-invariants.sh --no-build` and `readme-lint.sh` with no
  arguments both pass at HEAD, re-run in this dispatch.
- Dry-run cuts: `cut --milestone M4 --merge 957+956` resolves 3 units; `cut --tasks ...
  --stack-id M3` resolves 4; `--stack-id M13` resolves 2; M2 refuses as recorded. All in
  `evidence/cut-dry-runs.txt`.
- `records/milestones.md` agrees with `gh pr list --state all` as run in this dispatch.
- `git for-each-ref`: the same 27 ref names as before Phase 2; only this branch's tip moved, by
  this task's own commits. Nothing pushed; no pull request opened.
- Scoped touched-path check (Phase 6 declares `full`; the complete gate set is deferred to the
  batch-level stage and was not run here):
  `verify-touched.sh --task-dir <task dir> .slice-plans/proof-mode.json records/milestones.md`
  and the four handoff files. Verdict as printed: 84 passed, 5 failed (5 NEW), 10 skipped; exit
  1. The five failing suites and what each printed: `test-task-lookup-lib` and
  `test-lint-postflight-boundary` look for source-store files under `agent-system/extensions/`
  in this repository and do not find them; `test-specs-artifact-corpus` counts 12 zero-length
  artifact files among 8,582 (none is under this task's directory); 
  `test-return-meta-status-vocabulary` reports two extension statuses missing; 
  `test-lint-agent-contracts` printed no failing case in the lines read. None names a path this
  task touched. They are reported, not waived: the batch-level gate attributes its own result.
- `verify-deploy.sh --only-gate 4` (task-reference lint): PASS.
- Files verified: Yes.

## Standing Commands

```
bash .claude/scripts/review-stack-prepare.sh cut --milestone M4 --merge 957+956
bash .claude/scripts/review-stack-prepare.sh cut --tasks 944,945,946,947,954,955,960,961,962,969,986,1001,1002,1003 --stack-id M3
bash .claude/scripts/review-stack-prepare.sh cut --tasks 977,984,987,989 --stack-id M13
bash .claude/scripts/slice-series.sh check .slice-plans/proof-mode.json
```

M2 has no command: its tasks are on `origin/main`. Every cut above was run with `--dry-run`
appended. They are repeated here because `M4-review-handoff.md` is regenerated when M4 closes.

## Impacts

- `/slice` on this branch will find `.slice-plans/proof-mode.json` and propose its 22 slices in
  place of milestone derivation.
- Pull requests opened from slices 01 to 21 will show red check steps, as listed. The pull
  request for slice 22 will show at least `module-invariants`, `readme-lint` and
  `paper-definitions` red unless the branch is repaired first.
- The series goes stale on any commit that touches a non-specs path; `/slice` then refuses.

## Follow-ups

For this repository:

- `BimodalLib.Diagnostics.Emit` has 8 `docBlame` findings above `scripts/c16-roots-baseline.txt`
  in the full invariants pass. Fix or baseline before the last slices land.
- `readme-lint.sh FormalSystem BimodalTools BimodalLib` (CI's form) fails at HEAD with 16 new
  stale dates, though the no-argument form passes.
- `records/proof-mode.md`, section "Where it stands", still lists as missing things the branch
  has ("No client", "No reference-manual coverage", "Two copies of every rule"). Not edited
  here; it is outside this task's file scope.
- `records/milestones.md`: the goal-table rows other than A2, A3, C1 and C2 were not marked one
  by one, and the sentence calling A7 the most valuable open item was not re-checked.
- `origin/main` was not fetched; every figure is against `f0ea79bbc`.

For the agent-system repository (source store; not filed, text for the user to file):

1. **`slice-series.sh build` mis-reads rename records.** `ss_overlay_slice_tree` reads `git diff
   --name-status -z` as (status, path) pairs. A rename is three fields. When a slice's pathspecs
   cover both names of a moved file, the new file is not added, the old one is not removed, and
   the entries after it are dropped until the next rename. `check` reports `OK` on such a
   document. Passing `--no-renames` in `ss_slice_diff_entries` repairs it.
2. **`slice-series.sh check` cannot name a rename source, and matches paths two ways.** It lists
   difference paths with rename detection on, so a source is absent and a literal entry refuses
   `glob_empty`; and it assigns with bash matching (`*` crosses `/`) while measuring with git
   `:(glob)` (`*` does not).
3. **`review-stack-prepare.sh cut` has no path-exclusion flag**, so hub files fuse units and no
   argument can separate them.
4. **Closed milestones lose their task ids.** The roadmap generator empties `batches` on close;
   `cut --milestone` then refuses `selection_empty`. Retaining the ids would make it work.
5. **The `order_cycle` refusal names unit roots**, not the tasks on the cycle.
6. **The standing `specs/**` holdback hides files that landing scripts read.** `check` could
   report a held-back path that a landing file names.

## References

- `specs/1005_slice_and_pr_prep_for_proof_mode/plans/01_slice-pr-prep-plan.md`
- `specs/1005_slice_and_pr_prep_for_proof_mode/reports/01_slice-pr-prep-research.md`
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-build-log.md`
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/cut-dry-runs.txt`
- `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-tools/README.md`
- `.slice-plans/proof-mode.json`
- `specs/milestones/M4-review-handoff.md`, sections "Standing Cut Invocation" and "Review Slices"
