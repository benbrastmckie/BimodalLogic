/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# The carrying table

The keys are pinned, each row's rules are checked against its source, target and frame flag, and
each row is exercised through a tactic in both languages.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage
open Lean Meta Elab Tactic FormalSystem.Automation.ProofMode
open FormalSystem.Tactic.FormulaSyntax (Language)

namespace BimodalTest.Automation.ProofMode.CarryingTest

variable {fc : FrameClass} (A B : Formula) (P Q : PlusFormula)

#guard carryRules.map (fun row => (row.source, row.target, row.framed)) ==
  #[(`allFuture, `allFuture, false), (`allFuture, `next, true),
    (`allPast, `allPast, false), (`allPast, `prev, true),
    (`box, `box, false), (`diamond, `box, false),
    (`stab, `stab, false), (`dstab, `stab, false),
    (`box, `allFuture, false), (`box, `allPast, false),
    (`box, `always, false)]

-- Each rule takes its bundle first and a source-headed fact last, and carries that fact to the
-- same fact under the target operator, with a frame premise exactly when its row is framed.
-- The rules are generic now, so the audit INSTANTIATES each one at the bundle the language's own
-- interface instance supplies, and checks the instantiated telescope. A row whose bundle a
-- language does not supply is skipped: that absence IS the capability test the elaborator uses.
run_meta do
  let frame := mkConst ``FormalSystem.ProofSystem.FrameClass.Base
  for row in carryRules do
    for language in [Language.tm, Language.plus] do
      withLocalDeclD `A (mkConst language.formulaNamespace) fun a => do
        let context ← contextExpr language.formulaType #[]
        let judgment : Judgment :=
          { formulaType := language.formulaType
            derivation := match language with
              | .tm => ``FormalSystem.ProofSystem.DerivationTree
              | .plus => ``FormalSystem.PlusLanguage.PlusDerivationTree
            frame := frame, context := context, formula := a }
        let some bundle ← judgment.carryBundle? row.bundle | return
        let (arguments, binders, conclusion) ←
          forallMetaTelescope (← getConstInfo row.rule).type
        let explicit := (binders.zipIdx.filterMap fun (info, index) =>
          if info == .default then some index else none)
        unless ← isDefEq arguments[explicit[0]!]! bundle do
          throwError "{row.rule}: the bundle is not the first explicit argument"
        let some result ← judgment? (← instantiateMVars conclusion)
          | throwError "{row.rule}: not a derivation rule"
        let some fact ← judgment? (← instantiateMVars (← inferType arguments[explicit.back!]!))
          | throwError "{row.rule}: the fact is not last"
        unless result.language == language do throwError "{row.rule}: wrong language"
        unless (← operatorArgs? language.formulaType row.source 1 fact.formula).isSome do
          throwError "{row.rule}: wrong source"
        let some body ← operatorArgs? language.formulaType row.target 1 result.formula
          | throwError "{row.rule}: wrong target"
        unless ← isDefEq body[0]! fact.formula do throwError "{row.rule}: the fact is not kept"
        let framed ← arguments.anyM fun argument =>
          return (← instantiateMVars (← inferType argument)).isAppOf ``LE.le
        unless framed == row.framed do throwError "{row.rule}: wrong frame flag"

/-! ## `G` into `G`, `H` into `H`: every frame class -/

example : [A.allFuture] ⊢[fc] A.allFuture.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hA
  lexact hA

example : [A.allPast] ⊢[fc] A.allPast.allPast := by
  lstart hA
  ltemporal_intro past using [] keeping [hA] as hA
  lexact hA

example : PlusDerivationTree fc [P.stab.allFuture] P.stab.allFuture.allFuture := by
  lstart hP
  ltemporal_intro future using [] keeping [hP] as hP
  lexact hP

example : PlusDerivationTree fc [P.stab.allPast] P.stab.allPast.allPast := by
  lstart hP
  ltemporal_intro past using [] keeping [hP] as hP
  lexact hP

/-! ## `G` into `X`, `H` into `Y`: ZTime -/

example : [A.allFuture] ⊢[FrameClass.ZTime] A.allFuture.next := by
  lstart hA
  lstep future using [] keeping [hA] as hA
  lexact hA

example (hZ : FrameClass.ZTime ≤ fc) : [A.allPast] ⊢[fc] A.allPast.prev := by
  lstart hA
  lstep past using [] keeping [hA] as hA
  lexact hA

example (hZ : FrameClass.ZTime ≤ fc) :
    PlusDerivationTree fc [P.stab.allFuture] P.stab.allFuture.next := by
  lstart hP
  lstep future using [] keeping [hP] as hP
  lexact hP

example (hZ : FrameClass.ZTime ≤ fc) :
    PlusDerivationTree fc [P.stab.allPast] P.stab.allPast.prev := by
  lstart hP
  lstep past using [] keeping [hP] as hP
  lexact hP

-- `using` bodies lose their operator and kept facts do not; names follow that order.
example : [A.next, B.allFuture] ⊢[FrameClass.ZTime] (A.and B.allFuture).next := by
  lstart hA hB
  lstep future using [hA] keeping [hB] as hA hB
  lsplit
  · lexact hA
  · lexact hB

/-! ## `□` into `G`, `□` into `H`: every frame class -/

example : [A.box] ⊢[fc] A.box.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hA
  lexact hA

example : [A.box] ⊢[fc] A.box.allPast := by
  lstart hA
  ltemporal_intro past using [] keeping [hA] as hA
  lexact hA

example : PlusDerivationTree fc [P.box] P.box.allFuture := by
  lstart hP
  ltemporal_intro future using [] keeping [hP] as hP
  lexact hP

example : PlusDerivationTree fc [P.box] P.box.allPast := by
  lstart hP
  ltemporal_intro past using [] keeping [hP] as hP
  lexact hP

/-! ## `□` into `△`: every frame class

The `△` target is reached by `ltemporal_intro always`, whose direction keyword is an `ident` and
so needed no syntax change. The `using []` is load-bearing: with `using` omitted,
`scopedGuarantees` auto-selects every context entry whose head matches the scope operator, and
`operatorArgs? `always` matches by definitional equality against the `always` abbrev.
-/

example : [A.box] ⊢[fc] A.box.always := by
  lstart hA
  ltemporal_intro always using [] keeping [hA] as hA
  lexact hA

example : PlusDerivationTree fc [P.box] P.box.always := by
  lstart hP
  ltemporal_intro always using [] keeping [hP] as hP
  lexact hP

/-! ## Rejections name the scope and the sources it accepts -/

/--
error: `keeping` carries only G, □-scoped facts into the G scope; A.allPast needs its own preservation rule
-/
#guard_msgs in
example : [A.allPast] ⊢ A.allPast.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hA

/--
error: `keeping` carries only G-scoped facts into the X scope; A.next needs its own preservation rule
-/
#guard_msgs in
example : [A.next] ⊢[FrameClass.ZTime] A.next.next := by
  lstart hA
  lstep future using [] keeping [hA] as hA

/--
error: `keeping` carries only H, □-scoped facts into the H scope; A needs its own preservation rule
-/
#guard_msgs in
example : [A, B.somePast] ⊢ (B.and A).somePast := by
  lstart hA hB
  ltemporal_cases hB using [] keeping [hA] as hB hA

-- The frame premise of a framed row is the step's own gate.
/-- error: integer-time reasoning requires FrameClass.ZTime ≤ FrameClass.Dense -/
#guard_msgs in
example : [A.allFuture] ⊢[FrameClass.Dense] A.allFuture.next := by
  lstart hA
  lstep future using [] keeping [hA] as hA

-- A kept fact must have a determined formula: an unapplied formula parameter leaves a
-- metavariable that no carrying row can be selected against.
/-- error: `keeping` needs a determined formula; supply its arguments explicitly -/
#guard_msgs in
example (d : ∀ φ : Formula, [A.allFuture] ⊢ φ.allFuture) :
    [A.allFuture] ⊢ A.allFuture.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [d _] as hA

-- `Carrying.lean`'s other diagnostics have no constructible trigger from user syntax and are
-- recorded here rather than pinned:
--
-- * "no carrying rule enters the {target} scope" fires from the row-selection arm only when NO
--   row has the requested target. Every target an in-tree `carriedFacts` call site passes --
--   `next`/`prev` (from `lstep`), `allFuture`/`allPast` (from the eventuality and temporal scope
--   introductions), and `box`/`stab` (from the modal scope introduction and `lmodal_cases`) --
--   now has rows. The arm guards a future caller passing a target with none.
-- * The same message also stands on `carriedFacts`'s `ruleFor` `none` arm, which is unreachable
--   by construction: `carryRule?` returns no row whose `ruleFor` slot for the judgment's
--   language is `none`, so a row reaching that arm has already been filtered out. The
--   TM⁺-only rows are instead gated earlier, by the scope's own language error -- see
--   `ModalTest.lean`'s "settledness requires the TM⁺ language" fixture.
-- * "carrying {source} facts into the {target} scope requires FrameClass.ZTime ≤ …" fires only
--   when a framed row matches and no certificate was supplied. The framed rows are exactly the
--   two whose target is `next`/`prev`, reached only from `lstep`, which always passes its own
--   gate certificate. The gate itself is pinned by the `FrameClass.Dense` example above.

end BimodalTest.Automation.ProofMode.CarryingTest
