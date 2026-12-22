# Combining modal and temporal scopes

A nested rewrite uses the scopes of its path in order. A boxed guarantee supplies a
strict future or past guarantee through the proved scope conversion. To rewrite under
both operators, supply the nested scope or a rule that can be lifted there.

```lean
example (Γ : Context) (A B C : Formula)
    (mapping : Γ ⊢ (A.imp B).allFuture.box)
    (provider : Γ ⊢ (A.or C).allFuture.box) : Γ ⊢ (B.or C).allFuture.box := by
  lrewrite mapping at provider as mapped
  lexact mapped
```

## Carrying a necessity into a temporal scope

`keeping [...]` carries a `□` fact into a `G`, `H` or `△` scope intact. The rule is TF
(`⊢ □φ → G□φ`) in the future direction, TF's time reflection (`⊢ □φ → H□φ`) in the past, and the
two together with the identity at the present point (`⊢ □φ → △□φ`) for `△`, so the body of the
scope still has the boxed guarantee.

```lean
example (A : Formula) : [A.box] ⊢ A.box.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hk
  lexact hk
```

Composing a `□` scope with a temporal scope reaches the MF-shaped goals `□ G A` and `□ H A`
without leaving the mode. The `using []` is load-bearing: omitting `using` selects every matching
context assumption, which here would select `hA` twice.

```lean
example (A : Formula) : [A.box] ⊢ A.allFuture.box := by
  lstart hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro future using [] keeping [hb] as hk
  lmodal_use hk
```

The `△` row is the third `□` target, and it composes with the modal row exactly as the `G` and
`H` rows do:

```lean
example (A : Formula) : [A.box] ⊢ A.always.box := by
  lstart hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk
```

Two limits: a bare current fact is still rejected — it needs its own preservation rule, and the
error names the sources the scope does accept — and an `X` or `Y` target has no `□` row, so a `□`
fact cannot cross into an adjacent-point scope.

[Checked examples](../../../Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean)
cover the mixed scope, TM⁺ stability, conditional Next, and the `□`-into-`G`/`H`/`△` carrying
rules in both time directions and both languages, including the negative case. They also carry
each of the six perpetuity principles `perpetuity1` … `perpetuity6` re-derived as a proof-mode
script, with each script's length recorded against the proof it replaces.

[Derivation proof mode](../derivation-proof-mode.md)
