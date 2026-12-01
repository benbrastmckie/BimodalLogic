# Proof-mode derivation rules

Reusable derivation-producing rules for TM and TM⁺, independent of tactic elaboration.
Import the sibling [`ProofMode.lean`](../ProofMode.lean) aggregator for manual Lean use.

## Modules

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Theorems/ProofMode -->
| File | Lines | Description |
|------|------:|-------------|
| `Boolean.lean` | 443 | Context substitution, cut, conjunction, disjunction, and closed Boolean equivalences |
| `Congruence.lean` | 11 | Imports the generic kernel and the family-specific steps |
| `HilbertBase.lean` | 242 | The generic classical Hilbert basis plus a deduction theorem, with every closed `Boolean` schema, both `ConjElim` fields and `BooleanTransform.orElim` derived once over it |
| `Instances.lean` | 119 | <!-- TODO: add description --> |
| `Modal.lean` | 195 | Possibility introduction and consequence through necessary implications, and the `□`/`◇` carrying rules |
| `ModalBoolean.lean` | 206 | Closed modal simplification guarantees at TM⁺ arguments |
| `ModalTemporalBoolean.lean` | 82 | TM `□`-into-`G`/`H` carrying rules, MF, TF's time reflection, and the Perpetuity-free reach-through schemata |
| `PlusModal.lean` | 81 | TM⁺ possibility and dual-stability rules, and the `□`/`◇` and `⊡`/`⟐` carrying rules |
| `PlusRules.lean` | 385 | Native TM⁺ deduction, substitution, contextual necessitation, and the family-neutral schema-transfer vocabulary |
| `TMRules.lean` | 55 | <!-- TODO: add description --> |
| `Temporal.lean` | 466 | Future/past consequence, bind, Until/Since mapping and introduction, contextual time reflection, temporal 4 and scoped modus ponens |
| `TemporalBoolean.lean` | 681 | Contextual conjoined eventualities, future/past progress transitivity, and the leads-to and progress rules |
| `TemporalDense.lean` | 81 | Density (DN) as a contextual rule and its past mirror, the latter over a private reflection of DN itself |
| `TemporalLinearity.lean` | 144 | Contextual linearity case analysis for eventuality and Until/Since pairs, and the disjunct-order inventory of the four linearity sources |
| `TemporalRTime.lean` | 161 | Continuity (CO), the two Reynolds gap principles (PU and its past mirror) and separation (SEP) as contextual rules |
| `TemporalZTime.lean` | 889 | Shifted contexts, integer-time invariance, backward induction, one-step contraction and expansion, and adjacent persistence |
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

**`HilbertBase.lean`.** The `HilbertBase` structure — a calculus's classical propositional
basis (`assumption`, `mp`, `weakening`, `exFalso`, `peirce`) together with its `deduction`
theorem — and the eleven declarations derived once over it: the eight closed `Boolean` schemata
(`impRefl`, `impTrans`, `impPost`, `impCompose`, `notNotIntro`, `doubleNegation`,
`contraposeImp`, `pairing`), both `ConjElim` fields (`lceImp`, `rceImp`) and
`BooleanTransform.orElim`, plus the two conveniences `assumptionHead` and `thmIn`. A plain
`structure` and never a class, so its `deduction` field's axiom cost does not join every Boolean
rule's profile by instance synthesis — the measured reason `BooleanTransform` and `ConjElim` are
siblings of `Boolean` rather than fields of it. `liftFrame`, `substContext` and `languageName`
are outside its reach and stay each calculus's own. Its consumers are the three non-TM instance
modules `Instances/Minus.lean`, `Instances/Star.lean` and `Instances/Open.lean`.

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

**`TemporalLinearity.lean`.** The linearity INTERFACE only: the two field shapes
`EvLinearityRule` (a direction's eventuality pair) and `StrictLinearityRule` (a strict operator's
pair), and the `TemporalLinear` capability class carrying four of them — `futureCases`,
`pastCases`, `untilCases`, `sinceCases` — plus both `StrictTense` bundles in non-optional
position with their `rfl` agreements, as `TemporalDiscrete` does. Each field IS the rule, not a
disjunction schema it is projected from, and each calculus's instance module supplies it from its
own existing declaration verbatim: TM's four are in `Instances/TM.lean`, TM⁺'s four in
`Instances/Plus.lean`. No field fixes a disjunct order and no rotation lemma exists anywhere,
because an elimination rule's premise list order is free: every body names its premises in CN's
order and passes them to its single `Temporal.linearCasesR` (or `linearCasesL`) application in
its own source's order, so TL's order never reaches a caller in either calculus. The association
difference — both calculi's Since source is left-associated where their Until source is
right-associated — is absorbed the same way, inside each body's choice of eliminator, which is
why `StrictLinearityRule` is one shape at both operators. Its module docstring is the home of the
**disjunct-order and association inventory** of the eight sources the two instance modules reach
down to.

**`TemporalBoolean.lean`.** The contextual rules whose conclusions name both a temporal
operator and a Boolean connective: the two conjunction rules joining persistence with an
eventuality, future and past progress transitivity, and the strict leads-to family — current and
persistent consequence, transitivity, and finite-case composition, in both temporal directions.
It imports `Temporal.lean`, which is the one permitted direction between a pure family module and
its interaction module. The closed schemata it applies are in
`FormalSystem/Theorems/TemporalDerived.lean` (eventuality collapse, the persistence/eventuality
conjunction schemata, the two bind schemata and the leads-to schemata) and in
`FormalSystem/Theorems/Propositional/Core.lean` (`casesRule`).

It also holds the PRESENT-INCLUSIVE leads-to family, in its own section below the strict one.
`weakAll t A = A ∧ all A` and `weakEv t A = A ∨ ev A` are the present-inclusive operators and
`leadsTo t φ ψ = weakAll t (φ → weakEv t ψ)` the named abbreviation, all three plain `def`s stated
generically over a direction — so `weakAll tmFutureTense` IS `Formula.weakFuture` by `rfl`, and no
per-language operator is added. Over them: `weakAllIntro`, `leadsToRefl`, `leadsToOfImp`, the
bridge `leadsToOfStrict` to the strict layer, `weakEvBind`, `leadsToTransW`, `leadsToDisj`,
`leadsToConseqW`, and the finite well-founded progress family `disj` / `WFPremises` / `wfProgress`
over a head-greatest `List L`. The strict rules above are NOT re-proved; `leadsToOfStrict` relates
the two layers by taking a strict guarantee together with its present instance.

Two structural notes on that section. The rules that consume a present-inclusive premise project a
conjunction and so take `[ConjElim L D]` as an explicit instance binder rather than through the
section's variable block, for the measured reason `ConjElim`'s own docstring records. And the rules
from `evDisj` upward need the duality `¬ ev ¬A → all A`, which `Tense` deliberately does not carry;
each takes it as an explicit hypothesis of its schema type, exactly as the `Discrete.*` rules take
a bundle as a parameter, so the rules stay frame-polymorphic and no interface member is added.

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

It also holds `Discrete.weakInvariant`, PRESENT-INCLUSIVE invariance: `invariant`'s conclusion
strengthened to retain the present instance, `A ∧ all A` where `invariant` gives `all A`. No new
induction — `invariant` already takes the present `A` and the present one-step premise, so the
rule is `Boolean.conjIntro` over the initialization and the ordinary conclusion. Its conclusion is
written UNFOLDED as `Sig.and A (t.all A)` rather than as `TemporalBoolean.weakAll t A`, which it
is by `rfl`: this module imports `Temporal` and not `TemporalBoolean`, and naming the
abbreviation would add an import edge that `check-metalogic-cycles.sh` polices against a frozen
allowlist.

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
declaration under `FormalSystem/Theorems/Perpetuity/`. There is no TM⁺ mirror: the rules are
proved once over the `ModalTemporalBoolean` interaction class, and TM⁺ supplies the fields its
own primitives fill.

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

There are no TM⁺ mirror modules left in this directory. Every rule above is proved once over an
interface class, and each calculus supplies the fields its own schemata fill from its own
instance module under `Instances/`. The two remaining `Plus`-prefixed modules are not rule
copies: `PlusRules.lean` is TM⁺'s own calculus plumbing and instance-field supplier, and
`PlusModal.lean` holds the TM⁺ possibility and carrying schemata those fields read.

See the [congruence modules](Congruence/README.md) for checked rewriting.

Under `FormalSystem`, the rules proved over the interface classes live in the
`Theorems.ProofMode` namespace and are reached at both calculi through their instances; what
remains in `PlusLanguage.ProofMode` is TM⁺'s own plumbing and schema suppliers, not a second copy
of any rule. Both calculi construct native derivation trees using existing calculus rules. TM⁺
schema transfer supports arguments containing stability.
The closed `futureCollapse` and `pastCollapse` schemata are available for manual composition
from `FormalSystem/Theorems/TemporalDerived.lean`.

Context substitution supplies opaque guarantees without unfolding their proofs. Modal and
temporal scopes retain their mapped assumptions, and discrete rules expose their frame
certificates. The [frontend](../../Automation/ProofMode/README.md) applies these rules.

## Language reach

Five calculi have interface instances, each in its own module under `Instances/`: TM and TM⁺
instantiate every class their operators admit (fourteen and thirteen of fourteen), TM⁻ eight,
and TM⋆ and TM▷ the Boolean family. A language's instance is the set of classes for the
operators it actually has, so a partial set is the correct result rather than a gap, and a
missing instance is what refuses the corresponding rules — each rule takes its bundle as a
parameter, so none is reachable at a language supplying none.

The per-language and per-class accounting, including a named reason for every class a calculus
does not instantiate and for the two operator sets that have no interface slot at all (TM⋆'s
register modalities, TM▷'s `▷`/`◁`), is
[`docs/user-guide/proof-mode/languages.md`](../../../docs/user-guide/proof-mode/languages.md).
`Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` is its measurement.

*Last verified: 2026-11-30*
