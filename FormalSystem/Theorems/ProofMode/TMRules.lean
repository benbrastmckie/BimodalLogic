/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.GeneralizedNecessitation
import FormalSystem.Theorems.Propositional.Reasoning

/-!
# Calculus plumbing for the TM proof mode

TM's own instance-field suppliers, mirroring `FormalSystem/Theorems/ProofMode/PlusRules.lean`
for TM⁺. Nothing here is generic: every declaration names `DerivationTree` and exists so that
the `Boolean` interface class in `FormalSystem/Theorems/ProofMode/Boolean.lean` can be
instantiated at TM without the family modules carrying concrete plumbing.

Context substitution replaces each source assumption by an opaque derivation in the destination
context, so modal and temporal scope changes can consume exported guarantees without unfolding
their proof bodies. The two derivation-environment constructors are the nil and cons cases a
scope change walks. No model truth or completeness is used.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.Combinators

variable {fc : FrameClass}

/-- Substitute derivations for all assumptions of a native TM derivation. -/
def substContext {Γ Δ : Context} {φ : Formula} (d : DerivationTree fc Δ φ) :
    (∀ ψ, ψ ∈ Δ → DerivationTree fc Γ ψ) → DerivationTree fc Γ φ :=
  match d with
  | .axiom _ φ ax hfc => fun _ => .axiom Γ φ ax hfc
  | .assumption _ φ hφ => fun hs => hs φ hφ
  | .modus_ponens _ _ _ d₁ d₂ => fun hs =>
      ctxMp (substContext d₁ hs) (substContext d₂ hs)
  | .necessitation φ d => fun _ => thmIn (.necessitation φ d)
  | .temporal_necessitation φ d => fun _ => thmIn (.temporal_necessitation φ d)
  | .time_reflection φ d => fun _ => thmIn (.time_reflection φ d)
  | .weakening _ _ _ d h => fun hs => substContext d (fun ψ hψ => hs ψ (h hψ))

/-- The derivation environment for an empty source context. -/
def nilContextProofs (Γ : Context) : ∀ ψ, ψ ∈ ([] : Context) → DerivationTree fc Γ ψ :=
  fun _ h => False.elim (List.not_mem_nil h)

/-- Extend a derivation environment by one established assumption. -/
def consContextProofs {Γ Δ : Context} {A : Formula} (hA : DerivationTree fc Γ A)
    (hs : ∀ ψ, ψ ∈ Δ → DerivationTree fc Γ ψ) :
    ∀ ψ, ψ ∈ A :: Δ → DerivationTree fc Γ ψ := fun ψ hψ =>
  if h : ψ = A then h.symm ▸ hA
  else hs ψ ((List.mem_cons.mp hψ).resolve_left h)

end FormalSystem.Theorems.ProofMode
