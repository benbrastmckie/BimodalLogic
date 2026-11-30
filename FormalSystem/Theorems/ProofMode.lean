/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve
-/

import FormalSystem.Theorems.ProofMode.Boolean
import FormalSystem.Theorems.ProofMode.TMRules
import FormalSystem.Theorems.ProofMode.Instances
import FormalSystem.Theorems.ProofMode.Modal
import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.TemporalBoolean
import FormalSystem.Theorems.ProofMode.TemporalLinearity
import FormalSystem.Theorems.ProofMode.TemporalZTime
import FormalSystem.Theorems.ProofMode.TemporalDense
import FormalSystem.Theorems.ProofMode.TemporalRTime
import FormalSystem.Theorems.ProofMode.PlusRules
import FormalSystem.Theorems.ProofMode.PlusModal
import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.PlusTemporalLinearity
import FormalSystem.Theorems.ProofMode.PlusTemporalBoolean
import FormalSystem.Theorems.ProofMode.PlusTemporalZTime
import FormalSystem.Theorems.ProofMode.PlusTemporalDense
import FormalSystem.Theorems.ProofMode.PlusTemporalRTime
import FormalSystem.Theorems.ProofMode.Congruence
import FormalSystem.Theorems.ProofMode.ModalBoolean
import FormalSystem.Theorems.ProofMode.ModalTemporalBoolean
import FormalSystem.Theorems.ProofMode.PlusModalTemporalBoolean

/-!
# Native rules for compositional proof mode

Derivation-producing propositional, modal, temporal and discrete composition rules for
TM and TM⁺. Frontend elaborators live in `FormalSystem.Automation.ProofMode`.
-/

assert_not_exists FormalSystem.Metalogic.completeness_base
  FormalSystem.Metalogic.completeness_dense FormalSystem.Metalogic.completeness_ztime
  FormalSystem.Metalogic.completeness_rtime
