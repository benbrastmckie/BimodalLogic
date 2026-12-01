# Research Report: Task #974

**Task**: 974 - theorem_library_stability_entries
**Started**: 2026-12-01T04:26:05Z
**Completed**: 2026-12-01T04:44:00Z
**Effort**: Large (registry machinery, about 45 entries, one sweep, docs); 6-8 phases
**Dependencies**: 944, 947, 952, 970, 971, 973 (all recorded as discharged in the task description; not re-audited here)
**Sources/Inputs**: - Codebase at `56ffa85e8` (`BimodalLib/`, `FormalSystem/PlusLanguage/`, `FormalSystem/Theorems/ProofMode/`, `FormalSystem/Automation/ProofMode/`); design records `records/theorem-library.md`, `records/proof-mode.md`; `docs/reference/bimodal-lib.md`; lean-lsp MCP (`lean_run_code`); three compiled probes under `specs/974_theorem_library_stability_entries/probes/`, run through `lake-build-guard.sh ... -- env lean`
**Artifacts**: - `specs/974_theorem_library_stability_entries/reports/01_stability-entries-research.md`; `specs/974_theorem_library_stability_entries/probes/collapse-probe.lean`; `specs/974_theorem_library_stability_entries/probes/row-probe.lean`; `specs/974_theorem_library_stability_entries/probes/relabel-probe.lean`
**Standards**: report-format.md, subagent-return.md
**Landing Target**: library modules. `BimodalLib/Registry.lean`, `BimodalLib/Registry/Complete.lean`, `BimodalLib/Theorems/ModalBoolean/Stability.lean`, `BimodalLib/Theorems/ModalTemporalBoolean/Stability.lean`, `BimodalLib/Conjectures/ModalBoolean/Collapse.lean`, `BimodalLib/Countermodels/Complete.lean`, and the document `docs/development/proof-mode-sweep-stability.md`.

## Executive Summary

- The collapse `φ ↔ ⊡φ` for state-local `φ` is a TM⁺ derivation. A probe proves it by recursion on the formula and discharges `stabCollapseDerivable.statement` verbatim, sorry-free, on `[propext, Quot.sound]`. Item (1) is unblocked.
- The registry cannot hold a restricted law by widening the language alone. `TheoremEntry.proof` quantifies over every assignment, which is why `docs/reference/bimodal-lib.md` says `substClass` is `schematic` for every row. An L⁺ row needs a proof field that is demanded only at the assignments its substitution class admits. A probe of that shape compiles with seven representative rows, and a restricted law filed as schematic is a type error there.
- `SubstClass` is missing a value. PS, US, FS and GS are restricted to pure-future and pure-past formulas, which is none of `schematic`, `atoms` or `stateLocal`. Item (5)'s "the three values exist" is not enough for item (4).
- Item (2)'s "needs no second proof" covers 6 of the 25 registered `□`/`◇` rows. A `□ ↦ ⊡` relabelling transfer, probed, reaches 20 of the 25 with a kernel `rfl`; 2 more are already proved over an operator parameter; 3 need direct derivations.
- A Determined row cannot exist. `φ → ⊡φ` is refuted at `Base` and is derivable only in `DetDerivationTree`, so item (6)'s reciprocal pairing for `cmDetermined` needs a different bound. The collapse row is the available one.
- Item (0) is larger than the two files it names. `reprove`, the index renderer and the diagnostics emitter's fragment lookup are all keyed on `TheoremEntry`, and none is in the declared file scope. Without them the sweep of item (7) cannot pair a script with an L⁺ statement and the entries do not appear in `BimodalLib/INDEX.md`.

## Context & Scope

The task populates the registry with the entries that name `⊡`, retires the collapse conjecture, pairs the five `⊡` refutations with the laws they bound in both directions, and sweeps a selection of the entries in the TM⁺ proof mode. This round researched what the tree supports for each of items (0) to (7), prototyped the parts whose feasibility was in doubt, and checked the description's own claims against the live tree, since the description is ten days old.

Constraints carried from the description and confirmed in `records/proof-mode.md` (line 697, the library lane edits `BimodalLib/` and `BimodalTools/` only): `BimodalLib` imports `FormalSystem` and never the reverse; nothing in `BimodalLib` contains `sorry`, a new `axiom` or `native_decide`.

Not done in this round: the registration command's builder for L⁺ rows, the widened `reprove`, the index renderer, the past mirrors of the pasting schemata (PS with conjuncts exchanged, SS), and the sweep itself.

## Findings

### Codebase Patterns

**Registry (item 0).**

- `TheoremEntry` (`BimodalLib/Registry.lean`) has `stmt : (Nat → Formula) → Formula` and `proof : ∀ fc, frameClass ≤ fc → ∀ v, DerivationTree fc [] (stmt v)`. `mkTheoremEntry` hard-codes `SubstClass.schematic` and rejects any binder that is not a frame class, a `Formula` or `C ≤ fc`. So a declaration with a side premise (`φ.StateLocal`, `IsPureFuture φ`) is refused by the command, and its row could not typecheck anyway.
- `derivationKind?` (`BimodalLib/Registry/Complete.lean`) matches `DerivationTree` only. Measured on ten constants: every `PlusDerivationTree` declaration classifies as `none`.
- Consumers keyed on `TheoremEntry`, each of which an L⁺ row has to reach or be deliberately left out of:
  - `registryRows` (`Registry/Complete.lean`): `ci.type.isConstOf ``TheoremEntry`.
  - `reprove` (`BimodalLib/Pairing.lean`): `ReproofEntry.entry : TheoremEntry`, and it calls `mkTheoremEntry` on the second proof. The sweep's scripts are `reprove` commands, so this one is required.
  - `indexRow` (`BimodalLib/Index.lean`): `TheoremEntry.mk` at arity 8, `reifyFormula?`, `polarityF`. Required for the entries to appear in `INDEX.md`.
  - `fragmentOf` (`BimodalLib/Diagnostics/Emit.lean`): `TheoremEntry.fragment`. A row of another type records `"unregistered"`. `statementIdOf` and `pairedStatementOf?` go by the `BimodalLib.Registry` name prefix and keep working if L⁺ rows use the same prefix.
  - `proofFragmentRow` (`BimodalLib/ProofFragment.lean`) and the subsumption scan (`BimodalLib/Subsumption.lean`): both walk `registryRows`. L⁺ rows are invisible to them unless they are extended; neither is in the task's done-when.
- The emitter does measure a `PlusDerivationTree` (`plusDerivationSize`, the `isPlusJudgment` branch of `derivationMeasuresOf`), as the description says.
- Census of closed `PlusDerivationTree` constants in `FormalSystem` under the widened classifier: 29 under `FormalSystem.Theorems.ProofMode`, 18 under `FormalSystem.OpenLanguage.OpenErasure`, and none under `FormalSystem.Theorems` outside `ProofMode`. The default scan of `assert_registry_complete` therefore finds no L⁺ derivation after widening. The L⁺ derivations this task registers will be declared in `BimodalLib`, so the widened check has to be aimed at their modules to mean anything.
- `plusStabilityBundle.necessity.four` and its siblings are structure fields, not constants. An entry "citing the bundle" has no declaration to register by reference and none for `reprove` to elaborate against, unless a one-line wrapper declaration is added per law.

**The collapse (item 1).**

- `PlusFormula.StateLocal` is a `Prop` defined by recursion on the formula (`FormalSystem/PlusLanguage/PlusStateLocal.lean`), so a `Type`-valued derivation can be defined by structural recursion with the `untl` and `snce` cases closed by `False.elim`.
- The toolkit in `FormalSystem/Theorems/ProofMode/PlusRules.lean` suffices: `deductionTheorem`, `generalizedStabK`, `orCases`, `thmIn`, `ctxMp`, `andIntro`.
- `Conjecture` has a `derived` status whose docstring says the registration is kept as the link to the theorem entry that answers it. Retiring the conjecture is a status and note change, not a deletion.

**S5 laws (item 2).**

- Closed laws proved over an operator parameter: the `Necessity` fields `dist`, `t`, `four`, `five` (`FormalSystem/Theorems/ProofMode/Modal.lean`), and `dualDefEquiv`, `dualIntroFormula`, `necConjEquiv`, `dualDisjEquiv`, `dualNecCollapse` (`FormalSystem/Theorems/ProofMode/ModalBoolean.lean`). The remaining generic declarations (`necElim`, `necKeep`, `dualKeep`, `dualIntro`, `dualConsequence`, `scopeIntro`) are rules, not closed derivations.
- `BimodalLib/Theorems/ModalBoolean/Base.lean` registers 25 `□`/`◇` rows. Six have a parameterized closed counterpart: `modal4`, `modal5`, `boxToPresent`, `boxConjIff`, `diamondDisjIff`, `s5DiamondBox`. The other 19 are proved over `Formula` only.
- All 25 reference proofs are free of `modal_future` and of the temporal rules (measured by evaluating a census function on each row's proof at the schema variables). `modal_future` is the one TM axiom whose `□ ↦ ⊡` relabelling is not a TM⁺ theorem.

**MS, pasting and the defined modals (items 3 and 4).**

- PS and US are axiom constructors with `Prop` premises `IsPureFuture` and `IsPurePast`. FS is US at guard `⊤`.
- The six pasting validities in `FormalSystem/PlusLanguage/PlusPasting.lean` are semantic. GS, SS and PS with its conjuncts exchanged have no derivation tree in the tree. They are owed as derivations, which is library work.
- `FormalSystem/Metalogic/Conservativity/Plus/Corollaries.lean` has `willImpAllFuture`, `boxAllFutureImpWill`, `willImpWill` and FS, but as `PlusDerivable` (a `Prop`, `Nonempty` of a tree). A registry row needs the tree, so each is restated as a `def`; the first two and FS are single axiom instances.

**Pairing (item 6).**

- `nearMiss` names `PlusAxiom.box_stab` (an axiom constructor), `stab_allFuture_valid` twice (a semantic validity) and `determined_of_deterministic` (a frame-level validity). None is a derivation, so none can be the declaration a row registers. A reciprocal check needs the countermodel rows retargeted at the registered derivations, or a second link field.
- Two countermodel rows bound GS, so the back-reference on a theorem row is a list.
- `Tests/BimodalLibTest/DiagnoseTest.lean` line 90 pins `cmStabBox`'s note text, which says the pairing is one-directional. Changing the note changes that expected output.

**The mode's `⊡` surface (item 7), measured before the sweep.** Seven scripts against closed TM⁺ statements, run with `lean_run_code`:

| Statement | Script | Result |
|---|---|---|
| `⊡A → ⊡⊡A` | `lintro`, `lmodal_intro settled … keeping`, `lexact` | closes |
| `⊡A → A` | `lintro`, `lmodal_use` | closes |
| `⟐A → ⊡⟐A` | `lintro`, `lmodal_intro settled … keeping`, `lexact` | closes |
| `⊡(A → B) → (⊡A → ⊡B)` | `lintro` twice, `lmodal_intro settled using`, `lapply`, `lexact` | closes |
| `□A → ⊡A` | `lmodal_intro settled using [h]` | refused: "selected guarantee must have the matching ⊡ scope" |
| `□A → ⊡A` | `lmodal_intro settled … keeping [h]` | refused: "`keeping` carries only ⊡, ⟐-scoped facts into the ⊡ scope; A.box needs its own preservation rule" |
| `p → ⊡p` | `lmodal_intro settled using [h]` | refused: "selected guarantee must have the matching ⊡ scope" |

- The rule for MS exists (`Modal.stabFromBox`), and `Stability.fromBox` is reached by the rewriter's `crossingSchema` (`FormalSystem/Automation/ProofMode/Rewriting.lean`), but no scope tactic reaches it. In the closed failure-class list that is `missing_tactic`, not `missing_rule`. The description's "an unclosed leaf is a rule gap" should be read with that distinction: `automation_too_weak` is unreachable, and the remaining split between `missing_rule` and `missing_tactic` is live.
- No file under `FormalSystem/Automation/` or `FormalSystem/Theorems/ProofMode/` mentions `atom_stab`, `paste` or `untl_paste`. AS, PS and US have no rule in the mode.

**Description claims re-derived and found accurate.** `plusTableauNote` exists in `BimodalLib/Countermodel/Diagnose.lean`; `BimodalTools/LeafExport.lean` names the missing `PlusFormula` codec and `stab` tag; `lclose` is gated on `PropositionalClosure`, whose only instance is TM's; `FailureClass` has six members including `automationTooWeak`; the first gate's report (`docs/development/proof-mode-adequacy-perpetuity.md`, line 76) records 19 entries, 15 closed by the rules and 4 with leaf automation. The count of fourteen interface classes was not re-counted [CARRIED-UNVERIFIED: task 974 description, CHANNELS paragraph].

### External Resources

- No Mathlib lemma is needed. Every derivation uses the project's own proof-system API.
- `FormalSystem/PlusLanguage/Substitution.lean` (`substPlus`, `PlusDerivationTree.ofTMSubst`) is the model the relabelling transfer follows, case for case.
- `FormalSystem/Metalogic/Deterministic/System.lean` holds `DetDerivationTree.determinedAxiom`, the only derivation of Determined in the tree.

### Recommendations

1. **Add the L⁺ row as a second row type, with the substitution class in the proof field.** `PlusTheoremEntry` with `proof : ∀ fc, frameClass ≤ fc → ∀ v, substClass.Holds v → PlusDerivationTree fc [] (stmt v)`, `profile_eq : profileP (stmt plusVar) = profile`, `dual`, and a list-valued back-reference to countermodel rows. A second type leaves the `TheoremEntry`-keyed sites listed above untouched for the L half; making `TheoremEntry` polymorphic would change every one of them (`isConstOf`, the arity-8 match) and still would not carry a restricted law. [VERIFIED: PASS -- `probes/row-probe.lean` through `lake-build-guard.sh build -- env lean`, exit 0: seven hand-written rows (S4, S5 for `⟐`, MS, AS, collapse, GS, PS) kernel-checked with `profile_eq := rfl`; `#print axioms` gives `[propext]` or `[propext, Quot.sound]`; a `fail_if_success` block confirms AS filed as `schematic` does not typecheck]
2. **Extend `SubstClass` with a purity value**, for example `pure (future past : List Nat)`, and define `SubstClass.Holds`. PS takes `pure [0] [1]`, US `pure [1] [0]`, FS and GS `pure [0] []`. This edits `BimodalLib/Fragment.lean`. [VERIFIED: PASS -- the probe's `PSubst` with `Holds` carries the PS and GS rows; the edit to `Fragment.lean` itself was not made]
3. **Widen `derivationKind?` to accept `PlusDerivationTree`, and aim the check at the modules that declare the L⁺ derivations.** [VERIFIED: PASS -- `derivationKindP?` in `probes/row-probe.lean`: `stabCollapse`, `stabRigid`, `stabAllFuture`, `atomStabOf`, `ProofMode.identity` classify `closed`; `stabMono`, `rigidNeg`, `stabNecessitation` classify `rule`; `diamond4` is unchanged; a side premise of type `Prop` does not disturb the classification]
4. **Declare each entry as a constant, including the ones that only cite the bundle**, so that it can be registered by reference and `reprove` has a type to elaborate against. Extend `register_theorem` to dispatch on the tree type and to turn `Prop` premises into the `Holds` argument. [No compiled gate applicable -- the builder was not prototyped; the rows it would produce are the ones recommendation 1 verified by hand]
5. **Land the collapse as the probe's derivation** (`stabMono`, `stabNegIntro`, `rigidNeg`, `stabRigid`, `stabCollapse`), register it at `stateLocal [0]`, and set `stabCollapseDerivable` to `status := .derived` with a note naming the entry. [VERIFIED: PASS -- `probes/collapse-probe.lean`, exit 0; `stabCollapseDerivable_holds : stabCollapseDerivable.statement` typechecks; axioms `[propext, Quot.sound]`]
6. **Obtain the `⊡`/`⟐` counterparts of the 25 `□`/`◇` rows by a `□ ↦ ⊡` relabelling transfer declared in `BimodalLib`.** [VERIFIED: FAIL for 5 of 25 -- `probes/relabel-probe.lean`, exit 0: `(stabTr σ d).isSome = true` closes by `rfl` for 20 rows and fails by `rfl` for `s4DiamondBoxConj`, `s5DiamondConjDiamond`, `boxConjIff`, `boxDisjIntro`, `diamondDisjIff` (and by `decide` on the one tried); revised to: transfer for the 20; `ModalBoolean.necConjEquiv plusStabNecessity` and `ModalBoolean.dualDisjEquiv plusStabNecessity` for `boxConjIff` and `diamondDisjIff`, both typechecked in the same probe; direct derivations for the remaining three, not yet written]
   - Cost measured: a transferred derivation depends on `[propext, Classical.choice, Quot.sound]` where its TM source depends on `[propext]` (`stabB` against `modalB`). Those are the standard three, the same set `docs/reference/bimodal-lib.md` records for the library's conservativity theorems; whether any axiom-profile gate reads registry rows was not checked. The likely source is the conjunction elimination in the `modal_5_collapse` arm; this was not isolated.
7. **Derive GS from US at guard `⊤` and `¬φ`**, and register it at `pure [0] []` with both countermodel rows as its bounds. [VERIFIED: PASS -- `stabAllFuture` in `probes/row-probe.lean`, and the row `rowGS` built on it]
8. **Pair `cmDetermined` with the collapse row, not with a Determined row.** `Fp → ⊡Fp` is the collapse schema with its state-local side condition dropped, which is the same relation `cmStabAllFuturePast` has to GS. Keep the determinism reading in the row's note. [No compiled gate applicable -- a design choice; the obstruction it answers is measured: `refute_determined` refutes the schema at `Base`, and `PlusAxiom`'s own docstring says it must never be added]
9. **Widen `reprove`, `indexRow` and `fragmentOf` for L⁺ rows, and extend `assert_near_miss_targets_resolve` to check both directions.** [No compiled gate applicable -- not prototyped]
10. **Select sweep entries so that both outcomes are represented**: the four that close above, MS, AS, the collapse, and one pasting law in each polarity (FS or PS for `⟐`, GS for `⊡`). [No compiled gate applicable -- a selection; the seven pre-sweep results in the table above are measured]

## Decisions

- A second row type is recommended over a polymorphic `TheoremEntry`. The polymorphic route is not ruled out; it costs more and gains nothing for restricted laws.
- The relabelling transfer is recommended over restating 19 laws generically. It lives in `BimodalLib` to respect the lane. A generic restatement over `Necessity` is the design record's long-run route ("only the reference proofs are restated") and would need `FormalSystem` edits, which this lane does not make.
- `cmDetermined` pairs with the collapse row. The description's "Determined at item (4)" cannot be delivered as written. The fallback, if the user prefers to keep the row's current reading, is an explicit note-only exemption beside `cmSomePastStab`. No `user_decision` is raised: the tree leaves one derivable bound, and the choice is reversible.
- The probes stay under `specs/974_theorem_library_stability_entries/probes/` as evidence. They are not library code and suppress the long-line linter, which the library does not allow.

## Risks & Mitigations

- **Helper derivations demand rows.** Under a widened check aimed at the entry modules, `stabRigid`, `stabNegIntro` and `atomStabOf` are closed derivations and will be reported as unregistered. Mitigation: register them (negative introspection and the rigid half are laws in their own right), or keep helpers in a module outside the scanned prefix.
- **File scope.** The declared scope omits files this work has to edit. Proposed additions are in the return metadata: `BimodalLib/Fragment.lean`, `BimodalLib/Pairing.lean`, `BimodalLib/Index.lean`, `BimodalLib/INDEX.md`, `BimodalLib/Diagnostics/Emit.lean`, `BimodalLib/Theorems/Complete.lean`, both `Countermodels/*/Base.lean` files, `Tests/BimodalLibTest/DiagnoseTest.lean`, `docs/reference/bimodal-lib.md`, `records/theorem-library.md`, `records/proof-mode.md`. `BimodalLib/Countermodels/ModalTemporalBoolean/Stability.lean` is in the declared scope and does not exist; no new refutation is owed, so it may not be needed.
- **`rfl` on large transferred trees.** The five failures all have source proofs of 524 nodes or more, but size is not the cause: `s4DiamondBoxDiamond` has 561 and passes. The cause was not isolated (a step in the source proofs that the kernel does not unfold is the suspect). Mitigation is already in the revised recommendation; do not reach for `native_decide`.
- **Past mirrors.** SS and the exchanged PS go through `time_reflection`, which lands on `reflectTime` of a `dstab` formula and needs rewriting to the stated shape. Not probed. If it resists, FS, GS, PS and US already cover item (4)'s pairing needs.
- **Sweep denominators.** Entries that are single axiom instances or bundle fields have a reference length of 0 in the first gate's unit, so every such row is a loss whatever the script does (the first gate's M1 row has this shape). The report should say so, beside the non-comparability statement the description already requires.
- **Build under `--wfail`.** A script that opens with `lstart` against a closed statement trips `linter.unusedTactic`; the existing sweep files open with `intro` then `lintro`.

## Tactic Survey Results

| Goal | Tactic | Result | Premises/Config |
|------|--------|--------|-----------------|
| `(stabTr σ d).isSome = true`, 20 small rows | `rfl` | success | kernel reduction of the transfer |
| same, 5 rows over 500 nodes | `rfl` | fail | not definitionally equal |
| same, `boxDisjIntro` | `decide` | fail | N/A |
| context membership side goals in the collapse | `simp` | success | default; one needs `[PlusFormula.dstab]`, one `[PlusFormula.allFuture]` |
| `profileP (stmt plusVar) = profile` | `rfl` | success | all seven probe rows |
| list membership in `Holds` arguments | `simp` | success | default |

`omega`, `aesop`, `norm_num` and the algebraic tactics have no goal of their kind here: the obligations are derivation-tree constructions, not propositions over numbers.

## Context Extension Recommendations

- **Topic**: restricted substitution classes in a registry of derivations.
- **Gap**: nothing in `.claude/context/project/lean4/` records that a `Type`-valued proof field cannot eliminate an existential side condition, so a restriction has to be a `Prop` defined by recursion on the formula (or an inductive `Prop` passed through unchanged).
- **Recommendation**: a short pattern note under `context/project/lean4/patterns/`, filed in the repository that holds the extension's source directory.

## Appendix

- Probes, each run as `bash .claude/scripts/lake-build-guard.sh build --timeout 500 -- env lean <file>`, each `exit_status=0`:
  - `specs/974_theorem_library_stability_entries/probes/collapse-probe.lean`
  - `specs/974_theorem_library_stability_entries/probes/row-probe.lean`
  - `specs/974_theorem_library_stability_entries/probes/relabel-probe.lean`
- `lean_run_code` snippets not saved as files: the `modal_future` census over the 25 rows (all `false`; sizes 1 to 4508 nodes), the census of closed L⁺ constants by module, and the seven pre-sweep scripts.
- Entry inventory for the planner, by cell and substitution class:
  - `ModalBoolean`, `⊡`: K, T, 4, 5, and the counterparts of the 25 `□`/`◇` rows, all `schematic`; AS at `atoms [0]`; the collapse at `stateLocal [0]`.
  - `ModalBoolean`, `□` and `⊡`: MS, `schematic`, bounded by `cmStabBox`.
  - `ModalTemporalBoolean`, `⊡`: PS `pure [0] [1]`; US `pure [1] [0]`; FS and GS `pure [0] []`; `Will φ → Gφ` and `Will φ → will φ`, `schematic`.
  - `ModalTemporalBoolean`, `□` and `⊡`: `□Gφ → Will φ`, `schematic`.
- Search tools: no Mathlib search was needed; `lean_local_search` was not used because every name was read from source.
