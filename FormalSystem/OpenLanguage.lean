/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.OpenLanguage.Formula
import FormalSystem.OpenLanguage.OpenAxioms
import FormalSystem.OpenLanguage.OpenClasses
import FormalSystem.OpenLanguage.OpenDeduction
import FormalSystem.OpenLanguage.OpenDerivation
import FormalSystem.OpenLanguage.OpenErasure
import FormalSystem.OpenLanguage.OpenOckhamist
import FormalSystem.OpenLanguage.OpenReversal
import FormalSystem.OpenLanguage.OpenTruth
import FormalSystem.OpenLanguage.OpenValidity

/-!
# `FormalSystem.OpenLanguage` — the language L^▷: L⁺ plus the open-future and open-past modals

This component formalizes the two restricted modals that the manuscript's subsection *Restricted
Modalities* (`sub:RestrictedModalities`) introduces beside the stability modal `⊡`:

```
φ, ψ ::= pᵢ | ⊥ | φ → ψ | □φ | φ U ψ | φ S ψ | ⊡φ | ▷φ | ◁φ
```

`▷` (`ofut`) is the manuscript's *open future* operator, quantifying over `|τ⟩_x`, the possible
worlds that agree with the world of evaluation at every time up to and including the time of
evaluation; `◁` (`opast`) is the *open past* operator over `⟨τ|_x`, the worlds that agree from
the time of evaluation onward. `⊡` quantifies over `⟨τ⟩_x`, the worlds through the present world
**state**.

**Why the component exists.** Branching-time (Ockhamist) historical necessity quantifies over the
histories that share the *past* of the moment of evaluation. On a tree, "same moment" and "same
past" coincide. On a task frame they do not: the present world state fixes the alternatives of
`⊡`, and two possible worlds through one state need share neither past nor future. So the
operator of this semantics that corresponds to historical necessity is `▷`, **not** `⊡`, and proof
steps that rely on shared pasts do not transfer to `⊡`. The component states that distinction as
library theorems rather than leaving it to be rediscovered.

## Modules

- `OpenLanguage.Formula` — `OpenFormula`, the derived operators (with `PlusFormula`'s right-hand
  sides), the duals `dofut` and `dopast`, `reflectTime` (which exchanges `▷` and `◁`), and the
  embedding `ofPlus`
- `OpenLanguage.OpenAxioms` — `IsPureFutureOpen`/`IsPurePastOpen`, the `OpenAxiom` schemata (the
  TM⁺ schemata re-declared at `OpenFormula` parameters, plus the restricted-modal block for `▷`
  and `◁`), and the wildcard-free `OpenAxiom.minFrameClass`
- `OpenLanguage.OpenDerivation` — `OpenContext`, the seven-rule `OpenDerivationTree`,
  `OpenDerivable` with the notations `Γ ⊢▷[fc] φ` and `⊢▷[fc] φ`, the three derived necessitation
  rules for `⊡`, `▷` and `◁`, and backward conservativity over TM⁺
- `OpenLanguage.OpenDeduction` — the L^▷ calculus's proof-mode prerequisites: the deduction
  theorem and its converse, context substitution, and the six generalized K rules for `□`, `G`,
  `H`, `⊡`, `▷` and `◁`
- `OpenLanguage.OpenErasure` — `eraseOpen`, the `▷/◁`-deleting retraction of `ofPlus`, with
  the retraction and time-reflection laws, the purity transports, the axiom-discharge table and
  forward conservativity over TM⁺

## Semantic modules

- `OpenLanguage.OpenClasses` — the three history classes `⟨τ⟩_x`, `|τ⟩_x`, `⟨τ|_x`, each the
  equivalence class of an explicit relation, with the manuscript's inclusions, intersection and
  monotonicity
- `OpenLanguage.OpenTruth` — `OpenTruthAt`, the truth recursion whose last two clauses are the
  manuscript's clauses for `▷` and `◁`; truth-level conservativity over L⁺
  (`openTruthAt_ofPlus`); pointwise S5 for each new operator and the strength ordering
- `OpenLanguage.OpenValidity` — `TaskFrame.OpenValidOn`, `OpenValidOnFrames`, `OpenValidIn`,
  `OpenValid`; semantic conservativity of L^▷ over L⁺ at every frame class; S5 for `▷` and for
  `◁`, and the strength ordering `□ ⟹ ⊡ ⟹ ▷`, `⊡ ⟹ ◁`, as validities
- `OpenLanguage.OpenReversal` — the L^▷ half of `lem:time-reflection`: the two agreement-class
  swaps this layer owns (`agreeUpTo_rev_iff`, `agreeFrom_rev_iff`) together with
  `image_rev_stabClass`, the statement that `τ ↦ τ⁻` carries `⟨τ⟩_x` onto `⟨τ⁻⟩_{-x}`; the
  transport theorem `openTruthAt_rev`, and `openValidOn_rev_iff` / `openValid_reflectTime`:
  validity is closed under time reflection. The reversal operations themselves are declared in
  `Semantics/TaskFrame.lean` and `Semantics/Reversal.lean`, the latter carrying the
  base-language transport `truthAt_rev` and the pointwise `sameState_rev_iff`
- `OpenLanguage.OpenOckhamist` — the separating pair: the Ockhamist principle `Pα → ▷P▷̂α` valid
  over every task frame (`hnOpen_openValid`), and its stability transposition `Pp → ⊡P⟐p`
  refuted on `sinkFrame`, a three-state integer-time frame satisfying every frame axiom
  (`hnStab_refuted_sinkFrame`)

## Design decisions

**An extension language, not semantic operators.** L^▷ is a separate inductive with a
constructor-to-constructor embedding of L⁺, following `FormalSystem/StarLanguage/`. Operators on
truth sets with no syntax would be shorter, but under them the Ockhamist principle and its
stability transposition are schemata over a model and a truth set, not a validity of a formula and
a refutation of one; the tense clauses of the consequent would have to be rebuilt as set
operators; and the time-reversal mirror would still need a transport induction. No constructor is
added to `PlusFormula`, `PlusAxiom` or `PlusDerivationTree`.

**A root-level component.** Every object language of this library is a self-contained directory
at the library root under a flat namespace, and L^▷ follows them. Its dependencies are
language-to-language (`PlusLanguage.PlusPasting`, `PlusLanguage.PlusNonValidities`), the same
shape as `StarLanguage → PlusLanguage`. It sits strictly downstream of `Semantics/Truth.lean`, so
the `assert_not_exists` guards there are untouched.

**The proof system, and its exact scope.** L^▷ carries a proof system: `OpenAxiom` (the TM⁺
schemata re-declared at `OpenFormula` parameters plus a restricted-modal block), the seven-rule
`OpenDerivationTree`, and the erasure `eraseOpen` back to `PlusFormula`. Its metatheory is
`Metalogic/Conservativity/Open/`: **soundness** at every frame class
(`open_soundness_validIn`), **conservativity over TM⁺ in both directions** —
unconditional and syntactic, carrying no completeness hypothesis
(`plusDerivable_openDerivable_iff`) — and **conservativity over TM at all four classes**
(`openDerivable_ofFormula_iff`), with the collapse to TM⁺ under `Determined` in
`Metalogic/Deterministic/OpenCollapse.lean`.

**No completeness is claimed for this system, at any frame class, in any form.** The
canonical-bundle obstruction one language down is untouched: `plus_incomplete_base` stands as
proved, the Burgess-style limit-closure principle stays a non-theorem, and an LC_n-style schema is
still required here exactly as in L⁺. The novelty is class-split: `▷` is L⁺-definable over
integer and real time and not definable over the base and dense classes
(`Metalogic/Expressiveness/OpenFutureElimination.lean` and its non-definability companion), so the
system extends TM⁺ genuinely at `.Base` and `.Dense` and is a notational variant of it at
`.ZTime` and `.RTime`.

**The frame reversal lives here.** The converse frame of `lem:time-reflection` is
language-independent, but it is built inside this component, which is its only consumer; the
frame-level half may be promoted to `Semantics/` later.

## Manuscript operators without a formalization

- **Any axiomatization, soundness or completeness claim for `▷` and `◁`.** The manuscript gives
  none: "I will omit further consideration of the restricted modals".
- **The nomic operator**, over a four-place task relation `⇒ʷ` indexed by world states.
- **The world registers** `↑_M`, `↓_M` of `sub:Extension`.

## Module Invariant

**Syntax before semantics within this directory**, exactly as in the sibling language
components: a syntax file imports nothing from `FormalSystem/Semantics/` and no semantic module of
any language. `scripts/check-metalogic-cycles.sh` enforces it, reading each file's layer from the
per-file table in `scripts/measure-refactor-partitions.py`; a new file in this directory needs a
row there.

## References

* JPL paper `sub:RestrictedModalities` — the stability clause, the items *Open Futures* and *Open
  Pasts*, and the clauses for the open-future and open-past operators
* JPL paper `def:BLstar-semantics` — `⟨τ⟩_x` and the `⊡` clause
* JPL paper `lem:time-reflection` — the converse frame
* `FormalSystem/PlusLanguage.lean` — L⁺, the language this one extends
* `FormalSystem/OpenLanguage/README.md` — the paper-label correspondence table

## Tags

open-language · open-future · open-past · historical-necessity
-/
