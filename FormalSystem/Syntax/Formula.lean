/-
Copyright (c) 2025 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Syntax.Atom
import FormalSystem.Syntax.Connectives
import FormalSystem.Syntax.ConnectivesElab

/-!
# Formula - Syntax for Bimodal Logic TM

This module defines the core syntax for the bimodal logic TM (Tense and Modality),
combining S5 modal logic with linear temporal logic.

## Main Definitions

- `Formula`: Inductive type representing TM formulas with 6 constructors
- `Formula.complexity`: Structural complexity measure for formulas
- `Formula.neg`, `Formula.and`, `Formula.or`: Derived Boolean operators
- `Formula.diamond`: Derived modal possibility operator
- `Formula.always`, `Formula.sometimes`: Derived universal/existential temporal operators
- `Formula.reflectTime`: Time reflection transformation

## Main Results

- `DecidableEq Formula`: Formulas have decidable equality
- `Countable Formula`: Formulas are countable (for completeness proofs)
- `reflect_time_involution`: Reflecting time twice gives identity

## Implementation Notes

- Atoms are represented as `Atom` (structured type with base string and optional fresh index)
- This enables freshness: for any finite set of atoms, there exists an atom not in the set
- Bot (⊥) is primitive; negation is derived via implication
- Box (□) is primitive; diamond (◇) is derived via De Morgan duality
- `untl` and `snce` are primitive temporal operators
- `allPast`, `allFuture`, `somePast`, `someFuture` are derived via `def` abbreviations
- `always`, `sometimes` are derived from these

## Naming Convention

Follows the `box`/`□` pattern with descriptive function names:
- Universal temporal: `allPast` (H), `allFuture` (G)
- Existential temporal: `somePast` (P), `someFuture` (F)
- Derived: `always` (△), `sometimes` (▽)

Use method syntax: `φ.allPast`, `φ.someFuture`, etc.

## References

* `docs/user-guide/architecture.md` — TM logic specification
* `docs/development/LEAN_STYLE_GUIDE.md` — Coding conventions
-/

namespace FormalSystem.Syntax

/--
Formula type for bimodal logic TM.

A formula is built from 6 primitive constructors:
- Propositional atoms (strings)
- Bottom (⊥, falsum)
- Implication (→)
- Modal necessity (□)
- Until (U, "ψ holds until φ")
- Since (S, "ψ has held since φ")

All other connectives and operators are derived from these primitives:
- G (allFuture) = ¬F(¬φ) where F(φ) = U(φ, ⊤)
- H (allPast) = ¬P(¬φ) where P(φ) = S(φ, ⊤)
- F (someFuture) = U(φ, ⊤)
- P (somePast) = S(φ, ⊤)

**Reference**: Burgess 1982 §1.1 — G, H, F, P defined in terms of U and S.
-/
inductive Formula : Type where
  /-- Propositional atom (variable) -/
  | atom : Atom → Formula
  /-- Bottom (⊥, falsum, contradiction) -/
  | bot : Formula
  /-- Implication (φ → ψ) -/
  | imp : Formula → Formula → Formula
  /-- Modal necessity (□φ, "necessarily φ") -/
  | box : Formula → Formula
  /-- Until, `φ U ψ`. **Argument 1 is the guard, argument 2 is the event.**

      `untl φ ψ` holds at `t` iff the *event* `ψ` is witnessed at some strictly later time `s`,
      and the *guard* `φ` holds at every time in the open interval `(t, s)`:
      `∃ s > t, ψ(s) ∧ ∀ r ∈ (t,s), φ(r)`.

      This is the guard-first order of the paper's `def:BL-semantics`, whose `(until)` clause
      (formerly a clause of the retired `def:BLplus-semantics`, before `BL^+` collapsed into `BL`)
      reads "M,τ,x ⊨ φ until ψ iff M,τ,z ⊨ ψ for some time z > x where M,τ,y ⊨ φ for all y ∈ D
      with x < y < z" — the existential witness is the *second* argument, the universally
      quantified interval condition the *first*. It agrees with the same definition's derived
      operators `future φ := ⊤ until φ` and `Next φ := ⊥ until φ` (`def:BLplus-language`). -/
  | untl : Formula → Formula → Formula
  /-- Since, `φ S ψ`. **Argument 1 is the guard, argument 2 is the event.**

      `snce φ ψ` holds at `t` iff the *event* `ψ` is witnessed at some strictly earlier time `s`,
      and the *guard* `φ` holds at every time in the open interval `(s, t)`:
      `∃ s < t, ψ(s) ∧ ∀ r ∈ (s,t), φ(r)`.

      The past mirror of `untl`, and the guard-first order of `def:BL-semantics`'s `(since)`
      clause; it agrees with `past φ := ⊤ since φ` and `Previous φ := ⊥ since φ`
      (`def:BLplus-language`). -/
  | snce : Formula → Formula → Formula
  deriving Repr, DecidableEq, BEq, Hashable, Countable

instance : HasBot Formula := ⟨Formula.bot⟩
instance : HasImp Formula := ⟨Formula.imp⟩
instance : HasBox Formula := ⟨Formula.box⟩
instance : HasUntl Formula := ⟨Formula.untl⟩
instance : HasSnce Formula := ⟨Formula.snce⟩

/-!
### Infinite and Denumerable Instances

Formula is infinite (via injection from Atom) and denumerable (countable + infinite).
These instances enable enumeration of all formulas for the dovetailed chain construction.
-/

/-- Formula.atom is injective. -/
theorem Formula.atom_injective : Function.Injective Formula.atom := by
  intro a b h
  injection h

/-- Formula is infinite since Atom is infinite and Formula.atom is injective. -/
instance : Infinite Formula := Infinite.of_injective Formula.atom Formula.atom_injective

/-- Formula is denumerable (countable + infinite = bijection with Nat). -/
noncomputable instance : Denumerable Formula := Classical.choice (nonempty_denumerable Formula)

namespace Formula

/-- Create an atom formula from a string (backward compatibility helper).
    Uses `Atom.mkBase` to create a base atom with no fresh index. -/
def atomS (s : String) : Formula := atom (Atom.mkBase s)

/-- Top (⊤, verum, tautology): ⊥ → ⊥ -/
def top : Formula := sig% Sig.top

/-- Literal formula-data expansion of this derived view. -/
theorem top_expand : Formula.top = sig% Sig.top (L := Formula) := rfl

/-- Negation (¬φ) as derived operator: φ → ⊥ -/
def neg (φ : Formula) : Formula := sig% Sig.neg φ

/-- Literal formula-data expansion of this derived view. -/
theorem neg_expand (A : Formula) : A.neg = sig% Sig.neg A := rfl

/--
Existential future operator (Fφ, "φ will be true at some future time").

Derived as: F(φ) = U(φ, ⊤) — "φ eventually, with ⊤ holding until then".
This means: there exists a future time where φ is true.

**DSL Notation**: `F φ`, labelled *Some Future* (the paper's `\future`)
-/
def someFuture (φ : Formula) : Formula := sig% Sig.someFuture φ

/-- Literal formula-data expansion of this derived view. -/
theorem someFuture_expand (A : Formula) : A.someFuture = sig% Sig.someFuture A := rfl

/--
Existential past operator (Pφ, "φ was true at some past time").

Derived as: P(φ) = S(φ, ⊤) — "φ occurred, with ⊤ holding since then".
This means: there exists a past time where φ is true.

**DSL Notation**: `P φ`, labelled *Some Past* (the paper's `\past`)
-/
def somePast (φ : Formula) : Formula := sig% Sig.somePast φ

/-- Literal formula-data expansion of this derived view. -/
theorem somePast_expand (A : Formula) : A.somePast = sig% Sig.somePast A := rfl

/--
Universal future operator (Gφ, "φ will always be true").

Derived as: G(φ) = ¬F(¬φ) = ¬(U(¬φ, ⊤)) — "it is not the case that ¬φ eventually".
This means: φ holds at all strictly future times.

**DSL Notation**: `G φ`, labelled *All Future* (the paper's `\Future`)
-/
def allFuture (φ : Formula) : Formula := sig% Sig.allFuture φ

/-- Literal formula-data expansion of this derived view. -/
theorem allFuture_expand (A : Formula) : A.allFuture = sig% Sig.allFuture A := rfl

/--
Universal past operator (Hφ, "φ has always been true").

Derived as: H(φ) = ¬P(¬φ) = ¬(S(¬φ, ⊤)) — "it is not the case that ¬φ occurred".
This means: φ holds at all strictly past times.

**DSL Notation**: `H φ`, labelled *All Past* (the paper's `\Past`)
-/
def allPast (φ : Formula) : Formula := sig% Sig.allPast φ

/-- Literal formula-data expansion of this derived view. -/
theorem allPast_expand (A : Formula) : A.allPast = sig% Sig.allPast A := rfl

/--
Reynolds' `K⁺` operator: `K⁺A = ¬U(⊤, ¬A)` — "A holds arbitrarily soon in the future",
i.e. A is true throughout some initial segment of the future, or equivalently there is no
future point at which ¬A holds with ⊤ holding until then.

**Source**: Reynolds 1992, abbreviation table, printed p.168; corroborated by
Gabbay-Hodkinson-Reynolds 1994 §10.3.1, which defines `K⁺q = ¬U(⊤, ¬q)`.

**NAME-COLLISION WARNING.** This is NOT the same operator as `kplusFormula` in
`FormalSystem/Metalogic/Expressiveness/Kamp/PriorINF.lean`. That one is
`P.neg ∧ ¬(⊤ U P.neg)` — it carries an extra `¬P` conjunct ("P holds arbitrarily soon after
`t`, *but not at `t` itself*"). Reynolds' and GHR's `K⁺` has no such conjunct. Substituting one
for the other silently transcribes a different axiom. `kplusFormula` also lives in `Metalogic/`,
downstream of `ProofSystem/`, so it is not importable from `Axioms.lean` in any case.

Used to state `Axiom.prior_U_gap` and `Axiom.sep`.
-/
def kPlus (φ : Formula) : Formula := sig% Sig.kPlus φ

/-- Literal formula-data expansion of this derived view. -/
theorem kPlus_expand (A : Formula) : A.kPlus = sig% Sig.kPlus A := rfl

/--
Reynolds' `K⁻` operator: `K⁻A = ¬S(⊤, ¬A)` — the past dual of `kPlus`, "A held arbitrarily
recently in the past".

**Source**: Reynolds 1992, abbreviation table, printed p.168; GHR 1994 §10.3.1
(`K⁻q = ¬S(⊤, ¬q)`).

Same name-collision caveat as `kPlus`: do not confuse with `Metalogic`'s `kminusFormula`.

Used to state `DerivedAxioms.priorSGap` and `Axiom.sep`.
-/
def kMinus (φ : Formula) : Formula := sig% Sig.kMinus φ

/-- Literal formula-data expansion of this derived view. -/
theorem kMinus_expand (A : Formula) : A.kMinus = sig% Sig.kMinus A := rfl

/--
Structural complexity of a formula (number of connectives + 1).

Useful for well-founded recursion and proof complexity analysis.

Pattern-aware cases for derived temporal operators:
- `F(φ) = U(φ, ⊤)` → treated as overhead 1 (matching box), not 4
- `P(φ) = S(φ, ⊤)` → treated as overhead 1 (matching box), not 4
- `G(φ) = ¬F(¬φ) = (U(¬φ, ⊤) → ⊥)` → treated as overhead 1 (matching box), not 8
- `H(φ) = ¬P(¬φ) = (S(¬φ, ⊤) → ⊥)` → treated as overhead 1 (matching box), not 8

This enables bimodal G/H formulas to appear at c5-c7 instead of c11+.
-/
def complexity : Formula → Nat
  | atom _ => 1
  | bot => 1
  -- always(φ) = H(φ) ∧ φ ∧ G(φ) → 1 + φ.complexity
  -- Expansion: imp (imp (imp (snce (imp bot bot) (imp φ bot)) bot) (imp (imp (imp φ₂ (imp (imp
  -- (untl (imp φ₃ bot) (imp bot bot)) bot) bot)) bot) bot)) bot
  | imp
    (imp (imp (snce (imp bot bot) (imp _φ1 bot)) bot)
      (imp (imp (imp _φ2 (imp (imp (untl (imp bot bot) (imp _φ3 bot)) bot) bot)) bot) bot)) bot =>
      1 + _φ1.complexity
  -- sometimes(φ) = ¬always(¬φ) → 1 + φ.complexity
  -- Expansion: imp (always(neg φ)) bot
  | imp
    (imp
      (imp (imp (snce (imp bot bot) (imp (imp _φ1 bot) bot)) bot)
        (imp
          (imp (imp (imp _φ2 bot) (imp (imp (untl (imp bot bot) (imp (imp _φ3 bot) bot)) bot) bot))
            bot) bot)) bot) bot => 1 + _φ1.complexity
  -- weakFuture(φ) = φ ∧ G(φ) → 1 + φ.complexity
  -- Expansion: imp (imp φ (imp (imp (untl (imp φ₂ bot) (imp bot bot)) bot) bot)) bot
  | imp (imp _φ1 (imp (imp (untl (imp bot bot) (imp _φ2 bot)) bot) bot)) bot => 1 + _φ1.complexity
  -- weakPast(φ) = φ ∧ H(φ) → 1 + φ.complexity
  -- Expansion: imp (imp φ (imp (imp (snce (imp φ₂ bot) (imp bot bot)) bot) bot)) bot
  | imp (imp _φ1 (imp (imp (snce (imp bot bot) (imp _φ2 bot)) bot) bot)) bot => 1 + _φ1.complexity
  -- WU(φ, ψ) = weakUntil φ ψ = (untl ψ φ).or ψ.allFuture → 1 + φ.complexity + ψ.complexity
  | imp (imp (untl ψ φ) bot) (imp (untl (imp bot bot) (imp _ψ2 bot)) bot) =>
    1 + φ.complexity + ψ.complexity
  -- WS(φ, ψ) = weakSince φ ψ = (snce ψ φ).or ψ.allPast → 1 + φ.complexity + ψ.complexity
  | imp (imp (snce ψ φ) bot) (imp (snce (imp bot bot) (imp _ψ2 bot)) bot) =>
    1 + φ.complexity + ψ.complexity
  -- diamond(φ) = ¬□¬φ = imp (box (imp φ bot)) bot → 1 + φ.complexity
  | imp (box (imp φ bot)) bot => 1 + φ.complexity
  -- G(φ) = imp (untl (imp bot bot) (imp φ bot)) bot → 1 + φ.complexity
  | imp (untl (imp bot bot) (imp φ bot)) bot => 1 + φ.complexity
  -- H(φ) = imp (snce (imp bot bot) (imp φ bot)) bot → 1 + φ.complexity
  | imp (snce (imp bot bot) (imp φ bot)) bot => 1 + φ.complexity
  -- R(φ, ψ) = release φ ψ = (untl φ.neg ψ.neg).neg → 1 + φ.complexity + ψ.complexity
  | imp (untl (imp ψ bot) (imp φ bot)) bot => 1 + φ.complexity + ψ.complexity
  -- T(φ, ψ) = trigger φ ψ = (snce φ.neg ψ.neg).neg → 1 + φ.complexity + ψ.complexity
  | imp (snce (imp ψ bot) (imp φ bot)) bot => 1 + φ.complexity + ψ.complexity
  | imp φ ψ => 1 + φ.complexity + ψ.complexity
  | box φ => 1 + φ.complexity
  -- next(φ) = untl bot φ → 1 + φ.complexity
  | untl .bot φ => 1 + φ.complexity
  -- F(φ) = untl (imp bot bot) φ → 1 + φ.complexity
  | untl (imp bot bot) φ => 1 + φ.complexity
  -- M(φ, ψ) = strongRelease φ ψ = untl (and ψ φ) ψ → 2 + φ.complexity + ψ.complexity
  | untl _ψ2 (imp (imp ψ (imp φ bot)) bot) => 2 + φ.complexity + ψ.complexity
  | untl ψ φ => 1 + φ.complexity + ψ.complexity
  -- prev(φ) = snce bot φ → 1 + φ.complexity
  | snce .bot φ => 1 + φ.complexity
  -- P(φ) = snce (imp bot bot) φ → 1 + φ.complexity
  | snce (imp bot bot) φ => 1 + φ.complexity
  -- ST(φ, ψ) = strongTrigger φ ψ = snce (and ψ φ) ψ → 2 + φ.complexity + ψ.complexity
  | snce _ψ2 (imp (imp ψ (imp φ bot)) bot) => 2 + φ.complexity + ψ.complexity
  | snce ψ φ => 1 + φ.complexity + ψ.complexity

/-! The complexity of each unary temporal operator is pinned by `#guard` rows in
`Tests/BimodalTest/Syntax/FormulaTest.lean`. -/

/-!
### BEq Reflexivity

The derived BEq instance for Formula compares structurally. We prove
that it's reflexive to enable `beq_self_eq_true` for Formula and types
containing Formula (like SignedFormula).
-/

/-- Helper lemmas for derived BEq definitional equalities. -/
private theorem beq_imp_eq (a b c d : Formula) :
    (imp a b == imp c d) = ((a == c) && (b == d)) := rfl

private theorem beq_box_eq (a b : Formula) :
    (box a == box b) = (a == b) := rfl

private theorem beq_untl_eq (a b c d : Formula) :
    (untl a b == untl c d) = ((a == c) && (b == d)) := rfl

private theorem beq_snce_eq (a b c d : Formula) :
    (snce a b == snce c d) = ((a == c) && (b == d)) := rfl

/-- BEq on Formula is reflexive. -/
theorem beq_refl (φ : Formula) : (φ == φ) = true := by
  induction φ with
  | atom p => exact @beq_self_eq_true Atom _ _ p
  | bot => rfl
  | imp a b iha ihb => rw [beq_imp_eq, iha, ihb]; rfl
  | box a ih => rw [beq_box_eq, ih]
  | untl a b iha ihb => rw [beq_untl_eq, iha, ihb]; rfl
  | snce a b iha ihb => rw [beq_snce_eq, iha, ihb]; rfl

instance : ReflBEq Formula where
  rfl := beq_refl _

/-- BEq on Formula is injective: if `φ == ψ = true` then `φ = ψ`. -/
theorem eq_of_beq {φ ψ : Formula} (h : (φ == ψ) = true) : φ = ψ := by
  induction φ generalizing ψ with
  | atom p =>
    match ψ with
    | atom q =>
      have heq : (atom p == atom q) = (p == q) := rfl
      rw [heq] at h; exact congrArg atom (beq_iff_eq.mp h)
    | bot | imp _ _ | box _ | untl _ _ | snce _ _ => exact nomatch h
  | bot =>
    match ψ with
    | bot => rfl
    | atom _ | imp _ _ | box _ | untl _ _ | snce _ _ => exact nomatch h
  | imp a b iha ihb =>
    match ψ with
    | imp c d =>
      have heq : (imp a b == imp c d) = ((a == c) && (b == d)) := rfl
      rw [heq] at h; simp only [Bool.and_eq_true] at h
      exact congrArg₂ imp (iha h.1) (ihb h.2)
    | atom _ | bot | box _ | untl _ _ | snce _ _ => exact nomatch h
  | box a ih =>
    match ψ with
    | box c =>
      have heq : (box a == box c) = (a == c) := rfl
      rw [heq] at h; exact congrArg box (ih h)
    | atom _ | bot | imp _ _ | untl _ _ | snce _ _ => exact nomatch h
  | untl a b iha ihb =>
    match ψ with
    | untl c d =>
      have heq : (untl a b == untl c d) = ((a == c) && (b == d)) := rfl
      rw [heq] at h; simp only [Bool.and_eq_true] at h
      exact congrArg₂ untl (iha h.1) (ihb h.2)
    | atom _ | bot | imp _ _ | box _ | snce _ _ => exact nomatch h
  | snce a b iha ihb =>
    match ψ with
    | snce c d =>
      have heq : (snce a b == snce c d) = ((a == c) && (b == d)) := rfl
      rw [heq] at h; simp only [Bool.and_eq_true] at h
      exact congrArg₂ snce (iha h.1) (ihb h.2)
    | atom _ | bot | imp _ _ | box _ | untl _ _ => exact nomatch h

instance : LawfulBEq Formula where
  eq_of_beq := eq_of_beq
  rfl := beq_refl _

/--
Modal depth: nesting level of modal operators (□, ◇).

Computes the maximum nesting depth of box operators in a formula.
Useful for heuristic scoring in proof search - deeply nested modalities
require more modal K applications.

Examples:
- `modalDepth (atom "p")` = 0
- `modalDepth (box (atom "p"))` = 1
- `modalDepth (box (box (atom "p")))` = 2
- `modalDepth (imp (box p) (box q))` = 1
-/
def modalDepth : Formula → Nat
  | atom _ => 0
  | bot => 0
  | imp φ ψ => max φ.modalDepth ψ.modalDepth
  | box φ => 1 + φ.modalDepth
  | untl ψ φ => max φ.modalDepth ψ.modalDepth
  | snce ψ φ => max φ.modalDepth ψ.modalDepth

/--
Temporal depth: nesting level of temporal operators (G, F, H, P).

Computes the maximum nesting depth of temporal operators in a formula.
Useful for heuristic scoring in proof search - deeply nested temporal
operators require more temporal K applications.

Examples:
- `temporalDepth (atom "p")` = 0
- `temporalDepth (allFuture (atom "p"))` = 1
- `temporalDepth (allFuture (allFuture (atom "p")))` = 2
- `temporalDepth (imp (allFuture p) (allPast q))` = 1
-/
def temporalDepth : Formula → Nat
  | atom _ => 0
  | bot => 0
  | imp φ ψ => max φ.temporalDepth ψ.temporalDepth
  | box φ => φ.temporalDepth
  | untl ψ φ => 1 + max φ.temporalDepth ψ.temporalDepth
  | snce ψ φ => 1 + max φ.temporalDepth ψ.temporalDepth

/--
Count implication operators in a formula.

Counts the number of → operators in a formula.
Useful for heuristic scoring - more implications mean more modus ponens opportunities.

Examples:
- `countImplications (atom "p")` = 0
- `countImplications (imp p q)` = 1
- `countImplications (imp (imp p q) r)` = 2
- `countImplications (imp p (imp q r))` = 2
-/
def countImplications : Formula → Nat
  | atom _ => 0
  | bot => 0
  | imp φ ψ => 1 + φ.countImplications + ψ.countImplications
  | box φ => φ.countImplications
  | untl ψ φ => φ.countImplications + ψ.countImplications
  | snce ψ φ => φ.countImplications + ψ.countImplications

/--
Conjunction (φ ∧ ψ) as derived operator: ¬(φ → ¬ψ)
-/
def and (φ ψ : Formula) : Formula := sig% Sig.and φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem and_expand (A B : Formula) : A.and B = sig% Sig.and A B := rfl

/--
Disjunction (φ ∨ ψ) as derived operator: ¬φ → ψ
-/
def or (φ ψ : Formula) : Formula := sig% Sig.or φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem or_expand (A B : Formula) : A.or B = sig% Sig.or A B := rfl

/--
Biconditional (φ ↔ ψ) as derived operator: (φ → ψ) ∧ (ψ → φ)
-/
def iff (φ ψ : Formula) : Formula := sig% Sig.iff φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem iff_expand (A B : Formula) : A.iff B = (A.imp B).and (B.imp A) := rfl

/--
Modal diamond/possibility (◇φ) as derived operator: ¬□¬φ
-/
def diamond (φ : Formula) : Formula := sig% Sig.diamond φ

/-- Literal formula-data expansion of this derived view. -/
theorem diamond_expand (A : Formula) : A.diamond = A.neg.box.neg := rfl

/--
Temporal 'always' operator (△φ, "eternal truth" - φ holds at all times).

Following JPL paper §sec:Appendix definition:
  `always φ := H φ ∧ φ ∧ G φ`

This means φ holds at all past times, at the present time, and at all future times.
This is the "eternal truth" or "omnitemporality" operator.

**Paper Reference**: Line 427 defines `△φ := Hφ ∧ φ ∧ Gφ`

Note: The paper uses this definition for the TL axiom `△φ → G(Hφ)` which
is trivially valid: if φ holds at ALL times, then at any future time z,
φ holds at all times w < z (since "all times" includes all such w).
-/
def always (φ : Formula) : Formula := sig% Sig.always φ

/-- Literal formula-data expansion of this derived view. -/
theorem always_expand (A : Formula) : A.always = sig% Sig.always A := rfl

/--
The paper's **CO** formula (Cauchy/completeness-of-order principle), as a *named abbreviation*:

  `CO(φ) := △(Hφ → F(Hφ)) → (Hφ → Gφ)`

**Source**: JPL paper anchor `CO`, verbatim:
"`\aitem{CO} $\always(\Past\varphi \rightarrow \future\Past\varphi) \rightarrow
(\Past\varphi \rightarrow \Future\varphi)$.\leanfoot{DedekindDerived.coDerived}`"
The trailing `\leanfoot` is the paper's own citation of this repository's derivation of CO,
appended in the 2026-10-15 wave; the formula itself did not move.
**Retired anchor**: this used to be quoted from `TMP-CO`, the `BL^+` restatement inside the old
`def:TMplus-c`; the paper's 2026-09 wave dropped that restatement (`def:BX-r` derives CO from PU
instead of displaying it again), so `TMP-CO` is recorded `DANGLING` in
`docs/reference/paper-definitions-of-record.md` and the plain `CO` anchor is the live, pinned one.
The formula is unchanged. In `def:BX-r` CO is a *derived theorem* of the dense-and-complete
extension, not a further axiom.

**Operator resolution (important).** The `△` here is the **temporal** triangle
`Formula.always` — i.e. `△ψ = Hψ ∧ ψ ∧ Gψ` (see `Formula.always` immediately above) — and
**not** the modal box `Formula.box`. Writing `□` in its place transcribes a different axiom.
The four constituent operators are `Formula.allPast` (H), `Formula.someFuture` (F),
`Formula.allFuture` (G), and `Formula.always` (△).

**This is an abbreviation, not an `Axiom` constructor.** This repository's official
Dedekind-class axiom basis remains the Reynolds triple `Axiom.prior_U_gap` /
`DerivedAxioms.priorSGap` / `Axiom.sep`; CO is a *derived* object over that basis. See
`FormalSystem/Theorems/DedekindDerived.lean` (proof-theoretic side) and
`FormalSystem/Metalogic/SoundnessLemmas/CoValidity.lean` (`co_valid`, the semantic side).
The converse direction — CO deriving the Reynolds gap axioms — **fails**, and the failure is
machine-checked in `FormalSystem.Metalogic.Independence.CoNotPriorU`; see also the Layer 9
discussion in `FormalSystem/ProofSystem/Axioms.lean`.
-/
def co (φ : Formula) : Formula :=
  (Formula.always (φ.allPast.imp φ.allPast.someFuture)).imp (φ.allPast.imp φ.allFuture)

/-- Literal formula-data expansion of this derived view. -/
theorem co_expand (A : Formula) :
    A.co = (Formula.always (A.allPast.imp A.allPast.someFuture)).imp
      (A.allPast.imp A.allFuture) := rfl

/-- Next-step operator: X(phi) = `untl bot phi`, rendered `U(phi, bot)` in the prefix notation
    (which is event-first, the reverse of the constructor's guard-first arguments).
    X(phi) at t means phi holds at t+1 (event=phi at immediate successor, guard=bot vacuous). -/
def next (φ : Formula) : Formula := sig% Sig.next φ

/-- Literal formula-data expansion of this derived view. -/
theorem next_expand (A : Formula) : A.next = Formula.untl Formula.bot A := rfl

/-- Previous-step operator: Y(phi) = `snce bot phi`, rendered `S(phi, bot)` in the prefix notation
    (which is event-first, the reverse of the constructor's guard-first arguments).
    Y(phi) at t means phi holds at t-1 (event=phi at immediate predecessor, guard=bot vacuous). -/
def prev (φ : Formula) : Formula := sig% Sig.prev φ

/-- Literal formula-data expansion of this derived view. -/
theorem prev_expand (A : Formula) : A.prev = Formula.snce Formula.bot A := rfl

/--
Derived reflexive future operator (G'φ := φ ∧ Gφ, "now and always in the future").

With irreflexive semantics (G uses strict <), this derived operator recovers
the reflexive universal future quantifier: G'φ holds iff φ holds at t AND at
all s > t. This is useful when the reflexive reading is needed.
-/
def weakFuture (φ : Formula) : Formula := φ.and φ.allFuture

/-- Literal formula-data expansion of this derived view. -/
theorem weakFuture_expand (A : Formula) : A.weakFuture = A.and A.allFuture := rfl

/--
Derived reflexive past operator (H'φ := φ ∧ Hφ, "now and always in the past").

With irreflexive semantics (H uses strict <), this derived operator recovers
the reflexive universal past quantifier: H'φ holds iff φ holds at t AND at
all s < t. This is useful when the reflexive reading is needed.
-/
def weakPast (φ : Formula) : Formula := φ.and φ.allPast

/-- Literal formula-data expansion of this derived view. -/
theorem weakPast_expand (A : Formula) : A.weakPast = A.and A.allPast := rfl

/--
Release operator R(φ, ψ) — dual of Until.

Release(φ, ψ) = ¬(¬φ U ¬ψ). Guard-first (`untl guard event`):
`untl ψ.neg φ.neg` = "¬ψ holds until ¬φ becomes true", negating gives release.

Semantically: ψ must hold at all future times until and including when φ first holds
(and if φ never holds, ψ must hold forever).
-/
def release (φ ψ : Formula) : Formula := sig% Sig.release φ ψ

/--
After operator A(φ, ψ) — `def:event-operators`' `After(φ,ψ) := ¬φ U (φ ∧ ψ)`.

Guard-first (`untl guard event`): `untl φ.neg (φ.and ψ)` = "¬φ holds until φ ∧ ψ", so the event
is pinned to the **first** strictly future `φ`-time and `ψ` is read there.

`After(φ,⊤) = ¬φ U φ` therefore says that there is a next `φ`-time; that formula is the guard of
`lem:after-negation`, whose semantic content is
`FormalSystem.Metalogic.SoundnessLemmas.after_negation_valid`.
-/
def after (φ ψ : Formula) : Formula := sig% Sig.after φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem after_expand (A B : Formula) : A.after B = Formula.untl A.neg (A.and B) := rfl

/--
Before operator B(φ, ψ) — `def:event-operators`' `Before(φ,ψ) := Release(ψ,¬φ) ∧ fφ`.

**Argument-order trap.** `Formula.release` takes the paper's `Release` arguments **swapped**:
`Formula.release a b = ¬(¬b U ¬a)` is the paper's `Release(b,a)`. The paper's `Release(ψ,¬φ)` is
therefore `Formula.release φ.neg ψ`, not `Formula.release ψ φ.neg`. The `example` pin below is
what enforces this; see `docs/architecture/untl-snce-argument-order.md`.
-/
def before (φ ψ : Formula) : Formula :=
  (Formula.release φ.neg ψ).and (Formula.someFuture φ)

/-! `def:event-operators`' two equations, pinned against their literal primitive expansions. An
argument order swapped in either operator fails to elaborate here rather than surviving as a
comment. The double negation `φ.neg.neg` in the `before` pin is exactly what substituting `¬φ`
into `Release`'s right-hand side produces, and is deliberately left unsimplified. -/

example (φ ψ : Formula) : after φ ψ = Formula.untl φ.neg (φ.and ψ) := rfl

example (φ ψ : Formula) :
    before φ ψ = ((Formula.untl ψ.neg φ.neg.neg).neg).and (Formula.someFuture φ) := rfl

/--
Weak Until operator W(φ, ψ) — Until without the liveness requirement.

Weak_until(φ, ψ) = (ψ U φ) ∨ G(ψ). Guard-first (`untl guard event`):
`untl ψ φ` = "ψ holds until φ", so weakUntil adds the possibility that
the guard ψ holds forever (the event φ may never occur).
-/
def weakUntil (φ ψ : Formula) : Formula := sig% Sig.weakUntil φ ψ

/--
Trigger operator T(φ, ψ) — dual of Since (past analog of Release).

Trigger(φ, ψ) = ¬(¬φ S ¬ψ). Guard-first (`snce guard event`):
`snce ψ.neg φ.neg` = "¬ψ held since ¬φ was true", negating gives trigger.
-/
def trigger (φ ψ : Formula) : Formula := sig% Sig.trigger φ ψ

/--
Weak Since operator WS(φ, ψ) — Since without the liveness requirement.

Weak_since(φ, ψ) = (ψ S φ) ∨ H(ψ). Guard-first (`snce guard event`):
`snce ψ φ` = "ψ held since φ", so weakSince adds the possibility that
the guard ψ held forever in the past (the event φ may never have occurred).
-/
def weakSince (φ ψ : Formula) : Formula := sig% Sig.weakSince φ ψ

/-- Strong Release operator M(φ, ψ) — ψ U (ψ ∧ φ). Dual of weak until. -/
def strongRelease (φ ψ : Formula) : Formula := Formula.untl ψ (Formula.and ψ φ)

/-- Strong Trigger operator ST(φ, ψ) — ψ S (ψ ∧ φ). Past dual of strong release. -/
def strongTrigger (φ ψ : Formula) : Formula := Formula.snce ψ (Formula.and ψ φ)

/-! The complexity of each binary derived operator is pinned by `#guard` rows in
`Tests/BimodalTest/Syntax/FormulaTest.lean`. -/

/--
Temporal 'sometimes' operator (▽φ, "at some time" - φ holds at some time).

Following JPL paper §sec:Appendix definition:
  `sometimes φ := past φ ∨ φ ∨ future φ`

This means φ holds at some past time, or at the present time, or at some future time.
This is the "sometime" or existential temporal operator, dual to `always`.

**Paper Reference**: Line 427 defines `▽φ := pφ ∨ φ ∨ fφ`
where p = somePast and f = someFuture (existential duals).

Equivalently, `sometimes φ = ¬(always ¬φ)` by De Morgan's laws.
-/
def sometimes (φ : Formula) : Formula := sig% Sig.sometimes φ

/-- Literal formula-data expansion of this derived view. -/
theorem sometimes_expand (A : Formula) : A.sometimes = sig% Sig.sometimes A := rfl

/-- Notation for temporal 'always' operator using upward triangle.
    Represents universal temporal quantification: φ holds at all times (past, present, future).
    Defined as: H φ ∧ φ ∧ G φ
    Unicode: U+25B3 WHITE UP-POINTING TRIANGLE
-/
prefix:80 "△" => Formula.always

/-- Notation for temporal 'sometimes' operator using downward triangle.
    Represents existential temporal quantification: φ holds at some time (past, present, or future).
    Defined as dual: ¬△¬φ (equivalently, P φ ∨ φ ∨ F φ)
    Unicode: U+25BD WHITE DOWN-POINTING TRIANGLE
-/
prefix:80 "▽" => Formula.sometimes

/-! The complexity of each modal and compound temporal operator is pinned by `#guard` rows in
`Tests/BimodalTest/Syntax/FormulaTest.lean`. -/

/--
Time reflection: interchange past and future throughout a formula.

This is the paper's `φ⟨S|U⟩`, the operation behind the time reflection metarule (TR):
if `⊢ φ` then `⊢ reflectTime φ`.

The primitive constructors it exchanges are `untl` ↔ `snce` (with both arguments reflected
recursively); `atom`, `bot`, `imp` and `box` are preserved. Because every tense operator is
defined from `untl`/`snce`, the derived operators follow: `someFuture` ↔ `somePast` and
`allFuture` ↔ `allPast` (see the `reflect_time_*` simp lemmas below).
-/
def reflectTime : Formula → Formula
  | atom s => atom s
  | bot => bot
  | imp φ ψ => imp φ.reflectTime ψ.reflectTime
  | box φ => box φ.reflectTime
  | untl ψ φ => snce ψ.reflectTime φ.reflectTime
  | snce ψ φ => untl ψ.reflectTime φ.reflectTime


/--
Theorem: reflectTime is an involution (applying it twice gives identity).

This is essential for the time reflection rule to be well-behaved.
-/
theorem reflect_time_involution (φ : Formula) :
  φ.reflectTime.reflectTime = φ := by
  induction φ with
  | atom _ => rfl
  | bot => rfl
  | imp _ _ ihp ihq => simp only [reflectTime, ihp, ihq]
  | box _ ih => simp only [reflectTime, ih]
  | untl _ _ ih2 ih1 => simp only [reflectTime, ih1, ih2]
  | snce _ _ ih2 ih1 => simp only [reflectTime, ih1, ih2]


/--
Time reflection distributes over diamond: `reflectTime(◇φ) = ◇(reflectTime φ)`.

Since `diamond φ = φ.neg.box.neg`, and `reflectTime` recurses through
`imp` and `box` without changing their structure (only exchanging allPast/allFuture),
we have:
- `reflectTime(φ.neg.box.neg) = reflectTime(φ.neg).box.neg = (reflectTime φ).neg.box.neg =
  (reflectTime φ).diamond`

Note: `neg φ = φ.imp bot` and `reflectTime bot = bot`, so
`reflectTime (φ.neg) = (reflectTime φ).neg`.
-/
theorem reflect_time_diamond (φ : Formula) :
    φ.diamond.reflectTime = φ.reflectTime.diamond := by
  simp only [diamond, neg, reflectTime]

/--
Time reflection distributes over negation: `reflectTime(¬φ) = ¬(reflectTime φ)`.

Since `neg φ = φ.imp bot` and `reflectTime bot = bot`:
`reflectTime(φ.imp bot) = (reflectTime φ).imp bot = (reflectTime φ).neg`
-/
theorem reflect_time_neg (φ : Formula) :
    φ.neg.reflectTime = φ.reflectTime.neg := by
  simp only [neg, reflectTime]

/-- reflectTime exchanges someFuture and somePast: reflectTime(F(φ)) = P(reflectTime(φ)). -/
@[simp]
theorem reflect_time_some_future (φ : Formula) :
    (someFuture φ).reflectTime = somePast φ.reflectTime := by
  simp only [someFuture, somePast, top, reflectTime]

/-- reflectTime exchanges somePast and someFuture: reflectTime(P(φ)) = F(reflectTime(φ)). -/
@[simp]
theorem reflect_time_some_past (φ : Formula) :
    (somePast φ).reflectTime = someFuture φ.reflectTime := by
  simp only [somePast, someFuture, top, reflectTime]

/-- reflectTime exchanges allFuture and allPast: reflectTime(G(φ)) = H(reflectTime(φ)). -/
@[simp]
theorem reflect_time_all_future (φ : Formula) :
    (allFuture φ).reflectTime = allPast φ.reflectTime := by
  simp only [allFuture, allPast, someFuture, somePast, neg, top, reflectTime]

/-- reflectTime exchanges allPast and allFuture: reflectTime(H(φ)) = G(reflectTime(φ)). -/
@[simp]
theorem reflect_time_all_past (φ : Formula) :
    (allPast φ).reflectTime = allFuture φ.reflectTime := by
  simp only [allPast, allFuture, somePast, someFuture, neg, top, reflectTime]

/-- reflectTime distributes over next/prev: reflectTime(X(phi)) = Y(reflectTime(phi)). -/
theorem reflect_time_next (φ : Formula) :
    φ.next.reflectTime = φ.reflectTime.prev := by
  simp [next, prev, reflectTime]

/-- reflectTime distributes over prev/next: reflectTime(Y(phi)) = X(reflectTime(phi)). -/
theorem reflect_time_prev (φ : Formula) :
    φ.prev.reflectTime = φ.reflectTime.next := by
  simp [prev, next, reflectTime]

/-- reflectTime distributes over strongRelease: reflectTime(M(φ,ψ)) =
ST(reflectTime(φ),reflectTime(ψ)). -/
theorem reflect_time_strong_release (φ ψ : Formula) :
    (Formula.strongRelease φ ψ).reflectTime = Formula.strongTrigger φ.reflectTime
      ψ.reflectTime := by
  simp [strongRelease, strongTrigger, and, reflectTime, reflect_time_neg]

/-- reflectTime distributes over strongTrigger: reflectTime(ST(φ,ψ)) =
M(reflectTime(φ),reflectTime(ψ)). -/
theorem reflect_time_strong_trigger (φ ψ : Formula) :
    (Formula.strongTrigger φ ψ).reflectTime = Formula.strongRelease φ.reflectTime
      ψ.reflectTime := by
  simp [strongRelease, strongTrigger, and, reflectTime, reflect_time_neg]

/-! ### The `reflect_time_norm` simp set

The eleven `reflect_time_*` lemmas above push `reflectTime` through the connectives. Four of
them (`some_future`, `some_past`, `all_future`, `all_past`) also carry `@[simp]`; the other seven
do not, so before this set the complete family was only reachable by naming all eleven. Tagging
them here, in the declaring module, is what guarantees membership at every use site — simp-set
membership is an environment extension, so it has to be established upstream of the users, not
at them. Use as `simp only [reflect_time_norm]`. -/

attribute [reflect_time_norm] reflect_time_involution reflect_time_diamond reflect_time_neg
  reflect_time_some_future reflect_time_some_past reflect_time_all_future
  reflect_time_all_past reflect_time_next reflect_time_prev
  reflect_time_strong_release reflect_time_strong_trigger

/--
Formula requires the single-family/single-time hypotheses in buildSeedAux.
All non-imp formulas need these for propagation. Imp formulas (including
neg-Box, neg-G, neg-H, and generic imp) don't need them because they only
recurse into other imp formulas which also don't need them.
-/
def needsPositiveHypotheses : Formula → Bool
  | Formula.imp _ _ => false  -- All imp cases
  | _ => true  -- atom, bot, box, G, H, until, since

@[simp] theorem needsPositiveHypotheses_atom (s : Atom) :
    (Formula.atom s).needsPositiveHypotheses = true := rfl

@[simp] theorem needsPositiveHypotheses_bot :
    Formula.bot.needsPositiveHypotheses = true := rfl

@[simp] theorem needsPositiveHypotheses_box (psi : Formula) :
    (Formula.box psi).needsPositiveHypotheses = true := rfl

@[simp] theorem needsPositiveHypotheses_untl (p q : Formula) :
    (Formula.untl q p).needsPositiveHypotheses = true := rfl

@[simp] theorem needsPositiveHypotheses_snce (p q : Formula) :
    (Formula.snce q p).needsPositiveHypotheses = true := rfl

@[simp] theorem needsPositiveHypotheses_imp (p q : Formula) :
    (Formula.imp p q).needsPositiveHypotheses = false := rfl

/-!
### Propositional Atoms

The set of propositional atoms (variable names) occurring in a formula.
Used for freshness conditions in the IRR (Irreflexivity) rule.
-/

/-- The set of propositional atoms appearing in a formula. -/
def atoms : Formula → Finset Atom
  | atom s => {s}
  | bot => ∅
  | imp φ ψ => φ.atoms ∪ ψ.atoms
  | box φ => φ.atoms
  | untl ψ φ => φ.atoms ∪ ψ.atoms
  | snce ψ φ => φ.atoms ∪ ψ.atoms

/-- reflectTime preserves atoms: reflecting time does not change which atoms appear. -/
theorem atoms_reflect_time (φ : Formula) : φ.reflectTime.atoms = φ.atoms := by
  induction φ with
  | atom _ => rfl
  | bot => rfl
  | imp _ _ ih1 ih2 => simp only [reflectTime, atoms, ih1, ih2]
  | box _ ih => simp only [reflectTime, atoms, ih]
  | untl _ _ ih2 ih1 => simp only [reflectTime, atoms, ih1, ih2]
  | snce _ _ ih2 ih1 => simp only [reflectTime, atoms, ih1, ih2]

/-!
### Predicate Formulas (for Standard Translation)

The set of subformulas that become predicate symbols in the Reynolds standard
translation: atoms (as `Formula.atom a`) and box-subformulas (as `Formula.box φ`).
-/

/-- The set of formulas treated as predicate symbols in the monadic FO translation:
    atoms `Formula.atom a` and box-subformulas `Formula.box φ`. -/
def predFormulas : Formula → Finset Formula
  | atom a => {atom a}
  | bot => ∅
  | imp φ ψ => φ.predFormulas ∪ ψ.predFormulas
  | box φ => {box φ} ∪ φ.predFormulas
  | untl ψ φ => φ.predFormulas ∪ ψ.predFormulas
  | snce ψ φ => φ.predFormulas ∪ ψ.predFormulas

end Formula

end FormalSystem.Syntax
