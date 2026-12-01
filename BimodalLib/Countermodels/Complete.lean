/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Countermodel.Lookup
import BimodalLib.Countermodel.Transfer
import BimodalLib.Countermodels.Boolean.GatedTableau
import BimodalLib.Countermodels.ModalBoolean.Base
import BimodalLib.Countermodels.ModalTemporalBoolean.Base
import BimodalLib.Countermodels.TemporalBoolean.Dense
import BimodalLib.Countermodels.TemporalBoolean.RTime
import BimodalLib.Countermodels.TemporalBoolean.ZTime
import BimodalLib.Index
import BimodalLib.Theorems.ModalBoolean.Stability
import BimodalLib.Theorems.ModalTemporalBoolean.Stability

/-!
# The countermodel half, complete

Every countermodel entry module is imported here, and the build invariants over the whole set
run here. Importing this module brings the whole countermodel half into scope, which is what the
index walk and the test library want.

The two `⊡` ENTRY modules are imported too, which is what the reciprocal arm of the near-miss
check below needs: it reads a registry row's `boundedBy` list, so the rows must be in scope.
The dependency runs one way only -- an entry module imports the countermodel module whose rows
its `bounded_by` clauses name, and this module imports both -- so there is no cycle.

## `assert_near_miss_targets_resolve`

The design record asks that a refuted inference and the theorem entry it is a near miss for
"name each other", and BOTH directions are now checked.

The forward arm is unchanged: every `some nearMiss` must resolve in the environment. The command
fails the build when a row names a declaration that is not there, which is the failure a rename
or a deletion would otherwise introduce silently.

The reciprocal arm is what `BimodalLib.PlusTheoremEntry` made constructible. While
`TheoremEntry` was the only row type, the laws the `⊡` refutations bound — an axiom constructor
and two semantic validity theorems — could not be registry rows at all, because `TheoremEntry`
is `Formula`-only by type, so there was no row for a countermodel row to be named by. The L⁺ row
is stated over `PlusFormula`/`PlusDerivationTree`, and `BimodalLib/Theorems/` now enters MS, the
collapse and GS as rows. The reciprocal arm therefore reads: for every countermodel row whose
`nearMiss` resolves to a declaration that HAS a registry row, that row's `boundedBy` list must
name the countermodel row back. A one-sided link fails the build and both names are reported.

The arm is scoped to the links it can check, and the scoping is a real limit rather than a
convenience. `boundedBy` is a field of `PlusTheoremEntry` and not of `TheoremEntry`, so a
`nearMiss` naming an L row cannot be checked in reverse; and a `nearMiss` naming a declaration
that is NOT a registry row — an axiom constructor, a validity theorem — has no `boundedBy` to
consult, so it passes the reciprocal arm on the forward arm alone. `cmSomePastStab`, which
carries no `nearMiss` at all because nothing in the tree states the law it bounds, is reached by
neither arm and is the honest disposition rather than a gap.

## Why there is no completeness check

`assert_registry_complete` demands a row for every closed derivation under
`FormalSystem/Theorems/`. The analogue here would demand a row for every `¬ Valid…`-shaped
theorem in `FormalSystem`, and that would indict around a hundred declarations across five
incompatible tiers: derivability-level independence results, definability results,
frame-property results, `StarFormula` refutations, and frame-level refutations with no class tag.
None of those is an inference failing in a model, so none of them is a countermodel row, and a
check that said otherwise would be wrong rather than strict. Registration here is by the
design record's explicit list, not by exhaustion.

## Tags

countermodel · invariant · near-miss · complete
-/

namespace BimodalLib

open Lean Meta Elab Command

/--
`assert_near_miss_targets_resolve` checks the near-miss pairing in BOTH directions. It fails
when a countermodel row's `nearMiss` field names a declaration that is not in the environment,
naming the row and the missing target; and it fails when that declaration has a registry row
whose `boundedBy` list does not name the countermodel row back, reporting both names. It logs
how many rows it checked, how many carry a near miss, and how many of those resolve to a
registry row and so are checked in reverse. Only imported modules are scanned, exactly as
`assert_registry_complete` is.
-/
syntax (name := assertNearMissTargetsResolve)
  "assert_near_miss_targets_resolve" : command

/-- Elaborates `assert_near_miss_targets_resolve`. -/
@[command_elab assertNearMissTargetsResolve]
def elabAssertNearMissTargetsResolve : CommandElab := fun stx =>
  match stx with
  | `(assert_near_miss_targets_resolve) => liftTermElabM do
    let rows ← countermodelRows
    let env ← getEnv
    let named := rows.filter (·.nearMiss.isSome)
    -- The L⁺ registry rows, each paired with the declaration it registers, so a `nearMiss`
    -- target can be looked up. Only this row type carries `boundedBy`, which is why the
    -- reciprocal arm reaches an L⁺-registered target and no other.
    let regRows ← plusRegistryRows
    let mut offenders : Array MessageData := #[]
    let mut reciprocal : Nat := 0
    for r in named do
      let some target := r.nearMiss | continue
      unless env.contains target do
        offenders := offenders.push
          m!"{r.decl} names {target} as its near miss, which is not in the environment"
        continue
      -- The reciprocal arm, for a target that has an L⁺ registry row.
      let some (_, ci) := regRows.find? (·.1 == target) | continue
      reciprocal := reciprocal + 1
      let bounded := (rowBoundedBy ci).getD []
      unless bounded.contains r.decl do
        offenders := offenders.push
          m!"{r.decl} names {target} as its near miss, but the registry row of {target} does \
            not name {r.decl} back in its boundedBy list (it names {bounded})"
    logInfo m!"checked {rows.size} countermodel row(s) in both directions; {named.size} name a \
      near miss, {reciprocal} of which resolve to a registry row and are checked in reverse"
    unless offenders.isEmpty do
      throwError "{offenders.size} countermodel row(s) have a near-miss link that does not \
        resolve in both directions; correct the name, add the reciprocal boundedBy entry, or \
        drop the field:{indentD (MessageData.joinSep offenders.toList Format.line)}"
  | _ => throwUnsupportedSyntax

assert_near_miss_targets_resolve

end BimodalLib
