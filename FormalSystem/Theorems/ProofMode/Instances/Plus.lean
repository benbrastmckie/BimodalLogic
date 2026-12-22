/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.ModalBoolean
import FormalSystem.Theorems.ProofMode.TemporalBoolean
import FormalSystem.Theorems.ProofMode.TemporalZTime
import FormalSystem.Theorems.ProofMode.TemporalDense
import FormalSystem.Theorems.ProofMode.TemporalRTime
import FormalSystem.Theorems.ProofMode.TemporalLinearity
import FormalSystem.Theorems.ProofMode.PlusRules
import FormalSystem.Theorems.DiscreteUnfolding
import FormalSystem.Theorems.LinearityDerived
import FormalSystem.Theorems.DedekindDerived

/-!
# TM⁺ as an instance of the proof-mode interface

TM⁺'s instances of the interface classes. Every field is filled by a declaration that already
exists in the TM⁺ calculus, native wherever a native derivation exists and transferred by
`ofTMSubst` only where TM⁺ has no native derivation of its own to offer. The field-supply
policy is what fixes each language's axiom profile, so a field moved from transfer to native
is recorded rather than left to be discovered by a pinned row going green.

No rule is stated here. A further language adds its own module beside this one and changes
neither this file nor any family module.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.PlusLanguage FormalSystem.PlusLanguage.ProofMode

variable {fc : FrameClass}

/-- Substitute the two ordered TM⁺ arguments of a transferred binary schema. -/
private def plusAssignTwo (A B : PlusFormula) (p : Atom) : PlusFormula :=
  if p.freshIndex == some 0 then A else B

/-- Supply the TM⁺ arguments for the THREE fresh atoms of a transferred schema. -/
private def plusAssignThree (A B C : PlusFormula) (p : Atom) : PlusFormula :=
  match p.freshIndex with
  | some 0 => A
  | some 1 => B
  | _ => C

/-- Closed transitivity of TM⁺ implication, by `prop_k` and `prop_s` at the two premises. -/
private def plusImpTrans {A B C : PlusFormula}
    (h₁ : PlusDerivationTree fc [] (A.imp B)) (h₂ : PlusDerivationTree fc [] (B.imp C)) :
    PlusDerivationTree fc [] (A.imp C) :=
  .modus_ponens [] _ _
    (.modus_ponens [] _ _ (.axiom [] _ (.prop_k A B C) (FrameClass.base_le fc))
      (.modus_ponens [] _ _ (.axiom [] _ (.prop_s (B.imp C) A) (FrameClass.base_le fc)) h₂))
    h₁

/-- TM⁺'s Boolean-family instance.

Native: assumption, modus ponens, weakening, frame lifting and context substitution, each a
`PlusDerivationTree` operation built by structural recursion. Transferred: the two negation
schemata, which TM⁺ has no native derivation of — `ofTMSubst` reads the proved TM schema at an
opaque TM⁺ argument. The deduction theorem and disjunction elimination are supplied by the
`BooleanTransform` instance below, not here. -/
instance instBooleanPlus : Boolean PlusFormula PlusDerivationTree where
  languageName := "TM⁺"
  assumption Γ A h := .assumption Γ A h
  modusPonens hAB hA := ctxMp hAB hA
  weakening d h := weaken d h
  liftFrame h d := d.lift h
  substContext d hs := PlusLanguage.ProofMode.substContext d hs
  pairing A B := PlusLanguage.ProofMode.pairing A B
  doubleNegation A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.Propositional.doubleNegation (TemporalSchema.atom 0))
  notNotIntro A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.Combinators.notNotIntro (TemporalSchema.atom 0))
  contraposeImp A B := .ofTMSubst (plusAssignTwo A B)
    (FormalSystem.Theorems.Propositional.contraposeImp
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  impRefl A := PlusLanguage.ProofMode.identity A
  impTrans h₁ h₂ := plusImpTrans h₁ h₂
  impPost A B C := .ofTMSubst (plusAssignThree A B C)
    (FormalSystem.Theorems.Combinators.bCombinator
      (A := TemporalSchema.atom 2) (B := TemporalSchema.atom 0) (C := TemporalSchema.atom 1))
  impCompose A B C := .ofTMSubst (plusAssignThree A B C)
    (FormalSystem.Theorems.Combinators.mp
      (FormalSystem.Theorems.Combinators.bCombinator (A := TemporalSchema.atom 0)
        (B := TemporalSchema.atom 1) (C := TemporalSchema.atom 2))
      FormalSystem.Theorems.Combinators.theoremFlip)

/-- TM⁺'s derivation-transforming capability, kept out of the Boolean instance for the same
reason as TM's: these two are the classical suppliers at TM, and the split is what keeps
`Boolean`-only rules off the classical axioms. Both are native `PlusDerivationTree`
operations here. -/
instance instBooleanTransformPlus : BooleanTransform PlusFormula PlusDerivationTree where
  deduction Γ A B d := deductionTheorem Γ A B d
  orElim Γ A B C hOr hAC hBC := PlusLanguage.ProofMode.orElim Γ A B C hOr hAC hBC

/-- TM⁺'s conjunction-elimination capability, kept out of the Boolean instance for the measured
reason recorded on `ConjElim`: these two transfers are TM⁺'s only Boolean-family suppliers that
reach `Classical.choice`. -/
instance instConjElimPlus : ConjElim PlusFormula PlusDerivationTree where
  lceImp A B := PlusLanguage.ProofMode.lceImp A B
  rceImp A B := PlusLanguage.ProofMode.rceImp A B

/-! ## The Modal family

TM⁺ has two necessity operators, so it supplies the stability bundle. Both are `Necessity`
values of the same shape, which is what lets one proof of each S5 rule serve both.
-/

/-- TM⁺'s `□`. 4 is the primitive `modal_4`; 5 is the TM schema transferred by substitution,
TM⁺ having no native 5 of its own to re-derive from. -/
def plusBoxNecessity : Necessity PlusFormula PlusDerivationTree where
  operator := PlusFormula.box
  dist A B := .axiom [] _ (.modal_k_dist A B) (FrameClass.base_le _)
  nec A h := .necessitation A h
  t A := .axiom [] _ (.modal_t A) (FrameClass.base_le _)
  four A := .axiom [] _ (.modal_4 A) (FrameClass.base_le _)
  five A := .ofTMSubst (fun _ => A) (Congruence.diamond5 (TemporalSchema.atom 0))

/-- TM⁺'s `⨀`, native throughout: `stab_k`, derived `stabNecessitation`, `stab_t`, `stab_4`
and `stab_5` are all TM⁺'s own. -/
def plusStabNecessity : Necessity PlusFormula PlusDerivationTree where
  operator := PlusFormula.stab
  dist A B := .axiom [] _ (.stab_k A B) (FrameClass.base_le _)
  nec _ h := stabNecessitation h
  t A := .axiom [] _ (.stab_t A) (FrameClass.base_le _)
  four A := .axiom [] _ (.stab_4 A) (FrameClass.base_le _)
  five A := .axiom [] _ (.stab_5 A) (FrameClass.base_le _)

/-- TM⁺'s stability bundle: `⊡`'s own necessity data together with `⊢ □A → ⊡A`, the inclusion a
language carrying both operators provides. -/
def plusStabilityBundle : Stability PlusFormula PlusDerivationTree PlusFormula.box where
  necessity := plusStabNecessity
  fromBox A := .axiom [] _ (.box_stab A) (FrameClass.base_le _)

/-- TM⁺'s Modal-family instance, with the stability bundle a language carrying both operators
provides. -/
instance instModalPlus : Modal PlusFormula PlusDerivationTree where
  toBoolean := instBooleanPlus
  box := plusBoxNecessity
  stability := some plusStabilityBundle

/-! ## The Temporal family

The field-supply policy, stated per group rather than left to be discovered:

* **Native**: both directions' necessitation and K distribution, both monotonicity schemata of
  each direction (`right_mono_until`/`right_mono_since` and `left_mono_until_G`/
  `left_mono_since_H` are TM⁺ primitives), reflection's closed rule and its identity
  distribution, and every member of the `△`/`▽` bundle.
* **Transferred** by `ofTMSubst`, TM⁺ having no native derivation to re-derive from: temporal 4
  in each direction, the eventual-bind schema in each direction, and the two strict
  introduction rules.

Both eventuality-monotonicity fields read their primitive at `⊤` as the guard, which is exactly
how `F` is defined over Until.
-/

/-- TM⁺'s future half. -/
def plusFutureTense : Tense PlusFormula PlusDerivationTree where
  all := PlusFormula.allFuture
  ev := PlusFormula.someFuture
  nec A h := .temporal_necessitation A h
  dist A B := PlusLanguage.ProofMode.gDistribution A B
  four A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.gTransitivity (TemporalSchema.atom 0))
  mono A B := .axiom [] _ (.right_mono_until A B PlusFormula.top) (FrameClass.base_le _)
  bind A B := .ofTMSubst (plusAssignTwo A B)
    (FormalSystem.Theorems.TemporalDerived.futureBindRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))

/-- TM⁺'s past half. -/
def plusPastTense : Tense PlusFormula PlusDerivationTree where
  all := PlusFormula.allPast
  ev := PlusFormula.somePast
  nec A h := PlusLanguage.ProofMode.pastNecessitation A h
  dist A B := PlusLanguage.ProofMode.hDistribution A B
  four A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.TemporalDerived.hTransitivity (TemporalSchema.atom 0))
  mono A B := .axiom [] _ (.right_mono_since A B PlusFormula.top) (FrameClass.base_le _)
  bind A B := .ofTMSubst (plusAssignTwo A B)
    (FormalSystem.Theorems.TemporalDerived.pastBindRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))

/-- TM⁺'s time reflection, native throughout: the calculus has its own reflection rule and its
reflection commutes with implication definitionally, so the distribution field is the identity
schema. -/
def plusReflection : Reflection PlusFormula PlusDerivationTree where
  map := PlusFormula.reflectTime
  closed A h := .time_reflection A h
  dist A B := PlusLanguage.ProofMode.identity (A.reflectTime.imp B.reflectTime)
  involution A := PlusFormula.reflect_time_involution A

/-- TM⁺'s Until, guard first. Both monotonicity fields are primitives; introduction is
transferred. -/
def plusUntil : StrictTense PlusFormula PlusDerivationTree plusFutureTense where
  op := PlusFormula.untl
  monoGuard g g' e := .axiom [] _ (.left_mono_until_G g g' e) (FrameClass.base_le _)
  monoEvent e e' g := .axiom [] _ (.right_mono_until e e' g) (FrameClass.base_le _)
  introRule g e := .ofTMSubst (plusAssignTwo g e)
    (FormalSystem.Theorems.TemporalDerived.untilIntroRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))

/-- TM⁺'s Since, guard first. -/
def plusSince : StrictTense PlusFormula PlusDerivationTree plusPastTense where
  op := PlusFormula.snce
  monoGuard g g' e := .axiom [] _ (.left_mono_since_H g g' e) (FrameClass.base_le _)
  monoEvent e e' g := .axiom [] _ (.right_mono_since e e' g) (FrameClass.base_le _)
  introRule g e := .ofTMSubst (plusAssignTwo g e)
    (FormalSystem.Theorems.TemporalDerived.sinceIntroRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))

/-- TM⁺'s `△` and `▽`, native throughout. -/
def plusAlways : Always PlusFormula PlusDerivationTree plusFutureTense plusPastTense where
  all := PlusFormula.always
  ev := PlusFormula.sometimes
  nec _ h := PlusLanguage.ProofMode.alwaysNecessitation _ h
  dist A B := PlusLanguage.ProofMode.alwaysKDist A B
  toPast A := PlusLanguage.ProofMode.alwaysImpAllPast A
  toPresent A := PlusLanguage.ProofMode.alwaysToPresent A
  toFuture A := PlusLanguage.ProofMode.alwaysImpAllFuture A
  fromPresent A := PlusLanguage.ProofMode.presentToSometimes A
  fromPast A := PlusLanguage.ProofMode.pastToSometimes A
  fromFuture A := PlusLanguage.ProofMode.futureToSometimes A
  toOr A := PlusLanguage.ProofMode.sometimesToOr A

/-- TM⁺'s Temporal-family instance. -/
instance instTemporalPlus : Temporal PlusFormula PlusDerivationTree where
  toBoolean := instBooleanPlus
  future := plusFutureTense
  past := plusPastTense
  reflection := plusReflection
  strictFuture := some plusUntil
  strictPast := some plusSince

/-- TM⁺'s `△`/`▽` capability instance, split from `instTemporalPlus` for the reason
`TemporalAlways`'s own docstring records. -/
instance instTemporalAlwaysPlus : TemporalAlways PlusFormula PlusDerivationTree where
  always := plusAlways

/-! ## The two single-family-with-Boolean interactions -/

/-- TM⁺'s ModalBoolean instance. The interaction adds no field, so this is the Modal instance
read at the interaction. -/
instance instModalBooleanPlus : ModalBoolean PlusFormula PlusDerivationTree where
  toModal := instModalPlus

/-- TM⁺'s two connecting schemata, both primitives: BX4 and BX4'. -/
def plusConnect : Connect PlusFormula PlusDerivationTree plusFutureTense plusPastTense where
  toPastEv A := .axiom [] _ (.connect_future A) (FrameClass.base_le _)
  toFutureEv A := .axiom [] _ (.connect_past A) (FrameClass.base_le _)

/-- TM⁺'s TemporalBoolean instance. -/
instance instTemporalBooleanPlus : TemporalBoolean PlusFormula PlusDerivationTree where
  toTemporal := instTemporalPlus
  connect := plusConnect

/-! ## The ModalTemporalBoolean interaction

TM⁺'s `□` crossing. TF has no native TM⁺ derivation and is transferred; TR is its time
reflection by the calculus's own rule; the `△` crossing recombines the two natively with the
identity at the present point; MF is the `modal_future` primitive.
-/

/-- TF in TM⁺: `⊢ □φ → G□φ`, transferred from the TM schema at an opaque TM⁺ argument. -/
def plusTemporalFuture (P : PlusFormula) :
    PlusDerivationTree fc [] (P.box.imp P.box.allFuture) :=
  .ofTMSubst (fun _ => P)
    (FormalSystem.Theorems.Combinators.temporalFutureDerived (TemporalSchema.atom 0))

/-- TR in TM⁺, the time reflection of TF: `⊢ □φ → H□φ`. -/
def plusTemporalPast (P : PlusFormula) :
    PlusDerivationTree fc [] (P.box.imp P.box.allPast) := by
  have tf : PlusDerivationTree fc [] (P.reflectTime.box.imp P.reflectTime.box.allFuture) :=
    plusTemporalFuture P.reflectTime
  have td : PlusDerivationTree fc []
      ((P.reflectTime.box.imp P.reflectTime.box.allFuture).reflectTime) :=
    PlusDerivationTree.time_reflection _ tf
  simp only [PlusFormula.reflectTime, PlusFormula.reflect_time_all_future,
    PlusFormula.reflect_time_involution] at td
  exact td

/-- `⊢ □P → △□P` in TM⁺, native: `△X = HX ∧ (X ∧ GX)`, so the three conjuncts are TR, the
premise itself — `△`'s middle conjunct is `□P`, so no modal T step is involved — and TF,
recombined by `PlusRules.andIntro`. The statement is none of the perpetuity principles. -/
def plusBoxAlways (P : PlusFormula) :
    PlusDerivationTree fc [] (P.box.imp P.box.always) :=
  deductionTheorem [] P.box P.box.always
    (andIntro (ctxMp (thmIn (plusTemporalPast P)) (.assumption _ _ List.mem_cons_self))
      (andIntro (.assumption _ _ List.mem_cons_self)
        (ctxMp (thmIn (plusTemporalFuture P)) (.assumption _ _ List.mem_cons_self))))

/-- TM⁺'s `□` crossing into the temporal scopes. -/
def plusBoxCrossing : Crossing PlusFormula PlusDerivationTree plusBoxNecessity
    plusFutureTense plusPastTense plusAlways where
  intoFuture A := plusTemporalFuture A
  intoPast A := plusTemporalPast A
  intoAlways A := plusBoxAlways A
  underFuture A := .axiom [] _ (.modal_future A) (FrameClass.base_le _)

/-- TM⁺'s ModalTemporalBoolean instance, the `□` section. The `⊡` section is unreachable at TM⁺
too: TM⁺ has the stability operator but no `⊡`-into-temporal-scope schema, so it supplies no
second `Crossing` and the rules over one are unreachable at it — instance absence, not an
elaborator exception. -/
instance instModalTemporalBooleanPlus :
    ModalTemporalBoolean PlusFormula PlusDerivationTree where
  toModalBoolean := instModalBooleanPlus
  future := plusFutureTense
  past := plusPastTense
  reflection := plusReflection
  always := plusAlways
  strictFuture := some plusUntil
  strictPast := some plusSince
  connect := plusConnect
  boxCrossing := plusBoxCrossing

/-! ## TM⁺'s discrete-time bundles

Field-supply policy, stated per field group rather than left to be discovered:

* **Native**: first-failure selection in each direction and enrichment in each direction. TM⁺
  carries `prior_UZ`, `enrichment_until` and `enrichment_since` as PRIMITIVES, so three of the
  four schemata the whole invariance-and-induction chain bottoms out in are axioms here rather
  than transfers, and the past direction's UZ is TM⁺'s own native time reflection of `prior_UZ`.
  The duality fields are `identity`, `allFuture`/`allPast` being literally `¬ F ¬` and `¬ P ¬`.
* **Transferred** by `ofTMSubst`: the adjacency indicators, one-step conjunction, one-step
  expansion and contraction, backward induction, the falsum-event schema and adjacent
  persistence. TM⁺ has no native derivation of any of these to re-derive from — backward
  induction in particular is TM's own derivation from UZ and US, an axiom in neither language.

The past direction's backward induction is TM⁺'s native reflection of the TRANSFERRED future
one, not a second transfer: reflection is native here, so the past direction costs nothing
beyond the one transfer the future direction already pays.
-/

/-- TM⁺'s past first-failure selection, its own native reflection of `prior_UZ`. -/
def plusPastFirstFailure (hFrame : FrameClass.ZTime ≤ fc) (A : PlusFormula) :
    PlusDerivationTree fc [] (A.somePast.imp (PlusFormula.snce A.neg A)) := by
  have h := PlusDerivationTree.time_reflection _
    (PlusDerivationTree.axiom (fc := fc) [] _ (.prior_UZ A.reflectTime) hFrame)
  simpa only [PlusFormula.reflectTime, PlusFormula.reflect_time_some_future,
    PlusFormula.reflect_time_neg, PlusFormula.reflect_time_involution] using h

/-- TM⁺'s future backward induction, transferred: Z1 is TM's derivation from UZ and US, and is
an axiom in neither language. -/
def plusFutureZ1 (hFrame : FrameClass.ZTime ≤ fc) (φ : PlusFormula) :
    PlusDerivationTree fc []
      ((φ.allFuture.imp φ).allFuture.imp (φ.allFuture.someFuture.imp φ.allFuture)) :=
  .ofTMSubst (fun _ => φ)
    (FormalSystem.Theorems.DiscreteUnfolding.z1SchemaAt hFrame (TemporalSchema.atom 0))

/-- TM⁺'s past backward induction, its own native reflection of `plusFutureZ1`. -/
def plusPastZ1 (hFrame : FrameClass.ZTime ≤ fc) (φ : PlusFormula) :
    PlusDerivationTree fc []
      ((φ.allPast.imp φ).allPast.imp (φ.allPast.somePast.imp φ.allPast)) := by
  have h := PlusDerivationTree.time_reflection _ (plusFutureZ1 hFrame φ.reflectTime)
  simpa only [PlusFormula.reflectTime, PlusFormula.reflect_time_all_future,
    PlusFormula.reflect_time_some_future, PlusFormula.reflect_time_involution] using h

/-- TM⁺'s future-direction discrete-time data. -/
def plusDiscreteFuture :
    DiscreteStep PlusFormula PlusDerivationTree plusFutureTense plusPastTense
      plusUntil plusSince where
  indicator h := .ofTMSubst (fun _ => PlusFormula.top)
    (FormalSystem.Theorems.DiscreteUnfolding.succIndicatorAt h)
  stepConj A B := .ofTMSubst (plusAssignTwo A B)
    (FormalSystem.Theorems.DiscreteUnfolding.nextConj
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  expand h g e := .ofTMSubst (plusAssignTwo g e)
    (FormalSystem.Theorems.DiscreteUnfolding.untilExpandRule h
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  contract g e := .ofTMSubst (plusAssignTwo g e)
    (FormalSystem.Theorems.DiscreteUnfolding.untilContractRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  firstFailure h A := .axiom [] _ (.prior_UZ A) h
  enrichment g e p := .axiom [] _ (.enrichment_until g e p) (FrameClass.base_le _)
  z1 h φ := plusFutureZ1 h φ
  botFalse X := .ofTMSubst (fun _ => X)
    (FormalSystem.Theorems.Propositional.untlBotFalse (TemporalSchema.atom 0))
  stepOfAll φ ψ := .ofTMSubst (plusAssignTwo φ ψ)
    (FormalSystem.Theorems.TemporalDerived.nextOfAllFutureRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  allOfNotEv A := PlusLanguage.ProofMode.identity A.allFuture

/-- TM⁺'s past-direction discrete-time data. -/
def plusDiscretePast :
    DiscreteStep PlusFormula PlusDerivationTree plusPastTense plusFutureTense
      plusSince plusUntil where
  indicator h := .ofTMSubst (fun _ => PlusFormula.top)
    (FormalSystem.Theorems.DiscreteUnfolding.prevIndicatorAt h)
  stepConj A B := .ofTMSubst (plusAssignTwo A B)
    (FormalSystem.Theorems.DiscreteUnfolding.prevConj
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  expand h g e := .ofTMSubst (plusAssignTwo g e)
    (FormalSystem.Theorems.DiscreteUnfolding.sinceExpandRule h
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  contract g e := .ofTMSubst (plusAssignTwo g e)
    (FormalSystem.Theorems.DiscreteUnfolding.sinceContractRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  firstFailure h A := plusPastFirstFailure h A
  enrichment g e p := .axiom [] _ (.enrichment_since g e p) (FrameClass.base_le _)
  z1 h φ := plusPastZ1 h φ
  botFalse X := .ofTMSubst (fun _ => X)
    (FormalSystem.Theorems.Propositional.snceBotFalse (TemporalSchema.atom 0))
  stepOfAll φ ψ := .ofTMSubst (plusAssignTwo φ ψ)
    (FormalSystem.Theorems.TemporalDerived.prevOfAllPastRule
      (TemporalSchema.atom 0) (TemporalSchema.atom 1))
  allOfNotEv A := PlusLanguage.ProofMode.identity A.allPast

/-- TM⁺'s integer-time capability instance, split from `instTemporalPlus` for the reason
`TemporalDiscrete`'s own docstring records. -/
instance instTemporalDiscretePlus : TemporalDiscrete PlusFormula PlusDerivationTree where
  strictFuture := plusUntil
  strictPast := plusSince
  discrete := { future := plusDiscreteFuture, past := plusDiscretePast }
  futureAgrees := rfl
  pastAgrees := rfl

/-! ## TM⁺'s dense-time and real-time bundles

Field-supply policy for the remaining two frame classes:

* **Native**: both Reynolds gap principles and separation. TM⁺ carries `prior_U_gap` and `sep`
  as PRIMITIVES, and the past gap principle is TM⁺'s own native time reflection of
  `prior_U_gap` — so the whole real-time bundle is native except continuity.
* **Transferred** by `ofTMSubst`: future DN and continuity. DN is TM's `density` and continuity
  is TM's `coDerived`; both are TM derivations rather than axioms, in either language.

Past DN is TM⁺'s native reflection of the TRANSFERRED future DN, on the same reasoning as past
backward induction above: reflection is native here, so the past direction adds no transfer.
-/

/-- TM⁺'s future DN, transferred: density is TM's derivation, an axiom in neither language. -/
def plusDensityFuture (hFrame : FrameClass.Dense ≤ fc) (φ : PlusFormula) :
    PlusDerivationTree fc [] (φ.allFuture.allFuture.imp φ.allFuture) :=
  .ofTMSubst (fun _ => φ)
    (FormalSystem.Theorems.LinearityDerived.density hFrame (TemporalSchema.atom 0))

/-- TM⁺'s past DN, its own native reflection of `plusDensityFuture`. -/
def plusDensityPast (hFrame : FrameClass.Dense ≤ fc) (φ : PlusFormula) :
    PlusDerivationTree fc [] (φ.allPast.allPast.imp φ.allPast) := by
  have h := PlusDerivationTree.time_reflection _ (plusDensityFuture hFrame φ.reflectTime)
  simpa only [PlusFormula.reflectTime, PlusFormula.reflect_time_all_future,
    PlusFormula.reflect_time_involution] using h

/-- TM⁺'s future-direction dense-time data. -/
def plusDenseFuture : DenseStep PlusFormula PlusDerivationTree plusFutureTense where
  density h φ := plusDensityFuture h φ

/-- TM⁺'s past-direction dense-time data. -/
def plusDensePast : DenseStep PlusFormula PlusDerivationTree plusPastTense where
  density h φ := plusDensityPast h φ

/-- TM⁺'s dense-time capability instance. -/
instance instTemporalDensePlus : TemporalDense PlusFormula PlusDerivationTree where
  future := plusDenseFuture
  past := plusDensePast

/-- TM⁺'s past gap principle, its own native reflection of the primitive `prior_U_gap`. -/
def plusPriorSGap (hFrame : FrameClass.RTime ≤ fc) (φ : PlusFormula) :
    PlusDerivationTree fc []
      (((PlusFormula.snce φ PlusFormula.top).and φ.neg.somePast).imp
        (PlusFormula.snce φ (PlusFormula.or φ.neg (PlusFormula.kMinus φ.neg)))) := by
  have h := PlusDerivationTree.time_reflection _
    (PlusDerivationTree.axiom (fc := fc) [] _ (.prior_U_gap φ.reflectTime) hFrame)
  simpa only [PlusFormula.reflectTime, PlusFormula.reflect_time_and, PlusFormula.reflect_time_or,
    PlusFormula.reflect_time_neg, PlusFormula.reflect_time_some_future,
    PlusFormula.reflect_time_kPlus, PlusFormula.reflect_time_top,
    PlusFormula.reflect_time_involution] using h

/-- TM⁺'s real-time data: both gap principles and separation are native, continuity transfers. -/
def plusRTime : RTime PlusFormula PlusDerivationTree plusFutureTense plusPastTense
    plusUntil plusSince plusAlways where
  future := { gap := fun h φ => .axiom [] _ (.prior_U_gap φ) h }
  past := { gap := fun h φ => plusPriorSGap h φ }
  continuity h φ := .ofTMSubst (fun _ => φ)
    (FormalSystem.Theorems.DedekindDerived.coDerived h (TemporalSchema.atom 0))
  separation h φ := .axiom [] _ (.sep φ) h

/-- TM⁺'s real-time capability instance, the mirror of TM's. -/
instance instTemporalRealTimePlus : TemporalRealTime PlusFormula PlusDerivationTree where
  strictFuture := plusUntil
  strictPast := plusSince
  rtime := plusRTime
  futureAgrees := rfl
  pastAgrees := rfl

end FormalSystem.Theorems.ProofMode

/-! ## TM⁺'s registered rewrite seeds

The one concession the rewrite registry forces, mirroring the two TM seeds at the end of
`Instances/TM.lean`: its validator reads a seed's conclusion for a native derivation head and
refuses a declaration whose carrier is a type variable, so each seed is a one-line CONCRETE
wrapper over a generic equivalence that is still proved exactly once. Three of the five are the
modal-Boolean equivalences read at TM⁺'s `□`; the same three declarations are available at
TM⁺'s `⊡` with no further proof, should a stability seed ever be registered.

The `ofTMSubst` transfers these five used to be are gone: nothing here reads a TM theorem.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode (Boolean ModalBoolean Temporal plusBoxNecessity)

variable {fc : FrameClass}

/-- Double-negation reduction at an arbitrary TM⁺ assertion. -/
def doubleNegationIff (A : PlusFormula) : PlusDerivationTree fc [] (A.neg.neg.iff A) :=
  Boolean.doubleNegationEquiv PlusDerivationTree A

/-- Conjunction idempotence at an arbitrary TM⁺ assertion. -/
def conjunctionSelfIff (A : PlusFormula) : PlusDerivationTree fc [] ((A.and A).iff A) :=
  Boolean.conjunctionSelfEquiv PlusDerivationTree A

/-- `□` distributes over conjunction. -/
def boxConjIff (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.and B).box.iff (A.box.and B.box)) :=
  ModalBoolean.necConjEquiv plusBoxNecessity A B

/-- `◇` distributes over disjunction. -/
def diamondDisjIff (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.or B).diamond.iff (A.diamond.or B.diamond)) :=
  ModalBoolean.dualDisjEquiv plusBoxNecessity A B

/-- A possible necessary assertion is necessary: the state-local collapse. -/
def s5DiamondBox (A : PlusFormula) : PlusDerivationTree fc [] (A.box.diamond.iff A.box) :=
  ModalBoolean.dualNecCollapse plusBoxNecessity A

/-! ## TM⁺'s linearity case rules

The four declarations that were in `PlusTemporalLinearity.lean`, with their bodies unchanged:
each assembles its three-way disjunction from the corresponding TM⁺ primitive rather than
transferring the TM rule, since `U`, `S`, `F` and `P` linearity are all primitive here.

**Every signature mirrors the TM module's premise order exactly** -- `h₁`, `h₂`, `hTogether`,
`hFirst`, `hSecond`, position for position, with the same arity. That is what makes each
`TemporalLinear` field satisfiable by the existing declaration verbatim, at both calculi.

`PlusAxiom.temp_linearity` is BX11, the paper's TL verbatim, and is the one place in either
calculus where TL's disjunct order is consumed. It needs no rotation lemma: an elimination rule's
premise list order is free, so `futureLinearityCases` names its premises in CN's order while its
body matches TL's first disjunct to `hSecond`, the second to `hTogether` and the third to
`hFirst`. That matching is visible as the ARGUMENT ORDER of the single `linearCasesR`
application: `hSecond`, `hTogether`, `hFirst`. A future restatement of BX11 in CN order would
silently re-associate those three premises, which is why it is stated here and asserted by the
TM⁺ future acceptance test's goal order.
-/

variable {Γ : PlusContext}

/-- Three-way ordered case analysis from two future eventualities, in TM⁺.

`PlusAxiom.temp_linearity` is TL-ordered: its first disjunct is `F(FA ∧ B)` (the second witness
earlier), its second `F(A ∧ B)` (together) and its third `F(A ∧ FB)` (the first witness
earlier). It is right-associated, so `Temporal.linearCasesR` reads it, with the case premises
passed in the axiom's own order while the premise list stays in CN's. -/
def futureLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.someFuture)
    (h₂ : PlusDerivationTree fc Γ B.someFuture)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B.someFuture)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.someFuture.and B)).imp C)) :
    PlusDerivationTree fc Γ C :=
  Temporal.linearCasesR Γ _ _ _ C
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.temp_linearity A B) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hSecond hTogether hFirst

/-- The past mirror, in TM⁺.

`PlusAxiom.temp_linearity_past` (BX11') is already CN-ordered and right-associated, so premise
order and disjunct order coincide. -/
def pastLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.somePast)
    (h₂ : PlusDerivationTree fc Γ B.somePast)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B.somePast)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.somePast.and B)).imp C)) :
    PlusDerivationTree fc Γ C :=
  Temporal.linearCasesR Γ _ _ _ C
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.temp_linearity_past A B) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Until facts, in TM⁺.

`PlusAxiom.linear_until` (BX7) is the paper's CN right-associated. -/
def untilLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.untl A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.untl C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E :=
  Temporal.linearCasesR Γ _ _ _ E
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.linear_until A B C D) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Since facts, in TM⁺.

`PlusAxiom.linear_since` (BX7') is LEFT-associated, `(A ∨ B) ∨ C`, so `Temporal.linearCasesL`
is the elimination that reads it -- exactly as in the TM instance module. -/
def sinceLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.snce A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.snce C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E :=
  Temporal.linearCasesL Γ _ _ _ E
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.linear_since A B C D) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

end FormalSystem.PlusLanguage.ProofMode

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.PlusLanguage

/-- TM⁺'s linearity capability instance, the mirror of TM's. Every field cites the TM⁺
declaration above verbatim, and the two strict bundles are re-supplied non-optionally as
`TemporalDiscrete` does.

Sited in a second `Theorems.ProofMode` block at the end of the file rather than beside the other
instances, because the four declarations it cites live in the `PlusLanguage.ProofMode` block
above them. -/
instance instTemporalLinearPlus : TemporalLinear PlusFormula PlusDerivationTree where
  strictFuture := plusUntil
  strictPast := plusSince
  futureCases h₁ h₂ hT hF hS := PlusLanguage.ProofMode.futureLinearityCases h₁ h₂ hT hF hS
  pastCases h₁ h₂ hT hF hS := PlusLanguage.ProofMode.pastLinearityCases h₁ h₂ hT hF hS
  untilCases h₁ h₂ hT hF hS := PlusLanguage.ProofMode.untilLinearityCases h₁ h₂ hT hF hS
  sinceCases h₁ h₂ hT hF hS := PlusLanguage.ProofMode.sinceLinearityCases h₁ h₂ hT hF hS
  futureAgrees := rfl
  pastAgrees := rfl

end FormalSystem.Theorems.ProofMode
