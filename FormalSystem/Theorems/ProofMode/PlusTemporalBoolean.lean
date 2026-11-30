/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.Plus

/-!
# TM⁺'s TemporalBoolean rule names

Nothing is proved here. Every declaration below is a ONE-LINE instantiation of a generic
TemporalBoolean rule — proved once in `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` —
at one of TM⁺'s two directions. Each rule's statement names a Boolean connective beside its
temporal operators (a conjoined eventuality, or a progress guarantee stated as an
object-language implication), which is what files it in this interaction rather than in the pure
temporal family.

The five schema-transfer helpers this module used to carry are gone with the proofs they served:
`TemporalSchema`, `ofTMSubst` and `Metalogic.Core.closed2`/`closed3` are no longer reached from
here at all. The four leads-to rules and their four past mirrors are now eight instantiations of
FOUR generic declarations.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode (TemporalBoolean plusFutureTense plusPastTense)

variable {fc : FrameClass} {Γ : PlusContext}

/-! ## Conjoined eventualities -/

/-- Join a persistent future fact with an eventuality at its occurrence. -/
def futureAnd {φ ψ : PlusFormula}
    (hφ : PlusDerivationTree fc Γ φ.allFuture)
    (hψ : PlusDerivationTree fc Γ ψ.someFuture) :
    PlusDerivationTree fc Γ (φ.and ψ).someFuture :=
  TemporalBoolean.evAnd plusFutureTense Γ hφ hψ

/-- Join a persistent past fact with a past eventuality. -/
def pastAnd {φ ψ : PlusFormula}
    (hφ : PlusDerivationTree fc Γ φ.allPast)
    (hψ : PlusDerivationTree fc Γ ψ.somePast) :
    PlusDerivationTree fc Γ (φ.and ψ).somePast :=
  TemporalBoolean.evAnd plusPastTense Γ hφ hψ

/-! ## Progress composition -/

/-- Compose future progress while retaining the second guarantee through temporal 4. -/
def progressTrans {φ ψ χ : PlusFormula}
    (hφψ : PlusDerivationTree fc Γ (φ.imp ψ.someFuture).allFuture)
    (hψχ : PlusDerivationTree fc Γ (ψ.imp χ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ.imp χ.someFuture).allFuture :=
  TemporalBoolean.progressCompose plusFutureTense Γ hφψ hψχ

/-- Compose past progress through the reflected persistence rule. -/
def pastProgressTrans {φ ψ χ : PlusFormula}
    (hφψ : PlusDerivationTree fc Γ (φ.imp ψ.somePast).allPast)
    (hψχ : PlusDerivationTree fc Γ (ψ.imp χ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ.imp χ.somePast).allPast :=
  TemporalBoolean.progressCompose plusPastTense Γ hφψ hψχ

/-! ## Strict leads-to -/

/-- Current leads-to consequence: strengthen the source now, weaken the target under `G`. -/
def leadsToConsequence {φ' φ ψ ψ' : PlusFormula} (hPre : PlusDerivationTree fc Γ (φ'.imp φ))
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allFuture)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture)) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.someFuture) :=
  TemporalBoolean.leadsToConseq plusFutureTense Γ hPre hPost h

/-- A current leads-to followed by a persistent one. -/
def leadsToTrans {φ ψ χ : PlusFormula} (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture))
    (hNext : PlusDerivationTree fc Γ (ψ.imp χ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ.imp χ.someFuture) :=
  TemporalBoolean.leadsToCompose plusFutureTense Γ h hNext

/-- Persistent leads-to consequence, with both side conditions `G`-scoped. -/
def progressConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ).allFuture)
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allFuture)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.someFuture).allFuture) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.someFuture).allFuture :=
  TemporalBoolean.progressConseq plusFutureTense Γ hPre hPost h

/-- Persistent finite-case composition over a disjoined source. -/
def progressCases {φ₁ φ₂ ψ : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (φ₁.imp ψ.someFuture).allFuture)
    (h₂ : PlusDerivationTree fc Γ (φ₂.imp ψ.someFuture).allFuture) :
    PlusDerivationTree fc Γ ((φ₁.or φ₂).imp ψ.someFuture).allFuture :=
  TemporalBoolean.progressDisj plusFutureTense Γ h₁ h₂

/-- Current past leads-to consequence. -/
def pastLeadsToConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ))
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allPast)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast)) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.somePast) :=
  TemporalBoolean.leadsToConseq plusPastTense Γ hPre hPost h

/-- A current past leads-to followed by a persistent one. -/
def pastLeadsToTrans {φ ψ χ : PlusFormula} (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast))
    (hNext : PlusDerivationTree fc Γ (ψ.imp χ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ.imp χ.somePast) :=
  TemporalBoolean.leadsToCompose plusPastTense Γ h hNext

/-- Persistent past leads-to consequence. -/
def pastProgressConsequence {φ' φ ψ ψ' : PlusFormula}
    (hPre : PlusDerivationTree fc Γ (φ'.imp φ).allPast)
    (hPost : PlusDerivationTree fc Γ (ψ.imp ψ').allPast)
    (h : PlusDerivationTree fc Γ (φ.imp ψ.somePast).allPast) :
    PlusDerivationTree fc Γ (φ'.imp ψ'.somePast).allPast :=
  TemporalBoolean.progressConseq plusPastTense Γ hPre hPost h

/-- Persistent past finite-case composition. -/
def pastProgressCases {φ₁ φ₂ ψ : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (φ₁.imp ψ.somePast).allPast)
    (h₂ : PlusDerivationTree fc Γ (φ₂.imp ψ.somePast).allPast) :
    PlusDerivationTree fc Γ ((φ₁.or φ₂).imp ψ.somePast).allPast :=
  TemporalBoolean.progressDisj plusPastTense Γ h₁ h₂

end FormalSystem.PlusLanguage.ProofMode
