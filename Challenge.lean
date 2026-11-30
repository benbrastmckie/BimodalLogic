import FormalSystem.Theorems.ProofMode.TemporalBoolean
import FormalSystem.Theorems.ProofMode.TemporalZTime

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace TemporalBoolean

section Challenge

variable {L : Type} [HasBot L] [HasImp L]
  {D : FrameClass → List L → L → Type} [Boolean L D] [BooleanTransform L D]
  {fc : FrameClass}

/-- The present-inclusive universal operator, `G'A = A ∧ G A`. -/
def weakAll (t : Tense L D) (A : L) : L := sorry

def weakEv (t : Tense L D) (A : L) : L := sorry

def leadsTo (t : Tense L D) (φ ψ : L) : L := sorry


def weakAllIntro (t : Tense L D) (Γ : List L) {A : L}
    (hNow : D fc Γ A) (hAll : D fc Γ (t.all A)) :
    D fc Γ (weakAll t A) := sorry


def leadsToRefl (t : Tense L D) (Γ : List L) (φ : L) :
    D fc Γ (leadsTo t φ φ) := sorry


def leadsToOfImp (t : Tense L D) (Γ : List L) {φ ψ : L}
    (h : D fc Γ (weakAll t (HasImp.imp φ ψ))) :
    D fc Γ (leadsTo t φ ψ) := sorry


def leadsToOfStrict (t : Tense L D) (Γ : List L) {φ ψ : L}
    (hNow : D fc Γ (HasImp.imp φ (t.ev ψ)))
    (hAll : D fc Γ (t.all (HasImp.imp φ (t.ev ψ)))) :
    D fc Γ (leadsTo t φ ψ) := sorry


def evDisj (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (φ ψ : L) :
    D fc [] (HasImp.imp (t.ev (Sig.or φ ψ)) (Sig.or (t.ev φ) (t.ev ψ))) := sorry


def weakEvBind (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ ψ : L}
    (h : D fc Γ (leadsTo t φ ψ)) (hφ : D fc Γ (weakEv t φ)) :
    D fc Γ (weakEv t ψ) := sorry


def leadsToTransW (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ ψ χ : L}
    (h₁ : D fc Γ (leadsTo t φ ψ)) (h₂ : D fc Γ (leadsTo t ψ χ)) :
    D fc Γ (leadsTo t φ χ) := sorry


def leadsToDisj (t : Tense L D) (Γ : List L) {φ₁ φ₂ ψ : L}
    (h₁ : D fc Γ (leadsTo t φ₁ ψ)) (h₂ : D fc Γ (leadsTo t φ₂ ψ)) :
    D fc Γ (leadsTo t (Sig.or φ₁ φ₂) ψ) := sorry


def leadsToConseqW (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) {φ' φ ψ ψ' : L}
    (hPre : D fc Γ (weakAll t (HasImp.imp φ' φ)))
    (hPost : D fc Γ (weakAll t (HasImp.imp ψ ψ')))
    (h : D fc Γ (leadsTo t φ ψ)) :
    D fc Γ (leadsTo t φ' ψ') := sorry

def disj (l : List L) : L := sorry

def WFPremises (fc : FrameClass) (t : Tense L D) (Γ : List L) (ψ : L) : List L → Type := sorry


def wfProgress (t : Tense L D)
    (dual : ∀ {fc' : FrameClass} (A : L),
      D fc' [] (HasImp.imp (Sig.neg (t.ev (Sig.neg A))) (t.all A)))
    (Γ : List L) (ψ : L) (family : List L)
    (premises : WFPremises fc t Γ ψ family) :
    D fc Γ (leadsTo t (disj family) ψ) := sorry


def weakInvariant (ds : DiscreteStep L D t t' s s') (dsOpp : DiscreteStep L D t' t s' s)
    (hFrame : FrameClass.ZTime ≤ fc) (Γ : List L) {A : L}
    (hInit : D fc Γ A) (hNow : D fc Γ (HasImp.imp A (step s A)))
    (hScope : D fc Γ (t.all (HasImp.imp A (step s A)))) :
    D fc Γ (Sig.and A (t.all A)) := sorry

