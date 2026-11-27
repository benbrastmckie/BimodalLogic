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
| `PlusRules.lean` | 269 | Native TM⁺ deduction, substitution, and contextual necessitation |
| `PlusTemporal.lean` | 122 | Native TM⁺ temporal consequence, bind, and Until/Since mapping |
| `PlusTemporalBoolean.lean` | 84 | Transferred TM⁺ conjoined eventualities and progress schemata |
| `PlusTemporalZTime.lean` | 146 | Transferred TM⁺ discrete scope, invariance, and backward induction |
| `Temporal.lean` | 80 | Future/past consequence, bind, and Until/Since mapping |
| `TemporalBoolean.lean` | 118 | Closed future/past collapse, conjunction, bind and progress schemata |
| `TemporalComposition.lean` | 11 | Entry point for scoped temporal composition rules |
| `TemporalZTime.lean` | 246 | Shifted contexts, integer-time invariance, and backward induction |
| `Congruence/` | — | Generic position composition and its Boolean, modal and temporal steps |
| `TemporalComposition/` | — | Strict introduction, reflection, persistence, one-step rules and leads-to |
<!-- END GENERATED -->

See the [congruence modules](Congruence/README.md) for checked rewriting.

Under `FormalSystem`, TM rules use the `Theorems.ProofMode` namespace; TM⁺ counterparts use
`PlusLanguage.ProofMode`. Both construct native derivation trees using existing
calculus rules. TM⁺ schema transfer supports arguments containing stability.
The closed `futureCollapse` and `pastCollapse` schemas are also available for manual composition.

Context substitution supplies opaque guarantees without unfolding their proofs. Modal and
temporal scopes retain their mapped assumptions, and discrete rules expose their frame
certificates. The [frontend](../../Automation/ProofMode/README.md) applies these rules.

*Last verified: 2026-11-25*
