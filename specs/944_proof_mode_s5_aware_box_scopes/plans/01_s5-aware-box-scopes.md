# Implementation Plan: Task #944

- **Task**: 944 - Proof mode: S5-aware box scopes
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: `proof_mode_split_shared_test_and_guide_files` (file layout only; already landed)
- **Research Inputs**: specs/944_proof_mode_s5_aware_box_scopes/reports/01_s5-aware-box-scopes.md
- **Artifacts**: plans/01_s5-aware-box-scopes.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `a2e8560af5daec0dc22f240b538c95ee41dfd70c` (branch `dev/m7-ladder-continuation`)

## Overview

A `□` scope opened by `lmodal_intro necessity` currently admits a hypothesis only by stripping the
scope's own operator, so a `□A` or `◇A` fact cannot enter a `□` body intact. This plan adds four
rows to the already-merged carrying table (`FormalSystem/Automation/ProofMode/Carrying.lean`) —
`(box, box)`, `(diamond, box)`, `(stab, stab)`, `(dstab, stab)` — states 4 and 5 once over a
necessity operator given as a parameter and instantiates them at TM `□`, TM⁺ `□` and TM⁺ `⊡`,
and gives `lmodal_intro necessity`/`settled` and `lmodal_cases` the same `keeping [...]` clause
the temporal family already carries. Stripping via `using [...]` stays the default, so every
existing acceptance fixture keeps its meaning. Done when the six rules exist as pure rules with
the signatures pinned under `## Lean Challenge Statements`, the four rows pass
`CarryingTest.lean`'s own `run_meta` row audit, a `□` fact and a `◇` fact are used intact inside a
`□` body while a merely current fact is rejected with a pinned message, and the guide and both
ProofMode READMEs record the new clause.

### Research Integration

Every result scheduled below was re-compiled against the live tree at the starting commit during
plan authoring (not merely carried from the report): the shared statement and its three
instances, the two generic contextual wrappers per language, all six named table entries, and the
local 5 schema. See `## Decisions`, "Plan-time measurements", for each one's axiom profile. The
report's findings this plan is built on:

- **The carrying mechanism is already merged.** `Carrying.lean` (92 lines, public) holds
  `CarryRule`, `carryRules`, `carryRule?` and `carriedFacts` keyed by `(source, target)` with a
  `framed` flag, and `CarryingTest.lean` pins its four temporal rows. This task adds rows to that
  table; it builds no parallel path.
- **`Temporal.lean`'s `introduceKeeping` and `eventualityCases` are the elaborator shapes to
  copy.** `introduceScopeFromProofs` already lives in `Automation/ProofMode/Modal.lean` and is
  operator-generic, so the modal path needs only the `keeping` syntax, a `carriedFacts` call and
  the `selected ++ kept` name ordering.
- **One structural change to `CarryRule` is forced.** `rule : Name × Name` cannot express a
  TM⁺-only row, and the `stab`/`dstab` rows are TM⁺-only. A language-blind `carryRule?` reaching
  a `stab` row under TM throws an operator-availability error rather than a language diagnostic.
- **The Perpetuity condition is a citation constraint, not an import constraint.**
  `FormalSystem.Theorems.Perpetuity` is already in the import closure of
  `FormalSystem/Theorems/ProofMode/Modal.lean` via `Theorems/ModalS5.lean`.
- **Deferred by the report and kept deferred here**: the `(box, stab)` and `(diamond, stab)` rows.
  Both are derivable, and the `□`-to-`⊡` inclusion is filed in
  `records/proof-mode-architecture.md` as its own pure Modal rule rather than a carrying row.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied with this dispatch and no roadmap flag is set, so no roadmap was
consulted. The record's own placement is carried in the task description: MILESTONE M1 (part 1 of
3) of `records/proof-mode.md`, STREAM "bimodal scopes (rule theory, then elaborators)", head of
the internal chain `proof_mode_s5_aware_box_scopes` ->
`proof_mode_cross_modal_scopes_mf_tf` -> `proof_mode_always_sometimes_scopes`, each extending the
scope rules the one before adds.

## Goals & Non-Goals

- **Goals**:
  - `diamond5` -- modal 5 as a closed TM schema, derived from `modal_5_collapse` at `¬A`, citing nothing under `FormalSystem/Theorems/Perpetuity/`.
  - `boxKeep`, `diamondKeep` -- modal 4 and 5 as scope-carrying rules at the level of judgments, in TM and in TM⁺ (one declaration of each name per language namespace).
  - `stabKeep`, `dstabKeep` -- the TM⁺ stability mirror, from the primitive `stab_4` and `stab_5`.
- **Non-Goals**:
  - A T member on the shared statement. `records/proof-mode-architecture.md` names T, 4 and 5 as
    separate members an operator supplies when it has them; this task needs 4 and 5 only, and
    adding a T field would force every future instance to supply one before any caller asks.
  - The `(box, stab)` and `(diamond, stab)` carrying rows. The DONE WHEN names only a `□` body,
    and the `□`-to-`⊡` inclusion is a pure Modal rule in the architecture record, not a carrying
    row. Recorded as available for `proof_mode_cross_modal_scopes_mf_tf`.
  - A rigidity rule (`p → ⊡p`) or any state-local collapse. Filed under Modal with Boolean in the
    architecture record, and not schematic.
  - Re-cutting `FormalSystem/Theorems/ModalS5.lean`'s imports to remove
    `FormalSystem.Theorems.Perpetuity` from the closure. Out of scope; the enforceable condition
    is the citation condition M1 actually states.
  - A new test file or a new guide page. The file layout this task inherits puts the work in
    `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` and
    `docs/user-guide/proof-mode/modal.md`, both of which already exist, so
    `Tests/BimodalTest/Automation/ProofModeTest.lean` and
    `docs/user-guide/derivation-proof-mode.md` are untouched.
  - New rows in `docs/theorem-index.md`. The DONE WHEN does not ask for them, and C15 checks only
    rows that are present.
  - Promoting the generic wrappers (`universalKeep`, `existentialKeep`) into the pinned Challenge
    set. Their signatures mention `NecessityS5`, a type this task creates, so they cannot be
    expressed in a block that must type-check standalone against the pre-task tree.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `.githooks/pre-commit` refuses any commit staging a `.lean` path while `typst/generated/status.typ` has drifted | H | H | Every Lean-touching phase (1-5) carries `typst/generated/status.typ` in its own `Files to modify` and runs `bash scripts/typst-sync-check.sh --fix` after a green build, in that same phase. `--fix` reads `#print axioms`, so the order is build, then `--fix`, then stage. |
| `CarryingTest.lean`'s `#guard carryRules.map ... == #[...]` row pin and its `run_meta` row audit both break the moment a modal row lands | H | H | Both are edited in the SAME phase as the rows (Phase 3), never treated as fallout. The `#guard` list is an inventory line, which the file-layout rule explicitly permits touching in a shared file. |
| `lmodal_intro settled keeping [h]` in TM reports "operator stab is not available at FormalSystem.Syntax.Formula" instead of a language diagnostic (measured at plan time) | H | H | Two independent guards: `carryRule?` skips a row whose slot for the judgment's language is absent *before* calling `operatorArgs?` (Phase 3), and the modal introduction path binds `scope.rule judgment.language` BEFORE calling `carriedFacts` (Phase 4), so "settledness requires the TM⁺ language" fires first either way. Phase 5 pins that message. |
| A new `keeping` fixture moves an existing `#guard_msgs`-pinned `#print axioms` row in `AxiomAuditTest.lean`, whose module docstring warns that widening a `[propext]`-only row deletes evidence | M | M | Phase 5 adds a NEW named `def` per language for the `keeping` script with its own pinned row rather than widening an existing one. The pinned text is read from the compiler's own output and never guessed. |
| The shared statement lands in `Congruence/Modal.lean`, a file whose present content is the congruence kit for logical rewriting, mixing two clients | M | M | The siting is the architecture record's own: it designates `NecessityRules` in that file as the K core and says the further laws extend it. Measured at plan time: the structure, all three instances and `diamond5` elaborate with NO new import added to that file, so the Congruence subtree's import closure is unchanged. |
| A new syntax rule on `lmodal_intro` introduces a parser ambiguity that breaks existing modal scripts | M | M | Follow `Temporal.lean` verbatim: a separate `lmodalIntroKeeping` syntax with a MANDATORY `keeping` clause (the shape `ltemporalIntroKeeping` already uses to disambiguate against an optional trailing `as`), and an optional `keeping` added in place on `lmodal_cases` (the shape `ltemporalCases` already uses). Phase 4's verification builds `BimodalTest.Automation.ProofModeTest`, the aggregator importing every ProofMode fixture. |
| CI builds with `--wfail`, so any linter warning is a hard failure | M | M | No `show` tactic (linted here); a docstring on every new declaration; `def`/`theorem` only, never `lemma` (C23); lowerCamelCase `def` names only (C26 flags a non-trailing underscore in a `def` or `abbrev` last component, and `theorem` is exempt — so the snake_case theorem names elsewhere in this tree are not a precedent for these `def`s). |
| `--emit-inventory` rewrites every registered inventory block tree-wide, so a concurrent writer's drift can land in this task's commit | M | M | Run it, then `git status --short`, then stage only this task's own README paths. Never `git add -A`. |
| `readme-lint.sh` is already RED at the starting commit | L | H | Its criterion is phrased baseline-relative throughout, against the 9-row baseline recorded in `## Decisions`. It is never phrased as "exits 0". |
| A commit dated later than a touched README's `Last verified` stamp creates a NEW stale finding | L | M | Phase 6 re-runs `readme-lint.sh`, compares against the recorded 9 new-stale rows, and bumps the stamp of exactly the READMEs this task touched, as the last edit to each. `FormalSystem/README.md` and `FormalSystem/Automation/README.md` are grandfathered rows in `scripts/readme-date-baseline.txt` and are NOT bumped — bumping one permanently un-grandfathers it. |
| `lean-challenge-snapshot.sh --check` reports drift because `boxKeep` and `diamondKeep` each name two declarations in different namespaces | L | H | Accepted, and pre-existing in kind: the merged temporal rows already use the same short name in both namespaces (`futureKeep`, `pastKeep`, `nextKeep`, `prevKeep`), because `Language.ruleName` takes a TM/TM⁺ name pair. The `--check` verdict is ADVISORY ONLY per `rules/plan-compliance.md`; a drift finding of this shape is not grounds to fail a phase. |

## Decisions

- **The task description's "not yet merged" premise is STALE, measured at the starting commit.**
  The description says the temporal contribution that fixes the carrying table's shape is "not yet
  merged" and that accepting its shape "is a condition of merging the contributor has not yet
  confirmed accepting". Read directly from the tree at `a2e8560af`:
  `FormalSystem/Automation/ProofMode/Carrying.lean` exists, is 92 lines, is public (not private),
  and declares exactly the described `CarryRule` keyed by `(source, target)` with a TM/TM⁺ rule
  pair and a `framed` flag, with four temporal rows pinned by
  `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean`. The instruction to "fold its
  `keeping [...]` clause into that one table as its first user, rather than building a parallel
  path" is therefore already discharged for the temporal family, and this task's job is to add
  modal rows to the existing table. No phase below builds a table.
- **`Combinators.modal4` is not a resolvable name; the rule is
  `FormalSystem.ProofSystem.DerivedAxioms.modal4`.** The description names `Combinators.modal4`.
  Measured: the declaration sits in `FormalSystem/Theorems/Combinators.lean` at line 765, but
  inside the `namespace FormalSystem.ProofSystem.DerivedAxioms` block that file opens at line 728,
  so the usable name is `DerivedAxioms.modal4`. It is reachable from
  `Congruence/Modal.lean`'s existing import closure (measured).
- **The Perpetuity prohibition is read as a citation constraint.** Measured at plan time:
  `#check @FormalSystem.Theorems.Perpetuity.modal5` resolves from a file importing only
  `FormalSystem.Automation.ProofMode`, with the statement
  `{fc} → (φ) → ⊢[fc] φ.diamond.imp φ.diamond.box` — the exact statement this task needs. An
  import-list rule is therefore unsatisfiable without re-cutting `ModalS5`'s imports.
  `records/proof-mode.md` M1's own wording — the acceptance scripts "citing nothing under
  `FormalSystem/Theorems/Perpetuity/`" — is the constraint that can be met and checked, and the
  transitive-constant scan in `context/project/lean4/patterns/dependency-tracing.md` Shape 1 is
  how Phase 2 checks it.
- **`diamond5` lands in `Congruence/Modal.lean`, not in `Theorems/ProofMode/Modal.lean`.** The
  description asks for the local 5 derivation "inside `FormalSystem/Theorems/ProofMode/`", and
  `Congruence/Modal.lean` is inside that directory. The siting is forced rather than chosen:
  `tmBoxS5.five` is the instance field that needs the schema, so putting the schema in
  `Theorems/ProofMode/Modal.lean` would make `Congruence/Modal.lean` import it while
  `Theorems/ProofMode/Modal.lean` imports `Congruence.Modal` — an import cycle. Measured: with
  `diamond5` in `Congruence/Modal.lean`, that file needs no new import at all.
- **`ModalDerived.axiom5NegativeIntrospection` is rejected as the source of 5**, following the
  report: it would add `FormalSystem.Theorems.ModalDerived` to the import list, where it is
  currently absent, and the three-line local derivation adds no import.
- **4 and 5 are stated as a standalone `NecessityS5` structure over the congruence `Kit`, not as
  an extension of `NecessityRules`.** The architecture record says T, 4 and 5 "are separate
  members that an operator supplies when it has them" and that an operator without them
  "instantiates the K core alone". Extending `NecessityRules` would force every K-core instance
  to supply 4 and 5; a sibling structure preserves the record's own stratification.
- **`lmodal_cases` is in scope** on the strength of the temporal precedent (`ltemporal_cases`,
  `ladvance` and `ltemporal_intro` all take `keeping`) and the architecture record's
  both-polarities rule, even though the DONE WHEN names only a `□` body.
- **Plan-time measurements** (all via `lake env lean` against the starting commit `a2e8560af`,
  run against existing oleans with no rebuild):
  | What was compiled | Result |
  |---|---|
  | `## Lean Challenge Statements` block below, verbatim, standalone | all 7 declarations elaborate; `declaration uses 'sorry'` the only diagnostic |
  | `NecessityS5` + `diamond5` + `tmBoxS5`/`plusBoxS5`/`plusStabS5`, in a file importing ONLY `FormalSystem.Theorems.ProofMode.Congruence.Modal` | all elaborate, no new import needed; axioms `[propext]`, `[propext, Quot.sound]`, `[propext, Quot.sound]` |
  | the four wrappers plus the six named entries on top of that | all elaborate; TM `boxKeep`/`diamondKeep` `[propext]`, all four TM⁺ entries `[propext, Quot.sound]` |
  | the six entries written as direct per-language bodies instead (the recorded fallback) | all elaborate; TM⁺ `boxKeep`/`stabKeep`/`dstabKeep` `[propext]`, TM⁺ `diamondKeep` `[propext, Quot.sound]` |
  | `operatorArgs? Language.tm.formulaType `stab 1 □⊥` | THROWS "operator stab is not available at FormalSystem.Syntax.Formula" — it does not return `none`; `diamond` at `Formula` on a non-diamond formula correctly returns `isSome = false` |
  Every profile is inside `AxiomAuditTest.lean`'s permitted set (`propext`, `Classical.choice`,
  `Quot.sound`). One correction to the research report: via the shared-structure route TM⁺
  `boxKeep` and `stabKeep` are `[propext, Quot.sound]`, not the `[propext]` the report measured
  for its direct-axiom bodies. Both are permitted; the figure differs because the structure route
  passes through `thmIn`.
- **Recorded gate baselines, measured at plan time against starting commit `a2e8560af`.** Four of
  five are green, so their criteria below are absolute; the fifth is red, so its criterion is
  baseline-relative, per `plan-format.md`'s "Baseline-relative criteria for a gate that is not
  green at the starting commit".
  | Gate | Invocation | Measured at `a2e8560af` | Criterion shape |
  |------|------------|--------------------------|-----------------|
  | module invariants | `bash scripts/check-module-invariants.sh` | `ALL CHECKS PASSED`, exit 0 (57 PASS lines) | absolute |
  | inventory freshness | `bash scripts/check-module-invariants.sh --emit-inventory --check` | `PASS INV`, exit 0 | absolute |
  | import layering | `bash scripts/check-metalogic-cycles.sh` | all assertions PASS, exit 0 | absolute |
  | typst counts | `bash scripts/typst-sync-check.sh --counts-only` | `MISMATCH_COUNT=0`, exit 0 | absolute |
  | README health | `bash scripts/readme-lint.sh` | `RESULT: FAIL (9 new stale dates, 0 new missing dates)`, exit 1 | **baseline-relative** |
  The 9 new-stale rows are `FormalSystem/Metalogic/Conservativity/README.md`,
  `FormalSystem/Metalogic/Conservativity/Star/README.md`,
  `FormalSystem/Metalogic/Expressiveness/README.md`,
  `FormalSystem/Metalogic/Expressiveness/SeparationZ/README.md`,
  `FormalSystem/Metalogic/SoundnessLemmas/README.md`,
  `FormalSystem/Metalogic/WeakCanonical/README.md`, `FormalSystem/NomicLanguage/README.md`,
  `FormalSystem/SourceLanguage/README.md` and `FormalSystem/Tactic/README.md` — none under
  `FormalSystem/Automation/` or `FormalSystem/Theorems/`, so none is this task's to clear.
- **Four coupled generated surfaces are declared per phase, and their asymmetry decides when each
  is reconciled.** `typst/generated/status.typ` carries `formalsystem-line-count` AND
  `tests-line-count` (read from the file), and its drift is enforced by `.githooks/pre-commit`,
  which refuses a commit staging any `.lean` path — so it is regenerated in the SAME phase that
  moves a Lean line count, never deferred. The three generated inventory blocks
  (`FormalSystem/Automation/ProofMode/README.md`,
  `FormalSystem/Theorems/ProofMode/README.md`,
  `FormalSystem/Theorems/ProofMode/Congruence/README.md`) and the root `README.md` totals block
  are checked by `check-module-invariants.sh`'s `INV` check, which is NOT commit-blocking in this
  repository (the pre-commit hook runs only `typst-sync-check.sh --counts-only`). They are
  nonetheless regenerated per phase as well, so every phase's module-invariants criterion stays
  absolute against the measured-green baseline instead of carrying INV at a stale value through
  five phases.
- **The `**Tier Justification**:` lines below name this repository's own project gates, never a
  shell-suite subset.** `suite_selection_select` was run ONCE over this plan's whole touched-path
  set and returned a MIXED output: the sentinel `__FULL_SWEEP__` for every `.lean` path and for
  `typst/generated/status.typ`, alongside real agent-system shell-suite basenames
  (`test-check-task-references.sh`, `test-lean-src-roots.sh`, `test-index-entries-schema.sh` and
  others) reached only by the generic markdown mapping for `README.md`,
  `docs/user-guide/proof-mode/modal.md` and the three ProofMode READMEs. Those suites exercise the
  agent system's own scripts and cover no Lean content, so naming them would misdescribe what
  covers these phases. The covering checks named instead are the guarded `lake` build and the
  repository scripts in the baseline table above, and the complete agent-system gate set is
  deferred to the orchestration close.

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

Phases within the same wave can execute in parallel. This plan is fully sequential: the shared
statement must exist before the rules instantiate it, the rules must exist before the table can
name them, the table must carry the rows before the elaborator can select one, the elaborator must
accept `keeping` before a fixture can exercise it, and the documentation describes the finished
clause.

---

### Phase 1: The shared 4/5 statement and its three instances [COMPLETED]

**Goal**: `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` carries modal 5 as a closed TM
schema and the 4/5 shared statement, instantiated at TM `□`, TM⁺ `□` and TM⁺ `⊡`, with no new
import.

**Tasks**:
- [x] In `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean`, append `diamond5` at the
      signature pinned in `## Lean Challenge Statements`. Body, measured at plan time:
      `impTrans (Propositional.contraposition (.axiom [] _ (Axiom.modal_5_collapse A.neg) (FrameClass.base_le fc))) (Propositional.doubleNegation A.diamond.box)`.
      Its docstring states that it is derived from `modal_5_collapse` at `¬A` and cites nothing
      under `FormalSystem/Theorems/Perpetuity/`.
- [x] Declare `structure NecessityS5 {L : Type} {P : L → Type} (kit : Kit L P)` with four
      documented fields: `operator : L → L`, `dual : L → L`,
      `four : ∀ A, P (kit.imp (operator A) (operator (operator A)))` and
      `five : ∀ A, P (kit.imp (dual A) (operator (dual A)))`. Its docstring says these are the
      further members an S5 operator supplies beyond the K core in `NecessityRules`, and that an
      operator without them instantiates the K core alone.
- [x] Declare `tmBoxS5 : NecessityS5 (tmKit fc)` — `operator := Formula.box`,
      `dual := Formula.diamond`, `four := fun A => DerivedAxioms.modal4 A`, `five := diamond5`.
- [x] Declare `plusBoxS5 : NecessityS5 (plusKit fc)` — `operator := PlusFormula.box`,
      `dual := PlusFormula.diamond`, `four := fun A => .axiom [] _ (.modal_4 A) (FrameClass.base_le fc)`,
      `five := fun A => .ofTMSubst (fun _ => A) (diamond5 (Formula.atom (Atom.mkFresh "" 0)))`.
      Note the parenthesisation: the TM schema is APPLIED to the fresh atom before `.ofTMSubst`
      receives it (a plan-time probe that passed the unapplied field reported
      "Application type mismatch").
- [x] Declare `plusStabS5 : NecessityS5 (plusKit fc)` — `operator := PlusFormula.stab`,
      `dual := PlusFormula.dstab`,
      `four := fun A => .axiom [] _ (.stab_4 A) (FrameClass.base_le fc)`,
      `five := fun A => .axiom [] _ (.stab_5 A) (FrameClass.base_le fc)`. `stab_5` is
      `(dstab φ).imp (stab (dstab φ))` — the carrying rule for `⟐` verbatim, read from
      `FormalSystem/PlusLanguage/Axioms.lean`.
- [x] Order the file so the `□` material precedes the `⊡` material and `plusStabS5` sits in a
      section of its own, per `records/proof-mode-architecture.md`'s within-module rule.
- [x] Add NO import to this file. If any name fails to resolve, stop and report rather than adding
      one: the plan-time probe established that `DerivedAxioms.modal4`, `Combinators.impTrans`,
      `Propositional.contraposition` and `Propositional.doubleNegation` are all already reachable
      from this file's existing closure.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only this task's own README paths from the list below.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that exactly one `.lean` file is edited, growing by
roughly 50 lines, with three generated surfaces regenerated alongside it and no new import added.
Confirm by `git status --short` before staging and by comparing against the `Files to modify` list;
if `--emit-inventory` or `--fix` touched anything else, report it rather than staging it. The
figure "63 lines" for this file's current inventory row is this plan's own plan-time reading of
`FormalSystem/Theorems/ProofMode/Congruence/README.md`; re-read the regenerated row rather than
trusting it.

**Tier Justification**: every declaration is additive and no existing signature changes, so the
blast radius is this module plus the `Congruence.lean` aggregator that re-exports it — nothing
else references `NecessityS5` yet — and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.Congruence`
elaborates exactly that set.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` - the diamond5 schema, the NecessityS5 structure, and its three instances tmBoxS5 / plusBoxS5 / plusStabS5
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `.githooks/pre-commit` refuses this phase's commit otherwise
- `FormalSystem/Theorems/ProofMode/Congruence/README.md` - generated inventory block: this file's `Lines` row moves
- `README.md` - generated `dir=FormalSystem` totals block: live line counts move

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode.Congruence`
  exits 0 with zero warnings (CI builds `--wfail`, so a warning is a failure).
- `grep -n 'sorry' FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` finds nothing, and
  `#print axioms` on `diamond5`, `tmBoxS5`, `plusBoxS5` and `plusStabS5` reports only names drawn
  from `{propext, Classical.choice, Quot.sound}`.
- `git diff -- FormalSystem/Theorems/ProofMode/Congruence/Modal.lean | grep '^+import'` is empty.
- `bash scripts/check-module-invariants.sh` reports `ALL CHECKS PASSED`, exit 0 — absolute, the
  gate being green at `a2e8560af`.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 2: The six carrying rules in the Modal and PlusModal modules [COMPLETED]

**Goal**: `boxKeep` and `diamondKeep` exist in TM, and `boxKeep`, `diamondKeep`, `stabKeep` and
`dstabKeep` in TM⁺, each at the signature pinned under `## Lean Challenge Statements`, derived
through one generic contextual wrapper per polarity per language.

**Tasks**:
- [x] In `FormalSystem/Theorems/ProofMode/Modal.lean`, add
      `import FormalSystem.Theorems.ProofMode.Congruence.Modal`. This edge is acyclic and creates
      no upward import: `Congruence/Modal.lean` imports only `Congruence/Boolean.lean`, which
      imports `Congruence/Basic.lean` and `Theorems/ProofMode/PlusRules.lean`, and none of those
      reaches `Theorems/ProofMode/Modal.lean` (read from the import lines at plan time).
      `check-metalogic-cycles.sh` assertion B is untouched because both files sit under
      `FormalSystem/Theorems/`, so no language-directory-to-`Theorems` edge is added.
- [x] Declare `universalKeep (rules : NecessityS5 (tmKit fc)) {A} (h : Γ ⊢[fc] rules.operator A) : Γ ⊢[fc] rules.operator (rules.operator A)`
      with body `ctxMp (thmIn (rules.four A)) h`, and `existentialKeep` with
      `ctxMp (thmIn (rules.five A)) h`. Their docstrings say they are 4 and 5 as scope-carrying
      rules at the level of judgments — a fact enters a scope intact — not as implications.
- [x] Declare `boxKeep := universalKeep tmBoxS5 h` and `diamondKeep := existentialKeep tmBoxS5 h`
      at the pinned signatures, in a `□`-only section placed ahead of anything naming `⊡`.
- [x] In `FormalSystem/Theorems/ProofMode/PlusModal.lean`, declare the TM⁺ `universalKeep` and
      `existentialKeep` (same bodies, `plusKit`), then `boxKeep` and `diamondKeep` from
      `plusBoxS5` in the `□` section, then a section of its own for `⊡`/`⟐` carrying `stabKeep`
      and `dstabKeep` from `plusStabS5`.
- [x] Run the citation gate: a `lake env lean` probe following
      `context/project/lean4/patterns/dependency-tracing.md` Shape 1 (a `collect` fold over
      `ci.type.getUsedConstants ++ (ci.value? (allowOpaque := true)).getUsedConstants`, keeping
      `(allowOpaque := true)` at every call site) from each of the six entries and `diamond5`,
      reporting the closure size and the count of reached constants whose name lies under
      `FormalSystem.Theorems.Perpetuity`. Every one must report 0 hits with a non-trivial closure
      size. Include an existence pre-check on each target name, so a typo cannot produce a
      vacuously clean result.
- [x] Append each author's name to the `Authors:` line of each edited file if not already present
      (these are substantive declaration additions, which earn an entry under
      `docs/development/LEAN_STYLE_GUIDE.md` §4).
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`; then `--emit-inventory`, `git status --short`, and stage only
      this task's own README paths.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that exactly two `.lean` files are edited (one import
line and roughly 35 new lines in `Modal.lean`; roughly 45 new lines in `PlusModal.lean`), and that
the citation scan reports 0 Perpetuity hits for all seven named declarations. Confirm by
`git status --short` and by reading the probe's own output; a non-zero hit count is a blocker for
this phase, not a note.

**Tier Justification**: both files gain only additive declarations plus one import, so the blast
radius is these two modules and the `FormalSystem.Automation.ProofMode` aggregator that consumes
them, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
elaborates that whole set.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Modal.lean` - one import, the TM `universalKeep`/`existentialKeep` wrappers, and the `boxKeep`/`diamondKeep` entries in a `□`-only section
- `FormalSystem/Theorems/ProofMode/PlusModal.lean` - the TM⁺ wrappers, `boxKeep`/`diamondKeep` in the `□` section, then `stabKeep`/`dstabKeep` in a `⊡`/`⟐` section of their own
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; commit-blocking
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory block: the `Modal.lean` and `PlusModal.lean` `Lines` rows move
- `README.md` - generated `dir=FormalSystem` totals block: live line counts move

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
  exits 0 with zero warnings.
- `#print axioms` on each of the six entries reports only names drawn from
  `{propext, Classical.choice, Quot.sound}`; `grep -n 'sorry' ` on both edited files finds nothing.
- The Shape 1 citation probe reports, for `diamond5` and each of the six entries, a non-zero
  closure size and `Perpetuity hits = 0`.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with all assertions PASS — absolute.
- `bash scripts/check-module-invariants.sh` reports `ALL CHECKS PASSED`, exit 0 — absolute.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 3: Modal rows in the carrying table, with language-aware selection [COMPLETED]

**Goal**: `carryRules` carries the four modal rows, `CarryRule.rule` can express a TM⁺-only row,
`carryRule?` skips a row absent in the current language before probing its source operator, and
`CarryingTest.lean`'s row pin and row audit are updated in the same phase.

**Tasks**:
- [x] In `FormalSystem/Automation/ProofMode/Carrying.lean`, change `CarryRule.rule` to
      `Option Name × Name` (the TM slot optional, the TM⁺ slot total) and add a
      `CarryRule.ruleFor : CarryRule → Language → Option Name` accessor that reads the slot for a
      language. Update the field's docstring to say that a `none` TM slot marks a TM⁺-only row.
- [x] Rewrite the four existing temporal rows with `some` on their TM slot. Change nothing else
      about them: same sources, targets, rules and frame flags.
- [x] Add four rows, all `framed := false` (4 and 5 hold at every frame class;
      `FrameClass.base_le fc` suffices, and the only framed rows in the table remain the two
      `next`/`prev` temporal ones):
      `(box, box)` -> `boxKeep`, `(diamond, box)` -> `diamondKeep`, both with both slots;
      `(stab, stab)` -> `stabKeep` and `(dstab, stab)` -> `dstabKeep`, each with `none` for TM.
- [x] Make `carryRule?` language-aware: return `false` for a row whose `ruleFor judgment.language`
      is `none` BEFORE calling `operatorArgs?`. This is forced, not defensive — measured at plan
      time, `operatorArgs? Language.tm.formulaType `stab 1 □⊥` THROWS "operator stab is not
      available at FormalSystem.Syntax.Formula" rather than returning `none`.
- [x] In `carriedFacts`, read the selected row's rule via `ruleFor judgment.language`. Keep the
      `none` arm unreachable by construction (`carryRule?` has already filtered it) and record it
      in `CarryingTest.lean`'s closing comment rather than adding a pinned fixture for it — the
      convention that file already uses for its other unreachable arms.
- [x] Make the rejection message's source list language-aware too: filter
      `carryRules` by target AND by `ruleFor judgment.language |>.isSome`, so a TM diagnostic never
      names a TM⁺-only source.
- [x] Extend the module docstring's `| Source | Target | Rule | Frame |` table with the four new
      rows, in `□` order first and `⊡` second.
- [x] In `FormalSystem/Automation/ProofMode/Meta.lean`, add `| `diamond => "◇"` and
      `| `dstab => "⟐"` to `operatorSymbol`. Read at plan time: the table has rows for
      `allFuture`, `allPast`, `box`, `stab`, `next` and `prev` plus a catch-all
      `| operator => operator.toString`, and `diamond`/`dstab` are absent, so without these two
      lines the rejection message would read "carries only box, diamond-scoped facts into the □
      scope".
- [x] In `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean`, extend the
      `#guard carryRules.map ... == #[...]` inventory pin with the four new
      `(source, target, framed)` triples in table order.
- [x] Amend that file's `run_meta` row audit to iterate only the languages a row supplies: for
      each row, skip a language whose `ruleFor` slot is `none` instead of unconditionally looping
      `[Language.tm, Language.plus]`. Every other assertion in the audit (not-a-derivation-rule,
      fact-is-last, wrong-language, wrong-source, wrong-target, fact-is-kept, wrong-frame-flag)
      stays exactly as written.
- [x] Amend the closing comment: the "no carrying rule enters the {target} scope" arm is noted as
      still unreachable because every target any in-tree `carriedFacts` call site passes
      (`next`, `prev`, `allFuture`, `allPast`, `box`, `stab`) now has rows, and the new
      `ruleFor`-`none` arm is recorded beside it.
- [x] After a green build, `--fix` and stage `typst/generated/status.typ`; then
      `--emit-inventory`, `git status --short`, stage only this task's own README paths.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that `CarryRule.rule`'s only consumers are
`Carrying.lean`'s own `carriedFacts` and `CarryingTest.lean`'s `run_meta` audit. Confirm at
implementation time with `grep -rn 'carryRules\|\.rule\b\|ruleFor' --include='*.lean'
FormalSystem/ Tests/` BEFORE making the type change, and extend this phase's file list if the grep
finds a third consumer rather than leaving it to the build to discover.

**Tier Justification**: `CarryRule.rule`'s type change is the one externally visible signature in
this phase, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.CarryingTest`
elaborates the changed module together with the one enumerated dependent that reads the field.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Carrying.lean` - `rule : Option Name × Name`, the `ruleFor` accessor, language-aware `carryRule?` and rejection-source filter, four new rows, docstring table *(deviation: altered — one import, `FormalSystem.Theorems.ProofMode.PlusModal`, also added: the four new rows' rule names were Unknown constants without it. Acyclic: Carrying.lean is imported only by Automation/ProofMode/Temporal.lean and `Theorems/**` never imports `Automation/**`; `check-metalogic-cycles.sh` re-run green, 3 PASS / 0 FAIL)*
- `FormalSystem/Automation/ProofMode/Meta.lean` - two `operatorSymbol` rows: `diamond` and `dstab`
- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` - the `#guard` row inventory, the `run_meta` audit's per-row language loop, and the closing comment about the unreachable arms
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; commit-blocking
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory block: the `Carrying.lean` and `Meta.lean` `Lines` rows move
- `README.md` - generated `dir=FormalSystem` totals block: live line counts move

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.CarryingTest`
  exits 0 with zero warnings; the `#guard` and `run_meta` audit both pass, which is the existing
  compiled gate deciding whether an inventory row is accepted.
- Every pinned `#guard_msgs` fixture already in `CarryingTest.lean` passes unchanged — the four
  temporal rows' behaviour is untouched.
- `bash scripts/check-module-invariants.sh` reports `ALL CHECKS PASSED`, exit 0 — absolute.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 4: `keeping` on `lmodal_intro` and `lmodal_cases` [COMPLETED]

**Goal**: `lmodal_intro necessity`/`settled` and `lmodal_cases` accept a `keeping [...]` clause
that carries a fact into the body intact, with `using`-stripping unchanged as the default and the
language gate firing before any carrying lookup.

**Tasks**:
- [x] In `FormalSystem/Automation/ProofMode/Modal.lean`, add a private `introduceKeeping`
      following `Temporal.lean`'s function of the same name verbatim:
      `scopedGuarantees` for the `using` terms, `carriedFacts` for the `keeping` terms, then
      `introduceScopeFromProofs scope.operator rule #[] (selected ++ kept) names`.
- [x] Bind `let rule ← scope.rule judgment.language` BEFORE the `carriedFacts` call rather than
      inline in the `introduceScopeFromProofs` argument (where `Temporal.lean` evaluates it), so
      `lmodal_intro settled keeping [...]` under TM reports "settledness requires the TM⁺
      language" rather than reaching a carrying lookup at all. This is the belt-and-braces half
      of the language guard; Phase 3 supplied the other half.
- [x] Add the `keeping` clause to `possibilityCases`: a `keptTerms : Array Syntax` parameter, a
      `carriedFacts judgment scope.operator keptTerms` call, and `guarantees := selectedProofs ++ kept`,
      exactly as `eventualityCases` does.
- [x] Amend `possibilityCases`'s name-count message to
      "expected an alternative name and {formulas.size} scoped assumption names (using, then
      keeping)", matching the temporal family's own pinned wording. Checked at plan time: this
      message is not currently pinned by any `#guard_msgs` fixture, so the amendment breaks
      nothing; Phase 5 pins the amended form.
- [x] Declare a new syntax `lmodalIntroKeeping` with a MANDATORY `keeping` clause and an optional
      trailing `as`, mirroring `ltemporalIntroKeeping`'s shape
      (`&"keeping" ppSpace "[" term,* "]"`), and leave the existing `lmodalIntro` syntax
      untouched. Add an OPTIONAL `(ppSpace &"keeping" ppSpace "[" term,* "]")?` clause in place on
      the existing `lmodalCases` syntax, mirroring `ltemporalCases`.
- [x] Add the matching `elab_rules` arms. `lmodal_intro possibility`/`settled_possibility` keep
      rejecting any scoped-hypothesis list, so the `keeping` form routes only through
      `necessity`/`settled`.
- [x] Add a short `## keeping` note to this module's own docstring, naming the name order (event
      first for cases, then `using` guarantees in order, then `keeping` facts in order) and
      pointing at `Carrying.lean` as the table that decides which fact shape may enter which
      scope. Do not edit `Temporal.lean`'s docstring.
- [x] Add no new `throwError` path. Every diagnostic on the new code path is an existing message
      (`carriedFacts`'s three, `scope.rule`'s language error, and
      `introduceScopeFromProofs`'s name-count error), plus the one amended message above. If a new
      one proves unavoidable, it gets its own `#guard_msgs` fixture in Phase 5 — the task
      description requires that for every new `throwError`.
- [x] After a green build, `--fix` and stage `typst/generated/status.typ`; then
      `--emit-inventory`, `git status --short`, stage only this task's own README paths.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that one `.lean` file is edited and that no existing
`lmodal_*` fixture changes meaning. Confirm by building
`BimodalTest.Automation.ProofModeTest`, the aggregator that imports every ProofMode fixture, and
by reading its output for any newly failing `#guard_msgs` — a changed message in an existing
fixture is a blocker for this phase, not a note.

**Tier Justification**: the change is a new parser rule and one amended message on the
`lmodal_intro`/`lmodal_cases` surface, whose enumerated direct dependents are the sibling
elaborator modules re-exported by `FormalSystem.Automation.ProofMode` and the fixtures aggregated
by `Tests/BimodalTest/Automation/ProofModeTest.lean`, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates exactly that set.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Modal.lean` - `introduceKeeping`, the `keeping` clause on `possibilityCases`, the amended name-count message, the `lmodalIntroKeeping` syntax, the optional `keeping` on `lmodalCases`, the new `elab_rules` arms, and the docstring note *(deviation: altered — one import, `FormalSystem.Automation.ProofMode.Carrying`, also added: `carriedFacts` lives there and this module did not previously import it. Acyclic: `Carrying.lean` reaches only `Meta.lean` and `Theorems/**`, never `Automation/ProofMode/Modal.lean`; full `lake build` green)*
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; commit-blocking
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory block: the `Modal.lean` `Lines` row moves
- `README.md` - generated `dir=FormalSystem` totals block: live line counts move

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with zero warnings, and every pre-existing `#guard_msgs` fixture under
  `Tests/BimodalTest/Automation/ProofMode/` passes unchanged.
- `bash scripts/check-module-invariants.sh` reports `ALL CHECKS PASSED`, exit 0 — absolute.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 5: Acceptance fixtures and pinned diagnostics [COMPLETED]

**Goal**: `ModalTest.lean` shows a `□` fact and a `◇` fact used intact inside a `□` body, with the
TM⁺ `⊡`/`⟐` mirror, and pins the rejection of a merely current fact; `AxiomAuditTest.lean` carries
a row for the new tactic form in each language.

**Tasks**:
- [x] In `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean`, add a `## Carrying facts into a
      scope` section with positive fixtures:
      `[A.box] ⊢[fc] A.box.box` by `lmodal_intro necessity using [] keeping [hA] as hA`;
      `[A.diamond] ⊢[fc] A.diamond.box` the same way;
      the TM⁺ mirrors at `⊡` and `⟐` over `PlusDerivationTree`;
      and one mixed fixture showing that a `using` body loses its operator while a kept fact does
      not, with names following "`using`, then `keeping`" order (modelled on `CarryingTest.lean`'s
      own `(A.and B.allFuture).next` fixture).
- [x] Add a `lmodal_cases ... keeping [...]` fixture: a `□` fact kept intact inside the
      alternative opened from a `◇` fact.
- [x] Add the negative fixtures, each `#guard_msgs`-pinned. Run each one first and paste the
      compiler's own message; never guess an interpolated message:
      a merely current fact rejected by `lmodal_intro necessity using [] keeping [hCurrent]`
      (expected shape: "`keeping` carries only □, ◇-scoped facts into the □ scope; … needs its own
      preservation rule" — the two operator symbols come from Phase 3's `operatorSymbol` rows);
      `lmodal_intro settled keeping [h]` on a TM goal reporting "settledness requires the TM⁺
      language"; and the amended
      "expected an alternative name and N scoped assumption names (using, then keeping)".
- [x] Keep every existing fixture in the file byte-identical. The DONE WHEN requires the existing
      acceptance tests to keep passing unchanged, and the leak test
      (`fail_if_success lexact hCurrent`) is the fixture that shows stripping is still the default.
- [x] In `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean`, add one new named `def` per
      language for a `keeping` script — a TM one beside `modalK` and a TM⁺ one beside `plusModal`
      — each with its own `#guard_msgs`-pinned `#print axioms` row. Add new rows; do NOT widen an
      existing row (that file's module docstring warns that widening a `[propext]`-only row
      deletes evidence). Read each pinned profile from the compiler's own output.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ` — `tests-line-count` is one of the fields it carries, so a
      Tests-only phase moves it too, and `.githooks/pre-commit` fires on any staged `.lean` path.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that two test files are edited and that no generated
inventory block moves (checked at plan time: no `<!-- BEGIN GENERATED: inventory -->` block covers
`Tests/BimodalTest/`, and the root `README.md` totals block is `dir=FormalSystem`). Confirm with
`bash scripts/check-module-invariants.sh --emit-inventory --check` reporting `PASS INV` without a
regeneration run in this phase; if it reports drift, add the drifting path to this phase's file
list and regenerate.

**Tier Justification**: the edits are confined to two test modules that nothing imports, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates both of them together with the aggregator that is their only dependent.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` - the carrying fixtures (TM `□`/`◇`, the TM⁺ `⊡`/`⟐` mirror, the mixed `using`+`keeping` order, the `lmodal_cases` form) and three pinned negative fixtures
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` - one new named `def` per language for the modal `keeping` script, each with its own pinned `#print axioms` row
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `tests-line-count` moves and the hook is commit-blocking

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with zero warnings; every `#guard_msgs` fixture in both files passes.
- `git diff -- Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` shows additions only within
  the pre-existing fixtures' region — no pre-existing `example` or pinned message is altered.
- `bash scripts/check-module-invariants.sh` reports `ALL CHECKS PASSED`, exit 0 — absolute.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 6: Guide, READMEs, and the gate sweep [COMPLETED]

**Goal**: the user guide and both ProofMode READMEs describe the `keeping` clause and the four new
rows, every generated surface is current, and the repository's own gates are read per check against
the recorded baselines.

**Tasks**:
- [x] In `docs/user-guide/proof-mode/modal.md`, add a `keeping` section mirroring
      `docs/user-guide/proof-mode/temporal.md`'s, add `keeping [k₁, …]` to the command-table rows
      for `lmodal_intro necessity`/`settled` and `lmodal_cases`, state the name order (event
      first for cases, then `using` guarantees, then kept facts), say that stripping stays the
      default so existing scripts keep their meaning, and add one worked example. Point at the
      checked examples in `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean`.
- [x] In `FormalSystem/Automation/ProofMode/README.md`, update the hand-written descriptions for
      `Modal.lean` (it now holds the modal `keeping` path) and `Carrying.lean` (its table now
      carries modal rows and a per-language rule slot), and extend the `Carrying.lean` paragraph
      in the `## Module inventory` section with the `run_meta` row audit as the acceptance gate
      for a new row and the `Option`-slot convention for a language-specific row.
- [x] In `FormalSystem/Theorems/ProofMode/README.md`, update the `Modal.lean` and `PlusModal.lean`
      descriptions and their `## Module inventory` paragraphs to name the carrying rules, and
      extend the `Congruence/` paragraph to name `NecessityS5` beside `NecessityRules`.
- [x] In `FormalSystem/Theorems/ProofMode/Congruence/README.md`, update the `Modal.lean`
      description to name the shared 4/5 statement.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      and stage only this task's own README paths. Then
      `bash scripts/check-module-invariants.sh --emit-inventory --check` must report `PASS INV`.
      *(Run: "no generated inventory block needed a rewrite" — no `.lean` line count moved in this
      documentation-only phase, so the root `README.md` totals block did not drift. The
      hand-written Description cells edited above were preserved across the run, as
      `check-module-invariants.sh` carries an existing description forward. `--emit-inventory
      --check` then reported `PASS INV`, exit 0.)*
- [x] Run `bash scripts/readme-lint.sh` and compare its new-stale count against the 9 rows
      recorded in `## Decisions`. Bump the `*Last verified:*` stamp to the commit's own date on
      exactly the READMEs this task touched that the run reports newly stale — candidates, checked
      at plan time, are `FormalSystem/Theorems/ProofMode/Congruence/README.md` (stamped
      2026-11-27), `FormalSystem/Theorems/ProofMode/README.md`,
      `FormalSystem/Automation/ProofMode/README.md` and `FormalSystem/Theorems/README.md` (all
      stamped 2026-11-28, so each goes stale only if this task's last commit to its directory is
      dated later). Do NOT bump `FormalSystem/README.md` or
      `FormalSystem/Automation/README.md`: both carry grandfathered rows in
      `scripts/readme-date-baseline.txt` (at 2026-10-02 and 2026-09-21), and refreshing a stamp
      permanently un-grandfathers that row. Prune no baseline row.
      *(No stamp was bumped: `readme-lint.sh` reports no ProofMode README and not
      `FormalSystem/Theorems/README.md` as stale at all, so none of the four candidates went
      newly stale. The grandfathered rows were left untouched and no baseline row was pruned.)*
- [x] Tick this plan's `## Testing & Validation` checklist, each box against the evidence that
      actually discharged it.
- [x] Final sweep, read per check rather than by any single exit code: module invariants, INV,
      import layering and typst counts absolute; `readme-lint.sh` baseline-relative.

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that the only `.lean`-derived surfaces still drifting are
the four generated inventory blocks, and that `readme-lint.sh`'s new-stale count returns to
exactly the 9 recorded rows after the stamp bumps. Confirm by running
`--emit-inventory --check` and `readme-lint.sh` and reading their own output; if the new-stale
count exceeds 9, name the extra rows and bump only those this task touched.

**Files to modify**:
- `docs/user-guide/proof-mode/modal.md` - the `keeping` section, the command-table rows, the name order, and one worked example
- `FormalSystem/Automation/ProofMode/README.md` - `Modal.lean` and `Carrying.lean` descriptions, the `Carrying.lean` inventory paragraph, the regenerated block, and the `Last verified` stamp if newly stale
- `FormalSystem/Theorems/ProofMode/README.md` - the Modal.lean / PlusModal.lean / Congruence paragraphs, the regenerated block, and the Last verified stamp if newly stale
- `FormalSystem/Theorems/ProofMode/Congruence/README.md` - the `Modal.lean` description, the regenerated block, and the `Last verified` stamp if newly stale
- `FormalSystem/Theorems/README.md` - the `Last verified` stamp only, and only if `readme-lint.sh` reports it newly stale
- `README.md` - the regenerated `dir=FormalSystem` totals block
- `specs/944_proof_mode_s5_aware_box_scopes/plans/01_s5-aware-box-scopes.md` - the Testing & Validation checklist and the phase status markers

**Verification**:
- Scoped touched-path check, this phase's own in-dispatch obligation:
  `bash .claude/scripts/verify-touched.sh docs/user-guide/proof-mode/modal.md FormalSystem/Automation/ProofMode/README.md FormalSystem/Theorems/ProofMode/README.md FormalSystem/Theorems/ProofMode/Congruence/README.md FormalSystem/Theorems/README.md README.md`
  with this phase's own paths passed explicitly, never the no-argument form (whose default
  derivation would sweep in every sibling task's edits on this shared tree).
- The complete gate set is DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not independently run here. This phase records that
  deferral in its own verification notes rather than invoking the full battery.
  **Recorded discharge**: the narrowing `verify-touched.sh --task-dir … <PATH…>` form ran over
  this phase's own four markdown paths and exited 1, reporting 4 NEW failing suites — all four
  provably outside this task's edit scope, which touched zero `.claude/**` and zero
  `agent-system/**` paths. `test-lint-postflight-boundary.sh` and `test-task-lookup-lib.sh` fail
  because `agent-system/extensions/core` does not exist in this repository at all (it is a
  deploy-only target, the source store absent by design);
  `test-specs-artifact-corpus.sh`'s 12 zero-length files are 11 pre-existing
  `specs/archive/**/.gitkeep` placeholders plus one stray archived `state.json`, none of them
  this task's; `test-return-meta-status-vocabulary.sh` is a repo-level enum-completeness check.
  This is exactly the misdescription `## Decisions` predicted: those suites are reached only by
  the generic markdown mapping and cover no Lean content. `docs/user-guide/proof-mode/modal.md`
  was additionally classified OWED (no map row) and recorded in this task's own
  `records/full-sweep-owed.jsonl`, deferred to the once-per-batch close, never forgiven.
  `FormalSystem/Theorems/README.md` and the root `README.md` were NOT touched in this phase —
  no `.lean` line count moved and no stamp went stale — so neither appears in the scoped
  invocation.
- `bash scripts/check-module-invariants.sh` reports `ALL CHECKS PASSED`, exit 0, and
  `--emit-inventory --check` reports `PASS INV`, exit 0 — both absolute, both green at
  `a2e8560af`.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with all assertions PASS — absolute.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.
- `bash scripts/readme-lint.sh` reports no MORE than the recorded baseline of 9 new stale dates
  and 0 new missing dates, with its exit status read and the finding list compared row by row —
  baseline-relative, the gate being RED at `a2e8560af`. Its exit status is 1 at the baseline, so a
  bare "exits 0" reading of this gate is wrong by construction.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` (unscoped) exits 0 with
  zero warnings. Reserved for this phase.

---

## Lean Challenge Statements

The seven signatures below were compiled standalone against the live tree at starting commit
`a2e8560af` with `lake env lean`: every declaration elaborated, with `declaration uses 'sorry'` as
the only diagnostic. They are the contract — a same-named but weaker restatement is a
plan-compliance defect, not a deviation (`rules/plan-compliance.md`, "Statement Fidelity").

`boxKeep` and `diamondKeep` each name two declarations, one per language namespace, following the
convention the merged temporal rows already use (`futureKeep`, `pastKeep`, `nextKeep`, `prevKeep`
are each declared in both `FormalSystem.Theorems.ProofMode` and
`FormalSystem.PlusLanguage.ProofMode`), because `Language.ruleName` selects between a TM/TM⁺ name
pair. A tool keying its identifier set on the bare declaration name therefore sees five entries,
not seven; see `## Risks & Mitigations` for the advisory-only consequence.

```lean
import FormalSystem.Theorems.ProofMode.PlusModal
import FormalSystem.Theorems.ProofMode.Congruence.Modal

namespace FormalSystem.Theorems.ProofMode.Congruence

open FormalSystem.Syntax FormalSystem.ProofSystem

/-- Modal 5 as a closed TM schema, derived from `modal_5_collapse` at `¬A` and citing nothing
under `FormalSystem/Theorems/Perpetuity/`. -/
def diamond5 {fc : FrameClass} (A : Formula) : ⊢[fc] A.diamond.imp A.diamond.box := sorry

end FormalSystem.Theorems.ProofMode.Congruence

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

/-- Modal 4 as a scope-carrying rule: a `□` fact enters a `□` scope intact. -/
def boxKeep {fc : FrameClass} {Γ : FormalSystem.Syntax.Context} {A : Formula}
    (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.box.box := sorry

/-- Modal 5 as a scope-carrying rule: a `◇` fact enters a `□` scope intact. -/
def diamondKeep {fc : FrameClass} {Γ : FormalSystem.Syntax.Context} {A : Formula}
    (h : Γ ⊢[fc] A.diamond) : Γ ⊢[fc] A.diamond.box := sorry

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)

/-- Modal 4 in TM⁺, from the primitive `modal_4`. -/
def boxKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ A.box) : PlusDerivationTree fc Γ A.box.box := sorry

/-- Modal 5 in TM⁺, transferred from the TM schema. -/
def diamondKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ A.diamond) : PlusDerivationTree fc Γ A.diamond.box := sorry

/-- Stability 4, from the primitive `stab_4`. -/
def stabKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ (PlusFormula.stab A)) :
    PlusDerivationTree fc Γ (PlusFormula.stab (PlusFormula.stab A)) := sorry

/-- Stability 5, the primitive `stab_5` verbatim. -/
def dstabKeep {fc : FrameClass} {Γ : PlusContext} {A : PlusFormula}
    (h : PlusDerivationTree fc Γ A.dstab) :
    PlusDerivationTree fc Γ (PlusFormula.stab A.dstab) := sorry

end FormalSystem.PlusLanguage.ProofMode
```

## Testing & Validation

- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
      warnings (CI builds `--wfail`). *(Phase 6 final run: exit 0, "Build completed successfully
      (3027 jobs)", 0 `error:` and 0 `warning:` lines over both captured streams; `.olean` newer
      than source for every touched module. Also run green at every phase end, 1-5.)*
- [x] No `sorry`, no new axiom declaration, and no vacuous definition in any file this task edits.
      *(`lean-sorry-census.sh` over the resolved source roots: `sorry_count: 0`. `axiom_count` 14,
      identical to the starting commit's 12 + 2. The two `:= True`/`:= trivial` grep hits
      (`Semantics/PointTransport.lean:215`, `Examples/TemporalStructures.lean:495`) both pre-exist
      at `a2e8560af`, in files this task does not touch; zero introduced here.)*
- [x] `#print axioms` on `diamond5` and all six carrying entries reports only names drawn from
      `{propext, Classical.choice, Quot.sound}`. *(`diamond5` `[propext]`; TM `boxKeep`/
      `diamondKeep` `[propext]`; all four TM⁺ entries `[propext, Quot.sound]` — identical to the
      plan's plan-time structure-route table. `tmBoxS5` `[propext]`, `plusBoxS5` and `plusStabS5`
      `[propext, Quot.sound]`.)*
- [x] The Shape 1 citation probe reports `Perpetuity hits = 0`, with a non-zero closure size, for
      `diamond5` and each of the six entries. *(58 `FormalSystem.Theorems.Perpetuity` constants
      visible in the probe's environment, so the prefix filter is not vacuously clean; closures
      430-678 constants; `Perpetuity hits = 0` for all seven, each name existence-checked first.)*
- [x] `CarryingTest.lean`'s `#guard` row inventory and `run_meta` row audit both pass with eight
      rows, and every pre-existing `#guard_msgs` fixture in that file passes unchanged.
      *(`lake build BimodalTest.Automation.ProofMode.CarryingTest` exit 0, 0 errors, 0 warnings —
      a `#guard` or `#guard_msgs` failure is an error, so the green build is the verdict.)*
- [x] `ModalTest.lean` shows a `□` fact and a `◇` fact used intact inside a `□` body, with the TM⁺
      `⊡`/`⟐` mirror, and pins the rejection of a merely current fact. *(Six positive fixtures —
      `□`, `◇`, `⊡`, `⟐`, the mixed `using`+`keeping` order, and the `lmodal_cases` form — plus
      three pinned negative fixtures, each message read from the compiler's own output.)*
- [x] Every pre-existing acceptance fixture under `Tests/BimodalTest/Automation/ProofMode/` passes
      unchanged. *(`lake build BimodalTest.Automation.ProofModeTest` exit 0, 0 warnings, at both
      Phase 4 and Phase 5. `git diff` on `ModalTest.lean` and `AxiomAuditTest.lean` shows zero
      removed lines, so no pre-existing `example` or pinned message was altered.)*
- [x] Every new or amended `throwError` message has a `#guard_msgs` fixture, or is recorded as
      unreachable-by-construction in `CarryingTest.lean`'s closing comment with the reason.
      *(No NEW message string was added. The one amended message is pinned in `ModalTest.lean`;
      the `ruleFor`-`none` arm reuses the existing "no carrying rule enters the … scope" text and
      is recorded as unreachable-by-construction in `CarryingTest.lean`'s closing comment.)*
- [x] `bash scripts/check-module-invariants.sh` reports `ALL CHECKS PASSED`, exit 0, and
      `--emit-inventory --check` reports `PASS INV`. *(Both read in Phase 6: `ALL CHECKS PASSED`
      exit 0, and `PASS INV every generated inventory block is current, every hand-maintained one
      is exhaustive` exit 0. Absolute, the gate being green at `a2e8560af`.)*
- [x] `bash scripts/check-metalogic-cycles.sh` exits 0 with all assertions PASS. *(3 PASS,
      0 FAIL, exit 0 — re-run after the `Carrying.lean` import addition specifically.)*
- [x] `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0.
      *(Read at every phase end; `--fix` run before each `.lean`-staging commit, per the
      `.githooks/pre-commit` risk row.)*
- [x] `bash scripts/readme-lint.sh` reports no more than the recorded baseline of 9 new stale
      dates and 0 new missing dates. *(`RESULT: FAIL (9 new stale dates, 0 new missing dates)`,
      exit 1 — exactly the recorded baseline, read baseline-relative as the plan requires. No
      ProofMode README and not `FormalSystem/Theorems/README.md` appears in the stale list at all,
      so no `Last verified` stamp needed bumping; `FormalSystem/README.md` and
      `FormalSystem/Automation/README.md` were left grandfathered and no baseline row was pruned.)*

## Artifacts & Outputs

- `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` — `diamond5`, `NecessityS5`, and the
  instances `tmBoxS5`, `plusBoxS5`, `plusStabS5`.
- `FormalSystem/Theorems/ProofMode/Modal.lean` — the TM contextual wrappers and the `boxKeep`,
  `diamondKeep` entries.
- `FormalSystem/Theorems/ProofMode/PlusModal.lean` — the TM⁺ wrappers and the `boxKeep`,
  `diamondKeep`, `stabKeep`, `dstabKeep` entries.
- `FormalSystem/Automation/ProofMode/Carrying.lean` — `rule : Option Name × Name`, the `ruleFor`
  accessor, language-aware selection, and the four modal rows.
- `FormalSystem/Automation/ProofMode/Meta.lean` — `operatorSymbol` rows for `diamond` and `dstab`.
- `FormalSystem/Automation/ProofMode/Modal.lean` — the `keeping` clause on `lmodal_intro` and
  `lmodal_cases`.
- `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` — the carrying fixtures and three pinned
  negative fixtures.
- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` — the eight-row inventory pin, the
  per-row language loop in the audit, and the amended closing comment.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — one new pinned row per language
  for the modal `keeping` script.
- `docs/user-guide/proof-mode/modal.md` — the `keeping` section and the command-table rows.
- `FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Theorems/ProofMode/README.md`,
  `FormalSystem/Theorems/ProofMode/Congruence/README.md`, `README.md` — regenerated inventory
  blocks and updated descriptions.
- `typst/generated/status.typ` — regenerated counts.
- `specs/944_proof_mode_s5_aware_box_scopes/summaries/01_s5-aware-box-scopes-summary.md` — the
  implementation summary.

## Rollback/Contingency

Each phase commits atomically, so `git revert` of a phase's own commit is the ordinary route and
needs no snapshot. A rollback that would discard UNCOMMITTED work takes the snapshot-then-rollback
recipe in `context/contracts/recovery.md`'s rollback rung first — never a bare precautionary
`git-snapshot.sh`; an ordinary defensive checkpoint before risky work uses `--no-revert`, which is
durable without reverting the working tree.

Three contingencies, in the order they would be reached:

1. **The shared-statement route does not elaborate as Phase 1 specifies.** The recorded fallback is
   the six concrete per-language rules with no shared structure, each from its own axiom or
   derivation — measured at plan time, all six elaborate, with TM⁺ `boxKeep`/`stabKeep`/`dstabKeep`
   at `[propext]` and TM⁺ `diamondKeep` at `[propext, Quot.sound]`. The cost is the
   state-once-per-operator requirement, which then belongs to
   `proof_mode_abstract_frontend_interface`. Taking this fallback is a plan deviation on a `.lean`
   file, so per `rules/plan-compliance.md` it is raised as a `[BLOCKED]` phase first, not silently
   substituted.
2. **The `CarryRule` type change turns out to have a third consumer.** Phase 3's Scope Hypothesis
   grep is run before the change precisely so this is found at authoring time; if it is found, the
   consumer joins that phase's file list rather than the change being narrowed.
3. **The elaborator half (Phases 4-6) must yield.** Phases 1-3 are independently complete and
   independently valuable: the rules exist as pure rules and the table carries their rows, which is
   the "rule theory" half of this record's own STREAM. Close Phases 4-6
   `[COMPLETED WITH EXCLUSIONS]` with a `#### Reasoned Exclusions` record enumerating the excluded
   items, and read the Testing & Validation checklist over the rule-theory half alone.
