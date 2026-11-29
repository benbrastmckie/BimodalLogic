# Research Report: Task #949

**Task**: 949 - Proof mode: linearity case tactic
**Started**: 2026-11-29T16:01:00Z
**Completed**: 2026-11-29T16:44:00Z
**Effort**: Medium — 2 new pure-rule modules (8 declarations, all 8 compiled here), one elaborator in an existing file, tests and guide in existing family files
**Dependencies**: 947 `proof_mode_reprove_perpetuity` — **completed, but its verdict is RE-PLAN, not the GO this record was filed against**
**Sources/Inputs**: - Codebase (FormalSystem/ProofSystem, FormalSystem/Theorems, FormalSystem/Theorems/ProofMode, FormalSystem/Automation/ProofMode, scripts/), lean-lsp MCP (`lean_run_code` compiled probes), `docs/development/proof-mode-adequacy-perpetuity.md`, `scripts/check-proof-mode-error-coverage.sh`, `scripts/check-module-invariants.sh` C38
**Artifacts**: - specs/949_proof_mode_linearity_case_tactic/reports/01_linearity-case-tactic-research.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The gate the task description points at returns RE-PLAN.** `docs/development/proof-mode-adequacy-perpetuity.md` records verdict **RE-PLAN** and names "the linearity case-analysis record" as one of five it holds until revised. The task's own first instruction ("FIRST read … if its verdict is RE-PLAN, stop and report instead of implementing") therefore fires, and the filed dependency (`proof_mode_reprove_perpetuity` **with a GO verdict**, hard) is unmet. Research is delivered; implementation must not be dispatched on the description as written.
- **The benefit claim needs reframing, and the gate says exactly how.** The gate's recommendation for this record: "Neither should be dispatched expecting a length improvement … Revise the claimed benefit to coverage of statements run A cannot reach at all (items 5 and 6 of the missing-rule list)." Item 5 names the concrete gap this tactic closes: run A's `▽` elimination hands back `⊤ S φ` / `untl` facts that **no in-scope rule can read**, and its own proposed remedy is "the promotion of one `snce`/`untl` elimination into the in-scope set". That is precisely this tactic. The reframed benefit is coverage of `untl`/`snce` facts, not brevity.
- **The permutation the description mandates is already in the library.** `LinearityDerived.tempLinearityLegacy` is `tempLinearity` rotated twice and already carries **CN's disjunct order** (together, first earlier, second earlier); `tempLinearityPast` likewise. TL's own order is `F(Fφ ∧ ψ) ∨ (F(φ ∧ ψ) ∨ F(φ ∧ Fψ))` — second earlier, together, first earlier — exactly as the description states. No new permutation lemma is needed in TM.
- **A four-way asymmetry inventory decides the module's shape** (all four read off live source): `Axiom.linear_until` is right-associated in CN order; `DerivedAxioms.linearSince` is **left-associated**; `PlusAxiom.temp_linearity` is in **TL** order; `PlusAxiom.temp_linearity_past` is already in **CN** order. TM has **no `linear_since` constructor** at all — the description's `Axiom.linear_since` does not exist; the TM Since form must go through the derived `DerivedAxioms.linearSince`.
- **All eight pure rules compile, sorry-free, today.** Four TM (`[propext, Classical.choice, Quot.sound]`) and four TM⁺ (`[propext, Quot.sound]`), verified by `lean_run_code` against the built library. The purity gate (C38, `C38_FILES` override) reports zero findings on the candidate modules.
- **Two gate obligations are missing from `file_scope`.** `scripts/check-proof-mode-error-coverage.sh` is **green at baseline (170 sites, 0 uncovered)** and requires one reviewed row in `scripts/proof-mode-error-coverage-manifest.txt` per new `throwError` site. That path is not in this task's `file_scope`.

## Context & Scope

Researched: how to add a derivation-proof-mode tactic opening the three ordered cases that linearity licenses, from two eventualities (`Fφ`/`Fψ` or `Pφ`/`Pψ`) or two Until/Since facts, in both time directions and in both TM and TM⁺, with pure derivation-producing rules behind it.

Constraints taken as binding:

- **Zero-debt**: no `sorry`, no new axiom. Every rule below was compiled to confirm this is achievable, not asserted.
- **Native derivations only**: every rule assembles `DerivationTree` / `PlusDerivationTree` constructors and proved rules.
- **Architecture filing** (`records/proof-mode-architecture.md`, as reflected in `state.json`'s `file_scope`): tier Derivation, family **Temporal** (pure), modules `TemporalLinearity.lean` and `PlusTemporalLinearity.lean` under `FormalSystem/Theorems/ProofMode/`. The ORIGINAL DESCRIPTION's "Linearity.lean / PlusLinearity.lean" is superseded by the ARCHITECTURE block and by `file_scope`, which names the `Temporal`-prefixed forms.
- **File layout**: acceptance tests go in the existing `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean`; the guide page is the existing `docs/user-guide/proof-mode/temporal.md`. No new family file is created, so the import-closure assertion of the coverage gate needs no change.

Out of scope and deliberately not touched: `scripts/check-module-invariants.sh` (C38's canonical file list), `FormalSystem/Automation/ProofMode/Carrying.lean` (this tactic opens no scope, so no carrying row).

## Findings

### Codebase Patterns

**The disjunct-order and association inventory.** Read off live source; this is the fact that shapes every rule below.

| Source | Declaration | Disjunct order | Association |
|---|---|---|---|
| `FormalSystem/ProofSystem/Axioms.lean:262` | `Axiom.linear_until φ ψ χ θ` | CN: together, first earlier, second earlier | right |
| `FormalSystem/Theorems/Combinators.lean:815` | `DerivedAxioms.linearUntilLegacy` | CN | left |
| `FormalSystem/Theorems/Combinators.lean:828` | `DerivedAxioms.linearSince` | CN | **left** |
| `FormalSystem/Theorems/LinearityDerived.lean:90` | `LinearityDerived.tempLinearity` | **TL**: second earlier, together, first earlier | right |
| `FormalSystem/Theorems/LinearityDerived.lean:168` | `LinearityDerived.tempLinearityLegacy` | **CN** | right |
| `FormalSystem/Theorems/LinearityDerived.lean:178` | `LinearityDerived.tempLinearityPast` | **CN** (past mirror) | right |
| `FormalSystem/PlusLanguage/Axioms.lean:182` | `PlusAxiom.linear_until` | CN | right |
| `FormalSystem/PlusLanguage/Axioms.lean:190` | `PlusAxiom.linear_since` | CN | **left** |
| `FormalSystem/PlusLanguage/Axioms.lean:204` | `PlusAxiom.temp_linearity` | **TL** | right |
| `FormalSystem/PlusLanguage/Axioms.lean:210` | `PlusAxiom.temp_linearity_past` | **CN** (past mirror) | right |

Three consequences:

1. **TM's eventuality forms need no permutation work.** `tempLinearityLegacy` and `tempLinearityPast` are already CN-ordered, so the two nested `orElim` steps align disjunct-for-premise.
2. **TM⁺'s future eventuality form is the one place TL's order is exposed**, and it needs no rotation lemma either: an *elimination* rule's premise list order is free, so the signature names premises in CN order while the body consumes `temp_linearity`'s disjuncts in TL order. This is cheaper and smaller than routing through `orRotate` twice, and it keeps TL's order out of the user-visible surface, which is what the description actually asks for.
3. **The two Since forms (TM and TM⁺) are left-associated**, so their `orElim` nesting is the mirror image of the Until forms'. A single uniform body shape across all four shapes is not available; the asymmetry must be written out.

**`Axiom.linear_since` does not exist.** `FormalSystem/ProofSystem/Axioms.lean` has 20 axiom constructors and `linear_until` is the only linearity one; the past mirror is obtained by time reflection (`ofReflect`) and shipped as the derived `DerivedAxioms.linearSince`. The task description names `Axiom.linear_since` as a primitive; it is not one in TM. In TM⁺ it *is* a primitive (`PlusAxiom.linear_since`).

**`sometimesCases` is the exact structural template, on both sides.**
- Rule: `FormalSystem/Theorems/ProofMode/Temporal.lean:206` (TM) and `FormalSystem/Theorems/ProofMode/PlusTemporal.lean:222` (TM⁺) — a fact plus three object-language implication premises, concluding an arbitrary formula, built from one `thmIn`/`ctxMp` step and two nested `orElim` steps with `deductionTheorem` between them.
- Elaborator: `sometimesEliminate` at `FormalSystem/Automation/ProofMode/Temporal.lean:527`, with syntax `lsometimes cases d as h₁ h₂ h₃` at line 477 and the dispatch rule at line 591. It opens one body goal per branch in a context extended by that branch's witness formula, closes each with `deductionTheorem`, and dispatches TM vs TM⁺ through `judgment.language.ruleName`.

**TM/TM⁺ dispatch is free, but it imposes a shape contract.** `judgment.language.ruleName ``TMname ``PlusName` requires the TM and TM⁺ declarations to be pairwise identical in arity and premise order. The eight declarations probed below satisfy this pairwise.

**Purity filing is conclusion-keyed, which is why these rules belong in the Temporal family.** `FormalSystem/Theorems/ProofMode/Temporal.lean:134-143` states it for `sometimesCases`: the premises carry object-language implications, the conclusion names only a metavariable, so the rule is pure. C38 in `scripts/check-module-invariants.sh` implements exactly that test (`findings_of`: `cls == "contextual" and BOOLEAN_RE.search(result_type)`), and its fixture `ok1` pins the premise-only case as a non-finding.

**A separate module, not an addition to `Temporal.lean`.** `Temporal.lean` imports only `FormalSystem.Theorems.TemporalDerived`; these rules need `FormalSystem.Theorems.LinearityDerived`. Putting them in `Temporal.lean` would widen that module's import closure. The architecture's separate-module filing is the right call. No cycle: `LinearityDerived` imports `TemporalDerived`, `Propositional.Core` and `DeductionTheorem`, none of which reach `Theorems/ProofMode/`.

### External Resources

- **`docs/development/proof-mode-adequacy-perpetuity.md`** — the gate-one verdict (RE-PLAN) and its `## What each downstream record should change` section, which is this record's brief. Its missing-rule item 5 is the measured coverage gap this tactic closes; item 8 records that `positionNames` has no row for `untl`/`snce`-adjacent operators, which is why the rewriting tier cannot substitute for a dedicated elimination.
- **`scripts/check-proof-mode-error-coverage.sh`** — six assertions over the proof mode's diagnostic surface. Baseline measured in this phase: `RESULT: PASS (170 site(s): 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC)`, exit 0. Assertion 2 ("one row per site") makes a manifest row mandatory for each new `throwError`.
- **`Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean:20-40`** — the `@site: <basename>#<decl>#<ordinal>` tag convention. Tier A credit lets a fixture live in `TemporalTest.lean` (which already carries 14 `#guard_msgs` pins) rather than in the shared `ErrorTest.lean`, so the shared file need not be touched.
- **`scripts/check-module-invariants.sh:7889-8086`** — C38, with its `C38_FILES` self-test override.
- Mathlib: nothing applicable. These are object-language derivations in a bespoke calculus; no Mathlib lemma participates. `lean_local_search`, `lean_leansearch`, `lean_loogle` were therefore not used — the whole surface is local, and local source reading plus compiled probes is the stronger evidence tier for it.

### Recommendations

- **Do not dispatch implementation on the description as written; revise its claimed benefit to coverage first.** The gate's verdict is RE-PLAN, this record is one of five it holds, and the description's own first instruction says to stop and report. The substantive revision the gate asks for is supplied here: the measured benefit is giving the in-scope rule set a route through `untl`/`snce` and paired-eventuality facts that run A could not read at all (missing-rule item 5), **not** a length improvement — the excluded rules that already exist bought 2 invocations across 19 entries. `[No compiled gate applicable]`
- **Land the two pure-rule modules with these eight declarations, in these namespaces and with premises in CN's order.** `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` in `FormalSystem.Theorems.ProofMode`: `futureLinearityCases`, `pastLinearityCases`, `untilLinearityCases`, `sinceLinearityCases`. `FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean` in `FormalSystem.PlusLanguage.ProofMode`: the same four names. `[VERIFIED: PASS — all 8 declarations compiled via lean_run_code against the built library; `#print axioms` gives `[propext, Classical.choice, Quot.sound]` for the four TM rules and `[propext, Quot.sound]` for the four TM⁺ rules; no `sorryAx` in any of the eight]`
- **File both modules in the Temporal family rather than TemporalBoolean, on the conclusion-keyed purity test.** `[VERIFIED: PASS — C38 run with `C38_FILES` pointed at both candidate modules: "census: 2 file(s), 6 span(s) -- 6 contextual, 0 closed, 0 ignored", zero findings, zero unclassifiable spans, exit 0]`
- **Build the TM⁺ future form by consuming `PlusAxiom.temp_linearity`'s TL-ordered disjuncts under a CN-ordered premise list, with no rotation lemma.** `[VERIFIED: PASS — `Probe949P.futureLinearityCases` compiled with premises named `hTogether`/`hFirst`/`hSecond` in CN order while the body's outer `orElim` consumes `temp_linearity`'s first (second-earlier) disjunct; axioms `[propext, Quot.sound]`]`
- **Write the two Since forms with the `orElim` nesting mirrored, not copied from the Until forms.** Both `DerivedAxioms.linearSince` and `PlusAxiom.linear_since` are left-associated. `[VERIFIED: PASS — `Probe949S.sinceLinearityCases` (TM) and `Probe949P.sinceLinearityCases` (TM⁺) compiled only once the outer disjunct was taken as the left pair; the right-associated copy of the body failed to elaborate]`
- **Add `scripts/proof-mode-error-coverage-manifest.txt` to `file_scope`, and pin each new `throwError` with an `@site`-tagged `#guard_msgs` fixture in `TemporalTest.lean`.** Tier A credit means the shared `ErrorTest.lean` need not be touched. `[VERIFIED: PASS — gate is green at baseline (`RESULT: PASS (170 site(s): 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC)`, exit 0), so "exit 0" is a usable plan criterion and any unrowed new site will turn it red]`
- **Model the elaborator on `sometimesEliminate`, with syntax `llinearity cases d₁ d₂ as h₁ h₂ h₃` in `FormalSystem/Automation/ProofMode/Temporal.lean`**, dispatching the four shapes off the two facts' head operators (`someFuture`/`someFuture`, `somePast`/`somePast`, `untl`/`untl`, `snce`/`snce`) and TM vs TM⁺ through `judgment.language.ruleName`. Present the three goals in CN's order in every shape and direction. `[No compiled gate applicable]`
- **Do not extend C38's `CANONICAL` list to cover the new modules in this task.** `scripts/check-module-invariants.sh` is not in `file_scope`, and C38's enforced scope is a separate record's decision. The measured self-test above shows the modules would pass if it were extended. `[No compiled gate applicable]`

## Decisions

- **The ARCHITECTURE block's module names win over the ORIGINAL DESCRIPTION's.** `TemporalLinearity.lean` / `PlusTemporalLinearity.lean`, not `Linearity.lean` / `PlusLinearity.lean` — the architecture block is stated as binding and `state.json`'s `file_scope` already carries the `Temporal`-prefixed forms.
- **No permutation lemma is added.** The description says "the pure rule behind the eventuality form must permute them". Measured: TM needs no permutation (`tempLinearityLegacy` is already CN-ordered) and TM⁺ needs none either (an elimination rule's premise order is free). Adding an `orRotate`-based permutation would be dead weight. The description's *requirement* — that TL's order never reach the user — is met in full.
- **`DerivedAxioms.linearSince`, not `Axiom.linear_since`, for the TM Since form**, because the latter does not exist.
- **The TM eventuality forms cite `tempLinearityLegacy`, not `tempLinearity`.** Its name reads as a superseded variant, but it is the declaration carrying CN's order and it is `@[tmLemma]` and `register_theorem`'d (`BimodalLib/Theorems/TemporalBoolean/Base.lean:98`). The new rules' docstrings should say plainly which order each cited declaration carries, so a reader is not misled by the name. Renaming it is a separate record's business — it is cited from `FormalSystem/Metalogic/BXCanonical/Chronicle/` and elsewhere.
- **Error-message pins go in `TemporalTest.lean` via the `@site` tag**, not in the shared `ErrorTest.lean`, keeping this task off a file three sibling records also touch.
- **No Mathlib or external search was run.** The surface is entirely local to this calculus; local source plus compiled probes is the stronger evidence tier, and no rate-limited search would have added anything. Stated rather than left as an apparent omission.

## Risks & Mitigations

- **The record is held by a RE-PLAN verdict.** Mitigation: a blocking `user_decision` is set on this dispatch's return; the orchestrator must not proceed to plan/implement until the description's benefit claim is revised (or the user accepts this report as that revision).
- **`file_scope` is missing `scripts/proof-mode-error-coverage-manifest.txt`.** A new `throwError` without a row turns a currently-green gate red. Mitigation: add the path at plan time; the baseline figure above makes the criterion checkable.
- **Four shapes × two directions × two systems is twelve user-visible case orders to get right**, and three of the four underlying sources disagree with each other on order or association. Mitigation: the inventory table above, plus an acceptance test per shape per direction per system asserting the *order* of the three opened goals, not merely that three open.
- **`judgment.language.ruleName` silently requires pairwise-identical TM/TM⁺ signatures.** A premise-order drift between the two modules would surface as an obscure elaboration failure. Mitigation: the eight probed signatures are pairwise aligned; keep them so, and let the TM⁺ module's docstring say that it mirrors the TM module's premise order exactly.
- **`FormalSystem/Theorems/ProofMode/README.md` carries a per-module line-count column.** Two new rows must carry accurate counts. Mitigation: write the rows last, after the modules are final.
- **`PlusAxiom.temp_linearity`'s TL order is load-bearing in the TM⁺ future rule's body.** If that constructor is ever restated in CN order, the rule would silently prove the wrong association of premises to disjuncts. Mitigation: the rule's docstring must name the order it reads the constructor in, and the acceptance test must assert the goal order rather than the goal count.

## Tactic Survey Results

Not applicable in the Mathlib-automation sense: no goal in this task is a Lean-level `Prop` that `simp`/`omega`/`aesop` could close. Every goal is an object-language derivation term in a bespoke calculus, assembled from named constructors. The `by simp [...]` occurrences inside the probed bodies are the library's own established idiom for the context-membership and context-inclusion side conditions of `DerivationTree.assumption` / `.weakening`, copied verbatim from `sometimesCases`; they close side conditions, never derivation content.

The compiled survey actually performed, which is the applicable one:

| Goal | Method | Result | Config |
|---|---|---|---|
| TM `futureLinearityCases` | `lean_run_code` | success | `tempLinearityLegacy` + 2 `orElim` + `deductionTheorem`; axioms `[propext, Classical.choice, Quot.sound]` |
| TM `pastLinearityCases` | `lean_run_code` | success | `tempLinearityPast`, same shape |
| TM `untilLinearityCases` | `lean_run_code` | success | `Axiom.linear_until` via `DerivationTree.axiom [] _ … (FrameClass.base_le fc)`, right-assoc nesting |
| TM `sinceLinearityCases` | `lean_run_code` | success | `DerivedAxioms.linearSince`, **left**-assoc nesting |
| TM⁺ `futureLinearityCases` | `lean_run_code` | success | `PlusAxiom.temp_linearity` consumed in TL order under CN-ordered premises; axioms `[propext, Quot.sound]` |
| TM⁺ `pastLinearityCases` | `lean_run_code` | success | `PlusAxiom.temp_linearity_past`, already CN-ordered |
| TM⁺ `untilLinearityCases` | `lean_run_code` | success | `PlusAxiom.linear_until`, right-assoc nesting |
| TM⁺ `sinceLinearityCases` | `lean_run_code` | success | `PlusAxiom.linear_since`, **left**-assoc nesting |
| C38 purity of both candidate modules | `C38_FILES` override | success (0 findings) | 6 contextual spans, 0 unclassifiable, exit 0 |
| proof-mode error coverage, baseline | `scripts/check-proof-mode-error-coverage.sh` | success | 170 sites, 0 uncovered, exit 0 |

First-attempt failures, recorded rather than smoothed over: `deductionTheorem` resolved under `FormalSystem.Metalogic.Core`, not `FormalSystem.Theorems`; `linearSince` under `FormalSystem.ProofSystem.DerivedAxioms`, not `Combinators`; and the TM⁺ frame-class side condition needs `FrameClass.base_le fc`, not `by simp`.

## Context Extension Recommendations

- **Topic**: The disjunct-order and association inventory of the four linearity sources in this calculus.
  **Gap**: `.claude/context/project/lean4/` has no page recording that TL and CN disagree on disjunct order, that two of the four shipped linearity declarations are left-associated while two are right-associated, and that TM has no `linear_since` constructor. Three downstream proof-mode records (`proof_mode_until_since_intro_unfold_induction`, `proof_mode_dense_and_real_time_rules`, `proof_mode_reprove_temporal_slice`) will each need the same inventory.
  **Recommendation**: the durable home is this repository's own `FormalSystem/Theorems/README.md` or the new `TemporalLinearity.lean` module docstring, not the agent-system context store — the facts are repository-specific. Put the table in the module docstring and cite it from `FormalSystem/Theorems/ProofMode/README.md`.
- **Topic**: `scripts/proof-mode-error-coverage-manifest.txt` as a standing `file_scope` member for any task adding a proof-mode `throwError`.
  **Gap**: `context/project/lean4/patterns/plan-authoring-gate-collisions.md` does not name this gate, and this task's `file_scope` omits the manifest as a result. Sibling records adding tactics will hit the same omission.
  **Recommendation**: add a row for this gate to `plan-authoring-gate-collisions.md` in the lean extension's source store — which must be filed as its own task in the repository whose filesystem holds that `source_dir`, per the source-store/deploy boundary.

## Appendix

**Searches and probes performed**

- `grep` sweeps for `tempLinearity`/`temp_linearity`, `linear_until`/`linear_since`, `linearSince`/`linearUntilLegacy`, `orRotate`, `andIntro`/`ctxMp`/`thmIn`, `orElim`, `deductionTheorem`, `sometimesCases` across `FormalSystem/`, `BimodalLib/` and `Tests/`.
- `FormalSystem/ProofSystem/Axioms.lean` constructor enumeration (`grep -n "^  | "`) — 20 constructors, confirming `linear_since` is absent from TM.
- Four `lean_run_code` probes (TM eventualities; TM Until; TM Since; all four TM⁺ rules), each with `#print axioms`.
- C38 extracted from `scripts/check-module-invariants.sh` and run with `C38_FILES` against two candidate modules written to the session scratchpad.
- `bash scripts/check-proof-mode-error-coverage.sh` for the baseline figure.
- No rate-limited Mathlib search tool was called; see the Decisions section for why.

**References**

- `docs/development/proof-mode-adequacy-perpetuity.md` — verdict, and `## What each downstream record should change`
- `FormalSystem/ProofSystem/Axioms.lean:119-121, 255-278` — the CN/TL provenance table and `linear_until`
- `FormalSystem/Theorems/LinearityDerived.lean:18-39, 90, 168, 178` — TL and its two reorderings
- `FormalSystem/Theorems/Combinators.lean:790-866` — `orRotate`, `orAssocRev`, `linearUntilLegacy`, `linearSince`
- `FormalSystem/PlusLanguage/Axioms.lean:181-215` — the four TM⁺ linearity constructors
- `FormalSystem/Theorems/ProofMode/Temporal.lean:134-143, 200-218` — the conclusion-keyed purity statement and `sometimesCases`
- `FormalSystem/Automation/ProofMode/Temporal.lean:28-45, 475-480, 527-570, 591` — the command table, `lsometimes cases` syntax, `sometimesEliminate`, dispatch
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean:9-40` — the `@site` tag convention
- `scripts/check-proof-mode-error-coverage.sh:1-75` — the six assertions and the site key
- `scripts/check-module-invariants.sh:869-937, 7889-8086` — C38
