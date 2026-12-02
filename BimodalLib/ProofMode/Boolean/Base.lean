/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.Boolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: `Boolean` at `Base`

Second proofs, written in the derivation proof mode, of registered statements with no modal and
no temporal operator.

Each script is paired by `reprove` with the statement it proves, so a script proving anything
else is a type error, and each carries a diagnostic record naming its outcome and, where the
mode's own rules did not suffice, its failure class.

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`. It never opens with `lstart`: against a closed registered statement, with no context
hypotheses to name, `lstart` emits "'lstart' tactic does nothing" from
`linter.unusedTactic`, and this library is built under `--wfail`. That is recorded as a finding
about the mode rather than worked around by weakening the linter.
-/

namespace BimodalLib.ProofMode.Boolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

/-! ### B1 `identity` — the floor

The minimal `lintro`/`lexact` pair. Every longer script in the gate is read against this one. -/

#reprove_record pmIdentity stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Combinators.identity as pmIdentity := by
  intro fc A
  lintro h
  lexact h

#compare_record pmIdentity FormalSystem.Theorems.Combinators.identity kind "hand"

/-! ### B2 `lceImpThm` — `lcases` on a conjunction, against a zero denominator

The reference proof is a term with no tactic invocation, so its length is 0 in this unit and this
row is a measured loss whatever the script does. -/

#reprove_record pmLceImpThm stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.ConnectDerived.lceImpThm as pmLceImpThm := by
  intro fc A B
  lintro h
  lcases h as hA _hB
  lexact hA

#compare_record pmLceImpThm FormalSystem.Theorems.ConnectDerived.lceImpThm kind "hand"

/-! ### B3 `pairing` — `lsplit`, the only entry that exercises it -/

#reprove_record pmPairing stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Combinators.pairing as pmPairing := by
  intro fc A B
  lintro hA
  lintro hB
  lsplit
  · lexact hA
  · lexact hB

#compare_record pmPairing FormalSystem.Theorems.Combinators.pairing kind "hand"

/-! ### B4 `casesRule` — `lcases` on a disjunction plus `lapply`

Disjunction elimination: a result people need to write, and the shape every case split takes. -/

#reprove_record pmCasesRule stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove FormalSystem.Theorems.Propositional.casesRule as pmCasesRule := by
  intro fc φ₁ φ₂ χ
  lintro h₁
  lintro h₂
  lintro hor
  lcases hor as hA hB
  · lapply h₁
    lexact hA
  · lapply h₂
    lexact hB

#compare_record pmCasesRule FormalSystem.Theorems.Propositional.casesRule kind "hand"

/-! ### B5 `classicalMerge` — `lhave`, the only entry that exercises it

`lhave` without `:=` leaves the intermediate assertion as its own obligation, and that
obligation — excluded middle for `P` — is what the leaf closer is for. So this row measures the
two together: the mode's own structural rules carrying the proof, and automation closing the one
leaf the rules cannot reach. -/

#reprove_record pmClassicalMerge stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.ModalS5.classicalMerge as pmClassicalMerge := by
  intro fc P Q
  lintro hpq
  lintro hnpq
  lhave hem : P.or P.neg
  · lclose
  · lcases hem as hp hnp
    · lapply hpq
      lexact hp
    · lapply hnpq
      lexact hnp

#compare_record pmClassicalMerge FormalSystem.Theorems.ModalS5.classicalMerge kind "hand"

/-! ### B6 `em` — the leaf closer's own row

One invocation of `lclose`, and the one entry whose reason *is* the closer. Exactly one
pure-`lclose` row is taken: a second would repeat this measurement. -/

#reprove_record pmEm stage "reprove" outcome "closed_with_leaf_automation"
  failure "missing_rule" escape 0 in
noncomputable reprove FormalSystem.Theorems.Propositional.em as pmEm := by
  intro fc A
  lclose

#compare_record pmEm FormalSystem.Theorems.Propositional.em kind "hand"

end BimodalLib.ProofMode.Boolean
