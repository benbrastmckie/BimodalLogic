# Proof-mode derivation rules

Reusable derivation-producing rules for TM and TM⁺, independent of tactic elaboration.
Import the sibling [`ProofMode.lean`](../ProofMode.lean) aggregator for manual Lean use.

## Modules

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Theorems/ProofMode -->
| File | Lines | Description |
|------|------:|-------------|
| `Boolean.lean` | 104 | Context substitution, cut, conjunction, disjunction, and closed Boolean equivalences |
| `Congruence.lean` | 11 | Imports the generic kernel and the family-specific steps |
| `Modal.lean` | 42 | Possibility introduction and consequence through necessary implications |
| `ModalBoolean.lean` | 52 | Closed modal simplification guarantees at TM⁺ arguments |
| `ModalTemporalBoolean.lean` | 54 | Boxed guarantees entering a strict temporal scope, and the checked scope conversions |
| `PlusModal.lean` | 76 | TM⁺ possibility and dual-stability rules |
| `PlusRules.lean` | 309 | Native TM⁺ deduction, substitution, contextual necessitation, and the family-neutral schema-transfer vocabulary |
| `PlusTemporal.lean` | 173 | Native TM⁺ temporal consequence, bind, Until/Since mapping and introduction, reflection and temporal 4 |
| `PlusTemporalBoolean.lean` | 172 | Transferred TM⁺ conjoined eventualities, progress transitivity, and the leads-to and progress rules |
| `PlusTemporalZTime.lean` | 249 | Transferred TM⁺ discrete scope, invariance, backward induction, one-step contraction and expansion, and adjacent persistence |
| `Temporal.lean` | 149 | Future/past consequence, bind, Until/Since mapping and introduction, contextual time reflection, temporal 4 and scoped modus ponens |
| `TemporalBoolean.lean` | 138 | Contextual conjoined eventualities, future/past progress transitivity, and the leads-to and progress rules |
| `TemporalZTime.lean` | 309 | Shifted contexts, integer-time invariance, backward induction, one-step contraction and expansion, and adjacent persistence |
| `Congruence/` | — | Generic position composition and its Boolean, modal and temporal steps |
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
consequence through a boxed implication.

**`Temporal.lean`.** Contextual future and past consequence, the two bind rules, and guard and
event mapping for Until and Since. The closed schemata these apply are not proof-mode content:
they sit in the derived-theorem layer below this directory, in
`FormalSystem/Theorems/TemporalDerived.lean`.

**`TemporalBoolean.lean`.** The contextual rules whose conclusions name both a temporal
operator and a Boolean connective: the two conjunction rules joining persistence with an
eventuality, and future and past progress transitivity. The closed schemata they apply —
eventuality collapse, the persistence/eventuality conjunction schemata and the two bind
schemata — are in `FormalSystem/Theorems/TemporalDerived.lean`.

**`TemporalZTime.lean`.** Every rule carrying an explicit `FrameClass.ZTime ≤ fc` certificate, or
derived at `FrameClass.ZTime` outright: Next and Previous distribution and necessitation,
shifted-context lifting, `prevNext`, forward and past invariance, the two backward-induction
principles, and adjacent-point consequence.

**`ModalBoolean.lean`.** Closed TM⁺ simplification seeds transferred from the checked TM
schemata: box over conjunction, diamond over disjunction, the S5 collapse, and the transferred
Boolean pair.

**`ModalTemporalBoolean.lean`.** Boxed guarantees crossing into strict temporal scopes
(`boxToFuture`, `boxToPast`), and the closed scope conversions the finite scope resolver consumes
(`boxIteration`, `futureIteration`, `pastIteration`, `boxToStability`).

**`PlusRules.lean`.** The unsplit TM⁺ base: native deduction, substitution, contextual
necessitation, and the `ofTMSubst` transfer the `Plus` modules are built from.

**`PlusModal.lean`.** TM⁺ possibility and dual-stability rules.

**`PlusTemporal.lean`.** The TM⁺ mirror of `Temporal.lean`: transferred consequence, bind, and
Until/Since mapping.

**`PlusTemporalBoolean.lean`.** The TM⁺ mirror of the TemporalBoolean interaction: transferred
conjoined eventualities and progress transitivity.

**`PlusTemporalZTime.lean`.** The TM⁺ mirror of `TemporalZTime.lean`: transferred Next/Previous
distribution and necessitation, contextual lifting, invariance, and backward induction.

**`Congruence/`.** The generic positional congruence kernel and its Boolean, modal and temporal
steps, with `NecessityRules` and its instances in `Congruence/Modal.lean`.

**`TemporalComposition/`.** Contextual time reflection, Until and Since introduction, strict
persistence, and the leads-to consequence/transitivity/cases family, in TM and TM⁺. This is the
one directory here still outside the family scheme. Flattening it into the sibling flat modules
needs a prior ruling on the import direction between a pure family module and its interaction
module: `Temporal.lean` imports `TemporalBoolean.lean` because `futureBind` applies
`futureBindRule`, while the leads-to rules in this directory apply `futureConsequence` and
`futureBind`, which would make the import run the other way too.

See the [congruence modules](Congruence/README.md) for checked rewriting.

Under `FormalSystem`, TM rules use the `Theorems.ProofMode` namespace; TM⁺ counterparts use
`PlusLanguage.ProofMode`. Both construct native derivation trees using existing
calculus rules. TM⁺ schema transfer supports arguments containing stability.
The closed `futureCollapse` and `pastCollapse` schemas are also available for manual composition.

Context substitution supplies opaque guarantees without unfolding their proofs. Modal and
temporal scopes retain their mapped assumptions, and discrete rules expose their frame
certificates. The [frontend](../../Automation/ProofMode/README.md) applies these rules.

*Last verified: 2026-11-27*
