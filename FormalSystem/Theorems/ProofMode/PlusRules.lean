/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.PlusLanguage.Substitution
import FormalSystem.Theorems.GeneralizedNecessitation
import FormalSystem.Theorems.Propositional.Core
import FormalSystem.Theorems.TemporalDerived

/-!
# Derivation-producing rules for the TM⁺ proof mode

These functions build `PlusDerivationTree` values. Propositional and temporal theorem
schemata are transferred from TM by `ofTMSubst`, which permits arbitrary `PlusFormula`
arguments and handles time reflection with its required shifted substitution.

Deduction and context substitution recurse directly over native TM⁺ derivations. Contextual
modal and temporal introduction uses deduction, the relevant K theorem, and empty-context
necessitation. No semantic validity, completeness, or `Nonempty` extraction is used.

The source rules are the paper's MP, MN, TN and TR, together with its propositional and
Burgess–Xu schemata. Stability uses TM⁺'s checked `stab_k` and derived `stabNecessitation`.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax
open FormalSystem.ProofSystem (FrameClass DerivationTree)
open FormalSystem.PlusLanguage

variable {fc : FrameClass}

/-- Modus ponens in a native TM⁺ context. -/
def ctxMp {Γ : PlusContext} {A B : PlusFormula}
    (hAB : PlusDerivationTree fc Γ (A.imp B)) (hA : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ B :=
  .modus_ponens Γ A B hAB hA

/-- Weaken a native TM⁺ derivation along a proved context inclusion. -/
def weaken {Γ Δ : PlusContext} {A : PlusFormula} (d : PlusDerivationTree fc Γ A)
    (h : Γ ⊆ Δ) : PlusDerivationTree fc Δ A :=
  .weakening Γ Δ A d h

/-- Import a closed TM⁺ derivation into an arbitrary context. -/
def thmIn {Γ : PlusContext} {A : PlusFormula} (d : PlusDerivationTree fc [] A) :
    PlusDerivationTree fc Γ A :=
  weaken d (List.nil_subset Γ)

/-- The empty logical context requires no assumption derivations. -/
def nilContextProofs (Γ : PlusContext) :
    ∀ φ, φ ∈ ([] : PlusContext) → PlusDerivationTree fc Γ φ := by
  intro φ hφ
  exact False.elim (by simp at hφ)

/-- Extend a derivation environment without eliminating a propositional disjunction into Type. -/
def consContextProofs {Γ Δ : PlusContext} {A : PlusFormula}
    (hA : PlusDerivationTree fc Γ A)
    (hs : ∀ φ, φ ∈ Δ → PlusDerivationTree fc Γ φ) :
    ∀ φ, φ ∈ A :: Δ → PlusDerivationTree fc Γ φ := by
  intro φ hφ
  by_cases h : φ = A
  · subst φ
    exact hA
  · exact hs φ ((List.mem_cons.mp hφ).resolve_left h)

/-! ## Family-Neutral Schema Transfer

The vocabulary every TM⁺ family module uses to read a TM theorem schema at TM⁺ arguments: a
fresh TM atom to state the schema over, a substitution assigning the ordered TM⁺ arguments to
those atoms, and the two arities of in-context application. It is family-neutral — no
declaration here names a temporal, modal or Boolean operator — so it belongs in the TM⁺ base
rather than in any one family module.
-/

namespace TemporalSchema

/-- A fresh TM atom in a temporal schema. -/
def atom (n : Nat) : Formula := .atom (Atom.mkFresh "" n)

/-- Substitute the ordered TM⁺ arguments of a temporal schema. -/
def assign4 (A B C D : PlusFormula) (p : Atom) : PlusFormula :=
  match p.freshIndex with
  | some 0 => A
  | some 1 => B
  | some 2 => C
  | _ => D

/-- Apply a transferred closed binary schema in context. -/
def apply2 {Γ : PlusContext} {σ : Atom → PlusFormula} {A B C : Formula}
    (rule : DerivationTree fc [] (A.imp (B.imp C)))
    (hA : PlusDerivationTree fc Γ (substPlus σ A)) (hB : PlusDerivationTree fc Γ (substPlus σ B)) :
    PlusDerivationTree fc Γ (substPlus σ C) :=
  ctxMp (ctxMp (thmIn (.ofTMSubst σ rule)) hA) hB

/-- Apply a transferred closed ternary schema in context. -/
def apply3 {Γ : PlusContext} {σ : Atom → PlusFormula} {A B C D : Formula}
    (rule : DerivationTree fc [] (A.imp (B.imp (C.imp D))))
    (hA : PlusDerivationTree fc Γ (substPlus σ A)) (hB : PlusDerivationTree fc Γ (substPlus σ B))
    (hC : PlusDerivationTree fc Γ (substPlus σ C)) : PlusDerivationTree fc Γ (substPlus σ D) :=
  ctxMp (ctxMp (ctxMp (thmIn (.ofTMSubst σ rule)) hA) hB) hC

end TemporalSchema

private def assignTwo (A B : PlusFormula) (p : Atom) : PlusFormula :=
  match p.freshIndex with
  | some 0 => A
  | _ => B

/-- The propositional identity schema at any TM⁺ formula. -/
def identity (A : PlusFormula) : PlusDerivationTree fc [] (A.imp A) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.Combinators.identity (TemporalSchema.atom 0))

/-- Pairing at arbitrary TM⁺ formulas, transferred from its TM schema. -/
def pairing (A B : PlusFormula) :
    PlusDerivationTree fc [] (A.imp (B.imp (A.and B))) :=
  .ofTMSubst (assignTwo A B)
    (FormalSystem.Theorems.Combinators.pairing (TemporalSchema.atom 0) (TemporalSchema.atom 1))

/-- Left conjunction elimination, transferred from its TM schema. -/
def lceImp (A B : PlusFormula) : PlusDerivationTree fc [] ((A.and B).imp A) :=
  .ofTMSubst (assignTwo A B)
    (FormalSystem.Theorems.Propositional.lceImp (TemporalSchema.atom 0) (TemporalSchema.atom 1))

/-- Right conjunction elimination, transferred from its TM schema. -/
def rceImp (A B : PlusFormula) : PlusDerivationTree fc [] ((A.and B).imp B) :=
  .ofTMSubst (assignTwo A B)
    (FormalSystem.Theorems.Propositional.rceImp (TemporalSchema.atom 0) (TemporalSchema.atom 1))

private def weakenUnderImp {Γ : PlusContext} {A B : PlusFormula}
    (d : PlusDerivationTree fc Γ B) : PlusDerivationTree fc Γ (A.imp B) :=
  ctxMp (.axiom Γ _ (.prop_s B A) (FrameClass.base_le fc)) d

private def mapUnderImp : {Γ : PlusContext} → {φ : PlusFormula} →
    PlusDerivationTree fc Γ φ → (Δ : PlusContext) → (A : PlusFormula) →
    (∀ ψ, ψ ∈ Γ → PlusDerivationTree fc Δ (A.imp ψ)) →
    PlusDerivationTree fc Δ (A.imp φ)
  | _, _, .axiom _ φ ax hfc, Δ, _, _ =>
      weakenUnderImp (.axiom Δ φ ax hfc)
  | _, _, .assumption _ φ hφ, _, _, hs => hs φ hφ
  | _, _, .modus_ponens _ φ ψ d₁ d₂, Δ, A, hs =>
      ctxMp
        (ctxMp (.axiom Δ _ (.prop_k A φ ψ) (FrameClass.base_le fc))
          (mapUnderImp d₁ Δ A hs))
        (mapUnderImp d₂ Δ A hs)
  | _, _, .necessitation φ d, _, _, _ =>
      weakenUnderImp (thmIn (.necessitation φ d))
  | _, _, .temporal_necessitation φ d, _, _, _ =>
      weakenUnderImp (thmIn (.temporal_necessitation φ d))
  | _, _, .time_reflection φ d, _, _, _ =>
      weakenUnderImp (thmIn (.time_reflection φ d))
  | _, _, .weakening _ _ _ d h, Δ, A, hs =>
      mapUnderImp d Δ A (fun ψ hψ => hs ψ (h hψ))

/-- Native TM⁺ deduction, by structural recursion rather than a semantic argument. -/
def deductionTheorem (Γ : PlusContext) (A B : PlusFormula)
    (d : PlusDerivationTree fc (A :: Γ) B) : PlusDerivationTree fc Γ (A.imp B) :=
  mapUnderImp d Γ A fun ψ hψ => by
    by_cases h : ψ = A
    · subst ψ
      exact thmIn (identity A)
    · have hΓ : ψ ∈ Γ := (List.mem_cons.mp hψ).resolve_left h
      exact weakenUnderImp (.assumption Γ ψ hΓ)

/-- Apply an implication under its antecedent as an additional assumption. -/
def reverseDeduction {Γ : PlusContext} {A B : PlusFormula}
    (d : PlusDerivationTree fc Γ (A.imp B)) : PlusDerivationTree fc (A :: Γ) B :=
  ctxMp
    (weaken d (by intro ψ hψ; exact List.mem_cons_of_mem A hψ))
    (.assumption (A :: Γ) A (by simp))

/-- Cut an established assertion into a native TM⁺ derivation. -/
def cut {Γ : PlusContext} {A B : PlusFormula}
    (hA : PlusDerivationTree fc Γ A) (d : PlusDerivationTree fc (A :: Γ) B) :
    PlusDerivationTree fc Γ B :=
  ctxMp (deductionTheorem Γ A B d) hA

/-- Replace each assumption by a derivation in a common target context. -/
def substContext : {Γ : PlusContext} → {φ : PlusFormula} →
    PlusDerivationTree fc Γ φ → {Δ : PlusContext} →
    (∀ ψ, ψ ∈ Γ → PlusDerivationTree fc Δ ψ) → PlusDerivationTree fc Δ φ
  | _, _, .axiom _ φ ax hfc, Δ, _ => .axiom Δ φ ax hfc
  | _, _, .assumption _ φ hφ, _, hs => hs φ hφ
  | _, _, .modus_ponens _ _ _ d₁ d₂, _, hs =>
      ctxMp (substContext d₁ hs) (substContext d₂ hs)
  | _, _, .necessitation φ d, _, _ => thmIn (.necessitation φ d)
  | _, _, .temporal_necessitation φ d, _, _ => thmIn (.temporal_necessitation φ d)
  | _, _, .time_reflection φ d, _, _ => thmIn (.time_reflection φ d)
  | _, _, .weakening _ _ _ d h, _, hs =>
      substContext d (fun ψ hψ => hs ψ (h hψ))

/-- Conjunction introduction in a common context. -/
def andIntro {Γ : PlusContext} {A B : PlusFormula}
    (hA : PlusDerivationTree fc Γ A) (hB : PlusDerivationTree fc Γ B) :
    PlusDerivationTree fc Γ (A.and B) :=
  ctxMp (ctxMp (thmIn (pairing A B)) hA) hB

/-- Left conjunction elimination in a common context. -/
def andFst {Γ : PlusContext} {A B : PlusFormula} (d : PlusDerivationTree fc Γ (A.and B)) :
    PlusDerivationTree fc Γ A :=
  ctxMp (thmIn (lceImp A B)) d

/-- Right conjunction elimination in a common context. -/
def andSnd {Γ : PlusContext} {A B : PlusFormula} (d : PlusDerivationTree fc Γ (A.and B)) :
    PlusDerivationTree fc Γ B :=
  ctxMp (thmIn (rceImp A B)) d

/-- Left disjunction introduction through the transferred propositional schema. -/
def orIntroL (Γ : PlusContext) (A B : PlusFormula) (hA : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ (A.or B) :=
  ctxMp (thmIn (.ofTMSubst (assignTwo A B)
    (FormalSystem.Metalogic.Core.deductionTheorem [] (TemporalSchema.atom 0)
      ((TemporalSchema.atom 0).or (TemporalSchema.atom 1))
      (FormalSystem.Theorems.Propositional.orInl (TemporalSchema.atom 0)
        (TemporalSchema.atom 1))))) hA

/-- Right disjunction introduction through the transferred propositional schema. -/
def orIntroR (Γ : PlusContext) (A B : PlusFormula) (hB : PlusDerivationTree fc Γ B) :
    PlusDerivationTree fc Γ (A.or B) :=
  ctxMp (thmIn (.ofTMSubst (assignTwo A B)
    (FormalSystem.Metalogic.Core.deductionTheorem [] (TemporalSchema.atom 1)
      ((TemporalSchema.atom 0).or (TemporalSchema.atom 1))
      (FormalSystem.Theorems.Propositional.orInr (TemporalSchema.atom 0)
        (TemporalSchema.atom 1))))) hB

/-- Join two implication branches at their common conclusion. -/
def orElim (Γ : PlusContext) (A B C : PlusFormula)
    (hOr : PlusDerivationTree fc Γ (A.or B))
    (hAC : PlusDerivationTree fc Γ (A.imp C))
    (hBC : PlusDerivationTree fc Γ (B.imp C)) : PlusDerivationTree fc Γ C := by
  have hNotA : PlusDerivationTree fc (C.neg :: Γ) A.neg := by
    refine deductionTheorem (C.neg :: Γ) A .bot ?_
    have hC : PlusDerivationTree fc (A :: C.neg :: Γ) C :=
      ctxMp (weaken hAC (by intro ψ hψ; simp [hψ]))
        (.assumption _ A (by simp))
    exact ctxMp (.assumption _ C.neg (by simp)) hC
  have hC : PlusDerivationTree fc (C.neg :: Γ) C :=
    ctxMp (weaken hBC (by intro ψ hψ; simp [hψ]))
      (ctxMp (weaken hOr (by intro ψ hψ; simp [hψ])) hNotA)
  exact ctxMp (.axiom Γ _ (.peirce C .bot) (FrameClass.base_le fc))
    (deductionTheorem Γ C.neg C hC)

/-- Join complete disjunction branches, discharging each branch assumption. -/
def orCases {Γ : PlusContext} {A B C : PlusFormula}
    (hOr : PlusDerivationTree fc Γ (A.or B))
    (hA : PlusDerivationTree fc (A :: Γ) C)
    (hB : PlusDerivationTree fc (B :: Γ) C) : PlusDerivationTree fc Γ C :=
  orElim Γ A B C hOr (deductionTheorem Γ A C hA) (deductionTheorem Γ B C hB)

/-- Future K distribution, transferred from its proved TM schema. -/
def gDistribution (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).allFuture.imp (A.allFuture.imp B.allFuture)) :=
  .ofTMSubst (assignTwo A B)
    (FormalSystem.Theorems.TemporalDerived.gDistribution (TemporalSchema.atom 0)
      (TemporalSchema.atom 1))

/-- Past K distribution, transferred from its proved TM schema. -/
def hDistribution (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).allPast.imp (A.allPast.imp B.allPast)) :=
  .ofTMSubst (assignTwo A B)
    (FormalSystem.Theorems.TemporalDerived.hDistribution (TemporalSchema.atom 0)
      (TemporalSchema.atom 1))

/-- Past necessitation from theorem-level time reflection and future necessitation. -/
def pastNecessitation (A : PlusFormula) (d : PlusDerivationTree fc [] A) :
    PlusDerivationTree fc [] A.allPast := by
  have h := PlusDerivationTree.time_reflection _
    (PlusDerivationTree.temporal_necessitation _ (PlusDerivationTree.time_reflection _ d))
  simpa only [PlusFormula.reflect_time_all_future, PlusFormula.reflect_time_involution] using h

/-! ## Always and sometimes schemata

`△φ` is `Hφ ∧ (φ ∧ Gφ)` and `▽φ` is `¬△(¬φ)`, in TM⁺ exactly as in TM, because
`FormalSystem/Syntax/Connectives.lean` defines both as `abbrev`s over any language carrying the
required operator classes. Every closed schema below is therefore the `ofTMSubst` transfer of
its proved TM original, read at an opaque TM⁺ argument; only `alwaysNecessitation` is native,
because a necessitation rule consumes a derivation rather than stating a closed theorem.
-/

/-- `⊢ △φ → Hφ` in TM⁺, transferred from its TM schema. -/
def alwaysImpAllPast (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A.allPast) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.alwaysImpAllPast (TemporalSchema.atom 0))

/-- `⊢ △φ → φ` in TM⁺, transferred from its TM schema. -/
def alwaysToPresent (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.alwaysToPresent (TemporalSchema.atom 0))

/-- `⊢ △φ → Gφ` in TM⁺, transferred from its TM schema. -/
def alwaysImpAllFuture (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A.allFuture) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.alwaysImpAllFuture (TemporalSchema.atom 0))

/-- `△` K distribution in TM⁺, transferred from its TM schema. -/
def alwaysKDist (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).always.imp (A.always.imp B.always)) :=
  .ofTMSubst (assignTwo A B)
    (FormalSystem.Theorems.TemporalDerived.alwaysKDist (TemporalSchema.atom 0)
      (TemporalSchema.atom 1))

/-- `⊢ φ → ▽φ` in TM⁺, transferred from its TM schema. -/
def presentToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.imp A.sometimes) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.presentToSometimes (TemporalSchema.atom 0))

/-- `⊢ Pφ → ▽φ` in TM⁺, transferred from its TM schema. -/
def pastToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.somePast.imp A.sometimes) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.pastToSometimes (TemporalSchema.atom 0))

/-- `⊢ Fφ → ▽φ` in TM⁺, transferred from its TM schema. -/
def futureToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.someFuture.imp A.sometimes) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.futureToSometimes (TemporalSchema.atom 0))

/-- `⊢ ▽φ → (Pφ ∨ (φ ∨ Fφ))` in TM⁺, transferred from its TM schema. -/
def sometimesToOr (A : PlusFormula) :
    PlusDerivationTree fc [] (A.sometimes.imp (A.somePast.or (A.or A.someFuture))) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.sometimesToOr (TemporalSchema.atom 0))

/-- `⊢ (Pφ ∨ (φ ∨ Fφ)) → ▽φ` in TM⁺, transferred from its TM schema. -/
def orToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] ((A.somePast.or (A.or A.someFuture)).imp A.sometimes) :=
  .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.orToSometimes (TemporalSchema.atom 0))

/-- `△` necessitation in TM⁺, built natively from temporal and past necessitation. -/
def alwaysNecessitation (A : PlusFormula) (d : PlusDerivationTree fc [] A) :
    PlusDerivationTree fc [] A.always :=
  andIntro (pastNecessitation A d)
    (andIntro d (PlusDerivationTree.temporal_necessitation A d))

/-- Lift a context using a proved necessitation operation and normal distribution theorem. -/
def liftContext (op : PlusFormula → PlusFormula)
    (nec : ∀ A, PlusDerivationTree fc [] A → PlusDerivationTree fc [] (op A))
    (dist : ∀ A B, PlusDerivationTree fc [] ((op (A.imp B)).imp ((op A).imp (op B)))) :
    (Γ : PlusContext) → (φ : PlusFormula) → PlusDerivationTree fc Γ φ →
      PlusDerivationTree fc (Γ.map op) (op φ)
  | [], φ, d => nec φ d
  | A :: Γ, φ, d =>
      reverseDeduction
        (ctxMp (thmIn (dist A φ))
          (liftContext op nec dist Γ (A.imp φ) (deductionTheorem Γ A φ d)))

/-- Lift exactly a selected body context under modal necessity. -/
def generalizedModalK (Γ : PlusContext) (φ : PlusFormula) (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.box) φ.box :=
  liftContext PlusFormula.box (fun A h => .necessitation A h)
    (fun A B => .axiom [] _ (.modal_k_dist A B) (FrameClass.base_le fc)) Γ φ d

/-- Lift exactly a selected body context under strict universal future. -/
def generalizedTemporalK (Γ : PlusContext) (φ : PlusFormula)
    (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.allFuture) φ.allFuture :=
  liftContext PlusFormula.allFuture (fun A h => .temporal_necessitation A h)
    gDistribution Γ φ d

/-- Lift exactly a selected body context under strict universal past. -/
def generalizedPastK (Γ : PlusContext) (φ : PlusFormula) (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.allPast) φ.allPast :=
  liftContext PlusFormula.allPast pastNecessitation hDistribution Γ φ d

/-- Lift exactly a selected body context under `△`, the fifth instance of `liftContext`. -/
def generalizedAlwaysK (Γ : PlusContext) (φ : PlusFormula)
    (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.always) φ.always :=
  liftContext PlusFormula.always alwaysNecessitation alwaysKDist Γ φ d

/-- Lift exactly a selected body context under stability, using derived necessitation. -/
def generalizedStabK (Γ : PlusContext) (φ : PlusFormula) (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.stab) (PlusFormula.stab φ) :=
  liftContext PlusFormula.stab (fun _ h => stabNecessitation h)
    (fun A B => .axiom [] _ (.stab_k A B) (FrameClass.base_le fc)) Γ φ d

end FormalSystem.PlusLanguage.ProofMode
