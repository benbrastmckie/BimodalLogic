# Research Report: Task #988

**Task**: 988 - Fix scripts/readme-lint.sh reporting PASS in CI without checking stale dates
**Started**: 2026-11-27T04:57:00Z
**Completed**: 2026-11-27T05:01:00Z
**Effort**: small (one CI wiring change already landed; one script enhancement remains)
**Dependencies**: None
**Sources/Inputs**: Codebase (`scripts/readme-lint.sh`, `.github/workflows/ci.yml`,
`scripts/readme-date-baseline.txt`), git history on this branch
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Deliverable (1) — "the CI step checks out enough history for the stale-date arm to run" —
  is **already implemented** on this branch, by a commit outside this task's own lifecycle.
  `fetch-depth: 0` was added to the `build` job's single checkout step in commit `6e4e3cfae`
  ("ci: check out full history so the git-log-derived gates can see it"), landed 2026-11-25,
  two days after this task was created. It is not a plan artifact to (re-)write; it is a fact
  to verify and carry forward.
- Deliverable (2) — the three stale rows named in the task description
  (`FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Tactic/README.md`,
  `FormalSystem/Theorems/ProofMode/README.md`) — are **already fixed on `main`'s branch tip
  here**, also by a commit outside this task's lifecycle (`572f668f3`, "task 987 phase 8: status
  stamp and README stamps"). All three now carry a `2026-11-25` stamp equal to their directory's
  own last-commit date, and none of the three appear in `scripts/readme-date-baseline.txt` — the
  baseline was never widened to cover them, which is exactly what the deliverable required.
- Deliverable (3) — "the script prints a line naming any arm it skipped" — is the one
  genuinely **unimplemented** piece. `readme-lint.sh` already prints
  `Stale dates (info):       (skipped: shallow clone, no history to date directories against)`
  inside its summary block when `SHALLOW_CLONE=1`, but the final `RESULT: PASS`/`RESULT: FAIL`
  line — the one line every consumer actually keys on (a human skimming CI logs, or the
  `Report results` aggregating step, which only reads step `outcome`, never step stdout) —
  says nothing about the skip. A shallow-clone PASS and a full-history PASS are byte-for-byte
  identical at the `RESULT:` line today.
- Recommended approach: treat this as a small, surgical plan with two real tasks: (a) a
  verification-only phase confirming (1) and (2) are intact (re-run the lint script locally
  with full history and assert `Stale dates (new): 0`, `RESULT: PASS`), and (b) an
  implementation phase adding a `SHALLOW_CLONE`-conditioned annotation to both `RESULT:` lines
  in `scripts/readme-lint.sh`. No change to `.github/workflows/ci.yml` or
  `scripts/readme-date-baseline.txt` is needed.

## Context & Scope

Task 988's description targets three numbered deliverables against
`scripts/readme-lint.sh`'s Check 4 (stale `Last verified` dates) and its interaction with
`actions/checkout`'s shallow-by-default clone. The task was created 2026-11-23 against a
measurement taken on "one commit" at that time. This research re-measured against the current
branch tip (`dev/m7-ladder-continuation`) on 2026-11-27 and found the ground has moved: two of
the three deliverables were independently resolved by unrelated commits that landed in the
49-hour window between task creation and this dispatch. This report's job is to state precisely
what is already true, what still needs doing, and why — so the planning phase does not
re-propose work that is already done, and does not skip the one piece that remains.

## Findings

### Codebase Patterns

**`scripts/readme-lint.sh`'s shallow-clone detection** (current line numbers, confirmed against
the live file — the task description's cited line numbers 66-68, 250, 331 are from an earlier
snapshot and have not drifted materially):
- Lines 59-68: `SHALLOW_CLONE` is set via `git rev-parse --is-shallow-repository`.
- Line 250: the per-file stale-date comparison loop (`continue`s past the comparison when
  `SHALLOW_CLONE=1`).
- Line 331: the summary-block `STALE_LIST` recompute short-circuits to empty via
  `[ "$SHALLOW_CLONE" = "1" ] || for r in ...` — note this is `A || B` where `A` is the test and
  `B` is the loop; when `A` is true, `B` never runs and the command substitution captures no
  stdout, so `STALE_LIST` becomes empty, `STALE_TOTAL`/`STALE_NEW` are forced to `0`, and the
  gate at the bottom of the script sees zero new stale findings regardless of the real state of
  any README.
- Lines 345-349: the one place that already names the skip —
  `echo "Stale dates (info):       (skipped: shallow clone, no history to date directories against)"`
  — printed only in the `Summary` block, several lines before the terminal `RESULT:` line.
- Lines 412-427: the terminal gate. `RESULT: PASS` (line 424-425) and both `RESULT: FAIL`
  variants (lines 418, 420) are computed purely from `$MISSING`, `$BROKEN`, `$STALE_NEW`,
  `$NODATE_NEW` — `$SHALLOW_CLONE` is never referenced here. This is the actual gap: the one
  line every downstream reader keys on carries no shallow-clone signal.

**`.github/workflows/ci.yml`'s `build` job**: a single `Checkout repository` step
(`actions/checkout@v5`) serves the whole job, including the `readme-lint.sh` step
(`id: readme-lint`, lines 238-245) and the `check-header-attribution.sh --strict` step
immediately above it. Commit `6e4e3cfae` added `with: fetch-depth: 0` to that one checkout step,
with an inline comment (lines 28-43) that names both consumers (`check-header-attribution.sh`
and `readme-lint.sh`) and the specific failure mode each would exhibit at the default
`fetch-depth: 1` — the same failure modes this task's description independently measured. This
satisfies "state which and why": the chosen branch of the (1) either/or is "check out enough
history", not "fail loudly", and the comment already states the why inline at the point of use.

**`scripts/readme-date-baseline.txt`**: unchanged with respect to the three README paths named
in the task. `grep -c "FormalSystem/Tactic/README.md\|Automation/ProofMode\|Theorems/ProofMode"
scripts/readme-date-baseline.txt` returns 0 — none of the three were ever added to the baseline.
This is the deliverable-(2)-correct outcome (fix the README, don't widen the baseline); it
happened as a side effect of ordinary development, not a deliberate act against this task, but
the end state is the one the task asked for.

### External Resources

Not applicable — this is a pure shell/CI-wiring fix internal to the repository; no external
library or documentation was consulted.

## Recommendations

1. **Do not re-touch `.github/workflows/ci.yml`.** `fetch-depth: 0` is already on the one
   checkout step that matters, with a comment justifying the choice. A plan phase should verify
   this (one `grep -n "fetch-depth" .github/workflows/ci.yml` check and a read of the surrounding
   `with:` block) rather than re-deriving or re-stating the fix.
2. **Do not touch `scripts/readme-date-baseline.txt`, and do not re-stamp the three named
   READMEs.** Re-running `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` on
   the current tree (non-shallow; `git rev-parse --is-shallow-repository` reports `false` here)
   produces `Stale dates (new): 0`, `Missing dates (new): 0`, `RESULT: PASS`, and an empty
   "Baseline rows no longer matching a live finding" list. The three files already carry a
   `2026-11-25` `Last verified` stamp equal to their directory's own last-commit date
   (confirmed via `git log -1 --format=%cs -- <dir>` for all three). A plan phase should include
   this exact re-run as its verification step for deliverable (2), rather than proposing an edit.
3. **Implement deliverable (3) as a small, localized edit to `scripts/readme-lint.sh`'s terminal
   gate (lines ~412-427).** Concretely: compute a short annotation once
   (e.g. `SHALLOW_NOTE=""; [ "$SHALLOW_CLONE" = "1" ] && SHALLOW_NOTE=" [stale-date check
   SKIPPED: shallow clone]"`) and append it to all three `echo "RESULT: ..."` call sites (the
   two `FAIL` variants and the one `PASS`), so that:
   - `RESULT: PASS [stale-date check SKIPPED: shallow clone]` is visibly distinct from
     `RESULT: PASS` in any log, grep, or downstream consumer that only reads this one line —
     including the CI "Report results" aggregating step, which reads step `outcome` (not
     stdout) and so will never itself surface this distinction, making the script's own
     `RESULT:` line the only place a human or script reading raw logs can tell the two cases
     apart.
   - The existing `Stale dates (info): (skipped: ...)` line in the summary block is left as-is
     — it already does its job for a reader scanning the full summary; the terminal-line
     annotation is the complementary fix for a reader who only checks the last line.
   This is the one piece of the task's three deliverables not already satisfied by the branch's
   current state.
4. **Scope the plan narrowly.** Given (1) and (2) are already-true facts to verify rather than
   work to do, the actual implementation surface is a handful of lines in one file. A
   single-phase plan (verify (1) and (2), implement and self-test (3)) is appropriately sized;
   splitting this into multiple phases would not track any real seam in the work.

## Decisions

- Treat deliverables (1) and (2) as **verify, do not re-implement**: the branch's current state
  already satisfies both, via commits `6e4e3cfae` and `572f668f3` respectively, neither of which
  belongs to this task's own lifecycle. Re-doing this work would be redundant and would risk
  reverting or duplicating an already-correct state.
- Treat deliverable (3) as the task's actual remaining implementation surface: a `SHALLOW_CLONE`-
  conditioned annotation on `scripts/readme-lint.sh`'s terminal `RESULT:` lines (all three call
  sites: both `FAIL` variants and the one `PASS`).
- Do not propose any change to `scripts/readme-date-baseline.txt`: the task explicitly forbids
  widening the baseline as a way to satisfy deliverable (2), and no baseline change is needed
  since the three rows were never added to it and are confirmed non-stale on the current tree.

## Risks & Mitigations

- **Risk**: a plan or implementation phase re-applies `fetch-depth: 0` or re-stamps the three
  READMEs as "new" work, producing a no-op or duplicate-effort commit, or worse, conflicting with
  the commits that already made this true if a sibling task or concurrent dispatch touches the
  same lines. **Mitigation**: this report states the exact commit hashes (`6e4e3cfae`,
  `572f668f3`) and the exact current-state verification commands above; the plan should cite
  them rather than re-deriving from the (now stale) task-description measurement.
- **Risk**: the `RESULT:` line annotation is added only to the `PASS` branch and omitted from the
  `FAIL` branches (lines 418/420), leaving a shallow-clone `FAIL` (e.g. a broken reference found
  alongside a skipped stale-date arm) silently indistinguishable from a full-history `FAIL`.
  **Mitigation**: the recommendation above explicitly calls out all three `RESULT:` echo call
  sites, not just the `PASS` one.
- **Risk**: scope creep into other `*-lint.sh`/gate scripts with similar shallow-clone or
  partial-check behavior (e.g. `check-header-attribution.sh`, which this research incidentally
  surfaced as sharing the same `fetch-depth` dependency). **Mitigation**: task 988's
  `file_scope` is explicitly `scripts/readme-lint.sh`, `.github/workflows/ci.yml`,
  `scripts/readme-date-baseline.txt`; this task's own deliverables name only `readme-lint.sh`'s
  stale-date arm. Any analogous gap in `check-header-attribution.sh` is out of this task's scope
  and, if real, belongs in a separate task.

## Context Extension Recommendations

- none — this is a narrow, self-contained script/CI fix; no gap in `.claude/context/` was
  identified during this research.

## Appendix

- Search queries / commands used:
  - `sed -n '1,520p' scripts/readme-lint.sh` (full script read, in two passes)
  - `grep -n "SHALLOW_CLONE\|RESULT:\|ENFORCE_README_DATES\|exit " scripts/readme-lint.sh`
  - `grep -n "readme-lint\|checkout\|fetch-depth" .github/workflows/ci.yml`
  - `sed -n '1,60p'` and `sed -n '220,260p'` and `sed -n '340,430p'` of `.github/workflows/ci.yml`
  - `git log --oneline -5 -- .github/workflows/ci.yml` / `-- scripts/readme-lint.sh` /
    `-- scripts/readme-date-baseline.txt`
  - `git show 6e4e3cfae`, `git show 11c34b470 --stat`, `git show e07cf997f --stat`,
    `git show 4d98892be --stat` (provenance checks)
  - `git log --oneline -- FormalSystem/Automation/ProofMode/README.md
    FormalSystem/Tactic/README.md FormalSystem/Theorems/ProofMode/README.md`
  - `git log -1 --format=%cs -- <dir>` for each of the three named directories/files
  - `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` (live re-run against the
    current, non-shallow tree)
  - `git rev-parse --is-shallow-repository` (confirmed `false` on this working tree)
  - `jq '.active_projects[] | select(.project_number==988)' specs/state.json` (task metadata)
- References: `scripts/readme-lint.sh`, `.github/workflows/ci.yml`,
  `scripts/readme-date-baseline.txt`, commits `6e4e3cfae70e73ccb91a48f950b84547639de240`,
  `572f668f3`, `11c34b47040ab0f2e9b0ab7c131a7890a6009736`, `e07cf997febdb8b7da0376c3543e760f21a5318f`.
