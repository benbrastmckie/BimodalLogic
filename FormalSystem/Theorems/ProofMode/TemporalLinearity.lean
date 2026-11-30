/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Temporal

/-!
# The linearity interface and the three-way case rules, proved once

Four rules open the three ordered cases that linearity licenses: two from a pair of
same-direction eventualities (`Fφ`/`Fψ`, `Pφ`/`Pψ`) and two from a pair of same-operator
Until/Since facts. Each is a three-way elimination whose conclusion is an arbitrary `χ`, so
every conclusion here names only the temporal operators of the premise pair -- the
conclusion-keyed purity test that files these rules in the Temporal family, in the shape
`Temporal.lean`'s `Scoped modus ponens` section already uses for `sometimesCases`. The
object-language implications in the premise list are what an elimination rule's cases always
are and do not make the statement Boolean-interacting.

The eventuality rule is ONE declaration at the two direction bundles, exactly as `DenseStep`'s
and `RTimeStep`'s rules are. The two strict rules are two declarations, and the reason is
recorded under `Association` below.

## Case order, as presented to the caller

Every rule names its three case premises `hTogether`, `hFirst`, `hSecond`, in that order:

| Premise | Eventuality shape | Until/Since shape |
| --- | --- | --- |
| `hTogether` | both witnesses together | the shared-witness disjunct |
| `hFirst` | the first witness is earlier | the first operand's event survives |
| `hSecond` | the second witness is earlier | the second operand's event survives |

This is CN's own disjunct order (`sub:Logic`), it is the order every field below fixes, and it is
the only order any caller sees.

## Association: why the strict halves are two fields and two rules

The four sources the two instance modules reach disagree on association as well as order:

| Cited declaration | Calculus | Disjunct order | Association |
| --- | --- | --- | --- |
| `LinearityDerived.tempLinearityLegacy` | TM | CN's | right: `A ∨ (B ∨ C)` |
| `LinearityDerived.tempLinearityPast` | TM | CN's | right |
| `Axiom.linear_until` | TM | CN's, verbatim | right |
| `ProofSystem.DerivedAxioms.linearSince` | TM | CN's | **left**: `(A ∨ B) ∨ C` |
| `PlusAxiom.temp_linearity` | TM⁺ | **TL's** | right |
| `PlusAxiom.temp_linearity_past` | TM⁺ | CN's | right |
| `PlusAxiom.linear_until` | TM⁺ | CN's, verbatim | right |
| `PlusAxiom.linear_since` | TM⁺ | CN's | **left** |

Both calculi's Since source is LEFT-associated and both their Until sources are right-associated,
so association splits by OPERATOR, not by language. `StrictLinearStepR` and `StrictLinearStepL`
below are consequently two field types rather than one, and the Since rule is `linearCasesL`
where the other three are `linearCasesR`. Re-associating one of them to collapse the pair would
cost a conversion in BOTH instances and move a field's axiom profile for no gain, where keeping
the two shapes costs nothing in either.

Order, by contrast, splits by LANGUAGE at exactly one field: `PlusAxiom.temp_linearity` is BX11,
the paper's TL verbatim, and is the one source in either calculus whose disjunct order is not
CN's. Its instance supplier composes two `Boolean.orRotate` steps to reach `LinearStep`'s CN
shape -- the same two rotations `LinearityDerived.tempLinearityLegacy` already applies to TM's
own TL. TL's order therefore never reaches a caller, in either system, and no rule below is
written twice.

`Axiom.linear_since` does not exist in TM. `ProofSystem.DerivedAxioms.linearSince` is TM's
carrier for linearity of Since; `PlusAxiom.linear_since` is a primitive in TM⁺ only.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The interface -/

/-- One temporal direction's eventuality-pair linearity, CN-ordered and right-associated.

Direction-symmetric and naming no second operator, so this is one structure at the two tense
halves and `Linear.evCases` below is one declaration at the two bundles. -/
structure LinearStep (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t : Tense L D) where
  /-- Two eventualities of this direction order their witnesses in one of CN's three ways. -/
  evLinearity : ∀ {fc : FrameClass} (φ ψ : L),
    D fc [] (HasImp.imp (Sig.and (t.ev φ) (t.ev ψ))
      (Sig.or (t.ev (Sig.and φ ψ))
        (Sig.or (t.ev (Sig.and φ (t.ev ψ))) (t.ev (Sig.and (t.ev φ) ψ)))))

/-- One strict operator's pair linearity, CN-ordered and RIGHT-associated: the Until shape in
both calculi.

All three disjuncts share CN's fixed guard `φ ∧ χ` and only the event varies. -/
structure StrictLinearStepR (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t : Tense L D) (s : StrictTense L D t) where
  /-- Two facts of this strict operator order their events in one of CN's three ways. -/
  strictLinearity : ∀ {fc : FrameClass} (φ ψ χ θ : L),
    D fc [] (HasImp.imp (Sig.and (s.op φ ψ) (s.op χ θ))
      (Sig.or (s.op (Sig.and φ χ) (Sig.and ψ θ))
        (Sig.or (s.op (Sig.and φ χ) (Sig.and ψ χ)) (s.op (Sig.and φ χ) (Sig.and φ θ)))))

/-- One strict operator's pair linearity, CN-ordered and LEFT-associated: the Since shape in both
calculi. The same three disjuncts in the same order as `StrictLinearStepR`, grouped the other
way, because that is how both calculi's Since source states them. -/
structure StrictLinearStepL (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t : Tense L D) (s : StrictTense L D t) where
  /-- Two facts of this strict operator order their events in one of CN's three ways. -/
  strictLinearity : ∀ {fc : FrameClass} (φ ψ χ θ : L),
    D fc [] (HasImp.imp (Sig.and (s.op φ ψ) (s.op χ θ))
      (Sig.or (Sig.or (s.op (Sig.and φ χ) (Sig.and ψ θ)) (s.op (Sig.and φ χ) (Sig.and ψ χ)))
        (s.op (Sig.and φ χ) (Sig.and φ θ))))

namespace Linear

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass} {t : Tense L D} {s : StrictTense L D t}

/-- Three-way ordered case analysis from two eventualities of one direction.

`Fφ`/`Fψ` at the future bundle and `Pφ`/`Pψ` at the past one, from this one proof. The field is
CN-ordered and right-associated, so `Temporal.linearCasesR` discharges the three cases against
the premises in the same order. -/
def evCases (ls : LinearStep L D t) {Γ : List L} {φ ψ χ : L}
    (h₁ : D fc Γ (t.ev φ)) (h₂ : D fc Γ (t.ev ψ))
    (hTogether : D fc Γ (HasImp.imp (t.ev (Sig.and φ ψ)) χ))
    (hFirst : D fc Γ (HasImp.imp (t.ev (Sig.and φ (t.ev ψ))) χ))
    (hSecond : D fc Γ (HasImp.imp (t.ev (Sig.and (t.ev φ) ψ)) χ)) : D fc Γ χ :=
  Temporal.linearCasesR Γ _ _ _ χ
    (Boolean.modusPonens (Boolean.closedIn Γ (ls.evLinearity φ ψ)) (Boolean.conjIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two facts of a right-associated strict operator: the
Until rule in both calculi. -/
def strictCasesR (ss : StrictLinearStepR L D t s) {Γ : List L} {φ ψ χ θ ρ : L}
    (h₁ : D fc Γ (s.op φ ψ)) (h₂ : D fc Γ (s.op χ θ))
    (hTogether : D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and ψ θ)) ρ))
    (hFirst : D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and ψ χ)) ρ))
    (hSecond : D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and φ θ)) ρ)) : D fc Γ ρ :=
  Temporal.linearCasesR Γ _ _ _ ρ
    (Boolean.modusPonens (Boolean.closedIn Γ (ss.strictLinearity φ ψ χ θ))
      (Boolean.conjIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two facts of a left-associated strict operator: the
Since rule in both calculi.

The mirror image of `strictCasesR`'s nesting -- `Temporal.linearCasesL` splits the left PAIR
from the third disjunct -- while the caller's premise order is identical, since this source's
disjunct order is CN's too. -/
def strictCasesL (ss : StrictLinearStepL L D t s) {Γ : List L} {φ ψ χ θ ρ : L}
    (h₁ : D fc Γ (s.op φ ψ)) (h₂ : D fc Γ (s.op χ θ))
    (hTogether : D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and ψ θ)) ρ))
    (hFirst : D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and ψ χ)) ρ))
    (hSecond : D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and φ θ)) ρ)) : D fc Γ ρ :=
  Temporal.linearCasesL Γ _ _ _ ρ
    (Boolean.modusPonens (Boolean.closedIn Γ (ss.strictLinearity φ ψ χ θ))
      (Boolean.conjIntro h₁ h₂))
    hTogether hFirst hSecond

end Rules

end Linear

/-! ## The linearity capability class -/

/-- Linearity capability: the two directions' eventuality linearity and the two strict
operators' pair linearity, over the goal's own `Temporal` instance.

A SIBLING of `Temporal`, not an extension, for the reason `TemporalAlways`, `TemporalDiscrete`,
`TemporalDense` and `TemporalRealTime` all record: a subclass would be a candidate for every
`[Temporal L D]` synthesis and would hand linearity's axiom cost to every tense rule. A calculus
whose time order is not linear supplies no instance, so a linearity tactic refuses through
instance ABSENCE rather than through a language comparison.

The two strict bundles are re-supplied non-optionally with their `rfl` agreements, exactly as
`TemporalDiscrete` and `TemporalRealTime` do, because `StrictLinearStepR`/`L` are indexed by a
`StrictTense` that `Temporal` carries only as an `Option`. -/
class TemporalLinear (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) [T : Temporal L D] where
  /-- The future direction's eventuality linearity. -/
  future : LinearStep L D (@Temporal.future L _ _ D T)
  /-- The past direction's eventuality linearity. -/
  past : LinearStep L D (@Temporal.past L _ _ D T)
  /-- The future direction's strict operator bundle. -/
  strictFuture : StrictTense L D (@Temporal.future L _ _ D T)
  /-- The past direction's strict operator bundle. -/
  strictPast : StrictTense L D (@Temporal.past L _ _ D T)
  /-- Until's pair linearity, right-associated. -/
  untilStep : StrictLinearStepR L D (@Temporal.future L _ _ D T) strictFuture
  /-- Since's pair linearity, left-associated. -/
  sinceStep : StrictLinearStepL L D (@Temporal.past L _ _ D T) strictPast
  /-- Agreement with `Temporal`'s own optional field: the bundle above IS the one the `Temporal`
  instance offers, not a second, possibly different one. `rfl` at both existing instances. -/
  futureAgrees : @Temporal.strictFuture L _ _ D T = some strictFuture
  /-- The past mirror of `futureAgrees`. -/
  pastAgrees : @Temporal.strictPast L _ _ D T = some strictPast

end FormalSystem.Theorems.ProofMode
