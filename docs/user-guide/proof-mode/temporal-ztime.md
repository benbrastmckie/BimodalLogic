# Adjacent temporal steps

| Command | Rule, body and obligations |
| --- | --- |
| `lstep future` / `past` | Introduce Next/Previous through a checked shifted-context rule |
| `linvariant future` / `past` | Integer-time invariance: initialization, current step, persistent G/H step |
| `luntil contract`, `lsince contract` | `X e ∨ X(g ∧ U g e)` or the Y/S mirror |
| `luntil expand h as he hc`, `lsince expand h as he hc` | Both one-step branches proving the same conclusion |
| `linduction future` or `past` | Discrete backward induction with its persistent step and eventual base |
| `luntil induction h` | Until induction: the one-step premise `X(e ∨ (g ∧ C)) → C` now and its strict `G` persistence |
| `lsince induction h` | The Since mirror, with `Y` and strict `H` |

Invariance requires A, A → X A, and G(A → X A), with the H/Y mirror for the past. It is the
instance `g := ⊤, e := ¬A, C := ¬A` of Until induction, which generalizes it: the goal supplies
`C`, the supplied Until or Since fact supplies the guard and event, and the two obligations left
are the one-step premise now and under strict `G` (or `H`).

Contraction works in any frame class. Expansion, `lstep`, invariance, backward induction and
the two Until/Since `induction` forms reuse an exact local `FrameClass.ZTime ≤ fc` certificate or
decide a concrete frame class. An abstract certificate becomes an explicit goal.

[Derivation proof mode](../derivation-proof-mode.md)
