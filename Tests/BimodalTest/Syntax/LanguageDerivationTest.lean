/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.MinusLanguage.Derivation
import FormalSystem.PlusLanguage.Derivation
import FormalSystem.StarLanguage.Derivation
import FormalSystem.StarLanguage.StarDeduction
import FormalSystem.OpenLanguage.OpenDeduction

/-!
# Language Derivation Tests

Worked derivations in the four extended proof systems TM⁻, TM⁺, TM⋆ and the L^▷ calculus: each
checks that an axiom instance, a lift between frame classes, a rule application or a proof-mode
rule elaborates as stated.
-/

namespace BimodalTest.Syntax.LanguageDerivationTest

/-! ## TM⁻ (`MinusLanguage/Derivation.lean`) -/

section MinusLanguage

open FormalSystem.MinusLanguage
open FormalSystem.ProofSystem (FrameClass)

/-- Identity is a TM⁻ theorem, by the propositional basis alone. -/
example (φ : MinusFormula) : ⊢⁻[FrameClass.Base] φ.imp φ :=
  let k : ⊢⁻[FrameClass.Base]
      ((φ.imp ((φ.imp φ).imp φ)).imp ((φ.imp (φ.imp φ)).imp (φ.imp φ))) :=
    .axiom [] _ (Axiom.prop_k φ (φ.imp φ) φ) (FrameClass.base_le _)
  let s1 : ⊢⁻[FrameClass.Base] (φ.imp ((φ.imp φ).imp φ)) :=
    .axiom [] _ (Axiom.prop_s φ (φ.imp φ)) (FrameClass.base_le _)
  let s2 : ⊢⁻[FrameClass.Base] (φ.imp (φ.imp φ)) :=
    .axiom [] _ (Axiom.prop_s φ φ) (FrameClass.base_le _)
  .modus_ponens [] _ _ (.modus_ponens [] _ _ k s1) s2

/-- `DF` is available at `.ZTime` and its `minFrameClass` side condition discharges by
`decide` once the frame class is concrete. -/
example (φ : MinusFormula) :
    ⊢⁻[FrameClass.ZTime]
      (((φ.allPast.and φ).and MinusFormula.top.someFuture).imp φ.allPast.someFuture) :=
  .axiom [] _ (Axiom.df φ) (show FrameClass.ZTime ≤ FrameClass.ZTime by decide)

/-- Lifting a `Base` theorem into `TM⁻_z`. -/
example (φ : MinusFormula) : ⊢⁻[FrameClass.ZTime] φ.box.imp φ :=
  DerivationTree.lift (fc₁ := FrameClass.Base) (by decide)
    (.axiom [] _ (Axiom.modal_t φ) (FrameClass.base_le _))

end MinusLanguage

/-! ## TM⁺ (`PlusLanguage/Derivation.lean`) -/

section PlusLanguage

open FormalSystem.Syntax
open FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)

/-- MF at a `⊡`-formula is an axiom instance of TM⁺ — the instance `ofTM` alone could not
supply. -/
example (p : Atom) :
    ⊢⁺[FrameClass.Base] (PlusFormula.box (PlusFormula.stab (PlusFormula.atom p))).imp
      (PlusFormula.box (PlusFormula.allFuture (PlusFormula.stab (PlusFormula.atom p)))) :=
  .axiom [] _ (PlusAxiom.modal_future _) (FrameClass.base_le _)

/-- The `⊡` T-axiom is a theorem at every class. -/
example (fc : FrameClass) (φ : PlusFormula) : ⊢⁺[fc] (PlusFormula.stab φ).imp φ :=
  .axiom [] _ (PlusAxiom.stab_t φ) (FrameClass.base_le fc)

end PlusLanguage

/-! ## TM⋆ (`StarLanguage/Derivation.lean`) -/

section StarLanguage

open FormalSystem.Syntax
open FormalSystem.StarLanguage
open FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)

/-- A register schema is a theorem at every class: `↑ⁱ□φ ↔ □↑ⁱφ`. -/
example (fc : FrameClass) (i : ℕ) (φ : StarFormula) :
    ⊢⋆[fc] (StarFormula.timeStore i (.box φ)).iff (StarFormula.box (.timeStore i φ)) :=
  .axiom [] _ (StarAxiom.store_box i φ) (FrameClass.base_le fc)

/-- MF reaches TM⋆ at every `↓ⁱ`-free formula, not only at embedded ones. The witness is
`□↑¹p → □G↑¹p`: `↑¹p` is `RecallFree` and, by `ofPlus_ne_timeStore`, is **not** an `ofPlus`
image, so this instance is outside the reach of any embedding-only route. -/
example (fc : FrameClass) (p : Atom) :
    ⊢⋆[fc] (StarFormula.box (StarFormula.timeStore 1 (.atom p))).imp
      (StarFormula.box (StarFormula.allFuture (StarFormula.timeStore 1 (.atom p)))) :=
  .axiom [] _ (StarAxiom.modal_future _ (RecallFree.timeStore 1 (RecallFree.atom p)))
    (FrameClass.base_le fc)

/-- Time reflection applies to a register formula: the dual of forward rigidity is backward
rigidity, and it is reached by the rule rather than by a second axiom. -/
example (fc : FrameClass) (i : ℕ) (φ : StarFormula) :
    ⊢⋆[fc] ((StarFormula.timeRecall i φ).imp
      (StarFormula.allFuture (.timeRecall i φ))).reflectTime :=
  .time_reflection _ (.axiom [] _ (StarAxiom.recall_rigid_future i φ) (FrameClass.base_le fc))

/-! ### TM⋆ deduction and generalized K (`StarLanguage/StarDeduction.lean`) -/

/-- The deduction theorem discharges an assumption: from `[p] ⊢⋆ p`, `⊢⋆ p → p` at `.RTime`. -/
example (p : Atom) : ⊢⋆[FrameClass.RTime] (StarFormula.atom p).imp (StarFormula.atom p) :=
  ProofMode.starDeductionTheorem [] (.atom p) (.atom p)
    (.assumption [.atom p] (.atom p) List.mem_cons_self)

/-- The converse re-introduces it: from `⊢⋆ p → (q → p)`, `[p] ⊢⋆ q → p` at `.RTime`. -/
example (p q : Atom) :
    [StarFormula.atom p] ⊢⋆[FrameClass.RTime]
      (StarFormula.atom q).imp (StarFormula.atom p) :=
  ProofMode.starDeductionConverse [] (.atom p)
    ((StarFormula.atom q).imp (StarFormula.atom p))
    (.axiom [] _ (StarAxiom.prop_s (.atom p) (.atom q)) (FrameClass.base_le _))

/-- Generalized modal K lifts a two-formula context under `□`. -/
example (p q : Atom) :
    [StarFormula.box (.atom p), StarFormula.box (.atom q)] ⊢⋆[FrameClass.RTime]
      StarFormula.box (.atom p) :=
  ProofMode.starGeneralizedModalK [.atom p, .atom q] (.atom p)
    (.assumption _ _ List.mem_cons_self)

/-- Generalized temporal K lifts a two-formula context under `G`, through the natively derived
`starGDistribution` rather than an axiom. -/
example (p q : Atom) :
    [StarFormula.allFuture (.atom p), StarFormula.allFuture (.atom q)] ⊢⋆[FrameClass.RTime]
      StarFormula.allFuture (.atom q) :=
  ProofMode.starGeneralizedTemporalK [.atom p, .atom q] (.atom q)
    (.assumption _ _ (by simp))

/-- Generalized past K lifts a two-formula context under `H`, through time reflection. -/
example (p q : Atom) :
    [StarFormula.allPast (.atom p), StarFormula.allPast (.atom q)] ⊢⋆[FrameClass.RTime]
      StarFormula.allPast (.atom p) :=
  ProofMode.starGeneralizedPastK [.atom p, .atom q] (.atom p)
    (.assumption _ _ List.mem_cons_self)

/-- Generalized stability K lifts a two-formula context under `⊡`, through the derived
`stabNecessitation` and the `stab_k` axiom. -/
example (p q : Atom) :
    [StarFormula.stab (.atom p), StarFormula.stab (.atom q)] ⊢⋆[FrameClass.RTime]
      StarFormula.stab (.atom q) :=
  ProofMode.starGeneralizedStabK [.atom p, .atom q] (.atom q)
    (.assumption _ _ (by simp))

/-- Context substitution discharges the one assumption `p → p` against its own derivation,
leaving a theorem. -/
example (p q : Atom) :
    ⊢⋆[FrameClass.RTime]
      (StarFormula.atom q).imp ((StarFormula.atom p).imp (StarFormula.atom p)) :=
  ProofMode.starSubstContext
    (ProofMode.starDeductionAssumptionOther [(StarFormula.atom p).imp (StarFormula.atom p)]
      (.atom q) ((StarFormula.atom p).imp (StarFormula.atom p)) List.mem_cons_self)
    (fun _ hψ => by
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hψ
      subst hψ
      exact ProofMode.starDeductionAssumptionSame [] (.atom p))

end StarLanguage

/-! ## L^▷ (`OpenLanguage/OpenDeduction.lean`) -/

section OpenLanguage

open FormalSystem.Syntax
open FormalSystem.OpenLanguage
open FormalSystem.ProofSystem (FrameClass)

/-- The deduction theorem discharges an assumption: from `[p] ⊢▷ p`, `⊢▷ p → p` at `.RTime`. -/
example (p : Atom) : ⊢▷[FrameClass.RTime] (OpenFormula.atom p).imp (OpenFormula.atom p) :=
  ProofMode.openDeductionTheorem [] (.atom p) (.atom p)
    (.assumption [.atom p] (.atom p) List.mem_cons_self)

/-- The converse re-introduces it: from `⊢▷ p → (q → p)`, `[p] ⊢▷ q → p` at `.RTime`. -/
example (p q : Atom) :
    [OpenFormula.atom p] ⊢▷[FrameClass.RTime]
      (OpenFormula.atom q).imp (OpenFormula.atom p) :=
  ProofMode.openDeductionConverse [] (.atom p)
    ((OpenFormula.atom q).imp (OpenFormula.atom p))
    (.axiom [] _ (OpenAxiom.prop_s (.atom p) (.atom q)) (FrameClass.base_le _))

/-- Generalized modal K lifts a two-formula context under `□`. -/
example (p q : Atom) :
    [OpenFormula.box (.atom p), OpenFormula.box (.atom q)] ⊢▷[FrameClass.RTime]
      OpenFormula.box (.atom p) :=
  ProofMode.openGeneralizedModalK [.atom p, .atom q] (.atom p)
    (.assumption _ _ List.mem_cons_self)

/-- Generalized temporal K lifts a two-formula context under `G`, through the natively derived
`openGDistribution` rather than an axiom. -/
example (p q : Atom) :
    [OpenFormula.allFuture (.atom p), OpenFormula.allFuture (.atom q)] ⊢▷[FrameClass.RTime]
      OpenFormula.allFuture (.atom q) :=
  ProofMode.openGeneralizedTemporalK [.atom p, .atom q] (.atom q)
    (.assumption _ _ (by simp))

/-- Generalized past K lifts a two-formula context under `H`, through time reflection. -/
example (p q : Atom) :
    [OpenFormula.allPast (.atom p), OpenFormula.allPast (.atom q)] ⊢▷[FrameClass.RTime]
      OpenFormula.allPast (.atom p) :=
  ProofMode.openGeneralizedPastK [.atom p, .atom q] (.atom p)
    (.assumption _ _ List.mem_cons_self)

/-- Generalized stability K lifts a two-formula context under `⊡`. -/
example (p q : Atom) :
    [OpenFormula.stab (.atom p), OpenFormula.stab (.atom q)] ⊢▷[FrameClass.RTime]
      OpenFormula.stab (.atom q) :=
  ProofMode.openGeneralizedStabK [.atom p, .atom q] (.atom q)
    (.assumption _ _ (by simp))

/-- Generalized open-future K lifts a two-formula context under `▷` — an operator TM⋆ does not
have, and the first of the two rules that take this calculus to six. -/
example (p q : Atom) :
    [OpenFormula.ofut (.atom p), OpenFormula.ofut (.atom q)] ⊢▷[FrameClass.RTime]
      OpenFormula.ofut (.atom p) :=
  ProofMode.openGeneralizedOfutK [.atom p, .atom q] (.atom p)
    (.assumption _ _ List.mem_cons_self)

/-- Generalized open-past K lifts a two-formula context under `◁`, the second. -/
example (p q : Atom) :
    [OpenFormula.opast (.atom p), OpenFormula.opast (.atom q)] ⊢▷[FrameClass.RTime]
      OpenFormula.opast (.atom q) :=
  ProofMode.openGeneralizedOpastK [.atom p, .atom q] (.atom q)
    (.assumption _ _ (by simp))

/-- Context substitution discharges the one assumption `p → p` against its own derivation,
leaving a theorem. -/
example (p q : Atom) :
    ⊢▷[FrameClass.RTime]
      (OpenFormula.atom q).imp ((OpenFormula.atom p).imp (OpenFormula.atom p)) :=
  ProofMode.openSubstContext
    (ProofMode.openDeductionAssumptionOther [(OpenFormula.atom p).imp (OpenFormula.atom p)]
      (.atom q) ((OpenFormula.atom p).imp (OpenFormula.atom p)) List.mem_cons_self)
    (fun _ hψ => by
      simp only [List.mem_cons, List.not_mem_nil, or_false] at hψ
      subst hψ
      exact ProofMode.openDeductionAssumptionSame [] (.atom p))

end OpenLanguage

end BimodalTest.Syntax.LanguageDerivationTest
