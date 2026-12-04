/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Boolean

/-!
# The generic Hilbert base, and the closed Boolean schemata derived over it

A calculus whose propositional basis is the usual classical Hilbert one — assumption, modus
ponens, weakening, ex falso, Peirce's law — and which has a deduction theorem can supply the
whole `Boolean` family without re-proving a single closed schema. `HilbertBase` packages those
six operations, and every closed `Boolean` schema, both `ConjElim` fields and
`BooleanTransform.orElim` are derived once over it, here.

The point is arithmetic. `Boolean` has eight non-structural fields, `ConjElim` two and
`BooleanTransform` two; three of this project's calculi (TM⁻, TM⋆, TM▷) have exactly the same
propositional basis. Deriving the schemata once over `HilbertBase` replaces three
transcriptions of the same eleven proofs with three one-line structure values.

## Not a class

`HilbertBase` is a plain `structure`, never a class, and this is deliberate. As a class it would
become an instance-synthesis candidate wherever `Boolean` is wanted, and its `deduction` field's
axiom cost would then join the profile of every Boolean rule — the exact measured defect that
`BooleanTransform` and `ConjElim` were split out of `Boolean` to avoid, and which
`FormalSystem/Theorems/ProofMode/Boolean.lean`'s own class docstrings record. A structure value
named explicitly in each instance module keeps the cost where it is used.

## What is NOT derivable here

Two `Boolean` fields are outside this bridge's reach and stay the calculus's own business:

* `liftFrame`, which is a statement about that calculus's frame-class gating, and
* `substContext`, which recurses over the calculus's own derivation constructors.

`languageName` is of course the language's own. `propK` and `propS` are deliberately **not**
base fields: with `deduction` present, every use of them goes through the deduction theorem
instead, so the two axioms they name are reachable but never needed.

## References

* `FormalSystem/Theorems/ProofMode/Boolean.lean` — the `Boolean`, `BooleanTransform` and
  `ConjElim` classes whose fields these declarations fill
* `FormalSystem/Theorems/ProofMode/Instances/Minus.lean`,
  `FormalSystem/Theorems/ProofMode/Instances/Star.lean` and
  `FormalSystem/Theorems/ProofMode/Instances/Open.lean` — the three consumers

## Tags

proof-mode · interface · boolean · hilbert-basis · derived-schemata
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The base structure -/

/-- The classical propositional basis of a Hilbert calculus, together with its deduction
theorem: the six operations every closed `Boolean` schema below is derived from.

A plain `structure` rather than a class — see the module docstring for the measured reason. Each
field is supplied by the calculus's own native declaration; nothing here admits a
model-theoretic witness in place of a derivation. -/
structure HilbertBase (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- An assumption of the current object context. -/
  assumption : ∀ {fc : FrameClass} (Γ : List L) (A : L), A ∈ Γ → D fc Γ A
  /-- Modus ponens in a common object context. -/
  mp : ∀ {fc : FrameClass} {Γ : List L} {A B : L},
    D fc Γ (HasImp.imp A B) → D fc Γ A → D fc Γ B
  /-- Weakening along a checked context inclusion. -/
  weakening : ∀ {fc : FrameClass} {Γ Δ : List L} {A : L}, D fc Γ A → Γ ⊆ Δ → D fc Δ A
  /-- Ex falso quodlibet, `⊢ ⊥ → A`, at any context. -/
  exFalso : ∀ {fc : FrameClass} (Γ : List L) (A : L),
    D fc Γ (HasImp.imp (HasBot.bot : L) A)
  /-- Peirce's law, `⊢ ((A → B) → A) → A`, at any context. -/
  peirce : ∀ {fc : FrameClass} (Γ : List L) (A B : L),
    D fc Γ (HasImp.imp (HasImp.imp (HasImp.imp A B) A) A)
  /-- The deduction theorem, discharging the head assumption. -/
  deduction : ∀ {fc : FrameClass} (Γ : List L) (A B : L),
    D fc (A :: Γ) B → D fc Γ (HasImp.imp A B)

namespace HilbertBase

section Derived

variable {L : Type} [HasBot L] [HasImp L] {D : FrameClass → List L → L → Type}
  (H : HilbertBase L D) {fc : FrameClass}

/-! ## Two conveniences

Both are one application of a base field. They exist so the eleven derivations below read as
the Hilbert-style arguments they are rather than as membership bookkeeping.
-/

/-- The head of a context, as a derivation of itself. -/
def assumptionHead (Γ : List L) (A : L) : D fc (A :: Γ) A :=
  H.assumption (A :: Γ) A (List.mem_cons_self ..)

/-- Import a closed derivation into an arbitrary object context. -/
def thmIn {Γ : List L} {A : L} (d : D fc [] A) : D fc Γ A :=
  H.weakening d (List.nil_subset Γ)

/-! ## The closed `Boolean` schemata

Eight declarations, one per non-structural `Boolean` field. Four of them (`impRefl`,
`impTrans`, `impPost`, `impCompose`) use only `deduction`, `assumption` and `mp`; `notNotIntro`,
`contraposeImp` and `pairing` add nothing but the definitional unfolding of `¬` and `∧`; only
`doubleNegation` reaches `peirce` and `exFalso`.
-/

/-- Closed reflexivity of implication, `⊢ A → A`. -/
def impRefl (A : L) : D fc [] (HasImp.imp A A) :=
  H.deduction [] A A (H.assumptionHead [] A)

/-- Closed transitivity of implication: two closed composands, one closed composite. -/
def impTrans {A B C : L} (h₁ : D fc [] (HasImp.imp A B)) (h₂ : D fc [] (HasImp.imp B C)) :
    D fc [] (HasImp.imp A C) :=
  H.deduction [] A C
    (H.mp (H.thmIn h₂) (H.mp (H.thmIn h₁) (H.assumptionHead [] A)))

/-- Closed composition ON THE LEFT, `⊢ (A → B) → ((C → A) → (C → B))`. -/
def impPost (A B C : L) :
    D fc [] (HasImp.imp (HasImp.imp A B) (HasImp.imp (HasImp.imp C A) (HasImp.imp C B))) :=
  H.deduction [] (HasImp.imp A B) _
    (H.deduction [HasImp.imp A B] (HasImp.imp C A) _
      (H.deduction [HasImp.imp C A, HasImp.imp A B] C B
        (H.mp
          (H.assumption _ (HasImp.imp A B) (by simp))
          (H.mp (H.assumption _ (HasImp.imp C A) (by simp))
            (H.assumptionHead [HasImp.imp C A, HasImp.imp A B] C)))))

/-- Closed composition ON THE RIGHT, `⊢ (A → B) → ((B → C) → (A → C))`. -/
def impCompose (A B C : L) :
    D fc [] (HasImp.imp (HasImp.imp A B) (HasImp.imp (HasImp.imp B C) (HasImp.imp A C))) :=
  H.deduction [] (HasImp.imp A B) _
    (H.deduction [HasImp.imp A B] (HasImp.imp B C) _
      (H.deduction [HasImp.imp B C, HasImp.imp A B] A C
        (H.mp
          (H.assumption _ (HasImp.imp B C) (by simp))
          (H.mp (H.assumption _ (HasImp.imp A B) (by simp))
            (H.assumptionHead [HasImp.imp B C, HasImp.imp A B] A)))))

/-- Closed double-negation introduction, `⊢ A → ¬¬A`. -/
def notNotIntro (A : L) : D fc [] (HasImp.imp A (Sig.neg (Sig.neg A))) :=
  H.deduction [] A _
    (H.deduction [A] (Sig.neg A) (HasBot.bot : L)
      (H.mp (H.assumptionHead [A] (Sig.neg A))
        (H.assumption _ A (by simp))))

/-- Closed double-negation elimination, `⊢ ¬¬A → A`.

The one derivation here that is genuinely classical: Peirce's law at `(A, ⊥)` reduces the goal
to `¬¬A ⊢ ¬A → A`, which `exFalso` closes from the contradiction `¬A` and `¬¬A` make. -/
def doubleNegation (A : L) : D fc [] (HasImp.imp (Sig.neg (Sig.neg A)) A) :=
  H.deduction [] (Sig.neg (Sig.neg A)) A
    (H.mp (H.peirce [Sig.neg (Sig.neg A)] A (HasBot.bot : L))
      (H.deduction [Sig.neg (Sig.neg A)] (Sig.neg A) A
        (H.mp (H.exFalso _ A)
          (H.mp (H.assumption _ (Sig.neg (Sig.neg A)) (by simp))
            (H.assumptionHead [Sig.neg (Sig.neg A)] (Sig.neg A))))))

/-- Closed contraposition, `⊢ (A → B) → (¬B → ¬A)`. -/
def contraposeImp (A B : L) :
    D fc [] (HasImp.imp (HasImp.imp A B) (HasImp.imp (Sig.neg B) (Sig.neg A))) :=
  H.deduction [] (HasImp.imp A B) _
    (H.deduction [HasImp.imp A B] (Sig.neg B) _
      (H.deduction [Sig.neg B, HasImp.imp A B] A (HasBot.bot : L)
        (H.mp
          (H.assumption _ (Sig.neg B) (by simp))
          (H.mp (H.assumption _ (HasImp.imp A B) (by simp))
            (H.assumptionHead [Sig.neg B, HasImp.imp A B] A)))))

/-- Closed conjunction introduction, `⊢ A → (B → A ∧ B)`.

`A ∧ B` is `¬(A → ¬B)`, so the inner goal is `⊥` under the three assumptions
`A → ¬B`, `B` and `A`. -/
def pairing (A B : L) : D fc [] (HasImp.imp A (HasImp.imp B (Sig.and A B))) :=
  H.deduction [] A _
    (H.deduction [A] B _
      (H.deduction [B, A] (HasImp.imp A (Sig.neg B)) (HasBot.bot : L)
        (H.mp
          (H.mp (H.assumptionHead [B, A] (HasImp.imp A (Sig.neg B)))
            (H.assumption _ A (by simp)))
          (H.assumption _ B (by simp)))))

/-! ## The two `ConjElim` fields

Both are classical: `A ∧ B` is a negated implication, so projecting out of it goes through
Peirce's law exactly as `doubleNegation` does.
-/

/-- Closed left conjunction elimination, `⊢ A ∧ B → A`. -/
def lceImp (A B : L) : D fc [] (HasImp.imp (Sig.and A B) A) :=
  H.deduction [] (Sig.and A B) A
    (H.mp (H.peirce [Sig.and A B] A (HasBot.bot : L))
      (H.deduction [Sig.and A B] (Sig.neg A) A
        (H.mp (H.exFalso _ A)
          (H.mp (H.assumption _ (Sig.and A B) (by simp))
            (H.deduction [Sig.neg A, Sig.and A B] A (Sig.neg B)
              (H.mp (H.exFalso _ (Sig.neg B))
                (H.mp (H.assumption _ (Sig.neg A) (by simp))
                  (H.assumptionHead [Sig.neg A, Sig.and A B] A))))))))

/-- Closed right conjunction elimination, `⊢ A ∧ B → B`. -/
def rceImp (A B : L) : D fc [] (HasImp.imp (Sig.and A B) B) :=
  H.deduction [] (Sig.and A B) B
    (H.mp (H.peirce [Sig.and A B] B (HasBot.bot : L))
      (H.deduction [Sig.and A B] (Sig.neg B) B
        (H.mp (H.exFalso _ B)
          (H.mp (H.assumption _ (Sig.and A B) (by simp))
            (H.deduction [Sig.neg B, Sig.and A B] A (Sig.neg B)
              (H.assumption _ (Sig.neg B) (by simp)))))))

/-! ## `BooleanTransform.orElim` -/

/-- Disjunction elimination at two implication branches, in an arbitrary context.

`A ∨ B` is `¬A → B`, so under the extra assumption `¬C` the `A` branch yields `¬A`, the
disjunction then yields `B`, and the `B` branch yields `C` — which is Peirce's law's premise
at `(C, ⊥)`. -/
def orElim (Γ : List L) (A B C : L) (hOr : D fc Γ (Sig.or A B))
    (hAC : D fc Γ (HasImp.imp A C)) (hBC : D fc Γ (HasImp.imp B C)) : D fc Γ C :=
  H.mp (H.peirce Γ C (HasBot.bot : L))
    (H.deduction Γ (Sig.neg C) C
      (H.mp (H.weakening hBC (List.subset_cons_self _ _))
        (H.mp (H.weakening hOr (List.subset_cons_self _ _))
          (H.deduction (Sig.neg C :: Γ) A (HasBot.bot : L)
            (H.mp
              (H.assumption _ (Sig.neg C) (by simp))
              (H.mp (H.weakening hAC (by intro x hx; simp [hx]))
                (H.assumptionHead (Sig.neg C :: Γ) A)))))))

end Derived

end HilbertBase

end FormalSystem.Theorems.ProofMode
