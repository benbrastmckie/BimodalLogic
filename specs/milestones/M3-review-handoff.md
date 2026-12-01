# Milestone M3 Review Handoff

Prepared 2026-11-29 for review of `dev/m7-ladder-continuation`.

## Tasks

- task 944: complete implementation -- 10 attributed commit(s), end commit `31cc11424e026dceb14cd9702e7233bd9f6b0903`
- task 945: complete implementation -- 9 attributed commit(s), end commit `b728c78a33324659e67984d7058e7622eee80ccf`
- task 946: complete implementation -- 11 attributed commit(s), end commit `3d2a943bdbc8d1180213a2bcfb1306ce4e1e6a9b`
- task 947: complete implementation -- 25 attributed commit(s), end commit `029e46bbc6514dc89243ebf0fd417ced6b45eb63`
- task 954: complete implementation -- 13 attributed commit(s), end commit `b73f8cf095b25129166c0ea606182efee7cb0143` -- SHARED PATHS: typst/generated/status.typ, Tests/BimodalTest/Automation/ProofModeTest.lean, Tests/BimodalTest/Automation/README.md
- task 955: complete implementation -- 6 attributed commit(s), end commit `089d497e973643d07912df6e60cb1f770b723402`
- task 960: complete implementation -- 17 attributed commit(s), end commit `1764e83f766549934a7d6f86fb2df1afa863d6a5` -- SHARED PATHS: README.md, Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean, typst/generated/status.typ
- task 961: complete implementation -- 11 attributed commit(s), last commit `323c1a5d7d409ecbe084734933901dc676fe9f96` (no landing proof; attributed by commit subject since 2026-11-20T07:25:04Z)
- task 962: complete implementation -- 11 attributed commit(s), end commit `ca23725d23c41815dad34f12e9f5c0b340f5075a`
- task 969: complete implementation -- 13 attributed commit(s), end commit `469477c7c1665b210bfbb6fd28029a7c69cfb497`
- task 986: complete implementation -- 6 attributed commit(s), end commit `3f3809d4a2490a1c229133fa25b01f9711cb9417` -- SHARED PATHS: Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean, typst/generated/status.typ, README.md
- task 1001: complete implementation -- 7 attributed commit(s), end commit `00b65b7af65dc3927362772df184ed4298567bb2`
- task 1002: complete implementation -- 11 attributed commit(s), end commit `465fc2c179b191728939b88dd6d324b194e21601` -- SHARED PATHS: typst/generated/status.typ, scripts/proof-mode-error-coverage-manifest.txt
- task 1003: complete implementation -- 5 attributed commit(s), end commit `315cbb57cc1172f3a29e734fa8bd0c96bbf57fcd`

## Review Unit

`dev/m7-ladder-continuation` carries each task's phase commits as they were made, interleaved
with other tasks and with bookkeeping commits. It is not one commit per task. Each task's
reviewable unit is the commit list of its landing proof, recorded in the batch record
under `specs/.orchestration/batch/`.

Task(s) 954, 960, 986, 1002 share one or more files with another writer between their first
and end commits (SHARED PATHS above). Their work in those files cannot be separated by
path: accept the co-landed lines, name them in the review, or review those tasks as one
unit.

## Selection Path

```
bash .claude/scripts/review-stack-prepare.sh cut --tasks 944,945,946,947,954,955,960,961,962,969,986,1001,1002,1003 --stack-id M3
```

With `--dry-run` appended it resolves four units at `e5f05f6e5`: 997, then 1001, then a 30-task
unit marked `no_proof=true`, then 1003. The output is in
`specs/1005_slice_and_pr_prep_for_proof_mode/evidence/cut-dry-runs.txt`.

`cut --milestone M3` refuses `selection_empty`: M3 is closed, and the roadmap generator empties
a milestone's `batches` in `specs/state.json` when it closes, so the cut has no task ids to read.
This file's `## Tasks` section is the surviving list, and the explicit-task form above is the
documented selection path for a closed milestone. Restoring `batches` by hand is not the path:
the generator owns those entries and would empty them again.

The cut selects; it does not make the work reviewable. Unit grouping is union-find over shared
paths, and `README.md`, `.github/workflows/ci.yml`, `typst/generated/status.typ`,
`ORGANISATION.md`, `FormalSystem.lean` and `Tests/BimodalLibTest.lean` are touched by nearly every
task, so one unit absorbs about thirty tasks from several milestones. The cut has no
path-exclusion flag. The route to pull requests is the hand-authored series at
`.slice-plans/proof-mode.json`, which `/slice` reads in place of milestone derivation and which
assigns each hub file to one named slice.

## Next Step

This handoff was PREPARED only -- nothing was pushed and no PR/MR was opened.

Run the command below yourself when ready:

```
/slice
```
