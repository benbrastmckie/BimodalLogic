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
import FormalSystem.Theorems.TemporalDerived
import FormalSystem.Theorems.DiscreteUnfolding
import FormalSystem.Theorems.LinearityDerived
import FormalSystem.Theorems.DedekindDerived
import FormalSystem.Metalogic.Decidability.Propositional.Kalmar

/-!
# TM as an instance of the proof-mode interface

TM's instances of the interface classes, each field supplied by a declaration that already
exists in the TM calculus. Nothing here states a rule: the rules are proved once over the
classes in the family modules, and this module only says which TM declaration fills each slot.

Siting the instances in their own module is what makes the record's sixth principle true — a
further language adds a module here and changes none of the family modules.

The registered rewrite seeds at the end are the one concession the rewrite registry forces:
its validator reads a seed's conclusion for a native derivation head, so it refuses a
declaration whose carrier is a type variable. Each seed is therefore a one-line concrete
wrapper over the generic equivalence, which is still proved exactly once.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Theorems.Combinators

/-- TM's Boolean-family instance: every field is a native `DerivationTree` operation or a
proved closed TM schema. -/
instance instBooleanTM : Boolean Formula DerivationTree where
  languageName := "TM"
  assumption Γ A h := .assumption Γ A h
  modusPonens hAB hA := ctxMp hAB hA
  weakening d h := .weakening _ _ _ d h
  liftFrame h d := d.lift h
  substContext d hs := ProofMode.substContext d hs
  pairing A B := Combinators.pairing A B
  doubleNegation A := Propositional.doubleNegation A
  notNotIntro A := Combinators.notNotIntro A
  contraposeImp A B := Propositional.contraposeImp A B
  impRefl A := Combinators.identity A
  impTrans h₁ h₂ := Combinators.impTrans h₁ h₂
  impPost _ _ _ := Combinators.bCombinator
  impCompose _ _ _ := Combinators.mp Combinators.bCombinator Combinators.theoremFlip

/-- TM's derivation-transforming capability: the deduction theorem and disjunction
elimination. Separate from the Boolean instance because both suppliers reach
`Classical.choice`, measured individually, and a class field's profile joins the profile of
every rule that resolves its instance. With these two out, `instBooleanTM` is `[propext]`. -/
instance instBooleanTransformTM : BooleanTransform Formula DerivationTree where
  deduction Γ A B d := FormalSystem.Metalogic.Core.deductionTheorem Γ A B d
  orElim Γ A B C hOr hAC hBC := Propositional.orElim Γ A B C hOr hAC hBC

/-- TM's conjunction-elimination capability. Separate from the Boolean instance because
`Propositional.lceImp` reaches `Classical.choice`, and a class field's profile joins the profile
of every rule that resolves its instance. -/
instance instConjElimTM : ConjElim Formula DerivationTree where
  lceImp A B := Propositional.lceImp A B
  rceImp A B := Propositional.rceImp A B

/-! ## The Modal family

TM has one necessity operator. `stability := none` is not an omission but the whole of what
"a language is an instance of the classes for the operators it has" means: the `⨀` rules are
reachable only through the bundle, so no elaborator needs a TM-shaped exception for them.
-/

/-- TM's `□`, with its closed K distribution, necessitation, T, 4 and 5. -/
def tmBoxNecessity : Necessity Formula DerivationTree where
  operator := Formula.box
  dist A B := .axiom [] _ (.modal_k_dist A B) (FrameClass.base_le _)
  nec A h := .necessitation A h
  t A := .axiom [] _ (.modal_t A) (FrameClass.base_le _)
  four A := DerivedAxioms.modal4 A
  five A := Congruence.diamond5 A

/-- TM's Modal-family instance: one necessity operator, no stability bundle. -/
instance instModalTM : Modal Formula DerivationTree where
  toBoolean := instBooleanTM
  box := tmBoxNecessity
  stability := none

variable {fc : FrameClass}

/-! ## TM's per-language rule names

Each name below is a ONE-LINE instantiation of the generic rule at the instance above. The
proofs are not here: they are in `Boolean.lean`, written once. These wrappers exist because a
metaprogrammed `mkAppM` call site allocates a metavariable for an implicit derivation family and
does not solve it from the argument's type, so an elaborator that has not yet been taught to
supply the family reaches the rule through the per-language name.
-/

/-- Cut an opaque guarantee into a native TM proof. -/
def cut {Γ : Context} {A B : Formula} (hA : Γ ⊢[fc] A) (d : A :: Γ ⊢[fc] B) :
    Γ ⊢[fc] B :=
  Boolean.cutIn hA d

/-- Left conjunction elimination in an arbitrary context. -/
def andFst {Γ : Context} {A B : Formula} (d : Γ ⊢[fc] A.and B) : Γ ⊢[fc] A :=
  Boolean.conjElimL d

/-- Right conjunction elimination in an arbitrary context. -/
def andSnd {Γ : Context} {A B : Formula} (d : Γ ⊢[fc] A.and B) : Γ ⊢[fc] B :=
  Boolean.conjElimR d

/-- A complete disjunction join whose branch assumptions stay local. -/
def orCases {Γ : Context} {A B C : Formula} (h : Γ ⊢[fc] A.or B)
    (hA : A :: Γ ⊢[fc] C) (hB : B :: Γ ⊢[fc] C) : Γ ⊢[fc] C :=
  Boolean.disjCases h hA hB

/-- Possibility introduction from a current assertion, derived from modal T. -/
def diamondIntro {Γ : Context} {A : Formula} (hA : Γ ⊢[fc] A) : Γ ⊢[fc] A.diamond :=
  Modal.dualIntro tmBoxNecessity hA

/-- Map a possible assertion through a necessary implication. -/
def diamondConsequence {Γ : Context} {A B : Formula}
    (hMap : Γ ⊢[fc] (A.imp B).box) (hA : Γ ⊢[fc] A.diamond) : Γ ⊢[fc] B.diamond :=
  Modal.dualConsequence tmBoxNecessity hMap hA

/-- Modal 4 as a scope-carrying rule: a `□` fact enters a `□` scope intact. -/
def boxKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.box.box :=
  Modal.necKeep tmBoxNecessity h

/-- Modal 5 as a scope-carrying rule: a `◇` fact enters a `□` scope intact. -/
def diamondKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.diamond) : Γ ⊢[fc] A.diamond.box :=
  Modal.dualKeep tmBoxNecessity h

/-! ## The Temporal family

TM's two directions are two `Tense` values of one structure, so each generic temporal rule is
reached twice from one proof. The `reflectTime` field is the one constructor-level function with
no signature class of its own, and its distribution field is the identity schema because
reflection commutes with implication definitionally in TM.
-/

/-- TM's future half: `G` and `F`, with closed necessitation, K distribution, temporal 4,
eventuality monotonicity and the eventual-bind schema. -/
def tmFutureTense : Tense Formula DerivationTree where
  all := Formula.allFuture
  ev := Formula.someFuture
  nec A h := .temporal_necessitation A h
  dist A B := TemporalDerived.gDistribution A B
  four A := TemporalDerived.gTransitivity A
  mono A B := TemporalDerived.fMono A B
  bind A B := TemporalDerived.futureBindRule A B

/-- TM's past half: `H` and `P`. Every supplier is the time reflection of its future
counterpart, derived once in the theorem layer. -/
def tmPastTense : Tense Formula DerivationTree where
  all := Formula.allPast
  ev := Formula.somePast
  nec A h := FormalSystem.Theorems.pastNecessitation A h
  dist A B := TemporalDerived.hDistribution A B
  four A := TemporalDerived.hTransitivity A
  mono A B := TemporalDerived.pMono A B
  bind A B := TemporalDerived.pastBindRule A B

/-- TM's time reflection. Its distribution field is the identity schema: `reflectTime` is a
structural recursion whose implication case is `imp φ.reflectTime ψ.reflectTime`, so the
distribution it would have to prove holds by definition. -/
def tmReflection : Reflection Formula DerivationTree where
  map := Formula.reflectTime
  closed A h := .time_reflection A h
  dist A B := Combinators.identity (A.reflectTime.imp B.reflectTime)
  involution A := Formula.reflect_time_involution A

/-- TM's Until, guard first. -/
def tmUntil : StrictTense Formula DerivationTree tmFutureTense where
  op := Formula.untl
  monoGuard g g' e := TemporalDerived.untilMonoGuard g g' e
  monoEvent e e' g := TemporalDerived.untilMonoEvent e e' g
  introRule g e := TemporalDerived.untilIntroRule g e

/-- TM's Since, guard first. -/
def tmSince : StrictTense Formula DerivationTree tmPastTense where
  op := Formula.snce
  monoGuard g g' e := TemporalDerived.sinceMonoGuard g g' e
  monoEvent e e' g := TemporalDerived.sinceMonoEvent e e' g
  introRule g e := TemporalDerived.sinceIntroRule g e

/-- TM's `△` and `▽`. -/
def tmAlways : Always Formula DerivationTree tmFutureTense tmPastTense where
  all := Formula.always
  ev := Formula.sometimes
  nec A h := FormalSystem.Theorems.alwaysNecessitation A h
  dist A B := TemporalDerived.alwaysKDist A B
  toPast A := TemporalDerived.alwaysImpAllPast A
  toPresent A := TemporalDerived.alwaysToPresent A
  toFuture A := TemporalDerived.alwaysImpAllFuture A
  fromPresent A := TemporalDerived.presentToSometimes A
  fromPast A := TemporalDerived.pastToSometimes A
  fromFuture A := TemporalDerived.futureToSometimes A
  toOr A := TemporalDerived.sometimesToOr A

/-- TM's Temporal-family instance. -/
instance instTemporalTM : Temporal Formula DerivationTree where
  toBoolean := instBooleanTM
  future := tmFutureTense
  past := tmPastTense
  reflection := tmReflection
  strictFuture := some tmUntil
  strictPast := some tmSince

/-- TM's `△`/`▽` capability instance. Separate from `instTemporalTM` so that a tense rule or a
congruence step resolved off the `Temporal` instance does not pay the classical cost of the ten
classical `Always` suppliers it never reaches. -/
instance instTemporalAlwaysTM : TemporalAlways Formula DerivationTree where
  always := tmAlways

/-! ## TM's per-language temporal rule names

One line each, at the instance above. Nothing below is a proof: the proofs are in
`Temporal.lean`, written once over a direction given as a parameter.
-/

/-- Map a future eventuality through an implication that holds throughout the strict future. -/
def futureConsequence {Γ : Context} {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allFuture) (hφ : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] ψ.someFuture :=
  Temporal.evConsequence tmFutureTense hMap hφ

/-- Map a past eventuality through an implication that holds throughout the strict past. -/
def pastConsequence {Γ : Context} {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allPast) (hφ : Γ ⊢[fc] φ.somePast) :
    Γ ⊢[fc] ψ.somePast :=
  Temporal.evConsequence tmPastTense hMap hφ

/-- Apply an eventual-future guarantee at a future eventuality, then collapse the result. -/
def futureBind {Γ : Context} {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ.someFuture).allFuture) (hφ : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] ψ.someFuture :=
  Temporal.evBind tmFutureTense hMap hφ

/-- Apply an eventual-past guarantee at a past eventuality. -/
def pastBind {Γ : Context} {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ.somePast).allPast) (hφ : Γ ⊢[fc] φ.somePast) :
    Γ ⊢[fc] ψ.somePast :=
  Temporal.evBind tmPastTense hMap hφ

/-- Weaken an Until guard using a future-scoped implication. -/
def untilGuard {Γ : Context} {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp χ).allFuture) (hUntil : Γ ⊢[fc] Formula.untl φ ψ) :
    Γ ⊢[fc] Formula.untl χ ψ :=
  Temporal.strictGuard tmUntil hMap hUntil

/-- Map an Until event using a future-scoped implication. -/
def untilEvent {Γ : Context} {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allFuture) (hUntil : Γ ⊢[fc] Formula.untl χ φ) :
    Γ ⊢[fc] Formula.untl χ ψ :=
  Temporal.strictEvent tmUntil hMap hUntil

/-- Weaken a Since guard using a past-scoped implication. -/
def sinceGuard {Γ : Context} {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp χ).allPast) (hSince : Γ ⊢[fc] Formula.snce φ ψ) :
    Γ ⊢[fc] Formula.snce χ ψ :=
  Temporal.strictGuard tmSince hMap hSince

/-- Map a Since event using a past-scoped implication. -/
def sinceEvent {Γ : Context} {φ ψ χ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allPast) (hSince : Γ ⊢[fc] Formula.snce χ φ) :
    Γ ⊢[fc] Formula.snce χ ψ :=
  Temporal.strictEvent tmSince hMap hSince

/-- Introduce `U g e` from persistent `G g` and eventual `F e`. -/
def untilIntro {Γ : Context} {guard event : Formula} (hGuard : Γ ⊢[fc] guard.allFuture)
    (hEvent : Γ ⊢[fc] event.someFuture) : Γ ⊢[fc] Formula.untl guard event :=
  Temporal.strictIntro tmUntil hGuard hEvent

/-- Introduce `S g e` from persistent `H g` and past `P e`. -/
def sinceIntro {Γ : Context} {guard event : Formula} (hGuard : Γ ⊢[fc] guard.allPast)
    (hEvent : Γ ⊢[fc] event.somePast) : Γ ⊢[fc] Formula.snce guard event :=
  Temporal.strictIntro tmSince hGuard hEvent

/-- Reflect a derivation together with its whole context. -/
def reflectContext (Γ : Context) (A : Formula) (h : Γ ⊢[fc] A) :
    Context.map Formula.reflectTime Γ ⊢[fc] A.reflectTime :=
  Temporal.reflectAll tmReflection Γ A h

/-- Reflecting a context twice returns it. -/
theorem reflectContext_involution (Γ : Context) :
    Context.map Formula.reflectTime (Context.map Formula.reflectTime Γ) = Γ :=
  Temporal.reflectAll_involution tmReflection Γ

/-- Goal-direction reflection: prove a goal from its reflection over the reflected context. -/
def reflectGoal {Γ : Context} {A : Formula}
    (h : Context.map Formula.reflectTime Γ ⊢[fc] A.reflectTime) : Γ ⊢[fc] A :=
  Temporal.reflectBack tmReflection h

/-- Temporal 4: `G P` yields `G(G P)`, so a body entered under `G` (or at an eventuality
witness) still has `G P`. -/
def futureKeep {Γ : Context} {P : Formula} (h : Γ ⊢[fc] P.allFuture) :
    Γ ⊢[fc] P.allFuture.allFuture :=
  Temporal.allKeep tmFutureTense h

/-- The past mirror of `futureKeep`. -/
def pastKeep {Γ : Context} {P : Formula} (h : Γ ⊢[fc] P.allPast) :
    Γ ⊢[fc] P.allPast.allPast :=
  Temporal.allKeep tmPastTense h

/-- Distribute a `G`-scoped implication. -/
def futureMp {Γ : Context} {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allFuture)
    (hA : Γ ⊢[fc] A.allFuture) : Γ ⊢[fc] B.allFuture :=
  Temporal.scopeMp tmFutureTense hAB hA

/-- Distribute an `H`-scoped implication. -/
def pastMp {Γ : Context} {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).allPast)
    (hA : Γ ⊢[fc] A.allPast) : Γ ⊢[fc] B.allPast :=
  Temporal.scopeMp tmPastTense hAB hA

/-- Use an `△` fact in the strict past. -/
def alwaysPast {Γ : Context} {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allPast :=
  Temporal.alwaysUsePast tmAlways h

/-- Use an `△` fact at the present point. -/
def alwaysPresent {Γ : Context} {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ :=
  Temporal.alwaysUseNow tmAlways h

/-- Use an `△` fact in the strict future. -/
def alwaysFuture {Γ : Context} {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allFuture :=
  Temporal.alwaysUseFuture tmAlways h

/-- Distribute an `△`-scoped implication. -/
def alwaysMp {Γ : Context} {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).always)
    (hA : Γ ⊢[fc] A.always) : Γ ⊢[fc] B.always :=
  Temporal.alwaysScopeMp tmAlways hAB hA

/-- Introduce `▽` from a present-point fact. -/
def sometimesIntro {Γ : Context} {φ : Formula} (h : Γ ⊢[fc] φ) : Γ ⊢[fc] φ.sometimes :=
  Temporal.evNow tmAlways h

/-- Introduce `▽` from a past witness. -/
def sometimesPastIntro {Γ : Context} {φ : Formula} (h : Γ ⊢[fc] φ.somePast) :
    Γ ⊢[fc] φ.sometimes :=
  Temporal.evPast tmAlways h

/-- Introduce `▽` from a future witness. -/
def sometimesFutureIntro {Γ : Context} {φ : Formula} (h : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] φ.sometimes :=
  Temporal.evFuture tmAlways h

/-- Three-way elimination of a `▽` fact, in past, present, future order. -/
def sometimesCases {Γ : Context} {φ ψ : Formula} (h : Γ ⊢[fc] φ.sometimes)
    (hPast : Γ ⊢[fc] φ.somePast.imp ψ) (hPresent : Γ ⊢[fc] φ.imp ψ)
    (hFuture : Γ ⊢[fc] φ.someFuture.imp ψ) : Γ ⊢[fc] ψ :=
  Temporal.evCases tmAlways Γ h hPast hPresent hFuture

/-! ## The two single-family-with-Boolean interactions

`ModalBoolean` adds no field, so TM's instance is the Modal instance read at the interaction.
`TemporalBoolean` adds the two connecting schemata, both derived in TM's own theorem layer from
US, UC and TN and their time reflection.
-/

/-- TM's ModalBoolean instance. -/
instance instModalBooleanTM : ModalBoolean Formula DerivationTree where
  toModal := instModalTM

/-- TM's two connecting schemata. -/
def tmConnect : Connect Formula DerivationTree tmFutureTense tmPastTense where
  toPastEv A := TemporalDerived.connectFutureThm A
  toFutureEv A := TemporalDerived.connectPastThm A

/-- TM's TemporalBoolean instance. -/
instance instTemporalBooleanTM : TemporalBoolean Formula DerivationTree where
  toTemporal := instTemporalTM
  connect := tmConnect

/-! ## TM's per-language TemporalBoolean rule names

One line each, at the direction the name selects. Each future/past pair below is the SAME
generic declaration read at `tmFutureTense` and at `tmPastTense`.
-/

/-- Combine `G φ` and `F ψ` into `F (φ ∧ ψ)` without exposing an eventuality's time. -/
def futureAnd {Γ : Context} {φ ψ : Formula}
    (hφ : Γ ⊢[fc] φ.allFuture) (hψ : Γ ⊢[fc] ψ.someFuture) :
    Γ ⊢[fc] (φ.and ψ).someFuture :=
  TemporalBoolean.evAnd tmFutureTense Γ hφ hψ

/-- Combine `H φ` and `P ψ` into `P (φ ∧ ψ)`. -/
def pastAnd {Γ : Context} {φ ψ : Formula}
    (hφ : Γ ⊢[fc] φ.allPast) (hψ : Γ ⊢[fc] ψ.somePast) :
    Γ ⊢[fc] (φ.and ψ).somePast :=
  TemporalBoolean.evAnd tmPastTense Γ hφ hψ

/-- Compose future progress guarantees, retaining the second guarantee through temporal 4. -/
def progressTrans {Γ : Context} {φ ψ χ : Formula}
    (hφψ : Γ ⊢[fc] (φ.imp ψ.someFuture).allFuture)
    (hψχ : Γ ⊢[fc] (ψ.imp χ.someFuture).allFuture) :
    Γ ⊢[fc] (φ.imp χ.someFuture).allFuture :=
  TemporalBoolean.progressCompose tmFutureTense Γ hφψ hψχ

/-- Compose past progress guarantees. -/
def pastProgressTrans {Γ : Context} {φ ψ χ : Formula}
    (hφψ : Γ ⊢[fc] (φ.imp ψ.somePast).allPast)
    (hψχ : Γ ⊢[fc] (ψ.imp χ.somePast).allPast) :
    Γ ⊢[fc] (φ.imp χ.somePast).allPast :=
  TemporalBoolean.progressCompose tmPastTense Γ hφψ hψχ

/-- Current leads-to consequence: strengthen the source now, weaken the target under `G`. -/
def leadsToConsequence {Γ : Context} {φ' φ ψ ψ' : Formula} (hPre : Γ ⊢[fc] φ'.imp φ)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allFuture) (h : Γ ⊢[fc] φ.imp ψ.someFuture) :
    Γ ⊢[fc] φ'.imp ψ'.someFuture :=
  TemporalBoolean.leadsToConseq tmFutureTense Γ hPre hPost h

/-- A current leads-to followed by a persistent one. -/
def leadsToTrans {Γ : Context} {φ ψ χ : Formula} (h : Γ ⊢[fc] φ.imp ψ.someFuture)
    (hNext : Γ ⊢[fc] (ψ.imp χ.someFuture).allFuture) : Γ ⊢[fc] φ.imp χ.someFuture :=
  TemporalBoolean.leadsToCompose tmFutureTense Γ h hNext

/-- Persistent leads-to consequence. -/
def progressConsequence {Γ : Context} {φ' φ ψ ψ' : Formula}
    (hPre : Γ ⊢[fc] (φ'.imp φ).allFuture)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allFuture) (h : Γ ⊢[fc] (φ.imp ψ.someFuture).allFuture) :
    Γ ⊢[fc] (φ'.imp ψ'.someFuture).allFuture :=
  TemporalBoolean.progressConseq tmFutureTense Γ hPre hPost h

/-- Persistent finite-case composition over a disjoined source. -/
def progressCases {Γ : Context} {φ₁ φ₂ ψ : Formula}
    (h₁ : Γ ⊢[fc] (φ₁.imp ψ.someFuture).allFuture)
    (h₂ : Γ ⊢[fc] (φ₂.imp ψ.someFuture).allFuture) :
    Γ ⊢[fc] ((φ₁.or φ₂).imp ψ.someFuture).allFuture :=
  TemporalBoolean.progressDisj tmFutureTense Γ h₁ h₂

/-- Current past leads-to consequence. -/
def pastLeadsToConsequence {Γ : Context} {φ' φ ψ ψ' : Formula} (hPre : Γ ⊢[fc] φ'.imp φ)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allPast) (h : Γ ⊢[fc] φ.imp ψ.somePast) :
    Γ ⊢[fc] φ'.imp ψ'.somePast :=
  TemporalBoolean.leadsToConseq tmPastTense Γ hPre hPost h

/-- A current past leads-to followed by a persistent one. -/
def pastLeadsToTrans {Γ : Context} {φ ψ χ : Formula} (h : Γ ⊢[fc] φ.imp ψ.somePast)
    (hNext : Γ ⊢[fc] (ψ.imp χ.somePast).allPast) : Γ ⊢[fc] φ.imp χ.somePast :=
  TemporalBoolean.leadsToCompose tmPastTense Γ h hNext

/-- Persistent past leads-to consequence. -/
def pastProgressConsequence {Γ : Context} {φ' φ ψ ψ' : Formula}
    (hPre : Γ ⊢[fc] (φ'.imp φ).allPast)
    (hPost : Γ ⊢[fc] (ψ.imp ψ').allPast) (h : Γ ⊢[fc] (φ.imp ψ.somePast).allPast) :
    Γ ⊢[fc] (φ'.imp ψ'.somePast).allPast :=
  TemporalBoolean.progressConseq tmPastTense Γ hPre hPost h

/-- Persistent past finite-case composition. -/
def pastProgressCases {Γ : Context} {φ₁ φ₂ ψ : Formula}
    (h₁ : Γ ⊢[fc] (φ₁.imp ψ.somePast).allPast)
    (h₂ : Γ ⊢[fc] (φ₂.imp ψ.somePast).allPast) :
    Γ ⊢[fc] ((φ₁.or φ₂).imp ψ.somePast).allPast :=
  TemporalBoolean.progressDisj tmPastTense Γ h₁ h₂

/-! ## The ModalTemporalBoolean interaction

TM's `□` crossing. TF is `Combinators.temporalFutureDerived`, TR is its time reflection derived
here, the `△` crossing recombines the two with the identity at the present point, and MF is the
`modal_future` axiom. None of the four cites a declaration under
`FormalSystem/Theorems/Perpetuity/`.
-/

/-- TR, the time reflection of TF: `⊢ □φ → H□φ`. Derived from
`Combinators.temporalFutureDerived` by the calculus's own time-reflection rule. -/
def tmTemporalPast (A : Formula) : ⊢[fc] A.box.imp A.box.allPast := by
  have tf : ⊢[fc] A.reflectTime.box.imp A.reflectTime.box.allFuture :=
    FormalSystem.Theorems.Combinators.temporalFutureDerived A.reflectTime
  have td : ⊢[fc] (A.reflectTime.box.imp A.reflectTime.box.allFuture).reflectTime :=
    DerivationTree.time_reflection _ tf
  simp only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] at td
  exact td

/-- TM's `□` crossing into the temporal scopes.

`intoAlways` is `⊢ □P → △□P`, assembled by `combineImpConj3` over three `□P`-premised
implications, since `△X = HX ∧ (X ∧ GX)`: TR, the identity — `△`'s middle conjunct is `□P`
itself, so no modal T step is involved — and TF. The statement is none of the perpetuity
principles: it is neither `□φ → △φ` nor `□φ → □△φ`. -/
def tmBoxCrossing : Crossing Formula DerivationTree tmBoxNecessity
    tmFutureTense tmPastTense tmAlways where
  intoFuture A := FormalSystem.Theorems.Combinators.temporalFutureDerived A
  intoPast A := tmTemporalPast A
  intoAlways A := combineImpConj3 (tmTemporalPast A)
    (FormalSystem.Theorems.Combinators.identity A.box)
    (FormalSystem.Theorems.Combinators.temporalFutureDerived A)
  underFuture A := .axiom [] _ (Axiom.modal_future A) (FrameClass.base_le _)

/-- TM's ModalTemporalBoolean instance. TM has one necessity operator, so this is the `□`
section only; the `⊡` section is unreachable at TM for want of a second crossing bundle. -/
instance instModalTemporalBooleanTM : ModalTemporalBoolean Formula DerivationTree where
  toModalBoolean := instModalBooleanTM
  future := tmFutureTense
  past := tmPastTense
  reflection := tmReflection
  always := tmAlways
  strictFuture := some tmUntil
  strictPast := some tmSince
  connect := tmConnect
  boxCrossing := tmBoxCrossing

/-- TM's double-negation rewrite seed, the generic equivalence read at `DerivationTree`. -/
def doubleNegationIff (A : Formula) :
    ⊢[fc] (A.neg.neg.imp A).and (A.imp A.neg.neg) :=
  Boolean.doubleNegationEquiv DerivationTree A

/-- TM's conjunction-idempotence rewrite seed, the generic equivalence read at
`DerivationTree`. -/
def conjunctionSelfIff (A : Formula) : ⊢[fc] ((A.and A).imp A).and (A.imp (A.and A)) :=
  Boolean.conjunctionSelfEquiv DerivationTree A


/-! ## TM's discrete-time bundles

The two directions' `DiscreteStep` values. Each future field is a TM schema that already exists;
each past field is its time reflection, derived once HERE — per field — rather than once per
rule, which is what the direction-parameterized rules in `TemporalZTime.lean` buy.
-/

/-- Past first-failure selection, the time reflection of UZ. TM has no past UZ axiom: the
schema is `prior_UZ` reflected, and this is its only derivation in the project. -/
def tmPastFirstFailure {fc : FrameClass} (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) :
    ⊢[fc] A.somePast.imp (Formula.snce A.neg A) := by
  have h := DerivationTree.time_reflection _
    ((DerivationTree.axiom [] _ (Axiom.prior_UZ A.reflectTime) hFrame))
  simpa only [Formula.reflectTime, Formula.reflect_time_some_future,
    Formula.reflect_time_neg, Formula.reflect_time_involution] using h

/-- Past backward induction, the time reflection of Z1. -/
def tmPastZ1 {fc : FrameClass} (hFrame : FrameClass.ZTime ≤ fc) (φ : Formula) :
    ⊢[fc] ((φ.allPast.imp φ).allPast.imp (φ.allPast.somePast.imp φ.allPast)) := by
  have h := DerivationTree.time_reflection _
    (DiscreteUnfolding.z1SchemaAt hFrame φ.reflectTime)
  simpa only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_some_future, Formula.reflect_time_involution] using h

/-- TM's future-direction discrete-time data. -/
def tmDiscreteFuture :
    DiscreteStep Formula DerivationTree tmFutureTense tmPastTense tmUntil tmSince where
  indicator h := DiscreteUnfolding.succIndicatorAt h
  stepConj A B := DiscreteUnfolding.nextConj A B
  expand h g e := DiscreteUnfolding.untilExpandRule h g e
  contract g e := DiscreteUnfolding.untilContractRule g e
  firstFailure h A := .axiom [] _ (Axiom.prior_UZ A) h
  enrichment g e p := .axiom [] _ (Axiom.enrichment_until g e p) (FrameClass.base_le _)
  z1 h φ := DiscreteUnfolding.z1SchemaAt h φ
  botFalse X := Propositional.untlBotFalse X
  stepOfAll φ ψ := TemporalDerived.nextOfAllFutureRule φ ψ
  allOfNotEv A := Combinators.identity A.allFuture

/-- TM's past-direction discrete-time data. The two fields TM has no reflected schema for
already are `tmPastFirstFailure` and `tmPastZ1`, derived just above. -/
def tmDiscretePast :
    DiscreteStep Formula DerivationTree tmPastTense tmFutureTense tmSince tmUntil where
  indicator h := DiscreteUnfolding.prevIndicatorAt h
  stepConj A B := DiscreteUnfolding.prevConj A B
  expand h g e := DiscreteUnfolding.sinceExpandRule h g e
  contract g e := DiscreteUnfolding.sinceContractRule g e
  firstFailure h A := tmPastFirstFailure h A
  enrichment g e p := DerivedAxioms.enrichmentSince g e p
  z1 h φ := tmPastZ1 h φ
  botFalse X := Propositional.snceBotFalse X
  stepOfAll φ ψ := TemporalDerived.prevOfAllPastRule φ ψ
  allOfNotEv A := Combinators.identity A.allPast

/-- TM's integer-time capability instance: the two strict bundles non-optionally, plus the pair
of one-step bundles over them. Separate from `instTemporalTM` for the reason
`TemporalDiscrete`'s own docstring records. -/
instance instTemporalDiscreteTM : TemporalDiscrete Formula DerivationTree where
  strictFuture := tmUntil
  strictPast := tmSince
  discrete := { future := tmDiscreteFuture, past := tmDiscretePast }
  futureAgrees := rfl
  pastAgrees := rfl

variable {Γ : Context}

/-! ## TM's per-language discrete-time rule names

One line each, at the two bundles above. Nothing below is a proof: every proof is in
`TemporalZTime.lean`, written once over a direction given as a parameter. The future and the past
name of each rule are the SAME generic declaration at the two bundles, which is what replaced the
reflection-mirrored pair each one used to be.
-/

/-- Next distributes over implication whenever its adjacent witnesses exist. -/
def nextK (A B : Formula) : ⊢[fc] (A.imp B).next.imp (A.next.imp B.next) :=
  Discrete.stepK tmDiscreteFuture A B

/-- Previous distributes over implication. -/
def prevK (A B : Formula) : ⊢[fc] (A.imp B).prev.imp (A.prev.imp B.prev) :=
  Discrete.stepK tmDiscretePast A B

/-- Necessitate a closed theorem at the next point, with checked existence of that point. -/
def nextNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) (h : ⊢[fc] A) :
    ⊢[fc] A.next :=
  Discrete.stepNecessitation tmDiscreteFuture hFrame A h

/-- Necessitate a closed theorem at the previous point, with the same discrete-frame gate. -/
def prevNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) (h : ⊢[fc] A) :
    ⊢[fc] A.prev :=
  Discrete.stepNecessitation tmDiscretePast hFrame A h

/-- Move a derivation to the next point, shifting exactly its assumption context. -/
def generalizedNextK (hFrame : FrameClass.ZTime ≤ fc) :
    (Γ : Context) → (A : Formula) → (Γ ⊢[fc] A) →
      Context.map Formula.next Γ ⊢[fc] A.next :=
  fun Γ A h => Discrete.generalizedStepK tmDiscreteFuture hFrame Γ A h

/-- Move a derivation to the previous point, shifting exactly its assumption context. -/
def generalizedPrevK (hFrame : FrameClass.ZTime ≤ fc) :
    (Γ : Context) → (A : Formula) → (Γ ⊢[fc] A) →
      Context.map Formula.prev Γ ⊢[fc] A.prev :=
  fun Γ A h => Discrete.generalizedStepK tmDiscretePast hFrame Γ A h

/-- A next point of the immediate predecessor is the present point. Frame-polymorphic. -/
def prevNext (A : Formula) : ⊢[fc] A.next.prev.imp A :=
  Discrete.roundTrip tmDiscretePast tmDiscreteFuture A

/-- Ordinary forward invariance on integer time, including the current one-step premise. -/
def forwardInvariantRule (A : Formula) :
    ⊢[FrameClass.ZTime] A.imp ((A.imp A.next).imp
      ((A.imp A.next).allFuture.imp A.allFuture)) :=
  Discrete.invariantRule tmDiscreteFuture tmDiscretePast le_rfl A

/-- The past mirror of ordinary forward invariance. -/
def pastInvariantRule (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) :
    ⊢[fc] A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast)) :=
  Discrete.invariantRule tmDiscretePast tmDiscreteFuture hFrame A

/-- Apply the paper's discrete backward-induction principle Z1 in the current context. -/
def futureBackwardInduction {φ : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : Γ ⊢[fc] (φ.allFuture.imp φ).allFuture)
    (hEventually : Γ ⊢[fc] φ.allFuture.someFuture) : Γ ⊢[fc] φ.allFuture :=
  Discrete.backwardInduction tmDiscreteFuture hFrame Γ hStep hEventually

/-- The past mirror of Z1, with the same explicit discrete-frame requirement. -/
def pastBackwardInduction {φ : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : Γ ⊢[fc] (φ.allPast.imp φ).allPast)
    (hEventually : Γ ⊢[fc] φ.allPast.somePast) : Γ ⊢[fc] φ.allPast :=
  Discrete.backwardInduction tmDiscretePast hFrame Γ hStep hEventually

/-- Next-event monotonicity requires the implication in the future scope, not just now. -/
def nextConsequence {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allFuture) (hNext : Γ ⊢[fc] φ.next) :
    Γ ⊢[fc] ψ.next :=
  Temporal.strictEvent tmUntil hMap hNext

/-- Previous-event monotonicity requires the implication in the past scope. -/
def prevConsequence {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allPast) (hPrev : Γ ⊢[fc] φ.prev) :
    Γ ⊢[fc] ψ.prev :=
  Temporal.strictEvent tmSince hMap hPrev

/-- Reduce an Until goal to its one-step disjunction, at every frame class. -/
def untilContract {guard event : Formula}
    (h : Γ ⊢[fc] (Formula.next event).or (Formula.next (guard.and (Formula.untl guard event)))) :
    Γ ⊢[fc] Formula.untl guard event :=
  Discrete.contractRule tmDiscreteFuture Γ h

/-- Reduce a Since goal to its one-step disjunction, at every frame class. -/
def sinceContract {guard event : Formula}
    (h : Γ ⊢[fc] (Formula.prev event).or (Formula.prev (guard.and (Formula.snce guard event)))) :
    Γ ⊢[fc] Formula.snce guard event :=
  Discrete.contractRule tmDiscretePast Γ h

/-- Expand an Until fact one step on integer time. -/
def untilExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : Formula}
    (h : Γ ⊢[fc] Formula.untl guard event)
    (hEvent : Formula.next event :: Γ ⊢[fc] C)
    (hContinue : Formula.next (guard.and (Formula.untl guard event)) :: Γ ⊢[fc] C) :
    Γ ⊢[fc] C :=
  Discrete.expandCases tmDiscreteFuture hFrame Γ h hEvent hContinue

/-- Expand a Since fact one step on integer time, keeping `Y` in both branches. -/
def sinceExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : Formula}
    (h : Γ ⊢[fc] Formula.snce guard event)
    (hEvent : Formula.prev event :: Γ ⊢[fc] C)
    (hContinue : Formula.prev (guard.and (Formula.snce guard event)) :: Γ ⊢[fc] C) :
    Γ ⊢[fc] C :=
  Discrete.expandCases tmDiscretePast hFrame Γ h hEvent hContinue

/-- Move a persistent fact under an existing next witness. Frame-polymorphic. -/
def nextOfAllFuture {φ ψ : Formula} (hφ : Γ ⊢[fc] φ.allFuture) (hNext : Γ ⊢[fc] ψ.next) :
    Γ ⊢[fc] φ.next :=
  Discrete.stepOfAll tmDiscreteFuture Γ hφ hNext

/-- Move a persistent past fact under an existing previous witness. -/
def prevOfAllPast {φ ψ : Formula} (hφ : Γ ⊢[fc] φ.allPast) (hPrev : Γ ⊢[fc] ψ.prev) :
    Γ ⊢[fc] φ.prev :=
  Discrete.stepOfAll tmDiscretePast Γ hφ hPrev

/-- `G P` yields `X(G P)` on integer time: temporal 4, then the successor indicator. -/
def nextKeep (hFrame : FrameClass.ZTime ≤ fc) {P : Formula} (h : Γ ⊢[fc] P.allFuture) :
    Γ ⊢[fc] P.allFuture.next :=
  Discrete.stepKeep tmDiscreteFuture hFrame Γ h

/-- `H P` yields `Y(H P)` on integer time: past temporal 4, then the predecessor indicator. -/
def prevKeep (hFrame : FrameClass.ZTime ≤ fc) {P : Formula} (h : Γ ⊢[fc] P.allPast) :
    Γ ⊢[fc] P.allPast.prev :=
  Discrete.stepKeep tmDiscretePast hFrame Γ h

/-- `⊢[ZTime] ¬Xφ → X¬φ`: the one-step duality. -/
def nextDual (hFrame : FrameClass.ZTime ≤ fc) (φ : Formula) :
    ⊢[fc] (Formula.next φ).neg.imp (Formula.next φ.neg) :=
  Discrete.stepDual tmDiscreteFuture hFrame φ

/-- The generalizing Until induction rule at integer time. -/
def untilInductionRule (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      ((Formula.next (e.or (g.and C))).imp C).imp
        (((Formula.next (e.or (g.and C))).imp C).allFuture.imp
          ((Formula.untl g e).imp C)) :=
  Discrete.inductionRule tmDiscreteFuture tmDiscretePast le_rfl g e C

/-- Apply Until induction while retaining all current and persistent assumptions. -/
def untilInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.untl g e)
    (hNow : Γ ⊢[fc] (Formula.next (e.or (g.and C))).imp C)
    (hFuture : Γ ⊢[fc] ((Formula.next (e.or (g.and C))).imp C).allFuture) :
    Γ ⊢[fc] C :=
  Discrete.induction tmDiscreteFuture tmDiscretePast hFrame Γ hFact hNow hFuture

/-- The Since mirror of the generalizing induction rule. -/
def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : Formula) :
    ⊢[fc]
      ((Formula.prev (e.or (g.and C))).imp C).imp
        (((Formula.prev (e.or (g.and C))).imp C).allPast.imp
          ((Formula.snce g e).imp C)) :=
  Discrete.inductionRule tmDiscretePast tmDiscreteFuture hFrame g e C

/-- Apply Since induction while retaining all current and persistent assumptions. -/
def sinceInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.snce g e)
    (hNow : Γ ⊢[fc] (Formula.prev (e.or (g.and C))).imp C)
    (hPast : Γ ⊢[fc] ((Formula.prev (e.or (g.and C))).imp C).allPast) :
    Γ ⊢[fc] C :=
  Discrete.induction tmDiscretePast tmDiscreteFuture hFrame Γ hFact hNow hPast

/-- `forwardInvariantRule`'s statement, derived from the generalizing induction rule. -/
def forwardInvariantOfInduction (A : Formula) :
    ⊢[FrameClass.ZTime] A.imp ((A.imp A.next).imp
      ((A.imp A.next).allFuture.imp A.allFuture)) :=
  Discrete.invariantOfInduction tmDiscreteFuture tmDiscretePast le_rfl A

/-- The past mirror of the invariance recovery. -/
def pastInvariantOfInduction (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) :
    ⊢[fc] A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast)) :=
  Discrete.invariantOfInduction tmDiscretePast tmDiscreteFuture hFrame A

/-- Apply forward invariance while retaining all current and persistent assumptions. -/
def forwardInvariant {Γ : Context} {A : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : Γ ⊢[fc] A) (hNow : Γ ⊢[fc] A.imp A.next)
    (hFuture : Γ ⊢[fc] (A.imp A.next).allFuture) : Γ ⊢[fc] A.allFuture :=
  Discrete.invariant tmDiscreteFuture tmDiscretePast hFrame Γ hInit hNow hFuture

/-- Apply past invariance with its current and strict-past one-step guarantees. -/
def pastInvariant {Γ : Context} {A : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : Γ ⊢[fc] A) (hNow : Γ ⊢[fc] A.imp A.prev)
    (hPast : Γ ⊢[fc] (A.imp A.prev).allPast) : Γ ⊢[fc] A.allPast :=
  Discrete.invariant tmDiscretePast tmDiscreteFuture hFrame Γ hInit hNow hPast

/-! ## TM's dense-time and real-time bundles

The remaining two frame classes. Each field is a closed TM schema that already exists; the one
derivation here is the past direction's DN, which TM has no axiom for and which was previously a
`private` schema inside `TemporalDense.lean`. It is a FIELD now rather than a rule, so it is
derived once per language instead of once per rule.
-/

/-- The past mirror of DN as a closed schema, by native time reflection of DN itself. -/
def tmDensityPast {fc : FrameClass} (hFrame : FrameClass.Dense ≤ fc) (φ : Formula) :
    ⊢[fc] φ.allPast.allPast.imp φ.allPast :=
  DerivedAxioms.ofReflect (LinearityDerived.density hFrame φ.reflectTime)
    (by simp [Formula.reflectTime, Formula.allFuture, Formula.allPast, Formula.neg,
      Formula.reflect_time_involution])

/-- TM's future-direction dense-time data. -/
def tmDenseFuture : DenseStep Formula DerivationTree tmFutureTense where
  density h φ := LinearityDerived.density h φ

/-- TM's past-direction dense-time data. -/
def tmDensePast : DenseStep Formula DerivationTree tmPastTense where
  density h φ := tmDensityPast h φ

/-- TM's dense-time capability instance. -/
instance instTemporalDenseTM : TemporalDense Formula DerivationTree where
  future := tmDenseFuture
  past := tmDensePast

/-- TM's real-time data. `continuity` is CO; the two `gap` fields are the Reynolds gap principle
PU and its reflected past mirror; `separation` is SEP. -/
def tmRTime : RTime Formula DerivationTree tmFutureTense tmPastTense tmUntil tmSince
    tmAlways where
  future := { gap := fun h φ => .axiom [] _ (Axiom.prior_U_gap φ) h }
  past := { gap := fun h φ => DerivedAxioms.priorSGap h φ }
  continuity h φ := DedekindDerived.coDerived h φ
  separation h φ := .axiom [] _ (Axiom.sep φ) h

/-- TM's real-time capability instance: the two strict bundles non-optionally, plus the whole
real-time bundle over them and over `tmAlways`. Separate from `instTemporalTM` for the reason
`TemporalRealTime`'s own docstring records. -/
instance instTemporalRealTimeTM : TemporalRealTime Formula DerivationTree where
  strictFuture := tmUntil
  strictPast := tmSince
  rtime := tmRTime
  futureAgrees := rfl
  pastAgrees := rfl

/-! ## TM's per-language dense-time and real-time rule names

One line each, at the bundles above. The two DN rules are the SAME generic declaration at the two
dense bundles, and so are the two gap rules at the two real-time ones.
-/

/-- DN as a contextual rule: a doubly future-universal claim is already future-universal. -/
def denseAllFuture (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allFuture.allFuture) : Γ ⊢[fc] φ.allFuture :=
  Dense.allCollapse tmDenseFuture hFrame Γ h

/-- The past mirror of DN as a contextual rule: `H H φ` gives `H φ`. -/
def denseAllPast (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allPast.allPast) : Γ ⊢[fc] φ.allPast :=
  Dense.allCollapse tmDensePast hFrame Γ h

/-- CO as a contextual rule: the triangle step premise and a past-universal claim give the
future-universal claim. -/
def continuity (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hStep : Γ ⊢[fc] (φ.allPast.imp φ.allPast.someFuture).always)
    (hPast : Γ ⊢[fc] φ.allPast) : Γ ⊢[fc] φ.allFuture :=
  RTime.continuityRule tmRTime hFrame Γ hStep hPast

/-- PU as a contextual rule: an unbounded `φ`-segment with a future gap has a definable upper
endpoint. -/
def priorUGap (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hUntil : Γ ⊢[fc] Formula.untl φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.someFuture) :
    Γ ⊢[fc] Formula.untl φ (Formula.or φ.neg (Formula.kPlus φ.neg)) :=
  RTime.gapRule tmRTime.future hFrame Γ hUntil hGap

/-- The past mirror of PU as a contextual rule, over the reflected gap principle. -/
def priorSGapRule (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hSince : Γ ⊢[fc] Formula.snce φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.somePast) :
    Γ ⊢[fc] Formula.snce φ (Formula.or φ.neg (Formula.kMinus φ.neg)) :=
  RTime.gapRule tmRTime.past hFrame Γ hSince hGap

/-- SEP as a contextual rule: a `K⁺`-claim with no last `φ`-point separates into `K⁺` and `K⁻`. -/
def separation (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hNow : Γ ⊢[fc] φ.kPlus)
    (hNoLast : Γ ⊢[fc] (Formula.kPlus (Formula.and φ (Formula.untl φ.neg φ))).neg) :
    Γ ⊢[fc] Formula.kPlus (Formula.and φ.kPlus φ.kMinus) :=
  RTime.separationRule tmRTime hFrame Γ hNow hNoLast

/-- TM's reflective leaf-closer capability instance, and the ONLY instance of this class in the
project. `tautologyDerivableFc'` is the transfer; `denote_eq_denoteSig` rewrites its conclusion
into the class's signature-generic form.

TM⁺ deliberately declares no counterpart. That absence is the whole mechanism by which `lclose`
refuses a TM⁺ goal: synthesis fails, the elaborator catches the failure, and the message names
the goal's own calculus through its `Boolean` instance rather than comparing a language tag. -/
noncomputable instance instPropositionalClosureTM :
    PropositionalClosure Formula DerivationTree where
  tautology {fc} p env h := by
    rw [← FormalSystem.Metalogic.Decidability.Propositional.PropForm.denote_eq_denoteSig]
    exact FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc' p h env fc

/-! ## TM's linearity case rules and capability instance

Each rule is the declaration that was in `TemporalLinearity.lean` before that module became the
interface, with its body unchanged: the TM source applied by `ctxMp`, then one application of
`Temporal.linearCasesR` -- or `linearCasesL` for Since, whose source is left-associated. The
disjunct order and the association of each source are absorbed HERE, which is why no field of
`TemporalLinear` fixes either and no rotation lemma exists.
-/

/-- Three-way ordered case analysis from two future eventualities.

`tempLinearityLegacyAt` turns `Fφ ∧ Fψ` into `F(φ ∧ ψ) ∨ (F(φ ∧ Fψ) ∨ F(Fφ ∧ ψ))` -- CN's order,
right-associated -- so `Temporal.linearCasesR` discharges the three cases against the premises
in the same order. -/
def futureLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.someFuture)
    (h₂ : Γ ⊢[fc] ψ.someFuture)
    (hTogether : Γ ⊢[fc] (Formula.someFuture (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.someFuture (φ.and ψ.someFuture)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.someFuture (φ.someFuture.and ψ)).imp χ) : Γ ⊢[fc] χ :=
  Temporal.linearCasesR Γ _ _ _ χ
    (ctxMp (FormalSystem.Theorems.LinearityDerived.tempLinearityLegacyAt Γ φ ψ)
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- The past mirror of `futureLinearityCases`.

`tempLinearityPast` carries CN's order right-associated, exactly as `tempLinearityLegacy` does,
so premise order and disjunct order coincide here too. -/
def pastLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.somePast)
    (h₂ : Γ ⊢[fc] ψ.somePast)
    (hTogether : Γ ⊢[fc] (Formula.somePast (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.somePast (φ.and ψ.somePast)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.somePast (φ.somePast.and ψ)).imp χ) : Γ ⊢[fc] χ :=
  Temporal.linearCasesR Γ _ _ _ χ
    (ctxMp (FormalSystem.Theorems.LinearityDerived.tempLinearityPastAt Γ φ ψ)
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Until facts.

`Axiom.linear_until` is the paper's CN verbatim: the three disjuncts share the guard `φ ∧ χ` and
only the events vary, in CN's order, right-associated. -/
def untilLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.untl φ ψ)
    (h₂ : Γ ⊢[fc] Formula.untl χ θ)
    (hTogether : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.untl (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ :=
  Temporal.linearCasesR Γ _ _ _ ρ
    (ctxMp (thmIn (DerivationTree.axiom [] _ (Axiom.linear_until φ ψ χ θ)
      (FrameClass.base_le fc))) (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Since facts.

`DerivedAxioms.linearSince` is LEFT-associated, `(A ∨ B) ∨ C`, so `Temporal.linearCasesL` is the
elimination that reads it. The caller's premise order is unaffected: `linearCasesL` takes its
three case premises in disjunct order too, and this source's disjunct order is CN's. -/
def sinceLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.snce φ ψ)
    (h₂ : Γ ⊢[fc] Formula.snce χ θ)
    (hTogether : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.snce (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ :=
  Temporal.linearCasesL Γ _ _ _ ρ
    (ctxMp (FormalSystem.ProofSystem.DerivedAxioms.linearSinceAt Γ φ ψ χ θ)
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- TM's linearity capability instance. Every field cites the declaration above verbatim: zero
new proofs, and the two strict bundles re-supplied non-optionally as `TemporalDiscrete` does. -/
instance instTemporalLinearTM : TemporalLinear Formula DerivationTree where
  strictFuture := tmUntil
  strictPast := tmSince
  futureCases h₁ h₂ hT hF hS := futureLinearityCases h₁ h₂ hT hF hS
  pastCases h₁ h₂ hT hF hS := pastLinearityCases h₁ h₂ hT hF hS
  untilCases h₁ h₂ hT hF hS := untilLinearityCases h₁ h₂ hT hF hS
  sinceCases h₁ h₂ hT hF hS := sinceLinearityCases h₁ h₂ hT hF hS
  futureAgrees := rfl
  pastAgrees := rfl

end FormalSystem.Theorems.ProofMode
