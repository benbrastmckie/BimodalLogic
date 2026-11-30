/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.ModalBoolean
import FormalSystem.Theorems.ProofMode.Temporal

/-!
# The TemporalBoolean interaction class and its rules

One class per interaction, extending exactly the families it joins. `TemporalBoolean` extends
`Temporal` — and so, through it, `Boolean` — and adds exactly one bundle: the two CONNECTING
schemata, `⊢ A → G(P A)` and `⊢ A → H(F A)`, which are the only members of this interaction a
language has to supply rather than derive. Both are primitives of both existing calculi.

Everything else is DERIVED, and every derived rule is stated over a DIRECTION GIVEN AS A
PARAMETER, exactly as the Temporal family's rules are, so one proof each serves the future and
the past halves. The leads-to vocabulary is the clearest case: `leadsToConseq`,
`leadsToCompose`, `progressConseq` and `progressDisj` are four declarations covering what used
to be eight, four per direction.

Each rule's conclusion names both a temporal operator and a Boolean connective — a conjoined
eventuality, or a progress guarantee stated as an object-language implication — which is the
conclusion-keyed test that files it here rather than in the Temporal family.

The closed propositional schemata the scoped compositions necessitate (`Boolean.pairing`,
`Boolean.impTransFormula`, `Boolean.casesFormula`) are stated once in `Boolean.lean`: a closed
formula can be necessitated and then distributed under any operator, which is the whole
mechanism of every rule below.

## Why the ModalTemporalBoolean interface is declared here too

The `Crossing` bundle and the `ModalTemporalBoolean` class sit at the end of this module rather
than in `ModalTemporalBoolean.lean`, and the siting is forced by a gate rather than chosen.
`check-module-invariants.sh`'s C38 reads the declaration spans of
`ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean` and classifies each span by its
RESULT TYPE; a `structure` or `class` span has no result type, so C38 would report it as an
unclassifiable declaration and refuse to trust its own matcher. The interaction's per-language
rule names stay in those two files, which is what C38 exists to police; the interface
declarations they are stated over have to live below the instance modules, and this is the last
module below them that both joined families reach. `import ModalBoolean` above is for exactly
that: it is a forward edge in the architecture record's own import order (Boolean, Modal,
Temporal, ModalBoolean, TemporalBoolean, ModalTemporalBoolean).
-/

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-- The two connecting schemata, the cross-direction primitives this interaction needs: what
holds now held in the past of every future point, and will hold in the future of every past
point. They are the only members of the TemporalBoolean interaction a language supplies rather
than derives, and a bundle rather than two class fields so that the rules over them take them as
a parameter, as every other bundle in the interface does. -/
structure Connect (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (future past : Tense L D) where
  /-- `⊢ A → G(P A)`: what holds now is past at every strictly future point. -/
  toPastEv : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp A (future.all (past.ev A)))
  /-- `⊢ A → H(F A)`: what holds now is future at every strictly past point. -/
  toFutureEv : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp A (past.all (future.ev A)))

/-- The TemporalBoolean interaction: a `Temporal` language together with the two connecting
schemata. -/
class TemporalBoolean (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) extends Temporal L D where
  /-- The two cross-direction connecting schemata. -/
  connect : Connect L D future past

namespace TemporalBoolean

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}

/-! ### Conjoined eventualities -/

/-- A persistent fact joins an eventuality of the same direction, as a closed formula:
`⊢ all φ → (ev ψ → ev (φ ∧ ψ))`. Necessitate `pairing`, distribute it under the direction's
universal operator, then map the eventuality through the result. -/
def evAndFormula (t : Tense L D) (φ ψ : L) :
    D fc [] (HasImp.imp (t.all φ) (HasImp.imp (t.ev ψ) (t.ev (Sig.and φ ψ)))) :=
  Boolean.impTrans
    (Boolean.modusPonens (t.dist φ (HasImp.imp ψ (Sig.and φ ψ)))
      (t.nec _ (Boolean.pairing (D := D) φ ψ)))
    (t.mono ψ (Sig.and φ ψ))

/-- Join a persistent fact with an eventuality of the same direction, without exposing the
eventuality's time. -/
def evAnd (t : Tense L D) (Γ : List L) {φ ψ : L}
    (hφ : D fc Γ (t.all φ)) (hψ : D fc Γ (t.ev ψ)) :
    D fc Γ (t.ev (Sig.and φ ψ)) :=
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (evAndFormula t φ ψ)) hφ) hψ

/-! ### Scoped composition of implications -/

/-- Transitivity of implication under a direction's universal scope, as a closed formula:
`⊢ all(φ → X) → (all(X → Y) → all(φ → Y))`. The necessitation of
`Boolean.impTransFormula`, distributed twice. -/
def scopeImpTrans (t : Tense L D) (φ X Y : L) :
    D fc [] (HasImp.imp (t.all (HasImp.imp φ X))
      (HasImp.imp (t.all (HasImp.imp X Y)) (t.all (HasImp.imp φ Y)))) :=
  Boolean.impTrans
    (Boolean.modusPonens
      (t.dist (HasImp.imp φ X)
        (HasImp.imp (HasImp.imp X Y) (HasImp.imp φ Y)))
      (t.nec _ (Boolean.impTransFormula D φ X Y)))
    (t.dist (HasImp.imp X Y) (HasImp.imp φ Y))

/-- Compose two persistent progress guarantees, retaining the second through temporal 4.

The second guarantee is `all(ψ → ev χ)`; temporal 4 makes it persistent inside the first's
scope, and the direction's own bind schema — necessitated and distributed — turns it into the
bridge `all(ev ψ → ev χ)`. Scoped transitivity then composes. -/
def progressCompose (t : Tense L D) (Γ : List L) {φ ψ χ : L}
    (hφψ : D fc Γ (t.all (HasImp.imp φ (t.ev ψ))))
    (hψχ : D fc Γ (t.all (HasImp.imp ψ (t.ev χ)))) :
    D fc Γ (t.all (HasImp.imp φ (t.ev χ))) :=
  let bridge : D fc Γ (t.all (HasImp.imp (t.ev ψ) (t.ev χ))) :=
    Boolean.modusPonens
      (Boolean.closedIn Γ
        (Boolean.modusPonens
          (t.dist (t.all (HasImp.imp ψ (t.ev χ))) (HasImp.imp (t.ev ψ) (t.ev χ)))
          (t.nec _ (t.bind ψ χ))))
      (Temporal.allKeep t hψχ)
  Boolean.modusPonens
    (Boolean.modusPonens (Boolean.closedIn Γ (scopeImpTrans t φ (t.ev ψ) (t.ev χ))) hφψ)
    bridge

/-! ### Leads-to: consequence, composition and cases

The current leads-to form is `φ → ev ψ`; the persistent form is `all(φ → ev ψ)`. Four
declarations cover both directions and both forms.
-/

/-- Current leads-to consequence: strengthen the source now, weaken the target under the
direction's universal scope. -/
def leadsToConseq (t : Tense L D) (Γ : List L) {φ' φ ψ ψ' : L}
    (hPre : D fc Γ (HasImp.imp φ' φ))
    (hPost : D fc Γ (t.all (HasImp.imp ψ ψ')))
    (h : D fc Γ (HasImp.imp φ (t.ev ψ))) :
    D fc Γ (HasImp.imp φ' (t.ev ψ')) :=
  BooleanTransform.deduction Γ φ' (t.ev ψ')
    (let Δ : List L := φ' :: Γ
     let sub : Γ ⊆ Δ := List.subset_cons_self φ' Γ
     Temporal.evConsequence t (Boolean.weakening hPost sub)
       (Boolean.modusPonens (Boolean.weakening h sub)
         (Boolean.modusPonens (Boolean.weakening hPre sub)
           (Boolean.assumption Δ φ' List.mem_cons_self))))

/-- The closed form of `leadsToConseq`, which the persistent version necessitates. Obtained by
applying the rule itself at the three-assumption context, not by a second proof. -/
def leadsToConseqFormula (t : Tense L D) (φ' φ ψ ψ' : L) :
    D fc [] (HasImp.imp (HasImp.imp φ' φ)
      (HasImp.imp (t.all (HasImp.imp ψ ψ'))
        (HasImp.imp (HasImp.imp φ (t.ev ψ)) (HasImp.imp φ' (t.ev ψ'))))) :=
  let g1 : List L := [HasImp.imp φ' φ]
  let g2 : List L := t.all (HasImp.imp ψ ψ') :: g1
  let g3 : List L := HasImp.imp φ (t.ev ψ) :: g2
  BooleanTransform.deduction [] (HasImp.imp φ' φ) _
    (BooleanTransform.deduction g1 (t.all (HasImp.imp ψ ψ')) _
      (BooleanTransform.deduction g2 (HasImp.imp φ (t.ev ψ)) _
        (leadsToConseq t g3
          (Boolean.assumption g3 (HasImp.imp φ' φ) (by simp [g3, g2, g1]))
          (Boolean.assumption g3 (t.all (HasImp.imp ψ ψ')) (by simp [g3, g2, g1]))
          (Boolean.assumption g3 (HasImp.imp φ (t.ev ψ)) List.mem_cons_self))))

/-- A current leads-to followed by a persistent one. -/
def leadsToCompose (t : Tense L D) (Γ : List L) {φ ψ χ : L}
    (h : D fc Γ (HasImp.imp φ (t.ev ψ)))
    (hNext : D fc Γ (t.all (HasImp.imp ψ (t.ev χ)))) :
    D fc Γ (HasImp.imp φ (t.ev χ)) :=
  BooleanTransform.deduction Γ φ (t.ev χ)
    (let Δ : List L := φ :: Γ
     let sub : Γ ⊆ Δ := List.subset_cons_self φ Γ
     Temporal.evBind t (Boolean.weakening hNext sub)
       (Boolean.modusPonens (Boolean.weakening h sub)
         (Boolean.assumption Δ φ List.mem_cons_self)))

/-- Persistent leads-to consequence: all three premises are scoped, and temporal 4 retains the
target weakening inside the persistent body. -/
def progressConseq (t : Tense L D) (Γ : List L) {φ' φ ψ ψ' : L}
    (hPre : D fc Γ (t.all (HasImp.imp φ' φ)))
    (hPost : D fc Γ (t.all (HasImp.imp ψ ψ')))
    (h : D fc Γ (t.all (HasImp.imp φ (t.ev ψ)))) :
    D fc Γ (t.all (HasImp.imp φ' (t.ev ψ'))) :=
  Temporal.scopeMp t
    (Temporal.scopeMp t
      (Temporal.scopeMp t
        (Boolean.closedIn Γ (t.nec _ (leadsToConseqFormula t φ' φ ψ ψ'))) hPre)
      (Temporal.allKeep t hPost))
    h

/-- Persistent finite-case composition: two persistent progress guarantees with a common target
cover their disjoined source. Iterate for more cases. -/
def progressDisj (t : Tense L D) (Γ : List L) {φ₁ φ₂ ψ : L}
    (h₁ : D fc Γ (t.all (HasImp.imp φ₁ (t.ev ψ))))
    (h₂ : D fc Γ (t.all (HasImp.imp φ₂ (t.ev ψ)))) :
    D fc Γ (t.all (HasImp.imp (Sig.or φ₁ φ₂) (t.ev ψ))) :=
  Temporal.scopeMp t
    (Temporal.scopeMp t
      (Boolean.closedIn Γ (t.nec _ (Boolean.casesFormula D φ₁ φ₂ (t.ev ψ)))) h₁)
    h₂

/-! ### The connecting rules -/

/-- What holds now is past at every strictly future point. -/
def connectForward {f p : Tense L D} (c : Connect L D f p) (Γ : List L) {A : L}
    (h : D fc Γ A) : D fc Γ (f.all (p.ev A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (c.toPastEv A)) h

/-- What holds now is future at every strictly past point. -/
def connectBackward {f p : Tense L D} (c : Connect L D f p) (Γ : List L) {A : L}
    (h : D fc Γ A) : D fc Γ (p.all (f.ev A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (c.toFutureEv A)) h

end Rules

end TemporalBoolean

/-! ## The ModalTemporalBoolean interaction

A necessity crossing into a strict temporal scope. The three crossing schemata plus MF are the
only members a language supplies; everything else — the three scope rules and the two
reach-through formulas — is derived, and derived over a NECESSITY OPERATOR GIVEN AS A PARAMETER,
so the `⊡` section of this interaction is the same declarations at a second `Crossing` value.

Neither existing calculus has a `⊡`-into-temporal-scope schema, so neither supplies a second
bundle today and the `⊡` rules are unreachable at both — the record's "behind the optional
stability bundle", realised as instance absence rather than as an exception written into an
elaborator. A language that gains one supplies a `Crossing` at its own stability operator in its
own instance module and reaches all five rules with no further proof.
-/

/-- One necessity operator's crossing into the temporal scopes: the three schemata carrying an
`op` fact into a `G`, `H` or `△` scope with its `op` intact, plus MF, which puts the scope under
the operator instead.

`intoAlways` is a field rather than a composition of `intoFuture`, `intoPast` and the identity at
the present point: `△` is an opaque operator here, not the conjunction it unfolds to, so the
three parts cannot be recombined generically. `intoPast` is likewise a field rather than the time
reflection of `intoFuture`, since reflection's commutation with the operator is not available
generically. -/
structure Crossing (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) (n : Necessity L D)
    (future past : Tense L D) (always : Always L D future past) where
  /-- TF: `⊢ op A → G(op A)`. -/
  intoFuture : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (n.operator A) (future.all (n.operator A)))
  /-- TR, TF's time reflection: `⊢ op A → H(op A)`. -/
  intoPast : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (n.operator A) (past.all (n.operator A)))
  /-- `⊢ op A → △(op A)`. -/
  intoAlways : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (n.operator A) (always.all (n.operator A)))
  /-- MF: `⊢ op A → op(G A)`. -/
  underFuture : ∀ {fc : FrameClass} (A : L),
    D fc [] (HasImp.imp (n.operator A) (n.operator (future.all A)))

/-- The ModalTemporalBoolean interaction: a language that is both a `ModalBoolean` and a
`TemporalBoolean`, together with its necessity operator's crossing into the temporal scopes. -/
class ModalTemporalBoolean (L : Type) [HasBot L] [HasImp L]
    (D : FrameClass → List L → L → Type) extends ModalBoolean L D, TemporalBoolean L D where
  /-- `△`/`▽`, carried here rather than reached through `TemporalAlways`.

  `△` left `Temporal` so that a tense rule or congruence step resolved off a `Temporal` instance
  does not pay the classical cost of the `Always` suppliers it never touches. The crossing below
  is the opposite case: `intoAlways` genuinely names `△`, so this interaction carries the bundle
  it uses. The sibling capability class cannot supply it, because its `Temporal` parameter would
  have to be unified with the one this class derives through `TemporalBoolean`, and a parent
  projection of a structure literal is not the separately declared instance. -/
  always : Always L D future past
  /-- The crossing for the necessity operator every modal language has. -/
  boxCrossing : Crossing L D box future past always

namespace ModalTemporalBoolean

section Rules

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}
  {n : Necessity L D} {f p : Tense L D} {a : Always L D f p}

/-! ### Scope rules

These come first, as the record's within-module ordering requires: each carries a fact INTO a
scope at the level of judgments, and each statement names a modal and a temporal operator and no
connective. The scope rule for the target then removes the temporal operator, leaving the fact
in the body.
-/

/-- An `op` fact enters a `G` scope intact. -/
def necIntoFuture (c : Crossing L D n f p a) (Γ : List L) {A : L}
    (h : D fc Γ (n.operator A)) : D fc Γ (f.all (n.operator A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (c.intoFuture A)) h

/-- An `op` fact enters an `H` scope intact. -/
def necIntoPast (c : Crossing L D n f p a) (Γ : List L) {A : L}
    (h : D fc Γ (n.operator A)) : D fc Γ (p.all (n.operator A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (c.intoPast A)) h

/-- An `op` fact enters an `△` scope intact. -/
def necIntoAlways (c : Crossing L D n f p a) (Γ : List L) {A : L}
    (h : D fc Γ (n.operator A)) : D fc Γ (a.all (n.operator A)) :=
  Boolean.modusPonens (Boolean.closedIn Γ (c.intoAlways A)) h

/-! ### The formulas the scope rules apply, and the two reach-through schemata

Declaration order no longer requires these to precede the rules above: the rules read them off
the `Crossing` bundle rather than citing them by name, which is what lets the scope-rule section
come first.
-/

/-- MF as a formula: `⊢ op A → op(G A)`. -/
def necUnderFutureFormula (c : Crossing L D n f p a) (A : L) :
    D fc [] (HasImp.imp (n.operator A) (n.operator (f.all A))) :=
  c.underFuture A

/-- TF as a formula: `⊢ op A → G(op A)`. -/
def necIntoFutureFormula (c : Crossing L D n f p a) (A : L) :
    D fc [] (HasImp.imp (n.operator A) (f.all (n.operator A))) :=
  c.intoFuture A

/-- TR as a formula: `⊢ op A → H(op A)`. -/
def necIntoPastFormula (c : Crossing L D n f p a) (A : L) :
    D fc [] (HasImp.imp (n.operator A) (p.all (n.operator A))) :=
  c.intoPast A

/-- An `op` guarantee reaches every strictly future point: `⊢ op A → G A`. TF followed by T
distributed under `G` — which is a different route from MF followed by T, and the one available
from the bundle's own fields. -/
def necToFuture (c : Crossing L D n f p a) (A : L) :
    D fc [] (HasImp.imp (n.operator A) (f.all A)) :=
  Boolean.impTrans (c.intoFuture A)
    (Boolean.modusPonens (f.dist (n.operator A) A) (f.nec _ (n.t A)))

/-- The past mirror: `⊢ op A → H A`. -/
def necToPast (c : Crossing L D n f p a) (A : L) :
    D fc [] (HasImp.imp (n.operator A) (p.all A)) :=
  Boolean.impTrans (c.intoPast A)
    (Boolean.modusPonens (p.dist (n.operator A) A) (p.nec _ (n.t A)))

end Rules

end ModalTemporalBoolean

end FormalSystem.Theorems.ProofMode
