# Implementation Plan: Task #945

- **Task**: 945 - Proof mode: cross-modal scopes from MF and TF
- **Status**: [NOT STARTED]
- **Effort**: 8 hours
- **Dependencies**: `proof_mode_s5_aware_box_scopes` (hard; **satisfied** — status `completed`, and the `CarryRule` table it was to establish is live in `FormalSystem/Automation/ProofMode/Carrying.lean`)
- **Research Inputs**: specs/945_proof_mode_cross_modal_scopes_mf_tf/reports/01_cross-modal-scopes-mf-tf.md
- **Artifacts**: plans/01_cross-modal-scopes-mf-tf.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `6f55bac98d1118c5a2b062d71a41a93c42decb03` (branch `dev/m7-ladder-continuation`)

## Overview

`ltemporal_intro future|past ... keeping [h]` currently rejects a `□` hypothesis: the carrying
table has no row whose target is `G` or `H` and whose source is `box`. This plan adds exactly two
rows to that one shared table, supplies the four contextual scope rules the rows name (two per
language), and supplies the closed schemata those rules apply — reaching *down* to
`Combinators.temporalFutureDerived` for TF in the future direction and deriving its past mirror
locally by `time_reflection`, so the proof-mode rule layer cites nothing under
`FormalSystem/Theorems/Perpetuity/`. No elaborator changes, no new tactic syntax, and no new
`throwError` path. Done when `lmodal_intro` composed with a temporal scope derives MF- and
TF-shaped goals in both time directions and in both languages without leaving the mode, the two
rows pass `CarryingTest.lean`'s own `run_meta` row audit and `#guard` key pin, a bare current fact
is still rejected with a pinned message, and the guide and both ProofMode READMEs record the new
capability.

### Research Integration

Every declaration scheduled below was **re-compiled at plan time against the live tree at the
starting commit** via `lean_run_code`, not carried from the report: the nine pinned Challenge
signatures elaborate standalone with `declaration uses 'sorry'` as the only diagnostic; the five
TM bodies compile at `[propext]` over imports `FormalSystem.Theorems.ProofMode.Boolean` +
`FormalSystem.Theorems.Combinators`, with a `run_cmd` probe over
`env.header.moduleNames` reporting an **empty** `FormalSystem.Theorems.Perpetuity*` set in that
closure; the six TM⁺ bodies compile at `[propext, Quot.sound]` over
`FormalSystem.Theorems.ProofMode.PlusRules` with an equally empty Perpetuity closure; and both
DONE-WHEN end-to-end shapes compile at `[propext, Classical.choice, Quot.sound]`. See
`## Decisions`, "Plan-time measurements", for every figure.

The report's findings this plan is built on:

- **TF is the carrying rule, not MF.** A `CarryRule` row with source `S` and target `T` names a
  rule proving `Γ ⊢ T (S P)` from `Γ ⊢ S P` — for a `□` fact entering a `G` scope that is
  `Γ ⊢ G(□P)` from `Γ ⊢ □P`, which is TF. MF (`□φ → □Gφ`) proves a `□`-headed conclusion and does
  not fit a row at all; it enters as TF's own derivation source and as the goal shape the mode
  must *reach* through a `□` scope wrapping a `G` scope.
- **The elaborators already do the work.** `carriedFacts` is called from `introduceKeeping` and
  `eventualityCases` in `Automation/ProofMode/Temporal.lean` and from `introduceKeeping` and
  `possibilityCases` in `Automation/ProofMode/Modal.lean`. All four get the new capability for
  free once the rows exist, so `□` facts also become keepable across `ltemporal_cases` and
  `ladvance` — a bonus the DONE WHEN does not ask for, covered by one fixture.
- **`ModalTemporalBoolean.lean` is presently TM⁺-only and presently cites Perpetuity.** Its six
  closed TM⁺ schemata include `boxToFuture`/`boxToPast`, which are `.ofTMSubst` transfers of
  `FormalSystem.Theorems.Perpetuity.boxToFuture`/`boxToPast` — precisely the citation this task
  is told to avoid. Re-deriving them from MF + modal T reports the identical axiom profile, so
  clearing that citation is free.
- **Two pinned fixtures and one pinned key list mechanically enumerate the table**, so they move
  with the rows rather than as fallout. There is direct precedent: the predecessor record updated
  `ModalTest.lean:129` from a one-symbol to a two-symbol source list when it added the `(◇,□)`
  row.

Two report claims were **corrected** at plan time; both are recorded in this task's
`issues.jsonl` and reflected below:

- The report's risk table states that `Rewriting.lean` reaches a new `PlusModalTemporalBoolean`
  "via `PlusTemporal` → `Automation/ProofMode/Temporal.lean`", concluding it needs no edit. The
  edge runs the other way: `Automation/ProofMode/Temporal.lean:9` imports `Rewriting.lean`, and
  `Rewriting.lean:10` imports `FormalSystem.Theorems.ProofMode.ModalTemporalBoolean` directly.
  Its `scopeConvert` resolves `FormalSystem.PlusLanguage.ProofMode.boxToFuture`,
  `boxToPast`, `boxIteration`, `futureIteration` and `pastIteration` as checked `` `` `` name
  literals, so relocating the TM⁺ schemata breaks that file unless its import is swapped.
  `Rewriting.lean` is therefore in scope for one import line.
- The report's Finding 7 enumerates only the two `#guard_msgs` message pins. A third mechanical
  pin exists: the `#guard carryRules.map (fun row => (row.source, row.target, row.framed)) == #[…]`
  key-list assertion at `CarryingTest.lean:24-28`, which enumerates all eight current rows and
  gains two entries.

### Prior Plan Reference

No prior plan for this record. The predecessor record's own plan
(`specs/944_proof_mode_s5_aware_box_scopes/plans/01_s5-aware-box-scopes.md`, `[COMPLETED]`) was
read for calibration only, and three of its lessons are carried forward rather than rediscovered:
every Lean-touching phase regenerates `typst/generated/status.typ` in that same phase because
`.githooks/pre-commit` is installed and refuses otherwise; `readme-lint.sh` is RED at HEAD so its
criterion is phrased baseline-relative throughout; and `--emit-inventory` rewrites every
registered block tree-wide, so the staging step is `git status --short` followed by an explicit
file list, never a directory add.

### Roadmap Alignment

No `roadmap_path` was supplied with this dispatch and no roadmap flag is set, so no roadmap was
consulted. The record's own placement is carried in the task description: MILESTONE M1 (part 2 of
3) of `records/proof-mode.md`, STREAM "bimodal scopes", in the internal chain
`proof_mode_s5_aware_box_scopes` → `proof_mode_cross_modal_scopes_mf_tf` →
`proof_mode_always_sometimes_scopes`.

## Goals & Non-Goals

- **Goals**:
  - `boxFutureKeep`, `boxPastKeep` -- the two contextual scope rules carrying a `□` fact into a `G` or `H` scope, one declaration of each name per language namespace.
  - `temporalFuture` -- TF in TM⁺, transferred from the TM schema by `.ofTMSubst`.
  - `temporalPast` -- TR, the past mirror of TF, in TM and in TM⁺, each derived locally by `time_reflection`.
  - `boxToFuture`, `boxToPast` -- the Perpetuity-free TM pair (`□φ → Gφ`, `□φ → Hφ`) and the TM⁺ transfers of them that replace the current Perpetuity-cited bodies.
- **Non-Goals**:
  - A new `FormalSystem/Automation/ProofMode/ModalTemporalBoolean.lean`. The declared `file_scope`
    names one, but `records/proof-mode-architecture.md`'s "Where the work sits" row assigns the
    carrying mechanism to **one shared** table, `carryRules` in
    `FormalSystem/Automation/ProofMode/Carrying.lean`, "keyed by source and target operator and
    shared with the two scope records above", adding "a row only names its rule, which is filed by
    the families its statement names". This task adds no tactic, no syntax and no elaborator, so a
    tactic-side interaction module would be an empty file whose only content duplicates a row
    belonging in the shared table.
  - `always`/`sometimes` targets. The architecture record's interaction row names `□`-facts
    crossing into `G`, `H` **and always** scopes, but M1's third record,
    `proof_mode_always_sometimes_scopes`, owns the always/sometimes half.
  - `(□, X)` and `(□, Y)` rows. `lstep future|past` passes target `next`/`prev`; no row is added
    there, so `□` into an adjacent-point scope stays rejected and `CarryingTest.lean:115` is
    untouched. The DONE WHEN names only `G` and `H`.
  - A TM `temporalFuture` alias. TF already exists below the ProofMode tree as
    `FormalSystem.Theorems.Combinators.temporalFutureDerived`, Perpetuity-free; the architecture
    record's own rule is that a proof-mode module "reaches *down* for the schemata they apply",
    so a same-statement alias inside the tree would duplicate a schema rather than file one.
  - A TM `modalPast` (`□φ → □Hφ`) formula. Nothing in this task consumes it: the MF-shaped past
    mirror goal `□(HA)` is reached by *composing* a `□` scope with an `H` scope, which is the
    DONE WHEN's own criterion, not by citing a closed MR schema.
  - A new `AxiomAuditTest.lean` row. That file's docstring fixes its shape as "one representative
    script per tactic family"; this task adds no tactic and no family, and its module docstring
    warns that widening an existing `[propext]`-only row deletes the only evidence that the
    boundary sits where it does. The end-to-end axiom profiles are instead recorded in
    `## Decisions` from plan-time measurement.
  - New rows in `docs/theorem-index.md`. The DONE WHEN does not ask for them, and
    `check-module-invariants.sh` C15 checks only rows that are present.
  - Re-filing MF/TF/MR/TR as formulas into a below-the-tree interaction module. See
    `## Decisions`, "The layer test and the one closed schema this plan leaves inside the tree".

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `.githooks/pre-commit` is installed (`git config core.hooksPath` = `.githooks`) and refuses any commit staging a `.lean` path while `typst/generated/status.typ` has drifted | H | H | Every Lean-touching phase (1-4) carries `typst/generated/status.typ` in its own `Files to modify` and runs `bash scripts/typst-sync-check.sh --fix` after a green build, in that same phase. `--fix` reads the built library, so the order is build, then `--fix`, then stage. |
| Relocating the six TM⁺ schemata out of `ModalTemporalBoolean.lean` breaks `Rewriting.lean`, whose `scopeConvert` resolves five of their names as checked `` `` `` literals and which imports that module **directly** | H | H | Phase 2 swaps `Rewriting.lean:10` to `PlusModalTemporalBoolean` in the same atomic batch as the relocation, and its verification builds `FormalSystem.Automation.ProofMode`, whose closure contains `Rewriting.lean`. The report's claim that this file needs no edit was measured false at plan time. |
| `Carrying.lean`'s own `` `` `` literals for the four new rule names fail to resolve because the new modules are not in its import closure | H | M | Measured chain at plan time: `Carrying.lean` imports `PlusTemporalZTime` → `PlusTemporal` → (after Phase 2) `PlusModalTemporalBoolean` → `ModalTemporalBoolean`, so both homes are transitively reachable. If a literal still fails, add the explicit import to `Carrying.lean`, which Phase 3 already edits — do not work around it by moving a declaration. |
| `CarryingTest.lean`'s `#guard` key pin, and the two `#guard_msgs` rejection messages whose text is a mechanical read-out of the table, break the moment a row lands | H | H | All three are edited in Phase 3, the **same** phase and commit as the rows, never treated as fallout. The file-layout rule explicitly permits touching an inventory line in a shared file. |
| The rendered source list in the two messages depends on row order in `carryRules`, so an inserted (rather than appended) row silently changes the pinned text | M | H | Phase 3 appends both rows **after** the existing eight, fixing the lists to `G, □` and `H, □` — the same table-order behaviour `ModalTest.lean:129`'s `□, ◇` already exhibits. Phase 3 carries a Scope Hypothesis requiring the pinned text be read from the compiler's own output, never typed from this plan. |
| `check-module-invariants.sh` is already RED at HEAD, with `FAIL INV` as its only failing group | M | H | Measured at plan time: exit 1, 56 PASS groups, one FAIL — three stale generated inventory blocks (`FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Tactic/README.md`, root `README.md`). Every criterion naming this gate is phrased **per check**: `INV` baseline-relative, every other group absolute. A bare "exits 0" reading is wrong by construction at this commit. |
| `--emit-inventory` regenerates `FormalSystem/Tactic/README.md`, a pre-existing stale block that is not this task's | M | H | Declared in Phase 2's `Files to modify` with that annotation. Run `--emit-inventory`, then `git status --short`, then stage from the explicit list; if a concurrent foreign edit to that file appears, leave it unstaged and report it rather than committing it. Never `git add -A`. |
| `readme-lint.sh` is already RED at HEAD | L | H | Baseline measured at plan time: exit 1, **9 new stale dates, 0 new missing dates**, enumerated in `## Decisions`. None of the nine is a README this task touches. Every criterion naming this gate is baseline-relative, never "exits 0". |
| A commit dated later than a touched README's `Last verified` stamp creates a new stale finding | L | M | The three FormalSystem READMEs this task touches (`Theorems/ProofMode`, `Automation/ProofMode`, `Theorems`) are all stamped `2026-11-28`, so a same-day commit leaves them fresh. Phase 5 re-runs `readme-lint.sh` and bumps a stamp only on a README this task touched that the run reports newly stale. Do **not** bump `FormalSystem/README.md` or `FormalSystem/Automation/README.md`: both carry grandfathered rows in `scripts/readme-date-baseline.txt`, and refreshing a stamp permanently un-grandfathers that row. Prune no baseline row. |
| CI builds with `--wfail`, so any linter warning is a hard failure | M | M | No `show` tactic (linted here); a docstring on every new declaration (C16 docBlame); `def`/`theorem` only, never `lemma` (C23); lowerCamelCase `def` names only — C26 flags a non-trailing underscore in a `def`/`abbrev` last component and `theorem` is exempt, so the snake_case theorem names elsewhere in this tree are not a precedent for these `def`s. Keep every line inside the 100-character limit. |
| The new module introduces an import cycle, or a surplus upward import that `check-metalogic-cycles.sh` Assertion B fails on (it asserts set **equality** against a frozen allowlist, so it fails on surplus as well as deficit) | M | L | Measured by inspection and compilation: `PlusModalTemporalBoolean` imports only `PlusRules` and `ModalTemporalBoolean`, both inside `FormalSystem/Theorems/`, so no new upward edge is created. The gate is green at HEAD (exit 0, all assertions PASS), and Phase 2 and Phase 5 both re-run it absolute. |
| `using` omitted on a multi-scope fixture silently auto-selects every matching context assumption, producing a confusing "expected N body hypothesis names in the supplied guarantee order" error | M | H | Hit and fixed during research, and reproduced at plan time: every multi-scope fixture is written with an explicit `using []`. Phase 4 names this trap in its own task list. |
| Territory collision with the sibling task dispatched this same cycle | L | L | That task's declared `file_scope` is `docs/development/proof-mode-cost-baseline.md`, `specs/evidence/proof-mode-cost-baseline/*` and `scripts/proof-mode-cost-baseline.sh` — **no overlap** with any path below. Its cost probe carries a deliberate second copy of `AxiomAuditTest.lean`'s mirrors, but this plan adds no audit row, so no probe row follows. Treat an unexplained failure under `specs/evidence/proof-mode-cost-baseline/` as possibly that task's in-flight edit, per the dispatch's concurrency note. |
| `lean-challenge-snapshot.sh --check` reports drift because four Challenge names each denote two declarations in different namespaces | L | H | Accepted, and pre-existing in kind: the merged temporal and modal rows already use one short name per language pair (`futureKeep`, `pastKeep`, `boxKeep`, `diamondKeep`), because `Language.ruleName` takes a TM/TM⁺ name pair. The `--check` verdict is ADVISORY ONLY per `rules/plan-compliance.md`; a drift finding of this shape is not grounds to fail a phase. |

## Decisions

- **Premise re-validation of the dispatch description, stated explicitly even where it only
  confirms.** Four hard claims in the description were checked against live state at
  `6f55bac98`, not inherited. (1) "DEPENDENCIES AS FILED: `proof_mode_s5_aware_box_scopes` (hard)"
  — **satisfied**: that record's status is `completed` and `Carrying.lean` holds the described
  `CarryRule` structure, keyed by `(source, target)` with a `framed : Bool` flag and an
  `Option Name × Name` TM/TM⁺ rule pair. (2) "MF and TF enter … in the same pending shape asked
  of the temporal contribution there — … not yet confirmed accepted — so this task waits on that
  one task's table" — **the pending-shape caveat is discharged**: the table is merged, public and
  in exactly the asked-for shape, so there is nothing left to wait on. (3) "MF and TF are used
  nowhere in the proof mode today" — **confirmed true**:
  `grep -rn 'modal_future\|temporalFutureDerived\|temporalPastDerived'` over
  `FormalSystem/Automation/ProofMode/` and `FormalSystem/Theorems/ProofMode/` returns zero hits.
  (4) The binding FILE LAYOUT claim — **confirmed**: the family files
  `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` and
  `docs/user-guide/proof-mode/modal-temporal-boolean.md` both exist, the aggregator
  `Tests/BimodalTest/Automation/ProofModeTest.lean` imports the former and nothing else of
  substance, and `docs/user-guide/derivation-proof-mode.md` already lists the latter, so the index
  needs no new bullet.

- **The dispatch's architecture override is honoured literally: no `ModalTemporal` module.** The
  TM rules are filed in `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` and the TM⁺
  rules in a new `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean`, each with the
  scope rules in a section of their own ahead of the formulas, exactly as
  `records/proof-mode-architecture.md` requires ("Within `ModalTemporalBoolean` the scope rules,
  whose statements name no connective, are a section of their own ahead of the formulas").
  Declaration order necessarily puts the schemata before the rules that consume them; the
  *reading* order is satisfied by a `/-! ### … -/` section-header pair and a module docstring that
  leads with the scope rules — the device `FormalSystem/Theorems/ProofMode/Modal.lean` already
  uses for its "Persistence through scope entry" section.

- **`ModalTemporalBoolean.lean` becomes TM-only; its TM⁺ content moves to
  `PlusModalTemporalBoolean.lean`.** Settled by the dispatch's binding note
  ("`PlusModalTemporalBoolean` for TM⁺") and by the `Plus`-prefix convention every other module
  pair in that directory already follows (`Modal`/`PlusModal`, `Temporal`/`PlusTemporal`,
  `TemporalBoolean`/`PlusTemporalBoolean`, `TemporalZTime`/`PlusTemporalZTime`). Leaving a TM⁺
  namespace inside the TM module while a `Plus…` module exists beside it would make the pair
  incoherent, and the relocation is what lets the TM file drop its Perpetuity import.

- **The Perpetuity condition is discharged as an import condition here, not merely a citation
  condition.** The predecessor record settled that the condition is a *citation* constraint
  (`FormalSystem.Theorems.Perpetuity` was already in `Theorems/ProofMode/Modal.lean`'s closure via
  `ModalS5.lean`), and that reading is not reopened. It simply is not needed: measured at plan
  time, imports `FormalSystem.Theorems.ProofMode.Boolean` + `FormalSystem.Theorems.Combinators`
  give an **empty** `FormalSystem.Theorems.Perpetuity*` module set, and `PlusRules` likewise, so
  this task can satisfy the stronger reading for free on both new/edited rule files. This is why
  the past mirrors are derived locally rather than cited from
  `FormalSystem.Theorems.Interaction.temporalPastDerived`, which proves exactly the wanted
  statement by exactly the scheduled proof shape but lives in a file that imports
  `FormalSystem.Theorems.Perpetuity`.

- **`boxToFuture`/`boxToPast` are re-derived from MF + modal T rather than transferred from
  Perpetuity.** Measured: the re-derivation reports `[propext]` in TM and `[propext, Quot.sound]`
  in TM⁺ — bit-for-bit the profile the current Perpetuity-transferred TM⁺ declarations report —
  so clearing the citation costs nothing foundationally and `Rewriting.lean`'s TM⁺ slot keeps
  working. Without this, the relocation would carry the forbidden citation into a file this task
  creates.

- **The layer test and the one closed schema this plan leaves inside the tree.**
  `records/proof-mode-architecture.md` rules that "a closed theorem schema is not proof-mode
  content": a declaration stated `⊢[fc] A` over the empty context belongs in the derived-theorem
  layer *below* `FormalSystem/Theorems/ProofMode/`, and a proof-mode module "reaches *down* for
  the schemata they apply, never sideways to an interaction module". This plan honours that rule
  in the future direction — TF is reached down to in `Theorems/Combinators.lean` and no alias is
  created — and deliberately does not honour it for the TM past mirror `temporalPast`, which is a
  closed schema declared inside `Theorems/ProofMode/ModalTemporalBoolean.lean`. Three grounds:
  the task description mandates deriving the past mirrors in `FormalSystem/Theorems/ProofMode/`
  by `time_reflection`; the alternative (citing the existing below-the-tree mirror) reintroduces
  the Perpetuity import the same description forbids; and the record's own *reason* for the layer
  test — acyclicity by construction — is unaffected, because the local derivation reaches only
  `Combinators.temporalFutureDerived`, `DerivationTree.time_reflection` and three `Formula` simp
  lemmas, all below the tree, and so adds no sideways edge. This is the same soundness argument
  the purity/import-direction design record already applies to the Plus mirror schemata it
  deliberately left in their Plus `ProofMode` modules. Re-filing MF/TF/MR/TR into a
  below-the-tree interaction module is the follow-up that record's "missing TM⁺ derived-theorem
  layer" item already anticipates; it is a Non-Goal here.

- **The two new rows are appended after the existing eight.** Row order is load-bearing: the
  rejection message renders `", ".intercalate` over the filtered rows in table order, so
  appending fixes the lists to `G, □` for target `G` and `H, □` for target `H`. Inserting instead
  would reorder two pinned texts for no gain.

- **Both new rows are unframed.** TF holds at `FrameClass.Base` (`FrameClass.base_le fc` is the
  only certificate either body uses), so no integer-time premise is involved and
  `CarryingTest.lean`'s `run_meta` frame-flag audit — which checks for an `LE.le`-typed parameter
  — passes with `framed := false`.

- **The three mechanically-derived pins are updated, not worked around.** Suppressing the source
  enumeration in the message would delete a diagnostic
  `scripts/proof-mode-error-coverage-manifest.txt` records as COVERED at
  `Carrying.lean | carriedFacts`. The manifest keys on the message's *source template*, not its
  rendered text, so updating the pinned rendered text leaves the manifest valid and
  `check-proof-mode-error-coverage.sh` green.

- **No `sorry`, no new axiom, no deferral.** Every declaration scheduled below was compiled to
  completion at plan time. Nothing is left for a follow-up task.

### Plan-time measurements

All figures below were measured against the starting commit `6f55bac98`, at plan-authoring time,
and are this plan's own readings rather than carried report figures.

| Probe | Result |
|---|---|
| Nine Challenge signatures, `sorry` bodies, over `ProofMode.PlusTemporal` + `Theorems.Combinators` | all elaborate; `declaration uses 'sorry'` the only diagnostic |
| TM block (`modalFuture`, `temporalPast`, `boxToFuture`, `boxToPast`, `boxFutureKeep`, `boxPastKeep`) over `ProofMode.Boolean` + `Theorems.Combinators` | green; `[propext]` on all five printed |
| `run_cmd` over `env.header.moduleNames` for that same import pair | `perpetuity modules in closure: []` |
| TM⁺ block (`temporalFuture`, `temporalPast`, `boxFutureKeep`, `boxPastKeep`, `boxToFuture`, `boxToPast`) over `PlusRules` | green; `[propext, Quot.sound]` on all six — exactly the TM⁺ asymmetry `AxiomAuditTest.lean`'s docstring pins |
| `run_cmd` Perpetuity probe for the TM⁺ import set | `perpetuity in closure: []` |
| End-to-end TF-shaped (`[A.box] ⊢ A.box.allFuture`) and MF-shaped (`[A.box] ⊢ A.allFuture.box`, composing `lmodal_intro necessity using [] keeping [hA]` with `ltemporal_intro future` and `lmodal_use`) | both green; `[propext, Classical.choice, Quot.sound]`, inside `AxiomAuditTest.lean`'s permitted set |

Gate baselines at `6f55bac98`:

| Gate | Baseline |
|---|---|
| `scripts/typst-sync-check.sh --counts-only` | **GREEN**: `MISMATCH_COUNT=0`, exit 0 |
| `scripts/check-metalogic-cycles.sh` | **GREEN**: exit 0, all assertions PASS |
| `scripts/check-copyright-headers.sh --strict` | **GREEN**: exit 0, `missing: 0`, `total: 809` headed files |
| `scripts/check-header-attribution.sh --strict` | **GREEN**: exit 0, 803 clean, 6 waived, **0 unreviewed candidate pairs** |
| `scripts/check-proof-mode-error-coverage.sh` | **GREEN**: exit 0, 147 sites, 93 COVERED, 53 UNREACHABLE, 1 DYNAMIC, 0 uncovered |
| `scripts/check-module-invariants.sh` | **RED**: exit 1; 56 PASS groups and exactly one FAIL — `FAIL INV`, 3 stale generated inventory blocks (`FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Tactic/README.md`, root `README.md`) |
| `scripts/check-module-invariants.sh --emit-inventory --check` | **RED**: exit 1, `FAIL INV`, same three files |
| `scripts/readme-lint.sh` | **RED**: exit 1; **9 new stale dates, 0 new missing dates**; 0 baseline rows newly prunable. The nine: `FormalSystem/Metalogic/Conservativity/README.md`, `FormalSystem/Metalogic/Conservativity/Star/README.md`, `FormalSystem/Metalogic/Expressiveness/README.md`, `FormalSystem/Metalogic/Expressiveness/SeparationZ/README.md`, `FormalSystem/Metalogic/SoundnessLemmas/README.md`, `FormalSystem/Metalogic/WeakCanonical/README.md`, `FormalSystem/NomicLanguage/README.md`, `FormalSystem/SourceLanguage/README.md`, `FormalSystem/Tactic/README.md` — none of them a README this task touches |

Live file facts read at plan time: `Carrying.lean` 121 lines with eight rows `(G,G)`, `(G,X)`,
`(H,H)`, `(H,Y)`, `(□,□)`, `(◇,□)`, `(⊡,⊡)`, `(⟐,⊡)`; `Theorems/ProofMode/ModalTemporalBoolean.lean`
54 lines, entirely in the `FormalSystem.PlusLanguage.ProofMode` namespace, importing
`ProofMode.PlusRules` and `Theorems.Perpetuity.Helpers`; `CarryingTest.lean` 164 lines with the
key pin at 24-28 and the three message pins at 107, 115 and 123;
`ModalTemporalBooleanTest.lean` 76 lines with six positive scripts;
`docs/user-guide/proof-mode/modal-temporal-boolean.md` 18 lines;
`FormalSystem/Theorems/ProofMode/README.md` carries a generated inventory block for
`dir=FormalSystem/Theorems/ProofMode` and a `ModalTemporalBoolean.lean | 54` row;
`PlusModalTemporalBoolean` exists nowhere in the repository, in source, tests, docs or records.

### Declared-scope extensions this plan requires

`active_projects[].file_scope` is descriptive and anticipated, not filesystem-validated
(`rules/state-management.md`, File Scope), and the harvest at plan postflight takes its value from
the per-phase `Files to modify` blocks below. The following paths are **not** in the currently
declared scope and are required for the change to land green; each is declared in the phase that
touches it:

| Path | Why required |
|---|---|
| `FormalSystem/Automation/ProofMode/Carrying.lean` | holds `carryRules`; the two rows and the two docstring table rows go here |
| `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` | the `#guard` key pin and two `#guard_msgs` pins mechanically enumerate the table |
| `FormalSystem/Automation/ProofMode/Rewriting.lean` | its direct `ModalTemporalBoolean` import follows the relocated TM⁺ schemata (one line) |
| `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` | its `ModalTemporalBoolean` import follows the relocated `futureIteration`/`pastIteration` (one line) |
| `FormalSystem.lean` | the new module's library-root import; `mk_all --lib FormalSystem --check` is a gated CI step |
| `typst/generated/status.typ` | `formalsystem-file-count` (809 → 810) and both line counts move; `.githooks/pre-commit` blocks otherwise |
| `FormalSystem/Theorems/README.md` | generated inventory block `dir=FormalSystem/Theorems`: `ProofMode.lean`'s `Lines` row moves |
| `FormalSystem/README.md` | generated `dir=FormalSystem rows=loose` block, if `--emit-inventory` moves it |
| `FormalSystem/Automation/README.md` | generated `dir=FormalSystem/Automation` block, if `--emit-inventory` moves it |
| `README.md` | generated `dir=FormalSystem rows=totals` block: live totals move |
| `FormalSystem/Tactic/README.md` | regenerated as an unavoidable side effect of `--emit-inventory`; pre-existing stale block measured at the starting commit |
| `Tests/BimodalTest/Automation/README.md` | hand-written row for `ProofMode/ModalTemporalBooleanTest.lean`, whose description becomes incomplete |
| `docs/user-guide/proof-mode/temporal.md` | states the carrying rule is chosen "G into G or X, and H into H or Y" — stale once `□` into G/H exists |
| `scripts/readme-date-baseline.txt` | only if a stamp refresh un-grandfathers a row (Phase 5, conditional) |

Both already-declared `ProofMode/README.md` files need their inventory rows and hand-written
descriptions updated, which the declared scope covers.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan is fully sequential: the TM
schemata must exist before the TM⁺ transfers can name them, both rule homes must exist before the
table can name their rules, the table must carry the rows before any fixture can exercise one,
and the documentation describes the finished capability.

---

### Phase 1: The TM scope rules and their schemata [NOT STARTED]

**Goal**: `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` carries `boxFutureKeep`,
`boxPastKeep` and the TM closed schemata they and the TM⁺ transfers consume, at the signatures
pinned under `## Lean Challenge Statements`, with the existing TM⁺ section left in place for now.

**Tasks**:
- [ ] In `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`, add
      `import FormalSystem.Theorems.Combinators` and
      `import FormalSystem.Theorems.ProofMode.Boolean`. Leave the existing
      `FormalSystem.Theorems.ProofMode.PlusRules` and `FormalSystem.Theorems.Perpetuity.Helpers`
      imports untouched in this phase; Phase 2 removes both.
- [ ] Rewrite the module docstring so it leads with the scope-rule section (a `□` fact entering a
      `G` or `H` scope), then names the formulas, then states that the TM⁺ mirrors live in
      `PlusModalTemporalBoolean.lean`. The docstring states that nothing here cites a declaration
      under `FormalSystem/Theorems/Perpetuity/`.
- [ ] Open a `/-! ### MF, TF and their mirrors as formulas -/` section in the
      `FormalSystem.Theorems.ProofMode` namespace and add, each with its own docstring:
      `modalFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture.box`, body
      `.axiom [] _ (Axiom.modal_future A) (FrameClass.base_le fc)`.
- [ ] Add `temporalPast (A : Formula) : ⊢[fc] A.box.imp A.box.allPast`. Body, measured at plan
      time: instantiate `FormalSystem.Theorems.Combinators.temporalFutureDerived` at
      `A.reflectTime`, apply `DerivationTree.time_reflection`, then
      `simp only [Formula.reflectTime, Formula.reflect_time_all_future,
      Formula.reflect_time_involution] at td; exact td`. Use the explicit three-lemma `simp only`,
      not the `reflect_time_norm` simp set — the explicit form is what
      `Theorems/Interaction.lean` and `Theorems/Combinators.lean` already use for this shape and
      is insensitive to later additions to the set.
- [ ] Add `boxToFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture`, body
      `impTrans (modalFuture A) (.axiom [] _ (Axiom.modal_t A.allFuture) (FrameClass.base_le fc))`.
      Its docstring states that it is derived from MF then modal T and cites nothing under
      `FormalSystem/Theorems/Perpetuity/`.
- [ ] Add `boxToPast (A : Formula) : ⊢[fc] A.box.imp A.allPast`, by `time_reflection` of
      `boxToFuture` at `A.reflectTime`, same three-lemma `simp only` shape.
- [ ] Open a `/-! ### Carrying a `□` fact into a temporal scope -/` section and add
      `boxFutureKeep`, body `ctxMp (thmIn (FormalSystem.Theorems.Combinators.temporalFutureDerived A)) h`,
      and `boxPastKeep`, body `ctxMp (thmIn (temporalPast A)) h`. Each docstring names the rule it
      applies (TF, and TF's time reflection) and states that the scope rule for the target then
      removes the target operator so the body holds `□A` again.
- [ ] Add no name to `docs/theorem-index.md` and add no `AxiomAuditTest.lean` row (both
      Non-Goals).
- [ ] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [ ] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that exactly one `.lean` file is edited, growing from 54
lines by roughly 60 lines, that no existing signature in it changes, and that three generated
surfaces move alongside it. Confirm by `git status --short` before staging and by comparing
against the `Files to modify` list; if `--emit-inventory` or `--fix` touched anything else, report
it rather than staging it. The figures "54 lines" for this file and "`ModalTemporalBoolean.lean | 54`"
for its inventory row are this plan's own plan-time readings of the file and of
`FormalSystem/Theorems/ProofMode/README.md`; re-read the regenerated row rather than trusting
them.

**Tier Justification**: every declaration is additive, no existing signature changes, and the new
names have no consumer yet, so the blast radius is this module plus the `ProofMode.lean`
aggregator that re-exports it, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates exactly that set.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` - the two scope rules, the four TM closed schemata, two new imports, and a rewritten module docstring
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `.githooks/pre-commit` refuses this phase's commit otherwise
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory block: this file's `Lines` row moves
- `README.md` - generated `dir=FormalSystem rows=totals` block: live line counts move

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
  exits 0 with zero warnings (CI builds `--wfail`, so a warning is a failure).
- `grep -n 'sorry' FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` finds nothing, and
  `#print axioms` on `FormalSystem.Theorems.ProofMode.{temporalPast, boxToFuture, boxToPast,
  boxFutureKeep, boxPastKeep}` reports `[propext]` for each — the plan-time measured profile.
- `bash scripts/check-module-invariants.sh` is read per check: every group other than `INV`
  reports PASS absolutely, and `INV` is baseline-unchanged at the three files recorded in
  `## Decisions` (a fourth stale block, or a different file, is a new finding). Its exit status is
  1 at the baseline, so a bare "exits 0" reading of this gate is wrong by construction.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute,
  the gate being green at `6f55bac98`.

---

### Phase 2: `PlusModalTemporalBoolean.lean`, and the TM module made TM-only and Perpetuity-free [NOT STARTED]

**Goal**: the TM⁺ mirrors and the six relocated TM⁺ schemata live in a new
`FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` with no Perpetuity citation;
`ModalTemporalBoolean.lean` holds TM content only and no longer imports
`FormalSystem.Theorems.Perpetuity.Helpers`; every consumer's import follows.

**Tasks**:
- [ ] Create `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean`. Copy the
      Mathlib-shaped header block from `ModalTemporalBoolean.lean`, whose content this file
      receives, keeping `Authors: Tanner Duve, Benjamin Brast-McKie`; append the acting
      contributor's name only if it is not already there
      (`rules/authorship-attribution.md`). Imports: `FormalSystem.Theorems.ProofMode.PlusRules`
      and `FormalSystem.Theorems.ProofMode.ModalTemporalBoolean`. Module docstring leads with the
      scope-rule section, then the formulas, then the relocated closed schemata, and states that
      nothing here cites a declaration under `FormalSystem/Theorems/Perpetuity/`.
- [ ] In namespace `FormalSystem.PlusLanguage.ProofMode`, with
      `private def atom : Formula := .atom (Atom.mkFresh "" 0)` carried over, add
      `temporalFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allFuture)`,
      body `.ofTMSubst (fun _ => P) (FormalSystem.Theorems.Combinators.temporalFutureDerived atom)`.
      Note the parenthesisation measured at plan time: the TM schema is APPLIED to the fresh atom
      before `.ofTMSubst` receives it.
- [ ] Add `temporalPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allPast)`,
      by `PlusDerivationTree.time_reflection` of `temporalFuture` at `P.reflectTime`, then
      `simp only [PlusFormula.reflectTime, PlusFormula.reflect_time_all_future,
      PlusFormula.reflect_time_involution] at td; exact td`.
- [ ] Add the scope-rule section: `boxFutureKeep`, body `ctxMp (thmIn (temporalFuture P)) h`, and
      `boxPastKeep`, body `ctxMp (thmIn (temporalPast P)) h`, at the pinned signatures.
- [ ] Move the six existing TM⁺ schemata out of `ModalTemporalBoolean.lean` into this file,
      **names and namespace unchanged**: `boxToFuture`, `boxToPast`, `boxIteration`,
      `futureIteration`, `pastIteration`, `boxToStability`. Re-derive the first two Perpetuity-free
      — `boxToFuture P := .ofTMSubst (fun _ => P) (FormalSystem.Theorems.ProofMode.boxToFuture atom)`
      and likewise for `boxToPast` — and carry the other four over verbatim (they already cite
      only `DerivedAxioms.modal4`, `TemporalDerived.gTransitivity`/`hTransitivity` and
      `PlusAxiom.box_stab`). Keep each declaration's existing docstring.
- [ ] In `ModalTemporalBoolean.lean`, delete the whole `FormalSystem.PlusLanguage.ProofMode`
      namespace block and its `private def atom`, and delete both
      `import FormalSystem.Theorems.ProofMode.PlusRules` and
      `import FormalSystem.Theorems.Perpetuity.Helpers`, leaving
      `FormalSystem.Theorems.ProofMode.Boolean` and `FormalSystem.Theorems.Combinators` as the
      file's only imports.
- [ ] In `FormalSystem/Theorems/ProofMode/PlusTemporal.lean`, change line 9's
      `import FormalSystem.Theorems.ProofMode.ModalTemporalBoolean` to
      `import FormalSystem.Theorems.ProofMode.PlusModalTemporalBoolean` (it consumes
      `futureIteration`/`pastIteration`, which have moved).
- [ ] In `FormalSystem/Automation/ProofMode/Rewriting.lean`, change line 10's import the same
      way. Its `scopeConvert` resolves `FormalSystem.PlusLanguage.ProofMode.boxToFuture`,
      `boxToPast`, `boxIteration`, `futureIteration` and `pastIteration` as checked `` `` ``
      literals, and this file imports the TM module **directly** — it is not reached through
      `PlusTemporal`. Leave its TM slots naming `FormalSystem.Theorems.Perpetuity.boxToFuture`
      and `boxToPast` unchanged: re-pointing them is outside this task's DONE WHEN.
- [ ] Add `import FormalSystem.Theorems.ProofMode.PlusModalTemporalBoolean` to
      `FormalSystem/Theorems/ProofMode.lean`, keeping the file's alphabetical import order.
- [ ] Run `lake exe mk_all --lib FormalSystem` to regenerate `FormalSystem.lean` with the new
      module listed (C33), then confirm with `lake exe mk_all --lib FormalSystem --check`.
- [ ] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [ ] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved. `FormalSystem/Tactic/README.md`
      carries a stale block that pre-exists this task; stage its regeneration only if
      `git status --short` shows no concurrent foreign edit to it, and report it either way rather
      than leaving an unexplained modification in the tree.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that six declarations move file with their names and
namespace unchanged, that exactly three import sites follow them (`PlusTemporal.lean`,
`Rewriting.lean`, `Theorems/ProofMode.lean`) plus the generated `FormalSystem.lean`, and that
`FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` ends the phase with exactly two
imports and one namespace. Confirm by `git grep -n 'ProofMode.ModalTemporalBoolean'` over
tracked non-`specs/**` paths after the edit — every remaining hit must be a deliberate TM
consumer — and by `grep -c '^import' ModalTemporalBoolean.lean` returning 2. If a fourth import
site appears, name it and report it rather than silently editing it.

**Tier Justification**: six symbols change defining module while every call site resolves them by
fully-qualified name, so the blast radius is the enumerated direct dependent set
(`PlusTemporal.lean`, `Rewriting.lean`, `Theorems/ProofMode.lean`, `FormalSystem.lean`), and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
plus the same guard at `FormalSystem.Theorems.ProofMode` elaborates every one of them.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` - new: the two TM⁺ scope rules, the two TM⁺ mirrors, and the six relocated schemata with the first two re-derived Perpetuity-free
- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` - the TM⁺ namespace block and two imports removed, leaving TM content only
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` - one import line follows the relocated `futureIteration`/`pastIteration`
- `FormalSystem/Automation/ProofMode/Rewriting.lean` - one import line follows the five relocated names its `scopeConvert` resolves
- `FormalSystem/Theorems/ProofMode.lean` - the new module's re-export import
- `FormalSystem.lean` - regenerated by `lake exe mk_all --lib FormalSystem`
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `formalsystem-file-count` moves from 809 to 810
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory block: the new file's row and two `Lines` rows
- `FormalSystem/Theorems/README.md` - generated inventory block `dir=FormalSystem/Theorems`: `ProofMode.lean`'s `Lines` row
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory block: `Rewriting.lean`'s `Lines` row; do NOT bump its `Last verified` stamp in this phase
- `FormalSystem/README.md` - generated `dir=FormalSystem rows=loose` block, only if `--emit-inventory` moves it; do NOT bump its `Last verified` stamp (grandfathered row in `scripts/readme-date-baseline.txt`)
- `FormalSystem/Automation/README.md` - generated `dir=FormalSystem/Automation` block, only if `--emit-inventory` moves it; do NOT bump its `Last verified` stamp (grandfathered row in `scripts/readme-date-baseline.txt`)
- `FormalSystem/Tactic/README.md` - regenerated as an unavoidable side effect of `--emit-inventory`; its stale block pre-exists this task and is recorded in `## Decisions`
- `README.md` - generated `dir=FormalSystem rows=totals` block

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
  and the same guard at `FormalSystem.Theorems.ProofMode` both exit 0 with zero warnings.
- `lake exe mk_all --lib FormalSystem --check` exits 0 — absolute.
- `grep -rn 'Perpetuity' FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean
  FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` finds nothing.
- `#print axioms` on `FormalSystem.PlusLanguage.ProofMode.{temporalFuture, temporalPast,
  boxFutureKeep, boxPastKeep, boxToFuture, boxToPast}` reports `[propext, Quot.sound]` for each —
  the plan-time measured profile, and the figure `AxiomAuditTest.lean`'s docstring pins as the
  deliberate TM⁺/TM asymmetry. A profile acquiring `Classical.choice` is a finding, not a stale
  expectation.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with all assertions PASS — absolute, the gate
  being green at `6f55bac98`. Assertion B asserts set equality against a frozen allowlist and so
  fails on surplus as well as deficit; a failure here means a new upward import, which this phase
  must not create.
- `bash scripts/check-copyright-headers.sh --strict` exits 0 with `missing: 0` and
  `total: 810` — absolute, the gate being green at 809 files.
- `bash scripts/check-module-invariants.sh` read per check: every group other than `INV` PASSes
  absolutely (C16 docBlame and C26 in particular, for the new file's declarations and names), and
  `INV` is baseline-unchanged at the three recorded files.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 3: The two carrying rows and the three table pins [NOT STARTED]

**Goal**: `carryRules` carries `(□, G)` and `(□, H)` rows naming the four new scope rules, and
`CarryingTest.lean`'s key pin, `run_meta` row audit and two rejection-message pins all pass with
the rows in place.

**Tasks**:
- [ ] In `FormalSystem/Automation/ProofMode/Carrying.lean`, **append** after the existing eight
      rows:
      `{ source := `box, target := `allFuture, framed := false, rule := (some ``FormalSystem.Theorems.ProofMode.boxFutureKeep, ``FormalSystem.PlusLanguage.ProofMode.boxFutureKeep) }`
      and the matching `` `allPast ``/`boxPastKeep` row. Append rather than insert: row order fixes
      the rendered source list in the rejection message.
- [ ] Add the two matching rows to that file's module docstring table:
      `| `□` | `G` | `boxFutureKeep`, TF | every class |` and
      `| `□` | `H` | `boxPastKeep`, the time reflection of TF | every class |`.
- [ ] If a `` `` `` literal for either rule fails to resolve, add the explicit import of the
      rule's home module to `Carrying.lean` rather than moving a declaration. The measured chain
      at plan time reaches both homes transitively through
      `PlusTemporalZTime` → `PlusTemporal` → `PlusModalTemporalBoolean` → `ModalTemporalBoolean`.
- [ ] In `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean`, extend the `#guard
      carryRules.map …` key list at lines 24-28 with `(`box, `allFuture, false)` and
      `(`box, `allPast, false)`, in that order, at the end.
- [ ] Update the two pinned rejection messages whose text enumerates the table: the `G`-target pin
      (currently at line 107) and the `H`-target pin (currently at line 123). Do **not** touch the
      `X`-target pin (currently at line 115): target `X` gains no row.
- [ ] Add four short per-row fixtures in the file's own `/-! ## … -/` style, matching the
      convention that each row is exercised through a tactic in both languages: TM `□` into `G`,
      TM `□` into `H`, TM⁺ `□` into `G`, TM⁺ `□` into `H`, each
      `lstart hA; ltemporal_intro future|past using [] keeping [hA] as hA; lexact hA`.
- [ ] Add no new `throwError` path. If one becomes necessary, stop and report:
      `check-proof-mode-error-coverage.sh` requires a `#guard_msgs` fixture per reachable site,
      and the design deliberately adds none.
- [ ] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [ ] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that the rendered rejection text becomes
`` `keeping` carries only G, □-scoped facts into the G scope `` and
`` `keeping` carries only H, □-scoped facts into the H scope ``, derived from `operatorSymbol`'s
`` `box => "□" `` row and from appending the rows at the end of `carryRules`. **Read the
replacement text from the compiler's own output** (build once, copy the reported `error:` line
verbatim into the `#guard_msgs` docstring) and never type it from this plan; if the rendered order
differs, the rows were inserted rather than appended and the order must be fixed, not the pin. The
phase also asserts that exactly three pins in `CarryingTest.lean` are mechanically derived from
the table and that the `X`-target pin is not one of them — confirm by `grep -n 'carries only'`
over that file before and after.

**Tier Justification**: `carryRules` is shared elaborator data consumed by all four `carriedFacts`
call sites, so the blast radius is every ProofMode acceptance fixture, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates exactly that enumerated dependent set — the aggregator that imports every ProofMode
fixture file.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Carrying.lean` - the two appended rows and the two docstring table rows
- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` - the `#guard` key list, the two rendered rejection pins, and four per-row fixtures
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; both `formalsystem-line-count` and `tests-line-count` move
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory block: `Carrying.lean`'s `Lines` row
- `README.md` - generated `dir=FormalSystem rows=totals` block

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with zero warnings. This is the measurement that the `run_meta` row audit accepts both
  new rules' signatures (source, target, kept body and frame flag) and that no previously passing
  fixture regressed.
- `grep -n 'carries only' Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` shows the
  `G`- and `H`-target pins carrying a two-symbol source list and the `X`-target pin unchanged with
  one.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS` with `uncovered: 0`,
  exit 0 — absolute, the gate being green at `6f55bac98` (147 sites, 93 COVERED, 53 UNREACHABLE,
  1 DYNAMIC).
- `bash scripts/check-module-invariants.sh` read per check: every group other than `INV` PASSes
  absolutely; `INV` baseline-unchanged at the three recorded files.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 4: Acceptance fixtures for the DONE WHEN [NOT STARTED]

**Goal**: `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` derives MF- and
TF-shaped goals inside the mode in both time directions and both languages, exercises the
composition of the `(□,□)` row with a new row, covers the eventuality-witness path the rows also
unlock, and pins the rejection of a bare current fact.

**Tasks**:
- [ ] Append a `/-! ## Carrying a necessity into a temporal scope -/` section to
      `ModalTemporalBooleanTest.lean`, leaving all six existing scripts byte-identical.
- [ ] Fixture 1, TM, TF-shaped: `[A.box] ⊢[fc] A.box.allFuture` by
      `lstart hA; ltemporal_intro future using [] keeping [hA] as hk; lexact hk`.
- [ ] Fixture 2, TM, the past mirror: `[A.box] ⊢[fc] A.box.allPast`, the same script with
      `ltemporal_intro past`.
- [ ] Fixture 3, TM, MF-shaped: `[A.box] ⊢[fc] A.allFuture.box` by
      `lstart hA; lmodal_intro necessity using [] keeping [hA] as hb;
      ltemporal_intro future using [] keeping [hb] as hk; lmodal_use hk`. **The `using []` is
      load-bearing**: with `using` omitted, `scopedGuarantees` auto-selects every context
      assumption whose head matches the scope operator, so `lmodal_intro necessity keeping [hA]`
      on context `[A.box]` selects `hA` twice and fails with "expected 2 body hypothesis names in
      the supplied guarantee order". This was hit in research and reproduced at plan time.
- [ ] Fixture 4, TM, the MF past mirror: `[A.box] ⊢[fc] A.allPast.box`, fixture 3's script with
      `ltemporal_intro past`.
- [ ] Fixtures 5 and 6, the TM⁺ copies of fixtures 1 and 3 over
      `PlusDerivationTree fc [P.box] …`.
- [ ] Fixture 7, nesting: `[A.box] ⊢[fc] A.box.box.allFuture`, composing the `(□,□)` row with the
      new `(□,G)` row, which is the evidence that the two scope records' rows compose.
- [ ] Fixture 8, the eventuality-witness path the rows also unlock for free: keep a `□` fact
      across `ltemporal_cases` on a `someFuture` provider, since `eventualityCases` passes the
      same `allFuture` target to `carriedFacts`.
- [ ] Fixture 9, **negative**: a bare current fact still cannot cross —
      `example : [A] ⊢ A.allFuture := by lstart hA; ltemporal_intro future using [] keeping [hA] as hA`
      under `#guard_msgs`, with the error text copied verbatim from the compiler's own output
      (expected shape: `` `keeping` carries only G, □-scoped facts into the G scope; A needs its
      own preservation rule ``).
- [ ] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that nine fixtures are added to one test file and that
the six existing scripts are unchanged, and it asserts the negative fixture's rendered text.
Confirm the first by `git diff --stat` on that file and by reading the diff for any hunk touching
lines 17-74; confirm the second from the compiler's own output, never from this plan's text.

**Tier Justification**: the edit is confined to one test module with no externally visible
signature, so the blast radius is that module, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest`
elaborates it, including every `#guard_msgs` assertion in it.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` - the nine new fixtures in a section of their own
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `tests-line-count` moves

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest`
  exits 0 with zero warnings; a `#guard_msgs` mismatch surfaces as a build error here.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with zero warnings — the aggregator, confirming no sibling family fixture regressed.
- `git diff -- Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` shows no
  deletion and no modification inside the six pre-existing scripts.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 5: Guide, READMEs, and the gate sweep [NOT STARTED]

**Goal**: the user guide and both ProofMode READMEs describe the new rows and rules, the one stale
guide sentence is corrected, every generated surface is current, and the repository's gates are
read per check against the recorded baselines.

**Tasks**:
- [ ] In `docs/user-guide/proof-mode/modal-temporal-boolean.md`, add a "Carrying a necessity into
      a temporal scope" section with fixture 1 and fixture 3 as its two worked examples, state
      that the rule is TF in the future direction and its time reflection in the past, and state
      the limits: a bare current fact is rejected, and an `X`/`Y` target has no row. Point at the
      checked examples in the family test file, which the page already links.
- [ ] In `docs/user-guide/proof-mode/temporal.md`, correct the sentence "The rule is chosen by the
      fact's operator and the scope entered: G into G or X, and H into H or Y." — `□` into `G` and
      `H` now exists. Keep the following sentences ("Entering X or Y requires `ZTime ≤ fc`",
      "Bare current facts need a separate preservation rule") intact; both remain true.
- [ ] In `docs/user-guide/derivation-proof-mode.md`, extend the `modal-temporal-boolean.md` bullet
      and the "Selecting what a scope captures" paragraph with one clause naming the new
      capability. Add no new page bullet: the page is already listed.
- [ ] In `FormalSystem/Theorems/ProofMode/README.md`, update the `ModalTemporalBoolean.lean`
      description and its `## Module inventory` paragraph (now TM-only: the `□`-into-`G`/`H` scope
      rules, MF/TF mirrors, and the Perpetuity-free `boxToFuture`/`boxToPast`), add the
      corresponding `PlusModalTemporalBoolean.lean` description and paragraph, and add the
      relocated TM⁺ schemata to the "Where a relocated closed schema now lives" table.
- [ ] In `FormalSystem/Automation/ProofMode/README.md`, extend the `Carrying.lean` paragraph with
      the two new rows and the fact that the table now spans the Modal-with-Temporal interaction.
- [ ] In `Tests/BimodalTest/Automation/README.md`, update the hand-written
      `ProofMode/ModalTemporalBooleanTest.lean` row description, which currently reads only
      "Rewriting across modal and temporal scopes". This file carries no generated inventory
      block, so the edit is by hand.
- [ ] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only this task's own README paths. Then
      `bash scripts/check-module-invariants.sh --emit-inventory --check` must report no stale
      block other than the baseline files recorded in `## Decisions`.
- [ ] Run `bash scripts/readme-lint.sh` and compare its new-stale count against the 9 rows
      recorded in `## Decisions`. Bump the `*Last verified:*` stamp to the commit's own date on
      exactly those READMEs this task touched that the run reports newly stale — candidates,
      checked at plan time, are `FormalSystem/Theorems/ProofMode/README.md`,
      `FormalSystem/Automation/ProofMode/README.md` and `FormalSystem/Theorems/README.md` (all
      stamped 2026-11-28, so each goes stale only if this task's last commit to its directory is
      dated later). Do **NOT** bump `FormalSystem/README.md` or
      `FormalSystem/Automation/README.md`: both carry grandfathered rows in
      `scripts/readme-date-baseline.txt`, and refreshing a stamp permanently un-grandfathers that
      row. Prune no baseline row. If a bump un-grandfathers a row anyway, add the row to
      `scripts/readme-date-baseline.txt` in this same phase.
- [ ] Tick this plan's `## Testing & Validation` checklist, each box against the evidence that
      actually discharged it.
- [ ] Final sweep, read per check rather than by any single exit code — see `Verification` below.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that the only `.lean`-derived surfaces still drifting are
the generated inventory blocks, and that `readme-lint.sh`'s new-stale count returns to exactly the
9 recorded rows after any stamp bump. Confirm by running `--emit-inventory --check` and
`readme-lint.sh` and reading their own output; if the new-stale count exceeds 9, name the extra
rows and bump only those this task touched.

**Files to modify**:
- `docs/user-guide/proof-mode/modal-temporal-boolean.md` - the new carrying section with two worked examples and the stated limits
- `docs/user-guide/proof-mode/temporal.md` - the stale rule-selection sentence
- `docs/user-guide/derivation-proof-mode.md` - one clause on the page bullet and in the scope-capture paragraph
- `FormalSystem/Theorems/ProofMode/README.md` - the two module descriptions, their inventory paragraphs, the relocated-schema table row, the regenerated block, and the `Last verified` stamp if newly stale
- `FormalSystem/Automation/ProofMode/README.md` - the `Carrying.lean` paragraph, the regenerated block, and the `Last verified` stamp if newly stale
- `FormalSystem/Theorems/README.md` - the regenerated block and the `Last verified` stamp if newly stale
- `Tests/BimodalTest/Automation/README.md` - the hand-written test-file row description
- `README.md` - the regenerated `dir=FormalSystem rows=totals` block
- `scripts/readme-date-baseline.txt` - only if a stamp refresh un-grandfathers a row
- `specs/945_proof_mode_cross_modal_scopes_mf_tf/plans/01_cross-modal-scopes-mf-tf.md` - the Testing & Validation checklist and the phase status markers

**Verification**:
- Scoped touched-path check, this phase's own in-dispatch obligation:
  `bash .claude/scripts/verify-touched.sh docs/user-guide/proof-mode/modal-temporal-boolean.md docs/user-guide/proof-mode/temporal.md docs/user-guide/derivation-proof-mode.md FormalSystem/Theorems/ProofMode/README.md FormalSystem/Automation/ProofMode/README.md FormalSystem/Theorems/README.md Tests/BimodalTest/Automation/README.md README.md`
  with this phase's own paths passed explicitly, never the no-argument form, whose default
  derivation is the union of the working tree plus everything committed since its own determined
  base and would therefore sweep in the sibling task's edits on this shared tree.
- The complete gate set is **DEFERRED to the orchestration close**
  (`context/contracts/batch-gate-stage.md`), not independently run in this dispatch. Record that
  deferral in this phase's verification notes, together with any path `verify-touched.sh`
  classifies OWED (expected for the `docs/**` paths, which map to no shell suite) in this task's
  own `records/full-sweep-owed.jsonl`.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` (unscoped) exits 0 with
  zero warnings. Reserved for this phase.
- `bash scripts/check-module-invariants.sh` read per check: every group other than `INV` reports
  PASS absolutely — C15, C16, C26, C33 and C37 among them — and `INV` is baseline-unchanged at
  `FormalSystem/Tactic/README.md` or green, with any newly stale block named. Its exit status is 1
  at the baseline, so a bare "exits 0" reading of this gate is wrong by construction.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports no stale block other
  than the recorded baseline files — baseline-relative, the check being RED at `6f55bac98`.
- `bash scripts/readme-lint.sh` reports no MORE than the recorded baseline of 9 new stale dates
  and 0 new missing dates, with its exit status read and the finding list compared row by row —
  baseline-relative, the gate being RED at `6f55bac98`.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with all assertions PASS — absolute.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.
- `bash scripts/check-copyright-headers.sh --strict` and
  `bash scripts/check-header-attribution.sh --strict` both exit 0, with
  `unreviewed candidate pairs: 0` — absolute, both green at `6f55bac98`.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, `uncovered: 0`, exit 0
  — absolute.
- `lake exe mk_all --lib FormalSystem --check` exits 0 — absolute.

---

## Lean Challenge Statements

The nine signatures below were compiled standalone against the live tree at starting commit
`6f55bac98` with `lean_run_code` over the two imports shown: every declaration elaborated, with
`declaration uses 'sorry'` as the only diagnostic. They are the contract — a same-named but
weaker restatement is a plan-compliance defect, not a deviation (`rules/plan-compliance.md`,
"Statement Fidelity").

Four of the six names (`boxFutureKeep`, `boxPastKeep`, `temporalPast`, and — in the TM⁺ namespace
only — `temporalFuture`) denote one declaration per language namespace, following the convention
the merged temporal and modal rows already use (`futureKeep`, `pastKeep`, `boxKeep`,
`diamondKeep` are each declared in both `FormalSystem.Theorems.ProofMode` and
`FormalSystem.PlusLanguage.ProofMode`), because `Language.ruleName` selects between a TM/TM⁺ name
pair. A tool keying its identifier set on the bare declaration name therefore sees six entries,
not nine; see `## Risks & Mitigations` for the advisory-only consequence.

The TM⁺ `boxToFuture`/`boxToPast` are **relocated with their statements unchanged** and so carry
no new pin here; what changes in them is their defining file and their Perpetuity-free body. The
block's own imports differ from the real files' imports: `ProofMode.PlusTemporal` is used here
only to make every type in these signatures visible in one standalone module, whereas
`ModalTemporalBoolean.lean` ends Phase 2 importing `ProofMode.Boolean` + `Theorems.Combinators`
and `PlusModalTemporalBoolean.lean` importing `ProofMode.PlusRules` +
`ProofMode.ModalTemporalBoolean`.

```lean
import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.Combinators

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass}

/-- TR, the time reflection of TF: `⊢ □φ → H□φ`, derived locally and citing nothing under
`FormalSystem/Theorems/Perpetuity/`. -/
def temporalPast (A : Formula) : ⊢[fc] A.box.imp A.box.allPast := sorry

/-- A boxed guarantee holds at every strictly future point: MF then modal T. -/
def boxToFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture := sorry

/-- The time reflection of `boxToFuture`. -/
def boxToPast (A : Formula) : ⊢[fc] A.box.imp A.allPast := sorry

/-- A `□` fact enters a `G` scope intact, by TF. -/
def boxFutureKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allFuture := sorry

/-- A `□` fact enters an `H` scope intact, by TF's time reflection. -/
def boxPastKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allPast := sorry

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)

variable {fc : FrameClass} {Γ : PlusContext}

/-- TF in TM⁺, transferred from the TM schema. -/
def temporalFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allFuture) :=
  sorry

/-- TR in TM⁺, the time reflection of `temporalFuture`. -/
def temporalPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allPast) := sorry

/-- A `□` fact enters a `G` scope intact, in TM⁺. -/
def boxFutureKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allFuture := sorry

/-- A `□` fact enters an `H` scope intact, in TM⁺. -/
def boxPastKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allPast := sorry

end FormalSystem.PlusLanguage.ProofMode
```

## Testing & Validation

- [ ] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
      warnings (CI builds `--wfail`), run unscoped in Phase 5 and scoped at every earlier phase
      end.
- [ ] No `sorry`, no new axiom declaration, and no vacuous definition in any file this task edits
      or creates.
- [ ] `#print axioms` on all five new TM declarations reports `[propext]`; on all six TM⁺
      declarations, `[propext, Quot.sound]`; on the end-to-end TM fixtures,
      `[propext, Classical.choice, Quot.sound]` — each inside `AxiomAuditTest.lean`'s permitted
      set, with no row in that file widened.
- [ ] `grep -rn 'Perpetuity' FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean
      FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` finds nothing.
- [ ] `ltemporal_intro future|past … keeping [h]` accepts a `□` hypothesis and delivers `□A` in
      the body, in TM and in TM⁺ (fixtures 1, 2, 5 and the four per-row fixtures in
      `CarryingTest.lean`).
- [ ] `lmodal_intro necessity` composed with a temporal scope derives both MF-shaped goals
      (`□GA`, `□HA`) without leaving the mode, in both languages (fixtures 3, 4, 6).
- [ ] The `(□,□)` row composes with a new row (fixture 7), and a `□` fact can be kept across
      `ltemporal_cases` at an eventuality witness (fixture 8).
- [ ] A non-`□` current fact still cannot cross, pinned with the compiler's own message text
      (fixture 9), and the `X`-target rejection pin in `CarryingTest.lean` is unchanged.
- [ ] The six pre-existing scripts in `ModalTemporalBooleanTest.lean` and every other ProofMode
      acceptance fixture pass unchanged; the only test-fixture text this task edits is the three
      mechanically-derived pins in `CarryingTest.lean`.
- [ ] `bash scripts/check-module-invariants.sh` read per check: all groups but `INV` PASS
      absolutely; `INV` baseline-unchanged against the three files recorded in `## Decisions`.
- [ ] `bash scripts/readme-lint.sh` reports no more than 9 new stale dates and 0 new missing dates
      — baseline-relative.
- [ ] `bash scripts/typst-sync-check.sh --counts-only`, `bash scripts/check-metalogic-cycles.sh`,
      `bash scripts/check-copyright-headers.sh --strict`,
      `bash scripts/check-header-attribution.sh --strict`,
      `bash scripts/check-proof-mode-error-coverage.sh` and
      `lake exe mk_all --lib FormalSystem --check` all exit 0 — absolute, each green at
      `6f55bac98`.

## Artifacts & Outputs

- `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` — new module: two TM⁺ scope
  rules, two TM⁺ mirrors, six relocated closed schemata.
- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` — TM-only, Perpetuity-free: two
  scope rules and four closed schemata.
- `FormalSystem/Automation/ProofMode/Carrying.lean` — two new rows and two docstring table rows.
- `Tests/BimodalTest/Automation/ProofMode/{CarryingTest,ModalTemporalBooleanTest}.lean` — three
  updated pins, four per-row fixtures, nine family fixtures.
- `docs/user-guide/proof-mode/{modal-temporal-boolean,temporal}.md` and
  `docs/user-guide/derivation-proof-mode.md` — the new capability and the corrected sentence.
- `FormalSystem/{Theorems/ProofMode,Automation/ProofMode,Theorems}/README.md`,
  `Tests/BimodalTest/Automation/README.md`, `README.md` — inventory rows, descriptions and
  totals.
- `FormalSystem.lean`, `FormalSystem/Theorems/ProofMode.lean`,
  `FormalSystem/Theorems/ProofMode/PlusTemporal.lean`,
  `FormalSystem/Automation/ProofMode/Rewriting.lean` — import plumbing.
- `typst/generated/status.typ` — regenerated counts.
- `specs/945_proof_mode_cross_modal_scopes_mf_tf/summaries/01_cross-modal-scopes-mf-tf-summary.md`
  — implementation summary at completion.

## Rollback/Contingency

Each phase is one commit (Phases 2 and 3 as declared `atomic-batch` objectives), so the unit of
revert is a phase. To undo a landed phase, `git revert` its commit; the phases are ordered so that
reverting the last-landed one always leaves a buildable tree, with one exception recorded here:
reverting Phase 2 alone while Phase 3 is landed leaves `carryRules` naming TM⁺ rules that no
longer exist, so Phase 3 must be reverted first.

If a phase must be abandoned mid-way with uncommitted work in the tree, take a durable,
non-reverting checkpoint first — `bash .claude/scripts/git-snapshot.sh 945 --no-revert` — and
report. Only a genuine rollback uses the reverting default invocation; see
`context/contracts/recovery.md`'s rollback rung for that shape, including its out-of-scope
override flag. Do not reach for a destructive git command to reach a passing build: the recovery
ladder is fix forward first.

Contingency if the Perpetuity-free re-derivation of `boxToFuture`/`boxToPast` fails to reproduce
the measured `[propext, Quot.sound]` profile at implementation time: mark the phase `[BLOCKED]`
and report, rather than restoring the Perpetuity transfer silently. The task description forbids
that citation, and the re-derivation's drop-in equivalence is a measurement this plan committed
to, not an assumption.
