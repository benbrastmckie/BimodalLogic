import FormalSystem.Theorems.ProofMode.Instances.Plus
import FormalSystem.Theorems.ModalS5
import FormalSystem.Theorems.ModalS4
import FormalSystem.Theorems.ModalDerived
import FormalSystem.Theorems.Perpetuity.Principles
import FormalSystem.Theorems.Perpetuity.MonotonicityDuality
import FormalSystem.Theorems.Perpetuity.Helpers

/-!
Research probe (not part of any library): a `□ ↦ ⊡` relabelling transfer from TM derivations to
TM⁺ derivations, partial (`Option`-valued) because `modal_future` does not relabel, and its
measured reach over the 25 registered `ModalBoolean`/`Base` rows.
Run: `lake env lean specs/974_theorem_library_stability_entries/probes/relabel-probe.lean`.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage
open FormalSystem.Theorems.ProofMode FormalSystem.Theorems
open FormalSystem.PlusLanguage.ProofMode

set_option linter.style.longLine false

/-- Replace each atom `p` by `σ p` and each `□` by `⊡`. -/
def stabSubst (σ : Atom → PlusFormula) : Formula → PlusFormula
  | .atom p => σ p
  | .bot => .bot
  | .imp φ ψ => .imp (stabSubst σ φ) (stabSubst σ ψ)
  | .box φ => .stab (stabSubst σ φ)
  | .untl ψ φ => .untl (stabSubst σ ψ) (stabSubst σ φ)
  | .snce ψ φ => .snce (stabSubst σ ψ) (stabSubst σ φ)

/-- The relabelled instance of a propositional or S5 axiom. -/
def stabAx {fc : FrameClass} (σ : Atom → PlusFormula) :
    {φ : Formula} → Axiom φ → Option (PlusDerivationTree fc [] (stabSubst σ φ))
  | _, .prop_k φ ψ χ => some (.axiom [] _
      (.prop_k (stabSubst σ φ) (stabSubst σ ψ) (stabSubst σ χ)) (FrameClass.base_le _))
  | _, .prop_s φ ψ => some (.axiom [] _ (.prop_s (stabSubst σ φ) (stabSubst σ ψ)) (FrameClass.base_le _))
  | _, .ex_falso φ => some (.axiom [] _ (.ex_falso (stabSubst σ φ)) (FrameClass.base_le _))
  | _, .peirce φ ψ => some (.axiom [] _ (.peirce (stabSubst σ φ) (stabSubst σ ψ)) (FrameClass.base_le _))
  | _, .modal_t φ => some (.axiom [] _ (.stab_t (stabSubst σ φ)) (FrameClass.base_le _))
  | _, .modal_k_dist φ ψ => some (.axiom [] _ (.stab_k (stabSubst σ φ) (stabSubst σ ψ)) (FrameClass.base_le _))
  | _, .modal_5_collapse φ => some (andFst
      (ModalBoolean.dualNecCollapse plusStabNecessity (stabSubst σ φ)))
  | _, _ => none

/-- The relabelling transfer, where every axiom of the derivation relabels. -/
def stabTr {fc : FrameClass} (σ : Atom → PlusFormula) :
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

variable {fc : FrameClass} (A B : PlusFormula)
local notation "a0" => TemporalSchema.atom 0
local notation "a1" => TemporalSchema.atom 1
local notation "σ2" => TemporalSchema.assign4 A B A A

/-- B for `⊡`, read off the TM derivation of B for `□`. -/
def stabB (A : PlusFormula) : PlusDerivationTree fc [] (A.imp (PlusFormula.stab A.dstab)) :=
  (stabTr (fun _ => A) (DerivedAxioms.modalB (fc := fc) a0)).get (by rfl)

#print axioms stabB
#print axioms DerivedAxioms.modalB

-- The 20 rows whose transfer the kernel accepts by `rfl`.
example : (stabTr σ2 (DerivedAxioms.modal4 (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (DerivedAxioms.modalB (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalDerived.axiom5NegativeIntrospection a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalDerived.boxDneTheorem a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalDerived.modal5CollapseTheorem a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalDerived.negBoxToBoxNegBox a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalS4.s4BoxDiamondBox (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalS4.s4DiamondBoxDiamond (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalS5.boxContrapose (fc := fc) a0 a1)).isSome = true := by rfl
example : (stabTr σ2 (ModalS5.kDistDiamond (fc := fc) a0 a1)).isSome = true := by rfl
example : (stabTr σ2 (ModalS5.s5DiamondBox (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalS5.s5DiamondBoxToTruth (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalS5.tBoxConsistency (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (ModalS5.tBoxToDiamond (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (Perpetuity.boxToPresent (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (Perpetuity.modalDualityNeg (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (Perpetuity.modalDualityNegRev (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (Perpetuity.diamond4 (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (Perpetuity.mbDiamond (fc := fc) a0)).isSome = true := by rfl
example : (stabTr σ2 (Perpetuity.modal5 (fc := fc) a0)).isSome = true := by rfl

-- The 5 rows whose transfer the kernel does not accept by `rfl` or by `decide`.
example : True := by
  fail_if_success
    have : (stabTr σ2 (ModalS4.s4DiamondBoxConj (fc := fc) a0 a1)).isSome = true := by rfl
  fail_if_success
    have : (stabTr σ2 (ModalS4.s5DiamondConjDiamond (fc := fc) a0 a1)).isSome = true := by rfl
  fail_if_success
    have : (stabTr σ2 (ModalS5.boxConjIff (fc := fc) a0 a1)).isSome = true := by rfl
  fail_if_success
    have : (stabTr σ2 (ModalS5.boxDisjIntro (fc := fc) a0 a1)).isSome = true := by rfl
  fail_if_success
    have : (stabTr σ2 (ModalS5.diamondDisjIff (fc := fc) a0 a1)).isSome = true := by rfl
  fail_if_success
    have : (stabTr σ2 (ModalS5.boxDisjIntro (fc := fc) a0 a1)).isSome = true := by decide
  trivial

-- Two of those five are already proved generically over the operator.
example : PlusDerivationTree fc []
    (PlusFormula.iff (PlusFormula.stab (A.and B)) ((PlusFormula.stab A).and (PlusFormula.stab B))) :=
  ModalBoolean.necConjEquiv plusStabNecessity A B
example : PlusDerivationTree fc []
    (PlusFormula.iff (PlusFormula.dstab (A.or B)) ((PlusFormula.dstab A).or (PlusFormula.dstab B))) :=
  ModalBoolean.dualDisjEquiv plusStabNecessity A B
