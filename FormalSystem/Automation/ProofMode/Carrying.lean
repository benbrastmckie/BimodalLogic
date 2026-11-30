/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Meta
import FormalSystem.Theorems.ProofMode.PlusModal
import FormalSystem.Theorems.ProofMode.TemporalZTime
import FormalSystem.Theorems.ProofMode.PlusTemporalZTime

/-!
# Carrying scoped facts into a new scope

Entering a scope with `using` removes one operator from each selected fact. `keeping` instead
carries a fact into the scope intact. A carrying rule is therefore determined by two operators:
the `source` heading the fact and the `target` scope being entered. One source may be carried into
several targets, and one target may accept several sources.

A row with source `S` and target `T` names a rule proving `Γ ⊢ T (S P)` from `Γ ⊢ S P`, in each
language. The scope rule for `T` then removes `T`, so the body holds `S P` again. A `framed` row's
rule takes the `FrameClass.ZTime ≤ fc` certificate before the fact.

| Source | Target | Rule | Frame |
| --- | --- | --- | --- |
| `G` | `G` | `futureKeep`, temporal 4 | every class |
| `G` | `X` | `nextKeep`, temporal 4 at the successor | ZTime |
| `H` | `H` | `pastKeep`, past temporal 4 | every class |
| `H` | `Y` | `prevKeep`, past temporal 4 at the predecessor | ZTime |
| `□` | `□` | `boxKeep`, modal 4 | every class |
| `◇` | `□` | `diamondKeep`, modal 5 | every class |
| `⊡` | `⊡` | `stabKeep`, stability 4 (TM⁺ only) | every class |
| `⟐` | `⊡` | `dstabKeep`, stability 5 (TM⁺ only) | every class |
| `□` | `G` | `boxFutureKeep`, TF | every class |
| `□` | `H` | `boxPastKeep`, the time reflection of TF | every class |
| `□` | `△` | `boxAlwaysKeep`, TR and TF either side of the identity at the present | every class |

Eventuality cases and advance enter the matching universal scope, so they use its target.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic
open FormalSystem.Tactic.FormulaSyntax (Language)

/-- A rule carrying a `source`-headed fact intact into a `target` scope.

One generic rule name per row, never a per-language pair: the rule is proved once over the
bundle `bundle` names, and that bundle is read off the goal's own interface instance. A row whose
bundle the goal's calculus does not supply is skipped — instance or `Option` absence is the
capability test, and no row compares a language. -/
structure CarryRule where
  /-- Operator heading the carried fact. -/
  source : Name
  /-- Universal operator of the scope being entered. -/
  target : Name
  /-- The generic rule, from `Γ ⊢ source P` to `Γ ⊢ target (source P)`. -/
  rule : Name
  /-- Which bundle of the goal's own instances the rule is projected from. -/
  bundle : Name
  /-- Whether the rule takes the `FrameClass.ZTime ≤ fc` certificate before the fact. -/
  framed : Bool
  /-- Whether the rule takes the object context explicitly, before the fact. -/
  explicitContext : Bool := false

/-- The bundle a carrying row names, read off the goal's own instances, or `none` when this
calculus does not supply it. The `stab`/`dstab` rows resolve the SAME generic rules as the
`box` rows at the second necessity bundle, which is why they need no rule of their own. -/
def Judgment.carryBundle? (judgment : Judgment) (bundle : Name) : MetaM (Option Expr) := do
  match bundle with
  | `box => return some (← judgment.modalBox)
  | `stability => judgment.stabilityNecessity?
  | `future => return some (← judgment.temporalField `future)
  | `past => return some (← judgment.temporalField `past)
  | `discreteFuture => judgment.discreteStep? false
  | `discretePast => judgment.discreteStep? true
  | `crossing => return some (← judgment.boxCrossing)
  -- Unreachable from parsed syntax: `bundle` is a literal of `carryRules` below, never user
  -- input, so no `#guard_msgs` test can reach this arm.
  | _ => throwError "unregistered carrying bundle {bundle}"

/-- The carrying rules, at most one for each source and target. -/
def carryRules : Array CarryRule := #[
  { source := `allFuture, target := `allFuture, framed := false, bundle := `future
    rule := ``FormalSystem.Theorems.ProofMode.Temporal.allKeep },
  { source := `allFuture, target := `next, framed := true, bundle := `discreteFuture
    explicitContext := true
    rule := ``FormalSystem.Theorems.ProofMode.Discrete.stepKeep },
  { source := `allPast, target := `allPast, framed := false, bundle := `past
    rule := ``FormalSystem.Theorems.ProofMode.Temporal.allKeep },
  { source := `allPast, target := `prev, framed := true, bundle := `discretePast
    explicitContext := true
    rule := ``FormalSystem.Theorems.ProofMode.Discrete.stepKeep },
  { source := `box, target := `box, framed := false, bundle := `box
    rule := ``FormalSystem.Theorems.ProofMode.Modal.necKeep },
  { source := `diamond, target := `box, framed := false, bundle := `box
    rule := ``FormalSystem.Theorems.ProofMode.Modal.dualKeep },
  { source := `stab, target := `stab, framed := false, bundle := `stability
    rule := ``FormalSystem.Theorems.ProofMode.Modal.necKeep },
  { source := `dstab, target := `stab, framed := false, bundle := `stability
    rule := ``FormalSystem.Theorems.ProofMode.Modal.dualKeep },
  { source := `box, target := `allFuture, framed := false, bundle := `crossing
    explicitContext := true
    rule := ``FormalSystem.Theorems.ProofMode.ModalTemporalBoolean.necIntoFuture },
  { source := `box, target := `allPast, framed := false, bundle := `crossing
    explicitContext := true
    rule := ``FormalSystem.Theorems.ProofMode.ModalTemporalBoolean.necIntoPast },
  { source := `box, target := `always, framed := false, bundle := `crossing
    explicitContext := true
    rule := ``FormalSystem.Theorems.ProofMode.ModalTemporalBoolean.necIntoAlways }]

/-- The carrying rule for a fact's formula at a target scope. -/
def carryRule? (judgment : Judgment) (target : Name) (formula : Expr) :
    MetaM (Option CarryRule) :=
  carryRules.findM? fun row => do
    if row.target != target then return false
    -- The bundle probe precedes the source probe: a row whose bundle this calculus does not
    -- supply has no rule to apply, so it is skipped before the source probe rather than relying
    -- on that probe (which simply returns `none` for an operator the language lacks).
    if (← judgment.carryBundle? row.bundle).isNone then return false
    return (← operatorArgs? judgment.language.formulaType row.source 1 formula).isSome

/-- Elaborate the `keeping` facts and apply the carrying rule of each at the target scope. Framed
rules use the caller's integer-time certificate. -/
def carriedFacts (judgment : Judgment) (target : Name) (terms : Array Syntax)
    (certificate : Option Expr := none) : TacticM (Array Expr) :=
  terms.mapM fun term => do
    let proof ← adaptProof (← elaborateProof term) judgment
    let source ← proofJudgment proof
    if (← instantiateMVars source.formula).hasExprMVar then
      throwError "`keeping` needs a determined formula; supply its arguments explicitly"
    let some row ← carryRule? judgment target source.formula
      | let available ← carryRules.filterM fun row => do
            if row.target != target then return false
            return (← judgment.carryBundle? row.bundle).isSome
        let sources := available.map (operatorSymbol ·.source)
        if sources.isEmpty then
          throwError "no carrying rule enters the {operatorSymbol target} scope"
        throwError "`keeping` carries only {", ".intercalate sources.toList}-scoped facts into the \
          {operatorSymbol target} scope; {source.formula} needs its own preservation rule"
    let some bundle ← judgment.carryBundle? row.bundle
      | throwError "no carrying rule enters the {operatorSymbol target} scope"
    let tail := if row.explicitContext then #[judgment.context, proof] else #[proof]
    unless row.framed do return ← mkAppM row.rule (#[bundle] ++ tail)
    let some certificate := certificate
      | throwError "carrying {operatorSymbol row.source} facts into the {operatorSymbol target} \
          scope requires FrameClass.ZTime ≤ {judgment.frame}"
    mkAppM row.rule (#[bundle, certificate] ++ tail)

end FormalSystem.Automation.ProofMode
