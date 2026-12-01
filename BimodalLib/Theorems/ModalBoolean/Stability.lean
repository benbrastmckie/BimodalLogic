/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.Plus
import FormalSystem.PlusLanguage.PlusStateLocal
import BimodalLib.Countermodels.ModalBoolean.Base
import BimodalLib.Countermodels.ModalTemporalBoolean.Base
import BimodalLib.Registry

/-!
# Registered theorems: the stability operator in `ModalBoolean` at `Base`

The laws of `⊡` and of `⟐` whose statement has a modal operator and no temporal one. `⊡`
belongs to the Modal family, so a statement mentioning `⊡` and no temporal operator is filed
in `ModalBoolean` exactly as one mentioning `□` alone would be; `Profile` records the two
operators separately, so a row still carries which of them occur.

## What is declared here and what is only cited

The S5 family of `⊡` is already proved once, generically over the operator:
`FormalSystem.Theorems.ProofMode.Necessity` takes the operator as a FIELD rather than keying a
class on the formula type, which is what lets TM⁺ hold an instance for `□` and a second one for
`⊡`. The laws below therefore CITE `plusStabilityBundle.necessity` rather than re-deriving
anything, and the `⟐` laws cite the generic `dualOf` lemmas at the same bundle. A wrapper
constant exists for each because a structure field is not a constant, and `register_plus_theorem`
builds a row from a constant's type.

What is genuinely derived here is the collapse and its four helpers. `φ ↔ ⊡φ` for state-local
`φ` holds as a validity by a semantic argument (`plusStateLocal_stab_iff`); the derivation runs
instead from the axiom `p → ⊡p` at atoms and the S5 laws of `⊡`, by recursion on the formula,
with the `untl` and `snce` cases closed by `False.elim` because they are outside the
state-locality fragment.

## Substitution classes

TM⁺ is not closed under uniform substitution, because AS (`p → ⊡p`) holds at an atom and is
refuted at a formula that looks along the history. Every row below therefore carries a
substitution class, and the class is INFERRED by `register_plus_theorem` from the registered
declaration's own `Prop` premises rather than asserted: `atomStabOf` takes
`BimodalLib.IsPlusAtom φ` and is filed at `atoms [0]`, `stabRigid` and `stabCollapse` take
`φ.StateLocal` and are filed at `stateLocal [0]`, and a declaration with no `Prop` premise is
filed at `schematic`. Filing a restricted law as `schematic` is a type error, not a
mislabelling: the row's `proof` field would have no `Holds` premise to consume.

## Tags

theorem · modal · stability · base · collapse · s5
-/

namespace BimodalLib.Theorems.ModalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage
open FormalSystem.Theorems.ProofMode
open FormalSystem.PlusLanguage.ProofMode

variable {fc : FrameClass}

/-! ### The collapse and its helpers -/

/-- Closed monotonicity of `⊡`: from a derivation of `B` from the single assumption `A`,
`⊢ ⊡A → ⊡B`. A rule, not a law, so it gets no registry row. -/
def stabMono {A B : PlusFormula} (d : PlusDerivationTree fc [A] B) :
    PlusDerivationTree fc [] ((PlusFormula.stab A).imp (PlusFormula.stab B)) :=
  deductionTheorem [] _ _ (generalizedStabK [A] B d)

/-- Negative introspection for `⊡`: `¬⊡A → ⊡¬⊡A`, from `stab_5` at `¬A`. A law in its own
right, and a closed derivation, so it carries a row. -/
def stabNegIntro (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A).neg.imp (PlusFormula.stab (PlusFormula.stab A).neg)) := by
  have h5 : PlusDerivationTree fc []
      ((PlusFormula.dstab A.neg).imp (PlusFormula.stab (PlusFormula.dstab A.neg))) :=
    .axiom [] _ (.stab_5 A.neg) (FrameClass.base_le fc)
  have dni : PlusDerivationTree fc [A] A.neg.neg :=
    deductionTheorem [A] A.neg .bot
      (ctxMp (.assumption _ A.neg (by simp)) (.assumption _ A (by simp)))
  have up : PlusDerivationTree fc []
      ((PlusFormula.stab A).imp (PlusFormula.stab A.neg.neg)) := stabMono dni
  have dne : PlusDerivationTree fc [A.neg.neg] A :=
    ctxMp (.axiom _ _ (.peirce A .bot) (FrameClass.base_le fc))
      (deductionTheorem _ A.neg A (ctxMp (.axiom _ _ (.ex_falso A) (FrameClass.base_le fc))
        (ctxMp (.assumption _ A.neg.neg (by simp)) (.assumption _ A.neg (by simp)))))
  have down : PlusDerivationTree fc []
      ((PlusFormula.stab A.neg.neg).imp (PlusFormula.stab A)) := stabMono dne
  have a : PlusDerivationTree fc [(PlusFormula.stab A).neg] (PlusFormula.dstab A.neg) :=
    deductionTheorem _ (PlusFormula.stab A.neg.neg) .bot
      (ctxMp (.assumption _ (PlusFormula.stab A).neg (by simp))
        (ctxMp (thmIn down) (.assumption _ (PlusFormula.stab A.neg.neg) (by simp))))
  have b : PlusDerivationTree fc [PlusFormula.dstab A.neg] (PlusFormula.stab A).neg :=
    deductionTheorem _ (PlusFormula.stab A) .bot
      (ctxMp (.assumption _ (PlusFormula.dstab A.neg) (by simp [PlusFormula.dstab]))
        (ctxMp (thmIn up) (.assumption _ (PlusFormula.stab A) (by simp))))
  exact deductionTheorem [] _ _ (ctxMp (thmIn (stabMono b)) (ctxMp (thmIn h5) a))

/-- Rigidity passes to negations: from `⊢ A → ⊡A`, `⊢ ¬A → ⊡¬A`. A rule, so no row. -/
def rigidNeg {A : PlusFormula} (ih : PlusDerivationTree fc [] (A.imp (PlusFormula.stab A))) :
    PlusDerivationTree fc [] (A.neg.imp (PlusFormula.stab A.neg)) := by
  have nStab : PlusDerivationTree fc [A.neg] (PlusFormula.stab A).neg :=
    deductionTheorem _ (PlusFormula.stab A) .bot
      (ctxMp (.assumption _ A.neg (by simp))
        (ctxMp (thmIn (.axiom [] _ (.stab_t A) (FrameClass.base_le fc)))
          (.assumption _ (PlusFormula.stab A) (by simp))))
  have back : PlusDerivationTree fc [(PlusFormula.stab A).neg] A.neg :=
    deductionTheorem _ A .bot
      (ctxMp (.assumption _ (PlusFormula.stab A).neg (by simp))
        (ctxMp (thmIn ih) (.assumption _ A (by simp))))
  exact deductionTheorem [] _ _
    (ctxMp (thmIn (stabMono back)) (ctxMp (thmIn (stabNegIntro A)) nStab))

/-- The rigid half of the collapse: `⊢ φ → ⊡φ` for state-local `φ`, by recursion on the
formula. `atom` is AS itself, `box` goes through modal 4 and MS, `stab` is stability 4, and
`untl` and `snce` are outside the fragment and so closed by `False.elim`. -/
def stabRigid : (φ : PlusFormula) → φ.StateLocal →
    PlusDerivationTree fc [] (φ.imp (PlusFormula.stab φ))
  | .atom p, _ => .axiom [] _ (.atom_stab p) (FrameClass.base_le fc)
  | .bot, _ => .axiom [] _ (.ex_falso _) (FrameClass.base_le fc)
  | .imp φ ψ, h => by
      have ihφ := stabRigid φ h.1
      have ihψ := stabRigid ψ h.2
      refine deductionTheorem [] _ _ ?_
      refine orCases (A := φ) (B := φ.neg) (thmIn (identity φ.neg)) ?_ ?_
      · have hψ : PlusDerivationTree fc [φ, φ.imp ψ] ψ :=
          ctxMp (.assumption _ (φ.imp ψ) (by simp)) (.assumption _ φ (by simp))
        have lift : PlusDerivationTree fc [ψ] (φ.imp ψ) :=
          deductionTheorem _ φ ψ (.assumption _ ψ (by simp))
        exact ctxMp (thmIn (stabMono lift)) (ctxMp (thmIn ihψ) hψ)
      · have lift : PlusDerivationTree fc [φ.neg] (φ.imp ψ) :=
          deductionTheorem _ φ ψ (ctxMp (.axiom _ _ (.ex_falso ψ) (FrameClass.base_le fc))
            (ctxMp (.assumption _ φ.neg (by simp)) (.assumption _ φ (by simp))))
        exact ctxMp (thmIn (stabMono lift))
          (ctxMp (thmIn (rigidNeg ihφ)) (.assumption _ φ.neg (by simp)))
  | .box φ, _ =>
      deductionTheorem [] _ _
        (ctxMp (thmIn (.axiom [] _ (.box_stab φ.box) (FrameClass.base_le fc)))
          (ctxMp (thmIn (.axiom [] _ (.modal_4 φ) (FrameClass.base_le fc)))
            (.assumption _ φ.box (by simp))))
  | .untl _ _, h => h.elim
  | .snce _ _, h => h.elim
  | .stab φ, _ => .axiom [] _ (.stab_4 φ) (FrameClass.base_le fc)

/-- THE COLLAPSE, as a derivation: `⊢ φ ↔ ⊡φ` for state-local `φ`. This is the statement of
the conjecture `BimodalLib.Conjectures.stabCollapseDerivable`, verbatim, and the conjecture is
answered by this entry. The right-to-left half is stability T at every formula; the
left-to-right half is `stabRigid` and is where the side condition is spent. -/
def stabCollapse (φ : PlusFormula) (h : φ.StateLocal) :
    PlusDerivationTree fc [] ((φ.imp φ.stab).and (φ.stab.imp φ)) :=
  andIntro (stabRigid φ h) (.axiom [] _ (.stab_t φ) (FrameClass.base_le fc))

/-! ### AS, at an atom -/

/-- AS at a formula known to be an atom: `⊢ φ → ⊡φ` where `φ` is an atom. The restriction is
what makes TM⁺ fail closure under uniform substitution, and it is carried here as a `Prop`
premise so the row's substitution class is inferred rather than declared. -/
def atomStabOf : (φ : PlusFormula) → BimodalLib.IsPlusAtom φ →
    PlusDerivationTree fc [] (φ.imp (PlusFormula.stab φ))
  | .atom p, _ => .axiom [] _ (.atom_stab p) (FrameClass.base_le fc)
  | .bot, h => h.elim
  | .imp _ _, h => h.elim
  | .box _, h => h.elim
  | .untl _ _, h => h.elim
  | .snce _ _, h => h.elim
  | .stab _, h => h.elim

/-! ### The S5 family of `⊡`, cited through the bundle -/

/-- K distribution for `⊡`: `⊢ ⊡(A → B) → (⊡A → ⊡B)`. Cited from the bundle's `dist`. -/
def stabK (A B : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab (A.imp B)).imp ((PlusFormula.stab A).imp (PlusFormula.stab B))) :=
  plusStabilityBundle.necessity.dist A B

/-- T for `⊡`: `⊢ ⊡A → A`. Cited from the bundle's `t`. -/
def stabT (A : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.stab A).imp A) :=
  plusStabilityBundle.necessity.t A

/-- 4 for `⊡`: `⊢ ⊡A → ⊡⊡A`. Cited from the bundle's `four`. -/
def stabFour (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A).imp (PlusFormula.stab (PlusFormula.stab A))) :=
  plusStabilityBundle.necessity.four A

/-- 5 for `⊡`: `⊢ ⟐A → ⊡⟐A`. Cited from the bundle's `five`. -/
def stabFive (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.dstab A).imp (PlusFormula.stab (PlusFormula.dstab A))) :=
  plusStabilityBundle.necessity.five A

/-- Conjunction distribution for `⊡`: `⊢ ⊡(A ∧ B) ↔ (⊡A ∧ ⊡B)`. Proved once generically over
the operator at `ModalBoolean.necConjEquiv`, cited here at `⊡`. -/
def stabConjIff (A B : PlusFormula) :
    PlusDerivationTree fc []
      (PlusFormula.iff (PlusFormula.stab (A.and B))
        ((PlusFormula.stab A).and (PlusFormula.stab B))) :=
  ModalBoolean.necConjEquiv plusStabNecessity A B

/-! ### The laws of `⟐`, cited through `dualOf` at the same bundle -/

/-- Dual introduction for `⟐`: `⊢ A → ⟐A`. The `⟐` counterpart of `□`'s `A → ◇A`, cited from
the generic `dualIntroFormula` at `⊡`. -/
def dstabIntro (A : PlusFormula) :
    PlusDerivationTree fc [] (A.imp (PlusFormula.dstab A)) :=
  ModalBoolean.dualIntroFormula plusStabNecessity A

/-- Duality as a closed equivalence: `⊢ ⟐A ↔ ¬⊡¬A`. `⟐` IS `¬⊡¬·`, so both directions are
reflexivity; the law is stated rather than left implicit because the dual of `⊡` is the
operator the pasting schemata and the refutations are stated over. -/
def dstabDefIff (A : PlusFormula) :
    PlusDerivationTree fc []
      (PlusFormula.iff (PlusFormula.dstab A) (PlusFormula.stab A.neg).neg) :=
  ModalBoolean.dualDefEquiv plusStabNecessity A

/-- Disjunction distribution for `⟐`: `⊢ ⟐(A ∨ B) ↔ (⟐A ∨ ⟐B)`. Proved once generically at
`ModalBoolean.dualDisjEquiv`, cited here at `⊡`'s dual. -/
def dstabDisjIff (A B : PlusFormula) :
    PlusDerivationTree fc []
      (PlusFormula.iff (PlusFormula.dstab (A.or B))
        ((PlusFormula.dstab A).or (PlusFormula.dstab B))) :=
  ModalBoolean.dualDisjEquiv plusStabNecessity A B

/-- The S5 collapse of `⟐` over `⊡`: `⊢ ⟐⊡A ↔ ⊡A`. Proved once generically at
`ModalBoolean.dualNecCollapse`, cited here at `⊡`. -/
def dstabStabCollapseIff (A : PlusFormula) :
    PlusDerivationTree fc []
      (PlusFormula.iff (PlusFormula.dstab (PlusFormula.stab A)) (PlusFormula.stab A)) :=
  ModalBoolean.dualNecCollapse plusStabNecessity A

/-! ### MS, the bridge from `□` -/

/-- MS: `⊢ □A → ⊡A`. The `fromBox` field of TM⁺'s stability bundle, supplied over the axiom
constructor `PlusAxiom.box_stab`. Its converse `⊡p → □⊡p` is REFUTED, which is the near-miss
pair the row's `bounded_by` clause records. -/
def boxStab (A : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.box A).imp (PlusFormula.stab A)) :=
  plusStabilityBundle.fromBox A

/-! ## The rows

Each line registers one declaration by reference. The substitution class of each row is
inferred from the declaration's own `Prop` premises; `stabMono` and `rigidNeg` are rules and
so carry no row. -/

-- The collapse and its helpers.
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabNegIntro
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabRigid
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabCollapse
  (bounded_by := BimodalLib.Countermodels.ModalTemporalBoolean.Base.cmDetermined)

-- AS, at an atom.
register_plus_theorem BimodalLib.Theorems.ModalBoolean.atomStabOf

-- The S5 family of `⊡`.
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabK
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabT
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabFour
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabFive
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabConjIff
  (dual := BimodalLib.Theorems.ModalBoolean.dstabDisjIff)

-- The laws of `⟐`.
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabIntro
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabDefIff
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabDisjIff
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabStabCollapseIff

-- MS, the bridge from `□`.
register_plus_theorem BimodalLib.Theorems.ModalBoolean.boxStab
  (bounded_by := BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox)

end BimodalLib.Theorems.ModalBoolean
