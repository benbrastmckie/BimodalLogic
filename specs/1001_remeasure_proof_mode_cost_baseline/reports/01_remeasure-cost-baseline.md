# Research Report: Task #1001

**Task**: 1001 - remeasure_proof_mode_cost_baseline
**Started**: 2026-11-28T01:00:34Z
**Completed**: 2026-11-28T01:41:00Z
**Effort**: Medium — the measurement itself is one command once a two-identifier probe repair lands; the document edit is confined to heartbeat columns and one wall-clock total
**Dependencies**: None hard. Sequencing: lands before `proof_mode_reprove_perpetuity`, so its gate-one GO criterion quotes a live baseline.
**Sources/Inputs**:
- `docs/development/proof-mode-cost-baseline.md` (the document under re-measurement)
- `scripts/proof-mode-cost-baseline.sh` (the reproduction route and the staleness gate)
- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean`, `specs/evidence/proof-mode-cost-baseline/README.md`
- `docs/reference/diagnostics.md` (the field tables the sidecar is parsed from)
- `data/proof-mode-diagnostics.jsonl` (the 2026-11-23 dataset at the old pin, untracked but present on disk)
- `Tests/BimodalTest/Automation/ProofModeTest.lean` and `Tests/BimodalTest/Automation/ProofMode/*.lean` (the acceptance corpus)
- `git log`/`git diff` over the measured surface; `specs/state.json`
- Live runs: `lake-build-guard.sh build -- build BimodalLib`, `lake env lean` on the probe, `proof-mode-cost-baseline.sh --check-fields` / `--json` / `--json --pin`
**Artifacts**:
- `specs/1001_remeasure_proof_mode_cost_baseline/reports/01_remeasure-cost-baseline.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The task as described cannot be executed, because the probe no longer compiles.** The exit-3
  staleness refusal masks this: it fires before the probe is ever elaborated. Forcing past it with
  `--pin <current head>` reaches Stage 3 and fails with two `lean.unknownIdentifier` errors on
  `FormalSystem.Theorems.ProofMode.futureCollapse` (`cost-probe.lean:513` and `:968`). The rule now
  lives at `FormalSystem.Theorems.TemporalDerived.futureCollapse`. **Verified repair**: a scratch
  copy with exactly those two identifiers renamed elaborates clean — `lake env lean` exit 0, zero
  errors, 75 records.
- **The surface head in the task description is itself stale.** The description names `df5fa9449`
  and a 17-file / +1526 divergence. Measured at dispatch: head `8f1cb6ddc`, divergence **31 files,
  +2461 / -714** over the measured path set. The surface moved again between task authoring and
  dispatch.
- **The document edit is far smaller than the divergence suggests, and the size is measured, not
  estimated.** A per-record diff of the on-disk 2026-11-23 dataset against a fresh run at the
  current surface: 75 records on both sides, identical record keys, identical field sets, **zero**
  axiom-set changes, **zero** outcome changes, and exactly **one** `term_size` change
  (`ProofModeTest.m17`, 93 → 95 — the single mirror whose body the probe itself edited). 66 of 75
  heartbeat values moved. Every published term-size table, the fitted law `5n² + 17n + 41` with
  zero residuals at `n = 2..16`, every axiom table, and the COMPARE row are **unchanged**.
- **Field-set divergence (exit 2) is measured not to arise.** `--check-fields` exits 0 (25 fields
  parsed), and the emitted key set is byte-identical old-to-new. Nothing to report under that head.
- **The determinism contract holds.** Two `--json` runs of the repaired probe are byte-identical
  under `cmp`.
- **A larger, unscoped divergence exists and needs a decision, not a silent choice.** The
  acceptance corpus the probe mirrors has been restructured out from under it: 52 `example`
  declarations (48 positive / 4 guarded) at the pin, **200 now (97 positive / 103 guarded)** across
  13 modules. `ProofModeTest.lean` is a pure import aggregator with 0 fixtures, and the README's
  reproduction glob `ProofMode*Test.lean` now resolves to that one empty aggregator. The probe's 48
  mirrors cover roughly half the current corpus. See `## Decisions` and the `user_decision` on
  `.return-meta.json`.

## Context & Scope

Researched: what it takes for `scripts/proof-mode-cost-baseline.sh` to exit 0 against
`docs/development/proof-mode-cost-baseline.md`'s own pin with every figure measured at the current
surface, and how large the resulting document edit is.

Measured surface, as the script defines it (`SURFACE` array, deliberately excluding the script, the
document and the dataset): `FormalSystem/Automation/ProofMode`, `FormalSystem/Theorems/ProofMode`,
`BimodalLib/Diagnostics`, `specs/evidence/proof-mode-cost-baseline/cost-probe.lean`.

Constraints honoured during research:
- No tracked file was edited. The probe repair was verified on a scratch copy under the session
  scratchpad, not in the tree.
- Library build state was established through `.claude/scripts/lake-build-guard.sh`
  (`-- build BimodalLib`, exit 0, 3066 jobs), never a bare `lake`.
- The working tree was clean over the entire measured surface and over `docs/` at dispatch time;
  the only modifications were under `specs/**`. No foreign surface edit and no foreign build were
  observed.
- `lean_diagnostic_messages` and `lean_file_outline` were not called.

Out of scope: changing what the baseline measures. Re-measuring is the task; re-designing the
corpus is the subject of the decision in `## Decisions`.

## Findings

### Codebase Patterns

**The staleness gate is commit-granular, and that hides a compile break.**
`surface_head()` is `git log -1 --format=%H -- "${SURFACE[@]}"` and the pin is read out of the
document by `sed`. There is no `git status` or `git diff` check anywhere in the script, so the gate
compares two *committed* states only. Two consequences, the first measured and the second read from
the script source:

1. Because the refusal is Stage 1 and the probe runs at Stage 3, a probe that does not compile at
   all reports as a stale baseline. This is the state the tree is in today, and it is why the task
   description's framing ("re-run the baseline") understates the work. *Measured*: unpinned run
   exits 3; `--pin 8f1cb6ddc...` exits 1 at Stage 3 with the two identifier errors.
2. An *uncommitted* edit to a measured-surface file does not move the head, so a measurement taken
   over a dirty probe would be stamped with a commit whose probe is not the one measured — exactly
   the attribution error the gate exists to prevent. This is a read of the script, not a measured
   claim. It dictates the ordering constraint below.

**The probe break, located and traced.** `futureCollapse` is registered in
`BimodalLib/Theorems/TemporalBoolean/Base.lean:140` and defined at
`FormalSystem/Theorems/TemporalDerived.lean:882`, under the `TemporalDerived` namespace. The live
fixture `Tests/BimodalTest/Automation/ProofMode/TemporalBooleanTest.lean:45` already names
`FormalSystem.Theorems.TemporalDerived.futureCollapse`. The probe was left behind at the old
`FormalSystem.Theorems.ProofMode.futureCollapse` in two places — the `TemporalBooleanTest` mirror
`m03` (line 513) and the `simp2` simplifier row (line 968). `git log -S futureCollapse` attributes
the move to the `proof_mode_split_shared_test_and_guide_files` record's phase-2 commit ("closed
schemata below the proof-mode tree, and the import flip").

**Record composition, and a count error in two places.** The probe holds 74 `#reprove_record`
invocations at column 0 plus one `#compare_record` — 75 records, which is what the document's
"(75 records)" says and what both a fresh run and the on-disk dataset contain. But
`specs/evidence/proof-mode-cost-baseline/README.md` ("73 `#reprove_record` invocations") and
`scripts/proof-mode-cost-baseline.sh`'s own header comment ("-- 73 records") both say 73, and both
enumerations (48 mirrors + 16 ladder + 5 rewrite + 2 simplifier + 2 views = 73) omit the
`Compare` namespace's own `scriptMP` reprove record. The arithmetic is self-consistent and the
omission is the error. This is true at the pin as well, so it is a pre-existing documentation
defect, not a consequence of the drift.

**The acceptance corpus has been restructured, not merely extended.** At the pin, five flat
`Tests/BimodalTest/Automation/ProofMode*Test.lean` modules held 52 `^example` declarations (31 + 6
+ 4 + 6 + 5). Now `ProofModeTest.lean` imports only, and 13 modules sit under
`Tests/BimodalTest/Automation/ProofMode/`. Measured per module (positive / guarded, classified by
whether a `#guard_msgs` command precedes the `example`):

| module | positive | guarded |
|---|---:|---:|
| `BooleanTest.lean` | 9 | 6 |
| `CarryingTest.lean` | 9 | 5 |
| `ErrorTest.lean` | 0 | 65 |
| `ModalBooleanTest.lean` | 4 | 0 |
| `ModalTemporalBooleanTest.lean` | 6 | 0 |
| `ModalTest.lean` | 14 | 5 |
| `TemporalBooleanProgressTest.lean` | 15 | 8 |
| `TemporalBooleanTest.lean` | 6 | 0 |
| `TemporalTest.lean` | 22 | 11 |
| `TemporalZTimeTest.lean` | 12 | 3 |
| **total** | **97** | **103** |

(`ProofModeTest.lean`, `AxiomAuditTest.lean` and `CloseTest.lean` contribute no `^example`.) The
growth is attributable to the `proof_mode_error_message_coverage`,
`proof_mode_close_leaves_with_automation`, `proof_mode_s5_aware_box_scopes`,
`proof_mode_split_shared_test_and_guide_files` and `proof_mode_views_report_swallowed_view_error`
records. Consequences for the document: the heading "All 48 positive acceptance scripts, measured
as a corpus" is no longer true of the tree, the "**48, not 52**" subsection's grep and breakdown no
longer reproduce, the evidence README's identical breakdown no longer reproduces, and
`docs/development/README.md:25` ("the 48-script acceptance corpus") carries the same figure.

**No gate runs this script.** `scripts/check-evidence-probes.sh` deliberately excludes the probe
via its `WIRED` allowlist (the evidence README records that decision). A repository-wide grep finds
no CI, Makefile, or gate invocation of `scripts/proof-mode-cost-baseline.sh`. Staleness is
therefore discovered only when somebody runs it by hand.

### External Resources

No Mathlib or upstream lemma search was required: the task is a measurement and documentation task,
and the one identifier question was settled locally by grep plus `git log -S`. `lean_local_search`
was not needed and so the LSP evidence tier does not bear on any claim here; every mechanical claim
in this report rests on a compiled run or a `git`/`grep` measurement, both reproducible from the
commands in the Appendix.

### Measured figures at the current surface

All figures below are from `lake env lean -Ddiagnostics.commit=8f1cb6ddc -Ddiagnostics.date=2026-11-28`
over the repaired probe, on a tree built to completion. Heartbeats are deterministic for a fixed
toolchain and library; `elab_ms` is wall clock on one host. **These are research figures: the
authoritative run must be taken by the script itself, under the shared `.lake/build-guard.lock`,
after the probe repair is committed.** They are stated so the document edit's size and direction
are known before planning, not so they are pasted in unverified.

**`lintro` ladder.** Term size and residual unchanged at every depth. Heartbeats drift by 0 or −1.

| n | term | `5n²+17n+41` | residual | heartbeats (new) | heartbeats (doc) |
|---:|---:|---:|---:|---:|---:|
| 1 | 33 | (63) | (−30) | 19 | 20 |
| 2 | 95 | 95 | 0 | 37 | 37 |
| 3 | 137 | 137 | 0 | 47 | 48 |
| 4 | 189 | 189 | 0 | 57 | 58 |
| 5 | 251 | 251 | 0 | 68 | 68 |
| 6 | 323 | 323 | 0 | 78 | 78 |
| 7 | 405 | 405 | 0 | 88 | 89 |
| 8 | 497 | 497 | 0 | 98 | 99 |
| 9 | 599 | 599 | 0 | 109 | 110 |
| 10 | 711 | 711 | 0 | 119 | 120 |
| 11 | 833 | 833 | 0 | 130 | 130 |
| 12 | 965 | 965 | 0 | 140 | 141 |
| 13 | 1107 | 1107 | 0 | 150 | 151 |
| 14 | 1259 | 1259 | 0 | 161 | 162 |
| 15 | 1421 | 1421 | 0 | 171 | 172 |
| 16 | 1593 | 1593 | 0 | 182 | 183 |

Heartbeat slope: 10.87 per level (the document's "about 10.9" survives verbatim). The fitted
term-size law, its exact-zero residuals, the off-curve `n = 1` row, and the 13,400 / 51,700
extrapolations at depth 50 / 100 all survive unchanged.

**Nested logical rewrite.** Term size and the exact +346 per level unchanged. Heartbeats rise 5–8.

| d | term | Δ | heartbeats (new) | heartbeats (doc) |
|---:|---:|---:|---:|---:|
| 0 | 1543 | — | 107 | 102 |
| 1 | 1889 | +346 | 120 | 115 |
| 2 | 2235 | +346 | 134 | 128 |
| 3 | 2581 | +346 | 151 | 143 |
| 4 | 2927 | +346 | 161 | 153 |

Heartbeat slope is 13.5 per level (document: "about +13"), but the per-level deltas are now
13 / 14 / 17 / 10 rather than near-uniform, so "heartbeats are linear too" is weaker than it was
and should be stated as a mean rather than as a law. Axioms `[propext]` at every row, unchanged.

**Simplifier.** `lsimp only` 1 rule: 1061 nodes (unchanged), 128 heartbeats (was 115).
2 rules: 2413 nodes (unchanged), 296 heartbeats (was 249). The ratio is 2.27× in size and 2.31× in
heartbeats, so "roughly doubles in both" holds more tightly than before. Axiom sets unchanged.

**Cost per tier.** Term sizes all unchanged. New heartbeats: `lfold` 32 (was 33);
`lfold; lunfold` 45 (was 46); `lstart; lapply; lexact` 42 (was 45); `lintro; lexact` 19 (was 20);
`lrewrite` at depth 0 107 (was 102); `lsimp` 1 rule 128 (was 115); `lsimp` 2 rules 296 (was 249).
Every axiom set in the table is unchanged, so the "size and foundation are independent axes"
reading of the `lintro; lexact` row still holds.

**Acceptance corpus (the 48 mirrors the probe carries).**

| | new | doc |
|---|---|---|
| Scripts | 48 | 48 |
| Term size min / median / max | 15 / 335 / 4437 | 15 / 335 / 4437 |
| Heartbeats min / median / max | 23 / 77 / **671** | 25 / 80 / 491 |
| Total wall-clock elaboration | 283 ms | 389 ms |
| Closed by the mode's rules alone | 45 | 45 |
| Closed with a term-mode escape | 3 | 3 |
| `[propext]` / `[propext, Classical.choice, Quot.sound]` / `[propext, Quot.sound]` | 18 / 26 / 4 | 18 / 26 / 4 |

The heartbeat maximum is the one figure that moves materially: 491 → 671, +37%. It belongs to
`ModalTemporalBooleanTest.m05` at 3127 term nodes — **not** to the largest script. The three
largest by term size are still `ModalTemporalBooleanTest` m01 / m06 / m05 at 4437 / 3917 / 3127, so
the document's size claim survives, but size and heartbeats have visibly decoupled at the top of
the corpus (4437 nodes costs 207 heartbeats; 3127 nodes costs 671) and that is worth a sentence
rather than a silent column swap.

The three term-mode escapes are unchanged in identity and size: `ProofModeTest.m17` (escape 1),
`ModalBooleanTest.m02` (escape 1), `TemporalBooleanTest.m02` (escape 3) — all
`failure_class: missing_tactic`. This is the figure `proof_mode_reprove_perpetuity`'s gate-one
clause "no entry needing a term-mode escape longer than its hand proof" will read.

**COMPARE row.** Unchanged: script length 3, hand-proof length 3, ratio 1.0, built derivation 3
nodes / height 1, reference derivation 3 nodes / height 1.

### Recommendations

Ordered. Each carries its compile-verify tag per this agent's Compile-Verify-Before-Recommend
contract.

1. **Repair the probe before measuring anything**: rename the two occurrences of
   `FormalSystem.Theorems.ProofMode.futureCollapse` to
   `FormalSystem.Theorems.TemporalDerived.futureCollapse` at `cost-probe.lean:513` and `:968`.
   Nothing else in the probe needs to change.
   `[VERIFIED: PASS -- lake env lean on a scratch copy with exactly those two renames: exit 0, zero errors, 75 records emitted; the unrepaired tracked probe fails the same invocation with those two lean.unknownIdentifier errors]`

2. **Commit the probe repair on its own, and only then measure.** The probe is inside the measured
   surface, so the repair commit becomes the new surface head; and the staleness gate reads
   committed state only, so measuring over an uncommitted repair would stamp figures with a commit
   whose probe is not the one measured. `docs/development/proof-mode-cost-baseline.md`, the evidence
   README, `docs/development/README.md` and the script are all *outside* the surface, so the
   document edit that follows cannot re-stale the new pin.
   `[VERIFIED: PASS -- git log -1 over the SURFACE path set returns 8f1cb6ddc while repo HEAD is 3f58db66a, confirming the surface head is computed from the surface paths alone and that doc-only commits do not move it]`

3. **Measure with the pin and the stamps given explicitly, in one invocation**:
   `bash scripts/proof-mode-cost-baseline.sh --pin <probe-repair commit> --stamp-commit <probe-repair commit> --stamp-date <YYYY-MM-DD>`.
   `--pin` is required on this run because the document still carries the old pin at that moment;
   `--stamp-commit` must be the **surface** head, not `git rev-parse --short HEAD`, which is the
   script's default and would stamp the records with an unrelated repository commit.
   `[VERIFIED: PASS -- --json --pin 8f1cb6ddc... passed Stage 1 ("measured-surface pin ... matches the current head") and proceeded to Stage 3, establishing that --pin is the lever that admits a moved surface; --check-fields exits 0 with 25 fields, so Stage 4 is clear]`

4. **Update only the heartbeat columns, the one wall-clock total, and the provenance block.** Term
   sizes, residuals, the fitted law, every axiom set, the outcome counts and the COMPARE row are
   measured unchanged and must not be rewritten. Also restate two prose claims the new figures
   weaken: the nested-rewrite heartbeat line (13.5 mean, non-uniform per-level deltas, not a law)
   and the corpus-spread paragraph (heartbeat max 671 now belongs to the 3127-node script, so size
   and heartbeats decouple at the top of the corpus).
   `[VERIFIED: PASS -- per-record diff of data/proof-mode-diagnostics.jsonl against a fresh repaired run: 75 records both sides, identical keys, identical field sets, 0 axiom changes, 0 outcome changes, 1 term_size change (ProofModeTest.m17 93->95, the one mirror the probe itself edited), 66 heartbeat changes]`

5. **Report no field-set divergence, because there is none.** The task asks that an exit-2
   divergence be reported rather than normalised silently; the honest report is that it does not
   arise.
   `[VERIFIED: PASS -- --check-fields exit 0 (25 fields parsed from docs/reference/diagnostics.md); emitted key set identical old-to-new, so Stage 4's both-direction check has nothing to flag]`

6. **Fix the 73 → 74 record-count error in the two places that carry it**, and name the
   `Compare`-namespace `scriptMP` record in both enumerations:
   `specs/evidence/proof-mode-cost-baseline/README.md`'s file-role table and
   `scripts/proof-mode-cost-baseline.sh`'s header comment. The document's own "(75 records)" is
   already correct.
   `[VERIFIED: PASS -- grep -c '^#reprove_record' = 74 and grep -c '^#compare_record' = 1 at both the pin and the current head; a repaired run emits 75 records, by stage {reprove: 74, compare: 1}]`

7. **Re-point the evidence README's reproduction glob and corpus breakdown at the current tree.**
   `grep -c '^example' Tests/BimodalTest/Automation/ProofMode*Test.lean` now matches only the empty
   aggregator. The replacement sweep is
   `Tests/BimodalTest/Automation/ProofModeTest.lean Tests/BimodalTest/Automation/ProofMode/*.lean`.
   `[VERIFIED: PASS -- the old glob expands to ProofModeTest.lean alone, which greps 0 '^example'; the replacement sweep greps 200, classified 97 positive / 103 guarded]`

8. **State the probe's corpus coverage as a ratio rather than as "all".** Whatever the decision in
   `## Decisions`, the document must not keep asserting "All 48 positive acceptance scripts" while
   the tree holds 97.
   `[No compiled gate applicable -- a prose-framing requirement; the 48 and 97 figures it rests on are verified under recommendation 7]`

9. **Do not wire the script into a gate as part of this work.** The evidence README records the
   deliberate decision to leave the probe out of `check-evidence-probes.sh`, and a 48-mirror
   compile sweep on every gate run is the cost that decision rejected. Carry the durability problem
   as a documented re-measure obligation instead (see `## Risks & Mitigations`).
   `[No compiled gate applicable -- a scope decision about what not to build]`

## Decisions

- **The probe repair is in scope for this task, not deferred to a separate record.** The task's
  DONE WHEN requires the script to exit 0; it cannot exit 0 while the probe fails to elaborate, and
  the fix is a two-identifier rename with a verified-clean result. Deferring it would leave the task
  unachievable by its own completion criterion.
- **Zero sorries, zero axioms, no deferral needed.** Nothing in this task touches a proof. The
  repair is an identifier rename in an evidence probe; no `sorry`, no new axiom, no Option-B
  deferral arises, and none is recommended.
- **Research figures are reported, not landed.** The figures in `### Measured figures at the current
  surface` were taken by `lake env lean` directly on a scratch copy, outside the shared
  `.lake/build-guard.lock` and outside the script's own stamping. They bound the edit and are stated
  so planning is not guesswork. The run that lands in the document must be the script's own, under
  the lock, after the repair commit — the wall-clock total in particular must come from a locked
  run.
- **The corpus-coverage question is raised, not silently decided.** It is recorded as a
  `user_decision` (non-blocking, with a recommendation) on `.return-meta.json` rather than settled
  here, because it is a scope-and-cost choice whose answer changes what
  `proof_mode_reprove_perpetuity`'s gate-one "clear majority of entries" clause is a majority *of*.
  The recommended route is to keep the 48-mirror cohort for this task and state the coverage ratio
  honestly: it is bounded, it keeps every published figure comparable to the prior baseline, and it
  does not block the gate. The alternative — extending the probe to mirror all 97 positive scripts
  — roughly doubles the probe, invalidates every corpus figure rather than re-measuring it, and
  collides with the `proof_mode_cross_modal_scopes_mf_tf` record's declared file scope.

## Risks & Mitigations

- **The new pin will go stale again, quickly.** At least eight not-started records downstream of
  this one edit the measured surface, and `proof_mode_cross_modal_scopes_mf_tf` (currently in
  research, declared file scope overlapping `FormalSystem/Automation/ProofMode/{Modal,Meta,ModalTemporalBoolean}.lean`
  and `FormalSystem/Theorems/ProofMode/{ModalTemporalBoolean,PlusModalTemporalBoolean}.lean`) sits
  between this task and `proof_mode_reprove_perpetuity` in the dependency order
  (945 → 946 → 947). A one-shot re-measure does not make the baseline durable.
  *Mitigation*: make the re-measure obligation explicit where it will be read — in the baseline
  document's Reproduction section, naming the exact three-flag invocation and the commit-first
  ordering — and have `proof_mode_reprove_perpetuity`'s gate-one checklist run
  `scripts/proof-mode-cost-baseline.sh` (exit 0) as a precondition for quoting any figure, rather
  than trusting the provenance date.
- **A sibling lands a surface commit between the repair commit and the measurement.** Then the
  measurement is taken against a surface whose head has already moved, and the subsequent no-flag
  verification run exits 3.
  *Mitigation*: re-read `git log -1 --format=%H -- <surface paths>` immediately before the measuring
  run and immediately before writing the provenance line; if it moved, redo the measuring run rather
  than editing the pin. The cost is one `lake env lean` elaboration on an already-built tree, which
  this research measured at well under a minute.
- **A dirty measured surface defeats the gate silently.** The gate compares committed states only.
  *Mitigation*: assert `git status --porcelain -- <surface paths>` is empty immediately before the
  measuring run. This is cheap and it closes the one hole the gate structurally cannot see.
- **The wall-clock total is the one figure that will not reproduce.** 283 ms here against 389 ms in
  the document is machine and load variation, not drift.
  *Mitigation*: the document already disclaims cross-machine timing comparison; take the landed
  value from the locked run and leave that disclaimer intact.
- **Territory overlap with a concurrent sibling.** `proof_mode_cross_modal_scopes_mf_tf` is in
  research this same cycle on the same working tree, with declared scope over five measured-surface
  files. Nothing it has done is visible yet (the tree was clean over the surface throughout this
  research), but its implementation phase will collide.
  *Mitigation*: this task touches only `cost-probe.lean`, `docs/development/proof-mode-cost-baseline.md`,
  `docs/development/README.md`, `specs/evidence/proof-mode-cost-baseline/README.md` and
  `scripts/proof-mode-cost-baseline.sh` — **none** of them in the sibling's declared scope. Stage
  only those paths, by explicit file list.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This task carries no proof obligation: the work is
  an identifier rename in an evidence probe plus a figure refresh in a document, so there is no
  goal for `lean_multi_attempt` or `lean_hammer_premise` to act on.

## Context Extension Recommendations

- **Topic**: A measured-surface pin whose surface is under active development.
- **Gap**: `context/project/lean4/` documents how to trace declaration dependencies and how to wait
  on long builds, but nothing covers the pattern this task is an instance of — an evidence baseline
  that pins a commit of the code it measures, where that code is itself the subject of a long
  record chain. The failure mode is specific and repeatable: the staleness gate fires, and the
  compile break behind it stays invisible until somebody forces past the gate with `--pin`.
- **Recommendation**: a short note under `context/project/lean4/patterns/` — "a staleness gate hides
  what is behind it" — stating the two-step triage (force past the gate with the explicit pin to
  learn whether the probe still compiles, *then* judge the size of the figure drift) and the
  commit-before-measure ordering that follows from a commit-granular gate. It generalises to
  `scripts/theorem-library-pipeline.sh`, whose header says it copies this script's conventions.

## Appendix

Commands run, in order, all from the repository root:

- `git log -1 --format=%H -- FormalSystem/Automation/ProofMode FormalSystem/Theorems/ProofMode BimodalLib/Diagnostics specs/evidence/proof-mode-cost-baseline/cost-probe.lean` → `8f1cb6ddc56eedf26ec7574382228b1a0f2b3b78`
- `git diff --stat 9dedc3977ec454a6c67d9f169df462ad414b3b74..HEAD -- <surface paths>` → 31 files, +2461 / −714
- `bash scripts/proof-mode-cost-baseline.sh --json` → exit 3, STALE BASELINE
- `bash scripts/proof-mode-cost-baseline.sh --check-fields` → exit 0, 25 fields
- `bash scripts/proof-mode-cost-baseline.sh --json --pin 8f1cb6ddc...` → exit 1, two `lean.unknownIdentifier` errors at `cost-probe.lean:513` and `:968`
- `grep -rn futureCollapse --include=*.lean .` and `git log --oneline -S futureCollapse -- FormalSystem/Theorems/ProofMode`
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` (detached, bounded waiter) → exit 0, 3066 jobs
- `lake env lean -Ddiagnostics.zeroTimings=true <scratch repaired probe>` → exit 0, 75 records; run twice, `cmp` byte-identical after the script's own sort
- `lake env lean -Ddiagnostics.commit=8f1cb6ddc -Ddiagnostics.date=2026-11-28 <scratch repaired probe>` → exit 0, 75 records with timings
- per-record diff of `data/proof-mode-diagnostics.jsonl` (2026-11-23, old pin) against the fresh records
- `grep -c '^example'` and a `#guard_msgs`-proximity classifier over `Tests/BimodalTest/Automation/ProofModeTest.lean` and `Tests/BimodalTest/Automation/ProofMode/*.lean`
- `git ls-tree -r --name-only 9dedc3977... -- Tests/BimodalTest/Automation/` for the corpus shape at the pin

References:
- `docs/reference/diagnostics.md` — the record schema the sidecar's `fields` array is parsed from
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — the pinned axiom sets, which this
  research measured unchanged
- `records/proof-mode.md` — names `cost-probe.lean` as a sanctioned importer outside the three
  tactic directories
