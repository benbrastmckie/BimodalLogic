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

/-- A rule carrying a `source`-headed fact intact into a `target` scope. -/
structure CarryRule where
  /-- Operator heading the carried fact. -/
  source : Name
  /-- Universal operator of the scope being entered. -/
  target : Name
  /-- The TM and TM⁺ rules, from `Γ ⊢ source P` to `Γ ⊢ target (source P)`. A `none` TM slot
  marks a TM⁺-only row: the source or target operator does not exist in TM. -/
  rule : Option Name × Name
  /-- Whether the rule takes the `FrameClass.ZTime ≤ fc` certificate before the fact. -/
  framed : Bool

/-- The rule this row supplies for `language`, or `none` when the row is TM⁺-only and the
language is TM. -/
def CarryRule.ruleFor (row : CarryRule) (language : Language) : Option Name :=
  if language == .tm then row.rule.1 else some row.rule.2

/-- The carrying rules, at most one for each source and target. -/
def carryRules : Array CarryRule := #[
  { source := `allFuture, target := `allFuture, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.futureKeep,
      ``FormalSystem.PlusLanguage.ProofMode.futureKeep) },
  { source := `allFuture, target := `next, framed := true
    rule := (some ``FormalSystem.Theorems.ProofMode.nextKeep,
      ``FormalSystem.PlusLanguage.ProofMode.nextKeep) },
  { source := `allPast, target := `allPast, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.pastKeep,
      ``FormalSystem.PlusLanguage.ProofMode.pastKeep) },
  { source := `allPast, target := `prev, framed := true
    rule := (some ``FormalSystem.Theorems.ProofMode.prevKeep,
      ``FormalSystem.PlusLanguage.ProofMode.prevKeep) },
  { source := `box, target := `box, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.boxKeep,
      ``FormalSystem.PlusLanguage.ProofMode.boxKeep) },
  { source := `diamond, target := `box, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.diamondKeep,
      ``FormalSystem.PlusLanguage.ProofMode.diamondKeep) },
  { source := `stab, target := `stab, framed := false
    rule := (none, ``FormalSystem.PlusLanguage.ProofMode.stabKeep) },
  { source := `dstab, target := `stab, framed := false
    rule := (none, ``FormalSystem.PlusLanguage.ProofMode.dstabKeep) },
  { source := `box, target := `allFuture, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.boxFutureKeep,
      ``FormalSystem.PlusLanguage.ProofMode.boxFutureKeep) },
  { source := `box, target := `allPast, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.boxPastKeep,
      ``FormalSystem.PlusLanguage.ProofMode.boxPastKeep) },
  { source := `box, target := `always, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.boxAlwaysKeep,
      ``FormalSystem.PlusLanguage.ProofMode.boxAlwaysKeep) }]

/-- The carrying rule for a fact's formula at a target scope. -/
def carryRule? (judgment : Judgment) (target : Name) (formula : Expr) :
    MetaM (Option CarryRule) :=
  carryRules.findM? fun row => do
    if row.target != target then return false
    -- The language check precedes the source probe: a TM⁺-only row has no rule to apply in TM,
    -- so it is skipped before the source probe rather than relying on that probe (which simply
    -- returns `none` for an operator the language lacks) to rule it out.
    if (row.ruleFor judgment.language).isNone then return false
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
      | let sources := carryRules.filter
            (fun row => row.target == target && (row.ruleFor judgment.language).isSome)
          |>.map (operatorSymbol ·.source)
        if sources.isEmpty then
          throwError "no carrying rule enters the {operatorSymbol target} scope"
        throwError "`keeping` carries only {", ".intercalate sources.toList}-scoped facts into the \
          {operatorSymbol target} scope; {source.formula} needs its own preservation rule"
    let some rule := row.ruleFor judgment.language
      | throwError "no carrying rule enters the {operatorSymbol target} scope"
    unless row.framed do return ← mkAppM rule #[proof]
    let some certificate := certificate
      | throwError "carrying {operatorSymbol row.source} facts into the {operatorSymbol target} \
          scope requires FrameClass.ZTime ≤ {judgment.frame}"
    mkAppM rule #[certificate, proof]

end FormalSystem.Automation.ProofMode
