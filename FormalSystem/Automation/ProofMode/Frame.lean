/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode.Rewriting

/-!
# The shared frame-class gate

One policy on local certificates serves every frame-indexed tactic family. A gate goal
`cls ≤ fc` is built against the judgment's own frame index and handed to
`resolveRuleParameters`, which assigns it from an exact local hypothesis when one is in scope,
decides it by `decide` when the tag is concrete, and leaves it pending when the tag is abstract.

`frameGate` classifies the four possible outcomes and emits no diagnostic of its own: every
message belongs to the calling family's gate wrapper, so each family owns its own wording and
no diagnostic site moves when the policy changes. The ZTime gate in
`FormalSystem.Automation.ProofMode.Temporal` is the reference wrapper.
-/

namespace FormalSystem.Automation.ProofMode

open Lean Meta Elab Tactic

/-- The classified outcome of one frame-class gate attempt. -/
inductive FrameGateOutcome where
  /-- The certificate metavariable, with whatever gate goals remain pending. -/
  | resolved (certificate : Expr) (pending : List MVarId)
  /-- The judgment's frame index is still a metavariable, so no gate can be decided. -/
  | undetermined
  /-- Both tags are concrete and the order relation is refuted. -/
  | incompatible
  /-- The resolver failed for some other reason; its original message is carried through. -/
  | opaque (original : String)
  deriving Inhabited

/-- Attempt the gate `cls ≤ judgment.frame` under the single local-certificate policy.

Returns `undetermined` when the judgment's frame index is not yet determined, `incompatible`
when `resolveRuleParameters` refuted a concrete pair, `opaque` with the original message for any
other resolver failure, and `resolved` otherwise. This declaration raises no diagnostic of its own;
classification is the caller's to report. -/
def frameGate (cls : Name) (judgment : Judgment) : TacticM FrameGateOutcome := do
  let type ← mkAppM ``LE.le #[mkConst cls, judgment.frame]
  if (← instantiateMVars type).hasExprMVar then
    return .undetermined
  let gate ← mkFreshExprMVar type
  -- Narrowed from a bare `catch _`: only `resolveRuleParameters`' own frame-class rejection is
  -- classified as a frame-class problem. Anything else -- a `maxRecDepth`, an interrupt, a
  -- `Decidable`-synthesis failure arising for another reason -- is returned as `opaque` with its
  -- original message, so the real cause reaches the caller. The dedicated substring predicate is
  -- outside this module's import closure, so the match is written with `splitOn` instead.
  try
    return .resolved gate (← resolveRuleParameters #[gate])
  catch error =>
    let original ← error.toMessageData.toString
    if (original.splitOn "incompatible concrete frame classes").length > 1 then
      return .incompatible
    else
      return .opaque original

end FormalSystem.Automation.ProofMode
