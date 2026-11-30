/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Modal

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

/-- TM's double-negation rewrite seed, the generic equivalence read at `DerivationTree`. -/
def doubleNegationIff (A : Formula) :
    ⊢[fc] (A.neg.neg.imp A).and (A.imp A.neg.neg) :=
  Boolean.doubleNegationEquiv DerivationTree A

/-- TM's conjunction-idempotence rewrite seed, the generic equivalence read at
`DerivationTree`. -/
def conjunctionSelfIff (A : Formula) : ⊢[fc] ((A.and A).imp A).and (A.imp (A.and A)) :=
  Boolean.conjunctionSelfEquiv DerivationTree A

end FormalSystem.Theorems.ProofMode
