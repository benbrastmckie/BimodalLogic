# Implementation Summary: Task #1000

- **Task**: 1000 - Reconcile paper definitions of record
- **Status**: [COMPLETED]
- **Started**: 2026-11-26
- **Completed**: 2026-11-26
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_reconcile-paper-definitions.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Re-pinned `lem:uniq` and `thm:s5` in `docs/reference/paper-definitions-of-record.md` to the
manuscript's live operator-term restatement (explicit terms `T`/`U` in place of the free
operator variable `Q`), recorded the absorption in the file's own established style, and
confirmed the drift gate now reports exactly 24 drifted anchors instead of 26, with neither
named anchor listed and the three whole-file sentinels byte-unchanged.

## What Changed

- `docs/reference/paper-definitions-of-record.md` — re-pinned both anchors' prose blocks
  (fenced LaTeX + `% NEW CHANGE:` comment + `sha256:` line) and their two manifest rows; inserted
  a new `### Drift correction (2026-11-26): the operator-term restatement of \`lem:uniq\` and
  \`thm:s5\`` narrative entry and one `## Recording provenance` table row. `PINNED_COMMIT`,
  `FILE_CHECKSUM`, and `LINE_COUNT` are untouched.

## Decisions

- Re-pinned both anchors to the operator-term form: the manuscript is read-only ground truth,
  its own `% NEW CHANGE:` comment gives a sound reason (with `Q` free, the hypothesis
  generalizes by `I4` to every operator being objective, which comprehension at bottom refutes,
  so the variable form held only vacuously), and a re-run no-consequence check confirmed no
  downstream file needs updating.
- Left the three whole-file sentinels unbumped, matching the record's own established
  non-bumping-wave precedent plus a stronger reason specific to a partial correction: bumping
  them while 24 anchors stay drifted would make the gate's fast path report a false pass on the
  next run.
- Did not widen scope to the other 24 drifted anchors; recorded as a follow-up recommendation
  below rather than absorbed here.

## Plan Deviations

- **Task 3.4** (`verify-touched.sh` passes) altered: the scoped touched-path check reported
  exit 1 across repeated runs, but the failing suites (`test-deploy-baseline-lib.sh`,
  `test-lint-state-writer-boundary.sh`, `test-orchestrate-batch-gate.sh`, membership varying
  between runs) each pass cleanly standalone and their failing assertions concern
  `specs/.gate-lock` mutex timing — consistent with concurrent sibling dispatches (tasks 999 and
  988, declared concurrent in this same `/orchestrate` batch cycle) contending for the same
  mutex. None of the three reference the touched file, `lem:uniq`, or `thm:s5`. Logged as an
  issue (class `gate-collision`, severity `minor`) rather than chased as a regression.
- All other plan tasks completed as written; no other deviations.

## Verification

- `bash scripts/check-paper-definitions.sh`: exit 1 (expected — 24 anchors remain drifted, which
  is correct, not a regression). Baseline before this task reported 26 drifted anchors; the
  post-task drifted count is exactly 24, and a diff of the baseline-vs-final anchor-name sets
  confirms `lem:uniq` and `thm:s5` are the *only* two removed — nothing else was silently
  absorbed or dropped.
- Both anchors' `--resolve` output's `sha256:` matches both their prose `sha256:` line and their
  manifest row exactly (`748b000f25948afe15e05ff2ba2dbbc7fcffb3cb0f6861962240103f05b41672` for
  `lem:uniq`, `2e5448141acd86e326e839fdf4e567a036c663b12e0499cb8b5f9be10a6fcd6d` for `thm:s5`).
- Sentinels: `PINNED_COMMIT bc010a06...`, `FILE_CHECKSUM 5362b6ba...`, `LINE_COUNT 4079` are
  byte-unchanged across both of this task's commits. (Note: the plan's literal `git diff | grep`
  pattern produces a false-positive hit against this task's own narrative prose that *discusses*
  the sentinel names; restricting to the actual `<!-- NAME: value -->` comment lines confirms
  zero sentinel-value changes.)
- `bash scripts/check-module-invariants.sh --no-build`: ALL CHECKS PASSED, exit 0, re-run at the
  close of every phase (C13 relative-link, C15 anchor-resolution, C9D task-citation all pass).
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4`: PASS, 0 failures (no
  task-number citation leaked into the new record prose).
- `bash .claude/scripts/verify-touched.sh docs/reference/paper-definitions-of-record.md`: exit
  1, but see Plan Deviations above — the failures are unrelated, sibling-gate-lock-contention
  flakiness, not a regression from this task's one-file edit.
- Build: N/A (markdown-only change, no Lean/Typst compile surface).
- Files verified: Yes.

**Important**: this task does *not* make `scripts/check-paper-definitions.sh` (or
`scripts/verify-all.sh`'s step 8, which wraps it) exit 0. It is still expected to exit 1 on the
residual 24 anchors after this task, and a reader seeing that red (including in `verify-all.sh`)
should not mistake it for a regression caused by this work.

## Impacts

- The drift gate's reported state moves from 26 drifted anchors to 24; `lem:uniq` and `thm:s5`
  are now correctly tracking the manuscript's current operator-term statements.
- No Lean, Typst, or other `docs/**` file needed updating, since nothing outside this record
  file cites either superseded variable-form statement in a load-bearing way. One orphaned,
  non-load-bearing occurrence was found and documented (see Follow-ups).
- The manuscript, Lean tree, and all other repository content are otherwise unaffected.

## Follow-ups

- **Primary recommendation**: file a dedicated follow-up task to review and absorb the residual
  24 drifted anchors (`app:discrete`, `cor:saturation-finite`, `cor:tm-completeness`,
  `def:BLplus-language`, `def:BL-semantics`, `def:BLstar-semantics`, `def:BX`, `def:BX-d`,
  `def:BX-r`, `def:BX-z`, `def:constraints`, `def:frame`, `def:frame-properties`,
  `def:frame-validity`, `def:id`, `def:logical-consequence`, `def:S5`, `def:task-relation`,
  `def:TMplus`, `lem:admissible`, `lem:constraint`, `lem:nesting`, `lem:nonempty`, `thm:exist`),
  with its own research/plan/implement cycle, structured like the precedent
  `specs/archive/801_repin_bx_tm_anchor_wave_post_788_paper_revision/`. Two of the 24
  (`def:task-relation`, `cor:tm-completeness`) carry cosmetic LaTeX-macro drift only (an
  `enumerate` option spelling change and a `\vspace` → `\listclosegap`/`schemata` macro swap);
  the remaining 22 are heavily cited outside `specs/**` (`def:frame`, `def:BLstar-semantics`,
  `def:BX` each by dozens of files) and need per-anchor citation review before absorption. This
  task does not create that follow-up task itself.
- Minor, non-blocking: `typst/sync-check-whitelist.txt:122` carries an orphaned
  backtick-resolution whitelist entry for `lem:uniq` (`scripts/typst-sync-check.sh`'s Check 1).
  `typst/FormalFoundations.typ`, the file the whitelist's own comment attributes the citation to,
  contains zero `lem:uniq` backtick spans, so the entry is already dead weight independent of
  this task. Not touched here (out of scope, no `typst/**` edits per this plan's Non-Goals);
  worth a cleanup pass whenever `typst/sync-check-whitelist.txt` is next revisited.
- `scripts/verify-all.sh`'s step 8 wraps `check-paper-definitions.sh` and will likewise report
  red on the residual 24 anchors — expected, and not caused by this task's edit.

## References

- Plan: `specs/1000_reconcile_paper_definitions_of_record/plans/01_reconcile-paper-definitions.md`
- Report: `specs/1000_reconcile_paper_definitions_of_record/reports/01_reconcile-paper-definitions.md`
- Precedent for the follow-up task structure:
  `specs/archive/801_repin_bx_tm_anchor_wave_post_788_paper_revision/`
