/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Boolean

/-!
# The Temporal interface class and the Temporal-family rules

One class per operator family. `Temporal` extends `Boolean` and carries the family's two
directions as `Tense` values: the future half and the past half are the SAME structure used
twice, so every direction-symmetric rule below is one declaration rather than a pair. A
language's `G`/`F` fill one slot and its `H`/`P` the other, and the rules reach both halves at
whichever slot the caller names.

Three further pieces of data hang off the family and are separated deliberately:

* `Reflection` carries time reflection — the one constructor-level function with no signature
  class of its own, so it is necessarily an interface field rather than a derived operator.
  Whole-judgment reflection is `ctxLift` over it, exactly as scope introduction is `ctxLift`
  over a tense.
* `StrictTense` carries one direction's strict binary operator, Until or Since, with the guard
  and event monotonicity rules and the introduction rule its statements name. The two strict
  operators are OPTIONAL fields, so a language taking `G` and `H` as primitives — `HasAllFuture`
  and `HasAllPast` without `HasUntl` and `HasSnce` — instantiates the tense halves and supplies
  neither bundle, and the rules that need a strict operator take the bundle as a parameter and
  are therefore unreachable without it. That separation is cheaper to honour here than to
  retrofit.
* `Always` carries `△` and `▽`, which join the two directions and name no modal operator. It is
  a bundle rather than a third `Tense` because its rules are not the tense rules: `△` projects
  onto the past, the present and the future, and `▽` is introduced from a witness in any of the
  three and eliminated three ways.

**Authoring constraint**, as in `Boolean.lean`: every argument a generic rule's premises do not
determine is EXPLICIT, the target context first of all. Each language's per-language rule names
are one-line instantiations of the rules here, supplied in that language's own instance module
under `Instances/`; nothing in this module names a language.

The frame-class rules are in `TemporalZTime.lean`, `TemporalDense.lean` and `TemporalRTime.lean`,
the linearity cases in `TemporalLinearity.lean`, and the rules whose conclusions also name a
Boolean connective in `TemporalBoolean.lean`.
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-! ## The interface -/

/-- One temporal direction and everything the Temporal family's core rules need from it: the
universal and existential operators of that direction, closed necessitation, closed K
distribution, temporal 4, eventuality monotonicity and the eventual-bind schema.

The future and the past halves are two values of this one structure, which is what makes each
rule below a single declaration rather than a mirrored pair. The dual is NOT derived here the
way `dualOf` derives `◇` from `□`: a language taking the tenses as primitives has its own `F`
and `P`, so the existential operator is supplied rather than computed. -/
structure Tense (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- The universal operator of this direction, `G` or `H`. -/
  all : L → L
  /-- The existential operator of this direction, `F` or `P`. -/
  ev : L → L
  /-- Closed necessitation for this direction. -/
  nec : ∀ {fc : FrameClass} (A : L), D fc [] A → D fc [] (all A)
  /-- Closed K distribution for this direction. -/
  dist : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (all (HasImp.imp A B)) (HasImp.imp (all A) (all B)))
  /-- Temporal 4: a universal guarantee of this direction iterates. -/
  four : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (all A) (all (all A)))
  /-- Monotonicity: a scoped implication maps an eventuality of this direction. -/
  mono : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (all (HasImp.imp A B)) (HasImp.imp (ev A) (ev B)))
  /-- Bind: a scoped guarantee of a further eventuality collapses the nesting. -/
  bind : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (all (HasImp.imp A (ev B))) (HasImp.imp (ev A) (ev B)))

/-- One direction's strict binary operator — Until or Since — with the three closed schemata the
guard, event and introduction rules name. The operator is **guard first**: `op guard event`,
the source calculus's convention, preserved here because the rules below pass their arguments
positionally.

This is a bundle rather than three further `Tense` fields because it is exactly what a
tense-primitive language does NOT have: `Temporal` holds it as an `Option`, so a language with
`HasAllFuture`/`HasAllPast` and no `HasUntl`/`HasSnce` supplies `none` and the rules taking this
bundle as a parameter are unreachable at it. -/
structure StrictTense (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (t : Tense L D) where
  /-- The strict binary operator of this direction, guard first. -/
  op : L → L → L
  /-- Guard monotonicity: weaken the guard under this direction's universal scope. -/
  monoGuard : ∀ {fc : FrameClass} (g g' e : L),
    D fc [] (HasImp.imp (t.all (HasImp.imp g g')) (HasImp.imp (op g e) (op g' e)))
  /-- Event monotonicity: map the event under this direction's universal scope. -/
  monoEvent : ∀ {fc : FrameClass} (e e' g : L),
    D fc [] (HasImp.imp (t.all (HasImp.imp e e')) (HasImp.imp (op g e) (op g e')))
  /-- Introduction from a persistent guard and an eventual event. -/
  introRule : ∀ {fc : FrameClass} (g e : L),
    D fc [] (HasImp.imp (t.all g) (HasImp.imp (t.ev e) (op g e)))

/-- Time reflection: the map exchanging the two directions, its closed rule, its distribution
over implication, and the proof that it is an involution.

There is no signature class for it — it is a constructor-level transformation of a whole formula
rather than an operator — so it is necessarily an interface field. Whole-judgment reflection is
then `Boolean.ctxLift` over it, the same recursion scope introduction uses. -/
structure Reflection (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) where
  /-- The reflection map on formulas. -/
  map : L → L
  /-- The closed reflection rule: a theorem's reflection is a theorem. -/
  closed : ∀ {fc : FrameClass} (A : L), D fc [] A → D fc [] (map A)
  /-- Reflection distributes over implication. In both existing languages this holds
  definitionally and the field is the identity schema; it is a field so that a language whose
  reflection is not a structural recursion can supply a proof instead. -/
  dist : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (map (HasImp.imp A B)) (HasImp.imp (map A) (map B)))
  /-- Reflection is an involution. -/
  involution : ∀ (A : L), map (map A) = A

/-- `△` and `▽` together with the schemata their rules name: necessitation and K distribution
for `△`, the three projections of an `△` fact onto the past, the present and the future, the
three introductions of a `▽` fact from a witness in one of those directions, and the three-way
disjunction a `▽` fact reduces to.

A bundle rather than a third `Tense` because its rules are not the tense rules. `△φ` is
`Hφ ∧ (φ ∧ Gφ)` and `▽φ` is `¬△¬φ` in both existing languages, but every member here is stated
about `△` and `▽` directly, never through an unfolding: folding and unfolding the two is
views-tier work. -/
structure Always (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (future past : Tense L D) where
  /-- The `△` operator. -/
  all : L → L
  /-- The `▽` operator. -/
  ev : L → L
  /-- Closed `△` necessitation. -/
  nec : ∀ {fc : FrameClass} (A : L), D fc [] A → D fc [] (all A)
  /-- Closed `△` K distribution. -/
  dist : ∀ {fc : FrameClass} (A B : L),
    D fc [] (HasImp.imp (all (HasImp.imp A B)) (HasImp.imp (all A) (all B)))
  /-- An `△` fact holds throughout the strict past. -/
  toPast : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp (all A) (past.all A))
  /-- An `△` fact holds at the present point. -/
  toPresent : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp (all A) A)
  /-- An `△` fact holds throughout the strict future. -/
  toFuture : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp (all A) (future.all A))
  /-- A present-point fact is a `▽` fact. -/
  fromPresent : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp A (ev A))
  /-- A past witness is a `▽` fact. -/
  fromPast : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp (past.ev A) (ev A))
  /-- A future witness is a `▽` fact. -/
  fromFuture : ∀ {fc : FrameClass} (A : L), D fc [] (HasImp.imp (future.ev A) (ev A))
  /-- A `▽` fact is one of a past witness, the present point, or a future witness, in that
  order and right-associated. -/
  toOr : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (ev A) (Sig.or (past.ev A) (Sig.or A (future.ev A))))

/-- The Temporal-family interface: a `Boolean` language with a future half, a past half, time
reflection and — for a language built on the strict binary operators rather than on primitive
tenses — the two strict bundles.

`△` and `▽` are NOT fields here: they live in the sibling `TemporalAlways` class below, whose
docstring records the measurement that put them there. -/
class Temporal (L : Type) [HasBot L] [HasImp L] (D : FrameClass → List L → L → Type)
    extends Boolean L D where
  /-- The future half: `G` and `F`. -/
  future : Tense L D
  /-- The past half: `H` and `P`. -/
  past : Tense L D
  /-- Time reflection, exchanging the two halves. -/
  reflection : Reflection L D
  /-- Until, in a language that has it. -/
  strictFuture : Option (StrictTense L D future)
  /-- Since, in a language that has it. -/
  strictPast : Option (StrictTense L D past)

/-- `△` and `▽`, in a capability class of its own rather than among `Temporal`'s fields.

The reason is the measured one `ConjElim` and `BooleanTransform` record on the Boolean side: a
rule stated over a class depends on the WHOLE instance it resolves, so every field's axiom
profile joins the profile of every rule reaching that instance. Measured per supplier at TM, ten
of `Always`'s eleven proof fields are classical (`alwaysNecessitation` alone is `[propext]`;
`alwaysKDist`, the three `△` projections, the three `▽` introductions and `sometimesToOr` are
each `[propext, Classical.choice, Quot.sound]`), so no field-level split inside the bundle
helps — the bundle itself is what makes a `Temporal` instance classical. With `always` here, a
`Temporal` instance carries only its two `Tense` halves, its reflection and its two strict
bundles, each of which is `[propext]` at TM, and a congruence step or tense rule resolved off the
goal's own `Temporal` instance costs no more than it uses.

The class is a SIBLING of `Temporal`, not an extension of it, for the same reason: a subclass
would be a candidate for every `[Temporal L D]` synthesis and would hand `always`'s cost back to
the rules this split exists to keep cheap. It takes the `Temporal` instance as a parameter
because `Always`'s own statement names the two halves' operators; nothing constrains that
parameter at a use site, so synthesis reads it off the instance it finds. -/
class TemporalAlways (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) [T : Temporal L D] where
  /-- `△` and `▽`, which join the two halves. -/
  always : Always L D (@Temporal.future L _ _ D T) (@Temporal.past L _ _ D T)

namespace Temporal

/-! ## Generic Temporal rules

Each rule is proved once, over a direction given as a parameter, so a language reaches the
future and the past halves of the family through the same declarations. The frame class, the
object context and the derivation family are explicit wherever the premises leave them
undetermined.
-/

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}

/-! ### Scope introduction and scoped distribution -/

/-- Scope introduction for a direction: lift the whole object context under its universal
operator. TM's `generalizedTemporalK` and `generalizedPastK` are this declaration at the two
halves, and so are TM⁺'s. -/
def scopeIntro (t : Tense L D) (Γ : List L) (φ : L) (d : D fc Γ φ) :
    D fc (Γ.map t.all) (t.all φ) :=
  Boolean.ctxLift t.all (fun A h => t.nec A h) (fun A B => t.dist A B) Γ φ d

/-- Distribute a universally scoped implication of a direction. The contextual form of that
direction's K distribution. -/
def scopeMp (t : Tense L D) {Γ : List L} {A B : L}
    (hAB : D fc Γ (t.all (HasImp.imp A B))) (hA : D fc Γ (t.all A)) :
    D fc Γ (t.all B) :=
  Boolean.modusPonens (Boolean.modusPonens (Boolean.closedIn Γ (t.dist A B)) hAB) hA

/-- Temporal 4 as a scope-carrying rule: a universal guarantee of a direction enters that
direction's scope intact, so a body entered under it — or at an eventuality witness — still has
the guarantee. -/
def allKeep (t : Tense L D) {Γ : List L} {A : L}
    (h : D fc Γ (t.all A)) : D fc Γ (t.all (t.all A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (t.four A)) h

/-! ### Eventualities -/

/-- Map an eventuality of a direction through an implication that holds throughout it. A
current-point implication does not suffice: the guarantee is needed at the point the eventuality
selects. -/
def evConsequence (t : Tense L D) {Γ : List L} {A B : L}
    (hMap : D fc Γ (t.all (HasImp.imp A B))) (hA : D fc Γ (t.ev A)) :
    D fc Γ (t.ev B) :=
  Boolean.modusPonens (Boolean.modusPonens (Boolean.closedIn Γ (t.mono A B)) hMap) hA

/-- Apply an eventual guarantee at an eventuality of the same direction, then collapse the
nested eventuality. -/
def evBind (t : Tense L D) {Γ : List L} {A B : L}
    (hMap : D fc Γ (t.all (HasImp.imp A (t.ev B)))) (hA : D fc Γ (t.ev A)) :
    D fc Γ (t.ev B) :=
  Boolean.modusPonens (Boolean.modusPonens (Boolean.closedIn Γ (t.bind A B)) hMap) hA

/-! ### The strict binary operators

Each rule takes the bundle as a parameter, so it is reachable only at a language that supplies
one. Nothing below is written twice for Until and Since.
-/

/-- Weaken a strict guard using an implication scoped to that direction. -/
def strictGuard {t : Tense L D} (s : StrictTense L D t) {Γ : List L} {g g' e : L}
    (hMap : D fc Γ (t.all (HasImp.imp g g'))) (h : D fc Γ (s.op g e)) :
    D fc Γ (s.op g' e) :=
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (s.monoGuard g g' e)) hMap) h

/-- Map a strict event using an implication scoped to that direction, preserving the guard and
the operand order. -/
def strictEvent {t : Tense L D} (s : StrictTense L D t) {Γ : List L} {e e' g : L}
    (hMap : D fc Γ (t.all (HasImp.imp e e'))) (h : D fc Γ (s.op g e)) :
    D fc Γ (s.op g e') :=
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (s.monoEvent e e' g)) hMap) h

/-- Introduce a strict operator from a persistent guard and an eventual event. -/
def strictIntro {t : Tense L D} (s : StrictTense L D t) {Γ : List L} {g e : L}
    (hGuard : D fc Γ (t.all g)) (hEvent : D fc Γ (t.ev e)) :
    D fc Γ (s.op g e) :=
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (s.introRule g e)) hGuard) hEvent

/-! ### Whole-judgment time reflection -/

/-- Reflect a derivation together with its whole object context: the same `ctxLift` recursion
scope introduction uses, over the reflection map instead of a tense operator. -/
def reflectAll (r : Reflection L D) (Γ : List L) (A : L) (d : D fc Γ A) :
    D fc (Γ.map r.map) (r.map A) :=
  Boolean.ctxLift r.map (fun A h => r.closed A h) (fun A B => r.dist A B) Γ A d

omit [Boolean L D] [BooleanTransform L D] in
/-- Reflecting a context twice returns it. -/
theorem reflectAll_involution (r : Reflection L D) (Γ : List L) :
    (Γ.map r.map).map r.map = Γ := by
  simp [List.map_map, Function.comp_def, r.involution]

/-- Goal-direction reflection: prove a goal from its reflection over the reflected context. -/
def reflectBack (r : Reflection L D) {Γ : List L} {A : L}
    (h : D fc (Γ.map r.map) (r.map A)) : D fc Γ A := by
  have d := reflectAll r _ _ h
  rwa [reflectAll_involution, r.involution] at d

/-! ### Always and sometimes

Each rule reaches a member of the `Always` bundle and nothing else in this namespace. The three
`△` projections and the three `▽` introductions are one line each; the elimination is the only
one with structure, and it is the one `toOr` exists for.
-/

/-- Scope introduction for `△`: lift the whole object context under it. -/
def alwaysIntro {f p : Tense L D} (a : Always L D f p) (Γ : List L) (φ : L) (d : D fc Γ φ) :
    D fc (Γ.map a.all) (a.all φ) :=
  Boolean.ctxLift a.all (fun A h => a.nec A h) (fun A B => a.dist A B) Γ φ d

/-- Distribute an `△`-scoped implication. -/
def alwaysScopeMp {f p : Tense L D} (a : Always L D f p) {Γ : List L} {A B : L}
    (hAB : D fc Γ (a.all (HasImp.imp A B))) (hA : D fc Γ (a.all A)) : D fc Γ (a.all B) :=
  Boolean.modusPonens (Boolean.modusPonens (Boolean.closedIn Γ (a.dist A B)) hAB) hA

/-- Use an `△` fact in the strict past. -/
def alwaysUsePast {f p : Tense L D} (a : Always L D f p) {Γ : List L} {A : L}
    (h : D fc Γ (a.all A)) : D fc Γ (p.all A) :=
  Boolean.modusPonens (Boolean.closedIn Γ (a.toPast A)) h

/-- Use an `△` fact at the present point. -/
def alwaysUseNow {f p : Tense L D} (a : Always L D f p) {Γ : List L} {A : L}
    (h : D fc Γ (a.all A)) : D fc Γ A :=
  Boolean.modusPonens (Boolean.closedIn Γ (a.toPresent A)) h

/-- Use an `△` fact in the strict future. -/
def alwaysUseFuture {f p : Tense L D} (a : Always L D f p) {Γ : List L} {A : L}
    (h : D fc Γ (a.all A)) : D fc Γ (f.all A) :=
  Boolean.modusPonens (Boolean.closedIn Γ (a.toFuture A)) h

/-- Introduce `▽` from a present-point fact. -/
def evNow {f p : Tense L D} (a : Always L D f p) {Γ : List L} {A : L}
    (h : D fc Γ A) : D fc Γ (a.ev A) :=
  Boolean.modusPonens (Boolean.closedIn Γ (a.fromPresent A)) h

/-- Introduce `▽` from a past witness. -/
def evPast {f p : Tense L D} (a : Always L D f p) {Γ : List L} {A : L}
    (h : D fc Γ (p.ev A)) : D fc Γ (a.ev A) :=
  Boolean.modusPonens (Boolean.closedIn Γ (a.fromPast A)) h

/-- Introduce `▽` from a future witness. -/
def evFuture {f p : Tense L D} (a : Always L D f p) {Γ : List L} {A : L}
    (h : D fc Γ (f.ev A)) : D fc Γ (a.ev A) :=
  Boolean.modusPonens (Boolean.closedIn Γ (a.fromFuture A)) h

/-! ### Three-way case analysis

The one nested-elimination proof every three-way temporal case rule is built from, in the two
associations the sources this project reaches actually carry. `evCases` just below and the four
linearity rules in `TemporalLinearity.lean` are all applications of these two declarations:
the per-language rules differ only in which schema supplies the disjunction and in which order
its disjuncts arrive, never in the proof.

Their statements name only Boolean connectives, so they would sit as well in `Boolean.lean`.
They are here because the Temporal family is their only consumer and because `evCases` below
needs them in this module.
-/

/-- Three-way elimination of a RIGHT-associated disjunction, `A ∨ (B ∨ C)`. -/
def linearCasesR (Γ : List L) (A B C X : L)
    (hOr : D fc Γ (Sig.or A (Sig.or B C)))
    (hA : D fc Γ (HasImp.imp A X)) (hB : D fc Γ (HasImp.imp B X))
    (hC : D fc Γ (HasImp.imp C X)) : D fc Γ X :=
  let inner : L := Sig.or B C
  let hInner : D fc Γ (HasImp.imp inner X) :=
    BooleanTransform.deduction Γ inner X
      (BooleanTransform.orElim (inner :: Γ) B C X
        (Boolean.assumption (inner :: Γ) inner List.mem_cons_self)
        (Boolean.weakening hB (List.subset_cons_self inner Γ))
        (Boolean.weakening hC (List.subset_cons_self inner Γ)))
  BooleanTransform.orElim Γ A inner X hOr hA hInner

/-- Three-way elimination of a LEFT-associated disjunction, `(A ∨ B) ∨ C`. The mirror image of
`linearCasesR`: the outer step splits the left PAIR from the third disjunct. -/
def linearCasesL (Γ : List L) (A B C X : L)
    (hOr : D fc Γ (Sig.or (Sig.or A B) C))
    (hA : D fc Γ (HasImp.imp A X)) (hB : D fc Γ (HasImp.imp B X))
    (hC : D fc Γ (HasImp.imp C X)) : D fc Γ X :=
  let outer : L := Sig.or A B
  let hOuter : D fc Γ (HasImp.imp outer X) :=
    BooleanTransform.deduction Γ outer X
      (BooleanTransform.orElim (outer :: Γ) A B X
        (Boolean.assumption (outer :: Γ) outer List.mem_cons_self)
        (Boolean.weakening hA (List.subset_cons_self outer Γ))
        (Boolean.weakening hB (List.subset_cons_self outer Γ)))
  BooleanTransform.orElim Γ outer C X hOr hOuter hC

/-- Three-way elimination of a `▽` fact, in past, present, future order.

`toOr` turns the `▽` fact into `Pφ ∨ (φ ∨ Fφ)` — right-associated, in that order — and
`linearCasesR` discharges the three branches against the premises in the same order. -/
def evCases {f p : Tense L D} (a : Always L D f p) (Γ : List L) {A X : L}
    (h : D fc Γ (a.ev A))
    (hPast : D fc Γ (HasImp.imp (p.ev A) X))
    (hPresent : D fc Γ (HasImp.imp A X))
    (hFuture : D fc Γ (HasImp.imp (f.ev A) X)) : D fc Γ X :=
  linearCasesR Γ (p.ev A) A (f.ev A) X
    (Boolean.modusPonens (Boolean.closedIn Γ (a.toOr A)) h)
    hPast hPresent hFuture

end Rules

end Temporal

section Projections

/-! ## The rewriter's congruence steps, read off the bundles

`Congruence.Step` is the positional rewriter's unit of transport: a `wrap` naming the position,
the `demand` under which a replacement at that position must hold, the polarity, the closed
transfer theorem, and closed monotonicity of the demand. Each projection below builds one from a
bundle the goal's own `Temporal` instance supplies, so the rewriter resolves a step from the goal
rather than selecting a per-language name.
-/

variable {L : Type} [HasBot L] [HasImp L] {D : FrameClass → List L → L → Type}
  [Boolean L D]

/-- Closed monotonicity of a direction's universal scope: distribution applied to the
necessitation of the premise. The rewriter's `demandMono` at every position whose demand is
`G` or `H`. -/
def Tense.scopeMono (t : Tense L D) {fc : FrameClass} {A B : L}
    (h : D fc [] (HasImp.imp A B)) : D fc [] (HasImp.imp (t.all A) (t.all B)) :=
  Boolean.modusPonens (t.dist A B) (t.nec _ h)

/-- The body of this direction's universal operator: `x ↦ G x` (or `x ↦ H x`), demanding the
same operator, by the direction's own K distribution. -/
def Tense.toStep (t : Tense L D) (fc : FrameClass) :
    Congruence.Step (Boolean.kit D fc) where
  wrap := t.all
  demand := t.all
  flips := false
  transfer := t.dist
  demandMono h := t.scopeMono h

/-- The GUARD of this direction's strict operator at a fixed event: `x ↦ x U e`, demanding the
direction's universal scope. -/
def StrictTense.guardStep {t : Tense L D} (s : StrictTense L D t) (event : L)
    (fc : FrameClass) : Congruence.Step (Boolean.kit D fc) where
  wrap x := s.op x event
  demand := t.all
  flips := false
  transfer A B := s.monoGuard A B event
  demandMono h := t.scopeMono h

/-- The EVENT of this direction's strict operator at a fixed guard: `x ↦ g U x`, demanding the
direction's universal scope. -/
def StrictTense.eventStep {t : Tense L D} (s : StrictTense L D t) (guard : L)
    (fc : FrameClass) : Congruence.Step (Boolean.kit D fc) where
  wrap x := s.op guard x
  demand := t.all
  flips := false
  transfer A B := s.monoEvent A B guard
  demandMono h := t.scopeMono h

/-- The one-step operator with the WIDE demand: `x ↦ X x`, demanding `G`. This is `eventStep`
at the empty guard — `Sig.next φ` abbreviates `untl ⊥ φ` — kept as its own name because the
rewriter selects between the two one-step demands by position and reads this one by name. The
NARROW counterpart, demanding `X` itself, needs the discrete bundle's one-step K and is
`DiscreteStep.toNarrowStep` in `TemporalZTime.lean`. -/
def StrictTense.stepWideStep {t : Tense L D} (s : StrictTense L D t) (fc : FrameClass) :
    Congruence.Step (Boolean.kit D fc) :=
  s.eventStep HasBot.bot fc

end Projections

end FormalSystem.Theorems.ProofMode
