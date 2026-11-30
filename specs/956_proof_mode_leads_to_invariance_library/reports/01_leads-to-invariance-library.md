# Research Report: Task #956

**Task**: 956 - Proof mode: leads-to and invariance library
**Started**: 2026-11-30T22:05:00Z
**Completed**: 2026-11-30T22:55:00Z
**Effort**: medium-large (one rule module extension, one new elaborator family, one test file, one guide page; the definitional core is now compiled-verified)
**Dependencies**: 948, 950, 952, 953 — all `completed` in `specs/state.json`; none blocks this task
**Sources/Inputs**:
- Codebase: `FormalSystem/Theorems/ProofMode/**`, `FormalSystem/Automation/ProofMode/**`, `FormalSystem/Syntax/{Connectives,Formula}.lean`, `FormalSystem/Tactic/{FormulaViews,TemporalFormulaViews}.lean`, `Tests/BimodalTest/Automation/ProofMode/**`, `docs/user-guide/proof-mode/**`
- Records: `records/proof-mode-architecture.md`, `records/proof-mode.md`
- Gates: `scripts/check-proof-mode-error-coverage.sh` + its manifest, `scripts/check-module-invariants.sh`, `scripts/readme-lint.sh`, `scripts/verify-all.sh`
- Compiled probes: five `lake env lean` runs against the warm `.lake` cache (paths listed in the Appendix)
- `gh pr list` for the open-contribution premise
- Mathlib search tools: not used — every declaration needed is this project's own; `lean_local_search` and the rate-limited search tools were unnecessary and no Mathlib lemma is proposed
**Artifacts**: - `specs/956_proof_mode_leads_to_invariance_library/reports/01_leads-to-invariance-library.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The coordination premise resolves cleanly.** `gh pr list` confirms #7 merged 2026-11-22, #8 merged 2026-11-25, #9 **closed, not merged** (re-proposed as #10, merged). The strict leads-to layer is therefore present and must not be re-proved: `TemporalBoolean.{leadsToConseq, leadsToConseqFormula, leadsToCompose, progressConseq, progressDisj, progressCompose}` in `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`, their TM wrappers in `Instances/TM.lean`, and the `lprogress` / `cases` / `consequence` / `trans` tactics in `FormalSystem/Automation/ProofMode/TemporalBoolean.lean`.
- **Definitional point (1) is settled and compiled.** Define, generically over a `Tense L D`, `weakAll t A := Sig.and A (t.all A)` and `weakEv t A := Sig.or A (t.ev A)`, with `leadsTo t φ ψ := weakAll t (φ → weakEv t ψ)`. At TM, `Sig.and A (tmFutureTense.all A) = A.weakFuture` and `Sig.and A (tmPastTense.all A) = A.weakPast` hold by `rfl` (measured) — the present-inclusive *always* already exists as a registered view. The present-inclusive *eventually* has **no** named operator at either language; `Sig.or A (tmFutureTense.ev A) = A.or A.someFuture` by `rfl`.
- **One new interface member is required, and it is free.** Present-inclusive transitivity needs `ev (A ∨ B) → (ev A ∨ ev B)`, which needs the duality `¬ ev ¬A → all A`. `Tense` deliberately carries no duality (its own docstring says so); the schema exists today only as `DiscreteStep.allOfNotEv`, ZTime-gated, whose docstring claims that bundle is "its only consumer" — this task is a second consumer at **no** frame class. Measured: the schema is `Boolean.impRefl _` at all four `Tense` values (`tmFutureTense`, `tmPastTense`, `plusFutureTense`, `plusPastTense`), so supplying it costs one line per language per direction.
- **Definitional point (2) is settled and compiled.** Finite well-founded progress is a `List L` recursion with a head-greatest family and a `Type`-valued premise bundle; it is built from `leadsToRefl`, `leadsToDisj` and inclusive transitivity alone, with `⊥` as the empty disjunction. No `Fin n` arithmetic and no ordinal schema.
- **Invariance in present-inclusive form is a repackaging, not a new derivation.** `Discrete.invariantRule` already takes the present `A`, the present one-step premise and the scoped one-step premise and concludes `t.all A`; `Boolean.conjIntro` with the present `A` gives `weakAll t A` directly (compiled at TM).
- **The declared `file_scope` is short by at least two files** (`FormalSystem/Theorems/ProofMode/Temporal.lean` for the duality bundle, `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` for TM⁺'s supply), and the error-coverage manifest plus the ProofModeTest aggregator are hard gates the plan must schedule in the same phase as the new tactics.

## Context & Scope

Researched: what the leads-to/invariance/well-founded-progress rule set must look like in this codebase, whether it is derivable from the interface that exists today, what each of the two definitional points the task defers to the plan actually resolves to, and which mechanical gates a plan must schedule rather than discover.

Not researched (deliberately out of scope for a research dispatch): the elaborator's concrete syntax surface beyond naming the obligations each tactic leaves, and the worked examples' content.

Constraints honoured: no `lean_diagnostic_messages`, no `lean_file_outline`. Every claim about derivability below was produced by a compiled probe, not by inspection. No sorry-deferral or axiom-introduction approach is recommended anywhere in this report.

## Findings

### Codebase Patterns

**The abstract interface (dependency 952) is real and is the right level for every rule here.**
`FormalSystem/Theorems/ProofMode/Temporal.lean:60` declares `structure Tense (L) [HasBot L] [HasImp L] (D)` with fields `all`, `ev`, `nec`, `dist`, `four`, `mono`, `bind`. The future and past halves are two values of this one structure, so each rule is one declaration serving both directions. `TemporalBoolean`'s existing leads-to rules are stated exactly this way, which is why the strict set is four declarations rather than eight. Every rule this task adds should follow the same shape; rules stated generically additionally reach the Minus / Star / Open instances (`Instances/{Minus,Star,Open}.lean`, landed by dependency 953) for free, even though the done-state names only TM and TM⁺.

**`Tense` carries no duality between `all` and `ev`, by design.** `Temporal.lean:57-59`: "the existential operator is supplied rather than computed". `TemporalZTime.lean:106-115` sites the duality `allOfNotEv : ⊢ ¬ ev ¬A → all A` as a field of `DiscreteStep` and records the reason, adding that "this bundle is its only consumer". That claim is what this task invalidates.

**Present-inclusive operators, as they stand today:**

| Operator | TM (`Formula`) | TM⁺ (`PlusFormula`) | Registered view |
|---|---|---|---|
| `G'A = A ∧ GA` | `Formula.weakFuture` (`Syntax/Formula.lean:573`) | **absent** | `register_lview_sig weakFuture` |
| `H'A = A ∧ HA` | `Formula.weakPast` (`Syntax/Formula.lean:585`) | **absent** | `register_lview_sig weakPast` |
| `F'A = A ∨ FA` | **absent** | **absent** | — |
| `P'A = A ∨ PA` | **absent** | **absent** | — |
| `△A = HA ∧ (A ∧ GA)` | `Sig.always` | yes | `register_lview_sig always` |

`register_lview_sig` requires only a per-language `_expand` theorem (`Tactic/FormulaViews.lean:148-162`); it needs **no** `Sig` abbreviation. `weakFuture`/`weakPast` are precedent for exactly that: they are plain `Formula` `def`s with `_expand` theorems and no `Sig` member, which is why the architecture record's measured registry coverage is asymmetric (29 of 30 at `Formula`, 31 of 32 at `PlusFormula`).

**Invariance today.** `Discrete.invariantRule` (`TemporalZTime.lean:399`) concludes `⊢ A → ((A → XA) → (G(A → XA) → GA))`; `Discrete.invariantOfInduction` derives the same statement from the generalizing induction rule, and `Discrete.invariant` is the context-retaining form the `linvariant` tactic applies (`Automation/ProofMode/TemporalZTime.lean:202`). The architecture record files invariance and backward induction under `TemporalZTime`.

**Test and guide layout.** `Tests/BimodalTest/Automation/ProofModeTest.lean` imports only; 17 family files sit beside it, named for the *module* whose tactics they cover (`TemporalBooleanProgressTest.lean` is the `lprogress` file). The guide index `docs/user-guide/derivation-proof-mode.md:40-53` lists one line per page under `docs/user-guide/proof-mode/`; `temporal-boolean-progress.md` is the `lprogress` page and is a four-row command/obligations table. The dispatch description's "BasicTest, ModalTest, TemporalTest, DiscreteTest" naming does **not** match the tree; the tree's convention is module-keyed, and `file_scope`'s `LivenessTest.lean` / `liveness.md` are consistent with adding one new user-facing family alongside it.

### External Resources

No external resource was needed. The rule set is the TLA/UNITY standard set (invariance; leads-to reflexivity, implication, transitivity, disjunction; well-founded progress), and every proof obligation it raises is discharged from this project's own interface. No Mathlib declaration is involved: the object-level derivations are `DerivationTree`/`PlusDerivationTree` data, and the only metalevel induction used is `List` recursion. No literature source is cited by the task record, so the Literature Extraction Protocol does not apply and first-principles mode holds.

### Recommendations

Every recommendation below names concrete artifacts. The compiled gate that decides acceptance for a new Lean declaration in this repository is elaboration itself (`lake env lean` / `lake build`); where that gate applies it was run against the artifact before the recommendation was written, and the measured result is recorded inline. Where the named artifact is a prose or manifest row with no compiled gate, the tag says so.

1. **Define the present-inclusive operators generically over `Tense`, not per language.** Add to `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`: `weakAll t A := Sig.and A (t.all A)`, `weakEv t A := Sig.or A (t.ev A)`, `leadsTo t φ ψ := weakAll t (HasImp.imp φ (weakEv t ψ))`.
   [VERIFIED: PASS — `lake env lean` on `scratchpad/probe/Probe1.lean`, exit 0, zero diagnostics; and `Probe5.lean` establishes `Sig.and A (tmFutureTense.all A) = A.weakFuture`, `Sig.and A (tmPastTense.all A) = A.weakPast`, `Sig.or A (tmFutureTense.ev A) = A.or A.someFuture` and `Sig.and A (plusFutureTense.all A) = A.and A.allFuture`, all four by `rfl`, exit 0]

2. **Add the duality schema as a bundle the languages supply, at no frame class, and re-point `DiscreteStep.allOfNotEv`'s docstring.** Its statement is exactly `allOfNotEv`'s. At every existing `Tense` value it is `Boolean.impRefl _`, because `all A` is literally `¬ ev ¬A` in both languages.
   [VERIFIED: PASS — `Probe3.lean` proves the schema at `tmFutureTense`, `tmPastTense`, `plusFutureTense` and `plusPastTense` with body `Boolean.impRefl _`, exit 0, zero diagnostics]

3. **Prove the inclusive rule set generically, in this order**, each as its own declaration: `weakAllIntro`, `leadsToRefl`, `leadsToOfImp` (`G'(φ→ψ)` gives `φ ↝ ψ`), `leadsToOfStrict` (the bridge: the strict persistent guarantee plus its present instance gives the inclusive form), `evEv`, `evDisj`, `evWeakEv`, `weakEvBind`, `weakEvBindFormula`, `allWeakAll`, `leadsToTransW`, `leadsToDisj`, `leadsToConseqW`.
   [VERIFIED: PASS — `Probe1.lean` (first four plus `leadsToDisj`) and `Probe2.lean` (the remainder, including transitivity and consequence) both elaborate at exit 0 with zero diagnostics. `leadsToConseqW` is derived from `leadsToTransW` and `leadsToOfImp`, not re-proved]

4. **State finite well-founded progress as a `List L` recursion with a head-greatest family.** `disj : List L → L` folding `Sig.or` with `⊥` at the empty family; `WFPremises (fc) (t) (Γ) (ψ) : List L → Type` recursive, `PUnit` at `[]` and `D fc Γ (leadsTo t a (Sig.or ψ (disj l))) × WFPremises … l` at `a :: l`; `wfProgress` recursing on the list, base case the closed `⊥ → weakEv ψ` necessitated, step case `leadsToDisj (leadsToTransW h (leadsToDisj leadsToRefl ih)) ih`.
   [VERIFIED: PASS — `Probe4.lean`, exit 0. One `unusedVariables` warning on the step case's bound `a`; name it `_a`, since CI builds with `--wfail` and a warning is a failure (gate-collisions Condition 8)]

5. **Do not add a `Fin n`-indexed form, and do not make `fc` implicit on the premise bundle.** `WFPremises` with implicit `fc` fails to elaborate.
   [VERIFIED: FAIL — the implicit-`fc` form produced `don't know how to synthesize implicit argument fc` in `Probe4.lean`; revised to: `fc` is an explicit parameter of `WFPremises`, which elaborates at exit 0]

6. **Derive present-inclusive invariance by `conjIntro` over the existing rule, not by a new induction.** `weakAll t A` from the present `A` and `Discrete.invariantRule`'s `t.all A`.
   [VERIFIED: PASS — `Probe5.lean`'s `weakInvariantTM` elaborates at exit 0 using `Discrete.invariantRule tmDiscreteFuture tmDiscretePast`]

7. **Site the rules by the architecture record's conclusion-keyed filing, and the elaborators under the new `liveness` family.** Leads-to (statement is an implication under a temporal operator) → `Theorems/ProofMode/TemporalBoolean.lean`; invariance and well-founded progress at integer time → `Theorems/ProofMode/TemporalZTime.lean`. There is **no** `Theorems/ProofMode/Liveness.lean`: the declared `file_scope` agrees, and the record's "Where the work sits" table files these rules under Temporal with Boolean and Temporal at ZTime. The new `FormalSystem/Automation/ProofMode/Liveness.lean` holds the user-facing tactics only.
   [No compiled gate applicable — a siting decision, decided by the record, not by elaboration]

8. **Add per-language named abbreviations and view rows only for the operators the guide's stated definition needs.** The guide must state the leads-to definition (done-when). Stating it as `G'(φ → F'ψ)` with named operators requires, at minimum, `Formula.weakSomeFuture`/`weakSomePast` plus `_expand` theorems and `register_lview_sig` lines, and — for TM⁺ — `PlusFormula.weakFuture`/`weakPast` as well, which do not exist. Stating it as `G'(φ → (ψ ∨ Fψ))` needs none of that beyond what exists at TM.
   [No compiled gate applicable — the choice between the two is a decision for the plan; see Decisions below]

## Decisions

- **Leads-to is defined over the interface, not per language.** The rules must be proved once for TM and TM⁺ (the whole point of dependency 952), and the probes show the generic form carries every rule. A per-language `Formula.leadsTo` abbreviation, if added, is a thin view over the generic form, not the thing the rules are stated about.
- **Head-greatest list, not `Fin n`.** The premise of well-founded progress is "`φ i` leads to the goal disjoined with the strictly lower members". With a head-greatest list, "strictly lower" is literally the tail, so the recursion needs no index arithmetic and no `<`-decidability. The task's own wording permits either (`Fin n` or list-indexed); the list form is the one that compiled.
- **`⊥` is the empty disjunction.** It makes `wfProgress`'s base case the closed `⊥ → weakEv ψ`, which is `efq` under the deduction theorem, and makes `disj` a plain fold.
- **Reflexive operators are stated as the plain conjunction/disjunction, not as new primitives.** No `Sig` member is added. `weakFuture`'s own precedent (a per-language `def` with an `_expand` theorem and no `Sig` abbreviation) is followed if per-language names are added at all.
- **The duality is a bundle supplied by the language, not a `Tense` field, unless the plan decides otherwise.** `allOfNotEv`'s precedent is a bundle field with a docstring that calls it "a duality fact"; adding it to `Tense` would contradict that structure's own stated design and would require editing the record's "Three pieces lie outside the shared statement" discussion. A bundle on the `TemporalBoolean` interaction, alongside `Connect`, is the lower-impact option and matches the conclusion-keyed filing (the statement names `¬`, `→` and two temporal operators). **This is the one genuinely open siting choice the plan must make**; both options are measured to work, since the schema is `Boolean.impRefl` either way.

## Risks & Mitigations

- **Risk: the declared `file_scope` is short.** Recommendation 2 touches `FormalSystem/Theorems/ProofMode/Temporal.lean` (or `TemporalBoolean.lean`, depending on the siting choice) *and* `Instances/Plus.lean` for TM⁺'s supply; recommendation 8, if the named-operator route is taken, additionally touches `FormalSystem/Syntax/Formula.lean`, `FormalSystem/PlusLanguage/Formula.lean` and `FormalSystem/Tactic/TemporalFormulaViews.lean`. *Mitigation*: the plan declares the full set in its own file scope up front. `file_scope` is descriptive, not validated, so this is a planning obligation rather than a refusal.
- **Risk: the error-coverage gate fails on arrival.** `scripts/check-proof-mode-error-coverage.sh` requires exactly one reviewed row in `scripts/proof-mode-error-coverage-manifest.txt` per `throwError`/`throwErrorAt` site under `FormalSystem/Automation/ProofMode/` — an unlisted site is a FAIL, and the remedy is a row plus a fixture, never an exemption. A `COVERED` row earns its disposition only via Tier A (a tagged fixture in `ErrorTest.lean`) or Tier B (a named test file whose pinned `error:` message fullmatches this site's template **and** fullmatches exactly one site in the whole corpus). The same script's check 6 requires every `Tests/BimodalTest/Automation/ProofMode/*.lean` to be imported by `ProofModeTest.lean`. *Mitigation*: the phase that adds a `throwError` adds its manifest row and its message-asserting fixture in the same phase, and the phase that creates `LivenessTest.lean` adds the aggregator import line in the same phase.
- **Risk: the coupled generated surfaces block the first Lean-touching commit.** Any Lean line-count change trips `typst/generated/status.typ`'s `formalsystem-line-count` (blocking, via `.githooks/pre-commit`) and the module-inventory blocks in `README.md`/`FormalSystem/Metalogic/README.md` (checked later). *Mitigation*: per gate-collisions Condition 1, the plan pre-authorizes `scripts/typst-sync-check.sh --fix` and carries `typst/generated/status.typ` in the *same* phase as the line-count change, not in a reconciliation phase.
- **Risk: adding files leaves the library root stale.** Gate-collisions Condition 9's companion list: C33 requires `lake exe mk_all --lib FormalSystem` after adding or removing a file, and `FAIL INV` fires on the inventory blocks for an added file. *Mitigation*: both are explicit plan steps in the phase that creates `Automation/ProofMode/Liveness.lean`, together with the `Automation/ProofMode.lean` aggregator import.
- **Risk: README staleness.** `scripts/readme-lint.sh` check 4 dates each directory against its last commit, so both `FormalSystem/{Automation,Theorems}/ProofMode/README.md` need their `Last verified` stamps bumped (currently `2026-11-30`) and their hand-written module-inventory paragraphs extended. The generated table rows are rewritten by `check-module-invariants.sh --emit-inventory`, not by hand. *Mitigation*: scheduled as the final reconciliation step, with `--emit-inventory` named explicitly rather than a hand-edited table.
- **Risk: `--wfail` turns lint warnings into failures.** The one warning the probes actually produced is `unusedVariables` on `wfProgress`'s bound head. *Mitigation*: bind it as `_a`. For any pinned-but-unread hypothesis in a Lean Challenge Statement, gate-collisions Condition 10 applies: a hand-inserted `scripts/nolints.json` row, never `runLinter --update`, never a `set_option` for `unusedArguments`.
- **Risk: the longFile ceiling.** `TemporalZTime.lean` is already 47,666 bytes and the per-file ceiling is 1500 lines with a narrow acceptance window for a declared baseline (gate-collisions Condition 7). *Mitigation*: the plan checks the file's current line count and declared baseline before adding to it, and re-tightens per phase rather than once.
- **Risk: C38 is not a concern, and should not be assumed to be one.** C38's purity check reads only `ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean`; additions to `TemporalBoolean.lean` and `TemporalZTime.lean` are outside its file set unless `C38_FILES` is overridden.
- **Risk: a repo-wide gate's pre-existing findings get read as this task's regressions.** *Mitigation*: per gate-collisions Condition 4, every repo-wide criterion in the plan is stated as a touched-files scope or a baseline delta, never an absolute zero.
- **Risk: verification scoped to `lake build` alone proves nothing about the new tests.** `lakefile.toml` sets `defaultTargets = ["FormalSystem"]`, so a bare `lake build` elaborates no acceptance test. *Mitigation*: every phase-end criterion that touches `Tests/**` names `lake build BimodalTest` as a second invocation, both through `.claude/scripts/lake-build-guard.sh build --timeout 1800 -- …`.

## Tactic Survey Results

- Not applicable in the usual sense: there is no `Prop`-valued goal for `simp`/`omega`/`aesop` to close here. Every obligation in this task is the construction of `DerivationTree`/`PlusDerivationTree` *data* by term-mode composition of proved rules, which the project's own rules forbid substituting anything semantic for. The one metalevel side condition that arose (`List.mem_cons_self` / `by simp [Γ]` context-membership obligations) is already discharged the way the surrounding code discharges it, and each probe did so successfully.

| Goal | Tactic | Result | Premises/Config |
|------|--------|--------|-----------------|
| context membership in `evDisj`'s nested deductions | `by simp [Γ, Γ₀]` | success | the local `let`-bound context names, exactly as `TemporalBoolean.lean`'s existing rules do |
| every derivation obligation in Probes 1-5 | term mode (no tactic) | success | `Boolean.*`, `BooleanTransform.*`, `Temporal.{scopeMp, allKeep, evConsequence}`, `TemporalBoolean.scopeImpTrans`, `Discrete.invariantRule` |
| `wfProgress` step case | structural `List` recursion | success | head-greatest family; `_a` binder to avoid the `--wfail` lint |

## Context Extension Recommendations

- **Topic**: The `Tense` interface's deliberate absence of an `all`/`ev` duality, and what a rule needing one must do.
- **Gap**: The fact is recorded twice inside Lean docstrings (`Temporal.lean:57-59`, `TemporalZTime.lean:106-115`), one of which asserts a now-false uniqueness claim ("this bundle is its only consumer"). No context file under `.claude/context/project/lean4/` carries it, so the next task needing a duality will re-derive the obstruction from scratch, as this one did.
- **Recommendation**: add `context/project/lean4/patterns/tense-interface-duality.md` recording the three facts a future rule author needs: that `Tense` has no duality field, that the schema is `Boolean.impRefl` at all four existing `Tense` values, and that any rule splitting a disjunction under `ev` needs it.

## Appendix

**Compiled probes** (all under `/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/e4221831-9f7c-4bbe-8954-56bf56cb850b/scratchpad/probe/`, each run as `timeout 540 lake env lean <file>` from the repository root against the warm `.lake` cache):

| Probe | What it establishes | Result |
|---|---|---|
| `Probe1.lean` | `weakAll`/`weakEv`/`leadsTo` generically; `weakAllIntro`, `leadsToRefl`, `leadsToOfImp`, `leadsToOfStrict`, `leadsToDisj` | exit 0, no diagnostics |
| `Probe2.lean` | `evEv`, `evDisj` from the duality parameter, `evWeakEv`, `weakEvBind`, `weakEvBindFormula`, `allWeakAll`, `leadsToTransW`, `leadsToConseqW` | exit 0, no diagnostics |
| `Probe3.lean` | the duality schema is `Boolean.impRefl _` at `tmFutureTense`, `tmPastTense`, `plusFutureTense`, `plusPastTense` | exit 0, no diagnostics |
| `Probe4.lean` | `disj`, `botImp`, `WFPremises` (explicit `fc`), `wfProgress` | exit 0, one `unusedVariables` warning |
| `Probe5.lean` | the four `rfl` identifications of the generic forms with `weakFuture`/`weakPast`/`or`+`someFuture`/`and`+`allFuture`; `weakInvariantTM` | exit 0, no diagnostics |

The probes are scratch artifacts, not deliverables; the plan should carry their bodies forward as the starting text of the named declarations rather than re-deriving them.

**Failed first attempts, recorded so the plan does not repeat them**: `Boolean.impTransFormula` under `modusPonens` composes in the opposite order from what the leads-to steps need (use `Boolean.impPost`/`impCompose`, or `Temporal.scopeMp`, as `progressConseq` and `progressDisj` already do); `scoped` is a reserved token and cannot name a `let`; `WFPremises` with implicit `fc` cannot elaborate.

**Searches used**: `grep` over `FormalSystem/`, `Tests/`, `docs/` for `lprogress|linvariant|leadsTo|progressCases|weakFuture|weakPast|allOfNotEv|register_lview_sig`; `python3` reads of `specs/state.json` for dependency statuses; `gh pr list --state all` for the open-contribution premise. No rate-limited Mathlib search tool was called, and none was needed.

**Documentation read**: `records/proof-mode-architecture.md` (tiers, families, interactions, frame-class axis, "Where the work sits", "Owed by the views tier"); `.claude/context/project/lean4/patterns/plan-authoring-gate-collisions.md` (Conditions 1, 4, 7, 8, 9, 10); `scripts/check-proof-mode-error-coverage.sh` header and its manifest; `scripts/readme-lint.sh` check list; `scripts/verify-all.sh` step list.
