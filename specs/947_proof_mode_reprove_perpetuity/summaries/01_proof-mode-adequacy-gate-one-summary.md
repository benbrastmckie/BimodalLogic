# Implementation Summary: Task #947

- **Task**: 947 - proof_mode_reprove_perpetuity (M3, gate one: first fragment sweep)
- **Status**: [IN PROGRESS]
- **Started**: 2026-11-28T22:13:25Z
- **Completed**: 2026-11-28T23:06:00Z
- **Effort**: ~0.9 hours
- **Dependencies**: 946, 955, 961, 971, 973, 1001 (all completed); M18 library layout and registry
- **Artifacts**: plans/01_proof-mode-adequacy-gate-one.md, handoffs/phase-6-handoff-20261128T2305Z.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Six of the plan's twelve phases landed: all four repair phases the research said the gate could
not be measured without, the `BimodalLib/ProofMode/` tree with its no-citation check, and the
Boolean fragment's six run-A scripts with a diagnostic record each. The gate can now take a
measurement it could not take before, and the first fragment's measurement is in. Phases 7
through 12 — the ModalBoolean and Perpetuity scripts, the run-B comparison, the one-command sweep
and the report with its verdict — remain.

## What Changed

- `BimodalLib/Pairing.lean` — `noncomputable reprove X as Y := t` routes both declaration sites
  through `addDecl` plus `addNoncomputable` instead of `addAndCompile`, so a leaf-automation
  script can be landed at all. This was the hard blocker: `lclose` routes through
  `tautologyDerivableFc'`, and the research measured 41 of the 85-entry pool as one-tactic
  `lclose` wins.
- `Tests/BimodalLibTest/PairingNoncomputableTest.lean` — created. Pins the modifier admitting a
  leaf-automation script, a computable script *not* acquiring the tag, and the two-error
  `dependsOnNoncomputable` message the omission produces.
- `BimodalLib/Diagnostics/Emit.lean` — `pairedStatementOf?`/`governingRowName?` key a record over
  a `reprove`d declaration to its paired registry row, so no gate record reads `unregistered`.
  `tacticInvocations` and `declTacticCount` derive `tactic_count`, `distinct_tactics`,
  `script_length` and `hand_proof_length` from syntax; the `tactics` and `lengths` arguments are
  gone from both commands.
- `BimodalLib/Diagnostics/Record.lean` — `lengthRatioWellFormed` amended to "null exactly when
  `extracted` or `hand_proof_length` is 0", and given the call site it never had.
- `docs/reference/diagnostics.md` — the amended null rule, the derived-length section, and an
  error table grown from 8 rows to 12.
- `docs/development/proof-mode-cost-baseline.md` — re-pinned three times as the surface moved
  under it; the one comparison row corrected from parity to a 1.5× loss; the heartbeat column
  re-measured; the statement that the sweep's own dataset inherits nothing from this page.
- `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` — 77 call sites updated to the
  derived-length syntax, and the one comparison's unit claim corrected.
- `BimodalLib/ProofMode/` — created: three fragment directories with READMEs, three entry
  modules, and `Complete.lean` with `assert_no_reference_citation` and the
  `assert_reference_citation` negative control.
- `BimodalLib/ProofMode/Boolean/Base.lean` — the six run-A Boolean scripts, each with a
  `#reprove_record` and a `#compare_record`.
- `BimodalLib/INDEX.md`, `BimodalLib.lean`, `BimodalLib/README.md`,
  `BimodalLib/Diagnostics/README.md`, `Tests/BimodalLibTest.lean`,
  `Tests/BimodalLibTest/PairingTest.lean`, `Tests/BimodalLibTest/DiagnosticsTest.lean`,
  `docs/reference/bimodal-lib.md`, `typst/generated/status.typ` — regenerated or updated as the
  above required.

## Decisions

- **The `noncomputable` route is an explicit written modifier, not an inferred one.** Lean's own
  `compileDecls` already marks a declaration noncomputable and restores state when codegen fails,
  gated on `logErrors`, so a one-line silent-absorption route was available. It was rejected:
  `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` already documents and uses the
  `noncomputable` keyword on every `lclose` fixture for exactly this reason, so the repair matches
  an established in-repo idiom, and a script that needs the modifier and omits it gets the
  compiler's own message naming the offending constant.
- **Both lengths are derived and the arguments are removed, not cross-checked.** A verdict resting
  on a supplied figure rests on an assertion. Keeping the argument as a cross-check would have
  kept the assertion.
- **The no-citation ban is `FormalSystem.Theorems.Perpetuity`, not all of
  `FormalSystem.Theorems`.** The mode's tactics assemble proved rules that are themselves free to
  cite the derived-theorem library, so the wider ban would reject honest scripts for what their
  tactics emit rather than for what their authors wrote.
- **Phase 3's two contradictory bullets resolved in favour of the invariant, not the refusal.**
  Recorded in full under `## Plan Deviations`.

## Plan Deviations

- **Phase 1, scope widening** altered: `specs/state.json` already carried 32 `file_scope` entries
  at dispatch start, against the phase's `>= 18` criterion, so no `--file-scope-add` call was made.
- **Phase 2, test location** altered: the plan's
  `Tests/BimodalTest/Automation/ProofMode/PairingNoncomputableTest.lean` would have added an
  unenumerated `BimodalTest -> BimodalLib` library edge — `BimodalTest` imports no `BimodalLib`
  module anywhere, and the lakefile's header enumerates the sanctioned inter-library edges.
  Relocated to `Tests/BimodalLibTest/PairingNoncomputableTest.lean`, with the import in
  `Tests/BimodalLibTest.lean`. Both statements are registered locally in the new module, because
  importing `BimodalLib.Theorems.Boolean.Base` into that test library is a hard import clash:
  `ProofFragmentTest.lean` registers `identity` locally and `PairingTest.lean`'s last fixture
  requires `identity` to have no row.
- **Phase 2, negative test** altered: the repair introduces no new `throwError` path, so the owed
  `#guard_msgs` test pins the stronger thing — the two-error `dependsOnNoncomputable` message the
  command emits when the modifier is omitted.
- **Phase 3, the zero-denominator case** altered, and the reason is a plan defect rather than a
  preference. The phase's task bullet asks for the invariant "`length_ratio` is null exactly when
  `reference_kind` is `extracted` **or** `hand_proof_length` is 0"; its own verification bullet
  asks instead that a `kind "hand"` record with a zero `hand_proof_length` be **refused**, which
  would make the invariant's second disjunct unreachable; and Phase 9 requires P5 to emit exactly
  such a record. Resolved in favour of the task bullet and the plan's `## Decisions` section,
  which calls only for the amended rule plus a direct two-length majority count and never for a
  refusal. The emitter throws only when the invariant is actually violated.
- **Phase 4, the single re-pin** altered: the plan's "one re-pin, after Phase 3, not two" rested
  on the premise that Phase 3 is the only phase touching the measured surface. Falsified twice —
  Phase 4 edited the probe, Phase 6 edited `Emit.lean` — so three re-pins were taken, at
  `ff5e80358`, `6b0179129` and `ae5f0158a`. The standing obligation is now recorded in the plan.
- **Phase 6, zero-denominator rows** altered: B4 `casesRule` is **not** one. Its derived length is
  1, not 0, so only B2 is a zero-denominator row in this fragment and there are three in the
  selection rather than four.
- **Phase 6, the length unit's search path** added, undeclared at plan time and a genuine
  blocker: `LEAN_SRC_PATH` is set by `lake env` but not by `lake build`, so every hand-side
  length failed with "no source file for module" on the first real build.
- **Phases 7 through 12** deferred: not started in this dispatch.

## Verification

- Build: Success. `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib BimodalLibTest`
  exits 0, 3098 jobs, no warning, under the `--wfail` posture CI uses. Run at the end of every
  phase that touched a `.lean` path.
- Sorry count: 0 (`check-module-invariants.sh` check C3: "structural sorry inventory is ZERO
  across FormalSystem/, BimodalTools/ and BimodalLib/").
- Vacuous count: 0.
- Axiom count: unchanged; no `axiom` declaration was added.
- Tests: `BimodalLibTest` builds, including every `#guard_msgs` fixture in
  `DiagnosticsTest.lean`, `PairingTest.lean` and the new `PairingNoncomputableTest.lean`.
- Files verified: Yes.

Per-check, read individually rather than by an aggregate exit code, because a concurrent
sibling's in-flight edits are a recorded cause of the aggregate flipping on a file this task
never touched:

- `bash scripts/library-index.sh --check` — exit 0 (measured **1** before Phase 1).
- `bash scripts/proof-mode-cost-baseline.sh` — exit 0 (measured **3**, "STALE BASELINE", before
  Phase 4).
- `bash scripts/typst-sync-check.sh --counts-only` — exit 0, `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh --no-build` — ALL CHECKS PASSED, including `INV`
  (every generated inventory block current) and `C3`.
- `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` — no finding names any path
  this work created or touched.
- `bash scripts/check-copyright-headers.sh` — 0 missing.
- `bash scripts/check-header-attribution.sh` — 0 unreviewed candidate pairs.
- `bash scripts/proof-mode-cost-baseline.sh --check-fields` — exit 0, 25 fields, page and sidecar
  agree in both directions.
- Determinism: two `--json` runs byte-identical under `cmp`.
- `assert_no_reference_citation` — checked 6 scripts, no citation; `assert_reference_citation`
  fires on the deliberately citing control.

**Scoped discharge under the batch directive.** The full gate set was **deferred to the
orchestration close**, not independently run.
`bash .claude/scripts/verify-touched.sh --task-dir … <25 paths>` was run over this dispatch's own
touched paths and wrote the OWED classifications durably to
`specs/947_proof_mode_reprove_perpetuity/records/full-sweep-owed.jsonl`. It reported 4 failing
suites, all four pre-existing and unrelated: `test-lint-postflight-boundary` and
`test-task-lookup-lib` fail because the agent-system source store resolves to a different
repository, `test-return-meta-status-vocabulary` on a missing extension-status registry key, and
`test-specs-artifact-corpus` on 12 zero-length artifact files elsewhere under `specs/`. The same
four were measured failing at the start of this dispatch, before any edit. Worth recording
separately: invoked in its documented *narrowing* form, with 25 explicit paths and `--task-dir`
set, `verify-touched.sh` still ran the whole 98-suite agent-system battery rather than a narrowed
set.

## Impacts

- **A leaf-automation script can be landed at all.** Before this, `reprove` rejected every script
  closing a leaf with `lclose` at compile time, and 41 of the 85-entry pool are one-tactic
  `lclose` wins. Every downstream proof-mode record that re-proves a registered statement depends
  on this.
- **Every diagnostic record over a second proof now keys to the statement it proves**, so the
  hand proof's record and the script's record are two rows about one statement — which is what a
  length comparison is of.
- **Two figure corrections propagate to anything quoting the cost baseline.** Its one
  script-against-hand row was parity and is a 1.5× loss; 31 of its 57 declared tactic lists were
  wrong, the whole `lintro`/`lexact` ladder among them at a constant 2 against derived counts of
  3 to 17.
- **The gate's bar is now known and is much harder than the plan's figures implied**: 82 hand
  invocations across 19 entries, mean 4.3, three of them against a denominator of zero.

## Follow-ups

- Phases 7–12 remain: M1–M5, the eight Perpetuity scripts, run B, the one-command sweep, and the
  report with its GO/RE-PLAN verdict. The handoff names the immediate next action and the seven
  things a successor needs before writing a script.
- **The verdict is pointing at RE-PLAN.** The Boolean fragment measures 34 against 11, one win and
  one tie in six. The plan's Rollback section states that RE-PLAN is a successful completion of
  this task rather than a failure; `requires_user_review` is owed at Phase 12 if it holds.
- `lleft`/`lright` cannot be exercised anywhere in run A, and the plan's rule-coverage check does
  not notice. Owed to the missing-rule list.
- The six failure classes have no member for "the mode has no rule for this leaf and automation is
  the right answer". Owed to the missing-rule list.
- The gate-collision condition the research recommended recording in
  `context/project/lean4/patterns/plan-authoring-gate-collisions.md` remains a follow-up for the
  repository whose filesystem holds the lean extension's source store, not for this one.

## References

- `specs/947_proof_mode_reprove_perpetuity/plans/01_proof-mode-adequacy-gate-one.md`
- `specs/947_proof_mode_reprove_perpetuity/reports/01_proof-mode-adequacy-gate-one.md`
- `specs/947_proof_mode_reprove_perpetuity/handoffs/phase-6-handoff-20261128T2305Z.md`
- `specs/947_proof_mode_reprove_perpetuity/issues.jsonl`
- `docs/development/proof-mode-cost-baseline.md`
- `docs/reference/diagnostics.md`
