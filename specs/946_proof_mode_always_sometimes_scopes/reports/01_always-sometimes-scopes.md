# Research Report: Task #946

**Task**: 946 - proof_mode_always_sometimes_scopes
**Started**: 2026-11-28T18:46:00Z
**Completed**: 2026-11-28T19:05:00Z
**Effort**: Medium-large (4 phases; one of them, P6, carries the whole task's residual risk)
**Dependencies**: 945 (`proof_mode_cross_modal_scopes_mf_tf`, completed), 969 (`proof_mode_views_tier`, completed)
**Sources/Inputs**:
- Codebase (`FormalSystem/Theorems/ProofMode/`, `FormalSystem/Automation/ProofMode/`, `FormalSystem/Theorems/Perpetuity/`, `FormalSystem/Theorems/TemporalDerived.lean`, `Tests/BimodalTest/Automation/ProofMode/`, `docs/user-guide/proof-mode/`)
- `records/proof-mode-architecture.md`, `records/proof-mode.md` (M1)
- The accepted purity/import-direction ruling in `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md` (D1/D2)
- Seven compiled probes via `lake env lean` against the current working tree (listed in the Appendix)
- No external Mathlib search was needed: every ingredient is local. No literature source is referenced by this task, so the Literature Extraction Protocol does not apply.

**Artifacts**:
- `specs/946_proof_mode_always_sometimes_scopes/reports/01_always-sometimes-scopes.md`

**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The entire rule-theory core compiles, today, Perpetuity-free.** A compiled probe built
  `alwaysNecessitation`, the three `always` projections, `alwaysMp`, `alwaysKDist`,
  `generalizedAlwaysK`, the `(□, always)` carrying rule `boxAlwaysKeep`, the three-way
  `sometimesCases`, the three `sometimes` introductions, and *both halves* of the
  `▽φ ↔ Pφ ∨ φ ∨ Fφ` equivalence — in TM and (through `liftContext`) in TM⁺ — with no `sorry`
  and no citation of anything under `FormalSystem/Theorems/Perpetuity/`. Every measured axiom
  set lies inside the permitted `[propext, Classical.choice, Quot.sound]`.
- **P1 assembles from the scope rule plus the carrying row, with no P1-shaped pure rule**, which
  is what integrity constraint (a) requires. The verified construction is
  `generalizedAlwaysK` over a body closed by modal T, with `boxAlwaysKeep` supplying the
  `△□φ` premise; at the tactic level this is a three-line script.
- **No new modules.** The description's "Expected new modules: `Perpetual.lean` …,
  `PlusPerpetual.lean`, `PerpetualTest.lean`, guide page `perpetual.md`" is superseded by the
  binding architecture prefix of the same description and by the task's own recorded
  `file_scope`. `always`/`sometimes` are **Temporal**-family content; `□`-facts entering an
  `always` scope are **ModalTemporalBoolean** scope-rule content. See Decision D1.
- **The accepted 1004 ruling (D1/D2) decides where every new declaration goes**, and it sends
  nine of them *below* the proof-mode tree. Four files outside the recorded `file_scope` are
  therefore required: `FormalSystem/Theorems/TemporalDerived.lean`,
  `FormalSystem/Theorems/GeneralizedNecessitation.lean`,
  `FormalSystem/Theorems/ProofMode/PlusRules.lean` and
  `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean`. See Decision D3.
- **Two matching hazards are measured, not predicted.** (i) `operatorArgs?` matches `always`
  against any formula definitionally equal to `Hφ ∧ (φ ∧ Gφ)`, so `lsplit` already proves an
  `△` goal and `lcases` already decomposes an `△` fact. (ii) **`lcases` on a `▽` fact succeeds
  and yields garbage**: it unifies `▽φ` with `or ?X ?Y`, handing the user
  `?X = H¬φ → ¬(¬φ ∧ G¬φ)` and `?Y = ⊥`. The task description predicted "`sometimes` will be
  seen as a negation, not as `or`"; the measurement says the opposite and is worse.
- **Recommended approach**: four phases — (1) closed schemata below the tree; (2) contextual
  rules in `Temporal.lean`/`PlusTemporal.lean` and `ModalTemporalBoolean.lean`/
  `PlusModalTemporalBoolean.lean`; (3) the tactic surface (one new `Scope` constructor, one new
  `carryRules` row, two new `operatorSymbol` rows, the `sometimes` case/intro syntax, negative
  tests); (4) the P1–P6 acceptance scripts, with P6 given its own objective and an explicit
  length budget.

## Context & Scope

Researched: what the derivation proof mode needs so that `always` (`△φ = Hφ ∧ (φ ∧ Gφ)`) and
`sometimes` (`▽φ = ¬△¬φ`) have introduction, use and case rules in TM and TM⁺, and so that the
six perpetuity principles `perpetuity1 … perpetuity6` are re-derivable by short proof-mode
scripts citing nothing under `FormalSystem/Theorems/Perpetuity/`.

Constraints taken as binding:

- Integrity (a): no pure rule may restate one of P1–P6 or exist only to make one of them a
  one-liner.
- Integrity (b): the scripts may use only axioms, native constructors and general proof-mode
  rules, and must not cite anything in `FormalSystem/Theorems/Perpetuity/`. Read transitively:
  M1's done-when says the principles are derived "citing nothing under
  `FormalSystem/Theorems/Perpetuity/`", and `ModalTemporalBoolean.lean`'s own module docstring
  already makes that a per-module claim, so a *rule* the scripts use must not reach into
  Perpetuity either.
- `records/proof-mode-architecture.md`: the gate-one rule set excludes `lrewrite` and `lsimp`,
  and M3's gate-one selection explicitly includes "the Perpetuity section of
  `ModalTemporalBoolean`, the six principles included". The P1–P6 scripts must therefore be
  `lrewrite`/`lsimp`-free to be reusable at the gate.
- Folding/unfolding `always` and `sometimes` is views-tier work and must not be added to these
  tactics.

### Carried-Figure Discipline: premise re-validation

The dispatch's `## Description` was 8 days old at run start. Each of its load-bearing claims was
re-checked against the live tree rather than trusted:

| Description claim | Live state | Verdict |
|---|---|---|
| Dependency `proof_mode_cross_modal_scopes_mf_tf` is hard | task 945 `completed`; `boxFutureKeep`/`boxPastKeep` present and wired into `carryRules` | confirmed |
| Folding/unfolding is a view from `proof_mode_views_tier` | `register_lview_sig always` and `register_lview_sig sometimes` present in `FormalSystem/Tactic/TemporalFormulaViews.lean:59-60`; task 969 `completed` | confirmed; nothing owed here |
| `always φ` is defined as `Hφ ∧ (φ ∧ Gφ)` | `FormalSystem/Syntax/Connectives.lean:190` (`Sig.always`), `FormalSystem/Syntax/Formula.lean:505` | confirmed |
| `sometimes φ = φ.neg.always.neg` | `Connectives.lean:193`, `Formula.lean:686` | confirmed |
| `operatorArgs?` will see `sometimes` as a negation, not as `or` | **false as stated** — it matches `or` with junk operands (probe 1, case 3; probe 2, case 3b) | corrected below |
| Expected new modules `Perpetual.lean` / `PlusPerpetual.lean` / `PerpetualTest.lean` / `perpetual.md` | contradicted by the same description's binding architecture prefix and by the task's recorded `file_scope`, which names only existing files | superseded; see D1 |
| Acceptance tests live one file per tactic family, aggregated by `ProofModeTest.lean` | confirmed: 12 family files present, aggregator imports only | confirmed; **no aggregator edit is needed**, since no new test file is required |

No full `lake build` was launched. Reason stated plainly rather than omitted: seven probes were
elaborated with `lake env lean` against the live tree and every one of them elaborated the whole
`FormalSystem.Automation.ProofMode` import closure successfully, which is the same evidence a
scoped build would produce for that closure; and two sibling tasks (1002, 1003) are dispatched
on this same working tree this cycle, one of them scoped to `FormalSystem/Tactic/FormulaSyntax.lean`
and friends, which are inside that closure. A build launched now could not be cleanly attributed.
The plan phase should take its own green baseline.

## Findings

### Codebase Patterns

**1. The elaborator kit this task plugs into is small and already general.**
`FormalSystem/Automation/ProofMode/Modal.lean` carries `Scope` (four constructors: `necessity`,
`settled`, `future`, `past`), `Scope.operator`, `Scope.rule`, `scopedGuarantees`,
`introduceScopeFromProofs` and `substituteProofs`. `Carrying.lean` carries the
`(source, target) → rule` table `carryRules` and `carriedFacts`. `Meta.lean` carries `Judgment`,
`operatorArgs?` re-export, `adaptProof`, `assumptionProof` and `operatorSymbol`. Adding an
`always` scope is one `Scope` constructor, one `Scope.rule` arm per language, one `carryRules`
row, and one three-way widening of `Temporal.lean`'s `futureOrPast` helper — not new machinery.

**2. A Perpetuity-free `always` projection layer already exists.**
`FormalSystem/Theorems/TemporalDerived.lean` holds `alwaysToPresent` (776),
`alwaysImpAllFuture` (838), `alwaysImpAllPast` (847) and `presentToSometimes` (784). These are
the closed schemata the contextual "use" rules reach down to, and they are duplicates (by
statement) of `Perpetuity/MonotonicityDuality.lean`'s `alwaysToPast`/`alwaysToPresent`/
`alwaysToFuture` — but in the layer below `ProofMode/`, which is what constraint (b) needs.
`Propositional/Core.lean` supplies `doubleNegation`, `orIntroL`/`orIntroR`/`orElim`,
`lceImp`/`rceImp`; `Propositional/Connectives.lean` supplies `contraposition` and
`contraposeImp`; `Combinators.lean` supplies `necG`, `necH`, `andIntro`, `notNotIntro`,
`combineImpConj3`, `ctxMp`, `thmIn`, `temporalFutureDerived`.

**3. TM and TM⁺ are asymmetric in exactly one helpful way.** TM⁺ has a *generic* context lift,
`PlusRules.liftContext op nec dist`, from which `generalizedModalK`, `generalizedTemporalK`,
`generalizedPastK` and `generalizedStabK` are each three lines. TM repeats the induction
per operator in `GeneralizedNecessitation.lean`. So the TM⁺ `generalizedAlwaysK` is a
one-expression instance and the TM one is a fourth copy of the induction. Both were compiled
(probes 3 and 7).

**4. `always` is already half-usable by accident, through definitional equality.** Measured
(probe 1): `lsplit` proves an `△` goal, and `lcases h as hp hr` on an `△` fact yields
`hp : Hφ` and `hr : φ ∧ Gφ`. Measured (probe 2, case 5): a context entry written as
`A.allPast.and (A.and A.allFuture)` closes an `△A` goal by `lexact`. This is a consequence of
`operatorArgs?`: it compares the head constant first, and on a miss unifies the subject with the
`Sig.always` probe at default transparency, where `Formula.always` unfolds. Two things follow:
the new tactics coexist with `lsplit`/`lcases` rather than replacing them, and a new
`Scope.always` auto-selection (`using` omitted) will select any context entry of that shape.

**5. `lcases` on a `▽` fact is a live, pre-existing defect.** Measured (probe 2, case 3b): on
`h : [▽A] ⊢ ▽A`, `lcases h as hl hr` **succeeds** and opens two branches, the first carrying
`hl : … ⊢ A.neg.allPast.imp (A.neg.and A.neg.allFuture).neg` and the second the `⊥` branch.
`▽A = (△¬A) → ⊥` unifies with `or ?X ?Y = (¬?X) → ?Y` by taking `?Y := ⊥` and
`?X := H¬A → ¬(¬A ∧ G¬A)`. It is not introduced by this task, and `lcases` is not in this
task's `file_scope`. It matters here because the sanctioned three-way `sometimes` case tactic
will sit beside a wrong-but-succeeding path, so the new acceptance tests should pin the
sanctioned shape and the defect should be recorded for the error-coverage stream
(`proof_mode_error_message_coverage`) rather than fixed in passing.

**6. The guide, README and aggregator surfaces are narrower than they look.** Both ProofMode
READMEs carry a machine-owned inventory table (`<!-- BEGIN GENERATED: inventory dir=… -->`,
rewritten by `scripts/readme-inventory.sh`, asserted by `check-module-invariants.sh`) plus a
hand-written per-module prose paragraph. Since no module is added, only line counts change
(regenerate, do not hand-edit) and the two relevant prose paragraphs (`Temporal.lean`,
`ModalTemporalBoolean.lean`) gain a clause. The guide index
`docs/user-guide/derivation-proof-mode.md` needs no new bullet (no new page); its
"Selecting what a scope captures" paragraph names the `keeping` targets and gains `always`.
`docs/user-guide/proof-mode/temporal.md`'s scope-command table gains rows.

**7. `operatorSymbol` has no `always`/`sometimes` rows.** `Meta.lean`'s `operatorSymbol` maps
`allFuture → "G"`, `allPast → "H"`, `box → "□"`, `diamond → "◇"`, `stab → "⊡"`,
`dstab → "⟐"`, `next → "X"`, `prev → "Y"`, and falls through to `Name.toString`. Without two new
rows, `carriedFacts`' own error message would read "…into the always scope" rather than
"…into the △ scope". Goals already pretty-print as `△A` / `▽A` (observed in probe 2's
`trace_state`), so the error text would be the only place using the long name.

**8. `ltime_reflect` will not fold through `always`, and must not be taught to.**
`reflectTime (Hφ ∧ (φ ∧ Gφ))` is `G(rφ) ∧ (rφ ∧ H(rφ))`, whereas `△(rφ)` is
`H(rφ) ∧ (rφ ∧ G(rφ))` — the same conjuncts in a different order, so the two are *not* equal as
formula data. Adding `(always, always)` to `Temporal.lean`'s `reflectionPairs` would make
`reflectedType`'s defeq check fail. `ltime_reflect` on an `△` goal therefore yields a
conjunct-swapped conjunction with the `△` fold lost. M1's done-when does not require
`ltime_reflect` support for `△`/`▽`, so this is a documented limitation, not an owed item.

**9. Reference-proof closure, for the cost comparison.** `FormalSystem/Theorems/Perpetuity/`
is 1663 lines, of which `Principles.lean` (831) and `MonotonicityDuality.lean` (661) carry
P1–P6 and their helpers. P1's own body is 4 tactic lines but rests on `boxToPast`,
`boxToPresent`, `boxToFuture` and `combineImpConj3`; P5's body is one `impTrans` but rests on
`persistence` (≈115 lines of span) and P4; P6's body is ≈12 lines but rests on `bridge1`,
`bridge2`, `doubleContrapose`, `alwaysDni`, `alwaysDne`, `alwaysMono`, `temporalDualityNeg`,
`temporalDualityNegRev`, P5, P4 and P3. There is real headroom for a long P6 script.

### External Resources

No Mathlib declaration is needed: `always`/`sometimes` are object-language operators of this
calculus and every lemma required is local. The rate-limited search tools
(`lean_leansearch`/`lean_loogle`/`lean_leanfinder`) were therefore not called, and no fallback
path was exercised. Evidence tier for all negative claims below is **compiled probe**, not
LSP-index absence: `lean_local_search` was not relied on for any "does not exist" statement.

### Recommendations

**R1 — Land the closed schemata below the proof-mode tree, in the shapes already compiled.**
`alwaysKDist`, `dneUnderPast`, `dneUnderFuture`, `dniUnderPast`, `dniUnderFuture`,
`negPastToAllPastNeg`, `negFutureToAllFutureNeg`, `sometimesToOr`, `orToSometimes` into
`FormalSystem/Theorems/TemporalDerived.lean` beside the existing `always` projections;
`alwaysNecessitation` and `generalizedAlwaysK` into
`FormalSystem/Theorems/GeneralizedNecessitation.lean` beside `pastNecessitation`, `pastKDist`
and the three existing `generalized*K`.
[VERIFIED: PASS — all nine schemata plus `alwaysNecessitation`/`generalizedAlwaysK` elaborated
by `lake env lean` on probes 3 and 5 against the live tree, zero errors, zero `sorry`;
`#print axioms` gave `[propext]` for `boxAlwaysKeep` and
`[propext, Classical.choice, Quot.sound]` for `generalizedAlwaysK`, `alwaysKDist`,
`sometimesCases`, `sometimesPastIntro`, `sometimesToOr`, `orToSometimes` — every one inside the
set `Tests/.../AxiomAuditTest.lean` pins as permitted, and no row reports `Lean.ofReduceBool`.]

**R2 — Land the contextual rules by conclusion family index.** `alwaysPast`, `alwaysPresent`,
`alwaysFuture` (the "use" rules), `alwaysMp`, `sometimesIntro`, `sometimesPastIntro`,
`sometimesFutureIntro` and `sometimesCases` into `FormalSystem/Theorems/ProofMode/Temporal.lean`
with TM⁺ mirrors in `PlusTemporal.lean`; `boxAlwaysKeep` into
`ModalTemporalBoolean.lean`'s scope-rule section with its mirror in
`PlusModalTemporalBoolean.lean`.
[VERIFIED: PASS — every TM declaration above elaborated on probes 3/5; the TM⁺
`alwaysNecessitation`, `alwaysKDist` (via `.ofTMSubst`), `generalizedAlwaysK` (via
`PlusRules.liftContext`) and `boxAlwaysKeep` elaborated on probe 7, the last measuring
`[propext, Quot.sound]` — the lighter TM⁺ profile `AxiomAuditTest.lean` says to expect.]

**R3 — Build P1 from the scope rule and the carrying row, never from a P1-shaped pure rule.**
The compiled construction is: assumption `□φ` → `boxAlwaysKeep` → `△□φ`; body `[□φ] ⊢ φ` by
`Axiom.modal_t`; `generalizedAlwaysK [□φ] φ body : [△□φ] ⊢ △φ`; `substContext` to discharge.
At the tactic level that is `lstart hb; ltemporal_intro always using [] keeping [hb] as hk;
lmodal_use hk`.
[VERIFIED: PASS — `Probe.p1Mirror : [A.box] ⊢[FrameClass.Base] A.always` elaborated on probe 3
and measured `[propext, Classical.choice, Quot.sound]`. No declaration in the probe states
`□φ → △φ`, so integrity constraint (a) is satisfied by construction rather than by review.]

**R4 — Add exactly one `Scope` constructor and one `carryRules` row for the tactic surface.**
`Scope.always` with `Scope.operator = \`always` and `Scope.rule` pointing at the two
`generalizedAlwaysK`s; `{ source := \`box, target := \`always, framed := false, rule := (some
…ProofMode.boxAlwaysKeep, …PlusLanguage.ProofMode.boxAlwaysKeep) }` appended to `carryRules`;
`Temporal.lean`'s `futureOrPast` widened to a three-way `future | past | always` so that
`ltemporal_intro always using [...] keeping [...] as h…` elaborates through the existing
`introduceKeeping`. Do **not** add an `(always, always)` row in this task: `△P → △△P` was not
verified and is not needed by P1–P6; record it as owed if a later script wants it.
[No compiled gate applicable — this is elaborator source whose acceptance is decided by the
build and by the new negative tests the same phase adds, neither of which exists yet to run
against it.]

**R5 — Give the `sometimes` case rule its own tactic, not an `ltemporal_cases` arm.**
`ltemporal_cases` on an `F`/`P` eventuality opens exactly one body goal; a `▽` fact opens three.
The shapes do not unify, and the existing `as` name-count check ("expected an event name and N
scoped assumption names") would read wrongly. Recommended surface: a bare-keyword form in the
house style of `luntil intro` / `lprogress cases` — `lsometimes cases d as h₁ h₂ h₃` for the
three-way elimination, and an explicit-direction `lsometimes past|present|future using d` for
introduction. An auto-detecting introduction is a trap: `φ` may itself be a `Pψ`, so the witness
direction is not recoverable from the fact alone.
[No compiled gate applicable — a naming and syntax choice; no gate in the tree decides it.]

**R6 — Add two `operatorSymbol` rows (`always → "△"`, `sometimes → "▽"`) in the same phase as
the `carryRules` row**, so the `keeping` diagnostic reads "…into the △ scope". The existing
`#guard_msgs` fixture in `ModalTemporalBooleanTest.lean` asserts that exact message text for the
`G` scope, so the new row's message is pinnable the same way.
[No compiled gate applicable to the rows themselves; the message they produce is what the new
`#guard_msgs` negative tests assert.]

**R7 — Keep the P1–P6 scripts `lrewrite`/`lsimp`-free, and site them by fragment.** The six
scripts are Modal-with-Temporal-with-Boolean content and belong in
`Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean`; the `always`/`sometimes`
rule and tactic fixtures belong in `TemporalTest.lean`. Both files already exist, so
`ProofModeTest.lean` needs no edit.
[No compiled gate applicable — a siting decision; the architecture record and the file-layout
record decide it, not a script.]

**R8 — Give P6 its own objective with a stated length budget, and plan it last.** The verified
route is the reference's bridge chain, re-expressed in the proposed rule set: assume `¬□△φ`;
derive `◇▽¬φ` (a `□` scope whose body turns `¬▽¬φ` into `△φ` by `alwaysMp` against
`alwaysNecessitation (doubleNegation φ)`, contradicting the assumption); apply the P4-then-P5
route at `¬φ` to reach `△◇¬φ`; turn that into `△¬□φ` by `alwaysMp` against
`alwaysNecessitation` of `⊢ ◇¬φ → ¬□φ`; contradict `▽□φ`. Every step uses only rules R1/R2
deliver plus `generalizedModalK`, `doubleNegation` and `notNotIntro`.
[VERIFIED: PASS on the ingredients, not on the assembled script — `alwaysMp`,
`alwaysNecessitation`, `sometimesCases`, `doubleNegation` and `generalizedModalK` all elaborated
(probes 3, 5, 7); the P6 assembly itself was not compiled in this dispatch and is the one claim
in this report resting on hand analysis rather than measurement. It is called out as the task's
residual risk rather than reported as settled.]

## Decisions

**D1 — No new modules, no new test file, no new guide page.** The description's binding prefix
states "NO ModalTemporal MODULE OR CLASS … binding over the text below wherever they differ",
and `records/proof-mode-architecture.md`'s "Where the work sits" table files this capability as
"Derivation | Temporal; Modal with Temporal with Boolean for `□`-facts entering them". The
task's own recorded `file_scope` names only existing files. The later "Expected new modules:
`Perpetual.lean` in each ProofMode directory, `PlusPerpetual.lean`, `PerpetualTest.lean`, guide
page `perpetual.md`" sentence is the superseded text, and a plan that creates those files would
add a fifth family name to a scheme the record says is used in exactly six places with four
interaction names.

**D2 — `always` and `sometimes` rules are stated about the operators directly, never through
their unfoldings.** The architecture record: "`◇`, `⟐`, `G`, `F` and always are defined through
negation and conjunction; their rules are stated about them directly, and the view tier relates
them to their definitions." So `alwaysPast : Γ ⊢ △A → Γ ⊢ HA` is Temporal-pure even though `△`
expands to a conjunction, and no rule in this task may be stated as a conjunction rule in
disguise.

**D3 — Filing follows the accepted 1004 ruling, which widens the recorded `file_scope` by four
files.** D1 of that report: a declaration whose statement is `⊢[fc] A` is a closed theorem
schema and leaves the proof-mode tree; a declaration transforming derivations under an arbitrary
context is a contextual rule and stays. D2: a contextual rule's family index is the set of
families named by the formula it *derives*. Applying both:

| Declaration | Kind | Conclusion | Destination |
|---|---|---|---|
| `alwaysNecessitation` | closed rule over `[]` | `⊢ △A` | **Below**: `GeneralizedNecessitation.lean` (beside `pastNecessitation`) |
| `alwaysKDist` | closed schema | `⊢ △(A→B) → (△A → △B)` | **Below**: `TemporalDerived.lean` (beside `gDistribution`/`hDistribution`) |
| `generalizedAlwaysK` | contextual | `Γ.map always ⊢ △φ` | **Below**: `GeneralizedNecessitation.lean` (beside its three siblings) |
| `dneUnderPast`, `dneUnderFuture`, `dniUnderPast`, `dniUnderFuture` | closed schemata | `⊢ P¬¬φ → Pφ` etc. | **Below**: `TemporalDerived.lean` |
| `negPastToAllPastNeg`, `negFutureToAllFutureNeg` | closed schemata | `⊢ ¬Pφ → H¬φ` etc. | **Below**: `TemporalDerived.lean` |
| `sometimesToOr`, `orToSometimes` | closed schemata | `⊢ ▽φ → (Pφ ∨ (φ ∨ Fφ))` and converse | **Below**: `TemporalDerived.lean` |
| `alwaysPast`, `alwaysPresent`, `alwaysFuture` | contextual | `Γ ⊢ Hφ` / `φ` / `Gφ` | `ProofMode/Temporal.lean` |
| `alwaysMp` | contextual | `Γ ⊢ △B` | `ProofMode/Temporal.lean` |
| `sometimesIntro`, `sometimesPastIntro`, `sometimesFutureIntro` | contextual | `Γ ⊢ ▽φ` | `ProofMode/Temporal.lean` |
| `sometimesCases` | contextual | `Γ ⊢ ψ`, `ψ` schematic | `ProofMode/Temporal.lean` |
| `boxAlwaysKeep` | contextual | `Γ ⊢ △□P` (Modal+Temporal, no connective) | `ProofMode/ModalTemporalBoolean.lean`, scope-rule section |
| all TM⁺ mirrors of the four rows above | contextual | as above | `PlusTemporal.lean` / `PlusModalTemporalBoolean.lean` |
| TM⁺ `alwaysNecessitation`, `alwaysKDist`, `generalizedAlwaysK` | closed Plus schemata + lift | — | `ProofMode/PlusRules.lean` (per 1004's D6: the TM⁺ schema layer is a separate record) |

Files required beyond the recorded `file_scope`: `FormalSystem/Theorems/TemporalDerived.lean`,
`FormalSystem/Theorems/GeneralizedNecessitation.lean`,
`FormalSystem/Theorems/ProofMode/PlusRules.lean`,
`Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` (see D4). The plan must declare
these in its own `file_scope` rather than discovering them mid-implementation.

**D4 — The new tactic family owes an `AxiomAuditTest.lean` row.** That file's own stated
convention is "one representative script per tactic family, in TM and in TM⁺, gets a
`#guard_msgs`-pinned `#print axioms` row, so a tactic that quietly acquires a new dependency
fails the build instead of changing a number nobody re-reads." An `always`/`sometimes` scope
family with no row would be the first exception. The measured values to pin are
`[propext, Classical.choice, Quot.sound]` for the TM script (the `always` introduction routes
through `deductionTheorem`, which is where `Classical.choice` and `Quot.sound` enter) and the
lighter TM⁺ profile for the carrying rule. A `[propext]`-only expectation would be wrong, not
tighter.

**D5 — The `▽`-as-`or` mis-match is reported, not fixed here.** It is a defect in
`Boolean.lean`'s `lcases`, which is outside this task's `file_scope`, and the error-coverage
stream already owns that surface. The task's own obligation is discharged by making the
sanctioned three-way tactic exist and pinning it in `TemporalTest.lean`.

**D6 — `ltime_reflect` is not extended to `△`/`▽`.** Finding 8 shows the reflection of
`△φ` is conjunct-swapped rather than equal, so the `reflectionPairs` route is closed and a
folded reflection would need its own pure equivalence rule. M1 does not ask for it.

## Risks & Mitigations

| Risk | Grounds | Mitigation |
|---|---|---|
| **P6's script is long enough to read as a failure of the "short script" criterion.** | Its reference closure spans `bridge1`, `bridge2`, `doubleContrapose`, `alwaysDni`, `alwaysDne`, `alwaysMono`, both temporal-duality lemmas, P5, P4 and P3 — roughly 600 lines in `Perpetuity/`. The proof-mode route (R8) still needs two `□`-scope detours and two `alwaysMp` monotonicity steps. | Give P6 its own plan objective with a declared line budget and the R8 route written out as the contract; the reference closure gives generous headroom, so report the ratio rather than an absolute length. Do **not** reach for `lrewrite` to shorten it — that would disqualify the script at gate one. |
| **A helper added to shorten P6 becomes a constraint-(a) violation.** | `persistence` (`◇φ → △◇φ`) and `alwaysMono` are tempting, and `persistence` is exactly the second half of P5. | The test is whether the helper's *statement* is one of P1–P6 or has no client but one of them. `alwaysMp` and `boxAlwaysKeep` pass (both have several clients and neither is a principle); a `boxToAlways : □φ → △φ` rule would fail outright — it *is* P1. |
| **A rule reaches into `FormalSystem/Theorems/Perpetuity/` by accident.** | `contraposition` and `doubleNegation` each exist *twice*, once in `Perpetuity/Principles.lean` (117, 53) and once in `Propositional/` (Connectives 310, Core 132). An unqualified `open` of the wrong namespace silently picks the Perpetuity copy. | Import and name the `Propositional` copies explicitly, and have the implementation phase grep the new declarations' transitive closure for `Theorems.Perpetuity` rather than trusting the import list. The probes in this report used the `Propositional` copies. |
| **Sibling 1003's new purity check could read the new scope rule as impure.** | 1003 is adding a check that the `ModalTemporalBoolean` scope-rule section "contains no implication in any statement", and `boxAlwaysKeep`'s conclusion `△□P` expands to an `imp`/`⊥` tree at the formula-data level. | Low: the section's *existing* members already carry `.allFuture`/`.allPast`, which expand the same way, so a check green on today's tree must already be text-level. Worth one line to 1003's plan rather than a change here. No file overlap exists between the two tasks. |
| **`Scope.always` auto-selection over-selects.** | With `using` omitted, `scopedGuarantees` selects every context entry whose head matches, and `operatorArgs? \`always` matches any formula definitionally equal to `Hφ ∧ (φ ∧ Gφ)` (measured, probe 2 case 5). | The same hazard already exists for `□` and is already documented in `ModalTemporalBooleanTest.lean`'s "`using []` is load-bearing" comment. Write the new fixtures with explicit `using []`, and say so in the guide paragraph. |
| **The `△` goal has two proof paths (`lsplit` and the new scope tactic).** | Measured, probe 1 cases 1–2. | Not a defect — `△` *is* that conjunction. Document both in `temporal.md` and pin the scope path in the fixtures, so a future reader does not read `lsplit`'s success as a bug. |

## Tactic Survey Results

The Tactic Discovery Survey Protocol does not apply as written: every goal in this task is an
object-language derivation goal (`Γ ⊢[fc] A`), closed by this calculus's own proof-mode tactics
and native constructors, not by Lean's automation portfolio. `simp`/`omega`/`aesop`/`decide`
have no purchase on a `DerivationTree` goal, and the architecture record forbids anything
semantic standing in for a derivation. The analogous survey — which *proof-mode* tactics close
which goal — was performed by compiled probe instead, and is reported below.

| Goal | Tactic | Result | Premises/Config |
|------|--------|--------|-----------------|
| `[Hφ, φ, Gφ] ⊢ △φ` | `lsplit` (twice) + `lexact` | success | none; `△` matched as `and` by defeq |
| `[△φ] ⊢ Hφ` | `lcases h as hp hr` + `lexact hp` | success | `hp : Hφ`, `hr : φ ∧ Gφ` |
| `[▽φ] ⊢ ▽φ` | `lcases h as hl hr` | **succeeds wrongly** | opens `or`-shaped branches with `?X = H¬φ → ¬(¬φ ∧ G¬φ)`, `?Y = ⊥`; neither branch closes |
| `[¬□¬φ] ⊢ ◇φ` | `lintro hb` | success | body goal `⊥` under `hb : □¬φ`; `◇` matched as `imp` by defeq |
| `[Hφ ∧ (φ ∧ Gφ)] ⊢ △φ` | `lexact h` | success | plain conjunction closes an `△` goal |
| `[□φ] ⊢ △φ` (P1) | `generalizedAlwaysK` + `boxAlwaysKeep` + `substContext`, term-level | success | `[propext, Classical.choice, Quot.sound]` |
| `⊢ ▽φ → (Pφ ∨ (φ ∨ Fφ))` and converse | `sometimesCases` / `orElim` + three intros | success | `[propext, Classical.choice, Quot.sound]` both halves |

## Context Extension Recommendations

- **Topic**: definitional-equality operator matching in the proof-mode elaborators.
  **Gap**: `context/project/lean4/` has no note that `operatorArgs?` falls back to a defeq probe
  against the `Sig` abbrev, so a *derived* operator built only from `→` and `⊥` can match an
  unrelated connective's probe. The `▽`-as-`or` finding (finding 5) is the second instance of
  this class in this repository's proof mode and the first that produces a silently wrong
  success. **Recommendation**: add
  `context/project/lean4/patterns/defeq-operator-matching.md` recording the mechanism, the
  `imp`/`⊥`-only test for when a derived operator is at risk, and the two measured cases.
- **Topic**: the schema-vs-rule filing criterion. **Gap**: none remaining, and the check is
  recorded here so a later reader need not redo it. `records/proof-mode-architecture.md` now
  carries both halves of the 1004 ruling in its own tracked text — the conclusion-keyed purity
  statement ("A pure family module derives no formula naming a connective of another family:
  purity is a property of a rule's conclusion, and a foreign connective may appear freely in its
  premises") and the schema rule ("A closed theorem schema is not proof-mode content … filed in
  the derived-theorem layer below `FormalSystem/Theorems/ProofMode/`"). **Recommendation**: no
  new context file; cite the record, not the task report, when filing a declaration.

## Appendix

### Compiled probes (all via `lake env lean` against the live working tree)

| Probe | What it established |
|---|---|
| 1 | `lsplit` on `△`, `lcases` on `△`, `lcases` on `▽` (wrong success), `lintro` on `◇` |
| 2 | the exact junk branch `lcases` opens on `▽`; `lintro`'s body goal on `◇`; a plain conjunction closing an `△` goal |
| 3 | `alwaysNecessitation`, three `always` projections, `alwaysMp`, `alwaysKDist`, `generalizedAlwaysK`, `boxAlwaysKeep`, `p1Mirror`, plus four `#print axioms` rows |
| 4 | discarded: wrong `mp` argument order and wrong `contraposition` namespace — recorded because the namespace collision with `Perpetuity/` is itself a finding |
| 5 | `dneUnderPast/Future`, `dniUnderPast/Future`, `negPastToAllPastNeg`, `negFutureToAllFutureNeg`, `sometimesCases`, three `sometimes` intros, `sometimesToOr`, `orToSometimes`, plus four `#print axioms` rows |
| 7 | the TM⁺ half: `alwaysNecessitation`, `alwaysKDist` via `.ofTMSubst`, `generalizedAlwaysK` via `PlusRules.liftContext`, `boxAlwaysKeep`, plus two `#print axioms` rows |

Probe sources are in this session's scratchpad
(`/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/8e8e51f6-038f-44de-8c5e-65358d30c8ae/scratchpad/probe{1,2,3,5,7}.lean`);
they are throwaway and will not survive a reboot. The implementation phase should re-land the
verified bodies into the destination files of D3 rather than copy from the scratchpad.

### Searches and lookups

- No rate-limited Mathlib search tool was called; every ingredient is local, so
  `lean_leansearch` / `lean_loogle` / `lean_leanfinder` had no question to answer.
- `lean_diagnostic_messages` and `lean_file_outline` were not called (blocked).
- Evidence for every negative claim is a compiled probe or a `grep` over the live tree, never an
  empty LSP index result.
- `grep`/`sed` lookups: `def always|sometimes` across `FormalSystem/`; `perpetuity[1-6]`;
  `def generalized`; `register_lview_sig`; `always_expand`/`sometimes_expand`;
  `def contraposition|notNotElim|doubleNegation`; `BEGIN GENERATED: inventory`;
  `boxFutureKeep|boxPastKeep` across `FormalSystem/Automation/`, `Tests/`, `docs/`.

### Records and reports cited

- `records/proof-mode-architecture.md` — Principles, Three tiers, Operator families
  (families table; "Each family has its rules in both polarities"; "A closed theorem schema is
  not proof-mode content"), Interactions (the rejected `ModalTemporal` module), One scheme used
  six times, Where the work sits.
- `records/proof-mode.md` — Dimension 1; M1 "Bimodal scope core"; M3 gate-one selection; M16's
  note that the always/sometimes part of M1 is ordered after the views tier.
- `specs/1004_.../reports/02_purity-criterion-import-direction.md` — D1, D2, D3, and the
  per-declaration table whose `Below` convention D3 of this report follows.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` module docstring — the permitted
  axiom set, the one-row-per-tactic-family convention, and the deliberate narrowness of its
  `[propext]`-only rows.
