/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Boolean
import FormalSystem.Theorems.ProofMode.PlusRules

/-!
# TM⁺ as an instance of the proof-mode interface

TM⁺'s instances of the interface classes. Every field is filled by a declaration that already
exists in the TM⁺ calculus, native wherever a native derivation exists and transferred by
`ofTMSubst` only where TM⁺ has no native derivation of its own to offer. The field-supply
policy is what fixes each language's axiom profile, so a field moved from transfer to native
is recorded rather than left to be discovered by a pinned row going green.

No rule is stated here. A further language adds its own module beside this one and changes
neither this file nor any family module.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.PlusLanguage FormalSystem.PlusLanguage.ProofMode

/-- TM⁺'s Boolean-family instance.

Native: assumption, modus ponens, weakening, frame lifting, deduction, context substitution,
and disjunction elimination, each a `PlusDerivationTree` operation built by structural
recursion. Transferred: the two negation schemata, which TM⁺ has no native derivation of —
`ofTMSubst` reads the proved TM schema at an opaque TM⁺ argument. -/
instance instBooleanPlus : Boolean PlusFormula PlusDerivationTree where
  languageName := "TM⁺"
  assumption Γ A h := .assumption Γ A h
  modusPonens hAB hA := ctxMp hAB hA
  weakening d h := weaken d h
  liftFrame h d := d.lift h
  deduction Γ A B d := deductionTheorem Γ A B d
  substContext d hs := PlusLanguage.ProofMode.substContext d hs
  pairing A B := PlusLanguage.ProofMode.pairing A B
  lceImp A B := PlusLanguage.ProofMode.lceImp A B
  rceImp A B := PlusLanguage.ProofMode.rceImp A B
  orElim Γ A B C hOr hAC hBC := PlusLanguage.ProofMode.orElim Γ A B C hOr hAC hBC
  doubleNegation A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.Propositional.doubleNegation (TemporalSchema.atom 0))
  notNotIntro A := .ofTMSubst (fun _ => A)
    (FormalSystem.Theorems.Combinators.notNotIntro (TemporalSchema.atom 0))

end FormalSystem.Theorems.ProofMode
