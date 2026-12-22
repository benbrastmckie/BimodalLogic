# Per-calculus instances of the proof-mode interface

One module per calculus. Each says which of that calculus's own declarations fills each field of
each interface class in [`../`](../README.md); nothing here states a rule, because every rule is
proved once over its class in the family modules. This siting is what makes the architecture's
sixth principle true: a further calculus adds a module here and changes none of the family
modules.

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Theorems/ProofMode/Instances -->
| File | Lines | Description |
|------|------:|-------------|
| `Minus.lean` | 380 | TM⁻'s instances of eight interface classes — `Boolean`, `BooleanTransform`, `ConjElim`, `Modal`, `ModalBoolean`, `Temporal`, `TemporalBoolean`, `TemporalDense` — its `HilbertBase` value, `minusSubstContext`, `minusBoxNecessity`, both `Tense` bundles with `strictFuture`/`strictPast := none`, and the five closed schemata it has no ready declaration for (`mono` and `bind` per direction, plus DN's past mirror) |
| `Open.lean` | 83 | TM▷'s Boolean family — `Boolean`, `BooleanTransform`, `ConjElim` — as three instances over one `HilbertBase` value, citing `openDeductionTheorem` and `openSubstContext`; no TM▷ metatheory is proved here |
| `Plus.lean` | 642 | TM⁺'s instances of every interface class, its own field suppliers and transfers, its registered rewrite seeds, and its four linearity case rules |
| `Star.lean` | 84 | TM⋆'s Boolean family — `Boolean`, `BooleanTransform`, `ConjElim` — as three instances over one `HilbertBase` value, citing `starDeductionTheorem` and `starSubstContext`; no TM⋆ metatheory is proved here |
| `TM.lean` | 941 | TM's instances of every interface class, its own field suppliers and reflected schemata, its per-calculus rule names, and its four linearity case rules |
<!-- END GENERATED -->

## What belongs in a calculus's module, and what does not

**Field suppliers.** A field whose calculus has no ready declaration is derived HERE, once per
field, rather than once per rule — `tmPastFirstFailure` and `tmPastZ1` in `TM.lean`,
`plusDensityPast` and `plusPriorSGap` in `Plus.lean`. Each is the one derivation of its schema in
the project.

**The Hilbert-base route, for a calculus whose propositional basis is the standard one.**
`Minus.lean`, `Star.lean` and `Open.lean` each supply a single
[`HilbertBase`](../HilbertBase.lean) value — the six operations `assumption`, `mp`, `weakening`,
`exFalso`, `peirce`, `deduction` — and then read the eight closed `Boolean` schemata, both
`ConjElim` fields and `BooleanTransform.orElim` off the bridge's derivations over it. Three
calculi with the same propositional basis therefore cost three structure values instead of three
transcriptions of the same eleven proofs. What such a module still supplies itself is exactly
what the bridge cannot reach: `languageName`, `liftFrame` (the calculus's own frame-class
gating) and `substContext` (structural recursion over its own constructors). `TM.lean` and
`Plus.lean` deliberately do NOT take this route: both already had every closed schema natively
or by substitution transfer, and rerouting them would move measured axiom profiles that
`Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` pins.

**Per-calculus rule names.** The one-line wrappers that give a calculus's own API a familiar name
for a generic rule at its own bundle. Each is one application; none is a proof.

**One exception, stated rather than hidden.** `Plus.lean` carries a second
`FormalSystem.PlusLanguage.ProofMode` namespace block for declarations whose names belong to TM⁺'s
own API rather than to the interface — the registered rewrite seeds the rewrite registry's
validator forces to be concrete, and the four linearity case rules the `TemporalLinear` instance
cites verbatim. Its `TemporalLinear` instance consequently sits in a second
`Theorems.ProofMode` block at the end of the file, after the declarations it reads.

**Which calculus reaches how far, and in which namespace.** `TM.lean` and `Plus.lean` carry
every class their operators admit — fourteen and thirteen of fourteen — with their own field
suppliers and transfers. `Minus.lean` carries eight, and alternates between
`FormalSystem.MinusLanguage.ProofMode` (its own suppliers: `minusSubstContext`, the four closed
`Tense` schemata, DN's past mirror) and `Theorems.ProofMode` (the instances and bundles), because
the `Tense` suppliers consume the `HilbertBase` bridge's closed schemata and so must be declared
after it. `Star.lean` and `Open.lean` each carry the Boolean family and nothing else, every field
citing a declaration already landed in `FormalSystem.StarLanguage.ProofMode` and
`FormalSystem.OpenLanguage.ProofMode`; neither proves any metatheory of its own. The per-class
accounting, with a named reason for every class a calculus does not instantiate, is
[`docs/user-guide/proof-mode/languages.md`](../../../../docs/user-guide/proof-mode/languages.md).

**Not here: the leaf-closer capability.** `PropositionalClosure` and its TM instance are in
[`../../../Automation/ProofMode/Close.lean`](../../../Automation/ProofMode/Close.lean), not in
this directory, because the field's content is a Metalogic result and `Theorems` may not import
`Metalogic`. That module's own docstring records the measurement and the architectural cost.

*Last verified: 2026-11-30*
