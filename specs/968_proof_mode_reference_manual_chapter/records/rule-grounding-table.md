# Rule-grounding table for the proof-mode reference-manual chapter

**Supersession notice.** This record supersedes
`specs/968_proof_mode_reference_manual_chapter/reports/01_proof-mode-reference-manual-chapter.md`'s
Finding 3 table. That table names `universalKeep`/`existentialKeep`, which do not exist anywhere
in the tree; attributes `alwaysPast`, `alwaysMp`, `sometimesCases`, `forwardInvariantRule`,
`untilInductionRule`, `denseAllFuture`, `priorUGap` to family modules that do not contain them
(they are per-calculus wrapper names in `FormalSystem/Theorems/ProofMode/Instances/TM.lean`, not
declarations of the family modules themselves); and uses frame-class interface names
(`Discrete`/`DenseStep`/`RTime`) that collide with this project's actual, differently-scoped
names `TemporalDiscrete`/`TemporalDense`/`TemporalRealTime` (with `DenseStep` and `RTimeStep` as
the per-direction *structures* inside them, not the capability classes themselves). No later
phase of this task may cite that report table. Every row below is checked against live,
non-`Boneyard` Lean source at this task's starting commit (`27d549607`) and re-confirmed by grep
before the chapter closes (Phase 6).

**Why a generic declaration, not a per-calculus wrapper, is the grounding cited.** Per
`records/proof-mode-architecture.md`'s "one scheme, used six times" and its fifth principle
("each rule is proved once"), every rule below is proved exactly once, over an interface class or
a bundle given as a parameter, in a family or frame-class module under
`FormalSystem/Theorems/ProofMode/`. TM's and TM⁺'s own per-calculus names
(`FormalSystem/Theorems/ProofMode/Instances/TM.lean`, `Instances/Plus.lean`) are one-line
wrappers over these, not a second proof, so the chapter's "named declaration under
`FormalSystem/Theorems/ProofMode/`" obligation is discharged by the generic declaration itself —
the wrapper is mentioned only where the architecture record's own siting narrative makes it the
clearer anchor (the `Instances/` directory is itself under `FormalSystem/Theorems/ProofMode/`, so
either citation satisfies the dispatch's literal path requirement).

## Three tiers and scope safety (grounding, not a rule table)

| Item | Declaration(s) | Module | Notes |
|---|---|---|---|
| Views tier boundary | `lunfold`/`lfold`, `register_lview_sig` | `FormalSystem/Automation/ProofMode/` (views tier; outside this chapter's own module scope, cited only to state the boundary) | Formula equalities only; no axiom, rule, context, or frame class |
| Context substitution | `substContext` (field) | `FormalSystem/Theorems/ProofMode/Boolean.lean`, `class Boolean` | `∀ {fc} {Γ Δ} {A}, D fc Δ A → (∀ ψ, ψ ∈ Δ → D fc Γ ψ) → D fc Γ A` |
| Context inclusion lemmas | `context_refl`, `context_nil`, `context_cons`, `context_weaken_head` | `FormalSystem/Theorems/ProofMode/Boolean.lean` | `{α : Type}`-generic, used to build checked inclusions |
| Scope-lifting combinator | `ctxLift` | `FormalSystem/Theorems/ProofMode/Boolean.lean` | The one recursion `Modal.scopeIntro`, `Temporal.scopeIntro`, `Temporal.alwaysIntro` and `Temporal.reflectAll` are each one application of |
| Scope-safety reader-facing statement | prose at `docs/user-guide/derivation-proof-mode.md` ("Selecting what a scope captures"); `lstate`/`lstate full` | `docs/user-guide/derivation-proof-mode.md`, `docs/user-guide/proof-mode/goal-display.md` | "The source contexts of outer Lean locals remain in their types: `lexact` and `lapply` reject unavailable assumptions inside a new scope." `lstate` marks a differing context `(+N)` |

## Congruence (logical rewriting) grounding

| Item | Declaration(s) | Module | Notes |
|---|---|---|---|
| Generic position | `Step` (`wrap`, `demand`, `flips`, `transfer`, `demandMono`) | `FormalSystem/Theorems/ProofMode/Congruence/Basic.lean` | The `flips` field is the polarity bit |
| Closed implication kit | `Kit` (`refl`, `trans`) | `Congruence/Basic.lean` | Carried so composition needs no signature-level implication axiom beyond `[HasImp L]` |
| Composition | `Step.comp`, `Step.identity` | `Congruence/Basic.lean` | Demands nest outermost first; polarity is `outer.flips ^^ inner.flips` |
| Modal body congruence | `NecessityRules`, `Step.necessity`, `Necessity.toStep` | `Congruence/Modal.lean`, `FormalSystem/Theorems/ProofMode/Modal.lean` | Instances `tmBox`, `plusBox`, `plusStability` in `Congruence/Modal.lean` |
| S5 further members | `NecessityS5`, `Necessity.toS5` | `Congruence/Modal.lean`, `Modal.lean` | 4 and 5 as closed schemata, projected from `Necessity` |
| Temporal body/guard/event congruence | `Tense.toStep`, `StrictTense.guardStep`, `StrictTense.eventStep` | `FormalSystem/Theorems/ProofMode/Temporal.lean` | Instances `tmFuture`/`tmPast`/`tmUntilGuard`/`tmUntilEvent`/`tmSinceGuard`/`tmSinceEvent` in `Congruence/Temporal.lean` |
| One-step (Next/Previous) congruence | `DiscreteStep.toStep` | `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` | Narrow demand `X`/`Y`; the wide route is `StrictTense.eventStep` at guard `⊥` |
| Boolean implication positions | `tmImpLeft` (`flips := true`), `tmImpRight` (`flips := false`) | `Congruence/Boolean.lean` | Representative antitone/monotone pair |

## Operator families, interactions and frame-class rules

Every "Declaration" cell is a declaration that resolves by grep under `FormalSystem/`
(non-`Boneyard`), checked at this record's authoring time.

### Boolean family (`FormalSystem/Theorems/ProofMode/Boolean.lean`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| Assumption | `assumption` (field of `Boolean`) | `Base` |
| Modus ponens | `modusPonens` (field) | `Base` |
| Weakening | `weakening` (field) | `Base` |
| Cut | `cutIn` | `Base` |
| Conjunction introduction | `conjIntro` | `Base` |
| Conjunction elimination (left/right) | `conjElimL`, `conjElimR` (need `[ConjElim L D]`) | `Base` |
| Deduction theorem, disjunction elimination | `BooleanTransform.deduction`, `BooleanTransform.orElim` | `Base` (classical: `[propext, Classical.choice, Quot.sound]`) |

### Modal family (`FormalSystem/Theorems/ProofMode/Modal.lean`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| Generalized K (scope introduction) | `Modal.scopeIntro` | `Base` |
| T (necessity elimination) | `Modal.necElim` | `Base` |
| 4 as a scope-carrying rule (S5-aware scope) | `Modal.necKeep` | `Base` |
| 5 as a scope-carrying rule (S5-aware scope) | `Modal.dualKeep` | `Base` |
| Dual (possibility) introduction | `Modal.dualIntro` | `Base` |
| Dual (possibility) consequence | `Modal.dualConsequence` | `Base` |
| Bridge rule (`□ → ⊡` inclusion, a language with both operators) | `stabFromBox`, field `Stability.fromBox` | `Base` |

### Temporal family (`FormalSystem/Theorems/ProofMode/Temporal.lean`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| Generalized K (scope introduction, `G`/`H`) | `Temporal.scopeIntro` | `Base` |
| Scoped modus ponens (K distribution, contextual) | `Temporal.scopeMp` | `Base` |
| Temporal 4 (scope-carrying) | `Temporal.allKeep` | `Base` |
| Eventuality consequence | `Temporal.evConsequence` | `Base` |
| Temporal bind | `Temporal.evBind` | `Base` |
| Guard monotonicity (Until/Since) | `Temporal.strictGuard` | `Base` |
| Event monotonicity (Until/Since) | `Temporal.strictEvent` | `Base` |
| Until/Since introduction | `Temporal.strictIntro` | `Base` |
| Whole-judgment time reflection | `Temporal.reflectAll`, `Temporal.reflectBack` | `Base` |
| Always: scope introduction | `Temporal.alwaysIntro` | `Base` |
| Always: scoped modus ponens | `Temporal.alwaysScopeMp` | `Base` |
| Always use (past/present/future) | `Temporal.alwaysUsePast`, `Temporal.alwaysUseNow`, `Temporal.alwaysUseFuture` | `Base` |
| Sometimes introduction (now/past/future) | `Temporal.evNow`, `Temporal.evPast`, `Temporal.evFuture` | `Base` |
| Sometimes three-way case elimination | `Temporal.evCases` | `Base` |
| Linearity case interface (eventuality pair) | `TemporalLinear` fields `futureCases`, `pastCases` | `Base`, requires `[TemporalLinear L D]` (linear time) |
| Linearity case interface (Until/Since pair) | `TemporalLinear` fields `untilCases`, `sinceCases` | `Base`, requires `[TemporalLinear L D]` |

### Modal with Boolean (`ModalBoolean.lean`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| K as a formula | `necKFormula` | `Base` |
| Duality (defining equivalence) | `dualDefEquiv` | `Base` |
| Dual introduction as a formula | `dualIntroFormula` | `Base` |
| Distribution over conjunction | `ModalBoolean.necConjEquiv` (needs `[ConjElim L D]`) | `Base` |
| Distribution over disjunction (dual) | `ModalBoolean.dualDisjEquiv` | `Base` |
| State-local collapse (`dual(op A) ↔ op A`) | `ModalBoolean.dualNecCollapse` | `Base` |

### Temporal with Boolean (`TemporalBoolean.lean`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| Connecting schemata (primitive, a language supplies) | `Connect` (`toPastEv`, `toFutureEv`) | `Base` |
| Conjoined eventuality | `TemporalBoolean.evAnd`, `evAndFormula` | `Base` |
| Scoped implication transitivity | `scopeImpTrans` | `Base` |
| Progress composition | `TemporalBoolean.progressCompose` | `Base` |
| Leads-to (current) consequence | `TemporalBoolean.leadsToConseq` | `Base` |
| Leads-to composition | `TemporalBoolean.leadsToCompose` | `Base` |
| Progress (persistent leads-to) consequence | `TemporalBoolean.progressConseq` | `Base` |
| Progress finite-case composition | `TemporalBoolean.progressDisj` | `Base` |
| Connecting rules (forward/backward) | `connectForward`, `connectBackward` | `Base` |

### Modal with Temporal with Boolean (`ModalTemporalBoolean` class, declared in `TemporalBoolean.lean` — see that file's module docstring for why, C38 of `check-module-invariants.sh`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| Crossing schemata (primitive, a language with the schema supplies) | `Crossing` (`intoFuture`, `intoPast`, `intoAlways`, `underFuture`) | `Base` |
| `□`-fact enters a `G` scope (cross-modal scope) | `ModalTemporalBoolean.necIntoFuture` | `Base` |
| `□`-fact enters an `H` scope (cross-modal scope) | `ModalTemporalBoolean.necIntoPast` | `Base` |
| `□`-fact enters an `△` scope (cross-modal scope) | `ModalTemporalBoolean.necIntoAlways` | `Base` |
| MF as a formula (`⊢ op A → op(G A)`) | `ModalTemporalBoolean.necUnderFutureFormula` | `Base` |
| TF as a formula (`⊢ op A → G(op A)`) | `necIntoFutureFormula` | `Base` |
| TR as a formula (`⊢ op A → H(op A)`) | `ModalTemporalBoolean.necIntoPastFormula` | `Base` |
| Reach-through (`⊢ op A → G A`) | `ModalTemporalBoolean.necToFuture` | `Base` |
| Reach-through, past mirror (`⊢ op A → H A`) | `ModalTemporalBoolean.necToPast` | `Base` |

### Integer-time (`TemporalZTime.lean`, capability class `TemporalDiscrete`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| One-step K distribution (Next/Previous distribution) | `Discrete.stepK` | `Base` (closed schema; applied at `ZTime` below) |
| Closed necessitation at the adjacent point | `Discrete.stepNecessitation` | `FrameClass.ZTime ≤ fc` |
| Shifted-context lifting | `Discrete.generalizedStepK` | `FrameClass.ZTime ≤ fc` |
| Round trip (`prevNext`) | `Discrete.roundTrip` | `Base` |
| One-step duality (`¬Xφ → X¬φ`) | `Discrete.stepDual` | `FrameClass.ZTime ≤ fc` |
| Backward induction (Z1, applied) | `Discrete.backwardInduction` | `FrameClass.ZTime ≤ fc` |
| One-step contraction | `Discrete.contractRule` | `Base` |
| One-step expansion | `Discrete.expandCases` | `FrameClass.ZTime ≤ fc` |
| Adjacent-point persistence | `Discrete.stepOfAll` | `Base` |
| Adjacent-point persistence under temporal 4 | `Discrete.stepKeep` | `FrameClass.ZTime ≤ fc` |
| Ordinary (forward/past) invariance | `Discrete.invariant`, `Discrete.invariantOfInduction` | `FrameClass.ZTime ≤ fc` |
| Generalizing Until/Since induction | `Discrete.inductionRule`, `Discrete.induction` | `FrameClass.ZTime ≤ fc` |

Both directions (future "Next"/past "Previous") are the *same* declarations above, instantiated
at the future and the past `DiscreteStep` bundles; per the module's own docstring, reflection is
no longer the mirror mechanism at the rule layer.

### Dense-time (`TemporalDense.lean`, capability class `TemporalDense`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| DN (density) and its past mirror | `Dense.allCollapse` | `FrameClass.Dense ≤ fc` |

### Real-time (`TemporalRTime.lean`, capability class `TemporalRealTime`)

| Rule | Declaration | Frame restriction |
|---|---|---|
| Reynolds gap principle (PU and its past mirror) | `RTime.gapRule` | `FrameClass.RTime ≤ fc` |
| Continuity (CO) | `RTime.continuityRule` | `FrameClass.RTime ≤ fc` |
| Separation (SEP) | `RTime.separationRule` | `FrameClass.RTime ≤ fc` |

## Verification

Every declaration name above was confirmed present by `grep -rn` under `FormalSystem/` (excluding
`Boneyard/`) at this task's starting commit. None of the report's superseded names
(`universalKeep`, `existentialKeep`) appear anywhere in the tree. The chapter cites these names in
the dotted `Namespace.decl` form shown above wherever that exact text already appears as a
call-site literal elsewhere in the Lean source (verified case by case at Phase 6 against
`scripts/typst-sync-check.sh` Check 1's literal scan), and in bare form (`Step`, `NecessityRules`,
`Discrete`, `DenseStep`, `RTimeStep`, `Tense`, `StrictTense`, `Always`, `Connect`, `Crossing`,
`Necessity`, `Stability`, `TemporalDiscrete`, `TemporalDense`, `TemporalRealTime`,
`TemporalLinear`, `TemporalAlways`, `ModalBoolean`, `TemporalBoolean`, `ModalTemporalBoolean`)
where the bare identifier itself resolves trivially by literal scan.

No dispatch-named rule item failed to ground. The architecture record's own "Open decisions"
section reads "None" at this task's starting commit, so there is no open architectural decision
to carry into the chapter's `== Open Questions` section; that section instead carries the known
tactic-reach gaps recorded in `docs/development/proof-mode-adequacy-temporal.md`'s "Missing rules"
list (items 1, 4, 5 and 9 are the ones that bear on a rule this chapter states rather than on a
tactic-elaboration detail).
