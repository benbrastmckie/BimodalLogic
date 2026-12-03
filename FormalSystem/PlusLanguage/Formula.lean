/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Syntax.Formula
import FormalSystem.Syntax.Context
import FormalSystem.Syntax.Connectives

/-!
# `PlusFormula` — the language L⁺: L plus the stability modal `⊡`

This module defines the language **L⁺** obtained from the until/since-primitive language L
(`FormalSystem.Syntax.Formula`) by adding one primitive unary operator, the **stability modal**
`⊡` (`stab`), read "settled at the present world state":

```
φ, ψ ::= pᵢ | ⊥ | φ → ψ | □φ | φ U ψ | φ S ψ | ⊡φ
```

The paper (`possible_worlds.tex`) introduces `⊡` in `def:BLstar-semantics`: `M,τ,x ⊨ ⊡φ` iff
`M,σ,x ⊨ φ` for every possible world `σ ∈ ⟨τ⟩_x`, where `⟨τ⟩_x := {σ ∈ H_F | σ(x) = τ(x)}` is the
set of worlds that share `τ`'s world state at `x`. The dual `⟐φ := ¬⊡¬φ` (`dstab`) and the defined
modals `Will := ⊡G`, `will := ⊡F`, `Could := ⟐G`, `could := ⟐F` are introduced alongside the
Stability clause in subsection *Restricted Modalities* (`sub:RestrictedModalities`).

**Scope.** L⁺ here is L plus `⊡` only, and it is therefore the **⊡-only fragment** of the
manuscript's `\BL^\star` (`sub:Extension`), not a language the manuscript names. `\BL^\star`
additionally carries the hybrid store/recall operators `\timeStore^i, \timeRecall^i,
\worldStore^i, \worldRecall^i`, which change the point of evaluation and would need a different
truth-definition signature; they are **out of scope** for this component, and their
time-register half is what this tree reserves the name L⋆ (`FormalSystem/StarLanguage/`) for.

## Design

`PlusFormula` is a **separate inductive** with a constructor-to-constructor embedding
`ofFormula : Formula → PlusFormula`, mirroring the landed `MinusFormula`/`tr` pattern of
`FormalSystem/MinusLanguage/`. Every derived operator below has the **same right-hand side** as
its `Formula` namesake in `Syntax/Formula.lean`, so that `ofFormula` pushes through each of them
by `rfl` — the `rfl` pins at the end of this file are what the proof-system embedding
(`PlusLanguage/Derivation.lean`) and the atomization transfer
(`Metalogic/Conservativity/Plus/Atomization.lean`) rely on.

## Main Definitions

- `PlusFormula`: seven-constructor inductive type for L⁺; `PlusContext := List PlusFormula`
- Derived operators with `Formula`'s right-hand sides: `top`, `neg`, `and`, `or`, `iff`,
  `diamond`, `someFuture`, `somePast`, `allFuture`, `allPast`, `kPlus`, `kMinus`, `always`,
  `sometimes`, `next`, `prev`, `after`
- The `⊡`-specific operators `dstab` (`⟐`), `Will`, `will`, `Could`, `could`
- `PlusFormula.reflectTime`: the past/future interchange for the TR rule (`stab ↦ stab`)
- `IsPureFuture`, `IsPurePast`: the syntactic purity predicates that guard the pasting axioms
- `ofFormula`, `ofCtx`: the embedding of L into L⁺

## Main Results

- `DecidableEq`, `Countable`, `Infinite`, `Denumerable` for `PlusFormula`
- `reflect_time_involution` and the push-through lemmas for every derived operator
- `IsPureFuture.reflectTime`, `IsPurePast.reflectTime`: `reflectTime` exchanges the purity
  predicates
- `ofFormula_injective`, `ofFormula_ne_stab`, `ofFormula_reflectTime`, `mem_ofCtx`

## Module Invariant

**Nothing under `FormalSystem/PlusLanguage/` imports anything from `FormalSystem/Semantics/`.**
This mirrors the `MinusLanguage/ → Semantics/` prohibition recorded in
`FormalSystem/MinusLanguage/Formula.lean`, and for the same reason: the proof system and its
embedding are purely syntactic. The invariant is **directional** — the converse edge is
permitted and used: `FormalSystem/PlusLanguage/PlusTruth.lean` imports this module to
define `PlusTruthAt` natively on the seven constructors.

## References

* JPL paper `possible_worlds.tex`: `def:BLstar-semantics` (`⟨τ⟩_x` and the `⊡` clause) and
  `sub:RestrictedModalities` (`⟐` and the defined modals); `sub:Extension` — the (out-of-scope)
  store/recall operators
* `FormalSystem/Syntax/Formula.lean` — the L side whose derived operators are mirrored here
* `FormalSystem/MinusLanguage/Formula.lean` — the pattern this component follows
-/

namespace FormalSystem.PlusLanguage

open FormalSystem.Syntax

/--
Formula type for the language L⁺: the six constructors of `Formula` plus the stability modal.

Constructor order and argument order (guard first, event second for `untl`/`snce`) are those of
`FormalSystem.Syntax.Formula`, so that `ofFormula` is constructor-to-constructor.
-/
inductive PlusFormula : Type where
  /-- Propositional atom (variable). -/
  | atom : Atom → PlusFormula
  /-- Bottom (`⊥`, falsum). -/
  | bot : PlusFormula
  /-- Implication (`φ → ψ`). -/
  | imp : PlusFormula → PlusFormula → PlusFormula
  /-- Modal necessity (`□φ`). -/
  | box : PlusFormula → PlusFormula
  /-- Until, `φ U ψ`, guard first and event second, exactly as `Formula.untl`. -/
  | untl : PlusFormula → PlusFormula → PlusFormula
  /-- Since, `φ S ψ`, guard first and event second, exactly as `Formula.snce`. -/
  | snce : PlusFormula → PlusFormula → PlusFormula
  /-- The stability modal `⊡φ` (`def:BLstar-semantics`): `φ` holds in every world sharing the
  present
      world state. -/
  | stab : PlusFormula → PlusFormula
  deriving Repr, DecidableEq, Countable

instance : HasBot PlusFormula := ⟨PlusFormula.bot⟩
instance : HasImp PlusFormula := ⟨PlusFormula.imp⟩
instance : HasBox PlusFormula := ⟨PlusFormula.box⟩
instance : HasUntl PlusFormula := ⟨PlusFormula.untl⟩
instance : HasSnce PlusFormula := ⟨PlusFormula.snce⟩
instance : HasStab PlusFormula := ⟨PlusFormula.stab⟩

/-- `PlusFormula.atom` is injective. -/
theorem PlusFormula.atom_injective : Function.Injective PlusFormula.atom := by
  intro a b h
  injection h

/-- `PlusFormula` is infinite, via the injection of atoms. -/
instance : Infinite PlusFormula :=
  Infinite.of_injective PlusFormula.atom PlusFormula.atom_injective

/-- `PlusFormula` is denumerable (countable + infinite), exactly as `Formula` obtains it. -/
noncomputable instance : Denumerable PlusFormula :=
  Classical.choice (nonempty_denumerable PlusFormula)

/-- Contexts of L⁺ formulas. -/
abbrev PlusContext := List PlusFormula

namespace PlusFormula

/-! ### Derived operators

Each right-hand side is copied verbatim from `Syntax/Formula.lean`, so that `ofFormula`
commutes with it by `rfl` (see the pins at the end of the file). -/

/-- Top (`⊤`): `⊥ → ⊥`. Mirrors `Formula.top`. -/
def top : PlusFormula := sig% Sig.top

/-- Literal formula-data expansion of this derived view. -/
theorem top_expand : PlusFormula.top = sig% FormalSystem.Syntax.Sig.top (L := PlusFormula) := rfl

/-- Negation (`¬φ`): `φ → ⊥`. Mirrors `Formula.neg`. -/
def neg (φ : PlusFormula) : PlusFormula := sig% Sig.neg φ

/-- Literal formula-data expansion of this derived view. -/
theorem neg_expand (A : PlusFormula) : A.neg = sig% FormalSystem.Syntax.Sig.neg A := rfl

/-- Existential future (`Fφ`): `⊤ U φ`. Mirrors `Formula.someFuture`. -/
def someFuture (φ : PlusFormula) : PlusFormula := sig% Sig.someFuture φ

/-- Literal formula-data expansion of this derived view. -/
theorem someFuture_expand (A : PlusFormula) :
    A.someFuture = sig% FormalSystem.Syntax.Sig.someFuture A := rfl

/-- Existential past (`Pφ`): `⊤ S φ`. Mirrors `Formula.somePast`. -/
def somePast (φ : PlusFormula) : PlusFormula := sig% Sig.somePast φ

/-- Literal formula-data expansion of this derived view. -/
theorem somePast_expand (A : PlusFormula) :
    A.somePast = sig% FormalSystem.Syntax.Sig.somePast A := rfl

/-- Universal future (`Gφ`): `¬F¬φ`. Mirrors `Formula.allFuture`. -/
def allFuture (φ : PlusFormula) : PlusFormula := sig% Sig.allFuture φ

/-- Literal formula-data expansion of this derived view. -/
theorem allFuture_expand (A : PlusFormula) :
    A.allFuture = sig% FormalSystem.Syntax.Sig.allFuture A := rfl

/-- Universal past (`Hφ`): `¬P¬φ`. Mirrors `Formula.allPast`. -/
def allPast (φ : PlusFormula) : PlusFormula := sig% Sig.allPast φ

/-- Literal formula-data expansion of this derived view. -/
theorem allPast_expand (A : PlusFormula) :
    A.allPast = sig% FormalSystem.Syntax.Sig.allPast A := rfl

/-- Reynolds' `K⁺`: `¬U(¬φ, ⊤)` in guard-first order. Mirrors `Formula.kPlus`. -/
def kPlus (φ : PlusFormula) : PlusFormula := sig% Sig.kPlus φ

/-- Literal formula-data expansion of this derived view. -/
theorem kPlus_expand (A : PlusFormula) :
    A.kPlus = sig% FormalSystem.Syntax.Sig.kPlus A := rfl

/-- Reynolds' `K⁻`: `¬S(¬φ, ⊤)` in guard-first order. Mirrors `Formula.kMinus`. -/
def kMinus (φ : PlusFormula) : PlusFormula := sig% Sig.kMinus φ

/-- Literal formula-data expansion of this derived view. -/
theorem kMinus_expand (A : PlusFormula) :
    A.kMinus = sig% FormalSystem.Syntax.Sig.kMinus A := rfl

/-- Conjunction (`φ ∧ ψ`): `¬(φ → ¬ψ)`. Mirrors `Formula.and`. -/
def and (φ ψ : PlusFormula) : PlusFormula := sig% Sig.and φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem and_expand (A B : PlusFormula) :
    A.and B = sig% FormalSystem.Syntax.Sig.and A B := rfl

/-- Disjunction (`φ ∨ ψ`): `¬φ → ψ`. Mirrors `Formula.or`. -/
def or (φ ψ : PlusFormula) : PlusFormula := sig% Sig.or φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem or_expand (A B : PlusFormula) :
    A.or B = sig% FormalSystem.Syntax.Sig.or A B := rfl

/-- Biconditional (`φ ↔ ψ`): `(φ → ψ) ∧ (ψ → φ)`. -/
def iff (φ ψ : PlusFormula) : PlusFormula := sig% FormalSystem.Syntax.Sig.iff φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem iff_expand (A B : PlusFormula) : A.iff B = (A.imp B).and (B.imp A) := rfl

/-- Modal possibility (`◇φ`): `¬□¬φ`. Mirrors `Formula.diamond`. -/
def diamond (φ : PlusFormula) : PlusFormula := sig% Sig.diamond φ

/-- Literal formula-data expansion of this derived view. -/
theorem diamond_expand (A : PlusFormula) : A.diamond = A.neg.box.neg := rfl

/-- Temporal `always` (`△φ`): `Hφ ∧ (φ ∧ Gφ)`. Mirrors `Formula.always`. -/
def always (φ : PlusFormula) : PlusFormula := sig% Sig.always φ

/-- Literal formula-data expansion of this derived view. -/
theorem always_expand (A : PlusFormula) :
    A.always = sig% FormalSystem.Syntax.Sig.always A := rfl

/-- Temporal `sometimes` (`▽φ`): `¬△¬φ`. Mirrors `Formula.sometimes`. -/
def sometimes (φ : PlusFormula) : PlusFormula := sig% Sig.sometimes φ

/-- Literal formula-data expansion of this derived view. -/
theorem sometimes_expand (A : PlusFormula) :
    A.sometimes = sig% FormalSystem.Syntax.Sig.sometimes A := rfl

/-- Next-step (`Xφ`): `⊥ U φ`. Mirrors `Formula.next`. -/
def next (φ : PlusFormula) : PlusFormula := sig% Sig.next φ

/-- Literal formula-data expansion of this derived view. -/
theorem next_expand (A : PlusFormula) : A.next = PlusFormula.untl PlusFormula.bot A := rfl

/-- Previous-step (`Yφ`): `⊥ S φ`. Mirrors `Formula.prev`. -/
def prev (φ : PlusFormula) : PlusFormula := sig% Sig.prev φ

/-- Literal formula-data expansion of this derived view. -/
theorem prev_expand (A : PlusFormula) : A.prev = PlusFormula.snce PlusFormula.bot A := rfl

/-- After (`def:event-operators`): `¬φ U (φ ∧ ψ)`. Mirrors `Formula.after` right-hand side for
right-hand side, so `ofFormula` commutes with it by `rfl` (pinned at the end of this file).

No `reflect_time_after` companion: `After` has no past dual in the paper, so a push-through
lemma would have to invent one. The `cor:after-negation-stable` statements
(`PlusLanguage/PlusValidity.lean`) are the only consumers. -/
def after (φ ψ : PlusFormula) : PlusFormula := sig% Sig.after φ ψ

/-- Literal formula-data expansion of this derived view. -/
theorem after_expand (A B : PlusFormula) :
    A.after B = PlusFormula.untl A.neg (A.and B) := rfl

/-! ### The `⊡`-specific operators (`sub:RestrictedModalities`) -/

/-- The dual stability modal `⟐φ := ¬⊡¬φ` (`sub:RestrictedModalities`): `φ` holds in *some* world
sharing the present world state. -/
def dstab (φ : PlusFormula) : PlusFormula := sig% Sig.dstab φ

/-- Literal formula-data expansion of this derived view. -/
theorem dstab_expand (A : PlusFormula) : A.dstab = A.neg.stab.neg := rfl

/-- `Will φ := ⊡Gφ` (`sub:RestrictedModalities`): settled to hold at every future time. -/
def Will (φ : PlusFormula) : PlusFormula := .stab (allFuture φ)

/-- Literal formula-data expansion of this derived view. -/
theorem Will.expand (A : PlusFormula) : A.Will = PlusFormula.stab A.allFuture := rfl

/-- `will φ := ⊡Fφ` (`sub:RestrictedModalities`): settled to hold at some future time. -/
def will (φ : PlusFormula) : PlusFormula := .stab (someFuture φ)

/-- Literal formula-data expansion of this derived view. -/
theorem will_expand (A : PlusFormula) : A.will = PlusFormula.stab A.someFuture := rfl

/-- `Could φ := ⟐Gφ` (`sub:RestrictedModalities`): possibly, relative to the present state, always
future. -/
def Could (φ : PlusFormula) : PlusFormula := dstab (allFuture φ)

/-- Literal formula-data expansion of this derived view. -/
theorem Could.expand (A : PlusFormula) : A.Could = PlusFormula.dstab A.allFuture := rfl

/-- `could φ := ⟐Fφ` (`sub:RestrictedModalities`): possibly, relative to the present state,
sometime future. -/
def could (φ : PlusFormula) : PlusFormula := dstab (someFuture φ)

/-- Literal formula-data expansion of this derived view. -/
theorem could_expand (A : PlusFormula) : A.could = PlusFormula.dstab A.someFuture := rfl

/-! ### Time reflection -/

/--
Reflect time (past ↔ future) in an L⁺ formula.

Mirrors `Formula.reflectTime` constructor for constructor; the new case sends `stab φ` to
`stab φ.reflectTime` — `⊡` is fixed by time reversal because `⟨τ⟩_x` is defined by a
same-time condition on world states.
-/
def reflectTime : PlusFormula → PlusFormula
  | atom s => atom s
  | bot => bot
  | imp φ ψ => imp φ.reflectTime ψ.reflectTime
  | box φ => box φ.reflectTime
  | untl ψ φ => snce ψ.reflectTime φ.reflectTime
  | snce ψ φ => untl ψ.reflectTime φ.reflectTime
  | stab φ => stab φ.reflectTime

/-- `reflectTime` is an involution. -/
theorem reflect_time_involution (φ : PlusFormula) :
    φ.reflectTime.reflectTime = φ := by
  induction φ with
  | atom _ => rfl
  | bot => rfl
  | imp _ _ ihp ihq => simp only [reflectTime, ihp, ihq]
  | box _ ih => simp only [reflectTime, ih]
  | untl _ _ ih2 ih1 => simp only [reflectTime, ih1, ih2]
  | snce _ _ ih2 ih1 => simp only [reflectTime, ih1, ih2]
  | stab _ ih => simp only [reflectTime, ih]

/-! The push-through lemmas, mirroring the `Formula.reflect_time_*` family. -/

theorem reflect_time_top : top.reflectTime = top := rfl

theorem reflect_time_neg (φ : PlusFormula) :
    φ.neg.reflectTime = φ.reflectTime.neg := by
  simp only [neg, reflectTime]

theorem reflect_time_diamond (φ : PlusFormula) :
    φ.diamond.reflectTime = φ.reflectTime.diamond := by
  simp only [diamond, neg, reflectTime]

@[simp]
theorem reflect_time_some_future (φ : PlusFormula) :
    (someFuture φ).reflectTime = somePast φ.reflectTime := by
  simp only [someFuture, somePast, top, reflectTime]

@[simp]
theorem reflect_time_some_past (φ : PlusFormula) :
    (somePast φ).reflectTime = someFuture φ.reflectTime := by
  simp only [somePast, someFuture, top, reflectTime]

@[simp]
theorem reflect_time_all_future (φ : PlusFormula) :
    (allFuture φ).reflectTime = allPast φ.reflectTime := by
  simp only [allFuture, allPast, someFuture, somePast, neg, top, reflectTime]

@[simp]
theorem reflect_time_all_past (φ : PlusFormula) :
    (allPast φ).reflectTime = allFuture φ.reflectTime := by
  simp only [allPast, allFuture, somePast, someFuture, neg, top, reflectTime]

theorem reflect_time_next (φ : PlusFormula) :
    φ.next.reflectTime = φ.reflectTime.prev := by
  simp only [next, prev, reflectTime]

theorem reflect_time_prev (φ : PlusFormula) :
    φ.prev.reflectTime = φ.reflectTime.next := by
  simp only [prev, next, reflectTime]

theorem reflect_time_and (φ ψ : PlusFormula) :
    (φ.and ψ).reflectTime = φ.reflectTime.and ψ.reflectTime := by
  simp only [and, neg, reflectTime]

theorem reflect_time_or (φ ψ : PlusFormula) :
    (φ.or ψ).reflectTime = φ.reflectTime.or ψ.reflectTime := by
  simp only [or, neg, reflectTime]

theorem reflect_time_kPlus (φ : PlusFormula) :
    φ.kPlus.reflectTime = φ.reflectTime.kMinus := by
  simp only [kPlus, kMinus, neg, top, reflectTime]

theorem reflect_time_kMinus (φ : PlusFormula) :
    φ.kMinus.reflectTime = φ.reflectTime.kPlus := by
  simp only [kMinus, kPlus, neg, top, reflectTime]

/-- `reflectTime` fixes `⟐`, as it fixes `⊡`. -/
theorem reflect_time_dstab (φ : PlusFormula) :
    (dstab φ).reflectTime = dstab φ.reflectTime := by
  simp only [dstab, neg, reflectTime]

/-! ### Purity predicates

The side conditions of the pasting axioms (`PlusLanguage/Axioms.lean`, `paste` and
`untl_paste`). A formula is **pure-future** if it contains no `snce` outside a `box`/`stab`
scope, and **pure-past** if it contains no `untl` outside such a scope. `box ψ` and `stab ψ` are
leaves for any `ψ`: `□ψ` is history-independent, and `⊡ψ` depends on the present world state
alone, so neither looks along the history in either direction. -/

/-- Pure-future formulas: no `snce` outside a `box`/`stab` scope. -/
inductive IsPureFuture : PlusFormula → Prop
  | atom (p : Atom) : IsPureFuture (.atom p)
  | bot : IsPureFuture .bot
  | imp {φ ψ : PlusFormula} : IsPureFuture φ → IsPureFuture ψ → IsPureFuture (.imp φ ψ)
  | box (φ : PlusFormula) : IsPureFuture (.box φ)
  | stab (φ : PlusFormula) : IsPureFuture (.stab φ)
  | untl {ψ φ : PlusFormula} : IsPureFuture ψ → IsPureFuture φ → IsPureFuture (.untl ψ φ)

/-- Pure-past formulas: no `untl` outside a `box`/`stab` scope. -/
inductive IsPurePast : PlusFormula → Prop
  | atom (p : Atom) : IsPurePast (.atom p)
  | bot : IsPurePast .bot
  | imp {φ ψ : PlusFormula} : IsPurePast φ → IsPurePast ψ → IsPurePast (.imp φ ψ)
  | box (φ : PlusFormula) : IsPurePast (.box φ)
  | stab (φ : PlusFormula) : IsPurePast (.stab φ)
  | snce {ψ φ : PlusFormula} : IsPurePast ψ → IsPurePast φ → IsPurePast (.snce ψ φ)

/-- `reflectTime` sends pure-future formulas to pure-past ones. -/
theorem IsPureFuture.reflectTime {φ : PlusFormula} (h : IsPureFuture φ) :
    IsPurePast φ.reflectTime := by
  induction h with
  | atom p => exact IsPurePast.atom p
  | bot => exact IsPurePast.bot
  | imp _ _ ih1 ih2 => exact IsPurePast.imp ih1 ih2
  | box φ => exact IsPurePast.box _
  | stab φ => exact IsPurePast.stab _
  | untl _ _ ih1 ih2 => exact IsPurePast.snce ih1 ih2

/-- `reflectTime` sends pure-past formulas to pure-future ones. -/
theorem IsPurePast.reflectTime {φ : PlusFormula} (h : IsPurePast φ) :
    IsPureFuture φ.reflectTime := by
  induction h with
  | atom p => exact IsPureFuture.atom p
  | bot => exact IsPureFuture.bot
  | imp _ _ ih1 ih2 => exact IsPureFuture.imp ih1 ih2
  | box φ => exact IsPureFuture.box _
  | stab φ => exact IsPureFuture.stab _
  | snce _ _ ih1 ih2 => exact IsPureFuture.untl ih1 ih2

/-! Closure of the purity predicates under the derived Boolean and temporal operators. -/

theorem IsPureFuture.top : IsPureFuture top := IsPureFuture.imp IsPureFuture.bot IsPureFuture.bot

theorem IsPureFuture.neg {φ : PlusFormula} (h : IsPureFuture φ) : IsPureFuture φ.neg :=
  IsPureFuture.imp h IsPureFuture.bot

theorem IsPureFuture.and {φ ψ : PlusFormula} (hφ : IsPureFuture φ) (hψ : IsPureFuture ψ) :
    IsPureFuture (φ.and ψ) :=
  (IsPureFuture.imp hφ hψ.neg).neg

theorem IsPureFuture.someFuture {φ : PlusFormula} (h : IsPureFuture φ) :
    IsPureFuture (someFuture φ) :=
  IsPureFuture.untl IsPureFuture.top h

theorem IsPureFuture.allFuture {φ : PlusFormula} (h : IsPureFuture φ) :
    IsPureFuture (allFuture φ) :=
  h.neg.someFuture.neg

theorem IsPurePast.top : IsPurePast top := IsPurePast.imp IsPurePast.bot IsPurePast.bot

theorem IsPurePast.neg {φ : PlusFormula} (h : IsPurePast φ) : IsPurePast φ.neg :=
  IsPurePast.imp h IsPurePast.bot

theorem IsPurePast.and {φ ψ : PlusFormula} (hφ : IsPurePast φ) (hψ : IsPurePast ψ) :
    IsPurePast (φ.and ψ) :=
  (IsPurePast.imp hφ hψ.neg).neg

theorem IsPurePast.somePast {φ : PlusFormula} (h : IsPurePast φ) :
    IsPurePast (somePast φ) :=
  IsPurePast.snce IsPurePast.top h

theorem IsPurePast.allPast {φ : PlusFormula} (h : IsPurePast φ) :
    IsPurePast (allPast φ) :=
  h.neg.somePast.neg

end PlusFormula

/-! ## The embedding of L into L⁺ -/

/-- The embedding of L into L⁺, constructor to constructor. -/
def ofFormula : Formula → PlusFormula
  | .atom a => .atom a
  | .bot => .bot
  | .imp φ ψ => .imp (ofFormula φ) (ofFormula ψ)
  | .box φ => .box (ofFormula φ)
  | .untl φ ψ => .untl (ofFormula φ) (ofFormula ψ)
  | .snce φ ψ => .snce (ofFormula φ) (ofFormula ψ)

/-- `ofFormula` is injective. Per-constructor `cases` on the target with the induction
hypotheses applied by `rw`; `simp_all` alone does not use them. -/
theorem ofFormula_injective : Function.Injective ofFormula := by
  intro φ ψ h
  induction φ generalizing ψ with
  | atom a => cases ψ <;> simp_all [ofFormula]
  | bot => cases ψ <;> simp_all [ofFormula]
  | imp φ₁ φ₂ ih₁ ih₂ =>
    cases ψ <;> simp only [ofFormula, reduceCtorEq, PlusFormula.imp.injEq] at h
    rw [ih₁ h.1, ih₂ h.2]
  | box φ ih =>
    cases ψ <;> simp only [ofFormula, reduceCtorEq, PlusFormula.box.injEq] at h
    rw [ih h]
  | untl φ₁ φ₂ ih₁ ih₂ =>
    cases ψ <;> simp only [ofFormula, reduceCtorEq, PlusFormula.untl.injEq] at h
    rw [ih₁ h.1, ih₂ h.2]
  | snce φ₁ φ₂ ih₁ ih₂ =>
    cases ψ <;> simp only [ofFormula, reduceCtorEq, PlusFormula.snce.injEq] at h
    rw [ih₁ h.1, ih₂ h.2]

/-- Nothing in the range of `ofFormula` is a top-level `stab`. The L⁺ mirror of
`MinusLanguage.tr_ne_untl`. -/
@[simp] theorem ofFormula_ne_stab (φ : Formula) (ψ : PlusFormula) :
    ofFormula φ ≠ PlusFormula.stab ψ := by
  cases φ <;> simp [ofFormula]

/-- `ofFormula` commutes with time reflection, which is what the `time_reflection` case of the
proof-system embedding needs. -/
theorem ofFormula_reflectTime (φ : Formula) :
    ofFormula φ.reflectTime = (ofFormula φ).reflectTime := by
  induction φ with
  | atom _ => rfl
  | bot => rfl
  | imp _ _ ih1 ih2 => simp only [Formula.reflectTime, ofFormula, PlusFormula.reflectTime, ih1, ih2]
  | box _ ih => simp only [Formula.reflectTime, ofFormula, PlusFormula.reflectTime, ih]
  | untl _ _ ih1 ih2 => simp only [Formula.reflectTime, ofFormula,
      PlusFormula.reflectTime, ih1, ih2]
  | snce _ _ ih1 ih2 => simp only [Formula.reflectTime, ofFormula,
      PlusFormula.reflectTime, ih1, ih2]

/-- The embedding lifted to contexts. Definitionally `List.map ofFormula`. -/
abbrev ofCtx (Γ : Context) : PlusContext := List.map ofFormula Γ

@[simp] theorem ofCtx_nil : ofCtx [] = [] := rfl

@[simp] theorem ofCtx_cons (φ : Formula) (Γ : Context) :
    ofCtx (φ :: Γ) = ofFormula φ :: ofCtx Γ := rfl

/-- Membership transports through `ofFormula`. -/
theorem mem_ofCtx {φ : Formula} {Γ : Context} (h : φ ∈ Γ) : ofFormula φ ∈ ofCtx Γ :=
  List.mem_map_of_mem h

/-! ### `rfl` pins

`ofFormula` commutes with every derived operator **definitionally**, because each L⁺ operator
was given `Formula`'s right-hand side verbatim. These `example`s are the contract the
`PlusAxiom.ofTM` arms (`PlusLanguage/Derivation.lean`) and the atomization push-through
lemmas rely on; if one of them stops being `rfl`, the fix is in the operator's right-hand side
above, never at the use site. -/

example : ofFormula Formula.top = PlusFormula.top := rfl
example (φ : Formula) : ofFormula φ.neg = (ofFormula φ).neg := rfl
example (φ ψ : Formula) : ofFormula (φ.and ψ) = (ofFormula φ).and (ofFormula ψ) := rfl
example (φ ψ : Formula) : ofFormula (φ.or ψ) = (ofFormula φ).or (ofFormula ψ) := rfl
example (φ : Formula) : ofFormula φ.diamond = (ofFormula φ).diamond := rfl
example (φ : Formula) : ofFormula (Formula.someFuture φ) = PlusFormula.someFuture
    (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.somePast φ) = PlusFormula.somePast (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.allFuture φ) = PlusFormula.allFuture (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.allPast φ) = PlusFormula.allPast (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.kPlus φ) = PlusFormula.kPlus (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.kMinus φ) = PlusFormula.kMinus (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.always φ) = PlusFormula.always (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.sometimes φ) = PlusFormula.sometimes (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.next φ) = PlusFormula.next (ofFormula φ) := rfl
example (φ : Formula) : ofFormula (Formula.prev φ) = PlusFormula.prev (ofFormula φ) := rfl
example (φ ψ : Formula) : ofFormula (Formula.after φ ψ) = PlusFormula.after (ofFormula φ)
    (ofFormula ψ) := rfl

end FormalSystem.PlusLanguage
