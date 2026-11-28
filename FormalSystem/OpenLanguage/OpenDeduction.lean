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

/-! ## Propositional combinators

Each is a theorem-level derivation obtained by working in a context and discharging with
`openDeductionTheorem`. -/

/-- Transitivity: from `⊢▷ A → B` and `⊢▷ B → C`, `⊢▷ A → C`. -/
def openImpTrans {fc : FrameClass} {A B C : OpenFormula} (h₁ : ⊢▷[fc] A.imp B)
    (h₂ : ⊢▷[fc] B.imp C) : ⊢▷[fc] A.imp C :=
  openDeductionTheorem [] A C
    (.modus_ponens [A] B C (openThmIn h₂)
      (.modus_ponens [A] A B (openThmIn h₁) (.assumption [A] A List.mem_cons_self)))

/-- The internalised contrapositive: `⊢▷ (A → B) → (¬B → ¬A)`. Three nested discharges from
`[A, ¬B, A → B] ⊢▷ ⊥`. The three membership side goals need `OpenFormula.neg` in the simp set,
since it is a plain `def` rather than a reducible abbreviation. -/
def openContraposeImp {fc : FrameClass} (A B : OpenFormula) :
    ⊢▷[fc] (A.imp B).imp (B.neg.imp A.neg) :=
  openDeductionTheorem [] (A.imp B) (B.neg.imp A.neg)
    (openDeductionTheorem [A.imp B] B.neg A.neg
      (openDeductionTheorem [B.neg, A.imp B] A .bot
        (.modus_ponens [A, B.neg, A.imp B] B .bot
          (.assumption [A, B.neg, A.imp B] B.neg (by simp [OpenFormula.neg]))
          (.modus_ponens [A, B.neg, A.imp B] A B
            (.assumption [A, B.neg, A.imp B] (A.imp B) (by simp [OpenFormula.neg]))
            (.assumption [A, B.neg, A.imp B] A (by simp [OpenFormula.neg]))))))

/-- Contraposition: from `⊢▷ A → B`, `⊢▷ ¬B → ¬A`. -/
def openContraposition {fc : FrameClass} {A B : OpenFormula} (h : ⊢▷[fc] A.imp B) :
    ⊢▷[fc] B.neg.imp A.neg :=
  .modus_ponens [] _ _ (openContraposeImp A B) h

/-! ## `G`-distribution, derived natively from BX3

The same four-step route as `StarDeduction.lean`'s, for the same reason: this calculus has no
`G`-distribution axiom and no substitution transfer to import one across. BX3
(`right_mono_until`) at `χ := ⊤` is `F`-monotonicity, because `someFuture φ` is `⊤ U φ`; and
`allFuture φ` is `(someFuture φ.neg).neg`. -/

/-- `⊢▷ ¬(¬ψ → ¬φ) → ¬(φ → ψ)`: the contrapositive of the contrapositive, composed with
itself. -/
def openNegContrapositiveImpNeg {fc : FrameClass} (φ ψ : OpenFormula) :
    ⊢▷[fc] (ψ.neg.imp φ.neg).neg.imp (φ.imp ψ).neg :=
  .modus_ponens [] _ _ (openContraposeImp (φ.imp ψ) (ψ.neg.imp φ.neg)) (openContraposeImp φ ψ)

/-- `⊢▷ F(¬(¬ψ → ¬φ)) → F(¬(φ → ψ))`: the previous tautology lifted through `G` by temporal
necessitation, then through `F` by BX3 at `χ := ⊤`. -/
def openFNegContraImpFNeg {fc : FrameClass} (φ ψ : OpenFormula) :
    ⊢▷[fc] (OpenFormula.someFuture (ψ.neg.imp φ.neg).neg).imp
      (OpenFormula.someFuture (φ.imp ψ).neg) :=
  .modus_ponens [] _ _
    (.axiom [] _
      (OpenAxiom.right_mono_until (ψ.neg.imp φ.neg).neg (φ.imp ψ).neg OpenFormula.top)
      (FrameClass.base_le fc))
    (.temporal_necessitation _ (openNegContrapositiveImpNeg φ ψ))

/-- `⊢▷ G(φ → ψ) → G(¬ψ → ¬φ)`: the contrapositive of the previous step, read through
`allFuture X = (someFuture X.neg).neg`. -/
def openGImpToGContra {fc : FrameClass} (φ ψ : OpenFormula) :
    ⊢▷[fc] (φ.imp ψ).allFuture.imp (ψ.neg.imp φ.neg).allFuture :=
  openContraposition (openFNegContraImpFNeg φ ψ)

/-- `⊢▷ G(¬ψ → ¬φ) → (Gφ → Gψ)`: BX3 at `α := ¬ψ, β := ¬φ, χ := ⊤` gives `F(¬ψ) → F(¬φ)`,
whose contrapositive is `Gφ → Gψ`. -/
def openGContraToGK {fc : FrameClass} (φ ψ : OpenFormula) :
    ⊢▷[fc] (ψ.neg.imp φ.neg).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  openImpTrans
    (.axiom [] _ (OpenAxiom.right_mono_until ψ.neg φ.neg OpenFormula.top)
      (FrameClass.base_le fc))
    (openContraposeImp (OpenFormula.someFuture ψ.neg) (OpenFormula.someFuture φ.neg))

/-- **`G`-distribution for the L^▷ calculus**: `⊢▷ G(φ → ψ) → (Gφ → Gψ)`, derived from BX3 and
propositional contraposition.

Paper: — (formalization-native; the L^▷ proof system is this tree's construction)
-/
def openGDistribution {fc : FrameClass} (φ ψ : OpenFormula) :
    ⊢▷[fc] (φ.imp ψ).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  openImpTrans (openGImpToGContra φ ψ) (openGContraToGK φ ψ)

/-! ## The past side, by time reflection

`OpenFormula` exports no `reflect_time_allFuture`/`_allPast`, so both proofs below unfold the
derived operators in their `simpa only` set rather than pushing `reflectTime` through a named
lemma. -/

/-- **Past necessitation for the L^▷ calculus**: `⊢▷ A ⟹ ⊢▷ HA`, as TR ∘ TN ∘ TR. -/
def openPastNecessitation {fc : FrameClass} (A : OpenFormula) (d : ⊢▷[fc] A) :
    ⊢▷[fc] A.allPast := by
  have h := OpenDerivationTree.time_reflection (fc := fc) _
    (OpenDerivationTree.temporal_necessitation (fc := fc) _
      (OpenDerivationTree.time_reflection (fc := fc) _ d))
  simpa only [OpenFormula.allFuture, OpenFormula.allPast, OpenFormula.someFuture,
    OpenFormula.somePast, OpenFormula.neg, OpenFormula.top, OpenFormula.reflectTime,
    OpenFormula.reflect_time_involution] using h

/-- **`H`-distribution for the L^▷ calculus**: `⊢▷ H(φ → ψ) → (Hφ → Hψ)`, by TR transport of
`openGDistribution` at the reflected arguments. `fc` is pinned on both `time_reflection` and the
transported theorem; without the pin the elaborator cannot synthesize it and the failure cascades
through the whole `have`. -/
def openHDistribution {fc : FrameClass} (φ ψ : OpenFormula) :
    ⊢▷[fc] (φ.imp ψ).allPast.imp (φ.allPast.imp ψ.allPast) := by
  have h := OpenDerivationTree.time_reflection (fc := fc) _
    (openGDistribution (fc := fc) φ.reflectTime ψ.reflectTime)
  simpa only [OpenFormula.allFuture, OpenFormula.allPast, OpenFormula.someFuture,
    OpenFormula.somePast, OpenFormula.neg, OpenFormula.top, OpenFormula.reflectTime,
    OpenFormula.reflect_time_involution] using h

/-! ## The generalized K rules

Six of them, two more than TM⋆: `▷` and `◁` have both halves natively, because `ofut_k` and
`opast_k` are axioms and `ofutNecessitation`/`opastNecessitation` are already derived in
`OpenDerivation.lean`. No operator of this calculus is left without a rule. -/

/-- Lift a context under an operator, given empty-context necessitation and normal distribution
for it. Transcribes `PlusRules.lean`'s `liftContext`. -/
def openLiftContext {fc : FrameClass} (op : OpenFormula → OpenFormula)
    (nec : ∀ A, OpenDerivationTree fc [] A → OpenDerivationTree fc [] (op A))
    (dist : ∀ A B, OpenDerivationTree fc [] ((op (A.imp B)).imp ((op A).imp (op B)))) :
    (Γ : OpenContext) → (φ : OpenFormula) → OpenDerivationTree fc Γ φ →
      OpenDerivationTree fc (Γ.map op) (op φ)
  | [], φ, d => nec φ d
  | A :: Γ, φ, d =>
      openDeductionConverse _ _ _
        (openCtxMp (openThmIn (dist A φ))
          (openLiftContext op nec dist Γ (A.imp φ) (openDeductionTheorem Γ A φ d)))

/-- **Generalized modal K**: `Γ ⊢▷ φ ⟹ □Γ ⊢▷ □φ`, over primitive `necessitation` and the
`modal_k_dist` axiom. -/
def openGeneralizedModalK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.box) ⊢▷[fc] OpenFormula.box φ :=
  openLiftContext OpenFormula.box (fun A h => OpenDerivationTree.necessitation A h)
    (fun A B => .axiom [] _ (OpenAxiom.modal_k_dist A B) (FrameClass.base_le fc)) Γ φ d

/-- **Generalized temporal K**: `Γ ⊢▷ φ ⟹ GΓ ⊢▷ Gφ`, over primitive `temporal_necessitation`
and the derived `openGDistribution`. -/
def openGeneralizedTemporalK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) :
    (Γ.map OpenFormula.allFuture) ⊢▷[fc] OpenFormula.allFuture φ :=
  openLiftContext OpenFormula.allFuture
    (fun A h => OpenDerivationTree.temporal_necessitation A h) openGDistribution Γ φ d

/-- **Generalized past K**: `Γ ⊢▷ φ ⟹ HΓ ⊢▷ Hφ`, over the two derived past results. -/
def openGeneralizedPastK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) :
    (Γ.map OpenFormula.allPast) ⊢▷[fc] OpenFormula.allPast φ :=
  openLiftContext OpenFormula.allPast openPastNecessitation openHDistribution Γ φ d

/-- **Generalized stability K**: `Γ ⊢▷ φ ⟹ ⊡Γ ⊢▷ ⊡φ`, over the derived `stabNecessitation` and
the `stab_k` axiom. -/
def openGeneralizedStabK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.stab) ⊢▷[fc] OpenFormula.stab φ :=
  openLiftContext OpenFormula.stab (fun _ h => stabNecessitation h)
    (fun A B => .axiom [] _ (OpenAxiom.stab_k A B) (FrameClass.base_le fc)) Γ φ d

/-- **Generalized open-future K**: `Γ ⊢▷ φ ⟹ ▷Γ ⊢▷ ▷φ`, over the derived `ofutNecessitation`
and the `ofut_k` axiom. -/
def openGeneralizedOfutK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.ofut) ⊢▷[fc] OpenFormula.ofut φ :=
  openLiftContext OpenFormula.ofut (fun _ h => ofutNecessitation h)
    (fun A B => .axiom [] _ (OpenAxiom.ofut_k A B) (FrameClass.base_le fc)) Γ φ d

/-- **Generalized open-past K**: `Γ ⊢▷ φ ⟹ ◁Γ ⊢▷ ◁φ`, over the derived `opastNecessitation`
and the `opast_k` axiom. -/
def openGeneralizedOpastK {fc : FrameClass} (Γ : OpenContext) (φ : OpenFormula)
    (d : Γ ⊢▷[fc] φ) : (Γ.map OpenFormula.opast) ⊢▷[fc] OpenFormula.opast φ :=
  openLiftContext OpenFormula.opast (fun _ h => opastNecessitation h)
    (fun A B => .axiom [] _ (OpenAxiom.opast_k A B) (FrameClass.base_le fc)) Γ φ d

end FormalSystem.OpenLanguage.ProofMode
