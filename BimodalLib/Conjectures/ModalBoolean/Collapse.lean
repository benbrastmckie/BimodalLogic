/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.PlusLanguage.Derivation
import FormalSystem.PlusLanguage.PlusStateLocal
import BimodalLib.Conjecture

/-!
# Conjecture: the collapse of `⊡` is derivable

On a state-local formula `⊡` is the identity: `φ ↔ ⊡φ` is valid at every frame
(`plusStateLocal_stab_iff` in `FormalSystem/PlusLanguage/PlusStateLocal.lean`), by a semantic
argument. That the extended system DERIVES it is settled: the derivation is
`BimodalLib.Theorems.ModalBoolean.stabCollapse`, and this conjecture's registration is kept at
status `derived` as the link from the question to the entry that answers it.
-/

namespace BimodalLib.Conjectures

open FormalSystem.ProofSystem FormalSystem.PlusLanguage

/-- The extended system derives `φ ↔ ⊡φ` for every state-local `φ`, at every frame class. -/
def stabCollapseDerivable : Conjecture where
  statement := ∀ (fc : FrameClass) (φ : PlusFormula), φ.StateLocal →
    Nonempty (PlusDerivationTree fc [] ((φ.imp φ.stab).and (φ.stab.imp φ)))
  fragment := .ModalBoolean
  ops := { stab := true }
  frameClass := none
  status := .derived
  note := "DERIVED. The answering entry is BimodalLib.Theorems.ModalBoolean.stabCollapse, \
    whose statement is this one verbatim, and its registry row records the substitution class \
    stateLocal [0]. The derivation goes by recursion on the state-local formula, from the \
    axiom p → ⊡p at atoms and the S5 laws of ⊡, with the untl and snce cases closed by \
    False.elim because they are outside the fragment; the earlier semantic route through \
    plusStateLocal_stab_iff is not what the entry uses. The registration is KEPT as the link \
    from the question to the theorem entry that answers it. Restricted to state-local \
    instances: the extended system is not closed under uniform substitution."

end BimodalLib.Conjectures
