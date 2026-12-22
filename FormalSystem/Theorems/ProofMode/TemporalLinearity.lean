/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Temporal

/-!
# The linearity interface

Four rules open the three ordered cases that linearity licenses: two from a pair of
same-direction eventualities (`Fφ`/`Fψ`, `Pφ`/`Pψ`) and two from a pair of same-operator
Until/Since facts. Each is a three-way elimination whose conclusion is an arbitrary `χ`, so
every conclusion names only the temporal operators of the premise pair -- the conclusion-keyed
purity test that files these rules in the Temporal family, in the shape `Temporal.lean`'s
`Scoped modus ponens` section already uses for `sometimesCases`. The object-language
implications in the premise list are what an elimination rule's cases always are and do not
make the statement Boolean-interacting.

This module holds the INTERFACE only. Each calculus's own instance module supplies the four
fields from its own existing declaration, and each of those bodies is where its own source's
disjunct order and association are absorbed.

## Why no rotation lemma, and no fixed disjunct order

An elimination rule's premise list order is free, and the tree already relied on that before
this interface existed. Each per-language body names its premises in CN's order -- `hTogether`,
`hFirst`, `hSecond` -- and passes them to its single `Temporal.linearCasesR` (or `linearCasesL`)
application in whatever order its own source's disjuncts run. TM⁺'s future body is the one place
either calculus consumes TL's order, and it does so by argument order alone, passing
`hSecond hTogether hFirst`; TL's order therefore never reaches a caller, in either calculus, and
nothing downstream can observe which axiom order a body consumed.

Two consequences for the field types below. No field fixes a disjunct order, so no permutation
or rotation lemma is needed anywhere. And the association difference -- both calculi's Since
source is LEFT-associated where their Until source is right-associated -- is absorbed inside each
body's choice of `linearCasesL` over `linearCasesR`, so it does not surface at a field type
either: `StrictLinearityRule` is one shape at both strict operators.

## Case order, as presented to the caller

| Premise | Eventuality shape | Until/Since shape |
| --- | --- | --- |
| `hTogether` | both witnesses together | the shared-witness disjunct |
| `hFirst` | the first witness is earlier | the first operand's event survives |
| `hSecond` | the second witness is earlier | the second operand's event survives |

This is CN's own disjunct order (`sub:Logic`), and it is the only order any caller sees. The
four TM and the four TM⁺ declarations agree on it position for position, which is what makes
each field satisfiable by the existing declaration verbatim.

## Disjunct order and association of the eight cited sources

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

`LinearityDerived.tempLinearity` -- the paper's TL verbatim -- is cited by neither calculus's
body: `tempLinearityLegacy` is the CN-ordered declaration of the same TM schema. (`Legacy`
records that this was the schema's former statement, not that it is superseded.)
`Axiom.linear_since` does not exist in TM; `ProofSystem.DerivedAxioms.linearSince` is TM's
carrier for linearity of Since, and `PlusAxiom.linear_since` is a primitive in TM⁺ only.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The field shapes -/

/-- The shape of one direction's eventuality-pair linearity rule: two eventualities of that
direction and the three ordered cases they license, in CN's order, giving an arbitrary `χ`.

The future and the past field are this one shape at the two `Temporal` direction bundles, so
neither needs a strict bundle. -/
abbrev EvLinearityRule (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t : Tense L D) : Type :=
  ∀ {fc : FrameClass} {Γ : List L} {φ ψ χ : L},
    D fc Γ (t.ev φ) → D fc Γ (t.ev ψ) →
    D fc Γ (HasImp.imp (t.ev (Sig.and φ ψ)) χ) →
    D fc Γ (HasImp.imp (t.ev (Sig.and φ (t.ev ψ))) χ) →
    D fc Γ (HasImp.imp (t.ev (Sig.and (t.ev φ) ψ)) χ) →
    D fc Γ χ

/-- The shape of one strict operator's pair-linearity rule: two facts of that operator and the
three ordered cases they license, all three sharing CN's fixed guard `φ ∧ χ` while only the event
varies.

ONE shape at Until and at Since. The two sources disagree on association in both calculi, but
that difference is absorbed inside each body's choice of `linearCasesL` over `linearCasesR` and
never reaches this type. -/
abbrev StrictLinearityRule (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) {t : Tense L D} (s : StrictTense L D t) : Type :=
  ∀ {fc : FrameClass} {Γ : List L} {φ ψ χ θ ρ : L},
    D fc Γ (s.op φ ψ) → D fc Γ (s.op χ θ) →
    D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and ψ θ)) ρ) →
    D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and ψ χ)) ρ) →
    D fc Γ (HasImp.imp (s.op (Sig.and φ χ) (Sig.and φ θ)) ρ) →
    D fc Γ ρ

/-! ## The linearity capability class -/

/-- Linearity capability: the two directions' eventuality case rules and the two strict
operators' pair case rules, over the goal's own `Temporal` instance.

A SIBLING of `Temporal`, not an extension, for the reason `TemporalAlways`, `TemporalDiscrete`,
`TemporalDense` and `TemporalRealTime` all record: a subclass would be a candidate for every
`[Temporal L D]` synthesis and would hand linearity's axiom cost to every tense rule. A calculus
whose time order is not linear supplies no instance, so a linearity tactic refuses through
instance ABSENCE rather than through a language comparison.

The two strict bundles are re-supplied in non-optional position with their `rfl` agreements,
exactly as `TemporalDiscrete` does, because the Until and Since field types are stated over a
`StrictTense` that `Temporal` holds only as an `Option` and no field can be typed by unwrapping
an `Option` inside a type. The future and past fields need no bundle at all. -/
class TemporalLinear (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) [T : Temporal L D] where
  /-- The future direction's strict operator bundle. -/
  strictFuture : StrictTense L D (@Temporal.future L _ _ D T)
  /-- The past direction's strict operator bundle. -/
  strictPast : StrictTense L D (@Temporal.past L _ _ D T)
  /-- Three-way ordered case analysis from two future eventualities. -/
  futureCases : EvLinearityRule L D (@Temporal.future L _ _ D T)
  /-- The past mirror of `futureCases`. -/
  pastCases : EvLinearityRule L D (@Temporal.past L _ _ D T)
  /-- Three-way ordered case analysis from two Until facts. -/
  untilCases : StrictLinearityRule L D strictFuture
  /-- Three-way ordered case analysis from two Since facts. -/
  sinceCases : StrictLinearityRule L D strictPast
  /-- Agreement with `Temporal`'s own optional field: the bundle above IS the one the `Temporal`
  instance offers, not a second, possibly different one. `rfl` at both existing instances. -/
  futureAgrees : @Temporal.strictFuture L _ _ D T = some strictFuture
  /-- The past mirror of `futureAgrees`. -/
  pastAgrees : @Temporal.strictPast L _ _ D T = some strictPast

end FormalSystem.Theorems.ProofMode
