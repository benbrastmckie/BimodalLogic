# Contextual temporal rules

## Scope commands

| Command | Rule and body |
| --- | --- |
| `ltemporal_intro future` / `past` | Generalized strict G/H K |
| `ltemporal_use d` | Apply a G/H-scoped implication to a matching G/H/F/P premise |
| `ltemporal_cases d … as h …` | Prove F/P B under the event A by establishing B in the body |
| `ladvance d … as h …` | The same scope, with an F/P B body; close through temporal bind |
| `luntil guard\|event using d` | Map the chosen Until operand through a G-scoped implication |
| `lsince guard\|event using d` | Map the chosen Since operand through an H-scoped implication |
| `ltemporal_intro always keeping [k₁, …]` | Generalized `△` K: enter an `△` scope |
| `lsometimes past\|present\|future using d` | Introduce `▽` from a witness in the named direction |
| `lsometimes cases d as h h h` | Eliminate a `▽` fact three ways, in past, present, future order |
| `llinearity cases d₁ d₂ as h h h` | Open the three ordered cases linearity licenses from a pair of same-shape facts |

```lean
open FormalSystem.Syntax FormalSystem.ProofSystem

example (A B : Formula) : [A.allFuture, B.someFuture] ⊢ (A.and B).someFuture := by
  lstart hA hB
  ltemporal_cases hB using [hA] as hB hA
  lsplit
  · lexact hA
  · lexact hB
```

G/H are strict: they do not supply A at the present. F/P cases retain an eventual conclusion;
they do not turn eventual assertions into current facts. Until/Since arguments are guard first,
event second.

`luntil intro` and `lsince intro` prove strict Until or Since from a persistent
guard and an eventual event. The operand order is guard, then event.

`ltime_reflect` reflects the whole context and conclusion. Use
`ltime_reflect using d as h` to name the reflection of a derivation.

Use `lunfold inclusiveUntil` or `lfold inclusiveUntil` for the named inclusive view
`inclusiveUntil g e = e ∨ (g ∧ U g e)`. Both tactics also accept `at h`. The
table includes `inclusiveSince`, `release`, `trigger`, `weakUntil`, `weakSince`,
`strongRelease`, `strongTrigger`, `before`, and `after` in both languages.
Inclusive views take the guard first. Release, Trigger and weak or strong
interval views take the event first.

`keeping [...]` on temporal introduction, cases, advance and step retains G/H guarantees
through temporal 4. The rule is chosen by the fact's operator and the scope entered: G into G or
X, H into H or Y, and □ into G, H or `△`. Entering X or Y requires `ZTime ≤ fc`. Names list the event (if any), ordinary `using` bodies, then kept facts.
Bare current facts need a separate preservation rule. For example, two advances compose opaque
providers without losing the second guarantee at the first witness:

```lean
example (A B C : Formula)
    (ab : [A.someFuture] ⊢ (A.imp B.someFuture).allFuture)
    (bc : [A.someFuture] ⊢ (B.imp C.someFuture).allFuture) :
    [A.someFuture] ⊢ C.someFuture := by
  lstart hA
  ladvance hA using [ab] keeping [bc] as hA hAB hBC
  lhave hB : B.someFuture
  · lapply hAB; lexact hA
  ladvance hB using [hBC] as hB hBC
  lapply hBC
  lexact hB
```

## Linearity case analysis

`llinearity cases d₁ d₂ as hTogether hFirst hSecond` takes two facts of the same shape and opens
the three cases linearity licenses. Four shapes are accepted: two future eventualities, two past
eventualities, two Until facts, or two Since facts. A mixed pair is rejected — linearity relates
two facts in the same direction under the same operator.

**The three cases always come in the same order, in every shape and both directions**: both
witnesses together, then the first witness earlier, then the second witness earlier. That is the
order the axiom CN states its disjuncts in, and it is the only order you see. Some of the
schemata behind the tactic list their disjuncts differently and one of them associates them the
other way; none of that reaches the goals.

From a pair of eventualities `Fφ` and `Fψ` the three cases are `F(φ ∧ ψ)`, `F(φ ∧ Fψ)` and
`F(Fφ ∧ ψ)`:

```lean
open FormalSystem.Syntax FormalSystem.ProofSystem

example (A B : Formula) : [A.someFuture, B.someFuture] ⊢
    (Formula.someFuture (A.and B)).or
      ((Formula.someFuture (A.and B.someFuture)).or
        (Formula.someFuture (A.someFuture.and B))) := by
  lstart h₁ h₂
  llinearity cases h₁ h₂ as hTogether hFirst hSecond
  · lleft
    lexact hTogether
  · lright
    lleft
    lexact hFirst
  · lright
    lright
    lexact hSecond
```

From a pair of Until facts `U(φ, ψ)` and `U(χ, θ)` all three cases share one guard, `φ ∧ χ`, and
only the event varies: `ψ ∧ θ` together, `ψ ∧ χ` with the first event surviving, `φ ∧ θ` with the
second. Since mirrors it with `S`:

```lean
example (A B C D : Formula) : [Formula.snce A B, Formula.snce C D] ⊢
    (Formula.snce (A.and C) (B.and D)).or
      ((Formula.snce (A.and C) (B.and C)).or (Formula.snce (A.and C) (A.and D))) := by
  lstart h₁ h₂
  llinearity cases h₁ h₂ as hTogether hFirst hSecond
  · lleft
    lexact hTogether
  · lright
    lleft
    lexact hFirst
  · lright
    lright
    lexact hSecond
```

Two details to know:

- The tactic takes exactly three names, one per case, and the order of the names is the order of
  the cases.
- The two facts are written as atomic terms. A compound fact needs parentheses —
  `llinearity cases (f a) (g b) as h h h` — because two adjacent terms with no separator would
  otherwise be read as one application.

It works the same way on `PlusDerivationTree` goals: the pair's operator chooses the shape and
the judgment's language chooses the system, with no change to the surface syntax.

## Always and sometimes

`△φ` is `Hφ ∧ (φ ∧ Gφ)` and `▽φ` is `¬△(¬φ)`. Both have rules of their own, stated about `△` and
`▽` directly rather than through those definitions: use `lunfold always` or `lfold sometimes` when
you want the definition instead.

`ltemporal_intro always` enters an `△` scope, and it is reachable only through the `keeping`
form. The plain form (no `keeping` clause) parses its scope keyword as `future` or `past` only
and rejects `always`; reaching `△` needs a `keeping` clause even when there is nothing to carry,
written as the empty `keeping []`. A `□` fact crosses into the scope intact, so the body still
has the boxed guarantee. Write the `using []` explicitly: with `using` omitted, every context
assumption whose head matches the scope operator is selected, and `△` matches any formula equal to
`Hφ ∧ (φ ∧ Gφ)` by definition.

```lean
example (A : Formula) : [A.box] ⊢ A.box.always := by
  lstart hA
  ltemporal_intro always using [] keeping [hA] as hk
  lexact hk
```

`lsometimes past|present|future using d` introduces `▽` from a witness. The direction is explicit
and not inferred: `φ` may itself be a `Pψ`, so the witness alone does not fix it.
`lsometimes cases d as h₁ h₂ h₃` eliminates a `▽` fact, opening exactly three body goals and
naming the past, present and future witness in that order.

```lean
example (A : Formula) : [A.sometimes] ⊢ A.sometimes := by
  lstart hA
  lsometimes cases hA as hPast hNow hFuture
  · lsometimes past using hPast
  · lsometimes present using hNow
  · lsometimes future using hFuture
```

Three things to know about `△` and `▽`:

- `ltime_reflect` does not fold through `△`. `reflectTime (Hφ ∧ (φ ∧ Gφ))` is
  `G(rφ) ∧ (rφ ∧ H(rφ))` while `△(rφ)` is `H(rφ) ∧ (rφ ∧ G(rφ))` — the same conjuncts in a
  different order — so reflecting an `△` goal yields a conjunct-swapped conjunction with the `△`
  fold lost.
- An `△` goal has two proof paths and an `△` fact two decompositions. `lsplit` proves `△φ` and
  `lcases` decomposes it, because `△φ` **is** that conjunction and the operator probe matches it
  by definitional equality. This is not a defect and not a second implementation; the scope
  tactic and the use rules are the path to prefer when the `△` is the point.
- `lcases` on a `▽` fact is **refused**. `▽φ` is `(△¬φ) → ⊥`, which unifies with
  `A ∨ B = (¬A) → B` only at `B := ⊥`, so the two branches it would open are a restatement of
  the fact and a literal `⊥`. The refusal names `lsometimes cases`, the sanctioned elimination;
  see [the refusal at the pattern boundary](boolean.md#the-refusal-at-the-pattern-boundary).

[Derivation proof mode](../derivation-proof-mode.md)
