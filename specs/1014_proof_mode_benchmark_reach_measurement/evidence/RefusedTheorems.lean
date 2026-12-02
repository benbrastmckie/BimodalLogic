import FormalSystem.Automation.ProofMode
open FormalSystem.Syntax FormalSystem.ProofSystem

/-- `□□⊥ → ⊥` -/
noncomputable example : DerivationTree .Base [] ((Formula.bot.box.box).imp .bot) := by
  have h : DerivationTree .Base [] ((Formula.bot.box.box.imp Formula.bot.box).imp
      ((Formula.bot.box.imp .bot).imp ((Formula.bot.box.box).imp .bot))) := by lclose
  exact .modus_ponens _ _ _ (.modus_ponens _ _ _ h (.axiom _ _ (.modal_t _) (by decide)))
    (.axiom _ _ (.modal_t _) (by decide))

/-- `□p → (□(□p → ⊥) → ⊥)` -/
noncomputable example : DerivationTree .Base [] ((Formula.atom (Atom.mkBase "p")).box.imp ((((Formula.atom (Atom.mkBase "p")).box.imp .bot).box).imp .bot)) := by
  have h : DerivationTree .Base [] (((((Formula.atom (Atom.mkBase "p")).box.imp .bot).box).imp ((Formula.atom (Atom.mkBase "p")).box.imp .bot)).imp
      ((Formula.atom (Atom.mkBase "p")).box.imp ((((Formula.atom (Atom.mkBase "p")).box.imp .bot).box).imp .bot))) := by lclose
  exact .modus_ponens _ _ _ h (.axiom _ _ (.modal_t _) (by decide))
