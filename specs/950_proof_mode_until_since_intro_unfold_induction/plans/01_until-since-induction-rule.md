# Implementation Plan: Task #950

- **Task**: 950 - Proof mode: Until/Since introduction, unfolding and induction
- **Status**: [IMPLEMENTING]
- **Effort**: 11 hours
- **Dependencies**: 949 `proof_mode_linearity_case_tactic` (completed) and 987 (completed). Both
  are sequencing-only for this record; neither blocks. See `## Decisions` for the linearity edge.
- **Research Inputs**: specs/950_proof_mode_until_since_intro_unfold_induction/reports/01_until-since-induction-rule.md
- **Artifacts**: plans/01_until-since-induction-rule.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true

## Overview

PR #8 has merged, so the record's "SCOPE IF #8 HAS MERGED" branch governs and two of its four
remaining items — the general Until/Since introduction form and the refiling into family modules —
are already landed. What this plan builds is the one genuinely new derivation the milestone still
owes: an Until/Since induction rule at `FrameClass.ZTime` of which `forwardInvariantRule` is an
instance, in both time directions and both languages, with pure rules, a `luntil induction` /
`lsince induction` tactic surface, `linvariant` re-expressed through it at the rule layer, and the
test gaps the contribution left open. The rule's statement is fixed verbatim in
`## Lean Challenge Statements` below before any proof work starts. Done when all eleven named
declarations exist sorry-free, `forwardInvariant`/`pastInvariant` route through
`forwardInvariantOfInduction`/`pastInvariantOfInduction`, every new `throwError` path carries a
`#guard_msgs` fixture and a manifest row, and the existing acceptance tests pass unchanged.

### Research Integration

Six findings from `reports/01_until-since-induction-rule.md` drive this plan's shape, each
re-derived at plan time where it is load-bearing (see `## Premise Re-Validation`):

- **Siting**: the new closed schemata go in `FormalSystem/Theorems/ProofMode/TemporalZTime.lean`
  and `PlusTemporalZTime.lean`, not in `DiscreteUnfolding.lean`. This keeps every edit inside the
  declared file scope and owes no `BimodalLib/` registry row, because
  `BimodalLib/Registry/Complete.lean`'s `assert_registry_complete` defaults its exclusion to
  `FormalSystem.Theorems.ProofMode` (re-read at plan time, `Complete.lean:107`), and the twelve
  closed schemata already sitting there carry no rows.
- **The statement is adopted unchanged** from `records/proof-mode.md` M4's proposal, and it
  elaborates: see `## Lean Challenge Statements`, run verbatim at plan time.
- **One missing primitive**: `nextDual : ⊢[fc] ¬Xφ → X¬φ` given `FrameClass.ZTime ≤ fc`. The
  research compiled a complete, zero-sorry derivation (its Appendix A.1); phase 1 lands it as
  written.
- **The instance clause is discharged by a named declaration**, `forwardInvariantOfInduction`,
  not by prose. The research compiled that five-lemma chain with `untilInductionRule` assumed.
- **The rule's own assembly (research Appendix A.3) is a stated route, not a verified result.**
  Its fragments compiled; the top-level assembly was not attempted. Phases 1-3 execute that route
  in three steps, smallest and most de-risking first.
- **No linearity case split.** See `## Decisions`.

### Prior Plan Reference

No prior plan. This is the first plan round for this record.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no `roadmap_flag` is set, so no roadmap
consultation was performed and no roadmap phases are added. The record's own filing is MILESTONE
M4 (part 2 of 2), STREAM "linear time"; this plan keeps the record's lane order — rule theory
(phases 1-5), then elaborator (phase 6), then tests and documentation (phases 7-8).

## Premise Re-Validation

The dispatch extracted the whole ARCHITECTURE/DESCRIPTION paragraph as one trigger-class line.
Each checkable claim inside it, checked at plan time against live state. Confirmations are stated
explicitly, not left silent.

| Claim in the description | Result at plan time |
|---|---|
| PRs #7/#8/#9 are **open** against this area | **Stale.** The research re-derived #8 as merged (`72a375ee`) and an ancestor of `HEAD`; #7/#10/#11 likewise merged, #9 closed. Carried from the research report, not re-run here — the dispatch's own "SCOPE IF #8 HAS MERGED" branch is what this plan executes, and every item it names as landed is independently confirmed on the tree below |
| Remaining item (a), the general introduction form from `untl χ ψ` and `G(χ → φ)` | **Already landed.** `untilGuard`, `untilEvent`, `sinceGuard`, `sinceEvent` exist in both languages (`Theorems/ProofMode/Temporal.lean:66,72,78,84`; `PlusTemporal.lean:89,98,107,116`), as do `untilIntro`/`sinceIntro` (`Temporal.lean:114,119`; `PlusTemporal.lean:149,157`). Non-goal below |
| Remaining item (b), the generalizing induction rule | **Absent, confirmed.** A tree-wide grep for `untilInductionRule`, `sinceInductionRule`, `nextDual` and `forwardInvariantOfInduction` over `FormalSystem/`, `Tests/` and `docs/` returns nothing. This is the plan's work |
| Remaining item (c), refiling the contributed rules into family modules | **Already landed** by `proof_mode_split_shared_test_and_guide_files`. Non-goal below |
| Remaining item (d), tests for every Since form, TM⁺ and the past direction | **Confirmed as a gap**, re-counted below in `## Recorded Baselines` |
| The induction rule's formula decides whether the linearity edge is real; the plan MUST say whether it uses a linearity case split | **Answered: it does not.** See `## Decisions` |
| "settles open decision 1 of `records/proof-mode.md`" | **Stale cross-reference.** `records/proof-mode.md` has no `## Open decisions` section; its `## Decisions` item 1 is about what "default" means for M12 (`records/proof-mode.md:772`), and `records/proof-mode-architecture.md`'s `## Open decisions` reads "None" (`:337`). The substantive obligation stands and is answered; no decision record needs reversing |
| M4's proposed statement is `⊢[ZTime] (X(e ∨ (g ∧ C)) → C) → G(X(e ∨ (g ∧ C)) → C) → (g U e → C)` | **Confirmed verbatim** at `records/proof-mode.md:259-263`, together with its `g := ⊤, e := ¬A, C := ¬A` recovery note |
| `forwardInvariantRule` is `A → (A → X A) → G(A → X A) → G A` | **Confirmed** (`Theorems/ProofMode/TemporalZTime.lean:154-156`) |
| `unfoldForward`/`unfoldBackward`/`unfoldBackwardSince` are at the fixed class with no `…At` variant, so pure rules must `.lift` along a `ZTime ≤ fc` certificate surfaced as a goal | **Confirmed and already in place.** `untilContract`/`sinceContract` (Base-valid) and `untilExpandCases`/`sinceExpandCases` (ZTime-gated via `integerTimeGate`) are live at `TemporalZTime.lean:254-282`; the certificate is surfaced exactly as `lstep` does. Item (2) of the original description is therefore closed, which is why this plan adds no unfolding rule |
| Acceptance tests at `Tests/BimodalTest/Automation/ProofModeTest.lean`; guide at `docs/user-guide/derivation-proof-mode.md` | **Superseded by the FILE LAYOUT block.** The family files are `Tests/BimodalTest/Automation/ProofMode/{TemporalTest,TemporalZTimeTest}.lean` and `docs/user-guide/proof-mode/temporal-ztime.md`, all three of which exist. The index already links that page (`derivation-proof-mode.md:46`), so neither aggregator is touched |
| "Read `docs/development/proof-mode-adequacy-perpetuity.md` first and follow any adjustment it recommends for this task" | **Read. No adjustment is owed to this record.** Its verdict is RE-PLAN and it names exactly five downstream records to revise (`:414-435`); this one is not among them. Its one general ruling that touches this plan is applied: no benefit is claimed on script brevity — see `## Decisions` |
| "a task that adds `register_theorem` or `reprove` rows owes a `library-index.sh` run in the same phase" (same source, `:437`) | **Does not fire.** The siting decision adds no registry row, so `BimodalLib/INDEX.md` is untouched and no `library-index.sh` run is owed |

## Recorded Baselines

Measured at plan time against the task's starting commit **a9e548af2**, with the working tree as
it stood at that measurement. Phases below cite these by name; an implementer compares against
these numbers rather than discovering one mid-phase.

| Gate | Command | Baseline at a9e548af2 | Criterion shape this forces |
|---|---|---|---|
| Scoped Lean build | `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` | **exit 0**, "Build completed successfully (730 jobs)" | absolute ("exits 0") |
| Count freshness (pre-commit BLOCKING) | `bash scripts/typst-sync-check.sh --counts-only` | **exit 0**, `MISMATCH_COUNT=0` | absolute ("exits 0") |
| Proof-mode diagnostic coverage | `bash scripts/check-proof-mode-error-coverage.sh` | **exit 0**, 173 sites: 118 COVERED, 54 UNREACHABLE, 1 DYNAMIC, **uncovered 0** | absolute ("exits 0, uncovered 0") |
| Module invariants (multi-check aggregator) | `bash scripts/check-module-invariants.sh` | **exit 1 — 2 CHECK GROUPS FAILED**: `C5` (4 unresolved module paths in non-specs markdown: `BimodalLib/INDEX.md:299,305,310`, `docs/development/proof-mode-adequacy-perpetuity.md:284`) and `C16` (`c16_roots_baseline.py`: 1 entry above ceiling — `BimodalLib.Diagnostics.Emit docBlame 8`, no baseline entry). **`INV` PASSES**, and `C16`'s own `env_linter` batch over the FormalSystem closure PASSES with no un-nolisted finding | **per-check**, never by exit code (see phase 8) |
| Task-reference lint (agent-system gate 4) | `bash .claude/scripts/check-task-references.sh --quiet` | **exit 1 — 1 unexempted occurrence**: `BimodalLib/ProofMode/ModalBoolean/Base.lean:82` | **baseline-relative** ("unchanged at 1") |

Three further plan-time measurements that shape the criteria rather than supplying a baseline
number:

- **`INV`'s green state depends on two uncommitted files this task does not own.**
  `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md` carry uncommitted generated-block
  regenerations (confirmed by `git diff`: four line-count numerals, nothing else), left unstaged by
  an earlier writer. `INV` passes against the working tree because of them. Phase 8 therefore
  stages ONLY this task's own three regenerated files and leaves those two as it found them.
- **The pre-commit hook is live.** `core.hooksPath` resolves to `.githooks`, and
  `.githooks/pre-commit` refuses any commit whose staged set touches a `.lean` path while
  `typst/generated/status.typ` has drifted from a live regeneration
  (`typst-sync-check.sh --counts-only`, Check 2). Its own remedy is
  `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`.
  Every `.lean`-touching phase below therefore carries that regeneration as in-phase work, and
  declares `typst/generated/status.typ` in its own `Files to modify`.
- **Suite selection, run once over the whole touched set.** `suite_selection_select` returns
  `__FULL_SWEEP__` for every Lean source, every test file, the guide page and the error-coverage
  manifest; `README.md` and the two ProofMode `README.md` paths each map to the same 21
  agent-system shell suites (a readme-glob match, none of which exercises this repository's
  content); and `typst/generated/status.typ` maps to `test-plan-file-scope-harvest.sh` and
  `test-validate-artifact.sh`. The output over the union is therefore MIXED, so a sentinel-only
  claim would be dishonest. Every substantive check in this plan is nonetheless a
  repository-specific one that neither agent-system narrowing invocation can express — this is
  plan-format.md's unmappable-criterion route, not a waiver — so each phase's criteria name the
  repository-specific check directly, and the final phase names
  `bash .claude/scripts/verify-touched.sh` over its own paths plus the deferral to the
  orchestration close.

## Goals & Non-Goals

**Goals**:

- `nextDual` -- the one-step duality `¬Xφ → X¬φ` at integer time, the one primitive the library
  lacks.
- `untilInductionRule` -- the generalizing Until induction rule at `FrameClass.ZTime`, in TM and
  TM⁺.
- `untilInduction` -- its contextual wrapper, in TM and TM⁺.
- `sinceInductionRule` -- the Since mirror by time reflection, in TM and TM⁺.
- `sinceInduction` -- its contextual wrapper, in TM and TM⁺.
- `forwardInvariantOfInduction` -- `forwardInvariantRule`'s statement verbatim, derived from the
  induction rule, discharging the done-when's instance clause as a named declaration.
- `pastInvariantOfInduction` -- the past mirror of that recovery.

**Non-Goals**:

- Item (a), the general Until/Since introduction form, and item (c), the refiling. Both landed
  before this round; see `## Premise Re-Validation`.
- A new unfolding rule. Item (2) of the original description is closed by the live
  `untilContract`/`sinceContract` and `untilExpandCases`/`sinceExpandCases`, with the `ZTime`
  certificate already surfaced as a goal.
- Re-proving `forwardInvariantRule`. It keeps its direct UZ-based proof and the induction rule's
  own derivation reuses it; see `## Decisions` for why that is not a cycle.
- Touching `linvariant`'s elaborator, its goal order, or any existing acceptance test. Only the
  rule beneath it is re-pointed.
- Renaming `linduction future|past`. It stays bound to backward induction Z1 and keeps its pinned
  `#guard_msgs` negative test; the new surface is `luntil induction` / `lsince induction`.
- `lunfold`/`lfold` naming for this family. `expand`/`contract` is settled by M4 and the
  architecture record; `lunfold`/`lfold` belong to the views tier alone.
- A new family test file, a new guide page, and therefore any edit to
  `Tests/BimodalTest/Automation/ProofModeTest.lean` or
  `docs/user-guide/derivation-proof-mode.md`. The Temporal-at-ZTime family's test file and guide
  page both exist and are already wired in.
- Any `BimodalLib/` registry row or `BimodalLib/INDEX.md` edit, and any edit to
  `FormalSystem/Theorems/DiscreteUnfolding.lean`.
- Clearing either pre-existing `check-module-invariants.sh` failure (`C5`, `C16`) or the one
  pre-existing task-reference occurrence. All three are outside this task's file scope.
- Any claim that the mode's scripts get shorter. The adequacy report's measurement forbids a
  brevity benefit; this record's benefit is coverage — a statement class the mode cannot reach at
  all today.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| The rule's own derivation (research Appendix A.3) does not close as routed — the one piece the research did not compile | H | M | Phases 1-3 execute the route in three steps, with the two primitives (`nextDual`, `p → Xp`) landing first and independently in phase 1. A failure at any step is a `[BLOCKED]` phase reporting the goal state reached, never a `sorry` and never a new axiom. The invariant carries four conjuncts (`¬C ∧ ((g U e) ∧ (P ∧ GP))`) precisely so that `XP` comes from `GP` by `nextOfAllFuture` and `X(GP)` from `nextKeep`; dropping to two conjuncts is the known dead end |
| The pre-commit count gate blocks a phase's commit | M | H | Every `.lean`-touching phase runs `bash scripts/typst-sync-check.sh --fix` and stages `typst/generated/status.typ` as declared in-phase work. If the regenerated diff moves fields this phase's own edits cannot explain, record that attribution in the phase notes; `--no-verify` is the hook's own documented route for a concurrent writer's uncommitted `.lean` edits and is the last resort, not the first |
| `check-module-invariants.sh --emit-inventory` also rewrites the two pre-existing uncommitted blocks in `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md`, which are out of scope | M | H | Phase 8 stages ONLY `README.md` and the two ProofMode `README.md` files from that run and leaves the other two files exactly as it found them; the `INV` criterion is per-check and baseline-relative (no NEW stale file beyond the state recorded above) |
| A new public `def` without a doc comment is a NEW `docBlame` finding, turning `C16`'s currently-green `env_linter` batch over the FormalSystem closure red | M | M | Every one of the eleven named declarations is authored with a `/--  -/` doc comment in the same edit, matching the surrounding modules where every public `def` already carries one. Private helpers are exempt (`implicationPair`, `conjunctionClash`, `nextClash` carry none) |
| New `throwError` sites inserted into an EXISTING declaration would shift every later manifest ordinal for that declaration, breaking rows this task did not author | M | L | Phase 6 confines every new `throwError` to the NEW `binaryInduction` declaration, so existing `(file, declaration, ordinal)` keys are untouched. Phase 7 verifies by diffing the pre-existing rows |
| Re-pointing `forwardInvariant`/`pastInvariant` regresses an existing `linvariant` acceptance test | M | L | The re-route changes the rule, not the elaborator or its goal order, and `forwardInvariantOfInduction`'s statement is `forwardInvariantRule`'s verbatim. `TemporalZTimeTest.lean`'s four `linvariant` examples are the regression check; phase 5's criteria build that file before and after |
| `lean-challenge-snapshot.sh --check` reports ambiguous resolution for the four duplicated names | L | H | Expected and declared: `untilInductionRule`, `untilInduction`, `sinceInductionRule` and `sinceInduction` are each declared once per system namespace, which is the repository's own TM/TM⁺ convention (`forwardInvariantRule` is declared the same way). The check is ADVISORY ONLY per `rules/plan-compliance.md`; an ambiguity finding on these four names is not drift and is not grounds to fail a phase |
| The `longFile` 1500-line ceiling is crossed as `TemporalZTime.lean` grows | L | L | Measured at plan time: `TemporalZTime.lean` 309 lines, `PlusTemporalZTime.lean` 249, `Automation/ProofMode/TemporalZTime.lean` 215. Even a 400-line addition to the largest of them stays far below 1500, so no `set_option linter.style.longFile` baseline is introduced and the incremental-bump trap does not arise |
| A new upward import trips `check-metalogic-cycles.sh` Assertion B, which asserts set EQUALITY and so fails on surplus | L | M | No new import is planned: the research's A.1 and A.2 both compiled against the existing import closure of `FormalSystem.Theorems.ProofMode.TemporalZTime` alone. Phase 1 confirms this by adding no `import` line; if the assembly turns out to need one, that phase adds the allowlist entry in the same phase and declares `scripts/check-metalogic-cycles.sh` then, rather than deferring it |
| `unusedArguments` on a pinned-but-unread `hFrame` hypothesis | L | L | Every `hFrame` in the Challenge block is load-bearing in its own body (`prior_UZ`/`untilExpandRule`/`succIndicatorAt` for `nextDual`; `.lift` for each wrapper and each reflected mirror). If a finding appears anyway, the narrow remedy is a hand-inserted row in `scripts/nolints.json` next to an existing exemption of the same shape — never `lake exe runLinter --update`, which rewrites the whole ledger, and never a `set_option`, which the batch pass does not read |

## Decisions

1. **The induction rule uses no linearity case split.** This is the answer the dispatch requires
   before the rule is proved. Every premise of the derivation route is named in the research
   report's Recommendations and in phases 1-3 below: `Axiom.prior_UZ`, `Axiom.enrichment_until`,
   `DiscreteUnfolding.untilExpandRule`, `unfoldBackwardSince`, `succIndicatorAt`, `nextConj`,
   `ProofMode.prevNext`, `nextOfAllFuture`, `nextKeep`, `untilGuard`,
   `TemporalDerived.gDistribution`, `DerivationTree.temporal_necessitation`,
   `Propositional.em`/`doubleNegation`/`lceImp`/`rceImp`, `LinearityDerived.orElimThm`,
   `DerivedAxioms.eventMonoThm`/`guardMonoThm`, `ConnectDerived.untlBotFalseThm` and
   `forwardInvariantRule`. `Axiom.linear_until` is not among them, no
   `FormalSystem/Theorems/TemporalLinearity.lean` import is added, and `llinearity cases` is a
   tactic the pure rule could not import at layer 2 in any case. The dependency edge on
   `proof_mode_linearity_case_tactic` is therefore sequencing only for all three parts of M4, as
   `records/proof-mode.md:244-252` already states independently of the formula.
2. **The new closed schemata are sited under `FormalSystem/Theorems/ProofMode/`, beside
   `forwardInvariantRule`, rather than in `DiscreteUnfolding.lean`.** The architecture record's
   "a closed theorem schema is not proof-mode content" rule is read against its own precedent:
   twelve closed schemata already sit there, `forwardInvariantRule` among them, and the new rule
   generalizes exactly that one. The siting keeps the registry gate green (the exclusion is live
   at `BimodalLib/Registry/Complete.lean:107`), keeps every edit inside the declared file scope,
   and avoids a second out-of-scope file. A reviewer who wants the architectural siting instead
   should request a file-scope extension explicitly; it is not a silent edit.
3. **The induction rule's derivation reuses `forwardInvariantRule`, and this is not a cycle.**
   The chain is `forwardInvariantRule` (direct, UZ-based) → `untilInductionRule` →
   `forwardInvariantOfInduction` → `forwardInvariant` → `linvariant`: each declaration uses only
   earlier ones. The alternative — duplicating the UZ/enrichment skeleton for the invariant `p` —
   reads more cleanly and costs roughly a hundred more lines. The reuse is taken, and
   `TemporalZTime.lean`'s module docstring says so, so a reader is told that the generalization
   derives the special case's *statement* without replacing its *proof*.
4. **`linvariant`'s elaborator is left untouched; only the rule beneath it is re-pointed.**
   `forwardInvariant` and `pastInvariant` are re-pointed at `forwardInvariantOfInduction` and
   `pastInvariantOfInduction`; the TM⁺ `forwardInvariantRule`/`pastInvariantRule` transfer the
   recovered TM statements instead of the direct ones. Signatures are unchanged throughout, so the
   done-when's "`linvariant` is expressed through that induction rule" is met literally with zero
   churn in the existing acceptance tests.
5. **The tactic surface is `luntil induction <fact>` / `lsince induction <fact>`.**
   `linduction future|past` is already bound to backward induction Z1 and must keep that meaning.
   The `luntil`/`lsince` family already parses keyword heads (`intro`, `contract`, `expand`), so
   this adds no new top-level tactic name and no new direction ident. The parse was verified at
   plan time: `syntax "luntil" ppSpace &"induction" ppSpace colGt term : tactic` elaborates and
   matches, so `induction` being a Lean tactic keyword elsewhere is not an obstruction.
6. **No benefit is claimed on script brevity.** `docs/development/proof-mode-adequacy-perpetuity.md`'s
   verdict is RE-PLAN and its measurement is that the rule set is not the binding constraint on
   script length — composition is. That report names five downstream records to revise and this is
   not one of them, so no revision is owed here; its general ruling is honored by stating the
   benefit as coverage of a statement class the mode cannot reach at all today.
7. **The Since mirror is derived by time reflection, not by a second proof**, following
   `pastInvariantRule`'s own body: `DerivationTree.time_reflection` on `untilInductionRule` at
   `.reflectTime`, with a `reflect_time_*_eq` lemma recorded once in `DiscreteUnfolding.lean`'s
   style only if the `simpa only [Formula.reflect_time_*]` does not land the statement directly.
   Should such a lemma be needed, it is sited in `TemporalZTime.lean` beside its user rather than
   in `DiscreteUnfolding.lean`, for the reason decision 2 gives.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |
| 7 | 7 | 6 |
| 8 | 8 | 7 |

Phases within the same wave can execute in parallel. This plan is fully sequential: phases 1-3
are three steps of one derivation, phase 4 mirrors and recovers from phase 3's rule, phase 5
transfers phase 4's statements, phase 6 dispatches to phase 5's rule pair, and phases 7-8 test and
document what phases 1-6 built.

### Phase 1: `nextDual` and the Invariant's One-Step Guarantee [COMPLETED]

**Goal**: Land the two primitives the rule's assembly needs, independently and first, so that a
failure in the hard part is isolated from a failure in its inputs.

**Tasks**:
- [x] Add `nextDual` to `FormalSystem/Theorems/ProofMode/TemporalZTime.lean`, verbatim from the
  research report's Appendix A.1 (which compiled with zero errors, zero sorries, zero warnings),
  with a doc comment. Site it in the `FrameClassRules` section beside `prevNext`. *(deviation:
  altered -- sited at the END of `FrameClassRules`, not beside `prevNext`. `prevNext` is declared
  at `:113`, OUTSIDE that section, and `nextDual`'s body consumes `nextOfAllFuture`, declared
  inside it at `:288`, so adjacency to `prevNext` and the stated section are mutually exclusive.
  The section is honored; the doc comment records why.)*
- [x] Add the private helper `premContra : ⊢[fc] P.imp (C.neg.imp (Formula.next Ψ).neg)` with
  `Ψ := e.or (g.and C)` and `P := (Formula.next Ψ).imp C` — plain contraposition, already compiled
  by the research probes.
- [x] Add the private closed theorem `invariantStep` establishing `p → Xp` at `FrameClass.ZTime`,
  where `p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))`. Route: `premContra` plus
  `nextDual` give `X¬Ψ`; `DiscreteUnfolding.untilExpandRule g e` splits `g U e`; the `Xe` branch
  dies against `X¬Ψ` by `nextConj` and the already-compiled `eventClash` fragment; the
  `X(g ∧ g U e)` branch gives `X(¬C ∧ g U e)` by the already-compiled `continueCore` fragment;
  `XP` comes from `P.allFuture` by `nextOfAllFuture` against that same next-witness, and
  `X(P.allFuture)` from `nextKeep`; `nextConj` conjoins the four.
- [x] Add no `import` line. *(confirmed: `git diff` shows no added import.)* If the assembly turns out to need one, add the matching
  `scripts/check-metalogic-cycles.sh` allowlist entry in this same phase and record the file in
  the phase notes.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with
  this phase's commit.
- [x] ESCALATION: not triggered -- both closed. If `nextDual` or `invariantStep` does not close, mark this phase `[BLOCKED]` and
  report the goal state reached. Do not write a `sorry`, do not add an axiom, and do not weaken a
  statement pinned in `## Lean Challenge Statements`.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edit is confined to `TemporalZTime.lean` and adds declarations without
changing any existing signature, so the covering check is the single-module build
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime`
plus the commit-blocking count regeneration, run alongside
`bash .claude/scripts/verify-touched.sh` over this phase's own paths (selected suites as recorded
in `## Recorded Baselines`, none of which reaches this repository's Lean content), with the
repository-specific build as the substantive check under plan-format.md's unmappable-criterion
route.

**Scope Hypothesis**: This phase asserts that `nextDual`'s research-compiled derivation lands
verbatim with no import addition, and that `invariantStep`'s four-conjunct route closes. Confirm
at implementation time by the scoped build exiting 0 with zero `sorry` warnings on the module, and
by `git diff` showing no added `import` line. Both figures are carried from
`reports/01_until-since-induction-rule.md` Appendices A.1 and A.3; A.1 is a compiled result there,
A.3 step 2 is a stated route whose fragments compiled, and this phase is where the difference is
settled.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds nextDual, premContra and invariantStep
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated inventory totals block (dir=FormalSystem rows=totals) moves; declared here, reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; declared here, reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime` exits 0 with no `sorry` or `declaration uses sorry` warning.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0` after the `--fix` run (absolute: this gate is green at a9e548af2).
- `lean_verify FormalSystem.Theorems.ProofMode.nextDual` reports no `sorryAx`.

---

### Phase 2: Invariance and Enrichment for the Invariant [COMPLETED]

**Goal**: Carry `invariantStep` through ordinary invariance and Until-guard monotonicity to the
enriched Until fact the refutation consumes.

**Tasks**:
- [ ] Add the private `invariantPersists : ⊢[FrameClass.ZTime] p.imp p.allFuture` by applying
  `forwardInvariantRule p` with its two step premises supplied by phase 1's `invariantStep` and by
  `DerivationTree.temporal_necessitation` of it.
- [x] Add the private `guardedUntil` *(deviation: altered -- the `p.allFuture` to `(g.imp p).allFuture`
  step goes through `TemporalDerived.gWeaken`, the library's own named wrapper for exactly the
  `gDistribution` route the plan names, rather than re-assembling `gDistribution` by hand.)*
  ORIGINAL: Add the private `guardedUntil` deriving `untl p e` from `untl g e` and `invariantPersists`:
  `TemporalDerived.gDistribution` turns `p.allFuture` into `(g.imp p).allFuture`, and `untilGuard`
  consumes it against the Until fact.
- [x] Add the private `enrichedEvent` applying `Axiom.enrichment_until p e p` to obtain
  `untl p (e.and (Formula.snce p p))`, following `forwardInvariantRule`'s own
  `Axiom.enrichment_until` call site at `TemporalZTime.lean:180-182` for the frame argument shape
  (`FrameClass.base_le _`).
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered -- all three closed on the first build.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: Same single module, still additive and still private, so the covering
check is the same single-module build `-- build FormalSystem.Theorems.ProofMode.TemporalZTime`,
run alongside `bash .claude/scripts/verify-touched.sh` over this phase's own paths (selected
suites as recorded in `## Recorded Baselines`, none of which reaches this repository's Lean
content), with the repository-specific build as the substantive check.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds invariantPersists, guardedUntil and enrichedEvent
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime` exits 0 with no `sorry` warning.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 3: `untilInductionRule` and `untilInduction` [COMPLETED]

**Goal**: Close the rule: refute the enriched event, conclude the pinned statement, and expose it
contextually.

**Tasks**:
- [x] Add the private `inductionFailureEvent` *(deviation: altered -- it refutes
  `e.and (Formula.snce p p)`, not `p.and (Formula.snce p p)` as written. The enriched event
  `enrichedEvent` produces is `Formula.untl p (e.and (Formula.snce p p))`, so `eventMono` needs a
  refutation of that event; `p.and ...` would not type-check against it. Same shape as
  `invariantFailureEvent`, whose refuted event is likewise `event ∧ (S enrich enrich)`. Two extra
  private helpers were needed for it: `eventImpBody` and `nextNoEvent`, the latter being A.3's
  `p → X¬e`.)* ORIGINAL: refuting `p.and (Formula.snce p p)`, copying
  `invariantFailureEvent`'s shape at `TemporalZTime.lean:124-146`: `unfoldBackwardSince p p`
  reduces the Since to `Y p` in both branches (the continuation branch drops by `snceEventMono`
  and `lceImp`), and `p → X¬e` (from phase 1's `premContra` and `nextDual`) under the `Y` plus
  `prevNext` gives `¬e` at the witness, contradicting `e` there.
- [x] Derive `untl p ⊥` from `enrichedEvent` by `eventMono` against `inductionFailureEvent`, then
  `ConnectDerived.untlBotFalse` for `⊥`, then `Propositional.doubleNegation` to rearrange into the
  pinned statement.
- [x] Add `untilInductionRule (g e C : Formula)` with its doc comment, signature exactly as pinned
  in `## Lean Challenge Statements`.
- [x] Add `untilInduction` -- the contextual wrapper, `hFrame` then the Until fact then the two
  step premises, `.lift`ing the rule as `forwardInvariant` does at `TemporalZTime.lean:187-190`.
- [x] Extend `TemporalZTime.lean`'s module docstring with decision 3's note: the generalization
  derives `forwardInvariantRule`'s statement without replacing its proof.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered -- the rule closed on the first build with its pinned statement
  unchanged. As phase 1. In particular, do not narrow `untilInductionRule`'s statement to
  something the assembly happens to reach -- a weaker same-named statement is the exact defect
  `rules/plan-compliance.md`'s Statement Fidelity section exists to catch.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: Still one module and still additive -- `untilInduction` is a new public
wrapper, not a changed signature -- so the single-module build
`-- build FormalSystem.Theorems.ProofMode.TemporalZTime` covers the edit, run alongside
`bash .claude/scripts/verify-touched.sh` over this phase's own paths (selected suites as recorded
in `## Recorded Baselines`), with the repository-specific build as the substantive check under the
unmappable-criterion route.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds inductionFailureEvent, untilInductionRule and untilInduction, and extends the module docstring
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime` exits 0 with no `sorry` warning.
- `lean_verify FormalSystem.Theorems.ProofMode.untilInductionRule` reports no `sorryAx` and no new axiom beyond the ambient `propext`/`Classical.choice`/`Quot.sound` profile.
- The declaration's signature matches `## Lean Challenge Statements` character for character modulo whitespace.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 4: Since Mirror and the Invariance Recovery [COMPLETED]

**Goal**: Mirror the rule into the past direction and discharge the done-when's instance clause as
a named declaration, re-pointing `linvariant`'s rule layer at it.

**Tasks**:
- [x] Add `sinceInductionRule (hFrame) (g e C)` *(the `simpa only` did NOT land the pinned
  statement directly, so decision 7's escape fired: two private `rfl` lemmas
  `reflect_time_or_eq` and `reflect_time_and_eq` are sited in `TemporalZTime.lean` beside their
  user. `Formula.or`/`Formula.and` are `sig%`-built `def`s, so `Formula.reflectTime`'s own
  constructor-matching equation lemmas cannot see through them.)* ORIGINAL:
  Add `sinceInductionRule (hFrame) (g e C)` by `DerivationTree.time_reflection` on
  `untilInductionRule` at `.reflectTime`, following `pastInvariantRule`'s body at
  `TemporalZTime.lean:193-197`. If the `simpa only [Formula.reflect_time_*]` does not land the
  pinned statement, add the one missing `reflect_time_*_eq` lemma in this same phase, sited in
  `TemporalZTime.lean` beside its user per decision 7.
- [x] Add `sinceInduction` -- the past contextual wrapper, mirroring `untilInduction`.
- [x] Add the private helpers `bodyCollapse` *(deviation: altered -- A.2 step 4 `stepContra`
  routes through the module's existing `nextClash` (`:99`), which IS the `nextConj` +
  `conjunctionClash` + `untlBotFalse` composition A.2 step 4 names, rather than re-assembling it;
  this is the same reuse instruction the plan gives for `conjunctionClash` itself.)* ORIGINAL:
  Add the private helpers `bodyCollapse`, `nextCollapse`, `stepContra` and `closeStep` from
  the research report's Appendix A.2 steps 2-5, reusing the module's existing
  `conjunctionClash` (`TemporalZTime.lean:94`) for A.2 step 1 rather than adding a second
  declaration of that statement.
- [x] Add `forwardInvariantOfInduction (A)` by A.2 step 6: `closeStep` gives the present premise,
  `gDistribution` against `temporal_necessitation (closeStep A)` gives the `G` premise, the
  induction rule at `g := ⊤, e := ¬A, C := ¬A` gives `(untl ⊤ ¬A) → ¬A`, and
  `Combinators.theoremFlip` with the initialization closes `A.allFuture` -- which is
  `(untl ⊤ ¬A) → ⊥` by `rfl` (confirmed at plan time).
- [x] Add `pastInvariantOfInduction (hFrame) (A)` as its time reflection.
- [x] Re-point `forwardInvariant`'s body *(deviation: altered -- both wrapper declarations were
  MOVED to sit after the recovery declarations. Lean requires declaration before use and they
  previously sat above them; signatures, premise order and bodies are otherwise untouched.)*
  ORIGINAL: Re-point `forwardInvariant`'s body at `forwardInvariantOfInduction` and `pastInvariant`'s at
  `pastInvariantOfInduction`. Change no signature and no premise order.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: Re-pointing `forwardInvariant`/`pastInvariant` changes behavior visible to
other modules through an unchanged signature, which is exactly the `local` row's blind spot, so
the covering check is the changed module plus its enumerated direct dependents:
`-- build FormalSystem.Theorems.ProofMode.PlusTemporalZTime`,
`-- build FormalSystem.Automation.ProofMode.TemporalZTime` and
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest`, the last of which holds the four
existing `linvariant` acceptance examples.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds sinceInductionRule and sinceInduction, the four A.2 helpers, forwardInvariantOfInduction and pastInvariantOfInduction, and re-points the two invariance wrapper bodies
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- All three enumerated builds exit 0 with no `sorry` warning.
- `BimodalTest.Automation.ProofMode.TemporalZTimeTest` builds green, so all four existing `linvariant` examples and both existing `linduction` examples pass unchanged.
- `forwardInvariantOfInduction`'s elaborated signature is `forwardInvariantRule`'s, verbatim.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 5: TM⁺ Transfers [COMPLETED]

**Goal**: Obtain all four TM⁺ copies by transfer, and route TM⁺ invariance through the recovered
TM statements.

**Tasks**:
- [x] Add TM⁺ `untilInductionRule (g e C)` by
  `.ofTMSubst (TemporalSchema.assign4 g e C g)` over `TemporalSchema.atom 0/1/2`, following
  `untilExpandRule`'s transfer at `PlusTemporalZTime.lean:172-177`.
- [x] Add TM⁺ `sinceInductionRule (hFrame) (g e C)` the same way.
- [x] Add TM⁺ `untilInduction` and `sinceInduction` -- contextual wrappers by
  `ctxMp … (thmIn (rule.lift hFrame))`, mirroring the TM signatures position for position, as
  `judgment.language.ruleName` requires of a dispatched pair.
- [x] Re-point TM⁺ `forwardInvariantRule`'s body at
  `FormalSystem.Theorems.ProofMode.forwardInvariantOfInduction (atom 0)` and
  `pastInvariantRule`'s at `pastInvariantOfInduction`. Change no signature.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered -- all four transfers and both re-points closed on the first build.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: interface

**Tier Justification**: The TM⁺ invariance re-point is the same unchanged-signature behavior
change as phase 4's, so the covering check is `-- build FormalSystem.Theorems.ProofMode.PlusTemporalZTime`
plus its enumerated dependents `-- build FormalSystem.Automation.ProofMode.TemporalZTime` and
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest`.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` - four new transferred rules and two re-pointed bodies
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- All three enumerated builds exit 0 with no `sorry` warning.
- Each TM⁺ signature mirrors its TM counterpart's premise order position for position.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 6: The `luntil induction` / `lsince induction` Elaborator [COMPLETED]

**Goal**: Expose the rule pair as a tactic, with every new diagnostic path recorded in the
coverage manifest.

**Tasks**:
- [x] Add a private `binaryInduction (past : Bool) (term : Syntax) : TacticM Unit` to
  `FormalSystem/Automation/ProofMode/TemporalZTime.lean`, modelled on `binaryExpand`
  (`:76-95`): elaborate and adapt the supplied fact, read its guard and event with `binaryArgs`,
  take the goal's own formula as `C`, obtain the certificate with `integerTimeGate`, build the two
  step-premise metavariables over `Formula.next (e.or (g.and C))` (or the `prev` mirror), and
  dispatch through `judgment.language.ruleName` to
  `FormalSystem.Theorems.ProofMode.untilInduction` / `…sinceInduction` and their TM⁺ twins.
- [x] Confine every new `throwError` to this new declaration, so no existing
  `(file, declaration, ordinal)` manifest key shifts.
- [x] Add the two `syntax` declarations (`luntil` `&"induction"` `colGt term`, and the `lsince`
  mirror), each with a doc comment, and the two `elab_rules` arms.
- [x] Add one row per new `throwError` site to `scripts/proof-mode-error-coverage-manifest.txt`,
  in the file's own `File | declaration | ordinal | DISPOSITION | anchor | template` format, in
  the `# --- TemporalZTime.lean ---` section. A reachable site is `COVERED` with its anchor naming
  the phase-7 fixture; an unreachable arm is `UNREACHABLE` with the in-source comment stating why.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: interface

**Tier Justification**: The edit adds a new tactic surface to a shared elaborator module without
changing any existing elaborator arm, so the covering check is
`-- build FormalSystem.Automation.ProofMode` plus its enumerated dependents
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest` and
`-- build BimodalTest.Automation.ProofMode.TemporalTest`, together with
`bash scripts/check-proof-mode-error-coverage.sh`, the repository-specific gate that reads the
manifest rows this phase writes.

**Scope Hypothesis**: This phase asserts that every new `throwError` lands in the new
`binaryInduction` declaration and that no pre-existing manifest row's ordinal changes. Confirm at
implementation time by `git diff scripts/proof-mode-error-coverage-manifest.txt` showing only
added lines -- no modified ordinal on any pre-existing row -- and by
`check-proof-mode-error-coverage.sh` reporting `uncovered 0` with a site total of 173 plus exactly
the number of rows added.

**CONFIRMED at implementation time.** `git diff --stat` on the manifest: `7 insertions(+)`, zero
deletions, so no pre-existing row's ordinal moved. `check-proof-mode-error-coverage.sh`: `PASS
(174 site(s): 118 COVERED, 55 UNREACHABLE, 1 DYNAMIC)`, `uncovered 0` -- 173 + exactly the one
row added. Exactly ONE new `throwError` was introduced, in `binaryInduction`, and it is
`UNREACHABLE` by the same defensive-invariant argument the pre-existing `induction | 2` row
records: `C` is the goal's own formula and both premise metavariables are typed from it. The two
reachable rejections on this path (`binaryArgs`, `integerTimeGate`) belong to pre-existing
declarations with pre-existing rows and unchanged message templates; phase 7 pins their
predicted-earlier messages as positive evidence that they fire first.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/TemporalZTime.lean` - adds binaryInduction, two syntax declarations and two elab_rules arms
- `scripts/proof-mode-error-coverage-manifest.txt` - one row per new diagnostic site
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` exits 0.
- Both enumerated test modules still build green.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered 0` (absolute: this gate is green at a9e548af2). A `COVERED` row whose fixture does not land until phase 7 is recorded here and its fixture added there; if the gate cannot be green at this phase's close, record the owed rows in the phase notes and re-run it as part of phase 7's criteria rather than leaving the claim unstated.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 7: Acceptance Tests, Positive and Negative [COMPLETED]

**Goal**: Close item (d)'s test gaps and pin every new diagnostic message.

**Tasks**:
- [x] Add positive `lsince contract` and `lsince expand` examples to
  `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` (both tactic forms currently
  have zero tests).
- [x] Add a positive `linduction past` example there (the direction's only current occurrence is a
  prose comment at `:146`, not a test).
- [x] Add a TM⁺ block to `TemporalZTimeTest.lean`, which today carries none: at minimum one TM⁺
  example each for `linvariant future`, `luntil expand` and the new `luntil induction`.
- [x] Add one TM⁺ example per Until/Since family tactic to
  `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` (`luntil intro`,
  `luntil guard|event`, `lsince intro`, `lsince guard|event`), extending that file's existing TM⁺
  section rather than opening a second one.
- [x] Add positive examples for `luntil induction` and `lsince induction` in TM and TM⁺,
  exercising the goal `C`, the supplied Until/Since fact and both step obligations.
- [x] Add a `#guard_msgs` fixture for every reachable new `throwError` path, each tagged
  `-- @site: <file>#binaryInduction#<ordinal>` so the manifest row earns Tier-A credit. Where an
  arm is claimed unreachable because an earlier site fires first, pin the PREDICTED EARLIER
  message, so a green build is positive evidence that the named site fires.
- [x] Add a frame-refusal example for each new tactic, mirroring the existing "Integer-time
  expansion refuses a dense frame" example at `TemporalZTimeTest.lean:40-44`.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: interface

**Tier Justification**: The edits are confined to two test modules whose only dependent is the
aggregator, so the covering check is
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest`,
`-- build BimodalTest.Automation.ProofMode.TemporalTest` and
`-- build BimodalTest.Automation.ProofModeTest`, plus
`bash scripts/check-proof-mode-error-coverage.sh` for the fixture-to-site relation.

**Scope Hypothesis**: This phase asserts the gap counts item (d) rests on, re-measured at plan
time over `Tests/BimodalTest/`: `lsince contract` 0, `lsince expand` 0, `linduction past` 0 tests
(1 raw grep hit, a prose comment), `luntil event` 1, `lsince guard` 1, `lsince event` 1, and zero
TM⁺ occurrences anywhere in `TemporalZTimeTest.lean`. These re-derive the research report's
coverage table, with one correction: the report's raw count for `linduction past` reads 0 whereas
the grep returns 1, because the single hit is a comment, not an example. Confirm at implementation
time by re-running the same greps after the additions and checking each count has risen.

**CONFIRMED at implementation time.** Every plan-time baseline re-measured identically before the
additions (`lsince contract` 0, `lsince expand` 0, `linduction past` 1 raw hit, `luntil event` 1,
`lsince guard` 1, `lsince event` 1, TM⁺ occurrences in `TemporalZTimeTest.lean` 0). After the
additions: `lsince contract` 2, `lsince expand` 1, `linduction past` 2, `luntil event` 2,
`lsince guard` 2, `lsince event` 2, `luntil induction` 9, `lsince induction` 8, and TM⁺
occurrences in `TemporalZTimeTest.lean` 11. Every count has risen.

**One carried-figure correction.** Phase 4's criteria and `## Risks & Mitigations` both say
"`TemporalZTimeTest.lean`'s four `linvariant` examples". The file carried THREE at the starting
commit (`:35`, `:98`, `:127`); this phase adds two more (one TM, one TM⁺), so there are five now.
The criterion's substance -- that every pre-existing `linvariant` example passes unchanged -- is
met: the module builds green and no pre-existing example was edited.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` - Since-form, past-direction, TM⁺ and new-tactic positive tests plus the guard_msgs fixtures
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` - TM⁺ examples for the Until/Since family tactics
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8

**Verification**:
- All three enumerated builds exit 0, with every `#guard_msgs` expectation satisfied.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered 0`, and every row phase 6 added resolves to a real site with a matching fixture.
- The re-run gap greps each show a non-zero count for the six forms named above, and a non-zero TM⁺ count in `TemporalZTimeTest.lean`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

## Lean Challenge Statements` below before any proof work starts. Done when all eleven named
declarations exist sorry-free, `forwardInvariant`/`pastInvariant` route through
`forwardInvariantOfInduction`/`pastInvariantOfInduction`, every new `throwError` path carries a
`#guard_msgs` fixture and a manifest row, and the existing acceptance tests pass unchanged.

### Research Integration

Six findings from `reports/01_until-since-induction-rule.md` drive this plan's shape, each
re-derived at plan time where it is load-bearing (see `## Premise Re-Validation`):

- **Siting**: the new closed schemata go in `FormalSystem/Theorems/ProofMode/TemporalZTime.lean`
  and `PlusTemporalZTime.lean`, not in `DiscreteUnfolding.lean`. This keeps every edit inside the
  declared file scope and owes no `BimodalLib/` registry row, because
  `BimodalLib/Registry/Complete.lean`'s `assert_registry_complete` defaults its exclusion to
  `FormalSystem.Theorems.ProofMode` (re-read at plan time, `Complete.lean:107`), and the twelve
  closed schemata already sitting there carry no rows.
- **The statement is adopted unchanged** from `records/proof-mode.md` M4's proposal, and it
  elaborates: see `## Lean Challenge Statements`, run verbatim at plan time.
- **One missing primitive**: `nextDual : ⊢[fc] ¬Xφ → X¬φ` given `FrameClass.ZTime ≤ fc`. The
  research compiled a complete, zero-sorry derivation (its Appendix A.1); phase 1 lands it as
  written.
- **The instance clause is discharged by a named declaration**, `forwardInvariantOfInduction`,
  not by prose. The research compiled that five-lemma chain with `untilInductionRule` assumed.
- **The rule's own assembly (research Appendix A.3) is a stated route, not a verified result.**
  Its fragments compiled; the top-level assembly was not attempted. Phases 1-3 execute that route
  in three steps, smallest and most de-risking first.
- **No linearity case split.** See `## Decisions`.

### Prior Plan Reference

No prior plan. This is the first plan round for this record.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no `roadmap_flag` is set, so no roadmap
consultation was performed and no roadmap phases are added. The record's own filing is MILESTONE
M4 (part 2 of 2), STREAM "linear time"; this plan keeps the record's lane order — rule theory
(phases 1-5), then elaborator (phase 6), then tests and documentation (phases 7-8).

## Premise Re-Validation

The dispatch extracted the whole ARCHITECTURE/DESCRIPTION paragraph as one trigger-class line.
Each checkable claim inside it, checked at plan time against live state. Confirmations are stated
explicitly, not left silent.

| Claim in the description | Result at plan time |
|---|---|
| PRs #7/#8/#9 are **open** against this area | **Stale.** The research re-derived #8 as merged (`72a375ee`) and an ancestor of `HEAD`; #7/#10/#11 likewise merged, #9 closed. Carried from the research report, not re-run here — the dispatch's own "SCOPE IF #8 HAS MERGED" branch is what this plan executes, and every item it names as landed is independently confirmed on the tree below |
| Remaining item (a), the general introduction form from `untl χ ψ` and `G(χ → φ)` | **Already landed.** `untilGuard`, `untilEvent`, `sinceGuard`, `sinceEvent` exist in both languages (`Theorems/ProofMode/Temporal.lean:66,72,78,84`; `PlusTemporal.lean:89,98,107,116`), as do `untilIntro`/`sinceIntro` (`Temporal.lean:114,119`; `PlusTemporal.lean:149,157`). Non-goal below |
| Remaining item (b), the generalizing induction rule | **Absent, confirmed.** A tree-wide grep for `untilInductionRule`, `sinceInductionRule`, `nextDual` and `forwardInvariantOfInduction` over `FormalSystem/`, `Tests/` and `docs/` returns nothing. This is the plan's work |
| Remaining item (c), refiling the contributed rules into family modules | **Already landed** by `proof_mode_split_shared_test_and_guide_files`. Non-goal below |
| Remaining item (d), tests for every Since form, TM⁺ and the past direction | **Confirmed as a gap**, re-counted below in `## Recorded Baselines` |
| The induction rule's formula decides whether the linearity edge is real; the plan MUST say whether it uses a linearity case split | **Answered: it does not.** See `## Decisions` |
| "settles open decision 1 of `records/proof-mode.md`" | **Stale cross-reference.** `records/proof-mode.md` has no `## Open decisions` section; its `## Decisions` item 1 is about what "default" means for M12 (`records/proof-mode.md:772`), and `records/proof-mode-architecture.md`'s `## Open decisions` reads "None" (`:337`). The substantive obligation stands and is answered; no decision record needs reversing |
| M4's proposed statement is `⊢[ZTime] (X(e ∨ (g ∧ C)) → C) → G(X(e ∨ (g ∧ C)) → C) → (g U e → C)` | **Confirmed verbatim** at `records/proof-mode.md:259-263`, together with its `g := ⊤, e := ¬A, C := ¬A` recovery note |
| `forwardInvariantRule` is `A → (A → X A) → G(A → X A) → G A` | **Confirmed** (`Theorems/ProofMode/TemporalZTime.lean:154-156`) |
| `unfoldForward`/`unfoldBackward`/`unfoldBackwardSince` are at the fixed class with no `…At` variant, so pure rules must `.lift` along a `ZTime ≤ fc` certificate surfaced as a goal | **Confirmed and already in place.** `untilContract`/`sinceContract` (Base-valid) and `untilExpandCases`/`sinceExpandCases` (ZTime-gated via `integerTimeGate`) are live at `TemporalZTime.lean:254-282`; the certificate is surfaced exactly as `lstep` does. Item (2) of the original description is therefore closed, which is why this plan adds no unfolding rule |
| Acceptance tests at `Tests/BimodalTest/Automation/ProofModeTest.lean`; guide at `docs/user-guide/derivation-proof-mode.md` | **Superseded by the FILE LAYOUT block.** The family files are `Tests/BimodalTest/Automation/ProofMode/{TemporalTest,TemporalZTimeTest}.lean` and `docs/user-guide/proof-mode/temporal-ztime.md`, all three of which exist. The index already links that page (`derivation-proof-mode.md:46`), so neither aggregator is touched |
| "Read `docs/development/proof-mode-adequacy-perpetuity.md` first and follow any adjustment it recommends for this task" | **Read. No adjustment is owed to this record.** Its verdict is RE-PLAN and it names exactly five downstream records to revise (`:414-435`); this one is not among them. Its one general ruling that touches this plan is applied: no benefit is claimed on script brevity — see `## Decisions` |
| "a task that adds `register_theorem` or `reprove` rows owes a `library-index.sh` run in the same phase" (same source, `:437`) | **Does not fire.** The siting decision adds no registry row, so `BimodalLib/INDEX.md` is untouched and no `library-index.sh` run is owed |

## Recorded Baselines

Measured at plan time against the task's starting commit **a9e548af2**, with the working tree as
it stood at that measurement. Phases below cite these by name; an implementer compares against
these numbers rather than discovering one mid-phase.

| Gate | Command | Baseline at a9e548af2 | Criterion shape this forces |
|---|---|---|---|
| Scoped Lean build | `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` | **exit 0**, "Build completed successfully (730 jobs)" | absolute ("exits 0") |
| Count freshness (pre-commit BLOCKING) | `bash scripts/typst-sync-check.sh --counts-only` | **exit 0**, `MISMATCH_COUNT=0` | absolute ("exits 0") |
| Proof-mode diagnostic coverage | `bash scripts/check-proof-mode-error-coverage.sh` | **exit 0**, 173 sites: 118 COVERED, 54 UNREACHABLE, 1 DYNAMIC, **uncovered 0** | absolute ("exits 0, uncovered 0") |
| Module invariants (multi-check aggregator) | `bash scripts/check-module-invariants.sh` | **exit 1 — 2 CHECK GROUPS FAILED**: `C5` (4 unresolved module paths in non-specs markdown: `BimodalLib/INDEX.md:299,305,310`, `docs/development/proof-mode-adequacy-perpetuity.md:284`) and `C16` (`c16_roots_baseline.py`: 1 entry above ceiling — `BimodalLib.Diagnostics.Emit docBlame 8`, no baseline entry). **`INV` PASSES**, and `C16`'s own `env_linter` batch over the FormalSystem closure PASSES with no un-nolisted finding | **per-check**, never by exit code (see phase 8) |
| Task-reference lint (agent-system gate 4) | `bash .claude/scripts/check-task-references.sh --quiet` | **exit 1 — 1 unexempted occurrence**: `BimodalLib/ProofMode/ModalBoolean/Base.lean:82` | **baseline-relative** ("unchanged at 1") |

Three further plan-time measurements that shape the criteria rather than supplying a baseline
number:

- **`INV`'s green state depends on two uncommitted files this task does not own.**
  `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md` carry uncommitted generated-block
  regenerations (confirmed by `git diff`: four line-count numerals, nothing else), left unstaged by
  an earlier writer. `INV` passes against the working tree because of them. Phase 8 therefore
  stages ONLY this task's own three regenerated files and leaves those two as it found them.
- **The pre-commit hook is live.** `core.hooksPath` resolves to `.githooks`, and
  `.githooks/pre-commit` refuses any commit whose staged set touches a `.lean` path while
  `typst/generated/status.typ` has drifted from a live regeneration
  (`typst-sync-check.sh --counts-only`, Check 2). Its own remedy is
  `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`.
  Every `.lean`-touching phase below therefore carries that regeneration as in-phase work, and
  declares `typst/generated/status.typ` in its own `Files to modify`.
- **Suite selection, run once over the whole touched set.** `suite_selection_select` returns
  `__FULL_SWEEP__` for every Lean source, every test file, the guide page and the error-coverage
  manifest; `README.md` and the two ProofMode `README.md` paths each map to the same 21
  agent-system shell suites (a readme-glob match, none of which exercises this repository's
  content); and `typst/generated/status.typ` maps to `test-plan-file-scope-harvest.sh` and
  `test-validate-artifact.sh`. The output over the union is therefore MIXED, so a sentinel-only
  claim would be dishonest. Every substantive check in this plan is nonetheless a
  repository-specific one that neither agent-system narrowing invocation can express — this is
  plan-format.md's unmappable-criterion route, not a waiver — so each phase's criteria name the
  repository-specific check directly, and the final phase names
  `bash .claude/scripts/verify-touched.sh` over its own paths plus the deferral to the
  orchestration close.

## Goals & Non-Goals

**Goals**:

- `nextDual` -- the one-step duality `¬Xφ → X¬φ` at integer time, the one primitive the library
  lacks.
- `untilInductionRule` -- the generalizing Until induction rule at `FrameClass.ZTime`, in TM and
  TM⁺.
- `untilInduction` -- its contextual wrapper, in TM and TM⁺.
- `sinceInductionRule` -- the Since mirror by time reflection, in TM and TM⁺.
- `sinceInduction` -- its contextual wrapper, in TM and TM⁺.
- `forwardInvariantOfInduction` -- `forwardInvariantRule`'s statement verbatim, derived from the
  induction rule, discharging the done-when's instance clause as a named declaration.
- `pastInvariantOfInduction` -- the past mirror of that recovery.

**Non-Goals**:

- Item (a), the general Until/Since introduction form, and item (c), the refiling. Both landed
  before this round; see `## Premise Re-Validation`.
- A new unfolding rule. Item (2) of the original description is closed by the live
  `untilContract`/`sinceContract` and `untilExpandCases`/`sinceExpandCases`, with the `ZTime`
  certificate already surfaced as a goal.
- Re-proving `forwardInvariantRule`. It keeps its direct UZ-based proof and the induction rule's
  own derivation reuses it; see `## Decisions` for why that is not a cycle.
- Touching `linvariant`'s elaborator, its goal order, or any existing acceptance test. Only the
  rule beneath it is re-pointed.
- Renaming `linduction future|past`. It stays bound to backward induction Z1 and keeps its pinned
  `#guard_msgs` negative test; the new surface is `luntil induction` / `lsince induction`.
- `lunfold`/`lfold` naming for this family. `expand`/`contract` is settled by M4 and the
  architecture record; `lunfold`/`lfold` belong to the views tier alone.
- A new family test file, a new guide page, and therefore any edit to
  `Tests/BimodalTest/Automation/ProofModeTest.lean` or
  `docs/user-guide/derivation-proof-mode.md`. The Temporal-at-ZTime family's test file and guide
  page both exist and are already wired in.
- Any `BimodalLib/` registry row or `BimodalLib/INDEX.md` edit, and any edit to
  `FormalSystem/Theorems/DiscreteUnfolding.lean`.
- Clearing either pre-existing `check-module-invariants.sh` failure (`C5`, `C16`) or the one
  pre-existing task-reference occurrence. All three are outside this task's file scope.
- Any claim that the mode's scripts get shorter. The adequacy report's measurement forbids a
  brevity benefit; this record's benefit is coverage — a statement class the mode cannot reach at
  all today.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| The rule's own derivation (research Appendix A.3) does not close as routed — the one piece the research did not compile | H | M | Phases 1-3 execute the route in three steps, with the two primitives (`nextDual`, `p → Xp`) landing first and independently in phase 1. A failure at any step is a `[BLOCKED]` phase reporting the goal state reached, never a `sorry` and never a new axiom. The invariant carries four conjuncts (`¬C ∧ ((g U e) ∧ (P ∧ GP))`) precisely so that `XP` comes from `GP` by `nextOfAllFuture` and `X(GP)` from `nextKeep`; dropping to two conjuncts is the known dead end |
| The pre-commit count gate blocks a phase's commit | M | H | Every `.lean`-touching phase runs `bash scripts/typst-sync-check.sh --fix` and stages `typst/generated/status.typ` as declared in-phase work. If the regenerated diff moves fields this phase's own edits cannot explain, record that attribution in the phase notes; `--no-verify` is the hook's own documented route for a concurrent writer's uncommitted `.lean` edits and is the last resort, not the first |
| `check-module-invariants.sh --emit-inventory` also rewrites the two pre-existing uncommitted blocks in `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md`, which are out of scope | M | H | Phase 8 stages ONLY `README.md` and the two ProofMode `README.md` files from that run and leaves the other two files exactly as it found them; the `INV` criterion is per-check and baseline-relative (no NEW stale file beyond the state recorded above) |
| A new public `def` without a doc comment is a NEW `docBlame` finding, turning `C16`'s currently-green `env_linter` batch over the FormalSystem closure red | M | M | Every one of the eleven named declarations is authored with a `/--  -/` doc comment in the same edit, matching the surrounding modules where every public `def` already carries one. Private helpers are exempt (`implicationPair`, `conjunctionClash`, `nextClash` carry none) |
| New `throwError` sites inserted into an EXISTING declaration would shift every later manifest ordinal for that declaration, breaking rows this task did not author | M | L | Phase 6 confines every new `throwError` to the NEW `binaryInduction` declaration, so existing `(file, declaration, ordinal)` keys are untouched. Phase 7 verifies by diffing the pre-existing rows |
| Re-pointing `forwardInvariant`/`pastInvariant` regresses an existing `linvariant` acceptance test | M | L | The re-route changes the rule, not the elaborator or its goal order, and `forwardInvariantOfInduction`'s statement is `forwardInvariantRule`'s verbatim. `TemporalZTimeTest.lean`'s four `linvariant` examples are the regression check; phase 5's criteria build that file before and after |
| `lean-challenge-snapshot.sh --check` reports ambiguous resolution for the four duplicated names | L | H | Expected and declared: `untilInductionRule`, `untilInduction`, `sinceInductionRule` and `sinceInduction` are each declared once per system namespace, which is the repository's own TM/TM⁺ convention (`forwardInvariantRule` is declared the same way). The check is ADVISORY ONLY per `rules/plan-compliance.md`; an ambiguity finding on these four names is not drift and is not grounds to fail a phase |
| The `longFile` 1500-line ceiling is crossed as `TemporalZTime.lean` grows | L | L | Measured at plan time: `TemporalZTime.lean` 309 lines, `PlusTemporalZTime.lean` 249, `Automation/ProofMode/TemporalZTime.lean` 215. Even a 400-line addition to the largest of them stays far below 1500, so no `set_option linter.style.longFile` baseline is introduced and the incremental-bump trap does not arise |
| A new upward import trips `check-metalogic-cycles.sh` Assertion B, which asserts set EQUALITY and so fails on surplus | L | M | No new import is planned: the research's A.1 and A.2 both compiled against the existing import closure of `FormalSystem.Theorems.ProofMode.TemporalZTime` alone. Phase 1 confirms this by adding no `import` line; if the assembly turns out to need one, that phase adds the allowlist entry in the same phase and declares `scripts/check-metalogic-cycles.sh` then, rather than deferring it |
| `unusedArguments` on a pinned-but-unread `hFrame` hypothesis | L | L | Every `hFrame` in the Challenge block is load-bearing in its own body (`prior_UZ`/`untilExpandRule`/`succIndicatorAt` for `nextDual`; `.lift` for each wrapper and each reflected mirror). If a finding appears anyway, the narrow remedy is a hand-inserted row in `scripts/nolints.json` next to an existing exemption of the same shape — never `lake exe runLinter --update`, which rewrites the whole ledger, and never a `set_option`, which the batch pass does not read |

## Decisions

1. **The induction rule uses no linearity case split.** This is the answer the dispatch requires
   before the rule is proved. Every premise of the derivation route is named in the research
   report's Recommendations and in phases 1-3 below: `Axiom.prior_UZ`, `Axiom.enrichment_until`,
   `DiscreteUnfolding.untilExpandRule`, `unfoldBackwardSince`, `succIndicatorAt`, `nextConj`,
   `ProofMode.prevNext`, `nextOfAllFuture`, `nextKeep`, `untilGuard`,
   `TemporalDerived.gDistribution`, `DerivationTree.temporal_necessitation`,
   `Propositional.em`/`doubleNegation`/`lceImp`/`rceImp`, `LinearityDerived.orElimThm`,
   `DerivedAxioms.eventMonoThm`/`guardMonoThm`, `ConnectDerived.untlBotFalseThm` and
   `forwardInvariantRule`. `Axiom.linear_until` is not among them, no
   `FormalSystem/Theorems/TemporalLinearity.lean` import is added, and `llinearity cases` is a
   tactic the pure rule could not import at layer 2 in any case. The dependency edge on
   `proof_mode_linearity_case_tactic` is therefore sequencing only for all three parts of M4, as
   `records/proof-mode.md:244-252` already states independently of the formula.
2. **The new closed schemata are sited under `FormalSystem/Theorems/ProofMode/`, beside
   `forwardInvariantRule`, rather than in `DiscreteUnfolding.lean`.** The architecture record's
   "a closed theorem schema is not proof-mode content" rule is read against its own precedent:
   twelve closed schemata already sit there, `forwardInvariantRule` among them, and the new rule
   generalizes exactly that one. The siting keeps the registry gate green (the exclusion is live
   at `BimodalLib/Registry/Complete.lean:107`), keeps every edit inside the declared file scope,
   and avoids a second out-of-scope file. A reviewer who wants the architectural siting instead
   should request a file-scope extension explicitly; it is not a silent edit.
3. **The induction rule's derivation reuses `forwardInvariantRule`, and this is not a cycle.**
   The chain is `forwardInvariantRule` (direct, UZ-based) → `untilInductionRule` →
   `forwardInvariantOfInduction` → `forwardInvariant` → `linvariant`: each declaration uses only
   earlier ones. The alternative — duplicating the UZ/enrichment skeleton for the invariant `p` —
   reads more cleanly and costs roughly a hundred more lines. The reuse is taken, and
   `TemporalZTime.lean`'s module docstring says so, so a reader is told that the generalization
   derives the special case's *statement* without replacing its *proof*.
4. **`linvariant`'s elaborator is left untouched; only the rule beneath it is re-pointed.**
   `forwardInvariant` and `pastInvariant` are re-pointed at `forwardInvariantOfInduction` and
   `pastInvariantOfInduction`; the TM⁺ `forwardInvariantRule`/`pastInvariantRule` transfer the
   recovered TM statements instead of the direct ones. Signatures are unchanged throughout, so the
   done-when's "`linvariant` is expressed through that induction rule" is met literally with zero
   churn in the existing acceptance tests.
5. **The tactic surface is `luntil induction <fact>` / `lsince induction <fact>`.**
   `linduction future|past` is already bound to backward induction Z1 and must keep that meaning.
   The `luntil`/`lsince` family already parses keyword heads (`intro`, `contract`, `expand`), so
   this adds no new top-level tactic name and no new direction ident. The parse was verified at
   plan time: `syntax "luntil" ppSpace &"induction" ppSpace colGt term : tactic` elaborates and
   matches, so `induction` being a Lean tactic keyword elsewhere is not an obstruction.
6. **No benefit is claimed on script brevity.** `docs/development/proof-mode-adequacy-perpetuity.md`'s
   verdict is RE-PLAN and its measurement is that the rule set is not the binding constraint on
   script length — composition is. That report names five downstream records to revise and this is
   not one of them, so no revision is owed here; its general ruling is honored by stating the
   benefit as coverage of a statement class the mode cannot reach at all today.
7. **The Since mirror is derived by time reflection, not by a second proof**, following
   `pastInvariantRule`'s own body: `DerivationTree.time_reflection` on `untilInductionRule` at
   `.reflectTime`, with a `reflect_time_*_eq` lemma recorded once in `DiscreteUnfolding.lean`'s
   style only if the `simpa only [Formula.reflect_time_*]` does not land the statement directly.
   Should such a lemma be needed, it is sited in `TemporalZTime.lean` beside its user rather than
   in `DiscreteUnfolding.lean`, for the reason decision 2 gives.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |
| 7 | 7 | 6 |
| 8 | 8 | 7 |

Phases within the same wave can execute in parallel. This plan is fully sequential: phases 1-3
are three steps of one derivation, phase 4 mirrors and recovers from phase 3's rule, phase 5
transfers phase 4's statements, phase 6 dispatches to phase 5's rule pair, and phases 7-8 test and
document what phases 1-6 built.

### Phase 1: `nextDual` and the Invariant's One-Step Guarantee [COMPLETED]

**Goal**: Land the two primitives the rule's assembly needs, independently and first, so that a
failure in the hard part is isolated from a failure in its inputs.

**Tasks**:
- [x] Add `nextDual` to `FormalSystem/Theorems/ProofMode/TemporalZTime.lean`, verbatim from the
  research report's Appendix A.1 (which compiled with zero errors, zero sorries, zero warnings),
  with a doc comment. Site it in the `FrameClassRules` section beside `prevNext`. *(deviation:
  altered -- sited at the END of `FrameClassRules`, not beside `prevNext`. `prevNext` is declared
  at `:113`, OUTSIDE that section, and `nextDual`'s body consumes `nextOfAllFuture`, declared
  inside it at `:288`, so adjacency to `prevNext` and the stated section are mutually exclusive.
  The section is honored; the doc comment records why.)*
- [x] Add the private helper `premContra : ⊢[fc] P.imp (C.neg.imp (Formula.next Ψ).neg)` with
  `Ψ := e.or (g.and C)` and `P := (Formula.next Ψ).imp C` — plain contraposition, already compiled
  by the research probes.
- [x] Add the private closed theorem `invariantStep` establishing `p → Xp` at `FrameClass.ZTime`,
  where `p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))`. Route: `premContra` plus
  `nextDual` give `X¬Ψ`; `DiscreteUnfolding.untilExpandRule g e` splits `g U e`; the `Xe` branch
  dies against `X¬Ψ` by `nextConj` and the already-compiled `eventClash` fragment; the
  `X(g ∧ g U e)` branch gives `X(¬C ∧ g U e)` by the already-compiled `continueCore` fragment;
  `XP` comes from `P.allFuture` by `nextOfAllFuture` against that same next-witness, and
  `X(P.allFuture)` from `nextKeep`; `nextConj` conjoins the four.
- [x] Add no `import` line. *(confirmed: `git diff` shows no added import.)* If the assembly turns out to need one, add the matching
  `scripts/check-metalogic-cycles.sh` allowlist entry in this same phase and record the file in
  the phase notes.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with
  this phase's commit.
- [x] ESCALATION: not triggered -- both closed. If `nextDual` or `invariantStep` does not close, mark this phase `[BLOCKED]` and
  report the goal state reached. Do not write a `sorry`, do not add an axiom, and do not weaken a
  statement pinned in `## Lean Challenge Statements`.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edit is confined to `TemporalZTime.lean` and adds declarations without
changing any existing signature, so the covering check is the single-module build
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime`
plus the commit-blocking count regeneration, run alongside
`bash .claude/scripts/verify-touched.sh` over this phase's own paths (selected suites as recorded
in `## Recorded Baselines`, none of which reaches this repository's Lean content), with the
repository-specific build as the substantive check under plan-format.md's unmappable-criterion
route.

**Scope Hypothesis**: This phase asserts that `nextDual`'s research-compiled derivation lands
verbatim with no import addition, and that `invariantStep`'s four-conjunct route closes. Confirm
at implementation time by the scoped build exiting 0 with zero `sorry` warnings on the module, and
by `git diff` showing no added `import` line. Both figures are carried from
`reports/01_until-since-induction-rule.md` Appendices A.1 and A.3; A.1 is a compiled result there,
A.3 step 2 is a stated route whose fragments compiled, and this phase is where the difference is
settled.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds nextDual, premContra and invariantStep
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated inventory totals block (dir=FormalSystem rows=totals) moves; declared here, reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; declared here, reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime` exits 0 with no `sorry` or `declaration uses sorry` warning.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0` after the `--fix` run (absolute: this gate is green at a9e548af2).
- `lean_verify FormalSystem.Theorems.ProofMode.nextDual` reports no `sorryAx`.

---

### Phase 2: Invariance and Enrichment for the Invariant [COMPLETED]

**Goal**: Carry `invariantStep` through ordinary invariance and Until-guard monotonicity to the
enriched Until fact the refutation consumes.

**Tasks**:
- [ ] Add the private `invariantPersists : ⊢[FrameClass.ZTime] p.imp p.allFuture` by applying
  `forwardInvariantRule p` with its two step premises supplied by phase 1's `invariantStep` and by
  `DerivationTree.temporal_necessitation` of it.
- [x] Add the private `guardedUntil` *(deviation: altered -- the `p.allFuture` to `(g.imp p).allFuture`
  step goes through `TemporalDerived.gWeaken`, the library's own named wrapper for exactly the
  `gDistribution` route the plan names, rather than re-assembling `gDistribution` by hand.)*
  ORIGINAL: Add the private `guardedUntil` deriving `untl p e` from `untl g e` and `invariantPersists`:
  `TemporalDerived.gDistribution` turns `p.allFuture` into `(g.imp p).allFuture`, and `untilGuard`
  consumes it against the Until fact.
- [x] Add the private `enrichedEvent` applying `Axiom.enrichment_until p e p` to obtain
  `untl p (e.and (Formula.snce p p))`, following `forwardInvariantRule`'s own
  `Axiom.enrichment_until` call site at `TemporalZTime.lean:180-182` for the frame argument shape
  (`FrameClass.base_le _`).
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered -- all three closed on the first build.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: Same single module, still additive and still private, so the covering
check is the same single-module build `-- build FormalSystem.Theorems.ProofMode.TemporalZTime`,
run alongside `bash .claude/scripts/verify-touched.sh` over this phase's own paths (selected
suites as recorded in `## Recorded Baselines`, none of which reaches this repository's Lean
content), with the repository-specific build as the substantive check.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds invariantPersists, guardedUntil and enrichedEvent
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime` exits 0 with no `sorry` warning.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 3: `untilInductionRule` and `untilInduction` [COMPLETED]

**Goal**: Close the rule: refute the enriched event, conclude the pinned statement, and expose it
contextually.

**Tasks**:
- [x] Add the private `inductionFailureEvent` *(deviation: altered -- it refutes
  `e.and (Formula.snce p p)`, not `p.and (Formula.snce p p)` as written. The enriched event
  `enrichedEvent` produces is `Formula.untl p (e.and (Formula.snce p p))`, so `eventMono` needs a
  refutation of that event; `p.and ...` would not type-check against it. Same shape as
  `invariantFailureEvent`, whose refuted event is likewise `event ∧ (S enrich enrich)`. Two extra
  private helpers were needed for it: `eventImpBody` and `nextNoEvent`, the latter being A.3's
  `p → X¬e`.)* ORIGINAL: refuting `p.and (Formula.snce p p)`, copying
  `invariantFailureEvent`'s shape at `TemporalZTime.lean:124-146`: `unfoldBackwardSince p p`
  reduces the Since to `Y p` in both branches (the continuation branch drops by `snceEventMono`
  and `lceImp`), and `p → X¬e` (from phase 1's `premContra` and `nextDual`) under the `Y` plus
  `prevNext` gives `¬e` at the witness, contradicting `e` there.
- [x] Derive `untl p ⊥` from `enrichedEvent` by `eventMono` against `inductionFailureEvent`, then
  `ConnectDerived.untlBotFalse` for `⊥`, then `Propositional.doubleNegation` to rearrange into the
  pinned statement.
- [x] Add `untilInductionRule (g e C : Formula)` with its doc comment, signature exactly as pinned
  in `## Lean Challenge Statements`.
- [x] Add `untilInduction` -- the contextual wrapper, `hFrame` then the Until fact then the two
  step premises, `.lift`ing the rule as `forwardInvariant` does at `TemporalZTime.lean:187-190`.
- [x] Extend `TemporalZTime.lean`'s module docstring with decision 3's note: the generalization
  derives `forwardInvariantRule`'s statement without replacing its proof.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered -- the rule closed on the first build with its pinned statement
  unchanged. As phase 1. In particular, do not narrow `untilInductionRule`'s statement to
  something the assembly happens to reach -- a weaker same-named statement is the exact defect
  `rules/plan-compliance.md`'s Statement Fidelity section exists to catch.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: Still one module and still additive -- `untilInduction` is a new public
wrapper, not a changed signature -- so the single-module build
`-- build FormalSystem.Theorems.ProofMode.TemporalZTime` covers the edit, run alongside
`bash .claude/scripts/verify-touched.sh` over this phase's own paths (selected suites as recorded
in `## Recorded Baselines`), with the repository-specific build as the substantive check under the
unmappable-criterion route.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds inductionFailureEvent, untilInductionRule and untilInduction, and extends the module docstring
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.TemporalZTime` exits 0 with no `sorry` warning.
- `lean_verify FormalSystem.Theorems.ProofMode.untilInductionRule` reports no `sorryAx` and no new axiom beyond the ambient `propext`/`Classical.choice`/`Quot.sound` profile.
- The declaration's signature matches `## Lean Challenge Statements` character for character modulo whitespace.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 4: Since Mirror and the Invariance Recovery [COMPLETED]

**Goal**: Mirror the rule into the past direction and discharge the done-when's instance clause as
a named declaration, re-pointing `linvariant`'s rule layer at it.

**Tasks**:
- [x] Add `sinceInductionRule (hFrame) (g e C)` *(the `simpa only` did NOT land the pinned
  statement directly, so decision 7's escape fired: two private `rfl` lemmas
  `reflect_time_or_eq` and `reflect_time_and_eq` are sited in `TemporalZTime.lean` beside their
  user. `Formula.or`/`Formula.and` are `sig%`-built `def`s, so `Formula.reflectTime`'s own
  constructor-matching equation lemmas cannot see through them.)* ORIGINAL:
  Add `sinceInductionRule (hFrame) (g e C)` by `DerivationTree.time_reflection` on
  `untilInductionRule` at `.reflectTime`, following `pastInvariantRule`'s body at
  `TemporalZTime.lean:193-197`. If the `simpa only [Formula.reflect_time_*]` does not land the
  pinned statement, add the one missing `reflect_time_*_eq` lemma in this same phase, sited in
  `TemporalZTime.lean` beside its user per decision 7.
- [x] Add `sinceInduction` -- the past contextual wrapper, mirroring `untilInduction`.
- [x] Add the private helpers `bodyCollapse` *(deviation: altered -- A.2 step 4 `stepContra`
  routes through the module's existing `nextClash` (`:99`), which IS the `nextConj` +
  `conjunctionClash` + `untlBotFalse` composition A.2 step 4 names, rather than re-assembling it;
  this is the same reuse instruction the plan gives for `conjunctionClash` itself.)* ORIGINAL:
  Add the private helpers `bodyCollapse`, `nextCollapse`, `stepContra` and `closeStep` from
  the research report's Appendix A.2 steps 2-5, reusing the module's existing
  `conjunctionClash` (`TemporalZTime.lean:94`) for A.2 step 1 rather than adding a second
  declaration of that statement.
- [x] Add `forwardInvariantOfInduction (A)` by A.2 step 6: `closeStep` gives the present premise,
  `gDistribution` against `temporal_necessitation (closeStep A)` gives the `G` premise, the
  induction rule at `g := ⊤, e := ¬A, C := ¬A` gives `(untl ⊤ ¬A) → ¬A`, and
  `Combinators.theoremFlip` with the initialization closes `A.allFuture` -- which is
  `(untl ⊤ ¬A) → ⊥` by `rfl` (confirmed at plan time).
- [x] Add `pastInvariantOfInduction (hFrame) (A)` as its time reflection.
- [x] Re-point `forwardInvariant`'s body *(deviation: altered -- both wrapper declarations were
  MOVED to sit after the recovery declarations. Lean requires declaration before use and they
  previously sat above them; signatures, premise order and bodies are otherwise untouched.)*
  ORIGINAL: Re-point `forwardInvariant`'s body at `forwardInvariantOfInduction` and `pastInvariant`'s at
  `pastInvariantOfInduction`. Change no signature and no premise order.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: Re-pointing `forwardInvariant`/`pastInvariant` changes behavior visible to
other modules through an unchanged signature, which is exactly the `local` row's blind spot, so
the covering check is the changed module plus its enumerated direct dependents:
`-- build FormalSystem.Theorems.ProofMode.PlusTemporalZTime`,
`-- build FormalSystem.Automation.ProofMode.TemporalZTime` and
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest`, the last of which holds the four
existing `linvariant` acceptance examples.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - adds sinceInductionRule and sinceInduction, the four A.2 helpers, forwardInvariantOfInduction and pastInvariantOfInduction, and re-points the two invariance wrapper bodies
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- All three enumerated builds exit 0 with no `sorry` warning.
- `BimodalTest.Automation.ProofMode.TemporalZTimeTest` builds green, so all four existing `linvariant` examples and both existing `linduction` examples pass unchanged.
- `forwardInvariantOfInduction`'s elaborated signature is `forwardInvariantRule`'s, verbatim.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 5: TM⁺ Transfers [COMPLETED]

**Goal**: Obtain all four TM⁺ copies by transfer, and route TM⁺ invariance through the recovered
TM statements.

**Tasks**:
- [x] Add TM⁺ `untilInductionRule (g e C)` by
  `.ofTMSubst (TemporalSchema.assign4 g e C g)` over `TemporalSchema.atom 0/1/2`, following
  `untilExpandRule`'s transfer at `PlusTemporalZTime.lean:172-177`.
- [x] Add TM⁺ `sinceInductionRule (hFrame) (g e C)` the same way.
- [x] Add TM⁺ `untilInduction` and `sinceInduction` -- contextual wrappers by
  `ctxMp … (thmIn (rule.lift hFrame))`, mirroring the TM signatures position for position, as
  `judgment.language.ruleName` requires of a dispatched pair.
- [x] Re-point TM⁺ `forwardInvariantRule`'s body at
  `FormalSystem.Theorems.ProofMode.forwardInvariantOfInduction (atom 0)` and
  `pastInvariantRule`'s at `pastInvariantOfInduction`. Change no signature.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
- [x] ESCALATION: not triggered -- all four transfers and both re-points closed on the first build.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: interface

**Tier Justification**: The TM⁺ invariance re-point is the same unchanged-signature behavior
change as phase 4's, so the covering check is `-- build FormalSystem.Theorems.ProofMode.PlusTemporalZTime`
plus its enumerated dependents `-- build FormalSystem.Automation.ProofMode.TemporalZTime` and
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest`.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` - four new transferred rules and two re-pointed bodies
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- All three enumerated builds exit 0 with no `sorry` warning.
- Each TM⁺ signature mirrors its TM counterpart's premise order position for position.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 6: The `luntil induction` / `lsince induction` Elaborator [COMPLETED]

**Goal**: Expose the rule pair as a tactic, with every new diagnostic path recorded in the
coverage manifest.

**Tasks**:
- [x] Add a private `binaryInduction (past : Bool) (term : Syntax) : TacticM Unit` to
  `FormalSystem/Automation/ProofMode/TemporalZTime.lean`, modelled on `binaryExpand`
  (`:76-95`): elaborate and adapt the supplied fact, read its guard and event with `binaryArgs`,
  take the goal's own formula as `C`, obtain the certificate with `integerTimeGate`, build the two
  step-premise metavariables over `Formula.next (e.or (g.and C))` (or the `prev` mirror), and
  dispatch through `judgment.language.ruleName` to
  `FormalSystem.Theorems.ProofMode.untilInduction` / `…sinceInduction` and their TM⁺ twins.
- [x] Confine every new `throwError` to this new declaration, so no existing
  `(file, declaration, ordinal)` manifest key shifts.
- [x] Add the two `syntax` declarations (`luntil` `&"induction"` `colGt term`, and the `lsince`
  mirror), each with a doc comment, and the two `elab_rules` arms.
- [x] Add one row per new `throwError` site to `scripts/proof-mode-error-coverage-manifest.txt`,
  in the file's own `File | declaration | ordinal | DISPOSITION | anchor | template` format, in
  the `# --- TemporalZTime.lean ---` section. A reachable site is `COVERED` with its anchor naming
  the phase-7 fixture; an unreachable arm is `UNREACHABLE` with the in-source comment stating why.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: interface

**Tier Justification**: The edit adds a new tactic surface to a shared elaborator module without
changing any existing elaborator arm, so the covering check is
`-- build FormalSystem.Automation.ProofMode` plus its enumerated dependents
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest` and
`-- build BimodalTest.Automation.ProofMode.TemporalTest`, together with
`bash scripts/check-proof-mode-error-coverage.sh`, the repository-specific gate that reads the
manifest rows this phase writes.

**Scope Hypothesis**: This phase asserts that every new `throwError` lands in the new
`binaryInduction` declaration and that no pre-existing manifest row's ordinal changes. Confirm at
implementation time by `git diff scripts/proof-mode-error-coverage-manifest.txt` showing only
added lines -- no modified ordinal on any pre-existing row -- and by
`check-proof-mode-error-coverage.sh` reporting `uncovered 0` with a site total of 173 plus exactly
the number of rows added.

**CONFIRMED at implementation time.** `git diff --stat` on the manifest: `7 insertions(+)`, zero
deletions, so no pre-existing row's ordinal moved. `check-proof-mode-error-coverage.sh`: `PASS
(174 site(s): 118 COVERED, 55 UNREACHABLE, 1 DYNAMIC)`, `uncovered 0` -- 173 + exactly the one
row added. Exactly ONE new `throwError` was introduced, in `binaryInduction`, and it is
`UNREACHABLE` by the same defensive-invariant argument the pre-existing `induction | 2` row
records: `C` is the goal's own formula and both premise metavariables are typed from it. The two
reachable rejections on this path (`binaryArgs`, `integerTimeGate`) belong to pre-existing
declarations with pre-existing rows and unchanged message templates; phase 7 pins their
predicted-earlier messages as positive evidence that they fire first.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/TemporalZTime.lean` - adds binaryInduction, two syntax declarations and two elab_rules arms
- `scripts/proof-mode-error-coverage-manifest.txt` - one row per new diagnostic site
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory line count moves; reconciled in phase 8

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` exits 0.
- Both enumerated test modules still build green.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered 0` (absolute: this gate is green at a9e548af2). A `COVERED` row whose fixture does not land until phase 7 is recorded here and its fixture added there; if the gate cannot be green at this phase's close, record the owed rows in the phase notes and re-run it as part of phase 7's criteria rather than leaving the claim unstated.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 7: Acceptance Tests, Positive and Negative [COMPLETED]

**Goal**: Close item (d)'s test gaps and pin every new diagnostic message.

**Tasks**:
- [x] Add positive `lsince contract` and `lsince expand` examples to
  `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` (both tactic forms currently
  have zero tests).
- [x] Add a positive `linduction past` example there (the direction's only current occurrence is a
  prose comment at `:146`, not a test).
- [x] Add a TM⁺ block to `TemporalZTimeTest.lean`, which today carries none: at minimum one TM⁺
  example each for `linvariant future`, `luntil expand` and the new `luntil induction`.
- [x] Add one TM⁺ example per Until/Since family tactic to
  `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` (`luntil intro`,
  `luntil guard|event`, `lsince intro`, `lsince guard|event`), extending that file's existing TM⁺
  section rather than opening a second one.
- [x] Add positive examples for `luntil induction` and `lsince induction` in TM and TM⁺,
  exercising the goal `C`, the supplied Until/Since fact and both step obligations.
- [x] Add a `#guard_msgs` fixture for every reachable new `throwError` path, each tagged
  `-- @site: <file>#binaryInduction#<ordinal>` so the manifest row earns Tier-A credit. Where an
  arm is claimed unreachable because an earlier site fires first, pin the PREDICTED EARLIER
  message, so a green build is positive evidence that the named site fires.
- [x] Add a frame-refusal example for each new tactic, mirroring the existing "Integer-time
  expansion refuses a dense frame" example at `TemporalZTimeTest.lean:40-44`.
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: interface

**Tier Justification**: The edits are confined to two test modules whose only dependent is the
aggregator, so the covering check is
`-- build BimodalTest.Automation.ProofMode.TemporalZTimeTest`,
`-- build BimodalTest.Automation.ProofMode.TemporalTest` and
`-- build BimodalTest.Automation.ProofModeTest`, plus
`bash scripts/check-proof-mode-error-coverage.sh` for the fixture-to-site relation.

**Scope Hypothesis**: This phase asserts the gap counts item (d) rests on, re-measured at plan
time over `Tests/BimodalTest/`: `lsince contract` 0, `lsince expand` 0, `linduction past` 0 tests
(1 raw grep hit, a prose comment), `luntil event` 1, `lsince guard` 1, `lsince event` 1, and zero
TM⁺ occurrences anywhere in `TemporalZTimeTest.lean`. These re-derive the research report's
coverage table, with one correction: the report's raw count for `linduction past` reads 0 whereas
the grep returns 1, because the single hit is a comment, not an example. Confirm at implementation
time by re-running the same greps after the additions and checking each count has risen.

**CONFIRMED at implementation time.** Every plan-time baseline re-measured identically before the
additions (`lsince contract` 0, `lsince expand` 0, `linduction past` 1 raw hit, `luntil event` 1,
`lsince guard` 1, `lsince event` 1, TM⁺ occurrences in `TemporalZTimeTest.lean` 0). After the
additions: `lsince contract` 2, `lsince expand` 1, `linduction past` 2, `luntil event` 2,
`lsince guard` 2, `lsince event` 2, `luntil induction` 9, `lsince induction` 8, and TM⁺
occurrences in `TemporalZTimeTest.lean` 11. Every count has risen.

**One carried-figure correction.** Phase 4's criteria and `## Risks & Mitigations` both say
"`TemporalZTimeTest.lean`'s four `linvariant` examples". The file carried THREE at the starting
commit (`:35`, `:98`, `:127`); this phase adds two more (one TM, one TM⁺), so there are five now.
The criterion's substance -- that every pre-existing `linvariant` example passes unchanged -- is
met: the module builds green and no pre-existing example was edited.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` - Since-form, past-direction, TM⁺ and new-tactic positive tests plus the guard_msgs fixtures
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` - TM⁺ examples for the Until/Since family tactics
- `typst/generated/status.typ` - regenerated count block; commit-blocking, same-phase
- `README.md` - generated totals block moves; reconciled in phase 8

**Verification**:
- All three enumerated builds exit 0, with every `#guard_msgs` expectation satisfied.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered 0`, and every row phase 6 added resolves to a real site with a matching fixture.
- The re-run gap greps each show a non-zero count for the six forms named above, and a non-zero TM⁺ count in `TemporalZTimeTest.lean`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.

---

### Phase 8: Guide, READMEs and Final Reconciliation [COMPLETED]

**Goal**: Document the two new tactics, reconcile every generated surface this task moved, and
close the task's gates.

**Tasks**:
- [ ] Add two rows to `docs/user-guide/proof-mode/temporal-ztime.md`'s command table, one per new
  tactic, in the file's existing "Command | Rule, body and obligations" shape, and extend its
  closing paragraph to name the new tactics among those that reuse or decide the `ZTime`
  certificate.
- [ ] Update `FormalSystem/Automation/ProofMode/README.md`'s `TemporalZTime.lean` module-inventory
  prose and its tactic roster line (`:67`) to name `luntil induction` / `lsince induction`.
- [ ] Update `FormalSystem/Theorems/ProofMode/README.md`'s `TemporalZTime.lean` and
  `PlusTemporalZTime.lean` prose paragraphs (`:83`, `:148`) to name the induction rule and the
  one-step duality.
- [ ] Run `bash scripts/check-module-invariants.sh --emit-inventory` and stage ONLY `README.md`,
  `FormalSystem/Automation/ProofMode/README.md` and `FormalSystem/Theorems/ProofMode/README.md`.
  Leave `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md` exactly as found -- they
  carry an earlier writer's uncommitted regeneration and are out of scope.
- [ ] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` if it
  moved.
- [ ] If the `--emit-inventory` run moves any of the three ancestor-chain READMEs that
  `plan-file-scope-harvest.sh` appends to this task's `file_scope` on its own
  (FormalSystem/README.md, FormalSystem/Automation/README.md, FormalSystem/Theorems/README.md),
  stage those too. Measured at plan time they do not move: under `cols=lines` their subdirectory
  rows render an em dash rather than a count, and their loose-file rows cover only the top-level
  re-export modules, whose line counts this task does not touch. The harvester appends them
  regardless, which is why they appear in `file_scope` without any phase declaring them.
- [ ] Confirm the full-project build and the three repository-specific gates below.

**Timing**: 1.5 hours

**Depends on**: 7

**Verification Tier**: full

**Files to modify**:
- `docs/user-guide/proof-mode/temporal-ztime.md` - two command rows and the closing paragraph
- `FormalSystem/Automation/ProofMode/README.md` - inventory prose, tactic roster line, regenerated inventory block
- `FormalSystem/Theorems/ProofMode/README.md` - two inventory prose paragraphs, regenerated inventory block
- `README.md` - regenerated inventory totals block (dir=FormalSystem rows=totals)
- `typst/generated/status.typ` - regenerated count block if it moved

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 for the full project, with zero `sorry` warnings.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0` (absolute: green at a9e548af2).
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered 0` (absolute: green at a9e548af2).
- `bash scripts/check-module-invariants.sh`, read **per check, never by exit code**: `INV` PASSES, `C3` (zero structural sorries) PASSES, `C16`'s `env_linter` batch over the FormalSystem closure PASSES with no un-nolisted finding, `C26` and `C33` PASS; `C5` is **baseline-unchanged at 4** unresolved module paths and `C16`'s `c16_roots_baseline.py` arm is **baseline-unchanged at 1** entry above ceiling. No NEW stale generated block beyond the two out-of-scope files recorded in `## Recorded Baselines`.
- `bash .claude/scripts/check-task-references.sh --quiet` is **baseline-unchanged at 1** unexempted occurrence (`BimodalLib/ProofMode/ModalBoolean/Base.lean:82`).
- In-dispatch scoped discharge under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this phase's own `Files to modify` paths; the complete gate set is **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`) rather than independently run here. Outside `/orchestrate`, run `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Lean Challenge Statements

The identifier set below is exactly the seven names under `- **Goals**:`. Four of them
(`untilInductionRule`, `untilInduction`, `sinceInductionRule`, `sinceInduction`) are declared
twice -- once per system namespace -- which is the repository's established convention for a TM/TM⁺
rule pair (`forwardInvariantRule` is declared the same way in `FormalSystem.Theorems.ProofMode`
and `FormalSystem.PlusLanguage.ProofMode`), and the identifier-set cross-validation is set-valued,
so the duplication is not a mismatch. The TM⁺ signatures mirror the TM ones position for position,
which is what `judgment.language.ruleName` requires of a dispatched pair.

A single fenced block carries both namespaces: the extraction route concatenates fenced blocks
verbatim with no import hoisting, so a second block's `import` lines would land mid-module and the
assembled Challenge module would not type-check standalone. The one import the block needs is at
its top. The block below was run verbatim through `lean_run_code` against the built library at
plan time: all eleven declarations elaborate, with zero errors and only the eleven expected
`declaration uses sorry` warnings -- so the pinned signatures are known-good, not merely plausible.

```lean
import FormalSystem.Theorems.ProofMode.PlusTemporalZTime

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : Context}

def nextDual (hFrame : FrameClass.ZTime ≤ fc) (φ : Formula) :
    ⊢[fc] (Formula.next φ).neg.imp (Formula.next φ.neg) := sorry

def untilInductionRule (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      ((Formula.next (e.or (g.and C))).imp C).imp
        (((Formula.next (e.or (g.and C))).imp C).allFuture.imp
          ((Formula.untl g e).imp C)) := sorry

def untilInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.untl g e)
    (hNow : Γ ⊢[fc] (Formula.next (e.or (g.and C))).imp C)
    (hFuture : Γ ⊢[fc] ((Formula.next (e.or (g.and C))).imp C).allFuture) :
    Γ ⊢[fc] C := sorry

def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : Formula) :
    ⊢[fc]
      ((Formula.prev (e.or (g.and C))).imp C).imp
        (((Formula.prev (e.or (g.and C))).imp C).allPast.imp
          ((Formula.snce g e).imp C)) := sorry

def sinceInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.snce g e)
    (hNow : Γ ⊢[fc] (Formula.prev (e.or (g.and C))).imp C)
    (hPast : Γ ⊢[fc] ((Formula.prev (e.or (g.and C))).imp C).allPast) :
    Γ ⊢[fc] C := sorry

def forwardInvariantOfInduction (A : Formula) :
    ⊢[FrameClass.ZTime] A.imp ((A.imp A.next).imp
      ((A.imp A.next).allFuture.imp A.allFuture)) := sorry

def pastInvariantOfInduction (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) :
    ⊢[fc] A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast)) := sorry

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)

variable {fc : FrameClass} {Γ : PlusContext}

def untilInductionRule (g e C : PlusFormula) :
    PlusDerivationTree FrameClass.ZTime []
      (((PlusFormula.next (e.or (g.and C))).imp C).imp
        (((PlusFormula.next (e.or (g.and C))).imp C).allFuture.imp
          ((PlusFormula.untl g e).imp C))) := sorry

def untilInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.untl g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.next (e.or (g.and C))).imp C))
    (hFuture : PlusDerivationTree fc Γ
      ((PlusFormula.next (e.or (g.and C))).imp C).allFuture) :
    PlusDerivationTree fc Γ C := sorry

def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : PlusFormula) :
    PlusDerivationTree fc []
      (((PlusFormula.prev (e.or (g.and C))).imp C).imp
        (((PlusFormula.prev (e.or (g.and C))).imp C).allPast.imp
          ((PlusFormula.snce g e).imp C))) := sorry

def sinceInduction {g e C : PlusFormula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : PlusDerivationTree fc Γ (PlusFormula.snce g e))
    (hNow : PlusDerivationTree fc Γ ((PlusFormula.prev (e.or (g.and C))).imp C))
    (hPast : PlusDerivationTree fc Γ
      ((PlusFormula.prev (e.or (g.and C))).imp C).allPast) :
    PlusDerivationTree fc Γ C := sorry

end FormalSystem.PlusLanguage.ProofMode
```

## Testing & Validation

- [x] Every one of the eleven named declarations exists, is sorry-free, and carries a doc comment.
- [x] `untilInductionRule`'s statement is `records/proof-mode.md` M4's proposal verbatim, and
  `forwardInvariantOfInduction`'s is `forwardInvariantRule`'s verbatim.
- [x] `forwardInvariant`, `pastInvariant` and both TM⁺ invariance rules route through the recovery
  declarations, so `linvariant` runs through the induction rule at the rule layer.
- [x] `luntil induction` and `lsince induction` work in both languages, with positive tests for
  each and a `#guard_msgs` fixture for every reachable new diagnostic path.
- [x] The six item-(d) gaps are closed: `lsince contract`, `lsince expand`, `linduction past`,
  `luntil event`/`lsince guard`/`lsince event` TM⁺ coverage, and a TM⁺ block in
  `TemporalZTimeTest.lean`.
- [x] Every pre-existing acceptance test passes unchanged; no existing manifest ordinal shifted.
- [x] Full-project `lake build` exits 0; `typst-sync-check.sh --counts-only` and
  `check-proof-mode-error-coverage.sh` exit 0; `check-module-invariants.sh` and
  `check-task-references.sh` are baseline-unchanged per phase 8's per-check criteria.

## Artifacts & Outputs

- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` — `nextDual`, `untilInductionRule`,
  `untilInduction`, `sinceInductionRule`, `sinceInduction`, `forwardInvariantOfInduction`,
  `pastInvariantOfInduction`, their private helpers, and two re-pointed wrapper bodies.
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` — four transferred TM⁺ rules and two
  re-pointed bodies.
- `FormalSystem/Automation/ProofMode/TemporalZTime.lean` — `binaryInduction`, two `syntax`
  declarations, two `elab_rules` arms.
- `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` and `…/TemporalTest.lean` —
  positive and negative acceptance tests.
- `scripts/proof-mode-error-coverage-manifest.txt` — one row per new diagnostic site.
- `docs/user-guide/proof-mode/temporal-ztime.md`, `FormalSystem/Automation/ProofMode/README.md`,
  `FormalSystem/Theorems/ProofMode/README.md` — documentation and inventory.
- `README.md`, `typst/generated/status.typ` — regenerated coupled surfaces.

## Rollback/Contingency

Each phase commits on its own green, so the cheapest contingency is to stop at the last green
phase: phases 1-3 leave only private helpers and one new public rule in a single module, and
nothing downstream depends on them until phase 4. If the rule's assembly cannot be closed
(phases 1-3), the correct outcome is a `[BLOCKED]` phase reporting the goal state reached, with
the earlier phases' committed primitives left in place — `nextDual` is independently useful and
the library lacks it. Never substitute a `sorry`, a new axiom, or a weakened restatement of a
pinned Challenge statement.

If a committed phase must actually be reverted, take a durable checkpoint first with
`bash .claude/scripts/git-snapshot.sh 950 --no-revert`, then revert the specific commit. A
reverting rollback (`git-snapshot.sh 950` in its default form, followed by the destructive
command) belongs only to a genuine rollback scenario — see `context/contracts/recovery.md`'s
rollback rung for the invocation shape and its out-of-scope override flag.
