/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Pairing
import FormalSystem.Theorems.Combinators
import FormalSystem.Theorems.Propositional.Core
import FormalSystem.Automation.ProofMode

/-!
# The `noncomputable` route through the pairing command

A `DerivationTree` is data, so a second proof and its pairing row are definitions the compiler
generates code for. A proof-mode script that closes a leaf with `lclose` cannot be compiled:
the closer routes through `tautologyDerivableFc'`, which is `noncomputable` because the
deduction theorem reaches `Classical.propDecidable`. `noncomputable reprove X as Y := t`
declares both constants with no code generated.

Three things are pinned below: the modifier admitting a leaf-automation script; a script that
does not need it keeping its generated code; and the modifier's omission producing Lean's own
`dependsOnNoncomputable` error at each of the command's two declaration sites. The second
site's error is a separate report rather than a consequence of the first, which is why the
negative fixture expects two errors and not one.

## Why the rows are registered here

Both statements are registered locally rather than by importing
`BimodalLib.Theorems.Boolean.Base`, which registers them for the library. Two modules of this
test library would then declare the same registry constants: `ProofFragmentTest.lean` registers
`identity` locally for the same reason, and `PairingTest.lean`'s last fixture requires
`identity` to have *no* row. A local registration keeps each fixture's registry state its own.
`em` and `pairing` are registered by no other module of this library.
-/

namespace BimodalLibTest.PairingNoncomputableTest

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

register_theorem FormalSystem.Theorems.Propositional.em
register_theorem FormalSystem.Theorems.Combinators.pairing

/-! ### A noncomputable script is admitted by the modifier

`lclose` alone closes excluded middle. -/

noncomputable reprove FormalSystem.Theorems.Propositional.em as emClosed := by
  intro fc A
  lclose

/-- The pairing row of a noncomputable second proof still holds the row of the statement. -/
example :
    (BimodalLib.Reproofs.BimodalLibTest.PairingNoncomputableTest.emClosed).entry
      = BimodalLib.Registry.FormalSystem.Theorems.Propositional.em := rfl

/-! ### A script that does not need the modifier keeps its code

Conjunction introduction is assembled from derivation constructors and proved rules only, so
nothing in the term is noncomputable. -/

reprove FormalSystem.Theorems.Combinators.pairing as pairingAgain := by
  intro fc A B
  lintro ha
  lintro hb
  lsplit
  · lexact ha
  · lexact hb

/-! The tag follows the modifier at both declaration sites, and only where it was written. -/

run_cmd do
  let env ← Lean.getEnv
  for n in [`BimodalLibTest.PairingNoncomputableTest.emClosed,
            `BimodalLib.Reproofs.BimodalLibTest.PairingNoncomputableTest.emClosed] do
    unless env.contains n do
      throwError "noncomputable reprove: {n} was not declared"
    unless Lean.isNoncomputable env n do
      throwError "noncomputable reprove: {n} is not tagged noncomputable"
  for n in [`BimodalLibTest.PairingNoncomputableTest.pairingAgain,
            `BimodalLib.Reproofs.BimodalLibTest.PairingNoncomputableTest.pairingAgain] do
    unless env.contains n do
      throwError "reprove: {n} was not declared"
    if Lean.isNoncomputable env n then
      throwError "reprove: {n} acquired a noncomputable tag it does not need"

/-! ### Omitting the modifier is Lean's own error, at both declaration sites

The negative control for the route above. Without the modifier the command reaches
`addAndCompile` at both sites, and the compiler reports the dependency it cannot generate code
for: once for the second proof, and once for the pairing row that cites it. -/

/--
error: failed to compile definition, consider marking it as 'noncomputable' because it depends on 'FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'', which is 'noncomputable'
---
error: failed to compile definition, consider marking it as 'noncomputable' because it depends on 'emClosedUnmarked', which is 'noncomputable'
-/
#guard_msgs in
reprove FormalSystem.Theorems.Propositional.em as emClosedUnmarked := by
  intro fc A
  lclose

end BimodalLibTest.PairingNoncomputableTest
