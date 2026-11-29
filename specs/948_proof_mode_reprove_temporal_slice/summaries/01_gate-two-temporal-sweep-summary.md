# Implementation Summary: Task #948

- **Task**: 948 - proof_mode_reprove_temporal_slice
- **Status**: [BLOCKED]
- **Started**: 2026-11-29T20:26:00Z
- **Completed**: 2026-11-29T21:02:00Z
- **Effort**: ~0.6 hours of a 17-hour plan; 4 of 10 phases closed, the 5th blocked
- **Dependencies**: 947, 949, 950, 972 — all recorded completed
- **Artifacts**: plans/01_gate-two-temporal-sweep.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gate two's measurement apparatus is repaired and extended, and 21 proof-mode scripts now exist
across three fragments: the stale sweep runs again and reproduces gate one exactly, a computed
descent invariant partitions every paired script into adequacy results and packaging results, and
16 new gate-two entries landed under `BimodalLib/ProofMode/TemporalBoolean/`. Phase 5 is
`[BLOCKED]` on two measured facts that together make the task description's `ConnectDerived` floor
unmeetable: all seven in-scope `ConnectDerived` rows are unprovable in the mode, and the plan's
prescribed fallback for a non-closing entry cannot be recorded by the gate's own apparatus.

## What Changed

- `scripts/proof-mode-adequacy-sweep.sh` — the single `DOC` pin became a `DOCS` array over both
  gates' reports, with a refusal naming both paths and both pins when two present documents
  disagree; three new entry modules appended to `MEASURED` in import order.
- `scripts/proof-mode-adequacy-baseline.json` — new; the committed per-module coverage baseline
  (gate, fragment, entry and outcome counts, and a `tiers` map), because `/data` is gitignored and
  a regression check needs a durable comparison point.
- `docs/development/proof-mode-adequacy-perpetuity.md` — provenance re-pinned to the current
  measured-surface head, with the reproduction recorded beside it.
- `BimodalLib/ProofMode/Complete.lean` — `bannedNamespace` widened to a seven-module
  `bannedNamespaces` list; `descentFuel`, `DescentResult`, `descentLoop` and `reachesStatement`
  added as a fuel-bounded transitive-closure walk whose exhaustion is a third reported outcome;
  `report_reference_descent` (logs, never throws) and `assert_reference_descent` added, with two
  controls.
- `BimodalLib/ProofMode/TemporalBoolean/Base.lean` — new; 13 entries (the linearity block in all
  four `llinearity cases` shapes, and the Until/Since introduction, contraction, past-step,
  progress and `lsometimes` rule homes). All 13 closed by the mode's rules.
- `BimodalLib/ProofMode/TemporalBoolean/Connect.lean` — new; 3 of the 7 planned independent Base
  entries. The other four are unprovable; the refusals are recorded in the module docstring.
- `BimodalLib/ProofMode/TemporalBoolean/README.md` — new; the fragment directory's README.
- `BimodalLib/ProofMode/README.md` — the ban is a module list; a table of what each invariant
  certifies and what it does not.
- `BimodalLib.lean` — three imports added, so C6 does not report the new modules unreachable.

## Decisions

- **The tier column is a measurement, and three plan hypotheses were corrected by it rather than
  argued back.** `report_reference_descent` reported `pmIdentity` and `pmPairing` (gate one) and
  `pmLinearUntilLegacy` and `pmPrevOfAllPastRule` (gate two) against the tiers the plan carried
  from research. Each was corrected in the baseline and in the module docstrings.
- **A term-mode escape through a restating lemma was rejected.**
  `FormalSystem/Theorems/ContextualProofs.lean` holds `connectFutureCtx` and `untilFCtx`, which
  would close entries 15 and 17 as raw escapes, and that module is not in `bannedNamespaces`.
  Citing it is the evasion the ban's own docstring names, so the honest consequence is to widen
  the ban, not to escape through it. Recorded as a follow-up.
- **`report_reference_descent` logs and never throws**, because an ancestor entry is deliberate:
  several linear-time rules have no other registered home, and a throwing invariant would make the
  deliberate half of the selection unlandable.
- **Exhausting `descentFuel` is a third outcome**, never a collapse into "did not reach": a silent
  `false` from an exhausted walk would read as independence, and so as adequacy.

## Plan Deviations

- **Phase 4, entry 11** altered: budgeted for a recorded `not_closed` on a measured
  `lprogress trans` refusal; the refusal does not reproduce, and the entry closes by the rules in
  5 invocations. Annotated inline on the plan's checklist.
- **Phase 5, entries 14-17** blocked, not deviated: see the plan's Phase 5 `**BLOCKER**` entry.
  Entries 18-20 landed. Inline annotations record which checklist items were altered and skipped.
- **Phases 6-10** not started.

## Verification

- Build: **Success** — full `lake build` through the guard, exit 0, zero `error:`, 3031 jobs;
  `.olean` newer than source for every module this task touched.
- Sorry count: **0**
- Vacuous count: **2**, both pre-existing at the starting commit in files this task never touched
  (`FormalSystem/Semantics/PointTransport.lean:215`, `FormalSystem/Examples/TemporalStructures.lean:495`);
  neither introduced here.
- Axiom count: **14**, unchanged from the starting commit.
- Tests: `bash scripts/proof-mode-adequacy-sweep.sh --pin <head>` exits 0, collects 74 records from
  5 entry modules with no half-measured entry; `--check-fields` exits 0 and the record key set is
  unchanged, so no `docs/reference/diagnostics.md` edit is owed; two `--json` runs byte-identical.
- Gate one reproduced exactly at the re-pinned head: 19 entries, 15 `closed_by_rules`, 4 leaf, 0
  escapes, script 148 against hand 82, 4/2/13, RE-PLAN. Its three entry modules are byte-unchanged.
- `scripts/check-module-invariants.sh --no-build`: C3, C4, C6, C8, C23, C26, INV PASS; **C5 held at
  the recorded baseline of 4 findings**, the same four paths.
- `scripts/typst-sync-check.sh --counts-only` exit 0, `MISMATCH_COUNT=0`.
- `scripts/library-index.sh --check` exit 0 at the Phase 1 baseline (`## Second proofs` = 22);
  regeneration is Phase 10's and is not owed yet.
- Plan compliance spot-check: **skipped** — the plan declares zero Lean goals deliberately, since
  every deliverable is created by `reprove` against the registered statement's type.
- Scoped discharge of the batch deferral: `verify-touched.sh --task-dir ... <paths>` resolved every
  touched `BimodalLib/ProofMode/**` path via its OWED fallback (no narrowing form reaches them), so
  it ran the agent-system battery: 84 passed, 4 failed, 10 skipped. All four failures are
  pre-existing and reference no path this task touched. Owed, deferred to the once-per-batch close,
  never forgiven.
- Files verified: Yes

## Impacts

- The one command works again, and now measures five entry modules instead of three. Its
  **aggregate is not yet per-gate**: it reports 35 entries, script 293 against hand 119, merging
  both gates. Splitting it per gate and per tier is Phase 9's work, and until it lands no figure
  from an unpartitioned run should be quoted as either gate's.
- `report_reference_descent` makes the circularity of this corpus visible for the first time:
  **13 ancestors against 24 independents over 37 paired scripts**, with four of those
  classifications contradicting what the selection assumed.
- Three missing rules are now evidenced by a tactic's own refusal rather than inferred: no
  carrying row admits a plain fact into a G/H scope (the US/NP connection principle); nothing
  eliminates an Until at an arbitrary frame class; and nothing distributes `X` over a conjunction,
  with `lstep future`'s integer-time gate stricter than the `Base` statements the library proves.
- `llinearity cases` works as a general Until-conjunction combiner, which is more than it was built
  for — a capability, not only a workaround.

## Follow-ups

- **The blocker needs a user decision.** Three routes, enumerated in the plan's Phase 5 BLOCKER
  entry: accept the `ConnectDerived` floor break and report the refusals (recommended — the
  refusals are a stronger result than four more closing scripts); add the preservation rule here
  (not small, and it collides with the concurrent sibling's declared file scope over
  `FormalSystem/{Theorems,Automation}/ProofMode/`); or make `not_closed` recordable by giving the
  diagnostics layer a declaration-free emitter (a record-apparatus change this plan's Non-Goals
  forbid).
- **Phase 6's entry 26 is blocked the same way** — it was itself budgeted for a `not_closed`
  record — so one decision unblocks both.
- Widen `bannedNamespaces` to `FormalSystem.Theorems.ContextualProofs`, which holds restating
  lemmas (`connectFutureCtx`, `untlFCtx`) that a term-mode escape could reach.
- `not_closed` is unreachable from an entry module, so a coverage figure read off the dataset
  counts only entries that closed. The gate-two report must say so where it reports coverage.
- Phases 6-10 remain: entries 21-38, the per-gate/per-tier aggregation with its baseline
  regression check and `--update-baseline`, and the report with its missing-rule list.

## References

- `specs/948_proof_mode_reprove_temporal_slice/plans/01_gate-two-temporal-sweep.md`
- `specs/948_proof_mode_reprove_temporal_slice/reports/01_gate-two-temporal-sweep-selection.md`
- `specs/948_proof_mode_reprove_temporal_slice/handoffs/` — one handoff per phase, carrying each
  phase's own measured table
- `docs/development/proof-mode-adequacy-perpetuity.md` — gate one's report, re-pinned
