/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.TemporalBoolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: `TemporalBoolean` at `Base`, the independent block

Second proofs of registered base-class temporal statements that are **not** ancestors of the
rules their scripts invoke. These are the rows that carry the length comparison: a script here is
a second derivation rather than a repackaging of the library's own, so its length against the
reference proof's is a measurement of the mode's reach.

## What this module does not contain, and why

The gate's selection put seven entries here, four of them the `ConnectDerived` rows that meet
that module's floor. **Three landed.** The four `ConnectDerived` rows did not, and neither did the
three further `ConnectDerived` rows in scope that were not selected: all seven are unprovable in
the mode as it stands, each refused by a tactic with its own message, and the refusals fall into
two groups.

**No preservation rule enters a time scope with a plain fact.** `connectFuture` (`φ → GPφ`),
`connectPast` (`φ → HFφ`) and `discretePropagateBwd` (`X⊤' → H X⊤'`) all ask for a scope entry
carrying an unscoped hypothesis, and `ltemporal_intro … keeping` refuses each one by name:

> `keeping` carries only G, □-scoped facts into the G scope; φ needs its own preservation rule

The carrying table (`FormalSystem/Automation/ProofMode/Carrying.lean`) has rows for G- and
□-scoped sources and none for a plain formula, which is exactly the connection principle (US/NP)
these statements *are*. So the mode cannot state them, and the US axiom they are derived from
goes unexercised by this block.

**No rule eliminates an Until at an arbitrary frame class.** `untlBotFalseThm` (`U(X,⊥) → ⊥`)
needs the eventuality an Until fact carries; `ltemporal_cases` refuses it — *"expected a strict
future or past eventuality goal"* — because `⊥` is not an eventual goal, `lclose` refuses it —
*"its propositional skeleton is not a tautology"* — and `luntil expand`, which would open the
fact, requires `FrameClass.ZTime ≤ fc` where this statement is schematic. `discreteSymmFwd` and
`discreteSymmBwd`, the Until↔Since symmetry pair, have no tactic at all: `luntil intro` reduces
the Until goal to `G ⊥` plus `F ⊤'`, and the first is unprovable.

Both gaps are carried to `docs/development/proof-mode-adequacy-temporal.md`'s missing-rule list
with a proposed follow-up. They are reported as refusals with their messages rather than as
`not_closed` records, because **the gate's apparatus cannot record a non-closing entry at all**:
`reprove X as Y := t` elaborates `t` against the registered statement's type and rejects an
unresolved metavariable, so an entry with no proof is not a declaration, has no pairing row, and
emits no record. The `not_closed` outcome in `BimodalLib/Diagnostics/Record.lean` is therefore
unreachable from an entry module, and a coverage figure read off the dataset alone counts only the
entries that closed. That asymmetry is itself a finding about the gate, not about the mode.

## Tiers

Every entry that landed here is **tier I** as measured by `report_reference_descent` in
`../Complete.lean`. See `../README.md` for what the citation and descent invariants each certify.
-/

namespace BimodalLib.ProofMode.TemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### C1 `orToSometimes` — `lsometimes` on the introduction side

`(Pφ ∨ (φ ∨ Fφ)) → ▽φ`, the converse of `T12`. Where `T12` exercised `lsometimes cases`, this
row exercises all three introduction directions in one script: the disjunction splits into past,
present and future and each branch takes the matching `lsometimes` direction. The direction is an
explicit argument rather than inferred, because `φ` may itself be a `Pψ` and so is not recoverable
from the witness — which this statement, quantified over an arbitrary `φ`, is precisely the case
for.

This is also the registered disjunction goal the gate was watching for `lleft`/`lright`. It is
not one: the disjunction here is in the *antecedent*, so the script reads it with `lcases` and
never introduces one. `lleft`/`lright` therefore still have no in-fragment registered home, and
the two `Boolean/Linearity.lean` entries remain their only one. -/

#reprove_record pmOrToSometimes stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.TemporalDerived.orToSometimes as pmOrToSometimes := by
  intro fc φ
  lintro h
  lcases h as hp hrest
  · lsometimes past using hp
  · lcases hrest as hn hf
    · lsometimes present using hn
    · lsometimes future using hf

#compare_record pmOrToSometimes
  FormalSystem.Theorems.TemporalDerived.orToSometimes kind "hand"

/-! ### C2 `pastCollapse` — `ladvance`, and the cheapest honest row in the gate

`PPφ → Pφ`. Three invocations after the binders, and the one place in the selection where
`ladvance` is exercised: the fact is a past eventuality, the goal is a past eventuality, and
`ladvance` is the tactic for exactly that pair — it opens the outer eventuality with an eventual
body conclusion, so the inner `Pφ` arrives as the body assumption and discharges the goal
directly.

Note what the script does *not* need: no reflection step, although the library derives this
statement by `time_reflection` from `futureCollapse`. The mode's past side is primitive enough
that the past collapse is not the reflected future collapse but its own three lines. -/

#reprove_record pmPastCollapse stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.TemporalDerived.pastCollapse as pmPastCollapse := by
  intro fc φ
  lintro h
  ladvance h using [] as hb
  lexact hb

#compare_record pmPastCollapse
  FormalSystem.Theorems.TemporalDerived.pastCollapse kind "hand"

/-! ### C3 `unfoldTableBackward` — the predicted win that is a loss, and why

`X e ∨ (X g ∧ X(U g e)) → U g e` at `FrameClass.Base`. The selection predicted a win: this is one
of the longest tactic reference proofs at Base, and `T13`'s near-identical statement closed in
four invocations against fourteen.

It loses, and the gap between the two statements is the whole explanation. `T13`'s antecedent is
`X e ∨ X(g ∧ U g e)`, which is literally what `luntil contract` reduces an Until goal to, so the
script is `lintro`, `luntil contract`, `lexact`. This statement's antecedent distributes the `X`
over the conjunction — `X g ∧ X(U g e)` — and **the mode has no rule for that distribution**.
`lstep future`, which would shift both `X` guarantees to the adjacent point and let the body
conjoin them, refuses at this frame class: *"integer-time reasoning requires
FrameClass.ZTime ≤ FrameClass.Base"*, and this statement is fixed at `Base`.

What closes it instead is `llinearity cases` on the two `X` facts, read as the two Until facts
they are (`X φ` is `U(⊥, φ)` by definition). That yields the conjoined event in its first case
and two degenerate cases whose events carry a `⊥` conjunct, which `lclose` discharges through a
`G`-scoped implication. The guard arrives as `⊥ ∧ ⊥` rather than `⊥`, so each case needs an
`lrewrite` through the registered `conjunctionSelfIff` to match the goal.

The cost is 25 invocations against the reference proof's 14. Three findings come out of it: the
`X`-over-conjunction distribution is a missing rule; `lstep`'s integer-time gate is stricter than
the statements the library proves at `Base` require; and `llinearity cases` is usable as a
general Until-conjunction combiner, which is more than it was built for and worth recording as a
capability rather than only as a workaround. -/

#reprove_record pmUnfoldTableBackward stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.DiscreteUnfolding.unfoldTableBackward
    as pmUnfoldTableBackward := by
  intro e g
  lintro h
  luntil contract
  lcases h as hXe hXand
  · lleft
    lexact hXe
  · lright
    lcases hXand as hXg hXu
    llinearity cases hXg hXu as hTog hFst hSnd
    · lrewrite FormalSystem.Theorems.ProofMode.conjunctionSelfIff at hTog as h2
      lexact h2
    · lhave himp : ((g.and Formula.bot).imp (g.and (Formula.untl g e))).allFuture
      · ltemporal_intro future using []
        lintro hb
        lclose
      · luntil event using himp
        lrewrite FormalSystem.Theorems.ProofMode.conjunctionSelfIff at hFst as h3
        lexact h3
    · lhave himp : ((Formula.bot.and (Formula.untl g e)).imp (g.and (Formula.untl g e))).allFuture
      · ltemporal_intro future using []
        lintro hb
        lclose
      · luntil event using himp
        lrewrite FormalSystem.Theorems.ProofMode.conjunctionSelfIff at hSnd as h4
        lexact h4

#compare_record pmUnfoldTableBackward
  FormalSystem.Theorems.DiscreteUnfolding.unfoldTableBackward kind "hand"

end BimodalLib.ProofMode.TemporalBoolean
