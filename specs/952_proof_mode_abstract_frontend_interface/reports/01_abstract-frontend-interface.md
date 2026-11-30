# Research Report: Task #952

**Task**: 952 - Proof mode: abstract the frontend over a proof-mode interface
**Started**: 2026-11-29T00:00:00Z
**Completed**: 2026-11-29T00:00:00Z
**Effort**: large (serialization point of the proof-mode programme; two directories rewritten)
**Dependencies**: `proof_mode_reprove_temporal_slice` (hard), `proof_mode_dense_and_real_time_rules`, `proof_mode_nested_intro_patterns`, `proof_mode_goal_display` (sequencing)
**Sources/Inputs**:
- `records/proof-mode-architecture.md`, `records/proof-mode.md` (M8), `records/theorem-library.md`
- `docs/development/stability-operator-family.md`
- `FormalSystem/Theorems/ProofMode/` (24 files, 3882 lines), `FormalSystem/Automation/ProofMode/` (16 files, 3643 lines)
- `FormalSystem/Semantics/TruthClauses.lean`, `FormalSystem/Syntax/Connectives.lean`, `FormalSystem/Metalogic/PointedSoundness.lean`
- `Tests/BimodalTest/Automation/ProofMode/` (16 files, 4270 lines, 193 `#guard_msgs`)
- Five compiled probes via `lean_run_code` (no literature source referenced)

**Artifacts**:
- `specs/952_proof_mode_abstract_frontend_interface/reports/01_abstract-frontend-interface.md`

**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The interface is feasible and was compiled, not argued.** A class over `(L : Type)`,
  `[HasImp L]` and `(D : FrameClass → List L → L → Type u)` admits instances at both
  `DerivationTree` and `PlusDerivationTree`, and one generic `universalKeep` proved over it
  serves TM `□`, TM⁺ `□` and TM⁺ `⊡` — three current call sites, one proof. Probe compiled clean.
- **"No elaborator names either language" is reachable.** A tactic that reads the judgment off
  the goal and lets `mkAppM` synthesize the interface instance applies the same generic rule to a
  `DerivationTree` goal and a `PlusDerivationTree` goal through one code path, naming neither
  language. A judgment reader that matches *structurally* (head constant applied to a
  `FrameClass`, a `List L` and an `L`) identifies both families and rejects non-judgments.
- **The two languages' derivation calculi are constructor-for-constructor identical.** Both
  `DerivationTree` and `PlusDerivationTree` have exactly the same seven constructors with the
  same shapes, and TM's `Axiom` has 20 constructors, **all 20 of whose names also occur in**
  `PlusAxiom` (51). Nothing structural stands in the way of a single statement.
- **The duplication is 2.6× larger than the task description records.** The description says
  "about 620 lines of copies"; the nine `Plus*.lean` modules under
  `FormalSystem/Theorems/ProofMode/` measure **1613 lines**, sharing **83 declaration names**
  with their TM counterparts across eight module pairs.
- **`AxiomAuditTest.lean` is a deliberate tripwire for exactly this task, and it was run.** Its
  own docstring says the TM⁺ rows exist so that "any later deletion of the TM⁺ copies in favour
  of a shared interface has a tripwire rather than a silent change of foundation." Measured: the
  shared route **preserves each language's axiom profile exactly when each instance supplies its
  own fields** — and **changes it when a field is re-derived**. The gate's verdict is therefore a
  controllable consequence of field-supply policy, measured in both directions.
- **Two acceptance-suite collisions need a ruling before implementation.** Four `#guard_msgs`
  fixtures pin elaborator messages that *name a language*, and one pinned TM⁺ axiom row can fail
  by getting *lighter*. Both sit directly against the "passes unchanged" criterion.

## Context & Scope

Researched: whether the object-level interface M8 calls for can be built over the rule set as it
now stands; what its shape must be; what the elaborators can and cannot resolve from a goal; and
which compiled gates already in the tree decide whether the resulting artifacts are accepted.

Constraints honoured: the family layout is **fixed** by `records/proof-mode-architecture.md`
(Boolean, Modal, Temporal; no `Stability` class, no `StabilityModal`, no `ModalTemporal` module;
`⊡` and `⟐` in Modal; every class other than `Boolean` extends `Boolean`). The shared necessity
statement is **already settled** there as a *structure taking the operator as a field*, and is
already compiled. This research did not re-open either.

Out of scope and left to its own record: the Minus instance and language accounting is **M9a**,
a hard dependent of M8, not part of it. Its layering question is answered below as design input
only.

## Findings

### Codebase Patterns

**The pattern to mirror is already landed, measured, and on the semantic side.**
`FormalSystem/Semantics/TruthClauses.lean` is the model the architecture record points at, and it
is further along than the record's one-line mention suggests:

- `FormalSystem/Syntax/Connectives.lean` already carries **eight signature classes** —
  `HasBot`, `HasImp`, `HasBox`, `HasUntl`, `HasSnce`, `HasStab`, `HasAllFuture`, `HasAllPast` —
  one per primitive operator, plus every derived operator written **once** in `Sig` over them.
  A derivation-side interface therefore need not own the connectives; it requires the classes.
- `TruthClauses.lean` then has one `*Clause` class per operator and four capability bundles,
  with its measured payoff recorded in the file: **39 per-language theorem bodies became
  one-line delegations against 14 generic lemmas written once**, across four languages.
- `FormalSystem/Metalogic/PointedSoundness.lean` already declares
  `class PointedSound (L : Type) [TruthEnv L] (D : FrameClass → List L → L → Sort u)` with
  instances at `DerivationTree`, `PlusDerivationTree` **and** `StarDerivationTree`. This is
  precedent in the tree for the exact carrier shape the proof-mode interface needs, including
  the `Sort u` universe treatment, and its docstring already describes itself as a mixin "an
  interface that packages those can require `[PointedSound L D]` of its own relation".

**The two calculi are structurally identical.** `DerivationTree` (`ProofSystem/Derivation.lean:91`)
and `PlusDerivationTree` (`PlusLanguage/Derivation.lean:72`) each have the same seven
constructors in the same order with the same shapes — `axiom`, `assumption`, `modus_ponens`,
`necessitation`, `temporal_necessitation`, `time_reflection`, `weakening` — plus a `lift` defined
by the same seven-case recursion. `time_reflection` is the one constructor whose statement names a
per-language function (`φ.reflectTime`) for which **no signature class exists**; it must be an
interface field (or a new `HasReflectTime`-style class).

**The axiom bases differ exactly as the record says.** TM's `Axiom` has **20** constructors;
`PlusAxiom` has **51**, and **every one of TM's 20 names appears among them**. TM⁺ adds the
stability axioms (`stab_k`, `stab_t`, `stab_4`, `stab_5`, `atom_stab`, `box_stab`, `paste`,
`untl_paste`) and states the past-direction mirrors primitively (`absorb_since`, `linear_since`,
`serial_past`, `connect_past`, …) where TM derives them through `time_reflection`. TM⁺ also has
`modal_4` as a primitive where TM derives it (`DerivedAxioms.modal4`). This is why the interface's
fields must be **theorems, not axioms** — already visible in the landed
`Congruence.tmBoxS5` / `plusBoxS5` / `plusStabS5`, which supply `four` three different ways.

**The duplication, measured.** Shared declaration names per module pair:

| TM module | TM⁺ module | Shared names | TM⁺-only |
|---|---|---|---|
| `Modal` | `PlusModal` | 6 | `stabKeep`, `dstabKeep`, `settledPossibility{Intro,Consequence}`, + 2 helpers |
| `ModalTemporalBoolean` | `PlusModalTemporalBoolean` | 6 | `boxToStability`, `boxIteration`, `futureIteration`, `pastIteration`, … |
| `TemporalBoolean` | `PlusTemporalBoolean` | 12 | 5 transfer helpers only |
| `Temporal` | `PlusTemporal` | 23 | 5 transfer helpers only |
| `TemporalLinearity` | `PlusTemporalLinearity` | 4 | none |
| `TemporalZTime` | `PlusTemporalZTime` | 26 | 4 rules + 6 transfer helpers |
| `TemporalDense` | `PlusTemporalDense` | 2 | 3 transfer helpers |
| `TemporalRTime` | `PlusTemporalRTime` | 4 | 4 transfer helpers |
| **total** | | **83** | |

Nine `Plus*.lean` files, **1613 lines**. Most TM⁺-only declarations are not rules at all but
schema-transfer scaffolding (`atom`, `assign`, `assignPair`, `premiseL`, `premiseR`,
`transferBinary`, `transferUnary`) that exists *solely* to restate a TM schema at TM⁺ arguments
through `ofTMSubst`. That scaffolding is what the interface deletes.

**The clearest single instance of pure waste**: `universalKeep` and `existentialKeep` appear in
both `Modal.lean` and `PlusModal.lean` with **byte-identical bodies**
(`ctxMp (thmIn (rules.four A)) h`), differing only in the kit they are stated over. Four lines
written twice, serving three operators.

**The elaborator dispatch, measured.** `Language.ruleName tm plus`
(`FormalSystem/Tactic/FormulaSyntax.lean:31`) occurs **92 times** across ten files:
`Temporal.lean` 30, `Boolean.lean` 13, `TemporalZTime.lean` 11, `Rewriting.lean` 11,
`Modal.lean` 11, `TemporalBoolean.lean` 5, `TemporalRTime.lean` 4, `TemporalDense.lean` 2,
`Meta.lean` 1, `FormulaSyntax.lean` 1. `Carrying.lean` holds the pattern in its purest form: an
eleven-row `carryRules` table whose every `rule` field is a `Option Name × Name` pair.

**Half the planner is already language-agnostic.** `operatorProbe?` / `operatorArgs?` in
`FormulaSyntax.lean` already work from a formula-type `Expr` through the signature classes, with
the per-type declaration as a fallback. Only four pieces truly name a language:
`Language.formulaNamespace`/`formulaType`, `Language.ruleName`, and `Meta.lean`'s
`Language.derivationName`/`derivationRule`.

**Six candidate carriers exist.** Inductives of shape `FrameClass → List L → L → Type`:
`DerivationTree`, `PlusDerivationTree`, `MinusLanguage.DerivationTree`, `StarDerivationTree`,
`OpenDerivationTree`, `Metalogic.Deterministic.DetDerivationTree` — plus `Derivable`, the
`Prop`-valued wrapper. This is the downstream value (`proof_mode_instances_other_languages`) and
also a false-positive hazard for a structural judgment reader (see Risks).

**Minus is tense-primitive.** `MinusFormula` declares `HasAllFuture`/`HasAllPast` and **not**
`HasUntl`/`HasSnce`, exactly mirroring the `TenseClauses`-vs-`UntlClauses` split the semantic side
already had to build. `StarFormula` and `OpenFormula` have the `HasUntl`/`HasSnce`/`HasStab` shape.

### External Resources

No external resource was needed: the required precedents, the carrier shape and the gates are all
in this tree. No Mathlib search was performed, and the rate-limited search tools were not used —
`lean_local_search` reported `index: warming`, so no LSP-backed absence claim is made here; all
findings above rest on compiled probes and `grep`/`awk` sweeps of the working tree, not on an
empty index result.

### Recommendations

Each carries exactly one verification tag.

1. **Build the interface as a class over `(L, D)` with `[HasImp L]` and friends supplied by the
   existing signature classes; state each pure rule once over it and reduce the TM⁺ copy to a
   one-line instantiation or an instance field.**
   `[VERIFIED: PASS — a class `CtxCore (L : Type) [HasImp L] (D : FrameClass → List L → L → Type u)`
   with `mp`/`weakening`/`deduction` fields, instances at `DerivationTree` and
   `PlusDerivationTree`, and a single generic `universalKeep` proved over it, compiled clean via
   `lean_run_code` and discharged all three current call sites (`tmBoxS5`, `plusBoxS5`,
   `plusStabS5`) as `example`s]`

2. **Have the elaborators resolve the instance from the goal via `mkAppM`, with every argument a
   premise does not determine (notably the target context) made EXPLICIT on the generic rule.**
   `[VERIFIED: PASS — one `elab` tactic naming no language applied a generic rule to a
   `DerivationTree` goal and a `PlusDerivationTree` goal through one code path. The first attempt,
   with `Γ` implicit, FAILED with `AppBuilder for 'mkAppM', result contains metavariables`;
   making `Γ` explicit and passing `judgment.context` fixed it. Both arms then compiled clean]`

3. **Replace `judgment?`'s two-name match with a structural reader: head constant applied to three
   arguments whose types are `FrameClass`, `List L` and `L`.**
   `[VERIFIED: PASS — the structural reader reported `family = DerivationTree,
   formulaType = FormalSystem.Syntax.Formula` and `family = PlusDerivationTree,
   formulaType = PlusFormula` with no language named, and REJECTED a 3-ary non-judgment goal and a
   `FrameClass`-headed free-variable application. Note the rejection of the latter came from the
   `isConst` check on the head, not from the argument-type checks]`

4. **Supply each language's instance fields from that language's EXISTING declarations — do not
   re-derive a field natively while deleting the copy.** This is what keeps every pinned axiom row
   unchanged.
   `[VERIFIED: PASS and FAIL, both measured, which is the point —
   `#print axioms` via `lean_run_code`:
   • carrying rules, fields supplied as today: TM `boxKeep` `[propext]` → shared `[propext]`;
     TM⁺ `boxKeep` `[propext, Quot.sound]` → shared `[propext, Quot.sound]`;
     TM⁺ `stabKeep` `[propext, Quot.sound]` → shared `[propext, Quot.sound]`. **Preserved exactly.**
   • `△` K-distribution, field supplied as today via the `ofTMSubst`-transferred TM schema:
     shared route measures `[propext, Classical.choice, Quot.sound]`, matching
     `PlusLanguage.ProofMode.alwaysKDist` and so matching `plusAlwaysCarry`'s pinned row.
     **Preserved.**
   • `diamondIntro`, field (`modal_t`) re-derived natively on the TM⁺ instance: baseline TM⁺
     `[propext, Classical.choice, Quot.sound]` → shared `[propext, Quot.sound]`. **Strictly
     lighter, and therefore a `#guard_msgs` FAILURE if that script is pinned.**
   Localization: TM⁺'s remaining `Classical.choice` enters only through `ofTMSubst`-transferred TM
   schemata whose TM proofs use the classical TM deduction theorem
   (`Metalogic.Core.deductionTheorem` = `[propext, Classical.choice, Quot.sound]`). TM⁺'s own
   machinery is light: `PlusLanguage.ProofMode.deductionTheorem` `[propext, Quot.sound]`,
   `substContext` `[propext]`, `ofTMSubst` `[propext, Quot.sound]`]`

5. **Keep a one-line per-language instantiation for each of the 10 `register_lrewrite` seed rules;
   do NOT register a generic declaration.**
   `[VERIFIED: FAIL then PASS — `register_lrewrite` on a generic declaration whose carrier is a
   type variable was REFUSED by the existing validator with `rewrite declaration must return a
   native derivation` (`validateRewriteDeclaration` → `judgment?` cannot read a head that is a
   metavariable). The same generic rule wrapped in a one-line concrete `def` at `Formula`
   registered with no diagnostic. Revised recommendation is the one stated: generic proof +
   concrete registerable wrapper, which is within the record's "reduced to instance fields"]`

6. **Do not place the `Stability` or `ModalTemporal` classes the original task text names.**
   `[No compiled gate applicable — `records/proof-mode-architecture.md` is binding here and fixes
   the families as Boolean, Modal, Temporal, with `⊡`/`⟐` in Modal and the Modal/Temporal joining
   rules (scope rules included) in `ModalTemporalBoolean`'s own scope-rule section]`

7. **Design input on the Minus instance (M9a, not this record): move
   `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` down rather than siting the
   instance at layer 3.**
   `[No compiled gate applicable — mechanically checked instead: that file's import list is a
   single line, `import FormalSystem.MinusLanguage.Derivation`, and its own docstring records that
   this is its only import and that every declaration is non-semantic. Moving it to layer 2 costs
   nothing and lets Minus's instance sit beside TM's and TM⁺'s. Both existing deduction theorems
   are already at layer 2: TM's in `Theorems/DeductionTheorem.lean` (under the recorded namespace
   exception `FormalSystem.Metalogic.Core`) and TM⁺'s in `Theorems/ProofMode/PlusRules.lean`]`

8. **Anticipate the tense-primitive presentation in the Temporal family's layout now.**
   `[No compiled gate applicable — `MinusFormula` declares `HasAllFuture`/`HasAllPast` and not
   `HasUntl`/`HasSnce`, the same asymmetry that forced `TenseClauses` beside `UntlClauses` on the
   semantic side. Principle 6 ("a language extension adds modules and changes none") is cheaper to
   honour while the Temporal class is being written than after]`

## Decisions

- **The shared necessity statement is not re-litigated.** The architecture record settled it as a
  structure taking the operator as a field, `NecessityRules` (K core) with `NecessityS5` as a
  *sibling* for 4 and 5, and it is already compiled in
  `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` with `tmBox`, `plusBox`,
  `plusStability`, `tmBoxS5`, `plusBoxS5`, `plusStabS5`. The dispatch's framing of this as an open
  decision is stale; the record reads "Open decisions: None."
- **`Kit` duplicates `HasImp`, and the duplication is load-bearing in the probes.** The landed
  `Congruence.Kit` owns its own `imp` field, so a generic rule stated over `[HasImp L]` needs an
  explicit `kit.imp = HasImp.imp` bridge (probe 1 passes `rfl` at both languages). Restating `Kit`
  over `[HasImp L]`, so the class determines it, removes that bridge — recommended, and it is what
  "make them fields of these classes" means in practice.
- **The verification evidence tier is announced, not assumed.** `lean_local_search` reported
  `index: warming` throughout, so no claim here rests on an empty index result. Everything load-
  bearing was either compiled (`lean_run_code`, `#print axioms`) or grepped from the working tree.
- **M9a is treated as downstream.** `records/proof-mode.md` files the Minus instance and language
  accounting as M9a with M8 as a hard dependency; only the layering input is answered here.

## Risks & Mitigations

**R1 — Four `#guard_msgs` fixtures pin elaborator messages that name a language.** BLOCKING on the
literal reading of the DONE WHEN criteria, which require both "no elaborator names either
language" and "the full acceptance suite passes unchanged":

| Fixture | Pinned message |
|---|---|
| `ErrorTest.lean:179` | `lclose closes TM goals only; this goal is a TM⁺ derivation, which has no propositional closer yet` |
| `ErrorTest.lean:312` | `expected a native TM or TM⁺ derivation goal` |
| `ErrorTest.lean:392` | `settled possibility requires TM⁺` |
| `ModalTest.lean:137` | `settledness requires the TM⁺ language` |

*Mitigation*: read "names either language" as the design criterion it is — no elaborator may
**dispatch on** a language identity or hard-code a name pair — while a *diagnostic* may still
print the language it read off the goal. Under that reading all four messages survive verbatim,
because each is reachable from a goal-derived description rather than a compiled-in branch. The
`lclose` case (`Close.lean:66`, `judgment.language == Language.tm`) is the one that genuinely must
change: the record already says the TM-only leaf closer is an **optional member or separate
class**, so the refusal becomes an instance-absence diagnostic. Whether the printed string stays
byte-identical is the decision; it is not research's to make.

**R2 — A pinned TM⁺ axiom row can fail by getting lighter.** `AxiomAuditTest.lean` pins
`plusModal`, `plusModalKeeping` and `plusCases` at `[propext, Quot.sound]` and `plusAlwaysCarry` at
`[propext, Classical.choice, Quot.sound]`. Measured above: the shared route is lighter for TM⁺
wherever a field is re-derived natively instead of transferred. *Mitigation*: recommendation 4 —
supply each instance field from the existing declaration — plus a per-row `#print axioms`
re-measurement as a phase gate, not a final-build check. The audit file's docstring anticipates
movement here, so a re-pin may be the right answer; it must be an explicit, argued re-pin and not
a silent one.

**R3 — A structural judgment reader accepts other families.** Six `FrameClass → List L → L → Type`
inductives and `Derivable` exist. A `MinusDerivationTree` goal would be *accepted* as a judgment
and then fail at instance synthesis. *Mitigation*: that is the correct behaviour and good news for
M9a, provided the instance-synthesis failure is caught and reported as "this language has no proof
mode instance" rather than leaking a raw `synthInstance` error. Negative `#guard_msgs` coverage
for that path is owed (the task description already requires one per new `throwError`).

**R4 — Signature operators are reducible, per-language operators are not.** `Formula.diamond` is a
`def` generated by `sig%` from `Sig.diamond`, equal by `rfl` at default but not reducible
transparency (`Formula.lean:485`, `diamond_expand` at `:488`). A generic rule stated over
`Sig.diamond` will not be syntactically `Formula.diamond`. *Mitigation*: the probes show this is
tractable — probe 4's generic `diamondIntro` stated over `Sig.diamond` instantiated at
`Formula.diamond` and `PlusFormula.diamond` with no bridging term. But `rw`/`simp only` call sites
and the `register_lrewrite` orientation reading are where it will bite, and the architecture record
already records the measurement that blocks making the per-language operators reducible.

**R5 — This record is the serialization point.** `file_scope` is both ProofMode directories on
purpose; nothing editing either may run beside it. *Mitigation*: confirm
`proof_mode_nested_intro_patterns` and `proof_mode_goal_display` have landed before dispatch, as
the filed sequencing edges require.

**R6 — Phase sizing.** 92 `ruleName` sites, 83 duplicated declarations, 193 `#guard_msgs`, 12 guide
pages and two READMEs. *Mitigation*: decompose by family in the record's own import order —
`Boolean`, then `Modal` and `Temporal`, then the interactions, then the frame-class suffixes, then
the elaborators — with the axiom audit re-measured at each boundary. Do not attempt it in one pass.

## Tactic Survey Results

Not applicable in the goal-closing sense: this task carries no open proof obligation to discharge,
so no `lean_multi_attempt` or `lean_hammer_premise` survey was run. The five probes below are the
compiled evidence that stands in its place, and each was run as a whole-snippet `lean_run_code`
elaboration rather than a tactic attempt at a position.

| Probe | What it tested | Result |
|---|---|---|
| 1 | Class over `(L, D)`; instances at both calculi; one generic `universalKeep` at three operators | success — no diagnostics |
| 2 | `elab` tactic naming no language; `mkAppM` instance synthesis from the goal | success after making the target context explicit (first attempt: `result contains metavariables`) |
| 3 | Structural `judgment?`; positive at both families, negative controls | success — both accepted, non-judgments rejected |
| 4 | `#print axioms` on baseline vs. shared route, six declarations | success — profiles preserved when fields are supplied as today, lighter when re-derived |
| 5 | `register_lrewrite` validator on a generic seed vs. a concrete wrapper | generic REFUSED, concrete wrapper accepted |

## Context Extension Recommendations

- **Topic**: Object-level interface classes over `(L, D : FrameClass → List L → L → Sort u)` in
  this repository.
  **Gap**: three independent landings of the same pattern now exist — `TruthClauses.lean`'s
  per-operator classes and bundles, `PointedSoundness.lean`'s `PointedSound` mixin, and
  `Congruence/`'s `Kit`/`Step`/`NecessityRules` structures — with no single context file naming
  the shared carrier shape, the signature-class prerequisite, or the "fields are theorems, not
  axioms" rule that the differing axiom bases force.
  **Recommendation**: add `context/project/lean4/patterns/language-interface-classes.md`
  recording the carrier shape, the `Has*` prerequisite, the structure-vs-class choice (and why a
  class keyed on the formula type alone cannot hold TM⁺'s two necessities), and the
  explicit-argument rule that recommendation 2 measured.

- **Topic**: `#print axioms` rows as a refactor tripwire.
  **Gap**: `AxiomAuditTest.lean` is the clearest instance in this repository of a gate that can
  fail in **both** directions — a row breaks by getting lighter as readily as heavier — and no
  context file warns that an axiom-profile improvement is a `#guard_msgs` failure.
  **Recommendation**: a short subsection under
  `context/project/lean4/patterns/plan-authoring-gate-collisions.md`.

## Appendix

**Compiled probes** (all via `mcp__lean-lsp__lean_run_code`; no file in the working tree was
modified):
1. `CtxCore` class + two instances + generic `universalKeep` at `tmBoxS5`/`plusBoxS5`/`plusStabS5`.
2. `elab "generic_thm_in"` over a generic `genericThmIn` with explicit `Γ`; TM and TM⁺ arms.
3. `judgment'?` structural reader; positive at both calculi, three negative controls.
4. `#print axioms` on `baseline{Tm,Plus}BoxKeep`, `baselinePlusStabKeep`, `shared*` counterparts;
   then `baseTmDiamondIntro`/`basePlusDiamondIntro`/`basePlusOrCases` vs. `sharedTm/PlusDiamondIntro`;
   then the `△` K-distribution with the field supplied as today.
5. `register_lrewrite M5.genericDni` (refused) and `register_lrewrite M5.tmDni` (accepted).

**Sweeps of record** (working tree, `grep`/`awk`, not LSP):
- `grep -ro 'ruleName' FormalSystem/ | wc -l` → 92.
- Per-pair declaration-name `comm` over `^\s*(private )?(def|theorem|lemma|abbrev)` captures → 83 shared.
- `awk` over each `inductive` block → `Axiom` 20 constructors, `PlusAxiom` 51; `comm` → all 20 TM
  names present in `PlusAxiom`.
- `grep -rho 'guard_msgs' Tests/BimodalTest/Automation/ProofMode/*.lean | wc -l` → 193.
- `find FormalSystem/Theorems/ProofMode -name 'Plus*.lean' | xargs cat | wc -l` → 1613 over 9 files.
- `grep -c '^register_lrewrite' FormalSystem/Automation/ProofMode/ModalBoolean.lean` → 10.

**Records read**: `records/proof-mode-architecture.md` (366 lines, in full),
`records/proof-mode.md` (M8 at :358, `## Decisions` at :783, filed edges),
`records/theorem-library.md` (fragment-interface claim), `ORGANISATION.md` (five-layer stack).

**Stale premises in the dispatch description**, re-derived rather than trusted, per the Recorded
Starting Position's carried-figure obligation:
- "about 620 lines of copies" — measured 1613.
- "open decision 5 of the architecture record" — that record's `## Open decisions` reads "None."
  and the structure-taking-the-operator-as-a-field choice is already made and compiled.
- "open decision 6 of records/proof-mode.md" — that record's `## Decisions` carries one numbered
  decision, settled, plus four filed-edge positions; no numbered open decision 6 exists.
- "STARTING POINT IF PULL REQUEST #7 HAS MERGED" — it has: `Kit`, `Step`, `Step.comp`,
  `NecessityRules`, `NecessityS5` and the six instances are all present in
  `FormalSystem/Theorems/ProofMode/Congruence/`.
