# Implementation Summary: Task #966

- **Task**: 966 - Proof mode: leaf closers from the decision procedures
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T16:11:00Z
- **Completed**: 2026-12-01T00:40:00Z
- **Effort**: ~4.5 hours
- **Dependencies**: Hard: `proof_mode_close_leaves_with_automation` (landed). Sequencing-only: `proof_mode_abstract_frontend_interface`.
- **Artifacts**: plans/01_decision-procedure-leaf-closers.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`lclose` gained a second arm. It now tries the existing propositional route first and, only when
that verdict is not `true`, runs `Metalogic.Decidability.buildCompositionalProof` on a
ground-reified copy of the same implication chain, transporting the resulting derivation back
along `DerivationTree.substNil` and lifting it off `FrameClass.Base` by `FrameClass.base_le`.
Three genuinely non-propositional leaves — one modal, one modal-under-assumption, one temporal —
now close natively where the pre-change closer refused them, at a lighter axiom profile than the
propositional arm, with no new refusal message, no `native_decide`, and no new axiom. The guide's
closing page carries a 25-row classification of every decision procedure in the tree, and four of
its claims that the new arm falsified are corrected.

## What Changed

- `FormalSystem/Automation/ProofMode/Close.lean` — three new imports
  (`Metalogic.Decidability.ProofExtraction`, `ProofSystem.Substitution`, beside the existing
  `Propositional.Tactic`); `builderFuel : Nat := 60` and `groundLeafBase : String` with their
  measurements; `groundAtom`, `groundReify` (all six primitive constructors recurse, every
  maximal non-constructor subterm including `Formula.atom` applications abstracted and deduped by
  structural `Expr` equality after `whnf`), `groundSubst` (nested `ite` chain over the fresh
  atoms, `Formula.atom q` fallthrough), and `builderClosedTerm?`. `closeLeaf`'s
  `unless verdict … throwError` became `if verdict.isConstOf ``Bool.true then <unchanged
  propositional tail> else match ← builderClosedTerm? …`, with the pre-existing non-tautology
  message as the `none` arm. Module, `closeLeaf` and `lclose` docstrings corrected to state the
  two-arm order; a new docstring section accounts for the two `Automation → Metalogic` edges.
- `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` — a new `## Non-propositional leaves`
  section with three fixtures (`⊢[fc] (A.imp A).box`, `[A] ⊢[fc] (B.imp B).box`,
  `⊢[fc] A.box.imp (A.box.allFuture)`), none carrying `noncomputable`; the two
  previously-universal docstring sections restated per arm.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — one new row, `closeBuilderBox`,
  a plain `def` pinned at `[propext, Quot.sound]`; two docstring notes restated per arm.
- `docs/user-guide/proof-mode/closing.md` — retitled "Closing leaves"; two-arm command-table row
  and step 2 with the forced-order note; per-arm opaque-leaf reading with three builder-arm
  capability examples and a both-arms-refused example; a new `## The compositional-builder arm`
  section; a per-arm `noncomputable` carve-out; a new
  `## Which decision procedures can close a leaf` section with the term-reachability prose, the
  TM⁺ measurement and the 25-row classification table; the third refusal restated.
- `typst/generated/status.typ`, `README.md`, `FormalSystem/Automation/ProofMode/README.md` —
  regenerated coupled surfaces.

## Decisions

- **`builderClosedTerm?` returns `Option Expr` rather than throwing.** The coverage manifest keys
  sites by (file, enclosing declaration, occurrence ordinal), so moving the third `throwError`
  into the helper would have invalidated manifest row 141. Keeping it in `closeLeaf` as occurrence
  3 left the manifest byte-unchanged.
- **The `Option.get` witness is an ascribed `Eq.refl Bool.true` through `mkExpectedTypeHint`,
  not `elabTermEnsuringType (by rfl)`** — the postponement hazard the module docstring already
  records about `PropDecide.mkIsTautProof`, where a failure is logged and a placeholder
  substituted rather than thrown.
- **`groundReify` abstracts `Formula.atom` applications too.** That is what makes a collision
  between an original atom and a fresh reserved one impossible rather than merely unlikely: no
  original atom survives into the ground formula.
- **The cost baseline was left stale rather than half-refreshed.** See Follow-ups.
- **`FormalSystem/Automation/ProofMode/README.md`'s `Close.lean` description was left reading
  "Propositional leaf closing"**, now narrow. Only the generated `Lines` figure on that row was
  changed, because the file is in concurrent sibling 953's declared `file_scope` and the plan's
  own Decision 4 takes the same posture for sibling-territory descriptive text. Named under
  Follow-ups rather than silently left.

## Plan Deviations

- **Phase 1 import task** altered: a third import, `FormalSystem.ProofSystem.Substitution`, was
  required. `DerivationTree.substNil` is not in `Automation.ProofMode`'s existing closure
  (measured: `Unknown constant` on the first probe). `ProofSystem` is below `Automation`, so it is
  a downward edge, not a third `Automation → Metalogic` one.
- **Phase 3 title-correction task** altered: a FOURTH false claim was found beyond the three the
  plan named. The page asserted `⊢ A.box.imp A` "is not closed here"; the builder arm matches
  `□A → A` as the modal T axiom instance through `matchAxiom`, and a `#guard_msgs` probe pinning
  the refusal FAILED with an empty actual. That goal and `[A.box] ⊢ A` became builder-arm
  capability examples, and `[A.box, B.box] ⊢ (A.and B).box` — refused by both arms, provable with
  `lmodal_intro`/`lsplit`/`lmodal_use`, both measured — replaced it as the limitation example.
  Also corrected: the page wrote `A.not.not` for a member that is `A.neg.neg`.
- **Phase 4 cost-baseline task** deferred: the refresh was measured in full but not applied. See
  Follow-ups.
- Two Scope Hypotheses were partly falsified and the measured outcomes recorded in their own phase
  bodies: Phase 1's import half (15 added modules, not 7) and its 201-site figure (now 210, from
  nine commits that landed between the plan's starting commit and this dispatch's HEAD).

## Verification

- Build: **Success**. Full `lake build` through the guard, `exit_status=0`, 3041 jobs, 0 `error:`
  lines across both captured streams, `Close.olean` newer than its source. Run at the end of each
  of Phases 1, 2 and 4.
- Scoped build of `FormalSystem.Automation.ProofMode` + `CloseTest` + `ErrorTest` +
  `AxiomAuditTest`: `exit_status=0`, 811 jobs. Pre-change baseline at this dispatch's HEAD:
  `exit_status=0`, 779 jobs.
- Sorry count: 0 (`lean-sorry-census.sh` over the resolved source roots).
- Vacuous count: **0 introduced by this task**. The prohibited-pattern grep reports 2 matches
  repo-wide, both pre-existing and in files this task did not touch:
  `FormalSystem/Semantics/PointTransport.lean:215` (`def AnyPoint … : Prop := True`, a
  deliberately universal relation) and `FormalSystem/Examples/TemporalStructures.lean:495`
  (`theorem int_domain_universal … := trivial`, a real proposition whose proof is `trivial`).
  Neither is a placeholder, and `git show e19d084ed:…/Close.lean | grep -c ":= True"` is 0.
- Axiom count: **16, identical to the pre-task baseline** at `e19d084ed` (re-counted both sides).
  No `^axiom ` declaration added anywhere.
- `grep -n "native_decide\|ofReduceBool" FormalSystem/Automation/ProofMode/Close.lean`: no match.
- `grep -c throwError Close.lean`: **3**, unchanged source order, templates byte-identical.
  `git diff -- scripts/proof-mode-error-coverage-manifest.txt`: empty.
- `bash scripts/check-proof-mode-error-coverage.sh`: `RESULT: PASS`, 210 in-scope sites, 139
  COVERED, 70 UNREACHABLE, 1 DYNAMIC, **0 uncovered**.
- `bash scripts/typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check`: `PASS INV`.
- `bash scripts/check-metalogic-cycles.sh`: exit 0, three PASS lines, including
  `upward import set is exactly the recorded 10 line(s)` — the widened import closure added
  nothing to assertion B's upward set.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`: byte-unchanged (`git diff --stat`
  empty), its three refusal pins still firing. `AxiomAuditTest.lean`'s nineteen pre-existing
  pinned profiles byte-unchanged.
- New builder-route profile: `#print axioms closeBuilderBox` → `[propext, Quot.sound]`, with no
  `Lean.ofReduceBool` and nothing outside `{propext, Classical.choice, Quot.sound}`.
- Capability assertion, re-derived not inherited: the three new fixtures' reified skeletons are
  `PropForm.var 0` and `(PropForm.var 0).imp (PropForm.var 1)`, and `isTaut` on both reduces to
  `false` — so the propositional arm declines on all three.
- Tests: Passed (every `#guard_msgs` in the three pinned ProofMode modules).
- Files verified: Yes.

### Scoped discharge and the deferred full sweep

Per this dispatch's Batch Gate Deferral directive, the complete gate battery was **deferred to
the orchestration close, not run here**. The narrowing invocation actually run, twice (Phase 3
over the guide page, Phase 4 over all seven of this task's touched paths):

```
bash .claude/scripts/verify-touched.sh --task-dir .../966_… --session … --dispatch-seq 12 <PATH...>
```

Its verdict, recorded verbatim: `85 passed, 4 failed (0 expected, 4 NEW), 10 skipped, 99 total`,
with `touched-path narrowed via verify-touched.sh, NOT a full-battery pass`. Four touched paths
were classified **OWED** ("no map row and no class row; ran the `--cost-class free` fallback set")
and written to `records/full-sweep-owed.jsonl` — `docs/user-guide/proof-mode/closing.md`,
`FormalSystem/Automation/ProofMode/Close.lean`, `CloseTest.lean` and `AxiomAuditTest.lean`.
Deferred to the once-per-invocation close, never forgiven.

The four failing suites are **pre-existing baseline findings, read per-check** per
`plan-format.md`'s baseline-relative rule, and none names any path this task touched:
`test-task-lookup-lib.sh` and `test-lint-postflight-boundary.sh` both fail on MISSING source-store
files under `agent-system/extensions/core/` (this repository holds a deploy-only `core` tree; the
dispatch's own deploy-freshness context flags `core` as stale);
`test-return-meta-status-vocabulary.sh` fails 1 of 44 assertions on a status enumeration inside
`.claude/scripts/lib`; `test-specs-artifact-corpus.sh` fails on stray `.gitkeep` and `state.json`
files under `specs/archive/**`. All four are structurally independent of this task's Lean and
markdown edits.

Gates measured directly in this dispatch: the full `lake build`, the scoped four-module build,
`check-proof-mode-error-coverage.sh`, `typst-sync-check.sh --fix` and `--counts-only`,
`check-module-invariants.sh --emit-inventory` and `--emit-inventory --check`, and
`check-metalogic-cycles.sh`. `scripts/verify-all.sh` was **not** run.

## Impacts

- Every proof-mode consumer now pulls 15 further modules through the `ProofMode.lean` aggregator
  (six `Decidability` modules, `Syntax.SubformulaClosure.Closure`, `Syntax.Subformulas`,
  `Automation.ProofSearch.Core`, `Automation.SuccessPatterns`, `ProofSystem.Substitution` and
  four Mathlib/Std modules). Measured acyclic, intra-layer, reaching neither
  `Metalogic/Soundness` nor `Metalogic/Completeness`, and adding nothing to
  `check-metalogic-cycles.sh` assertion B's upward set.
- `lclose` now closes goals it previously refused. Any record that depended on a *refusal* of a
  modal or temporal leaf should re-check: `⊢ A.box.imp A` and `[A.box] ⊢ A` both close now.
- The `maxDistinctLeaves` ceiling still fires ahead of both arms, so a ≥16-leaf goal is refused
  even where the builder could close it. Recorded in the guide rather than engineered around.
- `proof_mode_abstract_frontend_interface` will rewrite this elaborator. The new arm is gated on
  the existing `Judgment.propositionalClosure?` test, which already functions as "this goal is
  TM", so that rewrite carries no second capability class.

## Follow-ups

- **`docs/development/proof-mode-cost-baseline.md` is stale and owed.** The staleness predates
  this task: the doc pins surface commit `ae5f0158a` and nine surface-moving commits from tasks
  953 and 956 landed before this dispatch began. A full measurement run WAS completed here
  (exit 0, 75 records, correctly stamped) and shows every figure has moved — the `lintro`
  quadratic law becomes `5n² + 27n + 41`, the nested-rewrite delta `+924`, the corpus 49 scripts
  with min/median/max term size 15/467/9641 and heartbeats 29/124/791. Every new figure is
  recorded in this task's `issues.jsonl`. It was **not applied**, because a partial refresh is
  the worst outcome by the document's own standard and a full one additionally needs the
  109-positive-script denominator and five per-module non-mirrored counts re-derived — work
  attributable mostly to the two other tasks. The script is in no CI workflow, not in
  `scripts/verify-all.sh` and in no git hook (re-checked), so a stale pin is a refusal to
  measure, not a wrong figure.
- **`FormalSystem/Automation/ProofMode/README.md`'s `Close.lean` description** still reads
  "Propositional leaf closing (`lclose`): assumption discharge, reflective tautology decision, and
  checked re-weakening", which is now the first arm only. Left for whichever record owns that
  file next, for the territory reason the plan's Decision 4 states.
- **`docs/user-guide/derivation-proof-mode.md`'s index bullet** still names the page by its old
  title. Plan Decision 4: sibling territory, and C12/C13 check link resolution rather than title
  agreement, so the link keeps resolving.
- **A search- or tableau-backed closer remains out of reach** and is filed as its own milestone
  question. Reaching `findProofCombined`, `extractProof` or `DecisionProcedure.decide` needs a
  compiled-evaluation oracle over a non-dependent mirror of `DerivationTree` plus a `ToExpr`
  instance and a rebuilder — none of which exists, and all of which introduce exactly the
  compiled-evaluation dependency this proof mode refuses.
- **No TM⁺ closer is possible from the current tree**: `PlusDerivationTree` occurs zero times
  under `FormalSystem/Metalogic/Decidability/` (re-measured). The TM⁺ refusal stands unchanged
  and for an unchanged reason.
- Concurrent sibling 957 drifted `docs/README.md` and `docs/development/README.md` while this
  task ran. Left unstaged and unreverted, recorded in `issues.jsonl`.

## References

- `specs/966_proof_mode_decision_procedure_leaf_closers/plans/01_decision-procedure-leaf-closers.md`
- `specs/966_proof_mode_decision_procedure_leaf_closers/reports/01_decision-procedure-leaf-closers.md`
- `specs/966_proof_mode_decision_procedure_leaf_closers/handoffs/` — per-phase handoffs
- `specs/966_proof_mode_decision_procedure_leaf_closers/issues.jsonl`
- `specs/966_proof_mode_decision_procedure_leaf_closers/records/full-sweep-owed.jsonl`
- `records/proof-mode.md` § M14a — the milestone this work answers to
