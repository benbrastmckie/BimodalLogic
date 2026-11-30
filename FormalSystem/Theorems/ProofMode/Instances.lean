/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.TM
import FormalSystem.Theorems.ProofMode.Instances.Plus
import FormalSystem.Theorems.ProofMode.Instances.Minus
import FormalSystem.Theorems.ProofMode.Instances.Star
import FormalSystem.Theorems.ProofMode.Instances.Open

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

/-! ### Three necessity operators, one proof each

The generic scope-introduction rule reached at every necessity operator in the project: TM's
`□`, TM⁺'s `□`, and TM⁺'s `⊡`. Three call sites, one declaration — this is the measurement the
shared necessity statement exists for.
-/

/-- Scope introduction at TM's `□`. -/
example (Γ : Context) (φ : Formula) (d : Γ ⊢[fc] φ) :
    (Γ.map Formula.box) ⊢[fc] φ.box :=
  Modal.scopeIntro tmBoxNecessity Γ φ d

/-- Scope introduction at TM⁺'s `□`, the same declaration. -/
example (Γ : PlusContext) (φ : PlusFormula) (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.box) φ.box :=
  Modal.scopeIntro plusBoxNecessity Γ φ d

/-- Scope introduction at TM⁺'s `⊡`, the same declaration again. -/
example (Γ : PlusContext) (φ : PlusFormula) (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.stab) (PlusFormula.stab φ) :=
  Modal.scopeIntro plusStabNecessity Γ φ d

/-- TM has no stability bundle; the `⊡` rules are unreachable at TM by construction, not by an
elaborator-level exception. -/
example : Modal.stability (D := DerivationTree) = none := rfl

/-- TM⁺ has one. -/
example : (Modal.stability (D := PlusDerivationTree)).isSome = true := rfl

/-! ### Four tense scopes, one proof each

The generic tense scope-introduction rule reached at every universal tense in the project: TM's
`G` and `H`, and TM⁺'s. Each example reads the direction off the instance the GOAL resolved
rather than off a per-language value, so no body below names a language.
-/

/-- `G` scope introduction at TM. -/
example (Γ : Context) (φ : Formula) (d : Γ ⊢[fc] φ) :
    (Γ.map Formula.allFuture) ⊢[fc] φ.allFuture :=
  Temporal.scopeIntro (Temporal.future (D := DerivationTree)) Γ φ d

/-- `H` scope introduction at TM, the same declaration. -/
example (Γ : Context) (φ : Formula) (d : Γ ⊢[fc] φ) :
    (Γ.map Formula.allPast) ⊢[fc] φ.allPast :=
  Temporal.scopeIntro (Temporal.past (D := DerivationTree)) Γ φ d

/-- `G` scope introduction at TM⁺, the same declaration again. -/
example (Γ : PlusContext) (φ : PlusFormula) (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.allFuture) φ.allFuture :=
  Temporal.scopeIntro (Temporal.future (D := PlusDerivationTree)) Γ φ d

/-- `H` scope introduction at TM⁺. -/
example (Γ : PlusContext) (φ : PlusFormula) (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.allPast) φ.allPast :=
  Temporal.scopeIntro (Temporal.past (D := PlusDerivationTree)) Γ φ d

/-- Both languages are built on the strict binary operators, so both supply the Until bundle.
A tense-primitive language would supply `none` here and the Until rules would be unreachable at
it, exactly as the `⊡` rules are unreachable at TM. -/
example : (Temporal.strictFuture (D := DerivationTree)).isSome = true := rfl

/-- The same for TM⁺'s Since bundle. -/
example : (Temporal.strictPast (D := PlusDerivationTree)).isSome = true := rfl

end InstanceChecks

end FormalSystem.Theorems.ProofMode
