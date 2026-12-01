/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Countermodel.Diagnose
import BimodalLib.Countermodels.Complete

/-!
# Tests of the unclosed-leaf diagnostic

`lcountermodel` reports a countermodel against a proof-mode leaf and assigns nothing. Both
halves are pinned here: every report's exact text, and the fact that the goal survives the
tactic.

## Why the goal survives in every fixture

Each acceptance fixture states the leaf it diagnoses as a HYPOTHESIS and discharges the goal
from it after the tactic has run. That shape is the assertion: were `lcountermodel` to assign
the goal, the trailing `exact h` would fail with "no goals". The `run_meta` probe at the end
makes the same point directly, by running the tactic's body on a metavariable of its own and
checking `isAssigned`.

## Why `BimodalLib.Countermodels.Complete` and not the `BimodalLib` root

The reason `Tests/BimodalLibTest/CountermodelTest.lean`'s header records: the root registers
`FormalSystem.Theorems.Combinators.identity`, which a sibling test module registers as a
fixture, and the test library root then fails to import both. `Countermodels.Complete` brings in
the whole countermodel half with no theorem registration.

## This file is the whole coverage of its sites

`scripts/check-proof-mode-error-coverage.sh` enumerates sites from `SITE_DIRS`, which does not
include `BimodalLib/`. The pins below are therefore hand-maintained and are not counted by that
gate.
-/

namespace BimodalLibTest.DiagnoseTest

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage BimodalLib

/-! ### Fixtures

The atoms are spelled as `schemaVar` is, so a fixture ranges over exactly the formulas a landed
row states, plus one ordinary atom distinct from every schema variable — which is what makes the
hit fixtures test matching *up to renaming* rather than matching on the nose.
-/

/-- The first schema variable's atom. -/
def a0 : Atom := Atom.mkFresh "p" 0

/-- The second schema variable's atom. -/
def a1 : Atom := Atom.mkFresh "p" 1

/-- An atom distinct from every schema variable. -/
def a2 : Atom := Atom.mkBase "q"

/-! ### The lookup hit, over each language

`cmGatedImpBot` refutes `p₀ → ⊥` and `cmStabBox` refutes `⊡p₀ → □⊡p₀`. Each fixture below states
the same inference at `q` instead, so a hit is a hit up to a renaming of atoms.
-/

/--
info: lcountermodel: the countermodel library refutes this leaf, up to a renaming of its atoms.
row: BimodalLib.Countermodels.Boolean.GatedTableau.cmGatedImpBot
language: L
refuted inference: ⊭ (Formula.atom a2).imp Formula.bot
frame class: Base
grade: gated tableau
model: FormalSystem.Metalogic.Decidability.Verified.Bridge.not_valid_of_hasOpen_int
what the row shows: The gated-tableau grade's existence witness. Bulk admission of the pipeline's 1047 distinct gated statements waits on the pipeline emitting the open branch and its TimeOrdering; the data file carries neither. An ungated invalid verdict is never admitted at any grade.
A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
-/
#guard_msgs in
example (h : ⊢[FrameClass.Base] (Formula.imp (.atom a2) .bot)) :
    ⊢[FrameClass.Base] (Formula.imp (.atom a2) .bot) := by
  lcountermodel
  exact h

/--
info: lcountermodel: the countermodel library refutes this leaf, up to a renaming of its atoms.
row: BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox
language: L⁺
refuted inference: ⊭ (PlusFormula.atom a2).stab.imp (PlusFormula.atom a2).stab.box
frame class: Base
grade: semantic
model: FormalSystem.PlusLanguage.natModel
what the row shows: The converse of the MS axiom □φ → ⊡φ. Together the two bound the ⊡ axiom set. The bounded object is an axiom constructor, not a registry row, so the pairing is one-directional by TheoremEntry's type.
A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
-/
#guard_msgs in
example (h : ⊢⁺[FrameClass.Base] (PlusFormula.imp (.stab (.atom a2)) (.box (.stab (.atom a2))))) :
    ⊢⁺[FrameClass.Base] (PlusFormula.imp (.stab (.atom a2)) (.box (.stab (.atom a2)))) := by
  lcountermodel
  exact h

/-! ### The lookup miss, over each language

The miss message states the premise-matching limitation rather than leaving a user to read a
miss as "the library has nothing like this".
-/

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: ⊭ (Formula.atom a0).imp (Formula.atom a1)
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
-/
#guard_msgs in
example (h : ⊢[FrameClass.Base] (Formula.imp (.atom a0) (.atom a1))) :
    ⊢[FrameClass.Base] (Formula.imp (.atom a0) (.atom a1)) := by
  lcountermodel
  exact h

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 5 extended-language row(s) were compared.
leaf: ⊭ (PlusFormula.atom a0).imp (PlusFormula.atom a1)
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
-/
#guard_msgs in
example (h : ⊢⁺[FrameClass.Base] (PlusFormula.imp (.atom a0) (.atom a1))) :
    ⊢⁺[FrameClass.Base] (PlusFormula.imp (.atom a0) (.atom a1)) := by
  lcountermodel
  exact h

/-! ### A leaf with a non-empty object context

The context is printed and the miss is explained, rather than the leaf being silently folded.
-/

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: [Formula.atom a0] ⊭ (Formula.atom a0).imp Formula.bot
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
-/
#guard_msgs in
example (h : [Formula.atom a0] ⊢[FrameClass.Base] (Formula.imp (.atom a0) .bot)) :
    [Formula.atom a0] ⊢[FrameClass.Base] (Formula.imp (.atom a0) .bot) := by
  lcountermodel
  exact h

/-! ### The schematic leaf

A leaf stated over `Formula` variables does not reduce to a closed inference. The tactic states
the degradation and leaves the goal alone; it does not crash, and it does not ground-reify.
-/

/--
info: lcountermodel: this leaf does not reduce to a closed inference — its context or its conclusion still mentions free variables, so there is nothing to look up. State the leaf at concrete formulas to diagnose it.
leaf: [] ⊢ A
-/
#guard_msgs in
example {fc : FrameClass} (A : Formula) (h : ⊢[fc] A) : ⊢[fc] A := by
  lcountermodel
  exact h

/-! ### The refusals

Two `throwError` paths. The first is `requireJudgment`'s, reached through this tactic; the second
is this module's own, on an object language the countermodel library has no rows for. The
fixture family below exists only to reach it: `judgment?` reads a derivation judgment
structurally, so any head constant applied to a frame class, a list and a conclusion is one.
-/

/-- error: expected a native derivation goal -/
#guard_msgs in
example : True := by
  lcountermodel

/-- A third object language, with no countermodel rows and no place to get any. -/
inductive FixtureFormula where
  /-- The one formula of the fixture language. -/
  | triv
  deriving DecidableEq

/-- A derivation family over the fixture language: structurally a judgment, and nothing else. -/
inductive FixtureDerivation : FrameClass → List FixtureFormula → FixtureFormula → Type where
  /-- The one derivation of the fixture family. -/
  | triv (fc : FrameClass) : FixtureDerivation fc [] .triv

/--
error: lcountermodel knows the object languages Formula and PlusFormula; this goal is a FixtureFormula derivation, which the countermodel library has no rows for
-/
#guard_msgs in
example : FixtureDerivation FrameClass.Base [] .triv := by
  lcountermodel

/-! ### The goal is left unassigned

The acceptance fixtures above establish this indirectly, by discharging the goal after the
tactic has run. This probe establishes it directly: it runs the tactic's body on a metavariable
of its own and reads `isAssigned` back.
-/

/-- The leaf the unassigned-goal probe runs on. -/
abbrev probeLeaf : Type := ⊢[FrameClass.Base] (Formula.imp (.atom a2) .bot)

open Lean Meta in
/--
info: lcountermodel: the countermodel library refutes this leaf, up to a renaming of its atoms.
row: BimodalLib.Countermodels.Boolean.GatedTableau.cmGatedImpBot
language: L
refuted inference: ⊭ (Formula.atom a2).imp Formula.bot
frame class: Base
grade: gated tableau
model: FormalSystem.Metalogic.Decidability.Verified.Bridge.not_valid_of_hasOpen_int
what the row shows: The gated-tableau grade's existence witness. Bulk admission of the pipeline's 1047 distinct gated statements waits on the pipeline emitting the open branch and its TimeOrdering; the data file carries neither. An ungated invalid verdict is never admitted at any grade.
A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
---
info: the diagnostic left the goal unassigned
-/
#guard_msgs in
run_meta do
  let goal ← mkFreshExprMVar (mkConst ``probeLeaf)
  diagnoseLeaf goal.mvarId!
  if ← goal.mvarId!.isAssigned then
    throwError "lcountermodel assigned the goal"
  logInfo "the diagnostic left the goal unassigned"

end BimodalLibTest.DiagnoseTest
