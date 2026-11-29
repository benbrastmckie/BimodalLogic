# Dense density steps

| Command | Rule, body and obligations |
| --- | --- |
| `ldense future` | DN: the goal's `G φ` is proved from `G G φ`, left as the one obligation |
| `ldense past` | The `H` mirror: `H φ` from `H H φ` |

Both commands are goal-directed. The conclusion's own universal layer fixes `φ`, so no formula
argument is supplied; a conclusion carrying neither `G` nor `H` at the head — whichever the
direction names — is refused rather than guessed at.

Both require `FrameClass.Dense ≤ fc`, which is the hypothesis DN itself carries. The gate follows
the same policy as the adjacent temporal steps: an exact local certificate in scope is reused, a
concrete frame class is decided (`FrameClass.Dense` and `FrameClass.RTime` both accept, since
`Dense ≤ RTime`), and an abstract frame class with no certificate in scope leaves
`FrameClass.Dense ≤ fc` as an ordinary Lean goal, ahead of the premise. An incompatible concrete
tag — `FrameClass.ZTime`, for instance — is refused, and the refusal is atomic: facts supplied
before it stay usable.

Both commands are available in TM and in TM⁺ under the same syntax; the judgment's own language
selects the rule.

[Derivation proof mode](../derivation-proof-mode.md)
