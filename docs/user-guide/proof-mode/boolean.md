# Boolean tactics and rewriting

## Named assertions and composition

| Command | Effect |
| --- | --- |
| `lstart h₁ … hₙ` | Name the explicit object assumptions; omitted names become `h1`, `h2`, … |
| `lintro h`, `lintro p` | Prove an implication under its antecedent, then discharge it by deduction; `p` is any introduction pattern |
| `lexact d` | Reuse a derivation with checked context inclusion and Base-frame lifting |
| `lapply d` | Apply an opaque statement, generating its Lean parameters and object premises |
| `lhave h : A [:= d]` | Prove an intermediate assertion and continue through checked cut |
| `lsplit`, `lcases d as h₁ h₂`, `lcases d as p` | Introduce conjunction; project conjunction or prove both disjunction branches, by two names or by an introduction pattern |
| `lleft`, `lright` | Select a disjunction alternative |

Composition reuses a statement's guarantees with its source assumptions, parameters and frame
class. A disjunction join requires both branches to establish the same conclusion. Proof bodies
are not inspected. Supply parameters explicitly when they cannot be inferred from the goal.

```lean
open FormalSystem.Syntax FormalSystem.ProofSystem

example (A B C : Formula) : [A.or B, A.imp C, B.imp C] ⊢ C := by
  lstart hAB hAC hBC
  lcases hAB as hA hB
  · lapply hAC
    lexact hA
  · lapply hBC
    lexact hB
```

`lapply rule` presents Lean proposition and native derivation premises first, then
object-language implication premises, then remaining data parameters. Unresolved
typeclass instances fail at the call.

## Introduction patterns

`lintro` and `lcases` both accept an introduction pattern in place of a name. A pattern is one of
four forms, nested to any depth:

| Pattern | Meaning |
| --- | --- |
| `h` | Name the fact at this position |
| `_` | Open this position without naming its fact |
| `⟨p, q⟩` | Destructure an object conjunction into its two components |
| `(p \| q)` | Split an object disjunction, opening one goal per alternative |

What the pattern buys is destructuring capability and a correct refusal at the pattern boundary.
Nothing here is shorter than the equivalent sequence of named steps, and composition rather than
the rule set is what bounds a long script.

An `_` means two different things by position, and both are what you want. In a conjunction
component it names nothing and the projection carries on past it, so `⟨_, hB⟩` reaches the second
component without binding the first. In a disjunction alternative the branch goal still **opens**;
`_` only declines to name that branch's assumption, which is the right choice when the branch
closes from facts already in scope.

A flat tuple right-nests against a right-associated `and`. `⟨a, b, c⟩` therefore reads
`A ⋀ (B ⋀ C)` rather than failing on arity. A flat alternation nests the same way, and its
additional alternatives are comma-separated after the first `|`: `(a | b, c)` reads
`A ⋁ (B ⋁ C)`. A single-component tuple `⟨a⟩` and a single-alternative `(a)` are both parse
errors rather than diagnostics, because neither has a production.

Each alternation splits the goal it sits in, so an alternation nested to depth *d* opens 2^*d*
branch goals. They open depth-first, left to right, which is what lets a `·`-structured script
mirror the pattern's own shape:

```lean
example : [A.or B] ⊢ B.or A := by
  lstart hEither
  lcases hEither as (hA | hB)
  · lright
    lexact hA
  · lleft
    lexact hB
```

### The refusal at the pattern boundary

`and` and `or` are defined over the implication and falsum primitives, so a derived operator can
unify with one of them without having that structure of its own. Most such matches are genuine:
`△φ` really is the conjunction `Hφ ⋀ (φ ⋀ Gφ)`, and `lcases` on it projects something that is
actually there. Two shapes are not, and `lcases` refuses them rather than opening nonsense
branches:

- A `▽φ` fact. `A ⋁ B` is `(¬A) → B` and `▽φ` is `(△¬φ) → ⊥`, so the disjunctive match
  succeeds only at `B := ⊥`: one branch restates the fact and the other is a literal `⊥`. Use
  `lsometimes cases` instead, which is the sanctioned elimination.
- A double negation `¬¬φ`, for the same reason. Eliminate it through the double-negation rules.

A disjunction you write yourself is never refused, including one with a `⊥` branch: its head is
`or`, so it never reaches the unification path. The refusal is scoped to the conjunction and
disjunction readings; `lintro` on a negation or a `◇` goal matches an implication with a `⊥`
consequent and is unaffected.

## Boolean rewriting

A rewrite traverses implication, negation, conjunction, and disjunction. The antecedent of
an implication reverses direction. Use a path when more than one subtree matches.

```lean
example (Γ : Context) (A B C : Formula) (h : Γ ⊢ B.imp A)
    (old : Γ ⊢ A.imp C) : Γ ⊢ B.imp C := by
  lrewrite ← h (path := [impLeft]) at old as mapped
  lexact mapped
```

[Checked examples](../../../Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean)
include goal and fact directions, no-op detection, simplifier budgets, and one compiled example
per pattern shape. The goal-order block under *Introduction patterns* is copied from that file
verbatim, so the page cannot drift from a compiled fixture.

[Derivation proof mode](../derivation-proof-mode.md)
