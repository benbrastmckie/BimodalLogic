import FormalSystem.Automation.ProofMode
open Lean Elab Command Term Meta Tactic
open FormalSystem.Syntax FormalSystem.ProofSystem

/-- Term-level variant runner: no compilation, no linter, error text from the exception. -/
elab "#try_term " t:term : command => do
  let msgs0 := (← get).messages
  let r ← try
      liftTermElabM do
        let e ← Term.elabTerm t none
        Term.synthesizeSyntheticMVarsNoPostponing
        let e ← instantiateMVars e
        pure s!"closes, {e.sizeWithoutSharing} nodes, mvars={e.hasExprMVar}"
    catch ex => pure s!"refused: {← ex.toMessageData.toString}"
  let extra := (← get).messages.toList.filter (·.severity == .error)
  modify fun s => { s with messages := msgs0 }
  logInfo m!"{r} (logged errors: {extra.length})"

-- lclose through the term path: no noncomputable error
#try_term fun (A B : Formula) => (by lclose : DerivationTree .Base [A.and B] (B.or A))
#try_term fun (A B : FormalSystem.PlusLanguage.PlusFormula) =>
  (by lclose : FormalSystem.PlusLanguage.PlusDerivationTree .Base [A.and B] (B.or A))
-- a failing tactic surfaces as an exception, not a logged error
#try_term fun (A B : Formula) => (by lstart h; lsplit : DerivationTree .Base [A] B)

-- route 1b on a script that mentions letters: fails as written ...
#try_term fun (A B C : Formula) =>
  (by
    ltime_reflect
    lstart hAB hBC hA
    lhave hB : B.someFuture
    · ltemporal_cases hA using [hAB] as hA hAB
      lapply hAB; lexact hA
    ltemporal_cases hB using [hBC] as hB hBC
    lapply hBC; lexact hB :
    DerivationTree .Base [(A.imp B).allPast, (B.imp C).allPast, A.somePast] C.somePast)
-- ... and closes with the letters instantiated at their reflections
#try_term fun (A B C : Formula) =>
  (by
    ltime_reflect
    lstart hAB hBC hA
    lhave hB : (B.reflectTime).someFuture
    · ltemporal_cases hA using [hAB] as hA hAB
      lapply hAB; lexact hA
    ltemporal_cases hB using [hBC] as hB hBC
    lapply hBC; lexact hB :
    DerivationTree .Base [(A.imp B).allPast, (B.imp C).allPast, A.somePast] C.somePast)
-- the mirrored script, for comparison
#try_term fun (A B C : Formula) =>
  (by
    lstart hAB hBC hA
    lhave hB : B.somePast
    · ltemporal_cases hA using [hAB] as hA hAB
      lapply hAB; lexact hA
    ltemporal_cases hB using [hBC] as hB hBC
    lapply hBC; lexact hB :
    DerivationTree .Base [(A.imp B).allPast, (B.imp C).allPast, A.somePast] C.somePast)
-- TM⁺ route 1b
#try_term fun (A B : FormalSystem.PlusLanguage.PlusFormula) =>
  (by
    ltime_reflect
    lstart hAB hA
    ltemporal_intro future using [hAB, hA] as hAB hA
    lapply hAB
    lexact hA :
    FormalSystem.PlusLanguage.PlusDerivationTree .Base [(A.imp B).allPast, A.allPast] B.allPast)
-- height of the built derivation on a closed instance
#try_term (by decide : ∀ p q : Unit, (show DerivationTree .Base [(Formula.atom ⟨"p"⟩).imp (.atom ⟨"q"⟩), .atom ⟨"p"⟩] (.atom ⟨"q"⟩) from by
    lstart hAB hA; lapply hAB; lexact hA).height = 1)
