/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.TMRules
import FormalSystem.Theorems.ProofMode.Congruence.Basic
import FormalSystem.Metalogic.Decidability.Propositional.PropForm

/-!
# The Boolean interface class and the Boolean-family rules

`Boolean L D` is the object-level interface the whole proof-mode frontend is abstracted over: a
formula type `L` carrying `⊥` and `→`, together with a derivation family
`D : FrameClass → List L → L → Type` and the structural operations the pure rules consume —
assumption, modus ponens, weakening, frame lifting, context substitution — plus the closed
propositional schemata the Boolean rules are built from.

The deduction theorem and disjunction elimination are NOT fields of this class. They are the
two operations that transform a whole derivation rather than extending one, they are the only
classical suppliers left among the Boolean-family operations, and they live in the sibling
`BooleanTransform` class so that a rule using neither — `conjIntro`, which the `lsplit`
elaborator resolves — does not pay their axiom cost. `ConjElim` is separate for the identical
measured reason.

Every other family class extends this one, so a language is a `Boolean` instance first and
gains the operator families it has on top. Instances live in their own per-language modules
under `FormalSystem/Theorems/ProofMode/Instances/`, never here: a further language adds a
module and changes none of these.

The `languageName` field is the only source of a printed language name anywhere in proof mode.
Elaborators read it off the instance the goal resolved rather than from a compiled-in table, so
a diagnostic names the language it is actually talking about and a later language names itself
with no elaborator edit.

**Authoring constraint.** Every argument a generic rule's premises do not determine must be
EXPLICIT, the target context and the derivation family first of all. `mkAppM` fails with
`result contains metavariables` otherwise, because instance synthesis cannot read a carrier that
is still a metavariable. The two closed equivalences at the end take the family explicitly for
exactly this reason, and the registered rewrite seeds are their one-line concrete wrappers: the
registry's validator refuses a seed whose carrier is a type variable.

TM's own concrete plumbing lives in `FormalSystem/Theorems/ProofMode/TMRules.lean`, mirroring
`PlusRules.lean` for TM⁺. The context-inclusion lemmas below stay here: they are already
language-agnostic and have nothing to abstract.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## Checked context inclusions

These four are `{α : Type}`-generic already — the metaprogramming layer builds inclusion proofs
out of them for any formula type.
-/

/-- Context inclusion is reflexive, with the context explicit for metaprogramming. -/
theorem context_refl {α : Type} (Γ : List α) : Γ ⊆ Γ := List.Subset.refl Γ

/-- The empty context is included in any context. -/
theorem context_nil {α : Type} (Γ : List α) : [] ⊆ Γ := List.nil_subset Γ

/-- Extend a checked context inclusion by a proved member. -/
theorem context_cons {α : Type} {A : α} {Γ Δ : List α}
    (hA : A ∈ Δ) (hΓ : Γ ⊆ Δ) : A :: Γ ⊆ Δ := by
  intro ψ hψ
  rcases List.mem_cons.mp hψ with h | h
  · exact h ▸ hA
  · exact hΓ h

/-- Preserve an inclusion when the destination gains an additional assumption. -/
theorem context_weaken_head {α : Type} (A : α) {Γ Δ : List α}
    (h : Γ ⊆ Δ) : Γ ⊆ A :: Δ := by
  intro ψ hψ
  exact List.mem_cons_of_mem A (h hψ)

/-! ## The Boolean interface class -/

/-- The Boolean-family interface: a formula type with `⊥` and `→`, a derivation family over
frame classes and contexts, the structural operations every pure rule consumes, and the closed
propositional schemata the Boolean rules are assembled from.

Each field is supplied by its language's own native declaration — nothing here is proved by a
semantic argument, and no field admits a model-theoretic witness in place of a derivation. -/
class Boolean (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- The language's display name, the only source of a printed language name in proof mode. -/
  languageName : String
  /-- An assumption of the current object context. -/
  assumption : ∀ {fc : FrameClass} (Γ : List L) (A : L), A ∈ Γ → D fc Γ A
  /-- Modus ponens in a common object context. -/
  modusPonens : ∀ {fc : FrameClass} {Γ : List L} {A B : L},
    D fc Γ (HasImp.imp A B) → D fc Γ A → D fc Γ B
  /-- Weakening along a checked context inclusion. -/
  weakening : ∀ {fc : FrameClass} {Γ Δ : List L} {A : L}, D fc Γ A → Γ ⊆ Δ → D fc Δ A
  /-- Lifting a derivation along a frame-class inclusion. -/
  liftFrame : ∀ {fc₁ fc₂ : FrameClass} {Γ : List L} {A : L},
    fc₁ ≤ fc₂ → D fc₁ Γ A → D fc₂ Γ A
  /-- Substitution of a derivation for each assumption of the source context. -/
  substContext : ∀ {fc : FrameClass} {Γ Δ : List L} {A : L},
    D fc Δ A → (∀ ψ, ψ ∈ Δ → D fc Γ ψ) → D fc Γ A
  /-- Closed conjunction introduction, `⊢ A → (B → A ∧ B)`. -/
  pairing : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp A (HasImp.imp B (Sig.and A B)))
  /-- Closed double-negation elimination, `⊢ ¬¬A → A`. -/
  doubleNegation : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (Sig.neg (Sig.neg A)) A)
  /-- Closed double-negation introduction, `⊢ A → ¬¬A`. -/
  notNotIntro : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp A (Sig.neg (Sig.neg A)))
  /-- Closed contraposition, `⊢ (A → B) → (¬B → ¬A)`. -/
  contraposeImp : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (HasImp.imp A B) (HasImp.imp (Sig.neg B) (Sig.neg A)))
  /-- Closed reflexivity of implication, `⊢ A → A`. -/
  impRefl : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp A A)
  /-- Closed transitivity of implication. -/
  impTrans : ∀ {fc : FrameClass} {A B C : L},
    D fc [] (HasImp.imp A B) → D fc [] (HasImp.imp B C) → D fc [] (HasImp.imp A C)
  /-- Closed composition ON THE LEFT: `⊢ (A → B) → ((C → A) → (C → B))`.

  A field rather than a consequence of `impTrans`: `impTrans` composes two derivations, while
  the rewriter's implication-consequent position needs the composition AS A CLOSED SCHEMA, with
  both composands still open. Deriving it from `impTrans` would take three uses of
  `BooleanTransform.deduction`, which is classical in both existing languages and would make
  every Boolean-position rewrite classical; both languages supply this directly at `[propext]`
  (modulo TM⁺'s `Quot.sound`), so the field is strictly cheaper than the derivation. -/
  impPost : ∀ {fc : FrameClass} (A B C : L),
    D fc [] (HasImp.imp (HasImp.imp A B)
      (HasImp.imp (HasImp.imp C A) (HasImp.imp C B)))
  /-- Closed composition ON THE RIGHT: `⊢ (A → B) → ((B → C) → (A → C))`, the flipped
  counterpart of `impPost` and the rewriter's implication-ANTECEDENT position. -/
  impCompose : ∀ {fc : FrameClass} (A B C : L),
    D fc [] (HasImp.imp (HasImp.imp A B)
      (HasImp.imp (HasImp.imp B C) (HasImp.imp A C)))

/-- The two Boolean-family operations that transform a WHOLE derivation rather than extending
one — the deduction theorem and disjunction elimination — in a class of their own rather
than among `Boolean`'s fields, for the same measured reason recorded on `ConjElim` below.

The measurement, per field and not inferred: `Metalogic.Core.deductionTheorem` and
`Propositional.orElim` each reach `[propext, Classical.choice, Quot.sound]`, while all twelve
remaining `Boolean` fields reach exactly `[propext]`. A rule stated over a class depends on the
WHOLE instance it resolves, so holding these two in `Boolean` made every Boolean rule classical
— `conjIntro` among them, which uses neither, and which the proof-mode `lsplit` elaborator
resolves. As a sibling class they cost only the rules that genuinely ask for them, and
`Boolean` itself is `[propext]` at TM.

The boundary this draws is the one `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean`
already documents on the script side: a rule that EXTENDS a derivation by applying a
constructor or a closed schema stays `[propext]`, while a rule that TRANSFORMS a whole
derivation reaches the classical machinery in `FormalSystem/Metalogic/`. -/
class BooleanTransform (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- The deduction theorem, discharging the head assumption. -/
  deduction : ∀ {fc : FrameClass} (Γ : List L) (A B : L),
    D fc (A :: Γ) B → D fc Γ (HasImp.imp A B)
  /-- Disjunction elimination at two implication branches. -/
  orElim : ∀ {fc : FrameClass} (Γ : List L) (A B C : L), D fc Γ (Sig.or A B) →
    D fc Γ (HasImp.imp A C) → D fc Γ (HasImp.imp B C) → D fc Γ C

/-- Conjunction elimination, in a class of its own rather than among `Boolean`'s fields.

The reason is measured, not stylistic. A rule stated over a class depends on the WHOLE instance
it resolves, so every field's axiom profile joins the profile of every rule that reaches the
instance — even a rule that uses none of that field. The two closed
conjunction-elimination schemata are classical suppliers in both languages, alongside the two
`BooleanTransform` fields above: putting them in `Boolean` made TM⁺'s modal carrying rules
`[propext, Classical.choice, Quot.sound]`, where they had been `[propext, Quot.sound]`, through a
field they never touch. As a sibling class they cost only the rules that genuinely ask for
them. -/
class ConjElim (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- Closed left conjunction elimination, `⊢ A ∧ B → A`. -/
  lceImp : ∀ {fc : FrameClass} (A B : L), D fc [] (HasImp.imp (Sig.and A B) A)
  /-- Closed right conjunction elimination, `⊢ A ∧ B → B`. -/
  rceImp : ∀ {fc : FrameClass} (A B : L), D fc [] (HasImp.imp (Sig.and A B) B)

/-- The reflective propositional leaf-closer capability, in a class of its own rather than among
`Boolean`'s fields or as an optional member of it.

A SEPARATE CLASS, and the reason is the diagnostic rather than the axiom profile. A calculus
that lacks this capability declares no instance, so synthesis genuinely FAILS and the `lclose`
elaborator can catch that failure and report it as instance absence — which is what makes the
refusal correct for a later calculus with no elaborator edit, where an optional `none`-valued
member would have required one. `ConjElim` and the temporal capability classes are siblings for
the measured axiom-profile reason instead; this one is a sibling for the refusal mechanism.

**What the field asserts, and why `Boolean` does not already imply it.** Every `Boolean`
instance proves the classical implication/`⊥` tautologies one at a time, by hand. This field
asserts something strictly stronger and quite different in kind: that the calculus has a
REFLECTIVE transfer — a single schema taking any `PropForm` together with a kernel-checked
`isTaut` verdict to a closed derivation of its reflection. That is what `lclose` consumes, and
it exists for TM only, in
`FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'`. TM⁺ is refused not
for lacking propositional completeness but for lacking that transfer.

The statement is signature-generic because `PropForm` names only `var`, `fls` and `imp`:
`PropForm.denoteSig` reflects into any carrier with the two connectives, and
`PropForm.denote_eq_denoteSig` records that it is `denote` at `Formula`. -/
class PropositionalClosure (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- The reflective transfer: a kernel-checked tautology verdict on a `PropForm` yields a closed
  derivation of that form's reflection, at every frame class and under every environment. -/
  tautology : ∀ {fc : FrameClass}
    (p : FormalSystem.Metalogic.Decidability.Propositional.PropForm) (env : Nat → L),
    p.isTaut = true → D fc [] (p.denoteSig env)

/-! ## Generic Boolean rules

Each rule below is proved exactly once, over the class, inside the `Boolean` namespace. The TM
and TM⁺ call sites are the same declaration applied at two instances; no rule names a language.

Each language's per-language name is a ONE-LINE wrapper over the rule here, supplied in that
language's own instance module. The wrapper is what a metaprogrammed `mkAppM` call site can
apply: `mkAppM` allocates a metavariable for an implicit derivation family and does not solve it
from the argument's type, so a generic rule reached that way needs the family supplied, which is
what the elaborator's structural judgment reader does once it carries the derivation head
constant. Until then the wrappers keep every call site resolving.
-/

namespace Boolean

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}

/-- Import a closed derivation into an arbitrary object context. -/
def closedIn (Γ : List L) {A : L} (d : D fc [] A) : D fc Γ A :=
  weakening d (List.nil_subset Γ)

/-- Conjunction introduction in a common object context. -/
def conjIntro {Γ : List L} {A B : L}
    (hA : D fc Γ A) (hB : D fc Γ B) : D fc Γ (Sig.and A B) :=
  modusPonens (modusPonens (closedIn Γ (pairing (D := D) A B)) hA) hB

/-- Cut an established assertion into a derivation, discharging it as the head assumption. -/
def cutIn {Γ : List L} {A B : L}
    (hA : D fc Γ A) (d : D fc (A :: Γ) B) : D fc Γ B :=
  modusPonens (BooleanTransform.deduction Γ A B d) hA

/-- Left conjunction elimination in an arbitrary object context. -/
def conjElimL [ConjElim L D] {Γ : List L} {A B : L} (d : D fc Γ (Sig.and A B)) : D fc Γ A :=
  modusPonens (closedIn Γ (ConjElim.lceImp (D := D) A B)) d

/-- Right conjunction elimination in an arbitrary object context. -/
def conjElimR [ConjElim L D] {Γ : List L} {A B : L} (d : D fc Γ (Sig.and A B)) : D fc Γ B :=
  modusPonens (closedIn Γ (ConjElim.rceImp (D := D) A B)) d

/-- A complete disjunction join whose branch assumptions stay local. -/
def disjCases {Γ : List L} {A B C : L} (h : D fc Γ (Sig.or A B))
    (hA : D fc (A :: Γ) C) (hB : D fc (B :: Γ) C) : D fc Γ C :=
  BooleanTransform.orElim Γ A B C h
    (BooleanTransform.deduction Γ A C hA) (BooleanTransform.deduction Γ B C hB)

/-- Apply an implication under its antecedent as an additional assumption: the converse
direction of `deduction`, needed by every context-lifting rule. -/
def revDeduction {Γ : List L} {A B : L} (d : D fc Γ (HasImp.imp A B)) : D fc (A :: Γ) B :=
  modusPonens (weakening d (List.subset_cons_self A Γ)) (assumption (A :: Γ) A (by simp))

/-- Lift a whole object context under an operator, from that operator's closed necessitation and
closed K distribution. The one recursion every scope-introduction rule in every family is built
from: one declaration, not one per operator per language. -/
def ctxLift (op : L → L)
    (nec : ∀ (A : L), D fc [] A → D fc [] (op A))
    (dist : ∀ (A B : L),
      D fc [] (HasImp.imp (op (HasImp.imp A B)) (HasImp.imp (op A) (op B)))) :
    (Γ : List L) → (φ : L) → D fc Γ φ → D fc (Γ.map op) (op φ)
  | [], φ, d => nec φ d
  | A :: Γ, φ, d =>
      revDeduction
        (modusPonens (closedIn (Γ.map op) (dist A φ))
          (ctxLift op nec dist Γ (HasImp.imp A φ) (BooleanTransform.deduction Γ A φ d)))

/-! ### Closed propositional schemata the interaction families consume

Each of these is a CLOSED formula, so it can be necessitated and then distributed under any
operator — which is how every interaction rule that composes implications under a scope is
assembled. They are stated here, once, rather than in each interaction module: their statements
name only `→`, `⊥` and the connectives derived from them.
-/

/-- Ex falso: anything follows from falsum in any object context. Derived from closed double
negation, which is the only classical principle `Boolean` itself carries; the deduction step
comes from `BooleanTransform`. -/
def efq (Γ : List L) (B : L) (h : D fc Γ HasBot.bot) : D fc Γ B :=
  modusPonens (closedIn Γ (doubleNegation (D := D) B))
    (BooleanTransform.deduction Γ (Sig.neg B) HasBot.bot
      (weakening h (List.subset_cons_self (Sig.neg B) Γ)))

/-- Modus ponens as a closed formula, `⊢ P → ((P → Q) → Q)`. -/
def mpFormula (D : FrameClass → List L → L → Type) [Boolean L D]
    [BooleanTransform L D] {fc : FrameClass} (P Q : L) :
    D fc [] (HasImp.imp P (HasImp.imp (HasImp.imp P Q) Q)) :=
  BooleanTransform.deduction [] P (HasImp.imp (HasImp.imp P Q) Q)
    (BooleanTransform.deduction [P] (HasImp.imp P Q) Q
      (modusPonens
        (assumption (HasImp.imp P Q :: [P]) (HasImp.imp P Q) List.mem_cons_self)
        (assumption (HasImp.imp P Q :: [P]) P (by simp))))

/-- Transitivity of implication as a closed formula,
`⊢ (P → Q) → ((Q → R) → (P → R))`. -/
def impTransFormula (D : FrameClass → List L → L → Type) [Boolean L D]
    [BooleanTransform L D] {fc : FrameClass}
    (P Q R : L) :
    D fc [] (HasImp.imp (HasImp.imp P Q)
      (HasImp.imp (HasImp.imp Q R) (HasImp.imp P R))) :=
  BooleanTransform.deduction [] (HasImp.imp P Q)
      (HasImp.imp (HasImp.imp Q R) (HasImp.imp P R))
    (BooleanTransform.deduction [HasImp.imp P Q] (HasImp.imp Q R) (HasImp.imp P R)
      (let Γ : List L := [HasImp.imp Q R, HasImp.imp P Q]
       BooleanTransform.deduction Γ P R
         (modusPonens
           (assumption (P :: Γ) (HasImp.imp Q R) (by simp [Γ]))
           (modusPonens
             (assumption (P :: Γ) (HasImp.imp P Q) (by simp [Γ]))
             (assumption (P :: Γ) P List.mem_cons_self)))))

/-- Left disjunction introduction as a closed formula, `⊢ A → A ∨ B`. The disjunction is
`¬A → B`, so the body is ex falso under the two assumptions. -/
def orIntroLeft (D : FrameClass → List L → L → Type) [Boolean L D]
    [BooleanTransform L D] {fc : FrameClass} (A B : L) :
    D fc [] (HasImp.imp A (Sig.or A B)) :=
  BooleanTransform.deduction [] A (Sig.or A B)
    (BooleanTransform.deduction [A] (Sig.neg A) B
      (efq (Sig.neg A :: [A]) B
        (modusPonens
          (assumption (Sig.neg A :: [A]) (Sig.neg A) List.mem_cons_self)
          (assumption (Sig.neg A :: [A]) A (by simp)))))

/-- Right disjunction introduction as a closed formula, `⊢ B → A ∨ B`. -/
def orIntroRight (D : FrameClass → List L → L → Type) [Boolean L D]
    [BooleanTransform L D] {fc : FrameClass} (A B : L) :
    D fc [] (HasImp.imp B (Sig.or A B)) :=
  BooleanTransform.deduction [] B (Sig.or A B)
    (BooleanTransform.deduction [B] (Sig.neg A) B
      (assumption (Sig.neg A :: [B]) B (by simp)))

/-- Finite case composition as a closed formula,
`⊢ (A → X) → ((B → X) → (A ∨ B → X))`. -/
def casesFormula (D : FrameClass → List L → L → Type) [Boolean L D]
    [BooleanTransform L D] {fc : FrameClass}
    (A B X : L) :
    D fc [] (HasImp.imp (HasImp.imp A X)
      (HasImp.imp (HasImp.imp B X) (HasImp.imp (Sig.or A B) X))) :=
  BooleanTransform.deduction [] (HasImp.imp A X)
      (HasImp.imp (HasImp.imp B X) (HasImp.imp (Sig.or A B) X))
    (BooleanTransform.deduction [HasImp.imp A X] (HasImp.imp B X) (HasImp.imp (Sig.or A B) X)
      (let Γ : List L := [HasImp.imp B X, HasImp.imp A X]
       BooleanTransform.deduction Γ (Sig.or A B) X
         (let Δ : List L := Sig.or A B :: Γ
          BooleanTransform.orElim Δ A B X
            (assumption Δ (Sig.or A B) List.mem_cons_self)
            (assumption Δ (HasImp.imp A X) (by simp [Δ, Γ]))
            (assumption Δ (HasImp.imp B X) (by simp [Δ, Γ])))))

/-! ### Derivation environments for context substitution

`substContext` consumes a function assigning a derivation to every assumption of the SOURCE
context; these two build that function, and are the nil and cons cases a scope change walks.
Each language used to supply its own pair; one generic pair replaces both.

`consProofs` needs decidable equality on the formula type and cannot avoid it: the membership
hypothesis is a `Prop` disjunction while a derivation is a `Type`, so its head case has to be
DECIDED rather than eliminated. Neither declaration reaches a `Boolean` field, so neither
carries the interface instance's axiom profile. -/

/-- The derivation environment for an empty source context. -/
def nilProofs (Γ : List L) : ∀ ψ, ψ ∈ ([] : List L) → D fc Γ ψ :=
  fun _ h => False.elim (List.not_mem_nil h)

/-- Extend a derivation environment by one established assumption. -/
def consProofs [DecidableEq L] {Γ Δ : List L} {A : L} (hA : D fc Γ A)
    (hs : ∀ ψ, ψ ∈ Δ → D fc Γ ψ) : ∀ ψ, ψ ∈ A :: Δ → D fc Γ ψ := fun ψ hψ =>
  if h : ψ = A then h.symm ▸ hA
  else hs ψ ((List.mem_cons.mp hψ).resolve_left h)

/-! ### Context-shaped disjunction introduction

The two closed schemata above are the right shape for a scope, not for a tactic: the frontend's
`lleft`/`lright` elaborators act on a goal in an arbitrary object context. These two put the
closed schema back into that context, so the elaborators reach ONE declaration each rather
than a per-language name. -/

/-- Left disjunction introduction in an arbitrary object context. -/
def disjIntroL {Γ : List L} (A B : L) (hA : D fc Γ A) : D fc Γ (Sig.or A B) :=
  modusPonens (closedIn Γ (orIntroLeft D A B)) hA

/-- Right disjunction introduction in an arbitrary object context. -/
def disjIntroR {Γ : List L} (A B : L) (hB : D fc Γ B) : D fc Γ (Sig.or A B) :=
  modusPonens (closedIn Γ (orIntroRight D A B)) hB

end Rules

/-! ## The congruence kernel's implication kit, read off the class

`Congruence.Kit` is the closed implication structure the positional rewriter composes along. It
is no longer supplied once per language: the class's `impRefl` and `impTrans` fields determine
it, so there is one kit definition and each language's kit is that definition at its own
instance.
-/

/-- The congruence kernel's implication kit at a frame class, read off the class. -/
def kit {L : Type} [HasBot L] [HasImp L] (D : FrameClass → List L → L → Type) [Boolean L D]
    (fc : FrameClass) : Congruence.Kit L (D fc []) where
  refl A := impRefl A
  trans h₁ h₂ := impTrans h₁ h₂

section ImplicationSteps

/-! The two implication positions as congruence steps. Both have the IDENTITY demand — a
replacement inside an implication needs no scope — so their only content is the closed
composition schema the class supplies, oriented by which side the position is on. Neither
reaches `BooleanTransform`: the measurement that forced `impPost`/`impCompose` into the class is
recorded at those fields. -/

variable {L : Type} [HasBot L] [HasImp L]

/-- Implication ANTECEDENT `x ↦ x → C`: antitone, identity demand. -/
def impLeftStep (D : FrameClass → List L → L → Type) [Boolean L D]
    (C : L) (fc : FrameClass) : Congruence.Step (kit D fc) where
  wrap x := HasImp.imp x C
  demand x := x
  flips := true
  transfer A B := impCompose A B C
  demandMono h := h

/-- Implication CONSEQUENT `x ↦ C → x`: monotone, identity demand. -/
def impRightStep (D : FrameClass → List L → L → Type) [Boolean L D]
    (C : L) (fc : FrameClass) : Congruence.Step (kit D fc) where
  wrap x := HasImp.imp C x
  demand x := x
  flips := false
  transfer A B := impPost A B C
  demandMono h := h

end ImplicationSteps

/-! ## Closed Boolean equivalences

The two generic equivalences the checked rewriter's Boolean seeds are built from. Both take the
derivation family EXPLICITLY: their only other argument is a formula, which fixes `L` but leaves
`D` undetermined, so an implicit carrier would leave instance synthesis reading a metavariable.
-/

section Equivalences

variable {L : Type} [HasBot L] [HasImp L]

/-- Double negation is a closed equivalence, with its reducing orientation first. -/
def doubleNegationEquiv (D : FrameClass → List L → L → Type) [Boolean L D]
    {fc : FrameClass} (A : L) :
    D fc [] (Sig.and (HasImp.imp (Sig.neg (Sig.neg A)) A)
      (HasImp.imp A (Sig.neg (Sig.neg A)))) :=
  conjIntro (doubleNegation (D := D) A) (notNotIntro (D := D) A)

/-- Repeated conjunction is equivalent to its single opaque assertion. -/
def conjunctionSelfEquiv (D : FrameClass → List L → L → Type) [Boolean L D]
    [BooleanTransform L D] [ConjElim L D]
    {fc : FrameClass} (A : L) :
    D fc [] (Sig.and (HasImp.imp (Sig.and A A) A) (HasImp.imp A (Sig.and A A))) :=
  conjIntro (ConjElim.lceImp (D := D) A A)
    (BooleanTransform.deduction [] A (Sig.and A A)
      (conjIntro (assumption (D := D) [A] A (by simp))
        (assumption (D := D) [A] A (by simp))))

end Equivalences

end Boolean

end FormalSystem.Theorems.ProofMode
