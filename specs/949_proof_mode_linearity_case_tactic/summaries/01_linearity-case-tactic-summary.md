# Implementation Summary: Task #949

- **Task**: 949 - Proof mode: linearity case tactic
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T17:07:13Z
- **Completed**: 2026-11-29T17:49:00Z
- **Effort**: ~45 minutes
- **Dependencies**: 947 `proof_mode_reprove_perpetuity` (completed; verdict RE-PLAN, resolved by the recorded cycle-1 user decision)
- **Artifacts**: plans/01_linearity-case-tactic-plan.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A new derivation-tier tactic `llinearity cases d₁ d₂ as hTogether hFirst hSecond` opens the three
ordered cases linearity licenses, from a pair of same-direction eventualities (`Fφ`/`Fψ`,
`Pφ`/`Pψ`) or a pair of same-operator Until/Since facts, in both time directions and in both TM
and TM⁺. Eight pure derivation-producing rules sit behind it, four per system, in two new
Temporal-family modules. The three cases are presented in CN's disjunct order — both witnesses
together, the first witness earlier, the second witness earlier — in all four shapes and both
systems; TL's own disjunct order never reaches a user-visible surface.

Per the recorded cycle-1 user decision, the claimed benefit is **coverage** — giving the in-scope
rule set a route through paired `untl`/`snce` and eventuality facts (the gate's missing-rule items
5 and 6) — and **not** script brevity. Nothing in this implementation asserts or measures a
length improvement.

## What Changed

- `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` — new, 175 lines. Four TM rules:
  `futureLinearityCases`, `pastLinearityCases`, `untilLinearityCases`, `sinceLinearityCases`.
  Its module docstring is the home of the disjunct-order and association inventory of the four
  linearity sources.
- `FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean` — new, 155 lines. The four TM⁺
  mirrors, signatures aligned position for position with the TM module's.
- `FormalSystem/Automation/ProofMode/Temporal.lean` — the `llinearity cases` syntax, the
  `linearityEliminate` elaborator with its three helpers (`linearityShapes`, `linearityShape?`,
  `linearityCaseFormulas`, `linearityRule`), the dispatch arm, and a `## Commands` table row.
  597 -> 715 lines.
- `FormalSystem/Theorems/ProofMode.lean`, `FormalSystem.lean` — import wiring; the `mk_all` root
  regenerated.
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean` — eight order-asserting positive
  acceptance examples (four shapes x two systems) and three `@site`-tagged `#guard_msgs`
  negative fixtures. +189 lines.
- `scripts/proof-mode-error-coverage-manifest.txt` — three reviewed `COVERED` rows, one per new
  diagnostic site.
- `docs/user-guide/proof-mode/temporal.md` — a `## Linearity case analysis` section with two
  worked examples (both compiled verbatim before being written down) and a `## Scope commands`
  row.
- `FormalSystem/Theorems/ProofMode/README.md`, `FormalSystem/Automation/ProofMode/README.md` —
  new module rows with measured line counts, prose inventory paragraphs, and the extended
  `Temporal.lean` description.
- `README.md`, `FormalSystem/README.md`, `FormalSystem/Theorems/README.md`,
  `typst/generated/status.typ` — regenerated count surfaces.

### The eight rules

| Rule | TM carrier | TM⁺ carrier | Disjunct order / association of the carrier |
|---|---|---|---|
| `futureLinearityCases` | `LinearityDerived.tempLinearityLegacyAt` | `PlusAxiom.temp_linearity` | CN right-assoc / **TL** right-assoc |
| `pastLinearityCases` | `LinearityDerived.tempLinearityPastAt` | `PlusAxiom.temp_linearity_past` | CN right-assoc / CN right-assoc |
| `untilLinearityCases` | `Axiom.linear_until` | `PlusAxiom.linear_until` | CN right-assoc / CN right-assoc |
| `sinceLinearityCases` | `DerivedAxioms.linearSinceAt` | `PlusAxiom.linear_since` | CN **left**-assoc / CN **left**-assoc |

## Decisions

- **No permutation lemma was written.** The task description says the pure rule behind the
  eventuality form "must permute" TL's disjuncts. Measured: TM needs no permutation
  (`tempLinearityLegacy` and `tempLinearityPast` already carry CN's order), and TM⁺ needs none
  either — an elimination rule's premise list order is free, so `futureLinearityCases` names its
  premises in CN's order while its body matches `PlusAxiom.temp_linearity`'s TL-ordered first
  disjunct to `hSecond`, second to `hTogether` and third to `hFirst`. The description's actual
  requirement (TL's order never reaches the user) is met in full.
- **`Propositional.orElim` / `PlusRules.orElim` take their case premises AS object-language
  implications**, which is exactly the shape the rules' premises already have. `deductionTheorem`
  is therefore needed only to turn the inner `orElim` back into the implication the outer one
  wants — the `sometimesCases` shape exactly.
- **The Since rules' `orElim` nesting is mirrored** in both systems, because both Since carriers
  are left-associated. The caller's premise order is unaffected.
- **Each TM⁺ rule applies its own TM⁺ primitive** rather than transferring the TM rule through
  `ofTMSubst`: all four linearity schemata are primitive in TM⁺.
- **The shape probe order in the elaborator is load-bearing**: `someFuture`, `somePast`, then
  `untl`, `snce`. `Fφ` IS `U(⊤, φ)` definitionally (`FormalSystem/Syntax/Connectives.lean:149`),
  so an eventuality fact also matches `untl` with guard `⊤`; probing the eventuality operators
  first routes an eventuality pair to the eventuality rule while a genuine `U g e` falls through.
- **No "does not prove the current conclusion" guard** was added to the elaborator: the rule's
  conclusion IS the goal's formula by construction, so such a site would be unreachable and
  would need an `UNREACHABLE` manifest row for no gain. `goal.assign` directly, as
  `sometimesEliminate` does. Exactly three new diagnostic sites resulted, all reachable and all
  pinned.
- **The three negative fixtures live in `TemporalTest.lean`, not the shared `ErrorTest.lean`.**
  Tier-A credit is tag-keyed rather than file-keyed, which keeps this change off a shared file
  that three concurrent sibling records also touch.

## Plan Deviations

- **Phase 3, the `syntax` declaration: altered.** Both term positions are `term:max`, not the
  plan's default-precedence `colGt term`. Measured in isolation before editing: with two adjacent
  term positions at default precedence the parser reads `d₁ d₂` as the single application
  `d₁ d₂` and then reports `unexpected token 'as'; expected term`, so the plan's own declared
  surface syntax `llinearity cases d₁ d₂ as h h h` is unparseable as written. `term:max` delivers
  exactly that surface syntax, and a parenthesised compound fact still parses — both probed. This
  is a precedence annotation only: no change to the declared syntax, the elaborator, or any rule
  signature. Annotated inline on the plan's own checklist item.
- **Phase 6, file list: widened by two.** `FormalSystem/README.md` and
  `FormalSystem/Theorems/README.md` were also regenerated and staged. Neither is in the plan's
  phase-6 file list, but both carry generated count blocks that this task's two new files moved
  (`../FormalSystem.lean` 810 -> 812; `ProofMode.lean` 31 -> 33); leaving them stale would have
  reintroduced an `INV` failure this task itself caused.
- **Phase 6, one docstring reword.** A wrapped prose line in `PlusTemporalLinearity.lean` began
  with the word `axiom` at column 0, which the zero-debt census's `grep -rn '^axiom '` counted as
  an axiom declaration (reporting 15 against a baseline of 14). Reworded to "so each / schema is
  applied"; line count unchanged at 155, census back to 14.

## Verification

- Build: **Success**. Guarded full `lake build` exit 0, 3031 jobs, 0 errors; guarded
  `lake build BimodalTest` exit 0, 3121 jobs, 0 errors. `lakefile.toml:34` sets
  `defaultTargets = ["FormalSystem"]`, so the second invocation is required — a bare full
  `lake build` elaborates no acceptance test at all.
- `.olean` newer than source confirmed for every touched module, including the test module.
- Sorry count: **0** (`lean-sorry-census.sh` over all six resolved source roots;
  `check-module-invariants.sh` C3 reports a ZERO structural sorry inventory).
- Vacuous count: **0 introduced**. The naive single-line grep reports 2, both pre-existing in
  files this task never touched (`FormalSystem/Semantics/PointTransport.lean:215`,
  `FormalSystem/Examples/TemporalStructures.lean:495`); the count at the starting commit
  f144d174 is the same 2.
- Axiom count: **unchanged at 14**, equal to the starting commit. `check-module-invariants.sh`
  C2 reports all fifty pinned axiom sets matching baseline.
- `lean_verify` on all eight rule names: no `sorryAx`, no non-standard axiom. TM profile
  `[propext, Classical.choice, Quot.sound]`; TM⁺ profile `[propext, Quot.sound]` — both subsets
  of the permitted set.
- Diagnostic coverage: `check-proof-mode-error-coverage.sh` exit 0 — **173** in-scope sites
  (118 COVERED, 54 UNREACHABLE, 1 DYNAMIC), **uncovered 0**. That is the recorded baseline of
  170 plus exactly the 3 sites this task added, with the UNREACHABLE and DYNAMIC counts unmoved.
- Count freshness: `typst-sync-check.sh --counts-only` exit 0, `MISMATCH_COUNT=0`.
- Module invariants, read **per check** against the recorded baseline (exit 1, three failing
  groups at f144d174): `INV` **PASS** (baseline had two stale blocks; all seven registered
  blocks are now current); `C33` **PASS**; `C26` **PASS**; `C5` FAIL baseline-unchanged at
  exactly 4 unresolved paths, none in a touched file; `C16` FAIL baseline-unchanged on the
  other-lakefile-roots ceiling.
- Task-reference lint: exit 1 with exactly **1** unexempted occurrence
  (`BimodalLib/ProofMode/ModalBoolean/Base.lean:82`), identical to baseline, in a file this task
  did not touch.
- Plan compliance: `lean-plan-compliance-check.sh` reports `COMPLIANCE_CHECK: passed` — all four
  Challenge identifiers resolve.
- Tests: **Passed**. Eight positive acceptance examples elaborate, three `#guard_msgs` negative
  fixtures pin their messages exactly, and every pre-existing example in `TemporalTest.lean`
  still elaborates unchanged.
- Order-sensitivity, measured once: permuting the first and third branch bodies of the TM future
  example makes both fail with "the derivation does not prove the current object-language
  conclusion". Reverted; the measurement is recorded in the test file's section docstring.
- Files verified: Yes.
- **Full gate set deferred, not forgiven.** Under `/orchestrate`'s batch-gate deferral this
  dispatch ran the narrowing `verify-touched.sh --task-dir <this task> <six doc paths>` instead
  of the complete gate set. It did not in fact narrow — it fell back to the full 98-suite
  agent-system shell battery, exactly as the plan predicted (`suite_selection_select` returns the
  no-suite sentinel for every path in this plan). Result: 84 passed, 4 failed (all NEW), 10
  skipped. All four failures are agent-system infrastructure with zero overlap with this task's
  `modified_files`: `test-specs-artifact-corpus` (zero-length `.gitkeep` files under
  `specs/archive/`), `test-return-meta-status-vocabulary` (extension status vocabulary missing
  `assembled`, `consulted`), `test-lint-postflight-boundary` (`skill-meta/SKILL.md` and
  `commands/task.md` absent from the deployed tree — consistent with the dispatch's own STALE
  deploy-freshness notice for extension `core`), and `test-task-lookup-lib`. The complete gate
  set remains deferred to the once-per-invocation orchestration close.

## Impacts

- `llinearity cases` is available in the derivation proof mode for all four shapes in both
  systems, and the eight rules behind it are usable directly from
  `FormalSystem.Theorems.ProofMode` and `FormalSystem.PlusLanguage.ProofMode` without the tactic.
- `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean`'s docstring is now the single
  recorded home of the disjunct-order and association inventory of the four linearity sources —
  the thing a future reader of `tempLinearity` vs `tempLinearityLegacy` vs `linearSince` most
  needs and could not previously find in one place.
- `FormalSystem/Theorems/ProofMode.lean`'s import closure gains `LinearityDerived` through the
  two new modules. `Temporal.lean`'s own closure is unchanged, which is why the rules are filed
  separately.
- The proof-mode diagnostic manifest's `Temporal.lean` block grows from 30 to 33 rows; no
  pre-existing `(file, declaration, ordinal)` key moved, verified as a two-way set difference.

## Follow-ups

- `tempLinearityLegacy`'s name misleads: it is the CN-ordered declaration, not a superseded one.
  A rename is a separate record's business (it is cited from
  `FormalSystem/Metalogic/BXCanonical/Chronicle/` among others); each new rule's docstring states
  plainly which order each cited declaration carries instead.
- `scripts/check-module-invariants.sh`'s C38 `CANONICAL` file list is not extended to the two new
  modules. That script is not in this task's `file_scope`, and C38's enforced scope is a separate
  record's decision; the research measured via the `C38_FILES` override that both modules pass if
  it is ever extended.
- `BimodalTools/README.md` and `Tests/BimodalToolsTest/README.md` are left modified but unstaged
  in the working tree: `--emit-inventory` regenerates every registered block, and both were
  already stale at the starting commit and are outside this task's scope.
- The four `verify-touched.sh` suite failures above are all pre-existing agent-system
  infrastructure findings, three of them plausibly downstream of the deployed `.claude/` tree
  being stale for extension `core`. A redeploy would be the first thing to try.

## References

- `specs/949_proof_mode_linearity_case_tactic/plans/01_linearity-case-tactic-plan.md`
- `specs/949_proof_mode_linearity_case_tactic/reports/01_linearity-case-tactic-research.md`
- `specs/949_proof_mode_linearity_case_tactic/handoffs/` — one phase-end handoff per phase
- `docs/development/proof-mode-adequacy-perpetuity.md` — the RE-PLAN gate this record proceeds
  past on the recorded cycle-1 user decision
- `records/proof-mode-architecture.md`, `records/proof-mode.md` — the architecture and milestone
  filing
