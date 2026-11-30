/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.TM
import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.DiscreteUnfolding

/-!
# Temporal rules at the discrete frame class

Every rule in this module carries an explicit `FrameClass.ZTime ≤ fc` hypothesis, or is
derived at `FrameClass.ZTime` outright, so the frame class is a suffix on the temporal
family name.

Next and Previous distribute over native derivations with every assumption shifted to the
same adjacent point. Their closed necessitation rules require `FrameClass.ZTime ≤ fc`:
the source calculus proves an adjacent point exists only under this frame hypothesis. The
backward-induction principles and the adjacent-point consequence rules close the module.

`untilInductionRule` generalizes `forwardInvariantRule`: `forwardInvariantOfInduction` recovers
the latter's statement from the former at `g := ⊤, e := ¬A, C := ¬A`. The generalization derives
the special case's *statement* without replacing its *proof* — `forwardInvariantRule` keeps its
direct UZ-based derivation, and `untilInductionRule`'s own assembly reuses it to make the
invariant persistent. The chain is acyclic: each declaration uses only earlier ones.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem
open FormalSystem.Metalogic.Core
open FormalSystem.Theorems.Combinators FormalSystem.Theorems.TemporalDerived
open FormalSystem.Theorems.Propositional

variable {fc : FrameClass}

private def implicationPair (A B : Formula) :
    ⊢[fc] ((A.imp B).and A).imp B := by
  refine deductionTheorem [] ((A.imp B).and A) B ?_
  have h : [(A.imp B).and A] ⊢[fc] (A.imp B).and A :=
    .assumption _ _ (by simp)
  exact ctxMp (andFst h) (andSnd h)

/-- Next distributes over implication whenever its adjacent witnesses exist. -/
def nextK (A B : Formula) : ⊢[fc] (A.imp B).next.imp (A.next.imp B.next) := by
  refine deductionTheorem [] (A.imp B).next _ ?_
  refine deductionTheorem [(A.imp B).next] A.next B.next ?_
  have hImp : [A.next, (A.imp B).next] ⊢[fc] (A.imp B).next :=
    .assumption _ _ (by simp)
  have hA : [A.next, (A.imp B).next] ⊢[fc] A.next :=
    .assumption _ _ (by simp)
  have hPair := ctxMp (thmIn (DiscreteUnfolding.nextConj (A.imp B) A))
    (andIntro hImp hA)
  exact eventMono _ _ _ Formula.bot (implicationPair A B) hPair

/-- Previous distributes over implication by the native time-reflection rule. -/
def prevK (A B : Formula) : ⊢[fc] (A.imp B).prev.imp (A.prev.imp B.prev) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_next,
    Formula.reflect_time_involution] using
      DerivationTree.time_reflection _ (nextK (fc := fc) A.reflectTime B.reflectTime)

/-- Necessitate a closed theorem at the next point, with checked existence of that point. -/
def nextNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) (h : ⊢[fc] A) :
    ⊢[fc] A.next := by
  have hTop : ⊢[fc] Formula.top.imp A :=
    deductionTheorem [] Formula.top A (.weakening [] _ _ h (List.nil_subset _))
  exact eventMono [] Formula.top A Formula.bot hTop
    (DiscreteUnfolding.succIndicatorAt hFrame)

/-- Necessitate a closed theorem at the previous point, with the same discrete-frame gate. -/
def prevNecessitation (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) (h : ⊢[fc] A) :
    ⊢[fc] A.prev := by
  have hTop : ⊢[fc] Formula.top.imp A :=
    deductionTheorem [] Formula.top A (.weakening [] _ _ h (List.nil_subset _))
  exact snceEventMono [] Formula.top A Formula.bot hTop
    (DiscreteUnfolding.prevIndicatorAt hFrame)

/-- Move a derivation to the next point, shifting exactly its assumption context. -/
def generalizedNextK (hFrame : FrameClass.ZTime ≤ fc) :
    (Γ : Context) → (A : Formula) → (Γ ⊢[fc] A) →
      Context.map Formula.next Γ ⊢[fc] A.next
  | [], A, h => nextNecessitation hFrame A h
  | B :: Γ, A, h =>
      reverseDeduction
        (ctxMp (thmIn (nextK B A))
          (generalizedNextK hFrame Γ (B.imp A) (deductionTheorem Γ B A h)))

/-- Move a derivation to the previous point, shifting exactly its assumption context. -/
def generalizedPrevK (hFrame : FrameClass.ZTime ≤ fc) :
    (Γ : Context) → (A : Formula) → (Γ ⊢[fc] A) →
      Context.map Formula.prev Γ ⊢[fc] A.prev
  | [], A, h => prevNecessitation hFrame A h
  | B :: Γ, A, h =>
      reverseDeduction
        (ctxMp (thmIn (prevK B A))
          (generalizedPrevK hFrame Γ (B.imp A) (deductionTheorem Γ B A h)))

private def conjunctionClash (A : Formula) : ⊢[fc] (A.and A.neg).imp Formula.bot := by
  refine deductionTheorem [] (A.and A.neg) Formula.bot ?_
  have h : [A.and A.neg] ⊢[fc] A.and A.neg := .assumption _ _ (by simp)
  exact ctxMp (andSnd h) (andFst h)

private def nextClash (A : Formula) :
    ⊢[fc] (A.next.and A.neg.next).imp Formula.bot := by
  refine deductionTheorem [] (A.next.and A.neg.next) Formula.bot ?_
  have h : [A.next.and A.neg.next] ⊢[fc] A.next.and A.neg.next :=
    .assumption _ _ (by simp)
  have hPair := ctxMp (thmIn (DiscreteUnfolding.nextConj A A.neg)) h
  exact ctxMp (thmIn (untlBotFalse Formula.bot))
    (eventMono _ _ Formula.bot Formula.bot (conjunctionClash A) hPair)

/-- A next point of the immediate predecessor is the present point.

The proof uses Since enrichment and successor functionality. It assumes neither that an
adjacent point always exists nor any semantic time index, so it is frame-polymorphic.
-/
def prevNext (A : Formula) : ⊢[fc] A.next.prev.imp A := by
  refine deductionTheorem [] A.next.prev A ?_
  apply ctxMp (thmIn (doubleNegation A))
  refine deductionTheorem [A.next.prev] A.neg Formula.bot ?_
  have hPrev : [A.neg, A.next.prev] ⊢[fc] A.next.prev := .assumption _ _ (by simp)
  have hNeg : [A.neg, A.next.prev] ⊢[fc] A.neg := .assumption _ _ (by simp)
  have hEnriched := ctxMp (thmIn (DerivedAxioms.enrichmentSince Formula.bot A.next A.neg))
    (andIntro hNeg hPrev)
  exact ctxMp (thmIn (snceBotFalse Formula.bot))
    (snceEventMono _ _ Formula.bot Formula.bot (nextClash A) hEnriched)

private def invariantFailureEvent (A : Formula) :
    ⊢[FrameClass.ZTime]
      (A.neg.and (Formula.snce (A.and (A.imp A.next)) (A.and (A.imp A.next)))).imp
        Formula.bot := by
  let B := A.and (A.imp A.next)
  let S := Formula.snce B B
  let Γ : Context := [A.neg.and S]
  refine deductionTheorem [] (A.neg.and S) Formula.bot ?_
  have hEvent : Γ ⊢[FrameClass.ZTime] A.neg.and S := .assumption _ _ (by simp [Γ])
  have hSplit := ctxMp (thmIn (DiscreteUnfolding.unfoldBackwardSince B B)) (andSnd hEvent)
  have hDrop : ⊢[FrameClass.ZTime] (B.and S).prev.imp B.prev := by
    refine deductionTheorem [] (B.and S).prev B.prev ?_
    have hPrev : [(B.and S).prev] ⊢[FrameClass.ZTime] (B.and S).prev :=
      .assumption _ _ (by simp)
    exact snceEventMono _ _ _ Formula.bot (lceImp B S) hPrev
  have hPrevB : Γ ⊢[FrameClass.ZTime] B.prev :=
    orElim Γ B.prev (B.and S).prev B.prev hSplit (thmIn (identity B.prev)) (thmIn hDrop)
  have hStep : ⊢[FrameClass.ZTime] B.imp A.next := by
    refine deductionTheorem [] B A.next ?_
    have h : [B] ⊢[FrameClass.ZTime] B := .assumption _ _ (by simp)
    exact ctxMp (andSnd h) (andFst h)
  have hPrevNext := snceEventMono Γ B A.next Formula.bot hStep hPrevB
  exact ctxMp (andFst hEvent) (ctxMp (thmIn (prevNext A)) hPrevNext)

/-- Ordinary forward invariance on integer time, including the current one-step premise.

UZ selects a first future failure. Until enrichment records the initialized prefix there;
Since unfolding exposes its immediate predecessor, whose one-step guarantee contradicts the
failure. Strict `G` excludes the present, so `A → X A` is required both now and under `G`.
-/
def forwardInvariantRule (A : Formula) :
    ⊢[FrameClass.ZTime] A.imp ((A.imp A.next).imp
      ((A.imp A.next).allFuture.imp A.allFuture)) := by
  let step := A.imp A.next
  let B := A.and step
  let Γ : Context := [step.allFuture, step, A]
  refine deductionTheorem [] A _ ?_
  refine deductionTheorem [A] step _ ?_
  refine deductionTheorem [step, A] step.allFuture A.allFuture ?_
  refine deductionTheorem Γ A.neg.someFuture Formula.bot ?_
  let Δ : Context := A.neg.someFuture :: Γ
  have hFailure : Δ ⊢[FrameClass.ZTime] A.neg.someFuture := .assumption _ _ (by simp [Δ])
  have hA : Δ ⊢[FrameClass.ZTime] A := .assumption _ _ (by simp [Δ, Γ])
  have hStep : Δ ⊢[FrameClass.ZTime] step := .assumption _ _ (by simp [Δ, Γ])
  have hFutureStep : Δ ⊢[FrameClass.ZTime] step.allFuture :=
    .assumption _ _ (by simp [Δ, Γ])
  have hFirst := ctxMp (DerivationTree.axiom Δ _ (Axiom.prior_UZ A.neg) le_rfl) hFailure
  have hPrefix := guardMono Δ A.neg A.neg.neg A (doubleNegation A) hFirst
  have hPairRule : ⊢[FrameClass.ZTime] step.imp (A.imp B) := by
    refine deductionTheorem [] step _ ?_
    refine deductionTheorem [step] A B ?_
    exact andIntro (.assumption _ _ (by simp)) (.assumption _ _ (by simp))
  have hGuardMap : Δ ⊢[FrameClass.ZTime] (A.imp B).allFuture :=
    ctxMp (ctxMp (thmIn (gDistribution step (A.imp B)))
      (thmIn (DerivationTree.temporal_necessitation _ hPairRule))) hFutureStep
  have hGuarded := untilGuard hGuardMap hPrefix
  have hEnriched := ctxMp
    (DerivationTree.axiom Δ _ (Axiom.enrichment_until B A.neg B)
      (FrameClass.base_le _)) (andIntro (andIntro hA hStep) hGuarded)
  exact ctxMp (thmIn (untlBotFalse B))
    (eventMono Δ _ Formula.bot B (invariantFailureEvent A) hEnriched)

/-- The native time-reflection mirror of ordinary forward invariance. -/
def pastInvariantRule (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) :
    ⊢[fc] A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast)) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_next, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] using
      DerivationTree.time_reflection _ ((forwardInvariantRule A.reflectTime).lift hFrame)

section FrameClassRules

variable {Γ : Context}

/-- Apply the paper's discrete backward-induction principle Z1 in the current context.

The premises are exactly `G (G φ → φ)` and `F (G φ)`. This is not an unrestricted
initialization/one-step invariant rule; the explicit frame inequality preserves its ZTime gate.
-/
def futureBackwardInduction {φ : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : Γ ⊢[fc] (φ.allFuture.imp φ).allFuture)
    (hEventually : Γ ⊢[fc] φ.allFuture.someFuture) : Γ ⊢[fc] φ.allFuture :=
  ctxMp
    (ctxMp (thmIn (DiscreteUnfolding.z1SchemaAt hFrame φ)) hStep)
    hEventually

/-- The past mirror of Z1, with the same explicit discrete-frame requirement. -/
def pastBackwardInduction {φ : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hStep : Γ ⊢[fc] (φ.allPast.imp φ).allPast)
    (hEventually : Γ ⊢[fc] φ.allPast.somePast) : Γ ⊢[fc] φ.allPast := by
  have hRule : ⊢[fc] (φ.allPast.imp φ).allPast.imp
      (φ.allPast.somePast.imp φ.allPast) := by
    simpa only [Formula.reflectTime, Formula.reflect_time_all_future,
      Formula.reflect_time_some_future, Formula.reflect_time_involution] using
        DerivationTree.time_reflection _
          (DiscreteUnfolding.z1SchemaAt hFrame φ.reflectTime)
  exact ctxMp (ctxMp (thmIn hRule) hStep) hEventually

/-- Next-event monotonicity requires the implication in the future scope, not just now. -/
def nextConsequence {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allFuture) (hNext : Γ ⊢[fc] φ.next) :
    Γ ⊢[fc] ψ.next :=
  untilEvent hMap hNext

/-- Previous-event monotonicity requires the implication in the past scope. -/
def prevConsequence {φ ψ : Formula}
    (hMap : Γ ⊢[fc] (φ.imp ψ).allPast) (hPrev : Γ ⊢[fc] φ.prev) :
    Γ ⊢[fc] ψ.prev :=
  sinceEvent hMap hPrev

/-! ## One-step contraction and expansion

Contraction holds at every frame class; expansion carries an explicit `FrameClass.ZTime ≤ fc`
certificate. The closed schemata these apply are in
`FormalSystem/Theorems/DiscreteUnfolding.lean`, and the adjacent-persistence schemata in
`FormalSystem/Theorems/TemporalDerived.lean`.
-/

/-- Reduce an Until goal to its one-step disjunction, at every frame class. -/
def untilContract {guard event : Formula}
    (h : Γ ⊢[fc] (Formula.next event).or (Formula.next (guard.and (Formula.untl guard event)))) :
    Γ ⊢[fc] Formula.untl guard event :=
  ctxMp (thmIn (DiscreteUnfolding.untilContractRule guard event)) h

/-- Reduce a Since goal to its one-step disjunction, at every frame class. -/
def sinceContract {guard event : Formula}
    (h : Γ ⊢[fc] (Formula.prev event).or (Formula.prev (guard.and (Formula.snce guard event)))) :
    Γ ⊢[fc] Formula.snce guard event :=
  ctxMp (thmIn (DiscreteUnfolding.sinceContractRule guard event)) h

/-- Expand an Until fact one step on integer time. Both branches keep their `X` and must prove
the common conclusion. -/
def untilExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : Formula}
    (h : Γ ⊢[fc] Formula.untl guard event)
    (hEvent : Formula.next event :: Γ ⊢[fc] C)
    (hContinue : Formula.next (guard.and (Formula.untl guard event)) :: Γ ⊢[fc] C) :
    Γ ⊢[fc] C :=
  orCases (ctxMp (thmIn (DiscreteUnfolding.untilExpandRule hFrame guard event)) h)
    hEvent hContinue

/-- Expand a Since fact one step on integer time, keeping `Y` in both branches. -/
def sinceExpandCases (hFrame : FrameClass.ZTime ≤ fc) {guard event C : Formula}
    (h : Γ ⊢[fc] Formula.snce guard event)
    (hEvent : Formula.prev event :: Γ ⊢[fc] C)
    (hContinue : Formula.prev (guard.and (Formula.snce guard event)) :: Γ ⊢[fc] C) :
    Γ ⊢[fc] C :=
  orCases (ctxMp (thmIn (DiscreteUnfolding.sinceExpandRule hFrame guard event)) h)
    hEvent hContinue

/-! ## Adjacent-point persistence -/

/-- Move a persistent fact under an existing next witness. Frame-polymorphic: the witness is a
premise. With `futureKeep` and `succIndicatorAt` it supplies `X(G P)` for `generalizedNextK`. -/
def nextOfAllFuture {φ ψ : Formula} (hφ : Γ ⊢[fc] φ.allFuture) (hNext : Γ ⊢[fc] ψ.next) :
    Γ ⊢[fc] φ.next :=
  ctxMp (ctxMp (thmIn (nextOfAllFutureRule φ ψ)) hφ) hNext

/-- Move a persistent past fact under an existing previous witness. -/
def prevOfAllPast {φ ψ : Formula} (hφ : Γ ⊢[fc] φ.allPast) (hPrev : Γ ⊢[fc] ψ.prev) :
    Γ ⊢[fc] φ.prev :=
  ctxMp (ctxMp (thmIn (prevOfAllPastRule φ ψ)) hφ) hPrev

/-- `G P` yields `X(G P)` on integer time: temporal 4, then the successor indicator. -/
def nextKeep (hFrame : FrameClass.ZTime ≤ fc) {P : Formula} (h : Γ ⊢[fc] P.allFuture) :
    Γ ⊢[fc] P.allFuture.next :=
  nextOfAllFuture (futureKeep h) (thmIn (DiscreteUnfolding.succIndicatorAt hFrame))

/-- `H P` yields `Y(H P)` on integer time: past temporal 4, then the predecessor indicator. -/
def prevKeep (hFrame : FrameClass.ZTime ≤ fc) {P : Formula} (h : Γ ⊢[fc] P.allPast) :
    Γ ⊢[fc] P.allPast.prev :=
  prevOfAllPast (pastKeep h) (thmIn (DiscreteUnfolding.prevIndicatorAt hFrame))

/-! ## One-step duality -/

/-- `⊢[ZTime] ¬Xφ → X¬φ`: the one-step duality.

It is sited here rather than beside `prevNext` because its body consumes `nextOfAllFuture`,
declared above in this same section. On the `F φ` branch UZ selects the first `φ`-point and
one-step expansion lands on it or inside the guard; on the `¬F φ` branch a successor exists and
`¬φ` holds throughout the strict future.
-/
def nextDual (hFrame : FrameClass.ZTime ≤ fc) (φ : Formula) :
    ⊢[fc] (Formula.next φ).neg.imp (Formula.next φ.neg) := by
  refine deductionTheorem [] (Formula.next φ).neg _ ?_
  refine orCases (thmIn (Propositional.em φ.someFuture)) ?_ ?_
  · have hF : [φ.someFuture, (Formula.next φ).neg] ⊢[fc] φ.someFuture := .assumption _ _ (by simp)
    have hUZ := ctxMp (DerivationTree.axiom _ _ (Axiom.prior_UZ φ) hFrame) hF
    have hSplit := ctxMp (thmIn (DiscreteUnfolding.untilExpandRule hFrame φ.neg φ)) hUZ
    refine orCases hSplit ?_ ?_
    · have hX : [Formula.next φ, φ.someFuture, (Formula.next φ).neg] ⊢[fc] Formula.next φ :=
        .assumption _ _ (by simp)
      have hNo' : [Formula.next φ, φ.someFuture, (Formula.next φ).neg] ⊢[fc]
          (Formula.next φ).neg := .assumption _ _ (by simp)
      exact ctxMp (thmIn (Propositional.efqAxiom _)) (ctxMp hNo' hX)
    · have hX : [Formula.next (φ.neg.and (Formula.untl φ.neg φ)), φ.someFuture,
          (Formula.next φ).neg] ⊢[fc] Formula.next (φ.neg.and (Formula.untl φ.neg φ)) :=
        .assumption _ _ (by simp)
      exact eventMono _ _ _ Formula.bot
        (Propositional.lceImp φ.neg (Formula.untl φ.neg φ)) hX
  · have hNF : [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc] φ.someFuture.neg :=
      .assumption _ _ (by simp)
    have hG : [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc] φ.neg.allFuture := by
      refine deductionTheorem _ φ.neg.neg.someFuture Formula.bot ?_
      have h : φ.neg.neg.someFuture :: [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc]
          φ.neg.neg.someFuture := .assumption _ _ (by simp)
      have hNF' : φ.neg.neg.someFuture :: [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc]
          φ.someFuture.neg := .assumption _ _ (by simp)
      exact ctxMp hNF' (eventMono _ _ _ Formula.top (Propositional.doubleNegation φ) h)
    exact nextOfAllFuture hG (thmIn (DiscreteUnfolding.succIndicatorAt hFrame))

end FrameClassRules

/-! ## The generalizing Until/Since induction rule

The invariant carried through the induction is
`p := ¬C ∧ ((g U e) ∧ (P ∧ G P))` with `Ψ := e ∨ (g ∧ C)` and `P := X Ψ → C`.
Four conjuncts are required, not two: `X P` comes from `G P` by `nextOfAllFuture` against the
next-witness the Until expansion supplies, and `X (G P)` from `nextKeep`.
-/

private def premContra (g e C : Formula) :
    ⊢[fc] ((Formula.next (e.or (g.and C))).imp C).imp
      (C.neg.imp (Formula.next (e.or (g.and C))).neg) :=
  Propositional.contraposeImp (Formula.next (e.or (g.and C))) C

private def eventClash (g e C : Formula) :
    ⊢[fc] (e.and (e.or (g.and C)).neg).imp Formula.bot := by
  refine deductionTheorem [] (e.and (e.or (g.and C)).neg) Formula.bot ?_
  have h : [e.and (e.or (g.and C)).neg] ⊢[fc] e.and (e.or (g.and C)).neg :=
    .assumption _ _ (by simp)
  exact ctxMp (andSnd h)
    (orIntroL _ e (g.and C) (andFst h))

private def continueCore (g e C : Formula) :
    ⊢[fc] ((g.and (Formula.untl g e)).and (e.or (g.and C)).neg).imp
      (C.neg.and (Formula.untl g e)) := by
  refine deductionTheorem [] ((g.and (Formula.untl g e)).and (e.or (g.and C)).neg) _ ?_
  have h : [(g.and (Formula.untl g e)).and (e.or (g.and C)).neg] ⊢[fc]
      (g.and (Formula.untl g e)).and (e.or (g.and C)).neg := .assumption _ _ (by simp)
  refine andIntro ?_ (andSnd (andFst h))
  refine deductionTheorem _ C Formula.bot ?_
  have h' : C :: [(g.and (Formula.untl g e)).and (e.or (g.and C)).neg] ⊢[fc]
      (g.and (Formula.untl g e)).and (e.or (g.and C)).neg := .assumption _ _ (by simp)
  have hC : C :: [(g.and (Formula.untl g e)).and (e.or (g.and C)).neg] ⊢[fc] C :=
    .assumption _ _ (by simp)
  exact ctxMp (andSnd h')
    (orIntroR _ e (g.and C) (andIntro (andFst (andFst h')) hC))

private def andReassoc (A B D : Formula) :
    ⊢[fc] ((A.and B).and D).imp (A.and (B.and D)) := by
  refine deductionTheorem [] ((A.and B).and D) _ ?_
  have h : [(A.and B).and D] ⊢[fc] (A.and B).and D := .assumption _ _ (by simp)
  exact andIntro (andFst (andFst h)) (andIntro (andSnd (andFst h)) (andSnd h))

private def invariantStep (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))).imp
        (Formula.next (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture)))) := by
  let Ψ := e.or (g.and C)
  let P := (Formula.next Ψ).imp C
  let p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))
  let Γ : Context := [p]
  refine deductionTheorem [] p (Formula.next p) ?_
  have hp : Γ ⊢[FrameClass.ZTime] p := .assumption _ _ (by simp [Γ])
  have hNC := andFst hp
  have hU := andFst (andSnd hp)
  have hP := andFst (andSnd (andSnd hp))
  have hGP := andSnd (andSnd (andSnd hp))
  have hNotXPsi := ctxMp (ctxMp (thmIn (premContra g e C)) hP) hNC
  have hXNotPsi := ctxMp (thmIn (nextDual le_rfl Ψ)) hNotXPsi
  have hSplit := ctxMp (thmIn (DiscreteUnfolding.untilExpandRule le_rfl g e)) hU
  refine orCases hSplit ?_ ?_
  · let Δ : Context := Formula.next e :: Γ
    have hXe : Δ ⊢[FrameClass.ZTime] Formula.next e := .assumption _ _ (by simp [Δ])
    have hXNP : Δ ⊢[FrameClass.ZTime] Formula.next Ψ.neg :=
      .weakening Γ Δ _ hXNotPsi (by simp [Δ])
    have hPair := ctxMp (thmIn (DiscreteUnfolding.nextConj e Ψ.neg)) (andIntro hXe hXNP)
    have hBot := ctxMp (thmIn (untlBotFalse Formula.bot))
      (eventMono _ _ Formula.bot Formula.bot (eventClash g e C) hPair)
    exact ctxMp (thmIn (Propositional.efqAxiom _)) hBot
  · let Δ : Context := Formula.next (g.and (Formula.untl g e)) :: Γ
    have hXc : Δ ⊢[FrameClass.ZTime] Formula.next (g.and (Formula.untl g e)) :=
      .assumption _ _ (by simp [Δ])
    have hXNP : Δ ⊢[FrameClass.ZTime] Formula.next Ψ.neg :=
      .weakening Γ Δ _ hXNotPsi (by simp [Δ])
    have hPair := ctxMp
      (thmIn (DiscreteUnfolding.nextConj (g.and (Formula.untl g e)) Ψ.neg))
      (andIntro hXc hXNP)
    have hCore : Δ ⊢[FrameClass.ZTime] Formula.next (C.neg.and (Formula.untl g e)) :=
      eventMono _ _ _ Formula.bot (continueCore g e C) hPair
    have hGP' : Δ ⊢[FrameClass.ZTime] P.allFuture :=
      .weakening Γ Δ _ hGP (by simp [Δ])
    have hXP : Δ ⊢[FrameClass.ZTime] Formula.next P := nextOfAllFuture hGP' hXc
    have hXGP : Δ ⊢[FrameClass.ZTime] Formula.next P.allFuture := nextKeep le_rfl hGP'
    have hSteps := ctxMp (thmIn (DiscreteUnfolding.nextConj P P.allFuture))
      (andIntro hXP hXGP)
    have hAll := ctxMp
      (thmIn (DiscreteUnfolding.nextConj (C.neg.and (Formula.untl g e)) (P.and P.allFuture)))
      (andIntro hCore hSteps)
    exact eventMono _ _ _ Formula.bot
      (andReassoc C.neg (Formula.untl g e) (P.and P.allFuture)) hAll


private def invariantPersists (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))).imp
        (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))).allFuture := by
  let Ψ := e.or (g.and C)
  let P := (Formula.next Ψ).imp C
  let p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))
  refine deductionTheorem [] p p.allFuture ?_
  have hp : [p] ⊢[FrameClass.ZTime] p := .assumption _ _ (by simp)
  exact ctxMp (ctxMp (ctxMp (thmIn (forwardInvariantRule p)) hp)
      (thmIn (invariantStep g e C)))
    (thmIn (DerivationTree.temporal_necessitation _ (invariantStep g e C)))

private def guardedUntil (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))).imp
        (Formula.untl
          (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))) e) := by
  let Ψ := e.or (g.and C)
  let P := (Formula.next Ψ).imp C
  let p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))
  refine deductionTheorem [] p (Formula.untl p e) ?_
  have hp : [p] ⊢[FrameClass.ZTime] p := .assumption _ _ (by simp)
  have hGp := ctxMp (thmIn (invariantPersists g e C)) hp
  exact untilGuard (ctxMp (thmIn (gWeaken p g)) hGp) (andFst (andSnd hp))

private def enrichedEvent (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))).imp
        (Formula.untl
          (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture)))
          (e.and (Formula.snce
            (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture)))
            (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture)))))) := by
  let Ψ := e.or (g.and C)
  let P := (Formula.next Ψ).imp C
  let p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))
  refine deductionTheorem [] p (Formula.untl p (e.and (Formula.snce p p))) ?_
  have hp : [p] ⊢[FrameClass.ZTime] p := .assumption _ _ (by simp)
  exact ctxMp
    (DerivationTree.axiom _ _ (Axiom.enrichment_until p e p) (FrameClass.base_le _))
    (andIntro hp (ctxMp (thmIn (guardedUntil g e C)) hp))

private def eventImpBody (g e C : Formula) : ⊢[fc] e.imp (e.or (g.and C)) :=
  deductionTheorem [] e _ (orIntroL [e] e (g.and C) (.assumption _ _ (by simp)))

private def nextNoEvent (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))).imp
        (Formula.next e.neg) := by
  let Ψ := e.or (g.and C)
  let P := (Formula.next Ψ).imp C
  let p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))
  refine deductionTheorem [] p (Formula.next e.neg) ?_
  have hp : [p] ⊢[FrameClass.ZTime] p := .assumption _ _ (by simp)
  have hNotXPsi := ctxMp (ctxMp (thmIn (premContra g e C)) (andFst (andSnd (andSnd hp))))
    (andFst hp)
  have hXNotPsi := ctxMp (thmIn (nextDual le_rfl Ψ)) hNotXPsi
  exact eventMono _ _ _ Formula.bot
    (Propositional.contraposition (eventImpBody g e C)) hXNotPsi

private def inductionFailureEvent (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      (e.and (Formula.snce
        (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture)))
        (C.neg.and ((Formula.untl g e).and
          (((Formula.next (e.or (g.and C))).imp C).and
            ((Formula.next (e.or (g.and C))).imp C).allFuture))))).imp Formula.bot := by
  let Ψ := e.or (g.and C)
  let P := (Formula.next Ψ).imp C
  let p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))
  let S := Formula.snce p p
  let Γ : Context := [e.and S]
  refine deductionTheorem [] (e.and S) Formula.bot ?_
  have hEvent : Γ ⊢[FrameClass.ZTime] e.and S := .assumption _ _ (by simp [Γ])
  have hSplit := ctxMp (thmIn (DiscreteUnfolding.unfoldBackwardSince p p)) (andSnd hEvent)
  have hDrop : ⊢[FrameClass.ZTime] (p.and S).prev.imp p.prev := by
    refine deductionTheorem [] (p.and S).prev p.prev ?_
    have hPrev : [(p.and S).prev] ⊢[FrameClass.ZTime] (p.and S).prev :=
      .assumption _ _ (by simp)
    exact snceEventMono _ _ _ Formula.bot (lceImp p S) hPrev
  have hPrevP : Γ ⊢[FrameClass.ZTime] p.prev :=
    orElim Γ p.prev (p.and S).prev p.prev hSplit (thmIn (identity p.prev)) (thmIn hDrop)
  have hPrevNext := snceEventMono Γ p (Formula.next e.neg) Formula.bot
    (nextNoEvent g e C) hPrevP
  exact ctxMp (ctxMp (thmIn (prevNext e.neg)) hPrevNext) (andFst hEvent)

/-- The generalizing Until induction rule at integer time.

From the one-step premise `X(e ∨ (g ∧ C)) → C` now and throughout the strict future, an Until
fact `g U e` yields `C`. `forwardInvariantRule` is the instance `g := ⊤, e := ¬A, C := ¬A`
(see `forwardInvariantOfInduction`).

The invariant carried through is `¬C ∧ ((g U e) ∧ (P ∧ G P))` with `P` the one-step premise:
ordinary forward invariance makes it persistent, Until-guard monotonicity re-guards the Until
fact by it, and Since enrichment exposes an immediate predecessor whose own one-step guarantee
refutes the event. No linearity case split is used.
-/
def untilInductionRule (g e C : Formula) :
    ⊢[FrameClass.ZTime]
      ((Formula.next (e.or (g.and C))).imp C).imp
        (((Formula.next (e.or (g.and C))).imp C).allFuture.imp
          ((Formula.untl g e).imp C)) := by
  let Ψ := e.or (g.and C)
  let P := (Formula.next Ψ).imp C
  let p := C.neg.and ((Formula.untl g e).and (P.and P.allFuture))
  refine deductionTheorem [] P _ ?_
  refine deductionTheorem [P] P.allFuture _ ?_
  refine deductionTheorem [P.allFuture, P] (Formula.untl g e) C ?_
  let Γ : Context := [Formula.untl g e, P.allFuture, P]
  apply ctxMp (thmIn (doubleNegation C))
  refine deductionTheorem Γ C.neg Formula.bot ?_
  let Δ : Context := C.neg :: Γ
  have hNC : Δ ⊢[FrameClass.ZTime] C.neg := .assumption _ _ (by simp [Δ])
  have hU : Δ ⊢[FrameClass.ZTime] Formula.untl g e := .assumption _ _ (by simp [Δ, Γ])
  have hP : Δ ⊢[FrameClass.ZTime] P := .assumption _ _ (by simp [Δ, Γ])
  have hGP : Δ ⊢[FrameClass.ZTime] P.allFuture := .assumption _ _ (by simp [Δ, Γ])
  have hp : Δ ⊢[FrameClass.ZTime] p := andIntro hNC (andIntro hU (andIntro hP hGP))
  have hEnriched := ctxMp (thmIn (enrichedEvent g e C)) hp
  exact ctxMp (thmIn (untlBotFalse p))
    (eventMono Δ _ Formula.bot p (inductionFailureEvent g e C) hEnriched)

variable {Γ : Context}

/-- Apply Until induction while retaining all current and persistent assumptions. -/
def untilInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.untl g e)
    (hNow : Γ ⊢[fc] (Formula.next (e.or (g.and C))).imp C)
    (hFuture : Γ ⊢[fc] ((Formula.next (e.or (g.and C))).imp C).allFuture) :
    Γ ⊢[fc] C :=
  ctxMp (ctxMp (ctxMp (thmIn ((untilInductionRule g e C).lift hFrame)) hNow) hFuture) hFact


/-- `reflectTime` passes through the derived disjunction view. Needed by `sinceInductionRule`
and sited beside it: `Formula.or` is a `sig%`-built `def`, so `Formula.reflectTime`'s own
equation lemmas, which match the raw constructors, cannot see through it. -/
private theorem reflect_time_or_eq (A B : Formula) :
    (A.or B).reflectTime = A.reflectTime.or B.reflectTime := rfl

/-- `reflectTime` passes through the derived conjunction view, for the same reason. -/
private theorem reflect_time_and_eq (A B : Formula) :
    (A.and B).reflectTime = A.reflectTime.and B.reflectTime := rfl

/-- The Since mirror of the generalizing induction rule, by native time reflection. -/
def sinceInductionRule (hFrame : FrameClass.ZTime ≤ fc) (g e C : Formula) :
    ⊢[fc]
      ((Formula.prev (e.or (g.and C))).imp C).imp
        (((Formula.prev (e.or (g.and C))).imp C).allPast.imp
          ((Formula.snce g e).imp C)) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_next, Formula.reflect_time_all_future,
    reflect_time_or_eq, reflect_time_and_eq, Formula.reflect_time_involution] using
      DerivationTree.time_reflection _
        ((untilInductionRule g.reflectTime e.reflectTime C.reflectTime).lift hFrame)

/-- Apply Since induction while retaining all current and persistent assumptions. -/
def sinceInduction {g e C : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hFact : Γ ⊢[fc] Formula.snce g e)
    (hNow : Γ ⊢[fc] (Formula.prev (e.or (g.and C))).imp C)
    (hPast : Γ ⊢[fc] ((Formula.prev (e.or (g.and C))).imp C).allPast) :
    Γ ⊢[fc] C :=
  ctxMp (ctxMp (ctxMp (thmIn (sinceInductionRule hFrame g e C)) hNow) hPast) hFact

/-! ## Ordinary forward invariance as an instance

`forwardInvariantRule`'s statement is recovered from `untilInductionRule` at
`g := ⊤, e := ¬A, C := ¬A`, so `linvariant` runs through the induction rule at the rule layer.
-/

private def bodyCollapse (A : Formula) :
    ⊢[fc] (A.neg.or (Formula.top.and A.neg)).imp A.neg := by
  refine deductionTheorem [] (A.neg.or (Formula.top.and A.neg)) A.neg ?_
  have h : [A.neg.or (Formula.top.and A.neg)] ⊢[fc] A.neg.or (Formula.top.and A.neg) :=
    .assumption _ _ (by simp)
  refine orCases h ?_ ?_
  · exact .assumption _ _ (by simp)
  · have h2 : [Formula.top.and A.neg, A.neg.or (Formula.top.and A.neg)] ⊢[fc]
        Formula.top.and A.neg := .assumption _ _ (by simp)
    exact andSnd h2

private def nextCollapse (A : Formula) :
    ⊢[fc] (Formula.next (A.neg.or (Formula.top.and A.neg))).imp (Formula.next A.neg) :=
  DerivedAxioms.eventMonoThm _ _ _ (bodyCollapse A)

private def stepContra (A : Formula) :
    ⊢[fc] (A.imp A.next).imp ((Formula.next A.neg).imp A.neg) := by
  refine deductionTheorem [] (A.imp A.next) _ ?_
  refine deductionTheorem [A.imp A.next] (Formula.next A.neg) A.neg ?_
  refine deductionTheorem [Formula.next A.neg, A.imp A.next] A Formula.bot ?_
  have hA : [A, Formula.next A.neg, A.imp A.next] ⊢[fc] A := .assumption _ _ (by simp)
  have hStep : [A, Formula.next A.neg, A.imp A.next] ⊢[fc] A.imp A.next :=
    .assumption _ _ (by simp)
  have hXnA : [A, Formula.next A.neg, A.imp A.next] ⊢[fc] Formula.next A.neg :=
    .assumption _ _ (by simp)
  exact ctxMp (thmIn (nextClash A)) (andIntro (ctxMp hStep hA) hXnA)

private def closeStep (A : Formula) :
    ⊢[fc] (A.imp A.next).imp
      ((Formula.next (A.neg.or (Formula.top.and A.neg))).imp A.neg) := by
  refine deductionTheorem [] (A.imp A.next) _ ?_
  refine deductionTheorem [A.imp A.next]
    (Formula.next (A.neg.or (Formula.top.and A.neg))) A.neg ?_
  have hBody : [Formula.next (A.neg.or (Formula.top.and A.neg)), A.imp A.next] ⊢[fc]
      Formula.next (A.neg.or (Formula.top.and A.neg)) := .assumption _ _ (by simp)
  have hStep : [Formula.next (A.neg.or (Formula.top.and A.neg)), A.imp A.next] ⊢[fc]
      A.imp A.next := .assumption _ _ (by simp)
  exact ctxMp (ctxMp (thmIn (stepContra A)) hStep) (ctxMp (thmIn (nextCollapse A)) hBody)

/-- `forwardInvariantRule`'s statement, derived from the generalizing induction rule.

The instance is `g := ⊤, e := ¬A, C := ¬A`, under which the rule's one-step body
`X(e ∨ (g ∧ C))` collapses to `X¬A` and its conclusion `(⊤ U ¬A) → ¬A` flips against the
initialization into `A.allFuture`.
-/
def forwardInvariantOfInduction (A : Formula) :
    ⊢[FrameClass.ZTime] A.imp ((A.imp A.next).imp
      ((A.imp A.next).allFuture.imp A.allFuture)) := by
  let step := A.imp A.next
  let Body := Formula.next (A.neg.or (Formula.top.and A.neg))
  let Pb := Body.imp A.neg
  refine deductionTheorem [] A _ ?_
  refine deductionTheorem [A] step _ ?_
  refine deductionTheorem [step, A] step.allFuture A.allFuture ?_
  let Γ : Context := [step.allFuture, step, A]
  have hA : Γ ⊢[FrameClass.ZTime] A := .assumption _ _ (by simp [Γ])
  have hStep : Γ ⊢[FrameClass.ZTime] step := .assumption _ _ (by simp [Γ])
  have hFutureStep : Γ ⊢[FrameClass.ZTime] step.allFuture := .assumption _ _ (by simp [Γ])
  have hNow : Γ ⊢[FrameClass.ZTime] Pb := ctxMp (thmIn (closeStep A)) hStep
  have hG : Γ ⊢[FrameClass.ZTime] Pb.allFuture :=
    ctxMp (ctxMp (thmIn (gDistribution step Pb))
      (thmIn (DerivationTree.temporal_necessitation _ (closeStep A)))) hFutureStep
  have hRule := ctxMp (ctxMp (thmIn (untilInductionRule Formula.top A.neg A.neg)) hNow) hG
  exact ctxMp (ctxMp (thmIn theoremFlip) hRule) hA

/-- The past mirror of the invariance recovery, by native time reflection. -/
def pastInvariantOfInduction (hFrame : FrameClass.ZTime ≤ fc) (A : Formula) :
    ⊢[fc] A.imp ((A.imp A.prev).imp ((A.imp A.prev).allPast.imp A.allPast)) := by
  simpa only [Formula.reflectTime, Formula.reflect_time_next, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] using
      DerivationTree.time_reflection _ ((forwardInvariantOfInduction A.reflectTime).lift hFrame)

/-- Apply forward invariance while retaining all current and persistent assumptions. -/
def forwardInvariant {Γ : Context} {A : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : Γ ⊢[fc] A) (hNow : Γ ⊢[fc] A.imp A.next)
    (hFuture : Γ ⊢[fc] (A.imp A.next).allFuture) : Γ ⊢[fc] A.allFuture :=
  ctxMp (ctxMp (ctxMp (thmIn ((forwardInvariantOfInduction A).lift hFrame)) hInit) hNow) hFuture

/-- Apply past invariance with its current and strict-past one-step guarantees. -/
def pastInvariant {Γ : Context} {A : Formula} (hFrame : FrameClass.ZTime ≤ fc)
    (hInit : Γ ⊢[fc] A) (hNow : Γ ⊢[fc] A.imp A.prev)
    (hPast : Γ ⊢[fc] (A.imp A.prev).allPast) : Γ ⊢[fc] A.allPast :=
  ctxMp (ctxMp (ctxMp (thmIn (pastInvariantOfInduction hFrame A)) hInit) hNow) hPast
end FormalSystem.Theorems.ProofMode
