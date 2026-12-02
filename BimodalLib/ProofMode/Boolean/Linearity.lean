/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.Boolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: the two `LinearityDerived` disjunction rows, at the Boolean fragment

Two Boolean-fragment rows in a temporal gate, and the reason is a floor that cannot be met inside
the stated fragments.

## Why these two rows are here

The gate's own record requires at least four entries registered from each of
`FormalSystem/Theorems/TemporalDerived.lean`, `ConnectDerived.lean` and `LinearityDerived.lean`.
Only **three** `LinearityDerived` rows are registered in the stated scope — `tempLinearity`,
`tempLinearityLegacy` and `tempLinearityPast`, all three in `../TemporalBoolean/Base.lean`. The
floor is four. `orInlThm` and `orInrThm` are declared in that same module and registered at
`Boolean/Base`, which brings the count to five by **crossing the fragment clause**.

The crossing is stated here and reported in `docs/development/proof-mode-adequacy-temporal.md`
rather than passed off as in-fragment. The alternative candidate, `density` at `Dense`, crosses
the *frame-class* clause instead, and the dense-time rules belong to a records document still in
research — a worse crossing, not a better one.

## What these two rows also settle

`lleft` and `lright` had **no registered home anywhere** after gate one. The gate-two selection
watched for one: `../TemporalBoolean/Connect.lean`'s `orToSometimes` was the candidate, and it is
not one — its disjunction is in the *antecedent*, so the script reads it with `lcases` and never
introduces one. These two statements are exactly the constructively provable disjunction goals
the pair needs, and they are its only home in the whole registry.

## Not in `./Base.lean`, deliberately

The sweep aggregates over every record emitted by the modules in its `MEASURED` array, per gate.
Adding these entries to `./Base.lean` would move gate one's recorded 19-entry,
148-against-82 aggregate, which gate one's own report pins. A separate module keeps both gates
reproducible from one command.

## Conventions

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`; it never opens with `lstart` (see `../TemporalBoolean/Base.lean` for why).
-/

namespace BimodalLib.ProofMode.Boolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### L1 `orInlThm` — `lleft`'s only registered home

`A → (A ∨ B)`. Four invocations: discharge the antecedent, select the left disjunct, and the
hypothesis is the goal.

Both rows are **zero-denominator**: the reference proofs are terms, so `hand_proof_length` is 0
and the ratio is undefined rather than a loss. That was known before the entries were written and
is why their value is not their length but their existence: `lleft` is now exercised against a
registered statement rather than only inside a larger script's branch. Note what the citation ban
has to permit for it to count —
`lleft` emits `FormalSystem.Theorems.Propositional.orIntroL` into the script's own value, which
is why `Propositional` is a deliberate omission from `bannedNamespaces`. The omission is recorded
on the list itself, and this entry is the one that depends on it. -/

#reprove_record pmOrInlThm stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.LinearityDerived.orInlThm as pmOrInlThm := by
  intro fc A B
  lintro h
  lleft
  lexact h

#compare_record pmOrInlThm
  FormalSystem.Theorems.LinearityDerived.orInlThm kind "hand"

/-! ### L2 `orInrThm` — `lright`'s only registered home

`B → (A ∨ B)`, the mirror of L1 and verbatim under `lleft ↦ lright`.

The pair is worth having both halves of because the *library's* two proofs are not mirrors at
all: `orInlThm` is `impTrans (notNotIntro A) (compLeft (efqAxiom B))`, a three-constant
composition, while `orInrThm` is a single `Axiom.prop_s` instance — the disjunction is
`¬A → B`, so the right-introduction is K and the left-introduction is not. The mode is blind to
that asymmetry and its two scripts are identical — 4 invocations each — which is the right
behaviour for a tactic pair and is the thing these two rows measure. The library's asymmetry is
invisible in the ratio column, because both reference proofs are terms and both denominators are
0; it is visible only by reading the two reference proofs, which is a small argument for the
report carrying the zero-denominator share as a headline figure rather than a footnote. -/

#reprove_record pmOrInrThm stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.LinearityDerived.orInrThm as pmOrInrThm := by
  intro fc A B
  lintro h
  lright
  lexact h

#compare_record pmOrInrThm
  FormalSystem.Theorems.LinearityDerived.orInrThm kind "hand"

end BimodalLib.ProofMode.Boolean
