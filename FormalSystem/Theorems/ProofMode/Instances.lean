/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.TM
import FormalSystem.Theorems.ProofMode.Instances.Plus

/-!
# The languages as instances of the proof-mode interface

TM and TM⁺ are two instances, each sited in its own module. The examples below are the
measurement that the abstraction is real rather than nominal: one generic declaration,
applied at both calculi through one code path, with the target context passed explicitly.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage

section InstanceChecks

variable {fc : FrameClass}

/-- The generic left conjunction elimination applied at TM, with the target context explicit. -/
example (A B : Formula) (Γ : Context) (d : Γ ⊢[fc] A.and B) : Γ ⊢[fc] A :=
  Boolean.conjElimL (Γ := Γ) d

/-- The same declaration applied at TM⁺, with the target context explicit. -/
example (A B : PlusFormula) (Γ : PlusContext)
    (d : PlusDerivationTree fc Γ (A.and B)) : PlusDerivationTree fc Γ A :=
  Boolean.conjElimL (Γ := Γ) d

/-- The generic cut applied at TM, with the target context explicit. -/
example (A B : Formula) (Γ : Context) (hA : Γ ⊢[fc] A) (d : A :: Γ ⊢[fc] B) : Γ ⊢[fc] B :=
  Boolean.cutIn (Γ := Γ) hA d

/-- The generic cut applied at TM⁺, with the target context explicit. -/
example (A B : PlusFormula) (Γ : PlusContext) (hA : PlusDerivationTree fc Γ A)
    (d : PlusDerivationTree fc (A :: Γ) B) : PlusDerivationTree fc Γ B :=
  Boolean.cutIn (Γ := Γ) hA d

/-- Each instance supplies its own display name; nothing reads a compiled-in table. -/
example : Boolean.languageName DerivationTree = "TM" := rfl

/-- The TM⁺ instance names itself. -/
example : Boolean.languageName PlusDerivationTree = "TM⁺" := rfl

end InstanceChecks

end FormalSystem.Theorems.ProofMode
