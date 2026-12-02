/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.ModalTemporalBoolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: the rest of `ModalTemporalBoolean` at `Base`

The registered rows of this fragment that gate one's `./Perpetuity.lean` did not cover. Gate one
took the six perpetuity principles, `boxToFuture` and `bridge1`; this module takes the three rows
that were left — the persistence principle, the past-side modal-temporal bridge beside the
future-side one gate one measured, and the second bridge row.

## Entry M1 is the single best test in the whole gate

`Perpetuity.persistence` has the **longest independent tactic reference proof in the entire
in-scope pool**. Every other candidate for that description is either an ancestor of some rule
its script would invoke (so a packaging row) or has a term reference proof (so a zero
denominator). This one is neither, which makes its ratio the most informative single number gate
two produces about where the mode wins.

## Why these three and not `boxToFuture`'s module

Gate one's aggregate is computed over the sweep's own `MEASURED` array, and adding entries to
`./Perpetuity.lean` would move the recorded 19-entry, 148-against-82 figure that gate one's
report pins. The sweep aggregates per gate, so a new module beside it keeps both gates'
aggregates reproducible from one command. The same reasoning puts the two Boolean-fragment rows
in `../Boolean/Linearity.lean` rather than in `../Boolean/Base.lean`.

## Conventions

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`; it never opens with `lstart` (see `../TemporalBoolean/Base.lean` for why). A script
that reaches `lclose` is declared `noncomputable reprove`.
-/

namespace BimodalLib.ProofMode.ModalTemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### M1 `persistence` — the scope chain's carrying form, on the pool's longest honest proof

`◇φ → △◇φ`. The modal-5 carrying row lifts the possibility to `□◇φ`, the `(□, △)` row carries
that into the `△` scope intact, and modal T closes the body. **Seven invocations against 31, a
ratio of 0.225**, and no declaration in the chain states `◇φ → △◇φ`.

The tactic the plan predicted this entry would need is the one it uses: `ltemporal_intro …
keeping`, the carrying form rather than the stripping form, and the record's `distinct_tactics`
shows it. What makes the row load-bearing is not the tactic, though, but the denominator: the
reference proof is the longest independent tactic proof in the pool, so this is the one row where
a win cannot be explained away either as packaging or as a zero denominator. -/

#reprove_record pmPersistence stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.Perpetuity.persistence as pmPersistence := by
  intro fc φ
  lintro hd
  lhave hbox : φ.diamond.box
  · lmodal_intro necessity using [] keeping [hd] as hk
    lexact hk
  · ltemporal_intro always using [] keeping [hbox] as hk
    lmodal_use hk

#compare_record pmPersistence
  FormalSystem.Theorems.Perpetuity.persistence kind "hand"

/-! ### M2 `boxToPast` — the past-side bridge gate one left out

`□φ → Hφ`. Verbatim gate one's `boxToFuture` script under the substitution `future ↦ past`: the
`(□, H)` carrying row — the time reflection of TF — carries the boxed fact into the strict past
scope, and modal T closes the body.

**Four invocations against 4, a ratio of exactly 1** — a wash, and the pair with gate one's own
figure is what makes that informative. Gate one measured `boxToFuture` at **4 against 3**, a
ratio of 1.333. So the mode's two directions cost *identically* (4 and 4), while the library's
past proof costs one tactic more than its future proof (4 against 3) — the `simp only`
normalization the reflection needs. The mode is therefore very slightly *better* on the past side
than on the future side, by exactly the normalization step it does not pay.

Read that beside `../TemporalBoolean/Perpetuity.lean`'s `pastKDistFromFuture`, which is the same
situation with the opposite verdict: there the library's reflection route cost 4 against a
from-scratch future proof of 20, and the mode lost 6 to 4. Putting the two together isolates the
variable, and it is not the direction: it is whether the library's *future* row was proved from
scratch or was itself cheap. Where the future row is expensive, reflecting it is a large saving
the mode cannot match; where the future row is already cheap, reflection is pure overhead and the
mode draws level. -/

#reprove_record pmBoxToPast stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.Perpetuity.boxToPast as pmBoxToPast := by
  intro fc φ
  lintro hb
  ltemporal_intro past using [] keeping [hb] as hk
  lmodal_use hk

#compare_record pmBoxToPast
  FormalSystem.Theorems.Perpetuity.boxToPast kind "hand"

/-! ### M3 `bridge2` — the second bridge row, rebuilt rather than composed

`△◇¬φ → ¬▽□φ`. Gate one measured `bridge1` and not this one.

`▽ψ` is `¬△(¬ψ)`, so the consequent unfolds to `¬¬△(¬□φ)` and the whole statement is a double
contraposition. The script is that shape: discharge both negations by `lintro`, leaving `⊥`;
apply the surviving one to reduce the goal to `△(¬□φ)`; enter the `△` scope with the hypothesis
**stripped** this time, so the body holds `◇¬φ` against the goal `¬□φ`; and rebuild modal duality
there — discharge `□φ`, apply `◇¬φ` read as `□¬¬φ → ⊥`, and derive `¬¬φ` from the `φ` modal T
yields.

That last step is where the leaf closer turns out not to apply, and the reason is worth
recording. Inside the modal scope the goal is `[□φ] ⊢ ¬¬φ` and `lmodal_use hk as hphi` names a
*derivation* of `φ`, not a context entry — so `lclose`, which reads the object context's
propositional skeleton, sees `□φ → ¬¬φ` with `□φ` opaque and refuses: *"lclose cannot close this
leaf: its propositional skeleton is not a tautology, so no propositional closer applies"*. The
refusal is correct, and the fix is to spend the two implication rules the closer would have
subsumed (`lintro`, `lapply`, `lexact`). Consequence for the record: this row is
`closed_by_rules`, not `closed_with_leaf_automation`, and it needs no `noncomputable`. The
general point is that a named derivation and a context hypothesis are not interchangeable at the
leaf, which is not visible anywhere in the user guide.

Note the one thing the script may not do, and what it costs. The reference proof is
`modalDualityNeg`, `alwaysMono`, a double-negation step and a composition — four cited lemmas,
every one of them in `bannedNamespaces`. So the duality the library invokes has to be rebuilt
inside the `△` scope, and that rebuilding *is* the script. This is the same effect
`../TemporalBoolean/Perpetuity.lean`'s `temporalDualityNeg` row records at its extreme, and
having both means the gate can report it as a pattern rather than as one statement's accident.

**Twelve invocations against 4, a ratio of 3** — the second-worst row in the selection, behind
`temporalDualityNeg`'s 4.0, and worst for the same reason. -/

#reprove_record pmBridge2 stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.Perpetuity.bridge2 as pmBridge2 := by
  intro fc φ
  lintro h
  lintro hn
  lapply hn
  ltemporal_intro always using [h] keeping [] as hb
  lintro hbox
  lapply hb
  lmodal_intro necessity using [] keeping [hbox] as hk
  lmodal_use hk as hphi
  lintro hnot
  lapply hnot
  lexact hphi

#compare_record pmBridge2
  FormalSystem.Theorems.Perpetuity.bridge2 kind "hand"

end BimodalLib.ProofMode.ModalTemporalBoolean
