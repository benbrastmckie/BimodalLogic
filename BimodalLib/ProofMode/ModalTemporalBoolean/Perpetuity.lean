/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.ModalTemporalBoolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: the `ModalTemporalBoolean` Perpetuity section

Second proofs, written in the derivation proof mode, of the registered Perpetuity statements:
the six principles P1 to P6, and the bridge and monotonicity rows beside them.

Each script is paired by `reprove` with the statement it proves, so a script proving anything
else is a type error, and each carries a diagnostic record naming its outcome and, where the
mode's own rules did not suffice, its failure class.

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`. It never opens with `lstart`: against a closed registered statement, with no context
hypotheses to name, `lstart` emits "'lstart' tactic does nothing" from
`linter.unusedTactic`, and this library is built under `--wfail`. That is recorded as a finding
about the mode rather than worked around by weakening the linter.

Every script in this module belongs to **run A**: the rules of the scope chain, the leaf closer
and the views tier, which are the only rules the gate's verdict rests on. Run B, under the
excluded rule set, is a separately namespaced second run.

**The two tiers are reported separately, per entry, by the record itself.** A
`#reprove_record`'s `distinct_tactics` field lists every tactic the script invoked, by name, so a
views-tier invocation (`lunfold`, `lfold`) is distinguishable from a derivation-tier one without
a second measurement.

**The `△`/`▽` scripts below rest on the one admitted declaration from the excluded merge.**
`ltemporal_intro always … keeping` is `ltemporalIntroKeeping`
(`FormalSystem/Automation/ProofMode/Temporal.lean`), admitted to run A as the scope chain's own
carrying mechanism together with the `Carrying.lean` rule table it consults. Nothing else from
that merge is used here. The admission is not cosmetic and the measurement says why: the core
`ltemporalIntro` at `Modal.lean` takes no `keeping` clause, and `ltemporal_intro future using []`
on P7's goal leaves `⊢[fc] φ` with an **empty** context — every outer fact is dropped — so
without the admitted declaration no temporal scope in this fragment can be entered carrying
anything, and P1, P3 and P7 alike would record `not_closed`.
-/

namespace BimodalLib.ProofMode.ModalTemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### P1 `perpetuity1` — the mandated first principle

`□φ → △φ`. The `△` scope over a body closed by modal T, with the `(□, △)` carrying row supplying
the `△□φ` premise. No declaration in this construction states `□φ → △φ`. -/

#reprove_record pmPerpetuity1 stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.perpetuity1 as pmPerpetuity1 := by
  intro fc φ
  lintro hb
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk

#compare_record pmPerpetuity1 FormalSystem.Theorems.Perpetuity.perpetuity1 kind "hand"

/-! ### P2 `perpetuity2` — the mandated second principle

`▽φ → ◇φ`. `◇φ` is `¬□¬φ`, so `lintro` opens the boxed negation and the `▽` fact is refuted by
building `△¬φ` from it: P1's shape at `¬φ`, contraposed inside the mode rather than by citing P1.

The entry was selected to exercise `lsometimes cases`. It does not; see the closing note. -/

#reprove_record pmPerpetuity2 stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.perpetuity2 as pmPerpetuity2 := by
  intro fc φ
  lintro hs
  lintro hbox
  lapply hs
  ltemporal_intro always using [] keeping [hbox] as hk
  lmodal_use hk

#compare_record pmPerpetuity2 FormalSystem.Theorems.Perpetuity.perpetuity2 kind "hand"

/-! ### P3 `perpetuity3` — the mandated third principle, and the scope chain composing

`□φ → □△φ`. The `(□, □)` row carries the fact into the modal scope and the `(□, △)` row then
carries it into the temporal one. This is the entry that evidences the two carrying rows
composing. -/

#reprove_record pmPerpetuity3 stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.perpetuity3 as pmPerpetuity3 := by
  intro fc φ
  lintro hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk

#compare_record pmPerpetuity3 FormalSystem.Theorems.Perpetuity.perpetuity3 kind "hand"

/-! ### P4 `perpetuity4` — the mandated fourth principle

`◇▽φ → ◇φ`. Both `◇`s open by `lintro`; the inner `¬▽¬`-shaped double negation is discharged by a
second `lintro`/`lapply` pair rather than by a bridge lemma.

The entry was selected to exercise `lsometimes cases` nested inside a modal scope. It does not;
see the closing note. -/

#reprove_record pmPerpetuity4 stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.perpetuity4 as pmPerpetuity4 := by
  intro fc φ
  lintro hd
  lintro hbox
  lapply hd
  lmodal_intro necessity using [] keeping [hbox] as hb
  lintro hnot
  lapply hnot
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk

#compare_record pmPerpetuity4 FormalSystem.Theorems.Perpetuity.perpetuity4 kind "hand"

/-! ### P7 `boxToFuture` — the `G` scope rather than the `△` scope

`□φ → Gφ`. The entry was selected for the plain core `ltemporal_intro future`, which takes no
scoped hypothesis list. That form cannot prove it — measured in the closing note — so the script
uses the `keeping` form, and what the entry in fact measures is the admitted declaration's
necessity. -/

#reprove_record pmBoxToFuture stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.boxToFuture as pmBoxToFuture := by
  intro fc φ
  lintro hb
  ltemporal_intro future using [] keeping [hb] as hk
  lmodal_use hk

#compare_record pmBoxToFuture FormalSystem.Theorems.Perpetuity.boxToFuture kind "hand"

/-! ### Findings, measured on P1–P4 and P7

**`lsometimes cases` has no run-A home, and neither P2 nor P4 is one — but for a sharper reason
than a missing entry shape.** On P2's goal, `lsometimes cases hs as hPast hNow hFuture` does open
the three branches, and the present one closes in two invocations
(`lmodal_intro possibility`, `lexact hNow`). The past and future branches hand back
`hPast : φ.somePast` and `hFuture : φ.someFuture`, and `Formula.somePast φ` is `⊤ S φ` — a
*since* formula, not an implication — so `lapply hPast` is refused outright
(`lapply conclusion does not match the goal`, measured). The only rules that eliminate a `snce`
or `untl` formula are `lsince`, `luntil` and the `expand`/`contract` family, and every one of
them is **run B**. The three-way elimination is therefore a run-A rule two of whose three
branches run A cannot discharge: not a selection with no entry of the right shape, but a rule
whose own output is in a language the measured rule set cannot read.

**The plain core `ltemporal_intro` cannot close P7, and the one admitted declaration is
load-bearing.** `ltemporal_intro future using []` on P7's goal leaves `⊢[fc] φ` with an **empty**
context: the `□φ` premise is dropped, because the core form selects only facts already headed by
the scope's own operator. Every temporal scope opened in this module therefore needs
`ltemporal_intro … keeping`, i.e. `ltemporalIntroKeeping`, the single declaration admitted to
run A from the excluded merge. Without it P1, P3, P4 and P7 all record `not_closed` — four of the
eight Perpetuity rows, including three of the four mandated principles in this group. The
admission is what makes the mandated selection measurable at all, which is the ground it was
granted on.

**The acceptance figures are offset by exactly one, systematically.** Converting a deduction-form
script to a registered closed statement replaces `lstart h` with `intro fc φ` plus `lintro h`, so
every figure in `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean`'s own
table is one lower than the gate's figure for the same script: P1 3 against 4 here, P2 5 against
6, P3 4 against 5, P4 8 against 9. A report that carried those figures over would understate
every converted script by one invocation.

**Group result, script against hand in tactic invocations**: P1 4 against 4, P2 6 against 2,
P3 5 against 4, P4 9 against 8, P7 4 against 3. Aggregate 28 against 21: one tie, four losses,
no win. The Perpetuity hand proofs are short in this unit precisely because they compose each
other — `perpetuity2` is two invocations because it is `perpetuity1` contraposed — while a script
may cite none of them and must rebuild the composed structure each time. That is the gate's
central measurement and not an artefact: the mode is being compared against a library that has
already factored its own work. -/

end BimodalLib.ProofMode.ModalTemporalBoolean
