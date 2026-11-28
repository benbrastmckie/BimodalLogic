/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.PlusLanguage.TemporalViews
import FormalSystem.Tactic.FormulaViews

/-!
# Named formula views for TM and TM⁺

Every row of the view registry is registered here, through `register_lview_sig`, which resolves
`T.<op>_expand` at each formula type of the signature and registers the row once per type that
has one.

This module, not `FormalSystem.Tactic.FormulaViews`, is where the rows live. `FormulaViews`
declares the `views` environment extension with `initialize`, and Lean refuses to evaluate an
`[init]` declaration in the module that declares it, so no registration command can run there.
This is the first module downstream of it, so it is the first that can register anything.

Each row's expansion equation is filed with the syntax of the operator it expands -- in
`FormalSystem/Syntax/Formula.lean`, `FormalSystem/PlusLanguage/Formula.lean`, or
`FormalSystem/PlusLanguage/TemporalViews.lean` -- never here. This module carries registrations
and nothing else.
-/

assert_not_exists FormalSystem.ProofSystem.DerivationTree
  FormalSystem.PlusLanguage.PlusDerivationTree

namespace FormalSystem.Tactic.TemporalFormulaViews

/-! ## Core modal and one-step temporal views -/

register_lview_sig diamond
register_lview_sig dstab
register_lview_sig next
register_lview_sig prev

/-! ## Boolean derived connectives -/

register_lview_sig neg
register_lview_sig top
register_lview_sig and
register_lview_sig or
register_lview_sig iff

/-! ## Quantified and bounded temporal views -/

register_lview_sig someFuture
register_lview_sig allFuture
register_lview_sig somePast
register_lview_sig allPast
register_lview_sig kPlus
register_lview_sig kMinus

/-! ## Always, sometimes, and the derived weak and completeness forms -/

register_lview_sig always
register_lview_sig sometimes
register_lview_sig weakFuture
register_lview_sig weakPast
register_lview_sig co

/-! ## Settled and possible future, TM⁺ only -/

register_lview_sig Will
register_lview_sig will
register_lview_sig Could
register_lview_sig could

/-! ## Interval and dual views -/

register_lview_sig release
register_lview_sig trigger
register_lview_sig weakUntil
register_lview_sig weakSince
register_lview_sig strongRelease
register_lview_sig strongTrigger
register_lview_sig before
register_lview_sig inclusiveUntil
register_lview_sig inclusiveSince
register_lview_sig after

end FormalSystem.Tactic.TemporalFormulaViews
