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

/-! ### Present-inclusive leads-to

The leads-to vocabulary above is STRICT: `all` and `ev` are irreflexive at both existing
languages, so `all(φ → ev ψ)` says nothing about the present point, and the standard TLA/UNITY
rules that do — leads-to reflexivity, and an implication giving a leads-to — are simply false
for it. The present-inclusive forms repair that by taking the present point in:

* `weakAll t A = A ∧ all A`, the guide's `G'A` and `H'A`;
* `weakEv t A = A ∨ ev A`, the guide's `F'A` and `P'A`;
* `leadsTo t φ ψ = weakAll t (φ → weakEv t ψ)`, the guide's `φ ↝ ψ`.

Every rule is stated over a DIRECTION GIVEN AS A PARAMETER, exactly as the strict rules above
are, so one proof each serves the future and the past halves at every language.

The strict layer is NOT re-proved here. `leadsToOfStrict` is the stated bridge to it: it takes a
strict persistent guarantee together with its present instance, and that second premise is
precisely what the strict form's irreflexivity withholds.

Each rule that CONSUMES a present-inclusive premise projects a conjunction, so it takes
`[ConjElim L D]` as an explicit instance binder rather than through this section's variable
block — the measured arrangement `ConjElim`'s own docstring records, and the one
`ModalBoolean.necConjEquiv` already uses: a class field's axiom profile joins the profile of
every rule that reaches the instance, including every rule above that projects nothing.
-/

/-- The present-inclusive universal operator of a direction: `G'A = A ∧ G A` in the future half,
`H'A = A ∧ H A` in the past half.

At TM this is a NAMED operator, measured by `rfl`: `weakAll tmFutureTense A` is
`Formula.weakFuture A`, and `weakAll tmPastTense A` is `Formula.weakPast A`. The
present-inclusive EVENTUALLY has no named per-language counterpart at either language —
`weakEv tmFutureTense A` is the plain disjunction `A.or A.someFuture`, and TM⁺ names neither
form — and this module deliberately adds none: the weak and dual temporal view registry is the
views tier's work, not this interaction's. -/
def weakAll (t : Tense L D) (A : L) : L := Sig.and A (t.all A)

/-- The present-inclusive existential operator of a direction: `F'A = A ∨ F A` in the future
half, `P'A = A ∨ P A` in the past half. Neither existing language names it; see `weakAll`. -/
def weakEv (t : Tense L D) (A : L) : L := Sig.or A (t.ev A)

/-- Present-inclusive leads-to, `φ ↝ ψ := G'(φ → F'ψ)`: at the present point and at every point
of the direction, `φ` holding forces `ψ` to hold then or later. Unlike the strict
`all(φ → ev ψ)` the rules above compose, this form is reflexive and follows from a
present-inclusive implication. -/
def leadsTo (t : Tense L D) (φ ψ : L) : L :=
  weakAll t (HasImp.imp φ (weakEv t ψ))

/-- Introduce a present-inclusive universal from the present fact and the strict scope. -/
def weakAllIntro (t : Tense L D) (Γ : List L) {A : L}
    (hNow : D fc Γ A) (hAll : D fc Γ (t.all A)) : D fc Γ (weakAll t A) :=
  Boolean.conjIntro hNow hAll

/-- Reflexivity: `⊢ φ ↝ φ`. The present disjunct of `F'φ` discharges both halves, so the rule
needs no temporal premise whatsoever — and it is exactly the rule the strict form cannot have. -/
def leadsToRefl (t : Tense L D) (Γ : List L) (φ : L) : D fc Γ (leadsTo t φ φ) :=
  let body : D fc [] (HasImp.imp φ (weakEv t φ)) := Boolean.orIntroLeft D φ (t.ev φ)
  Boolean.conjIntro (Boolean.closedIn Γ body) (Boolean.closedIn Γ (t.nec _ body))

/-- A present-inclusive implication gives a present-inclusive leads-to: `G'(φ → ψ)` gives
`φ ↝ ψ`. This is the UNITY rule that an implication yields a leads-to, in the form the
present-inclusive scope admits and the strict scope does not. -/
def leadsToOfImp [ConjElim L D] (t : Tense L D) (Γ : List L) {φ ψ : L}
    (h : D fc Γ (weakAll t (HasImp.imp φ ψ))) : D fc Γ (leadsTo t φ ψ) :=
  let step : D fc [] (HasImp.imp (HasImp.imp φ ψ) (HasImp.imp φ (weakEv t ψ))) :=
    Boolean.modusPonens (Boolean.impPost ψ (weakEv t ψ) φ)
      (Boolean.orIntroLeft D ψ (t.ev ψ))
  Boolean.conjIntro
    (Boolean.modusPonens (Boolean.closedIn Γ step) (Boolean.conjElimL h))
    (Temporal.scopeMp t (Boolean.closedIn Γ (t.nec _ step)) (Boolean.conjElimR h))

/-- The bridge from the strict layer: a strict persistent progress guarantee `all(φ → ev ψ)`
TOGETHER WITH its present instance `φ → ev ψ` gives `φ ↝ ψ`.

The second premise is the whole content of the bridge. The strict guarantee is irreflexive and
says nothing about the present point, so it alone cannot yield a present-inclusive leads-to; a
caller holding only the strict form supplies the present instance separately, and the strict
rules above (`progressConseq`, `progressDisj`, `progressCompose`) go on composing the strict
layer underneath without a second copy being proved here. -/
def leadsToOfStrict (t : Tense L D) (Γ : List L) {φ ψ : L}
    (hNow : D fc Γ (HasImp.imp φ (t.ev ψ)))
    (hAll : D fc Γ (t.all (HasImp.imp φ (t.ev ψ)))) : D fc Γ (leadsTo t φ ψ) :=
  let step : D fc [] (HasImp.imp (HasImp.imp φ (t.ev ψ)) (HasImp.imp φ (weakEv t ψ))) :=
    Boolean.modusPonens (Boolean.impPost (t.ev ψ) (weakEv t ψ) φ)
      (Boolean.orIntroRight D ψ (t.ev ψ))
  Boolean.conjIntro
    (Boolean.modusPonens (Boolean.closedIn Γ step) hNow)
    (Temporal.scopeMp t (Boolean.closedIn Γ (t.nec _ step)) hAll)

/-! #### The duality the inclusive compositions need

Present-inclusive transitivity has to push an eventuality through a disjunction:
`ev(φ ∨ ψ) → (ev φ ∨ ev ψ)`. That step needs the duality `¬ ev ¬A → all A`, which `Tense`
deliberately does not carry — its own docstring records that the existential operator is
SUPPLIED rather than computed, so the class relates `all` and `ev` not at all.

Every rule below that needs the link therefore takes it as an EXPLICIT HYPOTHESIS of its schema
type, exactly as the `Discrete.*` rules take a `DiscreteStep` bundle as a parameter. The rules
stay frame-polymorphic and no interface member is added. At TM and TM⁺ the schema is the
identity — `all A` is literally `¬ ev ¬A` at both, so `Boolean.impRefl _` discharges it at all
four tense values — and `DiscreteStep.allOfNotEv` is the per-language source the `liveness`
tactics project it from.
-/

/-- `⊢ ev (ev A) → ev A`: the eventuality collapses, from this direction's bind schema at the
identity. Needs no duality. -/
def evEv (t : Tense L D) (A : L) : D fc [] (HasImp.imp (t.ev (t.ev A)) (t.ev A)) :=
  Boolean.modusPonens (t.bind (t.ev A) A) (t.nec _ (Boolean.impRefl (D := D) (t.ev A)))

/-- `⊢ ev (φ ∨ ψ) → (ev φ ∨ ev ψ)`, from the duality schema.

Classically: suppose `ev(φ ∨ ψ)` and `¬ ev φ`. The duality at `¬φ` turns the second into
`all ¬φ`, which under the scope rewrites `φ ∨ ψ` to `ψ`, and mapping the eventuality through
that gives `ev ψ`. -/
def evDisj (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (φ ψ : L) :
    D fc [] (HasImp.imp (t.ev (Sig.or φ ψ)) (Sig.or (t.ev φ) (t.ev ψ))) :=
  let Γ₀ : List L := [t.ev (Sig.or φ ψ)]
  let Γ : List L := Sig.neg (t.ev φ) :: Γ₀
  BooleanTransform.deduction [] (t.ev (Sig.or φ ψ)) _
    (BooleanTransform.deduction Γ₀ (Sig.neg (t.ev φ)) (t.ev ψ)
      (let hEv : D fc Γ (t.ev (Sig.or φ ψ)) := Boolean.assumption Γ _ (by simp [Γ, Γ₀])
       let hNo : D fc Γ (Sig.neg (t.ev φ)) := Boolean.assumption Γ _ (by simp [Γ])
       -- `¬ ev φ` gives `¬ ev ¬¬φ`, by monotonicity through `¬¬φ → φ`.
       let hNoNN : D fc Γ (Sig.neg (t.ev (Sig.neg (Sig.neg φ)))) :=
         Boolean.modusPonens
           (Boolean.closedIn Γ
             (Boolean.modusPonens
               (Boolean.contraposeImp (t.ev (Sig.neg (Sig.neg φ))) (t.ev φ))
               (Boolean.modusPonens (t.mono (Sig.neg (Sig.neg φ)) φ)
                 (t.nec _ (Boolean.doubleNegation (D := D) φ)))))
           hNo
       let hAllNegφ : D fc Γ (t.all (Sig.neg φ)) :=
         Boolean.modusPonens (Boolean.closedIn Γ (dual (Sig.neg φ))) hNoNN
       -- `⊢ ¬φ → ((φ ∨ ψ) → ψ)`, as a closed schema.
       let skip : D fc [] (HasImp.imp (Sig.neg φ) (HasImp.imp (Sig.or φ ψ) ψ)) :=
         BooleanTransform.deduction [] (Sig.neg φ) _
           (let Δ : List L := [Sig.neg φ]
            BooleanTransform.deduction Δ (Sig.or φ ψ) ψ
              (let Θ : List L := Sig.or φ ψ :: Δ
               BooleanTransform.orElim Θ φ ψ ψ
                 (Boolean.assumption Θ (Sig.or φ ψ) List.mem_cons_self)
                 (BooleanTransform.deduction Θ φ ψ
                   (Boolean.efq (φ :: Θ) ψ
                     (Boolean.modusPonens
                       (Boolean.assumption (φ :: Θ) (Sig.neg φ) (by simp [Θ, Δ]))
                       (Boolean.assumption (φ :: Θ) φ List.mem_cons_self))))
                 (Boolean.closedIn Θ (Boolean.impRefl (D := D) ψ))))
       Temporal.evConsequence t
         (Temporal.scopeMp t (Boolean.closedIn Γ (t.nec _ skip)) hAllNegφ) hEv))

/-- `⊢ ev (F'A) → ev A`: a present-inclusive eventuality under a strict one collapses. -/
def evWeakEv (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (A : L) :
    D fc [] (HasImp.imp (t.ev (weakEv t A)) (t.ev A)) :=
  Boolean.impTrans (evDisj t dual A (t.ev A))
    (Boolean.modusPonens
      (Boolean.modusPonens (Boolean.casesFormula D (t.ev A) (t.ev (t.ev A)) (t.ev A))
        (Boolean.impRefl (t.ev A)))
      (evEv t A))

/-- The present-inclusive bind: a leads-to premise carries a present-inclusive eventuality of
its source to one of its target, `G'(φ → F'ψ) ⊢ F'φ → F'ψ`. -/
def weakEvBind [ConjElim L D] (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ ψ : L}
    (h : D fc Γ (leadsTo t φ ψ)) (hφ : D fc Γ (weakEv t φ)) :
    D fc Γ (weakEv t ψ) :=
  let tail : D fc [] (HasImp.imp (t.ev (weakEv t ψ)) (weakEv t ψ)) :=
    Boolean.impTrans (evWeakEv t dual ψ) (Boolean.orIntroRight D ψ (t.ev ψ))
  let hmono : D fc Γ (HasImp.imp (t.ev φ) (t.ev (weakEv t ψ))) :=
    Boolean.modusPonens (Boolean.closedIn Γ (t.mono φ (weakEv t ψ))) (Boolean.conjElimR h)
  let evBranch : D fc Γ (HasImp.imp (t.ev φ) (weakEv t ψ)) :=
    Boolean.modusPonens
      (Boolean.modusPonens
        (Boolean.closedIn Γ
          (Boolean.impCompose (t.ev φ) (t.ev (weakEv t ψ)) (weakEv t ψ)))
        hmono)
      (Boolean.closedIn Γ tail)
  Boolean.modusPonens
    (Boolean.modusPonens
      (Boolean.modusPonens
        (Boolean.closedIn Γ (Boolean.casesFormula D φ (t.ev φ) (weakEv t ψ)))
        (Boolean.conjElimL h))
      evBranch)
    hφ

/-- The closed form of `weakEvBind`, which the scoped composition in `leadsToTransW`
necessitates. Obtained by applying the rule itself at the one-assumption context, not by a
second proof. -/
def weakEvBindFormula [ConjElim L D] (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (φ ψ : L) :
    D fc [] (HasImp.imp (leadsTo t φ ψ) (HasImp.imp (weakEv t φ) (weakEv t ψ))) :=
  BooleanTransform.deduction [] (leadsTo t φ ψ) _
    (let Δ : List L := [leadsTo t φ ψ]
     BooleanTransform.deduction Δ (weakEv t φ) (weakEv t ψ)
       (let Θ : List L := weakEv t φ :: Δ
        weakEvBind t dual Θ
          (Boolean.assumption Θ (leadsTo t φ ψ) (by simp [Θ, Δ]))
          (Boolean.assumption Θ (weakEv t φ) List.mem_cons_self)))

/-- `all X → all (G'X)`, by temporal 4 and pairing under the scope. -/
def allWeakAll (t : Tense L D) (Γ : List L) {X : L} (h : D fc Γ (t.all X)) :
    D fc Γ (t.all (weakAll t X)) :=
  Temporal.scopeMp t
    (Temporal.scopeMp t
      (Boolean.closedIn Γ (t.nec _ (Boolean.pairing (D := D) X (t.all X)))) h)
    (Temporal.allKeep t h)

/-- Transitivity: `φ ↝ ψ` and `ψ ↝ χ` give `φ ↝ χ`.

The present half composes the two present implications through `weakEvBind`. The scoped half is
the one that needs the duality: `all(ψ → F'χ)` has to become the bridge `all(F'ψ → F'χ)`, which
is the necessitated `weakEvBindFormula` distributed over the second premise made persistent by
temporal 4, and `scopeImpTrans` then composes. -/
def leadsToTransW [ConjElim L D] (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ ψ χ : L}
    (h₁ : D fc Γ (leadsTo t φ ψ)) (h₂ : D fc Γ (leadsTo t ψ χ)) :
    D fc Γ (leadsTo t φ χ) :=
  let present : D fc Γ (HasImp.imp φ (weakEv t χ)) :=
    Boolean.modusPonens
      (Boolean.modusPonens
        (Boolean.closedIn Γ (Boolean.impCompose φ (weakEv t ψ) (weakEv t χ)))
        (Boolean.conjElimL h₁))
      (Boolean.modusPonens
        (Boolean.closedIn Γ (weakEvBindFormula t dual ψ χ)) h₂)
  let bridge : D fc Γ (t.all (HasImp.imp (weakEv t ψ) (weakEv t χ))) :=
    Temporal.scopeMp t
      (Boolean.closedIn Γ (t.nec _ (weakEvBindFormula t dual ψ χ)))
      (allWeakAll t Γ (Boolean.conjElimR h₂))
  let scopedPart : D fc Γ (t.all (HasImp.imp φ (weakEv t χ))) :=
    Boolean.modusPonens
      (Boolean.modusPonens
        (Boolean.closedIn Γ (scopeImpTrans t φ (weakEv t ψ) (weakEv t χ)))
        (Boolean.conjElimR h₁))
      bridge
  Boolean.conjIntro present scopedPart

/-- Finite-case composition: two leads-to guarantees with a common target cover their disjoined
source. Iterate for more cases, or use `wfProgress` for a whole family at once. Needs no
duality. -/
def leadsToDisj [ConjElim L D] (t : Tense L D) (Γ : List L) {φ₁ φ₂ ψ : L}
    (h₁ : D fc Γ (leadsTo t φ₁ ψ)) (h₂ : D fc Γ (leadsTo t φ₂ ψ)) :
    D fc Γ (leadsTo t (Sig.or φ₁ φ₂) ψ) :=
  let cases : D fc [] _ := Boolean.casesFormula D φ₁ φ₂ (weakEv t ψ)
  Boolean.conjIntro
    (Boolean.modusPonens
      (Boolean.modusPonens (Boolean.closedIn Γ cases) (Boolean.conjElimL h₁))
      (Boolean.conjElimL h₂))
    (Temporal.scopeMp t
      (Temporal.scopeMp t (Boolean.closedIn Γ (t.nec _ cases)) (Boolean.conjElimR h₁))
      (Boolean.conjElimR h₂))

/-- Consequence: strengthen the source and weaken the target, both under the present-inclusive
scope. Derived from transitivity and `leadsToOfImp`, not re-proved. -/
def leadsToConseqW [ConjElim L D] (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ' φ ψ ψ' : L}
    (hPre : D fc Γ (weakAll t (HasImp.imp φ' φ)))
    (hPost : D fc Γ (weakAll t (HasImp.imp ψ ψ')))
    (h : D fc Γ (leadsTo t φ ψ)) :
    D fc Γ (leadsTo t φ' ψ') :=
  leadsToTransW t dual Γ
    (leadsToOfImp t Γ hPre)
    (leadsToTransW t dual Γ h (leadsToOfImp t Γ hPost))

/-! #### Finite well-founded progress

The object language has no quantifiers, so well-founded progress is the FINITE-FAMILY (lattice)
rule rather than an ordinal-indexed schema: a metalevel induction over a finite family of
formulas given HEAD-GREATEST, so that "strictly lower than the head" is literally the tail. The
rule needs no index arithmetic and no decidability of the order, and `⊥` as the empty
disjunction makes the base case the closed `⊥ → F'ψ`.
-/

/-- The finite disjunction of a family, `⊥` at the empty family. -/
def disj : List L → L
  | [] => HasBot.bot
  | a :: l => Sig.or a (disj l)

/-- `⊢ ⊥ → B`, the base case's whole content. -/
def botImp (B : L) : D fc [] (HasImp.imp HasBot.bot B) :=
  BooleanTransform.deduction [] HasBot.bot B
    (Boolean.efq [HasBot.bot] B (Boolean.assumption _ _ List.mem_cons_self))

/-- The premise bundle of finite well-founded progress: one leads-to per member of the family,
whose target is the goal disjoined with the STRICTLY LOWER members. The family is given
head-greatest, so "strictly lower" is literally the tail.

`fc` is an EXPLICIT parameter, not an instance of the section's implicit one: the implicit form
does not elaborate, since nothing in a `Type`-valued recursion's result determines it
(`don't know how to synthesize implicit argument fc`, measured). -/
def WFPremises (fc : FrameClass) (t : Tense L D) (Γ : List L) (ψ : L) : List L → Type
  | [] => PUnit
  | a :: l => (D fc Γ (leadsTo t a (Sig.or ψ (disj l)))) × WFPremises fc t Γ ψ l

/-- Finite well-founded progress: if every member of a head-greatest family leads to the goal or
to a strictly lower member, the whole family's disjunction leads to the goal.

The induction is metalevel, on the family itself. At `[]` the disjunction is `⊥` and the
conclusion is `botImp` necessitated. At `a :: l` the inductive hypothesis covers the tail, so
`leadsToDisj` over reflexivity and it collapses `ψ ∨ disj l` back to `ψ`; transitivity through
that collapse turns the head's premise into `a ↝ ψ`, and a second `leadsToDisj` joins head and
tail. -/
def wfProgress [ConjElim L D] (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) (ψ : L) :
    (family : List L) → WFPremises fc t Γ ψ family → D fc Γ (leadsTo t (disj family) ψ)
  | [], _ =>
      let body : D fc [] (HasImp.imp (HasBot.bot : L) (weakEv t ψ)) := botImp (weakEv t ψ)
      Boolean.conjIntro (Boolean.closedIn Γ body) (Boolean.closedIn Γ (t.nec _ body))
  | _a :: l, ⟨h, hs⟩ =>
      let ih := wfProgress t dual Γ ψ l hs
      let collapse : D fc Γ (leadsTo t (Sig.or ψ (disj l)) ψ) :=
        leadsToDisj t Γ (leadsToRefl t Γ ψ) ih
      leadsToDisj t Γ (leadsToTransW t dual Γ h collapse) ih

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
