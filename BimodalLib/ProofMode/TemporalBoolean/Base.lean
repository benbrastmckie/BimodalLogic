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

The exceptions are the rows the invariant **reported** as independent, and they are kept as the
invariant found them rather than argued back into the tier the selection expected. `T1`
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

end BimodalLib.ProofMode.TemporalBoolean
