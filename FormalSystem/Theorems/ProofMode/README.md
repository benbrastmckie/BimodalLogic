# Proof-mode derivation rules

Reusable derivation-producing rules for TM and TM⁺, independent of tactic elaboration.
Import the sibling [`ProofMode.lean`](../ProofMode.lean) aggregator for manual Lean use.

## Modules

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Theorems/ProofMode -->
| File | Lines | Description |
|------|------:|-------------|
| `Boolean.lean` | 443 | Context substitution, cut, conjunction, disjunction, and closed Boolean equivalences |
| `Congruence.lean` | 11 | Imports the generic kernel and the family-specific steps |
| `Instances.lean` | 116 | <!-- TODO: add description --> |
| `Modal.lean` | 195 | Possibility introduction and consequence through necessary implications, and the `□`/`◇` carrying rules |
| `ModalBoolean.lean` | 206 | Closed modal simplification guarantees at TM⁺ arguments |
| `ModalTemporalBoolean.lean` | 82 | TM `□`-into-`G`/`H` carrying rules, MF, TF's time reflection, and the Perpetuity-free reach-through schemata |
| `PlusModal.lean` | 81 | TM⁺ possibility and dual-stability rules, and the `□`/`◇` and `⊡`/`⟐` carrying rules |
| `PlusModalTemporalBoolean.lean` | 100 | TM⁺ `□`-into-`G`/`H` carrying rules, TF and its time reflection, and the checked scope conversions |
| `PlusRules.lean` | 385 | Native TM⁺ deduction, substitution, contextual necessitation, and the family-neutral schema-transfer vocabulary |
| `PlusTemporal.lean` | 189 | Native TM⁺ temporal consequence, bind, Until/Since mapping and introduction, reflection and temporal 4 |
| `PlusTemporalBoolean.lean` | 124 | Transferred TM⁺ conjoined eventualities, progress transitivity, and the leads-to and progress rules |
| `PlusTemporalDense.lean` | 46 | Transferred TM⁺ density (DN) and its past mirror, each retaining the source rule's Dense requirement |
| `PlusTemporalLinearity.lean` | 121 | Native TM⁺ linearity case analysis for eventuality and Until/Since pairs, premise-aligned with the TM module |
| `PlusTemporalRTime.lean` | 67 | Transferred TM⁺ continuity, the two Reynolds gap principles and separation, each retaining the source rule's RTime requirement |
| `PlusTemporalZTime.lean` | 255 | Transferred TM⁺ discrete scope, invariance, backward induction, one-step contraction and expansion, and adjacent persistence |
| `TMRules.lean` | 55 | <!-- TODO: add description --> |
| `Temporal.lean` | 475 | Future/past consequence, bind, Until/Since mapping and introduction, contextual time reflection, temporal 4 and scoped modus ponens |
| `TemporalBoolean.lean` | 354 | Contextual conjoined eventualities, future/past progress transitivity, and the leads-to and progress rules |
| `TemporalDense.lean` | 64 | Density (DN) as a contextual rule and its past mirror, the latter over a private reflection of DN itself |
| `TemporalLinearity.lean` | 136 | Contextual linearity case analysis for eventuality and Until/Since pairs, and the disjunct-order inventory of the four linearity sources |
| `TemporalRTime.lean` | 128 | Continuity (CO), the two Reynolds gap principles (PU and its past mirror) and separation (SEP) as contextual rules |
| `TemporalZTime.lean` | 863 | Shifted contexts, integer-time invariance, backward induction, one-step contraction and expansion, and adjacent persistence |
| `Congruence/` | — | Generic position composition and its Boolean, modal and temporal steps |
| `Instances/` | — | <!-- TODO: add description --> |
<!-- END GENERATED -->

## Module inventory

One short paragraph per module, naming the rule groups it holds. The generated table above is
the authority on what exists; this section is the authority on what each file is for.
`records/proof-mode-architecture.md` fixes the naming scheme: a module is named for the operator
families its statements name, in the order Modal, Temporal, Boolean, with a frame class as a
suffix.

**`Boolean.lean`.** Context inclusion and substitution (`context_refl`, `context_nil`,
`context_cons`, `context_weaken_head`, `substContext`, `nilContextProofs`, `consContextProofs`),
cut, conjunction elimination, disjunction join, and the two closed Boolean equivalences
(`doubleNegationIff`, `conjunctionSelfIff`) the checked rewriter consumes as seeds.

**`Modal.lean`.** Possibility introduction from a current assertion by modal T, and possibility
consequence through a boxed implication. Also the TM carrying rules `boxKeep` and `diamondKeep`
— modal 4 and 5 as scope-carrying rules at the level of judgments, so a `□` fact and a `◇` fact
enter a `□` scope intact rather than stripped — derived through the generic contextual wrappers
`universalKeep` and `existentialKeep` over `Congruence.NecessityS5`.

**`Temporal.lean`.** Every contextual rule whose conclusion is built from the temporal
operators alone, whatever its premises mention: future and past consequence, the two bind rules,
guard and event mapping for Until and Since, whole-judgment time reflection
(`reflectContext`, `reflectGoal`), Until and Since introduction, temporal 4 in both directions
(`futureKeep`, `pastKeep`), and the two scope-distributing modus-ponens rules (`futureMp`,
`pastMp`) that the leads-to rules consume. The `Always and sometimes` section last carries the
`△`/`▽` rules on the same footing — `△` and `▽` join the future and the past and name no modal
operator: the three use rules (`alwaysPast`, `alwaysPresent`, `alwaysFuture`), the scoped
`alwaysMp`, the three introductions (`sometimesIntro`, `sometimesPastIntro`,
`sometimesFutureIntro`) and the three-way `sometimesCases`. It imports nothing from this
directory. The closed schemata it applies are not proof-mode content: they sit in the
derived-theorem layer below, in `FormalSystem/Theorems/TemporalDerived.lean`.

**`TemporalLinearity.lean`.** The four contextual linearity case rules: three-way ordered case
analysis from a pair of same-direction eventualities (`futureLinearityCases`,
`pastLinearityCases`) and from a pair of same-operator Until or Since facts
(`untilLinearityCases`, `sinceLinearityCases`). Each is an elimination whose conclusion is an
arbitrary formula reached from the pair, so every statement names only the temporal operators of
its premises. Its module docstring is the home of the **disjunct-order and association
inventory** of the four linearity sources this directory reaches down to — which of them carries
CN's order, which carries TL's, and which is left- rather than right-associated. It is filed apart
from `Temporal.lean` because it needs `FormalSystem/Theorems/LinearityDerived.lean`, which
`Temporal.lean` does not import.

**`TemporalBoolean.lean`.** The contextual rules whose conclusions name both a temporal
operator and a Boolean connective: the two conjunction rules joining persistence with an
eventuality, future and past progress transitivity, and the strict leads-to family — current and
persistent consequence, transitivity, and finite-case composition, in both temporal directions.
It imports `Temporal.lean`, which is the one permitted direction between a pure family module and
its interaction module. The closed schemata it applies are in
`FormalSystem/Theorems/TemporalDerived.lean` (eventuality collapse, the persistence/eventuality
conjunction schemata, the two bind schemata and the leads-to schemata) and in
`FormalSystem/Theorems/Propositional/Core.lean` (`casesRule`).

**`TemporalZTime.lean`.** Every rule carrying an explicit `FrameClass.ZTime ≤ fc` certificate, or
derived at `FrameClass.ZTime` outright: Next and Previous distribution and necessitation,
shifted-context lifting, `prevNext`, the one-step duality `nextDual` (`¬Xφ → X¬φ`), forward and
past invariance, the two backward-induction principles, the generalizing Until/Since induction
rule (`untilInductionRule`, `sinceInductionRule` and their contextual wrappers) with the
invariance recovery `forwardInvariantOfInduction` / `pastInvariantOfInduction` that makes
`forwardInvariantRule`'s statement its instance at `g := ⊤, e := ¬A, C := ¬A`, adjacent-point
consequence, one-step Until and Since contraction and expansion, and
adjacent-point persistence (`nextOfAllFuture`, `prevOfAllPast`, `nextKeep`, `prevKeep`). The
closed schemata it applies are in `FormalSystem/Theorems/DiscreteUnfolding.lean` (contraction and
expansion) and `FormalSystem/Theorems/TemporalDerived.lean` (adjacent persistence).

**`TemporalDense.lean`.** The two rules carrying an explicit `FrameClass.Dense ≤ fc`
certificate: `denseAllFuture`, which is DN (`LinearityDerived.density`) as a contextual rule, and
`denseAllPast`, its past mirror over a `private` reflection of DN itself rather than a second
public theorem. Pure in the architecture's sense — neither conclusion names a Boolean-family
connective.

**`TemporalRTime.lean`.** The four rules carrying an explicit `FrameClass.RTime ≤ fc`
certificate: `continuity` over `DedekindDerived.coDerived`, `priorUGap` over `Axiom.prior_U_gap`,
`priorSGapRule` over `DerivedAxioms.priorSGap`, and `separation` over `Axiom.sep`. PU and SEP are
Reynolds 1992, printed p.168. The module docstring records the purity exception explicitly: PU's
and SEP's conclusions name `or`/`neg` and `and`, which are internal to the source axioms' own
statements rather than an interaction this module introduces, and `check-module-invariants.sh`
C38's scope does not reach the file.

**`ModalBoolean.lean`.** Closed TM⁺ simplification seeds transferred from the checked TM
schemata: box over conjunction, diamond over disjunction, the S5 collapse, and the transferred
Boolean pair.

**`ModalTemporalBoolean.lean`.** TM only. The contextual scope rules `boxFutureKeep`,
`boxPastKeep` and `boxAlwaysKeep`, which carry a `□` fact into a `G`, an `H` or an `△` scope
intact — TF (`⊢ □φ → G□φ`, reached down to as
`Theorems.Combinators.temporalFutureDerived`), its time reflection, and for `△` the two of them
with `Combinators.identity` at the present point, assembled by `combineImpConj3` into
`⊢ □φ → △□φ`. Ahead of them, the formulas they apply: MF (`modalFuture`, `⊢ □φ → □Gφ`), TR
(`temporalPast`, `⊢ □φ → H□φ`, derived locally by `time_reflection`), and the reach-through pair
`boxToFuture` (`⊢ □φ → Gφ`, MF then modal T) and `boxToPast`. Nothing in the module cites a
declaration under `FormalSystem/Theorems/Perpetuity/`. Its TM⁺ mirrors and the closed TM⁺ scope
conversions are in `PlusModalTemporalBoolean.lean`.

**`PlusModalTemporalBoolean.lean`.** The TM⁺ mirror of `ModalTemporalBoolean.lean`: the scope
rules `boxFutureKeep`, `boxPastKeep` and `boxAlwaysKeep`, the formulas they apply (`temporalFuture`, transferred
from the TM schema by `ofTMSubst`, and `temporalPast`, its native time reflection), and the
closed scope conversions the finite scope resolver consumes (`boxToFuture`, `boxToPast`,
`boxIteration`, `futureIteration`, `pastIteration`, `boxToStability`). `boxToFuture` and
`boxToPast` transfer the TM module's own Perpetuity-free pair, so this module cites nothing under
`FormalSystem/Theorems/Perpetuity/` either.

**`PlusRules.lean`.** The unsplit TM⁺ base: native deduction, substitution, contextual
necessitation, the `△`/`▽` closed schemata the TM⁺ contextual rules reach down to (the nine
`ofTMSubst` transfers, the native `alwaysNecessitation`, and `generalizedAlwaysK` as the fifth
`liftContext` instance), the `ofTMSubst` transfer the `Plus` modules are built from, and the
family-neutral `TemporalSchema` vocabulary every `Plus` family module reads a TM schema through
(`atom`, `assign4`, `apply2`, `apply3`). Nothing here names a temporal, modal or Boolean
operator, which is why the transfer vocabulary sits in the base rather than in one family.

**`PlusModal.lean`.** TM⁺ possibility and dual-stability rules, and the TM⁺ carrying rules:
`boxKeep` and `diamondKeep` for `□`/`◇`, then `stabKeep` and `dstabKeep` for `⊡`/`⟐`, each from
the same `universalKeep`/`existentialKeep` wrappers over `Congruence.NecessityS5` instantiated at
`plusBoxS5` and `plusStabS5`. `⊡` material sits in a section of its own, after the `□` material.

**`PlusTemporal.lean`.** The TM⁺ mirror of `Temporal.lean`: transferred consequence, bind and
Until/Since mapping, native contextual time reflection by `liftContext`, Until and Since
introduction, temporal 4 in both directions, and the eight `△`/`▽` contextual rules mirroring
the TM `Always and sometimes` section. `untilIntro`/`sinceIntro` transfer the TM
CONTEXTUAL rules through `transferBinary`, never a TM closed schema, so the TM⁺ side never
reaches below the tree for one.

**`PlusTemporalLinearity.lean`.** The TM⁺ mirror of `TemporalLinearity.lean`, with every
signature aligned to it position for position — the premise order the proof mode's
`judgment.language.ruleName` dispatch depends on. Each rule applies its own TM⁺ primitive
(`PlusAxiom.linear_until`, `PlusAxiom.linear_since`, `PlusAxiom.temp_linearity`,
`PlusAxiom.temp_linearity_past`) rather than transferring the TM rule, since all four linearity
schemata are primitive in TM⁺. `PlusAxiom.temp_linearity` is BX11, the paper's TL verbatim, and
is the one place in either module where TL's disjunct order is consumed; its docstring records
which premise each TL disjunct is matched to.

**`PlusTemporalBoolean.lean`.** The TM⁺ mirror of the TemporalBoolean interaction: transferred
conjoined eventualities, progress transitivity, and the strict leads-to family. The two
persistent-consequence and two finite-case rules close their TM contextual counterpart with
`closed3`/`closed2` first, because no single TM closed schema states them.

**`PlusTemporalZTime.lean`.** The TM⁺ mirror of `TemporalZTime.lean`: transferred Next/Previous
distribution and necessitation, contextual lifting, invariance, backward induction, the
generalizing Until/Since induction rule and its contextual wrappers, one-step
contraction and expansion, and adjacent-point persistence. The two invariance rules transfer the
recovered statements, so TM⁺ `linvariant` runs through the induction rule at the rule layer too.
The four transferred
contraction/expansion schemata stay in this module: an `.ofTMSubst`-transferred schema depends
only on its TM source, which is already below the tree, so it adds no edge inside the tree. A
TM⁺ derived-theorem layer is a separate, later decision.

**`PlusTemporalDense.lean`.** The TM⁺ mirror of `TemporalDense.lean`: both density rules
transferred under a substitution and reattached through contextual lifting, each retaining the
source rule's own `FrameClass.Dense ≤ fc` requirement.

**`PlusTemporalRTime.lean`.** The TM⁺ mirror of `TemporalRTime.lean`: continuity, the two gap
principles and separation, transferred the same way, each retaining the source rule's own
`FrameClass.RTime ≤ fc` requirement. No commutation lemma is needed: `substPlus` commutes
definitionally with `untl`, `snce`, `or`, `and`, `neg`, `kPlus`, `kMinus` and `top`.

**`Congruence/`.** The generic positional congruence kernel and its Boolean, modal and temporal
steps, with `NecessityRules` and its instances in `Congruence/Modal.lean`. The same file carries
`NecessityS5` beside `NecessityRules`: the K core is `NecessityRules`, and 4 and 5 are further
members a sibling structure supplies, so an operator without them instantiates the K core alone.

**Where a relocated closed schema now lives.** Every module here holds contextual rules only,
of the form `Γ ⊢[fc] … → Γ ⊢[fc] …`, and reaches *down* for the closed theorem schemata they
apply. A reader looking for a schema that is no longer in this directory should look in the
derived-theorem layer, by the families the schema's own statement names:

| Schema | Home |
|--------|------|
| Closed time reflection, `gWeaken`, Until/Since introduction, eventuality collapse, the persistence/eventuality conjunction and bind schemata, the leads-to schemata, adjacent persistence | `FormalSystem/Theorems/TemporalDerived.lean` |
| `closed2`, `closed3` — the uniform-contextual-rule closure combinators | `FormalSystem/Theorems/DeductionTheorem.lean` |
| `casesRule` — case analysis over a disjunction, naming only `→` and `∨` | `FormalSystem/Theorems/Propositional/Core.lean` |
| One-step Until and Since contraction and expansion | `FormalSystem/Theorems/DiscreteUnfolding.lean` |
| TF, `⊢ □φ → G□φ` — reached *down* to rather than aliased inside the tree | `FormalSystem/Theorems/Combinators.lean` |
| The eleven closed `△`/`▽` schemata (`alwaysKDist`, the `dni`/`dne` pairs under `F` and `P`, `negFutureToAllFutureNeg`, `negPastToAllPastNeg`, `pastToSometimes`, `futureToSometimes`, `sometimesToOr`, `orToSometimes`) | `FormalSystem/Theorems/TemporalDerived.lean` |
| `alwaysNecessitation` and `generalizedAlwaysK` — the `△` necessitation rule and the whole-context lift | `FormalSystem/Theorems/GeneralizedNecessitation.lean` |
| The six closed TM⁺ scope conversions (`boxToFuture`, `boxToPast`, `boxIteration`, `futureIteration`, `pastIteration`, `boxToStability`) | `PlusModalTemporalBoolean.lean`, moved out of `ModalTemporalBoolean.lean` |

The TM⁺ mirrors are the exception the architecture record allows: they stay in their `Plus`
modules, because an `.ofTMSubst`-transferred schema depends only on its TM source and so adds no
edge inside the tree wherever it sits.

See the [congruence modules](Congruence/README.md) for checked rewriting.

Under `FormalSystem`, TM rules use the `Theorems.ProofMode` namespace; TM⁺ counterparts use
`PlusLanguage.ProofMode`. Both construct native derivation trees using existing
calculus rules. TM⁺ schema transfer supports arguments containing stability.
The closed `futureCollapse` and `pastCollapse` schemata are available for manual composition
from `FormalSystem/Theorems/TemporalDerived.lean`.

Context substitution supplies opaque guarantees without unfolding their proofs. Modal and
temporal scopes retain their mapped assumptions, and discrete rules expose their frame
certificates. The [frontend](../../Automation/ProofMode/README.md) applies these rules.

*Last verified: 2026-11-28*
