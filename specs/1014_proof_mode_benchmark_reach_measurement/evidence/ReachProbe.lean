import FormalSystem.Automation.ProofMode
import BimodalTools.JsonParse

open Lean Meta Elab Command Term Tactic
open FormalSystem.Syntax FormalSystem.ProofSystem

namespace ReachProbe

def atomToExpr (a : Atom) : Expr :=
  let idx : Expr := match a.freshIndex with
    | none => mkApp (mkConst ``Option.none [Level.zero]) (mkConst ``Nat)
    | some n => mkApp2 (mkConst ``Option.some [Level.zero]) (mkConst ``Nat) (mkNatLit n)
  mkApp2 (mkConst ``Atom.mk) (mkStrLit a.base) idx

def formulaToExpr : Formula → Expr
  | .atom a => mkApp (mkConst ``Formula.atom) (atomToExpr a)
  | .bot => mkConst ``Formula.bot
  | .imp a b => mkApp2 (mkConst ``Formula.imp) (formulaToExpr a) (formulaToExpr b)
  | .box a => mkApp (mkConst ``Formula.box) (formulaToExpr a)
  | .untl a b => mkApp2 (mkConst ``Formula.untl) (formulaToExpr a) (formulaToExpr b)
  | .snce a b => mkApp2 (mkConst ``Formula.snce) (formulaToExpr a) (formulaToExpr b)

def classify (msg : String) : String :=
  if (msg.splitOn "propositional skeleton is not a tautology").length > 1 then "neither_arm"
  else if (msg.splitOn "distinct opaque subformulas").length > 1 then "leaf_ceiling"
  else if (msg.splitOn "closes TM goals only").length > 1 then "no_closer_for_calculus"
  else if (msg.splitOn "heartbeats").length > 1 then "heartbeat_timeout"
  else if (msg.splitOn "recursion").length > 1 then "rec_depth"
  else "other"

/-- outcome, class, heartbeats(k), termSize, kernelOk -/
def runRow (φ : Formula) (kernel : Bool) : TermElabM (String × String × Nat × Nat × String) := do
  let fE := formulaToExpr φ
  let nil := mkApp (mkConst ``List.nil [Level.zero]) (mkConst ``Formula)
  let ty := mkApp3 (mkConst ``DerivationTree) (mkConst ``FrameClass.Base) nil fE
  let hb0 ← IO.getNumHeartbeats
  let res ← withCurrHeartbeats <| tryCatchRuntimeEx
    (do
      let mvar ← mkFreshExprMVar ty
      let gs ← Tactic.run mvar.mvarId! (do
        evalTactic (← `(tactic| lclose))
        Term.synthesizeSyntheticMVars (postpone := .no))
      unless gs.isEmpty do throwError "unsolved goals"
      Term.synthesizeSyntheticMVarsNoPostponing
      let v ← instantiateMVars mvar
      if v.hasMVar then throwError "residual metavariables"
      let mut kernelOk := "skipped"
      if kernel then
        let ok ← withoutModifyingEnv do
          try
            addDecl <| .defnDecl {
              name := `ReachProbe.tmpDecl, levelParams := [], type := ty, value := v,
              hints := .opaque, safety := .safe }
            pure "ok"
          catch e => pure s!"KERNEL_FAIL: {← e.toMessageData.toString}"
        kernelOk := ok
      let arm := if (v.find? (·.isConstOf ``FormalSystem.Metalogic.Decidability.buildCompositionalProof)).isSome then "builder"
        else if (v.find? (·.isConstOf ``FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc')).isSome then "propositional" else "unknown"
      pure ("closed", arm, v.sizeWithoutSharing, kernelOk))
    (fun e => do
      let msg ← e.toMessageData.toString
      pure ("refused", classify msg ++ (if classify msg == "other" then ":" ++ (msg.take 120).toString else ""), 0, ""))
  let hb1 ← IO.getNumHeartbeats
  return (res.1, res.2.1, (hb1 - hb0) / 1000, res.2.2.1, res.2.2.2)

syntax "#reach_probe " str (" kernel")? : command

elab_rules : command
  | `(#reach_probe $p:str $[kernel%$k]?) => do
    let lines ← IO.FS.lines p.getString
    for line in lines do
      if line.trimAscii.isEmpty then continue
      let json ← match Json.parse line with
        | .ok j => pure j
        | .error e => throwError "json: {e}"
      let id := (json.getObjValAs? String "id").toOption.getD "?"
      let label := (json.getObjValAs? String "label").toOption.getD "?"
      -- locate formula_ast with the repository parser
      let astStr := (json.getObjVal? "formula_ast").toOption.map (·.compress) |>.getD ""
      match BimodalTools.JsonParse.pFormula (BimodalTools.JsonParse.mkPState astStr) with
      | .error e => IO.println s!"{id}\t{label}\tPARSE_ERROR\t{e}"
      | .ok (φ, _) =>
        let t0 ← IO.monoMsNow
        let (o, c, hb, sz, kk) ← liftTermElabM (runRow φ k.isSome)
        let t1 ← IO.monoMsNow
        IO.println s!"{id}\t{label}\t{o}\t{c}\t{hb}\t{sz}\t{kk}\t{t1 - t0}"

end ReachProbe

#reach_probe "data/bmlogic-bench.jsonl" kernel
