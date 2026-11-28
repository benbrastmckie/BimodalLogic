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


/-! ## Strict leads-to

Each rule reads its TM closed schema at TM⁺ arguments through `TemporalSchema`, the
family-neutral transfer vocabulary in `PlusRules.lean`. The two persistent-consequence and the
two finite-case rules close their TM contextual counterpart with `closed3`/`closed2` first,
because no single TM closed schema states them.
-/

/-- Current leads-to consequence: strengthen the source now, weaken the target under `G`. -/
def leadsToConsequence {φ' φ ψ ψ' : PlusFormula} (hPre : PlusDerivationTree fc Γ (φ'.imp φ))
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allFuture)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture)) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.someFuture) :=
  TemporalSchema.apply3 (σ := TemporalSchema.assign4 φ' φ ψ ψ')
    (FormalSystem.Theorems.TemporalDerived.leadsToConsequenceRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1) (TemporalSchema.atom 2) (TemporalSchema.atom 3)) hPre hPost h

/-- A current leads-to followed by a persistent one. -/
def leadsToTrans {φ ψ χ : PlusFormula} (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture))
    (hNext : PlusDerivationTree fc Γ (ψ.imp χ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ.imp χ.someFuture) :=
  TemporalSchema.apply2 (σ := TemporalSchema.assign4 φ ψ χ χ)
    (FormalSystem.Theorems.TemporalDerived.leadsToTransRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1) (TemporalSchema.atom 2)) h hNext

/-- Persistent leads-to consequence, with both side conditions `G`-scoped. -/
def progressConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ).allFuture)
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allFuture)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.someFuture).allFuture :=
  TemporalSchema.apply3 (σ := TemporalSchema.assign4 φ' φ ψ ψ')
    (FormalSystem.Metalogic.Core.closed3 fun hPre hPost h =>
      FormalSystem.Theorems.ProofMode.progressConsequence (φ' := TemporalSchema.atom 0)
        (φ := TemporalSchema.atom 1) (ψ := TemporalSchema.atom 2)
        (ψ' := TemporalSchema.atom 3) hPre hPost h) hPre hPost h

/-- Persistent finite-case composition over a disjoined source. -/
def progressCases {φ₁ φ₂ ψ : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (φ₁.imp ψ.someFuture).allFuture)
    (h₂ : PlusDerivationTree fc Γ (φ₂.imp ψ.someFuture).allFuture) :
    PlusDerivationTree fc Γ ((φ₁.or φ₂).imp ψ.someFuture).allFuture :=
  TemporalSchema.apply2 (σ := TemporalSchema.assign4 φ₁ φ₂ ψ ψ)
    (FormalSystem.Metalogic.Core.closed2 fun h₁ h₂ =>
      FormalSystem.Theorems.ProofMode.progressCases (φ₁ := TemporalSchema.atom 0)
        (φ₂ := TemporalSchema.atom 1) (ψ := TemporalSchema.atom 2) h₁ h₂) h₁ h₂

/-- Current past leads-to consequence. -/
def pastLeadsToConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ))
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allPast)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast)) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.somePast) :=
  TemporalSchema.apply3 (σ := TemporalSchema.assign4 φ' φ ψ ψ')
    (FormalSystem.Theorems.TemporalDerived.pastLeadsToConsequenceRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1) (TemporalSchema.atom 2) (TemporalSchema.atom 3)) hPre hPost h

/-- A current past leads-to followed by a persistent one. -/
def pastLeadsToTrans {φ ψ χ : PlusFormula} (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast))
    (hNext : PlusDerivationTree fc Γ (ψ.imp χ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ.imp χ.somePast) :=
  TemporalSchema.apply2 (σ := TemporalSchema.assign4 φ ψ χ χ)
    (FormalSystem.Theorems.TemporalDerived.pastLeadsToTransRule (TemporalSchema.atom 0)
      (TemporalSchema.atom 1) (TemporalSchema.atom 2)) h hNext

/-- Persistent past leads-to consequence. -/
def pastProgressConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ).allPast)
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allPast)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.somePast).allPast :=
  TemporalSchema.apply3 (σ := TemporalSchema.assign4 φ' φ ψ ψ')
    (FormalSystem.Metalogic.Core.closed3 fun hPre hPost h =>
      FormalSystem.Theorems.ProofMode.pastProgressConsequence (φ' := TemporalSchema.atom 0)
        (φ := TemporalSchema.atom 1) (ψ := TemporalSchema.atom 2)
        (ψ' := TemporalSchema.atom 3) hPre hPost h) hPre hPost h

/-- Persistent past finite-case composition. -/
def pastProgressCases {φ₁ φ₂ ψ : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (φ₁.imp ψ.somePast).allPast)
    (h₂ : PlusDerivationTree fc Γ (φ₂.imp ψ.somePast).allPast) :
    PlusDerivationTree fc Γ ((φ₁.or φ₂).imp ψ.somePast).allPast :=
  TemporalSchema.apply2 (σ := TemporalSchema.assign4 φ₁ φ₂ ψ ψ)
    (FormalSystem.Metalogic.Core.closed2 fun h₁ h₂ =>
      FormalSystem.Theorems.ProofMode.pastProgressCases (φ₁ := TemporalSchema.atom 0)
        (φ₂ := TemporalSchema.atom 1) (ψ := TemporalSchema.atom 2) h₁ h₂) h₁ h₂

end FormalSystem.PlusLanguage.ProofMode
