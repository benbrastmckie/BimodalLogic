/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.ModalBoolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: `ModalBoolean` at `Base`

Second proofs, written in the derivation proof mode, of registered statements whose operators
are modal and whose statements name no temporal operator.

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
`#reprove_record`'s `distinct_tactics` field lists every tactic the script invoked, by name, so
a views-tier invocation (`lunfold`, `lfold`) is distinguishable from a derivation-tier one
without a second measurement: M5 below is the fragment's views-tier row and its record names
`lunfold` there, while every other row in this module names derivation-tier tactics only.
-/

namespace BimodalLib.ProofMode.ModalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### M1 `boxToPresent` — `lmodal_use` alone, against a zero denominator

Modal T, the minimal modal row. The reference proof is a single axiom application with no
tactic invocation, so its length is 0 in this unit and the row is a measured loss whatever the
script does. -/

#reprove_record pmBoxToPresent stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.boxToPresent as pmBoxToPresent := by
  intro fc φ
  lintro h
  lmodal_use h

#compare_record pmBoxToPresent FormalSystem.Theorems.Perpetuity.boxToPresent kind "hand"

/-! ### M2 `diamond4` — against the fragment's largest hand proof

`◇◇φ → ◇φ`, against the largest hand proof in the fragment. The entry was selected to exercise
`lmodal_cases`, opening a possible alternative; it cannot, and the script below reaches the
result by naming `◇` as `¬□¬` and carrying the resulting `□¬φ` into a `□` body through modal 4
instead. The measurement behind "cannot" is in the closing note. -/

#reprove_record pmDiamond4 stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.diamond4 as pmDiamond4 := by
  intro fc φ
  lintro h
  lunfold diamond
  lintro hb
  lapply h
  lmodal_intro necessity using [] keeping [hb] as hb
  lintro hd
  lapply hd
  lexact hb

#compare_record pmDiamond4 FormalSystem.Theorems.Perpetuity.diamond4 kind "hand"

/-! ### M3 `modal5` — `lmodal_intro … keeping`

Carrying a `◇` fact through modal 5 into a `□` body: the scope chain's own modal carrying row
(`lmodalIntroKeeping`, task 944). -/

#reprove_record pmModal5 stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Perpetuity.modal5 as pmModal5 := by
  intro fc φ
  lintro h
  lmodal_intro necessity using [] keeping [h] as h
  lexact h

#compare_record pmModal5 FormalSystem.Theorems.Perpetuity.modal5 kind "hand"

/-! ### M4 `tBoxToDiamond` — the plain `lmodal_intro possibility` path

`lmodal_intro possibility` takes no scoped hypothesis list and is a distinct declaration from
the `keeping` form M3 exercises. The gate measures both. -/

#reprove_record pmTBoxToDiamond stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.ModalS5.tBoxToDiamond as pmTBoxToDiamond := by
  intro fc A
  lintro h
  lmodal_intro possibility
  lmodal_use h

#compare_record pmTBoxToDiamond FormalSystem.Theorems.ModalS5.tBoxToDiamond kind "hand"

/-! ### M5 `modalDualityNeg` — the views tier in a purely modal setting

`◇¬φ → ¬□φ`, with `lunfold diamond` naming `◇` as `¬□¬` at a local hypothesis. This is the
fragment's views-tier row; the record's `distinct_tactics` names `lunfold` beside the
derivation-tier tactics, which is how the two tiers are reported apart. -/

#reprove_record pmModalDualityNeg stage "reprove" outcome "closed_by_rules" failure "none"
  escape 0 in
reprove FormalSystem.Theorems.Perpetuity.modalDualityNeg as pmModalDualityNeg := by
  intro fc φ
  lintro h
  lunfold diamond at h
  lintro hb
  lapply h
  lmodal_intro necessity using [hb] as hphi
  lintro hn
  lapply hn
  lexact hphi

#compare_record pmModalDualityNeg FormalSystem.Theorems.Perpetuity.modalDualityNeg kind "hand"

/-! ### Fragment findings, measured here

**`lmodal_cases` has no home in this fragment, and M2 is not one.** `lmodal_cases` is the
tactic entry to `diamondConsequence`: from `◇A` and `□(A → B)` it concludes `◇B`, so it strips
the goal's own `◇` and leaves the body obligation `[A] ⊢ B`. On M2 that obligation is
`[◇φ] ⊢ φ`, measured directly, and `◇φ → φ` is not valid; adding `keeping [h]` only widens the
context to `[◇φ, ◇◇φ] ⊢ φ`, which is no more provable. The rule is useful exactly when the
goal's `◇` body follows from the cited fact's `◇` body at one alternative, and a `◇` *collapse*
is the one shape that is not of that form. This joins `lstart` and `lleft`/`lright` as a run-A
rule the fixed selection does not exercise — for the same kind of reason, the selection's shape
rather than the rule's. Whether any Perpetuity entry reaches it is settled by the later
fragments, not asserted here.

**The views tier is what made M2 a win.** The script that does close it opens with
`lunfold diamond` on the goal, and the whole proof is then structural: `lintro`, `lapply`, one
`lmodal_intro … keeping` carrying `□¬φ` into the `□` body through modal 4, and `lexact`. The
entry was selected as a derivation-tier row and is in fact the fragment's second views-tier row.

**Fragment result, script against hand in tactic invocations**: M1 3 against 0 (zero
denominator, a loss whatever the script does), M2 9 against 16, M3 4 against 6, M4 4 against 12,
M5 9 against 5. Aggregate 29 against 39: three wins, two losses, and the fragment's only
rules-free row is the one with no denominator to beat. -/

end BimodalLib.ProofMode.ModalBoolean
