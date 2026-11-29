import FormalSystem.Automation.ProofMode

/-! Prototype probe: compact proof-mode goal view. -/

namespace FormalSystem.Automation.ProofMode.Probe

open Lean Meta Elab Tactic FormalSystem.Automation.ProofMode
open FormalSystem.Syntax FormalSystem.ProofSystem

/-- One rendered hypothesis row. -/
private structure Row where
  name : Name
  formula : Expr
  foreign : Option Expr

private def collectRows (goal : MVarId) (judgment : Judgment) : MetaM (Array Row) := do
  let mut rows : Array Row := #[]
  for decl in ← getLCtx do
    if decl.isImplementationDetail then continue
    let some source ← judgment? decl.type | continue
    unless source.language == judgment.language do continue
    unless ← isDefEq source.frame judgment.frame do continue
    if ← isDefEq source.context judgment.context then
      rows := rows.push ⟨decl.userName, source.formula, none⟩
    else
      rows := rows.push ⟨decl.userName, source.formula, some source.context⟩
  return rows

private def renderView (goal : MVarId) : MetaM MessageData := goal.withContext do
  let judgment ← requireJudgment goal
  let rows ← collectRows goal judgment
  let width := rows.foldl (init := 0) fun w r => max w r.name.toString.length
  let pad (n : Name) : String :=
    let s := n.toString
    s ++ "".pushn ' ' (width - s.length)
  let mut parts : Array MessageData := #[]
  for r in rows do
    let body := m!"{pad r.name} : {r.formula}"
    parts := parts.push <| match r.foreign with
      | none => body
      | some ctx => body ++ m!"    (in {ctx})"
  let goalLine := m!"⊢ {judgment.formula}    (Γ = {judgment.context}, fc = {judgment.frame})"
  return MessageData.joinSep (parts.push goalLine).toList Format.line

/-- Show the current native derivation goal compactly. -/
syntax (name := lstate) "lstate" : tactic

elab_rules : tactic
  | `(tactic| lstate) => withMainContext do
    logInfo (← renderView (← getMainGoal))

end FormalSystem.Automation.ProofMode.Probe
