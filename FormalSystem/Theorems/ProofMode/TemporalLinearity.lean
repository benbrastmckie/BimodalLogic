/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.TM
import FormalSystem.Theorems.LinearityDerived

/-!
# Temporal-family linearity case analysis for the derivation proof mode

Four rules open the three ordered cases that linearity licenses: two from a pair of
same-direction eventualities (`Fφ`/`Fψ`, `Pφ`/`Pψ`) and two from a pair of same-operator
Until/Since facts. Each is a three-way elimination whose conclusion is an arbitrary `χ`, so
every conclusion here names only the temporal operators of the premise pair -- the
conclusion-keyed purity test that files these rules in the Temporal family, in the shape
`Temporal.lean`'s `Scoped modus ponens` section already uses for `sometimesCases`. The
object-language implications in the premise list are what an elimination rule's cases always
are and do not make the statement Boolean-interacting.

These rules need `LinearityDerived`, which `Temporal.lean` does not import; filing them in
their own module keeps that module's import closure unwidened.

## Case order, as presented to the caller

Every rule names its three case premises `hTogether`, `hFirst`, `hSecond`, in that order:

| Premise | Eventuality shape | Until/Since shape |
| --- | --- | --- |
| `hTogether` | both witnesses together | the shared-witness disjunct |
| `hFirst` | the first witness is earlier | the first operand's event survives |
| `hSecond` | the second witness is earlier | the second operand's event survives |

This is CN's own disjunct order (`sub:Logic`), and it is the only order any caller sees.

## Disjunct order and association of the four cited sources

The four sources this module reaches down to disagree on both order and association, so each is
named with the order it actually carries:

| Cited declaration | Disjunct order | Association |
| --- | --- | --- |
| `LinearityDerived.tempLinearityLegacy` | CN's order | right: `A ∨ (B ∨ C)` |
| `LinearityDerived.tempLinearityPast` | CN's order | right: `A ∨ (B ∨ C)` |
| `Axiom.linear_until` | CN's order, verbatim | right: `A ∨ (B ∨ C)` |
| `ProofSystem.DerivedAxioms.linearSince` | CN's order | **left**: `(A ∨ B) ∨ C` |

"CN's order" above is the `hTogether`, `hFirst`, `hSecond` order of the previous table: together,
first earlier, second earlier.

`LinearityDerived.tempLinearity` -- the paper's TL verbatim -- is **not** cited here. Its
disjuncts run second earlier, together, first earlier, which is a different order from CN's, and
`tempLinearityLegacy` is the CN-ordered declaration of the same schema. No permutation or
rotation lemma is needed on the TM side for exactly that reason: `tempLinearityLegacy` and
`tempLinearityPast` already carry the order the caller sees. (The `Legacy` suffix records that
this was the schema's former statement, not that it is superseded.)

The Since rule's `orElim` nesting is consequently the mirror image of the other three: its outer
disjunct is the left PAIR, not the first disjunct.

`Axiom.linear_since` does not exist in TM. `ProofSystem.DerivedAxioms.linearSince` is TM's
carrier for linearity of Since; `PlusAxiom.linear_since` is a primitive in TM⁺ only.

No `orElim` nesting is written here any more. The nested-elimination proof is
`Temporal.linearCasesR`/`Temporal.linearCasesL` in `Temporal.lean`, stated once in the two
associations the four sources above carry between them, and each rule below is one application
of whichever one reads its own source.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators

variable {fc : FrameClass} {Γ : Context}

/-- Three-way ordered case analysis from two future eventualities.

`tempLinearityLegacyAt` turns `Fφ ∧ Fψ` into `F(φ ∧ ψ) ∨ (F(φ ∧ Fψ) ∨ F(Fφ ∧ ψ))` -- CN's order,
right-associated -- so `Temporal.linearCasesR` discharges the three cases against the premises
in the same order. -/
def futureLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.someFuture)
    (h₂ : Γ ⊢[fc] ψ.someFuture)
    (hTogether : Γ ⊢[fc] (Formula.someFuture (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.someFuture (φ.and ψ.someFuture)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.someFuture (φ.someFuture.and ψ)).imp χ) : Γ ⊢[fc] χ :=
  Temporal.linearCasesR Γ _ _ _ χ
    (ctxMp (FormalSystem.Theorems.LinearityDerived.tempLinearityLegacyAt Γ φ ψ)
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- The past mirror of `futureLinearityCases`.

`tempLinearityPast` carries CN's order right-associated, exactly as `tempLinearityLegacy` does,
so premise order and disjunct order coincide here too. -/
def pastLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.somePast)
    (h₂ : Γ ⊢[fc] ψ.somePast)
    (hTogether : Γ ⊢[fc] (Formula.somePast (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.somePast (φ.and ψ.somePast)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.somePast (φ.somePast.and ψ)).imp χ) : Γ ⊢[fc] χ :=
  Temporal.linearCasesR Γ _ _ _ χ
    (ctxMp (FormalSystem.Theorems.LinearityDerived.tempLinearityPastAt Γ φ ψ)
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Until facts.

`Axiom.linear_until` is the paper's CN verbatim: the three disjuncts share the guard `φ ∧ χ` and
only the events vary, in CN's order, right-associated. -/
def untilLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.untl φ ψ)
    (h₂ : Γ ⊢[fc] Formula.untl χ θ)
    (hTogether : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.untl (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ :=
  Temporal.linearCasesR Γ _ _ _ ρ
    (ctxMp (thmIn (DerivationTree.axiom [] _ (Axiom.linear_until φ ψ χ θ)
      (FrameClass.base_le fc))) (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Since facts.

`DerivedAxioms.linearSince` is LEFT-associated, `(A ∨ B) ∨ C`, so `Temporal.linearCasesL` is the
elimination that reads it. The caller's premise order is unaffected: `linearCasesL` takes its
three case premises in disjunct order too, and this source's disjunct order is CN's. -/
def sinceLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.snce φ ψ)
    (h₂ : Γ ⊢[fc] Formula.snce χ θ)
    (hTogether : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.snce (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ :=
  Temporal.linearCasesL Γ _ _ _ ρ
    (ctxMp (FormalSystem.ProofSystem.DerivedAxioms.linearSinceAt Γ φ ψ χ θ) (andIntro h₁ h₂))
    hTogether hFirst hSecond

end FormalSystem.Theorems.ProofMode
