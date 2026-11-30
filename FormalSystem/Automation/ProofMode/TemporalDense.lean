/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Frame
import FormalSystem.Automation.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.TemporalDense
import FormalSystem.Theorems.ProofMode.PlusTemporalDense

/-!
# Checked temporal tactics at the dense frame class

`ldense future` reads `G φ` off the goal and leaves `G G φ`; `ldense past` is its mirror on
`H`. Both apply DN (`LinearityDerived.density`) through the pure rules in
`FormalSystem.Theorems.ProofMode.TemporalDense`, dispatched to the TM or TM⁺ copy by the
judgment's own language.

The dense gate follows the one policy in `FormalSystem.Automation.ProofMode.Frame`: an exact
local `FrameClass.Dense ≤ fc` certificate is reused, a concrete tag is decided, and an abstract
tag with no certificate in scope is left as an ordinary Lean goal ahead of the premise. An
incompatible concrete tag is refused.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

/-- The `FrameClass.Dense ≤ fc` premise of an explicitly requested dense rule, with this
family's own wording on each refusal. -/
def denseGate (judgment : Judgment) : TacticM (Expr × List MVarId) := do
  match ← frameGate ``FormalSystem.ProofSystem.FrameClass.Dense judgment with
  | .undetermined =>
    throwError "dense reasoning requires a determined frame class"
  | .incompatible =>
    throwError "dense reasoning requires FrameClass.Dense ≤ {judgment.frame}"
  -- The append arm is deliberately unpinned, for the same reason the integer-time gate's is: the
  -- guard inside `frameGate` has already rejected an undetermined frame class, so the gate type
  -- is closed by the time `resolveRuleParameters` sees it; `FrameClass` has exactly four
  -- constructors and `Decidable (FrameClass.Dense ≤ ·)` is synthesizable at every one of them, so
  -- `mkDecide`/`whnf` cannot fail here; and a `maxRecDepth` or an interrupt is not reachable from
  -- a test. The branch exists so a future non-decidable tag surfaces its own cause.
  | .opaque original =>
    throwError "dense reasoning requires FrameClass.Dense ≤ {judgment.frame}\n{original}"
  | .resolved gate pending =>
    return (gate, pending)

/-- Apply DN or its past mirror: the goal's own universal layer is doubled as the premise. -/
private def dense (past : Bool) : TacticM Unit := withMainContext do
  let goal ← getMainGoal
  let judgment ← requireJudgment goal
  let operator := if past then `allPast else `allFuture
  let some args ← operatorArgs? judgment.language.formulaType operator 1 judgment.formula
    | throwError "dense reasoning requires the matching universal temporal goal"
  let (frame, sideGoals) ← denseGate judgment
  let some bundle ← judgment.denseStep? past
    | throwError "this calculus has no dense-time data for its \
        {if past then "past" else "future"} direction"
  -- The premise is built from the goal's OWN operator rather than left to `apply`: the generic
  -- rule states it as `t.all (t.all φ)` over the bundle, and a goal left in that form would show
  -- the interface projection where the user wrote the language's own operator.
  let premise ← temporalPremiseGoal judgment
    (← formulaApp judgment.language operator #[judgment.formula])
  let proof ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Dense.allCollapse
    ((← judgment.carrierSlots) ++ #[none, some judgment.frame, none, some bundle, some frame,
      some judgment.context, some args[0]!, some premise])
  finishTemporal goal proof (sideGoals ++ [premise.mvarId!])

/-- Apply dense density (DN), leaving the doubled universal premise. -/
syntax (name := ldense) "ldense" ppSpace colGt ident : tactic

private def denseDirection (kind : Syntax) : TacticM Bool :=
  match kind.getId with
  | `future => pure false
  | `past => pure true
  | _ => throwError "dense reasoning expects `future` or `past`"

elab_rules : tactic
  | `(tactic| ldense $kind:ident) => do dense (← denseDirection kind)

end FormalSystem.Automation.ProofMode
