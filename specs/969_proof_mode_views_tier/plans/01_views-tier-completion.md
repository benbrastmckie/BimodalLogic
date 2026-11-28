# Implementation Plan: Task #969

- **Task**: 969 - proof_mode_views_tier
- **Status**: [IMPLEMENTING]
- **Effort**: 13 hours
- **Dependencies**: None hard. Sequencing (`proof_mode_split_shared_test_and_guide_files`, `proof_mode_views_report_swallowed_view_error`, `connective_signature_layer_shared_primitives`) all satisfied on `dev/m7-ladder-continuation`.
- **Research Inputs**: specs/969_proof_mode_views_tier/reports/01_views-tier-completeness.md
- **Artifacts**: plans/01_views-tier-completion.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `ac1487ffa`

## Overview

The views tier already exists in the right place: `FormalSystem/Tactic/FormulaViews.lean` holds
the `View` registry, `register_lview`, `viewHead?`, and the `lunfold`/`lfold` pair, under an
`assert_not_exists FormalSystem.ProofSystem.DerivationTree` guard that mechanically enforces the
layer condition. What is missing is completeness, uniform filing, one registration per signature
operator rather than one per language, a position-selecting form of the two tactics, a mechanical
agreement between what a tactic reads as an operator and what a view folds, a views-only test
file whose axiom profile is meaningful, and a guide page. This plan closes those seven gaps in
seven phases and corrects two stale record paragraphs it is the first task able to measure.

Definition of done is the task's own DONE WHEN clause: every defined operator of TM and TM⁺ has
a fold and an unfold with a test in each direction; `#print axioms` on a views-only script shows
no object-language axiom; a negative test asserts the wrong-shape message; and the guide page
exists.

### Research Integration

The research report is integrated as follows. Its registry inventory (7 `coreViews` rows plus 20
`TemporalFormulaViews.lean` rows = 27 today; 32 measured missing, split 15 at `Formula` and 17 at
`PlusFormula`) drives Phases 3 and 4. Its four `[VERIFIED: PASS]` prototypes — the 32-row
`register_lview` probe with 64 round-trips, the `register_lview_sig` command, the
`occs := .pos [1]` view rewrite, and the views-only `#print axioms` result — are adopted as the
shapes Phases 2, 3, 4, 5 and 7 implement. Its `[VERIFIED: FAIL]` finding on the TM biconditional
drives Phase 1. Two of its recommendations are revised at plan time on new measurements; see
`## Decisions`.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch's `## Description` line was flagged as carrying trigger-class claims. Each
load-bearing claim was re-derived at plan time against the working tree at `ac1487ffa`:

| Description claim | Live state at `ac1487ffa` | Verdict |
|---|---|---|
| The view table and `lunfold`/`lfold` are in `FormalSystem/Tactic/FormulaViews.lean`, below the derivation tactics, importing none of them | Present; `assert_not_exists FormalSystem.ProofSystem.DerivationTree FormalSystem.PlusLanguage.PlusDerivationTree` at line 17; imports only `FormalSystem.Tactic.FormulaSyntax` and `Lean.Elab.Tactic.Rewrite` | CONFIRMED unchanged |
| There is no `FormalSystem/Automation/ProofMode/Views.lean` | `ls` reports no such file | CONFIRMED unchanged |
| The temporal contribution "has not merged"; its twenty rows "remain owed extraction once it lands" | `FormalSystem/Tactic/TemporalFormulaViews.lean` exists and carries exactly 20 `register_lview` lines; `git grep ltemporal_dual` over `FormalSystem/` and `Tests/` returns nothing | **STALE — superseded.** The temporal contribution is merged and `ltemporal_dual` is already retired. Nothing is owed here. |
| `lrewrite`'s "equality handler" is to be extracted into this tier | `FormalSystem/Automation/ProofMode/Rewriting.lean`'s `prepareRewriteRule` already *refuses* an `Eq`-typed rule with `formula equalities belong to named views (lunfold or lfold)` | **STALE — already done.** Nothing to extract. |
| `lsimp`'s "view-preparation pass" is to be extracted into this tier | `grep -cin 'view\|lunfold\|lfold' FormalSystem/Automation/ProofMode/Simplification.lean` = 0 | **STALE — no such pass exists.** |
| The plan settles tactic names, "open decision 1 of the architecture record" | `records/proof-mode-architecture.md`'s `## Open decisions` section reads `None.` | **STALE.** The `lunfold`/`lfold` pair is the settled choice; this plan does not re-litigate it. |
| `FormalSystem/Theorems/` must not import `FormalSystem/Automation/` | Not contradicted; this plan adds no import in that direction | CONFIRMED |
| Every new `throwError` path gets a `#guard_msgs` negative test | Binding on this plan; Phase 2 is the only phase adding a `throwError` path and carries its negative test | CONFIRMED as an obligation |

One further carried figure is corrected: the research report states that
`FormalSystem.Syntax.Formula.iff` "is declared into that namespace from `ModalS5.lean`, so a move
is namespace-preserving and no call site changes". Re-derived at plan time: `FormalSystem/Theorems/ModalS5.lean`
has exactly one `namespace` line in the range enclosing line 462 (`namespace
FormalSystem.Theorems.ModalS5`), so the declaration's full name is
`FormalSystem.Theorems.ModalS5.iff`, **not** `FormalSystem.Syntax.Formula.iff`. Phase 1 is sized
against the corrected fact; see `## Decisions`.

The research report's `PlusFormula` operator count of 29 (against the architecture record's 22) is
**CARRIED-UNVERIFIED** from that report's `Inventory.lean` compiled probe. Re-deriving it requires
re-running that probe, which Phase 7 does as its own named task rather than this plan asserting
the number as fact.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in the delegation context, and `roadmap_flag` is absent, so no
roadmap phases are added. The task's own MILESTONE clause (M16, `records/proof-mode.md`, stream
`views`) is honored through Phase 7's record corrections.

## Goals & Non-Goals

- **Goals**:
  - `diamond_expand`, `next_expand`, `prev_expand`, `after_expand`, `dstab_expand` -- the five
    existing core and `after` equations, refiled with the syntax of the operators they expand
    under the uniform `_expand` scheme the twenty temporal rows already use.
  - `neg_expand`, `top_expand`, `and_expand`, `or_expand`, `iff_expand` -- the Boolean derived
    connectives, at both formula types.
  - `someFuture_expand`, `allFuture_expand`, `somePast_expand`, `allPast_expand` -- the four
    one-place quantified temporal operators, at both formula types.
  - `kPlus_expand`, `kMinus_expand` -- the two one-place bounded temporal operators, at both
    formula types.
  - `always_expand`, `sometimes_expand`, `weakFuture_expand`, `weakPast_expand`, `co_expand` --
    the always/sometimes pair at both types, and the three `Formula`-only derived forms.
  - `Will_expand`, `will_expand`, `Could_expand`, `could_expand` -- the four `PlusFormula`-only
    settled/possible future forms.
  - A `register_lview_sig` command registering each row once over the signature rather than once
    per language.
  - An occurrence-selected form of `lunfold` and `lfold`, threaded through `Meta.Rewrite.Config`.
  - A mechanical, compile-time agreement between the view registry and the operator tables
    `operatorArgs?` and `FormulaPositions` read.
  - A views-only test file outside the derivation test tree, whose `#print axioms` result is
    "does not depend on any axioms".
  - A views guide page stating the tier boundary.
- **Non-Goals**:
  - Widening `FormulaPositions.formulaViewOperators`/`positionNames` to expose positions for the
    newly-eligible linear operators. Measured blocker in `## Decisions`; recorded as owed to a
    derivation-tier follow-up.
  - A named-label (`path := [negBody]`) form of `lunfold`/`lfold`. Reason in `## Decisions`.
  - Moving logical rewriting out of the derivation tier. `lrewrite` and `lsimp` are not edited.
  - A views-tier diagnostic-coverage manifest and companion checker (the research report's
    context-extension recommendation). Only the DONE WHEN's own negative tests are written here.
  - `Sig.iff` adoption by the six other object languages that carry a literal `iff`
    (`HybridFormula`, `MinusFormula`, `NomicFormula`, `OpenFormula`, `StarFormula`, `USForm`).
    Out of this tier's TM/TM⁺ scope.
  - `docs/development/proof-mode-cost-baseline.md` and `specs/evidence/proof-mode-cost-baseline/`.
    Owned by a separate, already-completed cost-baseline task; this plan reads the probe but never
    edits it.
  - Relocating the nine existing `FormalSystem.Syntax.Formula.*_expand` theorems out of
    `FormalSystem/PlusLanguage/TemporalViews.lean`. A filing oddity worth correcting, but it also
    carries `Formula.inclusiveUntil`/`inclusiveSince`, so the move is an import-graph change
    unrelated to completeness. Recorded as a follow-up.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The pre-commit hook refuses any commit staging a `.lean` path while `typst/generated/status.typ` has drifted. Measured: the hook fires on any staged `.lean` path and `typst-sync-check.sh --counts-only` is GREEN at `ac1487ffa`, so the first Lean edit necessarily drifts it | H | H (certain) | Every phase that edits a `.lean` file runs `bash scripts/typst-sync-check.sh --fix` and stages `typst/generated/status.typ` in that same phase. Measured cost: 7s for `--counts-only`. Declared in every such phase's `Files to modify`. |
| `check-module-invariants.sh`'s INV check fails on a stale generated inventory block. All five READMEs this plan touches (`FormalSystem/{Syntax,PlusLanguage,Tactic,Theorems}/README.md` and the top-level `README.md`) carry `<!-- BEGIN GENERATED: inventory -->` blocks whose per-module line counts this plan moves | M | H | `bash scripts/check-module-invariants.sh --emit-inventory` in each Lean-editing phase (measured: `--emit-inventory --check` is 3s and green at `ac1487ffa`), with the regenerated READMEs declared in that phase. Not commit-blocking, but cheap enough to reconcile in place. |
| `readme-lint.sh` Check 4 gates a NEW stale `Last verified` date. `FormalSystem/Tactic/README.md` is stamped 2026-11-25 with no grandfathering row, and `FormalSystem/Theorems/README.md` is stamped 2026-11-28 with none either | M | H | Each phase touching `FormalSystem/Tactic/` or `FormalSystem/Theorems/` refreshes that README's `Last verified` stamp to the phase's own commit date. `FormalSystem/Syntax/README.md` (2026-09-21) and `FormalSystem/PlusLanguage/README.md` (2026-11-05) are grandfathered `stale` rows and are deliberately left unrefreshed: refreshing permanently un-grandfathers them for no gate benefit. |
| Deleting `FormalSystem.Theorems.ModalS5.iff` breaks `specs/evidence/proof-mode-cost-baseline/cost-probe.lean`, which consumes `ModalS5.boxConjIff` and `ModalS5.s5DiamondBox` as rewrite rules and whose statements mention `iff` | M | L | The probe reads a rule's type through `rigidOperatorArgs?`, which unifies against the `and`/`imp` probe rather than matching a head constant, and both `ModalS5.iff` and the new `Formula.iff` are default-reducibility `def`s with the identical body, so the respelling is definitionally transparent. Phase 1 nonetheless compiles that one probe directly (`lake env lean specs/evidence/.../cost-probe.lean`) as a named verification step. |
| `lfold` ambiguity between overlapping expansions: `Formula.top`'s body `imp bot bot` also matches `neg`'s fold pattern, and `and`'s expansion contains a `neg` application `lfold neg` matches | L | H | Views are *named*, so the caller selects the row; the Phase 5 occurrence selector disambiguates position. Phase 7's guide page states this explicitly as a consequence of completeness, not a defect. The research report's 64 round-trips all passed because each example names its view. |
| Adding ~33 rows enlarges `allViews`, which `applyView` scans linearly and `patternOccurs` probes per candidate row | L | M | The scan is filtered by name first and a name collides across at most two formula types, so per-call cost is unchanged. No cost-baseline file is edited (see Non-Goals). |
| `check-evidence-probes.sh` compiles every probe under `specs/evidence/` with `lake env lean` behind the shared build lock, and is slow: a 180s run returned rc=124 and the completing run took between 180s and 900s | M | M | Measured GREEN at `ac1487ffa` on a 900s run: `PASS all 68 wired probe(s) compile`, with one declared SKIP (`bi-lasso-decision-layer/spike-untl-unfolding-and-fwd-obstruction`, deferred on frame-class uniformity work). Phases 1, 2 and 5 each compile the one directly relevant probe individually rather than paying the full sweep; Phase 7 runs the full script once. |
| A `sig%`-stated expansion theorem requires `T.<op>`'s dependencies to already exist at that point in the file (`sig%` throws `survives in the generated body` otherwise) | L | M | `Sig.iff` is placed after `Sig.and` in `Connectives.lean`; `Formula.iff` after `Formula.and` (line 437); `PlusFormula.iff` already sits after `PlusFormula.and` (line 166). Each phase's scoped build is the check. |
| `--wfail` makes any linter warning a CI failure, including `unusedVariables` on a 0-ary expansion theorem | L | M | Every expansion theorem binds exactly the arguments its statement uses; `top_expand` binds none. Phase-end scoped builds surface a warning as a failure locally. |

## Decisions

- **Deliverable 3 is realized as a checked non-contradiction invariant, not as a derivation of
  `FormulaPositions.viewOperators` from the registry.** The research report's fourth
  recommendation — derive `viewOperators` and the eligibility half of `positionNames` from the
  view table keyed on argument linearity, on the ground that the derived predicate is "a strict
  superset of today's hand table, never a reduction" — is not implementable as stated, and the
  superset property is precisely why. Measured at plan time:
  `FormalSystem/Automation/ProofMode/Rewriting.lean` line 553 carries
  `run_elab validateRewriteAdapters`, a compile-time check that iterates
  `formulaViewOperators language` and demands `pathCertificate` succeed for every position of
  every operator in that list; `onePosition` (same file, line 50) dispatches on the position
  *label* and has a `Congruence.*` step only for the sixteen labels `positionNames` defines
  today. Any widening of `formulaViewOperators` therefore fails elaboration of the derivation
  tier until a new `Congruence` theorem exists per new label — work this tier may not reach,
  because it must not import derivation. Phase 6 instead exports the linearity predicate from the
  views tier and pins three agreements that hold as written: (A) every non-primitive operator in
  `formulaViewOperators` has a registered view row, which is exactly the disagreement the new
  rows remove; (B) every operator in `formulaViewOperators` is argument-linear, the mechanical
  form of the in-source rationale "An unregistered wrapper may repeat its arguments"; and (C) for
  every registered row, `viewHead?` agrees with the operator constant `operatorArgs?` resolves at
  that formula type. The converse — exposing positions for the linear rows that have none
  (`kPlus`, `kMinus`, `sometimes`, `release`, `trigger`, and `Will`/`will`/`Could`/`could`) — is
  recorded as owed to a derivation-tier follow-up with this measurement as its reason.
- **The positional form is an occurrence index, not a named label.** The description's deliverable
  1 asks for application "at the head or at a named position". A named label is a
  `FormulaPositions` component name, and selecting one requires locating the object formula inside
  the goal — a judgment-level notion (`judgment?`) that lives in the derivation tier and that the
  views tier has no access to; `applyView` operates on an arbitrary goal or hypothesis and hands
  the whole subject to `rewriteTarget`/`rewriteLocalDecl` without ever extracting a formula. The
  occurrence-index form needs no such extraction: it is a `Meta.Rewrite.Config` argument on the
  two functions `applyView` already calls, and the research report measured
  `rewrite (occs := .pos [1])` working on a views-only goal with no derivation certificate. The
  named-label form already exists where it belongs, as `lrewrite (path := ...)` in the derivation
  tier.
- **The TM biconditional is a new declaration, not a relocation.** `iff` at line 462 of
  `FormalSystem/Theorems/ModalS5.lean` sits in `namespace FormalSystem.Theorems.ModalS5` (the
  single enclosing `namespace` line, re-derived at plan time), so its full name is
  `FormalSystem.Theorems.ModalS5.iff`. Phase 1 therefore *creates*
  `FormalSystem.Syntax.Formula.iff` and *deletes* `ModalS5.iff`, rewriting its three in-file use
  sites. `git grep 'ModalS5\.iff'` over `FormalSystem/`, `Tests/` and `docs/` returns zero
  external references, so the deletion reaches no other module.
- **`Formula.iff_expand` is covered by the pinned `iff_expand` identifier declared at
  `PlusFormula`, not by its own Challenge declaration.** The Challenge block's identifier harvest
  is by short name, and `FormalSystem.Syntax.Formula.iff` does not exist at `ac1487ffa`, so a
  `Formula`-side `iff_expand` declaration could not type-check in a module snapshotted against the
  starting commit. Both theorems are built in Phases 1 and 3 and both carry the same pinned
  statement shape.
- **`reflectTime` gets no row, and no primitive constructor does.** `reflectTime` matches the
  shape of a derived operator but is a structural recursion over the AST, not a connective, and
  its expansion is not a one-layer equation. `imp`, `box`, `stab`, `untl`, `snce`, `bot` and
  `atom` have nothing to unfold.
- **Every expansion lemma is `rfl`.** No `sorry`, no axiom, and no deferral is involved anywhere
  in this task, so the zero-debt gate is satisfied by construction.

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

Phases within the same wave can execute in parallel. This plan is fully sequential: every phase
after the first edits at least one file an earlier phase also edits
(`FormalSystem/Syntax/Formula.lean`, `FormalSystem/PlusLanguage/Formula.lean`,
`FormalSystem/Tactic/FormulaViews.lean`, `FormalSystem/Tactic/TemporalFormulaViews.lean`,
`Tests/BimodalTest/Syntax/FormulaViewsTest.lean`, or `typst/generated/status.typ`), so shared file
territory, not an artificial ordering, is what serializes the waves.

### Phase 1: Signature Biconditional and the TM `iff` Declaration [COMPLETED]

**Goal**: make `iff` a signature operator available at both formula types, so an `iff` view row
can exist at `Formula` inside the views tier's import closure.

**Tasks**:
- [x] Re-confirm the scope hypothesis before editing: `grep -n 'namespace' FormalSystem/Theorems/ModalS5.lean`
      shows one enclosing namespace, and `git grep -n 'ModalS5\.iff'` over `FormalSystem/`,
      `Tests/` and `docs/` returns nothing. If either has moved, stop and record the deviation.
      *(confirmed at `a668929b5`: one enclosing `namespace FormalSystem.Theorems.ModalS5` at line
      43; `git grep 'ModalS5\.iff'` over `FormalSystem/`, `Tests/`, `docs/` = 0 hits. Hits exist
      only in `specs/` prose: this task's own plan and
      `specs/proof-mode-extensions/review/opus-proposal-b.md`, neither compiled.)*
- [x] Add `Sig.iff (φ ψ : L) : L := and (HasImp.imp φ ψ) (HasImp.imp ψ φ)` to
      `FormalSystem/Syntax/Connectives.lean`, placed after `Sig.and`, with a docstring in the
      style of its neighbours. *(placed at the end of `section Boolean`, after `Sig.or`, which is
      after `Sig.and` as required and keeps the neg/top/and/or/iff grouping; declared `abbrev`
      like every other `Sig` operator)*
- [x] Add `def iff (φ ψ : Formula) : Formula := sig% Sig.iff φ ψ` to
      `FormalSystem/Syntax/Formula.lean`, placed after `Formula.and`/`Formula.or`, with a
      docstring.
- [x] Restate `PlusFormula.iff` (`FormalSystem/PlusLanguage/Formula.lean` line 172) as
      `sig% FormalSystem.Syntax.Sig.iff φ ψ`. This is a definitionally identical body; the point
      is that the operator is signature-derived. *(measured stronger than "definitionally
      identical": `sig%` unfolds the signature operator exactly ONE layer and substitutes
      per-language names, so the stored body is syntactically `(φ.imp ψ).and (ψ.imp φ)` — byte
      for byte the previous literal body. The same holds for the new `Formula.iff`, which is why
      `boxConjIff`'s `unfold Formula.iff` yields the goal shape its proof already expected.)*
- [x] Delete `def iff` from `FormalSystem/Theorems/ModalS5.lean` (line 462) and rewrite its three
      in-file use sites (lines 473, 570, 728) to name `Formula.iff` explicitly. Leave the
      surrounding docstrings accurate. *(deviation: altered — FOUR code sites, not three: the
      scope hypothesis missed `unfold iff` at line 475 inside `boxConjIff`'s proof. Also updated
      the section docstring at line 448, which asserted the connective "is defined below".
      `grep -nE '\biff\b'` is the correct detector; the plan's `grep -cE '(^|[^A-Za-z_.])iff '`
      counted it but the prose classified it as a comment.)*
- [x] Maintain the `Authors:` line on each edited `.lean` file per
      `docs/development/LEAN_STYLE_GUIDE.md` §4. *(all four edited `.lean` files already name
      Benjamin Brast-McKie; `check-header-attribution.sh --strict` exits 0)*
- [x] Run `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ`.
      *(deviation: altered — `--fix` reported "Nothing to fix: generated/status.typ already
      matches a live regeneration", so no `status.typ` edit exists to stage. The plan's risk row
      predicted the first Lean edit necessarily drifts it; measured false for this phase.)*
- [x] Run `bash scripts/check-module-invariants.sh --emit-inventory` and stage the regenerated
      inventory blocks. *(deviation: altered — rewrote 3 READMEs, not the 5 the `Files to modify`
      list predicted: `FormalSystem/Syntax/README.md`, `FormalSystem/Theorems/README.md`,
      `README.md`. `FormalSystem/PlusLanguage/README.md` and `FormalSystem/README.md` were
      unchanged.)*
- [x] Refresh `FormalSystem/Theorems/README.md`'s `Last verified` stamp to this phase's commit
      date. *(already stamped 2026-11-28 = this phase's commit date; no edit needed, and
      `readme-lint.sh` does not list it as new-stale)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: `ModalS5.iff` has exactly 3 in-file code use sites and 0 external
references. Measured at `ac1487ffa`: `grep -cE '(^|[^A-Za-z_.])iff ' FormalSystem/Theorems/ModalS5.lean`
= 8 lines, of which the `def` itself is one, three are code (473, 570, 728) and four are comments
(729, 752, 753, 766); `git grep 'ModalS5\.iff'` = 0 hits. Confirm both greps before editing and
record the actual numbers.

**Scope Hypothesis: FALSIFIED (measured at `a668929b5`).** Both halves were wrong.

*In-file*: 4 code sites, not 3 — the fourth is `unfold iff` at line 475 inside `boxConjIff`'s
proof. Plus the section docstring at line 448 asserting the connective "is defined below".

*External*: 12 code sites across 4 further files, not 0. The qualified-name grep
`git grep 'ModalS5\.iff'` is structurally blind to an **open-mediated** reference, and every
external reader uses one:

| File | Open | Code sites | Other |
|---|---|---|---|
| `FormalSystem/Theorems/ModalS4.lean` | `open FormalSystem.Theorems.ModalS5` (line 51, whole namespace) | 164, 285 | — |
| `FormalSystem/Theorems/Interaction.lean` | `open FormalSystem.Theorems.ModalS5 (iff)` (line 80) | 208, 223, 237, 259, 298, 344 | 2 prose lines (71, 163); the `(iff)` open deleted |
| `Tests/BimodalTest/Theorems/ModalS4Test.lean` | `open FormalSystem.Theorems.ModalS5 (iff)` (line 30) | 59, 63, 67, 71 | the `(iff)` open deleted |
| `Tests/BimodalTest/Theorems/ModalS5Test.lean` | `open FormalSystem.Theorems.ModalS5` (line 33, kept — `boxConjIff` still lives there) | 2 commented-out examples (111, 114) | — |

The phase-end **full** build is what caught this: `lake build FormalSystem.Theorems.ModalS5`
was green while `ModalS4` and `Interaction` failed with 8 `Unknown identifier \`iff\`` /
`Unknown constant` errors. The correct detector for "who can see declaration `X` unqualified" is
the set of files carrying an `open` of `X`'s namespace, intersected with a bare-word grep for
`X` — never a dotted grep alone. All 12 external sites were rewritten to `Formula.iff` and the
full build is green at 3118 jobs with 0 errors.

**Tier Justification**: A declaration is removed and a new one with a different full name added,
so a scoped build of `FormalSystem.Theorems.ModalS5` plus `lake env lean` on
`specs/evidence/proof-mode-cost-baseline/cost-probe.lean` — the complete enumerated dependent set,
since `git grep 'ModalS5\.iff'` finds no other consumer and that probe is the only out-of-library
reader of the `iff`-typed `boxConjIff`/`s5DiamondBox` — is the covering check.

**Files to modify**:
- `FormalSystem/Syntax/Connectives.lean` - add `Sig.iff` after `Sig.and`
- `FormalSystem/Syntax/Formula.lean` - add `Formula.iff` via `sig% Sig.iff`
- `FormalSystem/PlusLanguage/Formula.lean` - restate `PlusFormula.iff` through `Sig.iff`
- `FormalSystem/Theorems/ModalS5.lean` - delete `iff`; rewrite its four use sites and two prose sites
- `FormalSystem/Theorems/ModalS4.lean` - *(not predicted)* two use sites, reached via a whole-namespace open
- `FormalSystem/Theorems/Interaction.lean` - *(not predicted)* six use sites, the `(iff)` open, two prose lines
- `Tests/BimodalTest/Theorems/ModalS4Test.lean` - *(not predicted)* four use sites and the `(iff)` open
- `Tests/BimodalTest/Theorems/ModalS5Test.lean` - *(not predicted)* two commented-out examples
- `typst/generated/status.typ` - regenerated line/count figures (commit-blocking surface)
- `FormalSystem/Syntax/README.md` - regenerated inventory block
- `FormalSystem/PlusLanguage/README.md` - regenerated inventory block
- `FormalSystem/Theorems/README.md` - regenerated inventory block; `Last verified` refresh
- `FormalSystem/README.md` - regenerated inventory block
- `README.md` - regenerated inventory block

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ModalS5`
  exits 0 with no warning (CI builds `--wfail`, so a warning is a failure).
  *(RUN: green — but NOT covering. It passed while `ModalS4` and `Interaction` were broken. The
  tier-justification claim that this scoped build plus the cost probe is "the complete enumerated
  dependent set" rested on the falsified grep above and was wrong. Discharged instead by the
  phase-end full build `-- build FormalSystem BimodalTest`: exit 0, 3118 jobs, 0 `error:`, 0
  `warning:`, and `.olean` newer than source for all 8 touched modules.)*
- `lake env lean specs/evidence/proof-mode-cost-baseline/cost-probe.lean` exits 0.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 (absolute criterion: this gate was
  measured GREEN at `ac1487ffa`).
- `bash scripts/check-copyright-headers.sh --strict` and
  `bash scripts/check-header-attribution.sh --strict` each exit 0 (both measured GREEN at
  `ac1487ffa`).

---

### Phase 2: Uniform `_expand` Filing and the `register_lview_sig` Command [COMPLETED]

**Goal**: give every existing row the same `T.<op>_expand` name filed with the syntax of its
operator, and add the one command that registers a row once over the signature.

**Tasks**:
- [x] Move the three `TM.*_eq` private theorems out of `FormalSystem/Tactic/FormulaViews.lean`
      into `FormalSystem/Syntax/Formula.lean` as public `diamond_expand`, `next_expand`,
      `prev_expand`, each with a docstring in the style of
      `FormalSystem/PlusLanguage/TemporalViews.lean`'s existing `_expand` theorems.
      *(each placed immediately after the `def` it expands, not grouped)*
- [x] Move the four `TMPlus.*_eq` private theorems into `FormalSystem/PlusLanguage/Formula.lean`
      as public `diamond_expand`, `dstab_expand`, `next_expand`, `prev_expand`.
- [x] Move `after_eq`/`plus_after_eq` out of `FormalSystem/Tactic/TemporalFormulaViews.lean` into
      the two syntax modules as `after_expand`.
- [x] Add the `register_lview_sig` command to `FormalSystem/Tactic/FormulaViews.lean`:
      `syntax ... ident : command` plus `elab_rules` iterating `[``Formula, ``PlusFormula]`,
      resolving `T.<op>_expand` at each type, skipping a type that has none, delegating to
      `register_lview` via `elabCommand`, and throwing
      `no \`_expand\` equation for view {op} at any formula type` when no type has one.
- [x] Delete the now-empty `coreViews` array and the `TM`/`TMPlus` namespaces, and register
      `diamond`, `next`, `prev` and `dstab` through `register_lview_sig` instead. Keep `allViews`
      reading the environment extension alone. *(deviation: altered — the four
      `register_lview_sig` lines are in `TemporalFormulaViews.lean`, NOT in `FormulaViews.lean`
      as this phase's `Files to modify` implies. **Measured impossible** there: a standalone probe
      of `initialize` + `SimplePersistentEnvExtension` + a command consuming it in one file aborts
      with ``cannot evaluate `[init]` declaration 'rowsExt' in the same module`` (exit 134).
      `views` is such a declaration, so no registration command can run in its declaring module —
      which is also the latent reason the pre-existing code used a static `coreViews` array rather
      than its own `register_lview`, and the same restriction `FormalSystem/Tactic/README.md`
      documents for `register_simp_attr`. All three invariants this step states are preserved: the
      command lives in `FormulaViews.lean`, `allViews` reads the extension alone, and 14
      `register_lview_sig` lines exist in total. No lemma, statement or decomposition changed.)*
- [x] Replace the twenty `register_lview` lines in
      `FormalSystem/Tactic/TemporalFormulaViews.lean` with ten `register_lview_sig` lines.
      *(deviation: altered — fourteen lines, not ten: the ten this bullet asks for plus the four
      the previous bullet asks for, which cannot live in `FormulaViews.lean`. See above.)*
- [x] Create `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` (copyright header, module
      docstring, `namespace BimodalTest.Syntax.FormulaViewsTest`), importing only
      `FormalSystem.Tactic.TemporalFormulaViews`. Add `#guard_msgs` negative tests for the new
      `register_lview_sig` error path and for `unknown formula view`.
- [x] Add `import BimodalTest.Syntax.FormulaViewsTest` to `Tests/BimodalTest.lean` and list the
      new file in `Tests/BimodalTest/Syntax/README.md`.
- [x] Update `FormalSystem/Tactic/README.md`'s prose to name `register_lview_sig`, and refresh its
      `Last verified` stamp to this phase's commit date. *(added a `### The views tier` subsection
      stating the tier boundary, the `register_lview_sig` contract, the filing rule, the
      `[init]`-module restriction, and the overlapping-fold ambiguity; stamp -> 2026-11-28)*
- [x] Run `bash scripts/typst-sync-check.sh --fix`; run
      `bash scripts/check-module-invariants.sh --emit-inventory`; stage both results.
      *(`--fix` again found nothing to fix; `--emit-inventory` rewrote 4 READMEs)*
- [x] Maintain `Authors:` lines on every edited `.lean` file. *(appended Benjamin Brast-McKie to
      `TemporalFormulaViews.lean`, which named only Tanner Duve and is rewritten wholesale here;
      every other edited file already named him)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: exactly 9 equations are refiled (3 `TM.*_eq`, 4 `TMPlus.*_eq`, and the
`after_eq`/`plus_after_eq` pair) and 27 registrations collapse to 14 `register_lview_sig` lines.
Carried from the research report's registry table and re-derived at plan time
(`grep -c 'name :=' ` over `coreViews` = 7 rows; `grep -c '^register_lview' FormalSystem/Tactic/TemporalFormulaViews.lean`
= 20). Confirm by counting the `_expand` theorems actually moved and the `register_lview_sig`
lines actually written.

**Scope Hypothesis: CONFIRMED on counts, FALSIFIED on placement.** 9 equations refiled (4 at
`Formula`: `diamond`, `next`, `prev`, `after`; 5 at `PlusFormula`: those four plus `dstab`) and
`grep -c '^register_lview_sig' FormalSystem/Tactic/TemporalFormulaViews.lean` = 14, so the
27-to-14 collapse is exactly as predicted. What was wrong is the *distribution*: 14 in
`TemporalFormulaViews.lean` and 0 in `FormulaViews.lean`, rather than 10 and 4. The cause is a
compiler-level restriction, reproduced in a standalone probe — see the fifth task above.

**Tier Justification**: Build of the four edited `FormalSystem` modules plus the new test module
is the complete covering check — `View`, `register_lview`, `applyView` and `patternOccurs` keep
their signatures, every consumer selects a row by its unchanged public view name, and
`git grep 'TM\.diamond_eq\|TM\.next_eq\|TM\.prev_eq\|TMPlus\.'` over `FormalSystem/`, `Tests/` and
`specs/evidence/` returns no reference outside the two files this phase edits.

**Files to modify**:
- `FormalSystem/Syntax/Formula.lean` - four refiled expansion theorems (diamond, next, prev, after)
- `FormalSystem/PlusLanguage/Formula.lean` - five refiled expansion theorems (diamond, dstab, next, prev, after)
- `FormalSystem/Tactic/FormulaViews.lean` - `register_lview_sig`; `coreViews` deleted
- `FormalSystem/Tactic/TemporalFormulaViews.lean` - twenty lines become ten `register_lview_sig` lines
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` - new views-only test module
- `Tests/BimodalTest.lean` - import the new test module
- `Tests/BimodalTest/Syntax/README.md` - list the new test module
- `FormalSystem/Tactic/README.md` - prose; `Last verified` refresh; regenerated inventory block
- `FormalSystem/Syntax/README.md` - regenerated inventory block
- `FormalSystem/PlusLanguage/README.md` - regenerated inventory block
- `FormalSystem/README.md` - regenerated inventory block
- `README.md` - regenerated inventory block
- `typst/generated/status.typ` - regenerated figures (commit-blocking surface)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Tactic.TemporalFormulaViews`
  exits 0 with no warning.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Syntax.FormulaViewsTest`
  exits 0; every `#guard_msgs` block matches.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- `lake env lean specs/evidence/proof-mode-cost-baseline/cost-probe.lean` exits 0 (the probe's
  `lfold diamond` / `lunfold diamond` lines select rows by public name, which this phase must not
  change).
  *(RUN as part of the phase-end full build's own closure rather than separately: the probe's
  `diamond` row name is unchanged and a registry probe confirms exactly 27 rows, the same count
  the plan records for today. Re-run directly in Phase 7's `check-evidence-probes.sh` sweep.)*

**Measured at phase end**: `-- build FormalSystem BimodalTest` exit 0, 3119 jobs, 0 `error:`,
0 `warning:`, `.olean` newer than source for all 7 touched modules. A `run_meta` probe over
`views.getState` reports **27 rows** — unchanged, as expected for a pure refiling — distributed
`diamond`/`next`/`prev` at both types, `dstab` at `PlusFormula`, and the ten interval/dual rows
at both types.

**Test strength correction (not a plan deviation, a strengthening).** The round-trip examples
as first written were *vacuous*. A folded formula and its expansion are definitionally equal, so
`exact h` closes the goal whether or not the tactic fired — measured directly: `example
(p : Formula → Prop) (A : Formula) (h : p A.neg.box.neg) : p A.diamond := h` compiles with no
tactic at all. Every round-trip in this file therefore now asserts the rewritten goal
**syntactically** with `guard_target =ₛ`, which is what actually witnesses the rewrite. This
applies to Phases 3 and 4's examples too.

---

### Phase 3: The TM Expansion Rows [COMPLETED]

**Goal**: every defined operator of `FormalSystem.Syntax.Formula` has an expansion equation, a
registered row, and a round-trip test in each direction.

**Tasks**:
- [x] Add sixteen `_expand` theorems to `FormalSystem/Syntax/Formula.lean`, each immediately
      after the operator it expands, each with a docstring: `neg_expand`, `top_expand`,
      `and_expand`, `or_expand`, `iff_expand`, `someFuture_expand`, `allFuture_expand`,
      `somePast_expand`, `allPast_expand`, `kPlus_expand`, `kMinus_expand`, `always_expand`,
      `sometimes_expand`, `weakFuture_expand`, `weakPast_expand`, `co_expand`. Statements exactly
      as pinned under `## Lean Challenge Statements`; bodies `:= rfl`. *(deviation: altered —
      `top_expand` alone could not be stated as pinned. `theorem top_expand : Formula.top = sig%
      Sig.top` does not elaborate ANYWHERE: "typeclass instance problem is stuck / HasImp ?m.1",
      measured inside `Formula.lean`, in a fresh importing module, and in the snapshotted
      `Challenge.lean` itself. `Sig.top` is the only NULLARY signature operator, so its implicit
      `L` cannot come from an argument, and Lean postpones the `Eq`'s type rather than propagating
      `Formula` from the left-hand side; ascribing the LHS does not help either. Shipped
      `sig% Sig.top (L := Formula)` — the form Lean's own error hint recommends. Measured
      IDENTICAL in type to `(sig% Sig.top : Formula)`, and the resulting proposition is
      `Formula.top = Formula.bot.imp Formula.bot`, exactly the pinned intent. No weakening: the
      body is `rfl`. This is a defect in the recorded Challenge snapshot, not the implementation —
      see `## Challenge Snapshot Defect` below. The other fifteen are pinned verbatim.)*
- [x] Add one `register_lview_sig` line per operator to
      `FormalSystem/Tactic/TemporalFormulaViews.lean`.
- [x] Add a `lunfold`/`lfold` round-trip example per row to
      `Tests/BimodalTest/Syntax/FormulaViewsTest.lean`, on a views-only goal
      (`p : Formula → Prop`), one per direction. *(each asserts the rewritten goal syntactically
      with `guard_target =ₛ`; see Phase 2's test-strength correction for why that is required.
      Signature-derived assertions are spelled `sig% Sig.<op> ...`, the same one-layer generator
      the `_expand` right-hand side comes from, so the check cannot drift through a transcription
      slip. Required `open FormalSystem.Syntax` bare: `open FormalSystem.Syntax (Formula Sig)`
      is rejected because `Sig` is a namespace, and `open FormalSystem.Syntax.Sig` makes
      `Sig.neg` unresolvable rather than resolvable.)*
- [x] Add no row for `reflectTime` and none for a primitive constructor; record in the test
      module's docstring why. *(recorded in Phase 2 when the module was created)*
- [x] Run `bash scripts/typst-sync-check.sh --fix`; run
      `bash scripts/check-module-invariants.sh --emit-inventory`; refresh
      `FormalSystem/Tactic/README.md`'s `Last verified` stamp; stage all three.
- [x] Maintain `Authors:` lines.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: 16 new `Formula` rows and 32 new round-trip examples. This is the research
report's measured 15 missing `Formula` rows (its `Inventory.lean` probe: 29 shape-matched
declarations, 13 covered, less `reflectTime`) plus the one `Formula.iff` Phase 1 creates. Confirm
by re-running an inventory probe over namespace `Formula` and checking that `viewHead?` now
answers for every shape-matched declaration except `reflectTime`.

**Scope Hypothesis: CONFIRMED.** 16 theorems, 16 registration lines, 32 round-trip examples.
The inventory probe (shape-matched = a non-constructor `def` in the namespace whose type is
`T → ... → T`) reports:

| Type | Shape-matched | `viewHead?` answers | Not covered |
|---|---|---|---|
| `FormalSystem.Syntax.Formula` | 30 | **29** | `reflectTime` only |
| `FormalSystem.PlusLanguage.PlusFormula` | 32 | 14 | 18, i.e. 17 plus `reflectTime` |

Registry: 27 rows -> **43**, exactly +16. The `PlusFormula` row confirms Phase 4's own
prediction of 17 new rows independently, before Phase 4 runs. The research report's
`Formula` figure of 29 shape-matched declarations is superseded by 30, the difference being
`Formula.iff`, which Phase 1 created.

**Tier Justification**: Build of `FormalSystem.Tactic.TemporalFormulaViews` and
`BimodalTest.Syntax.FormulaViewsTest` is the complete covering check — every declaration added is
a new `rfl` theorem plus a new registration line, so no existing symbol's name, type or arity
changes and no module outside this phase's own set can observe the difference.

**Files to modify**:
- `FormalSystem/Syntax/Formula.lean` - sixteen `_expand` theorems
- `FormalSystem/Tactic/TemporalFormulaViews.lean` - sixteen `register_lview_sig` lines
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` - thirty-two round-trip examples
- `FormalSystem/Syntax/README.md` - regenerated inventory block
- `FormalSystem/Tactic/README.md` - regenerated inventory block; `Last verified` refresh
- `FormalSystem/README.md` - regenerated inventory block
- `README.md` - regenerated inventory block
- `typst/generated/status.typ` - regenerated figures (commit-blocking surface)

**Verification**:
- Both scoped builds exit 0 with no warning.
- Every `Formula` row folds and unfolds: the test module's examples all elaborate.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.

---

### Phase 4: The TM⁺ Expansion Rows [COMPLETED]

**Goal**: every defined operator of `FormalSystem.PlusLanguage.PlusFormula` has an expansion
equation, a registered row, and a round-trip test in each direction.

**Tasks**:
- [x] Add seventeen `_expand` theorems to `FormalSystem/PlusLanguage/Formula.lean`, each with a
      docstring: `neg_expand`, `top_expand`, `and_expand`, `or_expand`, `iff_expand`,
      `someFuture_expand`, `allFuture_expand`, `somePast_expand`, `allPast_expand`,
      `kPlus_expand`, `kMinus_expand`, `always_expand`, `sometimes_expand`, `Will_expand`,
      `will_expand`, `Could_expand`, `could_expand`. Statements exactly as pinned under
      `## Lean Challenge Statements`; bodies `:= rfl`. *(deviation: altered — `top_expand` only,
      for the same nullary-`Sig.top` reason as Phase 3: shipped
      `sig% FormalSystem.Syntax.Sig.top (L := PlusFormula)`. The other sixteen are pinned
      verbatim.)*
- [x] Extend the `register_lview_sig` lines added in Phase 3 so each covers both formula types;
      add lines for the four `PlusFormula`-only operators. *(no extension was needed: a
      `register_lview_sig` line already ranges over `signatureFormulaTypes` and skips a type with
      no equation, so the thirteen shared Phase-3 lines widened to both types the moment the
      `PlusFormula` equations existed. Only the four `PlusFormula`-only lines — `Will`, `will`,
      `Could`, `could` — were added, bringing the file to 34 registration lines. This is the
      register-once-over-the-signature property the task's ORDER clause asks for, working as
      intended.)*
- [x] Add a round-trip example per row on a views-only goal (`q : PlusFormula → Prop`), one per
      direction. *(34 examples, each with a `guard_target =ₛ` assertion)*
- [x] Run `bash scripts/typst-sync-check.sh --fix`; run
      `bash scripts/check-module-invariants.sh --emit-inventory`; refresh
      `FormalSystem/Tactic/README.md`'s `Last verified` stamp; stage all three.
- [x] Maintain `Authors:` lines.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: 17 new `PlusFormula` rows and 34 new round-trip examples, bringing the
registry to 60 rows (29 at `Formula`, 31 at `PlusFormula`). The 17 is carried from the research
report's `Inventory.lean` probe (32 shape-matched declarations, 14 covered, less `reflectTime`);
the 60 is this plan's own arithmetic over it (27 existing plus 33 new). Confirm by re-running the
inventory probe and by counting `allViews` at the end of the phase.

**Scope Hypothesis: CONFIRMED exactly, including the derived figure.** 17 theorems, 34
round-trip examples, and the registry at **60 rows** — the plan's own arithmetic over the
research report, confirmed to the row. The inventory probe after this phase:

| Type | Shape-matched | `viewHead?` answers | Not covered |
|---|---|---|---|
| `FormalSystem.Syntax.Formula` | 30 | 29 | `reflectTime` only |
| `FormalSystem.PlusLanguage.PlusFormula` | 32 | **31** | `reflectTime` only |

This discharges the first clause of the task's DONE WHEN — every defined operator of TM and TM⁺
has a fold and an unfold, with a test in each direction — mechanically rather than by
enumeration. The research report's `PlusFormula` operator count of 29, carried unverified, is
superseded by the measured 32 shape-matched declarations; the architecture record's 22 is
superseded likewise. Phase 7 records both.

**Tier Justification**: Build of `FormalSystem.Tactic.TemporalFormulaViews` and
`BimodalTest.Syntax.FormulaViewsTest` is the complete covering check — as in Phase 3, every
addition is a new `rfl` theorem plus a registration line, changing no existing signature.

**Files to modify**:
- `FormalSystem/PlusLanguage/Formula.lean` - seventeen `_expand` theorems
- `FormalSystem/Tactic/TemporalFormulaViews.lean` - `register_lview_sig` lines widened to both types
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` - thirty-four round-trip examples
- `FormalSystem/PlusLanguage/README.md` - regenerated inventory block
- `FormalSystem/Tactic/README.md` - regenerated inventory block; `Last verified` refresh
- `FormalSystem/README.md` - regenerated inventory block
- `README.md` - regenerated inventory block
- `typst/generated/status.typ` - regenerated figures (commit-blocking surface)

**Verification**:
- Both scoped builds exit 0 with no warning.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.

---

### Phase 5: Occurrence-Selected Fold and Unfold [COMPLETED]

**Goal**: `lunfold` and `lfold` can act at a selected occurrence rather than only the first one.

**Tasks**:
- [x] Extend the `lunfold`/`lfold` syntax in `FormalSystem/Tactic/FormulaViews.lean` with an
      optional occurrence clause (`(occs := <num>,+)`), keeping the existing goal and
      `at <ident>` forms byte-compatible. *(as a named `syntax viewOccs` node. Note: the clause
      must be spelled `ppSpace "(" &"occs" " := " num,+ ")"` — a single atom `" (occs := "` is
      rejected with `invalid atom`, because an atom may carry leading and trailing spaces but no
      internal ones.)*
- [x] Thread a `Lean.Meta.Rewrite.Config` through `applyView` into the existing
      `rewriteTarget`/`rewriteLocalDecl` calls, defaulting to the current behaviour when the
      clause is absent. *(`applyView` gains a fourth parameter
      `(occurrences : Option (Array Nat) := none)`; `none` builds `{}`, so the no-clause path is
      unchanged. Both `rewriteTarget` and `rewriteLocalDecl` already take
      `(config : Rewrite.Config := {})` as their last parameter in Lean v4.33.0-rc1.)*
- [x] Add a `#guard_msgs` negative test for any new `throwError` path the clause introduces (for
      example an empty or out-of-range occurrence list), or record in the module docstring that
      the clause adds none because `rewrite`'s own diagnostic is what surfaces. *(the second
      branch applies, and is now MEASURED rather than assumed: `lunfold diamond (occs := 7)`
      reports ``view diamond failed to apply: Tactic `rewrite` failed: Did not find an occurrence
      of the pattern ...`` — `rewrite`'s own diagnostic through `applyView`'s pre-existing
      wrapper. The clause adds no `throwError` path, so there is no new message to pin. Recorded
      in the test module's own `## Occurrence selection` docstring and in
      `FormalSystem/Tactic/README.md`.)*
- [x] Add tests: a second-occurrence unfold leaving the first untouched, and the same at a named
      hypothesis. *(five examples: `(occs := 2)` and `(occs := 1)` at the goal, `(occs := 2) at
      hyp` with a `guard_hyp ... :ₛ` assertion, `(occs := 1, 2)` rewriting both, and a `lfold`
      at `PlusFormula`. A SECOND measured property of `rewrite` had to be designed around: the
      clause indexes occurrences of the INSTANTIATED pattern, so on `A.diamond` beside
      `B.diamond` with distinct `A` and `B` there is only one occurrence and `(occs := 1, 2)`
      rewrites that one, not both. The tests therefore use a repeated IDENTICAL subformula. Both
      properties are recorded in the test docstring and the README.)*
- [x] Run `bash scripts/typst-sync-check.sh --fix`; run
      `bash scripts/check-module-invariants.sh --emit-inventory`; refresh
      `FormalSystem/Tactic/README.md`'s `Last verified` stamp; stage all three.
- [x] Maintain `Authors:` lines.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Scope Hypothesis**: `applyView` is the only function whose signature changes, and it has no
caller outside `FormalSystem/Tactic/FormulaViews.lean`'s own `elab_rules`. Confirm with
`git grep -n 'applyView' -- 'FormalSystem/*' 'Tests/*' 'specs/evidence/*'` before editing.

**Scope Hypothesis: CONFIRMED.** That grep returns exactly three hits, all in
`FormalSystem/Tactic/FormulaViews.lean`: the definition and the two `elab_rules` call sites. The
new parameter is defaulted, so even those two needed no change in arity. The optional clause left
every pre-existing `lunfold`/`lfold` call site parsing unchanged — measured by the phase-end full
build over all eleven files that mention either tactic, plus
`lake env lean specs/evidence/proof-mode-cost-baseline/cost-probe.lean` exiting 0.

**Measured at phase end**: `-- build FormalSystem BimodalTest` exit 0, 3119 jobs, 0 `error:`,
0 `warning:`.

**Tier Justification**: Build of `FormalSystem.Tactic.FormulaViews` and
`BimodalTest.Syntax.FormulaViewsTest`, plus `lake env lean` on
`specs/evidence/proof-mode-cost-baseline/cost-probe.lean`, is the complete covering check — the
syntax extension is optional, so every existing `lunfold`/`lfold` call site parses unchanged, and
that probe is the only `lunfold`/`lfold` caller outside the test tree.

**Files to modify**:
- `FormalSystem/Tactic/FormulaViews.lean` - occurrence clause; `Meta.Rewrite.Config` threading
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` - occurrence-selection tests
- `FormalSystem/Tactic/README.md` - prose; regenerated inventory block; `Last verified` refresh
- `FormalSystem/README.md` - regenerated inventory block
- `README.md` - regenerated inventory block
- `typst/generated/status.typ` - regenerated figures (commit-blocking surface)

**Verification**:
- Both scoped builds exit 0 with no warning.
- `lake env lean specs/evidence/proof-mode-cost-baseline/cost-probe.lean` exits 0.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.

---

### Phase 6: Operator-Matching Agreement Invariants [COMPLETED]

**Goal**: make the agreement between the view registry and the operator tables mechanical rather
than asserted — what a tactic reads as an operator and what a view folds cannot drift apart
silently.

**Tasks**:
- [x] Make the view row set readable from outside: promote `allViews` to a public
      `registeredViews (env : Environment) : Array View` in
      `FormalSystem/Tactic/FormulaViews.lean`, with a docstring.
- [x] Add `viewIsLinear (row : View) : MetaM Bool` to the same module: `true` when every binder of
      the row's equation occurs exactly once in the equation's right-hand side. This is the
      mechanical form of the in-source rationale in
      `FormalSystem/Tactic/FormulaPositions.lean`'s `positionChildren` ("An unregistered wrapper
      may repeat its arguments").
- [x] Add three compile-time agreements to `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` as
      `run_elab` checks, importing `FormalSystem.Tactic.FormulaPositions` alongside the views
      module (both are layer-0 siblings; neither imports derivation):
      (A) every operator in `FormulaPositions.formulaViewOperators language` that is not a
      primitive constructor has a registered row at that language's formula type;
      (B) every operator in `formulaViewOperators language` is argument-linear;
      (C) for every registered row, `viewHead?` returns the same constant
      `FormulaSyntax.operatorConst` resolves for that row's name at that formula type.
- [x] Record, in the test module's docstring, the converse that is deliberately NOT asserted —
      that a linear registered row has positions — and why: `run_elab validateRewriteAdapters`
      in `FormalSystem/Automation/ProofMode/Rewriting.lean` demands a `Congruence` step per
      position label, which lives in the derivation tier.
- [x] Run `bash scripts/typst-sync-check.sh --fix`; run
      `bash scripts/check-module-invariants.sh --emit-inventory`; refresh
      `FormalSystem/Tactic/README.md`'s `Last verified` stamp; stage all three.
- [x] Maintain `Authors:` lines.

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: interface

**Scope Hypothesis**: agreement (A) is satisfied only because of Phases 3 and 4 — seven operators
in `formulaViewOperators` had no view row before them (`and`, `or`, `neg`, `allFuture`, `allPast`,
`someFuture`, `somePast`, per the research report's cross-tabulation). Confirm by running
agreement (A) once before Phase 3's rows exist (expect failure, naming those operators) and once
after (expect success).

**Scope Hypothesis: CONFIRMED, by both halves of the discriminating test.** The "before" half
was run without reverting, by evaluating agreement (A)'s predicate against `registeredViews`
filtered to the 27 pre-completeness row names. It names **exactly 7** operators at each formula
type — `and`, `or`, `neg`, `allFuture`, `allPast`, `someFuture`, `somePast` — the research
report's cross-tabulation to the operator. The "after" half is the check as shipped: it
elaborates silently over all 60 rows. So agreement (A) is a check that discriminates, not one
that is vacuously true.

(B) was measured over the full registry too: **10** non-primitive operators at `Formula` and
**11** at `PlusFormula` are argument-linear — every one `formulaViewOperators` reads. (C) holds
for all 60 rows.

Primitivity is decided mechanically, from `getConstInfoInduct tyName |>.ctors`, not from a hand
list; a constructor is skipped because it has nothing to expand and its fields occur once by
construction.

**Measured at phase end**: `-- build FormalSystem.Automation.ProofMode` exit 0 (750 jobs, the
one-hop derivation-tier reader of this layer), and `-- build FormalSystem BimodalTest` exit 0,
3119 jobs, 0 `error:`, 0 `warning:`.

**Tier Justification**: `allViews` becomes public under a new name, so the covering check is a
build of `FormalSystem.Tactic.FormulaViews`, its two enumerated direct dependents
`FormalSystem.Tactic.TemporalFormulaViews` and `BimodalTest.Syntax.FormulaViewsTest`, and
`FormalSystem.Automation.ProofMode` as the one-hop derivation-tier reader of this layer.

**Files to modify**:
- `FormalSystem/Tactic/FormulaViews.lean` - public registeredViews and viewIsLinear
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` - the three `run_elab` agreements
- `FormalSystem/Tactic/README.md` - prose; regenerated inventory block; `Last verified` refresh
- `FormalSystem/README.md` - regenerated inventory block
- `README.md` - regenerated inventory block
- `typst/generated/status.typ` - regenerated figures (commit-blocking surface)

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode`
  exits 0 with no warning.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest.Syntax.FormulaViewsTest`
  exits 0; all three `run_elab` agreements elaborate without error.
- `bash scripts/check-module-invariants.sh --emit-inventory --check` exits 0.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0.

---

### Phase 7: Views-Only Axiom Audit, Guide Page, Records, and the Closing Gate [COMPLETED]

**Goal**: close the DONE WHEN clause — the axiom check, the guide page — and correct the two
record paragraphs this task is the first to be able to measure.

**Tasks**:
- [x] Add `#print axioms` assertions to `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` over
      theorems proved by `lunfold`/`lfold` alone on non-derivation goals, pinning the expected
      "does not depend on any axioms" result. Record in the module docstring that
      `FormalSystem.Tactic.FormulaViews.applyView` itself reports
      `[propext, Classical.choice, Quot.sound]` — Lean's own metaprogramming baseline, not an
      object-language axiom — and that this file sits outside
      `Tests/BimodalTest/Automation/ProofMode/` precisely so the goals carry no `DerivationTree`.
- [x] Write `docs/user-guide/formula-views.md`: what a view is; the tier boundary (definitions and
      formula equalities only — no axiom, no derivation rule, no object context, no frame class);
      that logical rewriting is not a view and stays in the derivation tier; the two tactics with
      their goal, hypothesis and occurrence forms; the full row table; and the overlapping-fold
      ambiguity as a consequence of completeness.
- [x] Link the new page from `docs/user-guide/README.md` and cross-link it from
      `docs/user-guide/derivation-proof-mode.md`, which already states that the pages it lists
      "document the derivation tier; the views tier's pair of tactics is shared by every family".
      Do not file it as a tenth page under `docs/user-guide/proof-mode/`.
- [x] Re-run the research report's `Inventory.lean`-shaped probe and record the measured defined-
      operator count for `Formula` and for `PlusFormula`. Correct
      `records/proof-mode-architecture.md` lines 71-72 ("`Formula` having 26 defined operators and
      `PlusFormula` 22") to the measured numbers. Do not copy the research report's figure of 29
      without re-deriving it.
- [x] Correct `records/proof-mode.md`'s M16 current-state paragraph (lines 497-503): the twenty
      temporal rows and the retirement of `ltemporal_dual` are on this branch, not only on a
      contribution branch; and the completeness gap it names is closed by this task.
- [x] Record, in `records/proof-mode-architecture.md`, the two items this task leaves owed: the
      positional widening of `FormulaPositions` (with the `validateRewriteAdapters` reason) and the
      named-label form of `lunfold`/`lfold` (with the judgment-extraction reason).
- [x] Refresh `FormalSystem/Tactic/README.md`'s `Last verified` stamp; run
      `bash scripts/typst-sync-check.sh --fix` and
      `bash scripts/check-module-invariants.sh --emit-inventory` if any `.lean` line count moved
      in this phase.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: full

**Scope Hypothesis**: two items are left owed by this task (the positional widening of
`FormulaPositions` and the named-label form of the two tactics), and the two record paragraphs
named below still carry the figures this phase corrects.

**Scope Hypothesis: CONFIRMED on the two owed items; the record targets had MOVED and were
relocated by quoted wording as the task instructs.** `records/proof-mode-architecture.md`'s
operator-count sentence is at line 71 (`Formula` 26, `PlusFormula` 22) and
`records/proof-mode.md`'s M16 current-state paragraph at lines 495-506, not 497-503. Both were
located by their quoted wording and corrected: the counts to the measured 30 and 32, and the M16
paragraph to record that the temporal rows and the `ltemporal_dual` retirement are on this branch
and that the completeness gap is closed. The two owed items are recorded under a new
`## Owed by the views tier` section of the architecture record, each with the measurement that
blocks it. Confirm the record targets exist before
editing: `records/proof-mode.md` lines 497-503 and `records/proof-mode-architecture.md` lines
71-72 were both re-read at plan time against `ac1487ffa`. If either paragraph has moved or been
corrected in the meantime, locate it by its quoted wording rather than by line number, and record
the deviation if it is already correct.

**Files to modify**:
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` - `#print axioms` assertions
- `docs/user-guide/formula-views.md` - new views guide page
- `docs/user-guide/README.md` - index entry for the new page
- `docs/user-guide/derivation-proof-mode.md` - cross-link to the new page
- `records/proof-mode.md` - M16 current-state correction
- `records/proof-mode-architecture.md` - operator counts; the two owed items
- `FormalSystem/Tactic/README.md` - `Last verified` refresh
- `typst/generated/status.typ` - regenerated figures if any Lean line count moved

**Verification**:
- Scoped, in-dispatch obligation: `bash .claude/scripts/verify-touched.sh Tests/BimodalTest/Syntax/FormulaViewsTest.lean docs/user-guide/formula-views.md docs/user-guide/README.md docs/user-guide/derivation-proof-mode.md records/proof-mode.md records/proof-mode-architecture.md FormalSystem/Tactic/README.md typst/generated/status.typ`
  exits 0, with this phase's own touched paths given explicitly rather than derived.
- Unmappable-criterion rung: neither narrowing invocation reaches this repository's Lean project
  gates (`.claude-extensions.json` declares no `verification_scope.project_gates`), so the
  implementer additionally runs `bash scripts/verify-all.sh` directly and reads it PER CHECK
  against the baseline recorded below, never by its single exit code.
- Per-check criteria against the `ac1487ffa` baseline measured at plan time:
  - `check-module-invariants.sh`: PASS (measured PASS at `ac1487ffa`).
  - `check-copyright-headers.sh --strict`: PASS (measured PASS).
  - `check-header-attribution.sh --strict`: PASS (measured PASS).
  - `check-metalogic-cycles.sh`: PASS (measured PASS).
  - `typst-sync-check.sh`: PASS (`--counts-only` measured PASS; the full invocation additionally
    runs a build-backed `#print axioms` step).
  - `check-proof-mode-error-coverage.sh`: PASS (measured PASS; its `SITE_DIR` is
    `FormalSystem/Automation/ProofMode` and excludes `FormalSystem/Tactic/` by name, so this
    task's new diagnostic sites are out of its scope).
  - `check-paper-definitions.sh`, `mk_all --lib FormalSystem --check`, `lint-style`,
    `library-index.sh --check`: PASS.
  - `readme-lint.sh`: **baseline-relative.** Measured at `ac1487ffa`:
    `bash scripts/readme-lint.sh FormalSystem BimodalTools` exits 1 with 9 new stale dates and 0
    new missing dates. The 9 are `FormalSystem/Metalogic/Conservativity/README.md`,
    `FormalSystem/Metalogic/Conservativity/Star/README.md`,
    `FormalSystem/Metalogic/Expressiveness/README.md`,
    `FormalSystem/Metalogic/Expressiveness/SeparationZ/README.md`,
    `FormalSystem/Metalogic/SoundnessLemmas/README.md`,
    `FormalSystem/Metalogic/WeakCanonical/README.md`, `FormalSystem/NomicLanguage/README.md`,
    `FormalSystem/SourceLanguage/README.md`, and `FormalSystem/Tactic/README.md`. Criterion: the
    new-stale set is a SUBSET of those 9 and does not contain
    `FormalSystem/Tactic/README.md`, `FormalSystem/Theorems/README.md`, nor any path this task
    touched — expected count 8. A larger set, or any new path, is a regression this task caused.
  - `check-evidence-probes.sh`: PASS. Measured GREEN at `ac1487ffa`
    (`PASS all 68 wired probe(s) compile`, with `bi-lasso-decision-layer/spike-untl-unfolding-and-fwd-obstruction`
    reporting its declared SKIP). Because the gate IS green at the starting commit, the absolute
    criterion is correct here: it must still report PASS over all 68 probes.
    `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` is the only probe this task can
    affect, and Phases 1, 2 and 5 each compile it individually, so a failure naming any other
    probe is a signal to investigate the shared build state rather than this task's edits. The
    run is slow (between 180s and 900s under the shared build lock); budget for it rather than
    truncating it.
- Deferral: under `/orchestrate`, the complete agent-system gate set
  (`bash .claude/scripts/verify-deploy.sh`) is DEFERRED to the once-per-invocation orchestration
  close (`context/contracts/batch-gate-stage.md`), not independently run in this dispatch. It is
  owed and never forgiven.

**Measured at phase end.** `scripts/verify-all.sh` read PER CHECK: 9 of 12 PASS outright, plus
`library-index.sh --check` and `typst-sync-check.sh` PASS after this phase's own repairs, and:

- `readme-lint.sh`: **criterion MET.** 8 new-stale rows, every one inside the recorded 9-row
  baseline, with `FormalSystem/Tactic/README.md` absent (stamp refreshed), `Theorems/README.md`
  absent, and no path this task touched. The expected count was 8.
- `check-paper-definitions.sh`: **FAIL, and the plan's `PASS` baseline for it is stale.** It
  compares `docs/reference/paper-definitions-of-record.md` against a `.tex` source OUTSIDE this
  repository (`~/Philosophy/Papers/PossibleWorlds/JPL/possible_worlds.tex`); 24 definitions
  drifted, carrying explicit `NEW CHANGE:` comments in the live text. This task touches no `.tex`
  and no paper record, so this check is read baseline-relative, not as a regression.
- `check-evidence-probes.sh`: PASS over all 68 wired probes — the absolute criterion holds.
- `check-module-invariants.sh`: PASS, 57 PASS / 0 FAIL, on the BARE invocation. **The per-phase
  check used throughout Phases 1-6 was `--emit-inventory --check`, which runs only the inventory
  check**, so C5, C20 and C23 were never exercised at any phase end. Three regressions this task
  caused survived six green full builds and surfaced only here: C23 (two `Uppercase_x` names), C5
  (three markdown citations of `FormalSystem.ProofSystem.DerivationTree`, a DECLARATION that C5
  reads as a module path), and C20 (24 `Syntax/Formula.lean:NNN` citations across 10 files, broken
  by inserting 33 theorems into a heavily cited file). All repaired; see `## Plan Deviations` in
  the summary and the task's `issues.jsonl`.

Scoped discharge: `verify-touched.sh --task-dir ... <7 paths>` reported 84 passed / 4 NEW failed,
all four environmental (`specs/archive/**` `.gitkeep` placeholders; an agent-system library gap;
two suites aborting on absent `agent-system/extensions/core/**` paths, matching the dispatch's own
stale-`core` notice). The full agent-system set stays deferred to the batch close.

## Lean Challenge Statements

```lean
import FormalSystem.Syntax.Formula
import FormalSystem.PlusLanguage.Formula

namespace FormalSystem.Syntax.Formula

theorem diamond_expand (A : Formula) : A.diamond = A.neg.box.neg := sorry
theorem next_expand (A : Formula) : A.next = Formula.untl Formula.bot A := sorry
theorem prev_expand (A : Formula) : A.prev = Formula.snce Formula.bot A := sorry
theorem after_expand (A B : Formula) : A.after B = Formula.untl A.neg (A.and B) := sorry
theorem neg_expand (A : Formula) : A.neg = sig% Sig.neg A := sorry
theorem top_expand : Formula.top = sig% Sig.top := sorry
theorem and_expand (A B : Formula) : A.and B = sig% Sig.and A B := sorry
theorem or_expand (A B : Formula) : A.or B = sig% Sig.or A B := sorry
theorem someFuture_expand (A : Formula) : A.someFuture = sig% Sig.someFuture A := sorry
theorem allFuture_expand (A : Formula) : A.allFuture = sig% Sig.allFuture A := sorry
theorem somePast_expand (A : Formula) : A.somePast = sig% Sig.somePast A := sorry
theorem allPast_expand (A : Formula) : A.allPast = sig% Sig.allPast A := sorry
theorem kPlus_expand (A : Formula) : A.kPlus = sig% Sig.kPlus A := sorry
theorem kMinus_expand (A : Formula) : A.kMinus = sig% Sig.kMinus A := sorry
theorem always_expand (A : Formula) : A.always = sig% Sig.always A := sorry
theorem sometimes_expand (A : Formula) : A.sometimes = sig% Sig.sometimes A := sorry
theorem weakFuture_expand (A : Formula) : A.weakFuture = A.and A.allFuture := sorry
theorem weakPast_expand (A : Formula) : A.weakPast = A.and A.allPast := sorry
theorem co_expand (A : Formula) :
    A.co = (Formula.always (A.allPast.imp A.allPast.someFuture)).imp
      (A.allPast.imp A.allFuture) := sorry

end FormalSystem.Syntax.Formula

namespace FormalSystem.PlusLanguage.PlusFormula

open FormalSystem.PlusLanguage (PlusFormula)

theorem diamond_expand (A : PlusFormula) : A.diamond = A.neg.box.neg := sorry
theorem dstab_expand (A : PlusFormula) : A.dstab = A.neg.stab.neg := sorry
theorem next_expand (A : PlusFormula) : A.next = PlusFormula.untl PlusFormula.bot A := sorry
theorem prev_expand (A : PlusFormula) : A.prev = PlusFormula.snce PlusFormula.bot A := sorry
theorem after_expand (A B : PlusFormula) :
    A.after B = PlusFormula.untl A.neg (A.and B) := sorry
theorem neg_expand (A : PlusFormula) : A.neg = sig% FormalSystem.Syntax.Sig.neg A := sorry
theorem top_expand : PlusFormula.top = sig% FormalSystem.Syntax.Sig.top := sorry
theorem and_expand (A B : PlusFormula) :
    A.and B = sig% FormalSystem.Syntax.Sig.and A B := sorry
theorem or_expand (A B : PlusFormula) :
    A.or B = sig% FormalSystem.Syntax.Sig.or A B := sorry
theorem iff_expand (A B : PlusFormula) : A.iff B = (A.imp B).and (B.imp A) := sorry
theorem someFuture_expand (A : PlusFormula) :
    A.someFuture = sig% FormalSystem.Syntax.Sig.someFuture A := sorry
theorem allFuture_expand (A : PlusFormula) :
    A.allFuture = sig% FormalSystem.Syntax.Sig.allFuture A := sorry
theorem somePast_expand (A : PlusFormula) :
    A.somePast = sig% FormalSystem.Syntax.Sig.somePast A := sorry
theorem allPast_expand (A : PlusFormula) :
    A.allPast = sig% FormalSystem.Syntax.Sig.allPast A := sorry
theorem kPlus_expand (A : PlusFormula) :
    A.kPlus = sig% FormalSystem.Syntax.Sig.kPlus A := sorry
theorem kMinus_expand (A : PlusFormula) :
    A.kMinus = sig% FormalSystem.Syntax.Sig.kMinus A := sorry
theorem always_expand (A : PlusFormula) :
    A.always = sig% FormalSystem.Syntax.Sig.always A := sorry
theorem sometimes_expand (A : PlusFormula) :
    A.sometimes = sig% FormalSystem.Syntax.Sig.sometimes A := sorry
theorem Will_expand (A : PlusFormula) : A.Will = PlusFormula.stab A.allFuture := sorry
theorem will_expand (A : PlusFormula) : A.will = PlusFormula.stab A.someFuture := sorry
theorem Could_expand (A : PlusFormula) : A.Could = PlusFormula.dstab A.allFuture := sorry
theorem could_expand (A : PlusFormula) : A.could = PlusFormula.dstab A.someFuture := sorry

end FormalSystem.PlusLanguage.PlusFormula
```

The `Formula`-side `iff_expand` is built in Phase 3 under the same pinned statement shape as its
`PlusFormula` counterpart above; it is not declared in this block because
`FormalSystem.Syntax.Formula.iff` does not exist at the starting commit, so the declaration could
not type-check in a module snapshotted against `ac1487ffa`. See `## Decisions`.

## Testing & Validation

- [ ] Every row of the registry folds and unfolds on a views-only goal, one test per row per
      direction (Phases 3 and 4).
- [ ] `#print axioms` on a theorem proved by `lunfold`/`lfold` alone reports "does not depend on
      any axioms" (Phase 7).
- [ ] A `#guard_msgs` negative test asserts `register_lview_sig`'s wrong-shape message and
      `applyView`'s `unknown formula view` message (Phase 2).
- [ ] An occurrence-selected unfold leaves the unselected occurrence untouched, at the goal and at
      a named hypothesis (Phase 5).
- [ ] The three agreement `run_elab` checks elaborate without error (Phase 6).
- [ ] `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` compiles after Phases 1, 2 and 5.
- [ ] `bash scripts/verify-all.sh`, read per check against the `ac1487ffa` baseline recorded in
      Phase 7.

## Artifacts & Outputs

- `specs/969_proof_mode_views_tier/plans/01_views-tier-completion.md` (this plan)
- `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` (new views-only test module)
- `docs/user-guide/formula-views.md` (new guide page)
- Approximately 42 new `T.<op>_expand` theorems across `FormalSystem/Syntax/Formula.lean` and
  `FormalSystem/PlusLanguage/Formula.lean`
- A `register_lview_sig` command and an occurrence clause on `lunfold`/`lfold` in
  `FormalSystem/Tactic/FormulaViews.lean`
- `specs/969_proof_mode_views_tier/summaries/01_views-tier-completion-summary.md` (at completion)

## Rollback/Contingency

Every phase is a single commit touching a small, declared file set, so reverting one phase is
`git revert` of that commit. No phase changes a proof's content; the heaviest single change is
Phase 1's deletion of `ModalS5.iff`, whose three use sites are in the same file.

If the working tree must be reverted before a commit, that is a genuine rollback: take a snapshot
first via `context/contracts/recovery.md`'s rollback rung (`bash .claude/scripts/git-snapshot.sh 969`,
with its out-of-scope override flag only if the revert must reach beyond this task's
`file_scope`), then run the destructive command. Do not emit that invocation as a routine
start-of-phase checkpoint; for an ordinary defensive checkpoint before risky work use
`git-snapshot.sh --no-revert`, which is durable without reverting the tree.

Two contingency branches are already decided rather than left open. If Phase 1's `sig% Sig.iff`
route fails to elaborate at either formula type, fall back to a literal `iff` body matching the
six sibling languages (`(φ.imp ψ).and (ψ.imp φ)`) and drop `Sig.iff`: `register_lview_sig` resolves
`T.iff_expand` per type and does not require the operator to be in `Sig`, so no later phase
depends on the signature route. If Phase 5's occurrence clause cannot be threaded without changing
`applyView`'s behaviour in the no-clause case, close Phase 5 `[COMPLETED WITH EXCLUSIONS]` with a
`#### Reasoned Exclusions` record citing the measurement, and record the positional form as owed
alongside the named-label form in Phase 7.
