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

## Next Step

This handoff was PREPARED only -- nothing was pushed and no PR/MR was opened.

Run the command below yourself when ready:

```
/slice
```
