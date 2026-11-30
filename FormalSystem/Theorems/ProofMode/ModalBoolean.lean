/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Modal

/-!
# The ModalBoolean interaction class and its closed equivalences

One class per interaction, extending exactly the families it joins. `ModalBoolean` extends
`Modal` — and so, through it, `Boolean` — and adds no field of its own: this interaction has no
primitive content beyond the two families, and every rule below is DERIVED from the necessity
operator's own data. The class exists because the architecture record makes the interaction
classes the fragment interfaces a language is an instance of, and because a later language
joining these two families should become an instance of this class rather than acquire an
exception somewhere.

Every rule is stated over a NECESSITY OPERATOR GIVEN AS A PARAMETER, exactly as the Modal
family's are, so one proof each serves TM's `□`, TM⁺'s `□` and TM⁺'s `⊡`. That is the whole
reason the stability operator is a Modal-family operator rather than a family of its own: the
closed equivalences a rewrite seed needs at `⊡` are the ones already proved at `□`.

The conjunction equivalence takes `[ConjElim L D]` SEPARATELY rather than through the class, for
the measured reason recorded on `ConjElim` itself: a class field's axiom profile joins the
profile of every rule that resolves its instance, and the two closed conjunction-elimination
schemata are the only Boolean-family suppliers in this project that reach `Classical.choice`.

The registered rewrite seeds are each language's one-line concrete wrapper over the equivalences
here, supplied in that language's own instance module: the rewrite registry's validator reads a
seed's conclusion for a native derivation head and refuses a declaration whose carrier is a type
variable, so a concrete wrapper is forced. The equivalence itself is still proved exactly once.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-- The ModalBoolean interaction: a `Modal` language, read as the fragment interface for the
rules whose conclusions name both a modal operator and a Boolean connective.

No field. Every member of this interaction is derived below from the necessity operator's own
`Necessity` data together with `Boolean`'s closed propositional schemata. -/
class ModalBoolean (L : Type) [HasBot L] [HasImp L] (D : FrameClass → List L → L → Type)
    extends Modal L D

namespace ModalBoolean

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}

/-! ### K and duality as formulas

Both conclusions name an implication, which is what files them in this interaction rather than
in the Modal family. Neither needs a proof: K as a formula IS the operator's distribution field,
and the dual's definition is the signature's.
-/

/-- K as a formula: `⊢ op(A → B) → (op A → op B)`. The operator's own distribution field, named
here because its conclusion is an implication and so belongs to this interaction. -/
def necKFormula (n : Necessity L D) (A B : L) :
    D fc [] (HasImp.imp (n.operator (HasImp.imp A B))
      (HasImp.imp (n.operator A) (n.operator B))) :=
  n.dist A B

/-- Duality, as the closed equivalence the views tier folds and unfolds: the dual of an operator
IS `¬ op ¬ ·`, so both directions are reflexivity. Stated rather than left implicit, because a
language whose dual is a primitive would have to prove it. -/
def dualDefEquiv (n : Necessity L D) (A : L) :
    D fc [] (Sig.iff (dualOf n.operator A) (Sig.neg (n.operator (Sig.neg A)))) :=
  Boolean.conjIntro (Boolean.impRefl (D := D) _) (Boolean.impRefl (D := D) _)

/-- Dual introduction as a formula, `⊢ A → dual A`. The formula form of `Modal.dualIntro`. -/
def dualIntroFormula (n : Necessity L D) (A : L) :
    D fc [] (HasImp.imp A (dualOf n.operator A)) :=
  BooleanTransform.deduction [] A (dualOf n.operator A)
    (Modal.dualIntro n (Boolean.assumption [A] A List.mem_cons_self))

/-! ### Distribution over conjunction and disjunction -/

/-- The operator distributes over conjunction: `⊢ op(A ∧ B) ↔ (op A ∧ op B)`.

Forward by distributing the two closed conjunction eliminations under the operator; backward by
necessitating `pairing` and distributing twice, then uncurrying against the conjoined
antecedent. -/
def necConjEquiv [ConjElim L D] (n : Necessity L D) (A B : L) :
    D fc [] (Sig.iff (n.operator (Sig.and A B))
      (Sig.and (n.operator A) (n.operator B))) :=
  let op := n.operator
  let fwd : D fc [] (HasImp.imp (op (Sig.and A B)) (Sig.and (op A) (op B))) :=
    let Γ : List L := [op (Sig.and A B)]
    BooleanTransform.deduction [] (op (Sig.and A B)) (Sig.and (op A) (op B))
      (Boolean.conjIntro
        (Boolean.modusPonens
          (Boolean.closedIn Γ
            (Boolean.modusPonens (n.dist (Sig.and A B) A)
              (n.nec _ (ConjElim.lceImp (D := D) A B))))
          (Boolean.assumption Γ (op (Sig.and A B)) List.mem_cons_self))
        (Boolean.modusPonens
          (Boolean.closedIn Γ
            (Boolean.modusPonens (n.dist (Sig.and A B) B)
              (n.nec _ (ConjElim.rceImp (D := D) A B))))
          (Boolean.assumption Γ (op (Sig.and A B)) List.mem_cons_self)))
  let curried : D fc [] (HasImp.imp (op A) (HasImp.imp (op B) (op (Sig.and A B)))) :=
    Boolean.impTrans
      (Boolean.modusPonens (n.dist A (HasImp.imp B (Sig.and A B)))
        (n.nec _ (Boolean.pairing (D := D) A B)))
      (n.dist B (Sig.and A B))
  let bwd : D fc [] (HasImp.imp (Sig.and (op A) (op B)) (op (Sig.and A B))) :=
    let Γ : List L := [Sig.and (op A) (op B)]
    BooleanTransform.deduction [] (Sig.and (op A) (op B)) (op (Sig.and A B))
      (Boolean.modusPonens
        (Boolean.modusPonens (Boolean.closedIn Γ curried)
          (Boolean.conjElimL
            (Boolean.assumption Γ (Sig.and (op A) (op B)) List.mem_cons_self)))
        (Boolean.conjElimR
          (Boolean.assumption Γ (Sig.and (op A) (op B)) List.mem_cons_self)))
  Boolean.conjIntro fwd bwd

/-- The dual distributes over disjunction: `⊢ dual(A ∨ B) ↔ (dual A ∨ dual B)`.

Forward: the consequent is `¬dual A → dual B`, and `¬dual A` IS `¬¬op¬A`, so closed double
negation yields `op ¬A`; necessitating `⊢ ¬A → ((A ∨ B) → B)` — which is modus ponens as a
formula, since `A ∨ B` is `¬A → B` — then turns the source dual into `dual B` by
`Modal.dualConsequence`. Backward: a disjunction join, each branch mapping its own dual through
the necessitated disjunction introduction. -/
def dualDisjEquiv (n : Necessity L D) (A B : L) :
    D fc [] (Sig.iff (dualOf n.operator (Sig.or A B))
      (Sig.or (dualOf n.operator A) (dualOf n.operator B))) :=
  let op := n.operator
  let fwd : D fc [] (HasImp.imp (dualOf op (Sig.or A B))
      (Sig.or (dualOf op A) (dualOf op B))) :=
    let Γ : List L := [dualOf op (Sig.or A B)]
    let Δ : List L := Sig.neg (dualOf op A) :: Γ
    BooleanTransform.deduction [] (dualOf op (Sig.or A B)) (Sig.or (dualOf op A) (dualOf op B))
      (BooleanTransform.deduction Γ (Sig.neg (dualOf op A)) (dualOf op B)
        (Modal.dualConsequence n
          (Boolean.modusPonens
            (Boolean.closedIn Δ
              (Boolean.modusPonens (n.dist (Sig.neg A) (HasImp.imp (Sig.or A B) B))
                (n.nec _ (Boolean.mpFormula D (Sig.neg A) B))))
            (Boolean.modusPonens
              (Boolean.closedIn Δ (Boolean.doubleNegation (D := D) (op (Sig.neg A))))
              (Boolean.assumption Δ (Sig.neg (dualOf op A)) List.mem_cons_self)))
          (Boolean.weakening
            (Boolean.assumption Γ (dualOf op (Sig.or A B)) List.mem_cons_self)
            (List.subset_cons_self (Sig.neg (dualOf op A)) Γ))))
  let bwd : D fc [] (HasImp.imp (Sig.or (dualOf op A) (dualOf op B))
      (dualOf op (Sig.or A B))) :=
    let Γ : List L := [Sig.or (dualOf op A) (dualOf op B)]
    BooleanTransform.deduction [] (Sig.or (dualOf op A) (dualOf op B)) (dualOf op (Sig.or A B))
      (Boolean.disjCases
        (Boolean.assumption Γ (Sig.or (dualOf op A) (dualOf op B)) List.mem_cons_self)
        (Modal.dualConsequence n
          (Boolean.closedIn (dualOf op A :: Γ) (n.nec _ (Boolean.orIntroLeft D A B)))
          (Boolean.assumption (dualOf op A :: Γ) (dualOf op A) List.mem_cons_self))
        (Modal.dualConsequence n
          (Boolean.closedIn (dualOf op B :: Γ) (n.nec _ (Boolean.orIntroRight D A B)))
          (Boolean.assumption (dualOf op B :: Γ) (dualOf op B) List.mem_cons_self)))
  Boolean.conjIntro fwd bwd

/-! ### The state-local collapse -/

/-- The state-local collapse: `⊢ dual(op A) ↔ op A`, the S5 equivalence a rewrite seed uses to
delete a dual in front of a necessity.

The forward direction is 5 reached through a double-negation congruence. `five` is stated at the
dual, `dual ¬A = ¬op¬¬A`, where the collapse needs `¬op A`; necessitating double negation in
both directions gives `⊢ op¬¬A ↔ op A`, whose two contrapositions bridge the gap, and
contraposing the resulting `⊢ ¬op A → op(¬op A)` once more gives the collapse. Backward is
`dualIntroFormula` at `op A`. -/
def dualNecCollapse (n : Necessity L D) (A : L) :
    D fc [] (Sig.iff (dualOf n.operator (n.operator A)) (n.operator A)) :=
  let op := n.operator
  let e1 : D fc [] (HasImp.imp (op (Sig.neg (Sig.neg A))) (op A)) :=
    Boolean.modusPonens (n.dist (Sig.neg (Sig.neg A)) A)
      (n.nec _ (Boolean.doubleNegation (D := D) A))
  let e2 : D fc [] (HasImp.imp (op A) (op (Sig.neg (Sig.neg A)))) :=
    Boolean.modusPonens (n.dist A (Sig.neg (Sig.neg A)))
      (n.nec _ (Boolean.notNotIntro (D := D) A))
  let c1 : D fc [] (HasImp.imp (Sig.neg (op A)) (Sig.neg (op (Sig.neg (Sig.neg A))))) :=
    Boolean.modusPonens (Boolean.contraposeImp (D := D) (op (Sig.neg (Sig.neg A))) (op A)) e1
  let c2 : D fc [] (HasImp.imp (Sig.neg (op (Sig.neg (Sig.neg A)))) (Sig.neg (op A))) :=
    Boolean.modusPonens (Boolean.contraposeImp (D := D) (op A) (op (Sig.neg (Sig.neg A)))) e2
  let c3 : D fc [] (HasImp.imp (op (Sig.neg (op (Sig.neg (Sig.neg A)))))
      (op (Sig.neg (op A)))) :=
    Boolean.modusPonens
      (n.dist (Sig.neg (op (Sig.neg (Sig.neg A)))) (Sig.neg (op A))) (n.nec _ c2)
  let step : D fc [] (HasImp.imp (Sig.neg (op A)) (op (Sig.neg (op A)))) :=
    Boolean.impTrans (Boolean.impTrans c1 (n.five (Sig.neg A))) c3
  let fwd : D fc [] (HasImp.imp (dualOf op (op A)) (op A)) :=
    Boolean.impTrans
      (Boolean.modusPonens
        (Boolean.contraposeImp (D := D) (Sig.neg (op A)) (op (Sig.neg (op A)))) step)
      (Boolean.doubleNegation (D := D) (op A))
  Boolean.conjIntro fwd (dualIntroFormula n (op A))

end Rules

end ModalBoolean

end FormalSystem.Theorems.ProofMode
