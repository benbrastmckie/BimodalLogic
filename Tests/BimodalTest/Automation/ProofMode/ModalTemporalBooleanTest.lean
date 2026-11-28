/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-! # Rewriting across modal and temporal scopes -/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

-- The same opaque scoped statement supports fact rewriting and backward goal reconstruction.
example (mapping : Γ ⊢[fc] (A.imp B).allFuture.box)
    (provider : Γ ⊢[fc] (A.or C).allFuture.box) :
    Γ ⊢[fc] ((B.or C).allFuture.box).and ((B.or C).allFuture.box) := by
  lsplit
  · lrewrite mapping at provider as mapped
    lexact mapped
  · fail_if_success lrewrite mapping
    lrewrite ← mapping
    lexact provider

-- Current-point equivalence cannot enter a fresh world/time scope.
example (_localEq : Γ ⊢[fc] (A.imp B).and (B.imp A))
    (provider : Γ ⊢[fc] A.allFuture.box) : Γ ⊢[fc] A.allFuture.box := by
  fail_if_success lrewrite _localEq at provider as leaked
  lexact provider

-- Closed logical equivalences rewrite through conditional Next at Base without an existence gate.
example (provider : Γ ⊢ A.box.next.allFuture) : Γ ⊢ A.box.diamond.next.allFuture := by
  lrewrite (FormalSystem.Theorems.ModalS5.s5DiamondBox A)
  lexact provider

-- The exact same planner composes TM transfers and native stability at arbitrary Plus arguments.
example (Δ : FormalSystem.PlusLanguage.PlusContext)
    (P Q R : FormalSystem.PlusLanguage.PlusFormula)
    (mapping : FormalSystem.PlusLanguage.PlusDerivationTree fc Δ
      ((P.imp Q).allFuture.stab.box))
    (provider : FormalSystem.PlusLanguage.PlusDerivationTree fc Δ
      ((P.or R).allFuture.stab.box)) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc Δ ((Q.or R).allFuture.stab.box) := by
  lrewrite mapping at provider as mapped
  lexact mapped

-- Simp reduces closed modal equivalences, skips growing orientations, and restores on exhaustion.
example (provider : Γ ⊢ A.box.next.allFuture) (boxes : Γ ⊢ (A.and B).box) :
    Γ ⊢ (A.box.and B.box).and A.box.diamond.next.allFuture := by
  lsplit
  · fail_if_success lsimp only [← FormalSystem.Theorems.ModalS5.boxConjIff]
    lsimp only [FormalSystem.Theorems.ModalS5.boxConjIff]
    lexact boxes
  · fail_if_success lsimp only [FormalSystem.Theorems.ModalS5.s5DiamondBox] (maxSteps := 0)
    lsimp only [FormalSystem.Theorems.ModalS5.s5DiamondBox]
    fail_if_success lsimp only [← FormalSystem.Theorems.ModalS5.s5DiamondBox]
    lexact provider

-- Run the fragile scope adapters and exact conditional Next in one compact product fixture.
example (boxMap : Γ ⊢ (A.imp B).box) (futureMap : Γ ⊢ (A.imp B).allFuture)
    (nextMap : Γ ⊢ (A.imp B).next) (future : Γ ⊢ A.allFuture)
    (futureFuture : Γ ⊢ A.allFuture.allFuture) (adjacent : Γ ⊢ A.next) :
    (Γ ⊢ B.allFuture) × (Γ ⊢ B.allFuture.allFuture) × (Γ ⊢ B.next) := by
  constructor
  · lrewrite boxMap at future as mapped
    lexact mapped
  constructor
  · lrewrite futureMap at futureFuture as mapped
    lexact mapped
  · lrewrite nextMap at adjacent as mapped
    lexact mapped

/-! ## Carrying a necessity into a temporal scope

A `□` fact crosses into a `G` or `H` scope by TF and its time reflection, so `lmodal_intro`
composed with a temporal scope reaches both MF-shaped goals without leaving the mode.
-/

-- TF-shaped: a `□` fact enters a `G` scope intact.
example : [A.box] ⊢[fc] A.box.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hk
  lexact hk

-- The past mirror, by TF's time reflection.
example : [A.box] ⊢[fc] A.box.allPast := by
  lstart hA
  ltemporal_intro past using [] keeping [hA] as hk
  lexact hk

-- MF-shaped, `□ G A`, by composing a `□` scope with a `G` scope. The `using []` is
-- load-bearing: with `using` omitted, `scopedGuarantees` auto-selects every context assumption
-- whose head matches the scope operator, so `hA` would be selected twice and the tactic would
-- report "expected 2 body hypothesis names in the supplied guarantee order".
example : [A.box] ⊢[fc] A.allFuture.box := by
  lstart hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro future using [] keeping [hb] as hk
  lmodal_use hk

-- The MF past mirror, `□ H A`.
example : [A.box] ⊢[fc] A.allPast.box := by
  lstart hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro past using [] keeping [hb] as hk
  lmodal_use hk

-- The TM⁺ copies of the TF- and MF-shaped fixtures.
example (P : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc [P.box] P.box.allFuture := by
  lstart hP
  ltemporal_intro future using [] keeping [hP] as hk
  lexact hk

example (P : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc [P.box] P.allFuture.box := by
  lstart hP
  lmodal_intro necessity using [] keeping [hP] as hb
  ltemporal_intro future using [] keeping [hb] as hk
  lmodal_use hk

-- The `(□,□)` row composes with the new `(□,G)` row: the goal is `G(□□A)`, so the new row
-- carries the fact into the `G` scope and the modal row then carries it into the `□` scope.
example : [A.box] ⊢[fc] A.box.box.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hk
  lmodal_intro necessity using [] keeping [hk] as hb
  lexact hb

-- The eventuality-witness path the rows also unlock: `eventualityCases` passes the same
-- `allFuture` target to `carriedFacts`, so a `□` fact is keepable across `ltemporal_cases`.
example : [A.box, B.someFuture] ⊢[fc] (B.and A.box).someFuture := by
  lstart hA hB
  ltemporal_cases hB using [] keeping [hA] as hB hA
  lsplit
  · lexact hB
  · lexact hA

-- A bare current fact still cannot cross: the `G` target accepts only `G`- and `□`-headed
-- sources, and a bare `A` is neither.
/--
error: `keeping` carries only G, □-scoped facts into the G scope; A needs its own preservation rule
-/
#guard_msgs in
example : [A] ⊢ A.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hA

end BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest
