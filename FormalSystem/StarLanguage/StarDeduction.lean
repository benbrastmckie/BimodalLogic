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

/-! ## Propositional combinators

Each is a theorem-level derivation obtained by working in a context and discharging with
`starDeductionTheorem`, exactly as `MinusDeduction.lean`'s combinators are. -/

/-- Transitivity: from `⊢⋆ A → B` and `⊢⋆ B → C`, `⊢⋆ A → C`. -/
def starImpTrans {fc : FrameClass} {A B C : StarFormula} (h₁ : ⊢⋆[fc] A.imp B)
    (h₂ : ⊢⋆[fc] B.imp C) : ⊢⋆[fc] A.imp C :=
  starDeductionTheorem [] A C
    (.modus_ponens [A] B C (starThmIn h₂)
      (.modus_ponens [A] A B (starThmIn h₁) (.assumption [A] A List.mem_cons_self)))

/-- The internalised contrapositive: `⊢⋆ (A → B) → (¬B → ¬A)`. Three nested discharges from
`[A, ¬B, A → B] ⊢⋆ ⊥`. -/
def starContraposeImp {fc : FrameClass} (A B : StarFormula) :
    ⊢⋆[fc] (A.imp B).imp (B.neg.imp A.neg) :=
  starDeductionTheorem [] (A.imp B) (B.neg.imp A.neg)
    (starDeductionTheorem [A.imp B] B.neg A.neg
      (starDeductionTheorem [B.neg, A.imp B] A .bot
        (.modus_ponens [A, B.neg, A.imp B] B .bot
          (.assumption [A, B.neg, A.imp B] B.neg (by simp))
          (.modus_ponens [A, B.neg, A.imp B] A B
            (.assumption [A, B.neg, A.imp B] (A.imp B) (by simp))
            (.assumption [A, B.neg, A.imp B] A (by simp))))))

/-- Contraposition: from `⊢⋆ A → B`, `⊢⋆ ¬B → ¬A`. -/
def starContraposition {fc : FrameClass} {A B : StarFormula} (h : ⊢⋆[fc] A.imp B) :
    ⊢⋆[fc] B.neg.imp A.neg :=
  .modus_ponens [] _ _ (starContraposeImp A B) h

/-! ## `G`-distribution, derived natively from BX3

TM⋆ has no `G`-distribution axiom and no substitution transfer, so the TM route of
`FormalSystem/Theorems/TemporalDerived.lean` is transcribed in four steps. BX3
(`right_mono_until`) at `χ := ⊤` is `F`-monotonicity, because `someFuture φ` is `⊤ U φ`; and
`allFuture φ` is `(someFuture φ.neg).neg`, so both contraposition steps go through by
`rfl`-level unfolding. -/

/-- `⊢⋆ ¬(¬ψ → ¬φ) → ¬(φ → ψ)`: the contrapositive of the contrapositive, composed with
itself. -/
def starNegContrapositiveImpNeg {fc : FrameClass} (φ ψ : StarFormula) :
    ⊢⋆[fc] (ψ.neg.imp φ.neg).neg.imp (φ.imp ψ).neg :=
  .modus_ponens [] _ _ (starContraposeImp (φ.imp ψ) (ψ.neg.imp φ.neg)) (starContraposeImp φ ψ)

/-- `⊢⋆ F(¬(¬ψ → ¬φ)) → F(¬(φ → ψ))`: the previous tautology lifted through `G` by temporal
necessitation, then through `F` by BX3 at `χ := ⊤`. -/
def starFNegContraImpFNeg {fc : FrameClass} (φ ψ : StarFormula) :
    ⊢⋆[fc] (StarFormula.someFuture (ψ.neg.imp φ.neg).neg).imp
      (StarFormula.someFuture (φ.imp ψ).neg) :=
  .modus_ponens [] _ _
    (.axiom [] _
      (StarAxiom.right_mono_until (ψ.neg.imp φ.neg).neg (φ.imp ψ).neg StarFormula.top)
      (FrameClass.base_le fc))
    (.temporal_necessitation _ (starNegContrapositiveImpNeg φ ψ))

/-- `⊢⋆ G(φ → ψ) → G(¬ψ → ¬φ)`: the contrapositive of the previous step, read through
`allFuture X = (someFuture X.neg).neg`. -/
def starGImpToGContra {fc : FrameClass} (φ ψ : StarFormula) :
    ⊢⋆[fc] (φ.imp ψ).allFuture.imp (ψ.neg.imp φ.neg).allFuture :=
  starContraposition (starFNegContraImpFNeg φ ψ)

/-- `⊢⋆ G(¬ψ → ¬φ) → (Gφ → Gψ)`: BX3 at `α := ¬ψ, β := ¬φ, χ := ⊤` gives
`F(¬ψ) → F(¬φ)`, whose contrapositive is `Gφ → Gψ`. -/
def starGContraToGK {fc : FrameClass} (φ ψ : StarFormula) :
    ⊢⋆[fc] (ψ.neg.imp φ.neg).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  starImpTrans
    (.axiom [] _ (StarAxiom.right_mono_until ψ.neg φ.neg StarFormula.top)
      (FrameClass.base_le fc))
    (starContraposeImp (StarFormula.someFuture ψ.neg) (StarFormula.someFuture φ.neg))

/-- **`G`-distribution for TM⋆**: `⊢⋆ G(φ → ψ) → (Gφ → Gψ)`, derived from BX3 and propositional
contraposition. The `K` half of the generalized temporal rule.

Paper: — (formalization-native; the TM⋆ proof system is this tree's construction)
-/
def starGDistribution {fc : FrameClass} (φ ψ : StarFormula) :
    ⊢⋆[fc] (φ.imp ψ).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  starImpTrans (starGImpToGContra φ ψ) (starGContraToGK φ ψ)

/-! ## The past side, by time reflection -/

/-- **Past necessitation for TM⋆**: `⊢⋆ A ⟹ ⊢⋆ HA`, as TR ∘ TN ∘ TR. -/
def starPastNecessitation {fc : FrameClass} (A : StarFormula) (d : ⊢⋆[fc] A) :
    ⊢⋆[fc] A.allPast := by
  have h := StarDerivationTree.time_reflection (fc := fc) _
    (StarDerivationTree.temporal_necessitation (fc := fc) _
      (StarDerivationTree.time_reflection (fc := fc) _ d))
  simpa only [StarFormula.reflect_time_all_future, StarFormula.reflect_time_involution] using h

/-- **`H`-distribution for TM⋆**: `⊢⋆ H(φ → ψ) → (Hφ → Hψ)`, by TR transport of
`starGDistribution` at the reflected arguments. `fc` is pinned on both `time_reflection` and the
transported theorem; without the pin the elaborator cannot synthesize it. -/
def starHDistribution {fc : FrameClass} (φ ψ : StarFormula) :
    ⊢⋆[fc] (φ.imp ψ).allPast.imp (φ.allPast.imp ψ.allPast) := by
  have h := StarDerivationTree.time_reflection (fc := fc) _
    (starGDistribution (fc := fc) φ.reflectTime ψ.reflectTime)
  simpa only [StarFormula.reflectTime, StarFormula.reflect_time_all_future,
    StarFormula.reflect_time_involution] using h

/-! ## The generalized K rules

`starLiftContext` is the whole engine: an operator with empty-context necessitation and a
K-distribution theorem lifts a context under that operator. Each of the four universal operators
`□`, `G`, `H`, `⊡` then takes one line. The registers `↑ⁱ`/`↓ⁱ` have no empty-context
necessitation rule, so they are not among them — see `FormalSystem/StarLanguage/README.md`. -/

/-- Lift a context under an operator, given empty-context necessitation and normal distribution
for it. Transcribes `PlusRules.lean`'s `liftContext`. -/
def starLiftContext {fc : FrameClass} (op : StarFormula → StarFormula)
    (nec : ∀ A, StarDerivationTree fc [] A → StarDerivationTree fc [] (op A))
    (dist : ∀ A B, StarDerivationTree fc [] ((op (A.imp B)).imp ((op A).imp (op B)))) :
    (Γ : StarContext) → (φ : StarFormula) → StarDerivationTree fc Γ φ →
      StarDerivationTree fc (Γ.map op) (op φ)
  | [], φ, d => nec φ d
  | A :: Γ, φ, d =>
      starDeductionConverse _ _ _
        (starCtxMp (starThmIn (dist A φ))
          (starLiftContext op nec dist Γ (A.imp φ) (starDeductionTheorem Γ A φ d)))

/-- **Generalized modal K for TM⋆**: `Γ ⊢⋆ φ ⟹ □Γ ⊢⋆ □φ`, over primitive `necessitation` and
the `modal_k_dist` axiom. -/
def starGeneralizedModalK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) : (Γ.map StarFormula.box) ⊢⋆[fc] StarFormula.box φ :=
  starLiftContext StarFormula.box (fun A h => StarDerivationTree.necessitation A h)
    (fun A B => .axiom [] _ (StarAxiom.modal_k_dist A B) (FrameClass.base_le fc)) Γ φ d

/-- **Generalized temporal K for TM⋆**: `Γ ⊢⋆ φ ⟹ GΓ ⊢⋆ Gφ`, over primitive
`temporal_necessitation` and the derived `starGDistribution`. -/
def starGeneralizedTemporalK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) :
    (Γ.map StarFormula.allFuture) ⊢⋆[fc] StarFormula.allFuture φ :=
  starLiftContext StarFormula.allFuture
    (fun A h => StarDerivationTree.temporal_necessitation A h) starGDistribution Γ φ d

/-- **Generalized past K for TM⋆**: `Γ ⊢⋆ φ ⟹ HΓ ⊢⋆ Hφ`, over the two derived past results. -/
def starGeneralizedPastK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) :
    (Γ.map StarFormula.allPast) ⊢⋆[fc] StarFormula.allPast φ :=
  starLiftContext StarFormula.allPast starPastNecessitation starHDistribution Γ φ d

/-- **Generalized stability K for TM⋆**: `Γ ⊢⋆ φ ⟹ ⊡Γ ⊢⋆ ⊡φ`, over the derived
`StarLanguage.stabNecessitation` and the `stab_k` axiom. -/
def starGeneralizedStabK {fc : FrameClass} (Γ : StarContext) (φ : StarFormula)
    (d : Γ ⊢⋆[fc] φ) : (Γ.map StarFormula.stab) ⊢⋆[fc] StarFormula.stab φ :=
  starLiftContext StarFormula.stab (fun _ h => stabNecessitation h)
    (fun A B => .axiom [] _ (StarAxiom.stab_k A B) (FrameClass.base_le fc)) Γ φ d

end FormalSystem.StarLanguage.ProofMode
