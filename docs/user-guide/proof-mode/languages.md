# Language reach

Which object languages the proof-mode interface reaches, and for each one it does not, the
reason.

The interface is fourteen classes under `FormalSystem/Theorems/ProofMode/`, one per operator
family and interaction, plus the leaf-closer capability in
`FormalSystem/Automation/ProofMode/Close.lean`. A language's instance is **the set of classes
for the operators it actually has**, so a partial set is the correct result for a language with
a partial operator inventory, not a gap. Absence of an instance is the interface's own refusal
mechanism: a rule takes its bundle as a parameter, so it is unreachable at a language that
supplies none, with no elaborator naming a language anywhere.

## Every object language

Eight directories match `FormalSystem/*Language/`. Four carry a native derivation calculus and
four do not.

| Directory | Formula type | Native calculus | Proof-mode reach |
| --- | --- | --- | --- |
| `PlusLanguage/` | `PlusFormula` | `PlusDerivationTree` | **13 of 14 classes.** Everything but `PropositionalClosure` |
| `MinusLanguage/` | `MinusFormula` | `MinusLanguage.DerivationTree` | **8 of 14 classes.** Per-class table below |
| `StarLanguage/` | `StarFormula` | `StarDerivationTree` | **3 of 14 classes**: the Boolean family |
| `OpenLanguage/` | `OpenFormula` | `OpenDerivationTree` | **3 of 14 classes**: the Boolean family |
| `HybridLanguage/` | `HybridFormula` | none | No instance is possible: there is no derivation family to index the classes by |
| `NomicLanguage/` | `NomicFormula` | none | The same |
| `QuantLanguage/` | `QuantFormula` | none | The same |
| `SourceLanguage/` | `Sentence` | none | The same |

TM itself is the fifth calculus and instantiates all fourteen; its own derivation family is
`FormalSystem.ProofSystem.DerivationTree` in `FormalSystem/ProofSystem/Derivation.lean`, outside
the `*Language/` glob.

A sixth derivation family exists and is recorded here for completeness, outside both the glob
and this page's question: `DetDerivationTree` in
`FormalSystem/Metalogic/Deterministic/System.lean`. It is a derived system over `PlusFormula`
and `PlusContext` rather than a language of its own, and it has no proof-mode instance.

### Why the four calculus-free directories cannot have one

Every interface class is indexed by a derivation family `D : FrameClass → List L → L → Type`.
`HybridLanguage/`, `NomicLanguage/`, `QuantLanguage/` and `SourceLanguage/` each define a
formula type and its truth and validity theory and nothing else — there is no `D` to pass, so
the question of which classes they instantiate does not arise. This is a fact about those
directories' contents, not a judgment about their logics: each has semantics, and
`HybridFormula` carries `reg`/`bind` register binders, `NomicFormula` a `nomic` operator,
`QuantFormula` an `all` quantifier, and `Sentence` a primitive `neg`/`wedge`/`vee` basis, none
of which any axiom system in the tree derives over.

## TM⁻, per class

Eight instances, in `FormalSystem/Theorems/ProofMode/Instances/Minus.lean`. The six remaining
classes each have a reason, and in every case it is an operator-inventory reason.

| Class | TM⁻ | Why |
| --- | --- | --- |
| `Boolean` | yes | `instBooleanMinus`. Closed schemata from the `HilbertBase` bridge, `substContext` from `minusSubstContext`, `liftFrame` from its own frame-class gating |
| `BooleanTransform` | yes | `instBooleanTransformMinus`, over `minusDeductionTheorem` |
| `ConjElim` | yes | `instConjElimMinus`, both fields from the bridge |
| `Modal` | yes | `instModalMinus`. One necessity operator, so `stability := none` |
| `ModalBoolean` | yes | `instModalBooleanMinus`. The class has no field of its own |
| `Temporal` | yes | `instTemporalMinus`. Both strict bundles are `none` — see below |
| `TemporalBoolean` | yes | `instTemporalBooleanMinus`, over TC and its TR mirror |
| `TemporalDense` | yes | `instTemporalDenseMinus`, over DN and its TR mirror |
| `TemporalAlways` | no | `MinusFormula` defines `always` (`△`) but has no `sometimes` (`▽`), and the `Always` bundle needs both. Adding the operator is one line; its eleven proof fields are not — `TemporalAlways`'s own docstring records that ten of them are classical at TM |
| `ModalTemporalBoolean` | no | Gated on the line above, through `Crossing.intoAlways` |
| `TemporalDiscrete` | no | Stated over a `StrictTense` bundle — see below |
| `TemporalRealTime` | no | The same |
| `TemporalLinear` | no | The same |
| `PropositionalClosure` | no | By design — see below |

### Tense-primitive, which is why three frame-class classes are unreachable

TM⁻ takes its tenses as primitives: `MinusFormula` has `HasAllFuture` and `HasAllPast` and no
`HasUntl`/`HasSnce`. `Temporal` holds its two strict bundles as `Option`s precisely for this
case, so TM⁻ supplies `strictFuture := none` and `strictPast := none`, and
`Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` pins both by `rfl`.

`TemporalDiscrete`, `TemporalRealTime` and `TemporalLinear` each state their data over a
`StrictTense` bundle, so no bundle means no instance. **This is not a claim that TM⁻ lacks the
frame axioms.** It has them: `Axiom.df` at `FrameClass.ZTime` and `Axiom.co` at
`FrameClass.RTime`, both in `FormalSystem/MinusLanguage/Axioms.lean`. What it does not have is
the Until and Since operators those three interfaces state discrete, real-time and linearity
data over.

`TemporalDense` is the one frame class TM⁻ does reach through this interface, because
`DenseStep`'s single field is stated over a `Tense` bundle rather than a `StrictTense` one.

### `PropositionalClosure` has exactly one instance, and that is the design

`instPropositionalClosureTM` in `FormalSystem/Automation/ProofMode/Close.lean` is the only one.
Its field asserts a reflective transfer out of a propositional normal form, available in the
tree as `tautologyDerivableFc'` for TM alone. A TM⁻ goal reaching `lclose` therefore fails
instance synthesis, and that caught failure IS the refusal: the diagnostic names the calculus
through the calculus's own `Boolean.languageName` — `"TM⁻"` — rather than through a compiled-in
table. Designed behaviour, not a gap.

## TM⋆ and TM▷

Both instantiate the Boolean family — `Boolean`, `BooleanTransform`, `ConjElim` — in
`FormalSystem/Theorems/ProofMode/Instances/Star.lean` and `Instances/Open.lean`. Each is three
instances over one `HilbertBase` value, because both calculi have the standard classical Hilbert
propositional basis and both already have a deduction theorem and context substitution, in
`FormalSystem/StarLanguage/StarDeduction.lean` and
`FormalSystem/OpenLanguage/OpenDeduction.lean`.

Their `Modal`, `Temporal`, `TemporalBoolean` and frame-class instances are reachable from
declarations that already exist — `starGeneralizedModalK`, `starGeneralizedTemporalK`,
`starGeneralizedPastK`, `starGeneralizedStabK` and their TM▷ counterparts — and are a named
follow-up rather than something this page should claim.

### Two operator sets with no interface slot at all

These are not deferrals; the interface as it stands has nowhere to put them.

- **TM⋆'s register modalities** `timeStore` (`↑ⁱ`) and `timeRecall` (`↓ⁱ`) are indexed by a
  register number and store and restore a time rather than quantifying over alternatives. The
  obstruction is written in `FormalSystem/StarLanguage/README.md`.
- **TM▷'s `ofut` (`▷`) and `opast` (`◁`)** each carry a full K/T/4/5 set, while `Modal` holds
  one `box` plus one optional `stability`. Two more necessity operators do not fit a slot shaped
  for at most two.

## Instances are rule-level; tactics at a non-TM calculus wait on one deletion

Every instance above is real rather than nominal, and
`Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` is the measurement: generic
declarations applied at TM⁻, TM⋆ and TM▷ with the target context explicit and no rule restated,
each instance's own `languageName` by `rfl`, each `none` by `rfl`, and twenty-one
`#guard_msgs`-pinned `#print axioms` rows, all at `[propext]`.

What does not yet work is the **tactic** layer at a non-TM calculus. The obstruction is
`Judgment.language` in `FormalSystem/Automation/ProofMode/Meta.lean`, whose own docstring states
it plainly: the accessor is "transitional, and scheduled for deletion", and a goal in a third
calculus "now passes the structural reader, and this accessor would report it as TM". There are
106 such sites across 10 elaborator modules. The replacement already exists beside it —
`Judgment.booleanInstance` resolves the goal's own interface instance, and
`Judgment.languageName` reads the display name off that instance — so the remaining work is
migrating the call sites, not designing anything. Until that lands, use the instances directly,
as the acceptance tests do.

[Derivation proof mode](../derivation-proof-mode.md)
