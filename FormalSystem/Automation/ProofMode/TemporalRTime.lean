/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Frame
import FormalSystem.Automation.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.TemporalRTime

/-!
# Checked temporal tactics at the real-time frame class

Each tactic is goal-directed: it reads its principal formula off the conclusion and leaves the
rule's remaining premises as ordinary goals. The rule applied is the generic one in
`FormalSystem.Theorems.ProofMode.RTime`, projected from the real-time bundle of the goal's OWN
`TemporalRealTime` instance; no language is named and none is compared.

| Command | Goal | Obligations left |
| --- | --- | --- |
| `lcontinuity` | `G φ` | `△(H φ → F H φ)`, `H φ` |
| `luntil gap` | `U(φ, ¬φ ∨ K⁺¬φ)` | `U(φ, ⊤)`, `F ¬φ` |
| `lsince gap` | `S(φ, ¬φ ∨ K⁻¬φ)` | `S(φ, ⊤)`, `P ¬φ` |
| `lseparate` | `K⁺(K⁺φ ∧ K⁻φ)` | `K⁺φ`, `¬K⁺(φ ∧ U(¬φ, φ))` |

The real-time gate follows the one policy in `FormalSystem.Automation.ProofMode.Frame`: an exact
local `FrameClass.RTime ≤ fc` certificate is reused, a concrete tag is decided, and an abstract
tag with no certificate in scope is left as an ordinary Lean goal ahead of the premises. An
incompatible concrete tag is refused.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

/-- The `FrameClass.RTime ≤ fc` premise of an explicitly requested real-time rule, with this
family's own wording on each refusal. -/
def realTimeGate (judgment : Judgment) : TacticM (Expr × List MVarId) := do
  match ← frameGate ``FormalSystem.ProofSystem.FrameClass.RTime judgment with
  | .undetermined =>
    throwError "real-time reasoning requires a determined frame class"
  | .incompatible =>
    throwError "real-time reasoning requires FrameClass.RTime ≤ {judgment.frame}"
  -- The append arm is deliberately unpinned, for the same reason the integer-time and dense gates'
  -- are: the guard inside `frameGate` has already rejected an undetermined frame class, so the
  -- gate type is closed by the time `resolveRuleParameters` sees it; `FrameClass` has exactly four
  -- constructors and `Decidable (FrameClass.RTime ≤ ·)` is synthesizable at every one of them, so
  -- `mkDecide`/`whnf` cannot fail here; and a `maxRecDepth` or an interrupt is not reachable from
  -- a test. The branch exists so a future non-decidable tag surfaces its own cause.
  | .opaque original =>
    throwError "real-time reasoning requires FrameClass.RTime ≤ {judgment.frame}\n{original}"
  | .resolved gate pending =>
    return (gate, pending)

/-- The goal calculus's whole real-time bundle, or this family's own refusal.

A calculus with no real-time data declares no `TemporalRealTime` instance, so this refuses
through instance ABSENCE rather than through a language comparison, and a further calculus that
supplies the instance reaches the same rules with no edit here. -/
private def realTimeBundle (judgment : Judgment) : MetaM Expr := do
  let some bundle ← judgment.rtime?
    | throwError "this calculus has no real-time data"
  return bundle

/-- One direction's real-time gap bundle, or this family's own refusal. -/
private def gapBundle (judgment : Judgment) (past : Bool) : MetaM Expr := do
  let direction := if past then "Since" else "Until"
  let some bundle ← judgment.rtimeStep? past
    | throwError "this calculus has no real-time data for its {direction} operator"
  return bundle

/-- Apply a generic real-time rule to the goal, with both premises built from the goal's OWN
operators rather than left to `apply`.

The rules in `FormalSystem.Theorems.ProofMode.RTime` state their premises over the bundle — as
`t.ev (Sig.neg φ)`, `a.all ...` and so on — and a goal left in that form would show the
interface projection where the user wrote the language's own operator. Building each premise with
`formulaApp` and passing it as a synthetic mvar is what keeps `TemporalRTimeTest.lean`'s
`guard_target =ₛ` fixtures reading in the source language. -/
private def applyRealTime (judgment : Judgment) (goal : MVarId) (rule : Name) (bundle : Expr)
    (frame : Expr) (premises : Array Expr) (sideGoals : List MVarId) : TacticM Unit := do
  let proof ← mkAppM rule (#[bundle, frame, judgment.context] ++ premises)
  finishTemporal goal proof (sideGoals ++ (premises.map (·.mvarId!)).toList)

/-- CO: the goal's own `G` layer fixes `φ`, leaving the triangle step and the past-universal
claim. -/
private def continuityStep : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some args ← operatorArgs? judgment.language.formulaType `allFuture 1 judgment.formula
    | throwError "continuity requires a future-universal goal"
  let (frame, sideGoals) ← realTimeGate judgment
  let bundle ← realTimeBundle judgment
  let principal := args[0]!
  let past ← formulaApp judgment.language `allPast #[principal]
  let hStep ← temporalPremiseGoal judgment (← formulaApp judgment.language `always
    #[← formulaApp judgment.language `imp
        #[past, ← formulaApp judgment.language `someFuture #[past]]])
  let hPast ← temporalPremiseGoal judgment past
  applyRealTime judgment goal ``FormalSystem.Theorems.ProofMode.RTime.continuityRule bundle
    frame #[hStep, hPast] sideGoals

/-- PU and its past mirror: the goal's own Until (Since) guard fixes `φ`, leaving the unbounded
segment and the gap. -/
private def gapStep (past : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let operator := if past then `snce else `untl
  let some args ← operatorArgs? judgment.language.formulaType operator 2 judgment.formula
    | throwError "gap reasoning requires the matching Until or Since goal"
  let (frame, sideGoals) ← realTimeGate judgment
  let bundle ← gapBundle judgment past
  let principal := args[0]!
  let hFact ← temporalPremiseGoal judgment (← formulaApp judgment.language operator
    #[principal, ← formulaApp judgment.language `top #[]])
  let hGap ← temporalPremiseGoal judgment
    (← formulaApp judgment.language (if past then `somePast else `someFuture)
      #[← formulaApp judgment.language `neg #[principal]])
  applyRealTime judgment goal ``FormalSystem.Theorems.ProofMode.RTime.gapRule bundle
    frame #[hFact, hGap] sideGoals

/-- Read `φ` off a `K⁺(K⁺φ ∧ K⁻φ)` conclusion, or report that the goal is not SEP-shaped.

Kept as one `Option`-valued helper rather than three guarded destructures in the elaborator, so
the one refusal the user can reach is one diagnostic site rather than three with one message. -/
private def separationPrincipal (judgment : Judgment) (formula : Expr) : MetaM (Option Expr) := do
  let formulaType := judgment.language.formulaType
  let some outer ← operatorArgs? formulaType `kPlus 1 formula | return none
  let some pair ← operatorArgs? formulaType `and 2 outer[0]! | return none
  let some inner ← operatorArgs? formulaType `kPlus 1 pair[0]! | return none
  return some inner[0]!

/-- SEP: the goal's `K⁺(K⁺φ ∧ K⁻φ)` layering fixes `φ`, leaving the current `K⁺` claim and the
no-last-point premise. -/
private def separationStep : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some principal ← separationPrincipal judgment judgment.formula
    | throwError "separation requires a K⁺-scoped conjunction of K⁺ and K⁻ claims"
  let (frame, sideGoals) ← realTimeGate judgment
  let bundle ← realTimeBundle judgment
  let hNow ← temporalPremiseGoal judgment
    (← formulaApp judgment.language `kPlus #[principal])
  let hNoLast ← temporalPremiseGoal judgment (← formulaApp judgment.language `neg
    #[← formulaApp judgment.language `kPlus
        #[← formulaApp judgment.language `and
            #[principal, ← formulaApp judgment.language `untl
                #[← formulaApp judgment.language `neg #[principal], principal]]]])
  applyRealTime judgment goal ``FormalSystem.Theorems.ProofMode.RTime.separationRule bundle
    frame #[hNow, hNoLast] sideGoals

/-- Apply CO, leaving the triangle step premise and the past-universal claim. -/
syntax (name := lcontinuity) "lcontinuity" : tactic

/-- Apply the Reynolds gap axiom PU, leaving the unbounded segment and the future gap. -/
syntax (name := luntilGap) "luntil" ppSpace &"gap" : tactic

/-- Apply the past mirror of PU, leaving the unbounded segment and the past gap. -/
syntax (name := lsinceGap) "lsince" ppSpace &"gap" : tactic

/-- Apply the Reynolds separation axiom SEP, leaving the `K⁺` claim and the no-last-point
premise. -/
syntax (name := lseparate) "lseparate" : tactic

elab_rules : tactic
  | `(tactic| lcontinuity) => continuityStep
  | `(tactic| luntil gap) => gapStep false
  | `(tactic| lsince gap) => gapStep true
  | `(tactic| lseparate) => separationStep

end FormalSystem.Automation.ProofMode
