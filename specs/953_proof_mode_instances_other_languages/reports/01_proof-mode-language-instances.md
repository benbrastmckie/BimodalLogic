# Research Report: Task #953

**Task**: 953 - proof_mode_instances_other_languages
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: 14-18 hours (instances + accounting; excludes the elaborator residual, which is proposed as a follow-up)
**Dependencies**: 952 (`proof_mode_abstract_frontend_interface`, completed), 962 (`proof_mode_deduction_theorems_star_open`, completed)
**Sources/Inputs**:
- Codebase: `FormalSystem/Theorems/ProofMode/` (14 interface classes), `FormalSystem/Automation/ProofMode/` (elaborators), the eight `FormalSystem/*Language/` directories, `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` and `MinusTemporalDerived.lean`
- `records/proof-mode.md` § M9a (binding layer ruling), `records/proof-mode-architecture.md` (family layout)
- Completed-dependency artifacts: 952's report decision 7 / plan D8, 962's report and summary
- lean-lsp MCP (`lean_run_code`), plus `lake env lean` on probe files for the longer snippets
- No literature source referenced by this task; the Literature Extraction Protocol does not apply

**Artifacts**:
- `specs/953_proof_mode_instances_other_languages/reports/01_proof-mode-language-instances.md`

**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **A generic Hilbert bridge collapses most of the per-language work.** Ten of `Boolean`'s
  fourteen fields, both `ConjElim` fields and `BooleanTransform.orElim` are *closed propositional
  schemata* derivable from six base operations (assumption, modus ponens, weakening, ex falso,
  Peirce, the calculus's own deduction theorem). Proved once over a `HilbertBase` structure and
  instantiated at all three calculi, this is **compile-verified** with zero diagnostics, and every
  resulting instance measures `[propext]` — strictly cheaper than TM's own `BooleanTransform`
  (`[propext, Classical.choice, Quot.sound]`).
- **TM⁻ is reachable as a full instance of seven classes.** `Boolean`, `BooleanTransform`,
  `ConjElim`, `Modal` and `ModalBoolean` are compile-verified in this pass. `Temporal`,
  `TemporalBoolean` and `TemporalDense` need four new per-field derivations in total; every other
  supplier already exists in `MinusDeduction.lean` / `MinusTemporalDerived.lean`.
- **TM⁻'s unreachable classes are unreachable by operator inventory, not by missing proof.**
  `TemporalDiscrete`, `TemporalRealTime` and `TemporalLinear` are all typed over `StrictTense`
  bundles, and TM⁻ is tense-primitive (`HasAllFuture`/`HasAllPast`, no `HasUntl`/`HasSnce`). It
  supplies `strictFuture := none` / `strictPast := none`, and those three classes have no
  instance. TM⁻ *has* the `df`/`co` frame axioms; the interface simply states discrete and
  real-time data over Until and Since.
- **Star and Open get their Boolean-family instances for free, and their accounting is concrete
  rather than prospective.** Dependency 962 landed `starDeductionTheorem`, `openDeductionTheorem`,
  `starSubstContext`, `openSubstContext` and the generalized K rules, all at `[propext]`. Both
  calculi's `Boolean`/`BooleanTransform`/`ConjElim` instances are compile-verified here.
- **Open has four necessity operators and the `Modal` class has slots for two.** `□`, `⊡`, `▷`
  (`ofut`) and `◁` (`opast`) each carry a full K/T/4/5 axiom set, while `Modal` holds
  `box : Necessity` plus `stability : Option Stability`. `▷`/`◁` have no slot. Star's `timeStore`/
  `timeRecall` register modalities are the same kind of residual, already recorded as a written
  obstruction in `FormalSystem/StarLanguage/README.md` by 962.
- **The headline scope risk is elaborator-side and outside this record's `file_scope`.**
  `Judgment.language` (`Meta.lean:78`), documented in place as transitional and scheduled for
  deletion, still has 106 call sites across 10 elaborator modules. Until it is gone, a TM⁻ goal
  passes `judgment?` structurally but is reported as TM by every one of those sites. **Recommended
  split**: land the instances and rule-level acceptance tests here (which is what `file_scope`
  declares); propose the `Judgment.language` deletion as its own record.

## Context & Scope

What was researched: which of the fourteen landed proof-mode interface classes each object
language under `FormalSystem/*Language/` can instantiate, which suppliers already exist, which
must be derived, and which classes are structurally out of reach — plus where a TM⁻ instance
module may be sited given the layering rule.

Constraints honoured:
- **Zero-debt.** No recommendation below defers a `sorry`, introduces an axiom, or tolerates a
  placeholder. Where a class is out of reach the reason is a stated operator-inventory fact, not a
  deferral.
- **M9b's metatheory is cited, never re-proved.** Star and Open deduction theorems, context
  substitution and generalized K are taken from 962's landed declarations.
- **Territory.** No file was edited. Probe code was written to
  `/tmp/claude-1000/probe_star_open.lean` and `/tmp/claude-1000/probe_minus_modal.lean`, outside
  the repository. Concurrent siblings 966 (`Close.lean`, `CloseTest.lean`, `closing.md`) and 968
  (`typst/**`) do not overlap this record's scope; `Close.lean` carries no `.language` site.

## Findings

### Codebase Patterns

**The interface, as landed.** Fourteen classes, in three tiers:

| Tier | Classes |
|---|---|
| Families | `Boolean`, `Modal`, `Temporal` |
| Interactions | `ModalBoolean`, `TemporalBoolean`, `ModalTemporalBoolean` |
| Capabilities (siblings, absence is the refusal) | `BooleanTransform`, `ConjElim`, `TemporalAlways`, `TemporalDiscrete`, `TemporalDense`, `TemporalRealTime`, `TemporalLinear`, `PropositionalClosure` |

`PropositionalClosure` is the one class sited at the Automation layer
(`FormalSystem/Automation/ProofMode/Close.lean`), because its field's content is a Metalogic
result; its own docstring records that a further calculus's instance of *that* class must also be
declared at Automation. It has exactly one instance (TM) and will keep exactly one: its field
asserts a reflective `PropForm` transfer that exists only as
`Metalogic.Decidability.Propositional.tautologyDerivableFc'`, stated for TM.

**Every calculus in the tree has the same seven-constructor shape.** `MinusLanguage.DerivationTree`,
`StarDerivationTree` and `OpenDerivationTree` each carry `axiom`, `assumption`, `modus_ponens`,
`necessitation`, `temporal_necessitation`, `time_reflection`, `weakening`, plus a `lift` definition
— a constructor-for-constructor mirror of `ProofSystem.DerivationTree`. Consequences:

- `Judgment.nativeRule` needs `<head> ++ {axiom, weakening, lift, modus_ponens}`; all four resolve
  at all three calculi with no change.
- `substContext` transcribes arm for arm. `starSubstContext` is the template; `minusSubstContext`
  was written from it in this pass and compiles at `[propext]`.

**The judgment reader is already language-free.** `judgment?` (`Meta.lean:276`) is structural: a
head constant applied to three arguments whose types are `FrameClass`, `List L` and `L`. It names
no language and matches none. `Judgment.booleanInstance`, `modalBox`, `temporalField`,
`strictTense?`, `discreteStep?` and `congruenceKit` all resolve off the goal's own instance.
`judgmentOfLanguage` in `Rewriting.lean:522` is the compile-time adequacy validator only, by its
own docstring, and no elaborator calls it.

**The residual, measured.** `Judgment.language` is a total pure accessor that reports `.plus` for
`PlusDerivationTree` and `.tm` for everything else:

| Form | Sites | Mechanical replacement |
|---|---:|---|
| `<j>.language.formulaType` | 36 | `<j>.formulaType` (already an `Expr` on `Judgment`) |
| `formulaApp <j>.language op args` | 53 | `mkAppM (← operatorConst <j>.formulaType op) args` |
| `source.language == judgment.language` | 3 | compare `.derivation` head constants |
| Passed to a `FormalSystem/Tactic/` helper typed on `Language` | 14 | re-type the helper on a formula-type `Expr` |

106 sites in 10 modules (`Temporal.lean` 29, `Rewriting.lean` 21, `TemporalZTime.lean` 19,
`TemporalRTime.lean` 17, `TemporalBoolean.lean` 11, `Simplification.lean` 3, `Meta.lean` 2,
`TemporalDense.lean` 2, `Carrying.lean` 1, `Display.lean` 1). The last row is the genuinely
non-mechanical part: `reflectContextView`, `reflectView`, `formulaOccurrences`, `primitiveSize`,
`selectOccurrence`, `stoppedWrappers` and `Occurrence.replace` take a `Language`, and
`FormalSystem/Tactic/FormulaPositions.lean` reads `language.formulaType` inside them. The
underlying machinery is *already* type-generic — `operatorConst`, `operatorProbe`, `operatorArgs?`
in `FormalSystem/Tactic/FormulaSyntax.lean` all take a formula-type `Expr` — so this is a
signature change, not new logic.

**The layer ruling is already settled and is binding.** `records/proof-mode.md` § M9a: this
milestone **moves** `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` to
`FormalSystem/Theorems/`, with `MinusTemporalDerived.lean` if the rule module needs it, and the
TM⁻ rule module sits under `FormalSystem/Theorems/ProofMode/` as TM's and TM⁺'s do. Two
alternatives are recorded as rejected there: the instance at layer 3 beside the theorem, and
moving the theorem into `FormalSystem/MinusLanguage/` (which `ORGANISATION.md` leaves at layer 3).
Mechanically re-checked in this pass: `MinusDeduction.lean`'s import list is the single line
`import FormalSystem.MinusLanguage.Derivation`; `MinusTemporalDerived.lean` imports only
`MinusDeduction.lean`. Importers are `FormalSystem.lean`, `Metalogic/Conservativity.lean`,
`MinusTemporalDerived.lean`, and (by prose reference only) `MinusMCS.lean` and
`FragmentAxiomatization.lean` — all layer 3, so the move creates no upward edge. The rule module
**does** need `MinusTemporalDerived.lean`: `hK`, `g4`, `h4`, `pastNecessitation`, `tcFuture`,
`tcPast` and `fFOfF` are all `Temporal`-family suppliers.

Four non-`.lean` consumers name the old path and must move with it: `docs/theorem-index.md` rows
672-675, and `records/proof-mode.md`'s own § M9a text. `scripts/check-module-invariants.sh` checks
C4/C5/C12/C20 will catch a missed one.

**Namespace collision to plan for.** `FormalSystem.MinusLanguage.Context` and
`.DerivationTree` collide with `FormalSystem.Syntax.Context` and
`FormalSystem.ProofSystem.DerivationTree`, which `Boolean.lean`'s own header opens. Measured as an
`Ambiguous term` error on the first probe; the TM⁻ instance module must fully qualify or alias
both.

### External Resources

No external Mathlib search was required: every declaration this record needs is project-local.
`lean_local_search` was not consulted for an absence claim, so no `index: consulted` negative
finding is asserted anywhere below; all absence claims are grepped-and-compiled, not
index-derived.

The one Mathlib-shaped dependency is `List.Subset` / `List.mem_cons_of_mem` /
`List.nil_subset`, already used throughout `Boolean.lean`'s own context-inclusion lemmas.

### Per-language accounting (the record's DONE WHEN)

Eight directories match `FormalSystem/*Language/`. Verified by grep: exactly four carry a
derivation calculus (`^inductive .*DerivationTree`), and TM's own lives outside the glob in
`FormalSystem/ProofSystem/Derivation.lean`.

| Language | Calculus | Status |
|---|---|---|
| Plus (TM⁺) | `PlusDerivationTree` | Instance already landed (`Instances/Plus.lean`) |
| Minus (TM⁻) | `MinusLanguage.DerivationTree` | **This record's instance** |
| Star (TM⋆) | `StarDerivationTree` | Boolean family here; rest a named follow-up |
| Open (TM▷) | `OpenDerivationTree` | Boolean family here; rest a named follow-up |
| Hybrid | none | one guide line |
| Nomic | none | one guide line |
| Quant | none | one guide line |
| Source | none | one guide line (no formula type either — `Sentence.lean` only) |

A fifth calculus exists outside the glob and outside the DONE WHEN:
`Metalogic/Deterministic/System.lean:107`'s `DetDerivationTree` over `PlusContext`/`PlusFormula`.
Worth one line in the guide for completeness; not an obligation of this record.

**Per-class accounting for TM⁻** (`✅` = compile-verified in this pass):

| Class | TM⁻ | Supplier / blocking reason |
|---|---|---|
| `Boolean` | ✅ | native rules + `minusSubstContext` (new) + 8 schemata from the bridge |
| `BooleanTransform` | ✅ | `minusDeductionTheorem`; `orElim` from the bridge |
| `ConjElim` | ✅ | `lceImp`/`rceImp` from the bridge |
| `Modal` | ✅ | `modal_k`, `necessitation`, `modal_t`, `boxImpBoxBox`, `notBoxImpBoxNotBox (A.neg)`; `stability := none` |
| `ModalBoolean` | ✅ | no fields |
| `Temporal` | feasible | `temporal_necessitation`, `temp_k`, `temp_4`, `hK`, `h4`, `pastNecessitation`, `reflectTime`/`time_reflection`/`reflectTime_involution`; **4 new fields**: `mono` and `bind` per direction. `strictFuture`/`strictPast := none` |
| `TemporalBoolean` | feasible | `Connect.toPastEv := tcFuture`, `toFutureEv := tcPast` — both already exist verbatim |
| `TemporalDense` | feasible | `Axiom.dn` (`.Dense`-gated) for the future half, its TR image for the past |
| `TemporalAlways` | **out of reach as scoped** | `MinusFormula` defines `always` but **no `sometimes`**; the bundle's 11 fields include `toOr`, whose TM counterparts are 10 classical suppliers |
| `ModalTemporalBoolean` | **gated on `TemporalAlways`** | `Crossing` is 3/4 supplied (`boxGlobalFuture`, `boxGlobalPast`, `boxImpBoxG`); `intoAlways` names `△` |
| `TemporalDiscrete` | **structurally absent** | typed over `StrictTense`; TM⁻ has no `HasUntl`/`HasSnce`, so no `next`/`prev` |
| `TemporalRealTime` | **structurally absent** | typed over `StrictTense` and `Always` |
| `TemporalLinear` | **structurally absent** | re-supplies both `StrictTense` bundles in non-optional position |
| `PropositionalClosure` | **absent by design** | the reflective `PropForm` transfer is stated for TM only |

**Per-class accounting for Star and Open** (Boolean family `✅` compile-verified):

| Class | Star | Open |
|---|---|---|
| `Boolean` / `BooleanTransform` / `ConjElim` | ✅ | ✅ |
| `Modal` at `□` | feasible (`modal_k_dist`, `modal_t`, `modal_4`, `modal_5_collapse`) | feasible (same four) |
| `Stability` at `⊡` | feasible (`stab_k`/`stab_t`/`stab_4`/`stab_5`, bridge `box_stab`) | feasible (`stab_k`/`stab_t`/`stab_4`/`stab_5`, bridge `stab_of_box`) |
| `Temporal` + both `StrictTense` | feasible (Until/Since primitive; `left_mono_*`, `right_mono_*`, `until_F`/`since_P`) | feasible (same schemata re-declared) |
| `TemporalBoolean` | feasible (`connect_future`/`connect_past`) | feasible (same) |
| `TemporalDiscrete` / `TemporalDense` / `TemporalRealTime` / `TemporalLinear` | axioms present (`discrete_*`, `density`, `prior_U_gap`/`prior_S_gap`/`sep`, `linear_until`/`linear_since`) | axioms present (`discrete_*`, `density`, `sep`) |
| Operators with **no interface slot** | `timeStore`/`timeRecall` (register modalities) — obstruction already written in `StarLanguage/README.md` by 962 | `ofut` (`▷`) and `opast` (`◁`), each with a full K/T/4/5 set; `Modal` holds one `box` plus one optional `stability` |

### Recommendations

1. **Add a generic `HilbertBase` bridge in `FormalSystem/Theorems/ProofMode/Boolean.lean` (or a
   sibling module) and derive the ten closed `Boolean` schemata, both `ConjElim` fields, and
   `BooleanTransform.orElim` once over it. The six base fields are `assumption`, `mp`,
   `weakening`, `exFalso`, `peirce` and the calculus's own `deduction`.**
   `[VERIFIED: PASS — the full bridge plus all thirteen derived declarations compiled with zero
   diagnostics via `lean_run_code`; the trimmed six-field form compiled via
   `lake env lean /tmp/claude-1000/probe_star_open.lean`, exit 0. `propK`/`propS` turned out to be
   unnecessary once the deduction theorem is a base field and were dropped.]`

2. **Land `Boolean`, `BooleanTransform` and `ConjElim` instances for TM⁻, TM⋆ and TM▷ through that
   bridge.**
   `[VERIFIED: PASS — all nine instances compile with zero diagnostics. Measured
   `#print axioms`: `instBooleanMinus`, `instBooleanTransformMinus`, `instConjElimMinus`,
   `instBooleanStar`, `instBooleanTransformStar`, `instConjElimStar`, `instBooleanOpen`,
   `instBooleanTransformOpen`, `instConjElimOpen` each `[propext]`. `minusSubstContext` also
   `[propext]`. For contrast, TM's `instBooleanTransformTM` suppliers reach
   `[propext, Classical.choice, Quot.sound]`.]`

3. **Land TM⁻'s `Modal` bundle with `four := boxImpBoxBox` and
   `five := notBoxImpBoxNotBox (MinusFormula.neg A)`, and `stability := none`.**
   `[VERIFIED: PASS — `minusBoxNecessity`, `instModalMinus`, `instModalBooleanMinus` and
   `example : Modal.stability (D := MinusD) = none := rfl` all compile, exit 0, via
   `lake env lean /tmp/claude-1000/probe_minus_modal.lean`. TM⁻'s own `Axiom.modal_5` is the
   5-collapse shape `◇□φ → □φ` and does **not** fill `Necessity.five`, which wants
   `⊢ dualOf box A → box (dualOf box A)`; `notBoxImpBoxNotBox` at `¬A` is exactly that, modulo the
   definitional unfolding of `MinusFormula.diamond`.]`

4. **Execute § M9a's recorded move: `MinusDeduction.lean` and `MinusTemporalDerived.lean` to
   `FormalSystem/Theorems/`, and site the TM⁻ instance in
   `FormalSystem/Theorems/ProofMode/Instances/Minus.lean`.**
   `[No compiled gate applicable — the ruling is binding record text, and the mechanical
   precondition was re-checked rather than assumed: both files' import lists reach layer 0 only,
   and all five importers are at layer 3. Do not re-litigate the two rejected alternatives.]`

5. **Add TM⁻'s four missing `Tense` suppliers (`mono` and `bind`, future and past) as per-field
   derivations in the instance module, per `Instances/README.md`'s "a field whose calculus has no
   ready declaration is derived HERE, once per field" rule.**
   `[No compiled gate applicable to the recommendation as stated — these are declarations to be
   written, not an artifact to be gate-checked. The grounds are grepped: `MinusTemporalDerived.lean`
   has `gMono`/`hMono`/`fMono`/`pMono` in *rule* form (`⊢ φ→ψ ⟹ ⊢ Gφ→Gψ`) and `fFOfF` for
   `F`-transitivity, but no closed schema of the shape `⊢ G(A→B) → (FA→FB)` or
   `⊢ G(A→FB) → (FA→FB)` that `Tense.mono`/`Tense.bind` require.]`

6. **Account for TM⁻'s `TemporalDiscrete`, `TemporalRealTime` and `TemporalLinear` as absent by
   operator inventory, and say so in the guide in those terms.**
   `[VERIFIED: PASS — read off the landed class signatures: `TemporalDiscrete.discrete` is typed
   `Discrete L D f p sf sp` over two `StrictTense` bundles, `TemporalLinear` re-supplies both
   bundles in non-optional position, `RTime` takes `sf sp` and an `Always`. `MinusFormula` declares
   `HasAllFuture`/`HasAllPast` and not `HasUntl`/`HasSnce` (`Formula.lean:98-102`), so
   `Temporal.strictFuture`/`strictPast` are `none` and no bundle can be produced. The guide must
   not say "TM⁻ lacks the frame axioms": it has `Axiom.df` (`.ZTime`) and `Axiom.co` (`.RTime`).]`

7. **Do not attempt TM⁻'s `TemporalAlways` or `ModalTemporalBoolean` in this record; account for
   them and propose a follow-up.**
   `[No compiled gate applicable — the grounds are an inventory fact plus a recorded measurement:
   `MinusFormula` has no `sometimes` definition (its derived-operator block defines `always` and
   not its dual), and `TemporalAlways`'s own docstring records that ten of `Always`'s eleven proof
   fields are classical at TM. Adding `MinusFormula.sometimes` is one line; the eleven suppliers
   are not, and `ModalTemporalBoolean` is gated on them through `Crossing.intoAlways`.]`

8. **Write the acceptance tests at RULE level, in
   `Tests/BimodalTest/Automation/ProofMode/InstancesTest.lean`, modelled on
   `Theorems/ProofMode/Instances.lean`'s own `InstanceChecks` section — not as `lstart`/`lintro`
   tactic scripts.**
   `[VERIFIED: PASS — `Boolean.conjElimL (Γ := Γ) d` and `Boolean.cutIn (Γ := Γ) hA d` were
   applied at TM⁻ and at TM⋆/TM▷ with no rule restated, and `Boolean.languageName MinusD = "TM⁻"`
   closes by `rfl`. This is also what the declared `file_scope` implies: it names
   `InstancesTest.lean` and no elaborator module.]`

9. **Propose a separate record for the `Judgment.language` deletion, and state in the guide that
   TM⁻ tactic-level support waits on it.**
   `[No compiled gate applicable — the recommendation is to file a task, not to land an artifact.
   The measurement behind it is in Findings: 106 sites in 10 modules, 89 of them mechanical, 14
   requiring `FormalSystem/Tactic/` helper signatures to re-type from `Language` to a formula-type
   `Expr`. Neither directory is in this record's `file_scope`, and `Meta.lean:78`'s own docstring
   already commits to the deletion.]`

10. **Keep `PropositionalClosure` at one instance and say why in the guide.**
    `[No compiled gate applicable — `Close.lean`'s class docstring states the field asserts a
    reflective `PropForm` transfer existing only as `tautologyDerivableFc'` for TM, and that
    instance absence IS `lclose`'s refusal mechanism. A TM⁻ goal will therefore be refused by
    `lclose` with the instance-absence message, naming itself through its own `languageName` —
    which is the designed behaviour, not a gap.]`

## Decisions

- **The bridge is a plain `structure`, not a class.** A class would become a synthesis candidate
  wherever `Boolean` is wanted and would hand its `deduction` field's cost to every Boolean rule —
  exactly the measured defect `BooleanTransform` and `ConjElim` were split out to avoid. A
  structure value named explicitly in each instance module keeps the cost where it is used. (At
  TM⁻/TM⋆/TM▷ the cost happens to be nil — all three deduction theorems are `[propext]` — but the
  shape should not depend on that.)
- **Star and Open are settled by landing their Boolean family, not by deferring them wholesale.**
  The dispatch permits "citing its theorems or its written obstruction". Since 962's theorems make
  the Boolean-family instances a thirty-line consequence of the bridge (compile-verified), landing
  them makes the accounting a fact rather than a forecast, at near-zero marginal cost. Their
  `Modal`/`Temporal`/frame-class instances are left to a follow-up, which keeps the Open half
  behind the standing L▷ demotion ruling.
- **TM⁻ is the first instance of seven classes, not of all fourteen.** The record's own framing —
  "a language's instance is the set of classes for the operators it has" — makes a partial set the
  correct deliverable, with the per-class reason recorded for each omission.
- **Acceptance tests are rule-level.** See recommendation 8; this follows from `file_scope` and
  from the elaborator residual, and matches how `Instances.lean` already demonstrates TM and TM⁺.
- **`MinusFormula.sometimes` is not added.** Adding the operator without the eleven `Always`
  suppliers would create a defined operator no rule can reach — an inventory row with no
  capability behind it. Either both or neither; this record takes neither.

## Risks & Mitigations

- **Moving two files breaks a path citation.** `docs/theorem-index.md:672-675` and
  `records/proof-mode.md` § M9a name the old `MinusDeduction.lean` path, and `FormalSystem.lean`,
  `Metalogic/Conservativity.lean` and `MinusTemporalDerived.lean` import it.
  *Mitigation*: `scripts/check-module-invariants.sh` checks C4 (imports resolve), C5 and C12
  (markdown source paths resolve) and C20 (`file.lean:NNN` citations) catch every class of miss;
  run it at the phase that performs the move.
- **The `C14` axiom baseline pins `boxGlobalFuture`/`boxGlobalPast`/`notBoxGlobalFuture`/
  `notBoxGlobalPast` at `[propext]` under their current fully-qualified names.** The move changes
  the file path and may change the namespace.
  *Mitigation*: treat the baseline line as part of the move, not as a later repair; the four
  declarations' axiom sets do not change, only their recorded location.
- **The `AxiomAuditTest` tripwire could be disturbed.** Its rows pin per-family scripts at
  `[propext]` on the narrow side of the deduction-theorem boundary, and its docstring warns that
  widening a row deletes the evidence.
  *Mitigation*: every new instance measures `[propext]`, and no new field is added to `Boolean`,
  so no existing rule's resolved instance gains a supplier. Re-run the audit test at each phase
  boundary; a newly classical row is a finding about the change, not a stale expectation.
- **Sibling concurrency.** 966 edits `Close.lean`; 968 edits `typst/**`. No overlap with this
  record's `file_scope`. *Mitigation*: re-read before edit, stage per-file, never `git add` a
  directory — per the dispatch's concurrency note.
- **Namespace ambiguity in the new instance module.** *Mitigation*: fully qualify
  `FormalSystem.MinusLanguage.Context` / `.DerivationTree`, or introduce a module-local
  `abbrev` for the derivation family (the probes used `abbrev MinusD := …` and it resolved
  `Boolean`'s instance cleanly, including `languageName … = "TM⁻"` by `rfl`).
- **Guide/README inventory drift.** `FormalSystem/Theorems/ProofMode/Instances/README.md` carries
  a `BEGIN GENERATED: inventory` block and a `Last verified` date; the two ProofMode READMEs and
  `docs/user-guide/derivation-proof-mode.md`'s Pages list need the new rows.
  *Mitigation*: touch each shared file for its one inventory/import line only, as the dispatch
  directs.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This record's work is interface instantiation, not
  goal closing: every field verified above was discharged by naming an existing declaration or by
  a structural Hilbert-style term, and no proof goal was presented to `simp`/`omega`/`aesop`.
  `lean_multi_attempt` and `lean_hammer_premise` were therefore not invoked.

## Context Extension Recommendations

- **Topic**: The interface-class capability matrix as a navigable reference.
  **Gap**: `FormalSystem/Theorems/ProofMode/README.md` lists the modules, and each class docstring
  states why it is sited where it is, but nothing in `context/project/lean4/` records the
  fourteen-class × per-calculus matrix or the rule "a class typed over `StrictTense` is
  unreachable at a tense-primitive language". Every future language-reach question re-derives it.
  **Recommendation**: add `context/project/lean4/domain/proof-mode-capability-matrix.md` holding
  the two accounting tables from this report's Findings, with the structural-absence rule stated
  once.

- **Topic**: The Hilbert-base reduction as a reusable finding.
  **Gap**: nothing records that a calculus with the four propositional axioms plus a deduction
  theorem needs only six fields to reach the whole Boolean family, nor that all three
  non-TM deduction theorems are `[propext]` while TM's is classical.
  **Recommendation**: a short section in the capability-matrix file above, or a note on
  `records/proof-mode-architecture.md`'s interface-shape discussion.

## Appendix

### Search queries and probes

- `grep -rn "^class \|^structure " FormalSystem/Theorems/ProofMode/*.lean` — the 14-class inventory
- `grep -rn "^inductive .*DerivationTree" FormalSystem/ --include=*.lean` — the five calculi
- `grep -rn "instance.*Has(Bot|Imp|Box|Untl|Snce|Stab|AllFuture|AllPast)"` per language directory —
  the operator inventory the accounting rests on
- `grep -rn "\.language" FormalSystem/Automation/ProofMode/*.lean` — the 106-site residual
- `grep -rn "Conservativity.MinusDeduction"` — the five importers and four prose citations
- `lean_run_code`: the `HilbertBase` bridge with all thirteen derived declarations (zero
  diagnostics); the TM⁻ `Boolean`/`BooleanTransform`/`ConjElim` instances with four
  `#print axioms` rows
- `lake env lean /tmp/claude-1000/probe_star_open.lean`: TM⋆ and TM▷ Boolean-family instances, six
  `#print axioms` rows, exit 0
- `lake env lean /tmp/claude-1000/probe_minus_modal.lean`: TM⁻ `Necessity`/`Modal`/`ModalBoolean`,
  exit 0

### Measured axiom rows

```
'FormalSystem.Metalogic.Conservativity.minusDeductionTheorem' depends on axioms: [propext]
'FormalSystem.StarLanguage.ProofMode.starDeductionTheorem'    depends on axioms: [propext]
'FormalSystem.OpenLanguage.ProofMode.openDeductionTheorem'    depends on axioms: [propext]
'FormalSystem.StarLanguage.ProofMode.starSubstContext'        depends on axioms: [propext]
'FormalSystem.OpenLanguage.ProofMode.openSubstContext'        depends on axioms: [propext]
'FormalSystem.StarLanguage.ProofMode.starGeneralizedModalK'   depends on axioms: [propext]
'FormalSystem.OpenLanguage.ProofMode.openGeneralizedOfutK'    depends on axioms: [propext]
instBooleanMinus / instBooleanTransformMinus / instConjElimMinus / minusSubstContext : [propext]
instBooleanStar  / instBooleanTransformStar  / instConjElimStar                      : [propext]
instBooleanOpen  / instBooleanTransformOpen  / instConjElimOpen                      : [propext]
```

### References

- `records/proof-mode.md` § M9a — the binding layer ruling and the two rejected alternatives
- `records/proof-mode-architecture.md` — the Boolean/Modal/Temporal family layout
- `FormalSystem/Theorems/ProofMode/Instances/README.md` — what belongs in a calculus's module
- `FormalSystem/Automation/ProofMode/Close.lean` — the `PropositionalClosure` siting record
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — the axiom tripwire this record
  must not disturb
- `specs/962_proof_mode_deduction_theorems_star_open/reports/01_deduction-theorems-star-open.md` —
  the Star/Open metatheory cited rather than re-proved
