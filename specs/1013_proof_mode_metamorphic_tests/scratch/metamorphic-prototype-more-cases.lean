open Proto

-- TemporalRTime, statement in dot notation only
metamorphic at RTime in [TM, TM⁺] A : [A.untl .top, A.neg.someFuture] ⟹
    A.untl (A.neg.or A.neg.kPlus) := by
  lstart hUntil hGap
  luntil gap
  · lexact hUntil
  · lexact hGap

-- always scope
metamorphic in [TM, TM⁺] A : [A.box] ⟹ A.box.always := by
  lstart hA
  ltemporal_intro always using [] keeping [hA] as hk
  lexact hk

-- sometimes cases: branch order past, present, future
metamorphic in [TM, TM⁺] A : [A.sometimes] ⟹ A.sometimes := by
  lstart hA
  lsometimes cases hA as hPast hNow hFuture
  · lsometimes past using hPast
  · lsometimes present using hNow
  · lsometimes future using hFuture

-- linearity
metamorphic in [TM, TM⁺] A B : [A.someFuture, B.someFuture] ⟹
    ((A.and B).someFuture.or ((A.and B.someFuture).someFuture.or (A.someFuture.and B).someFuture)) := by
  lstart h₁ h₂
  llinearity cases h₁ h₂ as hT hF hS
  · lleft; lexact hT
  · lright; lleft; lexact hF
  · lright; lright; lexact hS

-- Liveness
metamorphic in [TM, TM⁺] A B : [((A.imp B).and ((A.imp B).allFuture))] ⟹
      ((A.imp (B.or B.someFuture)).and ((A.imp (B.or B.someFuture)).allFuture)) := by
  lstart h
  lleadsto of_imp
  lexact h

/-! negative controls -/
-- substitution: a shape probe
metamorphic A B : [A, B] ⟹ B := by
  lstart hA hB
  fail_if_success lsplit
  lexact hB

-- renaming: a name literal
metamorphic A : [A] ⟹ A := by
  lstart hA
  run_tac Lean.Elab.Tactic.withMainContext do
    let some d := (← Lean.getLCtx).findFromUserName? `hA | throwError "no hypothesis named hA"
    (← Lean.Elab.Tactic.getMainGoal).assign d.toExpr

-- frame: plain exact does not lift
metamorphic in [TM] A : [] ⟹ A.imp A := by
  exact (FormalSystem.Theorems.Combinators.identity A : ⊢ A.imp A)

-- frame: lexact lifts
metamorphic in [TM] A : [] ⟹ A.imp A := by
  lexact (FormalSystem.Theorems.Combinators.identity A : ⊢ A.imp A)

noncomputable example (A : Formula) : [A] ⊢ A := by
  lstart h
  lexact h
