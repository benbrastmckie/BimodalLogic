import FormalSystem.Theorems.ProofMode.Instances.Plus
import FormalSystem.PlusLanguage.PlusStateLocal
import BimodalLib.Conjectures.ModalBoolean.Collapse
import BimodalLib.Countermodels.ModalBoolean.Base
import BimodalLib.Registry.Complete

/-!
Research probe (not part of any library): an L⁺ registry row whose substitution class is
load-bearing, six representative rows, and the widened derivation classifier.
Run: `lake env lean specs/974_theorem_library_stability_entries/probes/row-probe.lean`.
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


/-! ## GS as a derivation -/

/-- GS: `⊡Gφ → G⊡φ` for pure-future `φ`, from US at guard `⊤` and `¬φ`. -/
def stabAllFuture {φ : PlusFormula} (hφ : PlusFormula.IsPureFuture φ) :
    PlusDerivationTree fc [] ((PlusFormula.stab φ.allFuture).imp (PlusFormula.stab φ).allFuture) := by
  have dne : PlusDerivationTree fc [φ.neg.neg] φ :=
    ctxMp (.axiom _ _ (.peirce φ .bot) (FrameClass.base_le fc))
      (deductionTheorem _ φ.neg φ (ctxMp (.axiom _ _ (.ex_falso φ) (FrameClass.base_le fc))
        (ctxMp (.assumption _ φ.neg.neg (by simp)) (.assumption _ φ.neg (by simp)))))
  have k : PlusDerivationTree fc [] ((PlusFormula.stab φ).neg.imp (PlusFormula.dstab φ.neg)) :=
    deductionTheorem [] _ _ (deductionTheorem _ (PlusFormula.stab φ.neg.neg) .bot
      (ctxMp (.assumption _ (PlusFormula.stab φ).neg (by simp))
        (ctxMp (thmIn (stabMono dne)) (.assumption _ (PlusFormula.stab φ.neg.neg) (by simp)))))
  have fMono : PlusDerivationTree fc []
      ((PlusFormula.someFuture (PlusFormula.stab φ).neg).imp
        (PlusFormula.someFuture (PlusFormula.dstab φ.neg))) :=
    ctxMp (.axiom [] _ (.right_mono_until (PlusFormula.stab φ).neg (PlusFormula.dstab φ.neg)
      PlusFormula.top) (FrameClass.base_le fc)) (.temporal_necessitation _ k)
  have us : PlusDerivationTree fc []
      ((PlusFormula.someFuture (PlusFormula.dstab φ.neg)).imp
        (PlusFormula.dstab (PlusFormula.someFuture φ.neg))) :=
    .axiom [] _ (.untl_paste PlusFormula.top φ.neg PlusFormula.IsPurePast.top hφ.neg)
      (FrameClass.base_le fc)
  refine deductionTheorem [] _ _ (deductionTheorem _ _ .bot ?_)
  exact ctxMp (ctxMp (thmIn us) (ctxMp (thmIn fMono)
      (.assumption _ (PlusFormula.someFuture (PlusFormula.stab φ).neg) (by simp))))
    (.assumption _ (PlusFormula.stab φ.allFuture) (by simp [PlusFormula.allFuture]))

/-! ## The row type -/

namespace Probe

open BimodalLib BimodalLib.Countermodels.ModalBoolean.Base

/-- A formula is an atom. -/
def IsAtom : PlusFormula → Prop
  | .atom _ => True
  | _ => False

/-- The substitution class, with the purity restriction the pasting schemata need. -/
inductive PSubst
  | schematic
  | atoms (vars : List Nat)
  | stateLocal (vars : List Nat)
  | pure (future past : List Nat)
  deriving DecidableEq, Repr

/-- What a substitution class demands of an assignment. -/
def PSubst.Holds : PSubst → (Nat → PlusFormula) → Prop
  | .schematic, _ => True
  | .atoms vars, v => ∀ i ∈ vars, IsAtom (v i)
  | .stateLocal vars, v => ∀ i ∈ vars, (v i).StateLocal
  | .pure fut past, v =>
      (∀ i ∈ fut, PlusFormula.IsPureFuture (v i)) ∧ (∀ i ∈ past, PlusFormula.IsPurePast (v i))

/-- An L⁺ registry row. The proof is demanded only at the assignments the substitution class
admits, so a restricted law cannot be filed as schematic: its `proof` field would not check. -/
structure PlusTheoremEntry where
  arity : Nat
  frameClass : FrameClass
  stmt : (Nat → PlusFormula) → PlusFormula
  substClass : PSubst
  proof : ∀ fc, frameClass ≤ fc → ∀ v, substClass.Holds v → PlusDerivationTree fc [] (stmt v)
  profile : Profile
  profile_eq : profileP (stmt plusVar) = profile
  dual : Option Lean.Name := none
  boundedBy : List Lean.Name := []

/-- AS at a formula known to be an atom. -/
def atomStabOf {fc : FrameClass} : (φ : PlusFormula) → IsAtom φ →
    PlusDerivationTree fc [] (φ.imp (PlusFormula.stab φ))
  | .atom p, _ => .axiom [] _ (.atom_stab p) (FrameClass.base_le fc)
  | .bot, h => h.elim
  | .imp _ _, h => h.elim
  | .box _, h => h.elim
  | .untl _ _, h => h.elim
  | .snce _ _, h => h.elim
  | .stab _, h => h.elim

/-- S4 for `⊡`, cited through the stability bundle: schematic. -/
def rowStab4 : PlusTheoremEntry where
  arity := 1
  frameClass := .Base
  stmt v := (PlusFormula.stab (v 0)).imp (PlusFormula.stab (PlusFormula.stab (v 0)))
  substClass := .schematic
  proof _ _ v _ := plusStabilityBundle.necessity.four (v 0)
  profile := { stab := true }
  profile_eq := rfl

/-- S5 for `⟐`, cited through the stability bundle and `dualOf`: schematic. -/
def rowDstab5 : PlusTheoremEntry where
  arity := 1
  frameClass := .Base
  stmt v := (PlusFormula.dstab (v 0)).imp (PlusFormula.stab (PlusFormula.dstab (v 0)))
  substClass := .schematic
  proof _ _ v _ := plusStabilityBundle.necessity.five (v 0)
  profile := { stab := true }
  profile_eq := rfl

/-- MS, cited through the bundle's `fromBox`: schematic, and bounded by `cmStabBox`. -/
def rowBoxStab : PlusTheoremEntry where
  arity := 1
  frameClass := .Base
  stmt v := (PlusFormula.box (v 0)).imp (PlusFormula.stab (v 0))
  substClass := .schematic
  proof _ _ v _ := plusStabilityBundle.fromBox (v 0)
  profile := { box := true, stab := true }
  profile_eq := rfl
  boundedBy := [``BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox]

/-- AS: restricted to atoms. -/
def rowAtomStab : PlusTheoremEntry where
  arity := 1
  frameClass := .Base
  stmt v := (v 0).imp (PlusFormula.stab (v 0))
  substClass := .atoms [0]
  proof _ _ v h := atomStabOf (v 0) (h 0 (by simp))
  profile := { stab := true }
  profile_eq := rfl

/-- The collapse: restricted to state-local formulas. -/
def rowCollapse : PlusTheoremEntry where
  arity := 1
  frameClass := .Base
  stmt v := ((v 0).imp (v 0).stab).and ((v 0).stab.imp (v 0))
  substClass := .stateLocal [0]
  proof _ _ v h := stabCollapse (v 0) (h 0 (by simp))
  profile := { stab := true }
  profile_eq := rfl

/-- GS: restricted to pure-future formulas, and bounded by two countermodel rows. -/
def rowGS : PlusTheoremEntry where
  arity := 1
  frameClass := .Base
  stmt v := (PlusFormula.stab (v 0).allFuture).imp (PlusFormula.stab (v 0)).allFuture
  substClass := .pure [0] []
  proof _ _ v h := stabAllFuture (h.1 0 (by simp))
  profile := { stab := true, temporal := true }
  profile_eq := rfl

/-- PS: pure-future in its first variable and pure-past in its second. -/
def rowPS : PlusTheoremEntry where
  arity := 2
  frameClass := .Base
  stmt v := (PlusFormula.dstab (v 0)).imp
    ((PlusFormula.dstab (v 1)).imp (PlusFormula.dstab ((v 0).and (v 1))))
  substClass := .pure [0] [1]
  proof _ _ v h := .axiom [] _ (.paste (v 0) (v 1) (h.1 0 (by simp)) (h.2 1 (by simp)))
    (FrameClass.base_le _)
  profile := { stab := true }
  profile_eq := rfl

/-- A restricted law filed as schematic does not check: the misfiling is a type error. -/
example : True := by
  fail_if_success
    exact (show PlusTheoremEntry from
      { arity := 1, frameClass := .Base, stmt := fun v => (v 0).imp (PlusFormula.stab (v 0)),
        substClass := .schematic,
        proof := fun _ _ v _ => atomStabOf (v 0) (by trivial),
        profile := { stab := true }, profile_eq := rfl }) |> fun _ => trivial
  trivial

/-! ## The widened classifier -/

open Lean Meta Elab Command in
/-- `derivationKind?`, widened to see a `PlusDerivationTree`. -/
def derivationKindP? (type : Expr) : MetaM (Option DerivationKind) :=
  forallTelescope type fun xs body => do
    let body ← whnfR body
    let isTree (e : Expr) : Bool :=
      e.isAppOf ``FormalSystem.ProofSystem.DerivationTree ||
      e.isAppOf ``FormalSystem.PlusLanguage.PlusDerivationTree
    unless isTree body && body.getAppNumArgs == 3 do return none
    for x in xs do
      let t ← inferType x
      if (t.find? isTree).isSome then return some .rule
    if (← whnf body.getAppArgs[1]!).isAppOf ``List.nil then return some .closed
    return some .contextForm

open Lean Meta Elab Command in
elab "#kinds " ids:ident+ : command => liftTermElabM do
  for i in ids do
    let n ← realizeGlobalConstNoOverloadWithInfo i
    let old ← derivationKind? (← getConstInfo n).type
    let new ← derivationKindP? (← getConstInfo n).type
    logInfo m!"{n}: current={repr old} widened={repr new}"

end Probe

#kinds stabCollapse stabRigid stabAllFuture stabMono rigidNeg Probe.atomStabOf
  FormalSystem.Theorems.ProofMode.plusStabNecessity FormalSystem.Theorems.Perpetuity.diamond4
  FormalSystem.PlusLanguage.stabNecessitation FormalSystem.PlusLanguage.ProofMode.identity

#print axioms Probe.rowCollapse
#print axioms Probe.rowGS
#print axioms Probe.rowPS
#print axioms Probe.rowStab4
