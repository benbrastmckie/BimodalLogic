/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem
import BimodalLib.Theorems.Boolean.Base
import BimodalLib.Theorems.Enumerated.Base
import BimodalLib.Theorems.ModalBoolean.Base
import BimodalLib.Theorems.ModalBoolean.Stability
import BimodalLib.Theorems.ModalTemporalBoolean.Base
import BimodalLib.Theorems.ModalTemporalBoolean.Stability
import BimodalLib.Theorems.TemporalBoolean.Base
import BimodalLib.Theorems.TemporalBoolean.Dense
import BimodalLib.Theorems.TemporalBoolean.RTime
import BimodalLib.Theorems.TemporalBoolean.ZTime
import BimodalLib.ProofFragment
import BimodalLib.Subsumption
import BimodalLib.Registry.Complete

/-!
# The registry is complete

This module runs the registration check over the published library. It imports the root
`FormalSystem`, so that every module under `FormalSystem/Theorems/` is in scope, and every
registration module. It fails to build when a closed derivation declared under
`FormalSystem/Theorems/`, outside its `ProofMode/` directory, has no `register_theorem` line.

It then runs the same check a second time, aimed at this library's own entry modules, where
the `⊡` laws are derived. That run is what makes the L⁺ half of the registry complete by
construction rather than by hand: a closed `PlusDerivationTree` declared under
`BimodalLib/Theorems/` with no `register_plus_theorem` line fails this module's build.

It then runs the proof-fragment check: the module fails to build when a registered theorem whose
reference proof leaves the cell of its statement has neither a proved conservativity edge out of
that cell nor a reason recorded with `record_proof_fragment`.

Finally it runs the non-redundancy check over the machine-generated entries, which is a build
invariant for them and only for them -- see the comment at the wiring site below.
-/

assert_registry_complete

-- A SECOND, L⁺-AIMED RUN. The run above scans `FormalSystem.Theorems`, where every closed
-- derivation is stated over the base language; the `⊡` laws are derived in this library's own
-- entry modules instead, because the library lane adds nothing to the proof system. Without
-- this run the L⁺ half of the registry would be complete by hand rather than by construction:
-- a closed `PlusDerivationTree` added to an entry module and left unregistered would build.
-- The exclusion prefix names no module and is there because the command's two-argument form
-- requires one.
assert_registry_complete BimodalLib.Theorems excluding BimodalLib.Theorems.Excluded

assert_proof_fragments_recorded

-- The PREFIX IS DELIBERATE and the check must not be "completed" by deleting it. Scoped to
-- `BimodalLib.Theorems.Enumerated`, the invariant reads: every machine-generated entry is
-- non-redundant against every row in scope. Only the CANDIDATE side is scoped; the comparison
-- side still ranges over the whole registry, so a generated entry that duplicates a
-- hand-curated law is still caught, which is the property the pipeline's ADMISSION rule asks
-- for. Unscoped, the same command reports 26 of the 190 live rows as substitution instances of
-- another row, and those 26 are deliberate named laws rather than defects --
-- `Combinators.topThm : ⊤` is `Combinators.identity` at `⊥` and its own proof term is literally
-- `identity Formula.bot`; `Propositional.em : A ∨ ¬A` unfolds to `(A → ⊥) → (A → ⊥)`, an
-- instance of `A → A`. The reference manual cites them, so they are out of scope here rather
-- than exempted: there is no baseline file and no ledger row for them anywhere.
assert_no_subsumed_entries BimodalLib.Theorems.Enumerated
