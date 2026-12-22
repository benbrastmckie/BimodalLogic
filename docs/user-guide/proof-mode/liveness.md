# Present-inclusive leads-to, invariance and progress

## The definition

`G` and `F` are STRICT in this calculus: both are irreflexive, so `G(A → F B)` — the guarantee
[`lprogress`](temporal-boolean-progress.md) composes — says nothing whatever about the present
point. The standard TLA/UNITY rules that do speak about the present are therefore false for it:
`A ⇒ B` does not give `A` leads-to `B`, and leads-to is not reflexive.

The present-inclusive operators take the present point in, and leads-to is defined over them:

| Written | Is | Name |
| --- | --- | --- |
| `G'A` | `A ∧ G A` | present-inclusive always, future |
| `H'A` | `A ∧ H A` | present-inclusive always, past |
| `F'A` | `A ∨ F A` | present-inclusive eventually, future |
| `P'A` | `A ∨ P A` | present-inclusive eventually, past |
| `A ↝ B` | `G'(A → F'B)` | leads-to |

So `A ↝ B` is `(A → (B ∨ F B)) ∧ G(A → (B ∨ F B))`: at the present point and at every strictly
future point, `A` holding forces `B` to hold then or later. The past mirror replaces `G`/`F` with
`H`/`P` throughout.

At TM the present-inclusive always is a named operator — `G'A` is `A.weakFuture` and `H'A` is
`A.weakPast`. The present-inclusive eventually is named at neither language: `F'A` is the plain
disjunction `A.or A.someFuture`, written out.

## Relation to the strict layer

The strict rules are not duplicated. `lleadsto of_strict using h` is the stated bridge: it takes
the strict persistent guarantee `h : G(A → F B)` TOGETHER WITH its present instance `A → F B`,
left as the single obligation. That second premise is the whole content of the bridge — it is
exactly what the strict form's irreflexivity withholds — and underneath it `lprogress` goes on
composing `G(A → F B)` as before.

## Commands

| Command | Goal | Obligations |
| --- | --- | --- |
| `lleadsto refl` | `A ↝ A` | none |
| `lleadsto of_imp` | `A ↝ B` | `G'(A → B)` |
| `lleadsto of_strict using h` | `A ↝ B` | the present instance `A → F B` |
| `lleadsto trans using h` | `A ↝ C` from `h : A ↝ B` | `B ↝ C` |
| `lleadsto cases` | `(A ∨ B) ↝ C` | `A ↝ C` and `B ↝ C` |
| `lleadsto consequence using h` | `A ↝ D` from `h : B ↝ C` | `G'(A → B)` and `G'(C → D)` |
| `linvariant weak future` | `A ∧ G A` | `A`, `A → X A`, `G(A → X A)` |
| `linvariant weak past` | `A ∧ H A` | `A`, `A → Y A`, `H(A → Y A)` |
| `lprogress wf using [h₁, …, hₙ]` | `(a₁ ∨ ⋯ ∨ aₙ ∨ ⊥) ↝ B` | none |

Each reads its direction off the goal's own operators, so the future and past halves are the same
commands rather than a suffixed pair, except for `linvariant weak`, whose direction is written.

## Well-founded progress is the finite-family rule

The object language has no quantifiers, so there is no ordinal-indexed progress schema to offer;
the FINITE-FAMILY (lattice) rule is the whole of it, and the induction is metalevel, over the
family itself.

The family is given HEAD-GREATEST, which is what makes the rule need no index arithmetic and no
decidability of the order: "strictly lower than the head" is literally the tail. So `hᵢ` proves

```
aᵢ ↝ (B ∨ aᵢ₊₁ ∨ ⋯ ∨ aₙ ∨ ⊥)
```

— the goal, or some strictly lower member — and the source of the goal is the family's own
disjunction, terminated by `⊥`. The empty family is `⊥`, whose leads-to is closed, and that is
the base case.

## The tactic-level residual

Transitivity, consequence and well-founded progress all push an eventuality through a
disjunction, and that step needs the duality `¬F¬A → G A`. The `Tense` interface deliberately
carries no duality at all — its existential operator is supplied rather than computed — so:

- the RULES take the duality as an explicit hypothesis, and therefore hold at every frame class;
- the TACTICS obtain it per language by projecting `DiscreteStep.allOfNotEv`, which is gated on
  the calculus having integer-time data.

`lleadsto trans`, `lleadsto consequence` and `lprogress wf` are consequently available only at a
calculus with that data, even though the rules they apply are frame-polymorphic. Both TM and TM⁺
have it. No frame-class CERTIFICATE is needed for these three — only the instance — so they apply
at an abstract frame class; `linvariant weak` is the one command here that takes the integer-time
gate.

The alternative sitings were weighed and declined. A duality field on `Tense` would contradict
that structure's own design, and one on the `TemporalBoolean` class would force a supply at TM⁻,
where the existential is derived rather than primitive and the schema is a real double-negation
derivation rather than the identity it is at TM and TM⁺. A later dedicated duality bundle can
re-point the tactics without touching a single rule.

[Derivation proof mode](../derivation-proof-mode.md)
