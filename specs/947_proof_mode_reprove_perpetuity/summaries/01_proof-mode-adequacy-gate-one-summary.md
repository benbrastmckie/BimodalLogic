# Implementation Summary: Task #947

- **Task**: 947 - Proof mode adequacy test, gate one: re-prove a selection of library entries
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T18:00:00Z
- **Completed**: 2026-11-29T04:00:00Z
- **Effort**: ~10 h across 7 dispatch cycles (seq 9–15); this dispatch (seq 15) ran Phases 11–12
- **Dependencies**: `theorem_library_layout_and_registry`, `proof_mode_axiom_audit_and_cost_baseline`, `proof_mode_always_sometimes_scopes`, `proof_mode_close_leaves_with_automation`
- **Artifacts**: plans/01_proof-mode-adequacy-gate-one.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gate one measured whether the derivation proof mode's scripts are shorter than the hand proofs
they replace, over a fixed selection of 19 registered statements re-proved in the mode without
citing their reference proofs or any lemma restating them. **The verdict is RE-PLAN**: the scripts
run 148 tactic invocations against the hand proofs' 82, winning 4 entries of 19 — so the aggregate
and majority clauses both fail. The third clause is satisfied: all 19 entries closed, 15 by the
mode's rules alone and 4 with leaf automation, none with a term-mode escape and none left open.
The verdict therefore rests on the two length clauses and not on the escape clause.

This dispatch completed Phases 11 and 12: the one-command re-runnable sweep, and the report with
its verdict. Phases 1–10 landed in prior dispatches.

## What Changed

- `scripts/proof-mode-adequacy-sweep.sh` — Created. The one command that reproduces every figure
  in the report: a measured-surface pin checked before anything is measured (exit 3 on a stale
  pin), a build through the guard, one `lake env lean` per proof-mode entry module plus one over
  the probe under the shared `.lake/build-guard.lock` held to exit, 42 records collected to a
  dataset separate from the cost baseline's, a sidecar whose `fields` array is parsed out of
  `docs/reference/diagnostics.md`, a `--json` mode zeroing the stamps and the two timing fields
  for a byte-stable determinism contract, and a verdict block computing both length clauses from
  `script_length` against `hand_proof_length` directly.
- `specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean` — Created. The two obstructions the
  verdict rests on, as assertions rather than as prose: `lstart` is a no-op against a closed
  registered statement (`#guard_msgs` on `'lstart' tactic does nothing`), and the plain core
  `ltemporal_intro` accepts no `always` scope kind and carries no `□` premise through `using`,
  with the `keeping` form succeeding on the same goal.
- `scripts/check-evidence-probes.sh` — The probe's `WIRED` entry plus its table comment, added in
  the same phase that created the probe (the precedent's own probe is wired to nothing).
- `scripts/README.md` — Inventory and lock-determination rows for the sweep, and for the cost
  baseline, which had neither.
- `docs/development/proof-mode-adequacy-perpetuity.md` — Created. The gate report: the verdict
  first, the rule-set ruling and both runs' figures, the `ltemporalIntroKeeping` admission, a
  per-entry table of what each tests with its outcome, failure class, run membership and
  views/derivation tier usage separately, the structural cause, what the cost baseline cannot
  answer, the missing-rule list, and a per-record recommendation on RE-PLAN.
- `docs/development/README.md` — The report's index row.
- `BimodalLib/INDEX.md` — Regenerated; `## Second proofs` now reads 22 (19 run-A entries, 2 run-B
  variants, 1 negative control).
- `records/theorem-library.md` — Records in `## Evaluating the proof mode` that a leaf-automation
  outcome needs the `noncomputable reprove` route, and why a sweep run without it would not be a
  sweep of its own selection.

## Decisions

- **The sweep elaborates the library entry modules, not a mirrored probe.** The plan said "a
  single `lake env lean` over a tracked probe", following the cost baseline's precedent. The
  emitters derive every length figure from the enclosed command's own syntax, which no import
  carries, so the records can only come from elaborating a file holding those emitter lines — and
  they already live in the three entry modules. A single-probe design therefore requires mirroring
  all 21 scripts, and the mirror can drift from the scripts the verdict is about, which is the one
  defect class this gate exists to rule out. The precedent mirrors because its instrument forces it
  (a heartbeat count can only be taken of an elaboration the counter performs itself); that forcing
  does not apply here. Cost: four elaborations instead of one. Benefit: one copy of each script.
- **Run membership is positional, not a record field.** A run-B variant proves the same registered
  statement as its run-A entry, so the records agree on `statement` and `stage`; adding a field
  naming the script would diverge from `docs/reference/diagnostics.md`, which the sweep checks in
  both directions. Records are collected in (module order, source order) and within a group the
  first is run A — sound because a variant is written after its entry, in the `RunB` namespace at
  the end of the module. The sweep refuses a group of three or more rather than guessing.
- **Run B is reported as the whole 19-entry selection, not as its 2 variant records.** Variants
  exist only where an excluded rule shortens a script. Reporting the record set alone would give 2
  entries at 41 against 11, which is not comparable with run A's 19 at 148 against 82. The
  reported figure is 146 against 82 over the same selection.
- **Hand-proof length is body-only, with the closure beside it, labelled.** Counting a reference's
  closure while not counting the mode's own rule closure on the script side would be incoherent.
  The verdict is sensitive to the choice — on body-only P5 is a loss against a denominator of zero;
  on closure-inclusive it is a large win — so the report states the choice rather than leaving it
  implicit.
- **The verdict does not claim the escape clause among its grounds.** P6's escape-carrying variant
  elaborates to 771 nodes against a reference whose entire value is 230, and would fail all three
  clauses. All three escapes fall to one pattern applied three times, so run A reports the
  escape-free script at 34 invocations with `escape_size` 0; the variant's figures are kept beside
  it so the clause is answerable in both directions.
- **Downstream recommendations name each record by what it owns, not by task number.** `docs/**` is
  a deliverable, and a task number there is meaningless to a future reader.

## Plan Deviations

- **Phase 11, "a single `lake env lean` over a tracked probe"** altered: one elaboration per entry
  module plus one over the probe, to keep a single copy of each measured script. See Decisions
  above; recorded in `issues.jsonl` (class `plan-deviation`, severity `minor`) and in the script's
  own header.
- **Phase 11, the `lstart` acceptance check** altered: two further assertions were added in the
  same probe, on the plain core `ltemporal_intro`. The `ltemporalIntroKeeping` admission is the
  single qualification on the verdict's rule set, so its necessity belongs in a check rather than
  only in the report's prose.
- **Phase 12, the RE-PLAN recommendations** altered: written against each downstream record's own
  subject rather than its task number, per `.claude/rules/no-task-references-in-deliverables.md`.
- **Phase 11, `bash scripts/check-evidence-probes.sh`** discharged standalone rather than by the
  aggregate run: the battery compiles 68 probes and exceeded this dispatch's foreground ceiling
  twice, and a detached launch was killed when its Bash call returned. `check_probe`'s own two
  tests were extracted and run against the new probe directly — `git ls-files --error-unmatch`
  (tracked) and `lake env lean` (exit 0) — plus `bash -n` on both modified scripts and a sourced
  read of the `WIRED` array confirming the entry parses. This is the route this repository's own
  recorded concurrency hazard prescribes: read a check's own tests rather than infer from an
  aggregate exit code while siblings edit the tree.

## Verification

- Build: **Success**. Full `lake build` through the guard at both phase ends: `exit_status=0`,
  3029 jobs, zero `error:`, **zero `warning:`** under the `--wfail` posture CI uses.
- Sorry count: **0**
- Vacuous count: **0**
- Axiom count: **0 new**. All 19 entries rest on `[propext, Classical.choice, Quot.sound]`.
- Tests: **Passed**. `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean`
  re-elaborates clean and is untouched by this task (its last commit is another task's). 23
  `#guard_msgs` negative tests cover the `throwError` paths added in Phases 2–3.
- Files verified: Yes.

Gate-specific checks, each run rather than asserted:

- `bash scripts/proof-mode-adequacy-sweep.sh` → exit 0, 42 records, the verdict table above. The
  no-flag form reads its pin out of the report, so the report and the command cannot disagree.
- Two `--json` runs → byte-identical (`cmp`, 42 records each).
- `--pin deadbeef` → exit **3**, "Nothing was measured", confirming pin-before-measure is real.
- `bash scripts/proof-mode-cost-baseline.sh` → exit 0, 75 records, measured-surface commit
  `ae5f0158` unmoved (nothing this dispatch touched is in that script's own `SURFACE`).
- `bash scripts/library-index.sh --check` → exit 0, `BimodalLib/INDEX.md is current`.
- `bash scripts/typst-sync-check.sh --counts-only` → exit 0, `MISMATCH_COUNT=0`, at the commit
  staging the `.lean` probe.
- Forced re-elaboration of `BimodalLib/ProofMode/Complete.lean` → `negative control fires` on the
  deliberately citing declaration, then `checked 21 proof-mode script(s) for reference citation`
  with no violation.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` → exit 1 on 11 new stale
  `Last verified:` dates, **none naming a path this plan created**, which is the criterion as the
  plan wrote it. The 11 are directories concurrent sibling tasks committed into today.

**Batch-gate deferral, as the dispatch directs.** Both phases discharged the scoped narrowing form
— `verify-touched.sh --task-dir <this task> <this phase's paths>` — never the unflagged default
derivation, which under a shared tree is every sibling's edits too. Phase 11: 1 path to SELECT (20
suites, 17 passed, 1 EXPECTED, 1 NEW), 5 paths **OWED**. Phase 12: 1 path to SELECT, 3 paths
**OWED**. Every owed row is recorded undischarged in `records/full-sweep-owed.jsonl` and the
complete gate set is **deferred to the once-per-batch close (`verify-deploy.sh`), never forgiven**.
The OWED fallback battery exits 1 on a drifting set of 4 to 5 NEW pre-existing failures, all over
`.claude/scripts/**` lint/lib/source-store surfaces unreachable from a shell script, a Lean probe
or four markdown edits — two because this repo resolves the `core` extension's `source_dir`
externally so `agent-system/extensions/core/**` is absent, one on 12 zero-length `.gitkeep` files
under `specs/archive/`. Same class the Phase 10 handoff recorded.

## Impacts

- **Five downstream records stay held.** `requires_user_review` is set so none is dispatched on an
  unrevised plan. The report's own recommendation section says what each should change, and the
  recommendation is one shape in every case, because they rest on one falsified premise: that a
  richer rule set is what stands between the mode and a shorter script. The measurement says the
  binding constraint is **composition**, not the rule set — the excluded rules that already exist
  bought two invocations across all nineteen entries.
- **`theorem_library_stability_entries`, which a GO would have opened, stays closed.** Nothing
  measured here speaks to it either way.
- **The sweep is re-runnable by one command and pinned**, so the verdict is re-checkable after any
  change to the measured surface, and a changed surface refuses to measure rather than quietly
  reporting figures from different code.
- **Gate two inherits a named selection**: the ten `TemporalBoolean`-filed Perpetuity supporting
  lemmas, named in the report and routed there because their statements name no modal operator.
- **The missing-rule list is the next rule work**, with eight unexercised run-A rules and nine
  absent view-position rows, each with a proposed description.

## Follow-ups

- **The meta-finding the next selection should act on**: every rule home in this plan's coverage
  check was assigned from the shape of a rule's name against the shape of an entry, never from an
  attempted script, and seven of the guesses were wrong. Gate two's selection should be fixed from
  attempted scripts.
- **A seventh failure class is needed**: the six have no member for "the mode has no rule for this
  leaf, and automation is the right answer". `missing_rule` is carried as the closest fit by four
  of the 19 entries and reads as a defect where the measurement is a design boundary.
- **The rewriting tier's own comparison is unsettled**, and cannot be settled on this selection:
  `positionNames` registers no argument position for `always` or `sometimes`, so neither
  `lrewrite` nor `lsimp` can reach inside an `△` scope, which is where every remaining bridge in
  the Perpetuity fragment lives. Owed to the record that owns that tier.
- **A clean run here is not evidence about TM⁺.** `TheoremEntry`'s statement field is
  `Formula`-only by type, so no registered entry can carry a TM⁺ statement and the TM⁺
  propositional closer gap is untouched and unmeasured.
- **For the repository that owns the agent-system source store** (not for a record here): a task
  adding `register_theorem` or `reprove` rows owes a `scripts/library-index.sh` run in the same
  phase. The condition belongs in the lean extension's plan-authoring guidance, filed where that
  source directory lives.
- **The full evidence-probe battery should be run once on a quiet tree**, since this dispatch
  discharged its criterion by extracting the check's own tests.

## References

- `specs/947_proof_mode_reprove_perpetuity/plans/01_proof-mode-adequacy-gate-one.md`
- `specs/947_proof_mode_reprove_perpetuity/reports/01_proof-mode-adequacy-gate-one.md`
- `specs/947_proof_mode_reprove_perpetuity/handoffs/phase-11-handoff-20261129T0330Z.md`
- `docs/development/proof-mode-adequacy-perpetuity.md` — the verdict
- `docs/development/proof-mode-cost-baseline.md` — the quoted cost figures and the three clauses
  that page cannot answer
- `records/proof-mode.md` (M3, gate one; M17, the rewriting comparison),
  `records/theorem-library.md` (`## Evaluating the proof mode`)
