/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Temporal

/-!
# The discrete-time interface and the ZTime rules, proved once

Every rule in this module carries an explicit `FrameClass.ZTime ≤ fc` hypothesis, or is derived
at `FrameClass.ZTime` outright, so the frame class is a suffix on the temporal family name. The
certificate is an EXPLICIT premise throughout: nothing here reads a frame class off a language.

## One direction's discrete data, used twice

`DiscreteStep` is the discrete-time analogue of `Temporal.lean`'s `Tense`: one direction's
one-step operator together with the schemata the rules below bottom out in. A direction's
one-step operator is not a further field — it is that direction's strict operator at the empty
guard, `step s A = s.op ⊥ A`, which is what `X` and `Y` already are in both existing languages.

Each bundle names the OPPOSITE direction's strict bundle as well, because one field genuinely
needs it: enrichment moves a current fact under the opposite operator inside the event
(`US`/`B82 A3a`). That is the only cross-direction field, and it is what lets the whole chain
below be stated once per rule rather than once per direction. The future and the past halves are
two values of this one structure, so `Discrete` holds the two and every rule reaches both.

**What this replaces.** The rules below were previously proved for the future direction and then
mirrored onto the past by native time reflection, twice over — once per language. Reflection is
no longer the mirror mechanism at the rule layer: instantiating a rule at the past bundle is.
Each language supplies the two bundles in its own instance module under `Instances/`, where the
past-direction fields are where reflection now does its work, once per field rather than once
per rule.

**Authoring constraint**, as in `Boolean.lean` and `Temporal.lean`: every argument a generic
rule's premises do not determine is EXPLICIT, the target context first of all.

## The gating split, preserved

`contract` holds at every frame class; `expand` carries the certificate. That split is a fact
about the source calculi and is recorded in the field types, not in the rules: `contractRule`
takes no certificate and `expandCases` does.

`inductionRule` generalizes `invariantRule`: `invariantOfInduction` recovers the latter's
statement from the former at `g := ⊤, e := ¬A, C := ¬A`. The generalization derives the special
case's *statement* without replacing its *proof* — `invariantRule` keeps its direct UZ-based
derivation, and `inductionRule`'s own assembly reuses it to make the invariant persistent. The
chain is acyclic: each declaration uses only earlier ones.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The interface -/

/-- One temporal direction's discrete-time data: the schemata the ZTime rules need from it that
the `Tense` and `StrictTense` bundles do not already carry.

The one-step operator is `s.op ⊥`, not a field. `s'` is the OPPOSITE direction's strict bundle,
needed by `enrichment` alone.

Two fields carry the `FrameClass.ZTime ≤ fc` certificate in their own types — `indicator` and
`expand`, the two whose source derivations need an adjacent point to exist — and two more carry
it because their source schemata are gated, `firstFailure` and `z1`. The remaining fields hold
at every frame class and say so. -/
structure DiscreteStep (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t t' : Tense L D)
    (s : StrictTense L D t) (s' : StrictTense L D t') where
  /-- An adjacent point of this direction exists on integer time. -/
  indicator : ∀ {fc : FrameClass}, FrameClass.ZTime ≤ fc →
    D fc [] (s.op HasBot.bot Sig.top)
  /-- One-step conjunction: two facts at the adjacent point are a conjunction there. -/
  stepConj : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (Sig.and (s.op HasBot.bot A) (s.op HasBot.bot B))
      (s.op HasBot.bot (Sig.and A B)))
  /-- One-step expansion of this direction's strict operator, gated at integer time. -/
  expand : ∀ {fc : FrameClass}, FrameClass.ZTime ≤ fc → ∀ (g e : L),
    D fc [] (HasImp.imp (s.op g e)
      (Sig.or (s.op HasBot.bot e) (s.op HasBot.bot (Sig.and g (s.op g e)))))
  /-- One-step contraction, the converse of `expand`, at every frame class. -/
  contract : ∀ {fc : FrameClass} (g e : L),
    D fc [] (HasImp.imp (Sig.or (s.op HasBot.bot e)
      (s.op HasBot.bot (Sig.and g (s.op g e)))) (s.op g e))
  /-- First-failure selection, the source calculus's UZ: an eventuality of this direction is
  reached with its own negation as the guard. -/
  firstFailure : ∀ {fc : FrameClass}, FrameClass.ZTime ≤ fc → ∀ (A : L),
    D fc [] (HasImp.imp (t.ev A) (s.op (Sig.neg A) A))
  /-- Enrichment, the source calculus's US: a current fact is recorded at the event under the
  OPPOSITE direction's strict operator with the same guard. -/
  enrichment : ∀ {fc : FrameClass} (g e p : L),
    D fc [] (HasImp.imp (Sig.and p (s.op g e)) (s.op g (Sig.and e (s'.op g p))))
  /-- Backward induction, the paper's Z1, gated at integer time. -/
  z1 : ∀ {fc : FrameClass}, FrameClass.ZTime ≤ fc → ∀ (φ : L),
    D fc [] (HasImp.imp (t.all (HasImp.imp (t.all φ) φ))
      (HasImp.imp (t.ev (t.all φ)) (t.all φ)))
  /-- A strict operator with a falsum event is itself false, at every frame class. -/
  botFalse : ∀ {fc : FrameClass} (X : L),
    D fc [] (HasImp.imp (s.op X HasBot.bot) HasBot.bot)
  /-- Adjacent persistence: a fact holding throughout this direction holds at an adjacent point
  whose existence is witnessed by any one-step fact. -/
  stepOfAll : ∀ {fc : FrameClass} (φ ψ : L),
    D fc [] (HasImp.imp (t.all φ)
      (HasImp.imp (s.op HasBot.bot ψ) (s.op HasBot.bot φ)))
  /-- This direction's universal operator from a refuted eventuality of the negation.

  A duality fact, not a discrete-time one, and it is a field here rather than in `Tense` for the
  reason `Tense`'s own docstring records: the existential operator is SUPPLIED rather than
  computed, so the class carries no duality relation between `all` and `ev` at all. Every rule
  below that proves a universal conclusion by refuting a failure needs the link, and this bundle
  remains its only per-language SOURCE — but is no longer the sole thing that consumes it. The
  `liveness` tactic family is a second consumer: the present-inclusive leads-to rules in
  `TemporalBoolean.lean`
  (`evDisj` and everything above it) take this schema as an explicit hypothesis so as to stay
  frame-polymorphic, and the tactics obtain it per language by projecting this field through the
  `judgment.discreteStep?` accessor. In both existing languages `all A` is literally `¬ ev ¬A`,
  so the field is double-negation under the eventuality and nothing more. -/
  allOfNotEv : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A))

/-- A language's discrete-time data: the two directions' bundles, each naming the other.

A bundle pair rather than a single structure over both directions, for the reason
`DiscreteStep`'s own docstring records: every rule below is stated once over ONE bundle, and the
pair exists so that the two rules which genuinely cross directions — `roundTrip` and the
invariance chain that consumes it — can name both. -/
structure Discrete (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (f p : Tense L D)
    (sf : StrictTense L D f) (sp : StrictTense L D p) where
  /-- The future direction's discrete data. -/
  future : DiscreteStep L D f p sf sp
  /-- The past direction's discrete data. -/
  past : DiscreteStep L D p f sp sf

namespace Discrete

/-! ## Generic discrete-time rules

Each rule is proved once, over a direction's bundle given as a parameter, so a language reaches
the future and the past halves of the family through the same declarations. The frame class, the
object context and the derivation family are explicit wherever the premises leave them
undetermined.
-/

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  [ConjElim L D] {fc : FrameClass}
  {t t' : Tense L D} {s : StrictTense L D t} {s' : StrictTense L D t'}

/-- One direction's one-step operator: its strict operator at the empty guard. `X` and `Y` are
this abbreviation at the two halves in both existing languages. -/
abbrev step (s : StrictTense L D t) (A : L) : L := s.op HasBot.bot A

/-! ### One-step distribution, necessitation and scope introduction -/

/-- Excluded middle, stated rather than derived at a call site: `Sig.or A (Sig.neg A)` unfolds to
`¬A → ¬A`, so the schema IS `impRefl` at the negation, but naming the type here keeps every
consumer's disjunction elimination from having to unify through the abbreviation. -/
private def excludedMiddle (A : L) : D fc [] (Sig.or A (Sig.neg A)) :=
  Boolean.impRefl (Sig.neg A)

/-- Closed modus ponens as a conjunction elimination, `⊢ ((A → B) ∧ A) → B`. -/
private def implicationPair (A B : L) :
    D fc [] (HasImp.imp (Sig.and (HasImp.imp A B) A) B) :=
  BooleanTransform.deduction [] (Sig.and (HasImp.imp A B) A) B
    (let Γ : List L := [Sig.and (HasImp.imp A B) A]
     let h : D fc Γ (Sig.and (HasImp.imp A B) A) :=
       Boolean.assumption Γ _ List.mem_cons_self
     Boolean.modusPonens (Boolean.conjElimL h) (Boolean.conjElimR h))

/-- Map a strict event through a CLOSED implication, preserving the guard. The scoped form is
`Temporal.strictEvent`; this is that rule with the implication necessitated first, which is what
every one-step rule below needs. -/
def eventMap (s : StrictTense L D t) (Γ : List L) (g e e' : L)
    (h : D fc [] (HasImp.imp e e')) (hFact : D fc Γ (s.op g e)) :
    D fc Γ (s.op g e') :=
  Temporal.strictEvent s (Boolean.closedIn Γ (t.nec _ h)) hFact

/-- Map a strict event through a closed implication, as a closed schema. -/
def eventMapThm (s : StrictTense L D t) (g e e' : L)
    (h : D fc [] (HasImp.imp e e')) :
    D fc [] (HasImp.imp (s.op g e) (s.op g e')) :=
  Boolean.modusPonens (s.monoEvent e e' g) (t.nec _ h)

/-- One-step K distribution: the one-step operator distributes over implication whenever its
adjacent witnesses exist. -/
def stepK (ds : DiscreteStep L D t t' s s') (A B : L) :
    D fc [] (HasImp.imp (step s (HasImp.imp A B)) (HasImp.imp (step s A) (step s B))) :=
  BooleanTransform.deduction [] (step s (HasImp.imp A B)) _
    (BooleanTransform.deduction [step s (HasImp.imp A B)] (step s A) (step s B)
      (let Γ : List L := [step s A, step s (HasImp.imp A B)]
       let hImp : D fc Γ (step s (HasImp.imp A B)) := Boolean.assumption Γ _ (by simp [Γ])
       let hA : D fc Γ (step s A) := Boolean.assumption Γ _ (by simp [Γ])
       eventMap s Γ HasBot.bot _ _ (implicationPair A B)
         (Boolean.modusPonens (Boolean.closedIn Γ (ds.stepConj (HasImp.imp A B) A))
           (Boolean.conjIntro hImp hA))))

/-- Necessitate a closed theorem at the adjacent point, with checked existence of that point. -/
def stepNecessitation (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc)
    (A : L) (h : D fc [] A) : D fc [] (step s A) :=
  eventMap s [] HasBot.bot Sig.top A
    (BooleanTransform.deduction [] Sig.top A (Boolean.weakening h (List.nil_subset _)))
    (ds.indicator hFrame)

/-- Move a derivation to the adjacent point, shifting exactly its assumption context. -/
def generalizedStepK (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc)
    (Γ : List L) (A : L) (d : D fc Γ A) : D fc (Γ.map (step s)) (step s A) :=
  Boolean.ctxLift (step s) (fun A h => stepNecessitation ds hFrame A h)
    (fun A B => stepK ds A B) Γ A d

/-! ### The round trip between the two directions -/

/-- Closed self-contradiction, `⊢ (A ∧ ¬A) → ⊥`. -/
private def conjunctionClash (A : L) :
    D fc [] (HasImp.imp (Sig.and A (Sig.neg A)) HasBot.bot) :=
  BooleanTransform.deduction [] (Sig.and A (Sig.neg A)) HasBot.bot
    (let Γ : List L := [Sig.and A (Sig.neg A)]
     let h : D fc Γ (Sig.and A (Sig.neg A)) := Boolean.assumption Γ _ List.mem_cons_self
     Boolean.modusPonens (Boolean.conjElimR h) (Boolean.conjElimL h))

/-- A fact and its negation cannot both hold one step away, `⊢ (X A ∧ X ¬A) → ⊥`. -/
private def stepClash (ds : DiscreteStep L D t t' s s') (A : L) :
    D fc [] (HasImp.imp (Sig.and (step s A) (step s (Sig.neg A))) HasBot.bot) :=
  BooleanTransform.deduction [] (Sig.and (step s A) (step s (Sig.neg A))) HasBot.bot
    (let Γ : List L := [Sig.and (step s A) (step s (Sig.neg A))]
     let h : D fc Γ (Sig.and (step s A) (step s (Sig.neg A))) :=
       Boolean.assumption Γ _ List.mem_cons_self
     Boolean.modusPonens (Boolean.closedIn Γ (ds.botFalse HasBot.bot))
       (eventMap s Γ HasBot.bot _ HasBot.bot (conjunctionClash A)
         (Boolean.modusPonens (Boolean.closedIn Γ (ds.stepConj A (Sig.neg A))) h)))

/-- An adjacent point of the immediate neighbour in the opposite direction is the present point:
`⊢ Y X A → A` at the past bundle, and its mirror at the future bundle.

The proof uses the opposite direction's enrichment and this direction's one-step conjunction. It
assumes neither that an adjacent point always exists nor any semantic time index, so it is
frame-polymorphic. -/
def roundTrip (ds : DiscreteStep L D t t' s s') (dsOpp : DiscreteStep L D t' t s' s) (A : L) :
    D fc [] (HasImp.imp (step s (step s' A)) A) :=
  BooleanTransform.deduction [] (step s (step s' A)) A
    (let Γ : List L := [step s (step s' A)]
     Boolean.modusPonens (Boolean.closedIn Γ (Boolean.doubleNegation (D := D) A))
       (BooleanTransform.deduction Γ (Sig.neg A) HasBot.bot
         (let Δ : List L := Sig.neg A :: Γ
          let hStep : D fc Δ (step s (step s' A)) := Boolean.assumption Δ _ (by simp [Δ, Γ])
          let hNeg : D fc Δ (Sig.neg A) := Boolean.assumption Δ _ (by simp [Δ])
          Boolean.modusPonens (Boolean.closedIn Δ (ds.botFalse HasBot.bot))
            (eventMap s Δ HasBot.bot _ HasBot.bot (stepClash dsOpp A)
              (Boolean.modusPonens
                (Boolean.closedIn Δ (ds.enrichment HasBot.bot (step s' A) (Sig.neg A)))
                (Boolean.conjIntro hNeg hStep))))))

/-! ### Backward induction -/

/-- Apply the paper's discrete backward-induction principle Z1 in the current context.

The premises are exactly `G (G φ → φ)` and `F (G φ)` at the future bundle. This is not an
unrestricted initialization/one-step invariant rule; the explicit frame inequality preserves its
ZTime gate. -/
def backwardInduction (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc)
    (Γ : List L) {φ : L} (hStep : D fc Γ (t.all (HasImp.imp (t.all φ) φ)))
    (hEventually : D fc Γ (t.ev (t.all φ))) : D fc Γ (t.all φ) :=
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (ds.z1 hFrame φ)) hStep) hEventually

/-! ### One-step contraction and expansion

Contraction holds at every frame class; expansion carries an explicit `FrameClass.ZTime ≤ fc`
certificate. The split is recorded in `DiscreteStep`'s own field types.
-/

/-- Reduce a strict goal to its one-step disjunction, at every frame class. -/
def contractRule (ds : DiscreteStep L D t t' s s') (Γ : List L) {g e : L}
    (h : D fc Γ (Sig.or (step s e) (step s (Sig.and g (s.op g e))))) :
    D fc Γ (s.op g e) :=
  Boolean.modusPonens (Boolean.closedIn Γ (ds.contract g e)) h

/-- Expand a strict fact one step on integer time. Both branches keep their one-step witness and
must prove the common conclusion. -/
def expandCases (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc)
    (Γ : List L) {g e C : L} (h : D fc Γ (s.op g e))
    (hEvent : D fc (step s e :: Γ) C)
    (hContinue : D fc (step s (Sig.and g (s.op g e)) :: Γ) C) : D fc Γ C :=
  Boolean.disjCases
    (Boolean.modusPonens (Boolean.closedIn Γ (ds.expand hFrame g e)) h) hEvent hContinue

/-! ### Adjacent-point persistence -/

/-- Move a persistent fact under an existing one-step witness. Frame-polymorphic: the witness is
a premise. With `allKeep` and `indicator` it supplies `X (G P)` for `generalizedStepK`. -/
def stepOfAll (ds : DiscreteStep L D t t' s s') (Γ : List L) {φ ψ : L}
    (hφ : D fc Γ (t.all φ)) (hStep : D fc Γ (step s ψ)) : D fc Γ (step s φ) :=
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (ds.stepOfAll φ ψ)) hφ) hStep

/-- `G P` yields `X (G P)` on integer time: temporal 4, then the adjacency indicator. -/
def stepKeep (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc)
    (Γ : List L) {P : L} (h : D fc Γ (t.all P)) : D fc Γ (step s (t.all P)) :=
  stepOfAll ds Γ (Temporal.allKeep t h) (Boolean.closedIn Γ (ds.indicator hFrame))

/-! ### One-step duality -/

/-- `⊢[ZTime] ¬Xφ → X¬φ`: the one-step duality.

It is sited after `stepOfAll` because its body consumes it. On the `F φ` branch UZ selects the
first `φ`-point and one-step expansion lands on it or inside the guard; on the `¬F φ` branch an
adjacent point exists and `¬φ` holds throughout the strict direction. -/
def stepDual (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc) (φ : L) :
    D fc [] (HasImp.imp (Sig.neg (step s φ)) (step s (Sig.neg φ))) :=
  BooleanTransform.deduction [] (Sig.neg (step s φ)) _
    (let Γ : List L := [Sig.neg (step s φ)]
     Boolean.disjCases (Boolean.closedIn Γ (excludedMiddle (D := D) (t.ev φ)))
       (let Δ : List L := t.ev φ :: Γ
        let hF : D fc Δ (t.ev φ) := Boolean.assumption Δ _ (by simp [Δ])
        expandCases ds hFrame Δ
          (Boolean.modusPonens (Boolean.closedIn Δ (ds.firstFailure hFrame φ)) hF)
          (let Ε : List L := step s φ :: Δ
           Boolean.efq Ε _
             (Boolean.modusPonens
               (Boolean.assumption Ε (Sig.neg (step s φ)) (by simp [Ε, Δ, Γ]))
               (Boolean.assumption Ε (step s φ) (by simp [Ε]))))
          (let Ε : List L := step s (Sig.and (Sig.neg φ) (s.op (Sig.neg φ) φ)) :: Δ
           eventMap s Ε HasBot.bot _ _
             (ConjElim.lceImp (D := D) (Sig.neg φ) (s.op (Sig.neg φ) φ))
             (Boolean.assumption Ε _ (by simp [Ε]))))
       (let Δ : List L := Sig.neg (t.ev φ) :: Γ
        let hAll : D fc Δ (t.all (Sig.neg φ)) :=
          Boolean.modusPonens (Boolean.closedIn Δ (ds.allOfNotEv (Sig.neg φ)))
            (BooleanTransform.deduction Δ (t.ev (Sig.neg (Sig.neg φ))) HasBot.bot
              (let Ε : List L := t.ev (Sig.neg (Sig.neg φ)) :: Δ
               Boolean.modusPonens
                 (Boolean.assumption Ε (Sig.neg (t.ev φ)) (by simp [Ε, Δ]))
                 (Temporal.evConsequence t
                   (Boolean.closedIn Ε (t.nec _ (Boolean.doubleNegation (D := D) φ)))
                   (Boolean.assumption Ε _ (by simp [Ε])))))
        stepOfAll ds Δ hAll (Boolean.closedIn Δ (ds.indicator hFrame))))

/-! ### Ordinary invariance

`invariantRule` keeps its direct UZ-based derivation. `invariantOfInduction` below derives the
same STATEMENT from the generalizing induction rule, which is what the rule layer exposes; both
are kept, for the reason the module docstring records.
-/

/-- Weaken a universally scoped fact by an arbitrary antecedent, `⊢ G p → G (g → p)`. -/
def allWeaken (t : Tense L D) (p g : L) :
    D fc [] (HasImp.imp (t.all p) (t.all (HasImp.imp g p))) :=
  Boolean.modusPonens (t.dist p (HasImp.imp g p))
    (t.nec _ (BooleanTransform.deduction [] p (HasImp.imp g p)
      (BooleanTransform.deduction [p] g p (Boolean.assumption [g, p] p (by simp)))))

/-- An eventuality is its direction's strict operator at the trivial guard, `⊢ F A → (⊤ U A)`.

Derived rather than supplied: `introRule` at `g := ⊤` needs only `G ⊤`, which is `nec` at the
closed theorem `⊤`. This is the second place the class's deliberate lack of a duality relation
between `all` and `ev` has to be bridged, and unlike `allOfNotEv` it needs no field. -/
def evToStrict (s : StrictTense L D t) (A : L) :
    D fc [] (HasImp.imp (t.ev A) (s.op Sig.top A)) :=
  Boolean.modusPonens (s.introRule Sig.top A)
    (t.nec Sig.top (Boolean.impRefl (D := D) HasBot.bot))

/-- The failure event of ordinary invariance is contradictory.

Stated over BOTH bundles: the event is reached under the opposite direction's strict operator,
and the contradiction closes through `roundTrip`. -/
private def invariantFailureEvent (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (A : L) :
    D fc [] (HasImp.imp
      (Sig.and (Sig.neg A)
        (s'.op (Sig.and A (HasImp.imp A (step s A))) (Sig.and A (HasImp.imp A (step s A)))))
      HasBot.bot) :=
  let B : L := Sig.and A (HasImp.imp A (step s A))
  let S : L := s'.op B B
  BooleanTransform.deduction [] (Sig.and (Sig.neg A) S) HasBot.bot
    (let Γ : List L := [Sig.and (Sig.neg A) S]
     let hEvent : D fc Γ (Sig.and (Sig.neg A) S) := Boolean.assumption Γ _ List.mem_cons_self
     let hSplit : D fc Γ (Sig.or (step s' B) (step s' (Sig.and B S))) :=
       Boolean.modusPonens (Boolean.closedIn Γ (dsOpp.expand hFrame B B))
         (Boolean.conjElimR hEvent)
     let hDrop : D fc [] (HasImp.imp (step s' (Sig.and B S)) (step s' B)) :=
       eventMapThm s' HasBot.bot _ _ (ConjElim.lceImp (D := D) B S)
     let hPrevB : D fc Γ (step s' B) :=
       BooleanTransform.orElim Γ (step s' B) (step s' (Sig.and B S)) (step s' B) hSplit
         (Boolean.closedIn Γ (Boolean.impRefl (D := D) (step s' B)))
         (Boolean.closedIn Γ hDrop)
     let hStep : D fc [] (HasImp.imp B (step s A)) :=
       BooleanTransform.deduction [] B (step s A)
         (let Δ : List L := [B]
          let h : D fc Δ B := Boolean.assumption Δ _ List.mem_cons_self
          Boolean.modusPonens (Boolean.conjElimR h) (Boolean.conjElimL h))
     Boolean.modusPonens (Boolean.conjElimL hEvent)
       (Boolean.modusPonens (Boolean.closedIn Γ (roundTrip dsOpp ds A))
         (eventMap s' Γ HasBot.bot B (step s A) hStep hPrevB)))

/-- Ordinary invariance on integer time, including the current one-step premise.

UZ selects a first failure in this direction. Enrichment records the initialized prefix there;
the opposite direction's one-step expansion exposes its immediate neighbour, whose own one-step
guarantee contradicts the failure. The scope is strict, so `A → X A` is required both now and
under the scope. -/
def invariantRule (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (A : L) :
    D fc [] (HasImp.imp A (HasImp.imp (HasImp.imp A (step s A))
      (HasImp.imp (t.all (HasImp.imp A (step s A))) (t.all A)))) :=
  let stp : L := HasImp.imp A (step s A)
  let B : L := Sig.and A stp
  BooleanTransform.deduction [] A _
    (BooleanTransform.deduction [A] stp _
      (BooleanTransform.deduction [stp, A] (t.all stp) (t.all A)
        (let Γ : List L := [t.all stp, stp, A]
         let hA : D fc Γ A := Boolean.assumption Γ _ (by simp [Γ])
         let hStep : D fc Γ stp := Boolean.assumption Γ _ (by simp [Γ])
         let hFutureStep : D fc Γ (t.all stp) := Boolean.assumption Γ _ (by simp [Γ])
         Boolean.modusPonens (Boolean.closedIn Γ (ds.allOfNotEv A))
           (BooleanTransform.deduction Γ (t.ev (Sig.neg A)) HasBot.bot
             (let Δ : List L := t.ev (Sig.neg A) :: Γ
              let hFailure : D fc Δ (t.ev (Sig.neg A)) := Boolean.assumption Δ _ (by simp [Δ])
              let hFirst : D fc Δ (s.op (Sig.neg (Sig.neg A)) (Sig.neg A)) :=
                Boolean.modusPonens
                  (Boolean.closedIn Δ (ds.firstFailure hFrame (Sig.neg A))) hFailure
              let hPrefix : D fc Δ (s.op A (Sig.neg A)) :=
                Temporal.strictGuard s
                  (Boolean.closedIn Δ (t.nec _ (Boolean.doubleNegation (D := D) A))) hFirst
              let hPairRule : D fc [] (HasImp.imp stp (HasImp.imp A B)) :=
                BooleanTransform.deduction [] stp _
                  (BooleanTransform.deduction [stp] A B
                    (Boolean.conjIntro
                      (Boolean.assumption [A, stp] A (by simp))
                      (Boolean.assumption [A, stp] stp (by simp))))
              let hGuardMap : D fc Δ (t.all (HasImp.imp A B)) :=
                Boolean.modusPonens
                  (Boolean.modusPonens (Boolean.closedIn Δ (t.dist stp (HasImp.imp A B)))
                    (Boolean.closedIn Δ (t.nec _ hPairRule)))
                  (Boolean.weakening hFutureStep (List.subset_cons_self _ Γ))
              let hGuarded : D fc Δ (s.op B (Sig.neg A)) :=
                Temporal.strictGuard s hGuardMap hPrefix
              let hEnriched : D fc Δ (s.op B (Sig.and (Sig.neg A) (s'.op B B))) :=
                Boolean.modusPonens (Boolean.closedIn Δ (ds.enrichment B (Sig.neg A) B))
                  (Boolean.conjIntro
                    (Boolean.conjIntro
                      (Boolean.weakening hA (List.subset_cons_self _ Γ))
                      (Boolean.weakening hStep (List.subset_cons_self _ Γ)))
                    hGuarded)
              Boolean.modusPonens (Boolean.closedIn Δ (ds.botFalse B))
                (eventMap s Δ B _ HasBot.bot
                  (invariantFailureEvent ds dsOpp hFrame A) hEnriched))))))

/-! ### The generalizing induction rule

The invariant carried through the induction is `p := ¬C ∧ ((g U e) ∧ (P ∧ G P))` with
`Ψ := e ∨ (g ∧ C)` and `P := X Ψ → C`. Four conjuncts are required, not two: `X P` comes from
`G P` by `stepOfAll` against the one-step witness the expansion supplies, and `X (G P)` from
`stepKeep`. No linearity case split is used.
-/

section Induction

variable (g e C : L)

/-- The one-step body of the induction, `Ψ := e ∨ (g ∧ C)`. -/
private abbrev body : L := Sig.or e (Sig.and g C)

/-- The one-step premise of the induction, `P := X Ψ → C`. -/
private abbrev prem (s : StrictTense L D t) : L := HasImp.imp (step s (body g e C)) C

/-- The invariant carried through the induction. -/
private abbrev inv (s : StrictTense L D t) (t : Tense L D) : L :=
  Sig.and (Sig.neg C)
    (Sig.and (s.op g e) (Sig.and (prem g e C s) (t.all (prem g e C s))))

/-- Contraposing the one-step premise: with `C` refuted, the one-step body is refuted. -/
private def premContra (s : StrictTense L D t) :
    D fc [] (HasImp.imp (prem g e C s)
      (HasImp.imp (Sig.neg C) (Sig.neg (step s (body g e C))))) :=
  Boolean.contraposeImp (step s (body g e C)) C

/-- The event cannot coexist with the body's refutation, `⊢ (e ∧ ¬Ψ) → ⊥`. -/
private def eventClash : D fc [] (HasImp.imp (Sig.and e (Sig.neg (body g e C))) HasBot.bot) :=
  BooleanTransform.deduction [] (Sig.and e (Sig.neg (body g e C))) HasBot.bot
    (let Γ : List L := [Sig.and e (Sig.neg (body g e C))]
     let h : D fc Γ (Sig.and e (Sig.neg (body g e C))) :=
       Boolean.assumption Γ _ List.mem_cons_self
     Boolean.modusPonens (Boolean.conjElimR h)
       (Boolean.modusPonens
         (Boolean.closedIn Γ (Boolean.orIntroLeft D e (Sig.and g C)))
         (Boolean.conjElimL h)))

/-- The continuation branch rebuilds the invariant's first two conjuncts. -/
private def continueCore (s : StrictTense L D t) :
    D fc [] (HasImp.imp
      (Sig.and (Sig.and g (s.op g e)) (Sig.neg (body g e C)))
      (Sig.and (Sig.neg C) (s.op g e))) :=
  BooleanTransform.deduction [] (Sig.and (Sig.and g (s.op g e)) (Sig.neg (body g e C))) _
    (let Γ : List L := [Sig.and (Sig.and g (s.op g e)) (Sig.neg (body g e C))]
     let h : D fc Γ (Sig.and (Sig.and g (s.op g e)) (Sig.neg (body g e C))) :=
       Boolean.assumption Γ _ List.mem_cons_self
     Boolean.conjIntro
       (BooleanTransform.deduction Γ C HasBot.bot
         (let Δ : List L := C :: Γ
          let h' : D fc Δ (Sig.and (Sig.and g (s.op g e)) (Sig.neg (body g e C))) :=
            Boolean.assumption Δ _ (by simp [Δ, Γ])
          let hC : D fc Δ C := Boolean.assumption Δ _ (by simp [Δ])
          Boolean.modusPonens (Boolean.conjElimR h')
            (Boolean.modusPonens
              (Boolean.closedIn Δ (Boolean.orIntroRight D e (Sig.and g C)))
              (Boolean.conjIntro (Boolean.conjElimL (Boolean.conjElimL h')) hC))))
       (Boolean.conjElimR (Boolean.conjElimL h)))

end Induction

/-- Right-reassociation of a triple conjunction, `⊢ ((A ∧ B) ∧ E) → (A ∧ (B ∧ E))`. -/
private def andReassoc (A B E : L) :
    D fc [] (HasImp.imp (Sig.and (Sig.and A B) E) (Sig.and A (Sig.and B E))) :=
  BooleanTransform.deduction [] (Sig.and (Sig.and A B) E) _
    (let Γ : List L := [Sig.and (Sig.and A B) E]
     let h : D fc Γ (Sig.and (Sig.and A B) E) := Boolean.assumption Γ _ List.mem_cons_self
     Boolean.conjIntro (Boolean.conjElimL (Boolean.conjElimL h))
       (Boolean.conjIntro (Boolean.conjElimR (Boolean.conjElimL h)) (Boolean.conjElimR h)))

/-- The invariant is one-step persistent. -/
private def invariantStep (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc)
    (g e C : L) :
    D fc [] (HasImp.imp (inv g e C s t) (step s (inv g e C s t))) :=
  let Ψ : L := body g e C
  let P : L := prem g e C s
  let p : L := inv g e C s t
  BooleanTransform.deduction [] p (step s p)
    (let Γ : List L := [p]
     let hp : D fc Γ p := Boolean.assumption Γ _ List.mem_cons_self
     let hNC : D fc Γ (Sig.neg C) := Boolean.conjElimL hp
     let hU : D fc Γ (s.op g e) := Boolean.conjElimL (Boolean.conjElimR hp)
     let hP : D fc Γ P := Boolean.conjElimL (Boolean.conjElimR (Boolean.conjElimR hp))
     let hGP : D fc Γ (t.all P) :=
       Boolean.conjElimR (Boolean.conjElimR (Boolean.conjElimR hp))
     let hXNotPsi : D fc Γ (step s (Sig.neg Ψ)) :=
       Boolean.modusPonens (Boolean.closedIn Γ (stepDual ds hFrame Ψ))
         (Boolean.modusPonens
           (Boolean.modusPonens (Boolean.closedIn Γ (premContra g e C s)) hP) hNC)
     expandCases ds hFrame Γ hU
       (let Δ : List L := step s e :: Γ
        let hXe : D fc Δ (step s e) := Boolean.assumption Δ _ (by simp [Δ])
        let hXNP : D fc Δ (step s (Sig.neg Ψ)) :=
          Boolean.weakening hXNotPsi (List.subset_cons_self _ Γ)
        Boolean.efq Δ _
          (Boolean.modusPonens (Boolean.closedIn Δ (ds.botFalse HasBot.bot))
            (eventMap s Δ HasBot.bot _ HasBot.bot (eventClash g e C)
              (Boolean.modusPonens (Boolean.closedIn Δ (ds.stepConj e (Sig.neg Ψ)))
                (Boolean.conjIntro hXe hXNP)))))
       (let Δ : List L := step s (Sig.and g (s.op g e)) :: Γ
        let hXc : D fc Δ (step s (Sig.and g (s.op g e))) := Boolean.assumption Δ _ (by simp [Δ])
        let hXNP : D fc Δ (step s (Sig.neg Ψ)) :=
          Boolean.weakening hXNotPsi (List.subset_cons_self _ Γ)
        let hGP' : D fc Δ (t.all P) := Boolean.weakening hGP (List.subset_cons_self _ Γ)
        let hCore : D fc Δ (step s (Sig.and (Sig.neg C) (s.op g e))) :=
          eventMap s Δ HasBot.bot _ _ (continueCore g e C s)
            (Boolean.modusPonens
              (Boolean.closedIn Δ (ds.stepConj (Sig.and g (s.op g e)) (Sig.neg Ψ)))
              (Boolean.conjIntro hXc hXNP))
        let hXP : D fc Δ (step s P) := stepOfAll ds Δ hGP' hXc
        let hXGP : D fc Δ (step s (t.all P)) := stepKeep ds hFrame Δ hGP'
        let hSteps : D fc Δ (step s (Sig.and P (t.all P))) :=
          Boolean.modusPonens (Boolean.closedIn Δ (ds.stepConj P (t.all P)))
            (Boolean.conjIntro hXP hXGP)
        eventMap s Δ HasBot.bot _ _
          (andReassoc (Sig.neg C) (s.op g e) (Sig.and P (t.all P)))
          (Boolean.modusPonens
            (Boolean.closedIn Δ
              (ds.stepConj (Sig.and (Sig.neg C) (s.op g e)) (Sig.and P (t.all P))))
            (Boolean.conjIntro hCore hSteps))))

/-- The invariant is persistent throughout the direction, by ordinary invariance. -/
private def invariantPersists (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (g e C : L) :
    D fc [] (HasImp.imp (inv g e C s t) (t.all (inv g e C s t))) :=
  let p : L := inv g e C s t
  BooleanTransform.deduction [] p (t.all p)
    (let Γ : List L := [p]
     let hp : D fc Γ p := Boolean.assumption Γ _ List.mem_cons_self
     Boolean.modusPonens
       (Boolean.modusPonens
         (Boolean.modusPonens (Boolean.closedIn Γ (invariantRule ds dsOpp hFrame p)) hp)
         (Boolean.closedIn Γ (invariantStep ds hFrame g e C)))
       (Boolean.closedIn Γ (t.nec _ (invariantStep ds hFrame g e C))))

/-- The strict fact re-guarded by the invariant. -/
private def guardedStrict (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (g e C : L) :
    D fc [] (HasImp.imp (inv g e C s t) (s.op (inv g e C s t) e)) :=
  let p : L := inv g e C s t
  BooleanTransform.deduction [] p (s.op p e)
    (let Γ : List L := [p]
     let hp : D fc Γ p := Boolean.assumption Γ _ List.mem_cons_self
     Temporal.strictGuard s
       (Boolean.modusPonens (Boolean.closedIn Γ (allWeaken t p g))
         (Boolean.modusPonens (Boolean.closedIn Γ (invariantPersists ds dsOpp hFrame g e C)) hp))
       (Boolean.conjElimL (Boolean.conjElimR hp)))

/-- Enrichment records the invariant at the event under the opposite direction. -/
private def enrichedEvent (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (g e C : L) :
    D fc [] (HasImp.imp (inv g e C s t)
      (s.op (inv g e C s t)
        (Sig.and e (s'.op (inv g e C s t) (inv g e C s t))))) :=
  let p : L := inv g e C s t
  BooleanTransform.deduction [] p (s.op p (Sig.and e (s'.op p p)))
    (let Γ : List L := [p]
     let hp : D fc Γ p := Boolean.assumption Γ _ List.mem_cons_self
     Boolean.modusPonens (Boolean.closedIn Γ (ds.enrichment p e p))
       (Boolean.conjIntro hp
         (Boolean.modusPonens
           (Boolean.closedIn Γ (guardedStrict ds dsOpp hFrame g e C)) hp)))

/-- The event implies the one-step body, `⊢ e → Ψ`. -/
private def eventImpBody (g e C : L) : D fc [] (HasImp.imp e (body g e C)) :=
  Boolean.orIntroLeft D e (Sig.and g C)

/-- The invariant refutes the event one step away, `⊢ p → X ¬e`. -/
private def stepNoEvent (ds : DiscreteStep L D t t' s s') (hFrame : FrameClass.ZTime ≤ fc)
    (g e C : L) :
    D fc [] (HasImp.imp (inv g e C s t) (step s (Sig.neg e))) :=
  let Ψ : L := body g e C
  let p : L := inv g e C s t
  BooleanTransform.deduction [] p (step s (Sig.neg e))
    (let Γ : List L := [p]
     let hp : D fc Γ p := Boolean.assumption Γ _ List.mem_cons_self
     eventMap s Γ HasBot.bot _ _
       (Boolean.modusPonens (Boolean.contraposeImp e Ψ) (eventImpBody g e C))
       (Boolean.modusPonens (Boolean.closedIn Γ (stepDual ds hFrame Ψ))
         (Boolean.modusPonens
           (Boolean.modusPonens (Boolean.closedIn Γ (premContra g e C s))
             (Boolean.conjElimL (Boolean.conjElimR (Boolean.conjElimR hp))))
           (Boolean.conjElimL hp))))

/-- The enriched event of the induction is contradictory. -/
private def inductionFailureEvent (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (g e C : L) :
    D fc [] (HasImp.imp
      (Sig.and e (s'.op (inv g e C s t) (inv g e C s t))) HasBot.bot) :=
  let p : L := inv g e C s t
  let S : L := s'.op p p
  BooleanTransform.deduction [] (Sig.and e S) HasBot.bot
    (let Γ : List L := [Sig.and e S]
     let hEvent : D fc Γ (Sig.and e S) := Boolean.assumption Γ _ List.mem_cons_self
     let hSplit : D fc Γ (Sig.or (step s' p) (step s' (Sig.and p S))) :=
       Boolean.modusPonens (Boolean.closedIn Γ (dsOpp.expand hFrame p p))
         (Boolean.conjElimR hEvent)
     let hDrop : D fc [] (HasImp.imp (step s' (Sig.and p S)) (step s' p)) :=
       eventMapThm s' HasBot.bot _ _ (ConjElim.lceImp (D := D) p S)
     let hPrevP : D fc Γ (step s' p) :=
       BooleanTransform.orElim Γ (step s' p) (step s' (Sig.and p S)) (step s' p) hSplit
         (Boolean.closedIn Γ (Boolean.impRefl (D := D) (step s' p)))
         (Boolean.closedIn Γ hDrop)
     Boolean.modusPonens
       (Boolean.modusPonens (Boolean.closedIn Γ (roundTrip dsOpp ds (Sig.neg e)))
         (eventMap s' Γ HasBot.bot p (step s (Sig.neg e))
           (stepNoEvent ds hFrame g e C) hPrevP))
       (Boolean.conjElimL hEvent))

/-- The generalizing induction rule at integer time.

From the one-step premise `X(e ∨ (g ∧ C)) → C` now and throughout the direction, a strict fact
`g U e` yields `C`. `invariantRule` is the instance `g := ⊤, e := ¬A, C := ¬A`; see
`invariantOfInduction`.

The invariant carried through is `¬C ∧ ((g U e) ∧ (P ∧ G P))` with `P` the one-step premise:
ordinary invariance makes it persistent, guard monotonicity re-guards the strict fact by it, and
the opposite direction's enrichment exposes an immediate neighbour whose own one-step guarantee
refutes the event. -/
def inductionRule (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (g e C : L) :
    D fc [] (HasImp.imp (prem g e C s)
      (HasImp.imp (t.all (prem g e C s)) (HasImp.imp (s.op g e) C))) :=
  let P : L := prem g e C s
  let p : L := inv g e C s t
  BooleanTransform.deduction [] P _
    (BooleanTransform.deduction [P] (t.all P) _
      (BooleanTransform.deduction [t.all P, P] (s.op g e) C
        (let Γ : List L := [s.op g e, t.all P, P]
         Boolean.modusPonens (Boolean.closedIn Γ (Boolean.doubleNegation (D := D) C))
           (BooleanTransform.deduction Γ (Sig.neg C) HasBot.bot
             (let Δ : List L := Sig.neg C :: Γ
              let hNC : D fc Δ (Sig.neg C) := Boolean.assumption Δ _ (by simp [Δ])
              let hU : D fc Δ (s.op g e) := Boolean.assumption Δ _ (by simp [Δ, Γ])
              let hP : D fc Δ P := Boolean.assumption Δ _ (by simp [Δ, Γ])
              let hGP : D fc Δ (t.all P) := Boolean.assumption Δ _ (by simp [Δ, Γ])
              let hp : D fc Δ p :=
                Boolean.conjIntro hNC (Boolean.conjIntro hU (Boolean.conjIntro hP hGP))
              Boolean.modusPonens (Boolean.closedIn Δ (ds.botFalse p))
                (eventMap s Δ p _ HasBot.bot
                  (inductionFailureEvent ds dsOpp hFrame g e C)
                  (Boolean.modusPonens
                    (Boolean.closedIn Δ (enrichedEvent ds dsOpp hFrame g e C)) hp)))))))

/-- Apply the induction rule while retaining all current and persistent assumptions. -/
def induction (ds : DiscreteStep L D t t' s s') (dsOpp : DiscreteStep L D t' t s' s)
    (hFrame : FrameClass.ZTime ≤ fc) (Γ : List L) {g e C : L}
    (hFact : D fc Γ (s.op g e)) (hNow : D fc Γ (prem g e C s))
    (hScope : D fc Γ (t.all (prem g e C s))) : D fc Γ C :=
  Boolean.modusPonens
    (Boolean.modusPonens
      (Boolean.modusPonens (Boolean.closedIn Γ (inductionRule ds dsOpp hFrame g e C)) hNow)
      hScope)
    hFact

/-! ### Ordinary invariance as an instance of the induction rule

`invariantRule`'s statement is recovered at `g := ⊤, e := ¬A, C := ¬A`, so the rule layer runs
ordinary invariance through the induction rule.
-/

/-- The induction body collapses at the invariance instance, `⊢ (¬A ∨ (⊤ ∧ ¬A)) → ¬A`. -/
private def bodyCollapse (A : L) :
    D fc [] (HasImp.imp (body Sig.top (Sig.neg A) (Sig.neg A)) (Sig.neg A)) :=
  BooleanTransform.deduction [] (body Sig.top (Sig.neg A) (Sig.neg A)) (Sig.neg A)
    (let Γ : List L := [body Sig.top (Sig.neg A) (Sig.neg A)]
     Boolean.disjCases (Boolean.assumption Γ _ List.mem_cons_self)
       (Boolean.assumption (Sig.neg A :: Γ) _ List.mem_cons_self)
       (Boolean.conjElimR
         (Boolean.assumption (Sig.and Sig.top (Sig.neg A) :: Γ) _ List.mem_cons_self)))

/-- A one-step guarantee contraposes against the one-step clash, `⊢ (A → X A) → (X ¬A → ¬A)`. -/
private def stepContra (ds : DiscreteStep L D t t' s s') (A : L) :
    D fc [] (HasImp.imp (HasImp.imp A (step s A))
      (HasImp.imp (step s (Sig.neg A)) (Sig.neg A))) :=
  BooleanTransform.deduction [] (HasImp.imp A (step s A)) _
    (BooleanTransform.deduction [HasImp.imp A (step s A)] (step s (Sig.neg A)) (Sig.neg A)
      (let Γ : List L := [step s (Sig.neg A), HasImp.imp A (step s A)]
       BooleanTransform.deduction Γ A HasBot.bot
         (let Δ : List L := A :: Γ
          Boolean.modusPonens (Boolean.closedIn Δ (stepClash ds A))
            (Boolean.conjIntro
              (Boolean.modusPonens
                (Boolean.assumption Δ (HasImp.imp A (step s A)) (by simp [Δ, Γ]))
                (Boolean.assumption Δ A (by simp [Δ])))
              (Boolean.assumption Δ (step s (Sig.neg A)) (by simp [Δ, Γ]))))))

/-- The one-step premise of the induction, at the invariance instance. -/
private def closeStep (ds : DiscreteStep L D t t' s s') (A : L) :
    D fc [] (HasImp.imp (HasImp.imp A (step s A))
      (prem Sig.top (Sig.neg A) (Sig.neg A) s)) :=
  BooleanTransform.deduction [] (HasImp.imp A (step s A)) _
    (BooleanTransform.deduction [HasImp.imp A (step s A)]
        (step s (body Sig.top (Sig.neg A) (Sig.neg A))) (Sig.neg A)
      (let Γ : List L :=
        [step s (body Sig.top (Sig.neg A) (Sig.neg A)), HasImp.imp A (step s A)]
       Boolean.modusPonens
         (Boolean.modusPonens (Boolean.closedIn Γ (stepContra ds A))
           (Boolean.assumption Γ (HasImp.imp A (step s A)) (by simp [Γ])))
         (eventMap s Γ HasBot.bot _ _ (bodyCollapse A)
           (Boolean.assumption Γ _ (by simp [Γ])))))

/-- `invariantRule`'s statement, derived from the generalizing induction rule.

The instance is `g := ⊤, e := ¬A, C := ¬A`, under which the rule's one-step body
`X(e ∨ (g ∧ C))` collapses to `X ¬A` and its conclusion `(⊤ U ¬A) → ¬A` flips against the
initialization into the universal conclusion. -/
def invariantOfInduction (ds : DiscreteStep L D t t' s s')
    (dsOpp : DiscreteStep L D t' t s' s) (hFrame : FrameClass.ZTime ≤ fc) (A : L) :
    D fc [] (HasImp.imp A (HasImp.imp (HasImp.imp A (step s A))
      (HasImp.imp (t.all (HasImp.imp A (step s A))) (t.all A)))) :=
  let stp : L := HasImp.imp A (step s A)
  let Pb : L := prem Sig.top (Sig.neg A) (Sig.neg A) s
  BooleanTransform.deduction [] A _
    (BooleanTransform.deduction [A] stp _
      (BooleanTransform.deduction [stp, A] (t.all stp) (t.all A)
        (let Γ : List L := [t.all stp, stp, A]
         let hA : D fc Γ A := Boolean.assumption Γ _ (by simp [Γ])
         let hStep : D fc Γ stp := Boolean.assumption Γ _ (by simp [Γ])
         let hFutureStep : D fc Γ (t.all stp) := Boolean.assumption Γ _ (by simp [Γ])
         let hNow : D fc Γ Pb :=
           Boolean.modusPonens (Boolean.closedIn Γ (closeStep ds A)) hStep
         let hG : D fc Γ (t.all Pb) :=
           Boolean.modusPonens
             (Boolean.modusPonens (Boolean.closedIn Γ (t.dist stp Pb))
               (Boolean.closedIn Γ (t.nec _ (closeStep ds A))))
             hFutureStep
         let hRule : D fc Γ (HasImp.imp (s.op Sig.top (Sig.neg A)) (Sig.neg A)) :=
           Boolean.modusPonens
             (Boolean.modusPonens
               (Boolean.closedIn Γ
                 (inductionRule ds dsOpp hFrame Sig.top (Sig.neg A) (Sig.neg A)))
               hNow)
             hG
         Boolean.modusPonens (Boolean.closedIn Γ (ds.allOfNotEv A))
           (BooleanTransform.deduction Γ (t.ev (Sig.neg A)) HasBot.bot
             (let Δ : List L := t.ev (Sig.neg A) :: Γ
              Boolean.modusPonens
                (Boolean.modusPonens
                  (Boolean.weakening hRule (List.subset_cons_self _ Γ))
                  (Boolean.modusPonens (Boolean.closedIn Δ (evToStrict s (Sig.neg A)))
                    (Boolean.assumption Δ _ (by simp [Δ]))))
                (Boolean.weakening hA (List.subset_cons_self _ Γ)))))))

/-- Apply ordinary invariance while retaining all current and persistent assumptions. -/
def invariant (ds : DiscreteStep L D t t' s s') (dsOpp : DiscreteStep L D t' t s' s)
    (hFrame : FrameClass.ZTime ≤ fc) (Γ : List L) {A : L}
    (hInit : D fc Γ A) (hNow : D fc Γ (HasImp.imp A (step s A)))
    (hScope : D fc Γ (t.all (HasImp.imp A (step s A)))) : D fc Γ (t.all A) :=
  Boolean.modusPonens
    (Boolean.modusPonens
      (Boolean.modusPonens
        (Boolean.closedIn Γ (invariantOfInduction ds dsOpp hFrame A)) hInit)
      hNow)
    hScope

/-- Present-inclusive invariance: ordinary invariance strengthened to retain the PRESENT
instance, concluding `A ∧ all A` where `invariant` concludes `all A`.

`Sig.and A (t.all A)` IS `TemporalBoolean.weakAll t A` — `weakAll` is a plain `def`, so the two
are the same term by `rfl`. The conclusion is written unfolded here deliberately: this module
imports `Temporal` and not `TemporalBoolean`, and naming `weakAll` would require a new import
edge that `check-metalogic-cycles.sh` polices against a frozen allowlist. The `liveness` tactics
re-read the conclusion as a present-inclusive universal at their own call sites, where
`TemporalBoolean` is in scope.

No new induction: `invariant` already takes the present `A` and the present one-step premise, so
the present conjunct is `hInit` itself and the rule is a repackaging. -/
def weakInvariant (ds : DiscreteStep L D t t' s s') (dsOpp : DiscreteStep L D t' t s' s)
    (hFrame : FrameClass.ZTime ≤ fc) (Γ : List L) {A : L}
    (hInit : D fc Γ A) (hNow : D fc Γ (HasImp.imp A (step s A)))
    (hScope : D fc Γ (t.all (HasImp.imp A (step s A)))) :
    D fc Γ (Sig.and A (t.all A)) :=
  Boolean.conjIntro hInit (invariant ds dsOpp hFrame Γ hInit hNow hScope)

end Rules

end Discrete

/-! ## The discrete-time capability class and its congruence step -/

/-- Integer-time capability: the two strict bundles NON-optionally, plus the discrete data over
them.

The two strict bundles are restated here rather than read off `Temporal`, and that is forced
rather than chosen. `Temporal` holds each as an `Option`, because a language with primitive
tenses and no strict operators supplies `none`; but `Discrete`'s own statement names the two
bundles as INDICES, and no field type can name the contents of an `Option` field. A language
reaching integer time has both operators by definition, so asserting them non-optionally is the
honest shape, and the duplication is two lines in each instance module — the same two values,
named once as `some _` for the rules that take an optional bundle and once bare for the rules
that take the discrete data.

A SIBLING of `Temporal`, not an extension, for the reason `TemporalAlways` records: a subclass
would be a candidate for every `[Temporal L D]` synthesis and would hand the discrete data's
axiom cost to every tense rule. -/
class TemporalDiscrete (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) [T : Temporal L D] where
  /-- The future direction's strict operator bundle. -/
  strictFuture : StrictTense L D (@Temporal.future L _ _ D T)
  /-- The past direction's strict operator bundle. -/
  strictPast : StrictTense L D (@Temporal.past L _ _ D T)
  /-- The two one-step bundles over them. -/
  discrete : Discrete L D (@Temporal.future L _ _ D T) (@Temporal.past L _ _ D T)
    strictFuture strictPast
  /-- Agreement with `Temporal`'s own optional field: the bundle above IS the one the `Temporal`
  instance offers, not a second, possibly different one. `rfl` at both existing instances. -/
  futureAgrees : @Temporal.strictFuture L _ _ D T = some strictFuture
  /-- The past mirror of `futureAgrees`. -/
  pastAgrees : @Temporal.strictPast L _ _ D T = some strictPast

section NarrowStep

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  [ConjElim L D] {t t' : Tense L D} {s : StrictTense L D t} {s' : StrictTense L D t'}

/-- The one-step operator with the NARROW demand: `x ↦ X x`, demanding `X` itself rather than
`G`, by this direction's one-step K.

The wide counterpart needs no discrete data and no declaration of its own: it is
`StrictTense.eventStep` at guard `⊥`, since `Sig.next φ` abbreviates `untl ⊥ φ`. The rewriter
selects between the two by whether the position's own scope is the one-step operator. Demand
monotonicity is the wide route either way — event monotonicity at the empty guard under the
direction's necessitation — since a closed necessitation for the one-step operator is gated on
the adjacent point existing and is not needed here. -/
def DiscreteStep.toStep (ds : DiscreteStep L D t t' s s') (fc : FrameClass) :
    Congruence.Step (Boolean.kit D fc) where
  wrap := Discrete.step s
  demand := Discrete.step s
  flips := false
  transfer A B := Discrete.stepK ds A B
  demandMono {A B} h := Boolean.modusPonens (s.monoEvent A B HasBot.bot) (t.nec _ h)

end NarrowStep

end FormalSystem.Theorems.ProofMode
