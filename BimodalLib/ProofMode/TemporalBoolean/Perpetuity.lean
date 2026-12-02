/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.TemporalBoolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: the `Perpetuity` supporting lemmas filed at `TemporalBoolean`

Gate one's report named these rows here by name: the perpetuity derivation's own supporting
lemmas whose statements carry temporal operators only, and which are therefore registered at
`TemporalBoolean` rather than at `ModalTemporalBoolean`. They were out of gate one's scope and
assigned to gate two, and this module is that inheritance.

## Why these five rows matter disproportionately

All five are **independent** of the rules their scripts invoke, and all five have *tactic*
reference proofs. That combination is rare in this pool — 98 of the 154 in-scope registered
entries have a term reference proof and so a `hand_proof_length` of 0, an automatic loss whatever
the script does — which makes these the densest source of honest brevity rows in the whole
selection. A ratio measured here is a measurement of the mode's reach rather than an artifact of
how the library happened to write the proof down.

## Two symmetric pairs, and the answer each one gave

The selection deliberately takes two pairs rather than four unrelated rows:

- `alwaysDne` / `alwaysDni`, the two directions of double negation under the `△` scope; and
- `futureKDist` / `pastKDistFromFuture`, K distribution on the future and past sides.

In the library the second member of each pair is *derived from* the first — `pastKDistFromFuture`
by time reflection of `futureKDist`, `alwaysDne` as the `doubleNegation` mirror of `alwaysDni`'s
`notNotIntro`. The two pairs answered differently, and the split is the most useful thing this
module measured:

- **The `△` pair is symmetric on both sides.** 4 invocations against 23, twice, with identical
  ratios. Neither side is cheaper for either the mode or the library.
- **The K pair is not, and it breaks the mode's way on the future side and the library's way on
  the past side.** `futureKDist` is 6 against 20 — a win. `pastKDistFromFuture` is 6 against
  **4** — a loss, and the only loss among these five that is not a loss by an order of magnitude.
  The reason is not that the mode's past side is weak: the two scripts are *identical* bar the
  direction keyword. It is that the library's past side is four tactics long, because reflecting
  the future row it already has is cheaper than proving anything.

That is gate one's own structural finding, reproduced on a pair chosen to isolate it: **the hand
proofs are short where the library has factored its own work, and a second proof may cite none of
that factoring.** `temporalDualityNeg` (P5) is the same effect at its extreme — 8 against 2,
because the library's two tactics are `alwaysDni` plus a contraposition and the citation ban
forbids the script from naming either.

## A mode defect found here, not in the rule set

`ltemporal_intro always` is reachable **only** through the `keeping` form of its syntax. The
plain `using`-only form, declared in `FormalSystem/Automation/ProofMode/Modal.lean`, routes
through a direction parser that accepts `future` and `past` only and refuses `always` with
*"expected `future` or `past`"*; the `keeping` form in `Temporal.lean` routes through a second
parser that does accept it. So every `△` introduction in this module carries a vacuous
`keeping []`, and the user guide's own example happens to pass a non-empty `keeping` list and so
never exhibits the restriction. That is a defect in the tactic's surface syntax rather than a
missing rule, and it is carried to the report's follow-up section as such.

## Conventions

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`; it never opens with `lstart` (see `./Base.lean` for why). A script that reaches
`lclose` is declared `noncomputable reprove`.
-/

namespace BimodalLib.ProofMode.TemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### P1 `alwaysDne` — double negation elimination under `△`

`△(¬¬φ) → △φ`. Four invocations against the reference proof's 23, a ratio of 0.173 and the
largest win in this module: enter the `△` scope with the hypothesis carried through `using`,
which strips one `△` and leaves `¬¬φ` in the body against the goal `φ`, and the leaf closer
discharges the propositional step.

`ltemporal_intro always` is the whole of the mode's contribution here, and the size of the win is
what the library has to do without it. `△φ` is `Hφ ∧ (φ ∧ Gφ)` by definition, so the reference
proof lifts the double-negation step separately through `H`, through the present and through `G`,
then reassembles the conjunction — a `pastKDistFromFuture` application, a `futureKDist`
application, and the plumbing between them. The scope rule does all three at once. This is a
tier-I row, so the win is an adequacy result and not packaging. -/

#reprove_record pmAlwaysDne stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.Perpetuity.alwaysDne as pmAlwaysDne := by
  intro fc φ
  lintro h
  ltemporal_intro always using [h] keeping [] as hb
  lclose

#compare_record pmAlwaysDne
  FormalSystem.Theorems.Perpetuity.alwaysDne kind "hand"

/-! ### P2 `alwaysDni` — double negation introduction under `△`, and the measured symmetry

`△φ → △(¬¬φ)`, the dual of P1. **The two scripts are the same length and the same shape**, with
only the direction of the propositional leaf differing — and the leaf is the one step neither
script writes out, because `lclose` decides it. 4 against 23 again, the same ratio to three
places.

So this pair is symmetric on *both* sides, which is the answer the selection was watching for and
not the one the `△` definition predicted. The library's two proofs are independent of each other
— `alwaysDni` goes through `notNotIntro`, `alwaysDne` through `Propositional.doubleNegation`, and
neither is derived from the other — yet they come out the same length, because the work in both
is the same three-way lifting through `H`, the present and `G`. The mode's symmetry here is
therefore matching rather than better, and what it demonstrates is that the `△` scope rule is
direction-blind in the way the definition is not.

Note what carries both of these rows: `lclose`, not a temporal rule. Both are recorded
`closed_with_leaf_automation`, so the win is split between the scope rule and the leaf closer and
neither row should be read as the scope rule's own. -/

#reprove_record pmAlwaysDni stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.Perpetuity.alwaysDni as pmAlwaysDni := by
  intro fc φ
  lintro h
  ltemporal_intro always using [h] keeping [] as hb
  lclose

#compare_record pmAlwaysDni
  FormalSystem.Theorems.Perpetuity.alwaysDni kind "hand"

/-! ### P3 `futureKDist` — generalized K on the future side

`G(A → B) → (GA → GB)`. The mode claims generalized K as a rule rather than an axiom, and this is
that claim's registered home on the future side: `ltemporal_intro future using [hImp, hA]` enters
the strict `G` scope carrying both guarantees, strips one `G` from each, and leaves the body goal
`B` with `A → B` and `A` available.

6 invocations against 20, a ratio of 0.3, and `closed_by_rules` with no leaf automation — so
unlike P1 and P2 this row's win is the scope rule's alone. Read it beside P4 below: the two
scripts are identical and the two ratios are 0.3 and 1.5. -/

#reprove_record pmFutureKDist stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.Perpetuity.futureKDist as pmFutureKDist := by
  intro fc A B
  lintro hImp
  lintro hA
  ltemporal_intro future using [hImp, hA] as h1 h2
  lapply h1
  lexact h2

#compare_record pmFutureKDist
  FormalSystem.Theorems.Perpetuity.futureKDist kind "hand"

/-! ### P4 `pastKDistFromFuture` — the past side, and the second measured symmetry

`H(A → B) → (HA → HB)`. The past mirror of P3, and **verbatim** under the single substitution
`future ↦ past`. Same 6 invocations — and a ratio of **1.5**, the only loss in this module and
the one row here that overturns a reading the earlier modules invited.

The mode's past side is indeed primitive: the scope rule has a past direction of its own, so this
script needs nothing the future one did not. What the loss measures is the *reference* proof.
`pastKDistFromFuture` is derived from `futureKDist` by reflecting both formulas, necessitating,
reflecting back, and normalizing the reflection away — and that is **four tactics**, because
every step of it is a single rule application over a row the library already has. A reflection is
not overhead; it is the cheapest proof in the module.

`./Base.lean` recorded the mode's past side as primitive for `pastCollapse` and `./ZTime.lean`
for `sinceExpandRule`, and it would be easy to read the three together as "past-side rows are the
mode's best wins". This row says they are not, and names the actual variable: a past-side row is
a win when the library proves it from scratch and a loss when the library reflects a future row
it has already proved. Primitiveness on the mode's side decides the *script*; factoring on the
library's side decides the *ratio*. -/

#reprove_record pmPastKDistFromFuture stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.Perpetuity.pastKDistFromFuture
    as pmPastKDistFromFuture := by
  intro fc A B
  lintro hImp
  lintro hA
  ltemporal_intro past using [hImp, hA] as h1 h2
  lapply h1
  lexact h2

#compare_record pmPastKDistFromFuture
  FormalSystem.Theorems.Perpetuity.pastKDistFromFuture kind "hand"

/-! ### P5 `temporalDualityNeg` — the duality step the scope chain reproduces

`▽(¬φ) → ¬△φ`. `▽ψ` is `¬△(¬ψ)`, so the statement unfolds to `¬△(¬¬φ) → ¬△φ`: the
contraposition of P2.

The point of the entry is that the script may cite neither P2 nor the statement itself, so it has
to rebuild the duality rather than transport it. It does, in the shape contraposition has in the
mode: discharge both negations as antecedents by `lintro`, leaving `⊥` as the goal, derive
`△(¬¬φ)` from the `△φ` now in hand by the same scope-and-leaf step P2 used, and apply the
surviving negation to it. No duality rule is involved — `¬` is `· → ⊥` and the mode's implication
rules carry the whole argument, which is why this row's script is the chain and not a lemma
invocation.

8 invocations against **2**, a ratio of 4 and the worst row in the whole gate-two selection. The
reference proof is two tactics because it is `alwaysDni` plus a contraposition, and P2 — the
very row this module measured at 4 against 23 — is in `bannedNamespaces`. So the same statement
is a 0.173 win when the library proves it and a 4.0 loss when the library composes it, and
nothing about the mode changed between the two. This row is the cleanest single instance of the
zero-sum the gate keeps finding: a comparison between a factored library and an unfactored
script measures the factoring, and the citation ban is what makes the measurement unavoidable
rather than a choice. It belongs in the report's headline, not in its tail. -/

#reprove_record pmTemporalDualityNeg stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.Perpetuity.temporalDualityNeg
    as pmTemporalDualityNeg := by
  intro fc φ
  lintro hSome
  lintro hAlways
  lhave hNN : (Formula.neg (Formula.neg φ)).always
  · ltemporal_intro always using [hAlways] keeping [] as hb
    lclose
  · lapply hSome
    lexact hNN

#compare_record pmTemporalDualityNeg
  FormalSystem.Theorems.Perpetuity.temporalDualityNeg kind "hand"

end BimodalLib.ProofMode.TemporalBoolean
