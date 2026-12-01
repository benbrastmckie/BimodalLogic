# Milestone M4 Review Handoff

Prepared 2026-12-01 for review of `dev/m7-ladder-continuation`.

## Tasks

- task 948: complete implementation -- 15 attributed commit(s), end commit `94bd2ff012243f01e961041c1551ba0a016ffb7f` -- SHARED PATHS: docs/development/proof-mode-adequacy-perpetuity.md
- task 949: complete implementation -- 10 attributed commit(s), end commit `b77b0c61acb5882da9c35835fc03978e48626fb1`
- task 950: complete implementation -- 14 attributed commit(s), end commit `f6076a09638150c409abe739a1c95dbc35e3013c`
- task 951: complete implementation -- 12 attributed commit(s), end commit `6b857fb1fe5af0427f2f17caf039e0c760de05c3`
- task 952: complete implementation -- 54 attributed commit(s), end commit `79e3d552559511ccf7d6ad00da702abe6cb73dbe`
- task 953: complete implementation -- 11 attributed commit(s), end commit `423a3b61c8d5ada7e25b98182940982d51448eb3`
- task 956: complete implementation -- 10 attributed commit(s), end commit `cb9f2dc1881ae95e449e65b7fda54f9e7e4083c5`
- task 957: complete implementation -- 9 attributed commit(s), end commit `5ad06a12fe524317f914eea361fe0070a35c7445`
- task 963: complete implementation -- 10 attributed commit(s), end commit `4d6f4d2871b38273cac01fd734c03ebb96764614`
- task 964: complete implementation -- 6 attributed commit(s), end commit `b2273e53f2ed767148daca7f31627b9e39cc999c`
- task 966: complete implementation -- 7 attributed commit(s), end commit `dde4421a8783ded2f13406e0f0b8786dea6b394f` -- SHARED PATHS: FormalSystem/Automation/ProofMode/README.md, README.md, typst/generated/status.typ
- task 967: complete implementation -- 8 attributed commit(s), end commit `17b1055f16abfd9a1c260448774c2bc01ed4524d`
- task 968: complete implementation -- 6 attributed commit(s), end commit `6f6755e317d17a58ec4273b61737a7a9729e1ea7`
- task 974: complete implementation -- 16 attributed commit(s), end commit `a739ba222bd7cd799e3b002725c985761a9f51a7`

## Review Unit

`dev/m7-ladder-continuation` carries each task's phase commits as they were made, interleaved
with other tasks and with bookkeeping commits. It is not one commit per task. Each task's
reviewable unit is the commit list of its landing proof, recorded in the batch record
under `specs/.orchestration/batch/`.

Task(s) 948, 966 share one or more files with another writer between their first
and end commits (SHARED PATHS above). Their work in those files cannot be separated by
path: accept the co-landed lines, name them in the review, or review those tasks as one
unit.

## Standing Cut Invocation

`cut --milestone M4` refuses with `order_cycle` unless it is given one merge. The standing
invocation is:

```
bash .claude/scripts/review-stack-prepare.sh cut --milestone M4 --merge 957+956
```

With `--dry-run` appended it resolves three units at `e5f05f6e5` (a 31-task unit, then 968, then
997); the output is in
`specs/1005_slice_and_pr_prep_for_proof_mode/evidence/cut-dry-runs.txt`.

Why the merge, and why no dependency edge is edited. The task edges are a true chain: 957
depends on 956, and 967 depends on 957. Tasks 956 and 967 share hub paths with the rest of the
programme and are fused into one unit; 957's landing proof names no shared path, so it stays a
unit of its own. At unit level the chain reads as that unit before 957 and 957 before that unit,
which is a cycle. Merging 957 into 956's unit removes it. Editing `dependencies[]` would falsify
a true edge to work around a grouping effect.

The refusal's `999/957/968/997` are the roots of the four units in the component, not the
members of the cycle; 968 and 997 are bystanders.

This cut selects M4 but leaves about thirty tasks in one unit, for the reason given in the
`## Selection Path` sections of the M3 and M13 files. The route to pull requests is
`.slice-plans/proof-mode.json`.

## Review Slices

The route from this branch to pull requests is the series document `.slice-plans/proof-mode.json`,
which `/slice` reads in place of milestone derivation. It divides the whole non-specs difference
against `origin/main` (284 paths) into 22 slices.

- **Criterion**: slices follow natural lines, not the size bar. Each is one unit a reviewer can
  read as one idea; the 1,500-line / 30-file bar is reported and not enforced. The criterion is
  written into the document's `criterion` field and each slice carries a `rationale`.
- **Validated at**: `95fdf798d`. `slice-series.sh check` prints `OK`, `assigned=284 unassigned=0
  in_two_slices=0`. Commits after that one touch `specs/**` only, which the series holds back.
  If any non-specs path changes on the branch, re-run
  `bash .claude/scripts/slice-series.sh check .slice-plans/proof-mode.json` before `/slice`.
- **Acceptance bar**: build-green. Every stack prefix passes the eight compile steps of CI
  (`lake build --wfail`, `lake test`, `lake lint`, the executable roots, `BimodalTools`,
  `BimodalToolsTest`, `BimodalLib`, `BimodalLibTest`), measured on scratch trees. Check steps
  that are red when a slice reaches the bottom of the stack are listed in advance in
  `specs/1005_slice_and_pr_prep_for_proof_mode/evidence/prefix-build-log.md`.
- **Hub files**, each in one named slice: `FormalSystem.lean` in 05; `Tests/BimodalLibTest.lean`
  in 13; `.github/workflows/ci.yml` in 20; `README.md`, `FormalSystem/README.md`,
  `ORGANISATION.md` and `typst/generated/status.typ` in 22.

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

Slice 05 is the whole proof mode: rules, instances, tactics and tests. Three splits of it were
built and each failed a compile step; the implementation summary gives the three results.

### Expected red checks

| Check step | Red while the bottom of the stack is | Turns green at |
|---|---|---|
| `mk-all-check` | 03 to 07 | 08 |
| `library-index` | 02 to 12 | 13 |
| `typst-sync` | 01 to 21 | 22 |
| `module-invariants` | 01 to 22 | not within the series: on the last prefix one finding remains, C16 `docBlame` on `BimodalLib.Diagnostics.Emit`, which is on the branch's own tree |
| `readme-lint`, `paper-definitions` | every prefix, and `origin/main` itself | not within the series |
| `header-attribution` | red in the scratch repository at every prefix; passes on this checkout | depends on who authors the slice commits; not measured |

### Before running /slice

`slice-series.sh build` reads a rename record as a (status, path) pair when it has three fields.
A slice whose paths cover both the old and the new name of a moved file is built with files
missing, and `check` does not report it. This series avoids the case: no slice holds both names
of any of the eight moved files, and slice 08 deletes the old names. Keep that property if the
series is revised at the approve prompt.

## Next Step

This handoff was PREPARED only -- nothing was pushed and no PR/MR was opened.

Run the command below yourself when ready:

```
/slice
```
