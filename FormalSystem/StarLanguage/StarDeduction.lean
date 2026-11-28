/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.StarLanguage.Derivation

/-!
# TM⋆ deduction theorem, context substitution, and the generalized K rules

The `StarDerivationTree` mirror of the three proof-mode prerequisites an object language needs:
a deduction theorem, context substitution, and a generalized K rule per universal operator.
**Nothing here is semantic**: the only import is `StarLanguage/Derivation.lean`, and every
declaration is a `StarDerivationTree` term.

## Template

`FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` is transcribed arm for arm. Its
`deductionOfSubset` is stated for an arbitrary `Γ' ⊆ A :: Γ`, which is what makes the
`weakening` case a direct recursive call with no height measure; the three empty-context rules
(MN, TN, TR) land in a single `starDeductionThm` arm rather than being ruled out. `StarFormula`
has decidable equality, so the whole recursion is computable. The four axioms consumed are
`StarAxiom.prop_k`, `StarAxiom.prop_s`, `StarAxiom.ex_falso` and `StarAxiom.peirce`, each at
`FrameClass.Base`.

`FormalSystem/Theorems/ProofMode/PlusRules.lean` supplies the other two shapes: `substContext`
transcribes as `starSubstContext`, and `liftContext` is the operator-generic generalized-K
engine — given empty-context necessitation for an operator and a K-distribution theorem for it,
each generalized K rule is one line.

## The four universal operators

`□` and `⊡` have both halves natively: `necessitation` is primitive and `modal_k_dist` is an
axiom, while `StarLanguage.stabNecessitation` is already derived in `Derivation.lean` and
`stab_k` is an axiom. `G` has primitive `temporal_necessitation` but **no** K axiom, and no
transfer route exists — there is no `substStar`, and `StarAxiom.ofPlusAxiom` reaches only
`ofPlus`-shaped formulas — so `starGDistribution` is re-derived natively from BX3
(`right_mono_until`) at `χ := ⊤` plus propositional contraposition, following
`FormalSystem/Theorems/TemporalDerived.lean`'s own four-step route. `H` then follows from `G` by
time reflection, for both necessitation and distribution.

The registers `↑ⁱ`/`↓ⁱ` carry no generalized K rule. `StarDerivationTree` has no
register-necessitation rule, which `liftContext` requires at the empty context; see
`FormalSystem/StarLanguage/README.md` for the written obstruction.

## References

* `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` — the deduction-theorem template
* `FormalSystem/Theorems/ProofMode/PlusRules.lean` — `substContext`, `liftContext`, and the TM⁺
  generalized K rules this module mirrors
* `FormalSystem/Theorems/TemporalDerived.lean` — the BX3 route to `G`-distribution
* `FormalSystem/StarLanguage/Derivation.lean` — `StarDerivationTree`, `stabNecessitation`

## Tags

proof-mode · star-language · deduction-theorem · generalized-k
-/

namespace FormalSystem.StarLanguage.ProofMode

open FormalSystem.Syntax
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.StarLanguage

/-! ## Deduction theorem cases -/

/-- Deduction case for axioms: `Γ ⊢⋆ A → φ` when `φ` is an axiom available at `fc`, by
`prop_s`. -/
def starDeductionAxiom {fc : FrameClass} (Γ : StarContext) (A φ : StarFormula)
    (h_ax : StarAxiom φ) (h_fc : h_ax.minFrameClass ≤ fc) : Γ ⊢⋆[fc] A.imp φ :=
  .modus_ponens Γ φ (A.imp φ)
    (.axiom Γ _ (StarAxiom.prop_s φ A) (FrameClass.base_le fc))
    (.axiom Γ φ h_ax h_fc)

/-- Deduction case for a theorem: `Γ ⊢⋆ A → φ` when `⊢⋆ φ`, by `prop_s` and weakening. Covers
the three empty-context rules MN, TN and TR. -/
def starDeductionThm {fc : FrameClass} (Γ : StarContext) (A φ : StarFormula) (d : ⊢⋆[fc] φ) :
    Γ ⊢⋆[fc] A.imp φ :=
  .modus_ponens Γ φ (A.imp φ)
    (.axiom Γ _ (StarAxiom.prop_s φ A) (FrameClass.base_le fc))
    (.weakening [] Γ φ d (List.nil_subset Γ))

/-- Deduction case for the same assumption: `Γ ⊢⋆ A → A`, the SKK identity. -/
def starDeductionAssumptionSame {fc : FrameClass} (Γ : StarContext) (A : StarFormula) :
    Γ ⊢⋆[fc] A.imp A :=
  let k₁ : Γ ⊢⋆[fc] A.imp ((A.imp A).imp A) :=
    .axiom Γ _ (StarAxiom.prop_s A (A.imp A)) (FrameClass.base_le fc)
  let k₂ : Γ ⊢⋆[fc] A.imp (A.imp A) :=
    .axiom Γ _ (StarAxiom.prop_s A A) (FrameClass.base_le fc)
  let s : Γ ⊢⋆[fc] (A.imp ((A.imp A).imp A)).imp ((A.imp (A.imp A)).imp (A.imp A)) :=
    .axiom Γ _ (StarAxiom.prop_k A (A.imp A) A) (FrameClass.base_le fc)
  .modus_ponens Γ _ _ (.modus_ponens Γ _ _ s k₁) k₂

/-- Deduction case for another assumption: `Γ ⊢⋆ A → B` when `B ∈ Γ`, by `prop_s`. -/
def starDeductionAssumptionOther {fc : FrameClass} (Γ : StarContext) (A B : StarFormula)
    (h_mem : B ∈ Γ) : Γ ⊢⋆[fc] A.imp B :=
  .modus_ponens Γ B (A.imp B)
    (.axiom Γ _ (StarAxiom.prop_s B A) (FrameClass.base_le fc))
    (.assumption Γ B h_mem)

/-- Deduction case for modus ponens: from `Γ ⊢⋆ A → (C → D)` and `Γ ⊢⋆ A → C`, `Γ ⊢⋆ A → D`,
by `prop_k`. -/
def starDeductionMp {fc : FrameClass} (Γ : StarContext) (A C D : StarFormula)
    (h₁ : Γ ⊢⋆[fc] A.imp (C.imp D)) (h₂ : Γ ⊢⋆[fc] A.imp C) : Γ ⊢⋆[fc] A.imp D :=
  .modus_ponens Γ (A.imp C) (A.imp D)
    (.modus_ponens Γ (A.imp (C.imp D)) ((A.imp C).imp (A.imp D))
      (.axiom Γ _ (StarAxiom.prop_k A C D) (FrameClass.base_le fc)) h₁)
    h₂

/-! ## The deduction theorem -/

/--
**Generalized deduction theorem for TM⋆.** From `Γ' ⊢⋆ φ` and `Γ' ⊆ A :: Γ`, conclude
`Γ ⊢⋆ A → φ`.

Structural recursion on the derivation. The generalization over `Γ'` is what makes the
`weakening` case a direct recursive call (its sub-derivation lives at some `Γ'' ⊆ Γ' ⊆ A :: Γ`),
with no height measure needed; the three empty-context rules land in `starDeductionThm`.
-/
def starDeductionOfSubset {fc : FrameClass} {Γ' : StarContext} {φ : StarFormula}
    (Γ : StarContext) (A : StarFormula) (d : Γ' ⊢⋆[fc] φ) (h_sub : Γ' ⊆ A :: Γ) :
    Γ ⊢⋆[fc] A.imp φ :=
  match d with
  | .axiom _ φ h_ax h_fc => starDeductionAxiom Γ A φ h_ax h_fc
  | .assumption _ φ h_mem =>
      if h_eq : φ = A then
        h_eq ▸ starDeductionAssumptionSame Γ φ
      else
        starDeductionAssumptionOther Γ A φ
          (by
            have := h_sub h_mem
            simp only [List.mem_cons] at this
            exact this.resolve_left h_eq)
  | .modus_ponens _ ψ χ d₁ d₂ =>
      starDeductionMp Γ A ψ χ (starDeductionOfSubset Γ A d₁ h_sub)
        (starDeductionOfSubset Γ A d₂ h_sub)
  | .necessitation ψ d => starDeductionThm Γ A _ (.necessitation ψ d)
  | .temporal_necessitation ψ d => starDeductionThm Γ A _ (.temporal_necessitation ψ d)
  | .time_reflection ψ d => starDeductionThm Γ A _ (.time_reflection ψ d)
  | .weakening _ _ _ d h => starDeductionOfSubset Γ A d (fun _ hx => h_sub (h hx))

/--
**The deduction theorem for TM⋆**: `(A :: Γ) ⊢⋆[fc] B → Γ ⊢⋆[fc] A.imp B`.

The `Γ' := A :: Γ` instance of `starDeductionOfSubset`.
-/
def starDeductionTheorem {fc : FrameClass} (Γ : StarContext) (A B : StarFormula)
    (d : (A :: Γ) ⊢⋆[fc] B) : Γ ⊢⋆[fc] A.imp B :=
  starDeductionOfSubset Γ A d (List.Subset.refl _)

/-- Converse of the deduction theorem: `Γ ⊢⋆ A → B → (A :: Γ) ⊢⋆ B`, by weakening and MP. -/
def starDeductionConverse {fc : FrameClass} (Γ : StarContext) (A B : StarFormula)
    (d : Γ ⊢⋆[fc] A.imp B) : (A :: Γ) ⊢⋆[fc] B :=
  .modus_ponens (A :: Γ) A B
    (.weakening Γ (A :: Γ) (A.imp B) d (List.subset_cons_self A Γ))
    (.assumption (A :: Γ) A (List.mem_cons_self))

/-! ## Context plumbing -/

/-- Weakening a TM⋆ theorem into an arbitrary context. -/
def starThmIn {fc : FrameClass} {Γ : StarContext} {A : StarFormula} (d : ⊢⋆[fc] A) :
    Γ ⊢⋆[fc] A :=
  .weakening [] Γ A d (List.nil_subset Γ)

/-- Modus ponens inside a TM⋆ context. -/
def starCtxMp {fc : FrameClass} {Γ : StarContext} {A B : StarFormula}
    (hAB : Γ ⊢⋆[fc] A.imp B) (hA : Γ ⊢⋆[fc] A) : Γ ⊢⋆[fc] B :=
  .modus_ponens Γ A B hAB hA

/--
**Context substitution for TM⋆**: replace each assumption of `Γ` by a derivation in a common
target context `Δ`. Structural recursion, transcribing `PlusRules.lean`'s `substContext` arm for
arm; the three empty-context rules are re-weakened into `Δ`.
-/
def starSubstContext {fc : FrameClass} : {Γ : StarContext} → {φ : StarFormula} →
    StarDerivationTree fc Γ φ → {Δ : StarContext} →
    (∀ ψ, ψ ∈ Γ → StarDerivationTree fc Δ ψ) → StarDerivationTree fc Δ φ
  | _, _, .axiom _ φ ax hfc, Δ, _ => .axiom Δ φ ax hfc
  | _, _, .assumption _ φ hφ, _, hs => hs φ hφ
  | _, _, .modus_ponens _ _ _ d₁ d₂, _, hs =>
      starCtxMp (starSubstContext d₁ hs) (starSubstContext d₂ hs)
  | _, _, .necessitation φ d, _, _ => starThmIn (.necessitation φ d)
  | _, _, .temporal_necessitation φ d, _, _ => starThmIn (.temporal_necessitation φ d)
  | _, _, .time_reflection φ d, _, _ => starThmIn (.time_reflection φ d)
  | _, _, .weakening _ _ _ d h, _, hs =>
      starSubstContext d (fun ψ hψ => hs ψ (h hψ))

end FormalSystem.StarLanguage.ProofMode
