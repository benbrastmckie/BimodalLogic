import FormalSystem.Tactic.FormulaSyntax
import Lean.Elab.Tactic.Rewrite

def applyView (name : TSyntax `ident) (location : Option (TSyntax `ident))
    (fold : Bool) : TacticM Unit := sorry
