import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.ModalTemporalBoolean

namespace FormalSystem.Theorems.TemporalDerived

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass}

/-- K distribution for `△`. -/
def alwaysKDist (A B : Formula) :
    ⊢[fc] (A.imp B).always.imp (A.always.imp B.always) := sorry

def dniUnderFuture (φ : Formula) : ⊢[fc] φ.someFuture.imp φ.neg.neg.someFuture := sorry

def dniUnderPast (φ : Formula) : ⊢[fc] φ.somePast.imp φ.neg.neg.somePast := sorry

def dneUnderFuture (φ : Formula) : ⊢[fc] φ.neg.neg.someFuture.imp φ.someFuture := sorry

def dneUnderPast (φ : Formula) : ⊢[fc] φ.neg.neg.somePast.imp φ.somePast := sorry

def negFutureToAllFutureNeg (φ : Formula) : ⊢[fc] φ.someFuture.neg.imp φ.neg.allFuture := sorry

def negPastToAllPastNeg (φ : Formula) : ⊢[fc] φ.somePast.neg.imp φ.neg.allPast := sorry

def pastToSometimes (φ : Formula) : ⊢[fc] φ.somePast.imp φ.sometimes := sorry

def futureToSometimes (φ : Formula) : ⊢[fc] φ.someFuture.imp φ.sometimes := sorry

def sometimesToOr (φ : Formula) :
    ⊢[fc] φ.sometimes.imp (φ.somePast.or (φ.or φ.someFuture)) := sorry

def orToSometimes (φ : Formula) :
    ⊢[fc] (φ.somePast.or (φ.or φ.someFuture)).imp φ.sometimes := sorry

def alwaysNecessitation {fc : FrameClass} (φ : Formula)
    (d : DerivationTree fc [] φ) : DerivationTree fc [] (Formula.always φ) := sorry

def generalizedAlwaysK {fc : FrameClass} : (Γ : Context) → (φ : Formula) →
    (h : Γ ⊢[fc] φ) → ((Context.map Formula.always Γ) ⊢[fc] Formula.always φ) := sorry

def alwaysPast {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allPast := sorry

def alwaysPresent {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ := sorry

def alwaysFuture {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allFuture := sorry

def alwaysMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).always)
    (hA : Γ ⊢[fc] A.always) : Γ ⊢[fc] B.always := sorry

def sometimesIntro {φ : Formula} (h : Γ ⊢[fc] φ) : Γ ⊢[fc] φ.sometimes := sorry

def sometimesPastIntro {φ : Formula} (h : Γ ⊢[fc] φ.somePast) : Γ ⊢[fc] φ.sometimes := sorry

def sometimesFutureIntro {φ : Formula} (h : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] φ.sometimes := sorry

def sometimesCases {φ ψ : Formula} (h : Γ ⊢[fc] φ.sometimes)
    (hPast : Γ ⊢[fc] φ.somePast.imp ψ) (hPresent : Γ ⊢[fc] φ.imp ψ)
    (hFuture : Γ ⊢[fc] φ.someFuture.imp ψ) : Γ ⊢[fc] ψ := sorry

def boxAlwaysKeep {P : Formula} (h : Γ ⊢[fc] P.box) : Γ ⊢[fc] P.box.always := sorry

def alwaysNecessitation (A : PlusFormula) (d : PlusDerivationTree fc [] A) :
    PlusDerivationTree fc [] A.always := sorry

def alwaysKDist (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).always.imp (A.always.imp B.always)) := sorry

def generalizedAlwaysK (Γ : PlusContext) (φ : PlusFormula)
    (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.always) φ.always := sorry

def alwaysImpAllPast (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A.allPast) := sorry

def alwaysToPresent (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A) := sorry

def alwaysImpAllFuture (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A.allFuture) := sorry

def presentToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.imp A.sometimes) := sorry

def pastToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.somePast.imp A.sometimes) := sorry

def futureToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.someFuture.imp A.sometimes) := sorry

def sometimesToOr (A : PlusFormula) :
    PlusDerivationTree fc [] (A.sometimes.imp (A.somePast.or (A.or A.someFuture))) := sorry

def orToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] ((A.somePast.or (A.or A.someFuture)).imp A.sometimes) := sorry

def alwaysPast {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A.allPast := sorry

def alwaysPresent {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A := sorry

def alwaysFuture {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A.allFuture := sorry

def alwaysMp {A B : PlusFormula} (hAB : PlusDerivationTree fc Γ (A.imp B).always)
    (hA : PlusDerivationTree fc Γ A.always) : PlusDerivationTree fc Γ B.always := sorry

def sometimesIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ A.sometimes := sorry

def sometimesPastIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A.somePast) :
    PlusDerivationTree fc Γ A.sometimes := sorry

def sometimesFutureIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A.someFuture) :
    PlusDerivationTree fc Γ A.sometimes := sorry

def sometimesCases {A B : PlusFormula} (h : PlusDerivationTree fc Γ A.sometimes)
    (hPast : PlusDerivationTree fc Γ (A.somePast.imp B))
    (hPresent : PlusDerivationTree fc Γ (A.imp B))
    (hFuture : PlusDerivationTree fc Γ (A.someFuture.imp B)) :
    PlusDerivationTree fc Γ B := sorry

def boxAlwaysKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.always := sorry

