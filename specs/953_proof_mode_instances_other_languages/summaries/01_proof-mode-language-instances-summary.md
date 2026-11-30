# Implementation Summary: Task #953

- **Task**: 953 - proof_mode_instances_other_languages
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T12:50:00Z
- **Completed**: 2026-11-30T13:58:00Z
- **Effort**: ~1h10m (plan estimated 14 hours)
- **Dependencies**: 952 (`proof_mode_abstract_frontend_interface`, completed), 962 (`proof_mode_deduction_theorems_star_open`, completed)
- **Artifacts**: plans/01_proof-mode-language-instances.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Every object language under `FormalSystem/*Language/` is now accounted for against the
fourteen-class proof-mode interface, which is this record's DONE WHEN. A generic `HilbertBase`
bridge supplies the whole Boolean family once for all three non-TM calculi; TM⁻ instantiates
eight of the fourteen classes, TM⋆ and TM▷ the Boolean family each; and the four directories with
no derivation calculus plus the six classes TM⁻ does not instantiate each have a named,
operator-inventory reason recorded in the user guide. All seven plan phases are `[COMPLETED]`,
each with its own commit.

## What Changed

### New modules

- `FormalSystem/Theorems/ProofMode/HilbertBase.lean` — the `HilbertBase` **structure** (never a
  class) over six base operations `assumption`, `mp`, `weakening`, `exFalso`, `peirce`,
  `deduction`, with thirteen declarations derived once over it: the eight closed `Boolean`
  schemata (`impRefl`, `impTrans`, `impPost`, `impCompose`, `notNotIntro`, `doubleNegation`,
  `contraposeImp`, `pairing`), both `ConjElim` fields (`lceImp`, `rceImp`),
  `BooleanTransform.orElim`, and two conveniences (`assumptionHead`, `thmIn`).
- `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` — TM⁻'s instances of eight classes
  (`Boolean`, `BooleanTransform`, `ConjElim`, `Modal`, `ModalBoolean`, `Temporal`,
  `TemporalBoolean`, `TemporalDense`), plus `minusSubstContext`, `minusHilbertBase`,
  `minusBoxNecessity`, both `Tense` bundles, `minusReflection`, `minusConnect`, both `DenseStep`
  bundles, the four pinned `Tense` schemata, `minusDensityPast`, and the private helper
  `minusFlipImp`.
- `FormalSystem/Theorems/ProofMode/Instances/Star.lean` — TM⋆'s `Boolean`/`BooleanTransform`/
  `ConjElim` over `starHilbertBase`, citing `starDeductionTheorem` and `starSubstContext`.
- `FormalSystem/Theorems/ProofMode/Instances/Open.lean` — the same for TM▷ over
  `openDeductionTheorem` and `openSubstContext`.
- `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` — twenty-three examples applying
  generic rules at TM⁻, TM⋆ and TM▷ with nothing restated, three `languageName` self-naming rows,
  three TM⁻ absence rows, and twenty-one `#guard_msgs`-pinned `#print axioms` rows at `[propext]`.
- `docs/user-guide/proof-mode/languages.md` — the per-language and per-class accounting.

### Moved (§ M9a's recorded layer ruling)

- `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` →
  `FormalSystem/Theorems/MinusDeduction.lean`
- `FormalSystem/Metalogic/Conservativity/MinusTemporalDerived.lean` →
  `FormalSystem/Theorems/MinusTemporalDerived.lean`

Both keep their `FormalSystem.Metalogic.Conservativity` namespace, and each gained a
`## Layer and namespace` docstring section recording the path/namespace mismatch and why.

### Updated

`FormalSystem/Metalogic/Conservativity.lean` (two imports removed, the re-export inventory and
the import-graph paragraph rewritten), `FormalSystem/Metalogic/Conservativity/MinusMCS.lean`,
`MinusCanonicalFrame.lean`, `FragmentAxiomatization.lean`,
`FormalSystem/OpenLanguage/OpenDeduction.lean`, `FormalSystem/StarLanguage/StarDeduction.lean`,
`FormalSystem/Theorems/ProofMode.lean`, `FormalSystem/Theorems/ProofMode/Instances.lean`,
`Tests/BimodalTest/Automation/ProofModeTest.lean`,
`docs/user-guide/derivation-proof-mode.md`, `docs/theorem-index.md` (rows 672-675's source-path
column only), `records/proof-mode.md` (§ M9a), `scripts/module-invariants-allowlist.txt`
(five verified entries), `Tests/BimodalTest/Automation/README.md`, the three ProofMode READMEs,
and the generated inventory blocks in `README.md`, `FormalSystem/README.md`,
`FormalSystem/Theorems/README.md`, `FormalSystem/Metalogic/README.md`,
`FormalSystem/Metalogic/Conservativity/README.md`, `FormalSystem.lean` and
`typst/generated/status.typ`.

## Decisions

- **`HilbertBase` is a plain `structure`, not a class.** As a class it would become an
  instance-synthesis candidate wherever `Boolean` is wanted, handing its `deduction` field's
  axiom cost to every Boolean rule — the measured defect `BooleanTransform` and `ConjElim` were
  split out of `Boolean` to avoid.
- **`exFalso` and `peirce` are stated at an arbitrary context, not at `[]`.** All three calculi's
  `.axiom` constructor takes `Γ` explicitly, so this costs nothing and shortens every derivation.
- **`Instances/Minus.lean` is four alternating namespace blocks.** The four `Tense` suppliers
  need `minusHilbertBase`'s `contraposeImp` and `impCompose`, which live in
  `FormalSystem.Theorems.ProofMode`, while the Challenge pins the suppliers in
  `FormalSystem.MinusLanguage.ProofMode`. The alternative was a TM⁻-local re-transcription of
  closed contraposition — exactly the duplication the bridge exists to remove.
- **`TM.lean` and `Plus.lean` deliberately do NOT adopt the bridge.** Both already had every
  closed schema natively or by substitution transfer, and rerouting them would move measured
  axiom profiles that `AxiomAuditTest.lean` pins.
- **The moved modules keep their namespace**, which keeps the C14 axiom baseline's four
  fully-qualified `boxGlobal*` names and `docs/theorem-index.md`'s declaration-name column valid
  with no gate-script edit.

## Plan Deviations

- **Phase 2** altered: the plan says the bridge derives "the ten closed `Boolean` schemata". The
  live `Boolean` class has **eight** non-structural fields, not ten, so the bridge derives
  8 + 2 `ConjElim` + 1 `orElim` = 11 schemata, which with the two conveniences is the plan's own
  total of thirteen declarations. The plan's "ten" is a carried research figure; `## Decisions`
  deliberately left the bridge's shape unpinned.
- **Phase 4** widened: the plan asserts "exactly four new field derivations are needed and no
  more". Six new declarations landed — the four pinned `Tense` schemata plus `minusDensityPast`
  (a genuine fifth field derivation: `Axiom.dn` is `GGφ → Gφ` and TM⁻ has no past axiom for it,
  so `DenseStep`'s past field needs it exactly as TM's `tmDensityPast` does) and the private
  helper `minusFlipImp` (not a field derivation). The plan's Phase 4 Contingency authorises
  deriving a fifth in place and reporting the widening.
- **Phase 4** skipped: the bridging-step task item did not fire. `Sig.neg`/`Sig.and` at
  `MinusFormula` are definitionally `MinusFormula.neg`/`.and` and `HasImp.imp` is the
  `MinusFormula.imp` projection, so every supplier went through unchanged — no named `rfl` lemma
  and no `show` appears anywhere in the module.
- **Phase 7** altered: the plan says "Source has no formula type either". It does have one,
  `FormalSystem.SourceLanguage.Sentence` at `SourceLanguage/Sentence.lean:112`, with a primitive
  `neg`/`wedge`/`vee` basis. The guide states the measured fact instead: all four calculus-free
  directories define a formula type, and the reason none can have an instance is that each has
  no derivation family `D` to index the classes by.
- **Phases 2, 3 and 5** each touched one generated surface the plan's phase lists omit:
  `FormalSystem/README.md` carries an inventory block that a new file under `FormalSystem/` also
  moves. Reported and staged, since leaving it would fail INV on the next phase. Conversely
  `FormalSystem/Theorems/README.md` was not rewritten in Phases 3, 4 and 5 although the plan
  predicted it; staging followed `git status --short` rather than the prediction in both
  directions.

## Verification

- **Build**: Success. `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build`
  exits 0 — 3040 jobs, **0 errors and 0 warnings**. CI builds with `--wfail`, so the
  zero-warning figure is load-bearing; three lint warnings introduced along the way (two
  over-length lines from the longer post-move paths, two from a qualified `Context` in the test
  file) were each repaired before their phase's commit.
- **Sorry count**: 0. `lean-sorry-census.sh` over all six resolved source roots reports
  `sorry_count: 0` with an empty inventory, and each of the five new files contains zero
  occurrences of the string.
- **Axiom count**: **0 real `axiom` declarations**, unchanged. Reported honestly, because the
  census grep is misleading here: `grep -rn '^axiom '` returns 16 hits (15 at the starting
  commit), and **every one is docstring prose** whose line happens to begin with the wrapped word
  "axiom". The 15→16 delta is entirely `HilbertBase.lean`'s own docstring line "axiom cost would
  then join the profile of every Boolean rule". Zero of the hits is a declaration. The
  authoritative evidence is C14 PASS ("every pinned declaration matches its axiom baseline")
  together with the measured profiles below.
- **Axiom profiles**: all 33 new declarations measure exactly `[propext]`, measured with
  `#print axioms` rather than carried — the three TM⁻ Boolean-family instances,
  `instModalMinus`, `instModalBooleanMinus`, `instTemporalMinus`, `instTemporalBooleanMinus`,
  `instTemporalDenseMinus`, `minusHilbertBase`, `minusSubstContext`, `minusBoxNecessity`, both
  `Tense` bundles, `minusReflection`, `minusConnect`, the four pinned `Tense` suppliers,
  `minusDensityPast`, TM⋆'s three instances plus `starHilbertBase`, and TM▷'s three plus
  `openHilbertBase`. This confirms the research report's recommendation-2 figure with more
  declarations than it measured, and all twenty-one pinned rows in `InstancesTest.lean` match.
- **Vacuous count**: **0 in this task's files**; 2 tree-wide, both pre-existing and in files this
  task did not touch — `FormalSystem/Semantics/PointTransport.lean:215`
  (`def AnyPoint (_p _q : Point L F) : Prop := True`, a deliberately total relation passed as a
  parameter, last changed by `df5fa9449`) and
  `FormalSystem/Examples/TemporalStructures.lean:495`
  (`theorem int_domain_universal (t : Int) : intTimeHistory.domain t := trivial`, whose goal
  genuinely reduces, last changed by `80aea7d7d`). Both figures are stated rather than only the
  convenient one.
- **Tests**: Passed. `BimodalTest.Automation.ProofModeTest` builds clean (793 jobs, 0
  diagnostics), so every `#guard_msgs` block matched. The "existing acceptance tests pass
  unchanged" criterion is met in the strong sense: `AxiomAuditTest.lean`, `BooleanTest.lean`,
  `ModalTest.lean`, `TemporalTest.lean` and `ErrorTest.lean` each build with zero diagnostics
  **and** are byte-identical — `git diff --stat` over all five is empty.
- **Statement fidelity**: all five Challenge-pinned signatures elaborate verbatim. A probe
  asserts each pinned surface form as an expected type and accepts the landed declaration;
  for `minusSubstContext` both directions were checked. `lean-challenge-snapshot.sh --check`
  reports an advisory drift on `minusSubstContext` which is a **textual-capture artifact, not a
  weakening**: the recorded form is the named-binder shape and the landed form the pi-telescope
  shape the equation compiler requires for structural recursion — the shape the plan itself
  instructed by naming `starSubstContext` as the template, and which `starSubstContext` and
  `openSubstContext` both use. The checker's "current" string also over-captured, swallowing the
  following `end`/`namespace`/`open` lines, so it is not comparing a signature at all. Per
  `rules/plan-compliance.md` this advisory verdict must not set `verification_passed` false.
- **`check-metalogic-cycles.sh`**: exit 0, all three assertions PASS, upward import set still
  exactly the recorded 10 lines. Verified rather than assumed for Phase 5, whose two modules add
  `Theorems/` → language-directory edges; those are downward and the gate's assertion B does not
  count them.
- **`check-module-invariants.sh`**, read per check: INV, C4, C12, C13, C14, C15, C20 tier 1,
  C26, C32 and C33 all PASS. **C5 finished at 4 findings, below its recorded baseline of 5**,
  with none naming a file this task touched — the pre-existing
  `FormalSystem/Theorems/ProofMode/Instances/README.md` finding was cleaned up as the plan
  pre-authorised. Five allowlist entries were added, each verified live first.
- **`typst-sync-check.sh --counts-only`**: `MISMATCH_COUNT=0`. Reconciled in-phase every time a
  `.lean` path was staged (this surface is commit-blocking); Phase 7 needed no `--fix`.
- **`lake exe mk_all --lib FormalSystem`**: C33 PASS, byte-for-byte, 821 import lines. Phase 1's
  diff was exactly the predicted ±2 lines (net zero).
- **Plan compliance**: `lean-plan-compliance-check.sh` reports `COMPLIANCE_CHECK: passed`, all
  five Goals-block names found.
- **Files verified**: Yes.

### Pre-existing failures held at baseline, not repaired

Both are outside this record's scope and neither is caused by its changes.

- **`FAIL C16`** — `env_linter` batch over the other lakefile roots: `NEW 8 BimodalLib
  BimodalLib.Diagnostics.Emit docBlame`, no entry in `scripts/c16-roots-baseline.txt`. The plan's
  Phase 1 criterion records the baseline as "exit 1 with exactly one FAIL (C5)"; there are two.
  `BimodalLib/Diagnostics/Emit.lean` was last changed by commit `ae5f0158a`, which **is** an
  ancestor of the plan's starting commit, and is unmodified in this tree; C16's corpus is
  explicitly outside the `FormalSystem` closure and this task touched zero `BimodalLib` paths.
- **Five agent-system harness suites** fail under `verify-touched.sh`, all traceable to one
  environmental fact: `agent-system/extensions/core/**` does not exist on this filesystem, so
  every suite building a fixture from the source store ERRORs — `test-task-lookup-lib.sh`,
  `test-lint-postflight-boundary.sh` and `test-gate-cache-equivalence.sh`. Two more have
  unrelated repo-state causes: `test-specs-artifact-corpus.sh` (12 of 8537 artifact files
  zero-length — all `.gitkeep` placeholders under `specs/archive/`, none belonging to this task)
  and `test-return-meta-status-vocabulary.sh` (a missing config value). Three of the five cannot
  be repaired from this repository at all.

### Scoped discharge under the batch-gate deferral

This dispatch is one `implement` phase inside a multi-task `/orchestrate` batch, so Phases 1 and
7 (both `Verification Tier: full`) were discharged against the narrowing invocation
`verify-touched.sh --task-dir ... <PATH...>` with each phase's own touched paths as explicit
arguments, never the no-argument form. Phase 7's SELECT set resolved 21 suites: 18 passed, 2
failed (1 expected, 1 NEW — the environmental `test-gate-cache-equivalence.sh`), 1 skipped; every
SELECT suite that examines content this task touched passed. The repository-specific Lean gates
(`lake build`, `check-module-invariants.sh`, `check-metalogic-cycles.sh`,
`typst-sync-check.sh --counts-only`) are an **unmappable criterion** for both narrowing forms and
were therefore run directly, scoped where they support scoping. Touched Lean paths carrying no
map or class row were recorded as **OWED** in
`specs/953_proof_mode_instances_other_languages/records/full-sweep-owed.jsonl` rather than met
with silence. **The complete gate set (`verify-deploy.sh`) was DEFERRED to the orchestration
close and not run independently here** — deferred, never forgiven.

## Impacts

- Three further calculi are now first-class interface citizens at the rule level. Any rule proved
  once over `Boolean`, `BooleanTransform` or `ConjElim` is immediately available at TM⁻, TM⋆ and
  TM▷ with no further proof, and TM⁻ additionally gets every `Modal`, `ModalBoolean`, `Temporal`,
  `TemporalBoolean` and `TemporalDense` rule.
- A fourth calculus with the standard classical Hilbert basis and a deduction theorem now costs
  one `HilbertBase` value plus `languageName`/`liftFrame`/`substContext`, not eleven proofs.
- `FormalSystem/Theorems/` can now reach `minusDeductionTheorem` without `Theorems` importing
  `Metalogic`, which is what § M9a's layer ruling was for.
- `FormalSystem/Metalogic/Conservativity/` lost two files; its canonical-model chain now reaches
  them across directories through `MinusMCS.lean`.

## Follow-ups

Three proposed follow-up records — **proposed, not created**; filing them is `/spawn`'s or the
user's call.

1. **Delete `Judgment.language`** and re-type the `FormalSystem/Tactic/` helpers from `Language`
   to a formula-type `Expr`, unblocking tactic-level support at TM⁻, TM⋆ and TM▷. Re-measured
   in-dispatch: 106 sites across 10 elaborator modules. The replacements already sit beside it
   (`Judgment.booleanInstance`, `Judgment.languageName`), so this is call-site migration, not
   design. `FormalSystem/Automation/ProofMode/Meta.lean`'s own docstring already commits to the
   deletion.
2. **TM⋆'s and TM▷'s `Modal`, `Stability`, `Temporal`, `TemporalBoolean` and frame-class
   instances**, reachable from `starGeneralizedModalK`/`starGeneralizedTemporalK`/
   `starGeneralizedPastK`/`starGeneralizedStabK` and their TM▷ counterparts, with the Open half
   behind the standing L▷ demotion ruling.
3. **`MinusFormula.sometimes` together with `Always`'s eleven proof fields and
   `ModalTemporalBoolean`'s `Crossing.intoAlways`** — one unit, since neither half is useful
   alone.

Two further items, not follow-up records:

- `FAIL C16`'s `BimodalLib.Diagnostics.Emit docBlame` finding needs either a fix or a justified
  `c16_roots_baseline.py --update`, in whichever record owns `BimodalLib/Diagnostics/`.
- `lean-challenge-snapshot.sh --check`'s declaration capture runs past the declaration body and
  does not recognise a pi-telescope binder form as equivalent to the named-binder form. Both are
  false-positive sources in its advisory verdict.

## References

- `specs/953_proof_mode_instances_other_languages/plans/01_proof-mode-language-instances.md`
- `specs/953_proof_mode_instances_other_languages/reports/01_proof-mode-language-instances.md`
- `specs/953_proof_mode_instances_other_languages/handoffs/` — one per-phase handoff, phases 1-7
- `specs/953_proof_mode_instances_other_languages/issues.jsonl`
- `specs/953_proof_mode_instances_other_languages/records/full-sweep-owed.jsonl`
- `records/proof-mode.md` § M9a — the layer ruling Phase 1 executes
- `docs/user-guide/proof-mode/languages.md` — the accounting that is this record's DONE WHEN
