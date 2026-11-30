# Implementation Plan: Task #953

- **Task**: 953 - proof_mode_instances_other_languages
- **Status**: [IMPLEMENTING]
- **Effort**: 14 hours
- **Dependencies**: 952 (`proof_mode_abstract_frontend_interface`, completed), 962 (`proof_mode_deduction_theorems_star_open`, completed)
- **Research Inputs**: specs/953_proof_mode_instances_other_languages/reports/01_proof-mode-language-instances.md
- **Artifacts**: plans/01_proof-mode-language-instances.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `27d549607` (every baseline figure below was measured against this commit)

## Overview

The landed proof-mode interface is fourteen classes, one per operator family and interaction, so
a language's instance is the set of classes for the operators it actually has. This plan executes
`records/proof-mode.md` § M9a's binding layer ruling (moving the TM⁻ deduction theorem out of
`FormalSystem/Metalogic/` so a `Theorems`-sited rule module can reach it), lands a generic
Hilbert-base bridge that supplies the whole Boolean family once for all three non-TM calculi,
instantiates eight of the fourteen classes for TM⁻ and the Boolean family for TM⋆ and TM▷, pins
the result with rule-level acceptance tests, and accounts in the user guide for every one of the
eight `FormalSystem/*Language/` directories — by an instance or by a stated operator-inventory
reason. Done when that accounting is complete and every class TM⁻ does not instantiate has a
named reason recorded.

### Research Integration

The research report is integrated as follows, with its compile-verified findings taken as the
design and its measurements re-derived at plan time (see **Carried figures** below):

- **Recommendation 1** (a generic `HilbertBase` structure supplying ten closed `Boolean` schemata,
  both `ConjElim` fields and `BooleanTransform.orElim` from six base operations) becomes Phase 2.
  The report's `[VERIFIED: PASS]` note records that the bridge plus all thirteen derived
  declarations compiled with zero diagnostics, and that `propK`/`propS` proved unnecessary once
  the deduction theorem is a base field.
- **Recommendations 2 and 3** (TM⁻'s `Boolean`, `BooleanTransform`, `ConjElim`, `Modal`,
  `ModalBoolean`, all nine instances measured `[propext]`) become Phase 3.
- **Recommendation 4** (§ M9a's recorded move, with the mechanical precondition re-checked)
  becomes Phase 1, placed first so every later phase's inventory and count regeneration runs
  against the moved tree.
- **Recommendation 5** (TM⁻'s four missing `Tense` suppliers, `mono` and `bind` per direction)
  becomes Phase 4, together with `Temporal`, `TemporalBoolean` and `TemporalDense`.
- **Recommendation 2's Star/Open half** becomes Phase 5.
- **Recommendation 8** (rule-level acceptance tests in
  `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean`, modelled on
  `Theorems/ProofMode/Instances.lean`'s own `InstanceChecks` section rather than on
  `lstart`/`lintro` scripts) becomes Phase 6.
- **Recommendations 6, 7, 9 and 10** (the structural-absence accounting, the `TemporalAlways`
  deferral, the `Judgment.language` residual, and `PropositionalClosure`'s single instance)
  become Phase 7's guide content.

### Carried figures

Every figure this plan carries from the research report was re-derived at plan time against
starting commit `27d549607`, rather than marked `CARRIED-UNVERIFIED`:

| Carried figure | Source | Re-derivation result |
|---|---|---|
| `Judgment.language`: 106 sites in 10 modules | report Findings | **CONFIRMED exactly.** `grep -rEn "\.language([^N]|$)"` over `FormalSystem/Automation/ProofMode/*.lean` gives 106 across 10 files, matching the report's per-file split. A naive `\.language` grep gives 111 across 12 because it also matches `.languageName`; `Close.lean`'s single hit and `Modal.lean`'s two are all `judgment.languageName`, the language-free accessor, which confirms the report's separate claim that sibling 966's `Close.lean` carries no `.language` site |
| Eight `FormalSystem/*Language/` directories, four with a calculus | report accounting table | **CONFIRMED.** `ls -d FormalSystem/*Language/` gives eight; `grep -rn "^inductive .*DerivationTree"` gives `PlusDerivationTree`, `OpenDerivationTree`, `MinusLanguage.DerivationTree` and `StarDerivationTree` inside the glob, TM's in `FormalSystem/ProofSystem/Derivation.lean`, and `DetDerivationTree` at `FormalSystem/Metalogic/Deterministic/System.lean:107` |
| `MinusFormula` defines `always` but no `sometimes` | report rec 7 | **CONFIRMED.** `MinusFormula.always` at `FormalSystem/MinusLanguage/Formula.lean:140`; no `sometimes` definition in that file |
| `docs/theorem-index.md` rows 672-675 name the old `MinusDeduction.lean` path, `pinned:C14` | report Risks | **CONFIRMED.** All four rows carry the old path in their source-path column and the `pinned:C14` marker |
| Both moving files import layer 0 only; all importers are at layer 3 | report Findings, § M9a | **CONFIRMED.** `MinusDeduction.lean`'s only import is `FormalSystem.MinusLanguage.Derivation`; `MinusTemporalDerived.lean`'s only import is `MinusDeduction.lean`; the `.lean` importers are `FormalSystem.lean` (the mk_all root), `FormalSystem/Metalogic/Conservativity.lean` (a sibling aggregator) and `MinusMCS.lean` |
| "TM⁻ is reachable as a full instance of seven classes" | report Executive Summary | **CORRECTED to eight.** The report's own next sentence names five compile-verified classes (`Boolean`, `BooleanTransform`, `ConjElim`, `Modal`, `ModalBoolean`) and three feasible ones (`Temporal`, `TemporalBoolean`, `TemporalDense`), and its per-class accounting table marks all eight reachable — so "seven" is an internal slip in the summary line, not a different count. This plan uses **eight of fourteen**, leaving six classes with a named reason: `TemporalAlways`, `ModalTemporalBoolean`, `TemporalDiscrete`, `TemporalRealTime`, `TemporalLinear`, `PropositionalClosure` |
| The nine Boolean-family instances and `minusSubstContext` measure `[propext]` | report rec 1-2 | **NOT re-derived** (the probe modules are not in the tree yet; re-measuring would mean re-writing them). Phase 6 makes this an asserted `#guard_msgs` pin rather than a carried claim, so the figure is confirmed by the deliverable instead of by this plan |

### Prior Plan Reference

No prior plan. This is the task's first plan round (`next_artifact_number` was 2, i.e. artifact
round 1).

### Roadmap Alignment

`specs/ROADMAP.md` was not passed to this dispatch (`roadmap_path` absent, `roadmap_flag` absent),
so no roadmap consultation was performed and no roadmap phases are added. The record's own
milestone placement — M9a in `records/proof-mode.md`, lane "Rule theory" — is read directly from
that record and is what Phase 1's ruling comes from.

## Goals & Non-Goals

- **Goals**:
  - `minusSubstContext` -- context substitution for TM⁻, the `Boolean.substContext` supplier.
  - `minusFutureMono`, `minusFutureBind` -- the two closed `Tense` schemata TM⁻'s future
    direction has no ready declaration for.
  - `minusPastMono`, `minusPastBind` -- the same two for the past direction.
- **Non-Goals**:
  - The `Judgment.language` deletion. 106 sites across 10 elaborator modules, 14 of them
    requiring `FormalSystem/Tactic/` helper signatures to re-type from `Language` to a
    formula-type `Expr`. Neither `FormalSystem/Automation/ProofMode/` nor `FormalSystem/Tactic/`
    is in this record's scope; a follow-up is proposed in Phase 7 instead.
  - Tactic-level (`lstart`/`lintro`) support for TM⁻. It waits on the line above: a TM⁻ goal
    passes `judgment?` structurally but is reported as TM by every one of those 106 sites.
  - TM⁻'s `TemporalAlways` and `ModalTemporalBoolean`. `MinusFormula` has no `sometimes`
    definition, and ten of `Always`'s eleven proof fields are classical at TM;
    `ModalTemporalBoolean` is gated on them through `Crossing.intoAlways`.
  - `MinusFormula.sometimes` itself. Adding the operator without the eleven `Always` suppliers
    would create a defined operator no rule can reach.
  - TM⋆'s and TM▷'s `Modal`, `Stability`, `Temporal`, `TemporalBoolean` and frame-class
    instances. Feasible per the research, but out of scope here; a follow-up is proposed.
  - Re-proving any Star or Open metatheory. The deduction theorems, context substitution and
    generalized K rules are cited from the landed declarations named in
    `FormalSystem/StarLanguage/StarDeduction.lean` and `FormalSystem/OpenLanguage/OpenDeduction.lean`.
  - A second `PropositionalClosure` instance. Its field asserts a reflective `PropForm` transfer
    that exists only for TM; instance absence is `lclose`'s designed refusal mechanism.
  - Any new `throwError` path. This record's deliverables are rule-level and add no elaborator
    diagnostic, so the task description's negative-test obligation (`#guard_msgs` per new
    `throwError`) has no applicable site. Phase 6 states this explicitly rather than leaving it
    silent.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The `.githooks/pre-commit` hook refuses any commit staging a `.lean` path while `typst/generated/status.typ` has drifted | H | **Certain** | Measured green at the starting commit (`typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`). Every phase that stages a `.lean` file runs `bash scripts/typst-sync-check.sh --counts-only` and, on drift, `--fix`, and declares `typst/generated/status.typ` in its own `Files to modify`. Not deferrable to a reconciliation phase: this surface is commit-blocking |
| `check-metalogic-cycles.sh` asserts the upward import set EQUALS a 10-line allowlist and fails on surplus as well as deficit | H | M | Measured green at the starting commit (exit 0, "upward import set is exactly the recorded 10 line(s)"). The move's destination modules import layer 0 only (`FormalSystem.MinusLanguage.Derivation`), so no new upward edge arises; assertion A is also unaffected, since neither moving file contributes a `Metalogic/` directory-level edge. Phase 1 runs the gate and treats a surplus line as a finding about the move |
| Moving two files out of `Metalogic/Conservativity/` breaks a path citation in nine non-specs files | M | **Certain** | Enumerated at plan time and declared in Phase 1's `Files to modify`. `check-module-invariants.sh` C4 (imports resolve), C5/C12 (markdown source paths), C13 (relative markdown links), C20 (`file.lean:NNN` citations) and C32 (relative links inside `.lean` comments) catch every class of miss; Phase 1 runs the gate |
| The C14 axiom baseline pins `boxGlobalFuture`, `boxGlobalPast`, `notBoxGlobalFuture` and `notBoxGlobalPast` at `[propext]` under fully-qualified names | H | M | **The namespace is deliberately not changed** (see `## Decisions`). The baseline inside `scripts/check-module-invariants.sh` names declarations, not paths, and its probe imports the root `FormalSystem` module, so a namespace-preserving move needs no baseline edit. Phase 1 verifies C14 PASS rather than assuming it |
| `C33` asserts `FormalSystem.lean` is byte-for-byte what `lake exe mk_all --lib FormalSystem` generates | M | **Certain** | Every phase that adds, removes or moves a file under `FormalSystem/` runs `lake exe mk_all --lib FormalSystem` as a named step and declares `FormalSystem.lean` |
| `INV` fails on a stale generated inventory block. Seven blocks cover directories this plan changes | M | **Certain** | Each phase runs `bash scripts/check-module-invariants.sh --emit-inventory` then `--emit-inventory --check`, declares the READMEs it expects to change, and stages only what `git status --short` shows as actually rewritten. Not commit-blocking, so a late reconciliation is permitted — but cheap enough to do in place |
| C26 flags any live `def`/`abbrev` whose last name component carries a non-trailing underscore; `theorem` is exempt, which misleads by analogy from this repository's snake_case theorem names | M | M | Every new `def` in this plan is lowerCamelCase, matching `MinusLanguage/AxiomDischarge.lean`'s `dischargePropK`/`dischargeModalT`. The research's probes are **not** promoted verbatim: the research recorded its own probe naming (`abbrev MinusD`) and any snake_case probe `def` is renamed on arrival |
| `Tense.mono`/`Tense.bind` state their schemata through `HasImp.imp`, while the pinned Challenge signatures state them through `MinusFormula.imp` | M | M | `instance : HasImp MinusFormula := ⟨MinusFormula.imp⟩`, so the two are definitionally equal and the pinned statements elaborated standalone at the starting commit. If instance supply nevertheless needs a bridging step, use a **named `rfl` lemma**, never an inline `show`: `show` is linted here and CI builds with `--wfail`, so a lint warning is a CI failure |
| `C5`'s module-path regex cannot distinguish a declaration or namespace name from a module path | M | M | `FormalSystem/Theorems/ProofMode/Instances/README.md:27` already fails C5 on `FormalSystem.PlusLanguage.ProofMode` — one of the five recorded baseline findings. Phase 7 pre-authorizes the companion entries in `scripts/module-invariants-allowlist.txt` for that name and for the `MinusLanguage`/`StarLanguage`/`OpenLanguage` siblings it adds, and declares that file in its own scope |
| The `AxiomAuditTest` tripwire pins per-family scripts at `[propext]` on the narrow side of the deduction-theorem boundary; its own docstring warns that widening a row deletes the evidence | M | L | No new field is added to any interface class and no existing rule's resolved instance gains a supplier, so no existing row should move. Phases 3-6 re-run the audit test; a newly classical row is reported as a finding about the change, never repaired by widening the row |
| `longFile`'s 1500-line ceiling, with an acceptance window of exactly `{candidate - 100, candidate}` | L | L | Measured at plan time: no file this plan touches carries a `set_option linter.style.longFile` baseline, and the largest is `Instances/TM.lean` at 941 lines, which this plan does not edit. `Instances/Minus.lean` is a new file; if it approaches 1300 lines the implementer splits the Temporal half into a sibling module rather than declaring a baseline |
| `unusedArguments` from the batch env-linter, raised by a Challenge-pinned hypothesis the proof body does not read | L | L | Checked at plan time against the pinned block: `minusSubstContext` reads both `d` and `hs`, and each of the four `Tense` suppliers reads both `A` and `B` in its own statement. No pinned-but-unread hypothesis exists, so no ledger row is pre-authorized and `scripts/nolints.json` is deliberately absent from every phase's scope |
| Sibling concurrency on one shared working tree | M | M | 966 holds `FormalSystem/Automation/ProofMode/Close.lean`, `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` and `docs/user-guide/proof-mode/closing.md`; 968 holds `typst/BimodalReference.typ`, `typst/SYNC-MAP.md`, `typst/chapters/README.md` and `typst/chapters/p4-proof-mode.typ`. This plan's only `typst/` path is `typst/generated/status.typ`, which neither declares, so no path overlaps. Re-read before edit, stage an explicit file list (never a directory or glob), route every `lake` call through `bash .claude/scripts/lake-build-guard.sh`, and never run `git-snapshot.sh` in its reverting default mode. A build failure in a file outside this plan's scope may be a sibling's in-flight edit; check `git log` before treating it as a regression, and report a foreign commit or modification rather than dismissing it |
| A `--fix` or `--emit-inventory` run rewrites a file outside this plan's declared scope | M | L | Every phase runs `git status --short` before staging and stages only the files its own `Files to modify` block lists. Anything else is reported, not staged |

## Decisions

- **The moved modules keep their `FormalSystem.Metalogic.Conservativity` namespace.** § M9a's
  ruling is about layer and file location; it says nothing about naming, and no mechanical
  invariant in `check-module-invariants.sh` (C1-C37) requires a namespace to track its directory —
  `Instances/Plus.lean` already carries a second `FormalSystem.PlusLanguage.ProofMode` block as
  documented precedent. Preserving the namespace keeps the C14 axiom baseline's four
  fully-qualified names valid without editing a gate script, keeps `docs/theorem-index.md`'s
  declaration-name column valid (only the source-path column changes), and avoids disambiguating
  the 61 qualified `Conservativity.<name>` references in `.lean` files to find which belong to the
  two moving files. Phase 1's module docstrings state the layer the file now sits at, so the
  mismatch between path and namespace is recorded rather than left to be rediscovered.
- **The acceptance tests are rule-level, not tactic scripts.** This follows the declared file
  scope (which names a test file and no elaborator module) and the `Judgment.language` residual:
  a tactic script at TM⁻ would be reported as TM by every one of those 106 sites. The model is
  `Theorems/ProofMode/Instances.lean`'s own `InstanceChecks` section, which already demonstrates
  TM and TM⁺ by applying one generic declaration at both calculi with the target context explicit.
- **The bridge is a plain `structure`, not a class.** Adopted from the research's own decision: a
  class would become a synthesis candidate wherever `Boolean` is wanted and would hand its
  `deduction` field's cost to every Boolean rule — the measured defect `BooleanTransform` and
  `ConjElim` were split out to avoid. A structure value named explicitly in each instance module
  keeps the cost where it is used.
- **The Challenge Statements block pins five identifiers, not every new declaration.** A
  class-instance declaration has no room for a weaker same-named restatement — it either
  typechecks against the landed class or it does not — so pinning `instance : Boolean MinusD`
  adds no guarantee the class itself does not already give. The bridge's thirteen derived
  declarations are likewise excluded, because their shape is an implementation choice this plan
  should not freeze (the research already dropped `propK`/`propS` once `deduction` became a base
  field). What remains genuinely free, and therefore pinned, is the five statements TM⁻ has no
  ready declaration for.
- **TM⁻ is the first instance of eight classes, not of all fourteen.** The record's own framing —
  a language's instance is the set of classes for the operators it has — makes a partial set the
  correct deliverable, with a named reason per omission.
- **Star and Open are settled by landing their Boolean family, not by deferring them wholesale.**
  The dispatch permits settling them by citing M9b's theorems or its written obstruction. Since
  those theorems make the Boolean-family instances a short consequence of the bridge, landing them
  makes the accounting a fact rather than a forecast; their `Modal`/`Temporal` halves are left to a
  follow-up, which keeps the Open half behind the standing L▷ demotion ruling.
- **The follow-ups are proposed, not created.** This plan records three proposed follow-up records
  in Phase 7 and in `## Artifacts & Outputs`; filing them is `/spawn`'s or the user's call, not an
  implementation step.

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

Phases within the same wave can execute in parallel. This plan is fully sequential by design:
every Lean-editing phase regenerates the same four shared surfaces (`FormalSystem.lean`,
`typst/generated/status.typ`, the top-level `README.md` totals block and
`FormalSystem/Theorems/README.md`), and Phases 3-5 additionally share
`FormalSystem/Theorems/ProofMode/Instances.lean` and its README, so shared file territory
serializes them rather than separating them.

### Phase 1: Execute § M9a's recorded move [COMPLETED]

**Goal**: `MinusDeduction.lean` and `MinusTemporalDerived.lean` sit under `FormalSystem/Theorems/`
with every import and path citation updated, so a `Theorems`-sited TM⁻ rule module can reach the
deduction theorem without `Theorems` importing `Metalogic`.

**Tasks**:
- [x] Re-read each file below immediately before editing it (sibling tasks share this tree).
- [x] `git mv FormalSystem/Metalogic/Conservativity/MinusDeduction.lean FormalSystem/Theorems/MinusDeduction.lean`
      and the same for `MinusTemporalDerived.lean`. Leave both `namespace
      FormalSystem.Metalogic.Conservativity` blocks exactly as they are (see `## Decisions`), and
      add one sentence to each module docstring recording that the file sits at layer 2 under
      `Theorems/` while keeping its original namespace, and why.
- [x] Rewrite `FormalSystem/Theorems/MinusTemporalDerived.lean`'s own import line to
      `import FormalSystem.Theorems.MinusDeduction`.
- [x] Remove the two `import FormalSystem.Metalogic.Conservativity.{MinusDeduction,MinusTemporalDerived}`
      lines from `FormalSystem/Metalogic/Conservativity.lean`, and update its three prose path
      citations (near its `Conservativity/MinusDeduction.lean` and
      `Conservativity/MinusTemporalDerived.lean` mentions).
- [x] Rewrite `FormalSystem/Metalogic/Conservativity/MinusMCS.lean`'s
      `import FormalSystem.Metalogic.Conservativity.MinusTemporalDerived` to the new path, and
      update its three prose citations.
- [x] Update the prose path citations in
      `FormalSystem/Metalogic/Conservativity/MinusCanonicalFrame.lean`,
      `FormalSystem/Metalogic/Conservativity/FragmentAxiomatization.lean`,
      `FormalSystem/OpenLanguage/OpenDeduction.lean` and
      `FormalSystem/StarLanguage/StarDeduction.lean`.
- [x] Update the source-path column of `docs/theorem-index.md` rows 672-675 (the four
      `□`-globality rows) to the new path. Leave the declaration-name column and the
      `pinned:C14` marker untouched.
- [x] Update `records/proof-mode.md` § M9a's citation of the old path to the new one.
- [x] Run `lake exe mk_all --lib FormalSystem` to regenerate `FormalSystem.lean` (C33 asserts it
      byte-for-byte).
- [x] Build: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then
      `--emit-inventory --check`, then `git status --short` to see which READMEs were actually
      rewritten.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --counts-only`; on drift run
      `--fix` and stage `typst/generated/status.typ`. This is the last step before the commit —
      `--fix` reads `#print axioms` and needs a successful build first.
- [x] `git status --short` and `git diff --staged` before committing; stage only the explicit file
      list below, never a directory or a glob.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that exactly the eighteen paths listed below are touched —
two move sources, two move destinations, seven in-tree citation or import sites, three generated
or regenerated surfaces, `docs/theorem-index.md`, `records/proof-mode.md`, and the two README
inventory blocks — and that `FormalSystem.lean` changes by exactly two import lines (two removed
at the `Metalogic.Conservativity.*` positions, two added at the `Theorems.*` positions, net zero).
The nine-citation-site figure is this plan's own plan-time measurement
(`grep -rn "Conservativity/MinusDeduction\.lean\|Conservativity/MinusTemporalDerived\.lean\|Conservativity\.MinusDeduction\|Conservativity\.MinusTemporalDerived"`
excluding `specs/` and `.claude/`, which returned 43 hits across 11 non-specs files, of which 9
are `.lean`/`.md` sites outside the moved pair itself). Confirm by re-running that grep after the
move and expecting zero remaining hits on the old paths outside `specs/`; if `--emit-inventory`
or `--fix` rewrote anything not listed below, report it rather than staging it.

**Tier Justification**: `full` is declared for a non-final phase because the cross-cutting
surface here is the whole `FormalSystem` import closure, which no cheaper tier reaches:
`lake exe mk_all --lib FormalSystem` rewrites the library root every module in the package
resolves through, the move relocates two modules between layer 3 and layer 2 under
`check-metalogic-cycles.sh`'s equality-asserting assertions A and B, and the C14 axiom baseline
inside `scripts/check-module-invariants.sh` pins four of the moved declarations by fully
qualified name through a probe that imports that regenerated root. An `interface` build of the
three enumerated importers would elaborate none of those three surfaces.

**Files to modify**:
- `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` - move source, deleted by `git mv`
- `FormalSystem/Theorems/MinusDeduction.lean` - move destination; namespace unchanged, docstring gains the layer note
- `FormalSystem/Metalogic/Conservativity/MinusTemporalDerived.lean` - move source, deleted by `git mv`
- `FormalSystem/Theorems/MinusTemporalDerived.lean` - move destination; its own import line rewritten
- `FormalSystem/Metalogic/Conservativity.lean` - two imports removed, three prose citations updated
- `FormalSystem/Metalogic/Conservativity/MinusMCS.lean` - import path and three prose citations updated
- `FormalSystem/Metalogic/Conservativity/MinusCanonicalFrame.lean` - one prose citation updated
- `FormalSystem/Metalogic/Conservativity/FragmentAxiomatization.lean` - one prose citation updated
- `FormalSystem/Metalogic/Conservativity/README.md` - generated inventory loses two rows; prose updated
- `FormalSystem/OpenLanguage/OpenDeduction.lean` - two prose citations updated
- `FormalSystem/StarLanguage/StarDeduction.lean` - two prose citations updated
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `docs/theorem-index.md` - rows 672-675 source-path column
- `records/proof-mode.md` - § M9a path citation
- `FormalSystem/Theorems/README.md` - generated inventory gains two rows
- `FormalSystem/Metalogic/README.md` - generated inventory blocks: Conservativity subdirectory file and line counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0.
- `bash scripts/check-metalogic-cycles.sh` exits 0, with all three assertions PASS and the upward
  import set still exactly the recorded 10 lines. Absolute criterion: this gate was measured
  **green (exit 0)** at starting commit `27d549607`.
- `bash scripts/check-module-invariants.sh`, read **per check** rather than by exit code. This
  gate was measured at starting commit `27d549607` as **exit 1 with exactly one FAIL**:
  `C5 5 unresolved module path(s) in non-specs markdown` (`BimodalLib/INDEX.md:320`, `:329`,
  `:334`; `FormalSystem/Theorems/ProofMode/Instances/README.md:27`;
  `docs/development/proof-mode-adequacy-perpetuity.md:309`), with two informational `TODO C20`
  lines (10 recorded declaration-span mismatches, 1 stale residual-baseline row) and every other
  check PASS. The criterion is therefore: **INV, C4, C12, C13, C14, C15, C20 tier 1, C26, C32 and
  C33 PASS; C5 baseline-unchanged at 5 findings, with none of the five naming a file this phase
  touched.**
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`. Absolute criterion:
  measured **green** at the starting commit.
- `grep -rn "Conservativity/MinusDeduction\.lean\|Conservativity\.MinusDeduction"` over the tree,
  excluding `specs/`, returns zero hits.
- `#print axioms FormalSystem.Metalogic.Conservativity.boxGlobalFuture` still reports `[propext]`
  (covered by C14's PASS line above; the probe imports the root `FormalSystem` module, so the
  namespace-preserving move needs no baseline edit).

---

### Phase 2: Generic Hilbert-base bridge [COMPLETED]

**Goal**: One `HilbertBase` structure over six base operations, with the ten closed `Boolean`
schemata, both `ConjElim` fields and `BooleanTransform.orElim` derived once over it, so no calculus
re-proves a closed propositional schema.

**Tasks**:
- [x] Re-read each file below immediately before editing it.
- [x] Create `FormalSystem/Theorems/ProofMode/HilbertBase.lean`: a plain `structure HilbertBase`
      (not a class — see `## Decisions`) whose six fields are `assumption`, `mp`, `weakening`,
      `exFalso`, `peirce` and the calculus's own `deduction`.
- [x] Derive the thirteen declarations over it: the ten closed `Boolean` schemata, both `ConjElim` *(deviation: altered — the live classes have EIGHT non-structural `Boolean` fields, not ten, so the bridge derives 8 + 2 `ConjElim` + 1 `orElim` = 11 schemata plus the two conveniences `assumptionHead`/`thmIn` = 13 declarations. The plan's "ten schemata" is a carried research figure; `## Decisions` deliberately left the bridge's shape unpinned.)*
      fields (the `lceImp`/`rceImp` shapes), and `BooleanTransform.orElim`. Name every `def` in
      lowerCamelCase; do not promote a probe's snake_case name verbatim (C26 flags a non-trailing
      underscore in a `def`/`abbrev` name and exempts `theorem`, which misleads by analogy).
- [x] Add `import FormalSystem.Theorems.ProofMode.HilbertBase` to
      `FormalSystem/Theorems/ProofMode.lean`. Make this the last source edit of the phase.
- [x] Run `lake exe mk_all --lib FormalSystem` (a file was added).
- [x] Build: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`,
      then a full `build` before the commit.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then
      `--emit-inventory --check`; add the new module's row and description to
      `FormalSystem/Theorems/ProofMode/README.md`'s hand-maintained `## Module inventory` section
      as well as letting the generated block regenerate.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --counts-only`; on drift run
      `--fix` and stage `typst/generated/status.typ`.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that exactly one new module is added and that its only
externally visible effect is one additive `import` line in `FormalSystem/Theorems/ProofMode.lean`
plus one additive line in `FormalSystem.lean` — seven paths in total. Confirm by `git status
--short` before staging and by checking that `FormalSystem.lean`'s diff is exactly one added
import line; if the bridge turned out to need an import no existing `Theorems/ProofMode` module
already has, report the new edge and re-run `bash scripts/check-metalogic-cycles.sh` before
proceeding, since its assertion B fails on surplus as well as deficit.

**Tier Justification**: the new module is an import leaf whose whole blast radius is the
`Theorems/ProofMode` aggregator, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates that aggregator together with the new module, with
`bash scripts/check-module-invariants.sh --emit-inventory --check` and
`bash scripts/typst-sync-check.sh --counts-only` covering the two generated surfaces a new `.lean`
file moves.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/HilbertBase.lean` - new module: the `HilbertBase` structure and the thirteen declarations derived over it
- `FormalSystem/Theorems/ProofMode.lean` - one additive import line
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory gains a row; hand-maintained module inventory gains its description
- `FormalSystem/Theorems/README.md` - generated inventory: `ProofMode` subdirectory counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on the new module. CI builds with `--wfail`, so a lint warning is a failure, not a
  note: treat any warning on the new module as red.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports
  `PASS INV every generated inventory block is current, every hand-maintained one is exhaustive`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0` (absolute criterion:
  measured green at starting commit `27d549607`).
- `bash scripts/check-metalogic-cycles.sh` exits 0 (absolute criterion: measured green at the
  starting commit).

---

### Phase 3: TM⁻'s Boolean family and Modal bundle [COMPLETED]

**Goal**: TM⁻ instantiates `Boolean`, `BooleanTransform`, `ConjElim`, `Modal` and `ModalBoolean`,
with `minusSubstContext` and `minusBoxNecessity` as its own field suppliers and the closed
schemata coming from the Phase 2 bridge.

**Tasks**:
- [x] Re-read each file below immediately before editing it.
- [x] Create `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` in namespace
      `FormalSystem.MinusLanguage.ProofMode` for TM⁻'s own field suppliers, with a
      `FormalSystem.Theorems.ProofMode` block for the instances — the layout
      `Instances/Plus.lean` already uses. Resolve the measured `Ambiguous term` hazard by fully
      qualifying `FormalSystem.MinusLanguage.Context` and `FormalSystem.MinusLanguage.DerivationTree`
      (they collide with `FormalSystem.Syntax.Context` and
      `FormalSystem.ProofSystem.DerivationTree`, which `Boolean.lean`'s header opens), or by a
      module-local `abbrev` for the derivation family.
- [x] Declare `minusSubstContext` by structural recursion, transcribing `starSubstContext` arm for
      arm. Its statement is pinned under `## Lean Challenge Statements`.
- [x] Declare the TM⁻ `HilbertBase` value, with `deduction := minusDeductionTheorem` (now at
      `FormalSystem/Theorems/MinusDeduction.lean`).
- [x] Declare `instance : Boolean …`, `instance : BooleanTransform …` (`orElim` from the bridge)
      and `instance : ConjElim …` (both fields from the bridge).
- [x] Declare `minusBoxNecessity` with `four := boxImpBoxBox` and
      `five := notBoxImpBoxNotBox (MinusFormula.neg A)`. TM⁻'s own `Axiom.modal_5` is the
      5-collapse shape `◇□φ → □φ` and does **not** fill `Necessity.five`, which wants
      `⊢ dualOf box A → box (dualOf box A)`.
- [x] Declare `instance : Modal …` with `stability := none`, and `instance : ModalBoolean …`
      (no fields).
- [x] Add `import FormalSystem.Theorems.ProofMode.Instances.Minus` to
      `FormalSystem/Theorems/ProofMode/Instances.lean`. Make this the last source edit.
- [x] Run `lake exe mk_all --lib FormalSystem`, then build, then `--emit-inventory`, then
      `typst-sync-check.sh --counts-only` / `--fix`, in that order.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts one new module plus one additive import line, and that
the five instances it declares reach `[propext]` and nothing more. The axiom claim is carried from
the research report's recommendation 2 (`instBooleanMinus`, `instBooleanTransformMinus`,
`instConjElimMinus` and `minusSubstContext` each measured `[propext]` in its probe); confirm it
here with `#print axioms` on each of the five instances rather than trusting the carried figure,
and report a wider set as a finding about this instance rather than as a stale expectation.

**Tier Justification**: the module's only externally visible effect is one additive import line in
`FormalSystem/Theorems/ProofMode/Instances.lean`, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates that aggregator together with every module importing it, which is the whole blast
radius; `assert_not_exists FormalSystem.Metalogic.completeness_base …` in that aggregator is the
specific check that the Phase 1 move did not drag a Metalogic result into `Theorems`.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` - new module: `minusSubstContext`, the TM⁻ `HilbertBase` value, `minusBoxNecessity`, and the `Boolean`/`BooleanTransform`/`ConjElim`/`Modal`/`ModalBoolean` instances
- `FormalSystem/Theorems/ProofMode/Instances.lean` - one additive import line
- `FormalSystem/Theorems/ProofMode/Instances/README.md` - generated inventory gains a row; prose gains TM⁻'s field-supplier entry
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory: `Instances` subdirectory counts
- `FormalSystem/Theorems/README.md` - generated inventory: `ProofMode` subdirectory counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on the new module.
- `#print axioms` on each of the five instances and on `minusSubstContext` reports `[propext]`.
- `example : Modal.stability (D := …) = none := rfl` closes, and
  `Boolean.languageName … = "TM⁻"` closes by `rfl`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` still passes with every pinned row
  unchanged.

---

### Phase 4: TM⁻'s Temporal family [COMPLETED]

**Goal**: TM⁻ instantiates `Temporal`, `TemporalBoolean` and `TemporalDense`, with the four
`Tense` schemata it has no ready declaration for derived once each, and
`strictFuture`/`strictPast := none`.

**Tasks**:
- [x] Re-read `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` immediately before editing.
- [x] Derive the four missing `Tense` field suppliers, one per field, per
      `Instances/README.md`'s rule that a field whose calculus has no ready declaration is derived
      there once per field: `minusFutureMono`, `minusFutureBind`, `minusPastMono`,
      `minusPastBind`. All four statements are pinned under `## Lean Challenge Statements`.
      `MinusTemporalDerived.lean` has `gMono`/`hMono`/`fMono`/`pMono` in *rule* form
      (`⊢ φ→ψ ⟹ ⊢ Gφ→Gψ`) and `fFOfF` for `F`-transitivity, but no closed schema of the shapes
      `Tense.mono`/`Tense.bind` require.
- [x] Assemble the two `Tense` bundles from the existing suppliers — `temporal_necessitation`,
      `temp_k`, `temp_4`, `hK`, `h4`, `pastNecessitation` — plus the four new fields, and the
      `Reflection` bundle from `reflectTime` / `time_reflection` / `reflectTime_involution`.
- [x] Declare `instance : Temporal …` with `strictFuture := none` and `strictPast := none`.
- [x] Declare `instance : TemporalBoolean …` with `Connect.toPastEv := tcFuture` and
      `toFutureEv := tcPast` (both already exist verbatim).
- [x] Declare `instance : TemporalDense …` from `Axiom.dn` (`.Dense`-gated) for the future half
      and its time-reflection image for the past.
- [x] *(deviation: skipped — no bridging step was needed. `Sig.neg`/`Sig.and` at `MinusFormula` are definitionally `MinusFormula.neg`/`.and` and `HasImp.imp` is the `MinusFormula.imp` projection, so every supplier went through unchanged; no named `rfl` lemma and no `show` appears anywhere in the module.)* If a field will not accept a supplier because the class states its schema through
      `HasImp.imp` while the supplier is stated through `MinusFormula.imp`, introduce a **named
      `rfl` lemma**; do not use an inline `show` (it is linted here and CI builds with `--wfail`).
- [x] Build, then `--emit-inventory`, then `typst-sync-check.sh --counts-only` / `--fix`.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts that exactly four new field derivations are needed —
`mono` and `bind` per direction — and no more, and that no file beyond
`Instances/Minus.lean` and the five regenerated surfaces below is touched. The
four-field figure is carried from the research report's recommendation 5, whose grounds are a
grep of `MinusTemporalDerived.lean` rather than a compiled gate. Confirm by elaborating each
`Tense` bundle and reading which fields Lean reports as unfilled; if a fifth field also has no
ready declaration, derive it here and report the widening rather than silently extending the
phase. No file is added, so `lake exe mk_all` is deliberately **not** a step of this phase.

**Tier Justification**: the edit is confined to `Instances/Minus.lean`, adding no externally
visible signature — the three instances are new synthesis candidates resolved off a goal's own
type, and `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.Instances.Minus`
is the single-module build that covers it, with `bash scripts/typst-sync-check.sh --counts-only`
covering the line-count surface the edit moves.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` - the four `Tense` field derivations and the `Temporal`/`TemporalBoolean`/`TemporalDense` instances
- `FormalSystem/Theorems/ProofMode/Instances/README.md` - generated inventory: the module's line count
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory: `Instances` subdirectory counts
- `FormalSystem/Theorems/README.md` - generated inventory: `ProofMode` subdirectory counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on the module.
- `#print axioms` on the three new instances and the four new field suppliers reports `[propext]`.
- `example : (Temporal.strictFuture (D := …)) = none := rfl` and the past equivalent both close.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `AxiomAuditTest.lean` still passes with every pinned row unchanged.

---

### Phase 5: TM⋆ and TM▷ Boolean-family instances [COMPLETED]

**Goal**: TM⋆ and TM▷ each instantiate `Boolean`, `BooleanTransform` and `ConjElim` through the
Phase 2 bridge, so their accounting in Phase 7 is a fact about landed instances rather than a
forecast.

**Tasks**:
- [x] Re-read each file below immediately before editing it.
- [x] Create `FormalSystem/Theorems/ProofMode/Instances/Star.lean`: the TM⋆ `HilbertBase` value
      with `deduction := starDeductionTheorem` and `substContext := starSubstContext`, then the
      three instances. Cite M9b's landed declarations; prove no Star metatheory here.
- [x] Create `FormalSystem/Theorems/ProofMode/Instances/Open.lean`: the same shape over
      `openDeductionTheorem` and `openSubstContext`.
- [x] Add both import lines to `FormalSystem/Theorems/ProofMode/Instances.lean`. Make this the
      last source edit.
- [x] Run `lake exe mk_all --lib FormalSystem`, then build, then `--emit-inventory`, then
      `typst-sync-check.sh --counts-only` / `--fix`.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts two new modules and two additive import lines, and that
each of the six instances reaches `[propext]`. The axiom figure is carried from the research
report's recommendation 2 (`instBooleanStar`, `instBooleanTransformStar`, `instConjElimStar`,
`instBooleanOpen`, `instBooleanTransformOpen`, `instConjElimOpen` each measured `[propext]` via
`lake env lean` on a probe file). Confirm with `#print axioms` here; a wider set is a finding
about the instance, not a stale expectation. Also confirm that neither new module needs an import
that creates a new upward edge — `bash scripts/check-metalogic-cycles.sh`'s assertion B fails on
surplus as well as deficit.

**Tier Justification**: each module's only externally visible effect is one additive import line in
`FormalSystem/Theorems/ProofMode/Instances.lean`, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates that aggregator together with both new modules and every module importing it, which is
the whole blast radius.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/Star.lean` - new module: TM⋆'s `HilbertBase` value and its `Boolean`/`BooleanTransform`/`ConjElim` instances
- `FormalSystem/Theorems/ProofMode/Instances/Open.lean` - new module: TM▷'s `HilbertBase` value and its `Boolean`/`BooleanTransform`/`ConjElim` instances
- `FormalSystem/Theorems/ProofMode/Instances.lean` - two additive import lines
- `FormalSystem/Theorems/ProofMode/Instances/README.md` - generated inventory gains two rows; prose gains both entries
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory: `Instances` subdirectory counts
- `FormalSystem/Theorems/README.md` - generated inventory: `ProofMode` subdirectory counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on both new modules.
- `#print axioms` on each of the six instances reports `[propext]`.
- `Boolean.languageName … = "TM⋆"` and the TM▷ equivalent both close by `rfl`.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with the upward import set still exactly the
  recorded 10 lines (absolute criterion: measured green at starting commit `27d549607`).
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 6: Rule-level acceptance tests [COMPLETED]

**Goal**: One new acceptance-test file asserts that every instance landed above is real rather
than nominal — a generic declaration applied at TM⁻, TM⋆ and TM▷ with no rule restated — and pins
each new instance's axiom set.

**Tasks**:
- [x] Re-read each file below immediately before editing it.
- [x] Create `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean`, modelled on
      `FormalSystem/Theorems/ProofMode/Instances.lean`'s `InstanceChecks` section: apply
      `Boolean.conjElimL (Γ := Γ) d` and `Boolean.cutIn (Γ := Γ) hA d` at TM⁻, TM⋆ and TM▷ with
      the target context explicit and no rule restated.
- [x] Add the self-naming checks: `Boolean.languageName … = "TM⁻"` by `rfl`, and the TM⋆ and TM▷
      equivalents.
- [x] Add the absence checks that are the interface's refusal mechanism, each by `rfl`:
      `Modal.stability (D := MinusD) = none`, `Temporal.strictFuture (D := MinusD) = none`,
      `Temporal.strictPast (D := MinusD) = none`.
- [x] Add `#guard_msgs`-pinned `#print axioms` rows for the new instances, in the shape
      `AxiomAuditTest.lean` already uses. Pin them at `[propext]` — the narrow side of the
      deduction-theorem boundary — and treat a newly classical row as a finding about the
      instance, never as a stale expectation to widen.
- [x] Add one scoped `Tense` application per direction at TM⁻, exercising the four new field
      suppliers through a generic rule rather than restating them.
- [x] Add `import BimodalTest.Automation.ProofMode.InstancesTest` to
      `Tests/BimodalTest/Automation/ProofModeTest.lean` (the import-only aggregator).
- [x] Add the file's row to `Tests/BimodalTest/Automation/README.md`'s hand-maintained
      `## Contents` table — INV asserts a hand-maintained inventory is exhaustive.
- [x] Record in the file's module docstring that this record adds **no** new `throwError` path, so
      the task description's `#guard_msgs` negative-test obligation has no applicable site here;
      the per-site diagnostic pins stay in `ErrorTest.lean`.
- [x] Build, run the test library, then `typst-sync-check.sh --counts-only` / `--fix`.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts that exactly three paths are touched beyond the
regenerated count surface — one new test file, one aggregator import line, one hand-maintained
README row — and that no `FormalSystem/` file changes. `lake exe mk_all --lib FormalSystem` is
deliberately not a step: C33 pins the `FormalSystem` library root only, and this phase adds no
file under `FormalSystem/`. Confirm by `git status --short` before staging; if the new tests
turned out to need a declaration that does not exist yet, report that as a finding about Phases
3-5 rather than adding the declaration here.

**Tier Justification**: the edit adds one leaf test module plus one import line in an import-only
aggregator, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates that aggregator together with the new module and every existing per-family test file,
which is the whole blast radius; `bash scripts/typst-sync-check.sh --counts-only` covers the
count surface a staged `.lean` path moves.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` - new acceptance-test file: generic rules applied at TM⁻, TM⋆ and TM▷, the self-naming and absence checks, and the `#guard_msgs`-pinned axiom rows
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - one additive import line
- `Tests/BimodalTest/Automation/README.md` - hand-maintained `## Contents` table gains the new file's row
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on the new test file; every `#guard_msgs` block matches.
- The existing acceptance tests pass unchanged: `AxiomAuditTest.lean`, `BooleanTest.lean`,
  `ModalTest.lean`, `TemporalTest.lean` and `ErrorTest.lean` each still elaborate with no pinned
  row or message altered.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV` (the
  hand-maintained `Tests/BimodalTest/Automation/README.md` table is covered by the
  "every hand-maintained one is exhaustive" half).
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

## Lean Challenge Statements`.
- [x] Declare the TM⁻ `HilbertBase` value, with `deduction := minusDeductionTheorem` (now at
      `FormalSystem/Theorems/MinusDeduction.lean`).
- [x] Declare `instance : Boolean …`, `instance : BooleanTransform …` (`orElim` from the bridge)
      and `instance : ConjElim …` (both fields from the bridge).
- [x] Declare `minusBoxNecessity` with `four := boxImpBoxBox` and
      `five := notBoxImpBoxNotBox (MinusFormula.neg A)`. TM⁻'s own `Axiom.modal_5` is the
      5-collapse shape `◇□φ → □φ` and does **not** fill `Necessity.five`, which wants
      `⊢ dualOf box A → box (dualOf box A)`.
- [x] Declare `instance : Modal …` with `stability := none`, and `instance : ModalBoolean …`
      (no fields).
- [x] Add `import FormalSystem.Theorems.ProofMode.Instances.Minus` to
      `FormalSystem/Theorems/ProofMode/Instances.lean`. Make this the last source edit.
- [x] Run `lake exe mk_all --lib FormalSystem`, then build, then `--emit-inventory`, then
      `typst-sync-check.sh --counts-only` / `--fix`, in that order.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts one new module plus one additive import line, and that
the five instances it declares reach `[propext]` and nothing more. The axiom claim is carried from
the research report's recommendation 2 (`instBooleanMinus`, `instBooleanTransformMinus`,
`instConjElimMinus` and `minusSubstContext` each measured `[propext]` in its probe); confirm it
here with `#print axioms` on each of the five instances rather than trusting the carried figure,
and report a wider set as a finding about this instance rather than as a stale expectation.

**Tier Justification**: the module's only externally visible effect is one additive import line in
`FormalSystem/Theorems/ProofMode/Instances.lean`, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates that aggregator together with every module importing it, which is the whole blast
radius; `assert_not_exists FormalSystem.Metalogic.completeness_base …` in that aggregator is the
specific check that the Phase 1 move did not drag a Metalogic result into `Theorems`.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` - new module: `minusSubstContext`, the TM⁻ `HilbertBase` value, `minusBoxNecessity`, and the `Boolean`/`BooleanTransform`/`ConjElim`/`Modal`/`ModalBoolean` instances
- `FormalSystem/Theorems/ProofMode/Instances.lean` - one additive import line
- `FormalSystem/Theorems/ProofMode/Instances/README.md` - generated inventory gains a row; prose gains TM⁻'s field-supplier entry
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory: `Instances` subdirectory counts
- `FormalSystem/Theorems/README.md` - generated inventory: `ProofMode` subdirectory counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on the new module.
- `#print axioms` on each of the five instances and on `minusSubstContext` reports `[propext]`.
- `example : Modal.stability (D := …) = none := rfl` closes, and
  `Boolean.languageName … = "TM⁻"` closes by `rfl`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` still passes with every pinned row
  unchanged.

---

### Phase 4: TM⁻'s Temporal family [COMPLETED]

**Goal**: TM⁻ instantiates `Temporal`, `TemporalBoolean` and `TemporalDense`, with the four
`Tense` schemata it has no ready declaration for derived once each, and
`strictFuture`/`strictPast := none`.

**Tasks**:
- [x] Re-read `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` immediately before editing.
- [x] Derive the four missing `Tense` field suppliers, one per field, per
      `Instances/README.md`'s rule that a field whose calculus has no ready declaration is derived
      there once per field: `minusFutureMono`, `minusFutureBind`, `minusPastMono`,
      `minusPastBind`. All four statements are pinned under `## Lean Challenge Statements`.
      `MinusTemporalDerived.lean` has `gMono`/`hMono`/`fMono`/`pMono` in *rule* form
      (`⊢ φ→ψ ⟹ ⊢ Gφ→Gψ`) and `fFOfF` for `F`-transitivity, but no closed schema of the shapes
      `Tense.mono`/`Tense.bind` require.
- [x] Assemble the two `Tense` bundles from the existing suppliers — `temporal_necessitation`,
      `temp_k`, `temp_4`, `hK`, `h4`, `pastNecessitation` — plus the four new fields, and the
      `Reflection` bundle from `reflectTime` / `time_reflection` / `reflectTime_involution`.
- [x] Declare `instance : Temporal …` with `strictFuture := none` and `strictPast := none`.
- [x] Declare `instance : TemporalBoolean …` with `Connect.toPastEv := tcFuture` and
      `toFutureEv := tcPast` (both already exist verbatim).
- [x] Declare `instance : TemporalDense …` from `Axiom.dn` (`.Dense`-gated) for the future half
      and its time-reflection image for the past.
- [x] *(deviation: skipped — no bridging step was needed. `Sig.neg`/`Sig.and` at `MinusFormula` are definitionally `MinusFormula.neg`/`.and` and `HasImp.imp` is the `MinusFormula.imp` projection, so every supplier went through unchanged; no named `rfl` lemma and no `show` appears anywhere in the module.)* If a field will not accept a supplier because the class states its schema through
      `HasImp.imp` while the supplier is stated through `MinusFormula.imp`, introduce a **named
      `rfl` lemma**; do not use an inline `show` (it is linted here and CI builds with `--wfail`).
- [x] Build, then `--emit-inventory`, then `typst-sync-check.sh --counts-only` / `--fix`.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts that exactly four new field derivations are needed —
`mono` and `bind` per direction — and no more, and that no file beyond
`Instances/Minus.lean` and the five regenerated surfaces below is touched. The
four-field figure is carried from the research report's recommendation 5, whose grounds are a
grep of `MinusTemporalDerived.lean` rather than a compiled gate. Confirm by elaborating each
`Tense` bundle and reading which fields Lean reports as unfilled; if a fifth field also has no
ready declaration, derive it here and report the widening rather than silently extending the
phase. No file is added, so `lake exe mk_all` is deliberately **not** a step of this phase.

**Tier Justification**: the edit is confined to `Instances/Minus.lean`, adding no externally
visible signature — the three instances are new synthesis candidates resolved off a goal's own
type, and `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.Instances.Minus`
is the single-module build that covers it, with `bash scripts/typst-sync-check.sh --counts-only`
covering the line-count surface the edit moves.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` - the four `Tense` field derivations and the `Temporal`/`TemporalBoolean`/`TemporalDense` instances
- `FormalSystem/Theorems/ProofMode/Instances/README.md` - generated inventory: the module's line count
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory: `Instances` subdirectory counts
- `FormalSystem/Theorems/README.md` - generated inventory: `ProofMode` subdirectory counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on the module.
- `#print axioms` on the three new instances and the four new field suppliers reports `[propext]`.
- `example : (Temporal.strictFuture (D := …)) = none := rfl` and the past equivalent both close.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- `AxiomAuditTest.lean` still passes with every pinned row unchanged.

---

### Phase 5: TM⋆ and TM▷ Boolean-family instances [COMPLETED]

**Goal**: TM⋆ and TM▷ each instantiate `Boolean`, `BooleanTransform` and `ConjElim` through the
Phase 2 bridge, so their accounting in Phase 7 is a fact about landed instances rather than a
forecast.

**Tasks**:
- [x] Re-read each file below immediately before editing it.
- [x] Create `FormalSystem/Theorems/ProofMode/Instances/Star.lean`: the TM⋆ `HilbertBase` value
      with `deduction := starDeductionTheorem` and `substContext := starSubstContext`, then the
      three instances. Cite M9b's landed declarations; prove no Star metatheory here.
- [x] Create `FormalSystem/Theorems/ProofMode/Instances/Open.lean`: the same shape over
      `openDeductionTheorem` and `openSubstContext`.
- [x] Add both import lines to `FormalSystem/Theorems/ProofMode/Instances.lean`. Make this the
      last source edit.
- [x] Run `lake exe mk_all --lib FormalSystem`, then build, then `--emit-inventory`, then
      `typst-sync-check.sh --counts-only` / `--fix`.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts two new modules and two additive import lines, and that
each of the six instances reaches `[propext]`. The axiom figure is carried from the research
report's recommendation 2 (`instBooleanStar`, `instBooleanTransformStar`, `instConjElimStar`,
`instBooleanOpen`, `instBooleanTransformOpen`, `instConjElimOpen` each measured `[propext]` via
`lake env lean` on a probe file). Confirm with `#print axioms` here; a wider set is a finding
about the instance, not a stale expectation. Also confirm that neither new module needs an import
that creates a new upward edge — `bash scripts/check-metalogic-cycles.sh`'s assertion B fails on
surplus as well as deficit.

**Tier Justification**: each module's only externally visible effect is one additive import line in
`FormalSystem/Theorems/ProofMode/Instances.lean`, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates that aggregator together with both new modules and every module importing it, which is
the whole blast radius.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/Star.lean` - new module: TM⋆'s `HilbertBase` value and its `Boolean`/`BooleanTransform`/`ConjElim` instances
- `FormalSystem/Theorems/ProofMode/Instances/Open.lean` - new module: TM▷'s `HilbertBase` value and its `Boolean`/`BooleanTransform`/`ConjElim` instances
- `FormalSystem/Theorems/ProofMode/Instances.lean` - two additive import lines
- `FormalSystem/Theorems/ProofMode/Instances/README.md` - generated inventory gains two rows; prose gains both entries
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory: `Instances` subdirectory counts
- `FormalSystem/Theorems/README.md` - generated inventory: `ProofMode` subdirectory counts
- `README.md` - generated `dir=FormalSystem rows=totals` block
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on both new modules.
- `#print axioms` on each of the six instances reports `[propext]`.
- `Boolean.languageName … = "TM⋆"` and the TM▷ equivalent both close by `rfl`.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with the upward import set still exactly the
  recorded 10 lines (absolute criterion: measured green at starting commit `27d549607`).
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 6: Rule-level acceptance tests [COMPLETED]

**Goal**: One new acceptance-test file asserts that every instance landed above is real rather
than nominal — a generic declaration applied at TM⁻, TM⋆ and TM▷ with no rule restated — and pins
each new instance's axiom set.

**Tasks**:
- [x] Re-read each file below immediately before editing it.
- [x] Create `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean`, modelled on
      `FormalSystem/Theorems/ProofMode/Instances.lean`'s `InstanceChecks` section: apply
      `Boolean.conjElimL (Γ := Γ) d` and `Boolean.cutIn (Γ := Γ) hA d` at TM⁻, TM⋆ and TM▷ with
      the target context explicit and no rule restated.
- [x] Add the self-naming checks: `Boolean.languageName … = "TM⁻"` by `rfl`, and the TM⋆ and TM▷
      equivalents.
- [x] Add the absence checks that are the interface's refusal mechanism, each by `rfl`:
      `Modal.stability (D := MinusD) = none`, `Temporal.strictFuture (D := MinusD) = none`,
      `Temporal.strictPast (D := MinusD) = none`.
- [x] Add `#guard_msgs`-pinned `#print axioms` rows for the new instances, in the shape
      `AxiomAuditTest.lean` already uses. Pin them at `[propext]` — the narrow side of the
      deduction-theorem boundary — and treat a newly classical row as a finding about the
      instance, never as a stale expectation to widen.
- [x] Add one scoped `Tense` application per direction at TM⁻, exercising the four new field
      suppliers through a generic rule rather than restating them.
- [x] Add `import BimodalTest.Automation.ProofMode.InstancesTest` to
      `Tests/BimodalTest/Automation/ProofModeTest.lean` (the import-only aggregator).
- [x] Add the file's row to `Tests/BimodalTest/Automation/README.md`'s hand-maintained
      `## Contents` table — INV asserts a hand-maintained inventory is exhaustive.
- [x] Record in the file's module docstring that this record adds **no** new `throwError` path, so
      the task description's `#guard_msgs` negative-test obligation has no applicable site here;
      the per-site diagnostic pins stay in `ErrorTest.lean`.
- [x] Build, run the test library, then `typst-sync-check.sh --counts-only` / `--fix`.
- [x] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts that exactly three paths are touched beyond the
regenerated count surface — one new test file, one aggregator import line, one hand-maintained
README row — and that no `FormalSystem/` file changes. `lake exe mk_all --lib FormalSystem` is
deliberately not a step: C33 pins the `FormalSystem` library root only, and this phase adds no
file under `FormalSystem/`. Confirm by `git status --short` before staging; if the new tests
turned out to need a declaration that does not exist yet, report that as a finding about Phases
3-5 rather than adding the declaration here.

**Tier Justification**: the edit adds one leaf test module plus one import line in an import-only
aggregator, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates that aggregator together with the new module and every existing per-family test file,
which is the whole blast radius; `bash scripts/typst-sync-check.sh --counts-only` covers the
count surface a staged `.lean` path moves.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` - new acceptance-test file: generic rules applied at TM⁻, TM⋆ and TM▷, the self-naming and absence checks, and the `#guard_msgs`-pinned axiom rows
- `Tests/BimodalTest/Automation/ProofModeTest.lean` - one additive import line
- `Tests/BimodalTest/Automation/README.md` - hand-maintained `## Contents` table gains the new file's row
- `typst/generated/status.typ` - regenerated; commit-blocking surface, reconciled in this same phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
  diagnostics on the new test file; every `#guard_msgs` block matches.
- The existing acceptance tests pass unchanged: `AxiomAuditTest.lean`, `BooleanTest.lean`,
  `ModalTest.lean`, `TemporalTest.lean` and `ErrorTest.lean` each still elaborate with no pinned
  row or message altered.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports `PASS INV` (the
  hand-maintained `Tests/BimodalTest/Automation/README.md` table is covered by the
  "every hand-maintained one is exhaustive" half).
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.

---

### Phase 7: Per-language accounting in the guide and the READMEs [COMPLETED]

**Goal**: Every one of the eight `FormalSystem/*Language/` directories is accounted for in the
user guide — by an instance or by a stated reason — and every class TM⁻, TM⋆ or TM▷ does not
instantiate has a named reason recorded. This is the record's DONE WHEN.

**Tasks**:
- [ ] Re-read each file below immediately before editing it.
- [ ] Create `docs/user-guide/proof-mode/languages.md`, the family page the declared file scope
      names, with the per-language accounting table: Plus (instance already landed), Minus (this
      record's instance, eight of fourteen classes), Star and Open (Boolean family landed, the
      rest a named follow-up), and Hybrid, Nomic, Quant and Source with one line each stating
      they have no derivation calculus — Source has no formula type either.
- [ ] Add one line for `DetDerivationTree` at `FormalSystem/Metalogic/Deterministic/System.lean`,
      a fifth calculus outside the `FormalSystem/*Language/` glob and outside the DONE WHEN,
      recorded for completeness.
- [ ] State TM⁻'s per-class accounting: the five classes landed in Phase 3, the three in Phase 4,
      and a named reason for each of the six it does not instantiate.
- [ ] State the three structurally-absent classes in **operator-inventory** terms and not
      otherwise: `TemporalDiscrete`, `TemporalRealTime` and `TemporalLinear` are typed over
      `StrictTense` bundles, and TM⁻ is tense-primitive (`HasAllFuture`/`HasAllPast`, no
      `HasUntl`/`HasSnce`), so it supplies `strictFuture := none` / `strictPast := none` and no
      bundle can be produced. **Do not write that TM⁻ lacks the frame axioms**: it has
      `Axiom.df` (`.ZTime`) and `Axiom.co` (`.RTime`); the interface simply states discrete and
      real-time data over Until and Since.
- [ ] State the `TemporalAlways` / `ModalTemporalBoolean` deferral with its reason:
      `MinusFormula` defines `always` but no `sometimes`, and `TemporalAlways`'s own docstring
      records that ten of `Always`'s eleven proof fields are classical at TM. Adding
      `MinusFormula.sometimes` is one line; the eleven suppliers are not.
- [ ] State `PropositionalClosure`'s single instance and why: its field asserts a reflective
      `PropForm` transfer that exists only as `tautologyDerivableFc'` for TM, and instance absence
      IS `lclose`'s refusal mechanism, so a TM⁻ goal is refused with the instance-absence message
      naming itself through its own `languageName` — designed behaviour, not a gap.
- [ ] State the operators with no interface slot: TM⋆'s `timeStore`/`timeRecall` register
      modalities (obstruction already written in `FormalSystem/StarLanguage/README.md`), and
      TM▷'s `ofut` (`▷`) and `opast` (`◁`), each carrying a full K/T/4/5 set while `Modal` holds
      one `box` plus one optional `stability`.
- [ ] State that tactic-level TM⁻ support waits on the `Judgment.language` deletion, naming the
      durable anchor (`FormalSystem/Automation/ProofMode/Meta.lean`'s own docstring, which already
      commits to that deletion) rather than a task number — `rules/no-task-references-in-deliverables.md`
      forbids a task-number citation outside `specs/**`.
- [ ] Add the page to `docs/user-guide/derivation-proof-mode.md`'s `## Pages` list.
- [ ] Add the language-reach pointer to `FormalSystem/Theorems/ProofMode/README.md` and
      `FormalSystem/Automation/ProofMode/README.md` (both ProofMode READMEs), and complete
      `FormalSystem/Theorems/ProofMode/Instances/README.md`'s prose and its `*Last verified*` date.
- [ ] Add the C5 exemption entries to `scripts/module-invariants-allowlist.txt` for every
      fully-qualified namespace name the new prose mentions —
      `FormalSystem.MinusLanguage.ProofMode`, `FormalSystem.StarLanguage.ProofMode`,
      `FormalSystem.OpenLanguage.ProofMode` — and, as a deliberate in-scope cleanup, for the
      pre-existing `FormalSystem.PlusLanguage.ProofMode` finding at
      `FormalSystem/Theorems/ProofMode/Instances/README.md:27`. Verify with `grep -rn` that each
      really is a live namespace before adding it; the file is a permanent-exemption list, not a
      debt ledger.
- [ ] Record the three proposed follow-ups in the implementation summary (not in any `specs/**`-
      external deliverable, and without task numbers in the guide): the `Judgment.language`
      deletion; TM⋆'s and TM▷'s `Modal`/`Stability`/`Temporal`/frame-class instances; and TM⁻'s
      `TemporalAlways` plus `MinusFormula.sometimes` as one unit.
- [ ] `git status --short` before staging; stage only the files listed below.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts three counts: eight `FormalSystem/*Language/`
directories to account for, fourteen interface classes in TM⁻'s per-class table (eight landed,
six with a named reason), and a C5 baseline of 5 findings at starting commit `27d549607`. Confirm
the first two mechanically rather than transcribing them -- `ls -d FormalSystem/*Language/` and
`grep -rn "^class " FormalSystem/Theorems/ProofMode/*.lean FormalSystem/Automation/ProofMode/Close.lean`
-- and re-measure the third by reading `check-module-invariants.sh`'s own C5 FAIL line rather than
trusting this plan's figure. If a ninth language directory or a fifteenth class has landed since
`27d549607` (sibling 966 and 952's own scope both reach `Theorems/ProofMode/`), account for it
here and report the widening rather than writing the page against the stale count.

**Files to modify**:
- `docs/user-guide/proof-mode/languages.md` - new family page: the per-language and per-class accounting
- `docs/user-guide/derivation-proof-mode.md` - `## Pages` list gains the new page
- `FormalSystem/Theorems/ProofMode/README.md` - language-reach pointer
- `FormalSystem/Automation/ProofMode/README.md` - language-reach pointer and the tactic-level residual note
- `FormalSystem/Theorems/ProofMode/Instances/README.md` - prose for the four per-calculus modules and a refreshed `*Last verified*` date
- `scripts/module-invariants-allowlist.txt` - four C5 namespace exemptions, one of them a deliberate in-scope cleanup of a pre-existing finding

**Verification**:
- Every one of the eight `FormalSystem/*Language/` directories appears in
  `docs/user-guide/proof-mode/languages.md` with an instance or a stated reason, and every one of
  the fourteen interface classes appears in TM⁻'s per-class table with a landed instance or a
  named reason. Confirm by cross-reading `ls -d FormalSystem/*Language/` and
  `grep -rn "^class " FormalSystem/Theorems/ProofMode/*.lean
  FormalSystem/Automation/ProofMode/Close.lean` against the page.
- `grep -n "lacks the frame axioms" docs/user-guide/proof-mode/languages.md` returns nothing — the
  structural-absence reason is stated by operator inventory, not by a false claim about the frame
  axioms.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 (this phase is
  markdown-only, so the build is a confirmation that Phases 1-6 are still green, not a new claim).
- `bash scripts/check-module-invariants.sh`, read **per check** against the Phase 1 baseline:
  **INV, C4, C12, C13, C14, C15, C20 tier 1, C26, C32 and C33 PASS; C5 at or below its recorded
  baseline of 5 findings** (measured at starting commit `27d549607`), with the four allowlist
  entries accounting for any change — a C5 count above 5, or any finding naming a file this plan
  touched that is not covered by an allowlist entry, is red.
- `bash scripts/check-metalogic-cycles.sh` exits 0 (absolute criterion: measured green at the
  starting commit).
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`.
- **In-dispatch obligation under `/orchestrate`**: the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh` over this phase's own `Files to modify` paths, plus the
  repository-specific Lean gates named above (`lake build`, `check-module-invariants.sh`,
  `check-metalogic-cycles.sh`, `typst-sync-check.sh --counts-only`), which are an **unmappable
  criterion** for both narrowing invocations and are therefore run directly. The complete gate set
  (`bash .claude/scripts/verify-deploy.sh`) is **deferred to the orchestration close**, not run
  independently by this phase — see `context/contracts/batch-gate-stage.md`. Under a standalone,
  non-orchestrated run with no orchestration close to defer to, this phase runs the complete gate
  set directly.

## Lean Challenge Statements

The five signatures below were compiled standalone against the live tree at starting commit
`27d549607` with `lake env lean`: all five elaborated, exit 0, with `declaration uses 'sorry'` as
the only diagnostic. They are the contract — a same-named but weaker restatement is a
plan-compliance defect, not a deviation (`rules/plan-compliance.md`, "Statement Fidelity"). See
`## Decisions` for why the instances and the Phase 2 bridge are deliberately not pinned here.

```lean
import FormalSystem.MinusLanguage.Derivation

namespace FormalSystem.MinusLanguage.ProofMode

open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.MinusLanguage

def minusSubstContext {fc : FrameClass} {Γ Δ : Context} {A : MinusFormula}
    (d : Δ ⊢⁻[fc] A) (hs : ∀ ψ, ψ ∈ Δ → Γ ⊢⁻[fc] ψ) : Γ ⊢⁻[fc] A := sorry

def minusFutureMono {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B).allFuture).imp (A.someFuture.imp B.someFuture) := sorry

def minusFutureBind {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B.someFuture).allFuture).imp (A.someFuture.imp B.someFuture) := sorry

def minusPastMono {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B).allPast).imp (A.somePast.imp B.somePast) := sorry

def minusPastBind {fc : FrameClass} (A B : MinusFormula) :
    [] ⊢⁻[fc] ((A.imp B.somePast).allPast).imp (A.somePast.imp B.somePast) := sorry

end FormalSystem.MinusLanguage.ProofMode
```

## Testing & Validation

- [ ] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
      diagnostics on every new or moved module. CI builds with `--wfail`, so a lint warning is a
      failure: `prose`-looking warnings such as `unusedVariables` are red, not notes.
- [ ] `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` elaborates, with every
      `#guard_msgs`-pinned `#print axioms` row matching at `[propext]`.
- [ ] The existing acceptance tests pass **unchanged** — no pinned row in `AxiomAuditTest.lean`
      and no pinned message in `ErrorTest.lean` is altered.
- [ ] `bash scripts/check-metalogic-cycles.sh` exits 0, all three assertions PASS, upward import
      set exactly the recorded 10 lines (measured green at starting commit `27d549607`).
- [ ] `bash scripts/check-module-invariants.sh` read per check: INV, C4, C12, C13, C14, C15,
      C20 tier 1, C26, C32 and C33 PASS; C5 at or below its recorded baseline of 5 findings
      (measured at `27d549607`), with every change accounted for by a Phase 7 allowlist entry.
- [ ] `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0` (measured green
      at `27d549607`).
- [ ] `lake exe mk_all --lib FormalSystem` produces no diff against the committed
      `FormalSystem.lean` (C33's own PASS line).
- [ ] Every one of the eight `FormalSystem/*Language/` directories is accounted for in
      `docs/user-guide/proof-mode/languages.md`, and every one of the fourteen interface classes
      has a landed TM⁻ instance or a named reason.
- [ ] Each of the five Challenge-pinned identifiers resolves to a declaration in the tree with
      the pinned signature.

## Artifacts & Outputs

- `FormalSystem/Theorems/MinusDeduction.lean` and `FormalSystem/Theorems/MinusTemporalDerived.lean`
  — the two moved modules, namespace preserved.
- `FormalSystem/Theorems/ProofMode/HilbertBase.lean` — the generic bridge and its thirteen derived
  declarations.
- `FormalSystem/Theorems/ProofMode/Instances/Minus.lean` — TM⁻'s instance of eight classes, with
  `minusSubstContext`, `minusBoxNecessity` and the four `Tense` field suppliers.
- `FormalSystem/Theorems/ProofMode/Instances/Star.lean` and
  `FormalSystem/Theorems/ProofMode/Instances/Open.lean` — the TM⋆ and TM▷ Boolean families.
- `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean` — the rule-level acceptance tests.
- `docs/user-guide/proof-mode/languages.md` — the per-language and per-class accounting.
- Updated: `FormalSystem.lean`, `docs/theorem-index.md`, `records/proof-mode.md`,
  `typst/generated/status.typ`, `scripts/module-invariants-allowlist.txt`, the three ProofMode
  READMEs, `Tests/BimodalTest/Automation/README.md`, and the generated inventory blocks in
  `README.md`, `FormalSystem/Theorems/README.md`, `FormalSystem/Metalogic/README.md` and
  `FormalSystem/Metalogic/Conservativity/README.md`.
- **Three proposed follow-up records** (proposed, not created — see `## Decisions`), to be written
  up in the implementation summary:
  1. Delete `Judgment.language` and re-type the seven `FormalSystem/Tactic/` helpers from
     `Language` to a formula-type `Expr`, unblocking tactic-level TM⁻ support. 106 sites in 10
     elaborator modules, 92 of them mechanical.
  2. TM⋆'s and TM▷'s `Modal`, `Stability`, `Temporal`, `TemporalBoolean` and frame-class
     instances, the Open half behind the standing L▷ demotion ruling.
  3. `MinusFormula.sometimes` together with `Always`'s eleven proof fields and
     `ModalTemporalBoolean`'s `Crossing.intoAlways` — one unit, since neither half is useful alone.

## Rollback/Contingency

Each phase commits once, as a pre-declared atomic batch where `Commit Mode: atomic-batch` is
declared, so the rollback unit is one phase's commit. Revert in reverse phase order; Phase 1's
revert is the only one that moves files, and `git revert` of its commit restores both paths and
every citation together because the whole move is one commit.

If a rollback must discard **uncommitted** work, that is a genuine rollback scenario, so take the
snapshot first per `context/contracts/recovery.md`'s rollback rung — `bash
.claude/scripts/git-snapshot.sh 953`, task number explicit, with its out-of-scope override flag
only where the deliberate whole-tree case applies — and only then run the destructive command.
Never emit the default reverting form as a routine checkpoint: for an ordinary defensive
checkpoint before risky work use `bash .claude/scripts/git-snapshot.sh 953 --no-revert`, which is
durable without reverting the working tree. Under this cycle's sibling concurrency, the reverting
form is additionally forbidden by the dispatch's own territory note.

Contingency by phase:

- **Phase 1** — if `check-metalogic-cycles.sh` reports a surplus upward edge, the move has created
  an edge the ruling did not anticipate: stop, report the specific line, and do not extend
  `ALLOWLIST` without re-reading § M9a, whose rejected alternatives must not be re-litigated.
- **Phase 2** — if a derived schema will not go through from the six base fields, add the needed
  base field to `HilbertBase` and record the widening rather than weakening the schema. The
  research already removed `propK`/`propS` as unnecessary; a seventh base field is a legitimate
  finding, not a defect.
- **Phase 4** — if a fifth `Tense` field also has no ready declaration, derive it in place and
  report the widening; the four-field figure is this phase's Scope Hypothesis, not a constraint.
- **Phase 5** — if either Star or Open cannot reach a Boolean-family instance from M9b's landed
  theorems, mark that half `[COMPLETED WITH EXCLUSIONS]` with a `#### Reasoned Exclusions` table
  (`Item | Reason | Evidence`), and let Phase 7 record the written obstruction instead of a landed
  instance. The dispatch explicitly permits settling Star and Open either way.
- **Phase 7** — this phase is markdown-only and additive; reverting its commit restores the guide
  and READMEs with no Lean consequence.
