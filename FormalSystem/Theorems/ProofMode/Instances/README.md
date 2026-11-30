# Per-calculus instances of the proof-mode interface

One module per calculus. Each says which of that calculus's own declarations fills each field of
each interface class in [`../`](../README.md); nothing here states a rule, because every rule is
proved once over its class in the family modules. This siting is what makes the architecture's
sixth principle true: a further calculus adds a module here and changes none of the family
modules.

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Theorems/ProofMode/Instances -->
| File | Lines | Description |
|------|------:|-------------|
| `Plus.lean` | 642 | TM⁺'s instances of every interface class, its own field suppliers and transfers, its registered rewrite seeds, and its four linearity case rules |
| `TM.lean` | 941 | TM's instances of every interface class, its own field suppliers and reflected schemata, its per-calculus rule names, and its four linearity case rules |
<!-- END GENERATED -->

## What belongs in a calculus's module, and what does not

**Field suppliers.** A field whose calculus has no ready declaration is derived HERE, once per
field, rather than once per rule — `tmPastFirstFailure` and `tmPastZ1` in `TM.lean`,
`plusDensityPast` and `plusPriorSGap` in `Plus.lean`. Each is the one derivation of its schema in
the project.

**Per-calculus rule names.** The one-line wrappers that give a calculus's own API a familiar name
for a generic rule at its own bundle. Each is one application; none is a proof.

**One exception, stated rather than hidden.** `Plus.lean` carries a second
`FormalSystem.PlusLanguage.ProofMode` namespace block for declarations whose names belong to TM⁺'s
own API rather than to the interface — the registered rewrite seeds the rewrite registry's
validator forces to be concrete, and the four linearity case rules the `TemporalLinear` instance
cites verbatim. Its `TemporalLinear` instance consequently sits in a second
`Theorems.ProofMode` block at the end of the file, after the declarations it reads.

**Not here: the leaf-closer capability.** `PropositionalClosure` and its TM instance are in
[`../../../Automation/ProofMode/Close.lean`](../../../Automation/ProofMode/Close.lean), not in
this directory, because the field's content is a Metalogic result and `Theorems` may not import
`Metalogic`. That module's own docstring records the measurement and the architectural cost.

*Last verified: 2026-11-30*
