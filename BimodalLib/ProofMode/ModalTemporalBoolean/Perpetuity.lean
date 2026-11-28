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

/-! ### P5 `perpetuity5` — the mandated fifth principle, against a zero denominator

`◇▽φ → △◇φ`. P4's shape is consumed as a sub-step inside the mode, not as a cited lemma: `lhave`
re-derives `◇φ` by the same route, the `(◇, □)` carrying row lifts it to `□◇φ`, and the `(□, △)`
row carries that into the `△` scope.

The reference proof is the single composition `impTrans (perpetuity4 φ) (persistence φ)`, so its
length is 0 in this unit and the row is a measured loss whatever the script does. The honest
second number is the closure that composition rests on, which the plan records at 176 lines;
against that the script is far shorter. Both are reported and neither is reported alone. -/

#reprove_record pmPerpetuity5 stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.perpetuity5 as pmPerpetuity5 := by
  intro fc φ
  lintro hd
  lhave hdia : φ.diamond
  · lintro hbox
    lapply hd
    lmodal_intro necessity using [] keeping [hbox] as hb
    lintro hnot
    lapply hnot
    ltemporal_intro always using [] keeping [hb] as hk
    lmodal_use hk
  · lhave hbox : φ.diamond.box
    · lmodal_intro necessity using [] keeping [hdia] as hk
      lexact hk
    · ltemporal_intro always using [] keeping [hbox] as hk
      lmodal_use hk

#compare_record pmPerpetuity5 FormalSystem.Theorems.Perpetuity.perpetuity5 kind "hand"

/-! ### P6 `perpetuity6` — the mandated sixth principle, and the gate's decisive row

`▽□φ → □△φ`. The longest script in the selection. It proves the contraposed chain
`¬□△φ → ¬▽□φ` inside the mode and turns it round with `Propositional.impOfNegImpNeg` — the double
contraposition, taken from `Propositional` because `Perpetuity/` carries a same-shaped
`doubleContrapose` this script may not cite.

Three bridging steps have no *rule* in the measured set, and the obvious way to write each is a
raw term-mode escape: the `△`-congruence turning `¬▽¬φ` into `△φ`; the push from `△◇¬φ` to
`△¬□φ`; and the final double contraposition. **None of the three needs to be.** Each is replaced
below by run-A rules alone plus the leaf closer, on one pattern used three times: enter the scope
with `ltemporal_intro … using` so the scope operator comes off the fact, and hand the resulting
propositional leaf to `lclose`.

**Both variants were measured, and the escape-free one is what run A reports.** The escape variant
is 30 invocations with escapes elaborating to 271, 339 and 161 — **771** in total, against a
reference proof whose entire elaborated value is **230**, so even its largest single escape exceeds
the whole original. The script below is longer, at 34, and needs no escape at all. Run A reports
this one because an escape is by definition outside the rule set the gate measures, and reporting
the shorter variant would be reporting a figure the measured rules did not produce. The escape
variant's figures are kept here so the gate's escape clause is answered from measurement rather
than from silence: in run A no entry needs an escape, and the one place an escape was written it
was 3.35× its original. -/

#reprove_record pmPerpetuity6 stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.Perpetuity.perpetuity6 as pmPerpetuity6 := by
  intro fc φ
  lintro h
  lhave hchain : (φ.always.box).neg.imp (φ.box.sometimes).neg
  · lintro hn
    lintro hs
    lapply hs
    lhave hd : φ.neg.sometimes.diamond
    · lintro hb
      lapply hn
      lmodal_intro necessity using [hb] as hb
      -- In place of the first escape: `¬▽¬φ` to `△φ`, by one propositional leaf outside the
      -- `△` scope and one inside it.
      lhave hinner : φ.neg.neg.always
      · lclose
      · ltemporal_intro always using [hinner] keeping [] as hnn
        lclose
    · lhave hp5 : φ.neg.diamond.always
      · lhave hdia : φ.neg.diamond
        · lintro hbox
          lapply hd
          lmodal_intro necessity using [] keeping [hbox] as hb
          lintro hnot
          lapply hnot
          ltemporal_intro always using [] keeping [hb] as hk
          lmodal_use hk
        · lhave hbx : φ.neg.diamond.box
          · lmodal_intro necessity using [] keeping [hdia] as hk
            lexact hk
          · ltemporal_intro always using [] keeping [hbx] as hk
            lmodal_use hk
      -- In place of the second escape: `△◇¬φ` to `△¬□φ`. `using` takes the `△` off the fact,
      -- and what is left is modal K against a propositional leaf.
      · ltemporal_intro always using [hp5] keeping [] as hd2
        lintro hbx
        lapply hd2
        lmodal_intro necessity using [hbx] as hp
        lclose
  -- In place of the third escape: from `¬P → ¬Q` conclude `Q → P`, which is propositional.
  · lclose

#compare_record pmPerpetuity6 FormalSystem.Theorems.Perpetuity.perpetuity6 kind "hand"

/-! ### P8 `bridge1` — the `▽` introduction that is not reachable

`¬□△φ → ◇▽¬φ`. The entry was selected to exercise `lsometimes … using` (`lsometimesIntro`), the
only `▽` introduction in the selection, plus `lunfold`/`lfold` in a temporal setting. It exercises
neither, and the reason is in the statement rather than in the script: the conclusion is reached
by *refuting* `□△φ`, so there is no time at which a witness for `▽¬φ` is in hand, and a `▽`
introduction is exactly a witness rule. Measured: `lmodal_intro possibility` does reduce the goal
to `▽φ.neg`, with only `h : ¬□△φ` available, and `lsometimes present using` then needs a `φ.neg`
nothing supplies.

The script that does close it contraposes instead, and the two leaves it leaves behind are
propositional, so the leaf closer takes them. -/

#reprove_record pmBridge1 stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.Perpetuity.bridge1 as pmBridge1 := by
  intro fc φ
  lintro h
  lintro hb
  lapply h
  lmodal_intro necessity using [hb] as hn
  lhave hinner : φ.neg.neg.always
  · lclose
  · ltemporal_intro always using [hinner] keeping [] as hnn
    lclose

#compare_record pmBridge1 FormalSystem.Theorems.Perpetuity.bridge1 kind "hand"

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

/-! ### Findings, measured on P5, P6 and P8

**No entry in run A needs a term-mode escape, and the escape clause is answered by measurement
rather than by silence.** P6 was the only candidate, and it does not need one: all three of its
bridging steps — the `△`-congruence from `¬▽¬φ`, the push from `△◇¬φ` to `△¬□φ`, and the
final double contraposition — fall to one pattern applied three times: take the scope operator off
the fact with `ltemporal_intro … using`, then hand the propositional leaf to `lclose`. The cost is
length, not an escape: 34 invocations against the escape variant's 30.

Both variants were measured, so the clause is answerable either way. Had the escape variant been
reported, it would have **failed** the clause outright: its three escapes elaborate to 271, 339
and 161 — **771** in total — against a reference proof whose entire elaborated value is **230**, so
even its largest single escape exceeds the whole original. Run A reports the escape-free script
because an escape is by definition outside the rule set the gate measures, and reporting the
shorter variant would be reporting a figure the measured rules did not produce. What the pair
shows is narrower than a clause failure and more useful: the mode can reach every one of these
bridges, and the only thing the escape bought was brevity.

**`lsometimesIntro` has no run-A home either, and `lfold` now has none at all.** P8 was the only
entry assigned the `▽` introduction and the only remaining entry assigned `lfold`. Neither is
exercised: `bridge1`'s conclusion is reached by refuting `□△φ`, so no time has a witness for
`▽¬φ` in hand, and a `▽` introduction is exactly a witness rule — measured,
`lmodal_intro possibility` reduces the goal to `▽φ.neg` with only `h : ¬□△φ` available and
`lsometimes present using` then wants a `φ.neg` nothing supplies. With M5 having closed without
one, `lfold` is exercised nowhere in the selection.

**The `△` and `▽` scope kinds do not exist in the core `ltemporalIntro` at all.** Measured:
`ltemporal_intro always using [hinner] as hnn` is refused with `expected `future` or `past``, and
the same line compiles the moment an empty `keeping []` is added, because `always` is reachable
only through `ltemporalIntroKeeping`. That is stronger than the Phase 8 finding, which was only
that the core form drops its premises: the core form cannot name these scopes under any argument
list. Every `△` script in this module — P1, P2, P3, P4, P5, P6, P8, seven of the eight entries —
therefore rests on the single declaration admitted to run A from the excluded merge. The
admission is not a convenience; without it this fragment is unmeasurable.

**Section result, script against hand in tactic invocations**: P1 4 against 4, P2 6 against 2,
P3 5 against 4, P4 9 against 8, P5 15 against **0**, P6 34 against 7, P7 4 against 3, P8 9
against 4. Aggregate **86 against 32**: one tie, seven losses, no win.

**Whole selection, 19 entries**: **148 script against 82 hand**, a 1.80× loss; four wins (B1, M2,
M3, M4), two ties (B6, P1) and thirteen losses, three of those against a denominator of zero. The
hand aggregate reproduces the 82-invocation bar this gate's plan fixed in advance, which is the
check that the two sides were measured in one unit. Outcomes: fifteen `closed_by_rules`, four
`closed_with_leaf_automation`, no `closed_with_term_escape` and no `not_closed` — **every entry
closed**. The mode is adequate in reach and inadequate in the one thing this gate measures.

The three GO clauses are therefore answered as follows: shorter in aggregate — **no**, 148 against
82; shorter for a clear majority — **no**, 4 of 19; no escape longer than its original —
**satisfied**, because run A needs no escape anywhere. The verdict turns on the first two, and
neither is close. -/

end BimodalLib.ProofMode.ModalTemporalBoolean
