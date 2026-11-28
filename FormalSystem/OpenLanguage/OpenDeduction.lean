/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.OpenLanguage.OpenDerivation

/-!
# L^▷ deduction theorem, context substitution, and the generalized K rules

The `OpenDerivationTree` mirror of the three proof-mode prerequisites an object language needs:
a deduction theorem, context substitution, and a generalized K rule per universal operator.
**Nothing here is semantic**: the only import is `OpenLanguage/OpenDerivation.lean`, and every
declaration is an `OpenDerivationTree` term.

## Template

`FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` is transcribed arm for arm, exactly
as `FormalSystem/StarLanguage/StarDeduction.lean` transcribes it for TM⋆. Its
`deductionOfSubset` is stated for an arbitrary `Γ' ⊆ A :: Γ`, which is what makes the
`weakening` case a direct recursive call with no height measure; the three empty-context rules
(MN, TN, TR) land in a single `openDeductionThm` arm rather than being ruled out. `OpenFormula`
derives decidable equality, so the whole recursion is computable. The four axioms consumed are
`OpenAxiom.prop_k`, `OpenAxiom.prop_s`, `OpenAxiom.ex_falso` and `OpenAxiom.peirce`, each at
`FrameClass.Base`.

`FormalSystem/Theorems/ProofMode/PlusRules.lean` supplies the other two shapes: `substContext`
transcribes as `openSubstContext`, and `liftContext` is the operator-generic generalized-K
engine.

## The six universal operators

This calculus has two more than TM⋆. `□` has primitive `necessitation` with the `modal_k_dist`
axiom; `⊡`, `▷` and `◁` have the derived `stabNecessitation`, `ofutNecessitation` and
`opastNecessitation` (all three already in `OpenDerivation.lean`, each reached from `□` through
a bridge axiom) with the `stab_k`, `ofut_k` and `opast_k` axioms. `G` has primitive
`temporal_necessitation` but **no** K axiom, and no transfer route exists — there is no
`substOpen`, and `OpenAxiom.ofPlus` reaches only `ofPlus`-shaped formulas — so
`openGDistribution` is re-derived natively from BX3 (`right_mono_until`) at `χ := ⊤` plus
propositional contraposition, following `FormalSystem/Theorems/TemporalDerived.lean`'s route.
`H` then follows from `G` by time reflection, for both necessitation and distribution.

Unlike `PlusFormula` and `StarFormula`, `OpenFormula` exports no `reflect_time_allFuture` or
`reflect_time_allPast`, so the two `H`-side proofs unfold the derived operators in their
`simpa only` set instead. Adding the two push-through lemmas to `OpenLanguage/Formula.lean` is
the cheaper-to-read alternative, and is recorded as such; it is not taken here because three
other components read that file.

No operator of this calculus is without a generalized K rule.

## References

* `FormalSystem/StarLanguage/StarDeduction.lean` — the TM⋆ counterpart, same template
* `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` — the deduction-theorem template
* `FormalSystem/Theorems/ProofMode/PlusRules.lean` — `substContext` and `liftContext`
* `FormalSystem/Theorems/TemporalDerived.lean` — the BX3 route to `G`-distribution
* `FormalSystem/OpenLanguage/OpenDerivation.lean` — `OpenDerivationTree` and the three derived
  necessitation rules

## Tags

proof-mode · open-language · deduction-theorem · generalized-k
-/

namespace FormalSystem.OpenLanguage.ProofMode

open FormalSystem.Syntax
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.OpenLanguage

/-! ## Deduction theorem cases -/

/-- Deduction case for axioms: `Γ ⊢▷ A → φ` when `φ` is an axiom available at `fc`, by
`prop_s`. -/
def openDeductionAxiom {fc : FrameClass} (Γ : OpenContext) (A φ : OpenFormula)
    (h_ax : OpenAxiom φ) (h_fc : h_ax.minFrameClass ≤ fc) : Γ ⊢▷[fc] A.imp φ :=
  .modus_ponens Γ φ (A.imp φ)
    (.axiom Γ _ (OpenAxiom.prop_s φ A) (FrameClass.base_le fc))
    (.axiom Γ φ h_ax h_fc)

/-- Deduction case for a theorem: `Γ ⊢▷ A → φ` when `⊢▷ φ`, by `prop_s` and weakening. Covers
the three empty-context rules MN, TN and TR. -/
def openDeductionThm {fc : FrameClass} (Γ : OpenContext) (A φ : OpenFormula) (d : ⊢▷[fc] φ) :
    Γ ⊢▷[fc] A.imp φ :=
  .modus_ponens Γ φ (A.imp φ)
    (.axiom Γ _ (OpenAxiom.prop_s φ A) (FrameClass.base_le fc))
    (.weakening [] Γ φ d (List.nil_subset Γ))

/-- Deduction case for the same assumption: `Γ ⊢▷ A → A`, the SKK identity. -/
def openDeductionAssumptionSame {fc : FrameClass} (Γ : OpenContext) (A : OpenFormula) :
    Γ ⊢▷[fc] A.imp A :=
  let k₁ : Γ ⊢▷[fc] A.imp ((A.imp A).imp A) :=
    .axiom Γ _ (OpenAxiom.prop_s A (A.imp A)) (FrameClass.base_le fc)
  let k₂ : Γ ⊢▷[fc] A.imp (A.imp A) :=
    .axiom Γ _ (OpenAxiom.prop_s A A) (FrameClass.base_le fc)
  let s : Γ ⊢▷[fc] (A.imp ((A.imp A).imp A)).imp ((A.imp (A.imp A)).imp (A.imp A)) :=
    .axiom Γ _ (OpenAxiom.prop_k A (A.imp A) A) (FrameClass.base_le fc)
  .modus_ponens Γ _ _ (.modus_ponens Γ _ _ s k₁) k₂

/-- Deduction case for another assumption: `Γ ⊢▷ A → B` when `B ∈ Γ`, by `prop_s`. -/
def openDeductionAssumptionOther {fc : FrameClass} (Γ : OpenContext) (A B : OpenFormula)
    (h_mem : B ∈ Γ) : Γ ⊢▷[fc] A.imp B :=
  .modus_ponens Γ B (A.imp B)
    (.axiom Γ _ (OpenAxiom.prop_s B A) (FrameClass.base_le fc))
    (.assumption Γ B h_mem)

/-- Deduction case for modus ponens: from `Γ ⊢▷ A → (C → D)` and `Γ ⊢▷ A → C`, `Γ ⊢▷ A → D`,
by `prop_k`. -/
def openDeductionMp {fc : FrameClass} (Γ : OpenContext) (A C D : OpenFormula)
    (h₁ : Γ ⊢▷[fc] A.imp (C.imp D)) (h₂ : Γ ⊢▷[fc] A.imp C) : Γ ⊢▷[fc] A.imp D :=
  .modus_ponens Γ (A.imp C) (A.imp D)
    (.modus_ponens Γ (A.imp (C.imp D)) ((A.imp C).imp (A.imp D))
      (.axiom Γ _ (OpenAxiom.prop_k A C D) (FrameClass.base_le fc)) h₁)
    h₂

/-! ## The deduction theorem -/

/--
**Generalized deduction theorem for the L^▷ calculus.** From `Γ' ⊢▷ φ` and `Γ' ⊆ A :: Γ`,
conclude `Γ ⊢▷ A → φ`.

Structural recursion on the derivation. The generalization over `Γ'` is what makes the
`weakening` case a direct recursive call, with no height measure needed; the three empty-context
rules land in `openDeductionThm`.
-/
def openDeductionOfSubset {fc : FrameClass} {Γ' : OpenContext} {φ : OpenFormula}
    (Γ : OpenContext) (A : OpenFormula) (d : Γ' ⊢▷[fc] φ) (h_sub : Γ' ⊆ A :: Γ) :
    Γ ⊢▷[fc] A.imp φ :=
  match d with
  | .axiom _ φ h_ax h_fc => openDeductionAxiom Γ A φ h_ax h_fc
  | .assumption _ φ h_mem =>
      if h_eq : φ = A then
        h_eq ▸ openDeductionAssumptionSame Γ φ
      else
        openDeductionAssumptionOther Γ A φ
          (by
            have := h_sub h_mem
            simp only [List.mem_cons] at this
            exact this.resolve_left h_eq)
  | .modus_ponens _ ψ χ d₁ d₂ =>
      openDeductionMp Γ A ψ χ (openDeductionOfSubset Γ A d₁ h_sub)
        (openDeductionOfSubset Γ A d₂ h_sub)
  | .necessitation ψ d => openDeductionThm Γ A _ (.necessitation ψ d)
  | .temporal_necessitation ψ d => openDeductionThm Γ A _ (.temporal_necessitation ψ d)
  | .time_reflection ψ d => openDeductionThm Γ A _ (.time_reflection ψ d)
  | .weakening _ _ _ d h => openDeductionOfSubset Γ A d (fun _ hx => h_sub (h hx))

/--
**The deduction theorem for the L^▷ calculus**: `(A :: Γ) ⊢▷[fc] B → Γ ⊢▷[fc] A.imp B`.

The `Γ' := A :: Γ` instance of `openDeductionOfSubset`.
-/
def openDeductionTheorem {fc : FrameClass} (Γ : OpenContext) (A B : OpenFormula)
    (d : (A :: Γ) ⊢▷[fc] B) : Γ ⊢▷[fc] A.imp B :=
  openDeductionOfSubset Γ A d (List.Subset.refl _)

/-- Converse of the deduction theorem: `Γ ⊢▷ A → B → (A :: Γ) ⊢▷ B`, by weakening and MP. -/
def openDeductionConverse {fc : FrameClass} (Γ : OpenContext) (A B : OpenFormula)
    (d : Γ ⊢▷[fc] A.imp B) : (A :: Γ) ⊢▷[fc] B :=
  .modus_ponens (A :: Γ) A B
    (.weakening Γ (A :: Γ) (A.imp B) d (List.subset_cons_self A Γ))
    (.assumption (A :: Γ) A (List.mem_cons_self))

/-! ## Context plumbing -/

/-- Weakening an L^▷ theorem into an arbitrary context. -/
def openThmIn {fc : FrameClass} {Γ : OpenContext} {A : OpenFormula} (d : ⊢▷[fc] A) :
    Γ ⊢▷[fc] A :=
  .weakening [] Γ A d (List.nil_subset Γ)

/-- Modus ponens inside an L^▷ context. -/
def openCtxMp {fc : FrameClass} {Γ : OpenContext} {A B : OpenFormula}
    (hAB : Γ ⊢▷[fc] A.imp B) (hA : Γ ⊢▷[fc] A) : Γ ⊢▷[fc] B :=
  .modus_ponens Γ A B hAB hA

/--
**Context substitution for the L^▷ calculus**: replace each assumption of `Γ` by a derivation in
a common target context `Δ`. Structural recursion, transcribing `PlusRules.lean`'s
`substContext` arm for arm; the three empty-context rules are re-weakened into `Δ`.
-/
def openSubstContext {fc : FrameClass} : {Γ : OpenContext} → {φ : OpenFormula} →
    OpenDerivationTree fc Γ φ → {Δ : OpenContext} →
    (∀ ψ, ψ ∈ Γ → OpenDerivationTree fc Δ ψ) → OpenDerivationTree fc Δ φ
  | _, _, .axiom _ φ ax hfc, Δ, _ => .axiom Δ φ ax hfc
  | _, _, .assumption _ φ hφ, _, hs => hs φ hφ
  | _, _, .modus_ponens _ _ _ d₁ d₂, _, hs =>
      openCtxMp (openSubstContext d₁ hs) (openSubstContext d₂ hs)
  | _, _, .necessitation φ d, _, _ => openThmIn (.necessitation φ d)
  | _, _, .temporal_necessitation φ d, _, _ => openThmIn (.temporal_necessitation φ d)
  | _, _, .time_reflection φ d, _, _ => openThmIn (.time_reflection φ d)
  | _, _, .weakening _ _ _ d h, _, hs =>
      openSubstContext d (fun ψ hψ => hs ψ (h hψ))

end FormalSystem.OpenLanguage.ProofMode
