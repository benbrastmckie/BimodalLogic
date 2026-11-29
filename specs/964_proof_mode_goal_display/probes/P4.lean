import FormalSystem.Automation.ProofMode

/-! Prototype D: compact view with bounded foreign-context marker. -/

namespace Probe

open Lean Meta Elab Tactic FormalSystem.Automation.ProofMode
open FormalSystem.Syntax FormalSystem.ProofSystem

private structure Row where
  name : Name
  formula : Expr
  context : Expr

private def collectRows (judgment : Judgment) : MetaM (Array Row) := do
  let mut rows : Array Row := #[]
  for decl in ← getLCtx do
    if decl.isImplementationDetail then continue
    let some source ← judgment? decl.type | continue
    unless source.language == judgment.language do continue
    unless ← isDefEq source.frame judgment.frame do continue
    rows := rows.push ⟨decl.userName, source.formula, source.context⟩
  return rows

private def memberOf (f : Expr) (fs : Array Expr) : MetaM Bool := do
  for g in fs do
    if ← isDefEq f g then return true
  return false

/-- Formulas of `source` with no defeq match in `target`, de-duplicated. -/
private def obstruction (source target : Expr) : MetaM (Array Expr) := do
  let src ← try contextEntries source catch _ => pure #[]
  let tgt ← try contextEntries target catch _ => pure #[]
  let mut out : Array Expr := #[]
  for f in src do
    let known ← memberOf f tgt
    let dup ← memberOf f out
    unless known || dup do
      out := out.push f
  return out

private def renderView (full : Bool) (goal : MVarId) : MetaM MessageData := goal.withContext do
  let judgment ← requireJudgment goal
  let rows ← collectRows judgment
  let width := rows.foldl (init := 0) fun w r => max w r.name.toString.length
  let pad (n : Name) : String := n.toString ++ "".pushn ' ' (width - n.toString.length)
  let mut parts : Array MessageData := #[]
  for r in rows do
    if ← isDefEq r.context judgment.context then
      parts := parts.push m!"{pad r.name} : {r.formula}"
    else if full then
      parts := parts.push m!"{pad r.name} : {r.formula}  (source {r.context})"
    else
      let obs ← obstruction r.context judgment.context
      parts := parts.push m!"{pad r.name} : {r.formula}  (+{obs.size})"
  return MessageData.joinSep
    (parts.push m!"⊢ {judgment.formula}    (Γ = {judgment.context})").toList Format.line

syntax (name := lstate) "lstate" (" full")? : tactic

elab_rules : tactic
  | `(tactic| lstate) => withMainContext do logInfo (← renderView false (← getMainGoal))
elab_rules : tactic
  | `(tactic| lstate full) => withMainContext do logInfo (← renderView true (← getMainGoal))

end Probe

open Probe FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.Automation.ProofMode

set_option linter.unusedTactic false

/--
info: h1 : A.box
⊢ △A.box    (Γ = [A.box])
-/
#guard_msgs in
example {fc : FrameClass} (A : Formula) : [A.box] ⊢[fc] A.box.always := by
  lstart
  lstate
  ltemporal_intro always using [] keeping [h1] as hk
  lexact hk

/--
info: hA   : A.box  (+1)
hphi : A
⊢ A    (Γ = [A])
-/
#guard_msgs in
example {fc : FrameClass} (A : Formula) : ⊢[fc] A.box.imp A.box := by
  lintro hA
  lmodal_intro necessity using [hA] as hphi
  lstate
  lexact hphi

/--
info: hA   : A.box  (source [A.box])
hphi : A
⊢ A    (Γ = [A])
-/
#guard_msgs in
example {fc : FrameClass} (A : Formula) : ⊢[fc] A.box.imp A.box := by
  lintro hA
  lmodal_intro necessity using [hA] as hphi
  lstate full
  lexact hphi

/-- Abstract-context probe: `contextEntries` cannot enumerate an opaque `Γ`. -/
example {fc : FrameClass} {Γ : Context} (A B : Formula)
    (h : (A :: Γ) ⊢[fc] A) (hg : Γ ⊢[fc] B) : Γ ⊢[fc] B := by
  lstate
  lstate full
  lexact hg
