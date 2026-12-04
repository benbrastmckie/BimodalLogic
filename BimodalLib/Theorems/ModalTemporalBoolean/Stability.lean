/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Metalogic.Conservativity.Plus.Corollaries
import FormalSystem.Theorems.ProofMode.Instances.Plus
import BimodalLib.Countermodels.ModalTemporalBoolean.Base
import BimodalLib.Theorems.ModalBoolean.Stability

/-!
# Registered theorems: the stability operator in `ModalTemporalBoolean` at `Base`

The laws whose statement has both a modal and a temporal operator and whose modal operator is
`⊡` or `⟐`: the two pasting schemata with their purity side conditions, the consequences the
tree supports, and the principles for the four defined modals `Will`, `will`, `Could` and
`could`.

## The pasting schemata and their side conditions

`FormalSystem/PlusLanguage/PlusPasting.lean`'s own table names six validities. PS and US are
the two pasting AXIOMS of TM⁺ (`PlusAxiom.paste`, `PlusAxiom.untl_paste`); FS is US at the
guard `⊤`, and GS is derived from US. Mirroring that table:

| Name | Schema | Entry here |
|------|--------|------------|
| **PS** (same-time pasting) | `⟐φ⁺ → (⟐ψ⁻ → ⟐(φ⁺ ∧ ψ⁻))` | `pastePS` |
| **US** (future pasting) | `(α⁻ U ⟐φ⁺) → ⟐(α⁻ U φ⁺)` | `pasteUS` |
| **FS** | `F⟐φ⁺ → ⟐Fφ⁺` | `pasteFS` |
| **GS** | `⊡Gφ⁺ → G⊡φ⁺` | `stabAllFuture` |

The purity restrictions are necessary, not decorative: `G⊡p → ⊡Gp` is refuted even at an atom
(`cmAllFutureStab`) and `⊡GPp → G⊡Pp` fails once a past operator enters the scope
(`cmStabAllFuturePast`). Both of those refutations bound GS, which is why GS's row names two
countermodels and `boundedBy` is a list.

The two past mirrors of that table -- SS and the conjunct-exchanged PS -- are NOT entered here.
Both route through `time_reflection` onto `reflectTime` of a `dstab` formula, which is unprobed;
they are recorded as a reasoned exclusion in this task's plan rather than forced.

## Substitution classes

Every entry below carries a substitution class INFERRED by `register_plus_theorem` from the
declaration's own `Prop` premises. PS takes a pure-future first argument and a pure-past second
and is filed at `pure [0] [1]`; US takes a pure-past guard and a pure-future body and is filed
at `pure [1] [0]`; FS and GS take one pure-future argument and are filed at `pure [0] []`. The
defined-modal principles take no purity premise and are filed at `schematic`. A purity
restriction is none of `atoms`, `stateLocal` or `schematic`: a pure-future formula need not be
state-local, which is why `SubstClass` carries a fourth value.

## Tags

theorem · modal · temporal · stability · base · pasting · defined-modals
-/

namespace BimodalLib.Theorems.ModalTemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage
open FormalSystem.Theorems.ProofMode FormalSystem.Theorems
open FormalSystem.PlusLanguage.ProofMode
open BimodalLib.Theorems.ModalBoolean (stabMono stabToDstab dstabKDist)

variable {fc : FrameClass}

/-! ### The pasting schemata -/

/-- **PS**, same-time pasting: `⊢ ⟐φ → (⟐ψ → ⟐(φ ∧ ψ))` for pure-future `φ` and pure-past
`ψ`. A TM⁺ axiom instance; the two purity premises are what the row's substitution class is
inferred from. -/
def pastePS (A B : PlusFormula) (hA : PlusFormula.IsPureFuture A)
    (hB : PlusFormula.IsPurePast B) :
    PlusDerivationTree fc []
      ((PlusFormula.dstab A).imp
        ((PlusFormula.dstab B).imp (PlusFormula.dstab (A.and B)))) :=
  .axiom [] _ (.paste A B hA hB) (FrameClass.base_le fc)

/-- **US**, future pasting: `⊢ (α U ⟐φ) → ⟐(α U φ)` for pure-past guard `α` and pure-future
`φ`. A TM⁺ axiom instance. Note the variable ORDER: the guard is variable 0 and the body is
variable 1, so the inferred class is `pure [1] [0]` -- the pure-future restriction lands on the
second variable, not the first. -/
def pasteUS (A B : PlusFormula) (hA : PlusFormula.IsPurePast A)
    (hB : PlusFormula.IsPureFuture B) :
    PlusDerivationTree fc []
      ((PlusFormula.untl A (PlusFormula.dstab B)).imp
        (PlusFormula.dstab (PlusFormula.untl A B))) :=
  .axiom [] _ (.untl_paste A B hA hB) (FrameClass.base_le fc)

/-- **FS**: `⊢ F⟐φ → ⟐Fφ` for pure-future `φ`. US at the guard `⊤`, which is exactly how `F`
is defined over Until, so this is a single axiom instance rather than a derivation. -/
def pasteFS (A : PlusFormula) (hA : PlusFormula.IsPureFuture A) :
    PlusDerivationTree fc []
      ((PlusFormula.someFuture (PlusFormula.dstab A)).imp
        (PlusFormula.dstab (PlusFormula.someFuture A))) :=
  .axiom [] _ (.untl_paste PlusFormula.top A PlusFormula.IsPurePast.top hA)
    (FrameClass.base_le fc)

/-- **GS**: `⊢ ⊡Gφ → G⊡φ` for pure-future `φ`. Derived from US at the guard `⊤` and the body
`¬φ`: the contrapositive reading of FS. `⊡`-monotonicity turns `¬⊡φ → ⟐¬φ` into the
`F`-monotonicity step, US pastes the `F` inside the `⟐`, and the result contraposes to GS. -/
def stabAllFuture {A : PlusFormula} (hA : PlusFormula.IsPureFuture A) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A.allFuture).imp (PlusFormula.stab A).allFuture) := by
  have dne : PlusDerivationTree fc [A.neg.neg] A :=
    ctxMp (.axiom _ _ (.peirce A .bot) (FrameClass.base_le fc))
      (deductionTheorem _ A.neg A (ctxMp (.axiom _ _ (.ex_falso A) (FrameClass.base_le fc))
        (ctxMp (.assumption _ A.neg.neg (by simp)) (.assumption _ A.neg (by simp)))))
  have k : PlusDerivationTree fc []
      ((PlusFormula.stab A).neg.imp (PlusFormula.dstab A.neg)) :=
    deductionTheorem [] _ _ (deductionTheorem _ (PlusFormula.stab A.neg.neg) .bot
      (ctxMp (.assumption _ (PlusFormula.stab A).neg (by simp))
        (ctxMp (thmIn (stabMono dne))
          (.assumption _ (PlusFormula.stab A.neg.neg) (by simp)))))
  have fMono : PlusDerivationTree fc []
      ((PlusFormula.someFuture (PlusFormula.stab A).neg).imp
        (PlusFormula.someFuture (PlusFormula.dstab A.neg))) :=
    ctxMp (.axiom [] _ (.right_mono_until (PlusFormula.stab A).neg
      (PlusFormula.dstab A.neg) PlusFormula.top) (FrameClass.base_le fc))
      (.temporal_necessitation _ k)
  have us : PlusDerivationTree fc []
      ((PlusFormula.someFuture (PlusFormula.dstab A.neg)).imp
        (PlusFormula.dstab (PlusFormula.someFuture A.neg))) :=
    .axiom [] _ (.untl_paste PlusFormula.top A.neg PlusFormula.IsPurePast.top hA.neg)
      (FrameClass.base_le fc)
  refine deductionTheorem [] _ _ (deductionTheorem _ _ .bot ?_)
  exact ctxMp (ctxMp (thmIn us) (ctxMp (thmIn fMono)
      (.assumption _ (PlusFormula.someFuture (PlusFormula.stab A).neg) (by simp))))
    (.assumption _ (PlusFormula.stab A.allFuture) (by simp [PlusFormula.allFuture]))

/-! ### The defined modals

`Will φ := ⊡Gφ`, `will φ := ⊡Fφ`, `Could φ := ⟐Gφ` and `could φ := ⟐Fφ`
(`FormalSystem/PlusLanguage/Formula.lean`). Each principle below is stated at the unfolded
form, which is what `profileP` reads and what the index prints.

`FormalSystem/Metalogic/Conservativity/Plus/Corollaries.lean` states the first three as
`PlusDerivable`, which is `Nonempty` of the tree. A registry row needs the TREE, so they are
restated here as `def`s rather than used through that module; the `FormalSystem` originals are
not edited. -/

/-- **`Will φ → Gφ`** (`⊡Gφ → Gφ`): what is settled holds. Stability T at `Gφ`, which is a
single axiom instance. The tree form of
`FormalSystem.Metalogic.Conservativity.willImpAllFuture`. -/
def willImpAllFuture (A : PlusFormula) :
    PlusDerivationTree fc [] ((PlusFormula.stab A.allFuture).imp A.allFuture) :=
  .axiom [] _ (.stab_t A.allFuture) (FrameClass.base_le fc)

/-- **`□Gφ → Will φ`** (`□Gφ → ⊡Gφ`): what is necessary is settled. MS at `Gφ`, a single axiom
instance. Its converse `⊡Gφ → □⊡Gφ` is bounded by the refutation `cmStabBox` names. The tree
form of `FormalSystem.Metalogic.Conservativity.boxAllFutureImpWill`. -/
def boxAllFutureImpWill (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.box A.allFuture).imp (PlusFormula.stab A.allFuture)) :=
  .axiom [] _ (.box_stab A.allFuture) (FrameClass.base_le fc)

/-- **`Will φ → will φ`** (`⊡Gφ → ⊡Fφ`): `⊡`-monotonicity applied to the TM theorem
`Gφ → Fφ`, transported to an arbitrary L⁺ argument by `PlusDerivationTree.ofTMSubst`. The tree
form of `FormalSystem.Metalogic.Conservativity.willImpWill`; `ofTMSubst` is where the
substitution transfer earns its keep, since `Gφ → Fφ` is proved in TM at an atom. -/
noncomputable def willImpWill (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A.allFuture).imp (PlusFormula.stab A.someFuture)) :=
  stabMono (reverseDeduction (PlusDerivationTree.ofTMSubst (fun _ => A)
    (_root_.FormalSystem.Metalogic.Conservativity.allFutureImpSomeFuture (fc := fc)
      (Formula.atom (Atom.mkFresh "willImpWill" 0)))))

/-- **`Will φ → Could φ`** (`⊡Gφ → ⟐Gφ`): what is settled is possible relative to the present
state. D for `⊡` at `Gφ`. -/
def willImpCould (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A.allFuture).imp (PlusFormula.dstab A.allFuture)) :=
  stabToDstab A.allFuture

/-- **`Could φ → could φ`** (`⟐Gφ → ⟐Fφ`): `⟐`'s K distribution applied to the transported TM
theorem `Gφ → Fφ`. -/
noncomputable def couldImpCould (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.dstab A.allFuture).imp (PlusFormula.dstab A.someFuture)) :=
  ctxMp (thmIn (dstabKDist A.allFuture A.someFuture))
    (stabNecessitation (PlusDerivationTree.ofTMSubst (fun _ => A)
      (_root_.FormalSystem.Metalogic.Conservativity.allFutureImpSomeFuture (fc := fc)
        (Formula.atom (Atom.mkFresh "couldImpCould" 0)))))

/-! ## The rows

PS, US, FS and GS each carry a purity class inferred from their own premises; the
defined-modal principles carry none and are filed at `schematic`. GS names BOTH countermodel
rows that bound it. -/

-- The pasting schemata.
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.pastePS
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.pasteUS
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.pasteFS
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture
  (bounded_by := BimodalLib.Countermodels.ModalTemporalBoolean.Base.cmAllFutureStab,
    BimodalLib.Countermodels.ModalTemporalBoolean.Base.cmStabAllFuturePast)

-- The defined modals.
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.willImpAllFuture
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.boxAllFutureImpWill
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.willImpWill
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.willImpCould
register_plus_theorem BimodalLib.Theorems.ModalTemporalBoolean.couldImpCould

end BimodalLib.Theorems.ModalTemporalBoolean
