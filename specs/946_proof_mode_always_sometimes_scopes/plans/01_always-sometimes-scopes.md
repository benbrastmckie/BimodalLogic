# Implementation Plan: Task #946

- **Task**: 946 - Proof mode: scopes for always and sometimes
- **Status**: [IMPLEMENTING]
- **Effort**: 12 hours
- **Dependencies**: `proof_mode_cross_modal_scopes_mf_tf` (hard; **satisfied** — status `completed`, and the `(□,G)`/`(□,H)` rows plus `temporalPast` it established are live), `proof_mode_views_tier` (**satisfied** — `register_lview_sig always`/`sometimes` are live in `FormalSystem/Tactic/TemporalFormulaViews.lean`)
- **Research Inputs**: specs/946_proof_mode_always_sometimes_scopes/reports/01_always-sometimes-scopes.md
- **Artifacts**: plans/01_always-sometimes-scopes.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true
- **Starting commit**: `e120d4841f2acdb0fedce429213072fb16ac286c` (branch `dev/m7-ladder-continuation`)

## Overview

`△φ = Hφ ∧ (φ ∧ Gφ)` and `▽φ = ¬△¬φ` have no proof-mode rules and no scope of their own: the
carrying table has no row whose target is `always`, `Scope` has no `always` constructor, and
`operatorSymbol` has no `always`/`sometimes` row. This plan lands 26 named declarations — eleven
closed TM schemata and two generalized-necessitation rules *below* the proof-mode tree, nine TM
contextual rules inside it, and the TM⁺ mirrors of all of them — then one `Scope` constructor,
one `carryRules` row, two `operatorSymbol` rows, a three-way widening of `ltemporal_intro`'s
direction keyword, and a new `lsometimes` tactic family; and closes by re-deriving each of the
six perpetuity principles `perpetuity1 … perpetuity6` as a short proof-mode script in the
acceptance tests. Done when each of P1–P6 is re-derived by a script that cites nothing under
`FormalSystem/Theorems/Perpetuity/` and uses no pure rule that restates one of them, the
existing acceptance fixtures pass unchanged, every new `throwError` path carries a `#guard_msgs`
fixture and a reviewed coverage-manifest row, and the guide and both ProofMode READMEs record
the new capability.

### Research Integration

Every one of the 26 signatures scheduled below was **re-compiled at plan time against the live
tree at the starting commit** rather than carried from the report: all 42 declarations (26
distinct names across the TM and TM⁺ namespaces) elaborate standalone with `lake env lean` over
imports `FormalSystem.Theorems.ProofMode.PlusTemporal` +
`FormalSystem.Theorems.ProofMode.ModalTemporalBoolean`, exit 0, with 42 diagnostics all of which
are `declaration uses 'sorry'` and nothing else. See `## Decisions`, "Plan-time measurements".

The report's findings this plan is built on:

- **The rule-theory core compiles Perpetuity-free.** `alwaysNecessitation`, the three `always`
  projections, `alwaysMp`, `alwaysKDist`, `generalizedAlwaysK`, `boxAlwaysKeep`,
  `sometimesCases`, the three `sometimes` introductions and both halves of the
  `▽φ ↔ Pφ ∨ φ ∨ Fφ` equivalence were all compiled by the research dispatch, in TM and in TM⁺,
  with measured axiom sets inside the permitted `[propext, Classical.choice, Quot.sound]`.
- **P1 assembles from the scope rule plus the carrying row.** `generalizedAlwaysK` over a body
  closed by modal T, with `boxAlwaysKeep` supplying the `△□φ` premise. No declaration in that
  construction states `□φ → △φ`, so integrity constraint (a) holds by construction rather than
  by review.
- **No new modules, no new test file, no new guide page.** `always`/`sometimes` are
  Temporal-family content and `□`-facts entering an `△` scope are ModalTemporalBoolean scope-rule
  content, so the capability lands in existing family files. See `## Decisions`, D1.
- **The description's prediction about `operatorArgs?` is false, and the truth is worse.**
  `lcases` on a `▽` fact *succeeds* and yields garbage: `▽φ = (△¬φ) → ⊥` unifies with
  `or ?X ?Y = (¬?X) → ?Y` at `?Y := ⊥`. See `## Decisions`, D6.
- **Two surfaces are already half-usable by definitional equality.** `lsplit` proves an `△` goal
  and `lcases` decomposes an `△` fact, because `operatorArgs?` falls back to a defeq probe
  against the `Sig.always` abbrev. The new tactics coexist with them rather than replacing them.

Four report claims were **corrected or extended** at plan time; each is reflected below:

- The report's R1 names nine closed schemata. Two more are required and are scheduled:
  `pastToSometimes` (`⊢ Pφ → ▽φ`) and `futureToSometimes` (`⊢ Fφ → ▽φ`), the closed schemata the
  contextual `sometimesPastIntro`/`sometimesFutureIntro` apply. Neither is one of P1–P6 and each
  has a client other than a principle, so integrity constraint (a) is satisfied.
- The report's D3 files only three TM⁺ declarations into `ProofMode/PlusRules.lean`. Eight more
  TM⁺ closed schemata are required there, because every TM⁺ contextual rule reaches down to a
  TM⁺ schema and `PlusRules.lean` is already the TM⁺ schema layer (it holds `gDistribution`,
  `hDistribution`, `pastNecessitation`). They are enumerated in D2's table.
- The report's finding 6 does not name the diagnostic surfaces. Two are load-bearing:
  `Temporal.lean | futureOrPast | 1`'s recorded template `` expected `future` or `past` `` is
  mechanically a read-out of the keyword set and changes when `always` joins it, and every new
  `lsometimes` `throwError` site needs a reviewed row plus a fixture or
  `check-proof-mode-error-coverage.sh` FAILs as an unreviewed diagnostic site. Both
  `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` and
  `scripts/proof-mode-error-coverage-manifest.txt` are therefore in scope.
- `F` and `P` are **Until/Since-based**, not `G`/`H`-based: `someFuture φ = untl ⊤ φ` and
  `somePast φ = snce ⊤ φ` (`FormalSystem/Syntax/Connectives.lean:149,171`), with the `¬G¬`/`¬H¬`
  forms carried separately as `someFuture'`/`somePast'`. The `Pφ ∨ φ ∨ Fφ` equivalence and the
  two `negXToAllXNeg` schemata therefore route through `TemporalDerived.lean`'s existing
  `TemporalDuality` section rather than through a definitional unfolding, and the pinned
  signatures below use `somePast`/`someFuture`.

### Prior Plan Reference

No prior plan for this record. The predecessor record's own plan
(`specs/945_proof_mode_cross_modal_scopes_mf_tf/plans/01_cross-modal-scopes-mf-tf.md`,
`[COMPLETED]`) was read for calibration only, and four of its lessons are carried forward rather
than rediscovered: `.githooks/pre-commit` is installed, so every Lean-touching phase regenerates
`typst/generated/status.typ` in that same phase; `readme-lint.sh` is RED at HEAD so every
criterion naming it is baseline-relative; `--emit-inventory` rewrites every registered block
tree-wide, so the staging step is `git status --short` followed by an explicit file list, never a
directory add; and `using []` is load-bearing in any multi-scope fixture because `scopedGuarantees`
auto-selects every head-matching context entry when `using` is omitted.

### Roadmap Alignment

No `roadmap_path` was supplied with this dispatch and no roadmap flag is set, so no roadmap was
consulted. The record's own placement is carried in the task description: MILESTONE M1 (part 3 of
3) of `records/proof-mode.md`, STREAM "bimodal scopes", closing the internal chain
`proof_mode_s5_aware_box_scopes` → `proof_mode_cross_modal_scopes_mf_tf` →
`proof_mode_always_sometimes_scopes`.

## Goals & Non-Goals

- **Goals**:
  - `alwaysKDist` -- K distribution for `△`, in TM and in TM⁺.
  - `alwaysNecessitation`, `generalizedAlwaysK` -- empty-context `△` necessitation and the whole-context lift, in TM and in TM⁺.
  - `dniUnderFuture`, `dniUnderPast`, `dneUnderFuture`, `dneUnderPast` -- double-negation introduction and elimination under `F` and `P`.
  - `negFutureToAllFutureNeg`, `negPastToAllPastNeg` -- `⊢ ¬Fφ → G¬φ` and its past mirror.
  - `sometimesToOr`, `orToSometimes` -- both halves of the `▽φ ↔ Pφ ∨ (φ ∨ Fφ)` equivalence, as pure rules, in TM and in TM⁺.
  - `pastToSometimes`, `futureToSometimes` -- the closed schemata the past and future `▽` introductions apply, in TM and in TM⁺.
  - `alwaysImpAllPast`, `alwaysToPresent`, `alwaysImpAllFuture`, `presentToSometimes` -- the TM⁺ copies of the four `always`/`sometimes` projections TM already carries.
  - `alwaysPast`, `alwaysPresent`, `alwaysFuture` -- the contextual "use" rules for an `△` fact, in TM and in TM⁺.
  - `alwaysMp` -- the contextual `△`-scoped modus ponens, in TM and in TM⁺.
  - `sometimesIntro`, `sometimesPastIntro`, `sometimesFutureIntro` -- the three contextual `▽` introductions, in TM and in TM⁺.
  - `sometimesCases` -- the three-way contextual `▽` elimination, in TM and in TM⁺.
  - `boxAlwaysKeep` -- the contextual scope rule carrying a `□` fact into an `△` scope, in TM and in TM⁺.
- **Non-Goals**:
  - New modules. `Perpetual.lean`, `PlusPerpetual.lean`, `PerpetualTest.lean` and
    `docs/user-guide/proof-mode/perpetual.md` are named by the superseded tail of the task
    description; its own binding architecture prefix and the task's recorded `file_scope` name
    only existing files. See `## Decisions`, D1.
  - A `FormalSystem/Automation/ProofMode/ModalTemporalBoolean.lean`. The declared `file_scope`
    names one, but the carrying mechanism is **one shared** table, `carryRules` in
    `FormalSystem/Automation/ProofMode/Carrying.lean`. The predecessor record settled this and
    the ruling is not reopened.
  - Unfolding or folding `△`/`▽`. That is views-tier work, already landed by
    `proof_mode_views_tier`; `register_lview_sig always` and `register_lview_sig sometimes` are
    live. No unfolding is added to these tactics.
  - An `(always, always)` `carryRules` row. `△P → △△P` was not verified and no P1–P6 script
    needs it; a later script wanting it files it as owed.
  - `ltime_reflect` support for `△`/`▽`. `reflectTime (Hφ ∧ (φ ∧ Gφ))` is `G(rφ) ∧ (rφ ∧ H(rφ))`
    while `△(rφ)` is `H(rφ) ∧ (rφ ∧ G(rφ))` — the same conjuncts in a different order, so the
    `reflectionPairs` route is closed by a defeq failure, not by an omission. M1 does not ask for
    it. See `## Decisions`, D7.
  - Fixing `lcases` on a `▽` fact. That defect is in `Boolean.lean`, outside this task's reach,
    and the error-coverage stream owns the surface. See `## Decisions`, D6.
  - New rows in `docs/theorem-index.md`. The DONE WHEN does not ask for them and
    `check-module-invariants.sh` C15 checks only rows that are present.
  - Widening any existing `AxiomAuditTest.lean` row. Two rows are **added** for the new family;
    that file's own docstring warns that widening a `[propext]`-only row deletes the only
    evidence that the boundary sits where it does.
  - A `lsometimes` auto-detecting introduction. `φ` may itself be a `Pψ`, so the witness
    direction is not recoverable from the fact alone; introduction takes an explicit direction.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **P6 is the task's residual risk**: its route was reasoned, not compiled, by either the research or the plan dispatch | H | M | P6 gets its own phase (Phase 6) with the route written out as the contract and a declared length budget. The reference closure (`bridge1`, `bridge2`, `doubleContrapose`, `alwaysDni`, `alwaysDne`, `alwaysMono`, both temporal-duality lemmas, P5, P4, P3 — roughly 600 lines of `Perpetuity/`) gives generous headroom, so the phase reports the ratio rather than an absolute length. Do **not** reach for `lrewrite` or `lsimp` to shorten it: both are excluded from the gate-one rule set, which would disqualify the script at the adequacy gate that follows. |
| A helper added to shorten a script becomes an integrity-constraint-(a) violation | H | M | The test is whether the helper's *statement* is one of P1–P6 or has no client but one of them. `alwaysMp` and `boxAlwaysKeep` pass (several clients each, neither a principle); a `boxToAlways : □φ → △φ` would fail outright — it **is** P1. `pastToSometimes`/`futureToSometimes` pass: each is applied by a contextual introduction rule that P1–P6 do not use. |
| A new declaration reaches into `FormalSystem/Theorems/Perpetuity/` by accident | H | M | `contraposition` and `doubleNegation` each exist **twice**, once in `Perpetuity/Principles.lean` and once under `Propositional/` (`Connectives.lean:310`, `Core.lean:132`), so an unqualified `open` of the wrong namespace silently picks the Perpetuity copy. Import and name the `Propositional` copies explicitly, and have each phase grep the new declarations' transitive module closure for `Theorems.Perpetuity` with a `run_cmd` over `env.header.moduleNames` rather than trusting the import list. |
| `.githooks/pre-commit` is installed (`core.hooksPath` = `.githooks`) and refuses any commit staging a `.lean` path while `typst/generated/status.typ` has drifted | H | H | Every Lean-touching phase (1-6) carries `typst/generated/status.typ` in its own `Files to modify` and runs `bash scripts/typst-sync-check.sh --fix` after a green build, in that same phase. `--fix` reads the built library, so the order is build, then `--fix`, then stage. |
| `futureOrPast`'s rejection message is a mechanical read-out of its keyword set, and its template is recorded in the coverage manifest and pinned in `TemporalTest.lean` | M | H | Phase 4 edits the elaborator, the manifest row (`Temporal.lean \| futureOrPast \| 1`) and the `TemporalTest.lean` pin in the **same** phase and commit. Read the replacement text from the compiler's own output, never typed from this plan. |
| A new `lsometimes` `throwError` site lands with no reviewed manifest row, so `check-proof-mode-error-coverage.sh` FAILs as an unreviewed diagnostic site | M | H | Phase 4 adds one manifest row per new site with a `-- @site:` tagged Tier-A fixture in `ErrorTest.lean`, in the same phase. An unlisted site is a FAIL by design and the remedy is a reviewed row plus a fixture, never an exemption. |
| `CarryingTest.lean`'s `#guard carryRules.map …` key pin mechanically enumerates the table and breaks the moment a row lands | M | H | Phase 4 extends the key list with `(`box, `always, false)`, **appended** after the existing ten, in the same phase and commit as the row. Appending also leaves the three `carries only …` rejection pins untouched: they are per-target (`G`, `X`, `H`) and `always` is a new target. |
| `check-module-invariants.sh` C16's `unusedArguments` env-linter finding on a pinned-but-unread hypothesis | L | L | No signature below pins a hypothesis its body will not read — every premise is consumed. If one arises, the remedy is a **hand-inserted** row in `scripts/nolints.json`, in that file's own four-line `[[linterName, declName], …]` format, placed next to an existing exemption of the same shape; do **not** run `lake exe runLinter --update`, which rewrites the whole ledger (one measured run rewrote 1,119 lines to record one exemption), and do not reach for a `set_option` — the batch pass does not read an option named after a linter it owns. |
| `Scope.always` auto-selection over-selects, because `operatorArgs? \`always` matches any formula definitionally equal to `Hφ ∧ (φ ∧ Gφ)` | M | H | The same hazard already exists for `□` and is already documented in `ModalTemporalBooleanTest.lean`'s "`using []` is load-bearing" comment. Write every new fixture with an explicit `using []`, and say so in the guide paragraph. |
| An `△` goal has two proof paths (`lsplit` and the new scope tactic), and an `△` fact two decompositions (`lcases` and the new use rules) | L | H | Not a defect — `△` **is** that conjunction. Document both in `docs/user-guide/proof-mode/temporal.md` and pin the scope path in the fixtures, so a future reader does not read `lsplit`'s success as a bug. |
| `readme-lint.sh` is already RED at HEAD | L | H | Baseline measured at plan time: exit 1, **8 new stale dates, 0 new missing dates**, enumerated in `## Decisions`. None of the eight is a README this task touches, and both ProofMode READMEs are stamped `2026-11-28`. Every criterion naming this gate is baseline-relative, never "exits 0". |
| A commit dated later than a touched README's `Last verified` stamp creates a new stale finding | L | M | Phase 7 re-runs `readme-lint.sh` and bumps a stamp only on a README this task touched that the run reports **newly** stale. Do **not** bump `FormalSystem/README.md` or `FormalSystem/Automation/README.md`: both carry grandfathered rows in `scripts/readme-date-baseline.txt`, and refreshing a stamp permanently un-grandfathers that row. Prune no baseline row. |
| CI builds with `--wfail`, so any linter warning is a hard failure | M | M | No `show` tactic (linted here); a docstring on every new declaration (C16 docBlame); `def`/`theorem` only, never `lemma` (C23); lowerCamelCase `def` names only — C26 flags a non-trailing underscore in a `def`/`abbrev` last component and `theorem` is **exempt**, so the snake_case theorem names elsewhere in this tree are not a precedent for these `def`s. Keep every line inside the 100-character limit. |
| `check-metalogic-cycles.sh` Assertion B asserts set **equality** against a frozen 10-line upward-import allowlist, so it fails on surplus as well as deficit | M | L | Measured green at the starting commit. No phase below adds an import that crosses from a layer-0 language directory up into `FormalSystem.Theorems.*`: every new declaration lands in a file that already sits in `FormalSystem/Theorems/` or `FormalSystem/Automation/`. If a phase finds itself needing such an import, extend the allowlist **in that same phase** and add `scripts/check-metalogic-cycles.sh` to its file scope — do not work around it by moving a declaration. |
| `longFile` 1500-line ceiling | L | L | Measured: no file this task touches declares a `set_option linter.style.longFile` baseline. The per-phase line estimates below are **per-file deltas against that file's own measured starting length**, never a single accumulating quantity, so the arithmetic is read per file: `TemporalDerived.lean` 1025 + 90 = 1115; `GeneralizedNecessitation.lean` 242 + 40 = 282; `PlusRules.lean` 309 + 85 = 394; `ProofMode/PlusTemporal.lean` 173 + 55 = 228; `ProofMode/Temporal.lean` 149 + 55 = 204; `PlusModalTemporalBoolean.lean` 94 + 15 = 109; `ModalTemporalBoolean.lean` 81 + 25 = 106; `TemporalTest.lean` 289 + 80 = 369; `AxiomAuditTest.lean` 384 + 30 = 414; `ModalTemporalBooleanTest.lean` 152 + 60 + 40 = 252. The largest result is 1115, against a ceiling of 1500, so no file crosses it and no incremental baseline bump is scheduled. Should a file nevertheless cross, the escape valve is a `set_option linter.style.longFile N` placed after that file's module docstring, with `N` the linter's own computed `candidate` for that file's then-current length (`max(1500, (lines / 100) * 100 + 200)`) — re-read `Mathlib/Tactic/Linter/Style.lean` at the pinned toolchain rather than trusting that arithmetic, and never `longFile 0`. |
| Territory collision with the two sibling tasks dispatched this same cycle | M | M | Measured no overlap: sibling 1002's declared scope is `FormalSystem/Tactic/{FormulaViews,FormulaPositions,FormulaSyntax}.lean` + `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean`; sibling 1003's is `scripts/check-module-invariants.sh`. **Both are inside this task's verification reach rather than its edit reach**: `FormalSystem/Tactic/*` is in the `FormalSystem.Automation.ProofMode` import closure every phase below builds, and `check-module-invariants.sh` is named by every phase's criteria. Per the dispatch's concurrency note, treat an unexplained build failure in `FormalSystem/Tactic/**`, or a changed invariants verdict, as possibly a sibling's in-flight edit — check `git log` and report rather than editing or dismissing it. Never run `git-snapshot.sh` in its reverting default mode. |
| `check-module-invariants.sh` reports a spurious FAIL, in either of two measured ways | M | M | Both hit at plan time and recorded in this task's `issues.jsonl`, and both are re-run rather than acted on. (i) A **`nix-profile` swap mid-run**: "8 CHECK GROUP(S) FAILED" with eight `/home/benjamin/.nix-profile/bin/python3: No such file or directory` errors interleaved and **no** `FAIL` group line printed at all, while the same absolute path executed fine moments later. (ii) **Build-lock contention**: a lone `C1` "timed out after 600s waiting for the shared build lock (`.lake/build-guard.lock`)" with every other group PASS — confirm no competing `lake` is running, then re-run. The gate is green at `e120d4841` on a contention-free, flake-free run, so a *substantive* FAIL in any phase is that phase's own new finding. |
| `lean-challenge-snapshot.sh --check` reports drift because 16 of the 26 Challenge names each denote two declarations in different namespaces | L | H | Accepted, and pre-existing in kind: the merged temporal and modal rows already use one short name per language pair (`futureKeep`, `pastKeep`, `boxKeep`, `diamondKeep`, `boxFutureKeep`, `boxPastKeep`), because `Language.ruleName` takes a TM/TM⁺ name pair. The `--check` verdict is ADVISORY ONLY per `rules/plan-compliance.md`; a drift finding of this shape is not grounds to fail a phase. |

## Decisions

- **Premise re-validation of the dispatch description, stated explicitly even where it only
  confirms.** The description was 8 days old at run start and the dispatch extracted its whole
  binding prefix as a trigger-class line. Each load-bearing claim was checked against live state
  at `e120d4841`, not inherited.
  1. "NO ModalTemporal MODULE OR CLASS … Rules joining Modal and Temporal … are filed in
     ModalTemporalBoolean (PlusModalTemporalBoolean for TM+), in its scope-rule section" —
     **confirmed and honoured**: `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` (81
     lines) and `PlusModalTemporalBoolean.lean` (94 lines) both exist, each with a scope-rule
     section ahead of its formulas, and `boxAlwaysKeep` joins that section in each.
  2. "`always φ` is DEFINED as `Hφ ∧ (φ ∧ Gφ)`" and "`sometimes φ` is `¬ always ¬φ`
     (`φ.neg.always.neg`), NOT a disjunction" — **confirmed**:
     `FormalSystem/Syntax/Connectives.lean:190,193` define both as `abbrev`s over any `L` with
     the required operator classes, which is also why the `PlusFormula` copies exist without a
     separate definition.
  3. "the elaborators' operator matching (`operatorArgs?`) will see `sometimes` as a negation,
     not as `or`" — **false as stated**, and the truth is worse: it matches `or` with junk
     operands. Corrected in D6; the plan's design does not depend on the description's reading.
  4. "Folding and unfolding always and sometimes is a VIEW and comes from
     `proof_mode_views_tier`, on which this record now depends" — **confirmed and discharged**:
     `register_lview_sig always` and `register_lview_sig sometimes` are live in
     `FormalSystem/Tactic/TemporalFormulaViews.lean` and that record's status is `completed`.
     Nothing is owed here.
  5. "DEPENDENCIES AS FILED: `proof_mode_cross_modal_scopes_mf_tf` (hard)" — **satisfied**: that
     record's status is `completed`, and `carryRules` carries ten rows ending in
     `(box, allFuture)` and `(box, allPast)`, with `boxFutureKeep`/`boxPastKeep` live in both
     languages. `boxAlwaysKeep` reaches down to the `temporalPast` that record landed.
  6. "Expected new modules: Perpetual.lean in each ProofMode directory, PlusPerpetual.lean,
     PerpetualTest.lean, guide page perpetual.md" — **superseded**, see D1.
  7. "FILE LAYOUT (binding) … acceptance tests live one file per tactic family … aggregated by
     Tests/BimodalTest/Automation/ProofModeTest.lean, which only imports them" — **confirmed**:
     12 family files are present and the aggregator imports exactly those 12 and nothing else of
     substance. Since no new test file is created, **the aggregator needs no edit**, and the
     recorded `file_scope` entry naming it is not exercised.
  8. "The existing acceptance tests must keep passing unchanged" — **honoured with two named
     exceptions**, each a mechanically-derived pin rather than a fixture: the `#guard` key list
     in `CarryingTest.lean` and the `futureOrPast` message pin in `TemporalTest.lean`. The
     file-layout rule explicitly permits touching an inventory line in a shared file for the one
     line a change needs.

- **D1 — No new modules, no new test file, no new guide page.** The description's binding prefix
  states "NO ModalTemporal MODULE OR CLASS … binding over the text below wherever they differ",
  and files this capability as "Temporal for always and sometimes themselves … and
  Modal-with-Temporal for `□` facts entering an always scope". The task's own recorded
  `file_scope` names only existing files. The later "Expected new modules: …" sentence is the
  superseded text, and a plan creating those files would add a fifth family name to a scheme the
  architecture record says is used in exactly six places with four interaction names.

- **D2 — Filing follows the accepted purity/import-direction ruling** (the conclusion-keyed
  purity criterion and the closed-schema rule, both now carried in
  `records/proof-mode-architecture.md`'s own tracked text, and designed in
  `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md`,
  decisions D1/D2/D6). A declaration stated `⊢[fc] A` over the empty context is a closed theorem
  schema and leaves the proof-mode tree; a declaration transforming derivations under an
  arbitrary context is a contextual rule and stays; a contextual rule's family index is the set
  of families named by the formula it *derives*.

  | Declaration(s) | Kind | Conclusion | Destination |
  |---|---|---|---|
  | `alwaysKDist`, `dniUnderFuture`, `dniUnderPast`, `dneUnderFuture`, `dneUnderPast`, `negFutureToAllFutureNeg`, `negPastToAllPastNeg`, `pastToSometimes`, `futureToSometimes`, `sometimesToOr`, `orToSometimes` | closed schemata | `⊢[fc] …` | **Below**: `FormalSystem/Theorems/TemporalDerived.lean` |
  | `alwaysNecessitation` | closed rule over `[]` | `⊢ △A` | **Below**: `FormalSystem/Theorems/GeneralizedNecessitation.lean`, beside `pastNecessitation` |
  | `generalizedAlwaysK` | contextual | `Γ.map always ⊢ △φ` | **Below**: `FormalSystem/Theorems/GeneralizedNecessitation.lean`, beside its three siblings |
  | `alwaysPast`, `alwaysPresent`, `alwaysFuture`, `alwaysMp`, `sometimesIntro`, `sometimesPastIntro`, `sometimesFutureIntro`, `sometimesCases` | contextual | `Γ ⊢ Hφ` / `φ` / `Gφ` / `△B` / `▽φ` / `ψ` | `FormalSystem/Theorems/ProofMode/Temporal.lean` |
  | `boxAlwaysKeep` | contextual | `Γ ⊢ △□P` (Modal+Temporal, no connective) | `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`, scope-rule section |
  | TM⁺ `alwaysNecessitation`, `alwaysKDist`, `generalizedAlwaysK`, `alwaysImpAllPast`, `alwaysToPresent`, `alwaysImpAllFuture`, `presentToSometimes`, `pastToSometimes`, `futureToSometimes`, `sometimesToOr`, `orToSometimes` | TM⁺ schema layer | — | `FormalSystem/Theorems/ProofMode/PlusRules.lean` |
  | TM⁺ `alwaysPast`, `alwaysPresent`, `alwaysFuture`, `alwaysMp`, `sometimesIntro`, `sometimesPastIntro`, `sometimesFutureIntro`, `sometimesCases` | contextual | as above | `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` |
  | TM⁺ `boxAlwaysKeep` | contextual | `Γ ⊢ △□P` | `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean`, scope-rule section |

  The TM⁺ schema layer is `PlusRules.lean` rather than a below-the-tree TM⁺ module because no
  such module exists: that ruling's own "missing TM⁺ derived-theorem layer" item anticipates one
  and is not this task's work. `PlusRules.lean` already holds `gDistribution`, `hDistribution`
  and `pastNecessitation` on exactly the same footing.

- **D3 — Rules are stated about `△` and `▽` directly, never through their unfoldings.** The
  architecture record: "`◇`, `⟐`, `G`, `F` and always are defined through negation and
  conjunction; their rules are stated about them directly, and the view tier relates them to
  their definitions." So `alwaysPast : Γ ⊢ △A → Γ ⊢ HA` is Temporal-pure even though `△` expands
  to a conjunction, and no rule in this task may be stated as a conjunction rule in disguise.
  Purity is a property of the conclusion, so the object-language implications in
  `alwaysMp`'s and `sometimesCases`' premises are permitted — exactly as they already are in
  `Temporal.lean`'s existing `futureMp`/`pastMp`.

- **D4 — The `sometimes` elimination is its own tactic family, not an `ltemporal_cases` arm.**
  `ltemporal_cases` on an `F`/`P` eventuality opens exactly one body goal; a `▽` fact opens
  three. The shapes do not unify, and the existing `as` name-count check ("expected an event
  name and N scoped assumption names") would read wrongly. The surface is a bare-keyword form in
  the house style of `luntil intro` / `lsince intro`: `lsometimes cases d as h₁ h₂ h₃` for the
  three-way elimination, and `lsometimes past|present|future using d` for introduction.
  `△` introduction, by contrast, adds **no** new syntax: `ltemporal_intro`'s direction keyword is
  already a `colGt ident`, so `ltemporal_intro always using [...] keeping [...] as h …` parses
  today and only `futureOrPast`'s three-way widening is needed.

- **D5 — The new tactic family owes two `AxiomAuditTest.lean` rows.** That file's stated
  convention is "one representative script per tactic family, in TM and in TM⁺". An
  `always`/`sometimes` family with no row would be the first exception. The rows are **added**,
  never grafted onto an existing one, and their expected sets are the measured ones:
  `[propext, Classical.choice, Quot.sound]` for the TM script, because `△` introduction routes
  through `generalizedAlwaysK`, whose induction goes through `deductionTheorem` in
  `FormalSystem/Metalogic/`, which is where `Classical.choice` and `Quot.sound` enter; and the
  lighter TM⁺ profile for the TM⁺ carrying script. A `[propext]`-only expectation would be
  wrong, not tighter.

- **D6 — The `▽`-as-`or` mis-match is reported, not fixed here.** Measured by the research
  dispatch: on `h : [▽A] ⊢ ▽A`, `lcases h as hl hr` **succeeds** and opens two branches, the
  first carrying `hl : … ⊢ A.neg.allPast.imp (A.neg.and A.neg.allFuture).neg` and the second the
  `⊥` branch, because `▽A = (△¬A) → ⊥` unifies with `or ?X ?Y = (¬?X) → ?Y` at `?Y := ⊥`. It is
  a defect in `Boolean.lean`'s `lcases`, outside this task's reach, and the error-coverage
  stream (`proof_mode_error_message_coverage`) already owns that surface. This task's obligation
  is discharged by making the sanctioned three-way tactic exist and pinning it in
  `TemporalTest.lean`; Phase 7 records the defect in the guide as a known trap so a reader does
  not mistake the wrong success for the sanctioned path.

- **D7 — `ltime_reflect` is not extended to `△`/`▽`.** `reflectTime (Hφ ∧ (φ ∧ Gφ))` is
  `G(rφ) ∧ (rφ ∧ H(rφ))`, whereas `△(rφ)` is `H(rφ) ∧ (rφ ∧ G(rφ))`: the same conjuncts in a
  different order, so the two are not equal as formula data and adding `(always, always)` to
  `reflectionPairs` would make `reflectedType`'s defeq check fail. `ltime_reflect` on an `△` goal
  therefore yields a conjunct-swapped conjunction with the `△` fold lost. M1's done-when does not
  require it; this is a documented limitation, recorded in the guide in Phase 7, not an owed item.

- **D8 — The Perpetuity condition is read as both an import and a citation condition, and
  discharged mechanically.** Integrity constraint (b) is read transitively: a *rule* the scripts
  use must not reach into `FormalSystem/Theorems/Perpetuity/` either, which is what
  `ModalTemporalBoolean.lean`'s own module docstring already claims per module. Every phase
  therefore verifies the condition with a `run_cmd` probe over `env.header.moduleNames` for a
  `FormalSystem.Theorems.Perpetuity*` module set, not by reading the import list. The one
  deliberate exception is `ModalTemporalBooleanTest.lean`, which imports
  `FormalSystem.Automation.ProofMode` and so cannot have an empty Perpetuity closure; there the
  condition is discharged textually instead, by a grep over the P1–P6 scripts' own bodies for
  `Perpetuity` and for each of the reference names, which is exactly what constraint (b) asks of
  a script.

- **D9 — No `sorry`, no new axiom, no deferral.** Every signature below was elaborated at plan
  time and every body was compiled by the research dispatch, with the single exception of the P6
  assembly, which Phase 6 owns and whose contingency is recorded under
  `## Rollback/Contingency`. Nothing is planned for a follow-up task.

### Plan-time measurements

All figures below were measured against the starting commit `e120d4841`, at plan-authoring time,
and are this plan's own readings rather than carried report figures.

| Probe | Result |
|---|---|
| All 42 Challenge declarations (26 distinct names across the TM and TM⁺ namespaces), `sorry` bodies, over `ProofMode.PlusTemporal` + `ProofMode.ModalTemporalBoolean`, via `lake env lean` | exit 0; **42 diagnostics, every one `declaration uses 'sorry'`**, zero errors |
| `FormalSystem/Syntax/Connectives.lean:149,171` | `someFuture φ = untl ⊤ φ`, `somePast φ = snce ⊤ φ` — Until/Since-based, with `someFuture'`/`somePast'` the `¬G¬`/`¬H¬` forms |
| `git config core.hooksPath` | `/home/benjamin/Projects/BimodalLogic/.githooks`; `pre-commit` present — the commit-blocking surface is armed |
| `set_option linter.style.longFile` in any touched file | none declared; largest touched file `TemporalDerived.lean` at 1025 lines, ceiling 1500 |
| `carryRules` | 10 rows, ending `(box, allFuture)`, `(box, allPast)`; the `#guard` key pin at `CarryingTest.lean:25-29` enumerates all ten |
| `operatorSymbol` (`Meta.lean`) | 8 rows (`allFuture`, `allPast`, `box`, `diamond`, `stab`, `dstab`, `next`, `prev`), falling through to `Name.toString` — no `always`/`sometimes` row |
| `Scope` (`Modal.lean`) | 4 constructors (`necessity`, `settled`, `future`, `past`); `Scope.rule` has 7 arms plus one `throwError` |
| `futureOrPast` (`Automation/ProofMode/Temporal.lean:481`) | returns `Bool`; `introduceKeeping` takes `past : Bool`. Both are `private`, so the three-way widening is file-local |
| `ltemporalIntroKeeping` syntax | direction is `ppSpace colGt ident`, so `always` parses with **no syntax change** |
| Coverage-manifest rows at risk | `Temporal.lean \| futureOrPast \| 1` (template `` expected `future` or `past` ``, COVERED by `TemporalTest.lean`); `Modal.lean \| Scope.rule \| 1` (template unchanged — the new `.always` arms add no `throwError`) |
| `Tests/BimodalTest/Automation/ProofModeTest.lean` | imports exactly the 12 existing family files; no new test file, so **no aggregator edit** |
| Live file lengths | `TemporalDerived.lean` 1025, `GeneralizedNecessitation.lean` 242, `ProofMode/Temporal.lean` 149, `ProofMode/PlusTemporal.lean` 173, `ProofMode/PlusRules.lean` 309, `ProofMode/ModalTemporalBoolean.lean` 81, `ProofMode/PlusModalTemporalBoolean.lean` 94, `Automation/ProofMode/Temporal.lean` 510, `Automation/ProofMode/Carrying.lean` 129, `CarryingTest.lean` 187, `TemporalTest.lean` 289, `ModalTemporalBooleanTest.lean` 152, `ErrorTest.lean` 599, `AxiomAuditTest.lean` 384, `docs/user-guide/proof-mode/temporal.md` 62, `modal-temporal-boolean.md` 48, `docs/user-guide/derivation-proof-mode.md` 130 |

Gate baselines at `e120d4841`:

| Gate | Baseline |
|---|---|
| `scripts/typst-sync-check.sh --counts-only` | **GREEN**: `MISMATCH_COUNT=0`, exit 0 |
| `scripts/check-metalogic-cycles.sh` | **GREEN**: exit 0, all assertions PASS; the upward-import allowlist is exactly 10 lines, all from `MinusLanguage.AxiomDischarge` and `OpenLanguage.OpenErasure` |
| `scripts/check-copyright-headers.sh --strict` | **GREEN**: exit 0, `missing: 0`, `nonconforming: 0`, `total: 810` |
| `scripts/check-header-attribution.sh --strict` | **GREEN**: exit 0, 804 clean, 6 waived, 5 import-only cleared, **0 unreviewed candidate pairs** |
| `scripts/check-proof-mode-error-coverage.sh` | **GREEN**: `RESULT: PASS`, exit 0, 147 sites, 93 COVERED, 53 UNREACHABLE, 1 DYNAMIC, `uncovered: 0` |
| `scripts/readme-lint.sh` | **RED**: exit 1; **8 new stale dates, 0 new missing dates**; 0 baseline rows newly prunable. The eight: `FormalSystem/Metalogic/Conservativity/README.md`, `FormalSystem/Metalogic/Conservativity/Star/README.md`, `FormalSystem/Metalogic/Expressiveness/README.md`, `FormalSystem/Metalogic/Expressiveness/SeparationZ/README.md`, `FormalSystem/Metalogic/SoundnessLemmas/README.md`, `FormalSystem/Metalogic/WeakCanonical/README.md`, `FormalSystem/NomicLanguage/README.md`, `FormalSystem/SourceLanguage/README.md` — none of them a README this task touches |
| `scripts/check-module-invariants.sh` | **GREEN**: exit 0, 57 PASS check groups, zero FAIL — see `### Module-invariants baseline` below for the two discarded runs and the spurious-FAIL signatures each produces |

### Module-invariants baseline

**Baseline: GREEN — exit 0, 57 PASS check groups, zero FAIL.** Every criterion in this plan that
names `scripts/check-module-invariants.sh` is therefore stated **absolutely**, which
`plan-format.md`'s own escape hatch calls correct and preferred for a gate that is green at the
starting commit. A failing group in any phase below is a new finding belonging to that phase, not
a pre-existing one to be reasoned away — with the two measured exceptions recorded next.

Reaching that figure took three runs, and the two discarded ones are recorded here because each
produces a *spurious* FAIL an implementer will otherwise mistake for a real finding. Both are in
this task's `issues.jsonl`.

- **Run 1 — a `nix-profile` swap mid-run.** Reported "8 CHECK GROUP(S) FAILED" with eight
  `/home/benjamin/.nix-profile/bin/python3: No such file or directory` errors interleaved, and
  printed **no** `FAIL` group line at all: the interpreter crash aborted each affected group
  before its verdict. The same absolute path executed fine moments later (Python 3.13.15). A
  multi-group FAIL whose log carries that string is an environment flake — re-run before acting
  on it.
- **Run 2 — build-lock contention.** Exactly one failing group, `C1`,
  "timed out after 600s waiting for the shared build lock
  (`.lake/build-guard.lock`)", with 55 others PASS and no flake. Three plan dispatches were
  taking Lean baselines on this one shared tree. A lone `C1` lock-timeout FAIL is contention, not
  a build break — confirm no competing `lake` is running, then re-run.

The authoritative run is the third, taken once both sibling dispatches had finished and nothing
else was building: `C1` green (`lake build` and `lake build BimodalTest` each exit 0), all 57
groups PASS, exit 0.

### Declared-scope extensions this plan requires

`active_projects[].file_scope` is descriptive and anticipated, not filesystem-validated
(`rules/state-management.md`, File Scope), and the harvest at plan postflight takes its value
from the per-phase `Files to modify` blocks below. The following paths are **not** in the
currently declared scope and are required for the change to land green; each is declared in the
phase that touches it.

| Path | Why required |
|---|---|
| `FormalSystem/Theorems/TemporalDerived.lean` | the eleven TM closed schemata, beside the existing `always` projections |
| `FormalSystem/Theorems/GeneralizedNecessitation.lean` | `alwaysNecessitation` and `generalizedAlwaysK`, beside `pastNecessitation` and the three `generalized*K` |
| `FormalSystem/Theorems/ProofMode/PlusRules.lean` | the eleven TM⁺ closed schemata and the TM⁺ lift |
| `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` | the TM⁺ `boxAlwaysKeep`, in its scope-rule section |
| `FormalSystem/Automation/ProofMode/Modal.lean` | holds `Scope` and `Scope.rule`: one constructor, one `Scope.operator` arm, two `Scope.rule` arms |
| `FormalSystem/Automation/ProofMode/Meta.lean` | holds `operatorSymbol`: two new rows |
| `FormalSystem/Automation/ProofMode/Carrying.lean` | holds `carryRules`: the `(□, △)` row and its docstring table row |
| `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` | the `#guard` key pin mechanically enumerates the table |
| `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` | the Tier-A `-- @site:`-tagged `#guard_msgs` fixtures for each new `throwError` site |
| `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` | the two new tactic-family axiom rows (D5) |
| `scripts/proof-mode-error-coverage-manifest.txt` | one reviewed row per new site, plus the `futureOrPast` template update |
| `typst/generated/status.typ` | `formalsystem-line-count` and `tests-line-count` both move; `.githooks/pre-commit` blocks otherwise |
| `FormalSystem/Theorems/README.md` | generated inventory block `dir=FormalSystem/Theorems`: `Lines` rows move |
| `FormalSystem/Automation/README.md` | generated inventory block `dir=FormalSystem/Automation`, if `--emit-inventory` moves it |
| `FormalSystem/README.md` | generated `dir=FormalSystem rows=loose` block, if `--emit-inventory` moves it |
| `README.md` | generated `dir=FormalSystem rows=totals` block: live totals move |
| `Tests/BimodalTest/Automation/README.md` | hand-written rows for `ProofMode/TemporalTest.lean` and `ProofMode/ModalTemporalBooleanTest.lean`, whose descriptions become incomplete |
| `scripts/readme-date-baseline.txt` | only if a stamp refresh un-grandfathers a row (Phase 7, conditional) |

Two already-declared paths are **not** exercised and no phase below touches them:
`FormalSystem/Automation/ProofMode/ModalTemporalBoolean.lean` (does not exist; a Non-Goal) and
`Tests/BimodalTest/Automation/ProofModeTest.lean` (no new test file, so the aggregator needs no
import line). Every other already-declared path is touched by at least one phase below.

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

Phases within the same wave can execute in parallel. This plan is fully sequential, and the edge
from 2 to 3 is the one that is not a content dependency: the TM⁺ schemata transfer from Phase 1's
TM schemata, not from Phase 2's contextual rules. The edge is declared anyway because every
Lean-touching phase regenerates the **same two** commit-coupled generated surfaces
(`typst/generated/status.typ` and the module-inventory blocks), so two such phases cannot run
concurrently without racing each other's regeneration. The remaining edges are genuine: the TM
schemata must exist before the TM contextual rules apply them, both languages' rules must exist
before `Scope.rule` and `carryRules` can name them, the tactic surface must exist before any
script can exercise it, P6 consumes P3/P4/P5's scripts as its own sub-steps, and the
documentation describes the finished capability.

---

### Phase 1: The TM closed schemata below the tree [COMPLETED]

**Goal**: `FormalSystem/Theorems/TemporalDerived.lean` carries the eleven closed `△`/`▽` schemata
and `FormalSystem/Theorems/GeneralizedNecessitation.lean` carries `alwaysNecessitation` and
`generalizedAlwaysK`, at the signatures pinned under `## Lean Challenge Statements`, with no
citation of anything under `FormalSystem/Theorems/Perpetuity/`.

**Tasks**:
- [x] In `FormalSystem/Theorems/TemporalDerived.lean`, add `alwaysKDist` to the
      `DistributionVariants` section (beside `gDistribution`/`hDistribution`'s variants), each
      with its own docstring. Body: `generalizedAlwaysK`-free — build it from `gDistribution`,
      `hDistribution` and the conjunction kit, or by `combineImpConj3` over the three projection
      composites; whichever shape elaborates, keep it free of `Theorems.Perpetuity`.
      *(deviation: altered — the three `△` projections are written out inline as `let`-bound
      one-step `lceImp`/`rceImp` compositions instead of citing `alwaysImpAllPast`/
      `alwaysToPresent`/`alwaysImpAllFuture`, because `ConjunctionElimination` follows
      `DistributionVariants` in this file and a citation would forward-reference. Section
      placement, statement and `gDistribution`/`hDistribution` route all as planned.)*
- [x] Add `dniUnderFuture`, `dniUnderPast`, `dneUnderFuture`, `dneUnderPast` to the
      `TemporalContraposition` section. Each is the `F`/`P` monotone image of
      `Propositional.Core.doubleNegation` / `Combinators.notNotIntro`; name the `Propositional`
      copies **explicitly**, since `doubleNegation` also exists in `Perpetuity/Principles.lean:53`
      and an unqualified `open` picks the wrong one.
- [x] Add `negFutureToAllFutureNeg` and `negPastToAllPastNeg` to the `TemporalDuality` section,
      routing through that section's existing `F`/`G` and `P`/`H` duality lemmas rather than
      through a definitional unfolding: `F` and `P` are Until/Since-based here
      (`Connectives.lean:149,171`), so `Fφ` is not syntactically `¬G¬φ`.
      *(deviation: altered — REVIEW ITEM. The section's two existing duality lemmas (`fNegG`,
      `pNegH`) are pure DNI (`notNotIntro` at `F(¬φ)`/`P(¬φ)`) and cannot supply the
      `F`/`P`-monotone image of double-negation ELIMINATION these two statements need. Both are
      therefore `contraposition (someFutureMono (Propositional.doubleNegation φ))` and its past
      mirror — the same route `dneUnderFuture`/`dneUnderPast` take, written out because those
      two live in the later `TemporalContraposition` section. Section placement and pinned
      signatures unchanged; no definitional unfolding of `F`/`P` is used.)*
- [x] Add `pastToSometimes` and `futureToSometimes` to the `ConjunctionElimination` section,
      beside the existing `presentToSometimes`. Each is `contraposition` (the
      `Propositional.Connectives` copy, **not** `Perpetuity/Principles.lean:117`) of an `always`
      projection at `¬φ`, composed with the matching `dni` lemma.
- [x] Add `sometimesToOr` and `orToSometimes` in a new
      `/-! ### The `Pφ ∨ φ ∨ Fφ` form of sometimes -/` section. These are **pure rules, not
      views** — the task description is explicit that this equivalence "is a logical equivalence,
      not a view, and stays a pure rule here". Do not register either as an `lview`.
- [x] In `FormalSystem/Theorems/GeneralizedNecessitation.lean`, add `alwaysNecessitation` beside
      `pastNecessitation`: `△A = HA ∧ (A ∧ GA)`, so the body is `andIntro` over
      `pastNecessitation A d`, `d` and `DerivationTree.temporal_necessitation A d`.
- [x] Add `generalizedAlwaysK` beside `generalizedPastK`, as the fourth copy of the same
      induction: base case `alwaysNecessitation φ h`; inductive step `deductionTheorem`, the
      inductive hypothesis, `alwaysKDist` weakened to the mapped context, `modus_ponens`, then
      `reverseDeduction`. Follow the three existing siblings' shape line for line rather than
      inventing a shorter one. *(deviation: altered — REVIEW ITEM. The induction's shape is
      exactly the three siblings', but the `alwaysKDist` it weakens is a NEW
      `private alwaysKDistLocal` declared in `GeneralizedNecessitation.lean` rather than
      `TemporalDerived.alwaysKDist`: `TemporalDerived.lean` IMPORTS this module, so citing the
      public schema would be a circular import. This follows the file's own `tempKDistLocal`
      precedent, which exists for the identical reason and says so in its section comment. Both
      pinned declarations land at their pinned signatures; `alwaysKDistLocal` is `private` and
      adds no public name.)*
- [x] Give every new declaration a docstring (C16 docBlame) and a lowerCamelCase name (C26 flags
      a non-trailing underscore in a `def`/`abbrev` last name component; `theorem` is exempt, so
      the snake_case theorem names in this tree are not a precedent).
- [x] Add no row to `docs/theorem-index.md` and no `AxiomAuditTest.lean` row in this phase (the
      first is a Non-Goal; the second is Phase 5's).
- [x] Verify the Perpetuity condition mechanically, not by reading imports: elaborate a `run_cmd`
      probe over `env.header.moduleNames` for the two edited modules' import closure and confirm
      the `FormalSystem.Theorems.Perpetuity*` set is empty.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved. Never `git add -A`, a
      directory pathspec, or a glob.

**Verification notes (Phase 1)**: scoped
`lake build FormalSystem.Theorems.ProofMode` exit 0, zero warnings; whole-project
`lake build` exit 0 (3029 jobs) and `lake build BimodalTest` exit 0 (3118 jobs), both
zero-warning, as the tier-`full` phase-close gate. `run_cmd` probe over
`env.header.moduleNames`: `PERPETUITY_MODULES: []` for the `TemporalDerived` closure (3004
modules). `#print axioms` measured per declaration: `[propext]` for `dniUnderFuture`,
`dniUnderPast`, `dneUnderFuture`, `dneUnderPast`, `negFutureToAllFutureNeg`,
`negPastToAllPastNeg`, `alwaysNecessitation`; `[propext, Classical.choice, Quot.sound]` for
`alwaysKDist`, `pastToSometimes`, `futureToSometimes`, `sometimesToOr`, `orToSometimes`,
`generalizedAlwaysK`. No `Lean.ofReduceBool` anywhere. `typst-sync-check.sh --counts-only`:
`MISMATCH_COUNT=0`, exit 0. **Scope Hypothesis overrun recorded**: `TemporalDerived.lean`
1025 → 1235 (+210 against a predicted +90) and `GeneralizedNecessitation.lean` 242 → 324 (+82
against +40), the excess being docstrings and the new module-docstring inventory block; both
remain far under the 1500-line `longFile` ceiling, so no baseline bump is needed.
**`check-module-invariants.sh` deferred**: per this dispatch's Batch Gate Deferral directive the
complete gate set is not independently re-run per phase; one run was taken and its FAILs traced
to a Phase 2 edit in flight during that run (recorded in `issues.jsonl`), so a clean run is owed
at Phase 7 and at the once-per-batch close.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that exactly two `.lean` files are edited, that 13
declarations are added and no existing signature changes, that `TemporalDerived.lean` grows from
**1025** lines by roughly 90 and `GeneralizedNecessitation.lean` from **242** by roughly 40, and
that three generated surfaces move alongside them. Both line figures are this plan's own
plan-time readings of the live files, recorded under `### Plan-time measurements`; re-read them
rather than trusting these numbers. Confirm the file set by `git status --short` before staging
and compare against the `Files to modify` list; if `--emit-inventory` or `--fix` touched anything
else, report it rather than staging it.

**Tier Justification**: every declaration is additive, no existing signature changes, and the new
names have no consumer until Phase 2, so the blast radius is these two modules plus the
`FormalSystem.Theorems.ProofMode` aggregator that re-exports their consumers, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates exactly that set.

**Files to modify**:
- `FormalSystem/Theorems/TemporalDerived.lean` - the eleven closed always/sometimes schemata, placed in the existing DistributionVariants / TemporalContraposition / TemporalDuality / ConjunctionElimination sections plus one new section
- `FormalSystem/Theorems/GeneralizedNecessitation.lean` - `alwaysNecessitation` and `generalizedAlwaysK`
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `formalsystem-line-count` moves and `.githooks/pre-commit` refuses this phase's commit otherwise
- `FormalSystem/Theorems/README.md` - generated inventory block `dir=FormalSystem/Theorems`: both files' `Lines` rows move
- `README.md` - generated `dir=FormalSystem rows=totals` block: live line counts move

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
  exits 0 with **zero warnings** (CI builds `--wfail`, so a warning is a failure).
- `grep -n 'sorry' FormalSystem/Theorems/TemporalDerived.lean
  FormalSystem/Theorems/GeneralizedNecessitation.lean` finds nothing, and no declaration uses a
  vacuous body (`:= True`, `:= trivial`, `:= Unit`).
- A `run_cmd` probe over `env.header.moduleNames` reports an **empty**
  `FormalSystem.Theorems.Perpetuity*` set for both edited modules' closure.
- `#print axioms` on each of the 13 new names reports a set inside
  `[propext, Classical.choice, Quot.sound]`, with **no** `Lean.ofReduceBool` row. Record the
  measured set per declaration; a set acquiring anything outside that bound is a finding, not a
  stale expectation.
- `bash scripts/check-module-invariants.sh` exits 0 with **every** check group PASS — absolute,
  the gate being green at `e120d4841` (57 PASS groups, zero FAIL). `INV`, `C15`, `C16`, `C26` and
  `C33` are the groups this phase's edits can move, so name them explicitly when reporting, but
  any failing group is a new finding. Two spurious-FAIL signatures are exempt and re-run rather
  than acted on, both recorded under `### Module-invariants baseline`: a multi-group FAIL whose
  log carries `/home/benjamin/.nix-profile/bin/python3: No such file or directory`, and a lone
  `C1` "timed out after 600s waiting for the shared build lock" under concurrent builds.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 —
  absolute, the gate being green at `e120d4841`.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with all assertions PASS — absolute, the gate
  being green at `e120d4841`. Assertion B asserts set equality against a frozen allowlist, so a
  failure here means a new upward import this phase must not create.

---

### Phase 2: The TM contextual rules [COMPLETED]

**Goal**: `FormalSystem/Theorems/ProofMode/Temporal.lean` carries the eight contextual `△`/`▽`
rules and `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`'s scope-rule section
carries `boxAlwaysKeep`, at the pinned signatures, each reaching **down** to a Phase 1 schema and
never sideways.

**Tasks**:
- [x] In `FormalSystem/Theorems/ProofMode/Temporal.lean`, open a
      `/-! ## Always and sometimes -/` section and add `alwaysPast`, `alwaysPresent`,
      `alwaysFuture` as `ctxMp (thmIn (alwaysImpAllPast φ)) h` and its two siblings, reaching
      down to `TemporalDerived`'s existing projections.
- [x] Add `alwaysMp` as `ctxMp (ctxMp (thmIn (alwaysKDist A B)) hAB) hA`, in the same shape as
      the file's existing `futureMp`/`pastMp`. Extend that section's docstring note — "Both
      conclusions name only a temporal operator, so these are pure under the conclusion-keyed
      test even though their premises carry an object-language implication" — to cover `alwaysMp`
      and `sometimesCases` rather than writing a second, divergent justification.
- [x] Add `sometimesIntro`, `sometimesPastIntro`, `sometimesFutureIntro` as `ctxMp (thmIn …) h`
      over `presentToSometimes`, `pastToSometimes` and `futureToSometimes` respectively.
- [x] Add `sometimesCases` with the three implication premises in past, present, future order:
      compose `sometimesToOr` with `Propositional.Core.orElim` twice. Name the `Propositional`
      `orElim` explicitly.
- [x] Update the module docstring to name the new section, keeping its existing statement that
      "the closed schemata these contextual rules apply are not proof-mode content: they live in
      the derived-theorem layer below this directory, in
      `FormalSystem/Theorems/TemporalDerived.lean`" — which now covers these rules too.
- [x] In `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`, add `boxAlwaysKeep` to the
      existing `/-! ### Carrying a `□` fact into a temporal scope -/` section, after
      `boxFutureKeep`/`boxPastKeep`. Its closed schema is `⊢ □P → △□P`, assembled by
      `combineImpConj3` over three `□P`-premised implications. Verified at plan time:
      `combineImpConj3 hA hB hC : ⊢ P → (A ∧ (B ∧ C))` (`Combinators.lean:622`) and
      `△X = HX ∧ (X ∧ GX)`, so at `P := □P` and `X := □P` the three arguments are that file's own
      `temporalPast` (`□P → H□P`, landed by the predecessor record),
      `Combinators.identity P.box` (`□P → □P` — `△`'s middle conjunct is `□P` itself, so **no**
      modal T step is involved) and `Combinators.temporalFutureDerived` (`□P → G□P`). Both
      `Combinators` names are already in this file's import closure. Declare the schema in the
      same file if it needs a name, keeping it Perpetuity-free; do not reach for
      `Perpetuity.perpetuity3`, which is a different statement and a forbidden citation.
- [x] Extend that file's module docstring to name the `△` target alongside `G` and `H`, and
      restate its Perpetuity-free claim.
- [x] Give every new declaration a docstring and a lowerCamelCase name. Append the acting
      contributor to each edited file's `Authors:` line if not already present
      (`rules/authorship-attribution.md`); leave the `Copyright (c)` line untouched.
- [x] Verify the Perpetuity condition with the same `run_cmd` probe as Phase 1, for both edited
      modules.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.

**Verification notes (Phase 2)**: scoped
`lake build FormalSystem.Theorems.ProofMode` exit 0, zero warnings, after one fix (a `let`-bound
`inner` left `DerivationTree.assumption`'s membership side goal opaque to `simp`; `simp [inner]`
closes it). Whole-project `lake build` exit 0 (3029 jobs) and `lake build BimodalTest` exit 0
(3118 jobs), both zero-warning, as the tier-`full` phase-close gate. `grep -rn 'Perpetuity'` over
both edited files finds only two docstring sentences asserting Perpetuity-freedom, no citation,
and the `run_cmd` `env.header.moduleNames` probe reports `PERPETUITY_MODULES: []` for the closure
of `ProofMode.Temporal` + `ProofMode.ModalTemporalBoolean`. `#print axioms` measured:
`[propext, Classical.choice, Quot.sound]` for `alwaysPast`, `alwaysPresent`, `alwaysFuture`,
`alwaysMp`, `sometimesIntro`, `sometimesPastIntro`, `sometimesFutureIntro`, `sometimesCases`;
`[propext]` for `boxAlwaysKeep`. No `Lean.ofReduceBool`. Integrity constraint (a) checked per
statement against the six principles: `△φ ⊢ Hφ`/`φ`/`Gφ`, `△(A→B), △A ⊢ △B`, `φ`/`Pφ`/`Fφ ⊢ ▽φ`,
the three-way `▽` elimination, and `□P ⊢ △□P` — none is `□φ → △φ`, `▽φ → ◇φ`, `□φ → □△φ`,
`◇▽φ → ◇φ`, `◇▽φ → △◇φ` or `▽□φ → □△φ`. `typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`,
exit 0. `check-module-invariants.sh` deferred exactly as in Phase 1. No local closed schema was
needed: `boxAlwaysKeep`'s `⊢ □P → △□P` is assembled inline by `combineImpConj3`, so the phase
added nine declarations and no tenth name. `Authors:` lines already name the acting contributor
in both files, so neither was touched.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that exactly two `.lean` files are edited, that nine
contextual rules plus at most one local closed schema are added, that no existing signature
changes, and that `ProofMode/Temporal.lean` grows from **149** lines by roughly 55 and
`ProofMode/ModalTemporalBoolean.lean` from **81** by roughly 25. Both figures are this plan's own
plan-time readings; re-read them. Deliberately **excluded** from this phase: every TM⁺ namespace,
every `FormalSystem/Automation/` file, and every test or doc file — if any task above appears to
require one, that is the self-consistency case `plan-format.md` governs, and the task list wins
over this prediction with the deviation recorded in place.

**Tier Justification**: every declaration is additive and the new names have no consumer until
Phase 4's `Scope.rule` and `carryRules` name two of them, so the blast radius is these two
modules plus the `FormalSystem.Theorems.ProofMode` aggregator, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates exactly that set.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - the eight contextual `△`/`▽` rules in a new section, and the extended purity note
- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` - `boxAlwaysKeep` in the existing scope-rule section, its closed schema if named, and the extended module docstring
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `formalsystem-line-count` moves
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory block: both files' `Lines` rows move
- `FormalSystem/Theorems/README.md` - generated inventory block `dir=FormalSystem/Theorems`: `ProofMode.lean`'s `Lines` row
- `README.md` - generated `dir=FormalSystem rows=totals` block

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
  exits 0 with zero warnings.
- `grep -rn 'Perpetuity' FormalSystem/Theorems/ProofMode/Temporal.lean
  FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` finds nothing, and the `run_cmd`
  `env.header.moduleNames` probe reports an empty `FormalSystem.Theorems.Perpetuity*` set for
  both.
- `#print axioms` on each of the nine new names reports a set inside
  `[propext, Classical.choice, Quot.sound]`, with no `Lean.ofReduceBool`. Record the measured set
  per declaration.
- No declaration added here states `□φ → △φ`, `▽φ → ◇φ`, `□φ → □△φ`, `◇▽φ → ◇φ`, `◇▽φ → △◇φ` or
  `▽□φ → □△φ` — the six principles — confirmed by reading each new signature against that list.
  Integrity constraint (a) is a property of these statements, checked here where they land, not
  deferred to Phase 5.
- `bash scripts/check-module-invariants.sh` exits 0 with every check group PASS — absolute, exactly as in Phase 1, including the two exempt spurious-FAIL signatures recorded there.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 3: The TM⁺ schemata and mirrors [COMPLETED]

**Goal**: `FormalSystem/Theorems/ProofMode/PlusRules.lean` carries the eleven TM⁺ closed schemata
and the TM⁺ lift, `PlusTemporal.lean` carries the eight TM⁺ contextual rules, and
`PlusModalTemporalBoolean.lean`'s scope-rule section carries the TM⁺ `boxAlwaysKeep`, at the
pinned signatures.

**Tasks**:
- [x] In `FormalSystem/Theorems/ProofMode/PlusRules.lean`, add `alwaysImpAllPast`,
      `alwaysToPresent`, `alwaysImpAllFuture`, `alwaysKDist`, `presentToSometimes`,
      `pastToSometimes`, `futureToSometimes`, `sometimesToOr` and `orToSometimes` as
      `.ofTMSubst (fun _ => A) (FormalSystem.Theorems.TemporalDerived.<name> (atom 0))`
      transfers of their Phase 1 / existing TM originals. Note the parenthesisation the
      predecessor record measured: the TM schema is **applied** to the fresh atom before
      `.ofTMSubst` receives it.
- [x] Add `alwaysNecessitation` beside `pastNecessitation`, built natively from
      `.temporal_necessitation`, `pastNecessitation` and `andIntro` — not by `.ofTMSubst`, since
      a necessitation rule consumes a derivation and is not a closed schema.
- [x] Add `generalizedAlwaysK` beside its four siblings as the one-expression instance
      `liftContext PlusFormula.always alwaysNecessitation alwaysKDist Γ φ d`.
- [x] In `FormalSystem/Theorems/ProofMode/PlusTemporal.lean`, open an
      `/-! ## Always and sometimes -/` section and add the eight TM⁺ contextual rules at the
      pinned signatures, each `ctxMp (thmIn (<PlusRules schema> A)) h` in the shape the file's
      existing `futureKeep`/`pastKeep` already use. `sometimesCases` composes `sometimesToOr`
      with `PlusRules.orElim` twice.
- [x] In `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean`, add `boxAlwaysKeep` to
      its existing scope-rule section, over that file's own `temporalFuture`/`temporalPast`, and
      extend its module docstring to name the `△` target.
- [x] Give every new declaration a docstring and a lowerCamelCase name, and update each edited
      file's `Authors:` line per `rules/authorship-attribution.md`.
- [x] Verify the Perpetuity condition with the `run_cmd` `env.header.moduleNames` probe for all
      three edited modules.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.

**Verification notes (Phase 3)**: scoped
`lake build FormalSystem.Theorems.ProofMode` exit 0 with zero warnings after one line-length
repair in `PlusModalTemporalBoolean.lean`'s module docstring; whole-project `lake build` exit 0
(3029 jobs) and `lake build BimodalTest` exit 0 (3118 jobs), both zero-warning, as the
tier-`full` phase-close gate. `run_cmd` `env.header.moduleNames` probe over the
`ProofMode.PlusTemporal` closure (which transitively covers all three edited modules):
`PERPETUITY_MODULES: []`. Twenty TM⁺ declarations added, as predicted.
`typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`, exit 0. Line growth:
`PlusRules.lean` 309 → 385 (+76 against +85), `PlusTemporal.lean` 173 → 238 (+65 against +55),
`PlusModalTemporalBoolean.lean` 94 → 107 (+13 against +15) — all three within the Scope
Hypothesis. `FormalSystem/Theorems/README.md` did **not** move this time (`ProofMode.lean`'s
aggregate `Lines` row is unchanged), so it was not staged. `Authors:` lines in all three files
already name the acting contributor. `check-module-invariants.sh` deferred as in Phase 1.

**Measured TM⁺ axiom profiles — the plan's named contingency fired.** `#print axioms` on the 20
new TM⁺ names: `[propext, Quot.sound]` for `alwaysNecessitation` and `boxAlwaysKeep` only;
`[propext, Classical.choice, Quot.sound]` for the other **eighteen**. This is the contingency
`## Rollback/Contingency` records as "A TM⁺ axiom profile acquires `Classical.choice`", and the
cause is structural rather than accidental: every one of the eighteen is an `ofTMSubst` transfer
of (or a `liftContext` over) a TM schema whose own route goes through `deductionTheorem` in
`FormalSystem/Metalogic/`, which is exactly where `Classical.choice` and `Quot.sound` enter. The
two natively-built rules keep the lighter TM⁺ profile `AxiomAuditTest.lean`'s docstring
describes. Recorded as a finding about the TM⁺ transfer route, not corrected; **Phase 5's two
audit rows must pin what is measured here**, and the lighter `[propext, Quot.sound]` expectation
is correct only for a TM⁺ script whose closure stays inside `boxAlwaysKeep`/
`alwaysNecessitation`.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that exactly three `.lean` files are edited, that 20 TM⁺
declarations are added and no existing signature changes, and that `PlusRules.lean` grows from
**309** lines by roughly 85, `PlusTemporal.lean` from **173** by roughly 55, and
`PlusModalTemporalBoolean.lean` from **94** by roughly 15. All three figures are this plan's own
plan-time readings; re-read them. Confirm no fourth `.lean` file is edited by `git status --short`
before staging.

**Tier Justification**: every declaration is additive, no existing signature changes, and the
only consumers of two of the new names arrive in Phase 4, so the blast radius is these three
modules plus the `FormalSystem.Theorems.ProofMode` aggregator, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
elaborates exactly that set.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/PlusRules.lean` - the nine `.ofTMSubst` transfers, `alwaysNecessitation`, and `generalizedAlwaysK` via `liftContext`
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` - the eight TM⁺ contextual `△`/`▽` rules in a new section
- `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` - the TM⁺ `boxAlwaysKeep` and the extended module docstring
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `formalsystem-line-count` moves
- `FormalSystem/Theorems/ProofMode/README.md` - generated inventory block: three `Lines` rows move
- `FormalSystem/Theorems/README.md` - generated inventory block `dir=FormalSystem/Theorems`: `ProofMode.lean`'s `Lines` row
- `README.md` - generated `dir=FormalSystem rows=totals` block

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode`
  exits 0 with zero warnings.
- `grep -rn 'Perpetuity' FormalSystem/Theorems/ProofMode/PlusRules.lean
  FormalSystem/Theorems/ProofMode/PlusTemporal.lean
  FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` finds nothing, and the `run_cmd`
  probe reports an empty Perpetuity set for each.
- `#print axioms` on each of the 20 new TM⁺ names reports a set inside
  `[propext, Classical.choice, Quot.sound]`. The research dispatch measured
  `[propext, Quot.sound]` for the TM⁺ carrying rule, the lighter profile
  `AxiomAuditTest.lean`'s docstring pins as the deliberate TM⁺/TM asymmetry; a TM⁺ profile
  acquiring `Classical.choice` is a finding to record, not an error, and Phase 5's audit rows
  must then pin what is actually measured.
- `bash scripts/check-module-invariants.sh` exits 0 with every check group PASS — absolute, exactly as in Phase 1, including the two exempt spurious-FAIL signatures recorded there.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 4: The tactic surface [COMPLETED]

**Goal**: `ltemporal_intro always using [...] keeping [...] as h …` elaborates in both languages,
a `□` fact crosses into an `△` scope, `lsometimes past|present|future using d` and
`lsometimes cases d as h₁ h₂ h₃` exist, the `△`/`▽` symbols appear in every diagnostic, and every
new `throwError` site carries a reviewed manifest row and a `#guard_msgs` fixture.

**Tasks**:
- [x] In `FormalSystem/Automation/ProofMode/Modal.lean`, add `| always` to `Scope`, the arm
      `| .always => \`always` to `Scope.operator`, and the two arms
      `| .always, .tm => return \`\`FormalSystem.Theorems.generalizedAlwaysK` and
      `| .always, .plus => return \`\`FormalSystem.PlusLanguage.ProofMode.generalizedAlwaysK` to
      `Scope.rule`. Both languages have a rule, so **no new `throwError` arm** is added there and
      `Modal.lean | Scope.rule | 1`'s recorded template is unchanged.
- [x] In `FormalSystem/Automation/ProofMode/Meta.lean`, add `| \`always => "△"` and
      `| \`sometimes => "▽"` to `operatorSymbol`, so `carriedFacts`' and `scopedGuarantees`'
      messages read "…into the △ scope" rather than "…into the always scope".
- [x] In `FormalSystem/Automation/ProofMode/Carrying.lean`, **append** after the existing ten
      rows: `{ source := \`box, target := \`always, framed := false, rule := (some \`\`FormalSystem.Theorems.ProofMode.boxAlwaysKeep, \`\`FormalSystem.PlusLanguage.ProofMode.boxAlwaysKeep) }`.
      Append rather than insert: row order fixes the rendered source list in the rejection
      message, and appending leaves the three existing `carries only …` pins untouched because
      each is per-target and `always` is a new target.
- [x] Add the matching row to that file's module docstring table:
      `| \`□\` | `△` | `boxAlwaysKeep`, MR and TF under modal T | every class |`.
- [x] If a `` `` `` literal for either `boxAlwaysKeep` fails to resolve, add the explicit import
      of its home module to `Carrying.lean` rather than moving a declaration.
- [x] In `FormalSystem/Automation/ProofMode/Temporal.lean`, change `futureOrPast` from
      `TacticM Bool` to `TacticM Scope`, returning `.future`, `.past` or `.always`, and change
      `introduceKeeping`'s first parameter from `past : Bool` to `scope : Scope`, dropping its
      `let scope := if past then Scope.past else Scope.future` line. Both are `private`, so the
      change is file-local. Rename `futureOrPast` only if C26 requires it; its message becomes
      the three-keyword form, read from the compiler's own output.
- [x] Add the `lsometimes` syntax in the house style of `luntil intro`: a bare-keyword
      introduction `syntax "lsometimes" ppSpace colGt ident ppSpace "using" ppSpace colGt term`
      and a three-way elimination
      `syntax "lsometimes" ppSpace &"cases" ppSpace colGt term ppSpace "as" (ppSpace colGt ident)+`,
      each with its own docstring, plus the `elab_rules` arms. Introduction dispatches on the
      direction keyword to `sometimesPastIntro`/`sometimesIntro`/`sometimesFutureIntro`;
      elimination applies `sometimesCases` and opens exactly three body goals, naming them in
      past, present, future order.
- [x] Add **no** auto-detecting introduction (a Non-Goal: `φ` may itself be a `Pψ`, so the
      direction is not recoverable from the fact).
- [x] Add one reviewed row to `scripts/proof-mode-error-coverage-manifest.txt` per new
      `throwError` site, in the file's existing
      `<file> | <declaration> | <ordinal> | <disposition> | <anchor> | <template>` format, placed
      in the `# --- Temporal.lean ---` section; and update the existing
      `Temporal.lean | futureOrPast | 1` row's template to the new three-keyword text. Read every
      template from the source, never typed from this plan.
- [x] Correct one existing UNREACHABLE row's justification prose in the same file:
      `Carrying.lean | carriedFacts | 5` currently reasons that "every caller passing none
      supplies a `Scope.operator` target, which ranges over box, stab, allFuture and allPast only
      -- none of them framed". `Scope.operator` gains a fifth value, so the enumeration must name
      `always` as well. The new value is also unframed, so the row's **disposition** is unchanged
      and no fixture is owed — only the recorded reasoning. Leave
      `Carrying.lean | carriedFacts | 2` alone: its "the only such target is stab in TM" argument
      still holds, because the new target has a rule in both languages.
- [x] Add one `-- @site: <file>#<declaration>#<ordinal>`-tagged Tier-A `#guard_msgs` fixture in
      `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` per new site, each tag naming
      exactly the site its fixture covers.
- [x] In `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean`, update the existing
      `futureOrPast` message pin to the new three-keyword text, read from the compiler's output.
      Change nothing else in that file in this phase.
- [x] In `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean`, extend the
      `#guard carryRules.map …` key list with `(\`box, \`always, false)`, **appended** at the end,
      and add two per-row fixtures (TM and TM⁺ `□` into `△`), each
      `lstart hA; ltemporal_intro always using [] keeping [hA] as hA; lexact hA`. The `using []`
      is load-bearing: with `using` omitted, `scopedGuarantees` auto-selects every head-matching
      context entry.
- [x] Update each edited file's `Authors:` line per `rules/authorship-attribution.md`.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.

**Verification notes (Phase 4)**: `lake build BimodalTest.Automation.ProofModeTest` exit 0 with
zero warnings — the measurement that `CarryingTest.lean`'s `run_meta` row audit accepts both new
`boxAlwaysKeep` signatures (source, target, kept body, frame flag) and that no previously passing
fixture regressed. Whole-project `lake build` exit 0 (3029 jobs) and `lake build BimodalTest`
exit 0 (3118 jobs), both zero-warning, as the tier-`full` phase-close gate.
`check-proof-mode-error-coverage.sh`: `RESULT: PASS`, exit 0, **151** sites (97 COVERED, 53
UNREACHABLE, 1 DYNAMIC), `uncovered: 0` — the baseline's 147/93 plus exactly the four new sites,
every one COVERED. `typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`, exit 0.
`grep -n 'carries only' CarryingTest.lean` before and after: all three pins byte-identical (only
their line numbers moved, 130/138/146 → 149/157/165), as the Scope Hypothesis predicted, because
each is per-target over `G`/`X`/`H` and `△` is a new target.

**Counts as predicted**: `Scope` gained exactly one constructor (now five), `carryRules` exactly
one row (now **eleven**), `operatorSymbol` exactly two rows (now **ten**), and
`CarryingTest.lean`'s `#guard` key list exactly one appended entry.

**New `throwError` sites enumerated from the source (four, not predicted in advance)**, each with
one reviewed manifest row in the `# --- Temporal.lean ---` section and one `-- @site:`-tagged
Tier-A fixture in `ErrorTest.lean`: `sometimesDirection#1`
(`` expected `past`, `present` or `future` ``), `sometimesIntroduce#1`
(`lsometimes requires a ▽ goal`), `sometimesEliminate#1`
(`lsometimes cases requires a ▽ fact`), `sometimesEliminate#2`
(`expected three body assumption names (past, present, future)`). The existing
`Temporal.lean | futureOrPast | 1` row and its `TemporalTest.lean` pin were both moved to the
three-keyword text `` expected `future`, `past` or `always` ``, read from the compiler's own
output rather than typed from the plan. The `Carrying.lean | carriedFacts | 5` justification
prose now names `always` in its `Scope.operator` enumeration; the disposition is unchanged
(UNREACHABLE, the new target being unframed) and no fixture is owed. That prose occurs **twice**
in the manifest — once in the `# UNREACHABLE:` header commentary and once in the row itself — and
both copies were updated. `Carrying.lean | carriedFacts | 2` was left alone, its "the only such
target is stab in TM" argument still holding because the new target has a rule in both languages.

**Deviation on the two `△` diagnostic messages**: both were first written with
`{operatorSymbol `sometimes}` interpolation and then changed to the literal `▽`, so the manifest's
recorded template is a literal string the coverage checker can fullmatch rather than an
interpolation form. No behavioural difference — `operatorSymbol `sometimes` renders exactly `▽`.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts that `Scope` gains exactly one constructor, `carryRules`
exactly one row (making **eleven**), `operatorSymbol` exactly two rows (making **ten**), and
`CarryingTest.lean`'s key pin exactly one entry; and that the three existing `carries only …`
pins at `CarryingTest.lean:130,138,146` are **unchanged**, because each enumerates sources for an
existing target and `always` is a new one. The row and pin counts are this plan's own plan-time
readings, recorded under `### Plan-time measurements`; re-read them. Confirm the pins by
`grep -n 'carries only' Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` before and
after. The count of new `throwError` sites is **not** predicted here: enumerate them from the
source after writing the elaborators and add one manifest row and one tagged fixture per site.

**Tier Justification**: `Scope`, `operatorSymbol` and `carryRules` are shared elaborator data
read by every `carriedFacts` and `scopedGuarantees` call site, so the blast radius is every
ProofMode acceptance fixture, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates exactly that enumerated dependent set — the aggregator imports all twelve fixture
files, `ErrorTest.lean` and `AxiomAuditTest.lean` among them.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Modal.lean` - the Scope.always constructor plus its Scope.operator arm and two Scope.rule arms
- `FormalSystem/Automation/ProofMode/Meta.lean` - two operatorSymbol rows mapping always to the triangle symbol and sometimes to the inverted one
- `FormalSystem/Automation/ProofMode/Carrying.lean` - the appended box-into-always row and its docstring table row
- `FormalSystem/Automation/ProofMode/Temporal.lean` - futureOrPast widened to return a Scope, introduceKeeping retyped, and the lsometimes syntax plus its elab_rules arms
- `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` - the extended `#guard` key list and two per-row fixtures
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` - the updated `futureOrPast` message pin only
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - one `-- @site:`-tagged `#guard_msgs` fixture per new `throwError` site
- `scripts/proof-mode-error-coverage-manifest.txt` - one reviewed row per new site, and the updated `futureOrPast` template
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; both `formalsystem-line-count` and `tests-line-count` move
- `FormalSystem/Automation/ProofMode/README.md` - generated inventory block: the Modal.lean / Meta.lean / Carrying.lean / Temporal.lean Lines rows move; do NOT bump its Last-verified stamp in this phase
- `FormalSystem/Automation/README.md` - generated inventory block `dir=FormalSystem/Automation`, only if `--emit-inventory` moves it; do NOT bump its `Last verified` stamp (grandfathered row in `scripts/readme-date-baseline.txt`)
- `README.md` - generated `dir=FormalSystem rows=totals` block

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with zero warnings. This is the measurement that `CarryingTest.lean`'s `run_meta` row
  audit accepts both new rules' signatures (source, target, kept body and frame flag) and that no
  previously passing fixture regressed.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS` with `uncovered: 0`,
  exit 0 — absolute, the gate being green at `e120d4841` (147 sites, 93 COVERED, 53 UNREACHABLE,
  1 DYNAMIC). The site total rises by the number of new sites; every new one is COVERED.
- `grep -n 'carries only' Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` shows the
  three existing pins byte-identical to their pre-phase text.
- `bash scripts/check-module-invariants.sh` exits 0 with every check group PASS — absolute, exactly as in Phase 1 — C16's
  `tacticDocs` finding in particular, since the two new `syntax` declarations each need a
  docstring.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.
- An unexplained failure in `FormalSystem/Tactic/**` is checked against `git log` before being
  treated as this phase's regression: a sibling task dispatched this same cycle declares
  `FormalSystem/Tactic/{FormulaViews,FormulaPositions,FormulaSyntax}.lean`, all inside this
  build's import closure.

---

### Phase 5: The family fixtures, the audit rows, and P1-P5 [COMPLETED]

**Goal**: `TemporalTest.lean` pins the new rules and tactics as a family,
`AxiomAuditTest.lean` carries the two new family rows, and
`ModalTemporalBooleanTest.lean` re-derives `perpetuity1` through `perpetuity5` by short
proof-mode scripts under integrity constraints (a) and (b).

**Tasks**:
- [x] Append an `/-! ## Always and sometimes -/` section to
      `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean`, leaving every existing script
      byte-identical apart from Phase 4's message pin. Pin: `ltemporal_intro always` in TM and
      TM⁺; the three `always` use rules; `alwaysMp`; each of the three `lsometimes` introduction
      directions; and `lsometimes cases` opening exactly three body goals in past, present,
      future order. Write every multi-scope fixture with an explicit `using []`.
- [x] Add one fixture pinning that `lsplit` still proves an `△` goal and `lcases` still
      decomposes an `△` fact, with a comment recording that this is a consequence of
      `operatorArgs?`'s defeq fallback against the `Sig.always` abbrev and is **not** a defect —
      `△` is that conjunction.
- [x] Add two rows to `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` in a new
      `/-! ### The always and sometimes family -/` section: a named `def` mirror of a TM
      `△`-scope script and one of a TM⁺ carrying script, each followed by `#guard_msgs` +
      `#print axioms`. Pin the **measured** sets from Phase 2's and Phase 3's recordings, not an
      expectation typed from this plan. Widen no existing row.
- [x] Append a `/-! ## The perpetuity principles as proof-mode scripts -/` section to
      `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean`, leaving every
      existing script byte-identical.
- [x] P1, `[A.box] ⊢[fc] A.always`:
      `lstart hb; ltemporal_intro always using [] keeping [hb] as hk; lmodal_use hk`. This is the
      construction the research dispatch compiled as a term (`generalizedAlwaysK` over a body
      closed by modal T, with `boxAlwaysKeep` supplying `△□φ`, discharged by `substContext`). No
      declaration in it states `□φ → △φ`.
- [x] P2, `[A.sometimes] ⊢[fc] A.diamond`: route through `sometimesCases`/`lsometimes cases` at
      `¬φ` against a `□` scope, contraposing P1's shape rather than citing it.
- [x] P3, `[A.box] ⊢[fc] A.always.box`: compose a `□` scope with an `△` scope — the composition
      of the `(□,□)` row with the new `(□,△)` row — which is the evidence that the two scope
      records' rows compose.
- [x] P4, `[A.sometimes.diamond] ⊢[fc] A.diamond`, and P5,
      `[A.sometimes.diamond] ⊢[fc] A.diamond.always`, in that order; P5 consumes P4's shape as a
      sub-step inside the mode, not as a cited lemma.
- [x] Use **no** `lrewrite` and **no** `lsimp` in any P-script: both are excluded from the
      gate-one rule set, and M3's gate-one selection explicitly includes the Perpetuity section
      of `ModalTemporalBoolean`, so a script using either would be unusable at the adequacy gate
      that follows.
- [x] Cite nothing under `FormalSystem/Theorems/Perpetuity/` in any script. Confirm textually
      (see D8): grep each script body for `Perpetuity` and for `perpetuity1`…`perpetuity6`,
      `persistence`, `bridge1`, `bridge2`, `alwaysDni`, `alwaysDne`, `alwaysMono`,
      `doubleContrapose`, `boxToPresent`.
- [x] Record each script's line count against its reference proof's own body length, for the
      cost comparison the adequacy gate will read.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.

**Verification notes (Phase 5)**: `lake build BimodalTest.Automation.ProofModeTest` exit 0 with
zero warnings, so every `#guard_msgs` in the two audit and family files matches; whole-project
`lake build` exit 0 (3029 jobs) and `lake build BimodalTest` exit 0 (3118 jobs), both
zero-warning, as the tier-`full` phase-close gate. `check-proof-mode-error-coverage.sh`:
`RESULT: PASS`, `uncovered: 0`, exit 0, 151 sites unchanged from Phase 4.
`typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`, exit 0.
`check-module-invariants.sh --emit-inventory`: "no generated inventory block needed a rewrite".
Line growth: `TemporalTest.lean` 289 → 383 (+94 against a predicted +80),
`AxiomAuditTest.lean` 384 → 427 (+43 against +30), `ModalTemporalBooleanTest.lean` 152 → 239
(+87 against +60) — each a modest overrun, all driven by the recorded prose rather than by extra
fixtures; no file approaches the 1500-line ceiling.

**P1–P5 all re-derived, each on the first compile attempt.** Scripts, against the reference
declaration's own body in `FormalSystem/Theorems/Perpetuity/` (measured at implementation time,
not carried): P1 3 vs 38; P2 5 vs 28; P3 4 vs 30; P4 8 vs 56; P5 13 vs 5, with the P5 reference
body being the single composition `impTrans (perpetuity4 φ) (persistence φ)` resting on a
176-line closure (`persistence` 115 + `perpetuity4` 56 + its own 5). **The plan's criterion "each
of P1-P5 is derived by a script whose body is shorter than the corresponding proof's own body" is
therefore met for four of the five and MISSED for P5 on that exact reading** (13 > 5), while the
script is 13 against 176 on the closure reading. Recorded as measured rather than reported
selectively; the same table is carried in the test file's own section docstring so the adequacy
gate reads it there.

**Integrity constraint (b), checked textually per D8**: a grep for
`lrewrite|lsimp|Perpetuity|perpetuity[1-6]|persistence|bridge[12]|alwaysDni|alwaysDne|alwaysMono|doubleContrapose|boxToPresent`
over the new section's **script bodies** returns **zero** hits. The same grep over the whole
section returns five hits, every one inside the section's own module-docstring prose — the cost
table and the sentence explaining the P5 row — which the task list above explicitly requires.
Those are documentation of what the scripts replace, not citations by them, and constraint (b) is
a condition on what a script uses.

**No new pure rule was added in this phase**, and nothing in the task list turned out to need
one: P1–P5 close over the `(□, △)` carrying row, `generalizedAlwaysK`, the existing `(□, □)` and
`(◇, □)` rows, `lintro`/`lapply`/`lhave`/`lmodal_use`, and nothing else. No `lrewrite` and no
`lsimp` appear in any script.

**Audit rows — the measured sets contradict the plan's D5 prediction for TM⁺.** Both new rows
measure `[propext, Classical.choice, Quot.sound]`: `alwaysScope` (TM) and `plusAlwaysCarry`
(TM⁺). D5 predicted "the lighter TM⁺ profile" for the TM⁺ carrying script; the measured set is
the classical one, and the rows pin what is measured. The cause is identified rather than left
open: `FormalSystem.PlusLanguage.ProofMode.boxAlwaysKeep` does measure `[propext, Quot.sound]`
on its own (Phase 3), so the asymmetry the `AxiomAuditTest.lean` docstring records is intact —
what adds `Classical.choice` is the *scope tactic*, `ltemporal_intro always`, which applies
`generalizedAlwaysK` = `liftContext` over the TM⁺ deduction theorem. A `[propext, Quot.sound]`
expectation for any TM⁺ *scope* script would be the wrong expectation rather than a tighter one,
and that reasoning is recorded in the new section's own docstring. No existing row was widened.

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that exactly three test files are edited, that five of
the six principles land here, and that `TemporalTest.lean` grows from **289** lines by roughly
80, `AxiomAuditTest.lean` from **384** by roughly 30, and `ModalTemporalBooleanTest.lean` from
**152** by roughly 60. All three figures are this plan's own plan-time readings; re-read them.
Deliberately **excluded**: `perpetuity6`, which Phase 6 owns, and every non-test file — if any
task above appears to need a rule or schema that does not yet exist, stop and report rather than
adding one here, because a helper added to shorten a script is exactly the
integrity-constraint-(a) hazard this plan's Risks table names.

**Tier Justification**: every edit is an additive fixture or audit row in a test file with no
consumer of its own, so the blast radius is the three files plus the aggregator that imports
them, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates exactly that set.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` - the `△`/`▽` family fixtures and the `lsplit`/`lcases` coexistence pin
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` - two new family rows, measured sets pinned
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` - the P1-P5 scripts
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `tests-line-count` moves
- `README.md` - generated `dir=FormalSystem rows=totals` block, if `--emit-inventory` moves it

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with zero warnings. Every `#guard_msgs` in the two edited audit and family files
  matching is part of that exit status.
- `grep -n 'lrewrite\|lsimp\|Perpetuity\|perpetuity[1-6]\|persistence\|bridge[12]\|alwaysDni\|alwaysDne\|alwaysMono\|doubleContrapose'`
  over the new section of `ModalTemporalBooleanTest.lean` finds nothing.
- Each of P1-P5 is derived by a script whose body is **shorter** than the corresponding
  `FormalSystem/Theorems/Perpetuity/` proof's own body, with both counts recorded.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, `uncovered: 0`,
  exit 0 — absolute.
- `bash scripts/check-module-invariants.sh` exits 0 with every check group PASS — absolute, exactly as in Phase 1, including the two exempt spurious-FAIL signatures recorded there.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 6: P6, the task's residual risk [COMPLETED]

**Goal**: `perpetuity6` (`⊢ ▽□φ → □△φ`) is re-derived by a proof-mode script in
`ModalTemporalBooleanTest.lean` under integrity constraints (a) and (b), inside a declared length
budget, with no new pure rule added to shorten it.

**Tasks**:
- [x] Write the script along the route the research dispatch reasoned out, which is this phase's
      contract: assume `¬□△φ`; derive `◇▽¬φ` (a `□` scope whose body turns `¬▽¬φ` into `△φ` by
      `alwaysMp` against `alwaysNecessitation (doubleNegation φ)`, contradicting the assumption);
      apply the P4-then-P5 route at `¬φ` to reach `△◇¬φ`; turn that into `△¬□φ` by `alwaysMp`
      against `alwaysNecessitation` of `⊢ ◇¬φ → ¬□φ`; contradict `▽□φ`.
- [x] Use only rules Phases 1-3 landed plus `generalizedModalK`, `Propositional.Core.doubleNegation`
      and `Combinators.notNotIntro`. Name the `Propositional` `doubleNegation` explicitly — the
      Perpetuity copy at `Principles.lean:53` has the same name.
- [x] Add **no** new pure rule. If the script will not close without one, mark this phase
      `[BLOCKED]` and report rather than adding a helper: `persistence` (`◇φ → △φ`'s diamond
      form) is exactly the second half of P5, and `alwaysMono` has no client but a principle, so
      either would be an integrity-constraint-(a) violation rather than a convenience.
- [x] Use **no** `lrewrite` and **no** `lsimp`, for the same gate-one reason as Phase 5.
- [x] Record the script's line count and its ratio against the reference's own closure. The
      declared budget: **at most 40 tactic lines**, against a reference whose `perpetuity6` body
      is roughly 12 lines but rests on `bridge1`, `bridge2`, `doubleContrapose`, `alwaysDni`,
      `alwaysDne`, `alwaysMono`, both temporal-duality lemmas, P5, P4 and P3 — roughly 600 lines
      of `FormalSystem/Theorems/Perpetuity/`. Report the ratio against the closure, not against
      the 12-line body alone; a script at or under the budget is within scope even if it is
      longer than 12 lines.
- [x] Confirm constraint (b) textually, with the same grep set as Phase 5.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.

**Verification notes (Phase 6)**: `lake build BimodalTest` exit 0 (3118 jobs) and whole-project
`lake build` exit 0 (3029 jobs), both zero-warning, as the tier-`full` phase-close gate.
`typst-sync-check.sh --counts-only`: `MISMATCH_COUNT=0`, exit 0.
`check-module-invariants.sh --emit-inventory`: "no generated inventory block needed a rewrite".
`git status --short -- FormalSystem/` is **empty**, so no `FormalSystem/` path is in this phase's
staged set, exactly as the Scope Hypothesis asserts: one test file, one new script.

**P6 closed, on the first compile attempt, along the plan's own reasoned route.** Measured length:
**29 tactic lines** (lines that invoke a tactic) within **43 physical source lines**; the 14-line
difference is continuation lines of the two multi-line `lexact` terms. Against the declared budget
of "at most 40 tactic lines": **within budget on the tactic-line reading (29 ≤ 40) and over it on
a physical-line reading (43 > 40)**. Both figures are recorded rather than the favourable one.
Ratio against the reference closure: the `Perpetuity/` declarations `perpetuity6` (97),
`bridge1` (21), `bridge2` (37), `doubleContrapose` (24), `alwaysDni` (79), `alwaysDne` (56),
`alwaysMono` (31), `perpetuity5` (5), `persistence` (115), `perpetuity4` (56), `perpetuity3` (30)
and `boxToBoxPast` (22) sum to **573 lines** — the plan's "roughly 600" confirmed by measurement —
so the script is roughly **1:13** against the closure it replaces.

**No new pure rule was added**, so the phase's `[BLOCKED]` contingency did not fire. The two
bridging schemata the route needs are written as **inline terms inside the script**, not as
declarations: `⊢ □φ → □¬¬φ` is assembled on the spot from `Axiom.modal_k_dist` and
`DerivationTree.necessitation` over `Combinators.notNotIntro` and then contraposed, and the
`¬¬△¬¬φ → △φ` step is `alwaysMp` against `alwaysNecessitation (Propositional.doubleNegation φ)`
composed with `Propositional.doubleNegation` at `△¬¬φ`. A first draft did factor the first of
these out as a `private def boxDni`; it was **inlined** precisely because a named rule whose only
client is P6 is the integrity-constraint-(a) violation the Risks table names. No `lrewrite` and
no `lsimp` appear.

**Deviation on the permitted-rule enumeration** *(deviation: altered — REVIEW ITEM)*. The task
list above permits "only rules Phases 1-3 landed plus `generalizedModalK`,
`Propositional.Core.doubleNegation` and `Combinators.notNotIntro`". The script additionally uses
`Propositional.contraposition`, `Propositional.impOfNegImpNeg`, `Combinators.mp`/`thmIn`/`ctxMp`,
`Axiom.modal_k_dist` and `DerivationTree.necessitation`, and it uses `lmodal_intro` rather than
`generalizedModalK` directly. Every one of these is an axiom, a native constructor, or a general
propositional rule, so integrity constraint (b) — "may use only axioms, native constructors and
general proof-mode rules" — is satisfied; the deviation is from the plan's narrower enumeration,
not from the constraint. `Propositional.impOfNegImpNeg` in particular is the double
contraposition that turns the chain round, and it is named from `Propositional` deliberately:
`Perpetuity/MonotonicityDuality.lean`'s `doubleContrapose` is the same shape and is a forbidden
citation.

**Constraint (b) confirmed textually**: the same grep set as Phase 5, over the P6 script with
comment lines excluded, returns **zero** hits. The three hits over the commented script are all
inside the explanatory comment that says why `doubleContrapose`, `lrewrite` and `lsimp` are *not*
used.

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that exactly one test file gains exactly one script, at
most 40 tactic lines, and that **no** `FormalSystem/` file is edited. The 40-line budget is this
plan's own declared ceiling, not a measurement, and the route it bounds is the one claim in the
research report that rests on hand analysis rather than compilation — confirm by writing the
script, and if it exceeds the budget, record the overrun with the measured length and the reason
rather than silently widening the budget or reaching for an excluded tactic. Deliberately
**excluded**: adding any pure rule, which the task list above forbids outright.

**Tier Justification**: the edit is a single additive fixture in one test file with no consumer,
so the blast radius is that file plus the aggregator, and
`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
elaborates exactly that set.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean` - the P6 script
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `tests-line-count` moves
- `README.md` - generated `dir=FormalSystem rows=totals` block, if `--emit-inventory` moves it

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Automation.ProofModeTest`
  exits 0 with zero warnings.
- The script's tactic-line count is recorded and is at or under 40; the ratio against the
  reference closure is recorded.
- `grep -n 'lrewrite\|lsimp\|Perpetuity\|perpetuity[1-6]\|persistence\|bridge[12]\|alwaysDni\|alwaysDne\|alwaysMono\|doubleContrapose'`
  over the new script finds nothing.
- `git diff --stat` over `FormalSystem/` for this phase's commit is empty apart from nothing — no
  `FormalSystem/` path appears in the staged set.
- `bash scripts/check-module-invariants.sh` exits 0 with every check group PASS — absolute, exactly as in Phase 1, including the two exempt spurious-FAIL signatures recorded there.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.

---

### Phase 7: Documentation, inventories, and the final gate [COMPLETED]

**Goal**: the guide and both ProofMode READMEs record the `△`/`▽` capability, its two documented
limitations and its one known trap; every generated inventory block and hand-written test-file
row is current; and the complete gate set is discharged.

**Tasks**:
- [x] In `docs/user-guide/proof-mode/temporal.md`, add `ltemporal_intro always` and the two
      `lsometimes` forms to the scope-command table, with a worked `△` example written with an
      explicit `using []`. Correct the sentence "The rule is chosen by the fact's operator and the
      scope entered: G into G or X, H into H or Y, and □ into G or H" to name `△` as a third `□`
      target.
- [x] In the same file, record the two documented limitations and the one trap, each in one
      sentence: `ltime_reflect` does not fold through `△` (the reflection is conjunct-swapped, so
      the fold is lost — D7); `△` goals have two proof paths and `△` facts two decompositions,
      because `△` **is** that conjunction and `lsplit`/`lcases` match it by definitional equality;
      and `lcases` on a `▽` fact **succeeds wrongly**, so `lsometimes cases` is the sanctioned
      elimination (D6).
- [x] In `docs/user-guide/proof-mode/modal-temporal-boolean.md`, record the `(□, △)` carrying row
      beside the existing `(□, G)` and `(□, H)` rows.
- [x] In `docs/user-guide/derivation-proof-mode.md`, add `△` to the "Selecting what a scope
      captures" paragraph's `keeping` targets. Add **no** new page bullet: no new guide page
      exists.
- [x] In `FormalSystem/Theorems/ProofMode/README.md`, extend the hand-written `Temporal.lean`
      and `ModalTemporalBoolean.lean` prose paragraphs and their `PlusTemporal.lean` /
      `PlusModalTemporalBoolean.lean` mirrors with one clause each, and add the new declarations
      to its filing table.
- [x] In `FormalSystem/Automation/ProofMode/README.md`, extend the hand-written `Temporal.lean`,
      `Carrying.lean` and `Meta.lean`/`Modal.lean` paragraphs with one clause each.
- [x] In `Tests/BimodalTest/Automation/README.md`, extend the hand-written rows for
      `ProofMode/TemporalTest.lean` ("Contextual temporal proof examples") and
      `ProofMode/ModalTemporalBooleanTest.lean` so each names the `△`/`▽` content it now carries.
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory`, then `git status --short`,
      then stage only the paths in the list below that actually moved.
- [x] Run `bash scripts/readme-lint.sh` and bump a `Last verified` stamp **only** on a README
      this task touched that the run reports **newly** stale. Do not bump
      `FormalSystem/README.md` or `FormalSystem/Automation/README.md`: both carry grandfathered
      rows in `scripts/readme-date-baseline.txt`, and refreshing a stamp permanently
      un-grandfathers that row. Prune no baseline row.
- [x] Tick this plan's `## Testing & Validation` checklist and set each phase heading's status
      marker. Do **not** hand-set the plan-level `- **Status**:` field: it is owned by
      `update-plan-status.sh` at postflight.
- [x] After a green build, run `bash scripts/typst-sync-check.sh --fix` and stage
      `typst/generated/status.typ`.

**Verification notes (Phase 7)**: unscoped whole-project `lake build` exit 0 (3029 jobs),
`lake build BimodalTest` exit 0 (3118 jobs) and `lake build BimodalLib` exit 0 (3067 jobs), all
zero-warning. `check-module-invariants.sh` exit 0 with **ALL CHECKS PASSED, 58 PASS groups, zero
FAIL** — 58 rather than the baseline's 57 because sibling task 1003 added group `C38` to that
script during this same cycle, which is its declared territory and not a finding of this task.
`check-module-invariants.sh --emit-inventory --check` exit 0, no stale generated block.
`typst-sync-check.sh --counts-only` `MISMATCH_COUNT=0`, exit 0. `check-metalogic-cycles.sh` exit 0,
all assertions PASS. `check-copyright-headers.sh --strict` exit 0 with `missing: 0`,
`nonconforming: 0`, `total: 810` — exactly the recorded figure, this task adding no file.
`check-header-attribution.sh --strict` exit 0, 804 clean, 6 waived,
`unreviewed candidate pairs: 0`. `check-proof-mode-error-coverage.sh` `RESULT: PASS`,
`uncovered: 0`, exit 0. `lake exe mk_all --lib FormalSystem --check` exit 0, "No update
necessary". `readme-lint.sh` exit 1 with **8 new stale dates, 0 new missing** — identical to the
recorded baseline, so baseline-relative green; **no stamp was bumped and no baseline row pruned**,
because the only two touched READMEs the run reports stale (`FormalSystem/Automation/README.md`,
`FormalSystem/README.md`) both carry grandfathered rows in `scripts/readme-date-baseline.txt`, and
the other four touched READMEs are not reported stale at all.

**THE PHASE'S ONE REAL FINDING — a third lakefile root the plan never named.** The first
`check-module-invariants.sh` run came back `1 CHECK GROUP(S) FAILED` on
`C16 env_linter batch over the other lakefile roots: measurement could not be trusted`, for the
root `BimodalLib`, with "unparseable log". That is neither of the two exempt spurious-FAIL
signatures recorded under `### Module-invariants baseline`, so it was traced rather than re-run:
`lake exe runLinter BimodalLib` reported `object file ... BimodalLib/Theorems/Complete.olean ...
does not exist`, and `lake build BimodalLib` then reported the real cause —
`BimodalLib/Theorems/Complete.lean:36:0: 11 closed derivation(s) under FormalSystem.Theorems have
no registry row; add a register_theorem line for each` — naming exactly the eleven Phase 1 closed
schemata. `assert_registry_complete` is a build invariant over every closed derivation under
`FormalSystem/Theorems/` outside `ProofMode/`, and Phase 1 added eleven such derivations with no
row.

**Remedy applied**: eleven plain `register_theorem` rows in
`BimodalLib/Theorems/TemporalBoolean/Base.lean`, inserted in that file's existing
case-insensitive alphabetical order inside its
`-- Declared in FormalSystem.Theorems.TemporalDerived.` block, which already carries
`alwaysImpAllPast`, `alwaysToPresent`, `fNegG`, `gDistribution` and 52 others. No `dual :=` field
was added on any row — `fNegG`/`pNegH` are registered without one despite being mirrors, so a
plain row is the file's own precedent and avoids asserting a dual relation this task has not
verified. `lake build BimodalLib` then exits 0 (3067 jobs), `runLinter BimodalLib` reports
`-- Linting passed for BimodalLib.`, and the re-run gate is ALL CHECKS PASSED.

**Why this was invisible until the final gate, and why it matters beyond this task**: the project
has **three** lakefile roots, and neither `lake build` (which builds `FormalSystem`) nor
`lake build BimodalTest` builds `BimodalLib`. Every per-phase tier-`full` gate in Phases 1-6 was
therefore green while `BimodalLib` was broken from Phase 1 onward. `BimodalLib` appears in no
phase's `Files to modify` and in no criterion of this plan; the scope extension is recorded here
rather than back-dated to Phase 1, and the generalisable lesson is that a plan adding a closed
derivation under `FormalSystem/Theorems/` owes a `register_theorem` row and a
`lake build BimodalLib`.

**Scoped touched-path discharge, per this dispatch's Batch Gate Deferral directive.** Ran the
narrowing form with this phase's own paths passed explicitly and `--task-dir` set, over
`docs/user-guide/proof-mode/temporal.md`,
`docs/user-guide/proof-mode/modal-temporal-boolean.md`,
`docs/user-guide/derivation-proof-mode.md`, `FormalSystem/Theorems/ProofMode/README.md`,
`FormalSystem/Automation/ProofMode/README.md`, `Tests/BimodalTest/Automation/README.md`,
`BimodalLib/Theorems/TemporalBoolean/Base.lean` and `typst/generated/status.typ`. It narrowed to
21 suites and returned exit 1 with **83 passed, 5 failed (0 expected, 5 NEW), 10 skipped, 98
total**. Four touched paths were classified **OWED** (no map row and no class row: the three
`docs/**` pages and the `BimodalLib` path) and are recorded in this task's own
`records/full-sweep-owed.jsonl` — owed to the once-per-batch close, never forgiven.

**The five NEW failures are each outside this change's reach, named rather than waived**:
`test-specs-artifact-corpus.sh` fails on "12 of 8418 file(s) under reports/, plans/, summaries/,
handoffs/ are zero-length" — enumerated, and every one is a `.gitkeep` placeholder under
`specs/archive/**` plus one stray `specs/archive/273_.../plans/specs/tmp/state.json`; **none is
under `specs/946_*`**, whose only empty files are the `.issues.lock`/`.metrics.lock` lock files,
outside that suite's four directories. `test-return-meta-status-vocabulary.sh` fails on
"return_meta_extension_terminal_statuses against the real repo is missing: assembled consulted" —
a deployed-tree/source-store enum divergence, which is the `core`-extension deploy staleness this
dispatch's own `<deploy-freshness-context>` announced at start.
`test-lint-postflight-boundary.sh`, `test-stall-reprompt-wiring.sh` and
`test-task-lookup-lib.sh` are agent-system internals in the same stale-deploy class; this task
touched no `.claude/**`, no `scripts/**` and no `agent-system/extensions/**` path in this phase,
so the Deploy Ordering obligation does not arm and `deploy-headless.sh` was deliberately **not**
run — redeploying mid-cycle would disturb the concurrent sibling without being owed by this task.
The complete gate set remains deferred to the orchestration close, where its result is attributed
back by `modified_files`.

**Timing**: 1.5 hours

**Depends on**: 6

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts that no `.lean` file is edited — so the `pre-commit`
hook's `.lean`-path trigger is a no-op for the prose half of the staged set — and that the only
non-prose paths are the regenerated inventory blocks and `typst/generated/status.typ`, which
`--emit-inventory` may still move because Phase 6's commit landed after the last regeneration.
Confirm by `git status --short` before staging. The conditional stamp refresh is driven by
`readme-lint.sh`'s own output, not by this prediction: both ProofMode READMEs are stamped
`2026-11-28` as measured at plan time, so a same-day landing leaves them fresh and a later one
may not.

**Files to modify**:
- `docs/user-guide/proof-mode/temporal.md` - the new scope commands, the worked `△` example, the corrected carrying sentence, and the two limitations plus one trap
- `docs/user-guide/proof-mode/modal-temporal-boolean.md` - the `(□, △)` carrying row
- `docs/user-guide/derivation-proof-mode.md` - `△` added to the `keeping` targets paragraph
- `FormalSystem/Theorems/ProofMode/README.md` - four hand-written paragraphs, the filing table, the regenerated block, and the `Last verified` stamp if newly stale
- `FormalSystem/Automation/ProofMode/README.md` - the hand-written paragraphs, the regenerated block, and the `Last verified` stamp if newly stale
- `FormalSystem/Theorems/README.md` - the regenerated block and the `Last verified` stamp if newly stale
- `FormalSystem/Automation/README.md` - the regenerated block only; do NOT bump its stamp (grandfathered row)
- `FormalSystem/README.md` - the regenerated block only; do NOT bump its stamp (grandfathered row)
- `Tests/BimodalTest/Automation/README.md` - the two hand-written test-file row descriptions
- `README.md` - the regenerated `dir=FormalSystem rows=totals` block
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`
- `scripts/readme-date-baseline.txt` - only if a stamp refresh un-grandfathers a row
- `specs/946_proof_mode_always_sometimes_scopes/plans/01_always-sometimes-scopes.md` - the Testing & Validation checklist and the phase status markers
- `BimodalLib/Theorems/TemporalBoolean/Base.lean` - **UNPLANNED, and this phase's one real finding**: eleven `register_theorem` rows for the Phase 1 closed schemata (see the verification notes)

**Verification**:
- Scoped touched-path check, this phase's own in-dispatch obligation:
  `bash .claude/scripts/verify-touched.sh docs/user-guide/proof-mode/temporal.md docs/user-guide/proof-mode/modal-temporal-boolean.md docs/user-guide/derivation-proof-mode.md FormalSystem/Theorems/ProofMode/README.md FormalSystem/Automation/ProofMode/README.md FormalSystem/Theorems/README.md FormalSystem/Automation/README.md FormalSystem/README.md Tests/BimodalTest/Automation/README.md README.md`
  with this phase's own paths passed **explicitly**, never the no-argument form, whose default
  derivation is the union of the working tree plus everything committed since its own determined
  base and would therefore sweep in the two sibling tasks' edits on this shared tree.
- The complete gate set is **DEFERRED to the orchestration close**
  (`context/contracts/batch-gate-stage.md`), not independently run in this dispatch. Record that
  deferral in this phase's verification notes, together with any path `verify-touched.sh`
  classifies OWED (expected for the `docs/**` paths, which map to no shell suite) in this task's
  own `records/full-sweep-owed.jsonl`.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` (unscoped) exits 0 with
  zero warnings. Reserved for this phase.
- `bash scripts/check-module-invariants.sh` exits 0 with **every** check group PASS — absolute,
  the gate being green at `e120d4841`. Any failing group is a new finding and is named, with the
  two exempt spurious-FAIL signatures recorded under `### Module-invariants baseline` re-run
  rather than acted on.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` reports **no** stale
  generated block — absolute, `INV` being green at `e120d4841`.
- `bash scripts/readme-lint.sh` reports no **more** than the recorded baseline of 8 new stale
  dates and 0 new missing dates, with its exit status read and the finding list compared row by
  row — baseline-relative, the gate being RED at `e120d4841`.
- `bash scripts/check-metalogic-cycles.sh` exits 0 with all assertions PASS — absolute.
- `bash scripts/typst-sync-check.sh --counts-only` reports `MISMATCH_COUNT=0`, exit 0 — absolute.
- `bash scripts/check-copyright-headers.sh --strict` exits 0 with `missing: 0`,
  `nonconforming: 0`, `total: 810` — absolute, the gate being green at 810 files and this task
  adding none.
- `bash scripts/check-header-attribution.sh --strict` exits 0 with
  `unreviewed candidate pairs: 0` — absolute.
- `bash scripts/check-proof-mode-error-coverage.sh` reports `RESULT: PASS`, `uncovered: 0`,
  exit 0 — absolute.
- `lake exe mk_all --lib FormalSystem --check` exits 0 — absolute. No module is added or removed,
  so the library root is unchanged (C33).

---

## Lean Challenge Statements

The 42 signatures below (26 distinct names across two namespaces) were compiled standalone
against the live tree at starting commit `e120d4841` with `lake env lean` over the two imports
shown: every declaration elaborated, exit 0, with 42 diagnostics all of which are
`declaration uses 'sorry'` and nothing else. They are the contract — a same-named but weaker
restatement is a plan-compliance defect, not a deviation (`rules/plan-compliance.md`,
"Statement Fidelity").

Sixteen of the 26 names denote one declaration per language namespace, following the convention
the merged temporal, modal and cross-modal rows already use (`futureKeep`, `pastKeep`, `boxKeep`,
`diamondKeep`, `boxFutureKeep`, `boxPastKeep` are each declared in both
`FormalSystem.Theorems.ProofMode` and `FormalSystem.PlusLanguage.ProofMode`), because
`Language.ruleName` selects between a TM/TM⁺ name pair. A tool keying its identifier set on the
bare declaration name therefore sees 26 entries, not 42; see `## Risks & Mitigations` for the
advisory-only consequence.

The block's own imports differ from the real files' imports: they are chosen only to make every
type in these signatures visible in one standalone module. The real homes are the ones D2's table
names, and `FormalSystem/Theorems/TemporalDerived.lean` and
`FormalSystem/Theorems/GeneralizedNecessitation.lean` in particular sit well below both imports
shown here.

```lean
import FormalSystem.Theorems.ProofMode.PlusTemporal
import FormalSystem.Theorems.ProofMode.ModalTemporalBoolean

namespace FormalSystem.Theorems.TemporalDerived

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass}

/-- K distribution for `△`. -/
def alwaysKDist (A B : Formula) :
    ⊢[fc] (A.imp B).always.imp (A.always.imp B.always) := sorry

/-- DNI under `F`. -/
def dniUnderFuture (φ : Formula) : ⊢[fc] φ.someFuture.imp φ.neg.neg.someFuture := sorry

/-- DNI under `P`. -/
def dniUnderPast (φ : Formula) : ⊢[fc] φ.somePast.imp φ.neg.neg.somePast := sorry

/-- DNE under `F`. -/
def dneUnderFuture (φ : Formula) : ⊢[fc] φ.neg.neg.someFuture.imp φ.someFuture := sorry

/-- DNE under `P`. -/
def dneUnderPast (φ : Formula) : ⊢[fc] φ.neg.neg.somePast.imp φ.somePast := sorry

/-- `⊢ ¬Fφ → G¬φ`. -/
def negFutureToAllFutureNeg (φ : Formula) : ⊢[fc] φ.someFuture.neg.imp φ.neg.allFuture := sorry

/-- `⊢ ¬Pφ → H¬φ`. -/
def negPastToAllPastNeg (φ : Formula) : ⊢[fc] φ.somePast.neg.imp φ.neg.allPast := sorry

/-- `⊢ Pφ → ▽φ`. -/
def pastToSometimes (φ : Formula) : ⊢[fc] φ.somePast.imp φ.sometimes := sorry

/-- `⊢ Fφ → ▽φ`. -/
def futureToSometimes (φ : Formula) : ⊢[fc] φ.someFuture.imp φ.sometimes := sorry

/-- `⊢ ▽φ → (Pφ ∨ (φ ∨ Fφ))`. -/
def sometimesToOr (φ : Formula) :
    ⊢[fc] φ.sometimes.imp (φ.somePast.or (φ.or φ.someFuture)) := sorry

/-- `⊢ (Pφ ∨ (φ ∨ Fφ)) → ▽φ`. -/
def orToSometimes (φ : Formula) :
    ⊢[fc] (φ.somePast.or (φ.or φ.someFuture)).imp φ.sometimes := sorry

end FormalSystem.Theorems.TemporalDerived

namespace FormalSystem.Theorems

open FormalSystem.Syntax FormalSystem.ProofSystem

/-- `△` necessitation over the empty context. -/
def alwaysNecessitation {fc : FrameClass} (φ : Formula)
    (d : DerivationTree fc [] φ) : DerivationTree fc [] (Formula.always φ) := sorry

/-- Lift a whole context under `△`. -/
def generalizedAlwaysK {fc : FrameClass} : (Γ : Context) → (φ : Formula) →
    (h : Γ ⊢[fc] φ) → ((Context.map Formula.always Γ) ⊢[fc] Formula.always φ) := sorry

end FormalSystem.Theorems

namespace FormalSystem.Theorems.ProofMode

open FormalSystem.Syntax FormalSystem.ProofSystem

variable {fc : FrameClass} {Γ : Context}

/-- Use an `△` fact in the strict past. -/
def alwaysPast {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allPast := sorry

/-- Use an `△` fact at the present point. -/
def alwaysPresent {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ := sorry

/-- Use an `△` fact in the strict future. -/
def alwaysFuture {φ : Formula} (h : Γ ⊢[fc] φ.always) : Γ ⊢[fc] φ.allFuture := sorry

/-- Distribute an `△`-scoped implication. -/
def alwaysMp {A B : Formula} (hAB : Γ ⊢[fc] (A.imp B).always)
    (hA : Γ ⊢[fc] A.always) : Γ ⊢[fc] B.always := sorry

/-- Introduce `▽` from a present-point fact. -/
def sometimesIntro {φ : Formula} (h : Γ ⊢[fc] φ) : Γ ⊢[fc] φ.sometimes := sorry

/-- Introduce `▽` from a past witness. -/
def sometimesPastIntro {φ : Formula} (h : Γ ⊢[fc] φ.somePast) : Γ ⊢[fc] φ.sometimes := sorry

/-- Introduce `▽` from a future witness. -/
def sometimesFutureIntro {φ : Formula} (h : Γ ⊢[fc] φ.someFuture) :
    Γ ⊢[fc] φ.sometimes := sorry

/-- Three-way elimination of a `▽` fact. -/
def sometimesCases {φ ψ : Formula} (h : Γ ⊢[fc] φ.sometimes)
    (hPast : Γ ⊢[fc] φ.somePast.imp ψ) (hPresent : Γ ⊢[fc] φ.imp ψ)
    (hFuture : Γ ⊢[fc] φ.someFuture.imp ψ) : Γ ⊢[fc] ψ := sorry

/-- A `□` fact enters an `△` scope intact. -/
def boxAlwaysKeep {P : Formula} (h : Γ ⊢[fc] P.box) : Γ ⊢[fc] P.box.always := sorry

end FormalSystem.Theorems.ProofMode

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)

variable {fc : FrameClass} {Γ : PlusContext}

/-- `△` necessitation in TM⁺. -/
def alwaysNecessitation (A : PlusFormula) (d : PlusDerivationTree fc [] A) :
    PlusDerivationTree fc [] A.always := sorry

/-- K distribution for `△` in TM⁺. -/
def alwaysKDist (A B : PlusFormula) :
    PlusDerivationTree fc [] ((A.imp B).always.imp (A.always.imp B.always)) := sorry

/-- Lift exactly a selected body context under `△`. -/
def generalizedAlwaysK (Γ : PlusContext) (φ : PlusFormula)
    (d : PlusDerivationTree fc Γ φ) :
    PlusDerivationTree fc (Γ.map PlusFormula.always) φ.always := sorry

/-- `⊢ △φ → Hφ` in TM⁺. -/
def alwaysImpAllPast (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A.allPast) := sorry

/-- `⊢ △φ → φ` in TM⁺. -/
def alwaysToPresent (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A) := sorry

/-- `⊢ △φ → Gφ` in TM⁺. -/
def alwaysImpAllFuture (A : PlusFormula) :
    PlusDerivationTree fc [] (A.always.imp A.allFuture) := sorry

/-- `⊢ φ → ▽φ` in TM⁺. -/
def presentToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.imp A.sometimes) := sorry

/-- `⊢ Pφ → ▽φ` in TM⁺. -/
def pastToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.somePast.imp A.sometimes) := sorry

/-- `⊢ Fφ → ▽φ` in TM⁺. -/
def futureToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] (A.someFuture.imp A.sometimes) := sorry

/-- `⊢ ▽φ → (Pφ ∨ (φ ∨ Fφ))` in TM⁺. -/
def sometimesToOr (A : PlusFormula) :
    PlusDerivationTree fc [] (A.sometimes.imp (A.somePast.or (A.or A.someFuture))) := sorry

/-- `⊢ (Pφ ∨ (φ ∨ Fφ)) → ▽φ` in TM⁺. -/
def orToSometimes (A : PlusFormula) :
    PlusDerivationTree fc [] ((A.somePast.or (A.or A.someFuture)).imp A.sometimes) := sorry

/-- Use an `△` fact in the strict past, in TM⁺. -/
def alwaysPast {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A.allPast := sorry

/-- Use an `△` fact at the present point, in TM⁺. -/
def alwaysPresent {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A := sorry

/-- Use an `△` fact in the strict future, in TM⁺. -/
def alwaysFuture {A : PlusFormula} (h : PlusDerivationTree fc Γ A.always) :
    PlusDerivationTree fc Γ A.allFuture := sorry

/-- Distribute an `△`-scoped implication, in TM⁺. -/
def alwaysMp {A B : PlusFormula} (hAB : PlusDerivationTree fc Γ (A.imp B).always)
    (hA : PlusDerivationTree fc Γ A.always) : PlusDerivationTree fc Γ B.always := sorry

/-- Introduce `▽` from a present-point fact, in TM⁺. -/
def sometimesIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A) :
    PlusDerivationTree fc Γ A.sometimes := sorry

/-- Introduce `▽` from a past witness, in TM⁺. -/
def sometimesPastIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A.somePast) :
    PlusDerivationTree fc Γ A.sometimes := sorry

/-- Introduce `▽` from a future witness, in TM⁺. -/
def sometimesFutureIntro {A : PlusFormula} (h : PlusDerivationTree fc Γ A.someFuture) :
    PlusDerivationTree fc Γ A.sometimes := sorry

/-- Three-way elimination of a `▽` fact, in TM⁺. -/
def sometimesCases {A B : PlusFormula} (h : PlusDerivationTree fc Γ A.sometimes)
    (hPast : PlusDerivationTree fc Γ (A.somePast.imp B))
    (hPresent : PlusDerivationTree fc Γ (A.imp B))
    (hFuture : PlusDerivationTree fc Γ (A.someFuture.imp B)) :
    PlusDerivationTree fc Γ B := sorry

/-- A `□` fact enters an `△` scope intact, in TM⁺. -/
def boxAlwaysKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.always := sorry

end FormalSystem.PlusLanguage.ProofMode
```

## Testing & Validation

- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 with zero
      warnings (CI builds `--wfail`), run unscoped in Phase 7 and scoped at every earlier phase
      end.
- [x] No `sorry`, no new axiom declaration, and no vacuous definition in any file this task
      edits.
- [x] `#print axioms` on all 42 new declarations reports a set inside
      `[propext, Classical.choice, Quot.sound]`, with no `Lean.ofReduceBool` row anywhere, and the
      two new `AxiomAuditTest.lean` rows pin the measured sets rather than typed expectations. No
      existing audit row is widened.
- [x] No declaration added by this task states `□φ → △φ`, `▽φ → ◇φ`, `□φ → □△φ`, `◇▽φ → ◇φ`,
      `◇▽φ → △◇φ` or `▽□φ → □△φ`, and no new rule's only client is a P-script — integrity
      constraint (a), checked per statement in Phases 2 and 3 where they land.
- [x] The `run_cmd` `env.header.moduleNames` probe reports an empty
      `FormalSystem.Theorems.Perpetuity*` set for every `FormalSystem/` file this task edits, and
      the P1-P6 script bodies cite none of `perpetuity1`…`perpetuity6`, `persistence`, `bridge1`,
      `bridge2`, `alwaysDni`, `alwaysDne`, `alwaysMono`, `doubleContrapose`, `boxToPresent` —
      integrity constraint (b), read transitively.
- [x] Each of `perpetuity1` … `perpetuity6` is re-derived by a proof-mode script in
      `ModalTemporalBooleanTest.lean`, each using no `lrewrite` and no `lsimp`, with its line
      count and the ratio against its reference closure recorded. *(Scripts 3/5/4/8/13/43 lines against reference bodies
      38/28/30/56/5/97. The P5 row is LONGER than its 5-line reference body, which is itself the
      one-line composition `impTrans (perpetuity4 φ) (persistence φ)` over a 176-line closure, so
      this criterion is met for five of the six on the "own body" reading and for all six on the
      closure reading. Full table in Phase 5's and Phase 6's verification notes and in the test
      file's own section docstring.)*
- [x] `ltemporal_intro always using [] keeping [h]` accepts a `□` hypothesis and delivers `□A` in
      the body, in TM and in TM⁺.
- [x] `lsometimes past|present|future using d` introduces `▽` from each of the three witness
      directions, and `lsometimes cases d as h₁ h₂ h₃` opens exactly three body goals in past,
      present, future order, both in TM and in TM⁺.
- [x] Every new `throwError` site carries a reviewed row in
      `scripts/proof-mode-error-coverage-manifest.txt` and a `-- @site:`-tagged `#guard_msgs`
      fixture in `ErrorTest.lean`; `bash scripts/check-proof-mode-error-coverage.sh` reports
      `RESULT: PASS` with `uncovered: 0`.
- [x] Every pre-existing acceptance fixture passes unchanged. The only pre-existing test text this
      task edits is the `#guard` key list in `CarryingTest.lean` and the `futureOrPast` message
      pin in `TemporalTest.lean`, both mechanically derived from source this task changes; the
      three `carries only …` pins are byte-identical.
- [x] `bash scripts/check-module-invariants.sh` exits 0 with every check group PASS — absolute,
      the gate being green at `e120d4841` with 57 PASS groups and zero FAIL. `INV`, `C15`, `C16`,
      `C26` and `C33` are the groups this task's edits can move.
- [x] `bash scripts/readme-lint.sh` reports no more than 8 new stale dates and 0 new missing dates
      — baseline-relative.
- [x] `bash scripts/typst-sync-check.sh --counts-only`,
      `bash scripts/check-metalogic-cycles.sh`,
      `bash scripts/check-copyright-headers.sh --strict`,
      `bash scripts/check-header-attribution.sh --strict`,
      `bash scripts/check-proof-mode-error-coverage.sh` and
      `lake exe mk_all --lib FormalSystem --check` all exit 0 — absolute, each green at
      `e120d4841`.

## Artifacts & Outputs

- `FormalSystem/Theorems/TemporalDerived.lean`, `FormalSystem/Theorems/GeneralizedNecessitation.lean`
  — the thirteen TM closed schemata and necessitation rules, below the proof-mode tree.
- `FormalSystem/Theorems/ProofMode/{Temporal,ModalTemporalBoolean}.lean` — the nine TM contextual
  rules, including the `□`-into-`△` scope rule.
- `FormalSystem/Theorems/ProofMode/{PlusRules,PlusTemporal,PlusModalTemporalBoolean}.lean` — the
  twenty TM⁺ schemata and mirrors.
- `FormalSystem/Automation/ProofMode/{Modal,Meta,Carrying,Temporal}.lean` — the `Scope.always`
  constructor, two `operatorSymbol` rows, the `(□, △)` carrying row, the three-way direction
  keyword, and the `lsometimes` tactic family.
- `Tests/BimodalTest/Automation/ProofMode/{TemporalTest,ModalTemporalBooleanTest,CarryingTest,ErrorTest,AxiomAuditTest}.lean`
  — the family fixtures, the P1-P6 scripts, the extended key pin, the new diagnostic fixtures,
  and the two audit rows.
- `scripts/proof-mode-error-coverage-manifest.txt` — one reviewed row per new diagnostic site.
- `docs/user-guide/proof-mode/{temporal,modal-temporal-boolean}.md`,
  `docs/user-guide/derivation-proof-mode.md` — the new capability, its two documented limitations
  and its one known trap.
- `FormalSystem/{Theorems/ProofMode,Automation/ProofMode,Theorems,Automation}/README.md`,
  `FormalSystem/README.md`, `Tests/BimodalTest/Automation/README.md`, `README.md` — inventory
  rows, prose paragraphs and totals.
- `typst/generated/status.typ` — regenerated counts.
- `specs/946_proof_mode_always_sometimes_scopes/summaries/01_always-sometimes-scopes-summary.md`
  — implementation summary at completion.

## Rollback/Contingency

Each phase is one commit (Phase 4 as a declared `atomic-batch` objective), so the unit of revert
is a phase. To undo a landed phase, `git revert` its commit; the phases are ordered so that
reverting the last-landed one always leaves a buildable tree, with one exception recorded here:
reverting Phase 2 or Phase 3 alone while Phase 4 is landed leaves `Scope.rule` and `carryRules`
naming rules that no longer exist, so Phase 4 must be reverted first.

If a phase must be abandoned mid-way with uncommitted work in the tree, take a durable,
**non-reverting** checkpoint first — `bash .claude/scripts/git-snapshot.sh 946 --no-revert` — and
report. Only a genuine rollback uses the reverting default invocation; see
`context/contracts/recovery.md`'s rollback rung for that shape, including its out-of-scope
override flag. Do not reach for a destructive git command to reach a passing build: the recovery
ladder is fix forward first.

Three named contingencies:

- **P6 will not close inside its budget, or at all.** Mark Phase 6 `[BLOCKED]` and report with
  the goal state reached and what was tried. Do **not** add a pure rule to shorten it: a
  `persistence`- or `alwaysMono`-shaped helper is an integrity-constraint-(a) violation, and the
  adequacy gate that follows reads these scripts. Do not substitute `lrewrite` or `lsimp`, which
  are excluded from the gate-one rule set. Phases 1-5 stand on their own and leave the task
  `[PARTIAL]` rather than failed.
- **A TM⁺ axiom profile acquires `Classical.choice`.** Record the measured set, pin what is
  actually measured in Phase 5's audit rows, and report the asymmetry as a finding about the
  TM⁺ route — not as a stale expectation to quietly correct, and not as grounds to widen an
  existing `[propext]`-only row.
- **A `run_cmd` Perpetuity probe comes back non-empty for a `FormalSystem/` file this task
  edits.** Mark that phase `[BLOCKED]` and report rather than relaxing the condition to a
  citation-only reading: the predecessor record discharged the stronger import reading for free
  on its own files, and D8 commits this task to the same standard.
