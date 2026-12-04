# Derivation proof mode

Named, compositional tactics for native TM and TM⁺ derivations. Import the sibling
[`ProofMode.lean`](../ProofMode.lean) aggregator; ordinary Lean tactics remain available.

## Modules

The shared formula planner and named views live in [Formulas and tactics](../../Tactic/README.md).

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Automation/ProofMode -->
| File | Lines | Description |
|------|------:|-------------|
| `Boolean.lean` | 512 | Named assumptions, opaque application, cut, and propositional branches |
| `Carrying.lean` | 149 | Carrying table (`CarryRule`, `carryRules`, `carryRule?`, `carriedFacts`): one rule per source-operator/target-scope pair, shared by the scope tactics' `keeping` clause |
| `Close.lean` | 359 | Propositional leaf closing (`lclose`): assumption discharge, reflective tautology decision, and checked re-weakening |
| `Display.lean` | 147 | Compact goal view (`lstate`, `lstate full`): context elided when defeq to the goal's, a differing context marked with its distinct-formula obstruction count, unenumerable contexts printed verbatim |
| `Frame.lean` | 64 | The one frame-class gate policy (`FrameGateOutcome`, `frameGate`): local-certificate reuse, concrete-tag decision and abstract-tag exposure, classified rather than reported, so each family owns its own wording |
| `Liveness.lean` | 357 | <!-- TODO: add description --> |
| `Meta.lean` | 428 | Native judgment recognition and checked context adaptation |
| `Modal.lean` | 351 | Necessity, stability, and possibility scopes |
| `ModalBoolean.lean` | 21 | Preferred orientations for explicit simplifier rules |
| `Rewriting.lean` | 615 | Role/polarity-aware checked rewriting with explicit scope evidence |
| `RuleRegistry.lean` | 65 | Validated native schema registration and fixed simp orientations |
| `Simplification.lean` | 166 | Deterministic bounded normalization with decrease guards and rollback |
| `Temporal.lean` | 688 | Future/past scopes, eventuality composition and advance, the integer-time gate, Until/Since mapping and monotonicity, whole-judgment time reflection, and linearity case analysis |
| `TemporalBoolean.lean` | 167 | Strict leads-to composition |
| `TemporalDense.lean` | 81 | `ldense future`/`past`: density (DN) and its past mirror, goal-directed, with the Dense certificate reused, decided or exposed |
| `TemporalRTime.lean` | 171 | `lcontinuity`, `luntil gap`, `lsince gap` and `lseparate`: Reynolds continuity, the two gap principles and separation, goal-directed, with the RTime certificate reused, decided or exposed |
| `TemporalZTime.lean` | 259 | Adjacent Until and Since expansion, contraction and induction; Next/Previous scopes, invariance, and `linduction`, with the ZTime certificate reused or decided rather than always explicit |
<!-- END GENERATED -->

## Module inventory

One short paragraph per module, naming the tactic groups it holds. The generated table above is
the authority on what exists; this section is the authority on what each file is for. Family
modules are named by `records/proof-mode-architecture.md`'s scheme; the rest is infrastructure,
which carries no family name because its statements name no operator.

**`Boolean.lean`.** The nine Boolean-family tactics: `lstart`, `lintro`, `lexact`, `lapply`,
`lhave`, `lsplit`, `lcases`, `lleft`, `lright`.

**`Modal.lean`.** `lmodal_intro` (necessity, possibility, and the TM⁺ settled forms),
`lmodal_use` and `lmodal_cases`, plus the shared `ltemporal_intro` syntax declaration. It also
holds `Scope` and `Scope.rule`, the enumeration of the scopes a tactic can enter — `.necessity`,
`.settled`, `.future`, `.past` and `.always`, the last mapping to `generalizedAlwaysK` in both
languages. Also the modal `keeping` path: `lmodal_intro necessity`/`settled` and `lmodal_cases` take a
`keeping [...]` clause that carries a `□`, `◇`, `⊡` or `⟐` fact into the body intact, through
`Carrying.lean`'s table, with `using` stripping unchanged as the default.

**`Temporal.lean`.** `ltemporal_intro`'s future, past and `△` elaboration, `ltemporal_use`,
`ltemporal_cases`, `ladvance`, `ltime_reflect`, the guard and event forms of `luntil` and
`lsince`, and the `lsometimes` family. The direction a scope tactic enters is now a `Scope`
rather than a `Bool`: `futureOrPast` returns `.future`, `.past` or `.always`, and
`introduceKeeping` takes that `Scope` directly. `lsometimes` is its own family rather than an
`ltemporal_cases` arm, because a `▽` fact opens three body goals where an `F`/`P` eventuality
opens one; its elimination wraps each body goal in the deduction theorem before
`sometimesCases` receives it, in the shape `lcases` uses for a disjunction. `llinearity cases`
is in the same family: it reads a pair of same-shape temporal facts, selects one of the four
fields of the `TemporalLinear` class in
[`FormalSystem/Theorems/ProofMode/TemporalLinearity.lean`](../../Theorems/ProofMode/TemporalLinearity.lean)
by the pair's operator, resolves that field from the goal's OWN instance — there is no TM⁺ mirror
module and no name pair — and opens three body goals in CN's order — together, first witness earlier,
second witness earlier — whatever order the underlying schema carries. Its shape probe tries
`someFuture` and `somePast` BEFORE `untl` and `snce`, which is load-bearing rather than
incidental: `Fφ` is `U(⊤, φ)` definitionally, so an eventuality fact also matches `untl` with
guard `⊤`. Its two fact positions are parsed at `max` precedence, because two adjacent term
positions at the default precedence parse as a single application.

**`TemporalBoolean.lean`.** `lprogress` and its `cases`, `consequence` and `trans` forms: strict
leads-to composition.

**`TemporalZTime.lean`.** Every tactic gated on an integer-time certificate or paired with one:
`luntil`/`lsince` `contract`, `expand` and `induction`, `lstep`, `linvariant` and `linduction`.
`luntil induction` / `lsince induction` apply the generalizing Until/Since induction rule, of
which `linvariant` is the instance `g := ⊤, e := ¬A, C := ¬A`; `linduction` keeps its separate
meaning, the discrete backward-induction schema Z1.

**`Liveness.lean`.** The present-inclusive leads-to family: `lleadsto` with its `refl`,
`of_imp`, `of_strict using`, `trans using`, `cases` and `consequence using` forms, plus
`linvariant weak future`/`past` and `lprogress wf using [...]`. Leads-to here is
`A ↝ B := G'(A → F'B)` over the present-inclusive operators `G'A = A ∧ G A` and `F'A = A ∨ F A`,
which is what makes reflexivity and implication-to-leads-to available at all — both are false for
the strict `G(A → F B)` that `TemporalBoolean.lean`'s `lprogress` composes. The strict layer is
not duplicated: `lleadsto of_strict` is the bridge to it, taking the persistent guarantee together
with its present instance. `lprogress wf` is the FINITE-FAMILY well-founded progress rule over a
head-greatest family, the only form the quantifier-free object language admits.

Two of its own notes. The direction word of `linvariant weak` is refused at the PARSER rather
than by a reader, because a reader would carry the same message template as
`TemporalZTime.lean`'s own direction reader, whose untagged coverage credit depends on that
template fullmatching exactly one site. And `leadsToRefl` and `wfProgress` are applied through
`mkAppOptM` with the frame supplied rather than `mkAppM`: the first has no premise and the
second's premise bundle is `PUnit.unit` at the empty family, so in both cases nothing else
determines the implicit frame class.

Its tactic-level residual is recorded in
[`docs/user-guide/proof-mode/liveness.md`](../../../docs/user-guide/proof-mode/liveness.md):
the rules it applies take the `¬F¬A → G A` duality as an explicit hypothesis and so hold at every
frame class, while the tactics project it from `DiscreteStep.allOfNotEv` and are therefore gated
on the calculus having integer-time data. The instance is what is needed, not a frame
certificate, so only `linvariant weak` takes the integer-time gate.

**`TemporalDense.lean`.** `ldense future` and `ldense past`: density (DN) and its past mirror,
each reading its own universal layer off the goal and leaving the doubled premise. Both are gated
on a `FrameClass.Dense ≤ fc` certificate through `denseGate`, which is a wrapper over
`Frame.lean`'s one policy carrying this family's own wording on each refusal.

**`TemporalRTime.lean`.** `lcontinuity`, `luntil gap`, `lsince gap` and `lseparate`: Reynolds
continuity (CO), the two gap principles (PU and its past mirror) and separation (SEP). All four
are goal-directed with no term argument — `lseparate` reads `φ` through the goal's
`K⁺`, `∧`, `K⁺` layering, factored into one `Option`-valued helper so a goal failing at any
layer reaches a single diagnostic site. All four are gated on a `FrameClass.RTime ≤ fc`
certificate through `realTimeGate`, the second wrapper over `Frame.lean`'s one policy.

**`Frame.lean`.** Infrastructure: `FrameGateOutcome` and `frameGate`, the single local-certificate
policy that `integerTimeGate`, `denseGate` and `realTimeGate` all read. It classifies rather than
reports — resolved certificate, undetermined frame class, incompatible concrete tag, opaque
resolver failure — so every message stays in the calling family's own gate wrapper and no
diagnostic site moves when the policy changes.

**`ModalBoolean.lean`.** The preferred orientations registered for the explicit simplifier rules.

**`Meta.lean`.** Infrastructure: native judgment recognition, checked context adaptation, and the
helpers every tactic above shares, including `operatorSymbol`, the table that renders an operator
name in a diagnostic (`△` for `always` and `▽` for `sometimes`, so a rejection reads "into the `△`
scope" rather than "into the always scope"). Not a family module.

**`Close.lean`.** Infrastructure: `lclose`, which closes a leaf whose remaining content is
propositional. It discharges the goal's enumerable object assumptions into an implication chain,
reifies that chain's implication/`⊥` skeleton into a closed `PropForm`, decides tautologyhood
with the kernel, and rebuilds the verdict as native derivation data — `tautologyDerivableFc'`,
`DerivationTree.weakening` back into the goal's context, and one `DerivationTree.modus_ponens`
per discharged assumption. `□`, `Until` and `Since` subformulas are reified as opaque variables,
so a leaf needing a modal or temporal step is refused rather than half-proved, as is a leaf above
the reified-leaf ceiling. A TM⁺ goal is refused through a different mechanism: the reflective
transfer is the single field of the `PropositionalClosure` capability class, only TM declares an
instance, and the elaborator catches the synthesis failure and names the goal's own calculus.
Not a family module: its statements name no operator.

**`Display.lean`.** Infrastructure: `lstate` and `lstate full`, a read-only compact view of the
current native goal. One row per judgment-typed local in the goal's own language and at a frame
class defeq to the goal's, then the goal row. A row's object context is elided exactly when it is
defeq to the goal's; a differing one is marked `(+N)`, where N is the number of distinct formulas
in the source context with no defeq match in the goal's — the set `Meta.lean`'s `inclusionProof`
would have to weaken in, so N is the reason `lexact` or `lapply` rejects that hypothesis in the
current scope. Counting is over distinct formulas because that inclusion is a `List.Subset`.
`lstate full` prints those source contexts verbatim instead of their counts, and a context
`contextEntries` cannot enumerate prints verbatim under both arms rather than as a `(+0)` that
would assert that nothing blocks a hypothesis which is in fact unusable. The module raises no
diagnostic of its own, refusing a non-judgment goal through `requireJudgment`, and builds no
derivation term at all. Not a family module: its statements name no operator.

**`Carrying.lean`.** Infrastructure: the carrying table keyed by source operator and target scope,
shared by every scope tactic's `keeping` clause. It carries both the temporal rows (`G` into
`G`/`X`, `H` into `H`/`Y`) and the modal rows (`□` into `□`, `◇` into `□`, `⊡` into `⊡`, `⟐` into
`⊡`), and the Modal-with-Temporal rows `□` into `G`, `□` into `H` and `□` into `△`, so the one
table now spans that interaction too. A row names ONE generic `rule` plus the `bundle` of the
goal's own instances it is projected from, resolved by `Judgment.carryBundle?`; a bundle the
calculus does not supply comes back `none`, which is how a row available in only one calculus is
skipped — by instance or field absence, never by a language slot. The acceptance gate for a new row is
`Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean`'s `run_meta` row audit, which checks
each row's rule against its own source, target and frame flag in every language the row supplies.

**`Rewriting.lean`.** Infrastructure: `lrewrite`, role- and polarity-aware, with explicit scope
evidence and the finite scope resolver.

**`RuleRegistry.lean`.** Infrastructure: `register_lrewrite`, which validates a closed schema's
telescope and fixes its orientation.

**`Simplification.lean`.** Infrastructure: `lsimp`, deterministic bounded normalization with
decrease guards and rollback.

The elaborators use the [pure derivation rules](../../Theorems/ProofMode/README.md).
Named proofs retain their source object contexts; changing scope requires a checked rule.
Use explicit `using [...]` to keep reusable proofs independent of unrelated outer assumptions.

See the [usage guide](../../../docs/user-guide/derivation-proof-mode.md) and
[examples](../../../Tests/BimodalTest/Automation/ProofModeTest.lean).

## Language reach, and the tactic-level residual

The pure-rule layer has instances for five calculi; the per-language accounting is
[`docs/user-guide/proof-mode/languages.md`](../../../docs/user-guide/proof-mode/languages.md).
The elaborators here do **not** yet follow it to a non-TM calculus. `Judgment.language` in
`Meta.lean` is transitional and scheduled for deletion, as its own docstring records: a goal in a
third calculus passes the structural judgment reader but that accessor reports it as TM, and 106
sites across 10 modules in this directory still read it. Its replacements already sit beside it —
`Judgment.booleanInstance` resolves the goal's own interface instance and `Judgment.languageName`
reads the display name off that instance — so what remains is migrating those call sites. Until
then a TM⁻, TM⋆ or TM▷ goal is served by applying the interface rules directly, as
`Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` does.

*Last verified: 2026-12-03*
