# Modal tactics

| Command | Rule and body |
| --- | --- |
| `lmodal_intro necessity` / `settled` | Generalized □/⊡ K; body uses the selected guarantees without their outer operator |
| `lmodal_intro possibility` / `settled_possibility` | Derive ◇A / dual-⊡ A from a current A using modal T |
| `lmodal_use d [as h]` | Apply □/⊡ T; close the goal or name the result |
| `lmodal_cases d … as h …` | Prove a possible conclusion under an alternative, carrying □ or ⊡ guarantees |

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

[Checked examples](../../../Tests/BimodalTest/Automation/ProofMode/ModalTest.lean)
include the empty selection, the leak test that rejects a current fact inside an alternative,
and the pinned scope diagnostics.

[Derivation proof mode](../derivation-proof-mode.md)
