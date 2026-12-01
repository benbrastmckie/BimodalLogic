# Implementation Plan: Task #974

- **Task**: 974 - Theorem library: entries for the stability operator
- **Status**: [IMPLEMENTING]
- **Effort**: 16.5 hours
- **Dependencies**: `theorem_library_layout_and_registry` (landed), `proof_mode_s5_aware_box_scopes` (landed), `proof_mode_abstract_frontend_interface` (landed), `theorem_library_countermodels` (landed), `proof_mode_reprove_perpetuity` (landed), `investigate_stability_as_modal_family` (landed)
- **Research Inputs**: specs/974_theorem_library_stability_entries/reports/01_stability-entries-research.md
- **Artifacts**: plans/01_stability-entries-registry-sweep.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: true

## Overview

`TheoremEntry` is `Formula`-only by type, so no statement naming `⊡` can be a registry row at
all; and its `proof` field quantifies over *every* assignment, so no restricted law can be a row
either, whatever language it is stated in. This plan lands a second row type over
`PlusFormula`/`PlusDerivationTree` whose proof obligation is demanded only at the assignments its
substitution class admits, declares and registers the `⊡`/`⟐` laws against it (the collapse, AS,
the S5 family, MS, the pasting schemata and the defined-modal principles), closes the near-miss
pairing in both directions, retires the collapse conjecture, sweeps a selection of the new
entries in the TM⁺ proof mode, and writes the sweep report. Definition of done is the record's own
`DONE WHEN`: the L⁺ row exists and the registration check sees a closed `PlusDerivationTree`; the
entries build; the collapse is a derivation; every entry carries its substitution class; the
pairing resolves both ways; and the report exists.

### Research Integration

The report (`reports/01_stability-entries-research.md`) is the authority for every design choice
below. Five of its findings change what this plan does relative to the task description:

- **A widened language is not sufficient.** `TheoremEntry.proof : ∀ fc, frameClass ≤ fc → ∀ v,
  DerivationTree fc [] (stmt v)` makes every row schematic by construction. An L⁺ row needs
  `∀ v, substClass.Holds v → PlusDerivationTree fc [] (stmt v)`. Verified on a compiled probe
  (`probes/row-probe.lean`, exit 0): seven hand-written rows kernel-check with `profile_eq := rfl`,
  and a `fail_if_success` block confirms AS filed as `schematic` does **not** typecheck. The
  misfiling the description calls "load-bearing" becomes a type error, which is stronger than a
  convention.
- **`SubstClass` is missing a value.** PS, US, FS and GS are restricted to pure-future and
  pure-past formulas, which is none of `schematic`, `atoms` or `stateLocal`. The description's
  "the field and its three values exist" is true and insufficient for item (4); a fourth value
  `pure (future past : List Nat)` is owed.
- **Item (2)'s "needs no second proof" covers 6 of the 25 registered `□`/`◇` rows, not 25.** A
  `□ ↦ ⊡` relabelling transfer reaches 20 of the 25 with a kernel `rfl`
  (`probes/relabel-probe.lean`, exit 0); `boxConjIff` and `diamondDisjIff` come from
  `ModalBoolean.necConjEquiv`/`dualDisjEquiv` at `plusStabNecessity`; three need direct
  derivations.
- **A Determined row cannot exist.** `φ → ⊡φ` is refuted at `Base` (`refute_determined`) and is
  derivable only in `DetDerivationTree`, so `cmDetermined`'s reciprocal bound is the collapse row,
  not a Determined row. The description's "Determined at item (4)" cannot be delivered as written.
- **Item (0) is larger than the two files the description names.** `reprove`, the index renderer
  and the diagnostics emitter's fragment lookup are all keyed on `TheoremEntry`. Without them the
  sweep cannot pair a script with an L⁺ statement and the entries never appear in
  `BimodalLib/INDEX.md`. Phases 3 and 8 carry that widening.

One further distinction the report draws and this plan adopts: the mode refuses MS, AS and the
pasting laws by **`missing_tactic`**, not `missing_rule` — `Modal.stabFromBox` exists and
`Stability.fromBox` is reached by the rewriter's `crossingSchema`, but no scope tactic reaches
it. The description's "an unclosed leaf is a rule gap" must be read with that split; only
`automation_too_weak` is unreachable.

### Premise Re-Validation (Carried-Figure Discipline)

The dispatch's `## Description` was written 2026-11-20 and carries one very long trigger-class
line. Every claim in it that this plan's phases act on was re-checked live at the starting commit
`8cd5cda6e`, not taken on trust:

| Carried claim | Live check at `8cd5cda6e` | Verdict |
|---|---|---|
| `TheoremEntry` is `Formula`-only: `stmt : (Nat → Formula) → Formula`, `proof : ∀ fc, frameClass ≤ fc → ∀ v, DerivationTree fc [] (stmt v)` | read at `BimodalLib/Registry.lean` | **CONFIRMED verbatim** |
| `derivationKind?` matches `DerivationTree` only | read at `BimodalLib/Registry/Complete.lean` (`body.isAppOfArity ``DerivationTree 3`) | **CONFIRMED** |
| `profileP` carries the `stab` field and files an L⁺ statement by fragment; `substClass` has three values | read at `BimodalLib/Fragment.lean` | **CONFIRMED**, and **materially qualified**: the three values do not cover the pasting schemata's purity restriction (see Research Integration) |
| the diagnostics layer already measures a `PlusDerivationTree` | read at `BimodalLib/Diagnostics/Emit.lean`'s `isPlusJudgment` branch of `derivationMeasuresOf` | **CONFIRMED** |
| `stabCollapseDerivable` states the target verbatim and is `.unsettled` | read at `BimodalLib/Conjectures/ModalBoolean/Collapse.lean` | **CONFIRMED** |
| the five `⊡` refutations are registered with their bounds named; `assert_near_miss_targets_resolve` checks that direction | `lake build BimodalLibTest` exit 0, logging `checked 14 countermodel row(s); 5 name a near miss` | **CONFIRMED** |
| `plusStabilityBundle` supplies `stability := some plusStabilityBundle`; the `settled` scope exists | read at `FormalSystem/Theorems/ProofMode/Instances/Plus.lean`, `FormalSystem/Automation/ProofMode/Modal.lean`; seven pre-sweep scripts run through `lean_run_code` in the research round | **CONFIRMED** |
| PS and US are TM⁺ axioms; the six pasting validities are in `PlusPasting.lean` with a table naming each | `PlusAxiom.paste`/`PlusAxiom.untl_paste` read at `FormalSystem/PlusLanguage/Axioms.lean:308,312`; the table read at `FormalSystem/PlusLanguage/PlusPasting.lean:40-56` | **CONFIRMED** |
| "the family layout is fixed with `⊡` in Modal" | `Profile.fragment` puts `box \|\| stab` in `.ModalBoolean` | **CONFIRMED** |
| "Nothing in BimodalLib contains `sorry`, a new `axiom` or `native_decide`" | `check-module-invariants.sh` C3 `PASS` over `FormalSystem/`, `BimodalTools/` and `BimodalLib/` | **CONFIRMED** |
| "a phase that adds `register_theorem` or `reprove` rows runs scripts/library-index.sh in the same phase" | `scripts/library-index.sh --check` exit 0; `BimodalLib/INDEX.md` records `55 second proofs` | **CONFIRMED**; the obligation is honored per phase below |
| "the first gate closed four of its nineteen entries with leaf automation" | not re-derived here; the research round read 19 entries / 15 by rules / 4 by leaf automation at `docs/development/proof-mode-adequacy-perpetuity.md:76` | **CARRIED, re-derived once in the research round**; Phase 9 re-reads the figure at the file before quoting it |
| "the one of the fourteen interface classes TM⁺ does not instantiate" | the `PropositionalClosure` gating of `lclose` was confirmed; the count *fourteen* was not re-counted | **CARRIED-UNVERIFIED**: task 974 description, CHANNELS paragraph, via `reports/01_stability-entries-research.md`. Phase 9 either re-counts it against `docs/user-guide/proof-mode/languages.md` or drops the number and names the class alone |

### Measured Gate Baselines (starting commit `8cd5cda6e`)

Every criterion below that names a gate whose scope exceeds a phase's own edit scope is phrased
against these numbers, measured once at plan time and held fixed:

| Gate | Invocation | Result at `8cd5cda6e` |
|---|---|---|
| L⁺ results library | `lake-build-guard.sh build --timeout 1800 -- build BimodalLib` | **exit 0**, 3091 jobs; `assert_registry_complete` logs 221 closed derivations under `FormalSystem.Theorems`, 221 registered, 85 context-form, 61 rules; 227 registered theorems, 3 with a proof outside the cell |
| library test suite | `... -- build BimodalLibTest` | **exit 0**, 2773 jobs; 14 countermodel rows, 5 naming a near miss |
| default target | `... -- build` | **exit 0**, 3041 jobs (`defaultTargets = ["FormalSystem"]`) |
| generated index | `bash scripts/library-index.sh --check` | **exit 0**, "BimodalLib/INDEX.md is current"; 227 registered theorems, 55 second proofs |
| count freshness (commit-blocking via `.githooks/pre-commit`) | `bash scripts/typst-sync-check.sh --counts-only` | **exit 0**, `MISMATCH_COUNT=0` |
| module invariants (multi-check aggregator) | `bash scripts/check-module-invariants.sh --no-build` | **exit 1**: 45 PASS, 29 INFO, 3 FAIL, 2 TODO. `FAIL C5` (4 unresolved module paths: `BimodalLib/INDEX.md:320,329,334`, `docs/development/proof-mode-adequacy-perpetuity.md:309`); `FAIL C20` tier 2 (9 citations across 1 file); `FAIL C20` residual ceiling (1 pair: `docs/development/proof-mode-transition-systems.md` live 7 > baseline 0). `INV`, `C3`, `C26`, `C29`, `C30`, `C31`, `C32` all **PASS** |

**The aggregator is not green at the starting commit**, so every criterion naming it below is a
PER-CHECK assertion ("`INV`, `C3`, `C26`, `C29`, `C30` PASS; `C5` and `C20` baseline-unchanged
at the three FAIL lines above"), never "the script exits 0". Read per-check, not by exit code.

## Goals & Non-Goals

**Goals**:
- `BimodalLib.IsPlusAtom` -- the atom predicate AS is restricted to, as a `Prop` on `PlusFormula`.
- `BimodalLib.SubstClass.Holds` -- what a substitution class demands of an assignment, the
  predicate the L⁺ row's `proof` field takes as its fourth argument.
- `BimodalLib.Theorems.ModalBoolean.stabMono` -- closed monotonicity of `⊡` from a
  one-assumption derivation.
- `BimodalLib.Theorems.ModalBoolean.stabNegIntro` -- negative introspection for `⊡`,
  `¬⊡A → ⊡¬⊡A`.
- `BimodalLib.Theorems.ModalBoolean.rigidNeg` -- rigidity passes to negations.
- `BimodalLib.Theorems.ModalBoolean.stabRigid` -- the rigid half of the collapse, by recursion on
  the state-local formula.
- `BimodalLib.Theorems.ModalBoolean.stabCollapse` -- THE COLLAPSE: `⊢ φ ↔ ⊡φ` for state-local `φ`.
- `BimodalLib.Theorems.ModalBoolean.atomStabOf` -- AS at a formula known to be an atom.
- `BimodalLib.Theorems.ModalBoolean.stabSubst` -- the `□ ↦ ⊡` relabelling on formulas.
- `BimodalLib.Theorems.ModalBoolean.stabAx` -- the relabelled instance of a propositional or S5
  axiom, partial because `modal_future` does not relabel.
- `BimodalLib.Theorems.ModalBoolean.stabTr` -- the relabelling transfer on derivations.
- `BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture` -- GS, `⊡Gφ → G⊡φ` for pure-future
  `φ`, from US at guard `⊤` and `¬φ`.

**Non-Goals**:
- **New refutations.** The pairing is a linking job; the five refutations in
  `FormalSystem/PlusLanguage/PlusNonValidities.lean` are the whole countermodel side.
- **A Determined registry row.** `φ → ⊡φ` is refuted at `Base`; `cmDetermined` pairs with the
  collapse row instead (see Decisions).
- **Any edit under `FormalSystem/`.** The library lane edits `BimodalLib/` and `BimodalTools/`
  only (`records/proof-mode.md`, the library lane). Every `FormalSystem`-side law this plan cites
  is already in the tree; nothing is added to the proof system, and no axiom is added anywhere.
- **Widening `proofFragmentRow` or the subsumption scan to L⁺ rows.** Both walk `registryRows`;
  neither is in the task's `DONE WHEN`, and an L⁺ row is simply invisible to them.
- **Making `TheoremEntry` polymorphic.** See Decisions.
- **A tactic or rule for the mode.** The sweep *reports* the gaps; closing one is the mode lane's
  work, not this record's.
- **Mode automation for `⊡` leaves.** The tableau has no stability modal, `BimodalTools.CanonicalWire`
  carries no `PlusFormula` codec, and `lclose` is gated on `PropositionalClosure`. All three stay
  as measured and are stated in the report.
- **SS and the conjunct-exchanged PS as derivations.** Both route through `time_reflection` onto
  `reflectTime` of a `dstab` formula and are unprobed; FS, GS, PS and US already cover item (4)'s
  pairing needs. If they resist, they are recorded as not owed rather than forced.
- **Repairing the three pre-existing `C5` hits in `BimodalLib/INDEX.md` or the one in
  `docs/development/proof-mode-adequacy-perpetuity.md`.** Held at baseline; this plan only
  guarantees it adds none.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The promoted probe code exceeds the long-line limit. The probes set `linter.style.longLine false`; `C30` bars a blanket suppression under `BimodalLib/` and CI builds with `--wfail`, so a warning is a failure | H | H | Rewrap every promoted line to the package limit as part of the promotion. The probes' suppression is NOT carried across; this is named phase work in Phases 4-6, not a discovery |
| A new declaration without a docstring trips `docBlame` in `lake exe runLinter BimodalLib`, which `C16`'s roots half pins per `(root, module, linter)` in `scripts/c16-roots-baseline.txt` | H | H | Every new declaration carries a docstring. Never regenerate that baseline to make a finding disappear |
| `rfl` fails on 5 of the 25 transferred trees. Measured: `s4DiamondBoxConj`, `s5DiamondConjDiamond`, `boxConjIff`, `boxDisjIntro`, `diamondDisjIff`; size is not the cause (`s4DiamondBoxDiamond` at 561 nodes passes) | M | **already realized** | Two of the five come from `ModalBoolean.necConjEquiv`/`dualDisjEquiv` at `plusStabNecessity` (both typechecked in the probe); the other three get direct derivations. Do NOT reach for `native_decide` -- it is barred in `BimodalLib` |
| A transferred derivation depends on `[propext, Classical.choice, Quot.sound]` where its TM source depends on `[propext]` | L | H | Those are the standard three, the same set `docs/reference/bimodal-lib.md` records for the library's conservativity theorems. `C2`/`C14` pin only named flagship declarations, none of them a registry row; Phase 9 records the widening in `docs/reference/bimodal-lib.md` rather than hiding it |
| Helper derivations demand rows. Under a check aimed at the entry modules, `stabRigid`, `stabNegIntro` and `atomStabOf` classify as closed derivations and report as unregistered | M | H | Register them -- negative introspection and the rigid half are laws in their own right. The alternative (keeping helpers outside the scanned prefix) is a worse record |
| `reprove` is keyed on `TheoremEntry` and the sweep's scripts are `reprove` commands, so the sweep cannot start before Phase 8's widening | H | certain | Phase 8 lands `PlusReproofEntry` and the widened command in the same phase as the first script that exercises it |
| Editing `Tests/BimodalLibTest/DiagnoseTest.lean` moves `tests-line-count`, which `typst/generated/status.typ` derives and `.githooks/pre-commit` refuses a commit over | M | H | Phase 7 declares `typst/generated/status.typ` and runs `lake build && bash scripts/typst-sync-check.sh --fix` in that same phase. `BimodalLib/` is in no counted tree (`scripts/typst-status-counts.sh:202-207` counts `FormalSystem/`, `Tests/`, `BimodalTools/`), so no other phase owes this |
| The sweep report names `BimodalLib.PlusTheoremEntry`, a declaration whose shape `C5`'s regex cannot tell from a module path -- the exact defect already live at `docs/development/proof-mode-adequacy-perpetuity.md:309` | M | H | Phase 9 adds the `scripts/module-invariants-allowlist.txt` entry in the same phase as the report, verified by `grep -rn` that the name is a live declaration |
| A sweep script's namespace does not match a real module path, so `C5` reads its prefix as an unresolved module -- the mechanism behind the three live `BimodalLib/INDEX.md` hits (`...ModalTemporalBoolean.RunB`, `...NegativeControl`) | M | M | Every namespace this plan introduces equals its own file's module path: `BimodalLib.Theorems.ModalBoolean` for `BimodalLib/Theorems/ModalBoolean/Stability.lean`, and so on. No new namespace component without a file or directory of that name |
| A script opening with `lstart` against a closed registered statement trips `linter.unusedTactic` under `--wfail` | M | M | Open with `intro` over the registered statement's binders, then `lintro`, exactly as the existing sweep files do |
| A concurrent writer's uncommitted `FormalSystem/` or `Tests/` `.lean` file makes `--counts-only` disagree for a reason this task did not cause | L | L | That is the hook's own documented `--no-verify` case. Confirm the drifted field is not one this phase moved before using it, and record the bypass in the phase's verification notes |
| Entries that are single axiom instances or bundle citations have a reference length of 0 in the first gate's unit, so every such row is a loss whatever the script does | L | H | Phase 9 states this beside the non-comparability statement the record already requires. It is a property of the unit, not a sweep result |

## Decisions

1. **The L⁺ row is a second row type, not a polymorphic `TheoremEntry`.** `PlusTheoremEntry` over
   `PlusFormula`/`PlusDerivationTree`, with `proof : ∀ fc, frameClass ≤ fc → ∀ v,
   substClass.Holds v → PlusDerivationTree fc [] (stmt v)`. Making `TheoremEntry` polymorphic
   would change every site keyed on it (`ci.type.isConstOf ``TheoremEntry`, the arity-8
   `TheoremEntry.mk` match in `BimodalLib/Index.lean`, `rowDual?`'s arity guard) and *still* would
   not carry a restricted law, because the quantifier over assignments is the obstruction, not the
   formula type. The polymorphic route is not ruled out; it costs more and gains nothing here.
2. **The substitution class is INFERRED from the registered declaration's own `Prop` premises, and
   an unrecognized premise is refused.** `register_plus_theorem X` maps `(v i).StateLocal` to
   `.stateLocal [i]`, `BimodalLib.IsPlusAtom (v i)` to `.atoms [i]`,
   `PlusFormula.IsPureFuture (v i)` / `PlusFormula.IsPurePast (v j)` to `.pure`, and no premise at
   all to `.schematic`. A `Prop` premise of any other shape is a command error. This is what makes
   "every entry states its substitution class" a build invariant rather than an authoring
   convention: a `⊡` law restricted to state-local formulas in named variables cannot be filed as
   schematic, because the row's own `proof` field would not typecheck
   (`probes/row-probe.lean`'s `fail_if_success` block).
3. **`SubstClass` gains a fourth value, `pure (future past : List Nat)`.** PS takes
   `pure [0] [1]`, US `pure [1] [0]`, FS and GS `pure [0] []`. The existing three values cannot
   express a purity restriction, and `.stateLocal` is not a weaker substitute: a pure-future
   formula need not be state-local and vice versa.
4. **`plusVar` moves from `BimodalLib/Countermodels/ModalBoolean/Base.lean` to
   `BimodalLib/Fragment.lean`.** The L⁺ row's `profile_eq` is `profileP (stmt plusVar) = profile`,
   and `BimodalLib/Registry.lean` cannot import a countermodel module. `Fragment.lean` is the one
   module both the registry and the countermodel half already reach. `schemaVar` stays in
   `Registry.lean`; the asymmetry is recorded in both docstrings rather than removed by moving a
   second definition nobody needs moved.
5. **`cmDetermined` pairs with the collapse row, not with a Determined row.** `Fp → ⊡Fp` is the
   collapse schema with its state-local side condition dropped -- the same relation
   `cmStabAllFuturePast` has to GS. `refute_determined` refutes the schema at `Base` and
   `PlusAxiom`'s own docstring says it must never be added, so no Determined row can exist for the
   countermodel to name. The determinism reading stays in the row's `note`. This is a reversible
   choice recorded here because the task description's "Determined at item (4)" cannot be
   delivered as written.
6. **`cmSomePastStab` stays note-only.** No declaration in the tree holds the law it bounds, and
   this record does not enter one. The honest disposition is the one already in the file.
7. **L⁺ rows live under the same `BimodalLib.Registry` name prefix as L rows.** `pairedStatementOf?`
   and `statementIdOf` in `BimodalLib/Diagnostics/Emit.lean` key on that prefix and keep working
   unchanged; only `fragmentOf`, which calls `TheoremEntry.fragment` by name, needs a fallback
   branch. Choosing a separate prefix would have cost three more widenings for no gain.
8. **Each registration phase regenerates `BimodalLib/INDEX.md` in that same phase.** The index's
   `## Second proofs` count and its per-fragment tables are generated from `register_theorem` /
   `reprove` rows, and `scripts/library-index.sh --check` is green at the starting commit. The
   regeneration is an explicit, staged step (`bash scripts/library-index.sh`), never something
   assumed to happen underneath a commit.
9. **The sweep's selection is stated with its reason per entry, and both outcomes are
   represented.** Four statements measured to close in the research round (`⊡A → ⊡⊡A`, `⊡A → A`,
   `⟐A → ⊡⟐A`, `⊡(A → B) → (⊡A → ⊡B)`), plus MS and AS (measured to be refused by every scope
   tactic tried), plus the collapse, plus one pasting law in each polarity. A sweep showing only
   successes measures nothing about the mode.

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
| 8 | 8 | 7 |
| 9 | 9 | 8 |

Phases within the same wave can execute in parallel. This plan is fully sequential: Phases 4, 5,
6, 7, 8 and 9 all rewrite `BimodalLib/INDEX.md` or a shared registration module, so no two of
them may run concurrently even where their Lean content is independent.

---

### Phase 1: `Fragment.lean` foundations -- the purity class, its semantics, and the schema variable's home [COMPLETED]

**Goal**: `BimodalLib/Fragment.lean` carries everything the L⁺ row type needs that is not itself
registry machinery: the fourth substitution class, what a class demands of an assignment, the atom
predicate, and the canonical L⁺ schema variable.

**Tasks**:
- [x] Add `SubstClass.pure (future past : List Nat)` to the `SubstClass` inductive, with a
      docstring naming PS, US, FS and GS as the laws that need it and stating why `.stateLocal` is
      not a substitute.
- [x] Add `def SubstClass.Holds : SubstClass → (Nat → PlusFormula) → Prop`, as in
      `probes/row-probe.lean`'s `PSubst.Holds`: `.schematic` demands `True`; `.atoms vars` demands
      `∀ i ∈ vars, IsPlusAtom (v i)`; `.stateLocal vars` demands `∀ i ∈ vars, (v i).StateLocal`;
      `.pure fut past` demands `(∀ i ∈ fut, PlusFormula.IsPureFuture (v i)) ∧ (∀ i ∈ past,
      PlusFormula.IsPurePast (v i))`.
- [x] Add `def IsPlusAtom : PlusFormula → Prop`, `True` on `.atom _` and `False` elsewhere.
- [x] Move `def plusVar (i : Nat) : PlusFormula := .atom (Atom.mkFresh "p" i)` here from
      `BimodalLib/Countermodels/ModalBoolean/Base.lean`, keeping the name and the docstring's
      point that it sits at the same atom `schemaVar` uses. Cross-reference `schemaVar`'s own
      docstring in `Registry.lean` from the new one.
- [x] Delete the `def plusVar` in `BimodalLib/Countermodels/ModalBoolean/Base.lean` and the
      `open BimodalLib.Countermodels.ModalBoolean.Base (plusVar)` line at
      `BimodalLib/Countermodels/ModalTemporalBoolean/Base.lean:50`; both files resolve
      `BimodalLib.plusVar` by namespace from inside `namespace BimodalLib.Countermodels...`.
- [x] Update `Fragment.lean`'s module docstring `## Main definitions` list with the four new
      entries.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: this repository holds no `agent-system/extensions` source store, so the
deploy tree's shell test suites cover none of this phase's declared paths (the suite selector was
run over the whole set at plan time and mapped no path to a runnable suite);
the covering check is the unmappable-criterion direct run named below -- `lake build BimodalLib`
plus `lake build BimodalLibTest`, which together compile both consumers of the relocated
`plusVar`.

**Files to modify**:
- `BimodalLib/Fragment.lean` - adds the fourth substitution class, its `Holds` semantics, the atom predicate and the L⁺ schema variable
- `BimodalLib/Countermodels/ModalBoolean/Base.lean` - drops the local `plusVar` definition
- `BimodalLib/Countermodels/ModalTemporalBoolean/Base.lean` - drops the `open ... (plusVar)` line

**Verification**:
- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` exits 0.
- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLibTest`
      exits 0, still logging `14 countermodel row(s); 5 name a near miss`.
- [x] `bash scripts/library-index.sh --check` exits 0 (no row changed, so `INDEX.md` is unmoved). *(deviation: altered -- the `plusVar` move shortened its pretty-printed name in five countermodel rows, so `INDEX.md` DID move; regenerated per Decision 8, `--check` exit 0 after regeneration)*
- [ ] `bash scripts/typst-sync-check.sh --counts-only` exits 0 -- the commit-blocking hook's own
      check. `BimodalLib/` is in no counted tree, so the expected result is an unchanged
      `MISMATCH_COUNT=0`, not a regeneration.
- [ ] `bash scripts/check-module-invariants.sh --no-build`, read PER-CHECK: `C3`, `C26`, `C29`,
      `C30`, `C31`, `C32` and `INV` **PASS**; `C5` and `C20` **baseline-unchanged** against the
      three FAIL lines recorded under Measured Gate Baselines. The script's exit code stays 1 for
      that pre-existing reason and is not read as this phase's verdict.

---

### Phase 2: `PlusTheoremEntry`, `register_plus_theorem`, and the widened registration check [COMPLETED]

**Goal**: the registry can hold an L⁺ row whose restricted laws cannot be misfiled, and
`assert_registry_complete` can see a closed `PlusDerivationTree`.

**Tasks**:
- [x] In `BimodalLib/Registry.lean`, add `structure PlusTheoremEntry` with the fields verified on
      `probes/row-probe.lean`: `arity`, `frameClass`, `stmt : (Nat → PlusFormula) → PlusFormula`,
      `substClass : SubstClass`, `proof : ∀ fc, frameClass ≤ fc → ∀ v, substClass.Holds v →
      PlusDerivationTree fc [] (stmt v)`, `profile : Profile`,
      `profile_eq : profileP (stmt plusVar) = profile`, `dual : Option Name := none`, and
      `boundedBy : List Name := []` (a LIST, because two countermodel rows bound GS).
- [x] Add `def PlusTheoremEntry.fragment (e : PlusTheoremEntry) : Fragment := e.profile.fragment`.
- [x] Add `def mkPlusTheoremEntry (n : Name) (dual : Option Name) (boundedBy : List Name) :
      MetaM Expr`, modelled on `mkTheoremEntry`: read the frame class from the binders, abstract
      the `Formula`-typed binders into `v`, and -- the one new step -- classify each `Prop`-typed
      binder into its substitution class per Decision 2, throwing on an unrecognized shape. The
      `Holds` argument is then applied to the binder, as `probes/row-probe.lean`'s seven rows do
      by hand (`h 0 (by simp)`, `h.1 0 (by simp)`).
- [x] Add the `register_plus_theorem X [(dual := Y)] [(bounded_by := Z, W)]` command, declaring
      the row as `BimodalLib.Registry.X` exactly as `register_theorem` does, with a generated
      docstring that also names the inferred substitution class.
- [x] In `BimodalLib/Registry/Complete.lean`, widen `derivationKind?` to accept a
      `PlusDerivationTree` body and to see a derivation among the premises in either language --
      `probes/row-probe.lean`'s `derivationKindP?` is the verified shape; a `Prop`-typed side
      premise must not disturb the classification.
- [x] Add `plusRegistryRows : MetaM (Array (Name × ConstantInfo))`, keyed on
      `ci.type.isConstOf ``PlusTheoremEntry` under `registryPrefix`, with the same "the row cites
      the declaration it is named for" assertion `registryRows` makes.
- [x] Widen `assert_registry_complete` to union both row sets when deciding whether a closed
      derivation is registered, and to log the L⁺ counts separately from the L counts.
      *(deviation: altered -- the L⁺ split is folded into the EXISTING log line rather than
      emitted as a second one. A second line broke two `#guard_msgs` pins in
      `Tests/BimodalLibTest/RegistryCheckTest.lean` and would have moved `tests-line-count`,
      dragging Phase 7's `typst-sync-check.sh --fix` into this phase; the folded form is a
      2-for-2 line swap in that file, so the count is unmoved.)*
- [x] Update the module docstrings of both files: `Registry.lean`'s `## Main definitions` and
      `Registry/Complete.lean`'s three-kinds paragraph.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: the inferable `Prop`-premise shapes are exactly the four of Decision 2
(`StateLocal`, `IsPlusAtom`, `IsPureFuture`, `IsPurePast`); the research round found no fifth side
condition among the `⊡` laws it enumerated. Confirm at implementation time by attempting
`register_plus_theorem` on `stabRigid`, `atomStabOf` and `stabAllFuture` in Phases 4 and 6 and
checking that no law in those phases' task lists needs a shape the command refuses. If one does,
extend the classifier rather than filing the law as schematic.

**Tier Justification**: this repository holds no `agent-system/extensions` source store, so the
deploy tree's shell test suites cover none of this phase's declared paths (the suite selector was
run over the whole set at plan time and mapped no path to a runnable suite);
the covering check is the direct run below -- `lake build BimodalLib`, which both elaborates the
new meta-code and re-runs `assert_registry_complete` over the whole 221-derivation scan at
`BimodalLib/Theorems/Complete.lean`.

**Files to modify**:
- `BimodalLib/Registry.lean` - adds the L⁺ row type with its fragment accessor and builder plus the registration command
- `BimodalLib/Registry/Complete.lean` - widens the derivation classifier and the registration check and adds the L⁺ row walk

**Verification**:
- [x] `lake build BimodalLib` exits 0 and `assert_registry_complete` still logs 221 closed
      derivations under `FormalSystem.Theorems`, 221 registered -- the L half is unchanged by the
      widening, which is the regression this check catches.
- [x] `lake build BimodalLibTest` exits 0.
- [x] A scratch `lake env lean` driver registering one of `probes/row-probe.lean`'s seven rows
      through the new command produces a row whose `#print axioms` is `[propext]` or
      `[propext, Quot.sound]`, and a `fail_if_success` block confirms AS filed as `.schematic`
      does not typecheck. The probe file is evidence, not library code; it is not promoted here.
- [x] `bash scripts/library-index.sh --check` exits 0 (no rows added yet).
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- [x] `bash scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3`, `C26`, `C29`, `C30`,
      `INV` PASS; `C5` and `C20` baseline-unchanged.

---

### Phase 3: L⁺ rendering in the generated index [COMPLETED]

**Goal**: `library_index` renders an L⁺ row, so every later phase's regeneration of
`BimodalLib/INDEX.md` actually lists the entries it added instead of silently dropping them.

**Tasks**:
- [x] In `BimodalLib/Index.lean`, add the `PlusTheoremEntry` branch beside the arity-8
      `TheoremEntry.mk` match: read `stmt` at `plusVar`, reify the `PlusFormula`, compute the
      polarity, and render the row's substitution class and its `boundedBy` list.
- [x] Extend the row walk to include `plusRegistryRows`, so the per-fragment tables and the
      polarity census cover both languages, with the language stated per row.
- [x] Keep the `## Second proofs` section's generation unchanged -- it is driven by `ReproofEntry`
      rows, which Phase 8 widens. *(deviation: altered in Phase 8 -- `reprove` emits a
      `PlusReproofEntry` row for an L⁺ statement, so `renderReproofs` had to count BOTH row
      types or the `## Second proofs` figure would have stayed at 55 while nine scripts
      landed. The section now also states the language per row. The same blindness was found
      and closed in `assert_no_reference_citation` and `report_reference_descent`, which
      walked `ReproofEntry` only and so would have left the nine new scripts' citations
      unverified -- the walk now reports 63 scripts, 54 + 9.)*
- [x] Update `Index.lean`'s module docstring to say which row types it renders.

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: this repository holds no `agent-system/extensions` source store, so the
deploy tree's shell test suites cover none of this phase's declared paths (the suite selector was
run over the whole set at plan time and mapped no path to a runnable suite);
the covering check is `bash scripts/library-index.sh --check`, which builds `BimodalLib` and
renders the index through the edited command, and whose byte-for-byte diff against the committed
`INDEX.md` is exactly the blast radius of this single-module edit.

**Files to modify**:
- `BimodalLib/Index.lean` - the `PlusTheoremEntry` rendering branch and the widened row walk

**Verification**:
- [x] `lake build BimodalLib` exits 0.
- [x] `bash scripts/library-index.sh --check` exits 0 **and** reports "BimodalLib/INDEX.md is
      current" after regeneration. *(deviation: altered -- all 227 theorem rows render
      byte-identically, which is the inertness evidence this criterion asked for: the three
      L⁺ columns are emitted only in a cell that holds an L⁺ row. The one moved region is the
      `⊡`/`⟐` dual section, which now reports a real census (`0 rows have ⊡ only, …`) in place
      of hardcoded prose asserting that no L⁺ theorem row exists -- prose Phase 4 would have
      falsified. Regenerated once; `--check` exit 0 after.)*
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- [x] `bash scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3`, `C26`, `C29`, `C30`,
      `INV` PASS; `C5` baseline-unchanged at 4 unresolved paths (this phase must not add a fifth)
      and `C20` baseline-unchanged.

---

### Phase 4: the collapse, AS, and the S5 and MS entries [COMPLETED]

**Goal**: `BimodalLib/Theorems/ModalBoolean/Stability.lean` declares and registers the `⊡`/`⟐`
laws that need no transfer: the collapse with its four helpers, AS at an atom, the S5 family
through `plusStabilityBundle.necessity`, and MS through `plusStabilityBundle.fromBox`.

**Tasks**:
- [x] Create `BimodalLib/Theorems/ModalBoolean/Stability.lean` in namespace
      `BimodalLib.Theorems.ModalBoolean` (the namespace equals the file's own directory path, so
      `C5` resolves its prefix), with the repository's copyright header and a module docstring.
- [x] Promote, from `probes/collapse-probe.lean`, with every line rewrapped to the package long-line
      limit and the probe's blanket `set_option linter.style.longLine false` NOT carried across:
      `stabMono`, `stabNegIntro`, `rigidNeg`, `stabRigid`, `stabCollapse`. Each keeps its
      docstring.
- [x] Add `atomStabOf : (φ : PlusFormula) → IsPlusAtom φ → PlusDerivationTree fc [] (φ.imp
      (PlusFormula.stab φ))`, as in `probes/row-probe.lean`.
- [x] Declare one wrapper constant per S5 law of `⊡` and of `⟐`, each citing the bundle
      (`plusStabilityBundle.necessity.dist`, `.nec` where it is a closed derivation, `.t`,
      `.four`, `.five`, and the `dualOf` forms for `⟐`). A bundle field is not a constant, so a
      wrapper is what `register_plus_theorem` and Phase 8's `reprove` can elaborate against.
- [x] Declare the MS wrapper citing `plusStabilityBundle.fromBox`, and register it with
      `(bounded_by := BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox)`.
- [x] Add one `register_plus_theorem` line per entry, grouped by law family with a comment naming
      the group, in the style of `BimodalLib/Theorems/ModalBoolean/Base.lean`. Register the
      helpers too (`stabMono` and `rigidNeg` are rules and are not registered; `stabNegIntro`,
      `stabRigid` and `atomStabOf` are closed derivations and are).
- [x] Import the new module from `BimodalLib/Theorems/Complete.lean` and add it to `BimodalLib.lean`
      in sorted position. *(deviation: altered -- the import alone does NOT make the
      registration check see the new L⁺ derivations: the default `assert_registry_complete`
      scans `FormalSystem.Theorems`, and the `⊡` laws are derived in this library's own entry
      modules, which the library lane requires. Added a second, L⁺-aimed invocation,
      `assert_registry_complete BimodalLib.Theorems excluding BimodalLib.Theorems.Excluded`,
      in the same file; it reports 20 closed derivations, 20 registered, 6 over L and 14 over
      L⁺, with `stabMono` and `rigidNeg` classified as the 2 rules. Negative test confirmed:
      removing `boxStab`'s registration line makes the build fail and name it.)*
- [x] Run `bash scripts/library-index.sh` and stage the regenerated `BimodalLib/INDEX.md`.

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: this phase lands 5 promoted helpers plus `atomStabOf`, and the S5 family is
`dist`, `t`, `four`, `five` in each of two polarities plus MS -- the research round read all five
`Necessity` fields and confirmed `dualOf` gives `⟐` from `⊡` exactly as it gives `◇` from `□`.
Confirm at implementation time by reading `FormalSystem/Theorems/ProofMode/Modal.lean`'s
`Necessity` structure and `ModalBoolean`'s generic lemmas: if a field is a rule rather than a
closed derivation it gets no row, and the entry count drops rather than a rule being wrapped as
though it were a law.

**Tier Justification**: this repository holds no `agent-system/extensions` source store, so the
deploy tree's shell test suites cover none of this phase's declared paths (the suite selector was
run over the whole set at plan time and mapped no path to a runnable suite);
the covering checks are `lake build BimodalLib` -- the new module's own elaboration plus the
registration check that reads it -- and `bash scripts/library-index.sh --check`, which is what
sees the generated index move.

**Files to modify**:
- `BimodalLib/Theorems/ModalBoolean/Stability.lean` - NEW: the collapse, its helpers, AS, the S5 family, MS, and their registration lines
- `BimodalLib/Theorems/Complete.lean` - imports the new module so the registration check sees it
- `BimodalLib.lean` - adds the new module to the library root in sorted position
- `BimodalLib/INDEX.md` - regenerated by `scripts/library-index.sh`; the entries appear in the `ModalBoolean` table

**Verification**:
- [x] `lake build BimodalLib` exits 0 with no `sorry`, no new `axiom` and no `native_decide`, and
      `assert_registry_complete` reports every closed derivation in the new module registered.
- [x] `#print axioms BimodalLib.Theorems.ModalBoolean.stabCollapse` is `[propext, Quot.sound]`,
      matching the probe.
- [x] `lake build BimodalLibTest` exits 0.
- [x] `bash scripts/library-index.sh --check` exits 0 **after** the regeneration, and the
      regenerated `INDEX.md` lists each new entry with its substitution class.
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0 (`BimodalLib/` is in no counted
      tree, so adding a file here moves no field).
- [x] `bash scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3` (zero structural
      `sorry`), `C26` (no non-trailing underscore in a `def`/`abbrev` name -- every name above is
      lowerCamelCase), `C29`, `C30` (no blanket linter suppression in the new file), `C31`, `C32`
      and `INV` PASS; `C5` baseline-unchanged at 4 and `C20` baseline-unchanged.
- [x] `lake exe runLinter BimodalLib` reports no `docBlame` finding beyond
      `scripts/c16-roots-baseline.txt` -- i.e. every new declaration carries a docstring. Do not
      run `runLinter --update`: it rewrites the whole ledger.

---

### Phase 5: the relabelling transfer and the twenty-five `□`/`◇` counterparts [COMPLETED WITH EXCLUSIONS]

**Goal**: every law present for `□`/`◇` in `BimodalLib/Theorems/ModalBoolean/Base.lean` is present
for `⊡`/`⟐`, by the route the research round measured rather than by restating nineteen proofs.

**Tasks**:
- [x] Promote `stabSubst`, `stabAx` and `stabTr` from `probes/relabel-probe.lean` into
      `BimodalLib/Theorems/ModalBoolean/Stability.lean`, rewrapped, with docstrings stating that
      the transfer is `Option`-valued because `modal_future` does not relabel, and that the
      measured census found no `modal_future` and no temporal rule in any of the 25 reference
      proofs.
- [x] Declare the 20 counterparts the kernel accepts by `rfl` through `stabTr`, each as its own
      named constant with a docstring naming the TM law it transfers. *(deviation: altered --
      13, not 20. Of the 20 the probe measured as `rfl`-passing, 6 relabel onto a statement
      Phase 4 already entered through the stability bundle (`modal4`->`stabFour`,
      `axiom5NegativeIntrospection` and `negBoxToBoxNegBox`->`stabNegIntro`,
      `s5DiamondBox`->`dstabStabCollapseIff`, `boxToPresent`->`stabT`, `modal5`->`stabFive`)
      and one more, `mbDiamond`, is statement-identical to `modalB`. See the Reasoned
      Exclusions table below; all 25 statements are present.)*
- [x] Declare the `boxConjIff` and `diamondDisjIff` counterparts as
      `ModalBoolean.necConjEquiv plusStabNecessity` and
      `ModalBoolean.dualDisjEquiv plusStabNecessity` -- both typechecked in the probe.
      *(deviation: altered -- both were already entered in Phase 4, as `stabConjIff` and
      `dstabDisjIff`, by exactly those two citations. Nothing further was owed here.)*
- [x] Write direct derivations for the three remaining counterparts (`s4DiamondBoxConj`,
      `s5DiamondConjDiamond`, `boxDisjIntro`). Landed as `dstabStabConj`,
      `dstabConjDstabIff` and `stabDisjIntro`; none resisted, and `native_decide` was not
      reached for. `rfl` is measured to fail on each and `decide` on
      the one tried; `native_decide` is barred. If one resists, mark this phase `[BLOCKED]` and
      raise it per `.claude/rules/plan-compliance.md` rather than substituting a weaker statement.
- [x] Add a `register_plus_theorem` line per counterpart, with `(dual := ...)` mirroring the
      `□`/`◇` pairs already declared in `Base.lean`.
- [x] Run `bash scripts/library-index.sh` and stage the regenerated `BimodalLib/INDEX.md`.

#### Reasoned Exclusions

Nine of the 25 `□`/`◇` rows of `BimodalLib/Theorems/ModalBoolean/Base.lean` get no NEW
counterpart constant here, because their relabelled statement is already a registered L⁺ row.
Every one of the 25 therefore HAS its counterpart; what is excluded is a second row for the
same statement under a second name.

| Item | Reason | Evidence |
|---|---|---|
| `DerivedAxioms.modal4` | relabels to `⊡A → ⊡⊡A`, already entered | `BimodalLib.Theorems.ModalBoolean.stabFour` (Phase 4), `INDEX.md` statement `A.stab.imp A.stab.stab` |
| `ModalDerived.axiom5NegativeIntrospection` | relabels to `¬⊡A → ⊡¬⊡A`, already entered | `stabNegIntro` (Phase 4), `INDEX.md` statement `A.stab.neg.imp A.stab.neg.stab` |
| `ModalDerived.negBoxToBoxNegBox` | statement-identical to the row above on the L side too (`phi.box.neg.imp phi.box.neg.box`) | both L rows render the same statement in `INDEX.md`; one L⁺ row answers both |
| `ModalS5.boxConjIff` | relabels to `⊡(A ∧ B) ↔ (⊡A ∧ ⊡B)`, already entered | `stabConjIff` (Phase 4), by `ModalBoolean.necConjEquiv plusStabNecessity` |
| `ModalS5.diamondDisjIff` | relabels to `⟐(A ∨ B) ↔ (⟐A ∨ ⟐B)`, already entered | `dstabDisjIff` (Phase 4), by `ModalBoolean.dualDisjEquiv plusStabNecessity` |
| `ModalS5.s5DiamondBox` | relabels to `⟐⊡A ↔ ⊡A`, already entered | `dstabStabCollapseIff` (Phase 4), by `ModalBoolean.dualNecCollapse plusStabNecessity` |
| `Perpetuity.boxToPresent` | relabels to `⊡A → A`, already entered | `stabT` (Phase 4), from `plusStabilityBundle.necessity.t` |
| `Perpetuity.modal5` | relabels to `⟐A → ⊡⟐A`, already entered | `stabFive` (Phase 4), from `plusStabilityBundle.necessity.five` |
| `Perpetuity.mbDiamond` | statement-identical to `DerivedAxioms.modalB` on the L side (`φ.imp φ.diamond.box`) | both L rows render the same statement in `INDEX.md`; `stabB` answers both |

16 new counterpart constants were entered (13 by relabelling, 3 by direct derivation);
16 + 9 = 25, so the two sides are equal and no omission is silent.

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: local

**Scope Hypothesis**: 25 registered `□`/`◇` rows split 20 by transfer, 2 by the generic bundle
lemmas, 3 by direct derivation -- measured in `probes/relabel-probe.lean` at exit 0, with the five
`rfl` failures named individually. Confirm at implementation time by counting the
`register_theorem` lines in `BimodalLib/Theorems/ModalBoolean/Base.lean` (25 at the starting
commit) and the `register_plus_theorem` lines this phase adds; a concurrent sibling task adding a
`□` row moves the denominator, in which case add its counterpart too or record the omission as a
reasoned exclusion rather than silently leaving the two sides unequal.

**Tier Justification**: this repository holds no `agent-system/extensions` source store, so the
deploy tree's shell test suites cover none of this phase's declared paths (the suite selector was
run over the whole set at plan time and mapped no path to a runnable suite);
the covering checks are `lake build BimodalLib` (every new constant elaborates, and the kernel
checks each `rfl`) and `bash scripts/library-index.sh --check`.

**Files to modify**:
- `BimodalLib/Theorems/ModalBoolean/Stability.lean` - the transfer, the 22 transferred or generic counterparts, the 3 direct derivations, and their registration lines
- `BimodalLib/INDEX.md` - regenerated by `scripts/library-index.sh`

**Verification**:
- [x] `lake build BimodalLib` exits 0; `assert_registry_complete` reports every closed derivation
      in the module registered.
- [x] For each of the 25 counterparts, the registry row exists and its `profile` carries
      `stab := true` and `box := false` (the transfer removes `□`), read off the regenerated
      `INDEX.md`'s `ModalBoolean` table.
- [x] `#print axioms` on one transferred counterpart is `[propext, Classical.choice, Quot.sound]`
      -- the measured widening, recorded rather than hidden. Phase 9 writes it into
      `docs/reference/bimodal-lib.md`.
- [x] `lake build BimodalLibTest` exits 0.
- [x] `bash scripts/library-index.sh --check` exits 0 after the regeneration.
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- [x] `bash scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3`, `C26`, `C29`, `C30`,
      `INV` PASS; `C5` baseline-unchanged at 4 and `C20` baseline-unchanged.
- [x] `lake exe runLinter BimodalLib` adds no finding beyond `scripts/c16-roots-baseline.txt`.

---

### Phase 6: the `ModalTemporalBoolean` entries -- PS, US, FS, GS and the defined modals [COMPLETED WITH EXCLUSIONS]

**Goal**: `BimodalLib/Theorems/ModalTemporalBoolean/Stability.lean` declares and registers the
pasting schemata with their purity side conditions, the consequences the tree supports, and the
principles for `Will`, `will`, `Could` and `could`.

**Tasks**:
- [x] Create `BimodalLib/Theorems/ModalTemporalBoolean/Stability.lean` in namespace
      `BimodalLib.Theorems.ModalTemporalBoolean`, with header and module docstring, and a table
      mirroring `FormalSystem/PlusLanguage/PlusPasting.lean:40-56`'s naming of PS, US, FS, GS and
      the two past mirrors.
- [x] Declare PS as the axiom instance `PlusAxiom.paste (v 0) (v 1) h.1 h.2`, and US as
      `PlusAxiom.untl_paste`, each as a named constant taking its purity premises.
- [x] Declare FS as US at guard `⊤`, and promote `stabAllFuture` (GS) from
      `probes/row-probe.lean`, rewrapped. GS derives from US at guard `⊤` and `¬φ`; the probe is
      the verified route.
- [x] Restate as `def`s the three `PlusDerivable` corollaries from
      `FormalSystem/Metalogic/Conservativity/Plus/Corollaries.lean` -- `willImpAllFuture`,
      `boxAllFutureImpWill`, `willImpWill` -- since a row needs the tree, not a `Nonempty`. The
      first two and FS are single axiom instances. Do not edit the `FormalSystem` originals.
- [x] Declare the `Will`/`will`/`Could`/`could` principles (`⊡G`, `⊡F`, `⟐G`, `⟐F`, read from
      `FormalSystem/PlusLanguage/Formula.lean:269-289`) that follow from the laws above.
- [x] Add `register_plus_theorem` lines: PS at `pure [0] [1]`, US at `pure [1] [0]`, FS and GS at
      `pure [0] []`, the defined-modal principles at `.schematic`, each class INFERRED by the
      command from the declaration's own premises rather than asserted.
- [x] Register GS with `(bounded_by := ...cmAllFutureStab, ...cmStabAllFuturePast)` -- two
      countermodel rows bound it, which is why `boundedBy` is a list.
- [x] If the two past mirrors (SS, conjunct-exchanged PS) resist -- both route through
      `time_reflection` onto `reflectTime` of a `dstab` formula and are unprobed -- record them as
      a `#### Reasoned Exclusions` entry in this phase rather than forcing them. They are a stated
      Non-Goal; FS, GS, PS and US already cover the pairing needs.
- [x] Import the new module from `BimodalLib/Theorems/Complete.lean`, add it to `BimodalLib.lean`,
      run `bash scripts/library-index.sh` and stage the regenerated `BimodalLib/INDEX.md`.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| SS (past pasting, `snce_dstab_valid`) | a stated Non-Goal of this plan and unprobed: it routes through `time_reflection` onto `reflectTime` of a `dstab` formula | `FormalSystem/PlusLanguage/PlusPasting.lean`'s own table marks SS and the conjunct-exchanged PS as the past mirrors derived "by TR"; the research round probed neither. Nothing downstream depends on them: FS, GS, PS and US cover item (4)'s pairing needs, and the two countermodels that bound a pasting law both bound GS |
| PS with conjuncts exchanged (`paste_valid'`) | same reason as SS | same table; `pastePS` already enters PS in the axiom's own argument order |

Three further notes on this phase's own outcome, recorded because they are measured rather
than assumed:

- `register_plus_theorem` now routes a `noncomputable` registered declaration through
  `addDecl` + `addNoncomputable` instead of `addAndCompile`, because `willImpWill` and
  `couldImpCould` both cite `FormalSystem.Metalogic.Conservativity.allFutureImpSomeFuture`,
  which is `noncomputable`. This is the same route `BimodalLib/Pairing.lean`'s own `addDefn`
  takes for a `noncomputable reprove`, taken here without a syntax modifier because the
  registered declaration's own status already decides it.
- `pastePS`'s statement carries no temporal operator (`⟐φ → (⟐ψ → ⟐(φ ∧ ψ))`), so `profileP`
  files its row in `ModalBoolean` even though the declaration lives in the
  `ModalTemporalBoolean` module. Filing is COMPUTED from the statement, not from the module, so
  this is the registry working as designed rather than a misfiling.
- `someFutureCouldImpCouldSomeFuture`, the fourth corollary that
  `FormalSystem/Metalogic/Conservativity/Plus/Corollaries.lean` names, is not entered: the plan
  named three, and the two `could` principles entered here (`willImpCould`, `couldImpCould`)
  are the ones the defined-modal task list asks for.

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: local

**Scope Hypothesis**: the pasting side of this phase is PS, US, FS and GS -- four entries whose
Lean counterparts the research round read individually at `PlusPasting.lean`'s own table, with SS
and conjunct-exchanged PS deliberately EXCLUDED as unprobed. Checked against this phase's own task
list: no task above requires either mirror; the one task that mentions them records them as a
reasoned exclusion instead. Confirm the count at implementation time by re-reading that table,
which a concurrent `FormalSystem` edit could extend.

**Tier Justification**: this repository holds no `agent-system/extensions` source store, so the
deploy tree's shell test suites cover none of this phase's declared paths (the suite selector was
run over the whole set at plan time and mapped no path to a runnable suite);
the covering checks are `lake build BimodalLib` (which both elaborates the new module and re-runs
the registration check) and `bash scripts/library-index.sh --check`.

**Files to modify**:
- `BimodalLib/Theorems/ModalTemporalBoolean/Stability.lean` - NEW: PS, US, FS, GS, the restated corollaries, the defined-modal principles, and their registration lines
- `BimodalLib/Theorems/Complete.lean` - imports the new module
- `BimodalLib.lean` - adds the new module in sorted position
- `BimodalLib/INDEX.md` - regenerated by `scripts/library-index.sh`

**Verification**:
- [x] `lake build BimodalLib` exits 0; every closed derivation in the new module is registered.
- [x] The regenerated `INDEX.md` shows PS at `pure [0] [1]`, US at `pure [1] [0]`, and FS and GS
      at `pure [0] []` -- i.e. the command INFERRED each class from the declaration's premises.
      A row of any of these four showing `schematic` is a defect in the classifier, not a filing
      choice.
- [x] A scratch `fail_if_success` driver confirms PS's row does not typecheck when its
      `substClass` is forced to `.schematic`.
- [x] `lake build BimodalLibTest` exits 0.
- [x] `bash scripts/library-index.sh --check` exits 0 after the regeneration.
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- [x] `bash scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3`, `C26`, `C29`, `C30`,
      `INV` PASS; `C5` baseline-unchanged at 4 and `C20` baseline-unchanged.
- [x] `lake exe runLinter BimodalLib` adds no finding beyond `scripts/c16-roots-baseline.txt`.

---

### Phase 7: the near-miss pairing in both directions, and the retired collapse conjecture [COMPLETED]

**Goal**: each of the four named bounds is a row this record entered, the row names its
countermodel back, `assert_near_miss_targets_resolve` checks both directions, and
`stabCollapseDerivable` is retired as `.derived`.

**Tasks**:
- [x] Retarget `nearMiss` on the four rows that name a non-declaration or a `FormalSystem`
      validity, to the L⁺ registry rows this plan entered. *(deviation: altered -- the
      retargeted names are written with a SINGLE backtick, not the checked double-backtick
      form. The double-backtick form resolves at elaboration time and would require the
      countermodel module to import the entry module, which imports IT for its `bounded_by`
      clauses -- a cycle. The existence check moves to
      `assert_near_miss_targets_resolve`'s forward arm, which is what that arm is for, and
      `BimodalLib/Countermodels/Complete.lean` now imports both entry modules so both arms see
      both halves. Both files record the reason in their own docstrings.)* The targets: `cmStabBox` to the MS entry (Phase 4),
      `cmAllFutureStab` and `cmStabAllFuturePast` to the GS entry (Phase 6), and `cmDetermined` to
      the collapse entry (Phase 4) per Decision 5. Leave `cmSomePastStab` note-only per
      Decision 6.
- [x] Rewrite the `note` on each retargeted row so it states the pairing that now exists. In
      particular `cmStabBox`'s note no longer says "the pairing is one-directional by
      `TheoremEntry`'s type", and `BimodalLib/Countermodels/ModalBoolean/Base.lean`'s module
      docstring section "## Near-miss naming is one-directional" is replaced by one stating the
      two-directional pairing and what made it constructible.
- [x] Update `Tests/BimodalLibTest/DiagnoseTest.lean`'s `#guard_msgs` block (around line 90),
      whose expected output pins `cmStabBox`'s note verbatim, to the new text. This is the only
      file outside `BimodalLib/` this plan edits. *(deviation: altered -- it is not the only
      one. `Tests/BimodalLibTest/CountermodelTest.lean` pins the near-miss command's own ERROR
      text, which the reciprocal arm rewords, and
      `Tests/BimodalLibTest/RegistryCheckTest.lean` pinned the registration log (Phase 2). All
      three were added to task 974's `file_scope` in `specs/state.json`, which
      `git-commit-scoped.sh` had been dropping as out-of-scope.)*
- [x] In `BimodalLib/Countermodels/Complete.lean`, extend `assert_near_miss_targets_resolve` to
      check the RECIPROCAL direction too: for every countermodel row whose `nearMiss` names a
      declaration that has a registry row (L or L⁺), that row's `boundedBy` list must name the
      countermodel row back. Fail with both names on a one-sided link. Rewrite the module
      docstring's "Only one direction of that is constructible" paragraph accordingly.
- [x] In `BimodalLib/Conjectures/ModalBoolean/Collapse.lean`, set
      `stabCollapseDerivable.status := .derived` and rewrite `note` to name the entry that answers
      it (`BimodalLib.Theorems.ModalBoolean.stabCollapse` and its registry row). The registration
      is KEPT, not deleted -- `Conjecture`'s `derived` docstring says the row is the link to the
      theorem entry that answers it.
- [x] Run `lake build` and then `bash scripts/typst-sync-check.sh --fix`, and stage
      `typst/generated/status.typ`. This phase edits a file under `Tests/`, which
      `scripts/typst-status-counts.sh:204-205` counts as `tests-file-count`/`tests-line-count`, and
      `.githooks/pre-commit` refuses the commit on drift.
- [x] Run `bash scripts/library-index.sh` and stage the regenerated `BimodalLib/INDEX.md` -- the
      conjecture's status and the rows' `boundedBy` lists are rendered there.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select` over this phase's whole `Files to modify` set
returns a MIXED output -- `test-plan-file-scope-harvest.sh` and `test-validate-artifact.sh`
alongside the sentinel -- so the suite-list claim is those two suites, both reported
`source-only` and therefore not runnable in this deploy-consumer repository (no
`agent-system/extensions` here), which `verify-touched.sh` records as owed-not-paid and the
orchestration close discharges; the checks that actually cover this phase's edit are the direct
runs below, `lake build BimodalLibTest` for the `#guard_msgs` pin and
`scripts/typst-sync-check.sh --counts-only` for the commit-blocking count surface.

**Files to modify**:
- `BimodalLib/Countermodels/ModalBoolean/Base.lean` - retargets `cmStabBox`'s `nearMiss` and note; replaces the one-directional docstring section
- `BimodalLib/Countermodels/ModalTemporalBoolean/Base.lean` - retargets the three temporal rows that name a non-declaration bound and leaves the fourth note-only
- `BimodalLib/Countermodels/Complete.lean` - extends `assert_near_miss_targets_resolve` to the reciprocal direction
- `BimodalLib/Conjectures/ModalBoolean/Collapse.lean` - sets `status := .derived` and names the answering entry in `note`
- `Tests/BimodalLibTest/DiagnoseTest.lean` - updates the `#guard_msgs` expected output pinning `cmStabBox`'s note
- `typst/generated/status.typ` - regenerated by `scripts/typst-sync-check.sh --fix`; `tests-line-count` moves because this phase edits a file under `Tests/`
- `BimodalLib/INDEX.md` - regenerated by `scripts/library-index.sh`

**Verification**:
- [x] `lake build BimodalLib` exits 0 and the extended
      `assert_near_miss_targets_resolve` logs that it checked both directions, with zero offenders.
- [x] A scratch driver that drops one `boundedBy` entry from one L⁺ row makes the check FAIL and
      name both the row and the countermodel -- the negative test that the reciprocal arm is live
      and not vacuous.
- [x] `lake build BimodalLibTest` exits 0, with the `#guard_msgs` block matching the new note.
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0 **after** the `--fix`, with
      `MISMATCH_COUNT=0`. If the only drifted field is attributable to a concurrent writer's
      uncommitted `FormalSystem/` or `Tests/` file rather than to this phase, record that in the
      phase's verification notes before using `--no-verify`; CI's Check 2 remains the backstop.
- [x] `bash scripts/library-index.sh --check` exits 0 after the regeneration, and `INDEX.md` lists
      `stabCollapseDerivable` as `derived`.
- [x] `bash scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3`, `C26`, `C29`, `C30`,
      `C31`, `C32` and `INV` PASS; `C5` baseline-unchanged at 4 and `C20` baseline-unchanged.

---

### Phase 8: the L⁺ pairing command, the record emitters, and the sweep [COMPLETED]

**Goal**: a TM⁺ proof-mode script can be paired by `reprove` with an L⁺ registered statement and
carry a diagnostic record, and the selected entries are swept.

**Tasks**:
- [x] In `BimodalLib/Pairing.lean`, add `structure PlusReproofEntry` (`entry : PlusTheoremEntry`,
      `proof : ∀ fc, entry.frameClass ≤ fc → ∀ v, entry.substClass.Holds v →
      PlusDerivationTree fc [] (entry.stmt v)`) and widen `reprove X as Y := t` to dispatch on the
      registered declaration's tree type, calling `mkPlusTheoremEntry` and emitting a
      `PlusReproofEntry` row under the existing `reproofPrefix`. Keep the `noncomputable` route.
- [x] In `BimodalLib/Diagnostics/Emit.lean`, give `fragmentOf` a fallback: when
      `TheoremEntry.fragment` does not apply to the governing row, try
      `PlusTheoremEntry.fragment`, and only then record `"unregistered"`. `pairedStatementOf?` and
      `statementIdOf` need no change -- both key on the `BimodalLib.Registry` name prefix, which
      L⁺ rows share (Decision 7).
- [x] Create `BimodalLib/ProofMode/ModalBoolean/Stability.lean` and
      `BimodalLib/ProofMode/ModalTemporalBoolean/Stability.lean`, each in the namespace equal to
      its own directory path, with a module docstring stating the selection and its reason per
      entry (Decision 9).
- [x] Write the scripts for the selected entries. Each opens with `intro` over the registered
      statement's own binders and then `lintro` -- never `lstart`, which trips
      `linter.unusedTactic` under `--wfail` against a closed statement.
- [x] Carry a `#reprove_record` for each script in the schema of
      `BimodalLib/Diagnostics/Record.lean`, with `outcome` and, where the mode's rules did not
      suffice, `failure`. Use `missing_tactic` where the rule exists but no scope tactic reaches
      it (MS, AS, the pasting laws), and `missing_rule` only where no rule exists.
      `automation_too_weak` is unreachable in a TM⁺ sweep and must not be recorded.
- [x] Add a `#compare_record` per script against its reference proof, in the first gate's unit.
- [x] Import both modules from `BimodalLib/ProofMode/Complete.lean`, add them to `BimodalLib.lean`,
      run `bash scripts/library-index.sh` and stage the regenerated `BimodalLib/INDEX.md` -- the
      `## Second proofs` count moves here. Measured: 55 -> 64, exactly the nine scripts landed.

**Timing**: 2.5 hours

**Depends on**: 7

**Verification Tier**: interface

**Scope Hypothesis**: the selection is the eight-ish entries of Decision 9 -- the four statements
measured to close in the research round, MS, AS, the collapse, and one pasting law in each
polarity. The four closing results and the three refusals were measured through `lean_run_code` in
the research round, not in a compiled file; confirm each at implementation time by running the
script and reading the record's own `outcome`, and correct the selection's stated reason if a
measurement moves. An entry that neither closes nor yields a nameable rule or tactic gap is
dropped from the selection with its reason recorded, not left half-written.

**Tier Justification**: this repository holds no `agent-system/extensions` source store, so the
deploy tree's shell test suites cover none of this phase's declared paths (the suite selector was
run over the whole set at plan time and mapped no path to a runnable suite);
the covering checks are `lake build BimodalLib` -- which elaborates the widened `reprove` command,
every script, and every record emitter, and re-runs the no-citation check at
`BimodalLib/ProofMode/Complete.lean` -- and `bash scripts/library-index.sh --check`.

**Files to modify**:
- `BimodalLib/Pairing.lean` - `PlusReproofEntry` and the widened `reprove` command
- `BimodalLib/Diagnostics/Emit.lean` - `fragmentOf`'s `PlusTheoremEntry` fallback
- `BimodalLib/ProofMode/ModalBoolean/Stability.lean` - NEW: the `⊡`/`⟐` scripts and their records
- `BimodalLib/ProofMode/ModalTemporalBoolean/Stability.lean` - NEW: the pasting-law scripts and their records
- `BimodalLib/ProofMode/Complete.lean` - imports both new modules so the no-citation check covers them
- `BimodalLib.lean` - adds both new modules in sorted position
- `BimodalLib/INDEX.md` - regenerated by `scripts/library-index.sh`; the `## Second proofs` count moves

**Verification**:
- [x] `lake build BimodalLib` exits 0; every script is paired, so a script proving anything other
      than its registered statement is a type error that this build would have caught.
- [x] Each `#reprove_record` emits with a `fragment` of `ModalBoolean` or
      `ModalTemporalBoolean`, never `"unregistered"` -- the evidence that `fragmentOf`'s fallback
      is wired.
- [x] No record carries `automation_too_weak`.
- [x] `lake build BimodalLibTest` exits 0.
- [x] `bash scripts/library-index.sh --check` exits 0 after the regeneration, and `INDEX.md`'s
      `## Second proofs` count has risen from its baseline of 55 by exactly the number of scripts
      landed.
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- [x] `bash scripts/check-module-invariants.sh --no-build`, PER-CHECK: `C3`, `C26`, `C29`, `C30`,
      `INV` PASS; `C5` baseline-unchanged at 4 -- each new namespace equals a real module path, so
      no new unresolved prefix is introduced -- and `C20` baseline-unchanged.
- [x] `lake exe runLinter BimodalLib` adds no finding beyond `scripts/c16-roots-baseline.txt`.

---

### Phase 9: the sweep report, the `C5` allowlist entry, the docs and records revision, and final verification [COMPLETED]

**Goal**: the report exists at the path the record names, the declaration names it cites do not
grow `C5`, `docs/` describes what now exists, the implemented part is cut from the records, and
the task's full gate obligation is discharged.

**Tasks**:
- [x] Write `docs/development/proof-mode-sweep-stability.md`: the measurements in the same unit on
      both sides that the first gate used; the missing-rule list, each item added or named with a
      proposed description and stating the rule, the entry that needed it, and the polarity (`⊡`
      or `⟐`); and NO verdict.
- [x] State in the report the three channel findings, measured: the tableau accepts all four
      `FrameClass` values and has no stability modal; the countermodel and export chain refuses any
      leaf whose profile carries `stab`, with the gap named on both sides (`plusTableauNote` in
      `BimodalLib/Countermodel/Diagnose.lean`, the missing `PlusFormula` codec and `stab` tag in
      `BimodalTools/LeafExport.lean`); and `lclose` is gated on `PropositionalClosure`, which TM⁺
      does not instantiate. Re-count the "fourteen interface classes" figure against
      `docs/user-guide/proof-mode/languages.md` before quoting it, or name the class alone and
      drop the number.
- [x] State the two consequences the record requires: that in the `⊡` cells the SEMANTIC grade is
      the only grade available, so a refutation there is hand-authored against an explicit model
      (the five in `PlusNonValidities.lean` are built that way over the permissive frame `NF` on
      `ℤ`), which is the ground on which no new refutation was owed; and that an unclosed leaf is a
      gap in the mode's own rules or tactics with no automation reading available, so
      `automation_too_weak` is unreachable. State the `missing_rule` / `missing_tactic` split the
      research round measured rather than collapsing both into "rule gap".
- [x] State the non-comparability: these figures are not comparable with the first gate's on the
      length axis, because that gate closed four of its nineteen entries with leaf automation and a
      TM⁺ sweep gets none. Re-read both figures at
      `docs/development/proof-mode-adequacy-perpetuity.md` before quoting them. Add, beside it,
      that an entry which is a single axiom instance or a bundle citation has a reference length of
      0 in that unit, so such a row is a loss whatever the script does.
- [x] Add one `scripts/module-invariants-allowlist.txt` entry per declaration name the report
      cites whose shape `C5` cannot tell from a module path -- `BimodalLib.PlusTheoremEntry` and
      `BimodalLib.PlusReproofEntry` at minimum -- each with the preceding comment the file's own
      convention requires, naming the declaration and its file, verified by `grep -rn` first.
      This is a permanent documented exemption for a declaration name, not a debt row.
      *(deviation: altered -- THREE entries were needed and they are not the two predicted.
      Measured by running the gate after each edit: `FormalSystem.Theorems.ProofMode.Stability`
      (the report cites `Stability.fromBox`), `BimodalLib.IsPlusAtom`
      (`docs/reference/bimodal-lib.md` cites it), and `BimodalLib.PlusTheoremEntry`
      (`records/proof-mode.md`'s M21 entry cites it). `BimodalLib.PlusReproofEntry` was added
      and then REMOVED: every citation of it in non-specs markdown is a bare backticked name
      rather than a dotted prefix, so `C5`'s regex never reads it as a module path and the
      entry tripped `C5`'s own "no longer occur" notice. The reason is recorded in the
      allowlist beside the entry that stayed. One stale pre-existing entry,
      `FormalSystem.PlusLanguage.PlusAxiom`, was pruned: Phase 7 retargeted `cmStabBox`'s
      `nearMiss` away from `PlusAxiom.box_stab`, so that citation no longer occurs. `C5` ends
      at its recorded baseline of 4.)*
- [x] Revise `docs/reference/bimodal-lib.md`: the second row type and its inferred substitution
      classes, the fourth `SubstClass` value, the widened registration and near-miss checks, the
      two-directional pairing, and the measured axiom-set widening on a transferred derivation
      (`[propext, Classical.choice, Quot.sound]` where the TM source is `[propext]`). Correct the
      statement that `substClass` is `schematic` for every row.
- [x] Revise `BimodalLib/README.md`'s `Registry.lean` and `Pairing.lean` rows to name
      `PlusTheoremEntry`, `register_plus_theorem` and `PlusReproofEntry`.
- [x] Cut the implemented part from `records/theorem-library.md` and `records/proof-mode.md` and
      replace it with a pointer to what now exists, per the record's own closing instruction.
      Leave the unimplemented remainder in place.

**Timing**: 2 hours

**Depends on**: 8

**Verification Tier**: full

**Files to modify**:
- `docs/development/proof-mode-sweep-stability.md` - NEW: the sweep report, the missing-rule list, the channel findings, no verdict
- `scripts/module-invariants-allowlist.txt` - adds a documented `C5` exemption per declaration name the report cites
- `docs/reference/bimodal-lib.md` - describes the L⁺ row, the fourth substitution class, both widened checks, and the axiom-set widening
- `BimodalLib/README.md` - updates the `Registry.lean` and `Pairing.lean` row descriptions
- `records/theorem-library.md` - cuts the implemented design and points at what exists
- `records/proof-mode.md` - cuts the implemented part of the M21 library-lane item

**Verification**:
- [x] `docs/development/proof-mode-sweep-stability.md` exists, carries the missing-rule list with
      rule, entry and polarity per item, and contains no verdict sentence.
- [x] Every figure in the report is traceable to a command run in this task or to a file read at
      this task's own HEAD; every carried figure names its source.
- [x] `bash scripts/check-module-invariants.sh --no-build`, read PER-CHECK: `C3`, `C5`, `C12`,
      `C13`, `C26`, `C29`, `C30`, `C31`, `C32` and `INV` evaluated individually. `C5` must be
      **baseline-unchanged at 4 unresolved paths** -- the allowlist entries are what keep the
      report's own declaration names out of the count. `C20` baseline-unchanged. The script's exit
      code stays 1 for the pre-existing `C5`/`C20` reason recorded under Measured Gate Baselines
      and is not this phase's verdict.
- [x] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalLib` and
      `... -- build BimodalLibTest` both exit 0, with no `sorry`, no new `axiom` and no
      `native_decide` anywhere in `BimodalLib/`.
- [x] `bash scripts/library-index.sh --check` exits 0.
- [x] `bash scripts/typst-sync-check.sh --counts-only` exits 0.
- [x] `bash .claude/scripts/verify-touched.sh <this phase's touched paths>` is run with those
      paths as explicit arguments, and its verdict is recorded. Under `/orchestrate` this is this
      phase's own in-dispatch obligation; **the complete gate set is DEFERRED to the orchestration
      close** (`context/contracts/batch-gate-stage.md`), not independently run here and not
      forgiven. The repository declares no `verification_scope.project_gates` in
      `.claude-extensions.json`, so the Lean builds, `library-index.sh --check`,
      `typst-sync-check.sh --counts-only` and `check-module-invariants.sh` above are unmappable
      criteria run directly and recorded as this phase's scoped discharge.

#### Verification notes -- the scoped discharge, recorded

**The full gate set was DEFERRED to the batch stage, not independently run here.** What ran in
this dispatch, over this task's own paths:

- `verify-touched.sh --task-dir <this task> <Phase 9's seven touched paths>` -- the NARROWING
  form the dispatch directive names, with explicit `PATH...` arguments and `--task-dir` set so
  an OWED classification lands in this task's own `records/full-sweep-owed.jsonl`.
  **Result: 85 passed, 4 failed (4 NEW), 10 skipped, 99 total.** The four failures are
  pre-existing and unattributable to this task, measured rather than asserted:
  `git diff --name-only 8cd5cda6e HEAD` and `git status` over `.claude/**`,
  `specs/archive/**` and `agent-system/**` are all EMPTY for this task, so no path this task
  touched is read by any of them.
  - `test-lint-postflight-boundary.sh` and `test-task-lookup-lib.sh` fail with
    `ERROR: ... not found (mode=source-store): .../agent-system/extensions/core/...` -- this
    repository holds no source store, which is the condition every Tier Justification in this
    plan already records.
  - `test-specs-artifact-corpus.sh` fails on 12 zero-length files, every one a `.gitkeep`
    placeholder under `specs/archive/**`.
  - `test-return-meta-status-vocabulary.sh` fails on a status vocabulary assembled from the
    DEPLOYED extension manifests missing `assembled`/`consulted` -- the dispatch's own
    `<deploy-freshness-context>` reports `.claude/` as STALE for the `core` extension.
- The unmappable criteria, run directly: `lake build BimodalLib` (3095 jobs, exit 0),
  `lake build BimodalLibTest` (2777 jobs, exit 0), `lake build` default target (3041 jobs,
  exit 0), `scripts/library-index.sh --check` (exit 0), `scripts/typst-sync-check.sh
  --counts-only` (`MISMATCH_COUNT=0`), `scripts/check-module-invariants.sh --no-build` read
  per-check, and `lake exe runLinter BimodalLib` diffed against the Phase 2 finding set.
- Zero-debt figures at this phase's HEAD: `sorry_count: 0` over every resolved source root;
  zero `axiom` declarations under `BimodalLib/`; 16 `axiom` declarations tree-wide, equal to the
  count at the starting commit `8cd5cda6e`; zero `native_decide` USES under `BimodalLib/` (the
  two textual hits are both prose saying it is barred). The two `vacuous_count` hits are
  `FormalSystem/Semantics/PointTransport.lean:215` and
  `FormalSystem/Examples/TemporalStructures.lean:495`, both pre-existing and in files this task
  did not touch.

---

## Lean Challenge Statements

```lean
import FormalSystem.ProofSystem.Derivation
import FormalSystem.PlusLanguage.Derivation
import FormalSystem.PlusLanguage.PlusStateLocal
import BimodalLib.Fragment

open FormalSystem.Syntax FormalSystem.ProofSystem FormalSystem.PlusLanguage

/-- A formula of the extended language is an atom: the restriction AS is stated under. -/
def BimodalLib.IsPlusAtom : PlusFormula → Prop := sorry

/-- What a substitution class demands of an assignment to the schema variables. The L⁺ row's
`proof` field takes this as a premise, so a restricted law cannot be filed as schematic. -/
def BimodalLib.SubstClass.Holds : BimodalLib.SubstClass → (Nat → PlusFormula) → Prop := sorry

/-- Closed monotonicity of `⊡` from a one-assumption derivation. -/
def BimodalLib.Theorems.ModalBoolean.stabMono {fc : FrameClass} {A B : PlusFormula}
    (d : PlusDerivationTree fc [A] B) :
    PlusDerivationTree fc [] ((PlusFormula.stab A).imp (PlusFormula.stab B)) := sorry

/-- Negative introspection for `⊡`: `¬⊡A → ⊡¬⊡A`, from `stab_5` at `¬A`. -/
def BimodalLib.Theorems.ModalBoolean.stabNegIntro {fc : FrameClass} (A : PlusFormula) :
    PlusDerivationTree fc []
      ((PlusFormula.stab A).neg.imp (PlusFormula.stab (PlusFormula.stab A).neg)) := sorry

/-- Rigidity passes to negations: from `⊢ A → ⊡A`, `⊢ ¬A → ⊡¬A`. -/
def BimodalLib.Theorems.ModalBoolean.rigidNeg {fc : FrameClass} {A : PlusFormula}
    (ih : PlusDerivationTree fc [] (A.imp (PlusFormula.stab A))) :
    PlusDerivationTree fc [] (A.neg.imp (PlusFormula.stab A.neg)) := sorry

/-- The rigid half of the collapse: `⊢ φ → ⊡φ` for state-local `φ`, by recursion on the
formula, with the `untl` and `snce` cases closed by `False.elim`. -/
def BimodalLib.Theorems.ModalBoolean.stabRigid {fc : FrameClass} :
    (φ : PlusFormula) → φ.StateLocal →
      PlusDerivationTree fc [] (φ.imp (PlusFormula.stab φ)) := sorry

/-- THE COLLAPSE, as a derivation: `⊢ φ ↔ ⊡φ` for state-local `φ`. This is the statement of the
conjecture `BimodalLib.Conjectures.stabCollapseDerivable`, verbatim. -/
def BimodalLib.Theorems.ModalBoolean.stabCollapse {fc : FrameClass} (φ : PlusFormula)
    (h : φ.StateLocal) :
    PlusDerivationTree fc [] ((φ.imp φ.stab).and (φ.stab.imp φ)) := sorry

/-- AS at a formula known to be an atom: the `atoms`-restricted entry's own derivation. -/
def BimodalLib.Theorems.ModalBoolean.atomStabOf {fc : FrameClass} :
    (φ : PlusFormula) → BimodalLib.IsPlusAtom φ →
      PlusDerivationTree fc [] (φ.imp (PlusFormula.stab φ)) := sorry

/-- Replace each atom `p` by `σ p` and each `□` by `⊡`. -/
def BimodalLib.Theorems.ModalBoolean.stabSubst (σ : Atom → PlusFormula) :
    Formula → PlusFormula := sorry

open BimodalLib.Theorems.ModalBoolean in
/-- The relabelled instance of a propositional or S5 axiom, `none` where the axiom does not
relabel. -/
def BimodalLib.Theorems.ModalBoolean.stabAx {fc : FrameClass} (σ : Atom → PlusFormula) :
    {φ : Formula} → Axiom φ → Option (PlusDerivationTree fc [] (stabSubst σ φ)) := sorry

open BimodalLib.Theorems.ModalBoolean in
/-- The `□ ↦ ⊡` relabelling transfer on derivations, partial because `modal_future` is the one
TM axiom whose relabelling is not a TM⁺ theorem. -/
def BimodalLib.Theorems.ModalBoolean.stabTr {fc : FrameClass} (σ : Atom → PlusFormula) :
    {Γ : Context} → {φ : Formula} → DerivationTree fc Γ φ →
      Option (PlusDerivationTree fc (List.map (stabSubst σ) Γ) (stabSubst σ φ)) := sorry

/-- GS: `⊡Gφ → G⊡φ` for pure-future `φ`, from US at guard `⊤` and `¬φ`. -/
def BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture {fc : FrameClass} {φ : PlusFormula}
    (hφ : PlusFormula.IsPureFuture φ) :
    PlusDerivationTree fc []
      ((PlusFormula.stab φ.allFuture).imp (PlusFormula.stab φ).allFuture) := sorry
```

## Testing & Validation

- [ ] `lake build BimodalLib` exits 0 at every phase boundary, with zero `sorry`, zero new
      `axiom` and zero `native_decide` under `BimodalLib/`.
- [ ] `lake build BimodalLibTest` exits 0 at every phase boundary.
- [ ] `assert_registry_complete` sees a closed `PlusDerivationTree`: a closed L⁺ derivation added
      to an entry module without a `register_plus_theorem` line fails the build. Demonstrated by a
      scratch negative test, not asserted.
- [ ] A restricted law filed as `.schematic` is a type error, demonstrated by a `fail_if_success`
      block over AS and over PS.
- [ ] `assert_near_miss_targets_resolve` fails on a one-sided link, demonstrated by a scratch
      driver that removes one `boundedBy` entry.
- [ ] `scripts/library-index.sh --check` exits 0 after every regeneration, and `INDEX.md`'s
      `## Second proofs` count has moved from 55 by exactly the number of scripts landed.
- [ ] `scripts/typst-sync-check.sh --counts-only` exits 0 before every commit that stages a
      `.lean` path -- the commit-blocking hook's own check.
- [ ] `scripts/check-module-invariants.sh --no-build`, read per-check: `C3`, `C5`, `C26`, `C29`,
      `C30`, `C31`, `C32`, `INV` PASS; `C20` baseline-unchanged. `C5` stays at 4 unresolved paths.
- [ ] `lake exe runLinter BimodalLib` adds no finding beyond `scripts/c16-roots-baseline.txt`;
      `runLinter --update` is never run.
- [ ] `docs/development/proof-mode-sweep-stability.md` exists and carries no verdict.

## Artifacts & Outputs

- `specs/974_theorem_library_stability_entries/plans/01_stability-entries-registry-sweep.md` (this file)
- `specs/974_theorem_library_stability_entries/summaries/01_stability-entries-registry-sweep-summary.md`
- `BimodalLib/Theorems/ModalBoolean/Stability.lean` (new)
- `BimodalLib/Theorems/ModalTemporalBoolean/Stability.lean` (new)
- `BimodalLib/ProofMode/ModalBoolean/Stability.lean` (new)
- `BimodalLib/ProofMode/ModalTemporalBoolean/Stability.lean` (new)
- `docs/development/proof-mode-sweep-stability.md` (new)
- `BimodalLib/INDEX.md` (regenerated, each registration phase)
- `typst/generated/status.typ` (regenerated, Phase 7 only)
- Edited in place: `BimodalLib/Fragment.lean`, `BimodalLib/Registry.lean`,
  `BimodalLib/Registry/Complete.lean`, `BimodalLib/Index.lean`, `BimodalLib/Pairing.lean`,
  `BimodalLib/Diagnostics/Emit.lean`, `BimodalLib/Theorems/Complete.lean`,
  `BimodalLib/Countermodels/{ModalBoolean,ModalTemporalBoolean}/Base.lean`,
  `BimodalLib/Countermodels/Complete.lean`, `BimodalLib/Conjectures/ModalBoolean/Collapse.lean`,
  `BimodalLib/ProofMode/Complete.lean`, `BimodalLib.lean`, `BimodalLib/README.md`,
  `Tests/BimodalLibTest/DiagnoseTest.lean`, `scripts/module-invariants-allowlist.txt`,
  `docs/reference/bimodal-lib.md`, `records/theorem-library.md`, `records/proof-mode.md`

## Rollback/Contingency

The plan is a chain of additive phases behind one prerequisite, so the contingencies are scoped:

- **Phase 2 cannot infer a substitution class** for a side condition the `⊡` laws turn out to
  need: extend the classifier in Phase 2 rather than filing the law as schematic, and record the
  fifth shape against this phase's Scope Hypothesis. Filing a restricted law as schematic is the
  one failure the row type exists to make impossible.
- **Phase 5's three direct derivations resist**: mark the phase `[BLOCKED]` and raise it per
  `.claude/rules/plan-compliance.md`. Do not substitute a weaker statement under the same name,
  and do not reach for `native_decide`, which `BimodalLib/` bars. The 22 counterparts already
  landed stay; Phase 6 onward does not depend on the three.
- **Phase 6's past mirrors resist**: close them as a `#### Reasoned Exclusions` record citing
  `PlusPasting.lean`'s own note that the mirrors go by time reflection, which lands on
  `reflectTime` of a `dstab` formula. They are a stated Non-Goal and nothing downstream depends
  on them.
- **Phase 8's sweep finds an entry that neither closes nor yields a nameable gap**: drop it from
  the selection with the reason recorded in the report. A selection is a choice with a stated
  reason, so revising one is not a deviation.
- **A phase must be reverted.** Each phase's edits are confined to the files it declares and are
  committed per green sub-step, so `git revert` of that phase's commits is the route. Where a
  rollback would discard uncommitted work, take the snapshot first per
  `context/contracts/recovery.md`'s rollback rung, which names the invocation shape including its
  out-of-scope override flag; never emit a bare `git-snapshot.sh 974` as a routine start-of-phase
  precaution -- `--no-revert` is the durable, non-reverting checkpoint for that.
- **The whole task must be abandoned after Phase 2**: the widened `derivationKind?` and
  `PlusTheoremEntry` are inert on the existing corpus (Phase 2's own verification is that the L
  half's 221-of-221 registration count is unchanged), so leaving them in place costs nothing and
  the record's item (0) is still discharged.
