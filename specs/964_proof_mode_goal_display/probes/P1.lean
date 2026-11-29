import FormalSystem.Automation.ProofMode
import FormalSystem.Theorems.Perpetuity

open FormalSystem.Syntax FormalSystem.ProofSystem

set_option linter.unusedTactic false

-- P3 shape: □φ → □△φ
example {fc : FrameClass} (φ : Formula) : ⊢[fc] φ.box.imp (φ.always.box) := by
  lintro hA
  trace_state
  lmodal_intro necessity using [] keeping [hA] as hb
  trace_state
  ltemporal_intro always using [] keeping [hb] as hk
  trace_state
  lmodal_use hk
