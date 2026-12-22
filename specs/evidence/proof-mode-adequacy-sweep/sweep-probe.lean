/-
Probe: the gate-one adequacy sweep's own acceptance checks.

This probe holds the assertions the sweep makes about the proof mode that are NOT a figure in
`data/proof-mode-adequacy-sweep.jsonl`. A figure is reproduced by re-elaborating the scripts
themselves; an obstruction is asserted here, so it cannot creep back in unnoticed.

## What it asserts, and why each one is an assertion rather than a prose note

1. `lstart` is a no-op against a closed registered statement. Every script in
   `BimodalLib/ProofMode/` opens with `intro` over the registered statement's own binders and
   goes straight to `lintro`, never with `lstart`: there is no context hypothesis for `lstart` to
   name, so `linter.unusedTactic` emits `'lstart' tactic does nothing`, and `BimodalLib` is built
   under `--wfail`. That is the first item of the gate's missing-rule list, and it is the one
   finding a later script could silently reintroduce — a single `lstart` added to a new entry
   module would fail that module's build with a message nobody connects to this gate. The
   `#guard_msgs` below pins the message, so the finding survives as a check rather than as a
   sentence in a report.

2. The scope chain's temporal introduction needs the `keeping` clause. The plain core
   `ltemporal_intro future using [...]` opens the scope with an EMPTY context — it selects only
   facts already headed by the scope's own operator — and the `always`/`sometimes` scope kinds do
   not exist in the core form at all. `ltemporalIntroKeeping` is the single declaration the gate
   admitted to run A from the excluded contributed-temporal merge, and seven of the eight
   Perpetuity entries rest on it. Both halves are asserted below, because the admission is the
   one qualification on the verdict's rule set and a reader has to be able to check that it was
   load-bearing rather than convenient.

`lake env lean` on this file exits 0 exactly when both assertions hold. It is wired into
`scripts/check-evidence-probes.sh`'s `WIRED` array, so a drift here is a red gate rather than
nothing at all.

Not library code: a probe, kept under specs/evidence/.
-/
import BimodalLib.ProofMode.Boolean.Base
import BimodalLib.ProofMode.ModalTemporalBoolean.Perpetuity

namespace ProofModeAdequacySweepProbe

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

set_option linter.unusedTactic true

/-! ### 1. `lstart` does nothing against a closed registered statement

The script body is B1 `identity`, the gate's floor, with one `lstart` inserted between the
`intro` over the binders and the `lintro`. Everything else is the entry module's own script. -/

/--
warning: 'lstart' tactic does nothing

Note: This linter can be disabled with `set_option linter.unusedTactic false`
-/
#guard_msgs in
reprove FormalSystem.Theorems.Combinators.identity as lstartIsANoOp := by
  intro fc A
  lstart
  lintro h
  lexact h

/-! ### 2. The core `ltemporal_intro` names no `△` scope and carries no `□` premise

Three assertions, all on P7 `boxToFuture`'s registered statement, so the goal is the entry
module's own rather than a hand-written approximation of it.

The first two are refusals of the plain core form. `always` is not among the scope kinds it
accepts at all, which is why no `△` scope in the Perpetuity fragment can be opened with it. And
where the core form IS accepted — `future` — a `□φ` premise cannot be carried through `using`,
because `using` selects only facts already headed by the scope's own operator. The third is the
`keeping` form on the same goal, succeeding: together the three say that `ltemporalIntroKeeping`
is not a convenience on this entry but the only route to its scope. -/

/-- error: expected `future` or `past` -/
#guard_msgs in
reprove FormalSystem.Theorems.Perpetuity.boxToFuture as coreFormHasNoAlwaysScope := by
  intro fc φ
  lintro hb
  ltemporal_intro always using [hb] as hk
  lmodal_use hk

/-- error: selected guarantee must have the matching G scope -/
#guard_msgs in
reprove FormalSystem.Theorems.Perpetuity.boxToFuture as coreFormCarriesNoBoxPremise := by
  intro fc φ
  lintro hb
  ltemporal_intro future using [hb] as hk
  lmodal_use hk

reprove FormalSystem.Theorems.Perpetuity.boxToFuture as keepingFormCarriesIt := by
  intro fc φ
  lintro hb
  ltemporal_intro future using [] keeping [hb] as hk
  lmodal_use hk

end ProofModeAdequacySweepProbe
