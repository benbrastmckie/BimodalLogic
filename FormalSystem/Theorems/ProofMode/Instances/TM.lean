/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.ModalBoolean
import FormalSystem.Theorems.ProofMode.TemporalBoolean
import FormalSystem.Theorems.TemporalDerived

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
  deduction Γ A B d := FormalSystem.Metalogic.Core.deductionTheorem Γ A B d
  substContext d hs := ProofMode.substContext d hs
  pairing A B := Combinators.pairing A B
  orElim Γ A B C hOr hAC hBC := Propositional.orElim Γ A B C hOr hAC hBC
  doubleNegation A := Propositional.doubleNegation A
  notNotIntro A := Combinators.notNotIntro A
  contraposeImp A B := Propositional.contraposeImp A B
  impRefl A := Combinators.identity A
  impTrans h₁ h₂ := Combinators.impTrans h₁ h₂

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
  always := tmAlways
  strictFuture := some tmUntil
  strictPast := some tmSince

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

end FormalSystem.Theorems.ProofMode
