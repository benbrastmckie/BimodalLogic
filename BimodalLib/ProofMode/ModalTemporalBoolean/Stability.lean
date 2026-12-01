/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.ModalTemporalBoolean.Stability
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: the stability operator in `ModalTemporalBoolean` at `Base`

Second proofs, written in the TM⁺ derivation proof mode, of registered statements whose modal
operator is `⊡` or `⟐` and whose statements also name a temporal operator: the pasting
schemata, one in each polarity.

## The selection, and the reason for each member

* **T1 `stabAllFuture` (GS)** — the `⊡` polarity. GS is the one pasting law whose principal
  operator is `⊡` rather than `⟐`, and the only entry in the whole sweep whose refusal comes
  from the TEMPORAL scope rather than the modal one. REFUSED, term escape.
* **T2 `pasteFS` (FS)** — the `⟐` polarity, and the cheapest possible escape: FS is US at the
  guard `⊤`, so its reference proof is a single axiom instance and its length is 0 in this
  unit. A row of that shape is a measured loss whatever the script does, which is a property
  of the measurement unit rather than a sweep result. REFUSED, term escape.

Both polarities are represented, as this record requires, and the two refusals are at
DIFFERENT scope sites, which is the finding this pair exists to produce.

## What the refusals measure, verbatim

* T1, from the temporal scope: ``keeping`` carries only G, □-scoped facts into the G scope;
  `A.allFuture.stab` needs its own preservation rule. The missing rule is the `⊡`-into-`G`
  preservation step, which is exactly what the US axiom supplies at the term level.
* T2, from the modal scope: ``keeping`` carries only ⊡, ⟐-scoped facts into the ⊡ scope;
  `A.dstab.someFuture` needs its own preservation rule.

Each is **`missing_tactic`**: `PlusAxiom.untl_paste` exists and both entries cite it, so what
is missing is a scope tactic that reaches it. `automation_too_weak` is recorded nowhere, for
the reason stated in the sibling `ModalBoolean` module: `lclose` is gated on
`PropositionalClosure`, which TM⁺ does not instantiate, so no leaf here is ever offered to leaf
automation.

## Why T1's escape repeats the entry's own route

`assert_no_reference_citation` bans a script whose value cites its own paired statement, so
`exact stabAllFuture hA` is not available. T2's entry is a bare axiom instance and its escape is
that instance. T1's is a derivation from US, and its escape repeats that route rather than
citing the entry — which is what makes T1's `escape_size` the honest cost of the gap rather
than the cost of a one-line citation.

`report_reference_descent` measures both scripts as **independent**: neither closure reaches
its own paired statement.

## Tags

proof-mode · reprove · stability · modal · temporal · pasting · base · sweep
-/

namespace BimodalLib.ProofMode.ModalTemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage BimodalLib
open FormalSystem.PlusLanguage.ProofMode
open BimodalLib.Theorems.ModalBoolean (stabMono)

/-! ### T1 `stabAllFuture` (GS) — the `⊡`-into-`G` preservation rule, missing

`⊡Gφ → G⊡φ` for pure-future `φ`. The script's natural opening is to introduce the `G` scope and
carry `⊡Gφ` through it, and that is the step the mode refuses: `ltemporal_intro future …
keeping [h]` reports that the `G` scope admits only `G, □`-scoped facts. The gap is real and
nameable — a `⊡`-preservation rule for the temporal scopes — and US is the term-level law that
would supply it. -/

#reprove_record pmStabAllFuture stage "reprove" outcome "closed_with_term_escape"
  failure "missing_tactic" escape 1 in
reprove BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture as pmStabAllFuture := by
  intro fc A hA
  have dne : PlusDerivationTree fc [A.neg.neg] A :=
    ctxMp (.axiom _ _ (.peirce A .bot) (FrameClass.base_le fc))
      (deductionTheorem _ A.neg A (ctxMp (.axiom _ _ (.ex_falso A) (FrameClass.base_le fc))
        (ctxMp (.assumption _ A.neg.neg (by simp)) (.assumption _ A.neg (by simp)))))
  have k : PlusDerivationTree fc []
      ((PlusFormula.stab A).neg.imp (PlusFormula.dstab A.neg)) :=
    deductionTheorem [] _ _ (deductionTheorem _ (PlusFormula.stab A.neg.neg) .bot
      (ctxMp (.assumption _ (PlusFormula.stab A).neg (by simp))
        (ctxMp (thmIn (stabMono dne))
          (.assumption _ (PlusFormula.stab A.neg.neg) (by simp)))))
  have fMono : PlusDerivationTree fc []
      ((PlusFormula.someFuture (PlusFormula.stab A).neg).imp
        (PlusFormula.someFuture (PlusFormula.dstab A.neg))) :=
    ctxMp (.axiom [] _ (.right_mono_until (PlusFormula.stab A).neg
      (PlusFormula.dstab A.neg) PlusFormula.top) (FrameClass.base_le fc))
      (.temporal_necessitation _ k)
  have us : PlusDerivationTree fc []
      ((PlusFormula.someFuture (PlusFormula.dstab A.neg)).imp
        (PlusFormula.dstab (PlusFormula.someFuture A.neg))) :=
    .axiom [] _ (.untl_paste PlusFormula.top A.neg PlusFormula.IsPurePast.top hA.neg)
      (FrameClass.base_le fc)
  exact deductionTheorem [] _ _ (deductionTheorem _ _ .bot
    (ctxMp (ctxMp (thmIn us) (ctxMp (thmIn fMono)
        (.assumption _ (PlusFormula.someFuture (PlusFormula.stab A).neg) (by simp))))
      (.assumption _ (PlusFormula.stab A.allFuture) (by simp [PlusFormula.allFuture]))))

#compare_record pmStabAllFuture BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture
  kind "hand"

/-! ### T2 `pasteFS` (FS) — the `⟐` polarity, at a zero denominator

`F⟐φ → ⟐Fφ` for pure-future `φ`. US at the guard `⊤`, which is how `F` is defined over Until,
so the reference proof is one axiom instance and the escape is the same instance. The script's
natural opening refuses at the MODAL scope rather than the temporal one, which is what makes
this a different data point from T1 and not a restatement of it. -/

#reprove_record pmPasteFS stage "reprove" outcome "closed_with_term_escape"
  failure "missing_tactic" escape 1 in
reprove BimodalLib.Theorems.ModalTemporalBoolean.pasteFS as pmPasteFS := by
  intro fc A hA
  exact .axiom [] _ (.untl_paste PlusFormula.top A PlusFormula.IsPurePast.top hA)
    (FrameClass.base_le fc)

#compare_record pmPasteFS BimodalLib.Theorems.ModalTemporalBoolean.pasteFS kind "hand"

end BimodalLib.ProofMode.ModalTemporalBoolean
