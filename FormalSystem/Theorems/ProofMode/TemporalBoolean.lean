/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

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
  {D : FrameClass → List L → L → Type} [Boolean L D] {fc : FrameClass}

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
  Boolean.deduction Γ φ' (t.ev ψ')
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
  Boolean.deduction [] (HasImp.imp φ' φ) _
    (Boolean.deduction g1 (t.all (HasImp.imp ψ ψ')) _
      (Boolean.deduction g2 (HasImp.imp φ (t.ev ψ)) _
        (leadsToConseq t g3
          (Boolean.assumption g3 (HasImp.imp φ' φ) (by simp [g3, g2, g1]))
          (Boolean.assumption g3 (t.all (HasImp.imp ψ ψ')) (by simp [g3, g2, g1]))
          (Boolean.assumption g3 (HasImp.imp φ (t.ev ψ)) List.mem_cons_self))))

/-- A current leads-to followed by a persistent one. -/
def leadsToCompose (t : Tense L D) (Γ : List L) {φ ψ χ : L}
    (h : D fc Γ (HasImp.imp φ (t.ev ψ)))
    (hNext : D fc Γ (t.all (HasImp.imp ψ (t.ev χ)))) :
    D fc Γ (HasImp.imp φ (t.ev χ)) :=
  Boolean.deduction Γ φ (t.ev χ)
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

end FormalSystem.Theorems.ProofMode
