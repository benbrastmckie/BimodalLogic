# Boolean tactics and rewriting

## Named assertions and composition

| Command | Effect |
| --- | --- |
| `lstart h₁ … hₙ` | Name the explicit object assumptions; omitted names become `h1`, `h2`, … |
| `lintro h` | Prove an implication under its antecedent, then discharge it by deduction |
| `lexact d` | Reuse a derivation with checked context inclusion and Base-frame lifting |
| `lapply d` | Apply an opaque statement, generating its Lean parameters and object premises |
| `lhave h : A [:= d]` | Prove an intermediate assertion and continue through checked cut |
| `lsplit`, `lcases d as h₁ h₂` | Introduce conjunction; project conjunction or prove both disjunction branches |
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
include goal and fact directions, no-op detection, and simplifier budgets.

[Derivation proof mode](../derivation-proof-mode.md)
