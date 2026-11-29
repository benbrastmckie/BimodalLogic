import FormalSystem.Automation.ProofMode
import FormalSystem.Theorems.Perpetuity

namespace Probe

open Lean Meta Elab Tactic FormalSystem.Automation.ProofMode
open FormalSystem.Syntax FormalSystem.ProofSystem

private structure Row where
  name : Name
  formula : Expr
  context : Expr

/-- Rows in local-context order, with the goal's own context recorded. -/
private def collectRows (judgment : Judgment) : MetaM (Array Row) := do
  let mut rows : Array Row := #[]
  for decl in ← getLCtx do
    if decl.isImplementationDetail then continue
    let some source ← judgment? decl.type | continue
    unless source.language == judgment.language do continue
    unless ← isDefEq source.frame judgment.frame do continue
    rows := rows.push ⟨decl.userName, source.formula, source.context⟩
  return rows

/-- Variant A: per-row foreign marker carrying the row's own context. -/
private def renderA (goal : MVarId) : MetaM MessageData := goal.withContext do
  let judgment ← requireJudgment goal
  let rows ← collectRows judgment
  let width := rows.foldl (init := 0) fun w r => max w r.name.toString.length
  let pad (n : Name) : String := n.toString ++ "".pushn ' ' (width - n.toString.length)
  let mut parts : Array MessageData := #[]
  for r in rows do
    let body := m!"{pad r.name} : {r.formula}"
    parts := parts.push <|
      if ← isDefEq r.context judgment.context then body else body ++ m!"    (in {r.context})"
  return MessageData.joinSep
    (parts.push m!"⊢ {judgment.formula}    (Γ = {judgment.context})").toList Format.line

/-- Variant B: group by context class; print each foreign class's context once. -/
private def renderB (goal : MVarId) : MetaM MessageData := goal.withContext do
  let judgment ← requireJudgment goal
  let rows ← collectRows judgment
  let width := rows.foldl (init := 0) fun w r => max w r.name.toString.length
  let pad (n : Name) : String := n.toString ++ "".pushn ' ' (width - n.toString.length)
  -- classes: representative context, member rows
  let mut classes : Array (Expr × Array Row) := #[]
  for r in rows do
    let mut placed := false
    for i in [:classes.size] do
      if !placed && (← isDefEq classes[i]!.1 r.context) then
        classes := classes.set! i (classes[i]!.1, classes[i]!.2.push r)
        placed := true
    if !placed then classes := classes.push (r.context, #[r])
  let mut parts : Array MessageData := #[]
  -- the goal's own class first, context elided
  for (ctx, members) in classes do
    if ← isDefEq ctx judgment.context then
      for r in members do parts := parts.push m!"{pad r.name} : {r.formula}"
  for (ctx, members) in classes do
    unless ← isDefEq ctx judgment.context do
      parts := parts.push m!"-- not available here; source context {ctx}"
      for r in members do parts := parts.push m!"{pad r.name} : {r.formula}"
  return MessageData.joinSep
    (parts.push m!"⊢ {judgment.formula}    (Γ = {judgment.context})").toList Format.line

syntax (name := lstateA) "lstateA" : tactic
syntax (name := lstateB) "lstateB" : tactic

elab_rules : tactic
  | `(tactic| lstateA) => withMainContext do logInfo (← renderA (← getMainGoal))
elab_rules : tactic
  | `(tactic| lstateB) => withMainContext do logInfo (← renderB (← getMainGoal))

end Probe

open Probe FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.Automation.ProofMode

set_option linter.unusedTactic false in
noncomputable example {fc : FrameClass} (φ : Formula) :
    ⊢[fc] φ.box.sometimes.imp φ.always.box := by
  lintro h
  lhave hchain : (φ.always.box).neg.imp (φ.box.sometimes).neg
  · lintro hn
    lintro hs
    lapply hs
    lhave hd : φ.neg.sometimes.diamond
    · lintro hb
      lapply hn
      lmodal_intro necessity using [hb] as hb
      lhave hinner : φ.neg.neg.always
      · lclose
      · ltemporal_intro always using [hinner] keeping [] as hnn
        lclose
    · lhave hp5 : φ.neg.diamond.always
      · lhave hdia : φ.neg.diamond
        · lintro hbox
          lapply hd
          lmodal_intro necessity using [] keeping [hbox] as hb
          lintro hnot
          lapply hnot
          ltemporal_intro always using [] keeping [hb] as hk
          lmodal_use hk
        · lhave hbx : φ.neg.diamond.box
          · lmodal_intro necessity using [] keeping [hdia] as hk
            lexact hk
          · ltemporal_intro always using [] keeping [hbx] as hk
            lmodal_use hk
      · ltemporal_intro always using [hp5] keeping [] as hd2
        lintro hbx
        lapply hd2
        lmodal_intro necessity using [hbx] as hp
        lstateA
        lstateB
        lclose
  · lclose
