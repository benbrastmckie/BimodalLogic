/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.ProofSystem.Derivation
import FormalSystem.Syntax.Formula
import FormalSystem.Theorems.Combinators
import FormalSystem.Theorems.GeneralizedNecessitation
import FormalSystem.Theorems.Propositional.Connectives
import FormalSystem.Theorems.ConnectDerived

/-!
# Temporal Derived Theorems from BX Axioms

This module contains temporal theorems derived from the Burgess-Xu (BX) axiom system
under open guard semantics `(t,s)`.

## Theorem Inventory (30 total: 8 original + 2 propositional + 20 new)

### Original Temporal Theorems (8)
- `gDistribution`, `hDistribution`: K-distribution (from BX3)
- `gTransitivity`, `hTransitivity`: 4-axiom (from BX3+BX6)
- `connectFutureThm`, `connectPastThm`: TC and its TR mirror, via `ConnectDerived` (computable)
- `gImpliesGId`: Propositional (computable)
- `untilImpliesSomeFuture`, `sinceImpliesSomePast`: UE and its TR mirror, via `DerivedAxioms`
  (computable)
- `untilImpF`, `sinceImpP`: UE and its TR mirror (computable, duplicates of above)

### Category B: Temporal Monotonicity (4 + 2 aliases)
- `fMono`: `G(φ→ψ) → (Fφ → Fψ)` -- BX3 with χ:=⊤
- `pMono`: `H(φ→ψ) → (Pφ → Pψ)` -- BX3' with χ:=⊤
- `gMono`: Alias for `gDistribution`
- `hMono`: Alias for `hDistribution`

### Category E: Until/Since Structural (4 computable)
- `untilMonoGuard`: `G(φ→χ) → (ψ U φ → ψ U χ)` -- BX2G
- `sinceMonoGuard`: `H(φ→χ) → (ψ S φ → ψ S χ)` -- BX2H
- `untilMonoEvent`: `G(φ→ψ) → (φ U χ → ψ U χ)` -- BX3
- `sinceMonoEvent`: `H(φ→ψ) → (φ S χ → ψ S χ)` -- BX3'

### Category C: Temporal Duality and Contraposition (4)
- `fNegG`: `F(¬φ) → ¬(Gφ)` -- DNI (computable)
- `pNegH`: `P(¬φ) → ¬(Hφ)` -- DNI (computable)
- `gContrapose`: `G(φ→ψ) → G(¬ψ→¬φ)` -- gDistribution
- `hContrapose`: `H(φ→ψ) → H(¬ψ→¬φ)` -- hDistribution

### Category A: G/H Distribution Variants (4)
- `gAndIntro`: `Gφ → Gψ → G(φ∧ψ)` -- pairing + gDistribution
- `hAndIntro`: `Hφ → Hψ → H(φ∧ψ)` -- pairing + hDistribution
- `gImpTrans`: `G(φ→ψ) → G(ψ→χ) → G(φ→χ)` -- bCombinator + gDistribution
- `hImpTrans`: `H(φ→ψ) → H(ψ→χ) → H(φ→χ)` -- bCombinator + hDistribution

### Category D: Future-Past Interaction Chains (4)
- `connectFutureG`: `Gφ → G(G(Pφ))` -- connect_future + gDistribution
- `connectPastH`: `Hφ → H(H(Fφ))` -- connect_past + hDistribution
- `connectFutureChain`: `φ → G(H(F(Pφ)))` -- deep chain
- `connectPastChain`: `φ → H(G(P(Fφ)))` -- deep chain

### Propositional Helpers (2)
- `contrapositive`: `(A→B) → (¬B→¬A)`
- `formulaOrComm`: `(A∨B) → (B∨A)`

### Always and Sometimes Closed Schemata (11)

These are the closed `⊢[fc] …` schemata the contextual `△`/`▽` rules in
`FormalSystem/Theorems/ProofMode/` reach down to. Each is stated about `△`/`▽` directly: `△`
expands to `Hφ ∧ (φ ∧ Gφ)` and `▽` to `¬△(¬φ)`, but no rule here is a conjunction or negation
rule in disguise. `F` and `P` are Until/Since-based (`Fφ = ⊤ U φ`), so none of them unfolds a
tense operator definitionally.

- `alwaysKDist`: `△(A→B) → (△A → △B)` -- gDistribution + hDistribution + the conjunction kit
- `dniUnderFuture`, `dniUnderPast`: `Fφ → F(¬¬φ)` and its past mirror -- notNotIntro
- `dneUnderFuture`, `dneUnderPast`: `F(¬¬φ) → Fφ` and its past mirror -- doubleNegation
- `negFutureToAllFutureNeg`: `¬Fφ → G(¬φ)` -- contraposition of `dneUnderFuture`'s route
- `negPastToAllPastNeg`: `¬Pφ → H(¬φ)` -- past mirror
- `pastToSometimes`, `futureToSometimes`: `Pφ → ▽φ` and `Fφ → ▽φ`
- `sometimesToOr`, `orToSometimes`: both halves of `▽φ ↔ (Pφ ∨ (φ ∨ Fφ))`, as pure rules and
  deliberately not as views

### Computability

Every declaration in this module is computable, so every one of them is a candidate for
`ProofExtractorMain`. The derivations that route through `pastNecessitation` and the deduction
theorem — `gDistribution`, `hDistribution`, `gTransitivity`, `hTransitivity`, `gMono`, `hMono`,
`gAndIntro`, `hAndIntro`, `gImpTrans`, `hImpTrans`, `gContrapose`, `hContrapose`,
`connectFutureG`, `connectPastH`, `connectFutureChain`, `connectPastChain` — build
substantially larger trees than the eight combinator-level results (`fMono`, `pMono`,
`untilMonoGuard`, `sinceMonoGuard`, `untilMonoEvent`, `sinceMonoEvent`, `fNegG`, `pNegH`), which
is the only distinction between the two groups.

## Status After Open Guard Refactoring

BX8/BX8' (until_step/since_step) and BX9/BX9' (until_elim/since_elim) were removed
because they are not sound under open guard semantics.

### Removed

27 definitions not valid under open guard semantics have been archived to
`Boneyard/OpenGuardInvalid/OpenGuardTemporalDerived.lean`. See that file
for the complete list, type signatures, and original proof attempts. Closed-guard
originals remain in `Boneyard/ClosedGuardLegacy/ClosedGuardTemporalDerived.lean`.

## References

* [J. P. Burgess, *Axioms for Tense Logic. I. "Since" and "Until"*][burgess1982] — the
  Until-Since temporal-logic axiomatization
* [J. P. Burgess, *Basic Tense Logic*][burgess1984] — the same axiomatization as the Handbook
  presents it
* `Boneyard/OpenGuardInvalid/` and `Boneyard/ClosedGuardLegacy/` — the archives the 27 removed
  definitions were moved to; see "Removed", above
-/

namespace FormalSystem.Theorems.TemporalDerived

open FormalSystem.Syntax
open FormalSystem.ProofSystem
open FormalSystem.Theorems.Combinators
open FormalSystem.Theorems.Propositional

-- Abbreviations for readability

/-!
## Derived G-Distribution and G-Transitivity

With G defined as `G(φ) = ¬F(¬φ)` where `F(φ) = ⊤ U φ`, the K-distribution axiom
`G(φ→ψ) → (Gφ → Gψ)` and the 4 axiom `Gφ → GGφ` become derivable from the remaining
BX axioms (BX3, BX6) plus propositional reasoning. These derived theorems enable removal
of the `temp_k_dist` and `temp_4` axiom constructors.

### temp_k_dist derivation (K-distribution for G)

The key insight: BX3 (`right_mono_until`) provides covariant monotonicity of F under G:
`G(α→β) → (F(α) → F(β))`. To derive G-distribution, we:

1. Convert `G(φ→ψ)` to `G(¬ψ→¬φ)` via BX3 applied to the propositional
   contrapositive `¬(¬ψ→¬φ) → ¬(φ→ψ)`, lifted through F and negated.
2. Apply BX3 with `α := ¬ψ, β := ¬φ` to get `G(¬ψ→¬φ) → (F(¬ψ) → F(¬φ))`.
3. Take the propositional contrapositive: `¬F(¬φ) → ¬F(¬ψ)`, i.e., `Gφ → Gψ`.
4. Compose steps 1-3.

### temp_4 derivation (4-axiom for G)

The contrapositive of `Gφ → GGφ` is `F(¬¬F(¬φ)) → F(¬φ)`, which decomposes as:

1. `F(¬¬F(¬φ)) → F(F(¬φ))` via BX3 + double negation elimination.
2. `F(F(¬φ)) → F(⊤ ∧ F(¬φ))` via BX3 + the tautology `X → ⊤ ∧ X`.
3. `F(⊤ ∧ F(¬φ)) → F(¬φ)` via BX6 (absorption of Until).

Composing and taking the contrapositive gives `Gφ → GGφ`.
-/

section DerivedAxioms

/-! ### Propositional helpers for derived axioms -/

/-- `⊢ ¬(¬ψ→¬φ) → ¬(φ→ψ)`: Negation of the contrapositive implies negation of the original.
This is the contrapositive of the contrapositive theorem, composed with itself. -/
private def negContrapositiveImpNeg {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (ψ.neg.imp φ.neg).neg.imp (φ.imp ψ).neg :=
  mp (contraposeImp φ ψ) (contraposeImp (φ.imp ψ) (ψ.neg.imp φ.neg))

/-- `⊢ X → ⊤ ∧ X`: Any formula implies its conjunction with ⊤.
From pairing and the theorem `⊢ ⊤`. -/
private def topAndIntro {fc : FrameClass} (X : Formula) : ⊢[fc] X.imp (Formula.top.and X) :=
  mp (identity Formula.bot) (pairing Formula.top X)

/-! ### temp_k_dist: G-distribution derived from BX3

**Strategy**: BX3 gives `G(α→β) → (F(α) → F(β))`. To get `G(φ→ψ) → (Gφ → Gψ)`:
1. Convert `G(φ→ψ)` to `G(¬ψ→¬φ)` using BX3 on the propositional contrapositive.
2. Apply BX3 to get `G(¬ψ→¬φ) → (F(¬ψ) → F(¬φ))`.
3. Take propositional contrapositive to get `Gφ → Gψ`.
-/

/-- `⊢ F(¬(¬ψ→¬φ)) → F(¬(φ→ψ))`: F-monotonicity applied to the negated contrapositive.

From the tautology `¬(¬ψ→¬φ) → ¬(φ→ψ)`, lift through G via temporal necessitation,
then apply BX3 (right_mono_until) to obtain F-monotonicity. -/
private def fNegContraImpFNeg {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (Formula.someFuture (ψ.neg.imp φ.neg).neg).imp
      (Formula.someFuture (φ.imp ψ).neg) :=
  mp (DerivationTree.temporal_necessitation _ (negContrapositiveImpNeg φ ψ))
     (DerivationTree.axiom [] _
       (Axiom.right_mono_until (ψ.neg.imp φ.neg).neg (φ.imp ψ).neg Formula.top) trivial)

/-- `⊢ G(φ→ψ) → G(¬ψ→¬φ)`: G distributes over propositional equivalences.

From `F(¬(¬ψ→¬φ)) → F(¬(φ→ψ))` (fNegContraImpFNeg), take the contrapositive:
`¬F(¬(φ→ψ)) → ¬F(¬(¬ψ→¬φ))`, which is `G(φ→ψ) → G(¬ψ→¬φ)` by definition of G. -/
private def gImpToGContra {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp (ψ.neg.imp φ.neg).allFuture :=
  contraposition (fNegContraImpFNeg φ ψ)

/-- `⊢ G(¬ψ→¬φ) → (Gφ → Gψ)`: From the contrapositive under G, derive K-distribution.

BX3 with `α := ¬ψ, β := ¬φ, γ := ⊤` gives `G(¬ψ→¬φ) → (F(¬ψ) → F(¬φ))`.
The propositional contrapositive of `F(¬ψ) → F(¬φ)` is `¬F(¬φ) → ¬F(¬ψ)` = `Gφ → Gψ`. -/
private def gContraToGK {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (ψ.neg.imp φ.neg).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  impTrans
    (DerivationTree.axiom [] _ (Axiom.right_mono_until ψ.neg φ.neg Formula.top)
        (FrameClass.base_le fc))
    (contraposeImp (Formula.someFuture ψ.neg) (Formula.someFuture φ.neg))

/-- **Derived temp_k_dist**: `⊢ G(φ→ψ) → (Gφ → Gψ)`.

K-distribution for G, derived from BX3 (right_mono_until) and propositional
contraposition. Replaces the primitive `Axiom.temp_k_dist` constructor.

**Derivation**: Compose `G(φ→ψ) → G(¬ψ→¬φ)` with `G(¬ψ→¬φ) → (Gφ → Gψ)`.

Paper: `sub:Logic`
-/
@[tmLemma]
def temporalKDistDerived {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  impTrans (gImpToGContra φ ψ) (gContraToGK φ ψ)

/-! ### temp_4: G-transitivity derived from BX6

**Strategy**: The contrapositive of `Gφ → GGφ` is `F(¬¬F(¬φ)) → F(¬φ)`.
Decompose into three steps using BX3 and BX6:
1. `F(¬¬F(¬φ)) → F(F(¬φ))` via double negation elimination under F.
2. `F(F(¬φ)) → F(⊤ ∧ F(¬φ))` via `X → ⊤ ∧ X` under F.
3. `F(⊤ ∧ F(¬φ)) → F(¬φ)` via BX6 (absorption of Until).
-/

/-- `⊢ F(¬¬F(¬φ)) → F(F(¬φ))`: Double negation elimination lifted through F.

From the propositional tautology `¬¬X → X` at `X = F(¬φ)`, apply temporal
necessitation and BX3 to obtain F-monotonicity. -/
private def dneLiftF {fc : FrameClass} (φ : Formula) :
    ⊢[fc] (Formula.someFuture (Formula.someFuture φ.neg).neg.neg).imp
      (Formula.someFuture (Formula.someFuture φ.neg)) :=
  mp (DerivationTree.temporal_necessitation _ (doubleNegation (Formula.someFuture φ.neg)))
     (DerivationTree.axiom [] _
       (Axiom.right_mono_until
         (Formula.someFuture φ.neg).neg.neg (Formula.someFuture φ.neg) Formula.top) trivial)

/-- `⊢ F(F(¬φ)) → F(⊤ ∧ F(¬φ))`: Enrich F(¬φ) with ⊤ via the tautology `X → ⊤ ∧ X`.

From the propositional tautology `X → ⊤ ∧ X` at `X = F(¬φ)`, apply temporal
necessitation and BX3 to lift through F. -/
private def fFToFTopAnd {fc : FrameClass} (φ : Formula) :
    ⊢[fc] (Formula.someFuture (Formula.someFuture φ.neg)).imp
      (Formula.someFuture (Formula.top.and (Formula.someFuture φ.neg))) :=
  mp (DerivationTree.temporal_necessitation _ (topAndIntro (Formula.someFuture φ.neg)))
     (DerivationTree.axiom [] _
       (Axiom.right_mono_until
         (Formula.someFuture φ.neg)
         (Formula.top.and (Formula.someFuture φ.neg)) Formula.top) trivial)

/-- `⊢ F(⊤ ∧ F(¬φ)) → F(¬φ)`: Absorption of Until (BX6) collapses nested eventuality.

BX6 at `φ := ⊤, ψ := ¬φ_orig` gives `U(⊤ ∧ U(¬φ, ⊤), ⊤) → U(¬φ, ⊤)`,
which is `F(⊤ ∧ F(¬φ)) → F(¬φ)`. -/
private def fTopAndAbsorb {fc : FrameClass} (φ : Formula) :
    ⊢[fc] (Formula.someFuture (Formula.top.and (Formula.someFuture φ.neg))).imp
      (Formula.someFuture φ.neg) :=
  DerivationTree.axiom [] _ (Axiom.absorb_until Formula.top φ.neg) (FrameClass.base_le fc)

/-- **Derived temp_4**: `⊢ Gφ → GGφ`.

Positive introspection for G, derived from BX3 (right_mono_until), BX6
(absorb_until), double negation elimination, and propositional contraposition.
Replaces the primitive `Axiom.temp_4` constructor.

**Derivation**: The contrapositive `F(¬¬F(¬φ)) → F(¬φ)` is proved by composing
three F-monotonicity steps, then negated to obtain `Gφ → GGφ`.

Paper: `sub:Logic`
-/
@[tmLemma]
def temporal4Derived {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.allFuture.imp φ.allFuture.allFuture :=
  contraposition (impTrans (impTrans (dneLiftF φ) (fFToFTopAnd φ)) (fTopAndAbsorb φ))

end DerivedAxioms

/-!
## BX-Derivable Temporal Theorems

These theorems are directly derivable from the remaining BX axiom system.
All definitions below are sorry-free.
-/

/--
`⊢ G(φ → ψ) → (G(φ) → G(ψ))`: G-distribution. Derived from BX3 (right_mono_until).
-/
def gDistribution {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  temporalKDistDerived φ ψ

/--
`⊢ H(φ → ψ) → (H(φ) → H(ψ))`: H-distribution. Derived via time reflection from G-distribution.
-/
@[tmLemma]
def hDistribution {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allPast.imp (φ.allPast.imp ψ.allPast) :=
  FormalSystem.Theorems.pastKDist φ ψ

/--
`⊢ G(φ) → G(G(φ))`: G-transitivity. Derived from BX3 + BX6.
-/
def gTransitivity {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.allFuture.imp φ.allFuture.allFuture :=
  temporal4Derived φ

/--
`⊢ H(φ) → H(H(φ))`: H-transitivity. Derived via time reflection from G-transitivity.
-/
@[tmLemma]
def hTransitivity {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.allPast.imp φ.allPast.allPast := by
  -- Derive by applying time reflection to G-transitivity of reflectTime φ
  let ψ := φ.reflectTime
  have h1 : ⊢[fc] ψ.allFuture.imp ψ.allFuture.allFuture :=
    temporal4Derived ψ
  have h2 : ⊢[fc] (ψ.allFuture.imp ψ.allFuture.allFuture).reflectTime :=
    DerivationTree.time_reflection _ h1
  simp only [Formula.reflect_time_all_future, Formula.reflectTime] at h2
  have h_inv : ψ.reflectTime = φ := Formula.reflect_time_involution φ
  rw [h_inv] at h2
  exact h2

/--
`⊢ φ → G(P(φ))`: Temporal connectedness (future), TC. Derived (computably) in
`ConnectDerived.connectFuture` from US, UC and TN.
The present is always in the past of the future.
-/
def connectFutureThm {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.imp (φ.somePast.allFuture) :=
  ConnectDerived.connectFuture φ

/--
`⊢ φ → H(F(φ))`: Temporal connectedness (past), TR of TC.
The present is always in the future of the past.
-/
def connectPastThm {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.imp (φ.someFuture.allPast) :=
  (FormalSystem.Theorems.ConnectDerived.connectPast φ)

/--
`⊢ G(a) → G(a → a)`: G(a→a) is a theorem, so G(a) → G(a→a) by prop_s.
-/
def gImpliesGId {fc : FrameClass} (a : Formula) :
    ⊢[fc] a.allFuture.imp (a.imp a).allFuture :=
  mp (DerivationTree.temporal_necessitation _ (identity a))
     (DerivationTree.axiom [] _ (Axiom.prop_s (a.imp a).allFuture a.allFuture)
         (FrameClass.base_le fc))

/-- `⊢ G φ → G(ψ → φ)`: a persistent fact is a persistent consequence of anything.

The generalization of `gImpliesGId`, which is `gWeaken a a`: the same `prop_s`-under-`G`
route, with the antecedent of the weakened implication free rather than `φ` itself. -/
def gWeaken {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] φ.allFuture.imp (ψ.imp φ).allFuture :=
  mp (DerivationTree.temporal_necessitation _
      (DerivationTree.axiom [] _ (Axiom.prop_s φ ψ) (FrameClass.base_le fc)))
    (gDistribution φ (ψ.imp φ))

/-!
## BX10-Derived Theorems

Under open guard semantics, BX10/BX10' (eventuality extraction) provide
the basic Until/Since eventuality lemmas.
-/

/--
`⊢ (φ U ψ) → F(ψ)`: Any Until formula implies eventuality of its second argument.
UE, derived as `DerivedAxioms.untilF` from UG and TN.
-/
def untilImpliesSomeFuture {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (Formula.untl φ ψ).imp (Formula.someFuture ψ) :=
  DerivedAxioms.untilF φ ψ

/--
`⊢ (φ S ψ) → P(ψ)`: Any Since formula implies past eventuality.
Direct from BX10' axiom.
-/
def sinceImpliesSomePast {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (Formula.snce φ ψ).imp (Formula.somePast ψ) :=
  (DerivedAxioms.sinceP φ ψ)

/--
`⊢ (φ U ψ) → F(ψ)`: Until implies eventuality of its endpoint.
The witness s ≥ t with ψ(s) certifies F(ψ) at t.
UE, derived as `DerivedAxioms.untilF`.
-/
def untilImpF {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (Formula.untl φ ψ).imp (Formula.someFuture ψ) :=
  DerivedAxioms.untilF φ ψ

/--
`⊢ (φ S ψ) → P(ψ)`: Since implies past eventuality of its endpoint.
Mirror of untilImpF.
-/
def sinceImpP {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (Formula.snce φ ψ).imp (Formula.somePast ψ) :=
  (DerivedAxioms.sinceP φ ψ)

/-!
## Propositional Helpers for Until/Since Derivations
-/

/-- Contrapositive: `⊢ (A → B) → (¬B → ¬A)`.
Derived from bCombinator and theoremFlip. -/
@[tmLemma]
def contrapositive {fc : FrameClass} (A B : Formula) : ⊢[fc] (A.imp B).imp
    (B.neg.imp A.neg) :=
  mp bCombinator
    (theoremFlip (A := (B.imp Formula.bot)) (B := (A.imp B)) (C := (A.imp Formula.bot)))

private def ctxMpLocal {fc : FrameClass} {Γ : Context} {A B : Formula}
    (h1 : Γ ⊢[fc] A.imp B) (h2 : Γ ⊢[fc] A) : Γ ⊢[fc] B :=
  DerivationTree.modus_ponens Γ A B h1 h2

private def ctxThm {fc : FrameClass} {Γ : Context} {A : Formula}
    (h : ⊢[fc] A) : Γ ⊢[fc] A :=
  DerivationTree.weakening [] Γ A h (List.nil_subset Γ)

/-- Disjunction commutativity: `⊢ (A ∨ B) → (B ∨ A)`.
Since `A ∨ B = ¬A → B`, this is `(¬A → B) → (¬B → A)`, proved by
contraposition of the hypothesis composed with DNE. -/
@[tmLemma]
def formulaOrComm {fc : FrameClass} (A B : Formula) : ⊢[fc] (A.or B).imp
    (B.or A) := by
  unfold Formula.or
  apply FormalSystem.Metalogic.Core.deductionTheorem [] (A.neg.imp B) (B.neg.imp A)
  apply FormalSystem.Metalogic.Core.deductionTheorem [A.neg.imp B] B.neg A
  have h1 : [B.neg, A.neg.imp B] ⊢[fc] A.neg.imp B := DerivationTree.assumption _ _ (by simp)
  have h2 : [B.neg, A.neg.imp B] ⊢[fc] B.neg := DerivationTree.assumption _ _ (by simp)
  have h3 : [B.neg,
      A.neg.imp B] ⊢[fc] A.neg.neg := ctxMpLocal (ctxMpLocal (ctxThm bCombinator) h2) h1
  exact ctxMpLocal (ctxThm (FormalSystem.Theorems.Propositional.doubleNegation A)) h3

/-!
## Category B: Temporal Monotonicity (4 computable theorems)

Monotonicity lemmas for F, P operators as single-step derived rules.
Each wraps a single BX axiom instantiation with a named, reusable pattern.
-/

section TemporalMonotonicity

/--
`⊢ G(φ → ψ) → (F(φ) → F(ψ))`: F is monotone under G-guarded implication.

Direct from BX3 (right_mono_until) with χ := ⊤:
`G(φ → ψ) → (untl(⊤, φ) → untl(⊤, ψ))` = `G(φ → ψ) → (F(φ) → F(ψ))`.
-/
def fMono {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp (φ.someFuture.imp ψ.someFuture) :=
  DerivationTree.axiom [] _ (Axiom.right_mono_until φ ψ Formula.top) (FrameClass.base_le fc)

/--
`⊢ φ → ψ` yields `⊢ F(φ) → F(ψ)`: F is monotone under a theorem.

Temporal necessitation of `h`, then `fMono`. This is a `def`, not a `theorem`:
`⊢[fc] φ` is `DerivationTree`, which lives in `Type`. It is `{fc}`-generic via
`fMono`'s own `FrameClass.base_le fc`, so no `DerivationTree.lift` is needed at
call sites that were previously built at `.Base` and lifted.
-/
def someFutureMono {fc : FrameClass} {φ ψ : Formula} (h : ⊢[fc] φ.imp ψ) :
    ⊢[fc] φ.someFuture.imp ψ.someFuture :=
  DerivationTree.modus_ponens [] _ _ (fMono φ ψ) (DerivationTree.temporal_necessitation _ h)

/--
`⊢ H(φ → ψ) → (P(φ) → P(ψ))`: P is monotone under H-guarded implication.

Direct from BX3' (right_mono_since) with χ := ⊤:
`H(φ → ψ) → (snce(⊤, φ) → snce(⊤, ψ))` = `H(φ → ψ) → (P(φ) → P(ψ))`.
-/
def pMono {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allPast.imp (φ.somePast.imp ψ.somePast) :=
  (DerivedAxioms.rightMonoSince φ ψ Formula.top)

/--
`⊢ φ → ψ` yields `⊢ P(φ) → P(ψ)`: P is monotone under a theorem.

Past-necessitation of `h`, then `pMono`. Past dual of `someFutureMono`, routed through
`FormalSystem.Theorems.pastNecessitation`, so its tree is the larger of the two.
-/
def somePastMono {fc : FrameClass} {φ ψ : Formula} (h : ⊢[fc] φ.imp ψ) :
    ⊢[fc] φ.somePast.imp ψ.somePast :=
  DerivationTree.modus_ponens [] _ _ (pMono φ ψ) (FormalSystem.Theorems.pastNecessitation _ h)

/--
`⊢ G(φ → ψ) → (G(φ) → G(ψ))`: G is monotone (alias for gDistribution).

This is `gDistribution` under a discoverable name. Noncomputable because
it depends on the derived `temporalKDistDerived`.
-/
abbrev gMono {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp (φ.allFuture.imp ψ.allFuture) :=
  gDistribution φ ψ

/--
`⊢ H(φ → ψ) → (H(φ) → H(ψ))`: H is monotone (alias for hDistribution).

This is `hDistribution` under a discoverable name. Noncomputable because
it depends on the derived `pastKDist`.
-/
abbrev hMono {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allPast.imp (φ.allPast.imp ψ.allPast) :=
  hDistribution φ ψ

end TemporalMonotonicity

/-!
## Category E: Until/Since Structural Lemmas (4 computable theorems)

Monotonicity wrappers for Until/Since guard and event positions.
Each is a single BX axiom instantiation providing a named, reusable pattern.
-/

section UntilSinceStructural

/--
`⊢ G(φ → χ) → ((ψ U φ) → (ψ U χ))`: Guard monotonicity of Until under G.

Direct from BX2G (left_mono_until_G).
-/
def untilMonoGuard {fc : FrameClass} (φ χ ψ : Formula) :
    ⊢[fc] (φ.imp χ).allFuture.imp ((Formula.untl φ ψ).imp (Formula.untl χ ψ)) :=
  DerivationTree.axiom [] _ (Axiom.left_mono_until_G φ χ ψ) (FrameClass.base_le fc)

/--
`⊢ H(φ → χ) → ((ψ S φ) → (ψ S χ))`: Guard monotonicity of Since under H.

Direct from BX2H (left_mono_since_H).
-/
def sinceMonoGuard {fc : FrameClass} (φ χ ψ : Formula) :
    ⊢[fc] (φ.imp χ).allPast.imp ((Formula.snce φ ψ).imp (Formula.snce χ ψ)) :=
  (DerivedAxioms.leftMonoSinceH φ χ ψ)

/--
`⊢ G(φ → ψ) → ((φ U χ) → (ψ U χ))`: Event monotonicity of Until under G.

Direct from BX3 (right_mono_until).
-/
def untilMonoEvent {fc : FrameClass} (φ ψ χ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp ((Formula.untl χ φ).imp (Formula.untl χ ψ)) :=
  DerivationTree.axiom [] _ (Axiom.right_mono_until φ ψ χ) (FrameClass.base_le fc)

/--
`⊢ H(φ → ψ) → ((φ S χ) → (ψ S χ))`: Event monotonicity of Since under H.

Direct from BX3' (right_mono_since).
-/
def sinceMonoEvent {fc : FrameClass} (φ ψ χ : Formula) :
    ⊢[fc] (φ.imp ψ).allPast.imp ((Formula.snce χ φ).imp (Formula.snce χ ψ)) :=
  (DerivedAxioms.rightMonoSince φ ψ χ)

end UntilSinceStructural

/-!
## Category C3-C4: Temporal Duality Lemmas (2 computable theorems)

These express the relationship between F/G and P/H duality via double negation.
-/

section TemporalDuality

/--
`⊢ F(¬φ) → ¬(G(φ))`: If ¬φ is eventually true, then φ is not always true.

Since `G(φ) = ¬F(¬φ)`, we have `¬(G(φ)) = ¬¬F(¬φ)`.
Thus `F(¬φ) → ¬(G(φ))` is `F(¬φ) → ¬¬(F(¬φ))`, which is DNI at `F(¬φ)`.
-/
def fNegG {fc : FrameClass} (φ : Formula) :
    ⊢[fc] (φ.neg.someFuture).imp φ.allFuture.neg :=
  notNotIntro (φ.neg.someFuture)

/--
`⊢ P(¬φ) → ¬(H(φ))`: If ¬φ was once true, then φ was not always true.

Since `H(φ) = ¬P(¬φ)`, we have `¬(H(φ)) = ¬¬P(¬φ)`.
Thus `P(¬φ) → ¬(H(φ))` is `P(¬φ) → ¬¬(P(¬φ))`, which is DNI at `P(¬φ)`.
-/
def pNegH {fc : FrameClass} (φ : Formula) :
    ⊢[fc] (φ.neg.somePast).imp φ.allPast.neg :=
  notNotIntro (φ.neg.somePast)

/--
`⊢ ¬Fφ → G(¬φ)`: if φ is never eventually true, then ¬φ always holds in the future.

`F` and `P` are Until/Since-based here (`someFuture φ = ⊤ U φ`), so `Fφ` is *not*
syntactically `¬G¬φ` and this is not a definitional unfolding. `G(¬φ)` is `¬F(¬¬φ)`, so the
statement is the contrapositive of `F(¬¬φ) → Fφ`, which is the `F`-monotone image of double
negation elimination. The named `dneUnderFuture` below has exactly this body; it is stated in
the `TemporalContraposition` section, which this section precedes, so the route is written out
here rather than cited.
-/
def negFutureToAllFutureNeg {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.someFuture.neg.imp φ.neg.allFuture :=
  FormalSystem.Theorems.Propositional.contraposition
    (someFutureMono (FormalSystem.Theorems.Propositional.doubleNegation φ))

/--
`⊢ ¬Pφ → H(¬φ)`: if φ was never once true, then ¬φ always held in the past.

Past mirror of `negFutureToAllFutureNeg`, routed through `somePastMono` for the same reason:
`Pφ = ⊤ S φ` is Since-based, so `H(¬φ) = ¬P(¬¬φ)` and the statement is the contrapositive of
`P(¬¬φ) → Pφ`.
-/
def negPastToAllPastNeg {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.somePast.neg.imp φ.neg.allPast :=
  FormalSystem.Theorems.Propositional.contraposition
    (somePastMono (FormalSystem.Theorems.Propositional.doubleNegation φ))

end TemporalDuality

/-!
## Category A: G/H Distribution Variants (4 theorems)

These distribute G/H over connectives. Each replaces multiple primitive steps.
All depend on `gDistribution` / `hDistribution`.
-/

section DistributionVariants

/--
`⊢ G(φ) → G(ψ) → G(φ ∧ ψ)`: G distributes into conjunction introduction.

From `pairing φ ψ : ⊢ φ → ψ → φ ∧ ψ`, temporal necessitate to get
`G(φ → ψ → φ ∧ ψ)`, then apply gDistribution twice:
- First: `G φ → G(ψ → φ ∧ ψ)`
- Second: `G(ψ → φ ∧ ψ) → (G ψ → G(φ ∧ ψ))`
-/
def gAndIntro {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] φ.allFuture.imp (ψ.allFuture.imp (φ.and ψ).allFuture) :=
  let g_pair := DerivationTree.temporal_necessitation _ (pairing φ ψ)
  let step1 := mp g_pair (gDistribution φ (ψ.imp (φ.and ψ)))
  impTrans step1 (gDistribution ψ (φ.and ψ))

/--
`⊢ H(φ) → H(ψ) → H(φ ∧ ψ)`: H distributes into conjunction introduction.

Mirror of `gAndIntro` using `hDistribution` and `pastNecessitation`.
-/
def hAndIntro {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] φ.allPast.imp (ψ.allPast.imp (φ.and ψ).allPast) :=
  let h_pair := FormalSystem.Theorems.pastNecessitation _ (pairing φ ψ)
  let step1 := mp h_pair (hDistribution φ (ψ.imp (φ.and ψ)))
  impTrans step1 (hDistribution ψ (φ.and ψ))

/--
`⊢ G(φ → ψ) → G(ψ → χ) → G(φ → χ)`: G distributes over implication transitivity.

From `bCombinator : ⊢ (ψ → χ) → (φ → ψ) → (φ → χ)`, temporal necessitate to get
`G((ψ → χ) → (φ → ψ) → (φ → χ))`, then apply gDistribution twice:
- First: `G(ψ → χ) → G((φ → ψ) → (φ → χ))`
- Second: `G((φ → ψ) → (φ → χ)) → (G(φ → ψ) → G(φ → χ))`
Then flip the argument order with `theoremFlip`-style composition.
-/
def gImpTrans {fc : FrameClass} (φ ψ χ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp ((ψ.imp χ).allFuture.imp (φ.imp χ).allFuture) :=
  let g_b :=
    DerivationTree.temporal_necessitation _ (@bCombinator fc (A := φ) (B := ψ) (C := χ))
  let step1 := mp g_b (gDistribution (ψ.imp χ) ((φ.imp ψ).imp (φ.imp χ)))
  let step2 := impTrans step1 (gDistribution (φ.imp ψ) (φ.imp χ))
  -- step2 : G(ψ → χ) → G(φ → ψ) → G(φ → χ)
  -- Need: G(φ → ψ) → G(ψ → χ) → G(φ → χ)
  mp step2 (@theoremFlip fc
    (A := (ψ.imp χ).allFuture)
    (B := (φ.imp ψ).allFuture)
    (C := (φ.imp χ).allFuture))

/--
`⊢ H(φ → ψ) → H(ψ → χ) → H(φ → χ)`: H distributes over implication transitivity.

Mirror of `gImpTrans` using `hDistribution` and `pastNecessitation`.
-/
def hImpTrans {fc : FrameClass} (φ ψ χ : Formula) :
    ⊢[fc] (φ.imp ψ).allPast.imp ((ψ.imp χ).allPast.imp (φ.imp χ).allPast) :=
  let h_b := FormalSystem.Theorems.pastNecessitation _
      (@bCombinator fc (A := φ) (B := ψ) (C := χ))
  let step1 := mp h_b (hDistribution (ψ.imp χ) ((φ.imp ψ).imp (φ.imp χ)))
  let step2 := impTrans step1 (hDistribution (φ.imp ψ) (φ.imp χ))
  mp step2 (@theoremFlip fc
    (A := (ψ.imp χ).allPast)
    (B := (φ.imp ψ).allPast)
    (C := (φ.imp χ).allPast))

/--
`⊢ △(A → B) → (△A → △B)`: K distribution for `△`.

`△X = HX ∧ (X ∧ GX)`, so each of the three conjuncts of `△B` is delivered by the matching
component of the two premises: `HB` by `hDistribution`, `B` by plain modus ponens at the
present point, and `GB` by `gDistribution`. The three are recombined by `andIntro` and the two
antecedents discharged by `deductionTheorem`. The body cites `generalizedAlwaysK` nowhere —
that rule reaches *down* to this schema, not sideways.

The three `△` projections are written out inline rather than cited: `alwaysImpAllPast`,
`alwaysToPresent` and `alwaysImpAllFuture` are stated in the `ConjunctionElimination` section,
which this section precedes, and each is a one-step `lceImp`/`rceImp` composition.
-/
def alwaysKDist {fc : FrameClass} (A B : Formula) :
    ⊢[fc] (A.imp B).always.imp (A.always.imp B.always) :=
  let projH : (X : Formula) → ⊢[fc] X.always.imp X.allPast :=
    fun X => lceImp X.allPast (X.and X.allFuture)
  let projP : (X : Formula) → ⊢[fc] X.always.imp X :=
    fun X => impTrans (rceImp X.allPast (X.and X.allFuture)) (lceImp X X.allFuture)
  let projG : (X : Formula) → ⊢[fc] X.always.imp X.allFuture :=
    fun X => impTrans (rceImp X.allPast (X.and X.allFuture)) (rceImp X X.allFuture)
  let Δ : Context := [A.always, (A.imp B).always]
  let hAB : Δ ⊢[fc] (A.imp B).always :=
    DerivationTree.assumption _ _ (by simp [Δ])
  let hA : Δ ⊢[fc] A.always := DerivationTree.assumption _ _ (by simp [Δ])
  let hH : Δ ⊢[fc] B.allPast :=
    ctxMp (ctxMp (thmIn (hDistribution A B)) (ctxMp (thmIn (projH (A.imp B))) hAB))
      (ctxMp (thmIn (projH A)) hA)
  let hP : Δ ⊢[fc] B :=
    ctxMp (ctxMp (thmIn (projP (A.imp B))) hAB) (ctxMp (thmIn (projP A)) hA)
  let hG : Δ ⊢[fc] B.allFuture :=
    ctxMp (ctxMp (thmIn (gDistribution A B)) (ctxMp (thmIn (projG (A.imp B))) hAB))
      (ctxMp (thmIn (projG A)) hA)
  FormalSystem.Metalogic.Core.deductionTheorem [] (A.imp B).always _
    (FormalSystem.Metalogic.Core.deductionTheorem [(A.imp B).always] A.always B.always
      (andIntro hH (andIntro hP hG)))

end DistributionVariants

/-!
## Category C1-C2: Temporal Contraposition (2 theorems)

Contraposition lifted through temporal operators.
-/

section TemporalContraposition

/--
`⊢ G(φ → ψ) → G(¬ψ → ¬φ)`: Contraposition under G.

From `contraposeImp φ ψ : ⊢ (φ → ψ) → (¬ψ → ¬φ)`, temporal necessitate to get
`G((φ → ψ) → (¬ψ → ¬φ))`, then apply gDistribution.
-/
def gContrapose {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allFuture.imp (ψ.neg.imp φ.neg).allFuture :=
  let g_cp := DerivationTree.temporal_necessitation _ (contraposeImp φ ψ)
  mp g_cp (gDistribution (φ.imp ψ) (ψ.neg.imp φ.neg))

/--
`⊢ H(φ → ψ) → H(¬ψ → ¬φ)`: Contraposition under H.

From `contraposeImp φ ψ : ⊢ (φ → ψ) → (¬ψ → ¬φ)`, past necessitate to get
`H((φ → ψ) → (¬ψ → ¬φ))`, then apply hDistribution.
-/
def hContrapose {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ).allPast.imp (ψ.neg.imp φ.neg).allPast :=
  let h_cp := FormalSystem.Theorems.pastNecessitation _ (contraposeImp φ ψ)
  mp h_cp (hDistribution (φ.imp ψ) (ψ.neg.imp φ.neg))

/--
`⊢ Fφ → F(¬¬φ)`: double-negation introduction under `F`.

The `F`-monotone image of `Combinators.notNotIntro`.
-/
def dniUnderFuture {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.someFuture.imp φ.neg.neg.someFuture :=
  someFutureMono (notNotIntro φ)

/--
`⊢ Pφ → P(¬¬φ)`: double-negation introduction under `P`.

Past mirror of `dniUnderFuture`.
-/
def dniUnderPast {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.somePast.imp φ.neg.neg.somePast :=
  somePastMono (notNotIntro φ)

/--
`⊢ F(¬¬φ) → Fφ`: double-negation elimination under `F`.

The `F`-monotone image of `Propositional.doubleNegation`, named explicitly because
`doubleNegation` also exists under `FormalSystem.Theorems.Perpetuity` and an unqualified
reference would be ambiguous in any module importing both.
-/
def dneUnderFuture {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.neg.neg.someFuture.imp φ.someFuture :=
  someFutureMono (FormalSystem.Theorems.Propositional.doubleNegation φ)

/--
`⊢ P(¬¬φ) → Pφ`: double-negation elimination under `P`.

Past mirror of `dneUnderFuture`, with the same explicit naming of the `Propositional` copy of
`doubleNegation`.
-/
def dneUnderPast {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.neg.neg.somePast.imp φ.somePast :=
  somePastMono (FormalSystem.Theorems.Propositional.doubleNegation φ)

end TemporalContraposition

/-!
## Category D: Future-Past Interaction Chains (4 theorems)

These connect future and past operators by chaining BX4/BX4' (temporal
connectedness) with G/H-distribution and temporal necessitation.
-/

section FuturePastChains

/--
`⊢ G(φ) → G(G(P(φ)))`: If φ always holds in the future, then G(P(φ)) always
holds in the future — φ's future permanence propagates through past reflection.

From `connect_future φ : ⊢ φ → G(P φ)`, temporal necessitate to get
`G(φ → G(P φ))`, then apply gDistribution: `G φ → G(G(P φ))`.
-/
def connectFutureG {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.allFuture.imp (φ.somePast.allFuture).allFuture :=
  let g_cf := DerivationTree.temporal_necessitation _ (connectFutureThm φ)
  mp g_cf (gDistribution φ (φ.somePast.allFuture))

/--
`⊢ H(φ) → H(H(F(φ)))`: If φ always held in the past, then H(F(φ)) always
held in the past — φ's past permanence propagates through future reflection.

From `connect_past φ : ⊢ φ → H(F φ)`, past necessitate to get
`H(φ → H(F φ))`, then apply hDistribution: `H φ → H(H(F φ))`.
-/
def connectPastH {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.allPast.imp (φ.someFuture.allPast).allPast :=
  let h_cp := FormalSystem.Theorems.pastNecessitation _ (connectPastThm φ)
  mp h_cp (hDistribution φ (φ.someFuture.allPast))

/--
`⊢ φ → G(H(F(P(φ))))`: Deep temporal chain combining future and past connectedness.

Compose `connect_future φ : φ → G(P φ)` with
`connect_past (P φ) : P φ → H(F(P φ))` lifted through G:
1. Temporal necessitate `P φ → H(F(P φ))` to get `G(P φ → H(F(P φ)))`
2. gDistribution: `G(P φ) → G(H(F(P φ)))`
3. impTrans with connect_future: `φ → G(H(F(P φ)))`
-/
def connectFutureChain {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.imp ((φ.somePast.someFuture.allPast).allFuture) :=
  let step1 := DerivationTree.temporal_necessitation _ (connectPastThm φ.somePast)
  let step2 := mp step1 (gDistribution φ.somePast (φ.somePast.someFuture.allPast))
  impTrans (connectFutureThm φ) step2

/--
`⊢ φ → H(G(P(F(φ))))`: Deep temporal chain combining past and future connectedness.

Compose `connect_past φ : φ → H(F φ)` with
`connect_future (F φ) : F φ → G(P(F φ))` lifted through H:
1. Past necessitate `F φ → G(P(F φ))` to get `H(F φ → G(P(F φ)))`
2. hDistribution: `H(F φ) → H(G(P(F φ)))`
3. impTrans with connect_past: `φ → H(G(P(F φ)))`
-/
def connectPastChain {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.imp ((φ.someFuture.somePast.allFuture).allPast) :=
  let step1 := FormalSystem.Theorems.pastNecessitation _ (connectFutureThm φ.someFuture)
  let step2 := mp step1 (hDistribution φ.someFuture (φ.someFuture.somePast.allFuture))
  impTrans (connectPastThm φ) step2

end FuturePastChains

/-!
## A3a/A3b: Valid Under Open Guard Semantics

Burgess 1982 axioms A3a and A3b (Until-Since enrichment) ARE semantically valid under
our open guard (t,s) semantics. The counterexample previously documented here was WRONG --
it evaluated S(p,r) at the current time t instead of at the Until witness s. Under open
guard, the Until interval (t,s) and the Since interval (t,s) at the witness are identical,
so A3a is valid. A3a/A3b are added as BX13/BX13' (enrichment_until/enrichment_since) in
Axioms.lean.

A3a: `p ∧ U(q,r) → U(q ∧ S(p,r), r)` (prefix rendering `U(event, guard)`; the `Formula.untl`
constructor itself is guard-first)
A3b: `p ∧ S(q,r) → S(q ∧ U(r,p), r)` (mirror)

See Axioms.lean for the precise Lean formulation and Soundness.lean for the validity proof.
-/

/-!
## Tier 1: Conjunction Elimination Lemmas

These lemmas extract components from the compound temporal operators `always`,
`weakFuture`, and `weakPast`, which are defined as conjunctions. They are
needed by the proof system to handle formulas containing these derived operators.
-/

section ConjunctionElimination

/--
`⊢ always(φ) → φ`: Extract the present-tense component from always.

Since `always φ = Hφ ∧ (φ ∧ Gφ)`, we extract the right conjunct `φ ∧ Gφ`
and then extract the left conjunct `φ`.
-/
def alwaysToPresent {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.always.imp φ :=
  impTrans (rceImp φ.allPast (φ.and φ.allFuture)) (lceImp φ φ.allFuture)

/--
`⊢ φ → sometimes(φ)`: If φ holds now, then φ holds at some time.

Since `sometimes φ = ¬(always(¬φ))`, we prove the contrapositive:
`always(¬φ) → ¬φ` and then take the contrapositive to get `¬¬φ → ¬(always(¬φ))`,
composed with DNI to get `φ → sometimes(φ)`.
-/
def presentToSometimes {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.imp φ.sometimes := by
  -- sometimes φ = (φ.neg.always).neg
  -- Need: φ → ¬(always(¬φ))
  -- From alwaysToPresent: always(¬φ) → ¬φ
  -- Contrapositive: ¬¬φ → ¬(always(¬φ))
  -- Then compose with DNI: φ → ¬¬φ
  exact impTrans (notNotIntro φ) (contraposition (alwaysToPresent φ.neg))

/--
`⊢ weakFuture(φ) → φ`: Extract the present-tense component from weakFuture.

Since `weakFuture φ = φ ∧ Gφ`, this is just left conjunction elimination.
-/
def weakFutureLeft {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.weakFuture.imp φ :=
  lceImp φ φ.allFuture

/--
`⊢ weakFuture(φ) → Gφ`: Extract the future component from weakFuture.

Since `weakFuture φ = φ ∧ Gφ`, this is just right conjunction elimination.
-/
def weakFutureRight {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.weakFuture.imp φ.allFuture :=
  rceImp φ φ.allFuture

/--
`⊢ weakPast(φ) → φ`: Extract the present-tense component from weakPast.

Since `weakPast φ = φ ∧ Hφ`, this is just left conjunction elimination.
-/
def weakPastLeft {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.weakPast.imp φ :=
  lceImp φ φ.allPast

/--
`⊢ weakPast(φ) → Hφ`: Extract the past component from weakPast.

Since `weakPast φ = φ ∧ Hφ`, this is just right conjunction elimination.
-/
def weakPastRight {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.weakPast.imp φ.allPast :=
  rceImp φ φ.allPast

/--
`⊢ always(φ) → Gφ`: Extract the future component from always.

Since `always φ = Hφ ∧ (φ ∧ Gφ)`, extract the right conjunct `φ ∧ Gφ`
and then extract the right conjunct `Gφ`.
-/
def alwaysImpAllFuture {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.always.imp φ.allFuture :=
  impTrans (rceImp φ.allPast (φ.and φ.allFuture)) (rceImp φ φ.allFuture)

/--
`⊢ always(φ) → Hφ`: Extract the past component from always.

Since `always φ = Hφ ∧ (φ ∧ Gφ)`, this is just left conjunction elimination.
-/
def alwaysImpAllPast {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.always.imp φ.allPast :=
  lceImp φ.allPast (φ.and φ.allFuture)

/--
`⊢ Pφ → sometimes(φ)`: a past witness suffices for `▽`.

`▽φ = ¬△(¬φ)` and `alwaysImpAllPast (¬φ) : △(¬φ) → H(¬φ)`, whose conclusion is
`¬P(¬¬φ)`. Contraposing gives `¬¬P(¬¬φ) → ▽φ`, and the antecedent is reached from `Pφ` by
`dniUnderPast` followed by `notNotIntro`. The `Propositional` copy of `contraposition` is
named explicitly: `Perpetuity/Principles.lean` declares one too.
-/
def pastToSometimes {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.somePast.imp φ.sometimes :=
  impTrans (impTrans (dniUnderPast φ) (notNotIntro φ.neg.neg.somePast))
    (FormalSystem.Theorems.Propositional.contraposition (alwaysImpAllPast φ.neg))

/--
`⊢ Fφ → sometimes(φ)`: a future witness suffices for `▽`.

Future mirror of `pastToSometimes`, over `alwaysImpAllFuture` and `dniUnderFuture`.
-/
def futureToSometimes {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.someFuture.imp φ.sometimes :=
  impTrans (impTrans (dniUnderFuture φ) (notNotIntro φ.neg.neg.someFuture))
    (FormalSystem.Theorems.Propositional.contraposition (alwaysImpAllFuture φ.neg))

end ConjunctionElimination

/-!
### The `Pφ ∨ φ ∨ Fφ` form of sometimes

`▽φ` is *defined* as `¬△(¬φ)`, not as a disjunction. The equivalence with
`Pφ ∨ (φ ∨ Fφ)` is a derived logical equivalence and is carried here as two pure rules — it is
deliberately **not** registered as an `lview`, because folding and unfolding `△`/`▽` is
views-tier work and this equivalence is not a definitional unfolding.
-/

section SometimesDisjunction

/--
`⊢ ▽φ → (Pφ ∨ (φ ∨ Fφ))`: the forward half of the disjunctive form of `sometimes`.

Proved by contraposition. Writing `D` for the disjunction, each of `△(¬φ)`'s three conjuncts
follows from `¬D`: `H(¬φ)` from `¬Pφ` by `negPastToAllPastNeg`, `¬φ` directly, and `G(¬φ)`
from `¬Fφ` by `negFutureToAllFutureNeg`. `combineImpConj3` assembles `¬D → △(¬φ)`, whose
contrapositive is `▽φ → ¬¬D`.
-/
def sometimesToOr {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.sometimes.imp (φ.somePast.or (φ.or φ.someFuture)) :=
  let D : Formula := φ.somePast.or (φ.or φ.someFuture)
  let intoInnerL : ⊢[fc] φ.imp (φ.or φ.someFuture) :=
    FormalSystem.Metalogic.Core.deductionTheorem [] φ _ (orInl φ φ.someFuture)
  let intoInnerR : ⊢[fc] φ.someFuture.imp (φ.or φ.someFuture) :=
    FormalSystem.Metalogic.Core.deductionTheorem [] φ.someFuture _ (orInr φ φ.someFuture)
  let intoOuterL : ⊢[fc] φ.somePast.imp D :=
    FormalSystem.Metalogic.Core.deductionTheorem [] φ.somePast _
      (orInl φ.somePast (φ.or φ.someFuture))
  let intoOuterR : ⊢[fc] (φ.or φ.someFuture).imp D :=
    FormalSystem.Metalogic.Core.deductionTheorem [] (φ.or φ.someFuture) _
      (orInr φ.somePast (φ.or φ.someFuture))
  let hH : ⊢[fc] D.neg.imp φ.neg.allPast :=
    impTrans (FormalSystem.Theorems.Propositional.contraposition intoOuterL)
      (negPastToAllPastNeg φ)
  let hP : ⊢[fc] D.neg.imp φ.neg :=
    FormalSystem.Theorems.Propositional.contraposition (impTrans intoInnerL intoOuterR)
  let hG : ⊢[fc] D.neg.imp φ.neg.allFuture :=
    impTrans (FormalSystem.Theorems.Propositional.contraposition
      (impTrans intoInnerR intoOuterR)) (negFutureToAllFutureNeg φ)
  impTrans
    (FormalSystem.Theorems.Propositional.contraposition (combineImpConj3 hH hP hG))
    (FormalSystem.Theorems.Propositional.doubleNegation D)

/--
`⊢ (Pφ ∨ (φ ∨ Fφ)) → ▽φ`: the reverse half of the disjunctive form of `sometimes`.

Two nested `orElim` steps over `pastToSometimes`, `presentToSometimes` and
`futureToSometimes`, with both antecedents discharged by `deductionTheorem`. The
`Propositional` copy of `orElim` is the one named.
-/
def orToSometimes {fc : FrameClass} (φ : Formula) :
    ⊢[fc] (φ.somePast.or (φ.or φ.someFuture)).imp φ.sometimes :=
  let inner : ⊢[fc] (φ.or φ.someFuture).imp φ.sometimes :=
    FormalSystem.Metalogic.Core.deductionTheorem [] (φ.or φ.someFuture) φ.sometimes
      (FormalSystem.Theorems.Propositional.orElim [φ.or φ.someFuture] φ φ.someFuture
        φ.sometimes (DerivationTree.assumption _ _ (by simp))
        (thmIn (presentToSometimes φ)) (thmIn (futureToSometimes φ)))
  FormalSystem.Metalogic.Core.deductionTheorem []
      (φ.somePast.or (φ.or φ.someFuture)) φ.sometimes
    (FormalSystem.Theorems.Propositional.orElim [φ.somePast.or (φ.or φ.someFuture)]
      φ.somePast (φ.or φ.someFuture) φ.sometimes
      (DerivationTree.assumption _ _ (by simp))
      (thmIn (pastToSometimes φ)) (thmIn inner))

end SometimesDisjunction


/-!
## Closed Time Reflection

`DerivationTree.time_reflection` is a primitive rule at every frame class, so every past
mirror below is free: apply it to the future schema at reflected arguments and read the
result at its computed statement.
-/

section ClosedTimeReflection

/-- Closed time reflection read at its computed statement. -/
def reflectThm {fc : FrameClass} {A B : Formula} (h : ⊢[fc] A) (hEq : A.reflectTime = B) :
    ⊢[fc] B :=
  hEq ▸ DerivationTree.time_reflection _ h

end ClosedTimeReflection

/-!
## Eventuality Collapse, Conjunction and Binding

UI absorption collapses a nested eventuality; persistent information joins an eventuality at
its witness point; and the two together give the compositional eventuality consequence
schema. Each past mirror follows by `reflectThm`.
-/

section EventualityComposition

/-- UI absorption collapses a nested strict-future eventuality, at every frame class. -/
def futureCollapse {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.someFuture.someFuture.imp φ.someFuture :=
  impTrans
    (someFutureMono (mp topThm (pairing Formula.top φ.someFuture)))
    (DerivationTree.axiom [] _ (Axiom.absorb_until Formula.top φ) (FrameClass.base_le fc))

/-- The past mirror of strict-future eventuality collapse, obtained by time reflection. -/
def pastCollapse {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.somePast.somePast.imp φ.somePast := by
  simpa only [Formula.reflectTime, Formula.reflect_time_some_future,
    Formula.reflect_time_involution] using
      DerivationTree.time_reflection _ (futureCollapse (fc := fc) φ.reflectTime)

/-- Persistent future information can be joined with an eventuality at its witness point. -/
def futureConjunction {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] φ.allFuture.imp (ψ.someFuture.imp (φ.and ψ).someFuture) := by
  have hPair : ⊢[fc] φ.allFuture.imp (ψ.imp (φ.and ψ)).allFuture :=
    mp (DerivationTree.temporal_necessitation _ (pairing φ ψ))
      (gDistribution φ (ψ.imp (φ.and ψ)))
  exact impTrans hPair (fMono ψ (φ.and ψ))

/-- Time reflection gives the conjunction rule for past persistence and eventuality. -/
def pastConjunction {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] φ.allPast.imp (ψ.somePast.imp (φ.and ψ).somePast) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_some_future, Formula.reflect_time_involution, Formula.and,
    Formula.neg] using
      DerivationTree.time_reflection _
        (futureConjunction (fc := fc) φ.reflectTime ψ.reflectTime)

/-- Future monotonicity and UI yield a compositional eventuality consequence rule. -/
def futureBindRule {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ.someFuture).allFuture.imp (φ.someFuture.imp ψ.someFuture) := by
  have hCollapse : ⊢[fc] (φ.someFuture.imp ψ.someFuture.someFuture).imp
      (φ.someFuture.imp ψ.someFuture) :=
    mp (futureCollapse ψ) bCombinator
  exact impTrans (fMono φ ψ.someFuture) hCollapse

/-- The past counterpart of the compositional eventuality consequence rule. -/
def pastBindRule {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] (φ.imp ψ.somePast).allPast.imp (φ.somePast.imp ψ.somePast) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_some_future, Formula.reflect_time_involution] using
      DerivationTree.time_reflection _ (futureBindRule (fc := fc) φ.reflectTime ψ.reflectTime)

end EventualityComposition

/-!
## Until and Since Introduction

`gWeaken` supplies the `⊤` guard, and guard monotonicity turns `F e` — which is `U ⊤ e` —
into `U g e` under a persistent guard.
-/

section UntilSinceIntroduction

/-- `G g → (F e → U g e)`: guard monotonicity from the `⊤` guard of `F e`. -/
def untilIntroRule {fc : FrameClass} (guard event : Formula) :
    ⊢[fc] guard.allFuture.imp (event.someFuture.imp (Formula.untl guard event)) :=
  impTrans (gWeaken guard Formula.top) (untilMonoGuard Formula.top guard event)

/-- `H g → (P e → S g e)`, by closed time reflection. -/
def sinceIntroRule {fc : FrameClass} (guard event : Formula) :
    ⊢[fc] guard.allPast.imp (event.somePast.imp (Formula.snce guard event)) :=
  reflectThm (untilIntroRule guard.reflectTime event.reflectTime) (by
    simp only [Formula.reflectTime, Formula.reflect_time_all_future,
      Formula.reflect_time_some_future, Formula.reflect_time_involution])

end UntilSinceIntroduction

/-!
## Strict Leads-To Schemata

The current leads-to form is `φ → Fψ`; the persistent form is `G(φ → Fψ)`. Each schema here
closes a uniform contextual argument with `closed2`/`closed3` and routes the eventuality step
through `fMono` or `futureBindRule` directly, so that it depends on nothing above this module.
-/

section LeadsToSchemata

/-- `(φ' → φ) → G(ψ → ψ') → (φ → Fψ) → (φ' → Fψ')`. -/
def leadsToConsequenceRule {fc : FrameClass} (φ' φ ψ ψ' : Formula) :
    ⊢[fc] (φ'.imp φ).imp ((ψ.imp ψ').allFuture.imp
      ((φ.imp ψ.someFuture).imp (φ'.imp ψ'.someFuture))) :=
  FormalSystem.Metalogic.Core.closed3 fun hPre hPost h =>
    FormalSystem.Metalogic.Core.deductionTheorem _ φ' _
      (ctxMp
        (ctxMp (thmIn (fMono ψ ψ'))
          (.weakening _ _ _ hPost (List.subset_cons_self _ _)))
        (ctxMp (.weakening _ _ _ h (List.subset_cons_self _ _)) (reverseDeduction hPre)))

/-- `(φ → Fψ) → G(ψ → Fχ) → (φ → Fχ)`. -/
def leadsToTransRule {fc : FrameClass} (φ ψ χ : Formula) :
    ⊢[fc] (φ.imp ψ.someFuture).imp ((ψ.imp χ.someFuture).allFuture.imp
      (φ.imp χ.someFuture)) :=
  FormalSystem.Metalogic.Core.closed2 fun h hNext =>
    FormalSystem.Metalogic.Core.deductionTheorem _ φ _
      (ctxMp
        (ctxMp (thmIn (futureBindRule ψ χ))
          (.weakening _ _ _ hNext (List.subset_cons_self _ _)))
        (ctxMp (.weakening _ _ _ h (List.subset_cons_self _ _)) (.assumption _ φ (by simp))))

/-- `(φ' → φ) → H(ψ → ψ') → (φ → Pψ) → (φ' → Pψ')`, by closed time reflection. -/
def pastLeadsToConsequenceRule {fc : FrameClass} (φ' φ ψ ψ' : Formula) :
    ⊢[fc] (φ'.imp φ).imp ((ψ.imp ψ').allPast.imp
      ((φ.imp ψ.somePast).imp (φ'.imp ψ'.somePast))) :=
  reflectThm (leadsToConsequenceRule φ'.reflectTime φ.reflectTime ψ.reflectTime ψ'.reflectTime)
    (by simp only [Formula.reflectTime, Formula.reflect_time_all_future,
      Formula.reflect_time_some_future, Formula.reflect_time_involution])

/-- `(φ → Pψ) → H(ψ → Pχ) → (φ → Pχ)`, by closed time reflection. -/
def pastLeadsToTransRule {fc : FrameClass} (φ ψ χ : Formula) :
    ⊢[fc] (φ.imp ψ.somePast).imp ((ψ.imp χ.somePast).allPast.imp (φ.imp χ.somePast)) :=
  reflectThm (leadsToTransRule φ.reflectTime ψ.reflectTime χ.reflectTime)
    (by simp only [Formula.reflectTime, Formula.reflect_time_all_future,
      Formula.reflect_time_some_future, Formula.reflect_time_involution])

end LeadsToSchemata

/-!
## Persistence at an Adjacent Point

Transport of a persistent fact to an existing successor or predecessor. The witness is a
premise, so both schemata hold at every frame class; the integer-time certificate is needed
only to produce the witness, which is `DiscreteUnfolding`'s work.
-/

section AdjacentPersistence

/-- `G φ → (X ψ → X φ)`: persistent information holds at an existing successor. -/
def nextOfAllFutureRule {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] φ.allFuture.imp (ψ.next.imp φ.next) :=
  impTrans (gWeaken φ ψ) (untilMonoEvent ψ φ Formula.bot)

/-- `H φ → (Y ψ → Y φ)`, by closed time reflection. -/
def prevOfAllPastRule {fc : FrameClass} (φ ψ : Formula) :
    ⊢[fc] φ.allPast.imp (ψ.prev.imp φ.prev) :=
  reflectThm (nextOfAllFutureRule φ.reflectTime ψ.reflectTime) (by
    simp only [Formula.reflectTime, Formula.reflect_time_all_future, Formula.reflect_time_next,
      Formula.reflect_time_involution])

end AdjacentPersistence

end FormalSystem.Theorems.TemporalDerived
