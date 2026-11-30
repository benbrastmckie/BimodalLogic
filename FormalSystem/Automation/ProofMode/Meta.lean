/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Tactic.FormulaSyntax
import FormalSystem.Theorems.ProofMode.Instances

/-!
# Shared metaprogramming for native derivation goals

The frontend reads native derivation judgments STRUCTURALLY — a head constant applied to a
frame class, an object context and a conclusion — and constructs checked context inclusions and
derivation terms. Named hypotheses are ordinary Lean locals containing derivation data. Their
source contexts remain part of their types after a scope change.

**Nothing here names a language.** `judgment?` reads the formula type and the derivation family's
head constant off the goal, and the structural rules it needs are resolved from the `Boolean`
instance that goal determines. The two `Language`-keyed pairing functions this module used to
carry — one mapping a language to its derivation type constructor, one mapping a language and a
rule tag to a pair of native constructor names — are gone.

The `isConst` check in `judgment?` is load-bearing: it is what rejects a `FrameClass`-headed
application of a free variable, which the argument-type checks alone would admit.

A language name that reaches a diagnostic is READ OFF THE RESOLVED INSTANCE, never looked up in a
table here, so a further language names itself correctly with no edit to this module.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

export FormalSystem.Tactic.FormulaSyntax
  (formulaApp operatorArgs? rigidOperatorArgs? operatorConst)

open FormalSystem.Tactic.FormulaSyntax (Language)

/-- The frame class, object context, and conclusion of a native derivation goal, together with
the two pieces of data that identify WHICH calculus it belongs to — both read off the goal, not
matched against a list of known languages. -/
structure Judgment where
  /-- The object-language formula type, read off the conclusion. -/
  formulaType : Expr
  /-- The derivation family's head constant, read off the goal. Never compared against a
  compiled-in name: it is used to build the derivation type and to resolve the calculus's own
  interface instance. -/
  derivation : Name
  /-- Source calculus frame-class index. -/
  frame : Expr
  /-- Object-language assumption list. -/
  context : Expr
  /-- Object-language conclusion. -/
  formula : Expr

/-- The source `Language` value of this judgment, derived from the goal's own head constant.

**Transitional, and scheduled for deletion.** Nothing in this module reads it. It exists only so
that the elaborator modules this record rewrites LATER — the rule-resolution elaborators and the
leaf closer — keep compiling against their existing `judgment.language` call sites while the
interface lands underneath them. It is the reduce-then-delete order the plan's D3 fixes, applied
to the elaborator side: the stored `language` field is already gone and the data is already read
off the goal, but the last consumers have not been migrated yet.

Every remaining use of this accessor is a site the following phases remove, and it must not gain
a new one.

**Its fallback is a known transitional wart, recorded rather than hidden.** A goal in a third
calculus now passes the structural reader, and this accessor would report it as TM — the only
calculus whose rule names are the unsuffixed ones. It is kept pure, and therefore total, so that
the accessor's removal is the only change the remaining call sites need; making it fail loudly
here would instead require threading a monad through eight elaborator modules that the next two
phases rewrite anyway. The honest diagnostic for that case is the instance-absence report the
leaf-closer phase introduces, built on `booleanInstance` above, and it supersedes this fallback
rather than patching it. Until then a third-calculus goal fails later, at a rule name that does
not typecheck, instead of here. -/
def Judgment.language (judgment : Judgment) : Language :=
  if judgment.derivation == ``FormalSystem.PlusLanguage.PlusDerivationTree then .plus else .tm

/-- The derivation family as a function expression, for instance resolution. -/
def Judgment.derivationFamily (judgment : Judgment) : MetaM Expr :=
  mkConstWithFreshMVarLevels judgment.derivation

/-- The goal's own `Boolean` interface instance.

This is the single point at which the frontend resolves an instance from the goal. A calculus
with no `Boolean` instance fails HERE, which is what makes an instance-absence diagnostic
possible without any elaborator naming a language. -/
def Judgment.booleanInstance (judgment : Judgment) : MetaM Expr := do
  let family ← judgment.derivationFamily
  let instType ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean
    #[some judgment.formulaType, none, none, some family]
  synthInstance instType

/-- The resolved calculus's own display name, read off its `Boolean` instance.

The ONLY source of a printed language name in the frontend. Each instance supplies its own
`languageName`, so a further language names itself with no edit here. -/
def Judgment.languageName (judgment : Judgment) : MetaM String := do
  let family ← judgment.derivationFamily
  let name ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.languageName
    #[some judgment.formulaType, none, none, some family, none]
  match (← whnf name) with
  | .lit (.strVal s) => return s
  | _ => throwError "the resolved calculus does not supply a usable language name"

/-- Resolve a native constructor of the goal's OWN derivation family.

Used only where the interface carries no corresponding field — the axiom constructor, whose
argument is a language-specific axiom type and which therefore cannot be a generic member. The
name is derived from the goal's head constant rather than selected from a pair, so this names no
language either. -/
def Judgment.nativeRule (judgment : Judgment) (rule : Name) : MetaM Name := do
  let name := judgment.derivation ++ rule
  unless (← getEnv).contains name do
    throwError "this calculus provides no native {rule} constructor"
  return name

/-- The leading `mkAppOptM` slots every generic interface rule shares: the object formula type,
the two signature instances, and the derivation family.

The formula type and the family must be EXPLICIT, and that is the whole reason this helper
exists. `mkAppM` allocates a metavariable for the implicit family and does not solve it from an
argument's type, so instance synthesis is left reading a carrier that is still a metavariable
and the builder fails with `result contains metavariables` (measured). With both supplied, the
two signature instances and the interface instance itself synthesize from the concrete carrier,
which is why they stay `none` here and at every call site.

The slots AFTER these four differ per rule — an interface instance, the frame class, the object
context, then the rule's own formula operands — so each call site spells its own tail out rather
than passing a count this helper would have to guess. -/
def Judgment.carrierSlots (judgment : Judgment) : MetaM (Array (Option Expr)) := do
  return #[some judgment.formulaType, none, none, some (← judgment.derivationFamily)]

/-- The goal calculus's `□` necessity bundle, read off its own `Modal` instance.

A `Necessity` value carries its operator, its closed K distribution and necessitation, and T, 4
and 5 — everything the generic Modal rules take as their first argument. It is read from the
instance the GOAL resolves, so a further language's own bundle arrives here with no edit. -/
def Judgment.modalBox (judgment : Judgment) : MetaM Expr := do
  mkAppOptM ``FormalSystem.Theorems.ProofMode.Modal.box ((← judgment.carrierSlots) ++ #[none])

/-- The goal calculus's SECOND necessity bundle, when it has one.

`Modal.stability` is an `Option`, and that option IS the capability test: `none` means the
calculus has one necessity operator, so a scope or rule naming the second has nothing to
resolve. Returning `none` rather than throwing lets each call site keep its own diagnostic, and
no call site compares a language. -/
def Judgment.stabilityNecessity? (judgment : Judgment) : MetaM (Option Expr) := do
  let projection ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Modal.stability
    ((← judgment.carrierSlots) ++ #[none])
  let bundle ← whnf projection
  unless bundle.getAppFn.constName? == some ``Option.some do return none
  return some (← mkAppM ``FormalSystem.Theorems.ProofMode.Stability.necessity
    #[bundle.getAppArgs.back!])

/-- One operator bundle of the goal calculus's `Temporal` instance, by field name: `` `future ``
and `` `past `` give a `Tense`, `` `reflection `` the reflection bundle. Read off the goal's own
instance, so this names no language either. -/
def Judgment.temporalField (judgment : Judgment) (field : Name) : MetaM Expr := do
  mkAppOptM (``FormalSystem.Theorems.ProofMode.Temporal ++ field)
    ((← judgment.carrierSlots) ++ #[none])

/-- The goal calculus's congruence implication kit at the goal's own frame class, read off its
own `Boolean` instance. `Congruence.Kit` is no longer supplied once per language: `Boolean.kit`
is one definition over `impRefl` and `impTrans`, and this is that definition at the instance the
goal resolves. -/
def Judgment.congruenceKit (judgment : Judgment) : MetaM Expr := do
  mkAppOptM ``FormalSystem.Theorems.ProofMode.Boolean.kit
    ((← judgment.carrierSlots) ++ #[none, some judgment.frame])

/-- One direction's strict bundle — Until or Since — when the calculus has it.

`Temporal.strictFuture`/`strictPast` are `Option`s, and the option IS the capability test: a
calculus with primitive tenses and no strict binary operator supplies `none`, so a position
naming one has nothing to resolve. Returning `none` rather than throwing lets each call site keep
its own diagnostic. -/
def Judgment.strictTense? (judgment : Judgment) (past : Bool) : MetaM (Option Expr) := do
  let field := if past then `strictPast else `strictFuture
  let projection ← mkAppOptM (``FormalSystem.Theorems.ProofMode.Temporal ++ field)
    ((← judgment.carrierSlots) ++ #[none])
  let bundle ← whnf projection
  unless bundle.getAppFn.constName? == some ``Option.some do return none
  return some bundle.getAppArgs.back!

/-- One direction's discrete one-step bundle, read off the calculus's own `TemporalDiscrete`
instance. Instance ABSENCE is the capability test here rather than a `none` field: a calculus
without integer-time data declares no instance, so synthesis fails and this returns `none`. -/
def Judgment.discreteStep? (judgment : Judgment) (past : Bool) : MetaM (Option Expr) := do
  try
    let whole ← mkAppOptM ``FormalSystem.Theorems.ProofMode.TemporalDiscrete.discrete
      ((← judgment.carrierSlots) ++ #[none, none])
    return some (← mkAppM (``FormalSystem.Theorems.ProofMode.Discrete
      ++ (if past then `past else `future)) #[whole])
  catch _ => return none

/-- The goal calculus's whole stability bundle, when it has a second necessity operator.

`stabilityNecessity?` above returns only the inner `Necessity`; a rule naming the bridge from
`□` (`Stability.fromBox`) needs the bundle itself, so both accessors exist and neither names a
language. -/
def Judgment.stability? (judgment : Judgment) : MetaM (Option Expr) := do
  let projection ← mkAppOptM ``FormalSystem.Theorems.ProofMode.Modal.stability
    ((← judgment.carrierSlots) ++ #[none])
  let bundle ← whnf projection
  unless bundle.getAppFn.constName? == some ``Option.some do return none
  return some bundle.getAppArgs.back!

/-- The goal calculus's `□`-into-temporal-scope crossing, read off its own
`ModalTemporalBoolean` instance. -/
def Judgment.boxCrossing (judgment : Judgment) : MetaM Expr := do
  mkAppOptM ``FormalSystem.Theorems.ProofMode.ModalTemporalBoolean.boxCrossing
    ((← judgment.carrierSlots) ++ #[none])

/-- One direction's dense-time bundle, read off the calculus's own `TemporalDense` instance.
Instance ABSENCE is the capability test: a calculus with no dense-time data declares no instance,
so synthesis fails and this returns `none`. -/
def Judgment.denseStep? (judgment : Judgment) (past : Bool) : MetaM (Option Expr) := do
  try
    return some (← mkAppOptM (``FormalSystem.Theorems.ProofMode.TemporalDense
      ++ (if past then `past else `future)) ((← judgment.carrierSlots) ++ #[none, none]))
  catch _ => return none

/-- Whether the goal's calculus has the reflective propositional leaf-closer capability.

Instance ABSENCE is the capability test, and the catch is what makes it a reportable refusal:
a calculus with no `PropositionalClosure` instance fails synthesis, this returns `none`, and
`lclose` names the goal's own calculus through its `Boolean` instance rather than comparing a
language tag. The raw `synthInstance` error is never leaked.

Resolution hangs off the same carrier slots as every other goal-derived instance lookup, so it
does not depend on a native-constructor lookup failing — under the goal-derived structural-step
route those constructors resolve no instance at all and would never fail for a calculus that
merely lacks this capability. -/
def Judgment.propositionalClosure? (judgment : Judgment) : MetaM (Option Expr) := do
  try
    return some (← mkAppOptM ``FormalSystem.Theorems.ProofMode.PropositionalClosure.tautology
      ((← judgment.carrierSlots) ++ #[none]))
  catch _ => return none

/-- One of the four linearity case rules, read off the calculus's own `TemporalLinear` instance.

The field IS the rule, not a disjunction schema it is projected from: each calculus's instance
cites its own existing declaration verbatim, and that body is where its source's disjunct order
and association are absorbed. Instance ABSENCE is the capability test -- a calculus whose time
order is not linear declares no instance, so synthesis fails and this returns `none`. -/
def Judgment.linearCases? (judgment : Judgment) (field : Name) : MetaM (Option Expr) := do
  try
    return some (← mkAppOptM (``FormalSystem.Theorems.ProofMode.TemporalLinear ++ field)
      ((← judgment.carrierSlots) ++ #[none, none]))
  catch _ => return none

/-- The goal calculus's whole real-time bundle, read off its own `TemporalRealTime` instance.

Instance ABSENCE is the capability test, as for `TemporalDense`: a calculus with no real-time
data declares no instance, so synthesis fails and this returns `none`. Three instance slots are
left open rather than two, because `TemporalRealTime` takes the `TemporalAlways` instance as a
parameter alongside `Temporal` — the `RTime` bundle is indexed by `△`. -/
def Judgment.rtime? (judgment : Judgment) : MetaM (Option Expr) := do
  try
    return some (← mkAppOptM ``FormalSystem.Theorems.ProofMode.TemporalRealTime.rtime
      ((← judgment.carrierSlots) ++ #[none, none, none]))
  catch _ => return none

/-- One direction's real-time gap bundle, projected from the whole bundle above. The gap
principle is the one real-time principle that IS direction-symmetric, so it is the only one with
a per-direction form. -/
def Judgment.rtimeStep? (judgment : Judgment) (past : Bool) : MetaM (Option Expr) := do
  let some whole ← judgment.rtime? | return none
  try
    return some (← mkAppM (``FormalSystem.Theorems.ProofMode.RTime
      ++ (if past then `past else `future)) #[whole])
  catch _ => return none

/-- The goal calculus's `△`/`▽` bundle, read off its own `TemporalAlways` instance.

A separate accessor from `temporalField` because `always` is no longer a `Temporal` field: it
sits in the sibling capability class, whose synthesis leaves BOTH the `Temporal` parameter and
the `TemporalAlways` instance itself to be found from the formula type and the derivation
family. A calculus with the two tense halves but no `△`/`▽` therefore fails to resolve here
rather than resolving a `none`. -/
def Judgment.alwaysBundle (judgment : Judgment) : MetaM Expr := do
  mkAppOptM ``FormalSystem.Theorems.ProofMode.TemporalAlways.always
    ((← judgment.carrierSlots) ++ #[none, none])

/-- Read a native derivation judgment without inspecting any derivation value.

Structural: a head CONSTANT applied to exactly three arguments whose types are `FrameClass`,
`List L` and `L`. No language is named and none is matched. The `constName?` check is what
rejects a `FrameClass`-headed application of a free variable; the argument-type checks alone
would admit one. -/
def judgment? (type : Expr) : MetaM (Option Judgment) := do
  let type ← whnf type
  let some head := type.getAppFn.constName? | return none
  let args := type.getAppArgs
  if args.size != 3 then return none
  let frameClass := mkConst ``FormalSystem.ProofSystem.FrameClass
  unless ← isDefEq (← inferType args[0]!) frameClass do return none
  let formulaType ← inferType args[2]!
  unless ← isDefEq (← inferType args[1]!) (mkApp (mkConst ``List [Level.zero]) formulaType) do
    return none
  return some ⟨formulaType, head, args[0]!, args[1]!, args[2]!⟩

/-- Read the judgment carried by an elaborated native proof. -/
def proofJudgment (proof : Expr) : MetaM Judgment := do
  let some judgment ← judgment? (← inferType proof)
    | throwError "expected a native derivation"
  return judgment

/-- User-facing symbol of a registered unary operator. -/
def operatorSymbol : Name → String
  | `allFuture => "G"
  | `allPast => "H"
  | `box => "□"
  | `diamond => "◇"
  | `stab => "⊡"
  | `dstab => "⟐"
  | `next => "X"
  | `prev => "Y"
  | `always => "△"
  | `sometimes => "▽"
  | operator => operator.toString

/-- Collect explicit telescope parameters and implicit holes inserted by term elaboration. -/
def proofParameters (proof : Expr) (parameters : Array Expr) : MetaM (Array Expr) := do
  let mut result := parameters
  for mvarId in ← getMVars (mkAppN proof parameters) do
    let argument := mkMVar mvarId
    if !result.contains argument then result := result.push argument
  return result

/-- Require a native derivation goal.

The message names no language, and cannot: there is no judgment to read one off. That is exactly
why this one diagnostic changed when the name pair went away — it is the single site where the
frontend had nothing to derive a name from and so had enumerated both. -/
def requireJudgment (goal : MVarId) : MetaM Judgment := do
  let some judgment ← judgment? (← goal.getType)
    | throwError "expected a native derivation goal"
  return judgment

/-- Construct a native derivation type with a new context and conclusion. -/
def derivationType (judgment : Judgment) (context formula : Expr) : MetaM Expr :=
  mkAppM judgment.derivation #[judgment.frame, context, formula]

/-- Enumerate a concrete assumption list; abstract tails require explicit proof terms. -/
partial def contextEntries (context : Expr) : MetaM (Array Expr) := do
  let context ← whnf context
  match context.getAppFn.constName? with
  | some ``List.nil => return #[]
  | some ``List.cons =>
    let args := context.getAppArgs
    return #[args[1]!] ++ (← contextEntries args[2]!)
  | _ => throwError "cannot enumerate this object context; supply an explicit derivation"

/-- Construct a formula list at a given object formula type.

The type is passed as an EXPRESSION, read off the goal by the caller, rather than looked up from
a language value. -/
def contextExpr (type : Expr) (formulas : Array Expr) : MetaM Expr := do
  let mut result ← mkAppOptM ``List.nil #[some type]
  for formula in formulas.reverse do
    result ← mkAppM ``List.cons #[formula, result]
  return result

/-- Construct a membership proof by inspecting the assumption list, not a derivation. -/
private partial def membershipProof (formula context : Expr) : MetaM Expr := do
  let context ← whnf context
  if context.getAppFn.constName? != some ``List.cons then
    throwError "the required formula is absent from the current object context"
  let args := context.getAppArgs
  if ← isDefEq formula args[1]! then
    return ← mkAppOptM ``List.mem_cons_self #[none, some formula, some args[2]!]
  let tail ← membershipProof formula args[2]!
  mkAppM ``List.mem_cons_of_mem #[args[1]!, tail]

/-- Prove source-context inclusion, rejecting facts unavailable after a scope change. -/
private partial def inclusionProof (source target : Expr) : MetaM Expr := do
  if ← isDefEq source target then
    return ← mkAppM ``FormalSystem.Theorems.ProofMode.context_refl #[target]
  let source ← whnf source
  match source.getAppFn.constName? with
  | some ``List.nil => mkAppM ``FormalSystem.Theorems.ProofMode.context_nil #[target]
  | some ``List.cons =>
    let args := source.getAppArgs
    let head ← membershipProof args[1]! target
    let tail ← inclusionProof args[2]! target
    mkAppM ``FormalSystem.Theorems.ProofMode.context_cons #[head, tail]
  | _ =>
    let target ← whnf target
    if target.getAppFn.constName? == some ``List.cons then
      let args := target.getAppArgs
      let rest ← inclusionProof source args[2]!
      return ← mkAppM ``FormalSystem.Theorems.ProofMode.context_weaken_head #[args[1]!, rest]
    throwError "source object context is not available here; supply context correspondence"

/-- Adapt an existing proof using only frame lifting and checked context weakening. -/
def adaptProof (proof : Expr) (target : Judgment) : MetaM Expr := do
  let some source ← judgment? (← inferType proof)
    | throwError "expected a native derivation, not a semantic fact or a validity proof"
  unless source.derivation == target.derivation do
    throwError "different object languages; supply an explicit derivation embedding"
  let mut proof := proof
  unless ← isDefEq source.frame target.frame do
    if ← isDefEq source.frame (mkConst ``FormalSystem.ProofSystem.FrameClass.Base) then
      let le ← mkAppM ``FormalSystem.ProofSystem.FrameClass.base_le #[target.frame]
      proof ← mkAppM (← target.nativeRule `lift) #[le, proof]
    else
      throwError "different frame classes; supply an explicitly lifted derivation"
  unless ← isDefEq source.context target.context do
    let inclusion ← inclusionProof source.context target.context
    proof ← mkAppM (← target.nativeRule `weakening)
      #[source.context, target.context, source.formula, proof, inclusion]
  return proof

/-- Construct the assumption derivation at the current object context. -/
def assumptionProof (judgment : Judgment) (formula : Expr) : MetaM Expr := do
  let member ← membershipProof formula judgment.context
  mkAppOptM (← judgment.nativeRule `assumption)
    #[some judgment.frame, some judgment.context, some formula, some member]

/-- Add a user-facing name for existing derivation data. -/
def nameProof (goal : MVarId) (name : Name) (proof : Expr) : MetaM MVarId := do
  let (_, goal) ← goal.note name proof
  return goal

/-- Elaborate a proof term in the current Lean context. -/
def elaborateProof (term : Syntax) : TacticM Expr :=
  Term.withoutErrToSorry (Term.elabTerm term none)

/-- Apply the goal's own native modus-ponens constructor to two derivations.

The constructor is resolved from the goal's derivation family rather than selected from a name
pair, so this names no language. It is a native introduction form of the derivation relation, not
an interface member: routing it through an instance projection would charge every rule that
reaches it the whole instance's axiom profile, which the pinned axiom audit measures. -/
def modusPonens (judgment : Judgment) (implication premise : Expr) : MetaM Expr := do
  let some args ← operatorArgs? judgment.formulaType `imp 2
      (← proofJudgment implication).formula
    | throwError "expected an object-language implication"
  mkAppM (← judgment.nativeRule `modus_ponens)
    #[judgment.context, args[0]!, args[1]!, implication, premise]

end FormalSystem.Automation.ProofMode
