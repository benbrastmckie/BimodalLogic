# Implementation Plan: Task #1001

- **Task**: 1001 - remeasure_proof_mode_cost_baseline
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None hard. Sequencing: lands before `proof_mode_reprove_perpetuity`, so that
  record's gate one quotes a live baseline.
- **Research Inputs**: specs/1001_remeasure_proof_mode_cost_baseline/reports/01_remeasure-cost-baseline.md
- **Artifacts**: plans/01_remeasure-cost-baseline.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `6f55bac98` (repo HEAD at plan authoring; measured-surface head
  `8f1cb6ddc56eedf26ec7574382228b1a0f2b3b78`)

## Overview

`docs/development/proof-mode-cost-baseline.md` pins measured-surface commit `9dedc3977`, the
surface head is `8f1cb6ddc`, and `scripts/proof-mode-cost-baseline.sh` therefore exits 3 before
measuring anything. Research established that the exit-3 refusal masks a harder problem: the probe
no longer elaborates at all, because two occurrences of
`FormalSystem.Theorems.ProofMode.futureCollapse` were left behind when that rule moved to
`FormalSystem.Theorems.TemporalDerived`. This plan repairs the probe, commits the repair on its own
so the staleness gate's commit-granular comparison sees the probe it will actually measure, takes
one authoritative measurement under the shared build-guard lock, and refreshes only the figures
research measured as moved. Done when the script exits 0 with no flags against the document's own
pin, every table is measured at the current surface, and the probe's row count is reconciled
against the acceptance-script count.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted from the task description was re-derived at plan
time against live state. Results, stated whether or not they changed anything:

| Description claim | Plan-time measurement | Verdict |
|---|---|---|
| Document pins `9dedc3977` | `docs/development/proof-mode-cost-baseline.md:14` carries `9dedc3977ec454a6c67d9f169df462ad414b3b74` | CONFIRMED |
| Surface head is `df5fa9449` | `git log -1 --format=%H -- <SURFACE>` returns `8f1cb6ddc56eedf26ec7574382228b1a0f2b3b78` | **STALE** — the surface moved again after task authoring; research measured the same `8f1cb6ddc` |
| Divergence is 17 files / +1526 | `git diff --stat 9dedc3977..8f1cb6ddc -- <SURFACE>` returns **31 files, +2461 / -714** | **STALE** — supersedes the description's figure |
| Script exits 3 (STALE BASELINE) | pin `9dedc3977` != head `8f1cb6ddc`, which is Stage 1's own refusal condition; research measured the exit-3 run directly | CONFIRMED |
| Probe row count 48 positive / 4 guarded | `grep -c '^example'` over `Tests/BimodalTest/Automation/ProofModeTest.lean` plus `Tests/BimodalTest/Automation/ProofMode/*.lean` returns **200** across 13 modules, classified 97 positive / 103 guarded | **STALE** — the 48/4 figure describes the corpus at the pin, not the tree; settled by the recorded decision below |
| Probe is at the surface head and compiles | `grep -n futureCollapse` on the probe returns the two stale identifiers at lines **513** and **968** | **NEW DEFECT** not in the description; it is why the task's DONE WHEN is unreachable without the repair |
| Script/README claim "73 records" | `grep -c '^#reprove_record'` = **74**, `grep -c '^#compare_record'` = **1**, so 75 records; the document's own "(75 records)" is correct | CONFIRMED defect, pre-existing at the pin |
| Measured surface is clean | `git status --porcelain -- <SURFACE>` is empty at `6f55bac98` | CONFIRMED |

### Research Integration

- The probe repair is in scope, not deferred: the task's own DONE WHEN cannot hold while the probe
  fails to elaborate, and research verified a scratch copy with exactly those two renames
  elaborates clean (exit 0, zero errors, 75 records).
- Research's per-record diff of the on-disk 2026-11-23 dataset against a fresh repaired run bounds
  the document edit precisely: 75 records both sides, identical keys, identical field sets, zero
  axiom changes, zero outcome changes, one `term_size` change (`ProofModeTest.m17`, 93 -> 95), and
  66 heartbeat changes. Term sizes, residuals, the fitted `5n^2 + 17n + 41` law, every axiom table
  and the COMPARE row are measured unchanged and must not be rewritten.
- Field-set divergence (exit 2) is measured not to arise: `--check-fields` exits 0 with 25 fields
  and the emitted key set is byte-identical old-to-new. The honest report under the task's
  "report a divergence rather than normalising it" instruction is that there is none.
- Two prose claims the new figures weaken are named explicitly for restatement (nested-rewrite
  heartbeat linearity; the corpus spread paragraph, where heartbeat max 671 now belongs to the
  3127-node script rather than the 4437-node one).
- The research figures are planning inputs, not landed values: they were taken by `lake env lean`
  on a scratch copy outside the shared lock and outside the script's own stamping. The landed run
  is the script's own, under the lock, after the repair commit.

### Prior Plan Reference

No prior plan. This is the task's first planning round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set, so no roadmap
phases are added. The task's own sequencing note (lands before `proof_mode_reprove_perpetuity`)
is carried in the Dependencies line above rather than inferred from a roadmap read.

## Goals & Non-Goals

**Goals**:

- Repair the two stale identifiers in the cost probe so it elaborates, and commit that repair on
  its own so it becomes the new measured-surface head.
- Take one authoritative measurement with the script, under the shared build-guard lock, with the
  pin and both stamps given explicitly.
- Refresh exactly the figures measured as moved in the baseline document, and re-pin the measured
  surface commit.
- Restate the corpus claim as a ratio of the current tree's positive acceptance scripts, naming
  which modules the probe does not mirror.
- Reconcile the 73/74/75 record-count error and the stale reproduction glob in the two satellite
  records that carry them.
- Reach exit 0 from the no-flag script run against the document's own pin.

**Non-Goals**:

- Extending the probe to mirror the current tree's 97 positive acceptance scripts. Settled by the
  recorded decision below; it would invalidate rather than re-measure every corpus figure.
- Wiring the script into any gate. The evidence README records the deliberate decision to leave
  the probe out of `scripts/check-evidence-probes.sh`'s `WIRED` allowlist, and a 48-mirror compile
  sweep per gate run is the cost that decision rejected.
- Changing what the baseline measures, the probe's measured cohort, the diagnostics schema, or any
  elaborator or rule under the measured surface.
- Touching any file in sibling task 945's declared file scope.
- Rewriting term sizes, residuals, the fitted law, axiom tables or the COMPARE row, all of which
  are measured unchanged.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A sibling lands a measured-surface commit between the repair commit and the measuring run, so the later no-flag run exits 3 | H | M | Re-read `git log -1 --format=%H -- <SURFACE>` immediately before the measuring run and again before writing the provenance line; if it moved, redo the measuring run rather than editing the pin |
| A dirty measured surface defeats the gate silently: it compares committed states only, so a measurement over an uncommitted probe is stamped with a commit whose probe is not the one measured | H | M | Assert `git status --porcelain -- <SURFACE>` is empty immediately before the measuring run; this closes the one hole the gate structurally cannot see |
| Sibling 945 is live on this same tree with five measured-surface files in its declared scope | M | M | This task's five paths are disjoint from 945's declared scope (verified against the dispatch territory block). Stage by explicit file list only, never a directory or glob add, and re-read each file immediately before editing it |
| The `.githooks/pre-commit` hook fires on Phase 1's staged `.lean` path and blocks on count drift a sibling's uncommitted `.lean` files caused | M | L | Measured green at the starting commit (`typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`, exit 0). If it blocks anyway, this is the hook's own documented concurrent-writer case: do NOT run `--fix` and stage `typst/generated/status.typ`, which would commit a sibling's drift. Report and wait instead |
| The wall-clock total will not reproduce across machines (research measured 283 ms against the document's 389 ms) | L | H | Take the landed value from the locked run only; leave the document's existing cross-machine-timing disclaimer intact rather than explaining the delta |
| The new pin goes stale again quickly: at least eight not-started records downstream edit the measured surface | M | H | Make the re-measure obligation explicit where it will be read, in the document's own Reproduction section, naming the three-flag invocation and the commit-first ordering. Not closed by this task, and stated as such |
| The pre-existing shell-suite baseline is read as a regression caused by this task | M | M | Baseline recorded below against a named starting commit; every criterion over that gate is phrased baseline-relative |

**Recorded gate baselines** (measured at plan time against starting commit `6f55bac98`, per
plan-format.md's "Baseline-relative criteria for a gate that is not green at the starting commit"):

- `bash .claude/scripts/tests/run-all.sh --only <the 20 suites `suite_selection_select` returns
  for this task's path set>`: **17 passed, 2 failed, 1 skipped, 20 total** — not green. The two
  failures are `test-gate-cache-equivalence.sh` (reported EXPECTED by the runner) and
  `test-lint-dead-command-recommendations.sh` (one assertion, against an external-source-store
  fixture this repo resolves outside its own filesystem). The skip is
  `test-manifest-scripts-sync.sh`, which requires a local `agent-system/extensions/` source store
  this repo does not have. None of the three is attributable to any path this task touches.
- `bash scripts/typst-sync-check.sh --counts-only`: **`MISMATCH_COUNT=0`, exit 0** — green.
- `bash scripts/proof-mode-cost-baseline.sh --check-fields`: exit 0, 25 fields (research
  measurement; re-confirmed as Phase 2 task work rather than carried).

## Decisions

- **The probe repair is in scope for this task.** The task's DONE WHEN requires exit 0, which
  cannot happen while the probe fails to elaborate, and the fix is a two-identifier rename with a
  research-verified clean result. Deferring it to a separate record would leave this task
  unachievable by its own completion criterion.
- **The 48-mirror cohort is kept and the corpus claim restated as a ratio.** This is the answer
  recorded in `.decisions.json` and relayed in this dispatch's Prior Decisions section, not a
  choice this plan makes afresh. The route is bounded, keeps every published figure comparable to
  the prior baseline, and does not block the downstream gate.
- **The recorded route discharges its named obligation, with one explicit addition.** The named
  obligation is that `proof_mode_reprove_perpetuity`'s gate one is only as trustworthy as the
  figures it quotes, so the gate must never be read as covering scripts the probe does not
  measure. Keeping the cohort and stating the 48-of-97 ratio discharges exactly that. The
  addition, which Phase 3 schedules as named work: the document must also state what it does
  **not** supply for that gate. It carries one script-against-hand-proof comparison row, and
  records the three term-mode escapes' own sizes but no hand-proof length for any of them — so
  gate one's "clear majority of entries" and "no entry needing a term-mode escape longer than its
  hand proof" clauses cannot be read off this document alone. Saying so in the document is the
  same obligation extended to a second way the gate could be over-read, not a new question; it is
  therefore scheduled here rather than returned as a `user_decision`.
- **No coupled generated surface is owed by any phase, and the one that appears in `file_scope`
  is not an authorization to regenerate it.** Phase 1 stages a `.lean` path, which is the
  `.githooks/pre-commit` hook's trigger, but the edit is two in-line identifier renames in a
  `specs/evidence/` probe and moves no line count under `FormalSystem/`, `Tests/` or
  `BimodalTools/` — the only quantities `typst/generated/status.typ` derives. It is therefore
  deliberately NOT declared in any phase's `Files to modify`. Measured at plan time:
  `scripts/plan-file-scope-harvest.sh` nonetheless appends `typst/generated/status.typ` to this
  plan's harvested `file_scope` on its own, because its generated-surface stage appends that path
  unconditionally (existence-conditional only) whenever the harvested set contains ANY `.lean`
  path. That append is correct for admission-overlap purposes and is left alone; it is not a
  licence to run `typst-sync-check.sh --fix` and stage the result, whose only possible content
  here is another writer's drift. The hook's own concurrent-writer contingency is carried in
  Risks & Mitigations instead.
- **Zero Lean goals.** Nothing in this task touches a proof, a theorem statement, or a
  declaration. The deliverables are an identifier rename in an evidence probe, one measurement,
  and four documentation edits. No `sorry`, no new axiom, no strategic-sorry division point, and
  no `## Planned Strategic Sorries` section. `## Lean Challenge Statements` therefore carries the
  zero-goal marker, per plan-format.md's "Zero Lean Goals" subsection.
- **The satellite records are edited, not left to a follow-up.** The 73-record claim, the dead
  reproduction glob and the stale corpus breakdown in
  `specs/evidence/proof-mode-cost-baseline/README.md`, `scripts/proof-mode-cost-baseline.sh`'s
  header comment and `docs/development/README.md` are all pre-existing defects in the apparatus
  this task's own DONE WHEN reads ("the probe row count is reconciled against the acceptance-script
  count the README explains"). Leaving them would make the reconciliation unverifiable against the
  record that is supposed to explain it.
- **Every file this task touches is outside the measured surface except the probe.** Confirmed by
  reading the script's own `SURFACE` array: it holds `FormalSystem/Automation/ProofMode`,
  `FormalSystem/Theorems/ProofMode`, `BimodalLib/Diagnostics` and the probe path only. The
  document, both READMEs and the script itself are excluded by design, so the Phase 3 and Phase 4
  edits structurally cannot re-stale the new pin.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3, 4 | 2 |
| 4 | 5 | 3, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Repair the Probe and Commit It Alone [COMPLETED]

**Goal**: Make `cost-probe.lean` elaborate again, and land that repair as its own commit so it
becomes the measured-surface head the next phase measures against.

**Tasks**:

- [x] Re-read `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` immediately before
      editing (sibling 945 is live on this tree), and confirm `grep -n futureCollapse` still
      reports exactly the two occurrences at lines 513 and 968.
- [x] Confirm the replacement target exists: `FormalSystem.Theorems.TemporalDerived.futureCollapse`
      is defined at `FormalSystem/Theorems/TemporalDerived.lean:882` and already named by the live
      fixture `Tests/BimodalTest/Automation/ProofMode/TemporalBooleanTest.lean:45`. If the
      declaration is not there, STOP and report rather than guessing a namespace.
- [x] Rename both occurrences from `FormalSystem.Theorems.ProofMode.futureCollapse` to
      `FormalSystem.Theorems.TemporalDerived.futureCollapse`. Change nothing else in the probe.
- [x] Establish library build state through `.claude/scripts/lake-build-guard.sh build -- build
      BimodalLib`, detached under `context/patterns/bounded-build-waiter.md`'s bounded `kill -0`
      wait with a hard timeout. Never a bare `lake`.
- [x] Elaborate the repaired probe directly: `lake env lean` on the probe, expecting exit 0, zero
      errors, and 75 emitted records. The script itself cannot serve here: its Stage 1 still reads
      the document's old pin and would refuse before reaching the probe.
- [x] Commit this one file by explicit single-file pathspec. Do not stage anything else, and do
      not use a directory or glob pathspec.
- [x] Record the resulting commit sha (`dc5939dfd518c2fa526fe51f241e9cb8f3521e37`); it is the new measured-surface head and Phase 2's pin and
      stamp value.

**Timing**: 0.5 hours (plus detached build wait, which is bounded, not attended).

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the edit is two in-line identifier renames in a standalone evidence probe
that nothing in the library imports, so the covering checks are the probe's own `lake env lean`
elaboration under the build guard — the only thing this edit can actually break — together with
`bash .claude/scripts/verify-touched.sh specs/evidence/proof-mode-cost-baseline/cost-probe.lean`,
run once over this phase's whole declared set, with whatever that resolver records as OWED carried
to the orchestration close.

**Files to modify**:

- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` - rename the two stale
  `FormalSystem.Theorems.ProofMode.futureCollapse` occurrences (lines 513, 968) to
  `FormalSystem.Theorems.TemporalDerived.futureCollapse`

**Verification**:

- `lake env lean` on the repaired probe exits 0 with zero errors and 75 records emitted.
- `grep -c 'FormalSystem.Theorems.ProofMode.futureCollapse'` on the probe returns 0, and
  `grep -c 'FormalSystem.Theorems.TemporalDerived.futureCollapse'` returns 2.
- `git log -1 --format=%H -- FormalSystem/Automation/ProofMode FormalSystem/Theorems/ProofMode
  BimodalLib/Diagnostics specs/evidence/proof-mode-cost-baseline/cost-probe.lean` now returns this
  phase's own commit sha, confirming the probe repair moved the surface head.
- `git show --stat HEAD` names exactly one file.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, baseline-unchanged
  against the `MISMATCH_COUNT=0` measured at starting commit `6f55bac98`. A non-zero count whose
  drift is attributable to another writer's uncommitted `.lean` files is the hook's documented
  concurrent-writer case, reported rather than regenerated.

---

### Phase 2: Take the Authoritative Measurement [COMPLETED]

**Goal**: Produce the one locked, correctly stamped measurement run the document's figures will be
written from, and capture its output durably so an interrupted later phase does not have to
re-measure.

**Tasks**:

- [x] Assert `git status --porcelain -- FormalSystem/Automation/ProofMode
      FormalSystem/Theorems/ProofMode BimodalLib/Diagnostics
      specs/evidence/proof-mode-cost-baseline/cost-probe.lean` is empty. A dirty surface is the one
      hole the staleness gate structurally cannot see; do not proceed past a non-empty result.
- [x] Re-read `git log -1 --format=%H -- <the same four surface paths>` and confirm it equals
      Phase 1's commit sha. If a sibling moved it, stop and re-run Phase 1's verification against
      the new head rather than measuring against a head the probe is not at.
- [x] Confirm the library is built to completion via `.claude/scripts/lake-build-guard.sh`,
      detached with a bounded waiter if a build is needed.
- [x] Run `bash scripts/proof-mode-cost-baseline.sh --check-fields` and record its exit status and
      field count. This is Phase 2's own re-derivation of the no-divergence finding, not a carried
      figure.
- [x] Run the measuring invocation exactly once:
      `bash scripts/proof-mode-cost-baseline.sh --pin <Phase 1 sha> --stamp-commit <Phase 1 sha>
      --stamp-date <today's UTC date>`. `--pin` is required because the document still carries the
      old pin at this moment; `--stamp-commit` must be the surface head, not `git rev-parse --short
      HEAD`, which is the script's default and would stamp an unrelated repository commit.
- [ ] Verify the determinism contract: two `bash scripts/proof-mode-cost-baseline.sh --json` runs,
      `cmp` byte-identical. *(deviation: deferred to Phase 5 — `--json` also runs the Stage 1 staleness gate, so before the Phase 3 re-pin both runs exit 3 with empty output and `cmp` passes vacuously)*
- [x] Write every measured figure needed by Phase 3 into
      `specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md`: the `lintro`
      ladder heartbeat column at n = 1..16, the nested-rewrite heartbeat column at d = 0..4 with
      per-level deltas, both simplifier rows' heartbeats, every cost-per-tier heartbeat, the
      corpus heartbeat min/median/max, the corpus wall-clock total, the one changed `term_size`,
      and the `--check-fields` result. Create the `records/` directory if absent.
- [x] Diff the fresh records against the on-disk prior dataset per record key and confirm research's
      bounding claim holds at the landed run: identical record keys, identical field sets, zero
      axiom-set changes, zero outcome changes. Record any disagreement in the figures file instead
      of silently adopting it.

**Timing**: 1 hour (dominated by the bounded build wait, if a build is needed).

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output for
this phase's paths (generated data under the gitignored `data/` tree plus one `specs/**` records
file), so no shell suite covers them and none is claimed; the covering check is the script's own
exit status plus the `--json` `cmp` determinism contract.

**Scope Hypothesis**: The landed figures are expected to match research's measured bounds — 75
records, identical keys and field sets, zero axiom changes, zero outcome changes, exactly one
`term_size` change (`ProofModeTest.m17`, 93 -> 95), 66 heartbeat changes — carried from
`specs/1001_remeasure_proof_mode_cost_baseline/reports/01_remeasure-cost-baseline.md`'s
per-record diff of `data/proof-mode-diagnostics.jsonl` against a fresh repaired run. Confirm by
the per-record diff task above against the landed locked run; the wall-clock total is expected
NOT to match (host variation, not drift) and is taken from the locked run alone.

**Files to modify**:

- `data/proof-mode-diagnostics.jsonl` - regenerated by the measuring run; gitignored generated
  data, not committed
- `data/proof-mode-diagnostics_metadata.json` - regenerated sidecar; gitignored, not committed
- `specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md` - new; the landed
  run's figures, so Phase 3 edits from a recorded measurement rather than re-measuring

**Verification**:

- The measuring invocation exits 0.
- `bash scripts/proof-mode-cost-baseline.sh --check-fields` exits 0 with 25 fields, confirming no
  field-set divergence (exit 2) arises. The honest report under the task's divergence instruction
  is that there is none.
- `data/proof-mode-diagnostics.jsonl` holds 75 records; `data/proof-mode-diagnostics_metadata.json`
  carries the Phase 1 commit and today's UTC date as its stamps.
- `cmp` on two `--json` runs reports no difference.
- `specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md` exists and is
  non-empty, carrying every figure Phase 3 names.

---

### Phase 3: Refresh the Baseline Document [COMPLETED]

**Goal**: Update every figure in `docs/development/proof-mode-cost-baseline.md` that the landed
measurement moved, re-pin the measured surface commit, restate the two claims the new figures
weaken, restate the corpus claim as a ratio, and record the re-measure obligation where it will be
read.

**Tasks**:

- [x] Re-read the document immediately before editing.
- [x] Provenance block (around line 14): re-pin **Measured surface commit** to the Phase 1 sha and
      update **Date** to the measuring run's UTC date. Leave the toolchain and machine lines alone.
- [x] Headline `lintro` table (around lines 59-77): update the `heartbeats` column only, from the
      records file. Leave term size, the `5n^2 + 17n + 41` column and the residual column
      untouched — all measured unchanged.
- [x] Headline prose: update the "Heartbeats are linear" sentence's endpoint values; keep "about
      10.9 per level" if the landed slope still rounds there, and keep the extrapolations at depth
      50 and 100 and the off-curve `n = 1` explanation, all measured unchanged. *(deviation: altered — no edit was needed. The landed endpoints are 20 at n=1 and 183 at n=16, both unchanged, and the slope is 10.87, which still rounds to "about 10.9". Only the n=9 table cell moved, 110 -> 109.)*
- [x] Nested-rewrite table (around lines 105-111): update the `heartbeats` column only. Leave term
      size, the +346 delta column and the `[propext]` axiom column untouched.
- [x] Nested-rewrite prose: restate "Heartbeats are linear too, about +13 per level" as a **mean**
      rather than a law, naming the landed per-level deltas, because they are no longer
      near-uniform. Keep the exact +346 term-node law stated as a law.
- [x] Simplifier table (around lines 133-136): update both heartbeat values. Keep both term sizes
      and both axiom sets. Re-check the "roughly doubles in both" sentence against the landed size
      and heartbeat ratios and adjust only if it no longer holds. *(landed ratios: size 2.274, heartbeats 2.318 — "roughly doubles in both" still holds, left unadjusted.)*
- [x] Cost-per-tier table (around lines 158-166): update the `heartbeats` column for all seven
      rows. Leave every term size and every axiom set untouched, and keep the "size and foundation
      are independent axes" reading of the `lintro; lexact` row, which the unchanged axiom sets
      still support. *(deviation: altered — only three of the seven heartbeat cells moved: `lrewrite` at depth 0 (102 -> 108), `lsimp only` 1 rule (115 -> 129), `lsimp only` 2 rules (249 -> 299). The two Views rows, `lstart; lapply; lexact` and `lintro; lexact` are all measured unchanged and were left alone.)*
- [x] Corpus table (around lines 177-184): update "Heartbeats, min / median / max" and "Total
      wall-clock elaboration". Leave Scripts, the term-size row, and both outcome counts untouched.
- [x] Corpus-spread paragraph (around lines 200-205): add that heartbeat max now belongs to the
      3127-node script rather than the 4437-node one, so size and heartbeats visibly decouple at
      the top of the corpus. Keep the existing claim that the three largest by term size are the
      same three `ModalTemporalBooleanTest` scripts, measured unchanged.
- [x] *(deviation: altered — the landed denominator is **109** positive acceptance scripts, not the 97 the recorded decision's wording anticipated; the corpus is 213 `^example` across 10 example-carrying modules, not 200 across 13. The decision's route is unchanged; the denominator was re-measured live rather than carried.)* Corpus heading and the "48, not 52" subsection (lines 175 and 207-210): replace "All 48
      positive acceptance scripts" with the honest ratio — 48 of the 97 positive acceptance scripts
      at the measured surface — and name which modules the probe does not mirror. Replace the
      "48, not 52" grep and breakdown, which no longer reproduce: the five flat fixture modules are
      gone, `ProofModeTest.lean` is now a pure import aggregator with zero fixtures, and the corpus
      is 200 `^example` declarations across 13 modules under
      `Tests/BimodalTest/Automation/ProofMode/`, 97 positive and 103 guarded.
- [x] Add, in the "Script against hand proof" section, what this document does **not** supply for a
      downstream adequacy gate: one comparison row, not a distribution, and the three term-mode
      escapes' own sizes with no hand-proof length for any of them. State that an aggregate or
      majority-of-entries claim cannot be read off this page alone. (This discharges the addition
      recorded in `## Decisions`.)
- [x] Reproduction section (around lines 27-50): state the re-measure obligation concretely — the
      three-flag invocation `--pin <new surface head> --stamp-commit <same sha> --stamp-date
      <YYYY-MM-DD>`, that `--stamp-commit` must be the surface head and not `git rev-parse --short
      HEAD`, and that the probe repair (or any surface change) must be **committed before**
      measuring, because the gate compares committed states only.
- [x] Leave the "(75 records)" figure alone; it is already correct. Leave the cross-machine-timing
      disclaimer in "What this document does not claim" intact.
- [x] Stage and commit this one file by explicit single-file pathspec.

**Timing**: 1 hour.

**Depends on**: 2

**Verification Tier**: prose

**Tier Justification**: a markdown-only figure and prose refresh with no compile or elaboration
surface, and `suite_selection_select` returns `__FULL_SWEEP__` as its entire output for this
phase's single path, so the covering checks are the diff read-through confirming every changed
hunk is prose or a table cell, plus
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
(gate 4 is the real check for a deploy-consumer path outside `specs/**`; naming gate 3 would make
every selected gate SKIP).

**Scope Hypothesis**: The edit is expected to be confined to the heartbeat columns of four tables,
two corpus-table rows, the provenance pin and date, and five prose passages — with term sizes,
residuals, the fitted law, every axiom set, both outcome counts and the COMPARE row all left
untouched. Carried from the research report's per-record diff (zero axiom changes, zero outcome
changes, one `term_size` change, 66 heartbeat changes). Confirm against
`specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md` before editing: if the
landed run moved a term size, a residual or an axiom set, widen the edit and say so in the
progress record rather than preserving the prediction.

**Files to modify**:

- `docs/development/proof-mode-cost-baseline.md` - re-pin the provenance commit and date; refresh
  the heartbeat columns of the `lintro`, nested-rewrite, simplifier and cost-per-tier tables and
  the corpus heartbeat and wall-clock rows; restate the nested-rewrite heartbeat claim as a mean;
  restate the corpus spread and the corpus-coverage claim as a ratio; replace the "48, not 52"
  subsection; add the gate-readability caveat; make the re-measure obligation concrete in
  Reproduction

**Verification**:

- `grep -n '9dedc3977'` on the document returns nothing, and the provenance line names the Phase 1
  sha.
- `grep -n 'All 48 positive acceptance scripts'` returns nothing.
- Every heartbeat value in the four tables and the corpus row matches
  `specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md`, checked cell by
  cell rather than by spot sample.
- `git diff` on the document shows no change to any term-size cell, any residual cell, any axiom
  cell, either outcome count, or the COMPARE table.
- The diff read-through confirms every changed hunk is prose or a table cell, with no code fence
  or command altered except the Reproduction section's deliberate three-flag invocation.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4
  /home/benjamin/Projects/BimodalLogic` reports no finding naming
  `docs/development/proof-mode-cost-baseline.md`.

---

### Phase 4: Reconcile the Satellite Records [COMPLETED]

**Goal**: Correct the record-count error, the dead reproduction glob and the stale corpus
breakdown in the three files outside the baseline document that carry them, so the DONE WHEN's
reconciliation is verifiable against the record that is supposed to explain it.

**Tasks**:

- [x] Re-read each of the three files immediately before editing.
- [x] `specs/evidence/proof-mode-cost-baseline/README.md`, file-role table (line 14): change "73
      `#reprove_record` invocations" to 74, and name the `Compare` namespace's own `scriptMP`
      reprove record in the enumeration, which currently omits it (48 mirrors + 16 ladder + 5
      rewrite + 2 simplifier + 2 views = 73, plus `scriptMP` = 74, plus the one `#compare_record`
      = 75 emitted records).
- [x] *(deviation: altered — the dead glob occurs TWICE in this file, at the reproduction sweep and again in the "Mirrors are a second copy" section's `git diff --stat` command. Both were replaced; the plan named only the first. The second's claim was also weakened honestly: it is empty for the baseline work's own commits, not across all later history.)* Same file: replace the dead reproduction glob. `Tests/BimodalTest/Automation/ProofMode*Test.lean`
      now resolves to the empty `ProofModeTest.lean` aggregator alone; the replacement sweep is
      `Tests/BimodalTest/Automation/ProofModeTest.lean Tests/BimodalTest/Automation/ProofMode/*.lean`.
- [x] Same file: replace the corpus breakdown with the current tree's per-module positive/guarded
      counts, confirming each by grep rather than copying this plan's table.
- [x] *(deviation: altered — the correction had to be made exactly line-NEUTRAL. `--help` is a hardcoded `sed -n '3,42p'` over this same header, so a longer comment silently truncates the usage block from the bottom while still exiting 0. The arithmetic enumeration lives in the evidence README instead; the executable line was not touched, per this item's own constraint.)* `scripts/proof-mode-cost-baseline.sh`, header comment (line 8): change "-- 73 records" to 74
      reprove records plus one compare record = 75, and name `scriptMP` in the enumeration. Comment
      only; change no executable line.
- [x] `docs/development/README.md` (line 25): replace "the 48-script acceptance corpus" with the
      ratio form matching Phase 3's restatement.
- [x] Verify by grep that no "73" record-count claim survives in either file, and that the surviving
      arithmetic is self-consistent.
- [x] Stage and commit these three files by explicit file list, never a directory or glob pathspec.

**Timing**: 0.5 hours.

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the edits are a comment-only change to one shell script plus two markdown
record corrections with no executable or compile surface, and the covering check is
`bash .claude/scripts/verify-touched.sh specs/evidence/proof-mode-cost-baseline/README.md
scripts/proof-mode-cost-baseline.sh docs/development/README.md`, run once over the whole declared
set.

**Scope Hypothesis**: Exactly three files carry the stale claims — the evidence README (record
count, reproduction glob, corpus breakdown), the script's header comment (record count), and
`docs/development/README.md` (the 48-script phrase) — carried from the research report's
recommendations 6 and 7 and re-derived at plan time by `grep -rn '73'` over the two files and
`grep -n` on `docs/development/README.md:25`. Confirm at implementation time with a repository-wide
`grep -rn` for the "73 record" and "48-script" shapes, excluding `specs/1001_*` and
`data/`; if a fourth carrier turns up, add it to this phase rather than deferring it.

**Files to modify**:

- `specs/evidence/proof-mode-cost-baseline/README.md` - 73 -> 74 reprove records with `scriptMP`
  named; replace the dead `ProofMode*Test.lean` reproduction glob; replace the stale corpus
  breakdown with the current per-module positive/guarded counts
- `scripts/proof-mode-cost-baseline.sh` - header comment only: 73 -> 74 reprove records plus one
  compare record, with `scriptMP` named
- `docs/development/README.md` - replace "the 48-script acceptance corpus" with the ratio form

**Verification**:

- `grep -rn '73 .reprove_record\|-- 73 records'` over the two files returns nothing.
- `grep -c '^#reprove_record'` on the probe (74) and `grep -c '^#compare_record'` (1) agree with
  the corrected claims in both files.
- The evidence README's replacement sweep, run as written, returns 200 `^example` declarations;
  its per-module breakdown matches a fresh `grep -c '^example'` per module.
- `bash .claude/scripts/verify-touched.sh specs/evidence/proof-mode-cost-baseline/README.md
  scripts/proof-mode-cost-baseline.sh docs/development/README.md` reports no NEW failing suite
  relative to the recorded baseline (17 passed / 2 failed / 1 skipped of 20 at starting commit
  `6f55bac98`, the two failures being `test-gate-cache-equivalence.sh` and
  `test-lint-dead-command-recommendations.sh`); every path the resolver records as OWED is carried
  to the orchestration close rather than treated as met.
- `bash scripts/proof-mode-cost-baseline.sh --help` still prints its usage block, confirming the
  comment edit did not break the `sed -n '3,42p'` range the script's own `--help` reads.

---

### Phase 5: Close the Gate Against the Document's Own Pin [COMPLETED]

**Goal**: Reach the task's DONE WHEN: the no-flag script run exits 0 against the document's own
pin, and the probe's row count is reconciled against the acceptance-script count the evidence
README now explains.

**Tasks**:

- [x] Assert `git status --porcelain -- <the four surface paths>` is still empty.
- [x] Re-read `git log -1 --format=%H -- <the four surface paths>` and confirm it still equals the
      Phase 1 sha recorded in the document's provenance line. If a sibling moved the surface head
      after Phase 2's measurement, do NOT edit the pin to match: the figures would then describe a
      surface that is not the pinned one, which is exactly the attribution error the gate exists to
      prevent. Report the collision and treat the re-measure as the remedy.
- [x] Run `bash scripts/proof-mode-cost-baseline.sh` with no flags. Expect exit 0. *(exit 0 confirmed)*
- [x] Reconcile the row count explicitly and record the arithmetic: 75 emitted records = 74
      `#reprove_record` + 1 `#compare_record`; the 74 reprove records = 48 acceptance-script
      mirrors + 16 ladder + 5 rewrite + 2 simplifier + 2 views + `scriptMP`; and the 48 mirrors are
      48 of the 97 positive acceptance scripts at the measured surface, with the unmirrored modules
      named. Verify the mirror count by an independent means from the enumeration itself — count
      the mirror records in the emitted dataset, not by re-reading the same enumeration the
      evidence README states.
- [x] *(deviation: altered — `verify-touched.sh` widened to the full 98-suite battery because this task's `specs/**`, `scripts/**` and `docs/**` paths carry no suite-map row (the documented OWED-NOT-PAID fallback). The recorded 20-suite baseline is therefore a different population and not directly comparable; the verdict was read per suite instead. 84 passed / 4 failed / 10 skipped of 98, all four failures attributed individually and none attributable to any path this task touched.)* Run the scoped touched-path check over this task's own paths and record its verdict together
      with the recorded baseline.
- [x] Record, in the task's progress record and handoff, that the complete gate set is DEFERRED to
      the orchestration close (the once-per-invocation batch gate stage), not independently run in
      this dispatch.
- [x] Record issues and wins as they arise via `issue-record.sh`, and attest explicitly in the
      handoff if there is genuinely nothing to record.

**Timing**: 0.5 hours.

**Depends on**: 3, 4

**Verification Tier**: full

**Files to modify**:

- `docs/development/proof-mode-cost-baseline.md` - provenance line only, and only if the no-flag
  run reveals a pin that needs correcting for a reason other than a sibling moving the surface head
  (which is reported, not papered over)

**Verification**:

- `bash scripts/proof-mode-cost-baseline.sh` exits 0 with no flags, which is the task's own DONE
  WHEN criterion: the staleness re-probe passes against the document's pin and the measurement
  completes.
- The row-count reconciliation is recorded with its arithmetic and holds: 75 = 74 + 1, 74 = 48 +
  16 + 5 + 2 + 2 + 1, and 48 of 97 positive acceptance scripts at the measured surface.
- Scoped in-dispatch check: `bash .claude/scripts/verify-touched.sh
  specs/evidence/proof-mode-cost-baseline/cost-probe.lean
  docs/development/proof-mode-cost-baseline.md docs/development/README.md
  specs/evidence/proof-mode-cost-baseline/README.md scripts/proof-mode-cost-baseline.sh` reports no
  NEW failing suite relative to the recorded baseline (17 passed / 2 failed / 1 skipped of 20 at
  starting commit `6f55bac98`), read per suite rather than by exit code alone, with
  `test-gate-cache-equivalence.sh` and `test-lint-dead-command-recommendations.sh` held at
  baseline and `test-manifest-scripts-sync.sh` held as the pre-existing source-store skip.
- `bash scripts/typst-sync-check.sh --counts-only` is baseline-unchanged at `MISMATCH_COUNT=0`.
- The complete gate set is explicitly DEFERRED to the orchestration close under `/orchestrate`,
  stated in this phase's verification notes and in the handoff; this phase does not invoke an
  independent full battery.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This task carries no theorem deliverable. Its deliverables are a two-identifier rename inside an
evidence probe under `specs/evidence/`, one measurement run, and four documentation corrections.
No declaration is introduced, no proof is written, and no statement is pinned, so there is nothing
for a Challenge module to hold. The rationale is recorded under `## Decisions` above ("Zero Lean
goals"), and `- **Goals**:` correspondingly names zero identifiers.

## Testing & Validation

- [x] `lake env lean` on the repaired probe: exit 0, zero errors, 75 records.
- [x] `bash scripts/proof-mode-cost-baseline.sh --check-fields`: exit 0, 25 fields — no field-set
      divergence (exit 2) to report.
- [x] Determinism contract: two `--json` runs, `cmp` byte-identical. *(verified at Phase 5, after the re-pin)*
- [x] `bash scripts/proof-mode-cost-baseline.sh` with no flags: exit 0.
- [x] Every heartbeat cell in the document matches the recorded figures file, cell by cell. *(63 mechanical assertions, all matched)*
- [x] No term size, residual, axiom set, outcome count or COMPARE value changed in the document's
      diff.
- [x] No "73 record" claim or dead `ProofMode*Test.lean` glob survives in the evidence README or
      the script header.
- [x] Row-count reconciliation recorded with its arithmetic, verified against the emitted dataset
      rather than against the enumeration being checked.
- [x] `bash scripts/typst-sync-check.sh --counts-only`: baseline-unchanged at `MISMATCH_COUNT=0`.
- [x] Scoped touched-path check: no NEW failing suite against the recorded 20-suite baseline. *(deviation: altered — the resolver widened to the 98-suite battery; read per suite, all 4 failures pre-existing and unattributable)*

## Artifacts & Outputs

- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` - two identifiers renamed; committed
  alone, becoming the new measured-surface head
- `docs/development/proof-mode-cost-baseline.md` - re-pinned, every moved figure refreshed, three
  prose claims restated, the re-measure obligation made concrete
- `specs/evidence/proof-mode-cost-baseline/README.md` - record count corrected, reproduction glob
  re-pointed, corpus breakdown re-measured
- `scripts/proof-mode-cost-baseline.sh` - header-comment record count corrected
- `docs/development/README.md` - corpus phrase restated as a ratio
- `specs/1001_remeasure_proof_mode_cost_baseline/records/measured-figures.md` - the landed run's
  figures, as the durable record Phase 3 edits from
- `data/proof-mode-diagnostics.jsonl` and `data/proof-mode-diagnostics_metadata.json` -
  regenerated generated data; gitignored by design, not committed

## Rollback/Contingency

The task's commits are per-phase and independent in effect, so rollback is by commit rather than
by working-tree discard.

- **If the measurement is wrong or is taken against a moved surface**: no revert is needed. Re-run
  the measuring invocation (Phase 2) and re-edit the document (Phase 3); the document is outside
  the measured surface, so a doc-only correction cannot re-stale the pin.
- **If the probe repair itself is wrong**: revert Phase 1's single-file commit with `git revert
  <sha>`, which restores the probe without touching any other writer's work. Do not reach for a
  working-tree discard: a sibling is live on this same tree.
- **If a genuine working-tree rollback becomes necessary**: take a snapshot first, per
  `context/contracts/recovery.md`'s rollback rung, and use its documented invocation shape
  (including its out-of-scope override flag where the revert must reach beyond this task's declared
  `file_scope`). Never run `git-snapshot.sh` in its default reverting mode as a routine
  start-of-phase checkpoint; an ordinary defensive checkpoint uses `--no-revert`.
- **If the pin cannot be made to hold because a sibling keeps moving the surface**: leave the
  document at the last honestly measured pin, mark the phase `[PARTIAL]`, and report the collision.
  A pin edited to match a surface nobody measured is worse than a stale pin, because it looks like
  a measurement.
