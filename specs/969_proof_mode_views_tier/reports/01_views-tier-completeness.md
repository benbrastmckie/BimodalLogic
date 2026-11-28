# Research Report: Task #969

**Task**: 969 - proof_mode_views_tier
**Started**: 2026-11-28T10:35:00Z
**Completed**: 2026-11-28T11:10:00Z
**Effort**: medium (one plan, one implementation phase group; no Mathlib search required)
**Dependencies**: None hard. Sequencing: `proof_mode_split_shared_test_and_guide_files` (status `completed`), `proof_mode_views_report_swallowed_view_error` (status `completed`), `connective_signature_layer_shared_primitives` (merged — `FormalSystem/Syntax/Connectives.lean` and the `sig%` elaborator are on the branch).
**Sources/Inputs**:
- Codebase: `FormalSystem/Tactic/{FormulaViews,TemporalFormulaViews,FormulaSyntax,FormulaPositions}.lean`, `FormalSystem/Syntax/{Formula,Connectives,ConnectivesElab}.lean`, `FormalSystem/PlusLanguage/{Formula,TemporalViews}.lean`, `FormalSystem/Automation/ProofMode/{Rewriting,Simplification,Temporal}.lean`, `FormalSystem/Theorems/ModalS5.lean`
- Records: `records/proof-mode.md` (M16), `records/proof-mode-architecture.md`
- Gates/tests: `Tests/BimodalTest/Automation/ProofMode/{BooleanTest,TemporalTest,AxiomAuditTest,ModalBooleanTest}.lean`, `Tests/BimodalTest/Syntax/FormulaSyntaxTest.lean`, `scripts/check-proof-mode-error-coverage.sh`, `scripts/proof-mode-error-coverage-manifest.txt`, `scripts/verify-all.sh`, `scripts/readme-lint.sh`
- Tooling: five compiled probes run with `lake env lean` against the project's own oleans (built 2026-11-28 00:34). No rate-limited Mathlib search tool was used or needed — every question was project-local metaprogramming, so evidence of record is **compiled**, the strongest tier, not an LSP index lookup.
**Artifacts**: - `specs/969_proof_mode_views_tier/reports/01_views-tier-completeness.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The tier already exists and is correctly placed.** `FormalSystem/Tactic/FormulaViews.lean`
  holds the `View` registry, the `register_lview` command, `viewHead?`, and the `lunfold`/`lfold`
  pair, guarded by `assert_not_exists FormalSystem.ProofSystem.DerivationTree
  FormalSystem.PlusLanguage.PlusDerivationTree` — the layer condition is already mechanically
  enforced, not merely documented.
- **Three of the task description's framing claims are stale and must not drive the plan.** The
  temporal contribution *has* merged (`a7be7db65`), so its twenty rows and the retirement of
  `ltemporal_dual` are already on the branch; `lrewrite`'s "equality handler" is now a *refusal*
  (`Rewriting.lean:348`) that already delegates to `lunfold`/`lfold`; `lsimp`
  (`Simplification.lean`) mentions views nowhere. `records/proof-mode-architecture.md`'s
  `## Open decisions` section reads `None.`, so "open decision 1" no longer exists — the
  `lunfold`/`lfold` pair is the settled choice.
- **The only substantial work left is completeness, and it was measured, not estimated.** 27
  rows are registered today; **32 rows are missing**, and a compiled probe registered all 32 and
  exercised fold *and* unfold on each (64 examples) with **zero errors** and no change to
  `View`, `register_lview`, or `applyView`.
- **One genuine blocker**: the TM biconditional. `FormalSystem.Syntax.Formula.iff` is declared in
  `FormalSystem/Theorems/ModalS5.lean`, which imports `FormalSystem.ProofSystem.Derivation`, so
  it is *not in the views tier's import closure* and no `↔` row for `Formula` can exist at layer
  0/1. `PlusFormula.iff` is at layer 0 and registers fine (measured).
- **The DONE WHEN axiom check already yields the strongest possible result.** On a views-only
  goal (a non-derivation goal such as `p A.neg`), `#print axioms` reports *"does not depend on
  any axioms"* — not even `propext`. The existing `[propext]` rows in `AxiomAuditTest.lean` carry
  that axiom from the surrounding `DerivationTree`, so the views-only test file must sit outside
  the derivation test tree to realise the stronger claim.
- **Recommended approach**: file the 32 rows as `T.<op>_expand` `rfl` theorems beside the
  syntax; add one `register_lview_sig <op>` line per operator (prototyped and measured working)
  so each row is registered once over the signature; relocate `Formula.iff` to
  `FormalSystem/Syntax/Formula.lean` with a new `Sig.iff`; derive
  `FormulaPositions.positionNames`/`viewOperators` from the table using measured per-argument
  linearity; add `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` and a views guide page.

## Context & Scope

Researched: what the views tier is on the current working branch
(`dev/m7-ladder-continuation`), which of the four deliverables are already satisfied, the exact
completeness gap against "every defined operator in TM and TM⁺", and whether each remaining item
is mechanically reachable at layer 0/1.

Constraints honoured: no `lean_diagnostic_messages`, no `lean_file_outline`. No file was edited —
every measurement ran against scratch modules under the session scratchpad. The concurrent
sibling (task 1001, `implement`) touches only cost-baseline data, docs, scripts and
`typst/generated/`; it shares no path with anything named here.

## Findings

### Codebase Patterns

**The registry, as it stands.** `View` is `⟨name, formulaType, equation⟩`. `coreViews` holds 7
built-in rows; `register_lview` appends to a `SimplePersistentEnvExtension`; `allViews` is their
concatenation. `applyView` filters rows by name, then tries `rewriteLocalDecl`/`rewriteTarget`
per row, restoring state between attempts, and classifies the failure through `patternOccurs`
(the `proof_mode_views_report_swallowed_view_error` correction, commit `81c1a0e99`).

**Rows registered today — 27.**

| Source | Rows |
|---|---|
| `FormulaViews.lean` `coreViews` | `diamond`, `next`, `prev` at `Formula`; `diamond`, `dstab`, `next`, `prev` at `PlusFormula` (7) |
| `TemporalFormulaViews.lean` | `release`, `trigger`, `weakUntil`, `weakSince`, `strongRelease`, `strongTrigger`, `before`, `inclusiveUntil`, `inclusiveSince`, `after` — at both `Formula` and `PlusFormula` (20) |

**Measured defined-operator inventory** (probe: enumerate every non-constructor `defnInfo` in
namespace `T` whose type is a telescope of explicit `T` arguments returning `T`, then ask
`viewHead? <short> T`):

| Formula type | Shape-matched declarations | Rows present | Rows missing |
|---|---|---|---|
| `FormalSystem.Syntax.Formula` | 29 | 13 | 16 |
| `FormalSystem.PlusLanguage.PlusFormula` | 32 | 14 | 18 |

`reflectTime` matches the shape but is a structural AST map, not a connective, and must *not* get
a row — which leaves **15 missing at `Formula`** and **17 at `PlusFormula`**, 32 in total:

- Signature-backed, both languages (12 each): `neg`, `top`, `and`, `or`, `someFuture`,
  `allFuture`, `somePast`, `allPast`, `kPlus`, `kMinus`, `always`, `sometimes`
- `Formula` only, not in `Sig`: `weakFuture`, `weakPast`, `co`
- `PlusFormula` only, not in `Sig`: `iff`, `Will`, `will`, `Could`, `could`

Excluding `reflectTime` and the two inclusive forms gives **26** for `Formula`, matching the
architecture record's figure exactly. The record's companion figure of **22** for `PlusFormula`
is low: the same exclusion gives **29** (the record predates `Will`/`will`/`Could`/`could`,
`iff` and `after`). Report the measured number, not the recorded one.

**Argument linearity, measured at one layer** (needed for deliverable 3 — see below). Counting
occurrences of each binder in the one-layer body of `T.<op>`:

- *Linear* (every argument once): `neg`, `top`, `and`, `or`, `diamond`, `someFuture`,
  `allFuture`, `somePast`, `allPast`, `kPlus`, `kMinus`, `next`, `prev`, `sometimes`, `release`,
  `trigger`; plus at `PlusFormula` `dstab`, `Will`, `will`, `Could`, `could`.
- *Repeated*: `always` (3), `weakUntil` (1,2), `weakSince` (1,2), `strongRelease` (1,2),
  `strongTrigger` (1,2), `before` (2,1), `after` (2,1), `inclusiveUntil` (2,2),
  `inclusiveSince` (2,2), `weakFuture` (2), `weakPast` (2), `co` (4), `iff` (2,2).

`sometimes` is linear *at one layer* (`neg (always (neg φ))`) even though `always` is not — which
is the right granularity, because a view row is exactly a one-layer equation.

**The operator-matching divergence deliverable 3 names is real and measurable.**
`FormalSystem/Tactic/FormulaPositions.lean` carries two hand-written tables —
`positionNames` (a `match` over 16 operators) and `viewOperators` (an `Array Name` of 14) —
with no reference whatsoever to the views registry. `operatorArgs?`
(`FormalSystem/Tactic/FormulaSyntax.lean:109`) is a third, independent mechanism: it probes
`Sig.<op>` / `Has<Op>.<op>` and falls back to the per-type constant. Cross-tabulated:

- In `positionNames`, primitive, no view possible: `imp`, `box`, `stab`, `untl`, `snce`.
- In both: `and`, `or`, `neg`, `diamond`, `dstab`, `allFuture`, `allPast`, `someFuture`,
  `somePast`, `next`, `prev` — but 7 of these have **no view row today**, so a tactic reads them
  as operators while `lunfold` cannot touch them. That is precisely the disagreement the
  deliverable exists to remove, and the 32 new rows remove it.
- In the registry but not `positionNames`: `release`, `trigger`, `weakUntil`, `weakSince`,
  `strongRelease`, `strongTrigger`, `before`, `inclusiveUntil`, `inclusiveSince`, `after`. For
  all but `release`/`trigger` the omission is *correct* and already argued in-source ("An
  unregistered wrapper may repeat its arguments") — and the linearity measurement above is the
  mechanical form of that argument. `release` and `trigger` are linear and could supply
  positions.
- Linear, view-eligible, and absent from `positionNames`: `kPlus`, `kMinus`, `sometimes`,
  `release`, `trigger` (both languages) and `Will`, `will`, `Could`, `could` (`PlusFormula`).

So the table can supply `viewOperators` (= rows whose every argument occurs exactly once) and the
*arity* of each position, but it cannot supply the public position **labels** (`negBody`,
`untilGuard`, `futureEvent`, …): those are chosen names and need a per-row field or a naming
convention.

**Positional application is missing from the tactics.** `lunfold`/`lfold` syntax is
`"lunfold " ident (ppSpace &"at" ppSpace ident)?` — goal or named hypothesis only, head
occurrence only. Deliverable 1 asks additionally for "at a named position". Measured:
`Lean.Elab.Tactic.rewriteTarget` and `rewriteLocalDecl` each take an `optParam
Meta.Rewrite.Config`, and an occurrence-selected rewrite of a view equation
(`rewrite (occs := .pos [1]) [...]`) compiles on a views-only goal with **no derivation
certificate**. `applyView` already calls exactly those two functions, so threading a config
through is a one-parameter change. `lrewrite`'s named-path form (`(path := [boxBody])`) routes
through `pathCertificate`, which is derivation-tier congruence and must *not* be imported here;
the views tier needs only `occs`, or `selectOccurrence` from `FormulaPositions` (layer 0)
followed by an index.

**Filing of the expansion lemmas is currently inconsistent.** Deliverable 2 requires each
equation "filed with the syntax of the operator they expand". The 20 temporal rows comply:
their `*_expand` theorems live in `FormalSystem/PlusLanguage/TemporalViews.lean` beside the
defs, with only the `register_lview` lines in the tactic module. The 7 core rows do **not**:
`TM.diamond_eq`, `TMPlus.dstab_eq` and friends are `private theorem`s inline in
`FormulaViews.lean`. Note also that `Formula.inclusiveUntil`/`inclusiveSince` and all nine
`Formula.*_expand` theorems are declared inside a `FormalSystem/PlusLanguage/` module — a
filing oddity worth correcting while the tier is being completed, though it is not a layer
violation (`FormalSystem.PlusLanguage.TemporalViews` imports only `PlusLanguage.Formula`).

Note the hard direction constraint: `register_lview` is *defined* in `FormalSystem/Tactic/
FormulaViews.lean`, which sits above `FormalSystem/Syntax/Formula.lean`. The expansion theorems
can be filed with the syntax; the registration lines cannot. That split is already the pattern.

### External Resources

No Mathlib declaration is involved. The only non-project API used is Lean core:
`Lean.Elab.Tactic.{rewriteTarget,rewriteLocalDecl}`, `Lean.Meta.Rewrite.Config` (verified by
`#check`), `Lean.Meta.kabstract`, and `SimplePersistentEnvExtension`. The project's own
`sig%` term elaborator (`FormalSystem/Syntax/ConnectivesElab.lean`) is the key reusable piece:
it emits exactly the one-layer body a view equation must state, so `theorem T.op_expand (A …) :
T.op A … = sig% Sig.op A … := rfl` is the uniform statement shape.

### Recommendations

- **Land the 32 missing rows as `T.<op>_expand` `rfl` theorems filed with the syntax, registered
  from the views modules; no change to `View`, `register_lview`, `applyView` or `patternOccurs`
  is required.** `[VERIFIED: PASS — scratch module importing
  `FormalSystem.Tactic.TemporalFormulaViews`, run with `lake env lean`: 32 `register_lview`
  calls (15 at `Formula`, 17 at `PlusFormula`), bodies generated by `sig%` where the operator is
  in `Sig` and stated literally where it is not (`co`, `weakFuture`, `weakPast`, `iff`,
  `Will`/`will`/`Could`/`could`), then 64 `lunfold`/`lfold` round-trip examples — one per row per
  direction — on views-only goals `p : Formula → Prop` / `q : PlusFormula → Prop`. Exit status 0,
  zero diagnostics.]`

- **Register each row once over the signature with a `register_lview_sig <op>` command that
  resolves `T.<op>_expand` at each formula type, rather than one `register_lview` line per
  language.** This is the ORDER clause's "registered once over the signature and not once per
  language" read compatibly with deliverable 2: the *registration* is one line, the *equations*
  stay filed with their syntax. `[VERIFIED: PASS — 23-line prototype `register_lview_sig`
  (`syntax … ident : command` + `elab_rules` iterating `[``Formula, ``PlusFormula]`, skipping a
  type with no `_expand` declaration, delegating to `register_lview` via `elabCommand`, and
  throwing `no `_expand` equation for view {op} at any formula type` when none is found): three
  operators (`neg`, `and`, `sometimes`) registered at both types from three lines, seven
  `lunfold` examples green, and the negative path pinned by `#guard_msgs`. Exit status 0.]`
  Landing this requires renaming the 7 core equations from `TM.diamond_eq`/`TMPlus.dstab_eq`
  to the uniform `Formula.diamond_expand`/`PlusFormula.dstab_expand` scheme the other 20 already
  use.

- **Relocate `Formula.iff` from `FormalSystem/Theorems/ModalS5.lean` into
  `FormalSystem/Syntax/Formula.lean`, stated as `sig% Sig.iff A B` against a new
  `Sig.iff (φ ψ : L) : L := and (HasImp.imp φ ψ) (HasImp.imp ψ φ)` in
  `FormalSystem/Syntax/Connectives.lean`, and restate `PlusFormula.iff` through the same
  signature operator.** Without the relocation the DONE WHEN's `↔` cannot be satisfied at
  `Formula`. `[VERIFIED: FAIL — the gate is `register_lview`'s own import closure: a probe
  importing `FormalSystem.Tactic.TemporalFormulaViews` finds no `FormalSystem.Syntax.Formula.iff`
  at all (it is absent from the measured 29-declaration `Formula` inventory, while
  `PlusFormula.iff` is present in the 32), because `ModalS5.lean` imports
  `FormalSystem.ProofSystem.Derivation` and the views tier's `assert_not_exists
  FormalSystem.ProofSystem.DerivationTree` forbids reaching it. Revised to: do not attempt an
  `iff` row at `Formula` in place; make the relocation its own early plan phase, verify with the
  same `register_lview` + `lunfold`/`lfold` probe afterwards, and treat the relocation as the
  precondition for the `↔` half of the DONE WHEN. `PlusFormula.iff` registers and round-trips
  today — measured in the 32-row probe — so only the TM side is gated.]`

- **Derive `FormulaPositions.viewOperators` and the eligibility half of `positionNames` from the
  view table, keyed on measured per-argument linearity, keeping the public position labels as
  table data.** A row supplies occurrence positions iff every argument of its equation occurs
  exactly once in the expansion; that predicate reproduces the in-source rationale
  ("An unregistered wrapper may repeat its arguments") mechanically instead of by hand.
  `[VERIFIED: PASS — linearity probe over the one-layer body of each `T.<op>`: the 16 linear
  `Formula` operators and 21 linear `PlusFormula` operators listed under *Argument linearity*
  above, against 13 repeated ones. Every operator currently in `positionNames` that is not a
  primitive constructor is in the linear set, and every registry row `positionChildren` refuses
  is in the repeated set except `release`/`trigger`, which are linear and eligible — so the
  derived predicate is a strict superset of today's hand table, never a reduction.]`

- **Add the positional form to `lunfold`/`lfold` by threading a `Meta.Rewrite.Config` (an
  `(occs := …)` argument) through `applyView`, not by importing `lrewrite`'s path certificate.**
  `[VERIFIED: PASS — `#check` confirms `rewriteTarget : Syntax → Bool → optParam
  Meta.Rewrite.Config { } → TacticM Unit` and the same for `rewriteLocalDecl`; an
  occurrence-selected rewrite of a view equation (`rewrite (occs := .pos [1]) [show A.diamond =
  A.neg.box.neg from rfl]`) compiles on a views-only goal with the second occurrence left
  untouched. Exit status 0.]`

- **Put the views-only tests in `Tests/BimodalTest/Syntax/FormulaViewsTest.lean`, beside the
  existing `FormulaSyntaxTest.lean`, importing only `FormalSystem.Tactic.TemporalFormulaViews`
  — not under `Tests/BimodalTest/Automation/ProofMode/`.** This is what makes the DONE WHEN's
  axiom check meaningful. `[VERIFIED: PASS — `#print axioms` on three theorems proved by
  `lunfold`/`lfold` alone on non-derivation goals reports *"does not depend on any axioms"* for
  each; the tactic implementation `FormalSystem.Tactic.FormulaViews.applyView` itself reports
  `[propext, Classical.choice, Quot.sound]`, which is Lean's own metaprogramming baseline and not
  an object-language axiom. For contrast, `AxiomAuditTest.lean`'s existing views rows sit at
  `[propext]` because their goal is a `DerivationTree`.]`

- **Write the views guide page as a top-level page (`docs/user-guide/formula-views.md`), linked
  from `docs/user-guide/README.md` and cross-linked from `derivation-proof-mode.md`, rather than
  as a tenth page under `docs/user-guide/proof-mode/`.** `derivation-proof-mode.md` already
  states that the pages it lists "document the derivation tier; the views tier's pair of tactics
  is shared by every family", and the architecture record places the tier below both the
  derivation and the semantic mode, so filing it inside the derivation guide's family sequence
  would contradict both. `[No compiled gate applicable]`

- **Give the views tier its own diagnostic-coverage record and fixtures.**
  `scripts/check-proof-mode-error-coverage.sh` pins `SITE_DIR = "FormalSystem/Automation/
  ProofMode"` and its header excludes `FormalSystem/Tactic/` **by name**, stating those sites
  "belong to separate coverage records". `FormulaViews.lean` has 8 `throwErrorAt` sites; only 2
  are pinned today (`view … does not match a formula in this location` and `view … failed to
  apply:` — both in `BooleanTest.lean`). The 6 unpinned ones are all in `registerLview`
  (`expected a formula equality`, `expected a concrete formula type`, `expected an equality of
  Formula or PlusFormula`, `a formula view cannot require proof premises`, `view already
  registered for {formulaType}`) plus `unknown formula view {name}` in `applyView`.
  `[No compiled gate applicable — the existing gate's own scope excludes these sites, so there is
  nothing to run them against until a record is created.]`

- **Update `records/proof-mode.md`'s M16 "Current state" paragraph and
  `records/proof-mode-architecture.md`'s `PlusFormula` operator count as part of this task.**
  The former asserts the twenty temporal rows "live only on that contribution's branch and are
  not on `main`", which the measured registry contradicts; the latter's "22" should be the
  measured 29. `[No compiled gate applicable]`

## Decisions

- **Treat the task description's COORDINATION paragraph as superseded by the tree.** All three
  named extractions are already done (`lrewrite`'s equality path is a refusal at
  `Rewriting.lean:348`; `Simplification.lean` has no view machinery; the 20 temporal rows and the
  retirement of `ltemporal_dual` are merged — `git grep ltemporal_dual` finds it only in records
  and review notes). The plan should record this rather than re-deriving it.
- **Treat "open decision 1" as settled, not open.** `records/proof-mode-architecture.md`'s
  `## Open decisions` section reads `None.`, and its tiers section already rejects one-tactic-
  per-view on count and on principle 6. The plan should not re-litigate the tactic names.
- **Scope "every defined operator" by the measured inventory, excluding `reflectTime`.** It is a
  structural recursion over the AST, not a connective; giving it a view row would be meaningless
  (and its own expansion is not a one-layer equation).
- **Do not add a row for a primitive constructor.** `imp`, `box`, `stab`, `untl`, `snce`, `bot`,
  `atom` have nothing to unfold; they appear in `positionNames` and must keep appearing there,
  which is why the unified table needs a primitive channel alongside the view rows rather than a
  single uniform list.
- **No sorry, no axiom, no deferral is involved anywhere in this task.** Every expansion lemma is
  `rfl` (measured: all 32 probe equations are `:= rfl`), so the zero-debt gate is satisfied by
  construction.

## Risks & Mitigations

- **Risk**: `lfold` ambiguity between overlapping expansions — `Formula.top`'s body
  `imp bot bot` also matches `neg`'s fold pattern `?A.imp bot` at `?A := bot`, and `and`'s
  expansion `(A.imp B.neg).neg` contains a `neg` application that `lfold neg` will also match.
  **Mitigation**: views are *named*, so the user selects the intended row; `occs` (recommended
  above) disambiguates position. The guide page should state this explicitly — it is a
  consequence of completeness, not a defect. Not a blocker: all 64 round-trips passed because
  each example names its view.
- **Risk**: adding 32 rows enlarges `allViews`, which `applyView` scans linearly per invocation
  and `patternOccurs` probes per candidate row. **Mitigation**: the scan is filtered by name
  first, and a name collides across at most 2 formula types, so the per-call cost is unchanged.
  `docs/development/proof-mode-cost-baseline.md` already records the views rows (55/33 and 89/46)
  and is owned by the concurrent sibling task 1001 — do not edit it from this task.
- **Risk**: relocating `Formula.iff` out of `FormalSystem/Theorems/ModalS5.lean` could break
  call sites. **Mitigation**: the declaration is `FormalSystem.Syntax.Formula.iff` already (it is
  declared into that namespace from `ModalS5.lean`), so a move is namespace-preserving and no
  call site changes; verify with `lake exe mk_all --lib FormalSystem --check` plus a scoped
  build. Add `Sig.iff` before the move so the body can be stated as `sig% Sig.iff A B`.
- **Risk**: `scripts/verify-all.sh` runs `check-copyright-headers.sh --strict` and
  `check-header-attribution.sh --strict` (checks 3 and 4 of 12) over `FormalSystem` and `Tests`.
  Every file touched needs its `Authors:` line maintained per
  `docs/development/LEAN_STYLE_GUIDE.md` §4, and `FormalSystem/PlusLanguage/TemporalViews.lean`
  and `FormalSystem/Tactic/TemporalFormulaViews.lean` currently name only Tanner Duve.
  **Mitigation**: treat header maintenance as an explicit plan step, not a cleanup.
- **Risk**: `FormalSystem/Tactic/README.md` carries a per-module line-count table (`FormulaViews.lean
  | 158`, `TemporalFormulaViews.lean | 46`) and `scripts/readme-lint.sh` enforces a
  "Last verified/updated" date stamp against `scripts/readme-date-baseline.txt`.
  **Mitigation**: update both the counts and the stamp in the same phase that edits the modules.
- **Risk**: a new module under `FormalSystem/` must be added to `FormalSystem.lean` or
  `lake exe mk_all --lib FormalSystem --check` (check 10) fails. **Mitigation**: both existing
  views modules are already listed (lines 767, 769); any new one goes in beside them. Prefer
  extending the two existing modules to adding a third.

## Tactic Survey Results

The "tactic" under investigation here is the project's own `lunfold`/`lfold` pair rather than a
Mathlib automation tactic, so the survey below reports the measured outcome of the pair (and of
the Lean core `rewrite` configuration it delegates to) against the goals this tier must close.
No `simp`/`omega`/`aesop`/`decide` candidate is applicable: every goal in this tier is closed by
a definitional `rfl` equation applied through `rewrite`.

| Goal | Tactic | Result | Premises/Config |
|------|--------|--------|-----------------|
| `p A.neg` from `p (A.imp Formula.bot)` (and the other 31 rows, both directions) | `lunfold <op>` / `lfold <op>` | success (64/64) | row equation `T.<op>_expand := rfl`, body from `sig%` |
| 0-ary row: `p Formula.top` ↔ `p (Formula.imp Formula.bot Formula.bot)` | `lunfold top` / `lfold top` | success | `register_lview` accepts an equation with no binders |
| Repeated-argument rows (`always` 3×, `co` 4×, `inclusiveUntil` 2×2, `iff` 2×2) | `lfold <op>` | success | non-linear RHS pattern handled by `kabstract`; no special config |
| Second occurrence left untouched in `p (A.diamond.imp B.diamond)` | `rewrite (occs := .pos [1])` | success | `Meta.Rewrite.Config`; confirms `applyView` can take a position |
| One registration line covering both formula types | `register_lview_sig <op>` (prototype) | success | resolves `T.<op>_expand` over `[Formula, PlusFormula]`; negative path `#guard_msgs`-pinned |
| `↔` row at `FormalSystem.Syntax.Formula` | `register_lview` | **fail** | `Formula.iff` is outside the tier's import closure (declared in `FormalSystem/Theorems/ModalS5.lean`) |
| Axiom profile of a views-only script | `#print axioms` | success — "does not depend on any axioms" | views-only goals (`p : Formula → Prop`), no derivation import |

## Context Extension Recommendations

- **Topic**: the views tier's own diagnostic-coverage record.
  **Gap**: `scripts/check-proof-mode-error-coverage.sh` deliberately excludes
  `FormalSystem/Tactic/` and `FormalSystem/Automation/Tactics/` and says they "belong to separate
  coverage records", but no such record exists for either tree, so 6 of
  `FormulaViews.lean`'s 8 diagnostic sites plus all 3 in `FormulaSyntax.lean` and all 6 in
  `FormulaPositions.lean` are unreviewed with no gate noticing.
  **Recommendation**: create `scripts/tactic-error-coverage-manifest.txt` with a companion
  checker (or parameterise the existing script's `SITE_DIR`), and record the decision in
  `.claude/context/project/lean4/`.

- **Topic**: the one-layer-linearity predicate as a reusable idea.
  **Gap**: nothing in `.claude/context/project/lean4/` describes "measure a defined operator's
  one-layer argument occurrence counts to decide whether it can be treated as a positional
  occurrence". It generalises beyond this task (it is the mechanical form of the pretty-printer-
  folding hazard `FormulaPositions.lean`'s docstring warns about).
  **Recommendation**: add
  `.claude/context/project/lean4/patterns/one-layer-operator-linearity.md` with the probe shape
  used here.

- **Topic**: stale-description detection at research time.
  **Gap**: three of this task's description claims were falsified by `git log` and a grep in
  under five minutes, but nothing in the research contract prompts an agent to check a
  COORDINATION / "has not merged" claim against the tree before building on it.
  **Recommendation**: add a short "verify merge-state claims first" step to the lean research
  flow, since a description that names an unmerged contribution is the common case in this
  repository's proof-mode records.

## Appendix

**Compiled probes run (all with `lake env lean`, cwd `/home/benjamin/Projects/BimodalLogic`, against oleans built 2026-11-28 00:34).** Sources are in
`/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/680f1cf8-862d-491c-b3c7-17cbfb77d093/scratchpad/views/`:

1. `Inventory.lean` — enumerates every non-constructor `defnInfo` in namespace `Formula` /
   `PlusFormula` whose type is `T → … → T` with all binders explicit, and reports
   `viewHead? <short> T` per row. Output: `29` / `13 covered` and `32` / `14 covered`.
2. `Probe.lean` — 32 `register_lview` calls plus 29 round-trip examples. Exit 0, no output.
3. `Probe2.lean` — the full both-directions matrix, 64 examples (32 rows × 2). Exit 0, no output.
4. `Axioms.lean` — `#print axioms` on three views-only theorems, on `Formula.always`, and on
   `applyView`.
5. `Linearity.lean` — per-argument occurrence counts in the one-layer body of each `T.<op>`.
6. `SigReg.lean` — the `register_lview_sig` prototype, three operators, seven examples, and one
   `#guard_msgs`-pinned negative path. Exit 0, no output.
7. `Occs.lean` — `#check` on `rewriteTarget` / `rewriteLocalDecl` / `Meta.Rewrite.Config` plus an
   `occs := .pos [1]` view rewrite.

**Searches used**: none of the rate-limited Mathlib tools (`lean_leansearch`, `lean_loogle`,
`lean_leanfinder`, `lean_state_search`, `lean_hammer_premise`) was called — the whole question is
project-local metaprogramming over this repository's own signature layer, so a Mathlib lemma
search would have returned nothing relevant. Evidence of record is compiled probe output, which
is strictly stronger than an LSP index lookup; the `lean-lsp` index state therefore never gated
any finding here.

**Key source anchors**:
- `FormalSystem/Tactic/FormulaViews.lean:17` — `assert_not_exists` layer guard
- `FormalSystem/Tactic/FormulaViews.lean:97` — `register_lview` command
- `FormalSystem/Tactic/FormulaViews.lean:118` — `applyView`
- `FormalSystem/Tactic/FormulaViews.lean:149,152` — `lunfold` / `lfold` syntax (no position arg)
- `FormalSystem/Tactic/FormulaSyntax.lean:109` — `operatorArgs?`
- `FormalSystem/Tactic/FormulaPositions.lean:42,62` — `positionNames`, `viewOperators`
- `FormalSystem/Syntax/ConnectivesElab.lean:95` — the `sig%` term elaborator
- `FormalSystem/Automation/ProofMode/Rewriting.lean:348` — `lrewrite`'s refusal of equalities
- `FormalSystem/Theorems/ModalS5.lean:462` — `Formula.iff`, out of the tier's reach
- `scripts/check-proof-mode-error-coverage.sh:114` — `SITE_DIR`, excluding `FormalSystem/Tactic/`
