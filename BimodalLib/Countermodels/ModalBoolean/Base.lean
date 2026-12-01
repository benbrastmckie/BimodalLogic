/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.PlusLanguage.Axioms
import FormalSystem.PlusLanguage.PlusNonValidities
import BimodalLib.Countermodel

/-!
# Registered countermodels: `ModalBoolean` at `Base`

The refuted inferences whose operators are modal and whose model lives at the unconstrained
class. One row: the first of the five refutations that bound the `⊡` axiom set.

`⊡` belongs to the Modal family, so a statement mentioning `⊡` and no temporal operator is
filed in `ModalBoolean` exactly as one mentioning `□` alone would be. `Profile` records the two
operators separately, so the row still carries which of them occur.

## Near-miss naming is two-directional

The `nearMiss` field names the registry row this refutation bounds, and that row names this
countermodel back in its own `boundedBy` list. `BimodalLib/Countermodels/Complete.lean` checks
BOTH directions: every `some nearMiss` resolves in the environment, and wherever it resolves to
a registry row, that row's `boundedBy` names the countermodel row back.

What made the reciprocal direction constructible is `BimodalLib.PlusTheoremEntry`, the L⁺ row
type. `TheoremEntry` is `Formula`-only (`stmt : (Nat → Formula) → Formula`,
`proof : DerivationTree`), so while it was the only row type the law this row bounds — MS,
`□φ → ⊡φ` — could not be a registry row at all, and there was nothing for the countermodel
row to be named by. `PlusTheoremEntry` is stated over `PlusFormula`/`PlusDerivationTree`, so MS
is now a row and the pairing is a link between two rows rather than a one-sided mention of an
axiom constructor.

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

countermodel · modal · stability · base · near-miss
-/

namespace BimodalLib.Countermodels.ModalBoolean.Base

open FormalSystem.Syntax FormalSystem.Semantics FormalSystem.ProofSystem
open FormalSystem.PlusLanguage

/-- `⊡p → □⊡p` at the canonical schema variable. -/
def stabBoxStatement : PlusFormula :=
  .imp (.stab (plusVar 0)) (.box (.stab (plusVar 0)))

/--
SEMANTIC: `⊡p → □⊡p` is refuted — `⊡` does not collapse into `□`.

This is the converse of the MS axiom `□φ → ⊡φ`, whose registry row the `nearMiss` field names:
the two together bound the `⊡` axiom set from above and below, and are a near-miss pair in the
design record's sense. The refuting model is `natModel` over the permissive frame `NF` on `ℤ`.

Filed at `Base`, which is maximal here: `PlusValid` is `PlusValidIn FrameClass.Base`, and the
refutation makes no use of a frame condition, so there is no stronger class to file it at.
-/
def cmStabBox : CountermodelEntry PlusFormula where
  premises := []
  conclusion := stabBoxStatement
  frameClass := FrameClass.Base
  grade := .semantic
  refutation := fun h => refute_stab_box _ ((genericConsequenceIn_nil _ _).mp h)
  profile := { box := true, stab := true }
  profile_eq := rfl
  model := some "FormalSystem.PlusLanguage.natModel"
  nearMiss := some `BimodalLib.Theorems.ModalBoolean.boxStab
  note := "The converse of the MS axiom □φ → ⊡φ. Together the two bound the ⊡ axiom set from \
    above and below. The pairing is two-directional: this row names the MS entry and that \
    entry names this row back in its boundedBy list."

end BimodalLib.Countermodels.ModalBoolean.Base
