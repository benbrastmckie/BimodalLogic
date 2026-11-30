/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Meta

/-!
# A compact view of a native derivation goal

Named proof-mode hypotheses are ordinary Lean locals whose types carry their own source object
context, so Lean's goal display prints that context once per hypothesis. `lstate` prints the same
information in one row per hypothesis, eliding a hypothesis's object context exactly when it is
defeq to the goal's and marking a differing one with `(+N)`.

`N` is the number of **distinct** formulas in the hypothesis's source context with no defeq match
in the goal's: exactly the set `Meta.lean`'s `inclusionProof` would have to weaken in, and
therefore the reason `lexact` or `lapply` rejects that hypothesis inside a new scope. Counting is
over distinct formulas because `inclusionProof` proves `List.Subset`, which is insensitive to
repetition; a source context repeating a formula contributes it once.

`lstate full` replaces every `(+N)` with the source context printed verbatim, so nothing the
compact arm elides is out of reach. A context `contextEntries` cannot enumerate — an abstract `Γ`,
or a concrete head over an abstract tail — has no honest count, since the obstructing formulas are
not known to be absent, only not known to be present; such a row falls through to the `full`
rendering rather than printing a `(+0)` that would assert that nothing blocks a hypothesis which
is in fact unusable.

The view is read-only: it assigns no metavariable, builds no derivation term, and raises no
diagnostic of its own, refusing a non-judgment goal through `requireJudgment`. It is opt-in, so no
existing message or generated document changes.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

/-- One rendered row: a judgment-typed local, its conclusion, and its source object context. -/
private structure DisplayRow where
  /-- The local hypothesis's user-facing name. -/
  name : Name
  /-- The object-language conclusion the hypothesis derives. -/
  formula : Expr
  /-- The object context the hypothesis derives that conclusion from. -/
  context : Expr

/--
Every local whose type is a native judgment in the goal's own language and at a frame class defeq
to the goal's. Implementation-detail locals and locals of any other type are skipped, so a row
exists exactly for the hypotheses the proof mode's contextual rules could consume.
-/
private def collectDisplayRows (judgment : Judgment) : MetaM (Array DisplayRow) := do
  let mut rows : Array DisplayRow := #[]
  for decl in ← getLCtx do
    if decl.isImplementationDetail then continue
    let some source ← judgment? decl.type | continue
    unless source.language == judgment.language do continue
    unless ← isDefEq source.frame judgment.frame do continue
    rows := rows.push ⟨decl.userName, source.formula, source.context⟩
  return rows

/-- Whether some entry of `formulas` is defeq to `formula`. -/
private def memberUpToDefEq (formula : Expr) (formulas : Array Expr) : MetaM Bool := do
  for candidate in formulas do
    if ← isDefEq formula candidate then return true
  return false

/--
The distinct formulas of `source` with no defeq match in `target`: the set `inclusionProof` would
have to weaken in to reuse a `source`-context hypothesis at `target`.

This propagates `contextEntries`'s throw on a context it cannot enumerate rather than
substituting the empty array. A caught throw would render `(+0)`, which asserts that nothing
obstructs the hypothesis; on an abstract context that is false, and the caller falls through to
printing the context instead.
-/
private def obstruction (source target : Expr) : MetaM (Array Expr) := do
  let sourceEntries ← contextEntries source
  let targetEntries ← contextEntries target
  let mut out : Array Expr := #[]
  for formula in sourceEntries do
    let known ← memberUpToDefEq formula targetEntries
    let duplicate ← memberUpToDefEq formula out
    unless known || duplicate do
      out := out.push formula
  return out

/--
The compact goal view: one row per judgment-typed local, then the goal row.

A row's object context is elided when it is defeq to the goal's. Otherwise, when `full` is
requested the source context is printed verbatim; when it is not, the obstruction count is printed
as `(+N)`, except on a context that cannot be enumerated, which prints the context verbatim too.
Row names are padded to the widest name so the rows read as a table.
-/
private def renderDisplay (full : Bool) (goal : MVarId) : MetaM MessageData := goal.withContext do
  let judgment ← requireJudgment goal
  let rows ← collectDisplayRows judgment
  let width := rows.foldl (init := 0) fun w row => max w row.name.toString.length
  let pad (name : Name) : String :=
    name.toString ++ "".pushn ' ' (width - name.toString.length)
  let mut parts : Array MessageData := #[]
  for row in rows do
    if ← isDefEq row.context judgment.context then
      parts := parts.push m!"{pad row.name} : {row.formula}"
    else
      let counted ← if full then pure none else
        try pure (some (← obstruction row.context judgment.context))
        catch _ => pure none
      match counted with
      | some obstructing =>
          parts := parts.push m!"{pad row.name} : {row.formula}  (+{obstructing.size})"
      | none =>
          parts := parts.push m!"{pad row.name} : {row.formula}  (source {row.context})"
  return MessageData.joinSep
    (parts.push m!"⊢ {judgment.formula}    (Γ = {judgment.context})").toList Format.line

/--
`lstate` prints a compact view of the current native derivation goal: one row per judgment-typed
local hypothesis, then the goal's own conclusion and object context.

A hypothesis's object context is elided when it is defeq to the goal's, and a differing one is
marked `(+N)`, where `N` counts the distinct formulas that would have to be weakened in — the
reason `lexact` or `lapply` rejects that hypothesis inside the current scope. `lstate full` prints
every differing source context verbatim instead of its count, and a context the elaborator cannot
enumerate is printed verbatim under both arms.

The tactic changes no goal; it only logs the view.
-/
syntax (name := lstate) "lstate" (" full")? : tactic

elab_rules : tactic
  | `(tactic| lstate) => withMainContext do
      logInfo (← renderDisplay false (← getMainGoal))

elab_rules : tactic
  | `(tactic| lstate full) => withMainContext do
      logInfo (← renderDisplay true (← getMainGoal))

-- linter.hashCommand: the `#allow_unused_tactic!` below is the sanctioned registration command for
-- `linter.unusedTactic`, which would otherwise report `'lstate' tactic does nothing` on every use
-- and redden the `--wfail` build; `lstate` is a display tactic and changes no goal by design.
set_option linter.hashCommand false in
#allow_unused_tactic! FormalSystem.Automation.ProofMode.lstate

end FormalSystem.Automation.ProofMode
