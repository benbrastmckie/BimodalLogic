# Closing propositional leaves

## What `lclose` does

`lclose` closes a leaf of a native TM derivation whose remaining content is propositional. It is
not a family tactic: it introduces nothing and decomposes nothing, so it comes last, after the
mode has built the structure.

| Command | Effect |
| --- | --- |
| `lclose` | Close the current leaf if its propositional skeleton is a tautology, otherwise refuse |

It runs in four steps, in this order:

1. **Discharge.** The goal's explicit object assumptions `e₀, …, eₙ` are folded into one
   implication `e₀ → ⋯ → eₙ → φ`, so a leaf like `[A, A → B] ⊢ B` becomes a closed claim.
2. **Decide.** That implication's `→`/`⊥` skeleton is reified into a closed `PropForm`, and the
   kernel decides whether it is a tautology. Derived connectives unfold first, so `∧`, `∨` and
   `¬` need no rule of their own.
3. **Weaken back in.** The resulting closed derivation is weakened into the goal's own object
   context through `DerivationTree.weakening`.
4. **Re-apply the assumptions.** One `DerivationTree.modus_ponens` per discharged assumption
   consumes the implication chain back down to `φ`.

Every step assembles native derivation data: `DerivationTree` constructors, the two structural
rules above, and the proved soundness theorem behind the decision procedure. Nothing semantic
stands in for a derivation.

```lean
open FormalSystem.Syntax FormalSystem.ProofSystem

noncomputable example (A B : Formula) : [A, A.imp B] ⊢ B := by lclose

noncomputable example (A B : Formula) : ⊢ A.imp ((A.imp B).imp B) := by
  lintro hA
  lintro hAB
  lclose
```

## Modal and temporal subformulas are opaque

`□`, `Until` and `Since` subformulas — and free formula variables — are reified as opaque
variables. `lclose` therefore decides validity *treating them as atoms*, which has one
consequence worth stating plainly: **a leaf whose proof needs a modal or temporal step is not a
leaf this closer can close.** It is refused rather than half-proved.

```lean
-- Closes: a propositional modus ponens whose premises happen to be modal.
noncomputable example (A B : Formula) :
    [A.box, A.box.imp (A.untl B)] ⊢ A.untl B := by lclose
```

Compare: `⊢ A.box.imp A` is not closed here, because the step from `□A` to `A` is a modal rule,
not a propositional one. Use the modal tactics for that, then `lclose` on what remains.

## A named derivation does not enter the object context

`lclose`'s discharge step (step 1 above) reads only the formulas already listed in the goal's
own object context. A derivation named by a scoped tactic's `as` clause — `lmodal_use hk as
hphi`, for instance — is a Lean local holding a derivation, not an entry appended to that
context list, so `lclose` never sees it.

```lean
-- Refused: `hA` names a derivation of `A`, but the object context stays `[A.box]`. The
-- discharged skeleton is `□A → ¬¬A`, two unrelated opaque atoms, not a tautology.
example (A : Formula) : [A.box] ⊢ A.not.not := by
  lstart hBox
  lmodal_use hBox as hA
  lclose
```

Reaching a leaf like this needs the context itself to carry the fact `lclose` must discharge,
not merely a named local holding it.

## An abstract context degrades rather than refusing

When the object context cannot be enumerated — an abstract `Γ`, or a concrete head over an
abstract tail — nothing is discharged, and the closer takes the plain weakening path. The leaf
still closes whenever its own conclusion is a tautology.

```lean
noncomputable example (Γ : Context) (A B : Formula) :
    Γ ⊢ A.imp (B.imp A) := by lclose

noncomputable example (Γ : Context) (A : Formula) :
    (A :: Γ) ⊢ A.imp A := by lclose
```

## Fixtures must be `noncomputable`

Every `DerivationTree`-valued declaration built through `lclose` needs the `noncomputable`
keyword. A plain `example` fails to compile with

> failed to compile definition, consider marking it as 'noncomputable' because it depends on
> 'FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'', which is
> 'noncomputable'

The keyword is not a weakening of the result. The tautology *check* stays computable and
kernel-reduced — `FormalSystem/Metalogic/Decidability/Propositional/PropForm.lean`'s own
noncomputability note records that the checker is unaffected — and only the soundness theorem
that converts a check into a derivation is noncomputable, because its Kalmar construction reaches
`Classical.propDecidable`. The closer's axiom profile is pinned at
`[propext, Classical.choice, Quot.sound]`, with no dependency on a compiler-evaluated decision
procedure.

## The three refusals

`lclose` fails with one of exactly three messages, quoted here as the source states them.

**A calculus with no reflective closer.** The reflective transfer behind `lclose` — a single
schema from a kernel-checked tautology verdict to a closed derivation — is stated for TM only, so
a calculus that does not have it is refused rather than approximated. The refusal is reached by
instance absence: only TM declares the leaf-closer capability, synthesis fails for anything else,
and the elaborator catches that failure. The calculus named in the message is read off the goal
itself, so a further calculus reaches the same refusal and names itself. At a
`PlusDerivationTree` goal it reads:

> lclose closes TM goals only; this goal is a TM⁺ derivation, which has no propositional closer
> yet

**Too many distinct opaque subformulas.** The kernel decision is exponential in the number of
distinct reified leaves, and the ceiling is 15:

> lclose refuses a leaf with 16 distinct opaque subformulas: the kernel decision is exponential
> and the limit is 15

The ceiling is a measurement on the pinned toolchain under default options, not a theorem: 13
leaves take about 5s, 14 about 10s, 15 about 17s, and at 16 the elaborator aborts with
`(deterministic) timeout at whnf, maximum number of heartbeats (200000)`. The guard exists so
that the failure is a message a reader can act on rather than a kernel abort, and it fires before
any decision is attempted, so refusing is cheap. Raising `maxHeartbeats` to buy a larger budget
is deliberately not offered.

**A skeleton that is not a tautology.** This is the ordinary case of asking the closer to close a
leaf that is not propositionally valid — including every leaf that needs a modal or temporal step:

> lclose cannot close this leaf: its propositional skeleton is not a tautology, so no
> propositional closer applies

## Where to look

- Elaborator: `FormalSystem/Automation/ProofMode/Close.lean`
- Acceptance fixtures: `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean`
- Refusal pins: `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`
- Axiom pins: `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean`
