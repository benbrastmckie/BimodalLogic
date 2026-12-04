# Modal tactics

| Command | Rule and body |
| --- | --- |
| `lmodal_intro necessity` / `settled` `[using [...]] [keeping [k₁, …]]` | Generalized □/⊡ K; body uses the selected guarantees without their outer operator, and kept facts intact |
| `lmodal_intro possibility` / `settled_possibility` | Derive ◇A / dual-⊡ A from a current A using modal T |
| `lmodal_use d [as h]` | Apply □/⊡ T; close the goal or name the result |
| `lmodal_cases d [using [...]] [keeping [k₁, …]] as h …` | Prove a possible conclusion under an alternative, carrying □ or ⊡ guarantees |

Universal introductions and case commands accept `using [d₁, …]`. Omission selects matching
explicit assumptions; `using []` selects none. Introductions may name body assumptions with
`as h₁ …`; cases require names for the event first, then selected assumptions. For abstract
contexts, supply guarantees explicitly. The source contexts of outer Lean locals remain in
their types: `lexact` and `lapply` reject unavailable assumptions inside a new scope.

Prefer explicit `using [...]` in reusable proofs: it records exactly what a scope captures.
Omitting it is convenient interactively, but adding a matching modal assumption to the outer
context then changes the selected body assumptions.

```lean
open FormalSystem.Syntax FormalSystem.ProofSystem

example (A B : Formula) : [(A.imp B).box, A.box] ⊢ B.box := by
  lstart hAB hA
  lmodal_intro necessity using [hAB, hA] as hAB hA
  lapply hAB
  lexact hA
```

The `settled` and `settled_possibility` forms are TM⁺ only: they introduce `⊡` and its dual
on arbitrary `PlusFormula` arguments, including nested stability.

## `keeping`

`using [...]` strips the scope's own operator from each selected fact. `keeping [...]` instead
carries a fact into the body **intact**. Stripping stays the default, so a script written without
`keeping` keeps its meaning exactly.

The rule is chosen by the fact's operator and the scope entered: a `□` fact enters a `□` scope by
modal 4, a `◇` fact by modal 5, and in TM⁺ a `⊡` fact and a `⟐` fact enter a `⊡` scope by
stability 4 and 5. Every row holds at every frame class, so no `ZTime` certificate is involved.
The table that decides which fact shape may enter which scope is
`FormalSystem/Automation/ProofMode/Carrying.lean`, shared with the temporal family.

Names list the event (`lmodal_cases` only), then the `using` guarantees in order, then the kept
facts in order. A bare current fact is rejected: no native rule carries it to a possible
alternative, so it needs its own preservation rule.

```lean
example (A B : Formula) : [A.box, B.box] ⊢ (A.and B.box).box := by
  lstart hA hB
  lmodal_intro necessity using [hA] keeping [hB] as hA hB
  lsplit
  · lexact hA
  · lexact hB
```

`hA` arrives stripped, as `A`; `hB` arrives intact, as `B.box`.

[Checked examples](../../../Tests/BimodalTest/Automation/ProofMode/ModalTest.lean)
include the empty selection, the leak test that rejects a current fact inside an alternative,
the `keeping` fixtures for `□`, `◇`, `⊡` and `⟐`, and the pinned scope diagnostics.

[Derivation proof mode](../derivation-proof-mode.md)
