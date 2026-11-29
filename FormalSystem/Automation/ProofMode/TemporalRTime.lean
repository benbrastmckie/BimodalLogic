/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Frame
import FormalSystem.Automation.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.TemporalRTime
import FormalSystem.Theorems.ProofMode.PlusTemporalRTime

/-!
# Checked temporal tactics at the real-time frame class

Each tactic is goal-directed: it reads its principal formula off the conclusion and leaves the
rule's remaining premises as ordinary goals, dispatched to the TM or TM⁺ rule by the judgment's
own language.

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

/-- Apply a real-time rule whose only data parameter is the principal formula read off the goal. -/
private def applyRealTime (judgment : Judgment) (goal : MVarId) (rule : Name)
    (principal : Expr) (frame : Expr) (sideGoals : List MVarId) : TacticM Unit := do
  let rule ← mkAppOptM rule
    #[some judgment.frame, some judgment.context, some frame, some principal]
  let goals ← goal.apply rule
  replaceMainGoal (sideGoals ++ goals)

/-- CO: the goal's own `G` layer fixes `φ`, leaving the triangle step and the past-universal
claim. -/
private def continuityStep : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let some args ← operatorArgs? judgment.language.formulaType `allFuture 1 judgment.formula
    | throwError "continuity requires a future-universal goal"
  let (frame, sideGoals) ← realTimeGate judgment
  let rule := judgment.language.ruleName
    ``FormalSystem.Theorems.ProofMode.continuity
    ``FormalSystem.PlusLanguage.ProofMode.continuity
  applyRealTime judgment goal rule args[0]! frame sideGoals

/-- PU and its past mirror: the goal's own Until (Since) guard fixes `φ`, leaving the unbounded
segment and the gap. -/
private def gapStep (past : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let operator := if past then `snce else `untl
  let some args ← operatorArgs? judgment.language.formulaType operator 2 judgment.formula
    | throwError "gap reasoning requires the matching Until or Since goal"
  let (frame, sideGoals) ← realTimeGate judgment
  let rule := if past then judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.priorSGapRule
      ``FormalSystem.PlusLanguage.ProofMode.priorSGapRule
    else judgment.language.ruleName
      ``FormalSystem.Theorems.ProofMode.priorUGap
      ``FormalSystem.PlusLanguage.ProofMode.priorUGap
  applyRealTime judgment goal rule args[0]! frame sideGoals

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
  let rule := judgment.language.ruleName
    ``FormalSystem.Theorems.ProofMode.separation
    ``FormalSystem.PlusLanguage.ProofMode.separation
  applyRealTime judgment goal rule principal frame sideGoals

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
