/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.PlusRules
import FormalSystem.Theorems.ProofMode.TemporalBoolean

/-!
# Native TM⁺ temporal-Boolean rules

Each transferred rule here has a statement naming a Boolean connective — a conjoined
eventuality, or a progress guarantee stated as an object-language implication — beside its
temporal operators, so each belongs to the TemporalBoolean interaction rather than to the
pure temporal family.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass DerivationTree)

variable {fc : FrameClass} {Γ : PlusContext}

private def atom (n : Nat) : Formula := .atom (Atom.mkFresh "" n)

private def assign (A B C : PlusFormula) (p : Atom) : PlusFormula :=
  match p.freshIndex with
  | some 0 => A
  | some 1 => B
  | _ => C

private def premiseL (A B : Formula) : DerivationTree fc [A, B] A :=
  .assumption _ _ (by simp)

private def premiseR (A B : Formula) : DerivationTree fc [A, B] B :=
  .assumption _ _ (by simp)

private def transferBinary {σ : Atom → PlusFormula} {A B C : Formula}
    (d : DerivationTree fc [A, B] C)
    (hA : PlusDerivationTree fc Γ (substPlus σ A))
    (hB : PlusDerivationTree fc Γ (substPlus σ B)) :
    PlusDerivationTree fc Γ (substPlus σ C) :=
  substContext (.ofTMSubst σ d)
    (consContextProofs hA (consContextProofs hB (nilContextProofs Γ)))

/-- Join a persistent future fact with an eventuality at its occurrence. -/
def futureAnd {φ ψ : PlusFormula}
    (hφ : PlusDerivationTree fc Γ φ.allFuture)
    (hψ : PlusDerivationTree fc Γ ψ.someFuture) :
    PlusDerivationTree fc Γ (φ.and ψ).someFuture :=
  transferBinary (σ := assign φ ψ ψ)
    (FormalSystem.Theorems.ProofMode.futureAnd (φ := atom 0) (ψ := atom 1)
      (premiseL _ _) (premiseR _ _)) hφ hψ

/-- Join a persistent past fact with a past eventuality. -/
def pastAnd {φ ψ : PlusFormula}
    (hφ : PlusDerivationTree fc Γ φ.allPast)
    (hψ : PlusDerivationTree fc Γ ψ.somePast) :
    PlusDerivationTree fc Γ (φ.and ψ).somePast :=
  transferBinary (σ := assign φ ψ ψ)
    (FormalSystem.Theorems.ProofMode.pastAnd (φ := atom 0) (ψ := atom 1)
      (premiseL _ _) (premiseR _ _)) hφ hψ

/-- Compose future progress while retaining the second guarantee through temporal 4. -/
def progressTrans {φ ψ χ : PlusFormula}
    (hφψ : PlusDerivationTree fc Γ (φ.imp ψ.someFuture).allFuture)
    (hψχ : PlusDerivationTree fc Γ (ψ.imp χ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ.imp χ.someFuture).allFuture :=
  transferBinary (σ := assign φ ψ χ)
    (FormalSystem.Theorems.ProofMode.progressTrans (φ := atom 0) (ψ := atom 1) (χ := atom 2)
      (premiseL _ _) (premiseR _ _)) hφψ hψχ

/-- Compose past progress through the reflected persistence rule. -/
def pastProgressTrans {φ ψ χ : PlusFormula}
    (hφψ : PlusDerivationTree fc Γ (φ.imp ψ.somePast).allPast)
    (hψχ : PlusDerivationTree fc Γ (ψ.imp χ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ.imp χ.somePast).allPast :=
  transferBinary (σ := assign φ ψ χ)
    (FormalSystem.Theorems.ProofMode.pastProgressTrans (φ := atom 0) (ψ := atom 1) (χ := atom 2)
      (premiseL _ _) (premiseR _ _)) hφψ hψχ

end FormalSystem.PlusLanguage.ProofMode
