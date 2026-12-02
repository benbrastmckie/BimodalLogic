/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.PlusLanguage.Axioms
import FormalSystem.PlusLanguage.PlusDeterminism
import FormalSystem.PlusLanguage.PlusPasting
import FormalSystem.PlusLanguage.PlusNonValidities
import BimodalLib.Countermodels.ModalBoolean.Base

/-!
# Registered countermodels: `ModalTemporalBoolean` at `Base`

The four remaining refutations that bound the `⊡` axiom set, each mentioning both `⊡` and a
temporal operator. With `cmStabBox` of `BimodalLib/Countermodels/ModalBoolean/Base.lean` these
five rows are the design record's model for near misses: each is the converse of a law, or a
schema with its side condition dropped.

All four are filed at `Base`, which is maximal: `PlusValid` is `PlusValidIn FrameClass.Base`,
and each refutation is built over the permissive integer frame `NF` without consuming a frame
condition, so there is no stronger class to file them at.

## What each row bounds

* `cmAllFutureStab` bounds `stab_allFuture_valid`: the converse of GS.
* `cmStabAllFuturePast` bounds `stab_allFuture_valid` too, from the other side: GS with its
  pure-future side condition dropped.
* `cmDetermined` bounds `determined_of_deterministic`: the *Determined* schema with its
  determinism hypothesis dropped.
* `cmSomePastStab` bounds nothing in the tree. The bound is recorded in `note`: the
  `⊡`-analogue of Kamp's AK12 has no counterpart here.

The third row is worth stating plainly, because the research for this module recorded the
*Determined* schema as unformalized: the **schema** is not registered, but the positive half of
the result is a theorem — `determined_of_deterministic`, which validates `Fφ → ⊡Fφ` on every
frame satisfying `TaskFrame.Deterministic`. That declaration is exactly what dropping the side
condition refutes, so the row names it rather than falling back to a bare `note`.

## Why the `nearMiss` name is unchecked here

The four `⊡` rows that name a registry row write that name with a SINGLE backtick, not the
double-backtick form every other `nearMiss` in this library uses. The double-backtick form
resolves the constant at elaboration time, which would require this module to import the entry
module -- and the entry module imports THIS one, because its `register_plus_theorem` lines name
these countermodel rows in their `bounded_by` clauses. The two files name each other, so one
side's name must be unchecked.

Nothing is lost by putting the unchecked side here, because checking the name is exactly what
`assert_near_miss_targets_resolve` exists to do: it runs at
`BimodalLib/Countermodels/Complete.lean`, where both halves are in scope, and fails the build
naming the row and the missing target. A rename or a deletion is caught there rather than
silently, which is the same guarantee the double-backtick form gives, moved to the one place
that can see both sides.

## Tags

countermodel · modal · temporal · stability · base · near-miss
-/

namespace BimodalLib.Countermodels.ModalTemporalBoolean.Base

open FormalSystem.Syntax FormalSystem.Semantics FormalSystem.ProofSystem
open FormalSystem.PlusLanguage

/-- `G⊡p → ⊡Gp` at the canonical schema variable. -/
def allFutureStabStatement : PlusFormula :=
  .imp (PlusFormula.allFuture (.stab (plusVar 0))) (.stab (PlusFormula.allFuture (plusVar 0)))

/--
SEMANTIC: `G⊡p → ⊡Gp` is refuted — the converse of GS fails even at an atom.

GS is `⊡Gφ → G⊡φ` for pure-future `φ`; this row is its converse, so the pair bounds the
stability/tense interaction from both sides.
-/
def cmAllFutureStab : CountermodelEntry PlusFormula where
  premises := []
  conclusion := allFutureStabStatement
  frameClass := FrameClass.Base
  grade := .semantic
  refutation := fun h => refute_allFuture_stab _ ((genericConsequenceIn_nil _ _).mp h)
  profile := { stab := true, temporal := true }
  profile_eq := rfl
  model := some "FormalSystem.PlusLanguage.natModel"
  nearMiss := some `BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture
  note := "The converse of GS. Refuted at an atom, so no uniform-substitution argument is \
    needed to extend it. The pairing is two-directional: this row names the GS entry and that \
    entry names this row back."

/-- `⊡GPp → G⊡Pp` at the canonical schema variable. -/
def stabAllFuturePastStatement : PlusFormula :=
  .imp (.stab (PlusFormula.allFuture (PlusFormula.somePast (plusVar 0))))
    (PlusFormula.allFuture (.stab (PlusFormula.somePast (plusVar 0))))

/--
SEMANTIC: `⊡GPp → G⊡Pp` is refuted — GS genuinely needs its pure-future side condition.

This is GS itself with the side condition dropped: `Pp` is not pure-future, and at that instance
the schema fails. The `nearMiss` field names the same registry row `cmAllFutureStab` does, which
is the point: one row bounds GS by its converse and the other by its side condition. This is
also why a registry row's `boundedBy` is a LIST -- the GS entry names both of these rows back.
-/
def cmStabAllFuturePast : CountermodelEntry PlusFormula where
  premises := []
  conclusion := stabAllFuturePastStatement
  frameClass := FrameClass.Base
  grade := .semantic
  refutation := fun h => refute_stab_allFuture_past _ ((genericConsequenceIn_nil _ _).mp h)
  profile := { stab := true, temporal := true }
  profile_eq := rfl
  model := some "FormalSystem.PlusLanguage.natModel"
  nearMiss := some `BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture
  note := "GS with its pure-future side condition dropped: the instance is Pp, which is not \
    pure-future. Bounds the same registry row as cmAllFutureStab, from the other direction, \
    and that row names both of them back."

/-- `Fp → ⊡Fp` at the canonical schema variable. -/
def determinedStatement : PlusFormula :=
  .imp (PlusFormula.someFuture (plusVar 0)) (.stab (PlusFormula.someFuture (plusVar 0)))

/--
SEMANTIC: the *Determined* schema `Fp → ⊡Fp` is refuted over a non-deterministic frame.

The side condition dropped here is a frame condition rather than a syntactic one:
`determined_of_deterministic` validates the schema on every frame satisfying
`TaskFrame.Deterministic`, and this row exhibits a non-deterministic frame where it fails. Two
facts the refutation depends on, recorded because both are easy to lose: the refuting instance
must be a genuinely temporal formula, since at an atom the schema holds on every frame
(`stab_of_stateLocal`); and the integer carrier's discreteness is a real hypothesis, not a
convenience.
-/
def cmDetermined : CountermodelEntry PlusFormula where
  premises := []
  conclusion := determinedStatement
  frameClass := FrameClass.Base
  grade := .semantic
  refutation := fun h => refute_determined _ ((genericConsequenceIn_nil _ _).mp h)
  profile := { stab := true, temporal := true }
  profile_eq := rfl
  model := some "FormalSystem.PlusLanguage.natModel"
  nearMiss := some `BimodalLib.Theorems.ModalBoolean.stabCollapse
  note := "The Determined schema with its determinism hypothesis dropped. Determined itself \
    can never be a theorem row -- it is refuted here at Base and is derivable only in \
    DetDerivationTree -- so this row names the COLLAPSE entry instead, which is the same \
    schema with its state-locality side condition in place. The determinism reading stays in \
    this note, and the collapse entry names this row back."

/-- `P⊡p → ⊡Pp` at the canonical schema variable. -/
def somePastStabStatement : PlusFormula :=
  .imp (PlusFormula.somePast (.stab (plusVar 0))) (.stab (PlusFormula.somePast (plusVar 0)))

/--
SEMANTIC: `P⊡p → ⊡Pp` is refuted — the history bundle at a time is not closed towards the past.

This is the `⊡`-analogue of the single tense/modal interaction axiom of T×W and Ockhamist logic
(Kamp's AK12, Reynolds' HN). Nothing in the tree states that analogue, so this row carries no
`nearMiss` and the bound is recorded in `note` instead: that is the honest disposition, and it
is why `nearMiss` is an `Option`. It stays note-only: the two-directional pairing reaches every
row whose bounded law IS a registry row, and this one's is not.
-/
def cmSomePastStab : CountermodelEntry PlusFormula where
  premises := []
  conclusion := somePastStabStatement
  frameClass := FrameClass.Base
  grade := .semantic
  refutation := fun h => refute_somePast_stab _ ((genericConsequenceIn_nil _ _).mp h)
  profile := { stab := true, temporal := true }
  profile_eq := rfl
  model := some "FormalSystem.PlusLanguage.natModel"
  note := "Bounds the ⊡-analogue of Kamp's AK12 / Reynolds' HN, which has no counterpart in \
    this tree. No nearMiss: the bounded object is not a declaration here."

end BimodalLib.Countermodels.ModalTemporalBoolean.Base
