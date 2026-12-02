/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.ModalBoolean.Stability
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: the stability operator in `ModalBoolean` at `Base`

Second proofs, written in the TM⁺ derivation proof mode, of registered statements whose modal
operator is `⊡` or `⟐` and whose statements name no temporal operator.

Each script is paired by `reprove` with the statement it proves, so a script proving anything
else is a type error, and each carries a diagnostic record naming its outcome and, where the
mode's own rules did not suffice, its failure class.

## The selection, and the reason for each member

A sweep showing only successes measures nothing about the mode, so both outcomes are
represented and each member is chosen for a stated reason.

* **S1 `stabT`** — the minimal `⊡` law, and the one `lmodal_use` should serve directly.
  CLOSED BY RULES.
* **S2 `stabK`** — the K core of the family: the one law whose script must carry TWO
  guarantees into a `⊡` scope at once. CLOSED BY RULES.
* **S3 `stabFour`** — iteration: the script must KEEP a `⊡`-scoped fact rather than consume
  it. CLOSED BY RULES.
* **S4 `stabFive`** — the same shape in the `⟐` polarity, to check whether the dual is a
  second case for the scope tactic. CLOSED BY RULES.
* **S5 `boxStab` (MS)** — the bridge from `□`; the rule exists as `Stability.fromBox` and the
  question is whether any scope tactic reaches it. REFUSED, term escape.
* **S6 `atomStabOf` (AS)** — the one law with an `atoms` substitution class, so the script
  must carry a side condition the mode knows nothing about. REFUSED, term escape.
* **S7 `stabCollapse`** — a `stateLocal` law with one half in each camp, which is the
  sharpest single measurement here. HALF BY RULES, half by escape.

## What the refusals measure, verbatim

All three refusals come out of the same site and each one NAMES the formula that needs a
preservation rule the mode does not have:

* S5: ``keeping`` carries only ⊡, ⟐-scoped facts into the ⊡ scope; `A.box` needs its own
  preservation rule.
* S6: the same, with `φ` — an arbitrary formula, which is the whole content of AS's atom
  restriction.
* S7: the same, with `φ` again, on the rigid half only; the T half closes by `lmodal_use`.

Each is **`missing_tactic`**, not `missing_rule`: `Stability.fromBox` and `PlusAxiom.atom_stab`
both exist and the entry modules cite them, so what is missing is a scope tactic that reaches
them, not the rule. `automation_too_weak` is unreachable in a TM⁺ sweep and is recorded nowhere:
`lclose` is gated on `PropositionalClosure`, which TM⁺ does not instantiate, so no leaf here is
ever offered to leaf automation in the first place.

## Why an escape cites a different declaration than the entry

`assert_no_reference_citation` (`BimodalLib/ProofMode/Complete.lean`) bans a script whose value
cites its own paired statement, which is exactly what `exact <the entry>` would be. So a term
escape here cites what the entry's own proof cites — a bare axiom instance for S5 and S6, and
the rigid half `stabRigid` for S7 — rather than the entry.

`report_reference_descent` then measures the transitive question, and the measured answer is
that all seven scripts in this module come out **independent**: no script's constant closure
reaches its own paired statement. S7 is the one worth stating explicitly, because its escape
cites another declaration in the same entry module: `stabRigid` is the rigid HALF of the
collapse and a registered law in its own right, and the dependence runs from `stabCollapse` to
`stabRigid`, not back, so the closure does not reach the paired statement. A green citation
check on its own certifies only that nothing banned was cited, which that module's own
docstring says; the descent figure is the separate, larger claim.

## Tags

proof-mode · reprove · stability · modal · base · sweep
-/

namespace BimodalLib.ProofMode.ModalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage BimodalLib

/-! ### S1 `stabT` — `lmodal_use` on a `⊡` guarantee

The minimal `⊡` law. `lmodal_use` is the tactic that eliminates a necessity, and its
implementation dispatches on the PRESENCE of a second necessity bundle rather than on a language
name, so this script is the check that the dispatch reaches `⊡`. It does. The reference proof is
a single bundle citation with no tactic invocation, so its length is 0 in this unit and the row
is a measured loss whatever the script does. -/

#reprove_record pmStabT stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove BimodalLib.Theorems.ModalBoolean.stabT as pmStabT := by
  intro fc A
  lintro h
  lmodal_use h

#compare_record pmStabT BimodalLib.Theorems.ModalBoolean.stabT kind "hand"

/-! ### S2 `stabK` — two guarantees into one `⊡` scope

K distribution. The script must carry BOTH antecedents into the settled scope in one
`lmodal_intro settled … using`, which is the only entry in the selection that exercises the
multi-guarantee form of that tactic at `⊡`. -/

#reprove_record pmStabK stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove BimodalLib.Theorems.ModalBoolean.stabK as pmStabK := by
  intro fc A B
  lintro hab
  lintro ha
  lmodal_intro settled using [hab, ha] keeping [] as hab ha
  lapply hab
  lexact ha

#compare_record pmStabK BimodalLib.Theorems.ModalBoolean.stabK kind "hand"

/-! ### S3 `stabFour` — `keeping` rather than `using`

Iteration. The distinction this entry was chosen for is real and the script shows it: `using [h]`
CONSUMES `⊡A` and leaves `A` inside the scope, which does not prove the inner `⊡A`; `keeping [h]`
carries `⊡A` itself through, and that does. The measurement is that the mode's `⊡` scope already
knows `⊡`-scoped facts are preserved, with no new rule needed. -/

#reprove_record pmStabFour stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove BimodalLib.Theorems.ModalBoolean.stabFour as pmStabFour := by
  intro fc A
  lintro h
  lmodal_intro settled using [] keeping [h] as h
  lexact h

#compare_record pmStabFour BimodalLib.Theorems.ModalBoolean.stabFour kind "hand"

/-! ### S4 `stabFive` — the dual polarity, same script

`⟐A → ⊡⟐A`. Chosen to check whether `⟐` is a second case for the scope tactic: it is not. The
script is S3's verbatim, because `keeping` admits `⊡, ⟐`-scoped facts and `⟐A` is one. That is a
positive finding about the mode and is why this entry is in the selection rather than assumed. -/

#reprove_record pmStabFive stage "reprove" outcome "closed_by_rules" failure "none" escape 0 in
reprove BimodalLib.Theorems.ModalBoolean.stabFive as pmStabFive := by
  intro fc A
  lintro h
  lmodal_intro settled using [] keeping [h] as h
  lexact h

#compare_record pmStabFive BimodalLib.Theorems.ModalBoolean.stabFive kind "hand"

/-! ### S5 `boxStab` (MS) — the `□`-into-`⊡` preservation rule, missing

`□A → ⊡A`. The rule is `Stability.fromBox`, supplied by TM⁺ over `PlusAxiom.box_stab`, and the
rewriter's `crossingSchema` reaches it; no SCOPE tactic does. `lmodal_intro settled … keeping [h]`
with `h : □A` reports, verbatim:

> `keeping` carries only ⊡, ⟐-scoped facts into the ⊡ scope; `A.box` needs its own preservation
> rule

which names the gap exactly. The escape is the axiom instance the entry itself uses. -/

#reprove_record pmBoxStab stage "reprove" outcome "closed_with_term_escape"
  failure "missing_tactic" escape 1 in
reprove BimodalLib.Theorems.ModalBoolean.boxStab as pmBoxStab := by
  intro fc A
  exact .axiom [] _ (.box_stab A) (FrameClass.base_le fc)

#compare_record pmBoxStab BimodalLib.Theorems.ModalBoolean.boxStab kind "hand"

/-! ### S6 `atomStabOf` (AS) — a side condition the mode cannot see

`φ → ⊡φ` for an atom `φ`. This is the only entry in the selection whose registered statement
carries a substitution-class premise the script must take as a binder, and the mode has no
vocabulary for it: `lmodal_intro settled … keeping [h]` with `h : φ` reports the same
preservation-rule message, now naming `φ` itself. The gap is a tactic that consumes an
atom-hood hypothesis, and nothing in the mode's rule set is parameterized by one. -/

#reprove_record pmAtomStab stage "reprove" outcome "closed_with_term_escape"
  failure "missing_tactic" escape 1 in
reprove BimodalLib.Theorems.ModalBoolean.atomStabOf as pmAtomStab := by
  intro fc φ hAtom
  match φ, hAtom with
  | .atom p, _ => exact .axiom [] _ (.atom_stab p) (FrameClass.base_le _)
  | .bot, h => exact h.elim
  | .imp _ _, h => exact h.elim
  | .box _, h => exact h.elim
  | .untl _ _, h => exact h.elim
  | .snce _ _, h => exact h.elim
  | .stab _, h => exact h.elim

#compare_record pmAtomStab BimodalLib.Theorems.ModalBoolean.atomStabOf kind "hand"

/-! ### S7 `stabCollapse` — one half in each camp

`φ ↔ ⊡φ` for state-local `φ`, the sharpest single measurement here because the two halves fall
on opposite sides of the same boundary. `lsplit` opens both. The T half closes by `lmodal_use`
alone, exactly as S1 does. The rigid half reports the same preservation-rule message at `φ` that
S6 does, and its escape cites `stabRigid` — the rigid half as its own registered law, not this
entry — so one script carries both a rules outcome and an escape. -/

#reprove_record pmStabCollapse stage "reprove" outcome "closed_with_term_escape"
  failure "missing_tactic" escape 1 in
reprove BimodalLib.Theorems.ModalBoolean.stabCollapse as pmStabCollapse := by
  intro fc φ hSL
  lsplit
  · exact BimodalLib.Theorems.ModalBoolean.stabRigid φ hSL
  · lintro h
    lmodal_use h

#compare_record pmStabCollapse BimodalLib.Theorems.ModalBoolean.stabCollapse kind "hand"

end BimodalLib.ProofMode.ModalBoolean
