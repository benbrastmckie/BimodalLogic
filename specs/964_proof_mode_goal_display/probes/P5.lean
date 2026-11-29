import FormalSystem.Automation.ProofMode
import Mathlib.Tactic.Linter.UnusedTacticExtension

/-! Probe: does the linter collision have a sanctioned fix? -/

namespace Probe

open Lean Meta Elab Tactic FormalSystem.Automation.ProofMode
open FormalSystem.Syntax FormalSystem.ProofSystem

private def renderView (goal : MVarId) : MetaM MessageData := goal.withContext do
  let judgment ← requireJudgment goal
  return m!"⊢ {judgment.formula}    (Γ = {judgment.context})"

syntax (name := lstate) "lstate" : tactic

elab_rules : tactic
  | `(tactic| lstate) => withMainContext do logInfo (← renderView (← getMainGoal))

end Probe

set_option linter.hashCommand false in
#allow_unused_tactic! Probe.lstate

open Probe FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.Automation.ProofMode

set_option linter.unusedTactic true
set_option linter.hashCommand true

/--
info: ⊢ A    (Γ = [A])
-/
#guard_msgs in
example {fc : FrameClass} (A : Formula) : ⊢[fc] A.box.imp A.box := by
  lintro hA
  lmodal_intro necessity using [hA] as hphi
  lstate
  lexact hphi
