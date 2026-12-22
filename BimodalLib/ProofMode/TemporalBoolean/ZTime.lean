/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.TemporalBoolean.ZTime
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: `TemporalBoolean` at `ZTime`

Second proofs of registered statements at `FrameClass.ZTime`, the integer-time frame class: the
one-step expansion pair, the backward induction schema Z1, the discreteness witness through its
noncomputable leaf route, the no-blocking-triple schema, and the unfolding table's forward half.

## Frame class

Every statement here either is stated at the literal `FrameClass.ZTime` or carries its own
`FrameClass.ZTime ≤ fc` certificate as an explicit hypothesis. Both discharge the integer-time
gate the ZTime rules take: a concrete class is decided, and an exact local certificate is reused.
Neither leaves the frame premise as a goal, so no script in this module opens with a frame
obligation — which is itself worth recording, because an *abstract* certificate would, and the
gate-one corpus had no statement in that shape to exhibit it.

## Tiers

Both tiers are present, and the partition is **computed** by `report_reference_descent` in
`../Complete.lean` rather than asserted here. Entries D1 and D2 — `unfoldForward` and `z1Schema`
— are the two largest measured wins in the whole gate-two selection, and they are nevertheless
**tier II**: fifteen proof-mode rules descend from `unfoldForward`, so the script that beats its
reference proof seven invocations to thirty-eight is measuring how well the mode *packages* the
very derivation it is scored against. A gate that read those two rows as adequacy results would
report the library's own factoring as the mode's reach.

## What this module does not contain, and why

The gate's selection put eight entries here. **Seven landed.** `dfSchema` (the paper's DF schema,
`(Hφ ∧ φ ∧ F⊤) → F(Hφ)`) did not, and the refusal is a new one — distinct from the two
`./Connect.lean` records.

**No carrying rule enters an `X` scope with a past-scoped fact.** DF is a one-step transport: at
the immediate successor every earlier time is `≤` the present, so `Hφ ∧ φ` now yields `Hφ` there
and nowhere further out. The script therefore reduces the eventual goal to `X(Hφ)` and asks to
enter the `X` scope keeping `Hφ`, and the carrying table
(`FormalSystem/Automation/ProofMode/Carrying.lean`) refuses by name:

> `keeping` carries only G-scoped facts into the X scope; φ.allPast needs its own preservation
> rule

That table has rows `G → G`, `G → X`, `H → H`, `H → Y`, `□ → □/G/H/△` and the two modal-5 rows —
and no `H → X` row, because no such row is *sound*: `Hφ` at the successor needs `φ` at the
present as well, so the rule is the conjunction `(Hφ ∧ φ) → X(Hφ)`, which is `prevAllPast`
composed with `Axiom.enrichment_until` and not a carrying rule at all. Routing round it fails
twice more, both measured:

* `ltemporal_cases hF using [] keeping [hH] as hb hk` on the `F⊤` conjunct →
  *"`keeping` carries only G, □-scoped facts into the G scope; φ.allPast needs its own
  preservation rule"*. This one is a refusal the mode is **right** to make: the `F⊤` witness is
  not the immediate successor, and `Hφ` genuinely does not survive to an arbitrary future point
  without `Gφ`. The DF schema is about discreteness, and an eventuality rule cannot see it.
* `luntil intro` on the eventual goal is a **no-op loop**: it leaves `G ⊤` beside the original
  goal `F(Hφ)` unchanged. Measured, not inferred.

So the gap is specific and nameable: the mode has every *strict* temporal transport and no
**discrete one-step past transport**. It is carried to
`docs/development/proof-mode-adequacy-temporal.md`'s missing-rule list with a proposed follow-up.
As in `./Connect.lean`, the refusal is recorded here and in the plan's exclusion table rather
than as a `not_closed` record, because the gate's apparatus cannot record a non-closing entry at
all: `reprove X as Y := t` elaborates `t` against the registered statement's type and rejects an
unresolved metavariable, so an entry with no proof is not a declaration, has no pairing row, and
emits no record.

## Conventions

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`; it never opens with `lstart` (see `./Base.lean` for why). A script that reaches
`lclose` is declared `noncomputable reprove`.
-/

namespace BimodalLib.ProofMode.TemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### D1 `unfoldForward` — `luntil expand`, and the largest measured win in the gate

`U(g,e) → (X e ∨ X(g ∧ U g e))` at `FrameClass.ZTime`. The forward unfolding step itself: the
statement *is* the tactic's own two branches joined by a disjunction, so the script is the tactic
followed by one disjunct selection per branch.

`luntil expand d as hEvent hContinue` opens the two one-step branches an Until fact licenses on
integer time, each proving the *same* conclusion: the event has already arrived at the adjacent
point (`X e`), or the guard holds there with the Until fact surviving (`X (g ∧ U g e)`).

Read the win carefully. Seven invocations against the reference proof's thirty-eight, and the
reference proof is long because it assembles `Axiom.self_accum_until` and the propositional
plumbing by hand. But **fifteen proof-mode rules descend from this statement**,
`untilExpandCases` among them, so `luntil expand` is this derivation repackaged. The row is tier
II and carries no brevity conclusion — it is the clearest case in the selection of why the two
tiers are reported apart. -/

#reprove_record pmUnfoldForward stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.unfoldForward as pmUnfoldForward := by
  intro e g
  lintro h
  luntil expand h as hEvent hContinue
  · lleft
    lexact hEvent
  · lright
    lexact hContinue

#compare_record pmUnfoldForward
  FormalSystem.Theorems.DiscreteUnfolding.unfoldForward kind "hand"

/-! ### D2 `z1Schema` — `linduction future`

`G(Gφ → φ) → (F(Gφ) → Gφ)`, the paper's Z1 schema and the backward-induction principle of
ℤ-time. The statement is the tactic's two premises curried in front of its conclusion, so the
script is two `lintro`s, the tactic, and one `lexact` per obligation.

Tier II, and for the same reason as D1: `futureBackwardInduction`, the rule `linduction future`
emits, is proved from this statement. The row measures packaging. What it does establish is that
the tactic reads its two obligations off the goal in the order the statement curries them, with
no reassociation step in between — six invocations against twenty-nine. -/

#reprove_record pmZ1Schema stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.z1Schema as pmZ1Schema := by
  intro φ
  lintro hStep
  lintro hBase
  linduction future
  · lexact hStep
  · lexact hBase

#compare_record pmZ1Schema
  FormalSystem.Theorems.DiscreteUnfolding.z1Schema kind "hand"

/-! ### D3 `untilExpandRule` — the expansion shape, frame-parametric

`U(guard,event) → (X event ∨ X(guard ∧ U guard event))` at every `fc` with
`FrameClass.ZTime ≤ fc`. The expansion rule's own registered shape, beside D1's consequence
shape. What this entry adds over D1 is the frame side: the certificate arrives as an explicit
hypothesis rather than from a concrete class, and the tactic reuses it exactly, leaving no frame
goal. The library proves this row by lifting D1, so the two scripts being identical after the
binders is the expected result and not a redundancy — and the registered statement has a *term*
reference proof, so this is a deliberate zero-denominator row whose `hand_proof_length` is 0 and
whose ratio is therefore undefined rather than a loss. -/

#reprove_record pmUntilExpandRule stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.untilExpandRule as pmUntilExpandRule := by
  intro fc hFrame guard event
  lintro h
  luntil expand h as hEvent hContinue
  · lleft
    lexact hEvent
  · lright
    lexact hContinue

#compare_record pmUntilExpandRule
  FormalSystem.Theorems.DiscreteUnfolding.untilExpandRule kind "hand"

/-! ### D4 `sinceExpandRule` — the Since mirror

`S(guard,event) → (Y event ∨ Y(guard ∧ S guard event))`, the Since-side mirror the record
requires. Verbatim D3 under the substitution `luntil expand ↦ lsince expand`.

The library derives this row by time reflection of the future one; the mode derives it from its
own Since-side rule. So the two halves of the past side are independently witnessed here rather
than one being the reflection of the other — the same asymmetry `./Base.lean` recorded for
`pastCollapse`, and now on a second pair. Also a zero-denominator row. -/

#reprove_record pmSinceExpandRule stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.sinceExpandRule as pmSinceExpandRule := by
  intro fc hFrame guard event
  lintro h
  lsince expand h as hEvent hContinue
  · lleft
    lexact hEvent
  · lright
    lexact hContinue

#compare_record pmSinceExpandRule
  FormalSystem.Theorems.DiscreteUnfolding.sinceExpandRule kind "hand"

/-! ### D5 `succIndicatorAt` — `lstep future` into a tautologous leaf

`⊢[fc] X ⊤` at every `fc` with `FrameClass.ZTime ≤ fc`, the discreteness witness. Two invocations
after the binders: `lstep future using []` enters the adjacent point through the checked
shifted-context rule with no guarantee carried, and the body goal `⊤` is a propositional
tautology the leaf closer discharges.

This is the entry that forced the `noncomputable reprove` convention, and the reason is worth
stating once. `lclose` emits `tautologyDerivableFc'`, which is `noncomputable`; `reprove`
declares a `def` returning a derivation tree, not a `theorem`, so the compiler does try to
compile it and fails with "failed to compile definition … depends on 'tautologyDerivableFc'',
which is 'noncomputable'". The keyword is load-bearing here, not cosmetic. -/

#reprove_record pmSuccIndicatorAt stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.DiscreteUnfolding.succIndicatorAt
    as pmSuccIndicatorAt := by
  intro fc h
  lstep future using []
  lclose

#compare_record pmSuccIndicatorAt
  FormalSystem.Theorems.DiscreteUnfolding.succIndicatorAt kind "hand"

/-! ### D6 `noBlockingTriple` — the entry `luntil induction` could not close

`U(q,p) → (U(r,p) ∨ U(s,q))` at `FrameClass.ZTime`. This is the **only** registered statement in
the whole in-scope pool that `luntil induction` applies to at all, so it was selected to exercise
the generalizing Until induction rule. **It does not**, and the measurement is the most
informative row in this module.

`luntil induction h` is accepted and assembles cleanly: the goal supplies the conclusion
`C = U(r,p) ∨ U(s,q)`, the fact its guard `q` and event `p`, and it hands back two obligations —
the one-step premise `X(p ∨ (q ∧ C)) → C` now, and the same premise under strict `G`. Neither is
dischargeable:

* The premise needs the disjunction **split under the `X`**, and no rule does that.
  `lcases hX as h₁ h₂` on the `X`-headed fact → *"lcases expected an object conjunction or
  disjunction"*; `ltemporal_cases hX using [] as hb` → *"expected a strict future or past
  eventuality goal"*. The missing rule is exactly `X(A ∨ B) → (X A ∨ X B)` — valid on integer
  time, where `X` is a function, and absent from the rule set.
* The strict-`G` obligation is worse: the surviving Until fact cannot enter the scope at all.
  `ltemporal_intro future using [] keeping [h]` → *"`keeping` carries only G, □-scoped facts into
  the G scope; q.untl p needs its own preservation rule"* — the same missing plain-fact
  preservation row `./Connect.lean` records, met here from the other direction.

So the entry closes **without** the rule it was selected for, by one-step expansion instead:
expand the Until fact, and in the event branch the `X p` the first disjunct's contraction wants
is already there, while in the continue branch `X(q ∧ U(q,p))` shifts to the adjacent point and
yields the `X q` the second disjunct's contraction wants.

Two findings, and they pull in opposite directions. `luntil induction` is a rule with **no
registered home it can close**: it has exactly one applicable statement in scope and refuses it,
so the rule is unexercised by the entire results library and the gate cannot measure it. And the
statement it refuses is a one-step consequence of a rule the mode *does* have — which is why this
row is recorded as `closed_by_rules` with no failure class: the mode carried the script on its
own rules, and what failed was the selection's hypothesis about which rule would carry it. Both
go to the missing-rule list. -/

#reprove_record pmNoBlockingTriple stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.noBlockingTriple as pmNoBlockingTriple := by
  intro p q r s
  lintro h
  luntil expand h as hEvent hContinue
  · lleft
    luntil contract
    lleft
    lexact hEvent
  · lright
    luntil contract
    lleft
    lstep future using [hContinue] as hc
    lcases hc as hq hu
    lexact hq

#compare_record pmNoBlockingTriple
  FormalSystem.Theorems.DiscreteUnfolding.noBlockingTriple kind "hand"

/-! ### D7 `unfoldTableForward` — the distribution the mode supplies, in the goal direction

`U(g,e) → (X e ∨ (X g ∧ X(U g e)))` at `FrameClass.ZTime`. The table form of D1: the second
disjunct distributes the `X` over the conjunction instead of leaving it outside.

The distribution is where the work is, and it goes the **other way** from the one
`./Connect.lean`'s `unfoldTableBackward` row found missing. There the antecedent *supplied*
`X g ∧ X(U g e)` and the mode had no rule to merge two `X` facts into one, so that script cost 25
invocations against 14. Here the conjunction is in the **goal**, and `lstep future using
[hContinue]` is exactly the rule for it: the goal `X g` becomes `g` at the adjacent point with
the `X`-stripped `hContinue : g ∧ U g e` available, and likewise for `X(U g e)`.

So one direction of the `X`/`∧` distribution is a two-line consequence of generalized Next K and
the other has no rule at all. That is a finding about the *shape* of the gap rather than its
size, and it is the pair of rows — this one and `unfoldTableBackward` — that establishes it:
either alone would have read as a property of the statement. -/

#reprove_record pmUnfoldTableForward stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.unfoldTableForward
    as pmUnfoldTableForward := by
  intro e g
  lintro h
  luntil expand h as hEvent hContinue
  · lleft
    lexact hEvent
  · lright
    lsplit
    · lstep future using [hContinue] as hc
      lcases hc as hg hu
      lexact hg
    · lstep future using [hContinue] as hc
      lcases hc as hg hu
      lexact hu

#compare_record pmUnfoldTableForward
  FormalSystem.Theorems.DiscreteUnfolding.unfoldTableForward kind "hand"

end BimodalLib.ProofMode.TemporalBoolean
