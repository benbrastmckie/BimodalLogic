# Implementation Summary: Task #950

- **Task**: 950 - Proof mode: Until/Since introduction, unfolding and induction
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T10:31:00Z
- **Completed**: 2026-11-29T12:05:00Z
- **Effort**: ~1.6 hours (plan estimate 11)
- **Dependencies**: 949 `proof_mode_linearity_case_tactic` (completed), 987 (completed) — both sequencing-only
- **Artifacts**: plans/01_until-since-induction-rule.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Built the one item milestone M4 still owed: a generalizing Until/Since induction rule at
`FrameClass.ZTime`, in both time directions and both languages, of which the existing
`forwardInvariantRule` is a named instance. All eight plan phases are `[COMPLETED]`, all eleven
named declarations exist sorry-free with their pinned Challenge signatures verbatim, `linvariant`
now runs through the induction rule at the rule layer in both languages, and the six item-(d)
test gaps are closed. The plan's two scope branches resolved as planned: PR #8's merge meant the
general introduction form and the family refiling were already landed and stayed non-goals.

## What Changed

- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` — `nextDual` (`¬Xφ → X¬φ` at integer
  time, the one primitive the library lacked), `untilInductionRule`, `untilInduction`,
  `sinceInductionRule`, `sinceInduction`, `forwardInvariantOfInduction`,
  `pastInvariantOfInduction`, eleven private helpers (`premContra`, `eventClash`, `continueCore`,
  `andReassoc`, `invariantStep`, `invariantPersists`, `guardedUntil`, `enrichedEvent`,
  `eventImpBody`, `nextNoEvent`, `inductionFailureEvent`, plus `bodyCollapse`, `nextCollapse`,
  `stepContra`, `closeStep` and two `reflect_time_*_eq` lemmas), and the two re-pointed
  invariance wrapper bodies. Module docstring extended with the acyclicity note.
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` — four TM⁺ rules transferred by
  `.ofTMSubst (TemporalSchema.assign4 g e C g)` over `TemporalSchema.atom 0/1/2`; TM⁺
  `forwardInvariantRule`/`pastInvariantRule` now transfer the recovered TM statements.
- `FormalSystem/Automation/ProofMode/TemporalZTime.lean` — `binaryInduction`, two `syntax`
  declarations (`luntil induction <fact>`, `lsince induction <fact>`), two `elab_rules` arms.
- `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` — Since-form, past-direction,
  TM⁺ and new-tactic positive tests plus four `#guard_msgs` fixtures.
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` — six TM⁺ examples for the
  Until/Since family tactics.
- `scripts/proof-mode-error-coverage-manifest.txt` — one new row.
- `docs/user-guide/proof-mode/temporal-ztime.md`, `FormalSystem/Automation/ProofMode/README.md`,
  `FormalSystem/Theorems/ProofMode/README.md`, `README.md`, `typst/generated/status.typ`.

### The rule

```
⊢[ZTime] (X(e ∨ (g ∧ C)) → C) → (G(X(e ∨ (g ∧ C)) → C) → ((g U e) → C))
```

`forwardInvariantRule` is its instance at `g := ⊤, e := ¬A, C := ¬A`, discharged as the named
declaration `forwardInvariantOfInduction` whose statement is `forwardInvariantRule`'s verbatim.

## Decisions

- **No linearity case split.** This answers the dispatch's binding question. `Axiom.linear_until`
  is not among the derivation's premises, no `TemporalLinearity.lean` import was added, and the
  dependency edge on `proof_mode_linearity_case_tactic` is therefore sequencing only.
- **The invariant carries four conjuncts**, `¬C ∧ ((g U e) ∧ (P ∧ G P))` with `P` the one-step
  premise, precisely so `X P` comes from `G P` by `nextOfAllFuture` against the expansion's own
  next-witness and `X(G P)` from `nextKeep`. The two-conjunct form is the dead end.
- **The derivation reuses `forwardInvariantRule`** rather than duplicating the UZ/enrichment
  skeleton: `forwardInvariantRule` → `untilInductionRule` → `forwardInvariantOfInduction` →
  `forwardInvariant` → `linvariant`, each declaration using only earlier ones. Recorded in the
  module docstring so a reader is told the generalization derives the special case's statement
  without replacing its proof.
- **`linvariant`'s elaborator is untouched**; only the rule beneath it is re-pointed, so every
  pre-existing acceptance test passes unchanged.
- **New schemata sited under `FormalSystem/Theorems/ProofMode/`**, beside `forwardInvariantRule`,
  which keeps the registry gate green (`assert_registry_complete` excludes that namespace) and
  owes no `BimodalLib/` row.
- **No benefit is claimed on script brevity**, per the adequacy report's ruling. The benefit is
  coverage: a statement class the mode could not reach at all before.

## Plan Deviations

- **Phase 1** altered: `nextDual` is sited at the END of the `FrameClassRules` section, not
  "beside `prevNext`". `prevNext` is declared outside that section and `nextDual`'s body consumes
  `nextOfAllFuture`, declared inside it, so adjacency to `prevNext` and the stated section are
  mutually exclusive. The section is honored; the doc comment records why.
- **Phase 2** altered: `guardedUntil` routes `G p → G(g → p)` through `TemporalDerived.gWeaken`,
  the library's own named wrapper for exactly the `gDistribution` route the plan names, rather
  than re-assembling it.
- **Phase 3** altered: `inductionFailureEvent` refutes `e ∧ (p S p)`, not `p ∧ (p S p)` as the
  plan wrote. `enrichedEvent` produces `untl p (e ∧ (p S p))`, so `eventMono` needs a refutation
  of that event; the plan's form would not type-check. Same shape as the existing
  `invariantFailureEvent`.
- **Phase 4** altered twice: the Since mirror's `simpa only` set as the plan specified it (copied
  from `pastInvariantRule`) could not reduce `(e ∨ (g ∧ C)).reflectTime`, because `Formula.or`
  and `Formula.and` are `sig%`-built `def`s that `Formula.reflectTime`'s constructor-matching
  equation lemmas cannot see through. Resolved by the plan's own decision-7 escape: two private
  `rfl` lemmas sited beside their user. And `forwardInvariant`/`pastInvariant` were MOVED below
  the recovery declarations (Lean requires declaration before use); signatures, premise order and
  bodies are otherwise untouched. `stepContra` reuses the module's existing `nextClash`, which IS
  the composition A.2 step 4 names.
- Phases 5-8: no deviations.

## Verification

- Build: **Success** — full-project `bash .claude/scripts/lake-build-guard.sh build --timeout
  1800 -- build` exit 0, "Build completed successfully (3031 jobs)", zero `error:` lines, zero
  `sorry` occurrences. Tier 3 also checked: the `.olean` is newer than the source for all five
  touched modules.
- Sorry count: **0** (`lean-sorry-census.sh` over the resolved source roots; `C3` independently
  reports the structural sorry inventory as ZERO across `FormalSystem/`, `BimodalTools/` and
  `BimodalLib/`).
- Vacuous count: **0**.
- Axiom count: **unchanged**. No `axiom` declaration added; `lean_verify` on `nextDual` and on
  `untilInductionRule` reports only the ambient `propext` / `Classical.choice` / `Quot.sound`
  profile and no `sorryAx`.
- Tests: **Passed** — `BimodalTest.Automation.ProofMode.TemporalZTimeTest`,
  `…TemporalTest` and the `BimodalTest.Automation.ProofModeTest` aggregator all build exit 0,
  with every `#guard_msgs` expectation satisfied.
- `scripts/check-proof-mode-error-coverage.sh`: exit 0, `PASS (174 site(s): 118 COVERED, 55
  UNREACHABLE, 1 DYNAMIC)`, `uncovered 0` — 173 at baseline plus the one row added.
- `scripts/typst-sync-check.sh --counts-only`: exit 0, `MISMATCH_COUNT=0`.
- `scripts/check-module-invariants.sh`, read per check (script exit 1, as at baseline): `INV`
  PASS, `C3` PASS, `C16`'s FormalSystem-closure `env_linter` batch PASS, `C26` PASS, `C33` PASS;
  `C5` baseline-unchanged at the identical 4 unresolved module paths; `C16`'s
  `c16_roots_baseline.py` arm baseline-unchanged at the identical 1 entry above ceiling. No NEW
  stale generated block — the two out-of-scope regenerated files were md5-checked before and
  after `--emit-inventory` and are byte-identical to how this task found them.
- `.claude/scripts/check-task-references.sh --quiet`: baseline-unchanged at the identical 1
  unexempted occurrence (`BimodalLib/ProofMode/ModalBoolean/Base.lean:82`).
- **Scoped discharge, full set deferred.** Under the dispatch's Batch Gate Deferral directive the
  complete gate set was NOT independently run; `verify-touched.sh --task-dir <this task> <11
  paths>` ran instead, and the full set is deferred to the orchestration close and attributed
  back by `modified_files`. That scoped run selects 21 agent-system shell suites: 84 passed, 4
  failed, 10 skipped. The same 4 fail identically before and after this task's edits, for reasons
  no file here touches — two from the STALE deployed `.claude/` tree the dispatch itself flagged,
  one from 12 zero-length artifacts belonging to other tasks, one producing no output at all.
- Files verified: Yes.

## Carried-Figure Corrections

- The description's claim that PRs #7/#8/#9 are **open** is stale; #8's merge commit `72a375ee`
  is an ancestor of HEAD, re-confirmed here with `git merge-base --is-ancestor`. The "SCOPE IF #8
  HAS MERGED" branch governed, and items (a) and (c) were independently re-confirmed as landed on
  the tree (`untilGuard`/`untilEvent`/`sinceGuard`/`sinceEvent`/`untilIntro`/`sinceIntro` all
  present) while item (b) was re-confirmed absent by a tree-wide grep returning nothing.
- The plan's phase-4 criteria and risk table say `TemporalZTimeTest.lean` carries **four**
  `linvariant` examples. It carried **three** at the starting commit (`:35`, `:98`, `:127`); this
  task adds two, so five now. The criterion's substance — every pre-existing example passing
  unchanged — is met.
- The plan's `linduction past` baseline of "0 tests (1 raw grep hit, a prose comment)"
  re-measured identically, as did every other item-(d) baseline.

## Impacts

- `luntil induction` / `lsince induction` are available in both languages; `linduction
  future|past` keeps its separate meaning (backward induction Z1) and its pinned negative test.
- `nextDual` is independently useful and the library previously lacked any one-step duality.
- TM and TM⁺ `linvariant` both run through the induction rule at the rule layer, with no change
  to the tactic, its goal order, or any existing acceptance test.

## Follow-ups

- The scoped verification selected 21 agent-system shell suites, 4 of which fail for pre-existing
  reasons; two of those four are symptoms of the STALE deployed `.claude/` tree (core, lean,
  literature extensions) the dispatch flagged, whose remedy is a `deploy-headless.sh` run outside
  this task's scope.
- The `C5` and `C16`-roots findings and the one task-reference occurrence are all pre-existing and
  outside this task's file scope; clearing them was an explicit non-goal.

## References

- specs/950_proof_mode_until_since_intro_unfold_induction/plans/01_until-since-induction-rule.md
- specs/950_proof_mode_until_since_intro_unfold_induction/reports/01_until-since-induction-rule.md
  (Appendices A.1, A.2 and A.3 — A.3's assembly, the plan's one unverified step, closed as routed)
- specs/950_proof_mode_until_since_intro_unfold_induction/challenge/manifest.json
- docs/development/proof-mode-adequacy-perpetuity.md (read; no adjustment owed to this record)
