/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Congruence.Boolean

/-! # Necessity congruence for TM □ and TM⁺ □ and ⊡ -/

namespace FormalSystem.Theorems.ProofMode.Congruence

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage

/-- Closed distribution and monotonicity for a specified necessity operator. -/
structure NecessityRules {L : Type} [HasImp L] {P : L → Type} (kit : Kit L P) where
  /-- The necessity operator whose body can be rewritten. -/
  operator : L → L
  /-- Closed distribution through implication. -/
  distribution : ∀ A B, P (HasImp.imp (operator (HasImp.imp A B))
    (HasImp.imp (operator A) (operator B)))
  /-- Closed implication lifts under the operator. -/
  mono : ∀ {A B}, P (HasImp.imp A B) → P (HasImp.imp (operator A) (operator B))

/-- Apply one congruence constructor to the rules for any of the supported necessity operators. -/
def Step.necessity {L : Type} [HasImp L] {P : L → Type} {kit : Kit L P}
    (rules : NecessityRules kit) : Step kit where
  wrap := rules.operator
  demand := rules.operator
  flips := false
  transfer := rules.distribution
  demandMono := rules.mono

variable {fc : FrameClass}

/-- Modal body `x ↦ □x` in TM, by modal K and necessitation. -/
def tmBox : Step (tmKit fc) :=
  Step.necessity {
    operator := Formula.box
    distribution := fun A B => .axiom [] _ (.modal_k_dist A B) (FrameClass.base_le fc)
    mono := fun {A B} h =>
      Combinators.mp (.necessitation _ h)
        (.axiom [] _ (.modal_k_dist A B) (FrameClass.base_le fc)) }

/-- Modal body `x ↦ □x` in TM⁺, by native distribution and necessitation. -/
def plusBox : Step (plusKit fc) :=
  Step.necessity {
    operator := PlusFormula.box
    distribution := fun A B => .axiom [] _ (.modal_k_dist A B) (FrameClass.base_le fc)
    mono := fun {A B} h =>
      PlusLanguage.ProofMode.ctxMp
        (.axiom [] _ (.modal_k_dist A B) (FrameClass.base_le fc)) (.necessitation _ h) }

/-- Stability body `x ↦ ⊡x`, by native stability distribution and necessitation. -/
def plusStability : Step (plusKit fc) :=
  Step.necessity {
    operator := PlusFormula.stab
    distribution := fun A B => .axiom [] _ (.stab_k A B) (FrameClass.base_le fc)
    mono := fun {A B} h =>
      PlusLanguage.ProofMode.ctxMp
        (.axiom [] _ (.stab_k A B) (FrameClass.base_le fc)) (stabNecessitation h) }

/-! ## Modal 5 as a closed TM schema

The TM axiom `modal_5_collapse` is `◇□A → □A`, not 5. Contraposing it at `¬A` and cancelling the
double negation gives 5 in the shape a carrying rule needs.
-/

/-- Modal 5 as a closed TM schema, derived from `modal_5_collapse` at `¬A` and citing nothing
under `FormalSystem/Theorems/Perpetuity/`. -/
def diamond5 (A : Formula) : ⊢[fc] A.diamond.imp A.diamond.box :=
  Combinators.impTrans
    (Propositional.contraposition
      (.axiom [] _ (Axiom.modal_5_collapse A.neg) (FrameClass.base_le fc)))
    (Propositional.doubleNegation A.diamond.box)

/-! ## The further S5 members: 4 and 5

`NecessityRules` above is the K core. 4 and 5 are stated once here over a necessity operator given
as a parameter, and instantiated at TM `□`, TM⁺ `□` and TM⁺ `⊡` below.
-/

/-- The further members an S5 operator supplies beyond the K core in `NecessityRules`: 4 and 5,
each as a closed schema at the operator and at its dual. An operator without them instantiates
the K core alone — this is a sibling structure, not an extension, so a K-core instance is never
asked for 4 or 5. -/
structure NecessityS5 {L : Type} [HasImp L] {P : L → Type} (kit : Kit L P) where
  /-- The necessity operator. -/
  operator : L → L
  /-- The dual possibility operator. -/
  dual : L → L
  /-- 4: necessity iterates. -/
  four : ∀ A, P (HasImp.imp (operator A) (operator (operator A)))
  /-- 5: possibility is necessary. -/
  five : ∀ A, P (HasImp.imp (dual A) (operator (dual A)))

/-- TM `□`/`◇` 4 and 5, from the derived modal 4 and the local 5 schema. -/
def tmBoxS5 : NecessityS5 (tmKit fc) where
  operator := Formula.box
  dual := Formula.diamond
  four := fun A => DerivedAxioms.modal4 A
  five := diamond5

/-- TM⁺ `□`/`◇` 4 and 5, from the primitive `modal_4` and the TM schema transferred by
substitution. -/
def plusBoxS5 : NecessityS5 (plusKit fc) where
  operator := PlusFormula.box
  dual := PlusFormula.diamond
  four := fun A => .axiom [] _ (.modal_4 A) (FrameClass.base_le fc)
  five := fun A => .ofTMSubst (fun _ => A) (diamond5 (Formula.atom (Atom.mkFresh "" 0)))

/-! ### Stability: `⊡` and `⟐`

The stability operator supplies 4 and 5 as primitives. `stab_5` is `⟐φ → ⊡⟐φ`, the carrying rule
for `⟐` verbatim.
-/

/-- TM⁺ `⊡`/`⟐` 4 and 5, from the primitive `stab_4` and `stab_5`. -/
def plusStabS5 : NecessityS5 (plusKit fc) where
  operator := PlusFormula.stab
  dual := PlusFormula.dstab
  four := fun A => .axiom [] _ (.stab_4 A) (FrameClass.base_le fc)
  five := fun A => .axiom [] _ (.stab_5 A) (FrameClass.base_le fc)

end FormalSystem.Theorems.ProofMode.Congruence
