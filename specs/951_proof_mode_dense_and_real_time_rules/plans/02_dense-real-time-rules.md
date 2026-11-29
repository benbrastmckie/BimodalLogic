# Implementation Plan: Proof mode — dense and real-time rules

- **Task**: 951 - Proof mode: dense and real-time rules
- **Status**: [NOT STARTED]
- **Effort**: 12 hours
- **Dependencies**: 947 (`proof_mode_reprove_perpetuity`, completed, verdict RE-PLAN — admitted under the settled route in `.decisions.json`), 950 (`proof_mode_split_shared_test_and_guide_files`, completed)
- **Research Inputs**: `specs/951_proof_mode_dense_and_real_time_rules/reports/02_dense-real-time-rules-coverage.md`
- **Artifacts**: plans/02_dense-real-time-rules.md (this file)
- **Standards**:
  - `.claude/context/formats/plan-format.md`
  - `.claude/context/standards/status-markers.md`
  - `.claude/context/standards/artifact-management.md`
  - `.claude/rules/artifact-formats.md`
  - `.claude/rules/plan-compliance.md`
  - `.claude/rules/lean4.md`
- **Type**: lean4
- **Lean Intent**: true

## Overview

The derivation proof mode carries frame-specific rules at `ZTime` only: zero at `Dense` and zero
at `RTime`. This plan lands six pure derivation-producing rules — DN and its past mirror at
`Dense`, and CO, PU, PS and SEP at `RTime` — in both TM and TM⁺, five goal-directed tactics over
them whose `Dense ≤ fc` / `RTime ≤ fc` certificate is reused when an exact local hypothesis
exists, decided when the tag is concrete, and left as an ordinary Lean goal when the tag is
abstract, plus the acceptance tests, diagnostic-manifest rows and guide pages the repository's own
gates require for each. One shared `frameGate` helper carries the single local-certificate policy
that `lstep`, `linvariant` and the five new tactics all read.

**Definition of done, stated as coverage rather than brevity.** The dependency record's own
admission clause is discharged by the route settled in `.decisions.json`: the falsified clause
(shorter scripts) is replaced by the coverage criterion
`docs/development/proof-mode-adequacy-perpetuity.md` prescribes for this record. Operationally:
of the seven Dense/RTime-gated statements that exist in the tree (tabulated in the research
report), **six** become reachable from a proof-mode script where today **zero** are —
`LinearityDerived.density`, past density (newly derived here), `Axiom.prior_U_gap`,
`DerivedAxioms.priorSGap`, `Axiom.sep` and `DedekindDerived.coDerived`. The seventh,
`Axiom.dense_indicator`, is not exposed by any of DN, PU, SEP or CO and is an explicit non-goal
(see Goals & Non-Goals).

### Research Integration

Everything structural in this plan is taken from the research report rather than re-derived:

- **The six rule signatures are fixed, not provisional.** Ten declarations (four TM rules, their
  four TM⁺ copies, two polarity mirrors) were written out and elaborated through `lean_run_code`
  with `diagnostics: []`. The `## Lean Challenge Statements` block below pins the six TM
  signatures verbatim from those probes. Each anchor was re-confirmed live at plan time:
  `LinearityDerived.density` (`FormalSystem/Theorems/LinearityDerived.lean:140`),
  `DedekindDerived.coDerived` (`FormalSystem/Theorems/DedekindDerived.lean:374`),
  `DerivedAxioms.priorSGap` (`FormalSystem/ProofSystem/DerivedAxioms.lean:261`),
  `Axiom.prior_U_gap` and `Axiom.sep` (`FormalSystem/ProofSystem/Axioms.lean:410`, `:421`), and
  `Formula.co`'s expansion (`FormalSystem/Syntax/Formula.lean:542`).
- **The architecture's polarity-completeness rule makes two mirrors owed.** The task description
  names four rules; the Dense family owes a past-density rule (a theorem absent from the tree,
  derived by time reflection) and the RTime family owes PS over the existing
  `DerivedAxioms.priorSGap`. Six rules, not four.
- **The frame gate generalizes without new decision machinery.** `resolveRuleParameters`
  (`FormalSystem/Automation/ProofMode/Rewriting.lean:302`) is already frame-class-generic, and
  `FrameClass` carries a `DecidableRel` for `≤` (`FormalSystem/ProofSystem/Axioms.lean:521`). The
  six order facts the test matrix needs were compiled by `decide`: `Dense ≤ Dense`,
  `Dense ≤ RTime`, `RTime ≤ RTime` hold; `Dense ≤ ZTime`, `RTime ≤ ZTime`, `RTime ≤ Dense` are
  refuted — so `FrameClass.ZTime` is the refusing concrete tag for both new families.
- **Two gate collisions were measured, not predicted.** Moving the three `throwError` sites out of
  a declaration named `integerTimeGate` turns `check-proof-mode-error-coverage.sh` red with six
  findings; and a new `Automation/ProofMode/` module carrying a `throwError`, or a new
  `Tests/BimodalTest/Automation/ProofMode/` file not imported by `ProofModeTest.lean`, turns it
  red with two. Phase 1 and Phases 4–5 are shaped by those two measurements.
- **Scope corrections the research established and this plan adopts.** `frameGate` cannot live in
  `Meta.lean` (upstream of `resolveRuleParameters`), so `file_scope`'s `Meta.lean` entry is not
  used and a new `FormalSystem/Automation/ProofMode/Frame.lean` is added instead; module and page
  names follow `file_scope`'s `TemporalDense`/`TemporalRTime` spelling rather than the
  description's outlying `Dense.lean`/`Real.lean`/`frames.md`; and `Temporal.lean`,
  `FormalSystem.lean`, `README.md`, `typst/generated/status.typ` and the diagnostic manifest —
  none of them in the declared `file_scope` — are declared by the phases below that touch them.

### Prior Plan Reference

No prior plan. `next_artifact_number` is 2 because this is the second research round, not a
re-plan of an earlier plan.

### Roadmap Alignment

`roadmap_path` was not supplied in this dispatch and `roadmap_flag` is not set, so no roadmap
phases are added. The task's own record places it in MILESTONE M7 (`records/proof-mode.md`),
stream "frame coverage (rule theory, then elaborators)" — which is the Phase 2–3 then Phase 4–5
ordering this plan uses.

## Goals & Non-Goals

**Goals**:

- `denseAllFuture` — DN as a pure contextual rule at `Dense`: `G G φ` gives `G φ`.
- `denseAllPast` — the past mirror of DN at `Dense`, over a newly derived past-density theorem.
- `continuity` — CO as a pure contextual rule at `RTime`, over `DedekindDerived.coDerived`.
- `priorUGap` — PU as a pure contextual rule at `RTime`, over `Axiom.prior_U_gap`.
- `priorSGapRule` — PS, PU's past mirror at `RTime`, over `DerivedAxioms.priorSGap`.
- `separation` — SEP as a pure contextual rule at `RTime`, over `Axiom.sep`.

Each of the six is landed twice: in `FormalSystem.Theorems.ProofMode` for TM and, under the same
identifier, in `FormalSystem.PlusLanguage.ProofMode` for TM⁺.

Beyond the pinned statements, and not expressible as declaration identifiers:

- Five tactics — `ldense future`/`ldense past`, `lcontinuity`, `luntil gap`/`lsince gap`, and
  `lseparate` — each dispatching to the TM or TM⁺ rule through `judgment.language.ruleName`.
- One shared `frameGate` helper holding the single local-certificate policy, with
  `integerTimeGate` reduced to a message wrapper over it.
- Acceptance tests at a concrete and at an abstract frame class, in both languages, plus a
  `#guard_msgs` negative test for every new `throwError` path.
- One guide page per new family, the index entry for each, and both ProofMode README inventories.

**Non-Goals**:

- `Axiom.dense_indicator` reachability. None of DN, PU, SEP or CO exposes it, and inventing a rule
  for it is outside this record. Frame coverage after this task is six of the seven tabulated
  Dense/RTime statements, not seven of seven.
- Any Until or Since *rule* work. `priorUGap`/`priorSGapRule` name `untl`/`snce` in their
  statements but use the axiom constructors directly; nothing here depends on the Until/Since
  record, which is why that sequencing edge was removed.
- Widening `check-module-invariants.sh` C38's root list to the new modules. C38's `SCOPE` names
  exactly `ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean`; no gate decides purity
  for `TemporalDense`/`TemporalRTime` today, and the Boolean connectives in PU's and SEP's
  conclusions are recorded as a stated module-docstring exception instead.
- Revising the task description in `specs/state.json`. The settled route's first step (a `/revise`
  replacing the GO-verdict-only clause) has not been applied; that is an owed edit recorded in
  `## Decisions`, not work this plan performs.
- Any edit under `BimodalLib/**`, `docs/development/proof-mode-adequacy-*.md`,
  `scripts/proof-mode-adequacy-*` or `scripts/module-invariants-allowlist.txt` — all declared by
  the concurrent sibling dispatch.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Generalizing the frame gate orphans the three `integerTimeGate` manifest rows (measured: 6 findings) | H | H | Phase 1 keeps all three `throwError` lines textually inside a declaration still named `integerTimeGate`, in source order, with byte-identical templates; `frameGate` carries zero `throwError` site. No existing manifest row is edited. |
| Three identical "undetermined frame class" templates break the existing row's Tier-B credit, which requires a pinned message to fullmatch exactly one site | M | H | Each family's determined-frame refusal gets distinct wording (`integer-time` keeps its text; `dense reasoning requires a determined frame class`, `real-time reasoning requires a determined frame class`). Fallback, if uniform wording is preferred: re-pin all three as Tier-A tagged fixtures in `ErrorTest.lean`, which also changes the existing row's ANCHOR. |
| `typst/generated/status.typ` is declared by the concurrent sibling too, and its drift is commit-blocking via `.githooks/pre-commit` | M | M | Every Lean-touching phase re-reads the file immediately before running `typst-sync-check.sh --fix` and stages that one path explicitly. If the live counts disagree because of a sibling's uncommitted `.lean` edit, the hook's own header names that exact case as the one legitimate `--no-verify` use; record it in the phase notes rather than editing a sibling's file. |
| A new module is added without regenerating `FormalSystem.lean`, so `lake build` compiles nothing and the phase's own build criterion passes vacuously | H | M | Each module-adding phase runs `lake exe mk_all --lib FormalSystem` and declares `FormalSystem.lean`; the phase's build criterion builds the aggregator, which only reaches the new module through that root. |
| A guide page names a dotted `FormalSystem.*` path that is not a module, producing a C5 finding | M | M | C5's regex matches only `FormalSystem`/`BimodalTest`-rooted dotted names. Write frame classes bare (`FrameClass.Dense`), never `FormalSystem.ProofSystem.FrameClass.Dense`, and name only dotted module paths that resolve. The allowlist remedy is unavailable here: `scripts/module-invariants-allowlist.txt` is the sibling's territory. |
| The `UNREACHABLE` disposition for each new gate's opaque arm is asserted from a reading of the source, which the manifest's own admission bar forbids | M | M | Reuse the compiled probe the research already ran: `decide` establishes that `Decidable (FrameClass.Dense ≤ ·)` and `Decidable (FrameClass.RTime ≤ ·)` are synthesizable at all four constructors, which is the premise the reason rests on. Re-run it in the phase rather than citing this line. |
| `operatorArgs?` cannot destructure a tactic's goal shape, so a goal-directed tactic cannot read its principal formula off the goal | M | L | `kPlus`/`kMinus` are registered lviews (`FormalSystem/Tactic/TemporalFormulaViews.lean:54-55`) and `operatorArgs?` falls back to `isDefEq` against an operator probe, so derived views destructure. Decision gate in Phase 4/5: if a shape genuinely resists, that one tactic takes the formula as an explicit `term` argument instead, recorded in the phase notes and the guide page. |
| The probes compiled against existing `.olean`s, so they establish elaboration, not that the project builds with the new import edges | M | M | Each module-adding phase ends with a guarded scoped `lake build` of the affected aggregator before its commit; Phase 7 runs the unscoped build. |
| A sibling's in-flight edit produces a build or gate failure outside this task's file scope and is read as this task's regression | M | M | Per the dispatch's territory note: re-read before editing, stage explicit file lists only, never `git-snapshot.sh` in its reverting default mode, and stop and report a foreign commit or modification after checking `git log`. |

## Decisions

- **The settled route's obligation is discharged in substance, and one mechanical step of it is
  owed elsewhere.** The route replaces the record's falsified brevity clause with the coverage
  criterion the adequacy document prescribes for this record by name; this plan's Overview states
  that criterion operationally (six of seven tabulated statements, from a current reach of zero)
  and the verified rule anchors, frame certificates and test matrix are carried intact. The
  `/revise` that rewrites the description's own GO-verdict-only sentence has not been applied, so
  `specs/state.json`'s description still carries it. That is reported as an owed edit on the
  durable record, not as a second obstruction: no phase below depends on the sentence being
  rewritten, and the coverage criterion the revised sentence needs is supplied here.
- **Frame coverage is six of seven, not seven of seven.** Stated as a non-goal above rather than
  rounded up. The research's table lists seven Dense/RTime-gated statements;
  `Axiom.dense_indicator` is not among the ones DN/PU/SEP/CO expose.
- **`frameGate` returns a classified outcome; each family's gate wrapper owns its own messages.**
  This is the measured-safe half of the research's two acceptable resolutions. It keeps one policy
  on local certificates (the determined-frame guard, the `resolveRuleParameters` call and the
  narrowed error classification all live once, in `Frame.lean`), while leaving every existing
  diagnostic site textually inside `integerTimeGate` so no manifest row moves. The alternative —
  moving the messages into `frameGate` and retargeting manifest lines 365/366/368 — additionally
  requires re-pinning an interpolated-label template whose wildcard expansion would weaken the
  Tier-B injectivity condition for every frame-gate fixture in the corpus.
- **`frameGate` lives in a new `Frame.lean`, not in `Meta.lean`.** `Meta.lean` imports only
  `FormulaSyntax` and two `Theorems` modules and owns `Judgment`; `resolveRuleParameters` is
  downstream in `Rewriting.lean`. `Frame.lean` imports `Rewriting`, and `Temporal.lean` — which
  already imports `Rewriting` — gains one import and one call-through. No import cycle is created.
- **The five tactics are goal-directed, with no term argument.** Each reads its principal formula
  off the goal via `operatorArgs?` and leaves its premises as ordinary goals, the shape
  `linvariant` and `linduction` already use. This keeps the test matrix uniform and avoids a
  second elaboration path per tactic. The one sanctioned deviation is the decision gate in the
  risk table above.
- **Past density is a `private` helper in the Dense rules module, not a new public theorem in
  `LinearityDerived.lean`.** The public deliverable is the rule `denseAllPast`; the reflection
  theorem it is built from has no other consumer, and keeping it private avoids widening the file
  scope into a module this task has no other reason to touch. Land its `simp` list as the
  four-lemma form (`Formula.reflectTime`, `Formula.allFuture`, `Formula.allPast`, `Formula.neg`,
  `Formula.reflect_time_involution`) without `Formula.top`: the five-lemma variant drew exactly
  one `unusedSimpArgs` warning, which `--wfail` turns red.
- **`## Lean Challenge Statements` pins the six TM signatures only.** The TM⁺ copies carry the same
  six identifiers in a different namespace, and the Challenge block's identifier-set equality
  check is namespace-blind, so declaring both would risk a spurious duplicate-identifier
  disagreement. The TM⁺ signatures are pinned instead by Phase 2's and Phase 3's own task bullets
  and by the TM⁺ acceptance examples. Tactic syntax names are likewise not Goals identifiers.
- **Measured baselines, taken at plan time against starting commit
  `3d5d867387d825fc780cb6bd47ec04b9926f0a4b`:**
  - `bash scripts/check-proof-mode-error-coverage.sh` → exit 0,
    `RESULT: PASS (174 site(s): 118 COVERED, 55 UNREACHABLE, 1 DYNAMIC)`. Green, so an absolute
    criterion is used.
  - `bash scripts/check-module-invariants.sh --emit-inventory --check` → exit 0, `PASS INV`.
    Green, so an absolute criterion is used.
  - `bash scripts/typst-sync-check.sh --counts-only` → exit 0, `MISMATCH_COUNT=0`. Green, so an
    absolute criterion is used.
  - `bash scripts/check-metalogic-cycles.sh` → exit 0. Green.
  - `bash scripts/check-module-invariants.sh --no-build` → **exit 1, NOT green**: exactly one
    failing check group, `C5` with 4 unresolved module paths (3 in `BimodalLib/INDEX.md`, 1 in
    `docs/development/proof-mode-adequacy-perpetuity.md` — both files the concurrent sibling
    declares). Every criterion below that names this aggregator is therefore read per-check, and
    the C5 clause is stated by attribution ("no C5 finding names a file this task touched")
    rather than by count, because the sibling can legitimately move the count in either
    direction.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |
| 7 | 7 | 6 |

Phases within the same wave can execute in parallel. This plan is fully sequential by design, not
by omission: every Lean-touching phase stages `FormalSystem.lean` and
`typst/generated/status.typ`, so two such phases in one wave would contend on the same two
generated files on a shared working tree.

### Phase 1: Shared Frame Gate [NOT STARTED]

**Goal**: one `frameGate` helper carrying the single local-certificate policy, with
`integerTimeGate` reduced to a message wrapper over it whose three diagnostic sites are textually
unmoved.

**Tasks**:
- [ ] Create `FormalSystem/Automation/ProofMode/Frame.lean`: Mathlib-shaped copyright header,
  `import FormalSystem.Automation.ProofMode.Rewriting`, module docstring stating the one policy,
  `namespace FormalSystem.Automation.ProofMode`.
- [ ] In it, declare the outcome type — four constructors: the resolved certificate with its
  pending goals, an undetermined frame class, an incompatible concrete tag, and an opaque
  resolver failure carrying the original message string.
- [ ] In it, declare `frameGate` taking the frame-class constant name and the `Judgment`: build
  `LE.le (mkConst cls) judgment.frame`; return the undetermined outcome when
  `(← instantiateMVars type).hasExprMVar`; otherwise `resolveRuleParameters #[gate]` inside the
  same narrowed `try`/`catch` shape `integerTimeGate` uses today, classifying by the
  `"incompatible concrete frame classes"` substring via `splitOn` (the dedicated predicate is
  outside this module's import closure).
- [ ] Confirm `frameGate` contains **zero** `throwError`/`throwErrorAt` site, so it owes no
  manifest row. Verify by grep over the new file and by the gate run below.
- [ ] Rewrite `integerTimeGate` in `FormalSystem/Automation/ProofMode/Temporal.lean` as a match
  over `frameGate`'s outcome, keeping its three `throwError` lines in their current source order
  (undetermined, incompatible, opaque-append) with byte-identical message templates, and keeping
  the in-source comments the manifest's three rows quote in their REASON fields.
- [ ] Add `import FormalSystem.Automation.ProofMode.Frame` to `Temporal.lean` and to the
  `FormalSystem/Automation/ProofMode.lean` aggregator; leave the aggregator's
  `assert_not_exists` block untouched.
- [ ] Run `lake exe mk_all --lib FormalSystem` and stage `FormalSystem.lean`.
- [ ] Re-read `typst/generated/status.typ`, then run `bash scripts/typst-sync-check.sh --fix` and
  stage that one path.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's harvested touched set selects, measured at plan time, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-dispatch-worktree.sh`, `test-gate-cache-equivalence.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-index-entries-schema.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-ref-land.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-validate-artifact.sh` and `test-validate-state.sh` — a set this wide because `plan-file-scope-harvest.sh` appends `typst/generated/status.typ` and the ancestor-chain generated-inventory READMEs to any Lean path, so they enter the touched set whether or not a phase declares them; none of those suites reaches Lean elaboration, so the covering checks are `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` and `bash scripts/check-proof-mode-error-coverage.sh`, the one gate that decides the diagnostic-site relation this phase perturbs.

**Scope Hypothesis**: this phase adds **zero** diagnostic sites and moves none, so the gate's site count stays at the recorded 174 and no manifest row is edited. `integerTimeGate` carries exactly three `throwError` sites today (manifest rows `Temporal.lean | integerTimeGate | 1|2|3`, read live from `scripts/proof-mode-error-coverage-manifest.txt` at authoring time), and all three stay inside it. Confirm at implementation time by `grep -c 'throwError' FormalSystem/Automation/ProofMode/Frame.lean` returning 0, by an empty `git diff` on the manifest, and by the gate's own summary line matching the 174-site baseline.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Frame.lean` - new: the outcome type and `frameGate`
- `FormalSystem/Automation/ProofMode/Temporal.lean` - `integerTimeGate` becomes a message wrapper; one new import
- `FormalSystem/Automation/ProofMode.lean` - one new aggregator import
- `FormalSystem.lean` - regenerated library root (`mk_all`)
- `typst/generated/status.typ` - regenerated line/file counts (commit-blocking surface)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` succeeds with no warning (CI builds `--wfail`, so a warning is a failure).
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `RESULT: PASS (174 site(s): 118 COVERED, 55 UNREACHABLE, 1 DYNAMIC)` — the same figures as the recorded baseline, since this phase adds no site and moves none.
- `git diff` on `scripts/proof-mode-error-coverage-manifest.txt` is empty: no manifest row was edited.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.
- `bash scripts/check-metalogic-cycles.sh` exits 0.

---

### Phase 2: Dense Pure Rules, TM and TM⁺ [NOT STARTED]

**Goal**: `denseAllFuture` and `denseAllPast` as tactic-independent derivation-producing rules in
both languages, with the past-density theorem they need derived by time reflection.

**Tasks**:
- [ ] Create `FormalSystem/Theorems/ProofMode/TemporalDense.lean`: header, imports
  (`FormalSystem.Theorems.ProofMode.Temporal`, `FormalSystem.Theorems.LinearityDerived`,
  `FormalSystem.ProofSystem.DerivedAxioms`), module docstring naming the `Dense ≤ fc` convention
  and stating that this module is pure (no Boolean-family connective in either conclusion),
  `namespace FormalSystem.Theorems.ProofMode`, `variable {fc : FrameClass} {Γ : Context}`.
- [ ] Land `denseAllFuture` with the signature pinned in `## Lean Challenge Statements`, body a
  single `ctxMp (thmIn (LinearityDerived.density hFrame φ))` over the premise.
- [ ] Land `private def densityPast (hFrame : FrameClass.Dense ≤ fc) (φ : Formula) : ⊢[fc] φ.allPast.allPast.imp φ.allPast`
  as `DerivedAxioms.ofReflect (LinearityDerived.density hFrame φ.reflectTime)` with the
  four-lemma `simp` side condition (`Formula.reflectTime`, `Formula.allFuture`, `Formula.allPast`,
  `Formula.neg`, `Formula.reflect_time_involution`) — **without** `Formula.top`.
- [ ] Land `denseAllPast` over `densityPast`, same `ctxMp (thmIn …)` shape.
- [ ] Create `FormalSystem/Theorems/ProofMode/PlusTemporalDense.lean`: header, imports
  (`FormalSystem.Theorems.ProofMode.PlusTemporal`,
  `FormalSystem.Theorems.ProofMode.TemporalDense`), and the two TM⁺ copies under the same
  identifiers in `namespace FormalSystem.PlusLanguage.ProofMode`, following
  `PlusTemporalZTime.lean`'s `substContext (.ofTMSubst σ d)` +
  `consContextProofs`/`nilContextProofs` transfer pattern. Fully qualify any TM combinator used
  inside the Plus namespace, or it resolves to the Plus copy.
- [ ] Add both modules to the `FormalSystem/Theorems/ProofMode.lean` aggregator.
- [ ] Append each new declaration's `Paper:` line in its own doc comment if the declaration is
  destined for the theorem index (C15); otherwise confirm no index row is added.
- [ ] Run `lake exe mk_all --lib FormalSystem`; stage `FormalSystem.lean`.
- [ ] Re-read `typst/generated/status.typ`, run `bash scripts/typst-sync-check.sh --fix`, stage it.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's harvested touched set selects, measured at plan time, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-dispatch-worktree.sh`, `test-gate-cache-equivalence.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-index-entries-schema.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-ref-land.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-validate-artifact.sh` and `test-validate-state.sh` — a set this wide because `plan-file-scope-harvest.sh` appends `typst/generated/status.typ` and the ancestor-chain generated-inventory READMEs to any Lean path, so they enter the touched set whether or not a phase declares them; none of those suites reaches Lean elaboration, so the covering check for the two new modules and the one changed aggregator import is `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`.

**Scope Hypothesis**: three public rule identifiers across two new files (`denseAllFuture`, `denseAllPast` in TM, the same two in TM⁺) plus one `private` helper, and no change to any existing declaration. Confirm at implementation time with `git diff --stat` over the declared set and a grep for `^def `/`^private def ` in each new file; if the TM⁺ transfer needs a commutation lemma the probes did not require, that lemma is an additional private declaration in `PlusTemporalDense.lean` and is recorded in the phase notes.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalDense.lean` - new: the DN rule, its past mirror, and a private reflection helper
- `FormalSystem/Theorems/ProofMode/PlusTemporalDense.lean` - new: the two TM⁺ copies
- `FormalSystem/Theorems/ProofMode.lean` - two new aggregator imports
- `FormalSystem.lean` - regenerated library root (`mk_all`)
- `typst/generated/status.typ` - regenerated line/file counts (commit-blocking surface)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` succeeds with zero warnings.
- Each of the four public declarations' signatures matches the `## Lean Challenge Statements` block (TM) or its TM⁺ counterpart in the task bullets, checked by reading the declaration, not by name existence alone.
- `bash scripts/check-metalogic-cycles.sh` exits 0 (baseline: exit 0) — the new imports are lateral within `Theorems`, so the frozen upward-import allowlist must need no extension; if it does, that extension lands in this phase, not later.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 3: Real-Time Pure Rules, TM and TM⁺ [NOT STARTED]

**Goal**: `continuity`, `priorUGap`, `priorSGapRule` and `separation` as tactic-independent
derivation-producing rules in both languages.

**Tasks**:
- [ ] Create `FormalSystem/Theorems/ProofMode/TemporalRTime.lean`: header, imports
  (`FormalSystem.Theorems.ProofMode.Temporal`, `FormalSystem.Theorems.DedekindDerived`,
  `FormalSystem.ProofSystem.DerivedAxioms`), `namespace FormalSystem.Theorems.ProofMode`,
  `variable {fc : FrameClass} {Γ : Context}`.
- [ ] In the module docstring, record the purity exception explicitly: PU's and SEP's conclusions
  name `or`/`neg` and `and`, which the conclusion-keyed purity rule would otherwise push to an
  interaction module; they are filed here because the architecture's frame-class table files PU
  and SEP at `TemporalRTime`. State that C38's scope does not reach this file and must not be
  widened to it.
- [ ] Land `continuity` with the pinned signature; body `ctxMp (ctxMp (thmIn (DedekindDerived.coDerived hFrame φ)) hStep) hPast`, matching `Formula.co`'s expansion `(△(Hφ → F Hφ)) → (Hφ → Gφ)`.
- [ ] Land `priorUGap` with the pinned signature; body a single `ctxMp (thmIn (DerivationTree.axiom [] _ (Axiom.prior_U_gap φ) hFrame))` over `andIntro hUntil hGap`. The `RTime ≤ fc` certificate is accepted at the axiom site directly because `Axiom.prior_U_gap.minFrameClass = .RTime`; no lift is needed.
- [ ] Land `priorSGapRule` the same way over `DerivedAxioms.priorSGap hFrame φ`, taking `Γ ⊢[fc] Formula.snce φ Formula.top` and `Γ ⊢[fc] φ.neg.somePast` to `Γ ⊢[fc] Formula.snce φ (Formula.or φ.neg (Formula.kMinus φ.neg))`.
- [ ] Land `separation` with the pinned signature over `Axiom.sep φ`.
- [ ] Create `FormalSystem/Theorems/ProofMode/PlusTemporalRTime.lean` with the four TM⁺ copies under the same identifiers, following `PlusTemporalZTime.lean`'s transfer pattern. No new commutation lemma is expected: `substPlus` was compiled commuting definitionally with `untl`, `or`, `and`, `neg`, `kPlus`, `kMinus` and `top`.
- [ ] Add both modules to `FormalSystem/Theorems/ProofMode.lean`.
- [ ] Run `lake exe mk_all --lib FormalSystem`; stage `FormalSystem.lean`.
- [ ] Re-read `typst/generated/status.typ`, run `bash scripts/typst-sync-check.sh --fix`, stage it.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's harvested touched set selects, measured at plan time, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-dispatch-worktree.sh`, `test-gate-cache-equivalence.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-index-entries-schema.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-ref-land.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-validate-artifact.sh` and `test-validate-state.sh` — a set this wide because `plan-file-scope-harvest.sh` appends `typst/generated/status.typ` and the ancestor-chain generated-inventory READMEs to any Lean path, so they enter the touched set whether or not a phase declares them; none of those suites reaches Lean elaboration, so the covering check for the two new modules and the one changed aggregator import is `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`.

**Scope Hypothesis**: eight public rule identifiers across two new files (four in TM, the same four in TM⁺), no `private` helper, and no change to any existing declaration. Confirm with `git diff --stat` over the declared set and a grep for `^def ` in each new file; a needed commutation lemma would be an additional private declaration recorded in the phase notes.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalRTime.lean` - new: the CO rule plus the PU/PS/SEP rules
- `FormalSystem/Theorems/ProofMode/PlusTemporalRTime.lean` - new: the four TM⁺ copies
- `FormalSystem/Theorems/ProofMode.lean` - two new aggregator imports
- `FormalSystem.lean` - regenerated library root (`mk_all`)
- `typst/generated/status.typ` - regenerated line/file counts (commit-blocking surface)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` succeeds with zero warnings.
- Each of the eight public declarations' signatures matches the pinned statement (TM) or its TM⁺ counterpart, checked by reading the declaration.
- `bash scripts/check-metalogic-cycles.sh` exits 0.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 4: Dense Tactics, Diagnostics and Acceptance Tests [NOT STARTED]

**Goal**: `ldense future`/`ldense past` over the Dense rules in both languages, with a `denseGate`
whose certificate is reused, decided or exposed; every new diagnostic carries a manifest row and a
tagged fixture; and the family's acceptance tests land with their aggregator import.

**Tasks**:
- [ ] Create `FormalSystem/Automation/ProofMode/TemporalDense.lean`: header, imports
  (`FormalSystem.Automation.ProofMode.Frame`, `FormalSystem.Automation.ProofMode.Temporal`,
  `FormalSystem.Theorems.ProofMode.TemporalDense`,
  `FormalSystem.Theorems.ProofMode.PlusTemporalDense`), module docstring stating the gate policy.
- [ ] Declare `denseGate` as a match over `frameGate ``FormalSystem.ProofSystem.FrameClass.Dense`
  with exactly three `throwError` sites, in this order and with these literal templates:
  `"dense reasoning requires a determined frame class"`,
  `"dense reasoning requires FrameClass.Dense ≤ {judgment.frame}"`, and the same message with
  `"\n{original}"` appended.
- [ ] Declare the `ldense` tactic: `syntax (name := ldense) "ldense" ppSpace colGt ident : tactic`
  with `future`/`past` read through the existing `pastDirection` shape; the elaborator reads `φ`
  off the goal's `allFuture`/`allPast` layer via `operatorArgs?`, calls `denseGate`, selects the
  rule via `judgment.language.ruleName` over the TM and TM⁺ `denseAllFuture`/`denseAllPast`
  pairs, and leaves the `G G φ` (or `H H φ`) premise plus any pending gate goal.
- [ ] Add `import FormalSystem.Automation.ProofMode.TemporalDense` to
  `FormalSystem/Automation/ProofMode.lean`.
- [ ] Add three rows to `scripts/proof-mode-error-coverage-manifest.txt`, in the manifest's own
  6-field grammar, keyed `TemporalDense.lean | denseGate | 1|2|3`: ordinals 1 and 2 `COVERED`
  anchored at `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` with their templates as the
  final field; ordinal 3 `UNREACHABLE` anchored at the new file with a reason established by a
  compiled probe (a `decide` check that `Decidable (FrameClass.Dense ≤ ·)` is synthesizable at all
  four `FrameClass` constructors), never by reading the source.
- [ ] Add two Tier-A fixtures to `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`, each
  preceded by `-- @site: TemporalDense.lean#denseGate#<ordinal>` and pinning its rendered message
  with `#guard_msgs`.
- [ ] Create `Tests/BimodalTest/Automation/ProofMode/TemporalDenseTest.lean` with the four shapes
  `TemporalZTimeTest.lean` already uses, in both languages: a concrete decided tag
  (`⊢[FrameClass.Dense] …` and `⊢[FrameClass.RTime] …`, the latter exercising `Dense ≤ RTime`); an
  abstract tag with an exact local certificate (`(hD : FrameClass.Dense ≤ fc)`, goal at `fc`); an
  abstract tag left as an ordinary goal (`(hEq : fc = FrameClass.Dense)` then
  `guard_target =ₛ FrameClass.Dense ≤ fc`; discharge with `hEq.ge`); and a refusal on the
  incompatible concrete tag `FrameClass.ZTime`, both as `fail_if_success` and as a `#guard_msgs`
  message pin.
- [ ] Add `import BimodalTest.Automation.ProofMode.TemporalDenseTest` to
  `Tests/BimodalTest/Automation/ProofModeTest.lean` **in this same phase** — a new family test
  file that no aggregator imports is a measured gate failure.
- [ ] Run `lake exe mk_all --lib FormalSystem`; stage `FormalSystem.lean`.
- [ ] Re-read `typst/generated/status.typ`, run `bash scripts/typst-sync-check.sh --fix`, stage it.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's harvested touched set selects, measured at plan time, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-dispatch-worktree.sh`, `test-gate-cache-equivalence.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-index-entries-schema.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-ref-land.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-validate-artifact.sh` and `test-validate-state.sh` — a set this wide because `plan-file-scope-harvest.sh` appends `typst/generated/status.typ` and the ancestor-chain generated-inventory READMEs to any Lean path, so they enter the touched set whether or not a phase declares them; none of those suites reaches Lean elaboration or the diagnostic manifest, so the covering checks are `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest` and `bash scripts/check-proof-mode-error-coverage.sh`, which decides both the new-site and the unimported-test-file conditions this phase creates.

**Scope Hypothesis**: exactly three new diagnostic sites, hence exactly three new manifest rows and two new Tier-A fixtures. Confirm at implementation time by `grep -c throwError` on the new module and by the gate's own site-count delta (177 sites expected, up from the recorded 174 baseline); if the elaborator needs an additional refusal (for example a goal that is neither `G`- nor `H`-shaped), that site gets its own row and fixture in this same phase and the expected count rises accordingly.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/TemporalDense.lean` - new: `denseGate` and the `ldense` elaborator
- `FormalSystem/Automation/ProofMode.lean` - one new aggregator import
- `scripts/proof-mode-error-coverage-manifest.txt` - three new rows for `denseGate`
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - two new tagged fixtures
- `Tests/BimodalTest/Automation/ProofMode/TemporalDenseTest.lean` - new: the four-shape matrix in TM and TM⁺
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - one new import line
- `FormalSystem.lean` - regenerated library root (`mk_all`)
- `typst/generated/status.typ` - regenerated line/file counts (commit-blocking surface)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest` succeeds with zero warnings; every pre-existing acceptance example still passes unchanged.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `RESULT: PASS`, no `STALE ROW` finding, no `UNREVIEWED DIAGNOSTIC SITE` finding, and no "is not imported by `Tests/BimodalTest/Automation/ProofModeTest.lean`" finding.
- The three previously existing `Temporal.lean | integerTimeGate` rows are still `COVERED`/`UNREACHABLE` exactly as before, confirming the Phase 1 refactor plus the distinct new wording left Tier-B injectivity intact.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 5: Real-Time Tactics, Diagnostics and Acceptance Tests [NOT STARTED]

**Goal**: `lcontinuity`, `luntil gap`, `lsince gap` and `lseparate` over the RTime rules in both
languages, with a `realTimeGate`, their manifest rows and tagged fixtures, and the family's
acceptance tests with their aggregator import.

**Tasks**:
- [ ] Create `FormalSystem/Automation/ProofMode/TemporalRTime.lean` with the same import and
  docstring shape as Phase 4's module, over the RTime rule modules.
- [ ] Declare `realTimeGate` as a match over
  `frameGate ``FormalSystem.ProofSystem.FrameClass.RTime` with exactly three `throwError` sites,
  in this order and with these literal templates:
  `"real-time reasoning requires a determined frame class"`,
  `"real-time reasoning requires FrameClass.RTime ≤ {judgment.frame}"`, and the same message with
  `"\n{original}"` appended.
- [ ] Declare the four tactics, each goal-directed and each dispatching through
  `judgment.language.ruleName`:
  - `lcontinuity` — goal `G φ`; leaves `△(Hφ → F Hφ)` and `Hφ`.
  - `luntil gap` / `lsince gap` — goal `U(φ, ¬φ ∨ K⁺¬φ)` / `S(φ, ¬φ ∨ K⁻¬φ)`; leaves `U(φ,⊤)` / `S(φ,⊤)` and `F¬φ` / `P¬φ`.
  - `lseparate` — goal `K⁺(K⁺φ ∧ K⁻φ)`; leaves `K⁺φ` and `¬K⁺(φ ∧ U(¬φ,φ))`.
  Where a goal layer resists `operatorArgs?`, that one tactic takes the formula as an explicit
  `term` argument instead (the decision gate in Risks & Mitigations); record the deviation in the
  phase notes and reflect it in Phase 6's guide page.
- [ ] Add `import FormalSystem.Automation.ProofMode.TemporalRTime` to
  `FormalSystem/Automation/ProofMode.lean`.
- [ ] Add the manifest rows for every new diagnostic site, keyed
  `TemporalRTime.lean | <declaration> | <ordinal>`, with the same disposition discipline as
  Phase 4 (compiled probe for any `UNREACHABLE` reason).
- [ ] Add one Tier-A `-- @site:` fixture in `ErrorTest.lean` for each new `COVERED` site.
- [ ] Create `Tests/BimodalTest/Automation/ProofMode/TemporalRTimeTest.lean` with the four shapes,
  in both languages, using `FrameClass.RTime` as the concrete decided tag and `FrameClass.ZTime`
  as the refusing tag (`RTime ≤ ZTime` is refuted by `decide`; so is `RTime ≤ Dense`, available as
  a second refusing tag).
- [ ] Add `import BimodalTest.Automation.ProofMode.TemporalRTimeTest` to
  `Tests/BimodalTest/Automation/ProofModeTest.lean` in this same phase.
- [ ] Run `lake exe mk_all --lib FormalSystem`; stage `FormalSystem.lean`.
- [ ] Re-read `typst/generated/status.typ`, run `bash scripts/typst-sync-check.sh --fix`, stage it.

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's harvested touched set selects, measured at plan time, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-dispatch-worktree.sh`, `test-gate-cache-equivalence.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-index-entries-schema.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-ref-land.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-validate-artifact.sh` and `test-validate-state.sh` — a set this wide because `plan-file-scope-harvest.sh` appends `typst/generated/status.typ` and the ancestor-chain generated-inventory READMEs to any Lean path, so they enter the touched set whether or not a phase declares them; none of those suites reaches Lean elaboration or the diagnostic manifest, so the covering checks are `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest` and `bash scripts/check-proof-mode-error-coverage.sh`.

**Scope Hypothesis**: three new diagnostic sites in `realTimeGate`, plus at most one per tactic for a goal-shape refusal — a range, not a fixed count, because each of the four goal shapes may need its own "requires the matching goal" refusal the way `invariant` and `induction` do. Confirm by `grep -c throwError` on the new module and by the gate's own site-count delta against whatever Phase 4 closed at; every site found gets its row and its fixture in this phase.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/TemporalRTime.lean` - new: `realTimeGate` and the four elaborators
- `FormalSystem/Automation/ProofMode.lean` - one new aggregator import
- `scripts/proof-mode-error-coverage-manifest.txt` - new rows for every `TemporalRTime.lean` site
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - one new tagged fixture per `COVERED` site
- `Tests/BimodalTest/Automation/ProofMode/TemporalRTimeTest.lean` - new: the four-shape matrix in TM and TM⁺
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - one new import line
- `FormalSystem.lean` - regenerated library root (`mk_all`)
- `typst/generated/status.typ` - regenerated line/file counts (commit-blocking surface)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest` succeeds with zero warnings; every pre-existing acceptance example still passes unchanged.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `RESULT: PASS`, no `STALE ROW`, no `UNREVIEWED DIAGNOSTIC SITE`, and no unimported-test-file finding.
- Every new `throwError` path has a `#guard_msgs` fixture asserting its message, and every `UNREACHABLE` disposition's reason names the compiled probe that established it.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`.

---

### Phase 6: Guide Pages, Index and README Inventories [NOT STARTED]

**Goal**: one guide page per new family, both linked from the index, and the two ProofMode README
inventories plus the top-level FormalSystem rollup regenerated and described.

**Tasks**:
- [ ] Create `docs/user-guide/proof-mode/temporal-dense.md` on `temporal-ztime.md`'s model: a
  command/obligations table for `ldense future` and `ldense past`, a paragraph on the certificate
  policy (exact local certificate reused, concrete tag decided, abstract tag left as a goal), and
  the back-link to `../derivation-proof-mode.md`.
- [ ] Create `docs/user-guide/proof-mode/temporal-rtime.md` the same way for `lcontinuity`,
  `luntil gap`, `lsince gap` and `lseparate`, recording Reynolds 1992 p.168 as the source of PU
  and SEP and reproducing the source docstrings' two warnings: `prior_U_gap` is not `prior_UZ`,
  and `kPlus` is not `kplusFormula`.
- [ ] Write frame classes bare in both pages (`FrameClass.Dense`, `FrameClass.RTime`), never as a
  dotted `FormalSystem.*`-rooted path, and name only module paths that resolve — C5 matches
  `FormalSystem`/`BimodalTest`-rooted dotted names in non-`specs` markdown, and the allowlist
  remedy is the concurrent sibling's territory.
- [ ] Add both pages to `docs/user-guide/derivation-proof-mode.md`'s `## Pages` list, in the
  family order the surrounding entries use, and extend its certificate paragraph to say that the
  Dense and RTime tactics follow the same reuse/decide/expose policy as the ZTime ones.
- [ ] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then replace every
  `<!-- TODO: add description -->` the emit left for a new file with a one-line description in
  the surrounding rows' register, in both
  `FormalSystem/Automation/ProofMode/README.md` and `FormalSystem/Theorems/ProofMode/README.md`.
- [ ] Review the regenerated top-level `README.md` FormalSystem rollup (live `.lean` files, lines,
  comment lines) and stage it; its numbers are generated, never hand-edited.
- [ ] Run `git status --short` over the declared set and confirm the emit rewrote nothing outside
  it; if it did, stage the additional generated file and record it in the phase notes rather than
  reverting the generator's output.

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: prose

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's harvested touched set selects, measured at plan time, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-dispatch-worktree.sh`, `test-gate-cache-equivalence.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-index-entries-schema.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-ref-land.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-script-inventory.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, and `test-validate-state.sh` — a set this wide because `plan-file-scope-harvest.sh` appends `typst/generated/status.typ` and the ancestor-chain generated-inventory READMEs to any Lean path, so they enter the touched set whether or not a phase declares them; every hunk is markdown with no compile or elaboration surface, and the generated-block half is covered by `bash scripts/check-module-invariants.sh --emit-inventory --check`.

**Scope Hypothesis**: the `--emit-inventory` run rewrites exactly three blocks — the two ProofMode README inventories and the top-level `README.md` FormalSystem rollup — leaving `<!-- TODO: add description -->` for three new files under `FormalSystem/Automation/ProofMode/` and four under `FormalSystem/Theorems/ProofMode/`. Confirm with `git status --short` immediately after the emit; any additional rewritten generated file is staged and recorded in the phase notes rather than reverted, and `FormalSystem/README.md`'s `rows=loose` block is expected to be untouched because no file is added directly under `FormalSystem/`.

**Files to modify**:
- `docs/user-guide/proof-mode/temporal-dense.md` - new: the Dense family page
- `docs/user-guide/proof-mode/temporal-rtime.md` - new: the RTime family page
- `docs/user-guide/derivation-proof-mode.md` - two new `## Pages` entries; certificate paragraph extended
- `FormalSystem/Automation/ProofMode/README.md` - regenerated inventory block plus descriptions for the three new modules
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block plus descriptions for the four new modules
- `README.md` - regenerated FormalSystem file/line/comment rollup

**Verification**:
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0 with `PASS INV` (baseline: exit 0, `PASS INV`).
- No `<!-- TODO: add description -->` remains in either ProofMode README.
- `bash scripts/check-module-invariants.sh --no-build` read per-check: `INV` PASS, `C12` PASS, `C13` PASS, and no `C5` finding names a file this task touched. The aggregator's exit code is NOT the criterion — its measured baseline at starting commit `3d5d867387d825fc780cb6bd47ec04b9926f0a4b` is exit 1 with exactly one failing group, `C5` at 4 unresolved paths, every one of them in a file the concurrent sibling declares.
- Diff read-through confirming every changed hunk lies in markdown prose or inside a generated block the emit owns; the phase stages no `.lean` path, so the commit-blocking count hook is a fast no-op by construction.

---

### Phase 7: Final Verification and Close [NOT STARTED]

**Goal**: the whole project builds warning-free with every new module and test reachable, every
gate this task perturbs is green, and the coverage criterion is recorded as met.

**Tasks**:
- [ ] Run the unscoped guarded build and read its verdict from the guard's own `result`
  subcommand, never from a pipe's exit status.
- [ ] Run `bash scripts/check-proof-mode-error-coverage.sh` and record the final site count and
  disposition split against the recorded 174-site baseline.
- [ ] Run `bash scripts/check-module-invariants.sh --no-build` and record it per check against
  the baseline above.
- [ ] Run `bash scripts/typst-sync-check.sh --counts-only` and `bash scripts/check-metalogic-cycles.sh`.
- [ ] Confirm the coverage criterion: for each of the six statements named in the Overview, name
  the rule and the tactic that reach it and the acceptance example that exercises it. Record
  `Axiom.dense_indicator` as the one tabulated statement still unreached, as declared in
  Non-Goals.
- [ ] Confirm `lean_verify` reports no `sorry` and no unexpected axiom in any of the new public
  declarations.
- [ ] Discharge the scoped touched-path check over this task's own touched paths and state
  explicitly that the complete gate set is deferred to the orchestration close.

**Timing**: 1 hour

**Depends on**: 6

**Verification Tier**: full

**Files to modify**:
- none planned — verification only. Any drift this phase finds is reconciled by re-running a generator already authorized in Phases 1–6, whose output paths stay declared there.

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` succeeds with zero warnings (`--wfail`: a warning is a failure), verdict read from the guard's `result` subcommand.
- `bash scripts/check-proof-mode-error-coverage.sh` exits 0 with `RESULT: PASS`, zero uncovered sites, and every row resolving.
- `bash scripts/check-module-invariants.sh --no-build` read per-check: `INV`, `C7`, `C12`, `C13`, `C26`, `C33`, `C37` and `C38` PASS; `C5` carries no finding naming a file this task touched.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 with `MISMATCH_COUNT=0`; `bash scripts/check-metalogic-cycles.sh` exits 0.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check — `bash .claude/scripts/verify-touched.sh <this task's touched paths>` — plus the explicit statement that the complete gate set is owed once per orchestration invocation and deferred to the orchestration close, not independently re-run here. A standalone, non-orchestrated run instead invokes `bash .claude/scripts/verify-deploy.sh` directly.

## Lean Challenge Statements

```lean
import FormalSystem.Theorems.ProofMode

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : Context}

def denseAllFuture (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allFuture.allFuture) : Γ ⊢[fc] φ.allFuture := sorry

def denseAllPast (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allPast.allPast) : Γ ⊢[fc] φ.allPast := sorry

def continuity (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hStep : Γ ⊢[fc] (φ.allPast.imp φ.allPast.someFuture).always)
    (hPast : Γ ⊢[fc] φ.allPast) : Γ ⊢[fc] φ.allFuture := sorry

def priorUGap (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hUntil : Γ ⊢[fc] Formula.untl φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.someFuture) :
    Γ ⊢[fc] Formula.untl φ (Formula.or φ.neg (Formula.kPlus φ.neg)) := sorry

def priorSGapRule (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hSince : Γ ⊢[fc] Formula.snce φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.somePast) :
    Γ ⊢[fc] Formula.snce φ (Formula.or φ.neg (Formula.kMinus φ.neg)) := sorry

def separation (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hNow : Γ ⊢[fc] φ.kPlus)
    (hNoLast : Γ ⊢[fc] (Formula.kPlus (Formula.and φ (Formula.untl φ.neg φ))).neg) :
    Γ ⊢[fc] Formula.kPlus (Formula.and φ.kPlus φ.kMinus) := sorry

end FormalSystem.Theorems.ProofMode
```

## Testing & Validation

- [ ] Every one of the six rules is exercised at a **concrete** frame class in TM and in TM⁺ (`FrameClass.Dense` / `FrameClass.RTime`, plus a Dense rule at a concrete `FrameClass.RTime` goal, which `decide` accepts).
- [ ] Every one of the six is exercised at an **abstract** frame class with an exact local certificate in scope, in TM and in TM⁺.
- [ ] Every one is exercised at an abstract frame class with **no** certificate in scope, asserting with `guard_target =ₛ` that the certificate surfaces as an ordinary Lean goal of the expected shape.
- [ ] Every tactic refuses an incompatible concrete tag, pinned both by `fail_if_success` and by a `#guard_msgs` message assertion.
- [ ] Every new `throwError` path has a `#guard_msgs` negative test asserting its message, and a manifest row whose disposition is `COVERED` by a Tier-A tagged fixture or `UNREACHABLE` for a reason a compiled probe established.
- [ ] Every pre-existing acceptance example passes unchanged — no edit to any existing fixture, assertion or expected message.
- [ ] `lean_verify` on each new public declaration: no `sorry`, no unexpected axiom.
- [ ] No vacuous definition (`:= True`, `:= trivial`, a `noncomputable` `Decidable`-valued declaration) anywhere in the new modules.
- [ ] The unscoped guarded build is warning-free under `--wfail`.

## Artifacts & Outputs

- `FormalSystem/Automation/ProofMode/Frame.lean` — the shared frame-gate outcome type and `frameGate`
- `FormalSystem/Automation/ProofMode/TemporalDense.lean` — `denseGate`, `ldense`
- `FormalSystem/Automation/ProofMode/TemporalRTime.lean` — `realTimeGate`, `lcontinuity`, `luntil gap`, `lsince gap`, `lseparate`
- `FormalSystem/Theorems/ProofMode/TemporalDense.lean` — DN and its past mirror, TM
- `FormalSystem/Theorems/ProofMode/PlusTemporalDense.lean` — DN and its past mirror, TM⁺
- `FormalSystem/Theorems/ProofMode/TemporalRTime.lean` — CO, PU, PS and SEP, TM
- `FormalSystem/Theorems/ProofMode/PlusTemporalRTime.lean` — CO, PU, PS and SEP, TM⁺
- `Tests/BimodalTest/Automation/ProofMode/TemporalDenseTest.lean` — the Dense four-shape acceptance matrix, both languages
- `Tests/BimodalTest/Automation/ProofMode/TemporalRTimeTest.lean` — the RTime four-shape acceptance matrix, both languages
- New rows in `scripts/proof-mode-error-coverage-manifest.txt` and new tagged fixtures in `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`
- `docs/user-guide/proof-mode/temporal-dense.md` — the Dense family guide page
- `docs/user-guide/proof-mode/temporal-rtime.md` — the RTime family guide page
- `docs/user-guide/derivation-proof-mode.md` — two new index entries
- Regenerated: `FormalSystem.lean`, `typst/generated/status.typ`, both ProofMode README inventory blocks, the top-level `README.md` rollup
- `specs/951_proof_mode_dense_and_real_time_rules/summaries/02_dense-real-time-rules-summary.md` at completion

## Rollback/Contingency

Every phase is a separate commit, so the cheapest rollback is `git revert` of the offending
phase commit — which is also the only form safe under the concurrent sibling dispatch on this
shared working tree.

- **A phase's work is uncommitted and must be discarded.** This is the only case needing a
  snapshot first. Follow `context/contracts/recovery.md`'s rollback rung for the exact
  invocation shape, including its out-of-scope override flag; do not emit `git-snapshot.sh` in
  its default reverting form as a routine checkpoint. For an ordinary defensive checkpoint
  before risky work, use the `--no-revert` form instead, which is durable without reverting the
  working tree.
- **The build goes red mid-phase.** Fix forward. Never discard uncommitted changes to reach a
  passing build. If a declaration genuinely cannot be landed as the pinned statement specifies,
  mark the phase `[BLOCKED]` and raise it rather than proving a same-named weaker statement —
  the Challenge block's signatures are part of the contract.
- **A gate goes red for a file outside this task's scope.** Record it with the enumerated
  pre-existing findings and the evidence that each touched file passes individually; that is a
  recorded PASS for the phase, not a blocker, and not grounds to edit an out-of-scope file.
- **The frame-gate refactor cannot keep the three `integerTimeGate` rows resolving.** Revert
  Phase 1's `Temporal.lean` hunk to its original body and have each new family gate call
  `frameGate` while `integerTimeGate` keeps its present implementation; the two new families
  still get the shared policy, and the ZTime rows are untouched. Record the deviation.
- **A sibling's uncommitted `.lean` edit blocks a commit on count drift.** The pre-commit hook's
  own header names that case as the one legitimate `--no-verify` use. Record it in the phase
  notes and leave CI's unbypassable Check 2 as the backstop; never edit a sibling's file to make
  the local counts agree.
