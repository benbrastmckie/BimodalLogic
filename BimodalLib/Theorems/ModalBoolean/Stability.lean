/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ModalDerived
import FormalSystem.Theorems.ModalS4
import FormalSystem.Theorems.ModalS5
import FormalSystem.Theorems.Perpetuity.MonotonicityDuality
import FormalSystem.Theorems.Perpetuity.Principles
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
open FormalSystem.Theorems.ProofMode FormalSystem.Theorems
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


/-! ## The `□ ↦ ⊡` relabelling transfer

Every law present for `□`/`◇` in `BimodalLib/Theorems/ModalBoolean/Base.lean` is present for
`⊡`/`⟐`, and the route is a relabelling of the reference derivation rather than a second proof
of each statement. The transfer is `Option`-valued because `modal_future` is the one TM axiom
whose relabelling is not a TM⁺ theorem; the measured census of the 25 reference proofs found no
`modal_future` and no temporal rule in any of them, so the `Option` is `some` wherever this
module calls it, and each call discharges that by `rfl` at the kernel rather than by assertion.
-/

/-- Replace each atom `p` by `σ p` and each `□` by `⊡`. -/
def stabSubst (σ : Atom → PlusFormula) : Formula → PlusFormula
  | .atom p => σ p
  | .bot => .bot
  | .imp φ ψ => .imp (stabSubst σ φ) (stabSubst σ ψ)
  | .box φ => .stab (stabSubst σ φ)
  | .untl ψ φ => .untl (stabSubst σ ψ) (stabSubst σ φ)
  | .snce ψ φ => .snce (stabSubst σ ψ) (stabSubst σ φ)

/-- The relabelled instance of a propositional or S5 axiom, `none` where the axiom does not
relabel. `modal_future` is the one axiom with no relabelled counterpart, which is why this is
`Option`-valued; `modal_5_collapse` goes through the generic `dualNecCollapse` at `⊡` rather
than through a TM⁺ axiom. -/
def stabAx (σ : Atom → PlusFormula) :
    {φ : Formula} → Axiom φ → Option (PlusDerivationTree fc [] (stabSubst σ φ))
  | _, .prop_k φ ψ χ => some (.axiom [] _
      (.prop_k (stabSubst σ φ) (stabSubst σ ψ) (stabSubst σ χ)) (FrameClass.base_le _))
  | _, .prop_s φ ψ => some (.axiom [] _ (.prop_s (stabSubst σ φ) (stabSubst σ ψ))
      (FrameClass.base_le _))
  | _, .ex_falso φ => some (.axiom [] _ (.ex_falso (stabSubst σ φ)) (FrameClass.base_le _))
  | _, .peirce φ ψ => some (.axiom [] _ (.peirce (stabSubst σ φ) (stabSubst σ ψ))
      (FrameClass.base_le _))
  | _, .modal_t φ => some (.axiom [] _ (.stab_t (stabSubst σ φ)) (FrameClass.base_le _))
  | _, .modal_k_dist φ ψ => some (.axiom [] _ (.stab_k (stabSubst σ φ) (stabSubst σ ψ))
      (FrameClass.base_le _))
  | _, .modal_5_collapse φ => some (andFst
      (ModalBoolean.dualNecCollapse plusStabNecessity (stabSubst σ φ)))
  | _, _ => none

/-- The `□ ↦ ⊡` relabelling transfer on derivations, `some` where every axiom of the
derivation relabels. Necessitation for `□` goes to necessitation for `⊡`
(`stabNecessitation`), and weakening transports along the relabelled context. -/
def stabTr (σ : Atom → PlusFormula) :
    {Γ : Context} → {φ : Formula} → DerivationTree fc Γ φ →
      Option (PlusDerivationTree fc (List.map (stabSubst σ) Γ) (stabSubst σ φ))
  | _, _, .axiom _ _ h _ => (stabAx σ h).map fun d => .weakening [] _ _ d (List.nil_subset _)
  | _, _, .assumption _ _ h => some (.assumption _ _ (List.mem_map_of_mem h))
  | _, _, .modus_ponens _ _ _ d1 d2 =>
      match stabTr σ d1, stabTr σ d2 with
      | some a, some b => some (.modus_ponens _ _ _ a b)
      | _, _ => none
  | _, _, .necessitation _ d => (stabTr σ d).map fun a => stabNecessitation a
  | _, _, .weakening _ _ _ d h => (stabTr σ d).map fun a => .weakening _ _ _ a
      (by
        intro x hx
        obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hx
        exact List.mem_map_of_mem (h hy))
  | _, _, _ => none

/-! ### The transferred counterparts

Each constant below is the `⊡`/`⟐` counterpart of one row of
`BimodalLib/Theorems/ModalBoolean/Base.lean`, obtained by relabelling that row's own reference
derivation. The `.get (by rfl)` is the kernel checking that the transfer succeeded on that
derivation: no counterpart here is asserted to relabel.

Eight of the 25 reference rows relabel onto a statement this module already entered through
the stability bundle, and one more is statement-identical to another; those are recorded as
reasoned exclusions in the plan rather than entered twice under a second name.

Two counterparts are stated at `FrameClass.Base` rather than at an arbitrary `fc`, because
their reference derivations are: `ModalDerived.boxDneTheorem` and
`ModalDerived.modal5CollapseTheorem` are both declared with the `Γ ⊢ φ` notation, which is
`DerivationTree FrameClass.Base`. `register_plus_theorem` reads the fixed class off the
conclusion and lifts the row along `Base ≤ fc`, so the rows are filed at `Base` exactly as
their L counterparts are. -/

/-- The assignment the counterparts are stated at: the first two canonical schema atoms go to
`A` and `B`, and every other atom to `A`. -/
def stabAssign (A B : PlusFormula) : Atom → PlusFormula := TemporalSchema.assign4 A B A A

/-- B for `⊡`: `⊢ A → ⊡⟐A`. Relabels `FormalSystem.ProofSystem.DerivedAxioms.modalB`. -/
def stabB (A : PlusFormula) :
    PlusDerivationTree fc [] (A.imp (PlusFormula.stab (PlusFormula.dstab A))) :=
  (stabTr (stabAssign A A) (DerivedAxioms.modalB (fc := fc) (TemporalSchema.atom 0))).get
    (by rfl)

/-- Double negation under `⊡`: `⊢ ⊡¬¬A → ⊡A`. Relabels
`FormalSystem.Theorems.ModalDerived.boxDneTheorem`. -/
def stabDne (A : PlusFormula) :
    PlusDerivationTree FrameClass.Base []
      ((PlusFormula.stab A.neg.neg).imp (PlusFormula.stab A)) :=
  (stabTr (stabAssign A A) (ModalDerived.boxDneTheorem (TemporalSchema.atom 0))).get (by rfl)

/-- The S5 collapse of `⟐` over `⊡`, forward: `⊢ ⟐⊡A → ⊡A`. Relabels
`FormalSystem.Theorems.ModalDerived.modal5CollapseTheorem`. -/
def dstabStabCollapse (A : PlusFormula) :
    PlusDerivationTree FrameClass.Base []
      ((PlusFormula.dstab (PlusFormula.stab A)).imp (PlusFormula.stab A)) :=
  (stabTr (stabAssign A A)
    (ModalDerived.modal5CollapseTheorem (TemporalSchema.atom 0))).get (by rfl)

/-- S4 for `⊡` through its dual: `⊢ ⊡A → ⊡⟐⊡A`. Relabels
`FormalSystem.Theorems.ModalS4.s4BoxDiamondBox`. -/
def stabDstabStab (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A).imp
        (PlusFormula.stab (PlusFormula.dstab (PlusFormula.stab A)))) :=
  (stabTr (stabAssign A A) (ModalS4.s4BoxDiamondBox (fc := fc) (TemporalSchema.atom 0))).get
    (by rfl)

/-- `⊢ ⟐⊡⟐A ↔ ⟐A`. Relabels `FormalSystem.Theorems.ModalS4.s4DiamondBoxDiamond`. -/
def dstabStabDstabIff (A : PlusFormula) :
    PlusDerivationTree fc []
      (PlusFormula.iff (PlusFormula.dstab (PlusFormula.stab (PlusFormula.dstab A)))
        (PlusFormula.dstab A)) :=
  (stabTr (stabAssign A A)
    (ModalS4.s4DiamondBoxDiamond (fc := fc) (TemporalSchema.atom 0))).get (by rfl)

/-- Contraposition under `⊡`: `⊢ ⊡(A → B) → ⊡(¬B → ¬A)`. Relabels
`FormalSystem.Theorems.ModalS5.boxContrapose`. -/
def stabContrapose (A B : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab (A.imp B)).imp
        (PlusFormula.stab ((B.imp .bot).imp (A.imp .bot)))) :=
  (stabTr (stabAssign A B)
    (ModalS5.boxContrapose (fc := fc) (TemporalSchema.atom 0) (TemporalSchema.atom 1))).get
    (by rfl)

/-- K distribution for `⟐`: `⊢ ⊡(A → B) → (⟐A → ⟐B)`. Relabels
`FormalSystem.Theorems.ModalS5.kDistDiamond`. -/
def dstabKDist (A B : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab (A.imp B)).imp
        ((PlusFormula.dstab A).imp (PlusFormula.dstab B))) :=
  (stabTr (stabAssign A B)
    (ModalS5.kDistDiamond (fc := fc) (TemporalSchema.atom 0) (TemporalSchema.atom 1))).get
    (by rfl)

/-- `⊢ ⟐⊡A → A`. Relabels `FormalSystem.Theorems.ModalS5.s5DiamondBoxToTruth`. -/
def dstabStabToTruth (A : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.dstab (PlusFormula.stab A)).imp A) :=
  (stabTr (stabAssign A A)
    (ModalS5.s5DiamondBoxToTruth (fc := fc) (TemporalSchema.atom 0))).get (by rfl)

/-- Consistency of `⊡`: `⊢ ⊡(A ∧ ¬A) → ⊥`. Relabels
`FormalSystem.Theorems.ModalS5.tBoxConsistency`. -/
def stabConsistency (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab (A.and (A.imp .bot))).imp .bot) :=
  (stabTr (stabAssign A A) (ModalS5.tBoxConsistency (fc := fc) (TemporalSchema.atom 0))).get
    (by rfl)

/-- D for `⊡`: `⊢ ⊡A → ⟐A`. Relabels `FormalSystem.Theorems.ModalS5.tBoxToDiamond`. -/
def stabToDstab (A : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.stab A).imp (PlusFormula.dstab A)) :=
  (stabTr (stabAssign A A) (ModalS5.tBoxToDiamond (fc := fc) (TemporalSchema.atom 0))).get
    (by rfl)

/-- 4 for `⟐`: `⊢ ⟐⟐A → ⟐A`. Relabels `FormalSystem.Theorems.Perpetuity.diamond4`. -/
def dstabFour (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.dstab (PlusFormula.dstab A)).imp (PlusFormula.dstab A)) :=
  (stabTr (stabAssign A A) (Perpetuity.diamond4 (fc := fc) (TemporalSchema.atom 0))).get
    (by rfl)

/-- Duality, one direction: `⊢ ⟐¬A → ¬⊡A`. Relabels
`FormalSystem.Theorems.Perpetuity.modalDualityNeg`. -/
def dstabNegToNegStab (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.dstab A.neg).imp (PlusFormula.stab A).neg) :=
  (stabTr (stabAssign A A)
    (Perpetuity.modalDualityNeg (fc := fc) (TemporalSchema.atom 0))).get (by rfl)

/-- Duality, the other direction: `⊢ ¬⊡A → ⟐¬A`. Relabels
`FormalSystem.Theorems.Perpetuity.modalDualityNegRev`. -/
def negStabToDstabNeg (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A).neg.imp (PlusFormula.dstab A.neg)) :=
  (stabTr (stabAssign A A)
    (Perpetuity.modalDualityNegRev (fc := fc) (TemporalSchema.atom 0))).get (by rfl)

/-! ### The three counterparts the relabelling does not reach

`rfl` is measured to fail on the transfer of `ModalS4.s4DiamondBoxConj`,
`ModalS4.s5DiamondConjDiamond` and `ModalS5.boxDisjIntro`, so these three are derived directly
in TM⁺ rather than relabelled. `decide` was measured to fail on `boxDisjIntro` too, and
`native_decide` is barred under `BimodalLib/`. Each derivation below uses only the laws already
entered above, so nothing is added to the proof system. -/

/-- Disjunction introduction under `⊡`: `⊢ (⊡A ∨ ⊡B) → ⊡(A ∨ B)`. The counterpart of
`FormalSystem.Theorems.ModalS5.boxDisjIntro`, derived directly: each disjunct gives
`⊡(A ∨ B)` by monotonicity of `⊡` over the corresponding disjunction introduction, and the two
branches are joined by `orCases`. -/
def stabDisjIntro (A B : PlusFormula) :
    PlusDerivationTree fc []
      (((PlusFormula.stab A).or (PlusFormula.stab B)).imp (PlusFormula.stab (A.or B))) := by
  have fromA : PlusDerivationTree fc [] ((PlusFormula.stab A).imp (PlusFormula.stab (A.or B))) :=
    stabMono (orIntroL [A] A B (.assumption _ A (by simp)))
  have fromB : PlusDerivationTree fc [] ((PlusFormula.stab B).imp (PlusFormula.stab (A.or B))) :=
    stabMono (orIntroR [B] A B (.assumption _ B (by simp)))
  refine deductionTheorem [] _ _ ?_
  refine orCases (A := PlusFormula.stab A) (B := PlusFormula.stab B)
    (.assumption _ _ (by simp)) ?_ ?_
  · exact ctxMp (thmIn fromA) (.assumption _ (PlusFormula.stab A) (by simp))
  · exact ctxMp (thmIn fromB) (.assumption _ (PlusFormula.stab B) (by simp))

/-- `⊢ (⟐A ∧ ⊡B) → ⟐(A ∧ ⊡B)`. The counterpart of
`FormalSystem.Theorems.ModalS4.s4DiamondBoxConj`, derived directly: `⊡B` gives `⊡⊡B` by
stability 4, which carries `⊡(A → A ∧ ⊡B)` by monotonicity, and `⟐`'s K distribution then
turns `⟐A` into `⟐(A ∧ ⊡B)`. -/
def dstabStabConj (A B : PlusFormula) :
    PlusDerivationTree fc []
      (((PlusFormula.dstab A).and (PlusFormula.stab B)).imp
        (PlusFormula.dstab (A.and (PlusFormula.stab B)))) := by
  -- [⊡B] ⊢ A → (A ∧ ⊡B)
  have inner : PlusDerivationTree fc [PlusFormula.stab B] (A.imp (A.and (PlusFormula.stab B))) :=
    deductionTheorem _ A _
      (andIntro (.assumption _ A (by simp)) (.assumption _ (PlusFormula.stab B) (by simp)))
  -- [⊡⊡B] ⊢ ⊡(A → (A ∧ ⊡B))
  have boxed : PlusDerivationTree fc [PlusFormula.stab (PlusFormula.stab B)]
      (PlusFormula.stab (A.imp (A.and (PlusFormula.stab B)))) :=
    generalizedStabK [PlusFormula.stab B] _ inner
  refine deductionTheorem [] _ _ ?_
  set Γ : PlusContext := [(PlusFormula.dstab A).and (PlusFormula.stab B)] with hΓ
  have hyp : PlusDerivationTree fc Γ ((PlusFormula.dstab A).and (PlusFormula.stab B)) :=
    .assumption _ _ (by simp [hΓ])
  have hStabB : PlusDerivationTree fc Γ (PlusFormula.stab (PlusFormula.stab B)) :=
    ctxMp (thmIn (stabFour B)) (andSnd hyp)
  have boxedΓ : PlusDerivationTree fc Γ
      (PlusFormula.stab (A.imp (A.and (PlusFormula.stab B)))) :=
    substContext boxed (Δ := Γ) (fun ψ hψ => by
      simp only [List.mem_singleton] at hψ
      subst hψ
      exact hStabB)
  have k : PlusDerivationTree fc Γ
      ((PlusFormula.dstab A).imp (PlusFormula.dstab (A.and (PlusFormula.stab B)))) :=
    ctxMp (thmIn (dstabKDist A (A.and (PlusFormula.stab B)))) boxedΓ
  exact ctxMp k (andFst hyp)

/-- `⊢ ⟐(A ∧ ⟐B) ↔ (⟐A ∧ ⟐B)`. The counterpart of
`FormalSystem.Theorems.ModalS4.s5DiamondConjDiamond`, derived directly. Forward: `⟐`'s K
distribution over each conjunct's elimination, with `⟐⟐B → ⟐B` closing the second. Backward:
stability 5 lifts `⟐B` to `⊡⟐B`, `dstabStabConj` applies, and stability T weakens `⊡⟐B` back
to `⟐B` under `⟐`. -/
def dstabConjDstabIff (A B : PlusFormula) :
    PlusDerivationTree fc []
      (PlusFormula.iff (PlusFormula.dstab (A.and (PlusFormula.dstab B)))
        ((PlusFormula.dstab A).and (PlusFormula.dstab B))) := by
  -- forward
  have fwdA : PlusDerivationTree fc []
      ((PlusFormula.dstab (A.and (PlusFormula.dstab B))).imp (PlusFormula.dstab A)) :=
    ctxMp (thmIn (dstabKDist (A.and (PlusFormula.dstab B)) A))
      (stabNecessitation (lceImp A (PlusFormula.dstab B)))
  have fwdBB : PlusDerivationTree fc []
      ((PlusFormula.dstab (A.and (PlusFormula.dstab B))).imp
        (PlusFormula.dstab (PlusFormula.dstab B))) :=
    ctxMp (thmIn (dstabKDist (A.and (PlusFormula.dstab B)) (PlusFormula.dstab B)))
      (stabNecessitation (rceImp A (PlusFormula.dstab B)))
  have fwd : PlusDerivationTree fc []
      ((PlusFormula.dstab (A.and (PlusFormula.dstab B))).imp
        ((PlusFormula.dstab A).and (PlusFormula.dstab B))) := by
    refine deductionTheorem [] _ _ ?_
    refine andIntro ?_ ?_
    · exact ctxMp (thmIn fwdA) (.assumption _ _ (by simp))
    · exact ctxMp (thmIn (dstabFour B))
        (ctxMp (thmIn fwdBB) (.assumption _ _ (by simp)))
  -- backward: from ⟐A ∧ ⟐B, lift ⟐B to ⊡⟐B, apply dstabStabConj, then weaken ⊡⟐B back to ⟐B
  have weakenConj : PlusDerivationTree fc []
      ((A.and (PlusFormula.stab (PlusFormula.dstab B))).imp (A.and (PlusFormula.dstab B))) := by
    refine deductionTheorem [] (A.and (PlusFormula.stab (PlusFormula.dstab B))) _ ?_
    have h : PlusDerivationTree fc [A.and (PlusFormula.stab (PlusFormula.dstab B))]
        (A.and (PlusFormula.stab (PlusFormula.dstab B))) := .assumption _ _ (by simp)
    exact andIntro (andFst h)
      (ctxMp (thmIn (stabT (PlusFormula.dstab B))) (andSnd h))
  have mono : PlusDerivationTree fc []
      ((PlusFormula.dstab (A.and (PlusFormula.stab (PlusFormula.dstab B)))).imp
        (PlusFormula.dstab (A.and (PlusFormula.dstab B)))) :=
    ctxMp (thmIn (dstabKDist (A.and (PlusFormula.stab (PlusFormula.dstab B)))
        (A.and (PlusFormula.dstab B))))
      (stabNecessitation weakenConj)
  have bwd : PlusDerivationTree fc []
      (((PlusFormula.dstab A).and (PlusFormula.dstab B)).imp
        (PlusFormula.dstab (A.and (PlusFormula.dstab B)))) := by
    refine deductionTheorem [] _ _ ?_
    have hyp : PlusDerivationTree fc [(PlusFormula.dstab A).and (PlusFormula.dstab B)]
        ((PlusFormula.dstab A).and (PlusFormula.dstab B)) := .assumption _ _ (by simp)
    have hStab : PlusDerivationTree fc [(PlusFormula.dstab A).and (PlusFormula.dstab B)]
        (PlusFormula.stab (PlusFormula.dstab B)) :=
      ctxMp (thmIn (stabFive B)) (andSnd hyp)
    exact ctxMp (thmIn mono)
      (ctxMp (thmIn (dstabStabConj A (PlusFormula.dstab B)))
        (andIntro (andFst hyp) hStab))
  exact andIntro fwd bwd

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

-- The counterparts obtained by relabelling a `□`/`◇` reference derivation.
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabB
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabDne
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabStabCollapse
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabDstabStab
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabStabDstabIff
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabContrapose
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabKDist
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabStabToTruth
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabConsistency
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabToDstab
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabFour
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabNegToNegStab
register_plus_theorem BimodalLib.Theorems.ModalBoolean.negStabToDstabNeg

-- The three counterparts the relabelling does not reach.
register_plus_theorem BimodalLib.Theorems.ModalBoolean.stabDisjIntro
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabStabConj
register_plus_theorem BimodalLib.Theorems.ModalBoolean.dstabConjDstabIff

end BimodalLib.Theorems.ModalBoolean
