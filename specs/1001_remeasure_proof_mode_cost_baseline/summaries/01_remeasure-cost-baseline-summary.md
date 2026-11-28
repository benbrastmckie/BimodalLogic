# Implementation Summary: Task #1001

- **Task**: 1001 - remeasure_proof_mode_cost_baseline
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T10:30:00Z
- **Completed**: 2026-11-28T11:25:00Z
- **Effort**: ~1 hour
- **Dependencies**: None hard. Sequencing: lands before `proof_mode_reprove_perpetuity`.
- **Artifacts**: plans/01_remeasure-cost-baseline.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`docs/development/proof-mode-cost-baseline.md` pinned measured-surface commit `9dedc3977` while
the surface head had moved, so `scripts/proof-mode-cost-baseline.sh` exited 3 before measuring
anything and every figure in the document described a surface that was not in the tree. The
exit-3 refusal also masked a harder defect: the probe no longer elaborated at all, because two
`FormalSystem.Theorems.ProofMode.futureCollapse` references were left behind when that rule moved
to `FormalSystem.Theorems.TemporalDerived`. This task repaired the probe, committed the repair
alone so it became the measured-surface head, took one authoritative measurement under the shared
build-guard lock, refreshed exactly the figures the landed run moved, and reconciled the record
count and corpus claims in the three satellite records that carried stale versions of them. The
no-flag script run now exits 0 against the document's own pin.

## What Changed

- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` — the two stale
  `FormalSystem.Theorems.ProofMode.futureCollapse` references (lines 513, 968) renamed to
  `FormalSystem.Theorems.TemporalDerived.futureCollapse`. Exactly 2 insertions / 2 deletions; no
  other line touched. Committed alone as `dc5939dfd`, which is the new measured-surface head.
- `docs/development/proof-mode-cost-baseline.md` — re-pinned to `dc5939dfd518c2fa526fe51f24
  1e9cb8f3521e37` and dated 2026-11-28; refreshed every heartbeat cell the landed run moved
  (one `lintro` cell, all five rewrite-ladder cells, both simplifier cells, three of seven
  cost-per-tier cells) plus the corpus heartbeat max (491 -> 674) and wall clock (389 -> 371 ms);
  restated the nested-rewrite heartbeat claim as a mean rather than a law; added the
  size/heartbeat decoupling finding; replaced the "48, not 52" subsection and the corpus-coverage
  claim with the live 48-of-109 ratio naming the five unmirrored modules; added a section stating
  what the page does **not** supply to a downstream adequacy gate; made the re-measure obligation
  concrete in Reproduction; and recorded same-host run-to-run wall-clock variance.
- `specs/evidence/proof-mode-cost-baseline/README.md` — record count corrected from 73 to
  "74 reprove + 1 compare = 75" with `Compare.scriptMP` named and the arithmetic stated for
  checking; both occurrences of the dead `ProofMode*Test.lean` glob replaced; the corpus
  breakdown replaced with the live per-module positive/guarded table and a mirrored-or-not column.
- `scripts/proof-mode-cost-baseline.sh` — header-comment record count corrected, line-neutrally.
  No executable line changed.
- `docs/development/README.md` — "the 48-script acceptance corpus" restated as
  "a 48-of-109-script acceptance corpus".
- `specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md` — new; the landed
  run's figures with the full per-record diff, so the document edits are traceable to a recorded
  measurement rather than to a re-measurement.

No Lean declaration, theorem statement or proof was introduced or changed. The only `.lean` file
touched is the evidence probe, which lies outside every library source root.

## Decisions

- **Repaired the probe rather than deferring it.** The task's DONE WHEN requires exit 0, which was
  unreachable while the probe failed to elaborate. Committed alone so the staleness gate's
  commit-granular comparison sees the probe it will actually measure.
- **Edited only the cells the landed run actually moved.** The plan anticipated updating all seven
  cost-per-tier heartbeats and the `lintro` prose endpoints; measurement showed three and zero
  respectively. Rewriting unchanged cells would have manufactured churn in a document whose whole
  point is that its figures are traceable.
- **Kept 371 ms as the wall-clock figure and stated the variance instead of chasing it.** The
  provenance run measured 371 ms; an immediately following re-run on the same host at the same
  commit measured 478 ms, ~29% higher, with every heartbeat and term size identical. Swapping to
  the newest number would be arbitrary, so the document now names the spread.
- **Made the script's header correction exactly line-neutral.** `--help` is a hardcoded
  `sed -n '3,42p'` over the script's own header, so a longer comment silently truncates the usage
  block from the bottom while still exiting 0. The arithmetic enumeration lives in the evidence
  README instead; the executable line was left untouched per the plan's own constraint.
- **Stated the probe's stale source attribution rather than repairing it.** 31 of the 48 mirrors
  name `ProofModeTest.lean` as their source, and that module is now a pure import aggregator with
  zero fixtures. No figure is affected (the mirrors are the probe's own copies and elaborate
  clean), but the attribution no longer resolves. Re-attributing 31 mirrors is outside scope and
  is recorded as a follow-up.

## Plan Deviations

- **Phase 2**, determinism `cmp`: **deferred to Phase 5**. `--json` also runs the script's Stage 1
  staleness gate, so before the Phase 3 re-pin both runs exit 3 with empty output and `cmp` passes
  vacuously. Re-run after the re-pin: two 75-record runs, byte-identical.
- **Phase 2**, Scope Hypothesis: **altered**. The landed heartbeat-change count is **41**, not the
  predicted 66. Research's prediction was taken against measured surface `8f1cb6ddc`; sibling
  record 945 then landed four commits touching the surface (+189/-43 over 7 files, including the
  measured rule module `ModalTemporalBoolean.lean`), carrying the head to `b728c78a3` before this
  task's repair carried it to `dc5939dfd`. Every other predicted bound held exactly: 75 records,
  identical keys and 25-field sets, zero axiom changes, zero outcome changes, exactly one
  `term_size` change (`ProofModeTest.m17`, 93 -> 95).
- **Phase 3**, `lintro` prose: **altered** — no edit was needed. Endpoints 20 (n=1) and 183 (n=16)
  are unchanged and the slope is 10.87, which still rounds to the document's "about 10.9 per
  level". Only the n=9 table cell moved (110 -> 109).
- **Phase 3**, cost-per-tier table: **altered** — three of seven heartbeat cells moved, not all
  seven. The two Views rows, `lstart; lapply; lexact` and `lintro; lexact` are measured unchanged
  and were left alone.
- **Phase 3**, corpus coverage denominator: **altered** — the live figure is **48 of 109** positive
  acceptance scripts, not the 48 of 97 the recorded decision's wording anticipated. The corpus is
  213 `^example` across 10 example-carrying modules, not the plan's 200 across 13. The recorded
  decision's *route* is unchanged (keep the 48-mirror cohort, state the ratio honestly, name the
  unmirrored modules); only the denominator was re-measured rather than carried.
- **Phase 4**, dead glob: **altered** — the glob occurs **twice** in the evidence README (the
  reproduction sweep and the "Mirrors are a second copy" `git diff --stat` command). Both were
  replaced; the plan named only the first.
- **Phase 4**, script header: **altered** — the correction had to be line-neutral because of the
  `--help` coupling described under Decisions.
- **Phase 3**, run-to-run timing variance: **added** beyond the plan. Observed during Phase 5's
  independent no-flag run, and material to a reader reproducing the page.

## Verification

- Build: **Success**. `lake build` green at 3029 jobs and `lake build BimodalTest` green at 3117
  jobs, both through `.claude/scripts/lake-build-guard.sh`, detached with a bounded `kill -0` wait.
- **The task's DONE WHEN**: `bash scripts/proof-mode-cost-baseline.sh` with no flags exits **0**
  against the document's own pin ("measured-surface pin `dc5939dfd...` matches the current head",
  75 records collected, field sets agree).
- Determinism contract: two `--json` runs, 75 records each, `cmp` **byte-identical**.
- Field-set divergence (exit 2): **none arises**. `--check-fields` exits 0 with 25 fields, and the
  emitted key set is identical old-to-new. The task instructed that a divergence be reported
  rather than normalised; the honest report is that there is none.
- Every document figure verified against the landed dataset **mechanically, cell by cell** — 63
  assertions covering all 16 `lintro` rows (term size and heartbeats), all 5 rewrite rows, both
  simplifier rows, all 7 cost-per-tier rows (term size, heartbeats and axiom set), all 6 corpus
  rows, all 3 axiom-set counts and the 3 COMPARE fields. **All 63 matched.** Re-checked after the
  independent Phase 5 no-flag run: every deterministic figure reproduced exactly; only wall clock
  moved (371 -> 478 ms), which is the variance the document now names.
- Diff audit: every changed table cell in the document is a heartbeat cell or one of the two
  corpus rows. **No** term size, residual, fitted-law, axiom-set, outcome-count or COMPARE value
  changed.
- Row-count reconciliation, verified against the emitted dataset rather than the enumeration being
  checked: 75 = 74 `#reprove_record` + 1 `#compare_record` (grep 74/1; sidecar `records_by_stage`
  `{reprove: 74, compare: 1}`); 74 = 48 mirrors + 16 ladder + 5 rewrite + 2 simplifier + 2 views +
  1 `Compare.scriptMP`, confirmed by grouping the dataset's own record keys by namespace; and the
  48 mirrors are 48 of the 109 positive acceptance scripts at the measured surface.
- Sorry count: **0**. Vacuous count: **2**, unchanged from the pre-task baseline at `b0b241538`.
  Axiom count: **14**, unchanged from that same baseline. No `.lean` file under any library source
  root was touched by this task at all, so none of the three is attributable to it.
- `bash scripts/typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`, baseline-unchanged.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4`: PASS, no finding naming any
  path this task touched.
- Tests: N/A (no test file changed); the test library nonetheless builds green, which is what makes
  the published acceptance-corpus counts describe a library that compiles.
- Files verified: Yes.

### Scoped discharge, and the deferral

Per this dispatch's batch-gate directive, the complete gate set is **DEFERRED to the orchestration
close**, not independently run here. The scoped discharge is the narrowing invocation
`bash .claude/scripts/verify-touched.sh --task-dir <this task dir> <this task's five paths>`,
run once over the whole set.

That resolver **widened to the full 98-suite battery**, because `specs/**`, `scripts/**` and
`docs/**` paths carry no suite-map row — the documented OWED-NOT-PAID fallback, recorded in this
task's `records/full-sweep-owed.jsonl`. Its result is therefore branch-wide, not
phase-attributable, and was read **per suite** rather than by exit code: 84 passed, 4 failed,
10 skipped of 98. All four failures were attributed individually and **none is attributable to any
path this task touched**:

| Suite | Cause | Attributable here? |
|---|---|---|
| `test-task-lookup-lib.sh` | needs `agent-system/extensions/core/scripts/lib/task-lookup-lib.sh`, a source store absent from this repo's filesystem (exit 2) | No |
| `test-lint-postflight-boundary.sh` | needs `skill-meta/SKILL.md` and `commands/task.md` from that same absent source store | No |
| `test-return-meta-status-vocabulary.sh` | `return_meta_extension_terminal_statuses` missing `assembled`/`consulted` — a status-vocabulary gap | No |
| `test-specs-artifact-corpus.sh` | 12 of 8397 artifact files zero-length — all `.gitkeep` placeholders under `specs/archive/` plus one stray `state.json`; **none under this task** | No |

## Impacts

- `proof_mode_reprove_perpetuity`'s gate one now quotes a live baseline rather than figures taken
  at a surface two record-generations old, which was this task's whole sequencing purpose.
- That gate is also now explicitly bounded. The baseline document states what it does **not**
  supply: one script-against-hand-proof comparison rather than a distribution, no hand-proof
  length for any of the three term-mode escapes, and 44% corpus coverage. The gate's "clear
  majority of entries" and "no entry needing a term-mode escape longer than its hand proof"
  clauses therefore cannot be read off this page alone, and the page now says so.
- The new pin `dc5939dfd` goes stale the next time anything under the measured surface is
  committed, and several not-started records downstream edit exactly that surface. The document's
  Reproduction section now carries the commit-first, three-flag re-measure recipe concretely, so
  the next re-measure does not have to rediscover it.

## Follow-ups

- **Re-attribute the 31 mirrors sourced from `ProofModeTest.lean`.** That module is now a pure
  import aggregator; the test-suite split redistributed its fixtures into the `ProofMode/`
  subdirectory. No figure is wrong, but the probe's source comments no longer resolve to a live
  fixture location for 31 of its 48 mirrors.
- **`--help` is coupled to the header's line count.** `sed -n '3,42p'` silently truncates the usage
  block from the bottom on any header growth while still exiting 0. Reading to a `# Usage:`
  sentinel instead would remove a trap the next header edit will otherwise hit.
- **Extending the probe to the 76 unmirrored positive scripts** remains open and was explicitly
  out of scope by recorded decision: it would invalidate rather than re-measure every corpus figure.
- **The pre-existing four-suite battery failures** above are unowned by this task and remain.

## References

- `specs/1001_remeasure_proof_mode_cost_baseline/plans/01_remeasure-cost-baseline.md`
- `specs/1001_remeasure_proof_mode_cost_baseline/reports/01_remeasure-cost-baseline.md`
- `specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md`
- `docs/development/proof-mode-cost-baseline.md`
- `specs/evidence/proof-mode-cost-baseline/README.md`
