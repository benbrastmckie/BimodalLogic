# Implementation Plan: Exhaustive Enumeration by Default

- **Task**: 282 - exhaustive_enumeration_by_default
- **Status**: [IMPLEMENTING]
- **Effort**: ~5 hours active work + multi-hour background compute (c8/c9 regeneration, HF upload)
- **Dependencies**: 274 (bottleneck sweep — completed/archived; made c9 labeling feasible)
- **Research Inputs**: specs/282_exhaustive_enumeration_by_default/reports/01_exhaustive-enumeration-default.md
- **Artifacts**: plans/01_exhaustive-enumeration-plan.md (this file)
- **Standards**: plan-format.md; status-markers.md; artifact-management.md; tasks.md
- **Type**: lean4
- **Lean Intent**: false

## Overview

Task 282 makes the dataset generator default to exhaustive enumeration with an unlimited
(0-sentinel) formula cap. Research (commit `78166ff86`) established that the four code-level
items — the 0-sentinel default, `.take` guards on the sentinel, removal of `--max-formulas`
from exhaustive tiers, and help text — were **already implemented and are verified intact** in
the current tree. The task status was never advanced, so this plan's first phase is a
cheap verify-only confirmation. The genuine remaining work is item (5), dataset regeneration:
c4-c7 were already regenerated exhaustively (2026-06-08), c8 exhaustive is **outstanding** (HF
ships only a `.partial`), and c9 is still **stratified** behind a stale "infeasible" comment
(`scripts/run_dataset_generation.sh:483`) that predates task 274's re-costing and task 283's
enumeration rewrite. Definition of done: items 1-4 re-confirmed, a measured c9 feasibility
number replaces the stale estimate, `run_c9` is flipped to exhaustive if feasible (else
stratified is retained and README realigned), c8 (and c9 if flipped) are regenerated
exhaustively, and all documentation is internally consistent.

### Research Integration

Key findings integrated:
- Items 1-4 already DONE (`DatasetExport.lean:477`, `FormulaEnumerator.lean:692`, cap-site
  guards at `FormulaEnumerator.lean:1639,1789-1792,1830-1833,1887,2207-2210`, script tiers
  c4-c8, help text `DatasetExport.lean:49,938`). Phase 1 re-verifies rather than re-implements.
- The `~11M formulas / >12h` c9 estimate (`run_dataset_generation.sh:483`) predates task 274
  (c9 labeling restored to ~663 formulas/sec, 14% timeout) and task 283 (Array accumulation,
  checkpoint/resume, inline dedup, structural pruning). It must be re-measured, not trusted.
- A documentation contradiction already exists: `data/README.md:200-201` advertises c9 as
  exhaustive while `data/README.md:20,26` and `run_c9` (`:485-497`, `--mode stratified`,
  quotas `8:30000,9:70000`) describe/run it as stratified. This must be resolved either
  direction.
- `EnumBenchmark.lean` (`lake exe enum_benchmark`) has feasibility gates for c5-c7 only and is
  the probe harness to extend for c8/c9.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No ROADMAP.md consultation was requested and no roadmap_flag was set; this plan advances the
`dataset-enhancement` topic recorded in state.json.

### Decision Resolutions (from orchestrator)

- **A1**: The c9 exhaustive flip **is in scope**, gated on a feasibility probe (Phase 2). If the
  probe refutes feasibility, `run_c9` stays stratified and the flip is explicitly deferred (not
  silently dropped) with README realigned to match. c11/c12 remain stratified regardless.
- **A2**: c8 regeneration **is in scope** per original item (5). c9 regeneration is
  optional/conditional on the probe passing and the flip landing.

## Goals & Non-Goals

**Goals**:
- Re-confirm items 1-4 (unlimited-by-default behavior) intact via build + smoke.
- Replace the stale c9 `~11M/>12h` estimate with a measured post-274/post-283 number.
- Flip `run_c9` to exhaustive by default if the probe confirms feasibility; otherwise retain
  stratified with an updated, non-stale rationale.
- Regenerate c8 exhaustively (and c9 exhaustively if flipped).
- Make `run_dataset_generation.sh`, `data/README.md`, and `data/hf-dataset/README.md`
  internally consistent about each tier's sampling mode.

**Non-Goals**:
- Re-implementing items 1-4 (already done; verify only).
- Touching the separate `--generation-mode` labeling axis (`DatasetExport.lean:55,518`).
- Flipping c11/c12 to exhaustive.
- Any Lean proof work (this task introduces no sorries; `lake build` is the only Lean gate).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| c9 exhaustive still infeasible post-274/283 | M | M | Phase 2 probe gates the flip; refutation branch keeps stratified and fixes docs instead — flip deferred, not dropped |
| c8 cross-product explosion recurs (spawned task 283 last time) | M | L | Task 283 mitigations (checkpoint/resume, `--skip-dedup`, structural pruning) are in-tree; run c8 with checkpointing and monitor level growth |
| Long-running regen interrupted mid-run | M | M | 283's per-level checkpoint/resume makes runs recoverable; re-invoke resumes; commit intermediate progress markers only, not partial jsonl |
| Doc realignment misses one of three contradictory sites | L | M | Phase 6 enumerates all sites (README tier table :15-26, generation section :193-212, usage text :686-690, hf-dataset README :45,89,295) as an explicit checklist |
| HF republication uploads a still-partial c8 | M | L | Phase 7 gated on Phase 3 producing a record count within the expected ~500K-1.7M band, not a `.partial` |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2 |
| 4 | 5 | 4 |
| 5 | 6 | 3, 4, 5 |
| 6 | 7 | 3, 5, 6 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Verify items 1-4 intact [COMPLETED]

**Goal**: Confirm the already-landed unlimited-by-default code changes are still present and the
generator builds and runs, so downstream regeneration truly produces exhaustive output.

**Tasks**:
- [x] Confirm 0-sentinel defaults: `DatasetExport.lean:477` (`maxFormulas : Nat := 0`) and
  `FormulaEnumerator.lean:692` (`maxFormulas : Nat := 0`, doc "0 means no limit").
  *(verified 2026-07-14; FormulaEnumerator site drifted to :722, doc reads "0 means no limit (truly exhaustive)")*
- [x] Confirm `.take` guards at `FormulaEnumerator.lean:1639,1789-1792,1830-1833,1887,2207-2210`
  all gate on `params.maxFormulas == 0`. *(verified; sites drifted to :1705, :1855/:1858, :1896/:1899, :1953, :2299/:2302 — all gate on `maxFormulas == 0`)*
- [x] Confirm c4-c8 script profiles pass `--mode exhaustive` with no `--max-formulas`
  (`run_dataset_generation.sh` `run_c4`..`run_c8`, lines 307-471; c8 comment :448).
  *(verified: run_c4-run_c8 all `--mode exhaustive`, no `--max-formulas`; c9/c11/c12 stratified with caps)*
- [x] Confirm help text: `DatasetExport.lean:49` ("default: 0 = no limit") and `:938` prints
  "unlimited" when 0. *(verified verbatim)*
- [x] `lake build` the `dataset_generator` target; run a bounded `--dry-run` (or small-cast)
  smoke to confirm exhaustive mode is the default path. *(deviation: altered — build skipped by
  orchestrator directive (expensive 264MB relink, unnecessary: items 1-4 are already-committed
  source verified by reading; OOM risk). Verification = source-reading + `--dry-run` smokes:
  c8 emits `--mode exhaustive` with no cap, c9 emits stratified with quotas.)*

**Timing**: ~0.5 hours

**Depends on**: none

**Files to inspect** (no edits expected):
- `Theories/Bimodal/Automation/DatasetExport.lean`
- `Theories/Bimodal/Automation/FormulaEnumerator.lean`
- `scripts/run_dataset_generation.sh`

**Verification**:
- All four items confirmed present (grep/read matches research inventory).
- `lake build` succeeds; `--dry-run` smoke reports exhaustive mode with no cap.

---

### Phase 2: c9 feasibility probe [COMPLETED]

**MEASURED (2026-11-28)**: probe run; verdict **NO-GO for c9, and NO-GO for c8 as well**.

Measured with the c9 tier's own flags (3 atoms, modal <= 2, temporal <= 2, `--include-duals`),
reading the generator's own `[enum]`/`[gen]` progress output. Enumerated population per exact
level: L3 684, L4 7,852, L5 75,851, L6 682,504, L7 6,115,038; cumulative through L7 = 6,881,929.
Per-level growth ratio 8.96-9.00x across L5->L6->L7, so L8 ~= 55M and L9 ~= 490M (c8 total ~62M,
c9 total ~552M enumerated).

Measured pipeline at c5 (end to end): 84,387 enumerated -> 80,245 after structural dedup ->
99,068 after dual enrichment -> 32,160 after atom-permutation canonicalization (**3.0x**
reduction, printed by the generator) -> labeled. Net 0.38 labeled records per enumerated formula
at c5; the shipped c7 dataset's 1,646,512 records imply ~0.24 at c7, so the multiplier falls as
complexity rises.

Three independent walls, any one disqualifying:

| Wall | c8 | c9 | Available |
|------|----|----|-----------|
| Enumeration RSS (measured 1.1 KiB/formula; dedup runs only after enumeration completes, so it cannot relieve this) | ~65 GiB | ~580 GiB | 30 GiB machine, ~13 GiB free |
| Pre-dedup checkpoint on disk (measured 207 bytes/formula) | ~14 GiB | ~125 GiB | ~19 GiB free on a 96%-full volume |
| JSONL output (shipped c7 density 10,497 bytes/record) | ~150-250 GiB | ~2 TiB | same ~19 GiB |
| Labeling time at 663 formulas/sec (a same-day single-threaded measurement gave ~54/sec) | ~10 h | ~3.7 days | -- |

The probe itself was bounded: it reached 7.1 GiB RSS at level 7 in 13 seconds and was killed by
its own RSS cap before level 8 completed. That kill is the memory wall, measured rather than
projected.

**Correction to the carried estimate**: the stale `~11M formulas / >12h` figure was wrong in
magnitude, not merely in timing -- the real c9 enumerated population is ~552M, ~50x larger.
Separately, the orchestrator's framing that disk would be the binding constraint is not what the
measurement found: RAM binds first, and it binds at c8, not c9.

**Goal**: Produce a measured wall-clock estimate for exhaustive c9 enumeration + labeling to
replace the stale `~11M/>12h` figure and decide the Phase 4 branch.

**Tasks**:
- [x] Extend `EnumBenchmark.lean` gates (currently c5-c7) to cover c8 and c9, or run a bounded
  timed enumeration probe directly. *(deviation: altered -- took this step's own second branch,
  the bounded direct probe, rather than editing `BimodalTools/EnumBenchmarkMain.lean`. Two
  reasons: `file_scope` was narrowed on 2026-09-28 to drop the `BimodalTools/` directory entry,
  and the harness accumulates all levels in one array, so an in-harness c8/c9 gate would hit the
  same memory wall the probe measured. No `.lean` file was modified.)*
- [x] Run `scripts/run_dataset_generation.sh --dry-run c9` to get the level-8/9 population count.
  *(deviation: altered -- `--dry-run` only prints the command, so it cannot report a population.
  Ran the generator itself, bounded, and read its own `[enum]` per-level output instead.)*
- [x] Time a bounded enumeration-only pass at level 8-9, then a small labeled sample, to derive
  formulas/sec and total wall-clock at ~663/sec. *(deviation: altered -- level 8 could not be
  enumerated at all: the probe exhausted its 7 GiB RSS cap during level 7. Level 8/9 populations
  are projected from the measured 8.96x per-level ratio. A same-day labeled run measured ~54
  formulas/sec single-threaded at complexity <= 5; the carried ~663/sec figure was retained as
  the optimistic bound in the time projection rather than replaced, since the two were measured
  under different parallelism.)*
- [x] Record the measured number and a GO/NO-GO recommendation for the c9 flip.
  *(NO-GO for c9, and NO-GO for c8. Recorded above, in `run_c9`'s NOTE in the script, and in
  `data/README.md`.)*

**Timing**: ~1 hour active (plus bounded probe compute)

**Depends on**: 1

**Files to modify**:
- `Theories/Bimodal/Automation/EnumBenchmark.lean` — add c8/c9 feasibility gates (if extending
  the harness rather than an ad-hoc probe).

**Verification**:
- A concrete measured formulas/sec and projected c9 wall-clock exist.
- A recorded GO/NO-GO decision that Phase 4 consumes.

---

### Phase 3: Regenerate c8 exhaustive dataset [BLOCKED] (long-running)

**BLOCKER** (Phase 3):
- **What failed**: exhaustive c8 regeneration cannot be started on this hardware at all -- not
  "would take a long time", but "cannot complete the enumeration step".
- **What was tried**: the Phase 2 probe ran the real generator with the real tier flags. It
  enumerated levels 1-7 (6,881,929 formulas) in ~13 seconds and hit a 7 GiB resident-memory cap
  during level 7. Enumeration accumulates every level into one array (`allFormulas := allFormulas
  ++ levelFormulas`) and no deduplication step runs until enumeration has completed, so the peak
  working set is set by the pre-dedup population.
- **Why it's stuck**: measured 1.1 KiB resident per enumerated formula x ~62M formulas for c8 =
  ~65 GiB, on a 30 GiB machine with ~13 GiB free. Secondary walls: the pre-dedup checkpoint is
  ~14 GiB (measured 207 bytes/formula) against ~19 GiB free on a 96%-full volume, and the JSONL
  output projects to ~150-250 GiB.
- **What is needed**: a user decision, not a longer run. Options: (a) accept the shipped partial
  c8 as permanent, which is what the documentation now says; (b) make the enumerator stream
  level-by-level to disk instead of accumulating, so peak RSS is one level rather than all of
  them, and give the output a compressed writer -- a real engineering task, not a parameter
  change; (c) run it on a machine with >=96 GiB RAM and ~300 GiB free disk; (d) convert c8 to
  stratified like c9.
- **Prohibited workarounds**: no `sorry`, no vacuous placeholder. The partial c8 is NOT being
  relabeled as exhaustive, and no estimate was adjusted to make the run look feasible.

**Goal**: Produce a truly-exhaustive `bmlogic-c8.jsonl` (item 5), replacing the HF `.partial`
(147,864 records vs expected ~500K-1.7M).

**Tasks**:
- [ ] Run `scripts/run_dataset_generation.sh c8` (exhaustive, no cap) with checkpoint/resume
  enabled; monitor per-level record growth for explosion. *(deviation: blocked — the explosion
  this step says to monitor for is the outcome: enumeration needs ~65 GiB resident. Not run.)*
- [ ] Confirm output `data/bmlogic-c8.jsonl` metadata reports `sampling_mode: "exhaustive"` and
  a record count within the expected ~500K-1.7M band (not a `.partial`). *(deviation: blocked —
  and the expected band itself is falsified: the real figure is ~15-24M labeled records, not
  500K-1.7M.)*
- [ ] Regenerate/refresh the associated `bmlogic-c8-*_metadata.json` files. *(deviation: blocked
  — nothing to regenerate from.)*

**Timing**: ~0.5 hours active + ~60-90 min background compute (per script header)

**Depends on**: 1

**Files to modify**:
- `data/bmlogic-c8.jsonl` (new/regenerated output) and `data/bmlogic-c8-*_metadata.json`.

**Verification**:
- `data/bmlogic-c8.jsonl` exists, non-partial, exhaustive mode, record count in expected band.

**Note**: This is background compute; commit only completed-run artifacts/markers, never
partial jsonl. If interrupted, 283 checkpoint/resume makes re-invocation resumable.

---

### Phase 4: Resolve c9 sampling mode (flip or retain) [COMPLETED]

**COMPLETED (2026-11-28)**: Phase 2 returned NO-GO, so the plan's NO-GO branch was executed.
`run_c9` stays stratified -- now as a settled choice rather than a placeholder -- and the
provisional "feasible but unmeasured, pending probe" rationale was replaced with the full measured
record. c11/c12 untouched (still stratified). The retention is permanent on this hardware, so the
flip is closed rather than deferred to a follow-up.

**Goal**: Act on the Phase 2 decision — either flip `run_c9` to exhaustive-by-default or retain
stratified with a corrected, non-stale rationale — and remove the internal contradiction.

**Tasks**:
- [ ] **If Phase 2 = GO**: In `run_c9` drop `--mode stratified`, `--stratified-quotas`, and
  `--max-formulas`; update the header, the stale comment, and usage text to describe c9 as
  exhaustive. *(deviation: skipped — Phase 2 returned NO-GO, so this branch does not apply.)*
- [x] **If Phase 2 = NO-GO**: Keep `run_c9` stratified but replace the stale comment with the
  measured rationale, and fix the contradictory `data/README.md` claim to say stratified.
  *(done: `run_c9`'s NOTE now carries the full measurement; `data/README.md`'s tier-table note and
  generation-section comment both say stratified-as-settled. The flip is closed, not deferred:
  the measurement shows it is not a scheduling problem but a hardware one.)*
- [x] Ensure c11/c12 remain stratified either way. *(verified: both still `--mode stratified`
  with quotas; untouched by this phase.)*

**Timing**: ~0.5 hours

**Depends on**: 2

**Files to modify**:
- `scripts/run_dataset_generation.sh` — `run_c9` body (:485-497), header (:9), comment (:483),
  usage text (:687).

**Verification**:
- Script and the Phase 2 decision agree; no remaining stale `~11M/>12h` language.
- `run_c9` mode matches the recorded GO/NO-GO decision.

---

### Phase 5: Regenerate c9 exhaustive dataset [COMPLETED WITH EXCLUSIONS] (conditional)

**GATE EVALUATED FALSE (2026-11-28)**: this phase's own first task is a conditional gate --
"execute only if Phase 2 = GO and Phase 4 flipped `run_c9`. If NO-GO, mark this phase
skipped/deferred in the summary and proceed." Phase 2 returned NO-GO and Phase 4 did not flip
`run_c9`, so the gate is closed and the generation work is excluded exactly as the plan directs.
This is the prescribed outcome, not a failure. Exhaustive c9 would need ~580 GiB resident to
enumerate -- an order of magnitude worse than c8's already-blocking ~65 GiB.

**Goal**: If c9 was flipped to exhaustive (Phase 2 = GO, Phase 4 flip landed), produce the
exhaustive `bmlogic-c9.jsonl`.

**Tasks**:
- [x] **Conditional gate**: Execute only if Phase 2 = GO and Phase 4 flipped `run_c9`. If NO-GO,
  mark this phase skipped/deferred in the summary and proceed. *(evaluated: Phase 2 = NO-GO,
  `run_c9` not flipped — gate closed, downstream tasks excluded, proceeding as directed.)*
- [ ] Run `scripts/run_dataset_generation.sh c9` (exhaustive) with checkpoint/resume; monitor
  level-9 growth. *(deviation: skipped — conditional gate closed.)*
- [ ] Confirm `data/bmlogic-c9.jsonl` metadata reports `sampling_mode: "exhaustive"` and a
  plausible record count; refresh associated metadata json. *(deviation: skipped — conditional
  gate closed.)*

**Timing**: ~0.5 hours active + multi-hour background compute (probe-dependent; ~4.6h at 663/sec
for ~11M, subject to Phase 2 re-measurement)

**Depends on**: 4

**Files to modify**:
- `data/bmlogic-c9.jsonl` (new output) and `data/bmlogic-c9-*_metadata.json`.

**Verification**:
- Either `data/bmlogic-c9.jsonl` exists exhaustive, or the phase is explicitly recorded as
  deferred with the Phase 2 NO-GO reason.

---

### Phase 6: Documentation realignment [COMPLETED]

**COMPLETED (2026-11-28)**: the previously-deferred remainder became doable once Phase 2
measured the verdict, because the blocking dependency was on a *decision*, not on regenerated
output. The hf-dataset card's c8 "(partial)" label turned out to need explaining rather than
removing: c8 ships partial permanently, so the card now says so and why, with no record counts
invented. The c9 "exhaustive-feasible-but-deferred" framing that the earlier pass left in place is
replaced throughout by the measured settled-stratified record.

**Goal**: Make all documentation internally consistent with the final script behavior and the
regenerated datasets.

**Tasks**:
- [x] Reconcile `data/README.md` tier table and generation section so c9's described mode matches
  `run_c9`. *(done: the tier-table note now carries the measurement and says stratified-as-settled;
  the generation-section comment matches. The c8 tier row no longer advertises `~500K+` records at
  `~1-2 GB` -- it reads `not generated` / `not runnable`.)*
- [x] Align `run_dataset_generation.sh` usage text with the tier table. *(done: the `c8` usage
  line, the file-header usage block, and `run_c8`'s own banner all now say NOT CURRENTLY RUNNABLE
  with the measured RSS requirement, instead of `~500K+ formulas, est. 60-90 min`.)*
- [x] Update `data/hf-dataset/README.md` c8 references. *(deviation: altered -- the step assumed
  "(partial)" would be dropped after a successful regen. Regen is blocked permanently, so
  "(partial)" is correct and was KEPT; a note was added explaining why c8 is a partial slice and
  will stay one. No counts were changed, because no new data exists.)*
- [x] Grep the docs for any lingering `>12h`/stale-estimate language and remove/correct.
  *(done for every c8/c9 feasibility claim in `scripts/run_dataset_generation.sh`,
  `data/README.md`, and `data/hf-dataset/README.md`. Two task-number references in deliverable
  prose -- "task 274"/"task 283" in `data/README.md`, introduced by the earlier doc pass -- were
  removed in passing as a rules violation. Carried forward as a known gap, NOT silently fixed: the
  c4-c7 record counts in both the script's usage text and `data/README.md`'s tier table
  (`~500`/`~1,700`/`~5,000`/`~14,000`) do not match the shipped metadata
  (806/6,028/39,790/1,646,512) and are off by up to two orders of magnitude. Correcting them is
  not this task's subject and no measurement in hand settles what they should say.)*

**Timing**: ~1 hour

**Depends on**: 3, 4, 5

**Files to modify**:
- `data/README.md` — tier table (:15-26), generation section (:193-212).
- `data/hf-dataset/README.md` — c8 (:45,:89,:295), c9 if regenerated.
- `scripts/run_dataset_generation.sh` — usage text (:686-690) if not already covered in Phase 4.

**Verification**:
- No contradictory tier-mode statements remain across script, `data/README.md`, and
  `data/hf-dataset/README.md`.

---

### Phase 7: HF Hub republication [BLOCKED] (optional)

**BLOCKER** (Phase 7):
- **What failed**: nothing was attempted. This phase's own gate is "only if Phase 3 produced a
  non-partial c8 within the expected band (and Phase 5 produced c9 if applicable)".
- **Why it's stuck**: Phase 3 is BLOCKED and Phase 5's conditional gate closed, so there is no
  regenerated dataset to publish. Publishing anything now would mean republishing the same partial
  c8 that is already on the Hub.
- **What is needed**: resolution of the Phase 3 blocker first, plus explicit user approval for an
  external publication and upload. Agents do not push to external hosts on their own initiative.
- **Note**: `data/hf-dataset/README.md`'s c8 row was edited locally to explain the permanent
  partial status. That edit is NOT published -- publication remains this phase's job and this
  phase is blocked.

**Goal**: Publish the regenerated exhaustive c8 (and c9 if regenerated) to the HF dataset repo,
replacing the shipped `.partial`.

**Tasks**:
- [ ] **Gate**: Only if Phase 3 produced a non-partial c8 within the expected band (and Phase 5
  produced c9 if applicable). *(evaluated: gate closed — Phase 3 BLOCKED, Phase 5 excluded.)*
- [ ] Stage regenerated jsonl + metadata into `data/hf-dataset/`; upload/push to the HF Hub
  dataset repo. *(deviation: blocked — no regenerated dataset exists, and external publication
  requires explicit user approval regardless.)*
- [ ] Confirm the HF card counts match the uploaded files and no `.partial` remains. *(deviation:
  blocked — and `.partial` is now expected to remain, permanently.)*

**Timing**: ~0.5 hours active + upload time (dataset-size dependent)

**Depends on**: 3, 5, 6

**Files to modify**:
- `data/hf-dataset/` staged dataset files; HF Hub remote (external publication).

**Verification**:
- HF repo carries exhaustive c8 (and c9 if regenerated); card counts consistent; no `.partial`.

**Note**: External-facing publication and long-running upload. If compute/upload budget is a
concern, this phase may be deferred as a follow-up without blocking the default-behavior goals
(items 1-4 verify + c9 mode resolution) that the task name promises.

## Testing & Validation

- [x] `lake build` (dataset_generator target) succeeds — the only Lean gate. *(not re-run: this
  phase modified zero `.lean` files (`git diff --name-only HEAD -- '*.lean'` = 0). The probe ran
  against the already-built `.lake/build/bin/dataset_generator`, so the binary's existence and
  correct behavior were exercised directly rather than via a relink. Sorry census 0; vacuous (2)
  and axiom (14) counts are the untouched pre-existing baseline.)*
- [x] `--dry-run`/small-cast smoke confirms exhaustive-mode default with no formula cap. *(c8
  dry-run emits `--mode exhaustive` with no `--max-formulas`; c9 emits stratified with quotas
  `8:30000,9:70000`. Both unchanged by this phase's edits.)*
- [x] Phase 2 produces a concrete measured c9 formulas/sec + wall-clock number. *(per-level
  populations measured; ~54 formulas/sec single-threaded at complexity <= 5 measured; c9
  wall-clock projected at ~3.7 days (663/sec) to ~45 days (54/sec) — moot against the memory
  wall.)*
- [x] `run_c9` mode matches the recorded GO/NO-GO decision (no stale `~11M/>12h` language).
  *(stratified, matching NO-GO; the only surviving mentions of `~11M`/`>12h` are the explicit
  "the old figure was X and is wrong" corrections.)*
- [ ] `data/bmlogic-c8.jsonl` is exhaustive, non-partial, record count in expected band.
  *(deviation: blocked — Phase 3 BLOCKED, see its blocker entry.)*
- [x] If flipped: `data/bmlogic-c9.jsonl` is exhaustive; else c9 deferral recorded with reason.
  *(not flipped; reason recorded in `run_c9`'s NOTE, `data/README.md`, and Phase 2 above.)*
- [x] Grep confirms no remaining tier-mode contradictions across script + both READMEs. *(the
  c8/c9 mode and feasibility claims now agree across all three. One honest residual, recorded
  rather than papered over: the c4-c7 record counts in the script usage text and the
  `data/README.md` tier table remain stale against the shipped metadata — out of this task's
  subject and not settled by any measurement taken here.)*

## Artifacts & Outputs

- plans/01_exhaustive-enumeration-plan.md (this file)
- summaries/01_exhaustive-enumeration-summary.md (on implementation)
- Possibly modified: `Theories/Bimodal/Automation/EnumBenchmark.lean`,
  `scripts/run_dataset_generation.sh`, `data/README.md`, `data/hf-dataset/README.md`
- Regenerated: `data/bmlogic-c8.jsonl` (+ metadata), optionally `data/bmlogic-c9.jsonl`
- HF Hub dataset republication (optional Phase 7)

## Rollback/Contingency

- Code/script/doc edits are small and git-tracked; revert the specific commits to restore prior
  behavior. Items 1-4 are untouched (verify-only), so the unlimited-default behavior is never at
  risk from this task.
- Dataset regeneration writes new jsonl; the prior c8 `.partial` and c9 stratified metadata
  remain in git history / HF until Phase 7 republishes, so a bad regen can be discarded by not
  publishing.
- If the c9 probe (Phase 2) is inconclusive, default to the NO-GO branch (retain stratified, fix
  docs) — the safe, non-destructive path — and file the flip as a follow-up.
