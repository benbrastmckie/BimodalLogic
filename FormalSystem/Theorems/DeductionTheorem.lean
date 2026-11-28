/-
Copyright (c) 2025 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.ProofSystem.Derivation
import FormalSystem.ProofSystem.Derivable
import FormalSystem.Theorems.Combinators

/-!
# Deduction Theorem - Hilbert System Deduction Infrastructure

This module proves the deduction theorem for the TM logic Hilbert system.

## Main Results

- `deductionAxiom`: If φ is an axiom, then `Γ ⊢ A → φ`
- `deductionAssumptionSame`: `Γ ⊢ A → A` (identity)
- `deductionAssumptionOther`: If `B ∈ Γ`, then `Γ ⊢ A → B`
- `deductionMp`: Modus ponens under implication
- `deductionTheorem`: If `A :: Γ ⊢ B` then `Γ ⊢ A → B`
- `deductionConverse`: If `Γ ⊢ A → B` then `A :: Γ ⊢ B` (computable)
- `Derivable.deduction`: Prop-level deduction theorem for `Derivable`

## Overview

The deduction theorem is a foundational result needed by higher layers, particularly for MCS
properties.

## Recorded namespace exception

This module is `FormalSystem.Theorems.DeductionTheorem` but declares
`namespace FormalSystem.Metalogic.Core`. That is a deliberate, recorded deviation, and it is
what `scripts/measure-refactor-partitions.py namespace-audit` reports as one `unrelated` row.

The file used to live at `FormalSystem/Metalogic/Core/DeductionTheorem.lean`, which made it the
single module all four `Theorems -> Metalogic` upward import lines pointed at. Its own imports
(`ProofSystem.Derivation`, `ProofSystem.Derivable`, `Theorems.Combinators`) are all at or below
the Theorems layer, so the file belongs here and the move deleted those four lines. The namespace
did **not** move with it: 51 fully-qualified `FormalSystem.Metalogic.Core.deductionTheorem*`
references sit across 13 files, and renaming them is churn disproportionate to the gain. A later
FQN pass may rename the namespace; until then this docstring is the record, so the audit row is
read as a decision rather than rediscovered as an oversight.

## Implementation Notes

The deduction theorem for Hilbert systems requires induction on the derivation structure.
We handle each case of the Derivable relation:
- Base case: axiom
- Base case: assumption (splits into same vs other)
- Inductive case: modus ponens
- Inductive case: weakening (reduces to subderivation)
- Modal/temporal K rules and time reflection do not apply with non-empty contexts

## References

* `FormalSystem/ProofSystem/Derivation.lean` — Derivability relation
* `FormalSystem/Theorems/Combinators.lean` — Combinator infrastructure
-/

namespace FormalSystem.Metalogic.Core

open FormalSystem.Syntax
open FormalSystem.ProofSystem

open FormalSystem.Theorems.Combinators

/-! ## Helper Lemmas -/

/--
Helper: Apply implication introduction pattern.
If `⊢ φ` then `⊢ A → φ` for any A.

This uses the S axiom (weakening): `φ → (A → φ)`.
-/
private def weakenUnderImp {fc : FrameClass} {φ A : Formula} (h : ⊢[fc] φ) : ⊢[fc] A.imp φ := by
  have s_ax : ⊢[fc] φ.imp (A.imp φ) := DerivationTree.axiom [] _ (Axiom.prop_s φ A) trivial
  exact DerivationTree.modus_ponens [] φ (A.imp φ) s_ax h

/--
Helper: Lift weakening to contexts.
If `Γ ⊢ φ` then `Γ ⊢ A → φ` for formulas φ that are axioms.
-/
private def weakenUnderImpCtx {fc : FrameClass} {Γ : Context} {φ A : Formula}
    (h : Axiom φ) (h_fc : h.minFrameClass ≤ fc) : Γ ⊢[fc] A.imp φ := by
  have ax_deriv : ⊢[fc] φ := DerivationTree.axiom [] φ h h_fc
  have weakened : ⊢[fc] A.imp φ := weakenUnderImp ax_deriv
  exact DerivationTree.weakening [] Γ (A.imp φ) weakened (List.nil_subset Γ)

/--
Exchange lemma: Derivability is preserved under context permutation.

If `Γ ⊢ φ` and `Γ'` is a permutation of `Γ` (same elements, different order),
then `Γ' ⊢ φ`.

This is proven by showing that both `Γ ⊆ Γ'` and `Γ' ⊆ Γ` when they have
the same elements, then using weakening.
-/
private def exchange {fc : FrameClass} {Γ Γ' : Context} {φ : Formula}
    (h : Γ ⊢[fc] φ)
    (h_perm : ∀ x, x ∈ Γ ↔ x ∈ Γ') :
    Γ' ⊢[fc] φ := by
  apply DerivationTree.weakening Γ Γ' φ h
  intro x hx
  exact (h_perm x).mp hx

/--
Helper: Remove an element from a list.

Returns the list with all occurrences of `a` removed.
-/
private def removeAll {α : Type _} [DecidableEq α] (l : List α) (a : α) : List α :=
  l.filter (· ≠ a)

/--
Helper: If `A ∈ Γ'` and `Γ' ⊆ A :: Γ`, then `removeAll Γ' A ⊆ Γ`.

This shows that removing A from Γ' gives a subset of Γ.
-/
private theorem removeAll_subset {A : Formula} {Γ Γ' : Context}
    (_h_mem : A ∈ Γ')
    (h_sub : Γ' ⊆ A :: Γ) :
    removeAll Γ' A ⊆ Γ := by
  intro x hx
  unfold removeAll at hx
  simp only [ne_eq, decide_not, List.mem_filter, Bool.not_eq_eq_eq_not, Bool.not_true,
    decide_eq_false_iff_not] at hx
  have ⟨h_in, h_ne⟩ := hx
  have := h_sub h_in
  simp only [List.mem_cons] at this
  cases this with
  | inl h_eq =>
    -- x = A, but x ≠ A from h_ne
    exact absurd h_eq h_ne
  | inr h_mem => exact h_mem

/--
Helper: If `A ∈ Γ'`, then `A :: removeAll Γ' A` has the same elements as `Γ'`.

This shows that we can move A to the front of the list.
-/
private theorem cons_removeAll_perm {A : Formula} {Γ' : Context}
    (h_mem : A ∈ Γ') :
    ∀ x, x ∈ A :: removeAll Γ' A ↔ x ∈ Γ' := by
  intro x
  constructor
  · intro h
    simp only [List.mem_cons] at h
    cases h with
    | inl h_eq =>
      subst h_eq
      exact h_mem
    | inr h_in =>
      unfold removeAll at h_in
      simp only [ne_eq, decide_not, List.mem_filter, Bool.not_eq_eq_eq_not, Bool.not_true,
        decide_eq_false_iff_not] at h_in
      exact h_in.1
  · intro h
    by_cases hx : x = A
    · subst hx
      simp
    · simp only [List.mem_cons]
      right
      unfold removeAll
      simp only [ne_eq, decide_not, List.mem_filter, Bool.not_eq_eq_eq_not, Bool.not_true,
        decide_eq_false_iff_not]
      exact ⟨h, hx⟩

/-! ## Deduction Theorem Cases -/

/--
Deduction case for axioms: If φ is an axiom, then `Γ ⊢ A → φ`.

**Strategy**: Use S axiom to weaken φ under implication A.
-/
def deductionAxiom {fc : FrameClass} (Γ : Context) (A φ : Formula) (h_ax : Axiom φ)
    (h_fc : h_ax.minFrameClass ≤ fc) :
    Γ ⊢[fc] A.imp φ := by
  exact weakenUnderImpCtx h_ax h_fc

/--
Deduction case for same assumption: `Γ ⊢ A → A`.

**Strategy**: Use identity theorem (already proven in Perpetuity.lean).
-/
def deductionAssumptionSame {fc : FrameClass} (Γ : Context) (A : Formula) :
    Γ ⊢[fc] A.imp A := by
  have id : ⊢ A.imp A := identity A
  have id_fc : ⊢[fc] A.imp A := DerivationTree.lift (fc₁ := .Base) trivial id
  exact DerivationTree.weakening [] Γ (A.imp A) id_fc (List.nil_subset Γ)

/--
Deduction case for other assumptions: If `B ∈ Γ`, then `Γ ⊢ A → B`.

**Strategy**: Use S axiom to weaken assumption B under implication A.
-/
def deductionAssumptionOther {fc : FrameClass} (Γ : Context) (A B : Formula)
    (h_mem : B ∈ Γ) : Γ ⊢[fc] A.imp B := by
  have b_deriv : Γ ⊢[fc] B := DerivationTree.assumption Γ B h_mem
  have s_ax : ⊢[fc] B.imp (A.imp B) := DerivationTree.axiom [] _ (Axiom.prop_s B A) trivial
  have s_weak : Γ ⊢[fc] B.imp (A.imp B) :=
    DerivationTree.weakening [] Γ (B.imp (A.imp B)) s_ax (List.nil_subset Γ)
  exact DerivationTree.modus_ponens Γ B (A.imp B) s_weak b_deriv

/--
Deduction case for modus ponens:
If `Γ ⊢ A → (C → D)` and `Γ ⊢ A → C` then `Γ ⊢ A → D`.

**Strategy**: Use K axiom distribution: `(A → C → D) → ((A → C) → (A → D))`.
-/
def deductionMp {fc : FrameClass} (Γ : Context) (A C D : Formula)
    (h1 : Γ ⊢[fc] A.imp (C.imp D))
    (h2 : Γ ⊢[fc] A.imp C) :
    Γ ⊢[fc] A.imp D := by
  -- K axiom: (A → C → D) → ((A → C) → (A → D))
  have k_ax : ⊢[fc] (A.imp (C.imp D)).imp ((A.imp C).imp (A.imp D)) :=
    DerivationTree.axiom [] _ (Axiom.prop_k A C D) trivial
  have k_weak : Γ ⊢[fc] (A.imp (C.imp D)).imp ((A.imp C).imp (A.imp D)) :=
    DerivationTree.weakening [] Γ _ k_ax (List.nil_subset Γ)
  -- Apply modus ponens twice
  have step1 : Γ ⊢[fc] (A.imp C).imp (A.imp D) :=
    DerivationTree.modus_ponens Γ (A.imp (C.imp D)) ((A.imp C).imp (A.imp D)) k_weak h1
  exact DerivationTree.modus_ponens Γ (A.imp C) (A.imp D) step1 h2

/--
Deduction theorem for contexts where A appears in the middle.

If `Γ' ⊢ φ` and `A ∈ Γ'`, then `(removeAll Γ' A) ⊢ A → φ`.

This is the key lemma for handling the weakening case where A appears in Γ'
but not at the front. By recursing on the structure of the derivation (not using
exchange), all recursive calls have strictly smaller height.
-/
private def deductionWithMem {fc : FrameClass} (Γ' : Context) (A φ : Formula)
    (h : Γ' ⊢[fc] φ) (hA : A ∈ Γ') :
    (removeAll Γ' A) ⊢[fc] A.imp φ := by
  haveI : Decidable (A ∈ Γ') := inferInstance
  match h with
  | DerivationTree.axiom _ ψ h_ax h_fc =>
      -- ψ is an axiom
      exact deductionAxiom (removeAll Γ' A) A ψ h_ax h_fc
  | DerivationTree.assumption _ ψ h_mem =>
      -- ψ ∈ Γ'
      -- Check if ψ = A or ψ ∈ removeAll Γ' A
      by_cases h_eq : ψ = A
      · -- ψ = A, need (removeAll Γ' A) ⊢ A → A
        rw [← h_eq]
        exact deductionAssumptionSame (removeAll Γ' ψ) ψ
      · -- ψ ≠ A, so ψ ∈ removeAll Γ' A
        have h_mem' : ψ ∈ removeAll Γ' A := by
          unfold removeAll
          simp only [ne_eq, decide_not, List.mem_filter, Bool.not_eq_eq_eq_not, Bool.not_true,
            decide_eq_false_iff_not]
          exact ⟨h_mem, h_eq⟩
        exact deductionAssumptionOther (removeAll Γ' A) A ψ h_mem'
  | DerivationTree.modus_ponens _ ψ χ h1 h2 =>
      -- Recursive calls on subderivations
      have ih1 := deductionWithMem Γ' A (ψ.imp χ) h1 hA
      have ih2 := deductionWithMem Γ' A ψ h2 hA
      exact deductionMp (removeAll Γ' A) A ψ χ ih1 ih2
  | DerivationTree.necessitation ψ h_deriv =>
      simp at hA
  | DerivationTree.temporal_necessitation ψ h_deriv =>
      simp at hA
  | DerivationTree.time_reflection ψ h_deriv =>
      simp at hA
  | DerivationTree.weakening Γ'' _ ψ h1 h2 =>
      haveI : Decidable (A ∈ Γ'') := inferInstance
      by_cases hA' : A ∈ Γ''
      · -- Case: A ∈ Γ'', recurse on h1
        have ih := deductionWithMem Γ'' A ψ h1 hA'
        -- Weaken to removeAll Γ' A
        have h_sub : removeAll Γ'' A ⊆ removeAll Γ' A := by
          intro x hx
          unfold removeAll at hx ⊢
          simp only [ne_eq, decide_not, List.mem_filter, Bool.not_eq_eq_eq_not, Bool.not_true,
            decide_eq_false_iff_not] at hx ⊢
          exact ⟨h2 hx.1, hx.2⟩
        exact DerivationTree.weakening (removeAll Γ'' A) (removeAll Γ' A) (A.imp ψ) ih h_sub
      · -- Case: A ∉ Γ'', so Γ'' ⊆ removeAll Γ' A
        have h_sub : Γ'' ⊆ removeAll Γ' A := by
          intro x hx
          unfold removeAll
          simp only [ne_eq, decide_not, List.mem_filter, Bool.not_eq_eq_eq_not, Bool.not_true,
            decide_eq_false_iff_not]
          exact ⟨h2 hx, by
            intro h_eq
            subst h_eq
            exact absurd hx hA'⟩
        have h_weak := DerivationTree.weakening Γ'' (removeAll Γ' A) ψ h1 h_sub
        -- Use S axiom
        have s_ax : ⊢[fc] ψ.imp (A.imp ψ) :=
          DerivationTree.axiom [] _ (Axiom.prop_s ψ A) trivial
        have s_weak :=
          DerivationTree.weakening [] (removeAll Γ' A) _ s_ax (List.nil_subset _)
        exact DerivationTree.modus_ponens (removeAll Γ' A) ψ (A.imp ψ) s_weak h_weak
termination_by h.height
decreasing_by
  -- Prove termination for each recursive call
  -- The recursive calls are:
  -- 1. modus_ponens case: deductionWithMem Γ' A (ψ.imp χ) h1 hA
  -- 2. modus_ponens case: deductionWithMem Γ' A ψ h2 hA
  -- 3. weakening case (A ∈ Γ''): deductionWithMem Γ'' A ψ h1 hA'
  · -- Goal 1: h1.height < h.height (modus_ponens left)
    exact DerivationTree.mp_height_gt_left h1 h2
  · -- Goal 2: h2.height < h.height (modus_ponens right)
    exact DerivationTree.mp_height_gt_right h1 h2
  · -- Goal 3: h1.height < h.height (weakening with A ∈ Γ'')
    exact DerivationTree.subderiv_height_lt h1 h2

/-! ## Main Deduction Theorem -/

/--
The Deduction Theorem: If `A :: Γ ⊢ B` then `Γ ⊢ A → B`.

This fundamental metatheorem allows converting derivations with assumptions
into implicational theorems.

**Proof Strategy**: Well-founded recursion on derivation height.
- Axiom case: Use S axiom to weaken
- Assumption case: Identity if same, S axiom if different
- Modus ponens case: Use K axiom distribution with recursive calls
- Weakening case: Handle three subcases:
  1. `Γ' = A :: Γ`: Apply recursion directly
  2. `A ∉ Γ'`: Use S axiom (A not needed)
  3. `A ∈ Γ'` but `Γ' ≠ A :: Γ`: Use recursion on permuted context (KEY CASE)
- Modal/temporal necessitation: Cannot occur (require empty context)
- Time reflection: Cannot occur (requires empty context)

**Well-Founded Recursion**: The recursion terminates because:
- In modus ponens: both subderivations have strictly smaller height
- In weakening: the subderivation has strictly smaller height
- All recursive calls are on derivations with smaller height

**Complexity**: Core metatheorem for Hilbert systems. Uses well-founded recursion
to handle the complex weakening case where A appears in the middle of the context.
-/
def deductionTheorem {fc : FrameClass} (Γ : Context) (A B : Formula)
    (h : (A :: Γ) ⊢[fc] B) :
    Γ ⊢[fc] A.imp B := by
  haveI : Decidable (A ∈ Γ) := inferInstance
  -- Pattern match on the derivation structure
  match h with
  | DerivationTree.axiom _ φ h_ax h_fc =>
      -- Case: φ is an axiom
      -- By deductionAxiom, Γ ⊢ A → φ
      exact deductionAxiom Γ A φ h_ax h_fc
  | DerivationTree.assumption _ φ h_mem =>
      -- Case: φ is in the context A :: Γ
      -- Need to check if φ = A (identity case) or φ ∈ Γ (other assumption)
      by_cases h_eq : φ = A
      · -- φ = A, so we need Γ ⊢ A → A (identity)
        subst h_eq
        exact deductionAssumptionSame Γ φ
      · -- φ ≠ A, so φ must be in Γ
        have h_tail : φ ∈ Γ := by
          cases h_mem with
          | head => exact absurd rfl h_eq
          | tail _ h => exact h
        exact deductionAssumptionOther Γ A φ h_tail
  | DerivationTree.modus_ponens _ φ ψ h1 h2 =>
      -- Case: ψ derived by modus ponens from φ → ψ and φ
      -- Recursive calls on subderivations (both have smaller height)
      have ih1 := deductionTheorem Γ A (φ.imp ψ) h1
      have ih2 := deductionTheorem Γ A φ h2
      -- Use deductionMp to combine
      exact deductionMp Γ A φ ψ ih1 ih2
  | DerivationTree.weakening Γ' _ φ h1 h2 =>
      -- Weakening case: (A :: Γ) ⊢ φ came from Γ' ⊢ φ with Γ' ⊆ A :: Γ
      -- h1 : Γ' ⊢ φ (subderivation with smaller height)
      -- h2 : Γ' ⊆ A :: Γ
      -- Goal: Γ ⊢ A.imp φ

      -- Classical case analysis: check if Γ' = A :: Γ
      by_cases h_eq : Γ' = A :: Γ
      · -- Case: Γ' = A :: Γ, recurse directly
        exact deductionTheorem Γ A φ (h_eq ▸ h1)
      · -- Case: Γ' ≠ A :: Γ, so Γ' is a proper subset of A :: Γ
        -- Nested case analysis: check if A ∈ Γ'
        haveI : Decidable (A ∈ Γ') := inferInstance
        by_cases hA : A ∈ Γ'
        · -- Case: A ∈ Γ' but Γ' ≠ A :: Γ
          -- This is the KEY CASE that requires well-founded recursion
          --
          -- Strategy:
          -- 1. Weaken h1 from Γ' to A :: removeAll Γ' A
          -- 2. Apply deduction theorem recursively on the weakened derivation
          -- 3. Weaken the result to Γ
          --
          -- Key insight: We weaken h1 (which has height < h.height) to get
          -- a derivation with height h1.height + 1 = h.height. But we then
          -- recurse on this NEW derivation, which still has height = h.height.
          -- This doesn't work!
          --
          -- Better strategy:
          -- 1. Use the fact that Γ' has the same elements as A :: removeAll Γ' A
          -- 2. Weaken h1 : Γ' ⊢ φ to (A :: removeAll Γ' A) ⊢ φ
          -- 3. Apply deduction theorem to get (removeAll Γ' A) ⊢ A → φ
          -- 4. Weaken to Γ
          --
          -- The problem is step 2 creates a derivation with height h1.height + 1,
          -- and step 3 recurses on it. Since h.height = h1.height + 1, we're
          -- recursing on a derivation with the SAME height as h!
          --
          -- SOLUTION: Don't use exchange! Instead, prove a helper lemma that
          -- directly shows: if Γ' ⊢ φ and A ∈ Γ', then (removeAll Γ' A) ⊢ A → φ
          -- This helper will recurse on h1, which has strictly smaller height.
          have ih := deductionWithMem Γ' A φ h1 hA
          -- Weaken to Γ
          have h_sub : removeAll Γ' A ⊆ Γ :=
            removeAll_subset hA h2
          exact DerivationTree.weakening (removeAll Γ' A) Γ (A.imp φ) ih h_sub
        · -- Case: A ∉ Γ', so φ is derivable from Γ' without using A
          -- h2 : Γ' ⊆ A :: Γ and A ∉ Γ' implies Γ' ⊆ Γ
          have h_sub : Γ' ⊆ Γ := by
            intro x hx
            have := h2 hx
            simp only [List.mem_cons] at this
            cases this with
            | inl h_eq =>
              -- x = A, but A ∉ Γ', contradiction
              subst h_eq
              exact absurd hx hA
            | inr h_mem => exact h_mem
          -- Now Γ' ⊢[fc] φ and Γ' ⊆ Γ, so Γ ⊢[fc] φ
          have h_weak := DerivationTree.weakening Γ' Γ φ h1 h_sub
          -- Use S axiom to get Γ ⊢[fc] A → φ
          have s_ax : ⊢[fc] φ.imp (A.imp φ) :=
            DerivationTree.axiom [] _ (Axiom.prop_s φ A) trivial
          have s_weak :=
            DerivationTree.weakening [] Γ _ s_ax (List.nil_subset Γ)
          exact DerivationTree.modus_ponens Γ φ (A.imp φ) s_weak h_weak
termination_by h.height
decreasing_by
  -- Prove that all recursive calls are on derivations with smaller height
  -- Modus ponens cases: both subderivations have strictly smaller height
  · exact DerivationTree.mp_height_gt_left _ _
  · exact DerivationTree.mp_height_gt_right _ _
  -- Weakening case (Γ' = A :: Γ): subderivation has strictly smaller height
  · -- The cast h_eq ▸ h1 has the same height as h1
    -- The original h was (DerivationTree.weakening Γ' (A :: Γ) φ h1 h2)
    -- which has height 1 + h1.height
    -- So we need to prove (h_eq ▸ h1).height < 1 + h1.height
    -- This is h1.height < 1 + h1.height, which is trivially true
    have : (h_eq ▸ h1).height = h1.height := by
      subst h_eq
      rfl
    simp [this, DerivationTree.height]

/-! ## Converse and Prop-Level Corollaries -/

/--
Converse of the deduction theorem: if `Γ ⊢ A → B` then `(A :: Γ) ⊢ B`.

Unlike `deductionTheorem`, this direction needs no recursion at all: it is a
direct composition of weakening (to bring `h` into the extended context), the
assumption rule (to obtain `A` at the head), and modus ponens.
-/
def deductionConverse {fc : FrameClass} (Γ : Context) (A B : Formula)
    (h : Γ ⊢[fc] A.imp B) : (A :: Γ) ⊢[fc] B :=
  DerivationTree.modus_ponens (A :: Γ) A B
    (DerivationTree.weakening Γ (A :: Γ) (A.imp B) h
      (List.subset_cons_of_subset A (List.Subset.refl Γ)))
    (DerivationTree.assumption (A :: Γ) A (List.Mem.head _))

/--
Prop-level deduction theorem: if `Derivable fc (A :: Γ) B` then
`Derivable fc Γ (A.imp B)`.

This is the Prop-level entry point to the deduction theorem. Use it when only
derivability matters and the witnessing tree does not: `Derivable` is a `Prop`
(a `Nonempty` wrapper around `DerivationTree`), so it discards the tree
`deductionTheorem` builds.

Lives in this file (not `ProofSystem/Derivable.lean`) because the proof
depends on `deductionTheorem`, and `ProofSystem` must not import `Metalogic`.
-/
theorem _root_.FormalSystem.ProofSystem.Derivable.deduction {fc : FrameClass}
    {Γ : Context} {A B : Formula} (h : Derivable fc (A :: Γ) B) :
    Derivable fc Γ (A.imp B) :=
  h.elim fun d => ⟨deductionTheorem Γ A B d⟩

/-! ## Closure Combinators

A uniform contextual rule — one that holds at every context — closes into a theorem schema by
iterated application of the deduction theorem to the rule applied to assumptions. These are
family-neutral: the schema they produce names only the implications the closure introduces, so
they belong beside `deductionTheorem` rather than in any operator-family module.
-/

/-- Close a uniform binary contextual rule into a theorem schema. -/
def closed2 {fc : FrameClass} {A B C : Formula}
    (f : ∀ {Δ : Context}, DerivationTree fc Δ A → DerivationTree fc Δ B →
      DerivationTree fc Δ C) : ⊢[fc] A.imp (B.imp C) :=
  deductionTheorem [] A _ (deductionTheorem [A] B C
    (f (.assumption _ A (by simp)) (.assumption _ B (by simp))))

/-- Close a uniform ternary contextual rule into a theorem schema. -/
def closed3 {fc : FrameClass} {A B C D : Formula}
    (f : ∀ {Δ : Context}, DerivationTree fc Δ A → DerivationTree fc Δ B →
      DerivationTree fc Δ C → DerivationTree fc Δ D) :
    ⊢[fc] A.imp (B.imp (C.imp D)) :=
  deductionTheorem [] A _ (deductionTheorem [A] B _ (deductionTheorem [B, A] C D
    (f (.assumption _ A (by simp)) (.assumption _ B (by simp)) (.assumption _ C (by simp)))))

end FormalSystem.Metalogic.Core
