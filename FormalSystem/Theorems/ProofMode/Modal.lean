/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Boolean
import FormalSystem.Theorems.ModalS5
import FormalSystem.Theorems.ProofMode.Congruence.Modal

/-!
# The Modal interface class and the Modal-family rules

One class per operator family. `Modal` extends `Boolean` and carries each necessity operator a
language has as a `Necessity` value: `□` always, and a second operator with its bridge from `□`
in the optional `Stability` bundle. `⊡` and `⟐` are Modal-family operators, not a family of
their own.

The S5 rules are stated ONCE over a necessity operator given as a parameter, so TM reaches them
at `□` and TM⁺ reaches the same declarations at `□` and at `⊡` — three operators served by one
proof each. Possibility introduction is derived from T; possibility consequence needs the
implication under the operator, because a current-point implication gives no guarantee at the
alternative the dual selects.

4 and 5 appear in two shapes and both are here: as closed schemas (the `four` and `five` fields,
which the congruence kernel's `NecessityS5` projects out) and as scope-carrying RULES at the
level of judgments (`necKeep`, `dualKeep`), which let a fact enter a scope intact rather than
stripped.

Nothing schematic in rigidity (`p → ⊡p`) appears here: it is not schematic, and stays out of the
shared statement. Each language's own per-language rule names are one-line instantiations in its
instance module.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The interface -/

/-- The dual of a necessity operator: `¬ op ¬ ·`. This is exactly how `◇` relates to `□` and `⟐`
to `⊡` in the signature, so no language supplies its duals separately. -/
abbrev dualOf {L : Type} [HasBot L] [HasImp L] (op : L → L) (A : L) : L :=
  Sig.neg (op (Sig.neg A))

/-- One necessity operator and everything the Modal family's rules need from it: closed K
distribution, closed necessitation, T, 4 and 5.

This is the record's settled answer to how the shared necessity statement is carried: a
STRUCTURE TAKING THE OPERATOR AS A FIELD, not a class keyed on the formula type, because a class
keyed on the formula type alone could not hold TM⁺'s two instances. The congruence kernel's
`NecessityRules` and `NecessityS5` are PROJECTIONS of this (`toRules`, `toS5`), not separate
data: a language supplies each operator exactly once. -/
structure Necessity (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- The necessity operator. -/
  operator : L → L
  /-- Closed K distribution. -/
  dist : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (operator (HasImp.imp A B)) (HasImp.imp (operator A) (operator B)))
  /-- Closed necessitation. -/
  nec : ∀ {fc : FrameClass} (A : L), D fc [] A → D fc [] (operator A)
  /-- T: what is necessary holds. -/
  t : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp (operator A) A)
  /-- 4: necessity iterates. -/
  four : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (operator A) (operator (operator A)))
  /-- 5: possibility is necessary. -/
  five : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (dualOf operator A) (operator (dualOf operator A)))

/-- A second necessity operator together with the rule from the first to it. The bridge is why
this is a bundle rather than a bare second `Necessity`: a language with only one necessity
operator has no such rule to offer, so the rule is a member only a language with both
provides. -/
structure Stability (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (boxOp : L → L) where
  /-- The stability operator's own necessity data. -/
  necessity : Necessity L D
  /-- `⊢ □A → ⊡A`, the inclusion a language with both operators provides. -/
  fromBox : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (boxOp A) (necessity.operator A))

/-- The Modal-family interface: a `Boolean` language with a necessity operator, and optionally a
second one. TM instantiates `stability := none`; TM⁺ supplies it. -/
class Modal (L : Type) [HasBot L] [HasImp L] (D : FrameClass → List L → L → Type)
    extends Boolean L D where
  /-- The necessity operator every modal language has. -/
  box : Necessity L D
  /-- The stability operator and its bridge from `□`, in a language that has both. -/
  stability : Option (Stability L D box.operator)

section Projections

variable {L : Type} [HasBot L] [HasImp L] {D : FrameClass → List L → L → Type}
  [Boolean L D] [BooleanTransform L D]

/-- The congruence kernel's K core, projected out of the operator's own data. Monotonicity is
derived from distribution and necessitation rather than supplied again. -/
def Necessity.toRules (n : Necessity L D) (fc : FrameClass) :
    Congruence.NecessityRules (Boolean.kit D fc) where
  operator := n.operator
  distribution A B := n.dist A B
  mono h := Boolean.modusPonens (n.dist _ _) (n.nec _ h)

/-- The congruence kernel's further S5 members, projected out of the operator's own data. -/
def Necessity.toS5 (n : Necessity L D) (fc : FrameClass) :
    Congruence.NecessityS5 (Boolean.kit D fc) where
  operator := n.operator
  dual := dualOf n.operator
  four A := n.four A
  five A := n.five A

/-- The rewriter's congruence step for this operator, read off the class instead of selected from
a per-language name pair. -/
def Necessity.toStep (n : Necessity L D) (fc : FrameClass) :
    Congruence.Step (Boolean.kit D fc) :=
  Congruence.Step.necessity (n.toRules fc)

end Projections

namespace Modal

/-! ## Generic Modal rules

Each rule is proved once, over a necessity operator given as a parameter. TM reaches them at
`□`; TM⁺ reaches the same declarations at `□` and at `⊡`, so three operators are served by one
proof each rather than by six.
-/

variable {L : Type} [HasBot L] [HasImp L] {D : FrameClass → List L → L → Type}
  [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}

/-- T as a rule: from a necessary assertion, the assertion. -/
def necElim (n : Necessity L D) {Γ : List L} {A : L}
    (h : D fc Γ (n.operator A)) : D fc Γ A :=
  Boolean.modusPonens (Boolean.closedIn Γ (n.t A)) h

/-- 4 as a scope-carrying rule: an `operator` fact enters an `operator` scope intact. At the
level of judgments, not an implication. -/
def necKeep (n : Necessity L D) {Γ : List L} {A : L}
    (h : D fc Γ (n.operator A)) : D fc Γ (n.operator (n.operator A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (n.four A)) h

/-- 5 as a scope-carrying rule: a dual fact enters an `operator` scope intact. -/
def dualKeep (n : Necessity L D) {Γ : List L} {A : L}
    (h : D fc Γ (dualOf n.operator A)) :
    D fc Γ (n.operator (dualOf n.operator A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (n.five A)) h

/-- Dual introduction from a current assertion, derived from T. -/
def dualIntro (n : Necessity L D) {Γ : List L} {A : L}
    (hA : D fc Γ A) : D fc Γ (dualOf n.operator A) :=
  BooleanTransform.deduction Γ (n.operator (Sig.neg A)) HasBot.bot
    (Boolean.modusPonens
      (Boolean.modusPonens
        (Boolean.closedIn (n.operator (Sig.neg A) :: Γ) (n.t (Sig.neg A)))
        (Boolean.assumption (n.operator (Sig.neg A) :: Γ) (n.operator (Sig.neg A)) (by simp)))
      (Boolean.weakening hA (List.subset_cons_self _ _)))

/-- Map a dual assertion through an implication held under the operator. A current-point
implication does not suffice: the guarantee is needed at the alternative the dual selects. -/
def dualConsequence (n : Necessity L D) {Γ : List L} {A B : L}
    (hMap : D fc Γ (n.operator (HasImp.imp A B)))
    (hA : D fc Γ (dualOf n.operator A)) : D fc Γ (dualOf n.operator B) :=
  BooleanTransform.deduction Γ (n.operator (Sig.neg B)) HasBot.bot
    (let Δ := n.operator (Sig.neg B) :: Γ
     let hContra : D fc [] (HasImp.imp (n.operator (HasImp.imp A B))
         (n.operator (HasImp.imp (Sig.neg B) (Sig.neg A)))) :=
       Boolean.modusPonens (n.dist _ _) (n.nec _ (Boolean.contraposeImp (D := D) A B))
     let hMapC : D fc Δ (n.operator (HasImp.imp (Sig.neg B) (Sig.neg A))) :=
       Boolean.modusPonens (Boolean.closedIn Δ hContra)
         (Boolean.weakening hMap (List.subset_cons_self _ _))
     Boolean.modusPonens
       (Boolean.weakening hA (List.subset_cons_self _ _))
       (Boolean.modusPonens
         (Boolean.modusPonens
           (Boolean.closedIn Δ (n.dist (Sig.neg B) (Sig.neg A))) hMapC)
         (Boolean.assumption Δ (n.operator (Sig.neg B)) List.mem_cons_self)))

/-- Scope introduction: lift the whole object context under the operator. -/
def scopeIntro (n : Necessity L D) (Γ : List L) (φ : L) (d : D fc Γ φ) :
    D fc (Γ.map n.operator) (n.operator φ) :=
  Boolean.ctxLift n.operator (fun A h => n.nec A h) (fun A B => n.dist A B) Γ φ d

/-- The bridge rule a language with two necessity operators provides: a `□` fact is settled.
Stated over the bundle, so a language without the second operator has no instance of it. -/
def stabFromBox {boxOp : L → L} (s : Stability L D boxOp) {Γ : List L} {A : L}
    (h : D fc Γ (boxOp A)) : D fc Γ (s.necessity.operator A) :=
  Boolean.modusPonens (Boolean.closedIn Γ (s.fromBox A)) h

end Modal

end FormalSystem.Theorems.ProofMode
