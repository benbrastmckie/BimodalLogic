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
what the row shows: The converse of the MS axiom □φ → ⊡φ. Together the two bound the ⊡ axiom set from above and below. The pairing is two-directional: this row names the MS entry and that entry names this row back in its boundedBy list.
A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
-/
#guard_msgs in
example (h : ⊢⁺[FrameClass.Base] (PlusFormula.imp (.stab (.atom a2)) (.box (.stab (.atom a2))))) :
    ⊢⁺[FrameClass.Base] (PlusFormula.imp (.stab (.atom a2)) (.box (.stab (.atom a2)))) := by
  lcountermodel
  exact h

/-! ### A hit needs the row's frame class to reach the goal's

`cmDensity` refutes `GGp₀ → Gp₀` at `ZTime`, and the same formula is the density axiom at
`Dense`. The three fixtures state it at `q` at three classes. At `Base`, which is below `ZTime`,
the row is a hit and the report says how the refutation carries down. At `Dense`, which is
incomparable with `ZTime`, the row is NOT a hit: the report is a miss that names the row and the
comparison that failed, and the tableau arm then closes the leaf — the formula is derivable
there. At a class variable the row is a hit against one instance, and the report says so.
-/

/-- `GGq → Gq`, the density axiom's formula at an atom that is not a schema variable. -/
abbrev densityAtQ : Formula :=
  Formula.imp (.allFuture (.allFuture (.atom a2))) (.allFuture (.atom a2))

/--
info: lcountermodel: the countermodel library refutes this leaf, up to a renaming of its atoms.
row: BimodalLib.Countermodels.TemporalBoolean.ZTime.cmDensity
language: L
refuted inference: ⊭ densityAtQ
frame class: ZTime
reach: the goal is stated at Base, and Base ≤ ZTime: every ZTime frame is a Base frame, so the refutation carries down by CountermodelEntry.transferLe.
grade: semantic
model: FormalSystem.Metalogic.Independence.not_validIn_ztime_density
what the row shows: Maximal at ZTime; the Base reading follows by transferLe. ZTime is incomparable with Dense and RTime, so this row says nothing about either.
A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
-/
#guard_msgs in
example (h : ⊢[FrameClass.Base] densityAtQ) : ⊢[FrameClass.Base] densityAtQ := by
  lcountermodel
  exact h

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: ⊭ densityAtQ
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
A registered row has this leaf's shape and does not reach its class: BimodalLib.Countermodels.TemporalBoolean.ZTime.cmDensity refutes the inference at ZTime, and Dense ≤ ZTime does not hold, so the row says nothing about a goal at Dense.
The in-repository tableau CLOSES the folded leaf at Dense: every branch closed, so there is no countermodel to report. A leaf the tableau closes is one a leaf closer should be able to prove — try lclose, and read a refusal from it as a gap in the closer rather than as evidence against the leaf.
-/
#guard_msgs in
example (h : ⊢[FrameClass.Dense] densityAtQ) : ⊢[FrameClass.Dense] densityAtQ := by
  lcountermodel
  exact h

/--
info: lcountermodel: the countermodel library refutes this leaf, up to a renaming of its atoms.
row: BimodalLib.Countermodels.TemporalBoolean.ZTime.cmDensity
language: L
refuted inference: ⊭ densityAtQ
frame class: ZTime
reach: the goal's frame class is schematic. The row refutes the instance at ZTime and at every class below it; it obstructs this goal only if nothing in the goal's context keeps its class away from those.
grade: semantic
model: FormalSystem.Metalogic.Independence.not_validIn_ztime_density
what the row shows: Maximal at ZTime; the Base reading follows by transferLe. ZTime is incomparable with Dense and RTime, so this row says nothing about either.
A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
-/
#guard_msgs in
example {fc : FrameClass} (h : ⊢[fc] densityAtQ) : ⊢[fc] densityAtQ := by
  lcountermodel
  exact h

/-- The comparison itself, at every pair the three fixtures above turn on and at the two
strictly ordered pairs of the `FrameClass` order they do not reach. -/
example : refutationReaches (some .Base) .ZTime = true
    ∧ refutationReaches (some .ZTime) .ZTime = true
    ∧ refutationReaches (some .Dense) .ZTime = false
    ∧ refutationReaches (some .RTime) .ZTime = false
    ∧ refutationReaches (some .ZTime) .Base = false
    ∧ refutationReaches (some .Dense) .RTime = true
    ∧ refutationReaches (some .RTime) .Dense = false
    ∧ refutationReaches none .ZTime = true := by decide

/-! ### The lookup miss, over each language

The miss message states the premise-matching limitation rather than leaving a user to read a
miss as "the library has nothing like this".
-/

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: ⊭ (Formula.atom a0).imp (Formula.atom a1)
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
The in-repository tableau refutes the folded leaf at Base, at the GATED TABLEAU grade: an open saturated branch passing every gate, so not_genericConsequenceIn_of_gatesOK applies to it.
gates: time_order_total=true box_anchored_check=true region_label_check=true temporal_witness_check=true branch_order_valid=true saturated=true no_closure=true root_denied=true root_world_known=true
No kernel term is constructed from this branch and no row is registered: bulk admission of gated verdicts is the theorem library's own work. A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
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
The in-repository tableau is stated for Formula and takes no TM⁺ leaf, so there is no tableau arm here. This leaf names no ⊡, so it is in the TM fragment: restate it in TM and lcountermodel will reach the tableau arm on it.
-/
#guard_msgs in
example (h : ⊢⁺[FrameClass.Base] (PlusFormula.imp (.atom a0) (.atom a1))) :
    ⊢⁺[FrameClass.Base] (PlusFormula.imp (.atom a0) (.atom a1)) := by
  lcountermodel
  exact h

/-! ### The tableau arm's four outcomes

A lookup miss hands the FOLDED leaf to the in-repository tableau. The gated verdict is pinned by
the two miss fixtures above, at `Base`, where the bundle holds. The three other outcomes are
pinned here: a closed tableau, a heuristic verdict at `ZTime`, and a schematic frame class. The
fuel-exhaustion arm is deliberately unpinned — no small leaf reaches it, and a fixture large
enough to would be a timing assertion rather than a message assertion.
-/

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: ⊭ (Formula.atom a0).imp (Formula.atom a0)
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
The in-repository tableau CLOSES the folded leaf at Base: every branch closed, so there is no countermodel to report. A leaf the tableau closes is one a leaf closer should be able to prove — try lclose, and read a refusal from it as a gap in the closer rather than as evidence against the leaf.
-/
#guard_msgs in
example (h : ⊢[FrameClass.Base] (Formula.imp (.atom a0) (.atom a0))) :
    ⊢[FrameClass.Base] (Formula.imp (.atom a0) (.atom a0)) := by
  lcountermodel
  exact h

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: ⊭ (Formula.atom a0).imp (Formula.atom a1)
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
The in-repository tableau reports the folded leaf INVALID at ZTime, and the verdict is EXPLICITLY HEURISTIC: the gate bundle does not hold on the open branch, so neither not_valid_of_hasOpen_int nor not_validZTime_of_hasOpen_int applies and no grade is claimed.
gates: time_order_total=true box_anchored_check=true region_label_check=false temporal_witness_check=false branch_order_valid=true saturated=true no_closure=true root_denied=true root_world_known=true
failed gates: region_label_check, temporal_witness_check
At ZTime the gate bundle is measured false even on a trivially invalid formula — region_label_check and temporal_witness_check come back false on an open branch there — so a heuristic verdict at that class is the expected outcome rather than a failure of this leaf. That is a fact about today's .ZTime rules and not a theorem about them.
-/
#guard_msgs in
example (h : ⊢[FrameClass.ZTime] (Formula.imp (.atom a0) (.atom a1))) :
    ⊢[FrameClass.ZTime] (Formula.imp (.atom a0) (.atom a1)) := by
  lcountermodel
  exact h

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: ⊭ (Formula.atom a0).imp (Formula.atom a1)
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
The goal's frame class does not reduce to one of the four classes, so the tableau arm cannot be run on this leaf: the tableau is decided per class.
-/
#guard_msgs in
example {fc : FrameClass} (h : ⊢[fc] (Formula.imp (.atom a0) (.atom a1))) :
    ⊢[fc] (Formula.imp (.atom a0) (.atom a1)) := by
  lcountermodel
  exact h

/-! ### The stability-modal refusal

An L⁺ leaf naming `⊡` that the L⁺ lookup misses is refused, with the absent `stab` tag named on
both sides of the channel, rather than exported. `⊡p₀ → ⊡p₁` is not a renaming of
`cmStabBox`'s `⊡p₀ → □⊡p₀`, so it misses.
-/

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 5 extended-language row(s) were compared.
leaf: ⊭ (PlusFormula.atom a0).stab.imp (PlusFormula.atom a1).stab
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
This leaf names the stability modal ⊡, and the channel has no wire format for it on either side: BimodalTools.CanonicalWire encodes Formula and carries no PlusFormula encoder or decoder, and the ModelChecker's own tag vocabulary has no stab tag to decode into. Adding one is a two-sided change that cannot be landed from this repository, so this is a stated refusal and not an export. The one step that can serve such a leaf is the library lookup above — BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox is the demonstration that it can.
-/
#guard_msgs in
example (h : ⊢⁺[FrameClass.Base] (PlusFormula.imp (.stab (.atom a0)) (.stab (.atom a1)))) :
    ⊢⁺[FrameClass.Base] (PlusFormula.imp (.stab (.atom a0)) (.stab (.atom a1))) := by
  lcountermodel
  exact h

/-! ### A leaf with a non-empty object context

The context is printed and the miss is explained, rather than the leaf being silently folded.
-/

/--
info: lcountermodel: no registered countermodel refutes this leaf, up to a renaming of its atoms. 8 base-language row(s) were compared.
leaf: [Formula.atom a0] ⊭ (Formula.atom a0).imp Formula.bot
The lookup matches premises positionally, as one folded inference, and every registered row carries an empty premise list; a leaf with a non-empty object context therefore cannot hit today, whatever the library holds.
The in-repository tableau refutes the folded leaf at Base, at the GATED TABLEAU grade: an open saturated branch passing every gate, so not_genericConsequenceIn_of_gatesOK applies to it.
gates: time_order_total=true box_anchored_check=true region_label_check=true temporal_witness_check=true branch_order_valid=true saturated=true no_closure=true root_denied=true root_world_known=true
No kernel term is constructed from this branch and no row is registered: bulk admission of gated verdicts is the theorem library's own work. A countermodel is a diagnostic: this is reported against the leaf, discharges nothing, and assigns no proof term to the goal.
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
