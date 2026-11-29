/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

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

The `Propositional` copy of `orElim` is the one named throughout: `Perpetuity/` is not in this
module's import closure, and naming it explicitly keeps that true of any module that later
imports both.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators

variable {fc : FrameClass} {Γ : Context}

/-- Three-way ordered case analysis from two future eventualities.

`tempLinearityLegacyAt` turns `Fφ ∧ Fψ` into `F(φ ∧ ψ) ∨ (F(φ ∧ Fψ) ∨ F(Fφ ∧ ψ))` -- CN's order,
right-associated -- and two nested `Propositional.orElim` steps, with `deductionTheorem` between
them, discharge the three cases against the premises in the same order. -/
def futureLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.someFuture)
    (h₂ : Γ ⊢[fc] ψ.someFuture)
    (hTogether : Γ ⊢[fc] (Formula.someFuture (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.someFuture (φ.and ψ.someFuture)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.someFuture (φ.someFuture.and ψ)).imp χ) : Γ ⊢[fc] χ :=
  let together : Formula := Formula.someFuture (φ.and ψ)
  let inner : Formula :=
    (Formula.someFuture (φ.and ψ.someFuture)).or (Formula.someFuture (φ.someFuture.and ψ))
  let hOr : Γ ⊢[fc] together.or inner :=
    ctxMp (FormalSystem.Theorems.LinearityDerived.tempLinearityLegacyAt Γ φ ψ)
      (andIntro h₁ h₂)
  let hInner : Γ ⊢[fc] inner.imp χ :=
    deductionTheorem Γ inner χ
      (FormalSystem.Theorems.Propositional.orElim (inner :: Γ)
        (Formula.someFuture (φ.and ψ.someFuture))
        (Formula.someFuture (φ.someFuture.and ψ)) χ
        (DerivationTree.assumption _ _ (by simp [inner]))
        (DerivationTree.weakening Γ _ _ hFirst (by intro x hx; simp [hx]))
        (DerivationTree.weakening Γ _ _ hSecond (by intro x hx; simp [hx])))
  FormalSystem.Theorems.Propositional.orElim Γ together inner χ hOr hTogether hInner

/-- The past mirror of `futureLinearityCases`.

`tempLinearityPast` carries CN's order right-associated, exactly as `tempLinearityLegacy` does,
so premise order and disjunct order coincide here too. -/
def pastLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.somePast)
    (h₂ : Γ ⊢[fc] ψ.somePast)
    (hTogether : Γ ⊢[fc] (Formula.somePast (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.somePast (φ.and ψ.somePast)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.somePast (φ.somePast.and ψ)).imp χ) : Γ ⊢[fc] χ :=
  let together : Formula := Formula.somePast (φ.and ψ)
  let inner : Formula :=
    (Formula.somePast (φ.and ψ.somePast)).or (Formula.somePast (φ.somePast.and ψ))
  let hOr : Γ ⊢[fc] together.or inner :=
    ctxMp (FormalSystem.Theorems.LinearityDerived.tempLinearityPastAt Γ φ ψ) (andIntro h₁ h₂)
  let hInner : Γ ⊢[fc] inner.imp χ :=
    deductionTheorem Γ inner χ
      (FormalSystem.Theorems.Propositional.orElim (inner :: Γ)
        (Formula.somePast (φ.and ψ.somePast)) (Formula.somePast (φ.somePast.and ψ)) χ
        (DerivationTree.assumption _ _ (by simp [inner]))
        (DerivationTree.weakening Γ _ _ hFirst (by intro x hx; simp [hx]))
        (DerivationTree.weakening Γ _ _ hSecond (by intro x hx; simp [hx])))
  FormalSystem.Theorems.Propositional.orElim Γ together inner χ hOr hTogether hInner

/-- Three-way ordered case analysis from two Until facts.

`Axiom.linear_until` is the paper's CN verbatim: the three disjuncts share the guard `φ ∧ χ` and
only the events vary, in CN's order, right-associated. The nesting therefore matches
`futureLinearityCases`'. -/
def untilLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.untl φ ψ)
    (h₂ : Γ ⊢[fc] Formula.untl χ θ)
    (hTogether : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.untl (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ :=
  let together : Formula := Formula.untl (φ.and χ) (ψ.and θ)
  let inner : Formula :=
    (Formula.untl (φ.and χ) (ψ.and χ)).or (Formula.untl (φ.and χ) (φ.and θ))
  let hOr : Γ ⊢[fc] together.or inner :=
    ctxMp (thmIn (DerivationTree.axiom [] _ (Axiom.linear_until φ ψ χ θ)
      (FrameClass.base_le fc))) (andIntro h₁ h₂)
  let hInner : Γ ⊢[fc] inner.imp ρ :=
    deductionTheorem Γ inner ρ
      (FormalSystem.Theorems.Propositional.orElim (inner :: Γ)
        (Formula.untl (φ.and χ) (ψ.and χ)) (Formula.untl (φ.and χ) (φ.and θ)) ρ
        (DerivationTree.assumption _ _ (by simp [inner]))
        (DerivationTree.weakening Γ _ _ hFirst (by intro x hx; simp [hx]))
        (DerivationTree.weakening Γ _ _ hSecond (by intro x hx; simp [hx])))
  FormalSystem.Theorems.Propositional.orElim Γ together inner ρ hOr hTogether hInner

/-- Three-way ordered case analysis from two Since facts.

`DerivedAxioms.linearSince` is LEFT-associated, `(A ∨ B) ∨ C`, so the nesting is mirrored: the
outer `orElim` splits the left PAIR from the third disjunct, and the inner one splits
`hTogether` from `hFirst`. The caller's premise order is unaffected. -/
def sinceLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.snce φ ψ)
    (h₂ : Γ ⊢[fc] Formula.snce χ θ)
    (hTogether : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.snce (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ :=
  let outer : Formula :=
    (Formula.snce (φ.and χ) (ψ.and θ)).or (Formula.snce (φ.and χ) (ψ.and χ))
  let second : Formula := Formula.snce (φ.and χ) (φ.and θ)
  let hOr : Γ ⊢[fc] outer.or second :=
    ctxMp (FormalSystem.ProofSystem.DerivedAxioms.linearSinceAt Γ φ ψ χ θ) (andIntro h₁ h₂)
  let hOuter : Γ ⊢[fc] outer.imp ρ :=
    deductionTheorem Γ outer ρ
      (FormalSystem.Theorems.Propositional.orElim (outer :: Γ)
        (Formula.snce (φ.and χ) (ψ.and θ)) (Formula.snce (φ.and χ) (ψ.and χ)) ρ
        (DerivationTree.assumption _ _ (by simp [outer]))
        (DerivationTree.weakening Γ _ _ hTogether (by intro x hx; simp [hx]))
        (DerivationTree.weakening Γ _ _ hFirst (by intro x hx; simp [hx])))
  FormalSystem.Theorems.Propositional.orElim Γ outer second ρ hOr hOuter hSecond

end FormalSystem.Theorems.ProofMode
