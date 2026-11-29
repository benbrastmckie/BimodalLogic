# Implementation Plan: Task #949

- **Task**: 949 - Proof mode: linearity case tactic
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: 947 `proof_mode_reprove_perpetuity` (completed; its verdict is RE-PLAN, and the
  recorded cycle-1 user decision accepts this round's research report as the revision that gate
  asked for — see `## Decisions`)
- **Research Inputs**: specs/949_proof_mode_linearity_case_tactic/reports/01_linearity-case-tactic-research.md
- **Artifacts**: plans/01_linearity-case-tactic-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true

## Overview

A new derivation-tier tactic `llinearity cases d₁ d₂ as h₁ h₂ h₃` opens the three ordered cases
that linearity licenses, from a pair of same-direction eventualities (`Fφ`/`Fψ` or `Pφ`/`Pψ`) or a
pair of same-operator Until/Since facts, in both time directions and in both TM and TM⁺. Eight
pure derivation-producing rules sit behind it, four per system, in two new modules
(`TemporalLinearity.lean`, `PlusTemporalLinearity.lean`) filed in the Temporal family under
`FormalSystem/Theorems/ProofMode/`. The three cases are presented in CN's disjunct order
(together, first earlier, second earlier) in every shape and direction; TL's own order never
reaches the user. Phases 1 and 2 land the rules, phase 3 the elaborator, phases 4 and 5 the
positive and negative acceptance tests, and phase 6 the guide, both READMEs and the final
reconciliation.

### Research Integration

Six findings from the research report drive this plan's shape, each re-derived at plan time where
it is load-bearing (see `## Recorded Baselines` and `## Premise Re-Validation`):

- **No permutation lemma is written.** `LinearityDerived.tempLinearityLegacy` already carries CN's
  order (`F(φ∧ψ)`, `F(φ ∧ Fψ)`, `F(Fφ ∧ ψ)`), and `tempLinearityPast` is its past mirror in the
  same order — confirmed by reading `FormalSystem/Theorems/LinearityDerived.lean:168` and `:178`
  at plan time. TM's two eventuality rules therefore align disjunct-for-premise with no rotation.
- **TM⁺'s future rule is the one place TL's order is consumed**, and it needs no rotation either:
  an elimination rule's premise list order is free, so the signature names premises in CN order
  while the body consumes `PlusAxiom.temp_linearity`'s TL-ordered disjuncts. `temp_linearity_past`
  is already CN-ordered (`FormalSystem/PlusLanguage/Axioms.lean:204`, `:210`).
- **The two Since forms are left-associated** (`DerivedAxioms.linearSince`,
  `PlusAxiom.linear_since`), so their `orElim` nesting is the mirror image of the Until forms'.
  One uniform body shape across all four shapes is not available.
- **`Axiom.linear_since` does not exist in TM.** The TM Since rule goes through the derived
  `FormalSystem.ProofSystem.DerivedAxioms.linearSince`. The task description's naming of
  `Axiom.linear_since` as a primitive is correct only for TM⁺ (`PlusAxiom.linear_since`).
- **`sometimesCases` is the structural template on both sides** — `Temporal.lean:206`,
  `PlusTemporal.lean:222` for the rules; `sometimesEliminate` /
  `syntax (name := lsometimesCases)` / the `elab_rules` arm in
  `FormalSystem/Automation/ProofMode/Temporal.lean` for the elaborator.
- **The two missing gate obligations**: `scripts/proof-mode-error-coverage-manifest.txt` is now in
  `file_scope` (added by the cycle-1 decision), and the coupled count surfaces this plan adds are
  declared per phase below.

### Prior Plan Reference

No prior plan. This is the first plan round for this record.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no `roadmap_flag` is set, so no roadmap
consultation was performed and no roadmap phases are added. The task description records the
record's own filing as MILESTONE M4 (part 1 of 2), STREAM "linear time (rule theory, then
elaborators)"; this plan keeps that order — rules in phases 1-2, elaborator in phase 3.

## Premise Re-Validation

The dispatch's Premise Re-Validation section extracted the whole ARCHITECTURE/DESCRIPTION
paragraph as one trigger-class line. Each checkable claim inside it, checked at plan time against
live state:

| Claim in the description | Result at plan time |
|---|---|
| Modules are `Linearity.lean` / `PlusLinearity.lean` under `FormalSystem/Theorems/ProofMode/` | **Superseded.** `state.json`'s `file_scope` and the ARCHITECTURE block name `TemporalLinearity.lean` / `PlusTemporalLinearity.lean`; the `Temporal`-prefixed forms are used here |
| `LinearityDerived.tempLinearity` and its past mirror exist | **Confirmed** (`LinearityDerived.lean:90`, `:178`) |
| `temp_linearity` / `temp_linearity_past` are primitive in TM⁺ | **Confirmed** (`PlusLanguage/Axioms.lean:204`, `:210`) |
| `Axiom.linear_until` exists | **Confirmed** (`ProofSystem/Axioms.lean:262`) |
| `Axiom.linear_since` exists | **False.** No such TM constructor; `DerivedAxioms.linearSince` (`Theorems/Combinators.lean:828`) is the TM carrier. `PlusAxiom.linear_since` does exist |
| `tempLinearity`'s disjuncts are in a different (TL) order from CN's | **Confirmed** verbatim: `F(Fφ ∧ ψ) ∨ (F(φ ∧ ψ) ∨ F(φ ∧ Fψ))` |
| The pure rule behind the eventuality form must permute them | **Not needed as stated.** `tempLinearityLegacy` already carries CN's order; the user-visible requirement (TL's order never exposed) is met without a permutation lemma. See `## Decisions` |
| Acceptance tests live in `Tests/BimodalTest/Automation/ProofModeTest.lean`; guide at `docs/user-guide/derivation-proof-mode.md` | **Superseded by the FILE LAYOUT block**: the family files are `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` and `docs/user-guide/proof-mode/temporal.md`, both of which exist |
| `FIRST read docs/development/proof-mode-adequacy-perpetuity.md`; stop if RE-PLAN | **Verdict is RE-PLAN**, and the cycle-1 user decision resolves it: proceed with the benefit restated as coverage, not brevity. See `## Decisions` |
| Not covered by pull request #8 | **Carried unverified** from the description (source: `records/proof-mode-architecture.md`). No phase of this plan acts on it |
| Research's claim that a tagged fixture may live in `TemporalTest.lean` rather than the shared `ErrorTest.lean` | **Confirmed mechanically.** The manifest's prose says Tier A requires a fixture in `ErrorTest.lean`, but `scripts/check-proof-mode-error-coverage.sh`'s tag reader walks `EXPECTATION_ROOTS` (`Tests/BimodalTest/Automation`, `Tests/BimodalTest/Syntax`) and uses `FIXTURE_FILE` only inside an error string; `ViewsErrorTest.lean` is live precedent for a tagged fixture outside `ErrorTest.lean` |

## Recorded Baselines

Measured at plan time against the task's starting commit **f144d174bcb22c71d06985518372bee018ea63b3**
(`2026-11-29 08:04:59 -0800`), with the working tree as it stood at that measurement. Phases
below cite these by name; an implementer compares against these numbers rather than discovering
one mid-phase.

| Gate | Command | Baseline at f144d174 | Criterion shape this forces |
|---|---|---|---|
| Scoped Lean build | `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` | **exit 0**, "Build completed successfully (727 jobs)" | absolute ("exits 0") |
| Count freshness (pre-commit BLOCKING) | `bash scripts/typst-sync-check.sh --counts-only` | **exit 0**, `MISMATCH_COUNT=0` | absolute ("exits 0") |
| Proof-mode diagnostic coverage | `bash scripts/check-proof-mode-error-coverage.sh` | **exit 0**, 170 sites: 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC, **uncovered 0** | absolute ("exits 0, uncovered 0") |
| Module invariants (multi-check aggregator) | `bash scripts/check-module-invariants.sh` | **exit 1 — 3 CHECK GROUPS FAILED**: `C5` (4 unresolved module paths in non-specs markdown), `INV` (2 stale generated inventory blocks: `BimodalTools/README.md`, `Tests/BimodalToolsTest/README.md`), `C16` (env_linter batch above the `scripts/c16-roots-baseline.txt` ceiling) | **per-check**, never by exit code (see phase 6) |
| Task-reference lint (agent-system gate 4) | `bash .claude/scripts/check-task-references.sh --quiet` | **exit 1 — 1 unexempted occurrence**: `BimodalLib/ProofMode/ModalBoolean/Base.lean:82` | **baseline-relative** ("unchanged at 1") |

Two further plan-time measurements that shape the criteria rather than supplying a baseline
number:

- **No shell suite covers any path in this plan.** `suite_selection_select` run once over the
  whole touched set (`FormalSystem/Theorems/ProofMode/TemporalLinearity.lean`,
  `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean`,
  `docs/user-guide/proof-mode/temporal.md`) returns the no-suite sentinel as its entire output.
  The agent-system narrowing for such consumer-tree, non-`specs/**` paths is therefore
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
  (gate 3 SKIPs: this repository holds no `agent-system/extensions` source store). Every
  substantive check in this plan is a repository-specific one that neither narrowing invocation
  can express, so each phase's criteria name it directly — the unmappable-criterion route in
  plan-format.md's `## Verification Tiers`, not a waiver.
- **The pre-commit hook is live.** `core.hooksPath` resolves to `.githooks`, and
  `.githooks/pre-commit` refuses any commit whose staged set touches a `.lean` path while
  `typst/generated/status.typ` has drifted. Its own remedy is
  `lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`.
  Every `.lean`-touching phase below therefore carries that regeneration as in-phase work.

## Goals & Non-Goals

**Goals**:

- `futureLinearityCases` -- three-way ordered case analysis from two future eventualities, in TM
  and TM⁺.
- `pastLinearityCases` -- the past mirror, in TM and TM⁺.
- `untilLinearityCases` -- three-way ordered case analysis from two Until facts, in TM and TM⁺.
- `sinceLinearityCases` -- three-way ordered case analysis from two Since facts, in TM and TM⁺.

**Non-Goals**:

- A permutation or rotation lemma for TL's disjunct order. Not needed; see `## Decisions`.
- Extending `scripts/check-module-invariants.sh`'s C38 `CANONICAL` file list to cover the two new
  modules. That script is not in `file_scope`, and C38's enforced scope is a separate record's
  decision. The research measured, via the `C38_FILES` override, that both modules pass if it is
  ever extended.
- A `Carrying.lean` row. This tactic opens no scope, so no carrying rule is implicated.
- Renaming `tempLinearityLegacy`. Its name misleads (it is the CN-ordered declaration, not a
  superseded one), but it is cited from `FormalSystem/Metalogic/BXCanonical/Chronicle/` and
  elsewhere; a rename is a separate record's business. Each new rule's docstring instead states
  plainly which disjunct order each cited declaration carries.
- A new family test file or a new guide page, and therefore no edit to
  `Tests/BimodalTest/Automation/ProofMode/ProofModeTest.lean`'s aggregator or to
  `docs/user-guide/derivation-proof-mode.md`'s index. The Temporal family's test file and guide
  page both already exist; the FILE LAYOUT block's "touch a shared file only for the one import
  or inventory line the change needs" therefore reduces to touching neither.
- Clearing any of the three pre-existing `check-module-invariants.sh` failures or the one
  pre-existing task-reference occurrence recorded above. All four are outside this task's file
  scope.

## Lean Challenge Statements

The identifier set below is exactly the four names under `- **Goals**:`. Each name is declared
twice — once per system namespace — which is the repository's established convention for a
TM/TM⁺ rule pair (`sometimesCases` is declared the same way in
`FormalSystem.Theorems.ProofMode` and `FormalSystem.PlusLanguage.ProofMode`), and the
identifier-set cross-validation is set-valued, so the duplication is not a mismatch. Premises are
named and ordered in CN's order — `hTogether`, `hFirst`, `hSecond` — in every shape and both
systems; the TM⁺ signatures mirror the TM ones position for position, which is what
`judgment.language.ruleName` requires of a dispatched pair.

A single fenced block carries both namespaces: the R1 extraction route concatenates fenced blocks
verbatim, with no import hoisting, so a second block's `import` lines would land mid-module and the
assembled Challenge module would not type-check standalone. Every import the block needs is at its
top. The block below was run verbatim through `lean_run_code` against the built library at plan
time: all eight declarations elaborate, with no errors and only the eight expected
`declaration uses sorry` warnings — so the pinned signatures are known-good, not merely plausible.

```lean
import FormalSystem.Theorems.LinearityDerived
import FormalSystem.Theorems.ProofMode.Temporal
import FormalSystem.Theorems.ProofMode.PlusRules

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : Context}

def futureLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.someFuture)
    (h₂ : Γ ⊢[fc] ψ.someFuture)
    (hTogether : Γ ⊢[fc] (Formula.someFuture (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.someFuture (φ.and ψ.someFuture)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.someFuture (φ.someFuture.and ψ)).imp χ) : Γ ⊢[fc] χ := sorry

def pastLinearityCases {φ ψ χ : Formula} (h₁ : Γ ⊢[fc] φ.somePast)
    (h₂ : Γ ⊢[fc] ψ.somePast)
    (hTogether : Γ ⊢[fc] (Formula.somePast (φ.and ψ)).imp χ)
    (hFirst : Γ ⊢[fc] (Formula.somePast (φ.and ψ.somePast)).imp χ)
    (hSecond : Γ ⊢[fc] (Formula.somePast (φ.somePast.and ψ)).imp χ) : Γ ⊢[fc] χ := sorry

def untilLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.untl φ ψ)
    (h₂ : Γ ⊢[fc] Formula.untl χ θ)
    (hTogether : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.untl (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.untl (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ := sorry

def sinceLinearityCases {φ ψ χ θ ρ : Formula} (h₁ : Γ ⊢[fc] Formula.snce φ ψ)
    (h₂ : Γ ⊢[fc] Formula.snce χ θ)
    (hTogether : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and θ)).imp ρ)
    (hFirst : Γ ⊢[fc] (Formula.snce (φ.and χ) (ψ.and χ)).imp ρ)
    (hSecond : Γ ⊢[fc] (Formula.snce (φ.and χ) (φ.and θ)).imp ρ) : Γ ⊢[fc] ρ := sorry

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)

variable {fc : FrameClass} {Γ : PlusContext}

def futureLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.someFuture)
    (h₂ : PlusDerivationTree fc Γ B.someFuture)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B.someFuture)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.someFuture.and B)).imp C)) :
    PlusDerivationTree fc Γ C := sorry

def pastLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.somePast)
    (h₂ : PlusDerivationTree fc Γ B.somePast)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B.somePast)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.somePast.and B)).imp C)) :
    PlusDerivationTree fc Γ C := sorry

def untilLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.untl A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.untl C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E := sorry

def sinceLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.snce A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.snce C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E := sorry

end FormalSystem.PlusLanguage.ProofMode
```

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Twelve user-visible case orders (4 shapes × 2 directions × 2 systems) to get right, over four underlying sources that disagree on order and association | H | M | The disjunct-order/association inventory goes into `TemporalLinearity.lean`'s own module docstring (phase 1) and is cited from `FormalSystem/Theorems/ProofMode/README.md`; every acceptance test asserts the ORDER of the three opened goals, never merely that three open (phase 4) |
| `PlusAxiom.temp_linearity`'s TL order is load-bearing in the TM⁺ future rule's body — a future restatement in CN order would silently mis-associate premises to disjuncts | H | L | The rule's docstring names the order it reads the constructor in; the TM⁺ future acceptance test asserts goal order, so a silent re-association fails the test rather than passing |
| `judgment.language.ruleName` silently requires pairwise-identical TM/TM⁺ signatures; a premise-order drift surfaces as an obscure elaboration failure | M | M | The `## Lean Challenge Statements` block pins both signature sets position for position; `PlusTemporalLinearity.lean`'s docstring states that it mirrors the TM module's premise order exactly (phase 2) |
| The pre-commit count gate blocks a phase's commit because a CONCURRENT sibling record's uncommitted `.lean` edits moved the live counts | M | M | Three sibling records (`proof_mode_dense_and_real_time_rules`, `proof_mode_nested_intro_patterns`, `proof_mode_adoption_after_perpetuity_verdict`) edit other family files on this shared tree. Run `--fix` and stage `typst/generated/status.typ` as in-phase work; if the regenerated diff moves fields this phase's own edits cannot explain, record that attribution in the phase notes rather than fighting it. `--no-verify` is the hook's own documented route for exactly that case and is the last resort, not the first |
| Running `check-module-invariants.sh --emit-inventory` (phase 6) also rewrites the two pre-existing stale inventory blocks in `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md`, which are out of scope | M | H | Phase 6 stages ONLY `README.md` from that run and leaves the other two files' regenerated state unstaged; the INV criterion is per-check and baseline-relative (no NEW stale file beyond the recorded two) |
| New `throwError` sites inserted into an EXISTING declaration would shift every later manifest ordinal for that declaration, breaking rows this task did not author | M | L | Phase 3 confines every new `throwError` to NEW declarations, so existing `(file, declaration, ordinal)` keys are untouched. Phase 5 verifies by diffing the pre-existing rows |
| `lean-challenge-snapshot.sh --check` reports ambiguous resolution for the four duplicated names | L | H | Expected and declared: four names, two namespaces each, is the repository's own TM/TM⁺ convention. The check is ADVISORY ONLY per `rules/plan-compliance.md`; an ambiguity finding on these four names is not drift and is not grounds to fail a phase |
| `FormalSystem.lean` (the `mk_all` root) goes stale on adding two files, and C33 compares byte-for-byte | L | H | Phases 1 and 2 each re-run `lake exe mk_all --lib FormalSystem` and stage the root |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. This plan is fully sequential: phase 2's
signatures must mirror phase 1's, phase 3 dispatches to both rule sets, and phases 4 and 5 edit
the same test file.

### Phase 1: TM Pure Rules -- `TemporalLinearity.lean` [COMPLETED]

**Goal**: Four TM derivation-producing rules, premises in CN order, in a new Temporal-family
module wired into the aggregator and the `mk_all` root.

**Tasks**:
- [ ] Create `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` with the copyright-header
  shape of `FormalSystem/Theorems/LinearityDerived.lean`, its `Authors:` line naming the acting
  contributor per `rules/authorship-attribution.md`.
- [ ] `import FormalSystem.Theorems.LinearityDerived` (which already brings
  `Theorems.Propositional.Core` and `Theorems.DeductionTheorem` into closure). Do NOT add these
  rules to `Temporal.lean`: that module imports only `TemporalDerived`, and adding them there
  would widen its import closure — which is why the architecture files them separately.
- [ ] Write the module docstring, carrying (a) the disjunct-order and association inventory of the
  four linearity sources, naming for each cited declaration which order it carries, and (b) the
  conclusion-keyed purity statement that files these rules in the Temporal family, in the shape
  `Temporal.lean:134-143` already uses for `sometimesCases`.
- [ ] `def futureLinearityCases` — signature exactly as pinned in `## Lean Challenge Statements`;
  body: `ctxMp (thmIn (LinearityDerived.tempLinearityLegacy φ ψ)) (andIntro h₁ h₂)` to reach the
  three-way disjunction, then two nested `FormalSystem.Theorems.Propositional.orElim` steps with
  `deductionTheorem` between them (resolved under `FormalSystem.Metalogic.Core`), right-associated
  to match `tempLinearityLegacy`.
- [ ] `def pastLinearityCases` — same shape over `LinearityDerived.tempLinearityPast`.
- [ ] `def untilLinearityCases` — the disjunction from
  `DerivationTree.axiom [] _ (Axiom.linear_until φ ψ χ θ) (FrameClass.base_le fc)`, right-associated
  `orElim` nesting.
- [ ] `def sinceLinearityCases` — the disjunction from
  `FormalSystem.ProofSystem.DerivedAxioms.linearSince`, with the `orElim` nesting **mirrored**: this
  declaration is LEFT-associated, so the outer disjunct is the left pair, not the first disjunct.
- [ ] Add `import FormalSystem.Theorems.ProofMode.TemporalLinearity` to
  `FormalSystem/Theorems/ProofMode.lean` in the file's existing grouping order.
- [ ] Re-run `lake exe mk_all --lib FormalSystem` and stage the regenerated `FormalSystem.lean`
  (C33 compares byte-for-byte).
- [ ] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` before
  committing — the pre-commit hook blocks a `.lean`-staging commit otherwise.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: four `def`s in one new file, ~140-180 lines including the docstring, plus one
import line in `ProofMode.lean` and two generated-file regenerations. Confirm at implementation
time by `wc -l` on the finished file and `git diff --stat` on the two generated files; nothing in
this phase depends on the estimate being right, and a larger docstring is not a deviation.

**Tier Justification**: the edit is a new module plus one additive import with no change to any
existing signature, and `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates both the new module and the aggregator that imports it, which is the whole blast radius.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` - new: four TM rules plus the
  order/association inventory docstring
- `FormalSystem/Theorems/ProofMode.lean` - one new import line
- `FormalSystem.lean` - `mk_all` root regenerated for the new module
- `typst/generated/status.typ` - `formalsystem-line-count` and sibling count fields move;
  regenerated IN THIS PHASE because `.githooks/pre-commit` refuses the commit otherwise
- `README.md` - the generated `inventory dir=FormalSystem` totals block (live file count, lines of
  code, comment lines) goes stale here; its check is not commit-blocking, so regeneration is
  scheduled in phase 6 while the declaration is owed here

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
  exits 0 (baseline: exit 0 at f144d174, so an absolute criterion is correct here).
- `lean_verify` on each of the four fully qualified names reports no `sorryAx`; axiom profile is a
  subset of `[propext, Classical.choice, Quot.sound]`.
- `grep -n 'sorry' FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` finds nothing.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0` (baseline:
  exit 0).
- `lake exe mk_all --lib FormalSystem --check` exits 0.

---

### Phase 2: TM⁺ Pure Rules -- `PlusTemporalLinearity.lean` [COMPLETED]

**Goal**: The four TM⁺ mirrors, signatures aligned position-for-position with phase 1's, with
TL's order consumed in the body of the future rule and never exposed.

**Tasks**:
- [ ] Create `FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean`, following
  `PlusTemporal.lean`'s header, namespace (`FormalSystem.PlusLanguage.ProofMode`) and `open`/
  `variable` preamble.
- [ ] `import FormalSystem.Theorems.ProofMode.PlusRules` and
  `import FormalSystem.Theorems.ProofMode.TemporalLinearity`, mirroring `PlusTemporal.lean`'s own
  import of `Temporal.lean`.
- [ ] Module docstring stating (a) that every signature mirrors the TM module's premise order
  exactly, because `judgment.language.ruleName` dispatches the pair by position, and (b) which
  disjunct order each cited `PlusAxiom` constructor carries.
- [ ] `def futureLinearityCases` — premises named in CN order while the body consumes
  `PlusAxiom.temp_linearity`'s TL-ordered disjuncts (first disjunct is "second earlier"). No
  rotation lemma. The docstring states this explicitly.
- [ ] `def pastLinearityCases` — over `PlusAxiom.temp_linearity_past`, which is already CN-ordered,
  so premise order and disjunct order coincide.
- [ ] `def untilLinearityCases` — over `PlusAxiom.linear_until` (right-associated nesting).
- [ ] `def sinceLinearityCases` — over `PlusAxiom.linear_since`, **left**-associated: outer disjunct
  is the left pair.
- [ ] Add `import FormalSystem.Theorems.ProofMode.PlusTemporalLinearity` to
  `FormalSystem/Theorems/ProofMode.lean`.
- [ ] Re-run `lake exe mk_all --lib FormalSystem`; stage `FormalSystem.lean`.
- [ ] Run `bash scripts/typst-sync-check.sh --fix`; stage `typst/generated/status.typ`.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: four `def`s in one new file, ~140-180 lines; one import line; two generated
files. Confirm the same way as phase 1.

**Tier Justification**: same additive shape as phase 1 — a new module plus one import, no existing
signature changed — and the same guarded scoped build of `FormalSystem.Theorems.ProofMode`
elaborates the new module together with the aggregator, the whole blast radius.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean` - new: four TM⁺ rules
- `FormalSystem/Theorems/ProofMode.lean` - one new import line
- `FormalSystem.lean` - `mk_all` root regenerated
- `typst/generated/status.typ` - count fields move; regenerated in this phase (commit-blocking)
- `README.md` - inventory totals block goes stale; regeneration deferred to phase 6 (not
  commit-blocking), declaration owed here

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
  exits 0.
- `lean_verify` on each of the four TM⁺ names reports no `sorryAx`; axiom profile is a subset of
  `[propext, Quot.sound]`.
- Each TM⁺ signature is confirmed position-for-position identical in arity and premise order to its
  TM counterpart (read side by side; this is the precondition `ruleName` dispatch depends on).
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- `lake exe mk_all --lib FormalSystem --check` exits 0.

---

### Phase 3: The `llinearity cases` Elaborator [COMPLETED]

**Goal**: One tactic that dispatches the four shapes off the two facts' head operators and TM vs
TM⁺ off the judgment's language, presenting the three goals in CN's order in every case.

**Tasks**:
- [x] Add `syntax (name := llinearityCases) "llinearity" ppSpace &"cases" ppSpace colGt term
  ppSpace colGt term ppSpace "as" (ppSpace colGt ident)+ : tactic` to
  `FormalSystem/Automation/ProofMode/Temporal.lean`, with a docstring in the shape of
  `lsometimesCases`'s. *(deviation: altered — both term positions are `term:max`, not default-precedence
  `term`. Measured: with two adjacent term positions at default precedence the parser reads `d₁ d₂` as
  the single application `d₁ d₂` and then reports "unexpected token 'as'; expected term", so the
  plan's own declared surface syntax `llinearity cases d₁ d₂ as h h h` is unparseable as written.
  `term:max` delivers exactly that surface syntax, and a compound fact is still accepted
  parenthesised — both probed. Precedence annotation only; no change to the declared syntax,
  the elaborator, or any rule signature.)*
- [ ] Add `private def linearityEliminate` modelled on `sometimesEliminate`: `requireJudgment`,
  `adaptProof`/`elaborateProof` both facts, then `operatorArgs?` on each fact's formula to
  identify the shape — `someFuture`/`someFuture`, `somePast`/`somePast`, `untl`/`untl`,
  `snce`/`snce` — rejecting a mixed or unsupported pair.
- [ ] Build the three case formulas per shape with `formulaApp`, in CN's order (together, first
  earlier, second earlier), open one body goal per case in a context extended by that case's own
  formula, close each with the language's `deductionTheorem`, and assemble via
  `judgment.language.ruleName` naming the phase-1/phase-2 pair for the identified shape.
- [ ] Name the three body assumptions from the `as` idents via `nameProof`/`assumptionProof`, as
  `sometimesEliminate` does; require exactly three names.
- [ ] Add the `elab_rules : tactic` arm. Place the `llinearity cases` arm so it cannot be shadowed
  by an `ident`-headed sibling arm.
- [ ] Confine EVERY new `throwError` to the new declarations added by this phase — never inserted
  into an existing declaration — so no existing `(file, declaration, ordinal)` key in
  `scripts/proof-mode-error-coverage-manifest.txt` shifts.
- [ ] Add a `| `llinearity cases d₁ d₂ as h h h` | ... |` row to the module docstring's
  `## Commands` table.
- [ ] Run `bash scripts/typst-sync-check.sh --fix`; stage `typst/generated/status.typ`.

**Timing**: 2 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: one `syntax` declaration, one `private def`, one `elab_rules` arm, and an
estimated 3-5 new `throwError` sites (shape mismatch on the first fact, shape mismatch on the
second / mixed pair, wrong name count, and possibly an unsupported-operator arm) — roughly 90-130
new lines in one existing file. The site count is the figure phase 5 depends on: confirm it by
`bash scripts/check-proof-mode-error-coverage.sh --list-sites` at the end of this phase and carry
the measured list, not this estimate, into phase 5.

**Tier Justification**: the edit adds declarations to one existing module and changes no existing
signature, and `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
elaborates that module together with the two rule modules it now cites, which is the blast radius;
the test corpus that consumes the new syntax is phase 4's own declared scope.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Temporal.lean` - new syntax, elaborator, dispatch arm and
  command-table row
- `typst/generated/status.typ` - count fields move; regenerated in this phase (commit-blocking)
- `README.md` - inventory totals block goes stale; regeneration deferred to phase 6

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
  exits 0.
- One smoke `example` per shape (future, past, until, since) and per system elaborates in a
  scratch file, confirming all eight dispatch paths resolve; the durable tests land in phase 4.
- `bash scripts/check-proof-mode-error-coverage.sh --list-sites` enumerates the new sites, and
  every pre-existing row's `(file, declaration, ordinal)` key is unchanged (diff the enumeration
  against the manifest's existing rows for `Temporal.lean`).
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.

---

### Phase 4: Positive Acceptance Tests [NOT STARTED]

**Goal**: Eight acceptance examples — four shapes in each system — each asserting the ORDER of the
three opened goals, not merely that three open.

**Tasks**:
- [ ] Add eight `example`s to `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean`: future,
  past, until and since, each in TM and in TM⁺, following the file's existing `lstart`/`lexact`
  idiom.
- [ ] Make each example ORDER-SENSITIVE: in each of the three branches, close the goal using only
  what that branch's own case formula supplies (or pin the branch's assumption with
  `guard_target =ₛ`), so a permuted presentation order fails to elaborate rather than passing.
- [ ] Add a short comment above each example naming the shape and the system it covers, in the
  file's existing commenting style.
- [ ] Confirm the pre-existing examples in the file still elaborate unchanged — none is edited,
  reordered or weakened.
- [ ] Run `bash scripts/typst-sync-check.sh --fix`; stage `typst/generated/status.typ`.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: eight new examples, ~90-140 new lines, all in one existing test file.
Confirm by `git diff --stat` on that file at phase end.

**Tier Justification**: the edit is confined to one test module with no externally visible
signature, and `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.TemporalTest`
elaborates every example in it, new and pre-existing, which is the entire blast radius of a test-only
edit.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` - eight order-asserting acceptance
  examples
- `typst/generated/status.typ` - count fields move; regenerated in this phase (commit-blocking)
- `README.md` - inventory totals block goes stale; regeneration deferred to phase 6

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.TemporalTest`
  exits 0, with the pre-existing examples still elaborating (the task's DONE WHEN clause: "the
  existing acceptance tests must keep passing unchanged").
- All eight shape × system paths are covered: one example each, verified by reading the eight
  comments against the shape list rather than by counting lines.
- At least one example per shape demonstrates order-sensitivity: deliberately permuting its three
  branch bodies makes it fail to elaborate (confirmed once, then reverted).
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.

---

### Phase 5: Negative Tests and Manifest Rows [NOT STARTED]

**Goal**: Every new `throwError` site pinned by an `@site`-tagged `#guard_msgs` fixture and
recorded by a reviewed manifest row, with the diagnostic-coverage gate green.

**Tasks**:
- [ ] Take the measured site list phase 3 produced (`--list-sites`), not phase 3's estimate, as the
  authoritative enumeration.
- [ ] For each new site, add to `TemporalTest.lean` a fixture preceded by
  `-- @site: Temporal.lean#<declaration>#<ordinal>` and a `/-- error: <message> -/` docstring
  before `#guard_msgs in`, whose `example` body triggers exactly that site. Tier A credit is
  tag-keyed, not file-keyed: the checker's tag reader walks `Tests/BimodalTest/Automation` and
  `Tests/BimodalTest/Syntax`, with `ViewsErrorTest.lean` as live precedent, so the shared
  `ErrorTest.lean` need not be touched.
- [ ] For each new site, add one row to `scripts/proof-mode-error-coverage-manifest.txt` in the
  file's existing six-field format
  (`FILE | DECLARATION | ORDINAL | DISPOSITION | ANCHOR | MESSAGE TEMPLATE`), with disposition
  `COVERED` and anchor `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean`. Place the rows
  adjacent to the file's existing `Temporal.lean` rows.
- [ ] Where a new site is genuinely unreachable from user syntax, record it `UNREACHABLE` with its
  reason and an in-source anchor instead of inventing a fixture — the manifest's own convention,
  and never an exemption.
- [ ] Run `bash scripts/typst-sync-check.sh --fix`; stage `typst/generated/status.typ`.

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: one fixture and one manifest row per new `throwError` site, the count taken
from phase 3's measured enumeration rather than from phase 3's 3-5 estimate. Confirm by the gate's
own reported site total rising from the recorded baseline of 170 by exactly the number of new
sites, with `uncovered` still 0.

**Tier Justification**: `bash scripts/check-proof-mode-error-coverage.sh` is the exact check that
covers this edit — it resolves every tag against the live source, asserts every row's template
still matches, and fails on any unrowed site — and it is a repository-specific gate neither
agent-system narrowing invocation can express, so it is named and run directly.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` - one `@site`-tagged `#guard_msgs`
  fixture per new diagnostic site
- `scripts/proof-mode-error-coverage-manifest.txt` - one reviewed row per new site
- `typst/generated/status.typ` - count fields move; regenerated in this phase (commit-blocking)
- `README.md` - inventory totals block goes stale; regeneration deferred to phase 6

**Verification**:
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `uncovered 0` (baseline at
  f144d174: exit 0, 170 sites, uncovered 0 — so an absolute criterion is correct here), and its
  reported site total equals 170 plus the number of sites phase 3 added.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.TemporalTest`
  exits 0 — each fixture's `example` is expected to FAIL elaboration with exactly the pinned
  message, which is what `#guard_msgs` turns into a passing assertion.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.

---

### Phase 6: Guide, READMEs and Final Reconciliation [NOT STARTED]

**Goal**: The user guide and both ProofMode READMEs record the new tactic and modules with
accurate line counts, the deferred inventory surface is reconciled, and the task's whole gate
set is accounted for.

**Tasks**:
- [ ] `docs/user-guide/proof-mode/temporal.md`: add a `## Scope commands` table row for
  `llinearity cases d₁ d₂ as h h h`, and a worked section showing one eventuality shape and one
  Until/Since shape, stating the case order (together, first earlier, second earlier) explicitly.
- [ ] `FormalSystem/Theorems/ProofMode/README.md`: add two rows to the `| File | Lines | Description |`
  table for `TemporalLinearity.lean` and `PlusTemporalLinearity.lean`, with line counts read from
  the finished files (`wc -l`), and cite `TemporalLinearity.lean`'s docstring as the home of the
  disjunct-order/association inventory.
- [ ] `FormalSystem/Automation/ProofMode/README.md`: update `Temporal.lean`'s line count in its own
  `| File | Lines | Description |` table (597 at the starting commit) and extend that row's
  description with the linearity case analysis.
- [ ] Reconcile the deferred inventory surface: run
  `bash scripts/check-module-invariants.sh --emit-inventory`, then stage ONLY `README.md`. Leave
  the regenerated state of `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md`
  unstaged — both were already stale at the starting commit and are outside this task's scope.
- [ ] If this phase's own edits stage no `.lean` path, the pre-commit count gate is a fast no-op
  and no `--fix` run is owed; confirm rather than assume by checking the staged set.
- [ ] Run the scoped touched-path discharge and record the deferral (below) rather than an
  independent full-battery sweep.

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `docs/user-guide/proof-mode/temporal.md` - command-table row and worked section
- `FormalSystem/Theorems/ProofMode/README.md` - two new module rows with measured line counts
- `FormalSystem/Automation/ProofMode/README.md` - updated `Temporal.lean` row
- `README.md` - generated `inventory dir=FormalSystem` totals block, regenerated here (the
  deferred half of every earlier phase's declaration)

**Verification**:
- **Deferral statement**: under `/orchestrate`, this phase's own in-dispatch obligation is the
  scoped touched-path discharge below plus the repository-specific gates named here; the complete
  gate set is deferred to the once-per-invocation orchestration close and is not independently
  re-run in this dispatch. Record that deferral in the phase's own verification notes. A
  standalone, non-orchestrated run of this phase instead runs
  `bash .claude/scripts/verify-deploy.sh` in full.
- **Scoped discharge**:
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/Projects/BimodalLogic`
  — gate 4 (task-reference lint) is **baseline-relative**: unexempted occurrences unchanged at the
  recorded baseline of **1** (`BimodalLib/ProofMode/ModalBoolean/Base.lean:82`), with no new
  occurrence naming any file this task touched. An absolute "exits 0" is not available: the gate
  is red at f144d174 for a pre-existing reason outside this task's file scope.
- **Full Lean build**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build`
  exits 0 (detached as a shell-level background job with a bounded `kill -0` wait if it does not
  fit one foreground call).
- **Module invariants, read PER CHECK, never by exit code** (baseline at f144d174: exit 1, three
  failing groups): `INV` carries no NEW stale file beyond the recorded two
  (`BimodalTools/README.md`, `Tests/BimodalToolsTest/README.md`) — in particular `README.md` is no
  longer listed; `C33` PASSes (the `mk_all` root is byte-current); `C26` PASSes (no non-trailing
  underscore in any new `def` name — every new name is lowerCamelCase); `C5` and `C16` are
  baseline-unchanged (4 unresolved module paths; env_linter above the pinned ceiling), both
  pre-existing and outside this task's file scope.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0, `uncovered 0`.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0, `MISMATCH_COUNT=0`.
- `grep -rn 'sorry' FormalSystem/Theorems/ProofMode/TemporalLinearity.lean FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean`
  finds nothing, and `lean_verify` on all eight rule names reports no `sorryAx`.
- Both READMEs' line-count rows match `wc -l` on the finished files (read after the last Lean edit
  in phase 5, which is why these rows are written last).

---

## Testing & Validation

- [ ] Eight positive acceptance examples — four shapes (`F`/`F`, `P`/`P`, `untl`/`untl`,
  `snce`/`snce`) × two systems (TM, TM⁺) — each asserting the ORDER of the three opened goals.
- [ ] One `@site`-tagged `#guard_msgs` fixture per new `throwError` site, with a matching reviewed
  manifest row; `check-proof-mode-error-coverage.sh` green with `uncovered 0`.
- [ ] Zero debt: no `sorry` and no new axiom in either new module; axiom profiles
  `[propext, Classical.choice, Quot.sound]` (TM) and `[propext, Quot.sound]` (TM⁺).
- [ ] Every pre-existing acceptance test in `TemporalTest.lean` still elaborates unchanged.
- [ ] TL's disjunct order never appears in a user-visible surface: the guide, the tactic's goal
  presentation, and every rule signature state CN's order only.
- [ ] Full `lake build` green; module invariants read per check against the recorded baseline;
  count-freshness gate green.

## Artifacts & Outputs

- `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` (new)
- `FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean` (new)
- `FormalSystem/Theorems/ProofMode.lean`, `FormalSystem.lean` (import wiring)
- `FormalSystem/Automation/ProofMode/Temporal.lean` (`llinearity cases`)
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` (positive and negative tests)
- `scripts/proof-mode-error-coverage-manifest.txt` (one row per new diagnostic site)
- `docs/user-guide/proof-mode/temporal.md`, `FormalSystem/Theorems/ProofMode/README.md`,
  `FormalSystem/Automation/ProofMode/README.md` (documentation)
- `typst/generated/status.typ`, `README.md` (regenerated count surfaces)
- `specs/949_proof_mode_linearity_case_tactic/summaries/01_linearity-case-tactic-summary.md` (at
  completion)

## Decisions

- **This record proceeds despite the gate's RE-PLAN verdict, on the recorded cycle-1 user
  decision.** `docs/development/proof-mode-adequacy-perpetuity.md` returns RE-PLAN and names the
  linearity case-analysis record as one of five it holds until revised. The recorded answer
  (`.decisions.json`, cycle 1, 2026-11-29T16:43:34Z) accepts this round's research report as that
  revision, adds `scripts/proof-mode-error-coverage-manifest.txt` to `file_scope`, and dispatches
  plan and implement. The named obligation — do not dispatch expecting a length improvement;
  restate the claimed benefit as coverage of statements the measured run could not reach at all —
  is discharged and checkable: the report's Executive Summary and Recommendations carry the
  restatement with the gate's own measurement quoted. This plan adopts that framing: the benefit
  is giving the in-scope rule set a route through paired `untl`/`snce` and eventuality facts
  (missing-rule items 5 and 6), **not** shorter scripts. No phase of this plan asserts or measures
  a brevity improvement.
- **No permutation lemma.** The description says the pure rule behind the eventuality form "must
  permute" TL's disjuncts. Measured at plan time: TM needs no permutation
  (`tempLinearityLegacy`/`tempLinearityPast` already carry CN's order) and TM⁺ needs none either
  (an elimination rule's premise order is free, so the signature names CN's order while the body
  consumes TL's). An `orRotate`-based lemma would be dead weight. The description's actual
  requirement — TL's order never reaches the user — is met in full.
- **`TemporalLinearity.lean` / `PlusTemporalLinearity.lean`, not `Linearity.lean` /
  `PlusLinearity.lean`.** The ARCHITECTURE block and `state.json`'s `file_scope` both carry the
  `Temporal`-prefixed forms and are stated as binding over the ORIGINAL DESCRIPTION.
- **`DerivedAxioms.linearSince` for the TM Since form**, because `Axiom.linear_since` does not
  exist in TM. It is a primitive only in TM⁺.
- **Four names declared twice, once per system namespace.** This is the repository's existing
  TM/TM⁺ convention (`sometimesCases` is declared this way in both namespaces) and is what
  `judgment.language.ruleName` dispatch is built around. The consequence is accepted knowingly:
  `lean-challenge-snapshot.sh --check` will report ambiguous resolution for these four names. That
  check is ADVISORY ONLY per `rules/plan-compliance.md`, and an ambiguity finding on a
  deliberately duplicated convention pair is not statement drift.
- **Separate modules rather than additions to `Temporal.lean`.** `Temporal.lean` imports only
  `TemporalDerived`; these rules need `LinearityDerived`. Adding them there would widen that
  module's import closure. No cycle arises: `LinearityDerived` imports `TemporalDerived`,
  `Propositional.Core` and `DeductionTheorem`, none of which reach `Theorems/ProofMode/`.
- **Negative-test fixtures go in `TemporalTest.lean`, not the shared `ErrorTest.lean`.** Tier A
  credit is tag-keyed rather than file-keyed (verified against the checker, not its prose), which
  keeps this task off a shared file three sibling records also touch.
- **C38's `CANONICAL` list is not extended.** `scripts/check-module-invariants.sh` is not in
  `file_scope`, and the research measured via the `C38_FILES` override that both modules would pass
  if it were. That extension is a separate record's decision.

## Rollback/Contingency

- Each phase commits on its own green sub-steps, so a failing phase leaves every earlier phase's
  work intact and committed.
- **To abandon a phase mid-flight**: `bash .claude/scripts/git-snapshot.sh 949` first, then roll
  back. For an ordinary defensive checkpoint before risky work, use
  `bash .claude/scripts/git-snapshot.sh 949 --no-revert`, which is durable without reverting the
  working tree.
- **Both new modules are purely additive.** Reverting phases 1 and 2 means deleting the two files,
  dropping the two import lines from `FormalSystem/Theorems/ProofMode.lean`, re-running
  `lake exe mk_all --lib FormalSystem`, and re-running `bash scripts/typst-sync-check.sh --fix` —
  no existing declaration is modified anywhere in this plan, so nothing downstream needs repair.
- **If a rule body cannot be assembled as planned**: mark the phase `[BLOCKED]` and escalate per
  `rules/plan-compliance.md`. Do NOT substitute a vacuous definition, a semantic stand-in, or a
  weakened restatement under the same name — the `## Lean Challenge Statements` signatures are the
  contract.
- **If the pre-commit count gate blocks a commit for drift this phase's edits cannot explain**
  (a concurrent sibling's uncommitted `.lean` file on the shared tree), record the attribution,
  then use the hook's own documented bypass as a last resort; CI's full `typst-sync-check.sh`
  Check 2 remains the unbypassable backstop.
