/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import BimodalTools.ProofModeReach

/-!
# Tests of the proof-mode reach harness

`BimodalTools/ProofModeReach.lean` runs the proof mode's leaf closer on labelled corpus rows. The
corpus it was written for lives under the gitignored dataset directory, so these tests run it on
committed rows instead and pin everything it prints.

## The seeded fixture

`Tests/fixtures/proof-mode-reach-sample.jsonl` holds 33 rows copied verbatim from the labelled
benchmark; the sampling recipe is in `Tests/fixtures/README.md`. The first test pins every row's
record — outcome, arm, refusal class, built term size, kernel verdict — and the summary tables.
The fixture is read with `include_str`, so the rows go through the same reader as the dataset.

Heartbeats are the one field that is not a function of the rows and the toolchain, so every
command here runs under `proofModeReach.zeroHeartbeats`.

## What the fixture cannot reach

Every benchmark row is at frame class `Base`, parses, and is either closed or refused as
`neither_arm`. The remaining behaviour is pinned on hand-written rows:

* the **hard failure** — a theorem relabelled `invalid` is closed, and the command throws;
* an **unmapped frame class**, an **unparseable line** and a **row with no formula** — each a
  thrown error, never a skipped row;
* the **leaf ceiling** refusal, and a label that is neither `valid` nor `invalid`.
* a **theorem the closer refuses**, with the derivation that shows it is one.

Three classes are left unpinned. `heartbeat_timeout` and `rec_depth` cannot be triggered
deterministically at a formula size worth committing. `no_closer_for_calculus` is unreachable by
construction: the harness states every goal in TM, the one calculus the closer accepts.
`kernel_rejected` would need the closer to build an ill-typed term, which is the defect the
kernel check exists to catch and not something a test can arrange.
-/

namespace BimodalToolsTest.ProofModeReachTest

open FormalSystem.Syntax FormalSystem.ProofSystem

/-- `□p`, at the base atom `p`. -/
abbrev boxP : Formula := (Formula.atom (Atom.mkBase "p")).box

/-! ## The seeded fixture -/

/--
info: {"arm":"none","fragment":"propositional","heartbeats_k":0,"id":"bmlogic-bench-00008","kernel":"not_run","label":"invalid","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
{"arm":"none","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00017","kernel":"not_run","label":"invalid","modal_depth":1,"outcome":"refused","refusal":"neither_arm","temporal_depth":1,"term_size":0}
{"arm":"builder","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00071","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":633}
{"arm":"propositional","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00149","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":333}
{"arm":"none","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00153","kernel":"not_run","label":"invalid","modal_depth":2,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
{"arm":"builder","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00171","kernel":"ok","label":"valid","modal_depth":2,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":577}
{"arm":"propositional","fragment":"propositional","heartbeats_k":0,"id":"bmlogic-bench-00185","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":255}
{"arm":"propositional","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00187","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":255}
{"arm":"none","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00208","kernel":"not_run","label":"invalid","modal_depth":1,"outcome":"refused","refusal":"neither_arm","temporal_depth":1,"term_size":0}
{"arm":"builder","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00218","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":267}
{"arm":"propositional","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00220","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":221}
{"arm":"builder","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00289","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":633}
{"arm":"none","fragment":"propositional","heartbeats_k":0,"id":"bmlogic-bench-00298","kernel":"not_run","label":"invalid","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
{"arm":"none","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00316","kernel":"not_run","label":"invalid","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":1,"term_size":0}
{"arm":"propositional","fragment":"propositional","heartbeats_k":0,"id":"bmlogic-bench-00334","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":409}
{"arm":"propositional","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00355","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":185}
{"arm":"none","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00365","kernel":"not_run","label":"invalid","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":2,"term_size":0}
{"arm":"none","fragment":"propositional","heartbeats_k":0,"id":"bmlogic-bench-00368","kernel":"not_run","label":"invalid","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
{"arm":"none","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00418","kernel":"not_run","label":"invalid","modal_depth":1,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
{"arm":"none","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00471","kernel":"not_run","label":"invalid","modal_depth":1,"outcome":"refused","refusal":"neither_arm","temporal_depth":1,"term_size":0}
{"arm":"propositional","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00500","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":201}
{"arm":"none","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00517","kernel":"not_run","label":"invalid","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":2,"term_size":0}
{"arm":"builder","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00531","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":2,"term_size":1325}
{"arm":"builder","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00543","kernel":"ok","label":"valid","modal_depth":2,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":535}
{"arm":"builder","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00558","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":2,"term_size":1445}
{"arm":"none","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00573","kernel":"not_run","label":"invalid","modal_depth":1,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
{"arm":"propositional","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00603","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":277}
{"arm":"propositional","fragment":"propositional","heartbeats_k":0,"id":"bmlogic-bench-00632","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":255}
{"arm":"propositional","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00676","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":201}
{"arm":"builder","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00740","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":813}
{"arm":"propositional","fragment":"temporal","heartbeats_k":0,"id":"bmlogic-bench-00754","kernel":"ok","label":"valid","modal_depth":0,"outcome":"closed","refusal":"none","temporal_depth":2,"term_size":205}
{"arm":"propositional","fragment":"bimodal","heartbeats_k":0,"id":"bmlogic-bench-00770","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":1,"term_size":185}
{"arm":"builder","fragment":"modal","heartbeats_k":0,"id":"bmlogic-bench-00772","kernel":"ok","label":"valid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":155}
summary rows=33 valid=21 invalid=12 other=0
summary invalid_checked=12 invalid_closed=0
all=rows label=valid rows=21 closed=21 propositional=12 builder=9 refused=0
all=rows label=invalid rows=12 closed=0 propositional=0 builder=0 refused=12
fragment=propositional label=valid rows=3 closed=3 propositional=3 builder=0 refused=0
fragment=propositional label=invalid rows=3 closed=0 propositional=0 builder=0 refused=3
fragment=modal label=valid rows=6 closed=6 propositional=3 builder=3 refused=0
fragment=modal label=invalid rows=3 closed=0 propositional=0 builder=0 refused=3
fragment=temporal label=valid rows=6 closed=6 propositional=3 builder=3 refused=0
fragment=temporal label=invalid rows=3 closed=0 propositional=0 builder=0 refused=3
fragment=bimodal label=valid rows=6 closed=6 propositional=3 builder=3 refused=0
fragment=bimodal label=invalid rows=3 closed=0 propositional=0 builder=0 refused=3
modal_depth=0 label=valid rows=9 closed=9 propositional=6 builder=3 refused=0
modal_depth=0 label=invalid rows=6 closed=0 propositional=0 builder=0 refused=6
modal_depth=1 label=valid rows=10 closed=10 propositional=6 builder=4 refused=0
modal_depth=1 label=invalid rows=5 closed=0 propositional=0 builder=0 refused=5
modal_depth=2 label=valid rows=2 closed=2 propositional=0 builder=2 refused=0
modal_depth=2 label=invalid rows=1 closed=0 propositional=0 builder=0 refused=1
temporal_depth=0 label=valid rows=9 closed=9 propositional=6 builder=3 refused=0
temporal_depth=0 label=invalid rows=6 closed=0 propositional=0 builder=0 refused=6
temporal_depth=1 label=valid rows=9 closed=9 propositional=5 builder=4 refused=0
temporal_depth=1 label=invalid rows=4 closed=0 propositional=0 builder=0 refused=4
temporal_depth=2 label=valid rows=3 closed=3 propositional=1 builder=2 refused=0
temporal_depth=2 label=invalid rows=2 closed=0 propositional=0 builder=0 refused=2
refusal=neither_arm label=invalid rows=12
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach include_str "../fixtures/proof-mode-reach-sample.jsonl"

/-! ## The hard failure

`□p → p` is a theorem the builder arm closes. Labelled `invalid`, it must stop the run: the row's
record is logged, then the error names the row. -/

/--
info: {"arm":"builder","fragment":"modal","heartbeats_k":0,"id":"hand-relabelled","kernel":"ok","label":"invalid","modal_depth":1,"outcome":"closed","refusal":"none","temporal_depth":0,"term_size":507}
---
error: proof-mode reach: HARD FAILURE: row hand-relabelled is labelled invalid, and lclose closed it with a kernel-accepted derivation (builder arm)
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "{\"id\":\"hand-relabelled\",\"label\":\"invalid\",\"frame_class\":\"Base\",\"formula_ast\"\
  :{\"tag\":\"imp\",\"left\":{\"tag\":\"box\",\"child\":{\"tag\":\"atom\",\"name\":\"p\"}},\
  \"right\":{\"tag\":\"atom\",\"name\":\"p\"}},\"metrics\":{\"modalDepth\":1,\"temporalDepth\
  \":0}}"

/-! ## Rows that are refused as rows

An unmapped frame class, a line that is not JSON, and a row with no formula each throw, naming
the line. None is skipped. -/

/--
error: proof-mode reach: line 1 is not a usable row: unknown frame_class tag "Dense"; this harness maps "Base" only
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "{\"id\":\"hand-frame\",\"label\":\"valid\",\"frame_class\":\"Dense\",\"formula_ast\":{\"ta\
  g\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p\"},\"right\":{\"tag\":\"atom\",\"name\
  \":\"p\"}},\"metrics\":{\"modalDepth\":0,\"temporalDepth\":0}}"

/--
error: proof-mode reach: line 1 is not a usable row: offset 38: unexpected end of input
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "{\"id\":\"hand-truncated\",\"label\":\"valid\""

/--
error: proof-mode reach: line 1 is not a usable row: property not found: formula_ast
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "{\"id\":\"hand-no-formula\",\"label\":\"valid\",\"frame_class\":\"Base\",\"metrics\":{\"mo\
  dalDepth\":0,\"temporalDepth\":0}}"

/-! ## Refusal classes and labels the fixture does not reach

The closer reifies at most 15 distinct opaque subformulas. Sixteen distinct atoms are one past
that, so the row is refused as `leaf_ceiling` before either arm runs. Its label, `probe`, is
neither `valid` nor `invalid`, so the row is counted under `other` with no expectation. -/

/--
info: {"arm":"none","fragment":"propositional","heartbeats_k":0,"id":"hand-ceiling","kernel":"not_run","label":"probe","modal_depth":0,"outcome":"refused","refusal":"leaf_ceiling","temporal_depth":0,"term_size":0}
summary rows=1 valid=0 invalid=0 other=1
summary invalid_checked=0 invalid_closed=0
all=rows label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
fragment=propositional label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
modal_depth=0 label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
temporal_depth=0 label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
refusal=leaf_ceiling label=probe rows=1
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "{\"id\":\"hand-ceiling\",\"label\":\"probe\",\"frame_class\":\"Base\",\"formula_ast\":{\"t\
  ag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p0\"},\"right\":{\"tag\":\"imp\",\"left\
  \":{\"tag\":\"atom\",\"name\":\"p1\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\
  \",\"name\":\"p2\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p3\"}\
  ,\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p4\"},\"right\":{\"tag\"\
  :\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p5\"},\"right\":{\"tag\":\"imp\",\"left\":{\
  \"tag\":\"atom\",\"name\":\"p6\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"\
  name\":\"p7\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p8\"},\"ri\
  ght\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p9\"},\"right\":{\"tag\":\"im\
  p\",\"left\":{\"tag\":\"atom\",\"name\":\"p10\"},\"right\":{\"tag\":\"imp\",\"left\":{\"ta\
  g\":\"atom\",\"name\":\"p11\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"nam\
  e\":\"p12\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p13\"},\"rig\
  ht\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p14\"},\"right\":{\"tag\":\"at\
  om\",\"name\":\"p15\"}}}}}}}}}}}}}}}},\"metrics\":{\"modalDepth\":0,\"temporalDepth\":0}}"

/-! Fifteen atoms are inside the ceiling: the same shape is then refused by the arms themselves. -/

/--
info: {"arm":"none","fragment":"propositional","heartbeats_k":0,"id":"hand-under-ceiling","kernel":"not_run","label":"probe","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
summary rows=1 valid=0 invalid=0 other=1
summary invalid_checked=0 invalid_closed=0
all=rows label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
fragment=propositional label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
modal_depth=0 label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
temporal_depth=0 label=probe rows=1 closed=0 propositional=0 builder=0 refused=1
refusal=neither_arm label=probe rows=1
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "{\"id\":\"hand-under-ceiling\",\"label\":\"probe\",\"frame_class\":\"Base\",\"formula_ast\
  \":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p0\"},\"right\":{\"tag\":\"imp\"\
  ,\"left\":{\"tag\":\"atom\",\"name\":\"p1\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\
  \"atom\",\"name\":\"p2\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\
  \"p3\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p4\"},\"right\":{\
  \"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p5\"},\"right\":{\"tag\":\"imp\",\"l\
  eft\":{\"tag\":\"atom\",\"name\":\"p6\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"at\
  om\",\"name\":\"p7\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p8\
  \"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p9\"},\"right\":{\"ta\
  g\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p10\"},\"right\":{\"tag\":\"imp\",\"left\
  \":{\"tag\":\"atom\",\"name\":\"p11\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\
  \",\"name\":\"p12\"},\"right\":{\"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p13\
  \"},\"right\":{\"tag\":\"atom\",\"name\":\"p14\"}}}}}}}}}}}}}}},\"metrics\":{\"modalDepth\
  \":0,\"temporalDepth\":0}}"

/-! Blank lines are skipped, and a `timeout` label is reported like any other third label. -/

/--
info: {"arm":"none","fragment":"propositional","heartbeats_k":0,"id":"hand-blank","kernel":"not_run","label":"timeout","modal_depth":0,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
summary rows=1 valid=0 invalid=0 other=1
summary invalid_checked=0 invalid_closed=0
all=rows label=timeout rows=1 closed=0 propositional=0 builder=0 refused=1
fragment=propositional label=timeout rows=1 closed=0 propositional=0 builder=0 refused=1
modal_depth=0 label=timeout rows=1 closed=0 propositional=0 builder=0 refused=1
temporal_depth=0 label=timeout rows=1 closed=0 propositional=0 builder=0 refused=1
refusal=neither_arm label=timeout rows=1
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "\n{\"id\":\"hand-blank\",\"label\":\"timeout\",\"frame_class\":\"Base\",\"formula_ast\":{\
  \"tag\":\"imp\",\"left\":{\"tag\":\"atom\",\"name\":\"p\"},\"right\":{\"tag\":\"atom\",\"n\
  ame\":\"q\"}},\"metrics\":{\"modalDepth\":0,\"temporalDepth\":0}}\n\n"

/-! ## A theorem the closer refuses

`□□⊥ → ⊥` and `□p → (□(□p → ⊥) → ⊥)` are theorems of TM at `Base`, and `lclose` refuses both:
neither is a propositional tautology over opaque leaves, and the builder declines them. The two
derivations below establish that they ARE theorems, each from instances of the modal T axiom
with the propositional step closed by `lclose` itself; the pin after them records the refusal of
the first, stated as a row labelled `valid`. A closer that learns to supply the T instance turns
that pin red, which is the signal to update the reach page. -/

/-- `□□⊥ → ⊥`, from T at `□⊥` and T at `⊥`. -/
noncomputable example : DerivationTree .Base [] ((Formula.bot.box.box).imp .bot) := by
  have h : DerivationTree .Base [] ((Formula.bot.box.box.imp Formula.bot.box).imp
      ((Formula.bot.box.imp .bot).imp ((Formula.bot.box.box).imp .bot))) := by lclose
  exact .modus_ponens _ _ _ (.modus_ponens _ _ _ h (.axiom _ _ (.modal_t _) (by decide)))
    (.axiom _ _ (.modal_t _) (by decide))

/-- `□p → (□(□p → ⊥) → ⊥)`, from T at `□p → ⊥`. -/
noncomputable example : DerivationTree .Base []
    (boxP.imp (((boxP.imp .bot).box).imp .bot)) := by
  have h : DerivationTree .Base [] ((((boxP.imp .bot).box).imp (boxP.imp .bot)).imp
      (boxP.imp (((boxP.imp .bot).box).imp .bot))) := by lclose
  exact .modus_ponens _ _ _ h (.axiom _ _ (.modal_t _) (by decide))

/--
info: {"arm":"none","fragment":"modal","heartbeats_k":0,"id":"hand-edge","kernel":"not_run","label":"valid","modal_depth":2,"outcome":"refused","refusal":"neither_arm","temporal_depth":0,"term_size":0}
summary rows=1 valid=1 invalid=0 other=0
summary invalid_checked=0 invalid_closed=0
all=rows label=valid rows=1 closed=0 propositional=0 builder=0 refused=1
fragment=modal label=valid rows=1 closed=0 propositional=0 builder=0 refused=1
modal_depth=2 label=valid rows=1 closed=0 propositional=0 builder=0 refused=1
temporal_depth=0 label=valid rows=1 closed=0 propositional=0 builder=0 refused=1
refusal=neither_arm label=valid rows=1
-/
#guard_msgs in
set_option proofModeReach.zeroHeartbeats true in
#proof_mode_reach
  "{\"id\":\"hand-edge\",\"label\":\"valid\",\"frame_class\":\"Base\",\"formula_ast\":{\"tag\
  \":\"imp\",\"left\":{\"tag\":\"box\",\"child\":{\"tag\":\"box\",\"child\":{\"tag\":\"bot\"\
  }}},\"right\":{\"tag\":\"bot\"}},\"metrics\":{\"modalDepth\":2,\"temporalDepth\":0}}"

end BimodalToolsTest.ProofModeReachTest
