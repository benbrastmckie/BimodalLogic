# Derivation proof mode: goals and milestones

This is a goals document for the derivation proof mode. It states the aim, what is merged, the
directions still to develop, and a set of milestones with the dependencies between them. It is
not a schedule: batch order and batch rationale live in `specs/ROADMAP.md`. How rules and tactics are
organized, and where each contribution sits, is in
[proof-mode-architecture.md](proof-mode-architecture.md). The library of theorems,
countermodels and conjectures the mode is measured against, its organization by language
fragment, the pipeline that fills it and the diagnostics every stage reports are in
[theorem-library.md](theorem-library.md).

## Aim

The proof mode is a set of tactics that build native TM and TM⁺ derivation trees from named
assumptions and scoped rules. Today it is a tested frontend with no user. The aim is to make it
the ordinary way derivations in this repository are written, and then to carry it to
specification reasoning: safety and liveness arguments about systems described in TM. One rule
holds throughout: every tactic assembles `DerivationTree` or `PlusDerivationTree` constructors
and proved derivation rules, and no model, validity argument or completeness result stands in
for a derivation.

## Where it stands

Measured on the working tree.

| Item | Value |
|---|---|
| Tactics | 27 |
| Elaborator modules in `FormalSystem/Automation/ProofMode/` | 12 files, 2,539 lines |
| Pure-rule modules in `FormalSystem/Theorems/ProofMode/` | 20 files, 1,321 lines |
| Views and syntax support in `FormalSystem/Tactic/` | 6 files, 720 lines |
| TM⁺ copies of TM rules (the four `Plus*.lean` files) | 624 lines |
| `throwError` sites in the elaborators | 142, plus 15 under `FormalSystem/Tactic/` |
| Acceptance examples in `Tests/BimodalTest/Automation/ProofModeTest.lean` | 35 |
| Negative tests across `Tests/BimodalTest/Automation/` | 21 `fail_if_success`, 56 `#guard_msgs` |
| `sorry`, `axiom` declarations, `native_decide` | none |
| Importers outside the three tactic directories | the aggregators, `Tests/BimodalLibTest/DiagnosticsTest.lean`, and `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` |
| `#print axioms` checks on proof-mode derivations | 5 test files |
| Coverage under `typst/` | none |

The 27 tactics by module: `lstart`, `lintro`, `lexact`, `lapply`, `lsplit`, `lhave`, `lcases`,
`lleft`, `lright` (Basic); `lmodal_intro`, `lmodal_use`, `lmodal_cases` (Modal);
`ltemporal_intro`, `ltemporal_cases`, `ladvance`, `ltemporal_use`, `luntil`, `lsince`,
`ltime_reflect` (Temporal); `lprogress` (TemporalBoolean); `lstep`, `linvariant`, `linduction`
(Discrete); `lrewrite` (Rewriting); `lsimp` (Simplification); `lunfold`, `lfold`
(`FormalSystem/Tactic/FormulaViews.lean`). The usage guide is
`docs/user-guide/derivation-proof-mode.md`; the module inventories are in
`FormalSystem/Automation/ProofMode/README.md` and `FormalSystem/Theorems/ProofMode/README.md`.

What the merged work established:

- **Scope safety by typing.** A named hypothesis is a Lean local whose type keeps its source
  object context, so `lexact` and `lapply` reject an assumption that is unavailable inside a new
  modal or temporal scope.
- **Integer-time invariance inside the calculus.** `forwardInvariantRule` in
  `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` derives `A → (A → X A) → G(A → X A) → G A` at
  `ZTime` from the axioms.
- **A TM⁺ rule base.** `FormalSystem/Theorems/ProofMode/PlusRules.lean` gives TM⁺ its own
  deduction theorem, substitution and contextual necessitation, and generalized K holds for all
  four universal operators.

What is missing:

- **No client.** Nothing outside the mode's own tests is proved with it.
- **No corpus.** The derived theorems under `FormalSystem/Theorems/` are not indexed by fragment
  or frame class, the tableau's verdicts are kept as dataset files and not as library entries,
  and refutations are scattered across the language directories.
- **No axiom audit.** No test states which axioms a proof-mode derivation depends on, though
  `Tests/BimodalTest/WalkthroughAxioms.lean` shows the pattern for other proofs.
- **Error coverage unmeasured against its own surface.** 157 error sites across the elaborators
  and the views tier, against 21 `fail_if_success` tests and 56 `#guard_msgs` assertions, with no
  check tying the two counts together; which sites are reachable and asserted is not known.
- **No reference-manual coverage.** The paper sources do not mention the mode.
- **Two copies of every rule.** Each rule is proved once for TM and once for TM⁺.

One structural fact shapes the work ahead. `ORGANISATION.md` places `FormalSystem/Theorems/` at
layer 2 and `FormalSystem/Automation/` and `FormalSystem/Metalogic/` at layer 3, and each layer
imports downward. No file under `FormalSystem/Theorems/` imports `FormalSystem.Automation`. So a
pure rule can never depend on a tactic, proofs under `FormalSystem/Theorems/` cannot be written
in the proof mode, and proof-mode proofs belong above layer 3. The theorem library is a Lake
library of its own that imports `FormalSystem`, so it sits above both the mode and the tableau,
and proof-mode proofs of library entries live there.

## Dimensions

Each dimension below gives a done-state, the filed records that cover it (named by slug), and
the gap.

1. **Bimodal scope rules.** Done: every TM interaction principle (modal 4 and 5, MF, TF, the
   always and sometimes operators) is usable inside a scope without leaving the mode. Covered by
   `proof_mode_s5_aware_box_scopes`, `proof_mode_cross_modal_scopes_mf_tf` and
   `proof_mode_always_sometimes_scopes`. Gap: none identified.
2. **Linear-time rules.** Done: a three-way linearity case split, and introduction, unfolding
   and induction for Until and Since. Covered by `proof_mode_linearity_case_tactic` and
   `proof_mode_until_since_intro_unfold_induction`. Gap: whatever the temporal sweep report
   lists as missing.
3. **Frame coverage.** Done: frame-specific rules at Dense and RTime as well as ZTime, each with
   its frame certificate solved or shown as a goal. Covered by
   `proof_mode_dense_and_real_time_rules`. Gap: none identified.
4. **Closure automation.** Done: the mode handles structure and a closer finishes the leaves.
   Covered by `proof_mode_close_leaves_with_automation`, which is propositional and TM-only.
   Closers built on the decision procedures in
   `FormalSystem/Metalogic/Decidability/` are covered by
   `proof_mode_decision_procedure_leaf_closers`, which also settles whether any serves TM⁺.
   Gap: a TM⁺ propositional closer.
5. **Evidence and adoption.** Done: `BimodalLib` holds theorems, countermodels and conjectures
   organized by language fragment, with the conservativity theorem for every edge between
   fragments; a selection of its theorems, chosen for what each tests, is proved again in the
   mode; the two proofs are compared by standard diagnostics; and the missing-rule list each
   sweep produces is what the mode works on next. Covered by `proof_mode_reprove_perpetuity` and
   `proof_mode_reprove_temporal_slice` for the first two sweeps, by
   `proof_mode_adoption_after_perpetuity_verdict` for which new work must use the mode, and by
   `investigate_stability_as_modal_family` for the place of `⊡`. The library's layout,
   registry, pairing, conjectures and index are implemented
   ([docs/reference/bimodal-lib.md](../docs/reference/bimodal-lib.md)); the rest of the library
   is covered by `theorem_library_tableau_pipeline`, `theorem_library_countermodels`,
   `theorem_library_stability_entries` and `theorem_library_fragment_conservativity`. Gap: none
   identified.
6. **Architecture and language reach.** Done: each rule is proved once over an interface, and
   every object language with a derivation calculus has an instance or a stated reason for
   lacking one. Covered by `proof_mode_abstract_frontend_interface` and
   `proof_mode_instances_other_languages`. Deduction theorems for the Star and Open calculi are covered by
   `proof_mode_deduction_theorems_star_open`. Gap: the languages the usage guide lists as
   separate work (counterfactual, stored-index, metric).
7. **Usability.** Done: goals are readable, introduction patterns nest, every error message is
   tested, and the mode is documented in the guide and the reference manual. Covered by
   `proof_mode_error_message_coverage` (which includes the check that keeps coverage from
   falling), `proof_mode_nested_intro_patterns`, `proof_mode_goal_display` and
   `proof_mode_reference_manual_chapter`. Gap: none identified.
8. **Specification reasoning.** Done: a library of safety and liveness rules, and a worked route
   from a transition system to a TM derivation. Covered by
   `proof_mode_leads_to_invariance_library` and
   `proof_mode_transition_systems_tm_specifications`. Gap: everything after the architecture
   report, which is left unfiled until that report exists.

Two further dimensions cut across the eight.

- **Trust, cost and diagnostics.** Done: every stage, from enumeration through the tableau to
  the proof-mode re-proof, reports in one documented schema; tests state the axiom set of
  representative proof-mode derivations; and there is a baseline for the size of the derivation
  terms the tactics build and for their elaboration time. `lintro` discharges through the
  deduction theorem, which transforms a whole derivation, so cost on long scripts is an open
  question. Covered by `proof_mode_axiom_audit_and_cost_baseline`.
- **Dual verification.** Done: a leaf the mode cannot close is answered with a countermodel from
  the library or the tableau, or handed to the ModelChecker where neither reaches; and
  proof-mode scripts are available to the dataset tooling in `BimodalTools/`. The countermodel
  half is covered by `proof_mode_countermodels_for_unclosed_leaves`; the dataset half has no
  filed record.

## Milestones

Forty-three milestones, M0 to M38, with M6, M9 and M14 split into parts. M24 to M38 are the
scorecard program: one milestone per record, each with the record's own edges. Each block has the same six
fields. A **hard dependency** is one without which the milestone's result cannot be stated or
proved. A **sequencing-only dependency** is an order kept for another reason: the two pieces of
work edit the same files, or running later saves rework.

Every milestone but M17 and M18 has a filed record, and the filed dependency edges are exactly the hard
dependencies plus the sequencing-only dependencies listed in each block, with one exception: M22
carries an edge on M18 for its generated table, and its theorems do not wait on it. A sequencing edge is
filed for one of three reasons: two records edit the same family files, the later record is
cheaper once the earlier has landed, or the later record reads a sweep's report first. No
edge is filed merely because two records touch the test suite or the guide: M0 gives each
operator family and interaction its own modules, test file and guide page, and every record
declares a `file_scope`.

### M0: Operator-family layout

- **Aim**: File every rule, tactic, test and guide page by the operator family or interaction its
  statement names, so that two milestones edit different files and a language extension adds
  modules without changing any.
- **Done when**: the pure-rule modules, the tactic modules, the acceptance tests and the guide
  pages follow the naming scheme of [proof-mode-architecture.md](proof-mode-architecture.md),
  with every existing example passing unchanged and no statement, proof or tactic behaviour
  changed; and every filed proof-mode record declares a `file_scope` in that layout.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none. It moves files that open contributions edit, so it runs
  after they are merged or declined.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_split_shared_test_and_guide_files`.

### M1: Bimodal scope core

- **Aim**: Make the modal and bimodal interaction principles usable inside scopes.
- **Done when**: a □ scope carries `□A` and `◇A` intact on request, with the TM⁺ stability
  mirror; □ facts cross into G and H scopes by MF and TF in both time directions; always and
  sometimes have introduction, use and case rules; the six perpetuity principles are derived
  by short scripts in the acceptance tests, citing nothing under
  `FormalSystem/Theorems/Perpetuity/`; and the core `ltemporalIntro` accepts every scope kind the
  scope chain names, carrying a `□` premise into a `G` scope without a separate `keeping` clause
  — `keeping` is the default rather than an extension.
- **Hard dependencies**: none. The first three records form an internal chain: each extends the
  scope rules the one before adds. The fourth extends that same chain and is sequenced after
  them; its brief is item 4 of the missing-rule list in
  `docs/development/proof-mode-adequacy-perpetuity.md`, measured there as
  `ltemporal_intro future using []` leaving an empty object context and the `△`/`▽` scope kinds
  being absent from the core form.
- **Sequencing-only dependencies**: M0, for the file layout.
- **Lane**: Rule theory, then Elaborators.
- **Filed record**: `proof_mode_s5_aware_box_scopes`, then `proof_mode_cross_modal_scopes_mf_tf`,
  then `proof_mode_always_sometimes_scopes`, then
  `proof_mode_core_temporal_intro_scope_kinds`. Of the contributed temporal rules, `G`/`H` carrying,
  as rows of the carrying table, and whole-judgment time reflection are the only two that
  gate-one scripts may use, each only once it is adopted into this milestone before the gate-one
  selection is fixed.

### M2: Leaf closure

- **Aim**: Let automation close the leaves the mode leaves open.
- **Done when**: a closing tactic built on `propDecide` closes the propositional leaves in the
  acceptance tests, discharging object assumptions first; it fails with a clear message
  otherwise, including on a TM⁺ goal; it yields a native derivation only and adds no axiom.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M0, for the file layout. The closer uses `propDecide` and deduction and no scope
  rule, so it runs beside M1; gate one still measures the mode with leaves automated because M3
  depends on both.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_close_leaves_with_automation`.

### M3: Gate one, first fragment sweep

- **Aim**: Measure the mode on the library fragments its first rule set covers.
- **Done when**: a selection of theorem entries from the library's `Boolean` and `ModalBoolean`
  fragments and from the Perpetuity section of `ModalTemporalBoolean`, the six principles
  included, is fixed before any script is written, with a stated reason for each entry: the
  rule, tactic or scope it exercises; the selection exercises every rule M1 and M2 provide;
  each entry is attempted in the mode under `BimodalLib/ProofMode/` against its registered statement,
  without citing its reference proof; every attempt has a diagnostic record; and a report gives
  the scorecard's per-entry measurements for the selection, as `## Gates` defines them, and
  ends with the missing-rule list. The selection is a development set, so the report carries no
  GO.
- **Hard dependencies**: M1, M2. The gate measures exactly that rule set. M18, which registers
  the entries, and M13, which fixes the records.
- **Sequencing-only dependencies**: none.
- **Lane**: Evaluation.
- **Filed record**: `proof_mode_reprove_perpetuity`.

### M4: Linear-time rules

- **Aim**: Give the mode linearity reasoning and full Until and Since rules.
- **Done when**: a tactic opens the three ordered cases for two eventualities or two Until or
  Since facts, in both time directions and both languages; Until and Since have introduction,
  one-step unfolding at `ZTime`, and an induction rule of which `forwardInvariantRule` is an
  instance; and `linvariant` is expressed through that induction rule.
- **Current state**: in place are Until and Since introduction, one-step contraction at every class
  and expansion at `ZTime`, backward induction at `ZTime`, `keeping` (carrying `G` and `H` facts
  across steps, through the carrying table), whole-judgment time reflection, and the strict
  leads-to layer. The one-step rules use `expand` and `contract`, which is the settled naming for
  this family — distinct from `lunfold`/`lfold`, the unrelated views pair of M16. The generalizing
  induction rule is a separate part of this milestone and remains open; see the proposed statement
  below.
- **Hard dependencies**: M3. Both records read the gate-one report first.
- **Sequencing-only dependencies**: inside M4, the case split is filed before the Until and
  Since rules. This is sequencing only for all three parts. The principles introduction and
  unfolding rest on (`left_mono_until_G`, `unfoldForward`, `unfoldBackward`,
  `unfoldBackwardSince`) take no linearity premise. The pure induction rule sits under
  `FormalSystem/Theorems/ProofMode/` at layer 2 and cannot import a tactic; what it takes of
  linearity is a theorem, `Axiom.linear_until` and `FormalSystem/Theorems/LinearityDerived.lean`,
  never the case-split tactic. This holds whatever the rule's formula is. The alternative leaves
  the induction rule's edge undecided until the rule is derived; its merit is caution about a
  formula nobody has derived, and it is rejected because the layer argument does not depend on
  the formula.
- **Lane**: Rule theory, then Elaborators.
- **Filed record**: `proof_mode_linearity_case_tactic`, then
  `proof_mode_until_since_intro_unfold_induction`.

The proposed statement of the induction rule, at `ZTime`, with guard `g`, event `e` (Lean
`Formula.untl g e`), strict operators and `X φ := untl ⊥ φ`:

```
⊢[ZTime] (X(e ∨ (g ∧ C)) → C) → G(X(e ∨ (g ∧ C)) → C) → (g U e → C)
```

The Since rule is its mirror by time reflection. Both a present premise and a `G` premise are
needed because `G` is strict, as in `forwardInvariantRule`. Putting `g := ⊤`, `e := ¬A` and
`C := ¬A` recovers `forwardInvariantRule` up to argument order: the premise body becomes
`X¬A → ¬A`, which at `ZTime` is `A → X A`, and the conclusion becomes `F¬A → ¬A`, that is
`A → G A`. The statement is proposed. It is argued by hand on ℤ and is not derived or
machine-checked; deriving it is the work of `proof_mode_until_since_intro_unfold_induction`.
Backward induction, from `G(Gφ → φ)` and `F(Gφ)` to `Gφ`, is in the library as
`futureBackwardInduction` and is a different rule: `forwardInvariantRule` is not an instance of
it, so it does not meet the done-when.

For the semantic argument on ℤ, fix a strict Until witness. The step premise proves `C` at
the witness's predecessor from the event. At earlier predecessors the guard and `C` hold
at the next point, so the same premise propagates `C` back to the current point. A native
derivation of the combined rule remains part of M4.

### M5: Gate two, temporal fragment sweep

- **Aim**: Measure the temporal rule set on the library and list what it lacks.
- **Done when**: a selection of theorem entries from `TemporalBoolean` and the rest of
  `ModalTemporalBoolean`, at Base and at ZTime, is fixed in advance with a stated reason for
  each, exercises every rule M4 provides, and includes at least four entries registered from
  each of `FormalSystem/Theorems/TemporalDerived.lean`,
  `FormalSystem/Theorems/ConnectDerived.lean` and `FormalSystem/Theorems/LinearityDerived.lean`
  with `tempLinearity` among them; each is attempted in the mode; and a report gives the
  scorecard's per-entry measurements, with independent and descended entries apart, plus every
  missing rule, each either added or named with a proposed follow-up description.
- **Hard dependencies**: M4. The set includes a linearity proof and Until proofs.
- **Sequencing-only dependencies**: M19, so that the set includes entries admitted from the
  tableau and not only hand proofs.
- **Lane**: Evaluation.
- **Filed record**: `proof_mode_reprove_temporal_slice`.

### M6a: Error-message coverage

- **Aim**: Test every error message the mode can produce.
- **Done when**: each `throwError` site in `FormalSystem/Automation/ProofMode/` has a negative
  test asserting its message with `#guard_msgs`, or is listed as unreachable with a reason, and a
  check fails when a site is added without a test.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M0, for the test layout. It tests the merged tactics and changes no rule, so
  it does not wait on gate one. Once its check is in, each later record covers its own error
  sites as it adds them.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_error_message_coverage`.

### M6b: Nested introduction patterns

- **Aim**: Let `lcases` and `lintro` take nested patterns.
- **Done when**: both tactics accept nested patterns — conjunction and disjunction destructuring
  to any depth, with an anonymous form — with acceptance tests, a negative test asserting the
  message for every malformed-pattern error, and a section in the basic guide page.
- **Not in scope**: the core `ltemporalIntro` brief — accepting every scope kind the scope chain
  names, with `keeping` as the default. M6b is Boolean-family, and pattern destructuring does not
  reach modal or temporal operators; that brief is filed under M1 as
  `proof_mode_core_temporal_intro_scope_kinds`.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M6a, whose check the new error sites must pass, and M3: the record follows
  the gate-one report, and the edge places it after M1, which edits the same elaborators. It runs beside M4.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_nested_intro_patterns`.

### M6c: Goal display

- **Aim**: Show named hypotheses and the object goal compactly.
- **Done when**: a goal view elides a hypothesis's object context only when it equals the goal's
  context, keeps a differing context visibly marked, and is documented in the guide.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M6b, stacked in the same stream; through it M3, whose module supplies real
  scripts to design the display against.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_goal_display`.

### M7: Frame coverage at Dense and RTime

- **Aim**: Expose the dense and real-time principles as proof-mode rules.
- **Done when**: DN at Dense, and PU, SEP and CO at RTime, each have a pure rule and a tactic
  whose frame certificate is solved when reflexive and otherwise shown as a goal, tested at a
  concrete and an abstract frame class in TM and TM⁺.
- **Hard dependencies**: none. `density` takes `Dense ≤ fc`, `coDerived` takes `RTime ≤ fc`,
  `prior_U_gap` and `sep` are axiom constructors at RTime, and the certificate pattern is the
  one `lstep` has.
- **Sequencing-only dependencies**: M3, so that the record follows the gate-one report. Nothing in the deliverable uses an
  Until or Since rule from M4 or anything from M6, so it runs beside M4 in its own family files.
- **Lane**: Rule theory, then Elaborators.
- **Filed record**: `proof_mode_dense_and_real_time_rules`.

### M8: One interface, rules proved once

- **Aim**: Prove each pure rule once over an object-level typeclass.
- **Done when**: TM and TM⁺ are two instances of the class; the duplicated TM⁺ rule proofs are
  deleted or reduced to instance fields; no elaborator names either language; and the acceptance
  suite passes unchanged.
- **Hard dependencies**: M5. The record says to extract the interface from the rule set as it
  stands after the adequacy tests.
- **Sequencing-only dependencies**: M7, so that the interface is extracted having seen a Dense and an RTime rule;
  M6b and M6c, because this milestone rewrites every elaborator. It is the one point where the
  streams join: nothing that edits either ProofMode directory runs beside it.
- **Lane**: Rule theory and Elaborators together.
- **Filed record**: `proof_mode_abstract_frontend_interface`.

### M9a: Minus instance and language accounting

- **Aim**: Extend the mode to the other object languages that can support it.
- **Done when**: the Minus calculus has a proof-mode instance with acceptance tests, and every
  directory matching `FormalSystem/*Language/` is accounted for in the guide, by an instance or
  by a stated reason.
- **Hard dependencies**: M8.
- **Sequencing-only dependencies**: M9b, which owns the Star and Open metatheory, so that the accounting here
  cites a theorem or a written obstruction.
- **Lane**: Rule theory.
- **Filed record**: `proof_mode_instances_other_languages`. The Minus deduction theorem is
  `FormalSystem/Theorems/MinusDeduction.lean`, at layer 2, with
  `FormalSystem/Theorems/MinusTemporalDerived.lean` beside it; both keep their
  `FormalSystem.Metalogic.Conservativity` namespace, since this ruling is about layer and file
  location and says nothing about naming. The Minus pure-rule module sits under
  `FormalSystem/Theorems/ProofMode/` as the TM and TM⁺ modules do. Both files import layer 0 only
  and every importer is at layer 3, so that siting creates no upward edge. Two alternatives are
  rejected. The instance at layer 3, beside the theorem, moves no file and regenerates no
  inventory; it puts one language's rule module
  outside the Rule-theory lane and makes the naming scheme carry an exception. Moving the
  theorem into `FormalSystem/MinusLanguage/` leaves it at layer 3, because `ORGANISATION.md`
  gives a language-directory file the layer of its origin directory, as
  `MinusLanguage/Soundness.lean` has.

### M9b: Deduction theorems for Star and Open

- **Aim**: Supply the metatheory a Star or Open instance needs.
- **Done when**: each of the Star and Open calculi has a proved deduction theorem, generalized K
  and context substitution, or a written reason why it cannot.
- **Hard dependencies**: none. This is metatheory about the calculi and needs no interface.
- **Sequencing-only dependencies**: none.
- **Lane**: Metatheory.
- **Filed record**: `proof_mode_deduction_theorems_star_open`. Its Open half follows the standing
  ruling that places the L^▷ line behind L⁺ critical-path work.

### M10: Safety and liveness library

- **Aim**: Provide the standard rules for invariance and leads-to.
- **Done when**: leads-to is defined as a named abbreviation with present-inclusive operators
  and related to the strict form `lprogress` uses; invariance, leads-to transitivity and
  disjunction, and finite-family well-founded progress exist as pure rules with tactics for TM
  and TM⁺; with worked examples and a guide section.
- **Hard dependencies**: M4 and M5. The library builds on the induction rule and on the
  missing-rule list.
- **Sequencing-only dependencies**: M8, so that each rule is proved once over the interface. The done-when names
  TM and TM⁺ only and uses no other-language instance, so M9a is not a predecessor.
- **Lane**: Rule theory, then Elaborators.
- **Filed record**: `proof_mode_leads_to_invariance_library`. The contributed strict leads-to
  rules are the layer beneath the present-inclusive definition, labelled as the strict layer,
  and the inclusive rules are proved from them. Strict as the base matches the primitive
  operators and needs no unfolding of a definition; it is rejected because `G(φ → Fψ)` says
  nothing about the present, so reflexivity and introduction from an implication fail for it.

### M11: Transition-system architecture report

- **Aim**: Decide how a transition system is verified against a TM specification.
- **Done when**: a report under `docs/development/` gives a recommended architecture, the
  smallest worthwhile first case study, and proposed descriptions for the work that follows.
- **Hard dependencies**: M10, for the assessment of which rules carry the arguments.
- **Sequencing-only dependencies**: none. The survey of Veil and of the ModelChecker's role
  depends on no rule and can be drafted at any time.
- **Lane**: Research and writing.
- **Filed record**: `proof_mode_transition_systems_tm_specifications`.

### M12: Adoption

- **Aim**: Turn GO under the scorecard into a working practice.
- **Done when**: the guide states which kinds of new derivation are to be written in the mode
  and what "default" means given the layer order; a theorem entering the library is required to
  come with a proof-mode script or a recorded failure class; and at least one module outside the
  tests and the library's sweeps is proved in the mode.
- **Hard dependencies**: M37 with GO: the five criteria of `## Gates` met on the held-out set,
  as M37's report records.
- **Sequencing-only dependencies**: M3, whose report and missing-rule list the record reads.
- **Lane**: Research and writing, then Evaluation.
- **Filed record**: `proof_mode_adoption_after_perpetuity_verdict`.

### M13: Diagnostics standard, trust and cost baseline

- **Aim**: Fix the records every stage reports in, and know what proof-mode derivations depend
  on and what they cost.
- **Done when**: the record schema of [theorem-library.md](theorem-library.md) exists with the
  command that emits the re-prove and compare records, and each field is documented under
  `docs/`; a test module asserts the axiom set of at least one derivation per tactic family in
  TM and TM⁺, on the pattern of `Tests/BimodalTest/WalkthroughAxioms.lean`; and a recorded
  baseline gives derivation-term size and elaboration time for the acceptance examples and for
  one long script with nested `lintro`, with the command that reproduces it.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M0, for the test layout.
- **Lane**: Evaluation.
- **Filed record**: `proof_mode_axiom_audit_and_cost_baseline`.

### M14a: Closers from the decision procedures

- **Aim**: Close non-propositional leaves with the proved decision procedures.
- **Done when**: it is established which procedures under `FormalSystem/Metalogic/Decidability/`
  return a derivation and not only a validity verdict; and for each that does, the leaf closer
  uses it and yields a native derivation, with tests and no `native_decide`.
- **Hard dependencies**: M2, which provides the closing tactic to extend.
- **Sequencing-only dependencies**: M8, which rewrites the closer's elaborator. The research half depends on
  neither.
- **Lane**: Metatheory, then Elaborators.
- **Filed record**: `proof_mode_decision_procedure_leaf_closers`. Completeness of proof extraction is
  not a prerequisite: a closer may fail.

### M14b: Refutation of unclosed leaves

- **Aim**: Answer a leaf the mode cannot close with a countermodel.
- **Done when**: a failed leaf is looked up in the countermodel half of the library and, failing
  that, decided by the tableau, and a countermodel of a stated grade is reported against the
  leaf; a leaf outside the tableau's language can be exported in a form the ModelChecker
  accepts, and what it returns is reported the same way. A countermodel is a diagnostic; it
  never closes a goal.
- **Hard dependencies**: M20, which defines the entries and their grades. M11 for the
  ModelChecker half only: its report fixes the division of labour.
- **Sequencing-only dependencies**: M14a, so that an unclosed leaf is measured against the full closer.
- **Lane**: Library, then Elaborators.
- **Filed record**: `proof_mode_countermodels_for_unclosed_leaves`.

### M15: Reference-manual chapter

- **Aim**: Document the mode in the paper sources.
- **Done when**: a chapter under `typst/` states the rules the tactics implement and the
  scope-safety guarantee, compiles, and passes the chapter-quality check.
- **Hard dependencies**: M5. The chapter documents the rule set as it stands after both gates.
- **Sequencing-only dependencies**: M8, which deletes the TM⁺ rule copies and restates every rule over the
  interface; a chapter grounded in declaration names is written against the names that remain.
- **Lane**: Research and writing.
- **Filed record**: `proof_mode_reference_manual_chapter`.

### M16: Views tier

- **Aim**: Separate changing how a formula is written from proving anything.
- **Done when**: every defined operator in TM and TM⁺ has a row in one view table, and the pair
  `lunfold` and `lfold`, each taking a view name, folds and unfolds it using definitions and
  formula equalities only, with no axiom, rule, context or frame class; the table holds the rows
  contributed with M17; the operator matching the elaborators use rests on the same table; and
  the tier sits at layer 0 or 1, outside `FormalSystem/Automation/ProofMode/`, below the
  derivation tactics, and imports none of them.
- **Current state**: done. The table and the `lunfold`/`lfold` pair are at
  `FormalSystem/Tactic/FormulaViews.lean`, at the layer-0-or-1 position the architecture record
  requires, under an `assert_not_exists` guard naming the `DerivationTree` of
  `FormalSystem/ProofSystem/Derivation.lean`, which enforces the layer condition mechanically. The twenty temporal rows and the retirement of
  `ltemporal_dual` are no longer confined to a contribution branch: both landed, and
  `git grep ltemporal_dual` over `FormalSystem/` and `Tests/` returns nothing.
  The completeness gap is closed. The registry holds 60 rows over 34 `register_lview_sig` lines,
  covering 29 of `Formula`'s 30 measured defined operators and 31 of `PlusFormula`'s 32 — the
  Boolean derived connectives among them, and the biconditional now a signature operator
  (`Sig.iff`) available at both types. The one uncovered declaration at each type is
  `reflectTime`, which matches the shape of a derived operator but is a structural recursion over
  the whole formula tree, so its expansion is not a one-layer equation; no primitive constructor
  has a row either. A views-only test module outside the derivation test tree pins
  `#print axioms` at *does not depend on any axioms* for theorems proved by the two tactics
  alone, three `run_elab` checks pin the registry against the operator tables, and
  `docs/user-guide/formula-views.md` states the tier boundary. Two items are recorded as owed
  under `## Owed by the views tier` in `records/proof-mode-architecture.md`: positions for the
  nine linear-but-positionless rows, and a named-label form of the two tactics.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M0, for the layout. M17 is merged or declined before M0
  runs, so its rows exist when the tier is built. The always and sometimes part of M1 and
  M8 are ordered after it: both state rules about defined operators directly.
- **Lane**: Elaborators, in files at layer 0 or 1 and not in that lane's tactic directory.
- **Filed record**: `proof_mode_views_tier`.

### M17: Logical rewriting

- **Aim**: Replace a subformula under modal and temporal operators by a derivably implied or
  equivalent one, with the justification checked at every scope it passes.
- **Done when**: rewriting and a bounded simplifier exist as derivation-tier tactics over one
  congruence step per operator, separate from views: the formula-equality path is outside
  `lrewrite` and `lsimp` and is exposed through `lunfold` and `lfold`, with the first rows of
  the view table; errors from a supplied rule surface to the user; and at least one library
  entry in a sweep is shorter with them, shown by a second run of the gate-one selection with
  `lrewrite` and `lsimp` permitted and reported apart from the gate-one measurements.
- **Current client**: the statement of `Perpetuity.boxDne` is proved by two tactics,
  `lrewrite ← doubleNegation A (path := [boxBody])` then `lexact h`, against five steps in the
  hand proof. The saving is in the proof script and not in the proof term, which is larger for
  the rewrite variant. `boxDne` itself keeps its hand proof; the variant is an example in
  `Tests/BimodalTest/Automation/ProofMode/ModalBooleanTest.lean`. The full comparison waits on
  the M3 selection.
- **Hard dependencies**: none for the tactics. The second run waits on M3's sweep.
- **Sequencing-only dependencies**: none. It is merged or declined before M0 runs; M16 follows
  M0 and takes over the view rows contributed here.
- **Lane**: Rule theory, then Elaborators.
- **Filed record**: none; merged. Its tactics are outside the gate-one scripts and the
  gate-one measurements.

### M18: Library layout and registry

- **Aim**: Give the theorem library its layout by fragment and register what is already proved.
- **Done when**: `BimodalLib` builds; the fragment of a formula is computed for `Formula` and
  `PlusFormula`; every closed derivation under `FormalSystem/Theorems/` outside its `ProofMode/`
  directory is registered with its statement fragment, frame class and substitution class, and a
  check fails when one is added unregistered; a re-proof is elaborated against the type of the
  registered statement; a conjecture can be registered as a statement with a status and no
  proof term; and a generated index lists the entries by fragment, with every box law that lacks
  its diamond dual.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none. It edits no file under either ProofMode directory.
- **Lane**: Library.
- **Filed record**: none; implemented. `BimodalLib` is a Lake library outside
  `defaultTargets`, with an import-direction check that `FormalSystem` never imports it;
  [docs/reference/bimodal-lib.md](../docs/reference/bimodal-lib.md) describes it.

### M19: Tableau pipeline into the library

- **Aim**: Fill the fragments the tableau covers from its verdicts.
- **Done when**: one command enumerates the formulas of `Boolean`, `ModalBoolean`,
  `TemporalBoolean` and `ModalTemporalBoolean`, in the cells whose operator set is within `□`,
  to a stated bound at each frame class the tableau accepts, and runs them through the stages
  of [theorem-library.md](theorem-library.md); each
  valid formula with an extracted derivation is admitted as a schema unless an existing entry
  subsumes it; every other verdict is registered as a conjecture with its reason; and each stage
  emits its diagnostic records.
- **Hard dependencies**: M18, for the registry, and M13, for the records.
- **Sequencing-only dependencies**: none. It reuses the enumerator and the decision entry points
  under `BimodalTools/` and adds no rule.
- **Lane**: Library.
- **Filed record**: `theorem_library_tableau_pipeline`.

### M20: Countermodel library

- **Aim**: Keep every refuted inference with a checked refutation.
- **Done when**: a countermodel entry records an inference, a frame class, a model and a proof
  of non-validity at one of the three grades; the hand-built refutations in the language
  directories and the independence results are registered; gated tableau refutations and
  accepted certificates are admitted; an ungated verdict stays a conjecture and is never
  admitted; a
  refuted near miss and the theorem it bounds name each other; and an inference can be looked up.
- **Hard dependencies**: M18.
- **Sequencing-only dependencies**: M19, which supplies the tableau-fed entries.
- **Lane**: Library.
- **Filed record**: `theorem_library_countermodels`.

### M21: Entries for the stability operator — LANDED

- **Aim**: Populate and sweep the entries that name `⊡`, which the tableau does not reach.
- **What exists**: the L⁺ registry row `BimodalLib.PlusTheoremEntry`, whose `proof` field takes
  the substitution class's own demand as a premise, so a restricted law filed as `schematic` is
  a type error; `register_plus_theorem`, which INFERS that class from the registered
  declaration's own `Prop` premises and refuses an unrecognized shape; the fourth `SubstClass`
  value `pure future past` the pasting schemata need; 39 L⁺ rows across
  `BimodalLib/Theorems/ModalBoolean/Stability.lean` and
  `BimodalLib/Theorems/ModalTemporalBoolean/Stability.lean` — the collapse as a derivation with
  its helpers, AS, the S5 family of `⊡` and of `⟐`, MS, the `□ ↦ ⊡` relabelling transfer with a
  counterpart for every `□`/`◇` row, PS, US, FS, GS, and the `Will`/`will`/`Could`/`could`
  principles; a second `assert_registry_complete` invocation aimed at those modules, so the L⁺
  half of the registry is complete by construction rather than by hand; the two-directional
  near-miss pairing, checked by `assert_near_miss_targets_resolve`'s reciprocal arm against each
  row's `boundedBy` list; the conjecture `stabCollapseDerivable` retired as `derived`, naming
  the entry that answers it; and a nine-script TM⁺ sweep with its report.
  - The design is described in
    [docs/reference/bimodal-lib.md](../docs/reference/bimodal-lib.md)'s registry and
    countermodel sections. The sweep's measurements, its missing-rule list and the three
    measured channel refusals are in
    [proof-mode-sweep-stability.md](../docs/development/proof-mode-sweep-stability.md), which
    carries no verdict.
- **What remains**: the two past mirrors of the pasting table, SS (`snce_dstab_valid`) and PS
  with its conjuncts exchanged (`paste_valid'`), are not entered. Both route through
  `time_reflection` onto `reflectTime` of a `dstab` formula and are unprobed. Nothing
  downstream depends on them: the four pasting laws entered cover the pairing, and the two
  countermodels that bound a pasting law both bound GS.
- **Hard dependencies**: M18, and M1 for the `⊡` scopes.
- **Sequencing-only dependencies**: M3, so that the sweep follows the gate-one report; M8, so that the
  shared S5 statement is proved once; M20, for the pairing. The entries are sections of the
  `ModalBoolean` and `ModalTemporalBoolean` fragments, by the layout of
  [stability-operator-family.md](../docs/development/stability-operator-family.md).
- **Lane**: Library, then Evaluation.
- **Filed record**: `theorem_library_stability_entries`.

### M22: Conservativity along every edge

- **Aim**: Settle, for each fragment, whether its logic is conserved by every larger one, so
  that filing by smallest fragment is a theorem where it holds and a recorded convention where
  it does not.
- **Done when**: each conservativity edge is proved, by a translation that is the identity on
  the smaller cell and carries every derivation of the larger logic into the cell, with the
  argument stated once in parametric form and instantiated per edge; or is refuted, with the
  countermodel entered; or is a registered conjecture with a named obstruction; the table is
  generated from the theorems; and no theorem entry has a proof fragment larger than its
  statement fragment without a recorded reason. The table is in `BimodalLib/INDEX.md`.
- **Hard dependencies**: none for the theorems. M18 for the generated table and the check on
  entries.
- **Sequencing-only dependencies**: none. It works under `FormalSystem/Metalogic/` and edits no
  proof-mode file.
- **Lane**: Metatheory.
- **Filed record**: `theorem_library_fragment_conservativity`. The edges out of
  `TemporalBoolean` at `Dense`, `ZTime` and `RTime`, and the repaired edge at `Base`, are open
  and are proposed as a record of their own: the translation that reads `□` as `always`, with
  the S5 laws of `always` derived inside the temporal cell. See
  [theorem-library.md](theorem-library.md).

### M23: The place of the stability operator

- **Aim**: Decide whether `⊡` belongs in the Modal family or in a family of its own.
- **Done when**: a report under `docs/development/`,
  [stability-operator-family.md](../docs/development/stability-operator-family.md), weighs the
  two layouts against the three
  facts about `⊡` in [theorem-library.md](theorem-library.md), states whether the operators of
  the Open and Nomic languages are further instances of the parameterized necessity laws,
  recommends one layout, and lists the changes to the two records and to the filed records if
  the recommendation is a separate family.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none. M0, M8, M18 and M21 take the layout from the report,
  which files `⊡` under Modal, and none carries an edge on it.
- **Lane**: Research and writing.
- **Filed record**: `investigate_stability_as_modal_family`.

### M24: The adequacy scorecard

- **Aim**: State the adequacy gates as a scorecard, so that GO is judged by measures that have
  a value for every entry.
- **Done when**: `## Gates` states brevity, informativeness and utility with their criteria and
  reported columns, the citation rule, the sampling protocol and the GO thresholds; this section
  and `## Filed records` carry one milestone per record of the scorecard program, M24 to M38;
  M12's criterion is stated against the scorecard; and no record of the program contradicts
  `## Gates`.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none.
- **Lane**: Research and writing.
- **Filed record**: `proof_mode_adequacy_scorecard_ruling`. The thresholds are the user's
  ruling.

### M25: Style-free measures in the diagnostic records

- **Aim**: Give every re-prove and compare record the measures the scorecard reads.
- **Done when**: a record carries the script's and the reference's token counts, by the counter
  `## Gates` defines; the reference's term size beside the script's; built and reference
  derivation sizes and heights for a schematic statement, found by instantiating its formula
  binders at distinct fresh atoms and its frame class at the weakest class the declaration
  admits; the built and the reference axiom-schema profiles; the proof-mode rules used, read
  from the script's elaborated term; and the content tokens; each is derived by the emitter and
  never taken from a caller argument; a forced sweep reports a derivation size for every
  schematic entry; and `docs/reference/diagnostics.md` documents each field, with a test pinning
  one whole record.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none.
- **Lane**: Evaluation.
- **Filed record**: `diagnostics_style_free_measures`.

### M26: Derived outcomes and refusal records

- **Aim**: Derive the outcome a script's author would otherwise type, and record an entry that
  does not close.
- **Done when**: the emitter derives the outcome and the escape size from the enclosed
  command's syntax and elaborated value, with the failure class an optional argument checked
  against the derived outcome; a declaration-free record form emits a `not_closed` record from a
  registered statement name, a failure class and a message; the selected gate-two entries that
  did not land are recorded in that form, so that reach is computed from records; `reprove`
  emits both the re-prove and the compare record; and no entry module carries a hand-typed
  outcome.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M25, which edits the same emitter.
- **Lane**: Evaluation.
- **Filed record**: `diagnostics_derived_outcome_and_refusal_records`.

### M27: Persistent records and the sweep in CI

- **Aim**: Make the sweep readable from a cached build, and run it on every change.
- **Done when**: each record is stored in a persistent environment extension at elaboration
  time; an executable writes the dataset from the extension, stamped with the commit it was
  built at, and the sweep script is a wrapper over it; a clean cached build yields the same
  dataset as a forced build with timings zeroed; per-module ceilings on built term size and on
  heartbeats are committed and checked, each with a negative control; and the sweep is a CI
  step and part of `scripts/verify-all.sh`.
- **Hard dependencies**: M26, whose record forms the extension stores.
- **Sequencing-only dependencies**: none.
- **Lane**: Evaluation.
- **Filed record**: `diagnostics_persistent_records_and_ci_sweep`.

### M28: Baseline under the scorecard

- **Aim**: Measure the existing entries under the scorecard before the rule set changes.
- **Done when**: the sweep is run over the gate-one, gate-two and stability entries with the
  measures of M25; the three reports under `docs/development/` give the token ratio as a
  per-entry distribution, built over reference derivation nodes, schema containment, content
  share, rule coverage read from the built term, and the raw invocation column; the stability
  entries are reported apart as a TM⁺ reach gap; the pages name the entries whose reference
  only composes lower lemmas; and every figure is reproduced by the one sweep command at a
  stamped commit.
- **Hard dependencies**: M24, for the scorecard, and M27, for the sweep.
- **Sequencing-only dependencies**: none.
- **Lane**: Evaluation.
- **Filed record**: `proof_mode_adequacy_baseline_under_scorecard`.

### M29: Sampling and the held-out set

- **Aim**: Draw the measured entries by a seeded sample, and keep a set no rule is tuned on.
- **Done when**: a sampler reads the registry through the library index, stratifies as
  `## Gates` requires with the secondary strata it fixes, and draws a seeded sample that
  excludes every statement with a script; the draw is committed with its seed, its strata and
  its per-entry split; the selections of M3 and M5 are declared development; the sweep reports
  development and held-out figures apart and refuses to fold them; two runs with one seed are
  byte-identical; and a negative control shows the sampler rejecting a statement that has a
  script. The sampler writes no script.
- **Hard dependencies**: M24, for the protocol.
- **Sequencing-only dependencies**: M27, which edits the same sweep script.
- **Lane**: Evaluation.
- **Filed record**: `proof_mode_adequacy_sampling_and_holdout`.

### M30: Metamorphic tests — LANDED

- **Aim**: Test invariances of a script that need no oracle.
- **Done when**: a command elaborates one script against transformed statements under five
  relations: time reflection, substitution, renaming of hypotheses, parity across the calculi
  with an instance, and frame monotonicity; each relation has a negative control; at least one
  script per operator family runs under all five; and a relation the mode does not satisfy is
  recorded as a finding with a pinned refusal. The module is
  `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean`.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_metamorphic_tests`.

### M31: Reach on the labelled benchmark — LANDED

- **Aim**: Measure the reach of the mode's closers on a corpus nobody chose for the mode.
- **Done when**: a `BimodalTools` module states each benchmark row as a native judgment at its
  frame class and runs the closers on it, reporting per row whether it closed, the refusal
  class, the heartbeats and the built term size; valid rows give a closure rate by fragment and
  by depth; no invalid row closes; and a committed fixture exercises the harness without the
  dataset. The report is
  [proof-mode-reach-benchmark.md](../docs/development/proof-mode-reach-benchmark.md). Its
  figure is the reach of the closers alone and is distinct from the reach criterion of
  `## Gates`.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none.
- **Lane**: Evaluation, in `BimodalTools/`.
- **Filed record**: `proof_mode_benchmark_reach_measurement`.

### M32: Library-replay citation

- **Aim**: Let a script cite what its reference may cite.
- **Done when**: the citation check in `BimodalLib/ProofMode/Complete.lean` is a
  dependency-order check that implements the citation rule of `## Gates`, in place of the
  `bannedNamespaces` list; it has a negative control for a citation of the statement and one
  for a citation of a descendant; a script whose body is one term composing cited results has
  the outcome `closed_by_citation`; each development entry whose reference only composes lower
  lemmas has a citing script, with its non-citing script beside it as the unfactored
  measurement; the sweep reports citing and non-citing variants apart; and the guide documents
  the rule.
- **Hard dependencies**: M24, for the rule.
- **Sequencing-only dependencies**: M26, which edits the same entry modules and record file.
- **Lane**: Evaluation.
- **Filed record**: `proof_mode_library_replay_citation`.

### M33: Boolean entry and exit forms

- **Aim**: Remove the ceremony at the entry and exit of a script, with no new logical rule.
- **Done when**: `lintro` takes one or more patterns and first introduces a leading Lean binder
  over a formula or a frame class; `lapply h with h1 h2` supplies premises by name, and closes
  a premise goal that is syntactically a hypothesis in scope; `lassumption` closes a goal by
  any hypothesis in scope; automatic closing is by exact syntactic match after weakening, never
  by search, and leaves a goal it cannot close untouched; and each form has a positive and a
  negative test, a pinned message for every refusal, and a section in the guide.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: none.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_boolean_entry_exit_ceremony`.

### M34: Scope defaults

- **Aim**: Make the bare scope forms the common case.
- **Done when**: `lmodal_intro` and `ltemporal_intro` with no scope word read the scope kind
  from the goal's head operator; with no `using` or `keeping` clause, every hypothesis with a
  row in the carrying table is carried under its own name, and one headed by the scope's own
  operator is also stripped; carrying does not enlarge the built derivation for a fact the body
  never uses, measured on the acceptance scripts; the plain `ltemporal_intro` accepts `always`;
  the axiom-audit rows do not widen; and each bare form has a positive and a negative test.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M33, which edits the same error-coverage manifest.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_scope_defaults_infer_and_carry_all`.

### M35: Congruence for every operator, and negation tactics

- **Aim**: Let rewriting enter every registered operator, `always` and `sometimes` among them,
  and give negation its own tactics.
- **Done when**: a position row can be backed by a proved congruence rule; `always`,
  `sometimes` and the nine argument-linear operators without a row each have one, with its
  polarity and scope demand and its rule proved under
  `FormalSystem/Theorems/ProofMode/Congruence/`; `lsimp` rewrites a fact under `always`;
  `lcontrapose` turns `A → B` into `¬B → ¬A` at the goal and at a hypothesis; `lpush_neg`
  drives negation inward through every registered operator by its duality and terminates; and
  both tactics have positive and negative tests with pinned messages.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M34, which edits the same error-coverage manifest, and M30,
  which edits the same test aggregator.
- **Lane**: Rule theory, then Elaborators.
- **Filed record**: `proof_mode_congruence_all_operators_and_negation_tactics`.

### M36: Mirror and dual generators

- **Aim**: Prove a statement and its time mirror or its dual once.
- **Done when**: `lmirror using thm` closes a goal that is the time reflection of the cited
  theorem's statement, and its refusal names the first subformula at which the two differ;
  `ldual using thm` closes a goal that is the contrapositive dual of the cited theorem at
  negated arguments; a command states and proves the mirror or the dual of a named declaration
  under a derived name; the number of registered statements that are exactly the reflection or
  the dual of another is measured from the registry and stated in the guide; and each form has
  a positive and a negative test.
- **Hard dependencies**: M35. `ldual` works by contraposition and duality normalization.
- **Sequencing-only dependencies**: none.
- **Lane**: Elaborators.
- **Filed record**: `proof_mode_mirror_and_dual_generators`.

### M37: Rescore and verdict

- **Aim**: Measure the mode on the held-out set after the redesign, and record the verdict.
- **Done when**: every development entry module is rewritten with the forms of M32 to M36, an
  earlier script kept as a labelled variant only where the scorecard reports the unfactored
  measurement; one script is attempted for each held-out entry, with no rule added in response
  to a refusal and each refusal recorded in the declaration-free form of M26; a report under
  `docs/development/` gives the scorecard on the held-out set, the development set before and
  after beside it, and the verdict against the thresholds of `## Gates`; the verdict is
  recorded in this document with what it opens; the held-out set is scored exactly once; and
  the metamorphic command of M30 passes on every rewritten script.
- **Hard dependencies**: M28, M29, M30, M31, M32 and M36: the baseline, the held-out set, the
  metamorphic command, the benchmark reach figure, the citation rule and the last of the
  redesigned tactics. M33, M34 and M35 reach it through M36.
- **Sequencing-only dependencies**: none.
- **Lane**: Evaluation.
- **Filed record**: `proof_mode_rescore_after_redesign_and_holdout`.

### M38: Handshake case study

- **Aim**: Work the transition-system route that M11's report describes.
- **Done when**: a test module states the three-state sequential handshake as a finite TM
  theory in the derivation context at `ZTime`; its safety goal closes through `linvariant` and
  its liveness goal through `lprogress`, both with no term-mode escape; a perturbed variant's
  underivable liveness goal is recorded as unclosed with its failing leaf named, and the leaf
  is answered by the protocol the report prescribes; each script has a diagnostic record; and a
  new section of
  [proof-mode-transition-systems.md](../docs/development/proof-mode-transition-systems.md)
  states the outcome and every place the rule set forced a workaround.
- **Hard dependencies**: none.
- **Sequencing-only dependencies**: M36, which edits the same test aggregator.
- **Lane**: Elaborators, in the test tree, then Research and writing.
- **Filed record**: `proof_mode_handshake_transition_system_case_study`.

## Dependency picture

Hard dependencies only.

```
M13 --+
M18 --+
M1 ---+--> M3 (gate) --+--> M4 --> M5 (gate) --+--> M8 --> M9a
M2 ---+                |      |                +--> M10 --> M11
 |                     |      +--------------------^
 |                                             +--> M15
 +--> M14a

M18 --+--> M19   (also M13)
      +--> M20 --> M14b   (M11 for its ModelChecker half)
      +--> M21   (also M1)

M26 --> M27 --+
M24 ----------+--> M28 --+
M24 --> M29 -------------+
M24 --> M32 -------------+
M35 --> M36 -------------+--> M37 (verdict) --> M12   (on GO)
M30 ---------------------+
M31 ---------------------+

No hard predecessor: M0, M1, M2, M6a, M6b, M6c, M7, M9b, M13, M16, M17, M18, M22, M23,
                     M24, M25, M26, M30, M31, M33, M34, M35, M38
```

Filed edges among M0 to M16, hard and sequencing together, as five streams that join at M8.

```
M0 --+--> M16 --> (M1, third record; M8)
     +--> M1 (three records) --+
     +--> M2 ------------------+--> M3 (gate) --+--> M4 --> M5 (gate) --+
     +--> M13 -----------------+                +--> M7 ----------------+
     +--> M6a ----------------------------------+--> M6b --> M6c -------+--> M8
                                                +--> M12

M8 --+--> M9a   (also after M9b, which has no predecessor)
     +--> M10 --> M11 --+
     +--> M14a ---------+--> M14b
     +--> M15
```

The library is a sixth stream beside these. M18 runs from the start and feeds M3; M19 and M20
follow it and run beside everything, since they edit `BimodalLib/` and `BimodalTools/` only; M21
follows gate one. M22 is metatheory and M23 is a report; both run from the start.

The scorecard program, M24 to M38, is a seventh stream. Its filed edges, hard and sequencing
together:

- M25, then M26, then M27. M28 and M29 each follow M24 and M27.
- M32 follows M24 and M26.
- M33, then M34, then M35, which also follows M30; then M36. M38 follows M36.
- M37 follows M28, M29, M30, M31, M32 and M36. M12 follows M37.

M17 has no filed record and so no filed edge. Its order is M17, then M0, then M16: M0 runs after
the open contributions are merged or declined, M17 among them, and M16 follows M0 and takes
over the view rows M17 contributes. Two other orders are rejected. Building M16 first and
rebasing M17 onto it lets the tier's owner design its surface, but it drops M16's edge on M0,
writes the tier in a layout M0 then moves, and holds a contribution on unscheduled work.
Merging M17 with `lrewrite` still handling formula equalities and separating later is the
fastest merge, and it puts one tactic name serving two tiers into the library.

What can run at once: M17, M9b, M18, M22 and M23 from the start, and M0 once M17 is merged or
declined; then M1, M2, M13, M6a and M16, with M19
and M20 once M13 and M18 have landed; after gate one M4, M7, M6b then M6c, and M21;
after M8 the four branches above. In the scorecard program M24, M25, M30, M31 and M33 run from
the start. The diagnostics chain M25, M26, M27 and the tactic chain M33, M34, M35, M36 run
beside each other. M28, M29 and M32 follow M24 and their diagnostics predecessor, M38 follows
M36, and M37 is last. M12 opens on GO at M37.

M10 depends on M4 directly and through M5. The milestones with no hard predecessor:

- M0 moves files into the family layout and changes no rule.
- M1 extends the merged scope rules.
- M2 rests on `propDecide`, which is in the library.
- M6a, M6b and M6c work on the elaborators as they stand.
- M7 exposes principles the library has, behind the certificate pattern `lstep` has.
- M9b is metatheory about two calculi.
- M13 measures the merged tactics.
- M16 uses definitions only, and M17 uses rules the library has.
- M18 registers proofs that exist.
- M22 is metatheory about the fragments, and M23 is a report.
- M24 rewrites this document.
- M25 and M26 extend the record emitter as it stands.
- M30 and M31 measure the merged tactics.
- M33, M34 and M35 extend the merged elaborators and rules.
- M38 works a documented route with the rules the library has.

## Gates

The mode is judged by a scorecard. Each row compares one proof-mode script with the reference
proof of the same registered statement, and the rows are read in three dimensions: brevity,
informativeness and utility. Each dimension has criteria, which GO depends on, and columns that
are reported and carry no threshold. An entry whose only reference proof is extracted from the
tableau counts toward reach and the missing-rule list and has no brevity row.

### Brevity

- **Measure**: the per-entry ratio of script tokens to reference tokens.
- **Token**: a leaf of the parsed syntax tree of the declaration's body after its first `:=`.
  A leaf is an atom, an identifier or a literal. Doc comments are excluded, and one counter is
  applied to both sides. Lean lexes a dotted chain such as `φ.neg.diamond.always` as one
  identifier, so a dotted name is one token.
- **Win, tie, loss**: an entry is a win when its ratio is below 1.0, a tie at 1.0 and a loss
  above 1.0.
- **Reported as**: the median, the quartiles and the win, tie and loss counts over entries.
- **Criteria**: the median, the third quartile and the share of entries won, at the thresholds
  under [GO](#go) below.
- **Not a criterion**: a sum of tokens over entries. A sum may appear in a table. As a criterion
  it lets a few long references decide the result for every other entry.

The unit is not fully independent of style: a term body restyled as `by exact t` gains two
tokens.

### Informativeness

- **Criterion**: the share of evaluable entries in which the reference's axiom-schema set is
  contained in the built derivation's. An axiom-schema set is the set of object-level `Axiom`
  schemas at the leaves of a derivation. It is distinct from the Lean-level axioms
  `#print axioms` reports.
- **Evaluable**: an entry is evaluable when both derivations can be instantiated and their
  leaves counted. The evaluable count is reported beside the share. An entry closed by leaf
  automation may not be evaluable.
- **Reported only**: content share, the identifier and literal leaves of a body over all its
  leaves, for the script and for the reference.

Equality of the two schema sets is rejected as the criterion. The mode's rules route through
schemas the author never names, so equality would count every such schema against the script.
Containment still fails when a script reaches the statement with fewer schemas than its
reference, and a report lists each such entry by name. Content share is rejected as a criterion
because it separates two styles and not good scripts from poor ones: a script spends tokens on
tactic keywords and bullets where a reference spends them on formula ascriptions.

### Utility

- **Criterion**: reach, the share of planned entries that close in the mode with no term-mode
  escape. The planned entries are those of a set fixed before any script is written. An entry
  that does not close emits no closing record, so reach is computed against the planned count
  and never from the landed records alone. Leaf automation is not an escape.
- **Reported only**: built derivation nodes per script token, and built derivation nodes over
  reference derivation nodes.

Nodes per token is rejected as a criterion because it rises with derivation bloat: a script
whose tactics build a larger derivation of the same statement scores higher. Built over
reference nodes is read as a cost, and it bears on the open cost question under "Trust, cost
and diagnostics" in `## Dimensions`.

### Invocation count

The number of tactic invocations in the script and in the reference is a raw per-entry column.
It has no ratio, no aggregate and no win, tie or loss. A ratio of invocations is rejected as a
criterion for three reasons:

- a term reference proof has zero invocations, so the ratio has no denominator;
- the count changes when one proof is restyled between term and tactic form;
- a `have` carrying a long formula ascription counts the same as `lintro h`.

The raw count is kept because it is what a user types, and none of the three defects attaches
to the count itself.

### Citation: library replay

A script may cite any declaration strictly below its statement in the reference dependency
graph, the graph of which library declarations each reference proof depends on. It may not cite
the statement itself, anything that depends on the statement, or a proof-mode rule descended
from the statement. A script whose body is one term composing cited results is a script, and
its outcome is not a term-mode escape. Such a script scores close to 1.0 against a reference
that only composes lower lemmas, which is a tie or a narrow loss and not a win.

The citation rule governs what a script names. A partition of the entries governs what its
tactics rest on. An entry is **independent** when no rule its script invokes descends from the
entry's own statement, and **descended** otherwise; the gate-two report calls these tier I and
tier II. The partition guards the opposite direction from the citation rule: a rule proved from
the statement makes the script a repackaging of its own reference. The brevity criteria apply
to independent entries. Descended entries are reported beside them and carry no brevity
criterion. The tier of an entry is read after its script exists.

### Sampling

Entries are drawn as a seeded sample of the registry rows that have no script, stratified by
library module and frame class, and split once into a development set and a held-out set.

- **Development.** The selections of M3 and M5 are development. Each of their entries was
  chosen for the rule, tactic or scope it exercises, and they stay as the rule-coverage set.
  Rules are designed and tuned against development entries.
- **Held-out.** The held-out set is measured once per milestone that reports against it, with
  one script attempt per entry and no rule added in response to a refusal.
- **No folding.** Development and held-out figures are reported apart and are never folded into
  one figure.

The draw size, the seed and any secondary strata are fixed by
`proof_mode_adequacy_sampling_and_holdout` (M29). The tier of an entry is not a stratum,
because it is unknown until the script exists.

### GO

GO is judged on the held-out set, at one milestone's measurement. It requires all five:

1. the median token ratio over independent entries is at most 0.5;
2. the third quartile of that ratio is below 1.0;
3. at least two thirds of independent entries are wins;
4. at least 90% of planned entries close with no term-mode escape;
5. the reference's schema set is contained in the built derivation's for at least 90% of
   evaluable entries.

Content share, the two node measures and the invocation count carry no threshold. The
thresholds are the user's ruling. The verdict is recorded by
`proof_mode_rescore_after_redesign_and_holdout` (M37).

- **On GO**, M12 opens, and the contingent clause of item 1 under `## Decisions` is settled.
- **Without GO**, the report recommends how the rule set and the later records should change,
  and the work stops for user review with M12 held.

### The sweeps and what waits

**Gate one (M3)** and **gate two (M5)** are the sweeps of the two fixed selections. Each report
gives the scorecard's per-entry measurements and a missing-rule list, every item either added
or named with a proposed description. The sweep in M21 has the same form for TM⁺ and is
reported apart. Both selections are development sets, so neither report carries GO. M8, M10 and
M15 take the rule set after gate two as their input.

M12 is the only milestone that waits on a verdict. Nothing that runs before the verdict is
exempt from it: M25 to M29 build the measurement, M32 to M36 are the rule set it measures, and
M37 takes the measurement and records the verdict.

Every sweep is re-run by one command after any later change to the rule set. A fall in coverage
on a fragment already swept is a regression and is reported as one.

## Lanes

Six lanes, by the kind of work and the files it touches.

| Lane | Works in | Milestones |
|---|---|---|
| Rule theory | `FormalSystem/Theorems/ProofMode/` | M1, M4, M7, M8, M9a, M10 (the pure rules), the congruence rules of M35 |
| Elaborators | `FormalSystem/Automation/ProofMode/`, tests, guide | M0, M2, M6a, M6b, M6c, M14a, M30, M33, M34, M36, the test module of M38, and the tactic half of M1, M4, M7, M8, M10, M14b, M35 |
| Evaluation | `BimodalLib/ProofMode/`, `BimodalLib/Diagnostics/`, `docs/development/`, `scripts/` | M3, M5, M13, M25, M26, M27, M28, M29, M31, M32, M37, the sweep of M21, the second half of M12 |
| Library | `BimodalLib/Theorems/`, `BimodalLib/Countermodels/`, `BimodalLib/Conjectures/`, `BimodalTools/` | M18, M19, M20, the entries of M21, the lookup half of M14b |
| Metatheory | the language directories, `FormalSystem/Metalogic/` | M9b, M22, the first half of M14a |
| Research and writing | `docs/`, `typst/`, `records/` | M11, M12, M14b (the ModelChecker half), M15, M23, M24, the report section of M38 |

M16 is Elaborators work filed outside that lane's directory: the views tier sits at layer 0 or
1, where [proof-mode-architecture.md](proof-mode-architecture.md) places it. M31 is Evaluation
work filed in `BimodalTools/`, the Library lane's directory.

The finest joint is inside a milestone. Because `FormalSystem/Theorems/` cannot import
`FormalSystem/Automation/`, the pure rule for a milestone never depends on its tactic, so the
rule can land first and the tactic, tests and guide entry follow. The rule half edits only
`FormalSystem/Theorems/ProofMode/` and its README.

Every record declares a `file_scope` written against the layout M0 produces, so two records
that would collide are detected at dispatch. Three kinds of shared file remain and serialize
implementation without ordering it: the aggregator modules, the guide index and the two ProofMode
READMEs, each edited one line at a time; and the generated surfaces every Lean edit regenerates.
Research and planning are not serialized.

## Decisions

1. **What "default" means for M12.** A policy on how contributors work, which the tree does not
   settle on its own.

   **The rule is B, with A narrowed.** Every theorem entering `BimodalLib` comes with a
   proof-mode script or a recorded failure class. `FormalSystem/Examples/ProofMode/Adoption.lean`
   is written in the mode, as M12's done-when requires. Beyond that one module, example and
   case-study modules are not required to use the mode until there is GO under the scorecard of
   `## Gates`, judged on the held-out set, with the missing-rule list of the report that records
   it; the requirement is then settled against that list rather than ahead of it.
   `FormalSystem/Theorems/` is exempt, and the guide says so and says why: layer 2 sits below
   layer 3, so a tactic cannot be imported there at all.

   The ground for narrowing A is that registration is what makes usage measurable. A registered
   entry produces a diagnostics record, and the scorecard's measures are read from it: the token
   counts, the escape size, the failure class, the axiom-schema profile and the fragment
   mapping. An `Examples/` script produces none of them. Requiring the mode across `Examples/`
   ahead of the verdict would grow adoption in the one place the measurement apparatus cannot
   see, which is the commitment that cannot be assessed afterwards. The whole rule is contingent
   on GO, as M12's hard dependency provides.

   This also settles the order of work: the record that expands `Examples/` with the worked
   demonstrations runs well before M12 opens, so its authors write to this rule rather than to a
   ruling that would otherwise arrive after their work.

   | Option | What it requires | Evidence for | Evidence against |
   |---|---|---|---|
   | A | New example and case-study modules are written in the mode | `Examples/` is layer 4 and can import `FormalSystem/Automation/` | binds work outside the measure |
   | B | Every new derived theorem is registered in `BimodalLib` with a proof-mode script or a recorded failure class | `BimodalLib` sits above every layer; M12's done-when states this clause; the registry is built and enforcing — `assert_registry_complete` in `BimodalLib/Registry/Complete.lean` breaks the library's build when a closed derivation under `FormalSystem/Theorems/` has no row, over 219 registered entries | each new theorem then carries a script or a recorded failure class as a condition of registration |
   | C | The mode stays optional outside the library's sweeps | no burden on contributors | contradicts M12's done-when, which requires B and one module outside the tests and sweeps |

   Two facts constrain every option: proofs under `FormalSystem/Theorems/` cannot be written in
   the mode, layer 2 being below layer 3; and M12 hard-depends on GO under the scorecard,
   judged on the held-out set at M37. C is
   excluded by M12's own done-when, which requires B and one module outside the tests and the
   sweeps, so the live question is the reach of A, settled above.

2. **What the adequacy verdict is judged by.** The scorecard of `## Gates`, at thresholds the
   user ruled.

   **The rule.** GO requires five criteria together, on the held-out set: a median token ratio
   of at most 0.5, a third quartile below 1.0, at least two thirds of entries won, reach of at
   least 90% of planned entries with no term-mode escape, and schema containment for at least
   90% of evaluable entries. Content share, the two node measures and the raw invocation count
   are reported and carry no threshold.

   The user chose these thresholds from three candidate sets. The more lenient set drops the
   quartile and schema criteria and lowers the other three. The stricter set raises the
   thresholds and adds a cap on the worst single loss and thresholds on content share and on
   built over reference nodes.

   | Alternative | Its merit | Why it is rejected |
   |---|---|---|
   | A ratio of tactic invocations as the brevity criterion | it counts what a user types | a term reference has zero invocations and so no ratio; the count changes when one proof is restyled between term and tactic form; a long ascription counts the same as a one-word tactic |
   | One aggregate over all entries | a single figure to read | a few long references decide it, and it folds independent and descended entries, whose results differ in kind |
   | Equality of the two axiom-schema sets | the strictest agreement between the two derivations | it counts against the script every schema the mode's rules route through |
   | Built nodes per token as a criterion | it credits a short script that builds a large derivation | it rises with derivation bloat |
   | Content share as a criterion | it asks that a script's tokens carry content | it separates tactic style from term style and not good scripts from poor ones |
   | Dropping the invocation column | one fewer column to misread as a verdict | the raw count is what a user types, and the three defects attach to the ratio and not to the count |

Four positions are taken by the filed edges and can each be reversed by changing one edge.

- **M7 before M8.** M7's rules are written twice (TM and TM⁺) and M8 then removes the copies, in
  exchange for an interface designed having seen a Dense and an RTime rule. The alternative
  writes M7 once over the interface.
- **M10 after M8.** The library's rules are proved once. The alternative starts M10 straight
  after M5 and proves each rule twice.
- **M6a before gate one; M6b, M6c and M7 after it.** M6a only tests what is merged. The other
  three add tactics that the gate-one missing-rule list could change.
- **M14a and M15 after M8.** Both name things M8 rewrites: the closer's elaborator, and the
  declaration names the chapter cites.

## Filed records

| Milestone | Record |
|---|---|
| M0 | `proof_mode_split_shared_test_and_guide_files` |
| M1 | `proof_mode_s5_aware_box_scopes`, `proof_mode_cross_modal_scopes_mf_tf`, `proof_mode_always_sometimes_scopes`, `proof_mode_core_temporal_intro_scope_kinds` |
| M2 | `proof_mode_close_leaves_with_automation` |
| M3 | `proof_mode_reprove_perpetuity` |
| M4 | `proof_mode_linearity_case_tactic`, `proof_mode_until_since_intro_unfold_induction` |
| M5 | `proof_mode_reprove_temporal_slice` |
| M6a | `proof_mode_error_message_coverage` |
| M6b | `proof_mode_nested_intro_patterns` |
| M6c | `proof_mode_goal_display` |
| M7 | `proof_mode_dense_and_real_time_rules` |
| M8 | `proof_mode_abstract_frontend_interface` |
| M9a | `proof_mode_instances_other_languages` |
| M9b | `proof_mode_deduction_theorems_star_open` |
| M10 | `proof_mode_leads_to_invariance_library` |
| M11 | `proof_mode_transition_systems_tm_specifications` |
| M12 | `proof_mode_adoption_after_perpetuity_verdict` |
| M13 | `proof_mode_axiom_audit_and_cost_baseline` |
| M14a | `proof_mode_decision_procedure_leaf_closers` |
| M14b | `proof_mode_countermodels_for_unclosed_leaves` |
| M15 | `proof_mode_reference_manual_chapter` |
| M16 | `proof_mode_views_tier` |
| M17 | none; merged |
| M18 | none; implemented |
| M19 | `theorem_library_tableau_pipeline` |
| M20 | `theorem_library_countermodels` |
| M21 | `theorem_library_stability_entries` |
| M22 | `theorem_library_fragment_conservativity` |
| M23 | `investigate_stability_as_modal_family` |
| M24 | `proof_mode_adequacy_scorecard_ruling` |
| M25 | `diagnostics_style_free_measures` |
| M26 | `diagnostics_derived_outcome_and_refusal_records` |
| M27 | `diagnostics_persistent_records_and_ci_sweep` |
| M28 | `proof_mode_adequacy_baseline_under_scorecard` |
| M29 | `proof_mode_adequacy_sampling_and_holdout` |
| M30 | `proof_mode_metamorphic_tests` |
| M31 | `proof_mode_benchmark_reach_measurement` |
| M32 | `proof_mode_library_replay_citation` |
| M33 | `proof_mode_boolean_entry_exit_ceremony` |
| M34 | `proof_mode_scope_defaults_infer_and_carry_all` |
| M35 | `proof_mode_congruence_all_operators_and_negation_tactics` |
| M36 | `proof_mode_mirror_and_dual_generators` |
| M37 | `proof_mode_rescore_after_redesign_and_holdout` |
| M38 | `proof_mode_handshake_transition_system_case_study` |

Each record's description states its milestone, its stream, and which of its edges are hard and
which are sequencing only.

## Using this document with the roadmap

`/roadmap` builds its picture from the open records and their dependencies. It does not read
this file unless told to. Name it in a quoted instruction when the batches should follow the
streams above:

```
/roadmap "re-batch the proof-mode records against records/proof-mode.md: keep the batch
boundary at gate one, and place records with no dependency on the gate in
their own batches"
```

Changing one of the four positions listed under `## Decisions` means adding or removing a filed
edge, and removal is a step the roadmap agent's contract does not cover.
