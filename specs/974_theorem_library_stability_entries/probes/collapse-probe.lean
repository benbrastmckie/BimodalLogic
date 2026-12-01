import FormalSystem.Theorems.ProofMode.Instances.Plus
import FormalSystem.PlusLanguage.PlusStateLocal
import BimodalLib.Conjectures.ModalBoolean.Collapse

/-!
Research probe (not part of any library): the collapse `φ ↔ ⊡φ` as a TM⁺ derivation for
state-local `φ`, discharging `BimodalLib.Conjectures.stabCollapseDerivable.statement` verbatim.
Run: `lake env lean specs/974_theorem_library_stability_entries/probes/collapse-probe.lean`.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage
open FormalSystem.Theorems.ProofMode FormalSystem.Theorems
open FormalSystem.PlusLanguage.ProofMode

set_option linter.style.longLine false

variable {fc : FrameClass}

/-- Closed monotonicity of `⊡` from a one-assumption derivation. -/
def stabMono {A B : PlusFormula} (d : PlusDerivationTree fc [A] B) :
    PlusDerivationTree fc [] ((PlusFormula.stab A).imp (PlusFormula.stab B)) :=
  deductionTheorem [] _ _ (generalizedStabK [A] B d)

/-- Negative introspection for `⊡`: `¬⊡A → ⊡¬⊡A`, from `stab_5` at `¬A`. -/
def stabNegIntro (A : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.stab A).neg.imp (PlusFormula.stab (PlusFormula.stab A).neg)) := by
  have h5 : PlusDerivationTree fc [] ((PlusFormula.dstab A.neg).imp (PlusFormula.stab (PlusFormula.dstab A.neg))) :=
    .axiom [] _ (.stab_5 A.neg) (FrameClass.base_le fc)
  have dni : PlusDerivationTree fc [A] A.neg.neg :=
    deductionTheorem [A] A.neg .bot (ctxMp (.assumption _ A.neg (by simp)) (.assumption _ A (by simp)))
  have up : PlusDerivationTree fc [] ((PlusFormula.stab A).imp (PlusFormula.stab A.neg.neg)) := stabMono dni
  have dne : PlusDerivationTree fc [A.neg.neg] A :=
    ctxMp (.axiom _ _ (.peirce A .bot) (FrameClass.base_le fc))
      (deductionTheorem _ A.neg A (ctxMp (.axiom _ _ (.ex_falso A) (FrameClass.base_le fc))
        (ctxMp (.assumption _ A.neg.neg (by simp)) (.assumption _ A.neg (by simp)))))
  have down : PlusDerivationTree fc [] ((PlusFormula.stab A.neg.neg).imp (PlusFormula.stab A)) := stabMono dne
  have a : PlusDerivationTree fc [(PlusFormula.stab A).neg] (PlusFormula.dstab A.neg) :=
    deductionTheorem _ (PlusFormula.stab A.neg.neg) .bot
      (ctxMp (.assumption _ (PlusFormula.stab A).neg (by simp))
        (ctxMp (thmIn down) (.assumption _ (PlusFormula.stab A.neg.neg) (by simp))))
  have b : PlusDerivationTree fc [PlusFormula.dstab A.neg] (PlusFormula.stab A).neg :=
    deductionTheorem _ (PlusFormula.stab A) .bot
      (ctxMp (.assumption _ (PlusFormula.dstab A.neg) (by simp [PlusFormula.dstab]))
        (ctxMp (thmIn up) (.assumption _ (PlusFormula.stab A) (by simp))))
  exact deductionTheorem [] _ _ (ctxMp (thmIn (stabMono b)) (ctxMp (thmIn h5) a))

/-- Rigidity passes to negations: from `⊢ A → ⊡A`, `⊢ ¬A → ⊡¬A`. -/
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
  exact deductionTheorem [] _ _ (ctxMp (thmIn (stabMono back)) (ctxMp (thmIn (stabNegIntro A)) nStab))

/-- The rigid half of the collapse: `⊢ φ → ⊡φ` for state-local `φ`. -/
def stabRigid : (φ : PlusFormula) → φ.StateLocal → PlusDerivationTree fc [] (φ.imp (PlusFormula.stab φ))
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

/-- The collapse, as a derivation: `⊢ φ ↔ ⊡φ` for state-local `φ`. -/
def stabCollapse (φ : PlusFormula) (h : φ.StateLocal) :
    PlusDerivationTree fc [] ((φ.imp φ.stab).and (φ.stab.imp φ)) :=
  andIntro (stabRigid φ h) (.axiom [] _ (.stab_t φ) (FrameClass.base_le fc))

/-- The conjecture's statement, verbatim, discharged. -/
theorem stabCollapseDerivable_holds : BimodalLib.Conjectures.stabCollapseDerivable.statement :=
  fun _ φ h => ⟨stabCollapse φ h⟩

#print axioms stabCollapse
#print axioms stabCollapseDerivable_holds
