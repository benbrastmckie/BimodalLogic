# Property Testing Guide

How property-based tests are written in this repository with
[Plausible](https://github.com/leanprover-community/plausible): the call shape, the generators
that exist, what makes a property worth sampling, and the two things every property file must
carry.

`TESTING_STANDARDS.md` states the rules this guide serves and is the authority where the two
overlap. The relevant ones are
[Rule 2, negative control required](TESTING_STANDARDS.md#rule-2-negative-control-required), and
[Rule 3, generated or sampled inputs where an input space exists](TESTING_STANDARDS.md#rule-3-generated-or-sampled-inputs-where-an-input-space-exists).

## 1. What a Property Test Is Here

A property test draws inputs from a generator and evaluates a decidable proposition on each. In
this tree it is an `#eval` of `Testable.check`:

```lean
import FormalSystem.Syntax.Formula
import BimodalTest.Property.Generators
import Plausible

open FormalSystem.Syntax
open BimodalTest.Property.Generators
open Plausible

#eval Testable.check (∀ φ : Formula, φ.complexity ≥ 1) {
  numInst := 100,
  maxSize := 50,
  randomSeed := some 257
}
```

`Testable.check` raises an error when it finds a counterexample, and an error in an `#eval`
fails the build. That is the whole mechanism: the property files are modules of `BimodalTest`,
so `lake test` elaborates them, and a refuted property is a red build. No separate property-test
run exists.

The tree does not use Plausible's `#test` command; write `#eval Testable.check`.

A property test is evidence about the samples drawn, not a proof. Where the property can be
proved, prove it and state it as a `theorem`; sampling is for properties that are costly to
prove, or whose proof is the thing being developed.

## 2. What Can Be Sampled

A type can be quantified over in a property when it has a generator. The generators are in
`Tests/BimodalTest/Property/Generators.lean`:

| Type | Instance | Notes |
|---|---|---|
| `Formula` | `Arbitrary Formula` from `genFormula`, with `Shrinkable Formula` | Size-controlled. Emits `atomS`, `bot`, `imp`, `box`, `allPast`, `allFuture`. The `untl` and `snce` constructors appear only in the shapes the two derived temporal operators produce |
| `Context` | from the `List` instance, since `Context` is `List Formula` | |
| `FrameOver intOrder` | `SampleableExt`, constant | Every draw is `natFrame`; quantifying over it samples nothing |

Helper generators in the same file: `genFormulaOfSize`, `genNonEmptyContext`, `genAtom`,
`genPropFormula`.

No generator exists for `TaskModel`, for `DerivationTree`, or for the world states of a
generated frame. A property quantifying over one of those does not elaborate. In particular
these are not property tests and cannot be made into ones by sampling formulas:

- **Validity of a formula** (`⊨ φ`) is not decidable by evaluation; it quantifies over all models.
- **Derivability** (`Nonempty (Γ ⊢ φ)`) is not decidable by evaluation either.
- **A statement about every derivation tree** needs a generator of derivations, which the tree
  does not have.

Statements of those kinds are theorems (see the soundness and completeness modules under
`FormalSystem/Metalogic/`) or, for a decision procedure, rows of a conformance corpus such as
`Tests/BimodalTest/Metalogic/Decidability/TableauConformance.lean`.

## 3. What the Property Files Sample Today

Stated plainly, because the file names promise more than two of them deliver:

| File | Quantifies over | Subject of the properties |
|---|---|---|
| `Tests/BimodalTest/Syntax/FormulaPropertyTest.lean` | `Formula` | Project definitions: `complexity`, `reflectTime`, the derived operators, constructor injectivity |
| `Tests/BimodalTest/ProofSystem/DerivationPropertyTest.lean` | `Context` | `List` subset and membership facts. No derivation is sampled |
| `Tests/BimodalTest/Semantics/SemanticPropertyTest.lean` | `Int` | Arithmetic and order facts about `Int`. No frame, model or truth evaluation is sampled |

No property file in the tree sets `randomSeed`, and none contains a false-property control.
Sections 5 and 6 are requirements on a new or revised property file; the three existing files
do not meet them yet.

## 4. Choosing a Property

A property earns its samples when all three hold:

1. **It mentions a project definition.** `∀ x y : Int, x + y = y + x` tests Mathlib.
2. **It is not true by `rfl`.** `∀ φ : Formula, φ.neg = φ.imp Formula.bot` unfolds a definition;
   it holds for every input by computation, so a hundred samples establish what one
   `example (φ : Formula) : φ.neg = φ.imp Formula.bot := rfl` already proves. Write the
   `example`.
3. **A plausible bug would refute it.** Ask which wrong implementation the property would catch.
   If none comes to mind, the property is decoration.

Kinds that qualify, with the instance from the tree:

- **Invariants of a recursive function**: `∀ φ : Formula, φ.complexity ≥ 1`.
- **Algebraic laws of a transformation**: `∀ φ : Formula, φ.reflectTime.reflectTime = φ`, and
  commutation laws such as `φ.diamond.reflectTime = φ.reflectTime.diamond`.
- **Agreement of two implementations**: a fast function against a reference one, or an encoder
  followed by its decoder. These are the properties most worth adding; the tree has none yet in
  sampled form.

Use an implication for a precondition (`∀ φ ψ : Formula, φ.box = ψ.box → φ = ψ`), and check that
the precondition is satisfied often enough to matter: a property whose hypothesis almost never
holds passes vacuously. Constructor-injectivity properties of this shape are satisfied by random
pairs only when the two draws coincide.

## 5. Fix the Seed

Every `Testable.check` call in a property file sets `randomSeed`:

```lean
#eval Testable.check (∀ φ : Formula, φ.reflectTime.reflectTime = φ) {
  numInst := 100,
  maxSize := 50,
  randomSeed := some 257
}
```

Without a seed each build draws different samples, so a failure on the runner cannot be
reproduced from its log and a property can pass and fail on the same commit. With a fixed seed
the test is a deterministic function of the source. A fixed seed gives up nothing that matters
here: broader exploration belongs in a deliberate local run with other seeds, not in the
variance of CI.

The configuration fields in use (`Plausible.Configuration`):

| Field | Default | Meaning |
|---|---|---|
| `numInst` | 100 | Number of instances to generate |
| `maxSize` | 100 | Upper bound on the size parameter passed to generators |
| `numRetries` | 10 | Retries when a precondition discards an instance |
| `randomSeed` | none | Seed; set it |
| `traceShrink` | false | Print the shrinking steps, for diagnosing a counterexample |

For `Formula`, the property files use `maxSize` between 20 and 50; larger values cost time
without reaching new constructors.

## 6. One False Property per Generator

A property that passes shows nothing unless the generator reaches the inputs that could refute
it. Each generator therefore carries one deliberately false property, pinned to the
counterexample it must produce:

```lean
/--
error: ===================
Found a counter-example!
φ := FormalSystem.Syntax.Formula.imp
  (FormalSystem.Syntax.Formula.atom { base := "", freshIndex := none })
  (FormalSystem.Syntax.Formula.bot)
issue: 3 < 3 does not hold
(3 shrinks)
-------------------
-/
#guard_msgs (whitespace := lax) in
#eval Testable.check (∀ φ : Formula, φ.complexity < 3) {
  numInst := 100,
  maxSize := 50,
  randomSeed := some 257
}
```

This control shows three things at once: the generator produces compound formulas, the checker
reports a refutation as an error, and the shrinker reduces the counterexample. It depends on the
fixed seed of section 5, which is what makes the message stable enough to pin. If the generator
changes so that the pinned counterexample moves, the build goes red and the pin is updated on
purpose.

Choose the false property so that refuting it needs the part of the input space the real
properties rely on. A file whose properties concern temporal operators wants a control that only
a formula containing one can refute.

## 7. Writing a Generator

A generator for a recursive type takes the size parameter and shrinks it on every recursive
call, with the non-recursive constructors as the base case. `genFormula` in
`Tests/BimodalTest/Property/Generators.lean` is the pattern to copy; its `Shrinkable` instance,
`shrinkFormula`, returns the immediate subformulas first and then the formula with one
subformula shrunk, and matches on the real constructors of `Formula` (the derived operators are
not constructors and cannot be match patterns).

When adding a generator:

- Register it as an `Arbitrary` instance, with a `Shrinkable` instance beside it; `SampleableExt`
  then follows from those two and `Repr`.
- State in its docstring which constructors it emits and which it does not.
- Add its false-property control (section 6) in the same change.
- A generator that always returns the same value is not a generator. If a type cannot be
  sampled meaningfully yet, leave it without an instance so that a property over it fails to
  elaborate instead of passing on a single input.

## 8. When a Property Fails

- The error prints the counterexample after shrinking. Reproduce it by building the file again;
  with a fixed seed the same counterexample appears.
- Set `traceShrink := true` to see how the counterexample was reduced.
- Decide which is wrong, the property or the code. A refuted property that turns out to state
  something false is replaced by the true statement, not deleted and not commented out. A
  property that cannot currently be stated is recorded as a pinned expectation of its failure,
  as section 6 does for the control, so that a change in behaviour is noticed.
- If a check is slow, lower `maxSize` before lowering `numInst`.

## References

- [Testing Standards](TESTING_STANDARDS.md)
- [CI/CD Process](CI_CD_PROCESS.md)
- [Plausible](https://github.com/leanprover-community/plausible)
