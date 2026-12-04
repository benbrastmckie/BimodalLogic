/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.TemporalBoolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: `TemporalBoolean` at `Base`

Second proofs, written in the derivation proof mode, of registered statements whose operators are
temporal and whose frame class is the base one.

## Every entry in this module is a rule home, not an adequacy result

A proof-mode entry falls into one of two tiers, and the partition is **computed** by
`report_reference_descent` in `BimodalLib/ProofMode/Complete.lean` rather than asserted here:

- **tier I, independent** — the script's transitive constant closure does not reach the
  registered statement it is a second proof of. Its length comparison is an adequacy result about
  the mode's reach.
- **tier II, ancestor** — the closure does reach it. The proof-mode rule the script's tactic
  emitted itself descends from the registered statement, so the script measures how well the mode
  *packages* a derivation the library already has. That is a smaller and different claim, and such
  a row carries no brevity conclusion.

Almost every entry in this module is **tier II**, and deliberately so. The linear-time rules this
gate exists to exercise were proved *from* these statements, so these statements are the only
registered homes those rules have: a gate that admitted only independent entries would leave
`llinearity cases`, `luntil intro`, `lsince contract` and the rest unexercised and report that
absence as adequacy. The circularity is therefore measured and published rather than selected
around — see `docs/development/proof-mode-adequacy-temporal.md`.

The exceptions are the rows the invariant **reported** as independent — `T1` and `T10`, two of
the thirteen — and they are kept as the invariant found them rather than argued back into the
tier the selection expected. `T1`
(`linearUntilLegacy`) is one: `llinearity cases` on the Until shape emits a rule built from
`Axiom.linear_until` directly, while `linearUntilLegacy` is that axiom's *re-associated* derived
form, so the rule descends from the axiom and not from the registered statement. Its Since mirror
`T2` (`linearSince`) is an ancestor, because that statement is itself the `ofReflect` route the
rule takes. The asymmetry is a measurement about how the two halves of CN were derived, and it is
exactly the kind of thing a hand-maintained tier column would have got wrong.

## Conventions

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`. It never opens with `lstart`: against a closed registered statement, with no context
hypotheses to name, `lstart` emits "'lstart' tactic does nothing" from `linter.unusedTactic`, and
this library is built under `--wfail`. That is recorded as a finding about the mode rather than
worked around by weakening the linter.

A script that reaches `lclose` is declared `noncomputable reprove`: a plain `reprove` fails with
"failed to compile definition … depends on 'tautologyDerivableFc'', which is 'noncomputable'".
-/

namespace BimodalLib.ProofMode.TemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### The linearity block — `llinearity cases` in all four shapes

`llinearity cases d₁ d₂ as hTogether hFirst hSecond` opens the three cases linearity licenses
from a pair of same-shape temporal facts, always in CN's order: both witnesses together, the
first witness earlier, the second witness earlier. The five entries here are every registered
statement in the four shapes the tactic accepts — two Until, two Since, three future
eventualities and one past — and the measurement they carry is whether the tactic's **output**
order survives the library's three different disjunct associations and rotations.

It does. Every one of the five closes by the mode's rules alone; what varies between them is only
which `lleft`/`lright` path each body goal takes, which is the association the library chose for
that statement and not a property of the mode. -/

/-! #### T1 `linearUntilLegacy` — the Until shape

CN re-associated left, `(A ∨ B) ∨ C`. The only registered statement in the Until shape the rule
takes, so this entry is the whole of `llinearity cases`'s Until-side evidence.

**Tier I, as measured.** The selection expected an ancestor here and the invariant disagreed: the
tactic's Until side emits a rule from `Axiom.linear_until`, which this statement re-associates
rather than founds, so the script's closure never reaches it. This row is therefore a genuine
adequacy result, and the only one in the linearity block. -/

#reprove_record pmLinearUntilLegacy stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.ProofSystem.DerivedAxioms.linearUntilLegacy as pmLinearUntilLegacy := by
  intro fc φ ψ χ θ
  lintro h
  lcases h as hU hV
  llinearity cases hU hV as hTog hFst hSnd
  · lleft
    lleft
    lexact hTog
  · lleft
    lright
    lexact hFst
  · lright
    lexact hSnd

#compare_record pmLinearUntilLegacy
  FormalSystem.ProofSystem.DerivedAxioms.linearUntilLegacy kind "hand"

/-! #### T2 `linearSince` — the Since shape

The mirror of T1, and the one rule shape the research sweep found with no measured home at all
before this gate. The script is T1's verbatim, which is itself the finding: the tactic's Since
side needs no different handling from its Until side. -/

#reprove_record pmLinearSince stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.ProofSystem.DerivedAxioms.linearSince as pmLinearSince := by
  intro fc φ ψ χ θ
  lintro h
  lcases h as hS hT
  llinearity cases hS hT as hTog hFst hSnd
  · lleft
    lleft
    lexact hTog
  · lleft
    lright
    lexact hFst
  · lright
    lexact hSnd

#compare_record pmLinearSince FormalSystem.ProofSystem.DerivedAxioms.linearSince kind "hand"

/-! #### T3 `tempLinearity` — the mandated entry, and the UF clause

TL in the paper's disjunct order, `F(Fφ ∧ ψ) ∨ (F(φ ∧ ψ) ∨ F(φ ∧ Fψ))`. The record mandates this
statement by name. It is also a direct user of `Axiom.self_accum_until` (UF), so it discharges
the gate's US-or-UF clause by itself.

The paper's order puts "both together" in the middle disjunct, so `hTog` takes `lright`/`lleft`
while T4's identical fact takes a bare `lleft`. -/

#reprove_record pmTempLinearity stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.LinearityDerived.tempLinearity as pmTempLinearity := by
  intro fc φ ψ
  lintro h
  lcases h as hF hG
  llinearity cases hF hG as hTog hFst hSnd
  · lright
    lleft
    lexact hTog
  · lright
    lright
    lexact hFst
  · lleft
    lexact hSnd

#compare_record pmTempLinearity FormalSystem.Theorems.LinearityDerived.tempLinearity kind "hand"

/-! #### T4 `tempLinearityLegacy` — the disjunct rotation

T3's statement with its disjuncts rotated twice, which is the question this entry asks: does the
rule's output shape survive a rotation, or does the tactic hand back a fixed association the
script then has to repair?

It survives. The script differs from T3's only in which `lleft`/`lright` path each of the three
body goals takes — the same three facts, re-addressed — so the rotation is absorbed by the
disjunction introductions and costs the mode nothing. -/

#reprove_record pmTempLinearityLegacy stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.LinearityDerived.tempLinearityLegacy
    as pmTempLinearityLegacy := by
  intro fc φ ψ
  lintro h
  lcases h as hF hG
  llinearity cases hF hG as hTog hFst hSnd
  · lleft
    lexact hTog
  · lright
    lleft
    lexact hFst
  · lright
    lright
    lexact hSnd

#compare_record pmTempLinearityLegacy
  FormalSystem.Theorems.LinearityDerived.tempLinearityLegacy kind "hand"

/-! #### T5 `tempLinearityPast` — the Since-side mirror the record requires

The past mirror of T4, and the only `LinearityDerived` row in scope with a tactic reference proof,
so the only one of the three that can contribute a non-zero denominator to the length comparison
at all — though as a tier-II row it contributes to no brevity clause.

The script is T4's verbatim with past facts in place of future ones. The mode's past side needs no
reflection step the author has to write: whatever `ofReflect` work the library's own derivation
does, `llinearity cases` absorbs. -/

#reprove_record pmTempLinearityPast stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.LinearityDerived.tempLinearityPast as pmTempLinearityPast := by
  intro fc φ ψ
  lintro h
  lcases h as hP hQ
  llinearity cases hP hQ as hTog hFst hSnd
  · lleft
    lexact hTog
  · lright
    lleft
    lexact hFst
  · lright
    lright
    lexact hSnd

#compare_record pmTempLinearityPast
  FormalSystem.Theorems.LinearityDerived.tempLinearityPast kind "hand"

/-! ### The Until/Since rule-home block — introduction, contraction, the past step, progress and
`lsometimes` elimination

Every Until and Since introduction and contraction rule, the past step rule, the `lsometimes`
elimination direction and the `lprogress` composition rule have their registered homes here. The
measurement these eight entries carry is coverage: whether each rule, applied to the one
registered statement it was proved from, closes that statement back by the mode's own rules.

Seven of the eight do, in four invocations or fewer apiece for the introduction and contraction
pairs. The eighth, `T10`, closes by a different route than the rule it was selected for, and that
substitution is the finding — see its own note. -/

/-! #### T6 `untilIntroRule` — `luntil intro`

`G g → (F e → U g e)`. The introduction rule's own registered shape, and the shortest honest
statement of what `luntil intro` does: it splits an Until goal into exactly the guarantee and the
eventuality the statement supplies. -/

#reprove_record pmUntilIntroRule stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.TemporalDerived.untilIntroRule as pmUntilIntroRule := by
  intro fc guard event
  lintro hG
  lintro hF
  luntil intro
  · lexact hG
  · lexact hF

#compare_record pmUntilIntroRule
  FormalSystem.Theorems.TemporalDerived.untilIntroRule kind "hand"

/-! #### T7 `sinceIntroRule` — `lsince intro`

`H g → (P e → S g e)`, the Since mirror of T6. The script is T6's verbatim with the past-side
tactic, which is the finding: the library derives this statement from T6's by closed time
reflection, and the mode needs no reflection step the author has to write. -/

#reprove_record pmSinceIntroRule stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.TemporalDerived.sinceIntroRule as pmSinceIntroRule := by
  intro fc guard event
  lintro hH
  lintro hP
  lsince intro
  · lexact hH
  · lexact hP

#compare_record pmSinceIntroRule
  FormalSystem.Theorems.TemporalDerived.sinceIntroRule kind "hand"

/-! #### T8 `untilContractRule` — `luntil contract`

`X e ∨ X(g ∧ U g e) → U g e`. The contraction rule's own registered shape. Three invocations
after the binders, and the shortest script in the whole gate-two selection: the tactic reduces
the Until goal to precisely the disjunction the statement's antecedent already is. -/

#reprove_record pmUntilContractRule stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.untilContractRule
    as pmUntilContractRule := by
  intro fc guard event
  lintro h
  luntil contract
  lexact h

#compare_record pmUntilContractRule
  FormalSystem.Theorems.DiscreteUnfolding.untilContractRule kind "hand"

/-! #### T9 `sinceContractRule` — `lsince contract`

`Y e ∨ Y(g ∧ S g e) → S g e`, the Since mirror of T8, and again verbatim. Note that neither
contraction entry needs the integer-time frame gate: both statements hold at every frame class,
and `luntil contract` / `lsince contract` are the two rules of the ZTime module that do not
require `FrameClass.ZTime ≤ fc`. -/

#reprove_record pmSinceContractRule stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.sinceContractRule
    as pmSinceContractRule := by
  intro fc guard event
  lintro h
  lsince contract
  lexact h

#compare_record pmSinceContractRule
  FormalSystem.Theorems.DiscreteUnfolding.sinceContractRule kind "hand"

/-! #### T10 `prevOfAllPastRule` — the entry `lstep past` could not close

`H φ → (Y ψ → Y φ)`. This is the only registered home for the past step rule, so it was selected
to exercise `lstep past`. **It does not.** The measurement, and it is the most informative single
row in this module:

* `lstep past using [hH] as h` is refused outright — *"selected guarantee must have the matching
  Y scope"*. The `using` list instantiates a `Y`- or `X`-scoped guarantee at the adjacent point,
  and an `H`-scoped fact is not one.
* `lstep past using [hY] keeping [hH] as hy hk` is accepted, and leaves the body goal `φ` with
  `hk : H φ` — the strict scope carried through temporal 4, *not* its instance at the body point.
  `H φ` at the predecessor says nothing about φ at the predecessor, so the body is unclosable.

So the mode has no way to instantiate a strict `G`/`H` fact at the adjacent point from inside an
`lstep` body, and `lstep past` is left unexercised by its own registered statement. That gap is
carried to the gate-two report's missing-rule list.

The entry nevertheless closes, by a different route that owes nothing to the step rule: `Y φ` is
by definition `S(⊥, φ)`, so the goal is a Since fact, and `lsince event using` maps its event
with a past-scoped implication. The implication `H(ψ → φ)` is built inside the mode by entering
the `H` scope with `hH` stripped — which `ltemporal_intro past using [...]` does and `lstep` does
not. Nine invocations against the reference proof's one.

The record's own `failure` field reads `none`, and correctly: the script closed by the mode's
rules, with no leaf automation and no term-mode escape, so the outcome vocabulary has nothing
else to say. `closed_by_rules` admits no failure class at all — the diagnostics layer rejects the
pair outright. The `lstep past` gap is therefore carried by this docstring and by the gate-two
report's missing-rule list, which is where a gap in a rule the entry did *not* need belongs. A
coverage figure read off the records alone would show this rule as exercised; it is not.

**Tier I, as measured, and for the same reason.** `report_reference_descent` reports this row
independent: because the script closed through `lsince event` rather than through the step rule,
its closure never reaches `prevOfAllPastRule`. The substituted route and the tier are one fact
seen twice, which is what makes the computed partition worth having — a hand-maintained tier
column would have filed this row under the rule it was selected for. -/

#reprove_record pmPrevOfAllPastRule stage "reprove" outcome "closed_by_rules"
  failure "none" escape 0 in
reprove FormalSystem.Theorems.TemporalDerived.prevOfAllPastRule as pmPrevOfAllPastRule := by
  intro fc φ ψ
  lintro hH
  lintro hY
  lhave himp : (ψ.imp φ).allPast
  · ltemporal_intro past using [hH] as hphi
    lintro _hpsi
    lexact hphi
  · lsince event using himp
    lexact hY

#compare_record pmPrevOfAllPastRule
  FormalSystem.Theorems.TemporalDerived.prevOfAllPastRule kind "hand"

/-! #### T11 `leadsToTransRule` — `lprogress trans`, and a refusal that no longer reproduces

`(φ → Fψ) → (G(ψ → Fχ) → (φ → Fχ))`. This entry was budgeted for a recorded `not_closed`: the
research sweep measured `lprogress trans` refusing this shape with *"the supplied first step has
a different leads-to form than the goal"*, and the gate's own risk table expected the family to
stay unexercised on one refused attempt.

The refusal does not reproduce. `lprogress trans using h1` is accepted against this goal and
leaves exactly the persistent second step, which is the remaining hypothesis. Five invocations.
The `lprogress` family is therefore **exercised** rather than named as a gap, and the earlier
refusal is recorded as superseded rather than carried forward — a rule whose measurement was
taken once and not re-taken is the defect this gate's "confirm rather than copy" rule exists to
prevent. -/

#reprove_record pmLeadsToTransRule stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.TemporalDerived.leadsToTransRule as pmLeadsToTransRule := by
  intro fc φ ψ χ
  lintro h1
  lintro h2
  lprogress trans using h1
  lexact h2

#compare_record pmLeadsToTransRule
  FormalSystem.Theorems.TemporalDerived.leadsToTransRule kind "hand"

/-! #### T12 `sometimesToOr` — `lsometimes cases`, the elimination direction

`▽φ → (Pφ ∨ (φ ∨ Fφ))`. Gate one selected two entries to exercise `lsometimes cases` and neither
in fact did; this is the registered statement on which it does, and it is the only one, because
this statement *is* the three-way case split the tactic performs. The three body goals arrive in
past, present, future order and each is a different `lleft`/`lright` address into the same
right-nested disjunction. Eleven invocations. -/

#reprove_record pmSometimesToOr stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.TemporalDerived.sometimesToOr as pmSometimesToOr := by
  intro fc φ
  lintro h
  lsometimes cases h as hp hn hf
  · lleft
    lexact hp
  · lright
    lleft
    lexact hn
  · lright
    lright
    lexact hf

#compare_record pmSometimesToOr
  FormalSystem.Theorems.TemporalDerived.sometimesToOr kind "hand"

/-! #### T13 `unfoldBackward` — the backward half of the unfolding pair, at `Base`

`X e ∨ X(g ∧ U g e) → U g e` at `FrameClass.Base` specifically, with the frame class *fixed* in
the statement rather than quantified — so this entry's binders are two formulas and no frame
class, which is the one shape variation in the whole selection.

Two proof-mode rules descend from this statement (`untilContractRule` is literally its `lift`),
which is why T8 and this row carry the same three-invocation script and why both are packaging
measurements rather than adequacy results. Keeping both is deliberate: T8 is the schematic form
every frame class sees and this is the Base-fixed one the library proved first, and a gate that
measured only one would not show that the mode is indifferent to which it is handed. -/

#reprove_record pmUnfoldBackward stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.DiscreteUnfolding.unfoldBackward as pmUnfoldBackward := by
  intro e g
  lintro h
  luntil contract
  lexact h

#compare_record pmUnfoldBackward
  FormalSystem.Theorems.DiscreteUnfolding.unfoldBackward kind "hand"

end BimodalLib.ProofMode.TemporalBoolean
