/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalLib.Diagnostics.Emit
import BimodalLib.Theorems.ModalTemporalBoolean.Base
import FormalSystem.Automation.ProofMode

/-!
# Proof-mode scripts: the `ModalTemporalBoolean` Perpetuity section

Second proofs, written in the derivation proof mode, of the registered Perpetuity statements:
the six principles P1 to P6, and the bridge and monotonicity rows beside them.

Each script is paired by `reprove` with the statement it proves, so a script proving anything
else is a type error, and each carries a diagnostic record naming its outcome and, where the
mode's own rules did not suffice, its failure class.

A script opens with `intro` over the registered statement's own binders and goes straight to
`lintro`. It never opens with `lstart`: against a closed registered statement, with no context
hypotheses to name, `lstart` emits "'lstart' tactic does nothing" from
`linter.unusedTactic`, and this library is built under `--wfail`. That is recorded as a finding
about the mode rather than worked around by weakening the linter.
-/

namespace BimodalLib.ProofMode.ModalTemporalBoolean

open FormalSystem.Syntax FormalSystem.ProofSystem BimodalLib

end BimodalLib.ProofMode.ModalTemporalBoolean
