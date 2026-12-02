/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import BimodalTest.Automation.ProofMode.AxiomAuditTest
import BimodalTest.Automation.ProofMode.BooleanTest
import BimodalTest.Automation.ProofMode.CarryingTest
import BimodalTest.Automation.ProofMode.CloseTest
import BimodalTest.Automation.ProofMode.DisplayTest
import BimodalTest.Automation.ProofMode.ErrorTest
import BimodalTest.Automation.ProofMode.InstancesTest
import BimodalTest.Automation.ProofMode.LivenessTest
import BimodalTest.Automation.ProofMode.MetamorphicTest
import BimodalTest.Automation.ProofMode.ModalBooleanTest
import BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest
import BimodalTest.Automation.ProofMode.ModalTest
import BimodalTest.Automation.ProofMode.TemporalBooleanProgressTest
import BimodalTest.Automation.ProofMode.TemporalBooleanTest
import BimodalTest.Automation.ProofMode.TemporalDenseTest
import BimodalTest.Automation.ProofMode.TemporalRTimeTest
import BimodalTest.Automation.ProofMode.TemporalTest
import BimodalTest.Automation.ProofMode.TemporalZTimeTest
import BimodalTest.Automation.ProofMode.ViewsErrorTest

/-!
# Native derivation proof-mode acceptance tests

This module imports only. Every fixture lives in the file named for the operator families its
tactics belong to, under `ProofMode/`; `records/proof-mode-architecture.md` states the naming
scheme.
-/
