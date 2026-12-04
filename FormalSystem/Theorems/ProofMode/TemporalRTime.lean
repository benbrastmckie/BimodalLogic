/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Temporal

/-!
# The real-time interface and the real-time rules, proved once

Every rule in this module carries an explicit `FrameClass.RTime ≤ fc` hypothesis, so the frame
class is a suffix on the temporal family name. The four principles are CO (continuity), the two
Reynolds gap principles PU and its past mirror, and SEP (separation). PU and SEP are
Reynolds 1992, printed p.168.

## Why the bundle is split the way it is

Only ONE of the four principles is direction-symmetric, so only one lives in the per-direction
bundle:

* `gap` is in `RTimeStep`, parameterized by a direction and its strict operator. PU and its past
  mirror are the same schema at the two halves, so `gapRule` below is one declaration.
* `continuity` names `△` and BOTH directions at once — a past-universal claim, a future
  eventuality and an `△`-scoped step premise — so it is a field of the whole-language bundle.
* `separation` names the direction-definable operators of BOTH halves in one conclusion, so it
  too is a whole-language field. There is no past mirror of SEP to state.

`kOf` is the direction-definable operator `K⁺`/`K⁻` read off a strict bundle, so the two are one
abbreviation rather than two fields.

**Purity exception, stated rather than hidden.** `gapRule`'s conclusion names `or` and `neg`, and
`separation`'s names `and`, so a conclusion-keyed reading of the architecture's purity rule would
push both into a Temporal-Boolean interaction module. They are filed here instead because the
architecture's frame-class table files PU and SEP at `TemporalRTime`: the Boolean connectives are
internal to the source axioms' own statements, not an interaction this module introduces.
`scripts/check-module-invariants.sh` C38 names exactly `ModalTemporalBoolean.lean` and
`PlusModalTemporalBoolean.lean` in its scope; it does not reach this file and must not be widened
to it.

**A naming warning carried from the source docstrings.** The gap principle is *not* the integer
well-ordering Prior axiom at `FrameClass.ZTime`, which `TemporalZTime.lean`'s `firstFailure`
field carries; and `kOf` is the `K⁺`/`K⁻` of the signature, not any similarly spelled helper.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The interface -/

/-- The direction-definable operator of a strict bundle: `K⁺` at Until and `K⁻` at Since.

An abbreviation rather than a field, because it IS the signature's definition in both existing
languages: `K⁺φ` is `¬(¬φ U ⊤)` and `K⁻φ` is `¬(¬φ S ⊤)`, one shape at the two operators. -/
abbrev kOf {L : Type} [HasBot L] [HasImp L]
    {D : FrameClass → List L → L → Type} {t : Tense L D}
    (s : StrictTense L D t) (ψ : L) : L :=
  Sig.neg (s.op (Sig.neg ψ) Sig.top)

/-- One temporal direction's real-time data: the Reynolds gap principle for that direction,
gated. The one real-time principle that IS direction-symmetric. -/
structure RTimeStep (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t : Tense L D) (s : StrictTense L D t) where
  /-- The Reynolds gap principle: an unbounded `φ`-segment with a gap in this direction has a
  definable endpoint. -/
  gap : ∀ {fc : FrameClass}, FrameClass.RTime ≤ fc → ∀ (φ : L),
    D fc [] (HasImp.imp (Sig.and (s.op φ Sig.top) (t.ev (Sig.neg φ)))
      (s.op φ (Sig.or (Sig.neg φ) (kOf s (Sig.neg φ)))))

/-- A language's real-time data: the two directions' gap principles, plus the two principles that
name both directions at once and so have no per-direction form. -/
structure RTime (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (f p : Tense L D)
    (sf : StrictTense L D f) (sp : StrictTense L D p) (a : Always L D f p) where
  /-- The future direction's gap principle. -/
  future : RTimeStep L D f sf
  /-- The past direction's gap principle. -/
  past : RTimeStep L D p sp
  /-- CO: an `△`-scoped step premise carries a past-universal claim to a future-universal one. -/
  continuity : ∀ {fc : FrameClass}, FrameClass.RTime ≤ fc → ∀ (φ : L),
    D fc [] (HasImp.imp (a.all (HasImp.imp (p.all φ) (f.ev (p.all φ))))
      (HasImp.imp (p.all φ) (f.all φ)))
  /-- SEP: a `K⁺`-claim with no last `φ`-point separates into `K⁺` and `K⁻`. -/
  separation : ∀ {fc : FrameClass}, FrameClass.RTime ≤ fc → ∀ (φ : L),
    D fc [] (HasImp.imp
      (Sig.and (kOf sf φ) (Sig.neg (kOf sf (Sig.and φ (sf.op (Sig.neg φ) φ)))))
      (kOf sf (Sig.and (kOf sf φ) (kOf sp φ))))

namespace RTime

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}
  {t f p : Tense L D} {s : StrictTense L D t}
  {sf : StrictTense L D f} {sp : StrictTense L D p} {a : Always L D f p}

/-- The Reynolds gap principle as a contextual rule: an unbounded `φ`-segment with a gap in this
direction has a definable endpoint. PU at the future bundle and its past mirror at the past one,
from this one proof. -/
def gapRule (rs : RTimeStep L D t s) (hFrame : FrameClass.RTime ≤ fc) (Γ : List L) {φ : L}
    (hFact : D fc Γ (s.op φ Sig.top)) (hGap : D fc Γ (t.ev (Sig.neg φ))) :
    D fc Γ (s.op φ (Sig.or (Sig.neg φ) (kOf s (Sig.neg φ)))) :=
  Boolean.modusPonens (Boolean.closedIn Γ (rs.gap hFrame φ)) (Boolean.conjIntro hFact hGap)

/-- CO as a contextual rule: the `△`-scoped step premise and a past-universal claim give the
future-universal claim. -/
def continuityRule (rt : RTime L D f p sf sp a) (hFrame : FrameClass.RTime ≤ fc) (Γ : List L)
    {φ : L} (hStep : D fc Γ (a.all (HasImp.imp (p.all φ) (f.ev (p.all φ)))))
    (hPast : D fc Γ (p.all φ)) : D fc Γ (f.all φ) :=
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (rt.continuity hFrame φ)) hStep) hPast

/-- SEP as a contextual rule: a `K⁺`-claim with no last `φ`-point separates into `K⁺` and `K⁻`. -/
def separationRule (rt : RTime L D f p sf sp a) (hFrame : FrameClass.RTime ≤ fc) (Γ : List L)
    {φ : L} (hNow : D fc Γ (kOf sf φ))
    (hNoLast : D fc Γ (Sig.neg (kOf sf (Sig.and φ (sf.op (Sig.neg φ) φ))))) :
    D fc Γ (kOf sf (Sig.and (kOf sf φ) (kOf sp φ))) :=
  Boolean.modusPonens (Boolean.closedIn Γ (rt.separation hFrame φ))
    (Boolean.conjIntro hNow hNoLast)

end Rules

end RTime

/-! ## The real-time capability class -/

/-- Real-time capability: the language's whole `RTime` bundle over the goal's own `Temporal` and
`TemporalAlways` instances, plus the two strict bundles the bundle is indexed by.

A SIBLING of `Temporal`, not an extension, for the reason `TemporalAlways` and `TemporalDiscrete`
both record: a subclass would be a candidate for every `[Temporal L D]` synthesis and would hand
the real-time data's axiom cost to every tense rule. A calculus with no real-time data supplies
no instance, so a real-time tactic refuses through instance ABSENCE rather than through a
language comparison.

Two shape obligations distinguish it from `TemporalDense`, which needs neither. `RTime` is
indexed by the two `StrictTense` bundles, which `Temporal` carries only as `Option`s, so this
class re-supplies them non-optionally with their `rfl` agreements exactly as `TemporalDiscrete`
does. And `RTime` is additionally indexed by the `Always` bundle, which since the `TemporalAlways`
split is no longer a `Temporal` field, so this class takes the `TemporalAlways` instance as a
parameter alongside `Temporal` and indexes `rtime` by `TA.always`. -/
class TemporalRealTime (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) [T : Temporal L D]
    [TA : @TemporalAlways L _ _ D T] where
  /-- The future direction's strict operator bundle. -/
  strictFuture : StrictTense L D (@Temporal.future L _ _ D T)
  /-- The past direction's strict operator bundle. -/
  strictPast : StrictTense L D (@Temporal.past L _ _ D T)
  /-- The language's real-time data: the two gap principles, CO and SEP. -/
  rtime : RTime L D (@Temporal.future L _ _ D T) (@Temporal.past L _ _ D T)
    strictFuture strictPast (@TemporalAlways.always L _ _ D T TA)
  /-- Agreement with `Temporal`'s own optional field: the bundle above IS the one the `Temporal`
  instance offers, not a second, possibly different one. `rfl` at both existing instances. -/
  futureAgrees : @Temporal.strictFuture L _ _ D T = some strictFuture
  /-- The past mirror of `futureAgrees`. -/
  pastAgrees : @Temporal.strictPast L _ _ D T = some strictPast

end FormalSystem.Theorems.ProofMode
