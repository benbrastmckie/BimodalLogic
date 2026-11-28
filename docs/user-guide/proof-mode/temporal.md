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
X, H into H or Y, and □ into G or H. Entering X or Y requires `ZTime ≤ fc`. Names list the event (if any), ordinary `using` bodies, then kept facts.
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

[Derivation proof mode](../derivation-proof-mode.md)
