/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Temporal

/-!
# The dense-time interface and the dense-frame rule, proved once

Every rule in this module carries an explicit `FrameClass.Dense ≤ fc` hypothesis, so the frame
class is a suffix on the temporal family name. The hypothesis is the one DN itself requires; no
rule here is available at a frame class that does not dominate `FrameClass.Dense`.

`DenseStep` is the smallest frame-class bundle in the proof mode: one direction, one schema.
Density is direction-symmetric and names no second operator, so `DenseStep` is parameterized by
a `Tense` alone — it needs neither the direction's strict bundle nor the opposite direction,
unlike `TemporalZTime.lean`'s `DiscreteStep`. The future and the past rule are consequently the
SAME declaration at the two bundles, and the past mirror is no longer a separate schema derived
by time reflection at the rule layer: reflection does that work once, per FIELD, in each
language's own instance module.

This module is pure in the architecture's sense: the conclusion names no Boolean-family
connective.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The interface -/

/-- One temporal direction's dense-time data: DN for that direction, gated.

A single field, and deliberately so. Splitting it per language or per direction is what the
interface exists to stop: `allCollapse` below is the only rule it serves, and that rule is one
declaration reaching both halves. -/
structure DenseStep (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t : Tense L D) where
  /-- DN: a doubly universal claim of this direction is already universal. -/
  density : ∀ {fc : FrameClass}, FrameClass.Dense ≤ fc → ∀ (φ : L),
    D fc [] (HasImp.imp (t.all (t.all φ)) (t.all φ))

namespace Dense

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass} {t : Tense L D}

/-- DN as a contextual rule: a doubly universal claim of a direction is already universal.

`G G φ → G φ` at the future bundle and `H H φ → H φ` at the past one, from this one proof. -/
def allCollapse (ds : DenseStep L D t) (hFrame : FrameClass.Dense ≤ fc) (Γ : List L) {φ : L}
    (h : D fc Γ (t.all (t.all φ))) : D fc Γ (t.all φ) :=
  Boolean.modusPonens (Boolean.closedIn Γ (ds.density hFrame φ)) h

end Rules

end Dense

/-! ## The dense-time capability class -/

/-- Dense-time capability: the two directions' `DenseStep` bundles over the goal's own `Temporal`
instance.

A SIBLING of `Temporal`, not an extension, for the reason `TemporalAlways` records: a subclass
would be a candidate for every `[Temporal L D]` synthesis and would hand the dense data's axiom
cost to every tense rule. A calculus with no dense-time data supplies no instance, so a dense
tactic refuses through instance ABSENCE rather than through a language comparison, which is the
same refusal mechanism `TemporalDiscrete` uses. -/
class TemporalDense (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) [T : Temporal L D] where
  /-- The future direction's dense data. -/
  future : DenseStep L D (@Temporal.future L _ _ D T)
  /-- The past direction's dense data. -/
  past : DenseStep L D (@Temporal.past L _ _ D T)

end FormalSystem.Theorems.ProofMode
