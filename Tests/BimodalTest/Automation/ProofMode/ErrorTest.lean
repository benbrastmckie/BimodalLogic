/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# Diagnostic message coverage for the derivation proof mode

Every fixture here pins one `throwError` site's message with `#guard_msgs`, so a reworded or
broken diagnostic fails the build instead of drifting silently. The sibling files under
`ProofMode/` pin the messages their own acceptance examples happen to reach; this file exists to
reach the rest, and to re-pin the handful whose message is shared by several sites and so cannot
be credited to any one of them by text alone.

## The `@site` tag convention

A fixture is bound to the site it covers by a tag comment on the line immediately above its
`#guard_msgs`:

```
-- @site: Boolean.lean#start#1
/-- error: lstart expected 1 hypothesis names -/
#guard_msgs in
example : [A] ⊢[fc] A := by
  lstart h1 h2
```

The three tag fields are the source file's basename, the enclosing declaration, and the 1-based
index of the site within that declaration in source order. Together they name exactly one site,
which is what lets a fixture carry credit for a message several sites share.

`scripts/check-proof-mode-error-coverage.sh` reads the tags, resolves each against its
enumeration of the live source, and asserts the pinned message still matches what the site
throws. `scripts/proof-mode-error-coverage-manifest.txt` carries the per-site record the check
validates against, including the sites that are deliberately unpinned and why. A new `throwError`
site in `FormalSystem/Automation/ProofMode/` adds its row there and its fixture here in the same
change; the check fails on it otherwise.

A fixture's `example` body is expected to FAIL elaboration -- that failure, and its exact
message, is the assertion. Nothing in this file proves a theorem.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.ErrorTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

/-! ## Named propositional steps (`Boolean.lean`) -/

-- @site: Boolean.lean#start#1
/-- error: lstart expected 1 hypothesis names -/
#guard_msgs in
example : [A] ⊢[fc] A := by
  lstart h1 h2

-- @site: Boolean.lean#introduce#1
/-- error: lintro expected an object-language implication -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lintro h

-- @site: Boolean.lean#exactProof#1
/-- error: the derivation does not prove the current object-language conclusion -/
#guard_msgs in
example (h : Γ ⊢[fc] B) : Γ ⊢[fc] A := by
  lexact h

-- @site: Boolean.lean#applyDerivationProof#1
/-- error: lapply expected a derivation-producing theorem -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lapply trivial

/-- An instance of the `prop_s` schema over named atoms. Applied to distinct atom locals its
conclusion carries no metavariable, so `lapply`'s implication-chain walk cannot unify its leaf
with an unrelated goal; the schema left over `Formula` variables would unify on the first leaf it
reached and report a match instead. -/
private def atomWeakening (p q : Atom) :
    ⊢[fc] (Formula.atom p).imp ((Formula.atom q).imp (Formula.atom p)) :=
  .axiom [] _ (.prop_s (Formula.atom p) (Formula.atom q)) (FrameClass.base_le fc)

-- @site: Boolean.lean#applyDerivationProof#2
/-- error: lapply conclusion does not match the goal -/
#guard_msgs in
example (p q r : Atom) : Γ ⊢[fc] Formula.atom r := by
  lapply (atomWeakening p q)

/-- A left-nested implication spine deeper than `lapply`'s 64-step chain limit. -/
private def deepSpine (p q : Atom) : Nat → Formula
  | 0 => Formula.atom p
  | n + 1 => (Formula.atom q).imp (deepSpine p q n)

/-- `prop_s` instantiated so that its conclusion carries `deepSpine _ _ 70` on the right, putting
the first non-implication leaf past the chain limit. -/
private def deepWeakening (p q r : Atom) :
    ⊢[fc] (deepSpine p q 70).imp ((Formula.atom r).imp (deepSpine p q 70)) :=
  .axiom [] _ (.prop_s (deepSpine p q 70) (Formula.atom r)) (FrameClass.base_le fc)

-- @site: Boolean.lean#applyDerivationProof#3
/-- error: lapply exceeded the implication-chain limit -/
#guard_msgs in
example (p q r s : Atom) : Γ ⊢[fc] Formula.atom s := by
  lapply (deepWeakening p q r)

-- @site: Boolean.lean#splitConjunction#1
/-- error: lsplit expected an object-language conjunction -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lsplit

-- @site: Boolean.lean#haveProof#1
/-- error: the supplied derivation does not prove the intermediate assertion -/
#guard_msgs in
example (h : Γ ⊢[fc] B) : Γ ⊢[fc] A := by
  lhave x : A.neg := h

-- A `▽` fact unifies as a disjunction only because `A ⋁ B` is `(¬A) → B` and `▽A` is
-- `(△¬A) → ⊥`: the match needs `B := ⊥`, so the two branches it would open are a restatement of
-- the fact and a literal `⊥`. The refusal names `lsometimes cases`, the sanctioned elimination.
-- @site: Boolean.lean#refuseDegenerateCases#1
/--
error: lcases will not open the degenerate branches of this fact: its disjunctive reading has ⊥ on one side. Eliminate a ▽ fact with lsometimes cases, and a double negation through the double-negation rules
-/
#guard_msgs in
example (h : Γ ⊢[fc] A.sometimes) : Γ ⊢[fc] B := by
  lcases h as x y

-- @site: Boolean.lean#casesProof#2
/-- error: lcases expected an object conjunction or disjunction -/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] B := by
  lcases h as x y

-- `nameProof` goes through `MVarId.note`, which shadows an existing local with no diagnostic, so
-- a pattern repeating a name would leave the earlier binding unreachable and silently so.
-- @site: Boolean.lean#checkDistinctPatternNames#1
/--
error: the pattern binds x more than once; a repeated name silently shadows its earlier binding, so give every position its own name or write _
-/
#guard_msgs in
example (h : Γ ⊢[fc] A.and B) : Γ ⊢[fc] A := by
  lcases h as ⟨x, x⟩

-- A tuple asserts a conjunction at its position. `⟨a⟩` and `(a)` need no site of their own: both
-- are parse errors by construction, measured as "unexpected token '⟩'; expected ','" and
-- "unexpected token ')'; expected '|'", so neither reaches this layer.
-- @site: Boolean.lean#conjunctionArgs#1
/--
error: the pattern ⟨hA, hB⟩ expects an object conjunction at this position, but the fact is A
-/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] B := by
  lcases h as ⟨hA, hB⟩

-- @site: Boolean.lean#disjunctionArgs#1
/--
error: the pattern (hA | hB) expects an object disjunction at this position, but the fact is A
-/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] B := by
  lcases h as (hA | hB)

-- @site: Boolean.lean#introduceDisjunction#1
/-- error: expected an object disjunction -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lleft

/-! ## Propositional leaf closing (`Close.lean`) -/

-- The TM⁺ refusal is reached on a `PlusDerivationTree` goal, through instance ABSENCE: TM⁺
-- declares no `PropositionalClosure` instance, so synthesis fails before any reflection is
-- attempted and `lclose` catches that failure. The message is byte-identical to the one the
-- superseded `judgment.language == Language.tm` guard produced, but its "TM⁺" is now read off the
-- goal's own `Boolean` instance rather than compiled in -- which is what this fixture pins, since
-- a raw `synthInstance` error would read nothing like it.

-- @site: Close.lean#closeLeaf#1
/-- error: lclose closes TM goals only; this goal is a TM⁺ derivation, which has no propositional closer yet -/
#guard_msgs in
example (P : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc [] (P.imp P) := by
  lclose

-- The leaf guard refuses before any `PropForm.isTaut` reduction is attempted, so a 16-leaf
-- fixture costs nothing: the kernel is never asked to decide it.

-- @site: Close.lean#closeLeaf#2
/-- error: lclose refuses a leaf with 16 distinct opaque subformulas: the kernel decision is exponential and the limit is 15 -/
#guard_msgs in
example (f1 f2 f3 f4 f5 f6 f7 f8 f9 f10 f11 f12 f13 f14 f15 f16 : Formula) :
    ([] : Context) ⊢[fc] f1.imp (f2.imp (f3.imp (f4.imp (f5.imp (f6.imp (f7.imp (f8.imp
      (f9.imp (f10.imp (f11.imp (f12.imp (f13.imp (f14.imp (f15.imp f16)))))))))))))) := by
  lclose

-- @site: Close.lean#closeLeaf#3
/-- error: lclose cannot close this leaf: its propositional skeleton is not a tautology, so no propositional closer applies -/
#guard_msgs in
example : [A] ⊢[fc] B := by
  lclose

/-! ## Rewrite-schema registration (`RuleRegistry.lean`) -/

/-- Not a derivation at all: `register_lrewrite` must reject it on the return type. -/
private theorem notADerivation : True := trivial

-- @site: RuleRegistry.lean#validateRewriteDeclaration#1
/-- error: rewrite declaration must return a native derivation -/
#guard_msgs in
register_lrewrite notADerivation

/-- A derivation whose logical context is non-empty: admissible as a derivation, inadmissible as
a registered rewrite schema, which must hold in every context. -/
private def contextBoundSchema (X : Formula) : [X] ⊢[fc] X :=
  .assumption [X] X (by simp)

-- @site: RuleRegistry.lean#validateRewriteDeclaration#2
/-- error: registered rewrite schemas must have an empty logical context -/
#guard_msgs in
register_lrewrite contextBoundSchema

/-! ## Re-pins for messages several sites share

Each message below is thrown at more than one in-scope site, so no untagged expectation can
credit any single one of them: a check that inferred the mapping from message text alone would
hand one test's credit to three different sites. The tags above each fixture record which site
it actually reaches, established by the syntax form the fixture uses.
-/

-- `ltemporal_intro`'s direction is parsed as an `ident`, not as a `&"future"`/`&"past"` keyword,
-- so the fallback arm is reachable in all three of its parsers. Which one a fixture reaches is
-- fixed by whether `keeping` is present, and by the tactic name.

-- @site: Modal.lean#elab_rules#3
/-- error: expected `future` or `past` -/
#guard_msgs in
example (h : [A.allPast] ⊢ A.allPast) : [A.allPast] ⊢ A.allFuture := by
  ltemporal_intro sideways

-- The `lsometimes` family: the introduction direction is an `ident`, so a direction outside the
-- three accepted keywords is rejected by the elaborator rather than the parser.
-- @site: Temporal.lean#sometimesDirection#1
/-- error: expected `past`, `present` or `future` -/
#guard_msgs in
example : [A] ⊢ A.sometimes := by
  lstart hA
  lsometimes sideways using hA

-- Introduction needs a `▽` goal: the rule it applies concludes one.
-- @site: Temporal.lean#sometimesIntroduce#1
/-- error: lsometimes requires a ▽ goal -/
#guard_msgs in
example : [A] ⊢ A := by
  lstart hA
  lsometimes present using hA

-- Elimination needs a `▽` fact. A bare current fact is not one.
-- @site: Temporal.lean#sometimesEliminate#1
/-- error: lsometimes cases requires a ▽ fact -/
#guard_msgs in
example : [A] ⊢ A := by
  lstart hA
  lsometimes cases hA as h1 h2 h3

-- The elimination always opens exactly three body goals, so exactly three names are required.
-- @site: Temporal.lean#sometimesEliminate#2
/-- error: expected three body assumption names (past, present, future) -/
#guard_msgs in
example : [A.sometimes] ⊢ A.sometimes := by
  lstart hA
  lsometimes cases hA as h1 h2

-- @site: Temporal.lean#futureOrPast#1
/-- error: expected `future`, `past` or `always` -/
#guard_msgs in
example (h : [A.allPast] ⊢ A.allPast) : [A.allPast] ⊢ A.allFuture := by
  ltemporal_intro sideways keeping [h]

-- @site: TemporalZTime.lean#pastDirection#1
/-- error: expected `future` or `past` -/
#guard_msgs in
example : [A.allFuture] ⊢[fc] A.allFuture := by
  lstep sideways

-- The cross-language rejection is thrown both by `adaptProof`, which every proof-consuming
-- tactic routes through, and by `ltime_reflect`'s own pre-check, which runs before any
-- `adaptProof` call could reach it.

-- @site: Meta.lean#adaptProof#2
/-- error: different object languages; supply an explicit derivation embedding -/
#guard_msgs in
example (P : FormalSystem.PlusLanguage.PlusFormula)
    (d : FormalSystem.PlusLanguage.PlusDerivationTree fc [P.stab] P.stab) :
    [A] ⊢[fc] A := by
  lexact d

-- @site: Temporal.lean#timeReflectUsing#3
/-- error: different object languages; supply an explicit derivation embedding -/
#guard_msgs in
example (P : FormalSystem.PlusLanguage.PlusFormula)
    (d : FormalSystem.PlusLanguage.PlusDerivationTree fc [P.stab] P.stab) :
    [A] ⊢[fc] A := by
  ltime_reflect using d

/-! ## Shared helpers (`Meta.lean`) -/

-- These arms sit under the proof mode's shared judgment, context and adaptation helpers, so the
-- tactic each fixture uses is incidental: any tactic routing through the same helper reaches the
-- same arm.

-- @site: Meta.lean#requireJudgment#1
/-- error: expected a native derivation goal -/
#guard_msgs in
example : True := by
  lsplit

-- @site: Meta.lean#contextEntries#1
/-- error: cannot enumerate this object context; supply an explicit derivation -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lstart

-- The source context's head is not among the target's assumptions, so no membership proof can be
-- built for it.
-- @site: Meta.lean#membershipProof#1
/-- error: the required formula is absent from the current object context -/
#guard_msgs in
example (h : [B] ⊢[fc] A) : [C] ⊢[fc] A := by
  lexact h

-- An abstract source context cannot be enumerated and the target admits no weakening into it, so
-- no inclusion can be established either way.
-- @site: Meta.lean#inclusionProof#1
/-- error: source object context is not available here; supply context correspondence -/
#guard_msgs in
example (h : Γ ⊢[fc] A) : ([] : Context) ⊢[fc] A := by
  lexact h

-- @site: Meta.lean#adaptProof#1
/-- error: expected a native derivation, not a semantic fact or a validity proof -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lexact trivial

-- Only a `Base` source frame is lifted automatically; two distinct non-`Base` classes need an
-- explicit lift.
-- @site: Meta.lean#adaptProof#3
/-- error: different frame classes; supply an explicitly lifted derivation -/
#guard_msgs in
example (h : [A] ⊢[FrameClass.ZTime] A) : [A] ⊢[FrameClass.Dense] A := by
  lexact h

/-! ## Simplifier budgets and termination (`Simplification.lean`) -/

-- @site: Simplification.lean#nativeSimp#6
/-- error: lsimp step budget exhausted (0/0); rolling back -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg := by
  lsimp only [FormalSystem.Theorems.ProofMode.doubleNegationIff] (maxSteps := 0)

-- @site: Simplification.lean#nativeSimp#10
/-- error: lsimp made no decreasing change with the supplied rules -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lsimp only [FormalSystem.Theorems.ProofMode.doubleNegationIff]

-- The budget name is an `ident`, not a keyword alternation, so the parser admits any identifier
-- and the fallback arm is reachable. This is the one in-scope site thrown with `throwErrorAt`
-- rather than `throwError`, which is why it reports at the budget name's own position.
-- @site: Simplification.lean#elab_rules#1
/-- error: unknown lsimp budget maxBananas -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg := by
  lsimp only [FormalSystem.Theorems.ProofMode.doubleNegationIff] (maxBananas := 3)

/-! ## Modal scopes, possibility and their parsers (`Modal.lean`) -/

-- @site: Modal.lean#modalUse#3
/-- error: lmodal_use expected necessity -/
#guard_msgs in
example (h : [A] ⊢[fc] A) : [A] ⊢[fc] B := by
  lmodal_use h

-- Without `as`, the eliminated modal body must close the goal outright.
-- @site: Modal.lean#modalUse#4
/-- error: modal body does not match the goal; use `as name` to retain it -/
#guard_msgs in
example (h : [A.box] ⊢[fc] A.box) : [A.box] ⊢[fc] B := by
  lmodal_use h

-- @site: Modal.lean#introducePossibility#1
-- The refusal comes from the absent settledness bundle on the goal's own interface instance,
-- and names the calculus read off that instance rather than the one that would have had it.
/-- error: settled possibility requires a settledness operator, which TM does not have -/
#guard_msgs in
example : Γ ⊢[fc] A.diamond := by
  lmodal_intro settled_possibility

-- @site: Modal.lean#introducePossibility#2
/-- error: possibility introduction expected an object possibility goal -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lmodal_intro possibility

-- @site: Modal.lean#possibilityCases#1
/-- error: possibility cases require a possibility conclusion -/
#guard_msgs in
example (h : [A.diamond] ⊢[fc] A.diamond) : [A.diamond] ⊢[fc] B := by
  lmodal_cases h as x

-- `possibility` and `settled_possibility` are dual goals, not scopes, so they take no `using`
-- list; the parser admits one and the elaborator rejects it.
-- @site: Modal.lean#elab_rules#1
/-- error: possibility introduction takes no scoped hypothesis list -/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] A.diamond := by
  lmodal_intro possibility using [h]

-- `lmodal_intro`'s scope keyword is an `ident`, so its fallback arm is reachable in both of its
-- parsers; which one a fixture reaches is fixed by whether `keeping` is present.
-- @site: Modal.lean#elab_rules#2
/-- error: expected `necessity` or `settled` -/
#guard_msgs in
example : Γ ⊢[fc] A.box := by
  lmodal_intro banana

-- @site: Modal.lean#elab_rules#4
/-- error: expected `necessity` or `settled` -/
#guard_msgs in
example (h : [A.box] ⊢ A.box) : [A.box] ⊢ A.box.box := by
  lmodal_intro banana keeping [h]

section PlusModal
open FormalSystem.PlusLanguage

variable {fc : FrameClass} (P Q : PlusFormula)

-- In TM⁺ both `□` and `⊡` are eliminable, so the rejection names both; the TM arm above names
-- only necessity.
-- @site: Modal.lean#modalUse#2
/-- error: lmodal_use expected necessity or settledness -/
#guard_msgs in
example (h : [P] ⊢⁺[fc] P) : [P] ⊢⁺[fc] Q := by
  lmodal_use h

-- The TM⁺ arm of the same rejection: the goal is neither `◇`- nor `⟐`-headed, so neither
-- possibility probe finds a conclusion.
-- @site: Modal.lean#possibilityCases#2
/-- error: possibility cases require a possibility conclusion -/
#guard_msgs in
example (h : [P.dstab] ⊢⁺[fc] P.dstab) : [P.dstab] ⊢⁺[fc] Q := by
  lmodal_cases h as x

-- The goal is a possibility but the supplied event derivation is not.
-- @site: Modal.lean#possibilityCases#4
/-- error: expected a possibility derivation -/
#guard_msgs in
example (h : [P] ⊢⁺[fc] P) : [P] ⊢⁺[fc] Q.dstab := by
  lmodal_cases h as x

end PlusModal

/-! ## Temporal scopes, eventualities and binary operators (`Temporal.lean`) -/

-- @site: Temporal.lean#temporalGoal#1
/-- error: expected a strict future or past eventuality goal -/
#guard_msgs in
example (h : Γ ⊢[fc] A.someFuture) : Γ ⊢[fc] A := by
  ltemporal_cases h as x

-- The goal fixes the direction; an eventuality in the other direction cannot open it.
-- @site: Temporal.lean#eventualityCases#1
/-- error: the selected eventuality has the wrong time direction -/
#guard_msgs in
example (h : Γ ⊢[fc] B.somePast) : Γ ⊢[fc] A.someFuture := by
  ltemporal_cases h as x

-- @site: Temporal.lean#temporalUse#1
/-- error: ltemporal_use requires a universally scoped implication -/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] A.allFuture := by
  ltemporal_use h

-- @site: Temporal.lean#temporalUse#2
/-- error: ltemporal_use requires an implication inside its time scope -/
#guard_msgs in
example (h : Γ ⊢[fc] A.allFuture) : Γ ⊢[fc] B.allFuture := by
  ltemporal_use h

-- The mapping is future-scoped, so the goal must be `G`- or `F`-headed; `H` is neither.
-- @site: Temporal.lean#temporalUse#3
/-- error: the goal must have the implication's future or past direction -/
#guard_msgs in
example (h : Γ ⊢[fc] (A.imp B).allFuture) : Γ ⊢[fc] C.allPast := by
  ltemporal_use h

-- @site: Temporal.lean#temporalUse#4
/-- error: the scoped implication's conclusion does not match the temporal goal -/
#guard_msgs in
example (h : Γ ⊢[fc] (A.imp B).allFuture) : Γ ⊢[fc] C.allFuture := by
  ltemporal_use h

-- @site: Temporal.lean#binaryTemporal#1
/-- error: expected the corresponding Until or Since goal -/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] B := by
  luntil guard using h

-- @site: Temporal.lean#binaryTemporal#2
/-- error: monotonicity requires an implication in the matching time scope -/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] Formula.untl A B := by
  luntil guard using h

-- @site: Temporal.lean#binaryTemporal#3
/-- error: monotonicity requires a scoped implication -/
#guard_msgs in
example (h : Γ ⊢[fc] C.allFuture) : Γ ⊢[fc] Formula.untl A B := by
  luntil guard using h

-- `guard` selects operand 0 of the Until, so the mapping's conclusion must be that operand.
-- @site: Temporal.lean#binaryTemporal#4
/-- error: the implication's conclusion does not match the selected operand -/
#guard_msgs in
example (h : Γ ⊢[fc] (C.imp B).allFuture) : Γ ⊢[fc] Formula.untl A B := by
  luntil guard using h

/-! ## One-step and integer-time rules (`TemporalZTime.lean`) -/

-- A concrete `ZTime` frame is needed to clear the integer-time gate, which runs before the
-- goal-shape probe.
-- @site: TemporalZTime.lean#invariant#1
/-- error: invariance requires the matching universal temporal goal -/
#guard_msgs in
example : Γ ⊢[FrameClass.ZTime] A := by
  linvariant future

/-! ## Rewrite evidence, scope conversion and rule parameters (`Rewriting.lean`) -/

/-- A one-way implication schema with a data parameter the goal cannot determine: `Y` appears
only in the antecedent of the inner implication, so no occurrence match assigns it. -/
private def oneWay (X Y : Formula) : ⊢[fc] X.imp (Y.imp X) :=
  .axiom [] _ (.prop_s X Y) (FrameClass.base_le fc)

open FormalSystem.Theorems.ProofMode (nextNecessitation andFst doubleNegationIff)

/-- A rewrite schema whose integer-time gate is a genuine premise: `nextNecessitation` consumes
it to move the closed implication to the next point, so the gate cannot be dropped. -/
private def gatedScopedMono (hFrame : FrameClass.ZTime ≤ fc) (X : Formula) :
    ⊢[fc] (X.neg.neg.imp X).next :=
  nextNecessitation hFrame _ (andFst (doubleNegationIff X))

-- An under-applied schema leaves its conclusion a bare metavariable, so no scope word and no
-- leaf implication can be read off it.
-- @site: Rewriting.lean#readRewriteEvidence#2
/-- error: rewrite rule has an undetermined conclusion; supply its formula parameters -/
#guard_msgs in
example (d : ∀ φ : Formula, Γ ⊢[fc] φ) : Γ ⊢[fc] B := by
  lrewrite (d _)

-- @site: Rewriting.lean#readRewriteEvidence#3
/-- error: expected an implication or a conjunction of converse implications -/
#guard_msgs in
example (h : Γ ⊢[fc] A) : Γ ⊢[fc] B := by
  lrewrite h

-- A one-way implication can be replayed in only one polarity; the goal role here demands the
-- other one, and only an equivalence supplies both.
-- @site: Rewriting.lean#evidenceArrow#1
/-- error: one-way implication has the wrong direction for this goal/fact and polarity -/
#guard_msgs in
example (mapping : Γ ⊢[fc] A.imp B) : Γ ⊢[fc] A := by
  lrewrite mapping

-- An explicit path overrides occurrence selection, so it can name a position the rule's own left
-- side does not match.
-- @site: Rewriting.lean#rewriteReplacement#1
/-- error: selected occurrence does not match the rule -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg.and B := by
  lrewrite (doubleNegationIff A) (path := [andRight])

-- The matched occurrence determines `X` but nothing determines `Y`, so the planned replacement
-- still carries a metavariable.
-- @site: Rewriting.lean#rewriteReplacement#2
/-- error: rewrite leaves an undetermined formula parameter; supply its arguments explicitly -/
#guard_msgs in
example (provider : Γ ⊢[fc] A) : Γ ⊢[fc] A := by
  lrewrite oneWay at provider as g

-- The evidence is scoped under `H` but the occurrence sits under `□`, and no conversion route
-- connects those two scopes.
-- @site: Rewriting.lean#rewriteCertificate#1
/-- error: missing scoped rewrite evidence: available [allPast], required [box] -/
#guard_msgs in
example (h : Γ ⊢[fc] ((A.neg.neg.imp A).and (A.imp A.neg.neg)).allPast) :
    Γ ⊢[fc] A.neg.neg.box := by
  lrewrite h

-- A side condition that is a decidable frame-class comparison is settled by evaluation, not left
-- as an obligation, so a concretely false gate is rejected outright.
-- @site: Rewriting.lean#resolveRuleParameters#3
/-- error: incompatible concrete frame classes in rewrite rule -/
#guard_msgs in
example (provider : Γ ⊢[FrameClass.Base] A.neg.neg.next) : Γ ⊢[FrameClass.Base] B := by
  lrewrite (gatedScopedMono (X := A)) at provider as g

/-! ## Occurrence selection, rule preparation and the rewrite parsers (`Rewriting.lean`) -/

-- `prepareRewriteRule` inspects the rule's type before any evidence is read, so a non-derivation
-- is rejected here rather than inside `readRewriteEvidence`.
-- @site: Rewriting.lean#prepareRewriteRule#2
/-- error: expected a native rewrite rule -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lrewrite trivial

-- @site: Rewriting.lean#prepareRewriteRule#3
/-- error: rewrite rule uses another object language -/
#guard_msgs in
example (P : FormalSystem.PlusLanguage.PlusFormula)
    (d : FormalSystem.PlusLanguage.PlusDerivationTree fc [] (P.imp P)) : Γ ⊢[fc] A := by
  lrewrite d

-- @site: Rewriting.lean#chooseRewriteOccurrence#2
/-- error: no matching rewrite occurrence -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lrewrite (doubleNegationIff A)

-- Two occurrences of the rule's left side, so the selection is genuinely ambiguous and the
-- message lists the paths that would disambiguate it.
-- @site: Rewriting.lean#chooseRewriteOccurrence#3
/--
error: ambiguous rewrite (2 occurrences); select a path from [[andLeft], [andRight]]
-/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg.and A.neg.neg := by
  lrewrite (doubleNegationIff A)

-- @site: Rewriting.lean#nativeRewrite#1
/-- error: expected a native fact -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg := by
  lrewrite (doubleNegationIff A) at trivial as hx

-- At an abstract frame class the gate cannot be decided, so it survives as a side condition the
-- caller must either discharge or explicitly expose.
-- @site: Rewriting.lean#nativeRewrite#2
/-- error: rewrite requires side conditions; supply evidence or use (obligations := expose) -/
#guard_msgs in
example (provider : Γ ⊢[fc] A.neg.neg.next) : Γ ⊢[fc] B := by
  lrewrite (gatedScopedMono (X := A)) at provider as g

-- `expose` is the only accepted obligations mode. The clause needs a preceding `(path := ...)`:
-- both optional clauses open with `(`, so the parser commits to `path` when it comes first.
-- @site: Rewriting.lean#elab_rules#1
/-- error: expected obligations := expose -/
#guard_msgs in
example : Γ ⊢[fc] A.neg.neg.and B := by
  lrewrite (doubleNegationIff A) (path := [andLeft]) (obligations := banana)

-- The traversal reports WHERE it stopped when a derived operator has no registered rewrite
-- position, so the user learns the formula was not fully searched rather than that the rule is
-- simply absent.
-- @site: Rewriting.lean#chooseRewriteOccurrence#1
/--
error: no matching rewrite occurrence; traversal stopped at [FormalSystem.Syntax.Formula.kPlus] (no registered position)
-/
#guard_msgs in
example : Γ ⊢[fc] Formula.kPlus A := by
  lrewrite (doubleNegationIff A)

/-! ## Dense frame gate and dense tactics (`TemporalDense.lean`) -/

-- The dense gate's sibling guard: a dense rule invoked where the goal's frame class is still a
-- metavariable is refused before the gate parameter is ever created. The frame component of the
-- pair is deliberately left open -- assigning it is what would determine the frame class and
-- silence the guard -- so its own unsolved-goals report is pinned alongside.
-- @site: TemporalDense.lean#denseGate#1
/--
error: dense reasoning requires a determined frame class
---
error: unsolved goals
case frame
fc : FrameClass
Γ : Context
A B C : Formula
⊢ FrameClass
-/
#guard_msgs in
example : (f : FrameClass) × ([A.allFuture.allFuture] ⊢[f] A.allFuture) := by
  refine ⟨?frame, ?proof⟩
  case proof =>
    lstart h
    ldense future

-- `Dense ≤ ZTime` is refuted by `decide`, so a concrete integer-time goal is an incompatible tag.
-- @site: TemporalDense.lean#denseGate#2
/-- error: dense reasoning requires FrameClass.Dense ≤ FrameClass.ZTime -/
#guard_msgs in
example : [A.allFuture.allFuture] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart h
  ldense future

-- The tactic is goal-directed: the conclusion must carry the universal layer the direction names.
-- @site: TemporalDense.lean#dense#1
/-- error: dense reasoning requires the matching universal temporal goal -/
#guard_msgs in
example : Γ ⊢[FrameClass.Dense] A := by
  ldense future

-- @site: TemporalDense.lean#denseDirection#1
/-- error: dense reasoning expects `future` or `past` -/
#guard_msgs in
example : Γ ⊢[FrameClass.Dense] A.allFuture := by
  ldense sideways

/-! ## Real-time frame gate and real-time tactics (`TemporalRTime.lean`) -/

-- The real-time gate's sibling guard, pinned the same way as the integer-time and dense ones:
-- the frame component of the pair is left open on purpose, so its own unsolved-goals report is
-- pinned alongside the refusal.
-- @site: TemporalRTime.lean#realTimeGate#1
/--
error: real-time reasoning requires a determined frame class
---
error: unsolved goals
case frame
fc : FrameClass
Γ : Context
A B C : Formula
⊢ FrameClass
-/
#guard_msgs in
example : (f : FrameClass) × ([A.allPast] ⊢[f] A.allFuture) := by
  refine ⟨?frame, ?proof⟩
  case proof =>
    lstart h
    lcontinuity

-- `RTime ≤ ZTime` is refuted by `decide`, so a concrete integer-time goal is an incompatible tag.
-- @site: TemporalRTime.lean#realTimeGate#2
/-- error: real-time reasoning requires FrameClass.RTime ≤ FrameClass.ZTime -/
#guard_msgs in
example : [A.allPast] ⊢[FrameClass.ZTime] A.allFuture := by
  lstart h
  lcontinuity

-- @site: TemporalRTime.lean#continuityStep#1
/-- error: continuity requires a future-universal goal -/
#guard_msgs in
example : Γ ⊢[FrameClass.RTime] A := by
  lcontinuity

-- One site serves both directions: the message names the pair, and the ordinal names the site.
-- @site: TemporalRTime.lean#gapStep#1
/-- error: gap reasoning requires the matching Until or Since goal -/
#guard_msgs in
example : Γ ⊢[FrameClass.RTime] A := by
  luntil gap

-- The SEP destructure is one `Option`-valued helper, so a goal failing at any of its three
-- layers reaches the same single site. All three are exercised here against the one tag.
-- @site: TemporalRTime.lean#separationStep#1
/-- error: separation requires a K⁺-scoped conjunction of K⁺ and K⁻ claims -/
#guard_msgs in
example : Γ ⊢[FrameClass.RTime] A := by
  lseparate

/-- error: separation requires a K⁺-scoped conjunction of K⁺ and K⁻ claims -/
#guard_msgs in
example : Γ ⊢[FrameClass.RTime] A.kPlus := by
  lseparate

/-- error: separation requires a K⁺-scoped conjunction of K⁺ and K⁻ claims -/
#guard_msgs in
example : Γ ⊢[FrameClass.RTime] Formula.kPlus (Formula.and A B) := by
  lseparate

/-! ## Present-inclusive leads-to, invariance and progress (`Liveness.lean`) -/

-- @site: Liveness.lean#requireLeadsToW#1
/-- error: expected a present-inclusive leads-to statement G'(φ → F'ψ), or a past mirror -/
#guard_msgs in
example : Γ ⊢[fc] A := by
  lleadsto refl

-- @site: Liveness.lean#leadsToReflGoal#1
/-- error: lleadsto refl expects a goal whose source and target agree -/
#guard_msgs in
example : Γ ⊢[fc] (A.imp (B.or B.someFuture)).and ((A.imp (B.or B.someFuture)).allFuture) := by
  lleadsto refl

-- @site: Liveness.lean#leadsToOfStrictGoal#1
/-- error: lleadsto of_strict expects the goal's own persistent strict guarantee -/
#guard_msgs in
example (h : Γ ⊢[fc] A) :
    Γ ⊢[fc] (A.imp (B.or B.someFuture)).and ((A.imp (B.or B.someFuture)).allFuture) := by
  lleadsto of_strict using h

-- @site: Liveness.lean#leadsToTransGoal#1
/-- error: lleadsto trans expects a first step with the goal's own source and direction -/
#guard_msgs in
example (h : Γ ⊢[fc] (B.imp (C.or C.someFuture)).and ((B.imp (C.or C.someFuture)).allFuture)) :
    Γ ⊢[fc] (A.imp (C.or C.someFuture)).and ((A.imp (C.or C.someFuture)).allFuture) := by
  lleadsto trans using h

-- @site: Liveness.lean#leadsToCasesGoal#1
/-- error: lleadsto cases expects a disjunctive source -/
#guard_msgs in
example : Γ ⊢[fc] (A.imp (B.or B.someFuture)).and ((A.imp (B.or B.someFuture)).allFuture) := by
  lleadsto cases

-- @site: Liveness.lean#weakInvariantGoal#1
/-- error: present-inclusive invariance requires a conjunctive A ∧ G A goal -/
#guard_msgs in
example : Γ ⊢[FrameClass.ZTime] A := by
  linvariant weak future

/-- error: present-inclusive invariance requires a conjunctive A ∧ G A goal -/
#guard_msgs in
example : Γ ⊢[FrameClass.ZTime] A.and B := by
  linvariant weak future

/-- error: present-inclusive invariance requires a conjunctive A ∧ G A goal -/
#guard_msgs in
example : Γ ⊢[FrameClass.ZTime] A.and B.allFuture := by
  linvariant weak past

-- @site: Liveness.lean#wfProgressGoal#1
/-- error: lprogress wf expects a ⊥-terminated disjunction of the family as its source -/
#guard_msgs in
example : Γ ⊢[fc] ((A.or B).imp (C.or C.someFuture)).and
    (((A.or B).imp (C.or C.someFuture)).allFuture) := by
  lprogress wf using []

-- @site: Liveness.lean#wfProgressGoal#2
/-- error: lprogress wf requires one premise per family member -/
#guard_msgs in
example : Γ ⊢[fc] ((A.or (B.or Formula.bot)).imp (C.or C.someFuture)).and
    (((A.or (B.or Formula.bot)).imp (C.or C.someFuture)).allFuture) := by
  lprogress wf using []

end BimodalTest.Automation.ProofMode.ErrorTest
