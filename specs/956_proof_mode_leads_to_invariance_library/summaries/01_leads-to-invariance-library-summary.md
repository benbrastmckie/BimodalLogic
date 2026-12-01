# Implementation Summary: Task #956

- **Task**: 956 - Proof mode: leads-to and invariance library
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T22:54:07Z
- **Completed**: 2026-12-01T00:20:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 948, 950, 952, 953 (all completed; none blocked this task)
- **Artifacts**: plans/01_leads-to-invariance-library.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The strict leads-to layer that pull request #8 contributed was extended into the full TLA/UNITY
safety and liveness rule set in its present-inclusive form: reflexivity,
implication-to-leads-to, a stated bridge to the strict layer, transitivity, finite cases,
consequence, present-inclusive invariance at integer time, and finite well-founded progress.
Sixteen pinned declarations were proved generically over the abstract `Tense` interface, a
`liveness` tactic family of eight commands applies them at TM and TM⁺, a 32-cell acceptance
matrix exercises every rule group in both directions at both languages, and a guide page states
the leads-to definition. No strict rule was re-proved.

All six phases landed, one commit each, against the starting commit `e91c8985b`.

## What Changed

- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` (354 → 681 lines) — a new
  `### Present-inclusive leads-to` section holding twenty declarations. The three definitions
  `weakAll t A = A ∧ all A`, `weakEv t A = A ∨ ev A` and
  `leadsTo t φ ψ = weakAll t (φ → weakEv t ψ)`; the base rules `weakAllIntro`, `leadsToRefl`,
  `leadsToOfImp` and the strict bridge `leadsToOfStrict`; the helpers `evEv`, `evDisj`,
  `evWeakEv`, `weakEvBind`, `weakEvBindFormula`, `allWeakAll`; the composing rules
  `leadsToTransW`, `leadsToDisj`, `leadsToConseqW`; and the finite well-founded progress family
  `disj`, `botImp`, `WFPremises`, `wfProgress`.
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` (865 → 889 lines) —
  `Discrete.weakInvariant`, present-inclusive invariance, plus the correction to
  `DiscreteStep.allOfNotEv`'s docstring, whose "this bundle is its only consumer" claim this
  task made false. No import line was added to this file.
- `FormalSystem/Automation/ProofMode/Liveness.lean` — NEW, 357 lines. The `liveness` family:
  `lleadsto refl / of_imp / of_strict using / trans using / cases / consequence using`,
  `linvariant weak future|past`, and `lprogress wf using [...]`.
- `FormalSystem/Automation/ProofMode.lean`, `FormalSystem.lean` — the module's import line and
  the regenerated library root (821 → 822 import lines).
- `scripts/proof-mode-error-coverage-manifest.txt`,
  `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — nine reviewed rows and eight Tier-A
  tagged `#guard_msgs` fixtures (plus two extra untagged examples for the one message three
  failure modes share).
- `Tests/BimodalTest/Automation/ProofMode/LivenessTest.lean` — NEW, 411 lines, the 32-cell
  matrix; `Tests/BimodalTest/Automation/ProofModeTest.lean` — its aggregator import.
- `docs/user-guide/proof-mode/liveness.md` — NEW, 92 lines, stating the definition;
  `docs/user-guide/derivation-proof-mode.md` — its index line.
- `FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Theorems/ProofMode/README.md` —
  hand-written paragraphs for the new module and rule groups; these plus
  `FormalSystem/Automation/README.md`, `FormalSystem/README.md` and `README.md` — regenerated
  inventory blocks.
- `typst/generated/status.typ` — regenerated in each `.lean`-touching phase.

## Decisions

- **Leads-to is defined generically over `Tense`, not per language.** One proof each serves the
  future and past halves at every language, and `weakAll tmFutureTense` IS `Formula.weakFuture`
  by `rfl`, so no per-language operator or view row was added.
- **The duality `¬ ev ¬A → all A` is an explicit rule hypothesis, not an interface member.** The
  rules stay frame-polymorphic; the tactics project `DiscreteStep.allOfNotEv` through
  `judgment.discreteStep?`. A field on `Tense` would contradict that structure's stated design,
  and one on `TemporalBoolean` would force an unmeasured double-negation derivation at TM⁻.
- **Well-founded progress is the head-greatest `List L` recursion.** "Strictly lower than the
  head" is literally the tail, so the rule needs no index arithmetic and no order decidability,
  and `⊥` as the empty disjunction makes the base case closed.
- **`[ConjElim L D]` is an explicit per-declaration instance binder**, carried only by the six
  rules that project a present-inclusive premise, following `ModalBoolean.necConjEquiv`'s idiom
  rather than widening the section variable block (which would have changed pre-existing
  signatures).
- **`mkAppOptM` with the frame supplied for `leadsToRefl` and `wfProgress`.** Telescopes were
  measured by `#check` first. `leadsToRefl` has no premise and `wfProgress`'s premise bundle is
  `PUnit.unit` at the empty family, so in both cases nothing else determines the implicit frame
  class and `mkAppM` returns a term carrying a metavariable.
- **Diagnostic sites were minimised to nine, deliberately.** The three ways a present-inclusive
  universal goal can fail to be one share one `Option`-returning reader; and the `future`/`past`
  direction word is refused at the PARSER, because a reader would have carried the same message
  template as `TemporalZTime.lean#pastDirection#1`, whose untagged Tier-B coverage credit
  requires its template to fullmatch exactly one site corpus-wide — so a second site with that
  wording would have broken a pre-existing green row.

## Plan Deviations

- **Task 1.3 / 2.2 altered**: six pinned declarations (`leadsToOfImp`, `weakEvBind`,
  `leadsToTransW`, `leadsToDisj`, `leadsToConseqW`, `wfProgress`) carry `[ConjElim L D]`, which
  the pinned `TemporalBoolean` Challenge variable block omits. The omission is an artifact of
  pinning signatures with `sorry` bodies, which force no instance at all — the pinned
  `weakAllIntro` likewise carried neither `Boolean` nor `BooleanTransform`. The probe bodies the
  plan directs be promoted use `Boolean.conjElimL`/`conjElimR`, all five probe files carry
  `ConjElim` in their own variable blocks, the plan's sibling `Discrete` Challenge block carries
  it, and instances exist for TM, TM⁺, TM⁻, TM⋆ and TM▷ — so the binder is free in practice and
  the done-state (rules for TM and TM⁺) is unaffected.
- **Task 2.2 altered**: `weakEvBind` was implemented at its PINNED signature — taking
  `hφ : D fc Γ (weakEv t φ)` and concluding `D fc Γ (weakEv t ψ)` — not at the probe's
  implication-returning form. The probe's form is recovered as `weakEvBindFormula`, and
  `leadsToTransW`'s `present` step routes through that instead.
- **Task 2.1 altered**: declaration order within Phase 2 is `evEv`, `evDisj`, `evWeakEv`,
  `weakEvBind`, `weakEvBindFormula`, `allWeakAll`, …, because declaration-before-use forbids
  `weakEvBindFormula` preceding the `weakEvBind` it applies. Same declaration set, same
  decomposition.
- **Task 4.3 altered**: the bundle-absence refusal reuses the existing integer-time wording as
  instructed, but the duality itself is eta-expanded over `{fc'}` and `A` via
  `withLocalDecl`/`mkLambdaFVars`, so the rules receive the unapplied ∀-schema rather than one
  instance of it.
- **Task 4.4 altered**: nine diagnostic sites rather than one per naive check, for the two
  reasons under `## Decisions`.
- **Phase 6 Scope Hypothesis corrected in both directions**: `--emit-inventory` rewrote exactly
  five files. `FormalSystem/README.md` DID drift, which the plan guessed it likely would not;
  `FormalSystem/Theorems/README.md` did NOT, though the plan declared it.
- **One plan premise corrected**: the plan's Phase 6 criterion says `typst-sync-check.sh`'s
  Check 1 "resolves every backticked span this phase added to the guide and READMEs". Check 1's
  corpus is `typst/chapters/**`, not `docs/` or any README, so the guide page and README prose
  are not in its scope. The full-form gate passes regardless (all 4 checks green).

## Verification

- Build: **Success**. Full `lake build`: exit 0, 3041 jobs, 0 errors, 0 warnings.
  `lake build BimodalTest`: exit 0, 3136 jobs, 0 errors, 0 warnings — the separate invocation
  the acceptance tests require, since `lakefile.toml:34` sets
  `defaultTargets = ["FormalSystem"]` and a bare build elaborates no test.
- Sorry count: **0** (`lean-sorry-census.sh` over all resolved source roots).
- Vacuous count: **0 attributable to this task.** The repository-wide grep reports 2, both
  PRE-EXISTING at the starting commit and in files this task never touched
  (`FormalSystem/Semantics/PointTransport.lean:215`,
  `FormalSystem/Examples/TemporalStructures.lean:495`).
- Axiom count: **16, unchanged** — measured at the starting commit `e91c8985b` and at HEAD.
- Statement fidelity: all 16 pinned declarations resolve with their pinned signatures, measured
  by a compiled `#check @<name>` probe over the fully qualified names, `lake env lean` exit 0,
  0 errors. `lean-plan-compliance-check.sh` reports `COMPLIANCE_CHECK: passed` (16/16).
- `lean-challenge-snapshot.sh --check` exits 71 on a FALSE AMBIGUITY, not a drift finding: it
  reports `'leadsTo' resolves to more than one declaration`, matching the new
  `TemporalBoolean.leadsTo` against the pre-existing `private def leadsTo?` in
  `FormalSystem/Automation/ProofMode/TemporalBoolean.lean` — a different identifier. This is the
  known precondition defect that `rules/plan-compliance.md` names as missing evidence for
  promoting that check, its verdict is ADVISORY ONLY by its own file header, and it is reported
  here rather than acted on. The compiled `#check` probe above is the stronger measurement.
- `scripts/check-proof-mode-error-coverage.sh`: exit 0, **210 sites, 0 uncovered** (139 COVERED,
  70 UNREACHABLE, 1 DYNAMIC) — the 201-site starting baseline plus this task's 9.
- `scripts/check-module-invariants.sh` read PER-CHECK (the gate is FAIL at the starting commit):
  **INV PASS**, **C33 PASS** (822 import lines, byte-for-byte generated), **C6, C15, C23, C26,
  C38, C9, C9D PASS**; **C5 baseline-unchanged** at exactly the 4 recorded findings; **C16
  baseline-unchanged** at exactly the one `BimodalLib.Diagnostics.Emit docBlame` entry. Exactly
  the 2 failing groups the plan recorded, no third.
- `scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib`: **10 new stale dates, 0 new
  missing** — exactly the recorded baseline, no increase — and **no finding names either
  ProofMode README**. Both stamps read `2026-11-30`, the date the commits land, so no bump was
  needed (verified, not assumed).
- `scripts/typst-sync-check.sh` (full form): exit 0, all 4 checks green.
  `--counts-only`: `MISMATCH_COUNT=0`.
- `scripts/check-copyright-headers.sh --strict`: exit 0, 1039 headers, 0 missing, 0 duplicate.
  `scripts/check-header-attribution.sh --strict`: exit 0, 0 unreviewed candidate pairs.
- `scripts/check-metalogic-cycles.sh`: exit 0 — no import edge was added to `TemporalZTime.lean`
  (`git diff -U0 | grep -E "^[+-]import "` returns nothing), so Assertion B's frozen allowlist
  is undisturbed.
- Pre-existing acceptance tests unchanged: `git diff --stat` across the implementation touches
  exactly two pre-existing test files, `ErrorTest.lean` (new fixtures) and `ProofModeTest.lean`
  (one import line), as the plan requires.
- Scoped touched-path check: `verify-touched.sh` in its narrowing form, per phase. Final run
  (Phase 6's seven paths): 85 passed, 4 failed, 10 skipped of 99. All four failures are
  pre-existing and unreachable from any path this task touched — two are missing
  `agent-system/extensions/core/**` source-store files this repository resolves externally, one
  is a stale-core-deploy enum divergence, and one is 12 zero-length artifacts among 8548
  pre-existing `specs/` files, none in this task's directory. **The complete gate set is
  DEFERRED to the orchestration close's once-per-invocation batch gate stage**, per the
  dispatch's batch-gate-deferral directive, and is never forgiven.
- Tests: **Passed** (the 32-cell acceptance matrix and all pre-existing acceptance tests
  elaborate under `lake build BimodalTest`).
- Files verified: Yes.

## Impacts

- The eight `liveness` commands are available at TM and TM⁺ wherever
  `FormalSystem.Automation.ProofMode` is imported, giving specification-level safety and
  liveness reasoning in the proof mode for the first time.
- The sixteen rules are reachable directly, at every frame class, by any calculus instantiating
  the interface — including TM⁻, TM⋆ and TM▷, which the tactics do not yet serve.
- `DiscreteStep.allOfNotEv` now has a second consumer, which its docstring records.
- `records/proof-mode-architecture.md`'s filing of well-founded progress at `TemporalZTime` was
  not followed: the rule is built from reflexivity, disjunction and inclusive transitivity alone
  and holds at every frame class, so it sits in `TemporalBoolean.lean`. Only `weakInvariant`,
  which consumes the ZTime-gated `Discrete.invariantRule`, went to `TemporalZTime.lean`.

## Follow-ups

- The `liveness` tactics are gated on a calculus having a `TemporalDiscrete` instance, although
  every rule they apply is frame-polymorphic. A dedicated duality bundle would remove that
  residual by re-pointing this module alone, touching no rule. Recorded in the guide page, the
  `Liveness.lean` module docstring and the Automation README.
- `lean-challenge-snapshot.sh --check`'s false-ambiguity precondition defect is live and was hit
  here; a fix would compare fully qualified names rather than bare suffixes.
- The two pre-existing `check-module-invariants.sh` failures (C5's 4 unresolved module paths,
  C16's one `docBlame` entry) and the 10 pre-existing stale README dates are untouched and
  remain out of this task's scope.

## References

- `specs/956_proof_mode_leads_to_invariance_library/plans/01_leads-to-invariance-library.md`
- `specs/956_proof_mode_leads_to_invariance_library/reports/01_leads-to-invariance-library.md`
- `specs/956_proof_mode_leads_to_invariance_library/handoffs/phase-{1..5}-handoff-*.md`
- `docs/user-guide/proof-mode/liveness.md`
- Commits `9f0c94510`, `f25ee30e4`, `30762ea89`, `6769dd039`, `6b02ab3d7`, `cb9f2dc18`
