# Implementation Summary: Task #952

- **Task**: 952 - Proof mode: abstract the frontend over a proof-mode interface
- **Status**: [IN PROGRESS]
- **Started**: 2026-11-30T05:12:00Z
- **Completed**: 2026-11-30T00:55:00Z
- **Effort**: ~6 hours of dispatch time across four dispatches; 10 of the plan's 15 phases complete and Phase 11 BLOCKED, ~18 of 29 planned hours
- **Dependencies**: 948, 951, 963, 964, 969, 977 (all completed)
- **Artifacts**: plans/01_abstract-frontend-interface.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Phases 1 through 10 of the proof-mode interface abstraction are implemented, verified and
committed: the **whole Theorems side is complete**. Eight interface bundles and six classes
exist — `Boolean`, `Modal`, `Temporal`, `ModalBoolean`, `TemporalBoolean`,
`ModalTemporalBoolean`, plus the three frame-class interfaces `DiscreteStep`/`Discrete`,
`DenseStep` and `RTimeStep`/`RTime` — with TM and TM⁺ as instances of every one of them and each
pure rule proved exactly once over an operator or direction given as a parameter. All nine TM⁺
rule-copy modules are now reduced to one-line instantiations with every proof body and every
schema-transfer helper deleted. The nine-file `Plus*.lean` total is **1368 lines, down from 1613**
at the starting commit. The full `lake build` and the whole acceptance suite are green, and the
suite still passes BYTE-UNCHANGED: neither of the two pre-authorized re-pins has been consumed,
and all fifty of C2's pinned axiom sets still match baseline.

**Phase 11 is `[BLOCKED]` on a measured falsification of its own task 3**, and this is the
substantive result of the final dispatch. Routing the elaborator's five NATIVE structural
constructors through the `Boolean` instance — which the plan's Phase 11 prescribes — compiles,
but regresses three pinned axiom rows from `[propext]` to
`[propext, Classical.choice, Quot.sound]`, because a declaration resolved through a class
instance carries every field's axiom cost while the bare inductive constructors it replaces cost
nothing. That is four changed fixtures where the phase permits one, and a regression where D5
pre-authorized only an improvement. The phase was marked `[BLOCKED]` with both candidate routes
costed rather than substituting one unilaterally; the full attempt is preserved and the tree
reverted to the green Phase 10 commit.

Phases 12 through 15 remain, all on the elaborator side, and are unblocked once Phase 11's route
is chosen. Nothing in `FormalSystem/Automation/ProofMode/` is modified at `HEAD`: its
language-identity count is still 228 and the repo-wide `ruleName` count still 91, both unchanged
from the starting commit.

## What Changed

Five commits, one per phase or phase pair (a class and its instances cannot be green
separately, because every call site of a genericized rule needs an instance to resolve):

- `e9bf71fa4` — task 952 phase 1-2: the `Boolean` class, both instances, the instance modules
- `9ef0abb80` — task 952 phase 3-4: the `Modal` class, both instances, `PlusModal.lean` reduced
- `099f84985` — task 952 phase 5-6: the `Temporal` class, both instances, `PlusTemporal.lean`
  and both linearity modules reduced
- `9a467e35f` — task 952 phase 7: the `ModalBoolean` and `TemporalBoolean` interaction classes,
  both instances, `PlusTemporalBoolean.lean` reduced
- `8b43e8b2d` — task 952 phase 8: the `ModalTemporalBoolean` interaction with its scope rules
- `943d14a08` — task 952 phase 9: the `DiscreteStep`/`Discrete` interface and 16 ZTime rules
  proved once over a direction parameter; `PlusTemporalZTime.lean` reduced
- `4989f8bed` — task 952 phase 10: the `DenseStep` and `RTimeStep`/`RTime` interfaces;
  `PlusTemporalDense.lean` and `PlusTemporalRTime.lean` reduced; the Theorems side complete
  stated first, both rule-name modules reduced

### The interface, module by module

- `FormalSystem/Theorems/ProofMode/Boolean.lean` — the `Boolean` class (14 fields), the sibling
  `ConjElim` capability class, the generic Boolean rules, `ctxLift` (the one context-lifting
  recursion every scope-introduction rule in every family is built from), the congruence
  kernel's implication kit read off the class, and the closed propositional schemata the
  interaction families necessitate (`efq`, `mpFormula`, `impTransFormula`, `orIntroLeft`,
  `orIntroRight`, `casesFormula`).
- `FormalSystem/Theorems/ProofMode/Modal.lean` — `Necessity` (an operator plus K, necessitation,
  T, 4 and 5), the `Stability` bundle, the `Modal` class, and seven generic rules over the
  operator parameter. Three operators — TM's `□`, TM⁺'s `□`, TM⁺'s `⊡` — served by one proof
  each.
- `FormalSystem/Theorems/ProofMode/Temporal.lean` — `Tense` (one direction), `StrictTense`
  (Until or Since, held as `Option`), `Reflection` (time reflection), `Always` (`△`/`▽`), the
  `Temporal` class, and fifteen generic rules. The future and past halves are two values of one
  structure, so every direction-symmetric rule is one declaration.
- `FormalSystem/Theorems/ProofMode/ModalBoolean.lean` — the `ModalBoolean` class (no field) and
  six closed equivalences over the operator parameter, including a generic S5 state-local
  collapse and a generic dual-over-disjunction distribution.
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` — the `TemporalBoolean` class with its
  `Connect` bundle, eight generic rules over the direction parameter, and (sited here by a gate
  constraint recorded below) the `Crossing` bundle, the `ModalTemporalBoolean` class and its
  five generic rules.
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean`, `Instances/Plus.lean` — every instance
  and every per-language value, plus TM's and TM⁺'s registered rewrite seeds. A further language
  adds a module here and changes no family module.
- `FormalSystem/Theorems/ProofMode/Instances.lean` — the measurement that the abstraction is
  real: one generic declaration applied at both calculi through one code path, for conjunction
  elimination, cut, three necessity scopes and four tense scopes, plus the instance-absence
  facts (`Modal.stability = none` at TM).
- `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` — the four TM linearity rules as
  one-line applications of `Temporal.linearCasesR`/`linearCasesL`, the nested three-way
  elimination written once per association.
- Reduced to one-line instantiations, every proof body and every transfer helper deleted:
  `PlusModal.lean`, `PlusTemporal.lean`, `PlusTemporalLinearity.lean`,
  `PlusTemporalBoolean.lean`, `PlusModalTemporalBoolean.lean`, and TM's own per-language names
  moved into the instance modules.

### Measured duplication removal

The nine `Plus*.lean` rule-copy modules total **1429 lines, against 1613 at the starting commit
`3e96e5a35`** — a 184-line reduction with three of the nine (`PlusTemporalZTime.lean`,
`PlusTemporalDense.lean`, `PlusTemporalRTime.lean`, 429 lines between them) still untouched.
Code-level `ofTMSubst` calls survive only in `PlusRules.lean` (the TM⁺ plumbing module, which
keeps them by design) and in those three unreduced modules; in all six reduced modules the only
remaining occurrence is a docstring sentence recording that the transfers are gone.

## Decisions

- **Bundles, not flat field lists.** Each family carries its content as structures taking the
  operator or direction as a field (`Necessity`, `Tense`, `StrictTense`, `Always`, `Connect`,
  `Crossing`). This is what makes one proof serve three necessity operators and both temporal
  directions, and it is also what keeps axiom profiles tight — see Impacts.
- **Optional bundles realise "a language is an instance of the classes for the operators it
  has".** TM supplies `stability := none`; a tense-primitive language would supply
  `strictFuture := none`; neither calculus supplies a `⊡` `Crossing`. In each case the rules
  over the absent bundle are unreachable BY CONSTRUCTION, with no elaborator-level exception.
- **`ConjElim` stays a sibling class.** Measured: its two closed conjunction-elimination
  schemata are the only Boolean-family suppliers in this project that reach `Classical.choice`,
  and putting them in `Boolean` made TM⁺'s modal carrying rules classical through a field they
  never touch.
- **`Temporal.linearCasesR`/`linearCasesL`, two associations, eight call sites.** The four
  linearity sources disagree on both disjunct order and association, so the case-analysis proof
  is written once per association and each per-language rule passes its own source's disjuncts
  in that source's own order. The order permutation is visible as the argument order of a single
  application rather than buried in a proof body.
- **The `⊡` and perpetuity content of Phase 8 was deliberately NOT written.** No
  `⊡`-into-temporal-scope schema and no perpetuity principle exists in either calculus, and the
  task description forbids designing the interface ahead of the rule set. The mechanism is in
  place instead: a language that gains one supplies a second `Crossing` in its own instance
  module and reaches all five rules with no further proof.

- **Every frame-class rule is stated once over a DIRECTION, not once per direction.** The three
  frame-class interfaces replaced a pattern where the future rule was proved and the past one
  mirrored onto it by native time reflection — twice over, once per language. Reflection is no
  longer the mirror mechanism at the rule layer: instantiating at the past bundle is. Reflection
  now does its remaining work once per FIELD, inside each language's past bundle, rather than
  once per rule.
- **A principle goes in the per-direction bundle only if it is direction-symmetric.** `gap` and
  `density` are, so each is one declaration reaching both halves. `continuity` names `△` and
  both directions at once and `separation` names both halves' definable operators in one
  conclusion, so both are whole-language fields with no per-direction form. `DiscreteStep`
  additionally names the OPPOSITE direction's strict bundle, because enrichment genuinely
  crosses directions.
- **`Tense` carries no duality link, and the ZTime chain needs one twice.** The class supplies
  `ev` rather than deriving it, so `all` and `ev` are formally unrelated. `allOfNotEv` had to
  become a `DiscreteStep` field (both languages supply `identity`, `allFuture A` being literally
  `¬F¬A`); `evToStrict` did not, being derivable from `introRule` at `g := ⊤` plus `nec` at the
  closed theorem `⊤`.
- **TM⁺ turned out to be native in more fields than the plan assumed.** `prior_UZ`,
  `enrichment_until`, `enrichment_since`, `prior_U_gap` and `sep` are all TM⁺ PRIMITIVES, and
  TM⁺'s past-direction counterparts — past UZ, past Z1, past DN, past gap — are its own native
  time reflections rather than TM transfers. This moved field supply from transfer to native in
  five places and **moved no pinned axiom row**, which C2 confirms.

## Plan Deviations

Every deviation is annotated inline on its own plan checklist item. The substantive ones from
this dispatch (Phases 5-8):

- **Phase 7 edited `Boolean.lean`**, which is not in its declared file list. The closed
  propositional schemata the scoped compositions necessitate are needed by both
  `ModalBoolean.lean` and `TemporalBoolean.lean`, which are import siblings; stating them in
  either would have duplicated them, directly against the task's own proved-once goal.
- **Phase 7 sited TM's twelve `TemporalBoolean` rule names and TM⁺'s five registered rewrite
  seeds in the instance modules**, beside the instances, because the interaction modules must
  stay importable BY `Instances/`. The registration file reaches the seeds through
  `RuleRegistry -> Rewriting -> Meta -> Instances`, so no elaborator edit was needed.
- **Phase 8 sited `Crossing` and `class ModalTemporalBoolean` at the end of
  `TemporalBoolean.lean`** rather than in `ModalTemporalBoolean.lean`, which gained
  `import ModalBoolean` for it. Forced by a gate: C38 classifies every declaration span in the
  two `ModalTemporalBoolean` modules by its result type and exits 2 on an unclassifiable one, and
  a `structure`/`class` span has no result type. Phase 13 already edits C38's `CANONICAL` list
  and should move the declarations into their own module then.
- **Phase 8 wrote no `⊡` rule and no perpetuity principle**, for the reason recorded under
  Decisions.
- **Phase 6 restored `import PlusModalTemporalBoolean` in `PlusTemporal.lean`** although nothing
  there cites it: `Automation/ProofMode/Carrying.lean`'s only route to
  `boxFutureKeep`/`boxPastKeep`/`boxAlwaysKeep` was that transitive edge, and the phase's
  criterion requires `FormalSystem/Automation/ProofMode/` to stay unedited. Phase 13 should
  re-point Carrying.lean and remove the import.
- **Phase 7/8 renamed one hoisted bundle**: `plusStability` collided with
  `Congruence.plusStability` and failed C23's outer-shadows-inner assertion; it is
  `plusStabilityBundle`.

From this dispatch (Phases 9-11):

- **Phase 9 inverted an import edge and moved TM's 30 ZTime rule names.** The plan's file list is
  not executable as written: generic rules in `TemporalZTime.lean` with the bundle VALUES in
  `Instances/TM.lean` is a cycle, because `TemporalZTime.lean` previously imported
  `Instances/TM.lean` for TM's per-language names. `TemporalZTime.lean` is now generic
  (importing only `Temporal.lean`) and TM's names moved into `Instances/TM.lean`. Both files
  share the namespace `FormalSystem.Theorems.ProofMode`, so every fully-qualified name is
  byte-identical and no elaborator reference changed — confirmed by a green full build and a
  byte-unchanged acceptance suite.
- **Phase 11 is `[BLOCKED]`, not deviated.** Its task 3 cannot be executed as written without
  regressing three pinned axiom rows; both candidate routes are costed in the plan's blocker
  record and neither was applied unilaterally, per `.claude/rules/plan-compliance.md`. The
  attempt also had to touch two files outside Phase 11's declared list as a mechanical
  consequence of the mandated `Judgment` reshape — `Modal.lean`'s `axiom` site, which has no
  `Boolean` field at all, and `Rewriting.lean`'s two compile-time both-languages validators,
  which construct `Judgment` literals. Both edits are in the preserved diff, not at `HEAD`.

## Verification

- Build: **Success.** `lake build` exit 0 and `lake build BimodalTest` exit 0, both through
  `lake-build-guard.sh`, at every phase boundary and at the final state.
- Sorry count: **0** (C3: structural sorry inventory is ZERO across `FormalSystem/`,
  `BimodalTools/` and `BimodalLib/`).
- Vacuous count: **0 introduced.** The repo-wide single-line scan reports 2 hits, both
  pre-existing at the starting commit `3e96e5a35` in files this task never touches, and both
  genuine definitions rather than placeholders:
  `FormalSystem/Examples/TemporalStructures.lean:495` (`intTimeHistory.domain` does hold at every
  `Int`) and `FormalSystem/Semantics/PointTransport.lean:215` (`AnyPoint` IS the total relation).
- Axiom count: **unchanged.** No `axiom` declaration was added. C2's fifty pinned axiom sets all
  match baseline, and C14's pinned-declaration baselines all match.
- Tests: **Passed, byte-unchanged.** All 193 `#guard_msgs` fixtures under
  `Tests/BimodalTest/Automation/ProofMode/` pass with no test file edited; zero of the two
  pre-authorized re-pins (`ErrorTest.lean:312`, `AxiomAuditTest.lean`'s `plusAlwaysCarry`) have
  been consumed. `temporalK`, `alwaysScope`, `plusAlwaysCarry`, `plusModal`, `plusCases` and
  `plusModalKeeping` all re-measured unchanged as each phase's own gate, discharging D5's
  obligation.
- `check-module-invariants.sh` read per-check: C1, C2, C3, C4, C6, C9, C14, C15, C16
  (FormalSystem batch and dupNamespace), C21, C22, C23, C24, **C38** and INV all PASS. Exactly
  two groups fail, both at the Recorded Gate Baseline and both outside every path this task
  touches: C5's same four unresolved module paths (`BimodalLib/INDEX.md` 320/329/334,
  `docs/development/proof-mode-adequacy-perpetuity.md:309`) and C16's same single roots-ceiling
  entry (`NEW 8 BimodalLib BimodalLib.Diagnostics.Emit docBlame`).
- **Phases 9-10 re-measured the same way**, and the Theorems-side headline figure is the
  nine-file `Plus*.lean` total: **1368 lines, down from 1613** at `3e96e5a35`. Phase 9's own
  axiom gate (`discreteStep`) and Phase 10's (C2's fifty pinned sets) both passed unchanged, the
  latter being the load-bearing check for Phase 10 because TM⁺'s real-time field supply moved
  from transfer to native.
- **C38 specifically**, the criterion Phase 8 names: PASS with census `2 file(s), 18 span(s) --
  6 contextual, 12 closed, 0 ignored -- ModalTemporalBoolean.lean 3,
  PlusModalTemporalBoolean.lean 3`. No scope rule's conclusion names a Boolean-family
  connective.
- `scripts/typst-sync-check.sh --fix`: PASS at every phase boundary; `status.typ` regenerated
  and staged in each commit.
- Scoped verification per the dispatch's Batch Gate Deferral directive:
  `verify-touched.sh --task-dir ... <this phase's paths>` was run at each of Phases 6-10,
  returning 84 passed / 4 failed / 10 skipped every time, with the failing SET identical across
  all of them — independent evidence that none of the four is introduced by any phase. **All four failures are pre-existing
  and unrelated to this task**: two (`test-lint-postflight-boundary`, `test-task-lookup-lib`)
  look for files under `agent-system/extensions/core/**`, which does not exist in this
  repository; one (`test-return-meta-status-vocabulary`) reports a repo-level extension-status
  enum gap; one (`test-specs-artifact-corpus`) reports 12 zero-length files, every one a
  `.gitkeep` placeholder under `specs/archive/**`. **The complete gate set was deferred to the
  batch stage rather than independently run**, per the directive.
- Files verified: Yes.

## Impacts

- **Downstream records can now state their rules once.** `proof_mode_instances_other_languages`,
  `proof_mode_leads_to_invariance_library`, `proof_mode_decision_procedure_leaf_closers` and
  `proof_mode_reference_manual_chapter` each depend on this interface; the five classes and the
  six bundle structures are the surface they were waiting for. A further language adds one
  module under `Instances/` and changes no family module.
- **The axiom-profile mechanism is now understood rather than observed.** The join is over the
  BOOLEAN INSTANCE a rule resolves plus the bundles its term carries — not over the family class
  as a whole. `tmFutureTense`, `tmPastTense` and all eight of their suppliers are `[propext]`;
  every TM generic rule is `[propext, Classical.choice, Quot.sound]` because `instBooleanTM`'s
  `deduction` field is `Metalogic.Core.deductionTheorem`; every TM⁺ rule is
  `[propext, Quot.sound]` because `instBooleanPlus`'s is not. That explains the TM⁺/TM asymmetry
  `AxiomAuditTest.lean`'s docstring records, uniformly and for the first time.
- **TM⁺ got measurably lighter in four places**: `diamondDisjIff` and `s5DiamondBox` drop
  `Classical.choice` (they were transfers of classical TM theorems and are now generic
  derivations), `doubleNegationIff` likewise, and all twelve TM⁺ `TemporalBoolean` names drop it
  (they were transfers of `leadsToConsequenceRule`, which is classical).
- **One honest regression**: TM's twelve `TemporalBoolean` names used to assemble `ctxMp`/`thmIn`
  directly and measured `[propext]`; through the interface they resolve `instBooleanTM` and
  measure the classical set. No pinned row covers them, and nothing can make a TM rule lighter
  than its own Boolean instance, so this is the price of the abstraction rather than a defect.
- **Two gate collisions are now documented** for the phases that will meet them again: C38's
  span matcher (no `structure`/`class` in the two scanned files, and a generic rule's result
  type is classified `ignored` so it cannot supply the census) and C23's outer-shadows-inner
  assertion on per-language DATA names, not only on generic rule names.

## Follow-ups

- **Phase 11's route decision is the blocking next action.** Choose between resolving the five
  native structural constructors from the goal's own derivation head (`Judgment.nativeRule`,
  already written and working in the preserved attempt; axiom-neutral; the route `Modal.lean`'s
  `axiom` site must take regardless, since `axiom` cannot be a generic member) and resolving
  them from the `Boolean` instance while re-pinning three rows heavier. A third route — splitting
  the four structural members into a minimal sibling class, exactly as `ConjElim` was split out
  for this same reason — would preserve both the instance resolution and the `[propext]` tier,
  but edits `Boolean.lean` and so is a plan change. The plan's Phase 11 blocker record costs all
  three. **This does not affect Phases 12-13's plan to resolve the GENERIC rules through
  instance synthesis**, whose axiom cost is already landed and green.
- **The preserved Phase 11 attempt** is at `records/phase-11-attempt.diff` (305 lines, 3 files)
  and in a session `git stash` entry. It already contains the structural `judgment?`, the
  reshaped `Judgment`, both pairing functions deleted, `Judgment.booleanInstance` and
  `Judgment.languageName` (the goal-derived diagnostic name D4 requires), and the measured
  `mkAppOptM` explicit-argument fix for `modusPonens` — whose premise `HasImp.imp A B` does not
  unify against a per-language `imp` on its own. Resuming should start from that diff, not from
  scratch.
- **Phases 12-15**: the three remaining elaborator phases, the leaf-closer capability class with
  its instance-absence diagnostic (which should hang off `Judgment.booleanInstance`), and the
  axiom-audit re-pin with the documentation and the final gate.
- **Phase 13 carries three carried-forward obligations**: re-point
  `Automation/ProofMode/Carrying.lean` and remove `PlusTemporal.lean`'s now-unused
  `PlusModalTemporalBoolean` import; edit C38's `CANONICAL` list when deleting
  `PlusModalTemporalBoolean.lean` (R6); and move `Crossing`/`class ModalTemporalBoolean` out of
  `TemporalBoolean.lean` into their own module once C38's file list is being edited anyway.
- **Phase 13 should also delete `Judgment.language`**, the transitional pure accessor the
  preserved attempt adds. Its `.tm` fallback for an unrecognised calculus is a recorded wart with
  a named successor, not a design choice to keep.
- Neither pre-existing gate failure (C5, C16-roots) is this task's to fix, per the plan's
  Non-Goals.

## References

- `specs/952_proof_mode_abstract_frontend_interface/plans/01_abstract-frontend-interface.md`
- `specs/952_proof_mode_abstract_frontend_interface/reports/01_abstract-frontend-interface.md`
- `specs/952_proof_mode_abstract_frontend_interface/handoffs/phase-2-handoff-20261130T055049Z.md`
- `specs/952_proof_mode_abstract_frontend_interface/handoffs/phase-4-handoff-20261130T063255Z.md`
- `specs/952_proof_mode_abstract_frontend_interface/handoffs/phase-6-handoff-20261130T070631Z.md`
- `specs/952_proof_mode_abstract_frontend_interface/handoffs/phase-7-handoff-20261130T072835Z.md`
- `specs/952_proof_mode_abstract_frontend_interface/handoffs/phase-8-handoff-20261130T074813Z.md`
- `records/proof-mode-architecture.md`, `records/proof-mode.md`
