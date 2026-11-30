# Implementation Plan: Task #952

- **Task**: 952 - Proof mode: abstract the frontend over a proof-mode interface
- **Status**: [IMPLEMENTING]
- **Effort**: 33.5 hours (Phase 13 re-estimated at 3.5 hours on resume: 2 hours spent on the landed 44-of-52 conversion, 1.5 hours for the two capability classes and the eight remaining sites now that D17 has settled their shape; Phase 12 re-estimated at 4.5 hours on resume: 2 hours spent on the landed first half, 2.5 hours for the three class-level preconditions and the three conversions re-costed in this revision at roughly a quarter of the deferral note's figure)
- **Dependencies**: 948, 951, 963, 964, 969, 977 (all `completed` in `specs/state.json` at plan time)
- **Research Inputs**: specs/952_proof_mode_abstract_frontend_interface/reports/01_abstract-frontend-interface.md; specs/952_proof_mode_abstract_frontend_interface/.decisions.json (entry 3, cycle 5, the Phase 11 route decision); specs/952_proof_mode_abstract_frontend_interface/records/phase-11-attempt.diff (the preserved attempt, re-read as a mixed state); the cycle-6 blocker-research finding on Phase 12's deferred congruence and carrying items, relayed in `.dispatch/12-aux-plan-revision.md`; the cycle-7 blocker-research finding on Phase 13's Preconditions D and E, relayed in `.dispatch/15-aux-plan-revision.md`
- **Reports Integrated**: 01_abstract-frontend-interface.md; .decisions.json entry 3 (cycle 5 route decision, 2026-11-30T13:11:39Z); the cycle-5 blocker-research finding relayed in `.dispatch/8-aux-plan-revision.md`; the cycle-6 blocker-research finding relayed in `.dispatch/12-aux-plan-revision.md` (as in cycle 5, no `.blocker-research.json` was on disk at revision time and the dispatch file is the finding's durable copy; every figure it carries was re-derived against the working tree in this revision, and the two places it is imprecise are corrected in the Research Integration block below); the cycle-7 blocker-research finding relayed in `.dispatch/15-aux-plan-revision.md` (again no `.blocker-research.json` on disk; its load-bearing structural claims were re-derived against the working tree in this revision and its axiom figures were not, as recorded in the Research Integration block below)
- **Artifacts**: plans/01_abstract-frontend-interface.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: lean4
- **Lean Intent**: false
- **Starting commit**: `3e96e5a35` (every baseline figure below is measured against this commit)

## Overview

Proof mode currently proves every rule twice — once for TM under
`FormalSystem/Theorems/ProofMode/`, once for TM⁺ in nine `Plus*.lean` modules — and the
elaborators dispatch through hard-coded `Language.ruleName tm plus` name pairs. This plan
introduces the object-level interface the architecture record fixes: one class per operator
family (Boolean, Modal, Temporal), one class per interaction extending the families it joins,
frame-class rules taking their certificate as a premise, and per-language instance modules. Each
pure rule is then proved once over the class, the TM⁺ copies are reduced to one-line
instantiations and then deleted, and the elaborators resolve the instance from the goal instead
of naming a language. Done when TM and TM⁺ are two instances, no elaborator dispatches on
language identity or carries a compiled-in language name pair, and the acceptance suite passes
with exactly the two argued, pre-authorized re-pins recorded below.

### Research Integration

Six findings from `reports/01_abstract-frontend-interface.md` are load-bearing here, each
carrying its own compiled verification tag in that report:

- The carrier shape is feasible and was compiled: a class over `(L : Type)`, `[HasImp L]` and
  `(D : FrameClass → List L → L → Type u)` admits instances at both `DerivationTree` and
  `PlusDerivationTree`, and one generic `universalKeep` over it discharges TM `□`, TM⁺ `□` and
  TM⁺ `⊡`. `FormalSystem/Metalogic/PointedSoundness.lean`'s `PointedSound` class is the landed
  precedent for exactly this carrier, instances included at a third calculus.
- An elaborator naming no language can apply a generic rule to both calculi through one code
  path, **provided every argument the premises do not determine is EXPLICIT on the generic
  rule** — notably the target context. The first probe failed with `AppBuilder for 'mkAppM',
  result contains metavariables` and passed once `Γ` was made explicit. This is a hard
  authoring constraint on every generic rule below, not a stylistic note.
- A structural `judgment?` (head constant applied to a `FrameClass`, a `List L` and an `L`)
  identifies both families, names neither language, and rejects non-judgments — with the
  rejection of a `FrameClass`-headed free-variable application coming from the `isConst` check
  on the head, not from the argument-type checks.
- `register_lrewrite` REFUSES a generic seed whose carrier is a type variable
  (`validateRewriteDeclaration` → `judgment?` cannot read a metavariable head). The ten seeds
  keep a one-line concrete per-language wrapper; that is within "reduced to instance fields".
- The axiom profile is a controllable consequence of field-supply policy, measured in both
  directions: fields supplied as today preserve each language's profile exactly; a field
  re-derived natively makes TM⁺ strictly lighter.
- Phase sizing: decompose by family in the record's own import order with the axiom audit
  re-measured at each boundary, and do not attempt it in one pass.

**Newly integrated in this revision** (cycle 5, after Phases 1-10 landed and Phase 11's first
attempt was reverted):

- `.decisions.json` entry 3 (cycle 5, 2026-11-30T13:11:39Z) — the recorded user decision on
  Phase 11's two routes: **Route 1, the goal-derived native constructor via
  `Judgment.nativeRule`**. It is settled and is NOT re-opened anywhere below. Its two
  obligations are carried into Phase 11's verification criteria and into Phase 14's task list.
  This decision supersedes Phase 11's original task 3 ("the five native constructor and
  structural-rule declarations they paired become fields resolved from the `Boolean` instance"),
  which D11 below records as a category error the axiom audit caught.
- The cycle-5 blocker-research finding, relayed in `.dispatch/8-aux-plan-revision.md` — the
  measured claim that `records/phase-11-attempt.diff` is a **mixed state**, not a
  ready-to-apply Route 1 implementation: it defines `Judgment.nativeRule` but wires it at only
  one of five structural sites. The four still-owed call-site conversions are enumerated in
  Phase 11's resume note, and the still-owed `ErrorTest.lean` re-pin (0 occurrences in the diff)
  stays an explicit task rather than an assumed-done one.

**Newly integrated in this revision** (cycle 6, after Phase 12's first half landed and its three
conversion items were deferred):

- The cycle-6 blocker-research finding, relayed in `.dispatch/12-aux-plan-revision.md`: Phase 12's
  OPEN ITEM 1 **overstates the remaining congruence cost by about a factor of four**. Re-derived
  per position against the working tree in this revision rather than taken on relay.
  `Rewriting.lean`'s `onePosition` selects THIRTEEN congruence positions by `(tm, plus)` name
  pair (the relay says twelve; the extra one is the separate `stabilityBody` arm, which reaches
  `Congruence.plusStability` directly rather than through a pair). The modal body is already
  generic through `Necessity.toStep`, and `plusStability` is that same projection at the
  stability operator of the same structure, so TWO positions are closed before any new work.
- **Eight of the remaining eleven are pure projections over fields `Temporal` already holds**,
  and they collapse into exactly THREE generic declarations rather than eight proofs:
  `tmFuture`/`tmPast` are one `Tense.toStep` (`wrap = demand = t.all`, `transfer := t.dist`);
  `tmUntilGuard`/`tmSinceGuard` are one `StrictTense.guardStep` (`transfer := s.monoGuard`);
  and `tmUntilEvent`/`tmSinceEvent`/`tmNextFuture`/`tmPrevPast` are one `StrictTense.eventStep`
  (`transfer := s.monoEvent`), the last two at guard `⊥` — which is literally what their bodies
  already are (`transfer A B := TemporalDerived.untilMonoEvent A B .bot`, with `wrap` the
  one-step operator `s.op ⊥` that `DiscreteStep`'s docstring already names as not-a-field).
- The deferral note's premise that each is "a real `Step` with `transfer` and `demandMono` to
  prove over the bundle" is **wrong for all eight**. `transfer` IS an existing field in every one
  of those cases, and `demandMono` is ONE shared derivation reused verbatim —
  `Boolean.modusPonens (t.dist _ _) (t.nec _ h)`, the same body `Necessity.toRules` already
  supplies for `mono`. Nothing in the eight requires a new proof obligation.
- **Only four positions need anything genuinely new, and both obstructions behind them are
  shared with the other recorded OPEN ITEMs rather than separate.** `impLeft` and `impRight` need
  two closed schemata that are not among `Boolean`'s twelve fields — measured: `tmImpLeftSchema`
  (`⊢ (A → B) → ((B → C) → (A → C))`) and `Combinators.bCombinator`; `Boolean.impTrans` is a
  derivation-level rule, not either closed schema, and the closed form is not derivable from it
  without the deduction theorem, which is `BooleanTransform` and classical. The exact-`X`/`Y`
  `next` and `prev` positions need the `DiscreteStep` bundle no interface class holds, which is
  OPEN ITEM 3 — the same gap that leaves `Carrying.lean`'s two `framed` rows with nothing to
  resolve from the goal. One class-level fix closes this blocker's tail and those two rows
  together, which is why D16 below states one class rather than two fixes.
- **The `always` split (OPEN ITEM 2) is in the working tree at revision time, uncommitted**, and
  is therefore NOT re-planned here. Measured: `TemporalAlways` is a sibling capability class at
  `FormalSystem/Theorems/ProofMode/Temporal.lean:198` taking the `Temporal` instance as a
  parameter, `always` is gone from `Temporal`'s own field list, and `instTemporalAlwaysTM` is at
  `FormalSystem/Theorems/ProofMode/Instances/TM.lean:216`. The split's own docstring records a
  per-supplier measurement that goes further than OPEN ITEM 2 did: ten of `Always`'s eleven proof
  fields are classical at TM (`alwaysNecessitation` alone is `[propext]`), so no field-level
  split inside the bundle would have helped. What this plan carries is the split's GATE, not its
  design: the per-row `#print axioms` re-measurement for the TM temporal rows that now measure
  strictly lighter (D15).
- Two further measured corrections to Phase 12's own text, recorded so a resumer does not chase
  them: `FormalSystem/Automation/ProofMode/Simplification.lean` contains **no** congruence step
  selection at all (0 occurrences of `Congruence`, `Kit` or `Step`), so the checklist item naming
  it is vacuous rather than deferred; and of `Rewriting.lean`'s eleven `ruleName` occurrences only
  ONE is the congruence-position selector, the other ten having class-side targets that already
  exist (D14's site map).

**Newly integrated in this revision** (cycle 7, after Phase 13 returned partial at 44 of 52
`ruleName` sites):

- The cycle-7 blocker-research finding relayed in `.dispatch/15-aux-plan-revision.md`
  **falsifies Phase 13's own OPEN ITEM 2**, which had recorded the `TemporalLinear` class as the
  one item in the phase that was "genuinely new design" on the grounds that a single class field
  must fix one disjunct order and so one language would need a three-way disjunction rotation
  that does not exist in the tree. It does not: premise order on an elimination rule is free, the
  TM⁺ module already consumes BX11's TL order by argument order alone, and the four TM/TM⁺ pairs
  already carry identical signatures position for position. D17 records the ruling and Phase 13's
  task list now carries the conversion recipe.
- **Re-derived against the working tree in this revision** (not taken on relay): the TM⁺ module
  docstring's own "It needs no rotation lemma" statement and its disjunct-order table
  (`PlusTemporalLinearity.lean:30-47`); the `hSecond, hTogether, hFirst` argument order of
  `futureLinearityCases`'s single `linearCasesR` application (`:71-73`); the
  position-for-position signature agreement of all four pairs against
  `TemporalLinearity.lean:84-134`; and `TemporalDiscrete`'s
  non-optional-re-supply-plus-`rfl`-agreement shape at `TemporalZTime.lean:825-838`, which is
  the template both new classes copy.
- **Relayed and NOT re-derived**: the four axiom profiles the finding reports (TM
  `futureLinearityCases` and `untilLinearityCases` at `[propext, Classical.choice, Quot.sound]`,
  TM⁺ `futureLinearityCases` at `[propext, Quot.sound]`). What was checked here is only that none
  of the four is a pinned C2/C14 row, which is consistent with the finding's conclusion that a
  sibling class cannot move a D11-protected `[propext]` row. The gate stays the per-row
  re-measurement Phase 13 already names, not these figures.

### Prior Plan Reference

No prior plan. `next_artifact_number` is 2, and `plans/` held no artifact at plan time.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap file was
consulted. Milestone alignment is taken from the task description and
`records/proof-mode-architecture.md`: this is milestone M8 of `records/proof-mode.md`, stream
"architecture (rule theory and elaborators together)", and the serialization point of the
proof-mode programme — the architecture record's own "Where the work sits" table files it as
"One interface, rules proved once ... `proof_mode_abstract_frontend_interface`; the congruence
kit is its first generic piece".

## Premise Re-Validation

Every trigger-class figure in the dispatch description was re-derived at the starting commit
`3e96e5a35`, as the Recorded Starting Position requires. Results, stated explicitly even where
they confirm the description unchanged:

| Claim in the description | Re-derived result |
|---|---|
| "about 620 lines of copies" | **FALSE, 2.6× low.** `find FormalSystem/Theorems/ProofMode -name 'Plus*.lean' \| xargs cat \| wc -l` → **1613** over 9 files. Confirms the research report's correction. |
| `Language.ruleName tm plus` in the elaborators | **CONFIRMED.** 92 occurrences repo-wide: 89 in `FormalSystem/Automation/ProofMode/`, 1 definition in `FormalSystem/Tactic/FormulaSyntax.lean`, 1 docstring mention in `Theorems/ProofMode/PlusTemporalLinearity.lean`, 1 in `Theorems/ProofMode/README.md`. |
| "PULL REQUEST #7 HAS MERGED" | **CONFIRMED merged.** `Kit`, `Step`, `Step.comp` are in `Congruence/Basic.lean`; `NecessityRules`, `NecessityS5` and the six instances `tmBox`/`plusBox`/`plusStability`/`tmBoxS5`/`plusBoxS5`/`plusStabS5` are in `Congruence/Modal.lean`. |
| "open decision 5 of the architecture record ... is settled in this record's plan" | **STALE as framed.** `records/proof-mode-architecture.md`'s `## Open decisions` reads "None.", and the structure-taking-the-operator-as-a-field choice is already made there and compiled. This plan adopts the record's settled answer rather than re-deciding it; see Decisions D2. |
| "open decision 6 of records/proof-mode.md" (Minus instance siting) | **STALE as framed**; no numbered open decision 6 exists. Answered as design input only, out of scope — see Non-Goals and Decisions D8. |
| The four language-naming `#guard_msgs` fixtures | **CONFIRMED present at the cited lines.** `ErrorTest.lean:179`, `:312`, `:392`, `ModalTest.lean:137`, each with the message the research report quotes. |
| `Close.lean:66`'s `judgment.language == Language.tm` dispatch | **CONFIRMED present**, now at line 67 inside `private def closeLeaf`. Cited below by declaration name, not line number. |
| "193 `#guard_msgs`" in the acceptance suite | **CONFIRMED.** `grep -rho 'guard_msgs' Tests/BimodalTest/Automation/ProofMode/*.lean \| wc -l` → 193. |
| "Test and guide files keep their family layout" | **CONFIRMED.** 16 test files (4240 lines) under `Tests/BimodalTest/Automation/ProofMode/`, 12 guide pages under `docs/user-guide/proof-mode/`, both laid out by family. |
| Dependency sequencing (R5: `proof_mode_nested_intro_patterns`, `proof_mode_goal_display` must have landed) | **CONFIRMED.** 963 and 964 are `completed`; so are 948, 951, 969, 977, and 962 (`proof_mode_deduction_theorems_star_open`). Nothing editing either ProofMode directory is open beside this task. |

## Recorded Gate Baseline

Measured at plan time against the starting commit `3e96e5a35`, and held fixed as the comparison
point for every criterion below. This is a plan-time measurement, not a figure inherited from
dispatch or hand-off prose.

| Gate | Baseline at `3e96e5a35` |
|---|---|
| `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` | exit 0 (reported by `check-module-invariants.sh` C1) |
| `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` | exit 0 (C1) |
| `bash scripts/typst-sync-check.sh` | **exit 0**, all 4 checks green. Absolute criteria are legitimate against this gate. |
| `bash scripts/check-metalogic-cycles.sh` | **exit 0.** Absolute criterion legitimate. |
| `bash scripts/check-header-attribution.sh` | **exit 0**; 820 headed files, 0 unreviewed candidate pairs, 6 waived. Absolute criterion legitimate. |
| `bash scripts/check-module-invariants.sh` | **exit 1 — NOT green.** Exactly two failing groups: **C5** (4 unresolved module paths in non-specs markdown: `BimodalLib/INDEX.md` lines 320, 329, 334 and `docs/development/proof-mode-adequacy-perpetuity.md` line 309) and **C16** (`c16_roots_baseline.py`: 1 entry above ceiling — `NEW 8 BimodalLib BimodalLib.Diagnostics.Emit docBlame`). Every other group PASSes, including B0–B3, C1, C2 (fifty pinned axiom sets), C3, C4, C9, C9D, C14, C15, C21, C23, C26, C33, C36, C38 and **INV**. |

**Consequence for every criterion naming `check-module-invariants.sh`**: it is a multi-check
aggregator that is not green at the starting commit, so every criterion below reads it
**per-check**, never by its exit code — "C1, C2, C3, C4, C9, C14, C15, C21, C26, C33, C38 and
INV PASS; C5 and C16 baseline-unchanged at the two findings recorded above". Both pre-existing
failures live entirely in `BimodalLib/` and `docs/development/`, outside every path this plan
touches, so neither is this task's to fix and neither is grounds to edit an out-of-scope file.

## Goals & Non-Goals

**Goals**:
- One class per operator family — Boolean, Modal, Temporal — carrying that family's pure rules, with every class other than Boolean extending Boolean.
- One class per interaction, extending exactly the families it joins, with frame-specific rules taking their certificate as an explicit premise.
- Each pure rule proved exactly once, over the class, with the TM⁺ copy reduced to a one-line instantiation and then deleted.
- Per-language instance modules, so that adding a further language adds a module and changes none.
- Elaborators that resolve the instance from the goal: no dispatch on language identity anywhere, and no compiled-in language name pair.
- The acceptance suite passing with exactly two argued, pre-authorized re-pins and no others.

**Non-Goals**:
- Re-opening the family layout. The architecture record fixes it and this plan does not revisit it: no Stability class, no StabilityModal class, no ModalTemporal module, with the stability operator and its dual in the Modal family.
- Re-litigating the shared necessity statement. The record settles it as a structure taking the operator as a field, already compiled in the congruence modules.
- Siting the Minus instance, or moving the Minus deduction theorem. That is the downstream language-accounting record, answered here as design input only.
- Restating the library reference proofs over the new interface classes. That is a downstream consequence of this record, not part of it.
- The views tier. It is a separate tier by the record, and is not part of any class.
- Fixing either pre-existing gate failure recorded in the baseline above.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| R1 — Pinned diagnostics name a language, against "no elaborator names either language" | H | H | Settled by the relayed prior decision and adopted verbatim in D4: a split reading. Only `ErrorTest.lean:312` is re-pinned; the other three survive byte-identically on a goal-derived name. |
| R2 — A pinned TM⁺ axiom row can fail by getting LIGHTER | H | H | Settled by the relayed prior decision and adopted in D5: re-derive natively, re-pin `plusAlwaysCarry` explicitly, with a per-row `#print axioms` re-measurement as each family phase's own gate, never a final-build check. |
| R3 — The structural judgment reader accepts other calculi, then fails at instance synthesis | M | H | Correct behaviour, and the point of the design. Phase 14 catches the synthesis failure and reports an instance-absence diagnostic naming the goal-derived language, with its own negative `#guard_msgs`. |
| R4 — Signature operators are reducible, per-language operators are not | M | M | Probe 4 instantiated a generic rule stated over `Sig.diamond` at both `Formula.diamond` and `PlusFormula.diamond` with no bridging term. Where it bites is `rw`/`simp only` call sites and the `register_lrewrite` orientation read; D6 keeps concrete per-language wrappers for exactly the ten seeds. |
| R5 — Line-count drift blocks the very commit that caused it | H | **Certain** | `.githooks/pre-commit` refuses any commit staging a `.lean` path while `typst/generated/status.typ` has drifted. Every Lean-touching phase below therefore declares that file and runs `bash scripts/typst-sync-check.sh --fix` as named phase work, never deferred. |
| R6 — Deleting `PlusModalTemporalBoolean.lean` silently halves C38's coverage | M | H | C38's `CANONICAL` list in `scripts/check-module-invariants.sh` hard-codes both paths and `continue`s past a missing file, so a deletion passes vacuously rather than failing. Phase 13 edits that list in the same phase as the deletion and asserts C38's census afterwards. |
| R7 — Deleting the TM⁺ copies before the elaborators stop naming them breaks the build mid-plan | H | H | D3's reduce-then-delete order: the family phases reduce each TM⁺ module to one-line instantiations (build stays green, the `ruleName` pairs keep resolving), and deletion happens only in the elaborator phase that removes the last referent. |
| R8 — A new upward import fails `check-metalogic-cycles.sh` Assertion B, which asserts EQUALITY and fails on surplus | M | L | No new upward import is planned: both deduction theorems are already at layer 2 and the instance modules sit at layer 2 beside the family modules. If one becomes necessary, the allowlist is extended in the SAME phase and `scripts/check-metalogic-cycles.sh` enters that phase's file scope. |
| R9 — A consolidated family module crosses the 1500-line `longFile` ceiling | L | L | The largest module today is `TemporalZTime.lean` at 707 lines; absorbing `PlusTemporalZTime.lean`'s content as one-line instantiations keeps it near 1000. If a file does cross, the baseline is bumped incrementally to that phase's own computed `candidate`, never once to a final expected value. |
| R10 — Both ProofMode READMEs carry generated inventory blocks that go stale on every file add, delete or resize | M | **Certain** | Both carry `<!-- BEGIN GENERATED: inventory dir=... -->`. INV is not commit-blocking, so each phase declares the two READMEs and the final phase reconciles; the phases that add or delete a file regenerate in place, since C33 pins the generated library root byte-for-byte. |

## Decisions

**D1 — Interface location and instance siting.** The family and interaction classes, and the
generic rules proved over them, live in the EXISTING per-family modules under
`FormalSystem/Theorems/ProofMode/`, reusing the record's "one scheme, used six times". The
INSTANCES live in their own per-language modules, `Instances/TM.lean` and `Instances/Plus.lean`
under an `Instances/` subdirectory with an `Instances.lean` aggregator mirroring the existing
`Congruence.lean`. Siting instances inside the family modules was rejected: it would make the
downstream instances-for-other-languages record edit every family module, directly against the
record's principle 6 ("a language extension adds modules and changes none"). The subdirectory
shape is already understood by the generated inventory block, which renders `Congruence/` as a
single row.

**D2 — The shared necessity statement is adopted, not re-decided.** `records/proof-mode-architecture.md`
settles it as a structure taking the operator as a field — `NecessityRules` as the K core with
`NecessityS5` as a SIBLING (not an extension) for 4 and 5 — and that structure is already
compiled with six instances. The dispatch description's framing of this as "open decision 5" is
stale; the record's `## Open decisions` reads "None." The Modal class therefore carries the
necessity structures for the operators a language has as FIELDS, which is what the description's
"make them fields of these classes and delete the pairs" asks for. `Kit` is restated over
`[HasImp L]` so the class determines `imp`, deleting the `kit.imp = HasImp.imp` bridge the
probes had to pass `rfl` for at both languages.

**D3 — Reduce, then delete.** A TM⁺ module is NOT deleted in the family phase that makes its
rules generic. It is first reduced to one-line instantiations of the generic rules at the TM⁺
instance — which is exactly the DONE WHEN criterion's "reduced to instance fields" — so the
build stays green and the elaborators' surviving `ruleName` pairs keep resolving. Deletion
happens in the elaborator phase that removes the module's last referent, together with the
`FormalSystem/Theorems/ProofMode.lean` aggregator edit, the generated library root
regeneration, and (for `PlusModalTemporalBoolean.lean`) the C38 `CANONICAL` list edit. Deleting
in the family phase was rejected: it turns every family phase red at its own commit boundary.

**D4 — The split reading of "no elaborator names either language"** (relayed prior decision,
adopted verbatim; obligation verified below). Forbidden: dispatch on language identity, and a
compiled-in language name ENUMERATION. Permitted: a language name READ OFF THE GOAL in a
diagnostic — and required, not merely permitted, so that a later language's instance-absence
diagnostic names its own language with no elaborator edit. The mechanism: the Boolean class
carries a `languageName : String` field, each instance supplies its own, and every diagnostic
reads it off the instance the goal resolved. `ErrorTest.lean:312`'s
`expected a native TM or TM⁺ derivation goal` is the one compiled-in name PAIR where no
language is read at all; it becomes `expected a native derivation goal` and is re-pinned. That
single re-pin is the mechanical evidence that the pair is gone — the abstraction claim does not
rest on 193 fixtures passing unchanged.

*Obligation verification (required before phase work, per the Prior Decisions directive).* The
named obligation is that the `:312` re-pin be the mechanical evidence, and that goal-derived
naming be required so a later `MinusDerivationTree` instance-absence diagnostic names its own
language without an elaborator edit. Checked against this plan's own artifacts: the
`languageName`-on-the-instance mechanism discharges both halves — Phase 11 makes it the only
source of a printed language name, and a later language supplies the field in its own instance
module, touching no elaborator. **One residue is recorded explicitly rather than escalated**:
`ErrorTest.lean:179`'s `lclose closes TM goals only; this goal is a TM⁺ derivation, which has
no propositional closer yet` keeps a single static `TM` in its first clause. That is one name,
not an enumeration, and the relayed decision states this fixture survives byte-identically; the
goal-derived half (`this goal is a TM⁺ derivation`) is what makes the message correct for a
later language. This is a known consequence of the chosen reading, not a second obstruction, so
no new `user_decision` is raised. If an implementer judges the residue blocking under a
stricter reading, the route is to mark the phase `[BLOCKED]` and raise it, never to silently
re-pin `:179`.

**D5 — Re-derive TM⁺ fields natively and re-pin the one row that moves** (relayed prior
decision, adopted). TM⁺ instance fields are re-derived natively rather than routed through
`ofTMSubst`, for the strictly lighter axiom profile, and
`AxiomAuditTest.lean`'s `plusAlwaysCarry` row is re-pinned to record the improvement. The named
obligation — that the re-pin be explicit and argued, with a per-row `#print axioms`
re-measurement as a PHASE GATE rather than a final-build check — is discharged by giving every
family phase a per-row `#print axioms` re-measurement in its own verification criteria, and by
Phase 15 carrying the re-pin with its argument. Note the separate, measured fact the audit
file's own docstring records: `ltemporal_intro always` applies `generalizedAlwaysK`, which is
`liftContext` over the deduction theorem, and that is where `Classical.choice` enters in either
language — so a `[propext, Quot.sound]`-only expectation for a TM⁺ scope script would be the
wrong expectation, not a tighter one.

**D6 — The ten `register_lrewrite` seeds keep concrete per-language wrappers.** Measured: the
existing validator REFUSES a generic seed whose carrier is a type variable, with
`rewrite declaration must return a native derivation`; the same generic rule wrapped in a
one-line concrete `def` registers with no diagnostic. The generic proof is written once and each
language's seed is a one-line wrapper over it — within "reduced to instance fields", and not a
name pair, since the elaborator reads the registry rather than a compiled-in pair.

**D7 — The TM-only leaf closer becomes a separate capability class, not an optional member.**
The record permits either for a language-specific capability. A separate class is chosen because
it produces a genuine instance-synthesis failure the elaborator can catch and report as
instance absence, which is what makes R3's diagnostic correct for a later language with no
elaborator edit. The family-layout prohibition names only Stability, StabilityModal and
ModalTemporal, so a capability class is not one of the forbidden classes.

**D8 — Design input only on the Minus instance.** Mechanically checked:
`FormalSystem/Metalogic/Conservativity/MinusDeduction.lean`'s import list is a single line,
`import FormalSystem.MinusLanguage.Derivation`, and its own docstring records that this is its
only import and that every declaration is non-semantic. Moving that file down to layer 2 costs
nothing and lets the Minus instance sit beside TM's and TM⁺'s, since both existing deduction
theorems are already at layer 2. Recorded here for the downstream record; nothing in this plan
executes it.

**D9 — Fully sequential phases.** Every phase stages `typst/generated/status.typ`, a single
shared generated file, and every phase needs a green `lake build` at its own commit boundary.
Two concurrent phases on one working tree would collide on that file and on the build lock, so
the wave table below is one phase per wave by design, not for lack of analysis. This is also
what the task description means by calling itself the serialization point of the programme.

**D10 — Verification-tier grounding, and why no phase below claims a suite list.**
`suite_selection_select` was run at plan time. Two facts came out of it. First, every `.lean` and
`.md` path returns the `__FULL_SWEEP__` sentinel — no deploy-tree shell suite covers them — while
the bookkeeping paths (`typst/generated/status.typ`, `scripts/check-module-invariants.sh`) do map
to real suites, so every phase's touched set here is a MIXED output and no phase may make a
sentinel claim. Second, and the reason this decision is recorded rather than assumed: a first
draft of these justifications named the two suites a PER-PATH probe returned, and
`validate-artifact.sh`'s Tier Justification measurement check rejected all fourteen of them as
under-verifying, naming roughly twenty further suites the single multi-path call returns for the
same sets. The per-path method genuinely disagrees with the one multi-path call, exactly as the
standard warns. Rather than carry a twenty-name list per phase, each non-final phase names the
two commands that actually cover its edit: the scoped Lean build for the Lean edit — a check
neither narrowing invocation can express, so the sanctioned unmappable-criterion route applies —
and `verify-touched.sh` over that phase's own declared paths for the bookkeeping surfaces, which
resolves and runs the narrowed pass itself rather than asserting what it would select.

**D11 — The five native structural constructors are resolved from the goal, not from the
`Boolean` instance** (recorded user decision, `.decisions.json` entry 3, cycle 5; adopted, not
re-decided). `lift`, `weakening`, `assumption`, `modus_ponens` and `axiom` are resolved as
`judgment.derivation ++ rule` through `Judgment.nativeRule`, off the goal's own head constant.
They are NOT `Boolean` instance members and are not reached through instance synthesis.

Grounds, as recorded: the five are the derivation tree's own introduction forms, belonging to
the derivation relation rather than to the propositional content the Boolean, Modal and Temporal
classes abstract; routing them through an instance was a category error, and the axiom audit
caught it. The measurement that caught it is in Phase 11's resolution record. The route is
additionally FORCED at `Modal.lean`'s `axiom` site regardless of this decision, because `axiom`
takes a language-specific axiom type and so cannot be a generic member at all — so Route 1
gives the frontend ONE mechanism for structural steps instead of two.

Scope boundary, stated so the next two phases are not mis-read: D11 governs the five STRUCTURAL
constructors only. It does not touch Phases 12 and 13's plan to resolve the GENERIC RULES
through instance synthesis — those rules' axiom cost is already landed in the tree and C2
reports green on it. The third route considered (a minimal sibling class for the structural
members, the way `ConjElim` was split out) is not taken: it would edit `Boolean.lean` and change
the landed interface, and the decision chose Route 1.

Carried obligations, each discharged where named: the `[propext]`-only tier of
`AxiomAuditTest.lean` — `basicMP`, `basicSplit`, `rewriteNested4`, under "Basic family, the
classical side of the boundary" — must remain BYTE-UNCHANGED (Phase 11 verification, and again
at Phase 15); Phase 14's instance-absence diagnostic hangs off `Judgment.booleanInstance` rather
than off a failing constructor lookup (Phase 14 task list); and Phase 11 resumes FROM
`records/phase-11-attempt.diff` rather than redoing the phase (Phase 11 resume note).

**D12 — Where the `HasImp.imp` unification constraint actually bites.** The constraint measured
during Phase 11's attempt is real but was stated against the wrong route: a class MEMBER states
its premise as `D fc Γ (HasImp.imp A B)` while the goal carries the per-language `imp`, and
unification does not solve `HasImp.imp ?A ?B` against it on its own, so both operand formulas
must be passed explicitly. Under D11 the structural `modus_ponens` is a NATIVE constructor whose
premise already carries the per-language `imp`, so the constraint does not arise there. It does
arise, and is therefore recorded as an authoring constraint, in Phase 12 and Phase 13, where the
generic rules DO resolve through instance synthesis — it is the second half of the same
explicit-argument discipline the research already established for the target context.

**D14 — The congruence step projections are SIX generic declarations covering thirteen
positions, not eleven proofs, and ten of `Rewriting.lean`'s eleven `ruleName` sites already have
a class-side target.** Re-derived per site in this revision; the site map is the decision, since
it is what fixes the phase's remaining shape:

| `Rewriting.lean` site | Count | Generic target |
|---|---|---|
| `primitiveStep`'s `(tm, plus)` pair parameter | 1 | the six step projections below — the ONLY site needing new declarations |
| `tmKit`/`plusKit` (`pathCertificate`, and the validation command's own kit) | 2 | `Boolean.kit D fc`, which exists and is already generic |
| `lceImp`/`rceImp` (the scoped-equivalence projection) | 2 | `ConjElim.lceImp`/`rceImp`, existing fields of an existing class |
| `modal4`/`boxIteration`, `gTransitivity`/`futureIteration`, `hTransitivity`/`pastIteration` | 3 | `Necessity.four` and `Tense.four`, existing fields |
| `boxToFuture`/`boxToPast` | 2 | the `ModalTemporalBoolean` interaction class's perpetuity members |
| `andIntro` (the validation command's pairing) | 1 | the generic closed conjunction introduction over `Boolean.pairing` |

The six step declarations: `Tense.toStep`, `StrictTense.guardStep`, `StrictTense.eventStep` (the
eight projections, each `transfer` an existing field and each `demandMono` the one shared
`Boolean.modusPonens (t.dist _ _) (t.nec _ h)` body), two Boolean implication steps over the
schemata D16 adds, and one `DiscreteStep.toStep` for the exact-`X`/`Y` positions — whose
`transfer` is the existing generic `Discrete.stepK` and whose `demandMono` is
`Boolean.modusPonens (s.monoEvent A B ⊥) (t.nec _ h)`, so the bundle is needed for `transfer`
alone. `stabilityBody` is `Necessity.toStep` at the stability operator and is not a seventh
declaration. The rejected alternative — one declaration per position, as the deferral note
costed it — is rejected on the measurement that the eight share two fields and one body;
writing eight would duplicate one derivation eight times.

Also in scope at this site, and NOT a `ruleName` occurrence, so neither sweep reports it:
`Rewriting.lean`'s validation command reads `if language == .plus` to choose which scope list to
walk. That is a language-identity read under D4 and goes in the same phase, replaced by the
scopes the goal's own instance provides — the stability scope appearing exactly when the
resolved `Modal` instance carries a stability operator.

**D15 — The `always` split is adopted as landed, not re-planned; what this plan carries is its
gate.** Measured at revision time in the working tree (uncommitted): `TemporalAlways` is a
sibling capability class parameterized by the `Temporal` instance, `Temporal` no longer holds an
`always` field, and TM's capability instance exists. This plan therefore does NOT re-decide the
split, exactly as D2 adopts the record's settled necessity statement rather than re-deciding it.
Its carried obligation is the one OPEN ITEM 2 identified and D5 already licenses: TM temporal
rows that routed through a `Temporal` instance made classical by `always` alone now measure
strictly LIGHTER (`temporalK`, through `Temporal.scopeIntro` at `Temporal.future`, is the named
example), and each such row is re-pinned with its argument and **re-measured per row as a phase
gate, never at a final build**. The three rows carved out of D5's licence by D11's obligation 1
— `basicMP`, `basicSplit`, `rewriteNested4` — are not re-pinned under this decision either; a
movement in any of the three is still a design finding to raise.

**D16 — Two closed implication schemata join `Boolean`, and one `TemporalDiscrete` capability
class holds the discrete bundles non-optionally.** Two class-level gaps remain after D14 and
D15, and both are stated here rather than left to the implementer:

1. *The two closed schemata.* `Boolean` gains `impCompose`
   (`⊢ (A → B) → ((B → C) → (A → C))`) and `impPost` (`⊢ (A → B) → ((C → A) → (C → B))`), the
   closed forms the `impLeft` and `impRight` steps transfer by. They go in `Boolean` itself
   rather than a sibling class **conditional on a measurement stated as the gate**: both
   suppliers must be `[propext]` at TM (`Combinators.mp bCombinator theoremFlip` and
   `Combinators.bCombinator`) and must not take `instBooleanPlus` beyond its existing
   `[propext, Quot.sound]` at TM⁺, where they are `ofTMSubst` transfers of the same schemata the
   congruence module already transfers. **If either measures heavier than that, they go into a
   sibling `BooleanCongruence` capability class instead**, by the mechanism `BooleanTransform`
   and `ConjElim` record — the fallback is pre-authorized here so it is not a second blocker.
2. *The discrete bundles.* A sibling `TemporalDiscrete` class, parameterized by the `Temporal`
   instance exactly as `TemporalAlways` is, carries its two `StrictTense` bundles
   NON-optionally plus the existing `Discrete` pair over them, and pins the agreement with
   `Temporal`'s `Option` fields as two equation fields
   (`Temporal.strictFuture = some strictFuture`, and its past mirror), which are `rfl` at both
   instances. This is the answer to OPEN ITEM 3's real obstruction — that `DiscreteStep`'s
   parameters are the very `StrictTense` values `Temporal` holds as `Option`s, so no field can
   be typed by unwrapping them: the class RE-SUPPLIES them in non-optional position and proves
   the agreement, rather than unwrapping an `Option` inside a type. A language with no
   discrete-time data supplies no instance, and `Carrying.lean`'s two `framed` rows and the
   exact-`X`/`Y` congruence positions then refuse through instance ABSENCE, which is the same
   refusal mechanism D7 chose for the leaf closer and R3's diagnostic reports. The rejected
   alternative — making `Temporal.strictFuture`/`strictPast` non-optional — is rejected because
   `Tense`'s own docstring records the `Option` as the point: a tense-primitive language with no
   `Until`/`Since` must still be an instance.

**D17 — `TemporalLinear` carries four differently-shaped fields and needs no rotation lemma;
`TemporalRealTime` is its sibling over the `RTime` bundle.** Phase 13's own OPEN ITEM 2 recorded
the single-order question as genuinely new design — "either the class carries four
differently-shaped fields (one per source, no rotation needed) or a generic `orRotate3` is proved
first". Measurement settles it for the first branch, and the premise the second branch rested on
is false:

1. *Premise order is free, and the tree already says so.* `PlusTemporalLinearity.lean`'s module
   docstring states it outright — "It needs no rotation lemma: an elimination rule's premise list
   order is free" — and the four TM⁺ wrappers already consume BX11's TL order by argument order
   alone. `futureLinearityCases` names its premises `hTogether, hFirst, hSecond` in CN order and
   passes `hSecond, hTogether, hFirst` to its single `Temporal.linearCasesR` application
   (`PlusTemporalLinearity.lean:71-73`). TL's order therefore never reaches a caller, in either
   calculus, and nothing downstream of these four rules can observe which axiom order the body
   consumed.
2. *The four TM/TM⁺ pairs already have identical signatures, position for position.* Checked
   against both modules: `futureLinearityCases`, `pastLinearityCases`, `untilLinearityCases` and
   `sinceLinearityCases` agree in arity, premise order and premise shape modulo the formula type
   (`Formula`/`PlusFormula`) and the judgment notation. That invariant is deliberate and stated
   in the TM⁺ module's docstring — "Every signature mirrors the TM module's premise order
   exactly ... the proof mode's elaborators resolve a rule positionally". **Each `TemporalLinear`
   field is therefore satisfiable by the existing per-language declaration VERBATIM**: zero new
   proofs, zero rotation lemmas, and no permutation reaching any signature. The association
   difference (`sinceLinearityCases` reads a LEFT-associated source) is already absorbed inside
   each existing body's choice of `linearCasesL` over `linearCasesR`, so it never surfaces at a
   field type either.
3. *The class shape is `TemporalDiscrete`'s, copied.* The one real sub-obstruction is the one D16
   already answered: the `untl`/`snce` field statements are stated over the `StrictTense` bundles
   that `Temporal` holds as `Option`s, and no field can be typed by unwrapping an `Option` inside
   a type. `TemporalLinear` therefore re-supplies both bundles in non-optional position with the
   two `rfl` agreement equations, exactly as `TemporalDiscrete`
   (`TemporalZTime.lean:825-838`) does — that declaration is the template to copy, not a shape
   to re-derive. The future and past linearity fields need no bundle at all; only the Until and
   Since fields do.
4. *A SIBLING class, and the axiom cost of that choice is nil.* The four fields go in their own
   class beside `TemporalAlways` and `TemporalDiscrete`, not into `Temporal`, so a tense-
   primitive language with no linearity axioms stays an instance of `Temporal`. The relayed
   measurement behind this is that all four rules are already classical — TM's
   `futureLinearityCases` and `untilLinearityCases` at `[propext, Classical.choice, Quot.sound]`,
   TM⁺'s `futureLinearityCases` at `[propext, Quot.sound]` — so a sibling class adds no axiom
   and cannot move a D11-protected `[propext]` row. None of the four is a pinned C2/C14 row;
   **the gate is nonetheless that the three `[propext]`-only rows Phase 13 already names are
   re-measured per row after the class lands**, not that these figures are taken on trust.
5. *`TemporalRealTime` is the same shape at a different bundle*, and OPEN ITEM 1's statement of
   it stands unchanged: non-optional re-supply of the two strict bundles with their `rfl`
   agreements, the `TemporalAlways` instance taken as a parameter so `TA.always` can index the
   `RTime` field, and `tmRTime`/`plusRTime` as the suppliers. It carries the same
   build-the-premise-from-the-goal obligation measured at
   `Tests/BimodalTest/Automation/ProofMode/TemporalDenseTest.lean:45`.

What this decision does NOT license: proving `orRotate3`, restating BX11 in CN order, or editing
either per-language linearity module beyond the instance line that cites its existing
declaration.


## Per-Phase Exit Convention

**Every remaining phase that returns `status: partial` MUST populate both `continuation_path`
and `continuation_context` in `.orchestrator-handoff.json`. Leaving either `null` is a defect,
not a default.** This is not advisory: a `partial` return with null continuation fields was
escalated to `failed_tasks` on this very task despite having a real, resumable continuation, so
the escalation was an artifact of the empty fields rather than of the work's state.

What each field carries on a `partial` return from any phase below:

- `continuation_path` — the absolute path a resuming dispatch must read FIRST to pick the work
  up. For a phase interrupted mid-edit that is this plan file plus the phase number; for a phase
  whose partial state is preserved outside the working tree it is that preserved artifact (for
  Phase 11, `records/phase-11-attempt.diff`).
- `continuation_context` — prose naming, concretely: which of the phase's own tasks are done and
  verified green, which are started but unverified, which are untouched, and the exact next
  action. A preserved-state phase additionally names what in that state is already correct and
  what in it is stale, so a resumer does not re-apply a superseded edit. Phase 11's own resume
  note below is the worked example of that shape.

The same two fields are populated on a `blocked` return, where `continuation_context` names the
decision or input the phase is waiting on. `phases_completed` and `phases_total` stay top-level
integers on every return, and `blockers` is `[]` rather than absent on a clean return.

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
| 10 | 10 | 9 |
| 11 | 11 | 10 |
| 12 | 12 | 11 |
| 13 | 13 | 12 |
| 14 | 14 | 13 |
| 15 | 15 | 14 |

Phases within the same wave can execute in parallel. Each wave here holds exactly one phase,
for the reason recorded in D9: every phase stages the same generated `status.typ` and needs the
same build lock, so parallelism would collide rather than help.

---

### Phase 1: The Boolean class and the TM plumbing split [COMPLETED]

**Goal**: `Boolean.lean` holds the `Boolean` class over `(L, D)` and the generic Boolean rules
proved over it, with TM's concrete calculus plumbing moved out to a `TMRules.lean` that mirrors
the existing `PlusRules.lean`.

**Tasks**:
- [x] Create `FormalSystem/Theorems/ProofMode/TMRules.lean` and move TM's instance-field suppliers into it from `Boolean.lean`: `substContext`, `nilContextProofs`, `consContextProofs`. Mirror `PlusRules.lean`'s section order so the two read identically. *(completed)*
- [x] Leave the four `{α : Type}`-generic context-subset lemmas (`context_refl`, `context_nil`, `context_cons`, `context_weaken_head`) in `Boolean.lean`: they are already language-agnostic and have nothing to abstract. *(completed)*
- [x] Declare `class Boolean (L : Type) [HasBot L] [HasImp L] (D : FrameClass → List L → L → Type u)` in `Boolean.lean`, with fields for what the pure rules need: assumption, modus ponens, weakening, lift, deduction, cut, context substitution, and a `languageName : String` field (D4's mechanism, used by every diagnostic in Phases 11 and 14). *(deviation: altered — `cut` is a generic RULE (`Boolean.cutIn`) rather than a field, because this same phase's rule list states it generically and a field plus a rule of the same name cannot coexist; it is derived from the `deduction` and `modusPonens` fields, so nothing is lost. The closed propositional schemata the Boolean rules consume — `pairing`, `lceImp`, `rceImp`, `orElim`, `doubleNegation`, `notNotIntro` — are fields, since "what the pure rules need" includes them.)*
- [ ] Restate `Kit` over `[HasImp L]` in `Congruence/Basic.lean` so the class determines `imp`, and delete the `kit.imp = HasImp.imp` bridge at its call sites. *(deviation: deferred to Phase 3 — `Kit` is consumed only by the congruence modules the Modal class absorbs, and restating it is the same edit as making the necessity structures class fields; doing it here would have churned `Congruence/Modal.lean` twice.)*
- [x] State the generic Boolean rules over the class, in `Boolean.lean`: `cut`, `andFst`, `andSnd`, `orCases`, `doubleNegationIff`, `conjunctionSelfIff`. Make EXPLICIT every argument the premises do not determine, the target context first of all — the measured `mkAppM` constraint. *(deviation: altered — all six are stated once over the class in `Boolean.lean`, inside the `Boolean` namespace and under unique base names: `cutIn`, `conjElimL`, `conjElimR`, `disjCases`, plus `doubleNegationEquiv`/`conjunctionSelfEquiv`. Two measured constraints forced distinct identifiers: `register_lrewrite` refuses a seed whose carrier is a type variable (D6), and `check-module-invariants` C23 fails on a per-language name in the enclosing namespace sharing a base name with the generic rule. The derivation family is EXPLICIT on both closed equivalences, where no premise determines it.)*
- [x] Add `FormalSystem.Theorems.ProofMode.TMRules` to the `FormalSystem/Theorems/ProofMode.lean` aggregator. *(completed)*
- [x] Regenerate the generated library root: `lake exe mk_all --lib FormalSystem`. *(completed)*
- [x] Regenerate the generated inventory blocks: `bash scripts/check-module-invariants.sh --emit-inventory`. *(completed)*
- [x] Build green, then `bash scripts/typst-sync-check.sh --fix` and stage `typst/generated/status.typ` with this phase's commit. *(completed)*
- [x] Append the contributing author to the `Authors:` line of every `.lean` file materially edited, per the repository's copyright-header convention. *(completed — `check-header-attribution.sh` exits 0 with 0 unreviewed candidate pairs)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers the changed modules plus the aggregator's enumerated dependents, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: three declarations move from `Boolean.lean` to `TMRules.lean` and six become generic. Confirm at implementation time by diffing the declaration-name sets of the two files before and after; the pre-change `Boolean.lean` name list is in the research report's codebase-patterns section and was re-derived at `3e96e5a35`.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Boolean.lean` - becomes the `Boolean` class plus generic Boolean rules; TM plumbing removed
- `FormalSystem/Theorems/ProofMode/TMRules.lean` - NEW; TM's instance-field suppliers, mirroring `PlusRules.lean`
- `FormalSystem/Theorems/ProofMode/Congruence/Basic.lean` - `Kit` restated over `[HasImp L]`
- `FormalSystem/Theorems/ProofMode.lean` - aggregator gains `TMRules`
- `FormalSystem.lean` - regenerated library root (C33 pins it byte-for-byte)
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 — the acceptance suite is unchanged by this phase and must stay green.
- `bash scripts/typst-sync-check.sh --counts-only` exits 0 BEFORE the commit is attempted, so the pre-commit hook cannot refuse it.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged at the two findings in the Recorded Gate Baseline.
- `#print axioms` on `FormalSystem.Theorems.ProofMode.cut`, `.andFst`, `.andSnd` and `.orCases` records each generic rule's profile, for comparison in later phases.

#### Measured Verification (Phases 1 and 2, one commit)

Phase 1's commit boundary is not independently green: every TM call site of the genericized
Boolean rules needs a `Boolean` instance, which Phase 2 supplies, so the two phases were
executed in plan order and closed on one commit. Both phases' criteria are discharged below.

- `lake-build-guard.sh build --timeout 1800 -- build` exit 0 (3043 jobs), `-- build BimodalTest`
  exit 0 (3136 jobs), 0 `error:` lines in either capture.
- `typst-sync-check.sh --counts-only` exit 0 before the commit; `--fix` run and `status.typ` staged.
- `check-module-invariants.sh` read per-check: C1, C2, C3, C4, C23, C26, C33, C38 and INV PASS;
  exactly two groups FAIL and both are the Recorded Gate Baseline's — C5 at its 4 unresolved
  module paths, C16 at its one `BimodalLib.Diagnostics.Emit docBlame` entry.
- `check-metalogic-cycles.sh` exit 0; `check-header-attribution.sh` exit 0, 0 unreviewed pairs.
- Axiom profiles: every generic Boolean rule (`Boolean.cutIn`, `.conjElimL`, `.conjElimR`,
  `.disjCases`, `.conjIntro`, `.closedIn`, `.doubleNegationEquiv`, `.conjunctionSelfEquiv`)
  reaches `[propext]` alone — the class itself carries no axiom weight. The TM names keep
  `[propext, Classical.choice, Quot.sound]` and the TM⁺ names keep theirs
  (`cut`/`orCases` `[propext, Quot.sound]`, `andFst`/`andSnd` `[propext, Classical.choice,
  Quot.sound]`), so no pinned row moved and neither pre-authorized re-pin is consumed yet.
- C23 regression caught and fixed WITHIN this phase: four outer-shadows-inner pairs appeared when
  the generic rules shared base names with the per-language wrappers in the enclosing namespace.
  Unique base names removed all four; C23 re-measured PASS.
- Scoped batch discharge, per this dispatch's Batch Gate Deferral directive: the complete gate
  set was DEFERRED to the orchestration close, not independently run.
  `verify-touched.sh --task-dir ... <this phase's 16 paths>` was the narrowing invocation.
  `.lean` and `.md` paths return the `__FULL_SWEEP__` sentinel (D10), so it expanded to the
  agent-system shell battery: 84 passed, 4 failed, 10 skipped. All four failures are
  `.claude/scripts/tests/` harness suites this phase touched no input of — two look for
  source-store paths absent from a deploy consumer, one reports 12 zero-length `specs/`
  artifacts, one an extension terminal-status roster. `verify-deploy.sh` gate 4 likewise fails on
  a pre-existing task-number citation at `BimodalLib/ProofMode/ModalBoolean/Base.lean:82`. None
  is attributable to this phase, and none is in this plan's scope to fix.
- UNMAPPABLE CRITERION recorded: the scoped Lean builds and the four Lean gate scripts above are
  checks neither narrowing invocation can express, so they were run directly as the scoped
  discharge rather than waived.

---

### Phase 2: Both Boolean instances and the per-language instance modules [COMPLETED]

**Goal**: TM and TM⁺ are each an instance of `Boolean`, sited in their own module, with every
field supplied from that language's existing declarations or re-derived natively per D5.

**Tasks**:
- [x] Create `FormalSystem/Theorems/ProofMode/Instances/TM.lean` with the `Boolean` instance at `DerivationTree`, supplying fields from `TMRules.lean`, `Theorems/DeductionTheorem.lean` and `Theorems/Propositional/*`, and `languageName := "TM"`. *(completed; also carries TM's six one-line per-language rule names, which must sit after the instance and so cannot live in `Boolean.lean`)*
- [x] Create `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` with the `Boolean` instance at `PlusDerivationTree`, supplying fields from `PlusRules.lean`, and `languageName := "TM⁺"`. *(completed)*
- [x] Create `FormalSystem/Theorems/ProofMode/Instances.lean` aggregator, mirroring `Congruence.lean`. *(completed)*
- [x] Re-derive each TM⁺ field natively rather than through `ofTMSubst` wherever a native derivation exists, per D5, and record each field's `#print axioms` before and after in the phase's own verification notes. *(completed — eleven of thirteen TM⁺ fields are native `PlusDerivationTree` operations; only `doubleNegation` and `notNotIntro` are `ofTMSubst` transfers, because TM⁺ has no native derivation of either to re-derive from. No pinned axiom row moved: C2's fifty sets and all 193 fixtures pass unchanged.)*
- [x] Confirm the measured `mkAppM` constraint holds in practice: write one `example` per language applying a generic Boolean rule with the target context passed explicitly. *(completed — six `example`s in `Instances.lean`, two rules at two languages plus each instance's own `languageName`. The constraint was also measured the hard way: `mkAppM` on a generic rule with an implicit derivation family fails, which is why each language keeps a one-line name.)*
- [x] Add the aggregator to `FormalSystem/Theorems/ProofMode.lean`, regenerate the library root and the inventory blocks, then `--fix` and stage `status.typ`. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers the new instance modules plus the aggregator's enumerated dependents, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: the `Boolean` class's field count is the number of distinct suppliers each language must provide; the hypothesis is that both languages can supply every field without a `sorry` and without a new upward import. Confirm by building and by `bash scripts/check-metalogic-cycles.sh` exiting 0 in this phase.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - NEW; TM's `Boolean` instance
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - NEW; TM⁺'s `Boolean` instance
- `FormalSystem/Theorems/ProofMode/Instances.lean` - NEW; instance aggregator
- `FormalSystem/Theorems/ProofMode.lean` - aggregator gains `Instances`
- `FormalSystem.lean` - regenerated library root
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block, gaining an `Instances/` row
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0.
- `bash scripts/check-metalogic-cycles.sh` exits 0 — absolute criterion, legitimate because this gate IS green at the starting commit. If a new upward import proves necessary, the allowlist is extended in THIS phase and `scripts/check-metalogic-cycles.sh` is added to this phase's files.
- Per-field `#print axioms` recorded for both instances, with every TM⁺ field that got lighter named explicitly.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.

Discharged together with Phase 1 — see that phase's `#### Measured Verification` block, which
covers both phases' criteria, including `check-metalogic-cycles.sh` exit 0 with no new upward
import (the instance modules sit at layer 2 beside the family modules, as the Scope Hypothesis
predicted) and the per-field axiom measurement.

---

### Phase 3: The Modal class — necessity structures as fields [COMPLETED]

**Goal**: `Modal.lean` holds `class Modal` extending `Boolean`, carrying the necessity
structures as fields and the optional stability bundle, with the generic `□`/`◇` pure rules
proved once over it.

**Tasks**:
- [x] Declare `class Modal (L) (D) extends Boolean L D` in `Modal.lean`, with fields: the K-core `NecessityRules` at `□`, the sibling `NecessityS5` at `□`, and an OPTIONAL stability bundle holding `⊡`'s `NecessityRules`, `⊡`'s `NecessityS5`, and the `□`-to-`⊡` inclusion. The optional bundle is how a language with both operators supplies the inclusion and a language with one does not, per the record's "a member only a language with both provides". *(deviation: altered — the class carries `box : Necessity L D` and `stability : Option (Stability L D box.operator)`. `Necessity` hoists the operator out and holds K distribution, necessitation, T, 4 and 5; the congruence kernel's `NecessityRules` and `NecessityS5` are PROJECTIONS of it (`Necessity.toRules`, `Necessity.toS5`, `Necessity.toStep`), so each operator is still supplied exactly once and nothing is restated. Holding the two congruence structures directly as fields was not possible: each carries its own `operator` field and each is indexed by a frame-class-dependent `Kit`, so a pair of them per operator would have to be kept consistent by a propositional field rather than by construction, and T and necessitation live in neither. The `Stability` bundle is exactly as planned: the second operator's `Necessity` plus the `□`-to-`⊡` inclusion.)*
- [ ] State the Modal family's pure rules once over the class, each in both polarities as the record requires: scope introduction, `◇` introduction and consequence, T, 4, 5, and the `□`/`◇` carrying rules (`universalKeep`, `existentialKeep`). The research measured `universalKeep` and `existentialKeep` as byte-identical in `Modal.lean` and `PlusModal.lean`, serving three operators from four lines written twice.
- [x] Keep the generic statement free of any rule using `p → ⊡p`: rigidity is not schematic and stays out, per the record's "three pieces lie outside the shared statement". *(completed — nothing in `Modal.lean` mentions rigidity)*
- [ ] Make the target context, and every other argument the premises do not determine, EXPLICIT on each generic rule.
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`. *(completed)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers `Modal.lean` plus the enumerated dependents that import it, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: six declaration names are shared between `Modal.lean` and `PlusModal.lean`, with `stabKeep`, `dstabKeep`, `settledPossibilityIntro`, `settledPossibilityConsequence` and two helpers TM⁺-only. Carried from the research report's per-pair duplication table; confirm at implementation time by re-running the per-pair declaration-name comparison over the two files before editing either.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Modal.lean` - the `Modal` class and the generic `□`/`◇` rules
- `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` - the necessity structures become class-field material; the operator-keyed instances stay as the field suppliers
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0.
- One `example` per language per necessity operator applies the generic scope-introduction rule: TM at `□`, TM⁺ at `□` and at `⊡` — three call sites, one proof, which is the measured payoff this phase exists for.
- `#print axioms` on the generic `universalKeep` and `existentialKeep` at each of the three operators, compared against the pre-change `boxKeep`/`stabKeep` profiles recorded in the research report.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.

---

### Phase 4: Modal instances and the reduction of PlusModal.lean [COMPLETED]

**Goal**: both languages instantiate `Modal`, and `PlusModal.lean` is reduced to one-line
instantiations with its proofs deleted.

**Tasks**:
- [x] Add the `Modal` instance to `Instances/TM.lean`, supplying the `□` necessity structures from the existing congruence instances and `stability := none`. *(completed as `tmBoxNecessity` plus `instModalTM`)*
- [x] Add the `Modal` instance to `Instances/Plus.lean`, supplying `□`'s structures and `stability := some ...` with `⊡`'s structures and the `□`-to-`⊡` inclusion. *(completed as `plusBoxNecessity`, `plusStabNecessity` and `instModalPlus`; the inclusion is the `box_stab` axiom)*
- [x] Reduce every declaration in `PlusModal.lean` whose name is shared with `Modal.lean` to a one-line instantiation of the generic rule at the TM⁺ instance, deleting the duplicated proof body. Do NOT delete the file — D3's reduce-then-delete order keeps the elaborators' surviving name pairs resolving. *(completed — all eight declarations are one-liners; 127 lines → 81, every proof body gone)*
- [x] Delete the schema-transfer scaffolding in `PlusModal.lean` that existed solely to restate a TM schema at TM⁺ arguments, once nothing in the file needs it. *(completed — `atom` and `assign` are gone; `ofTMSubst` is now reached only from instance fields)*
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`. *(completed)*

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers `PlusModal.lean` and the instance modules plus their enumerated dependents in `FormalSystem/Automation/ProofMode/`, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: `PlusModal.lean` shrinks from 127 lines (re-derived at `3e96e5a35` from the generated inventory block) to roughly the count of its shared names plus its TM⁺-only rules. Confirm by `wc -l` on the file before and after, and by checking that every remaining declaration body is a single line.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - gains TM's `Modal` instance
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - gains TM⁺'s `Modal` instance with the stability bundle
- `FormalSystem/Theorems/ProofMode/PlusModal.lean` - reduced to one-line instantiations
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0, and no `FormalSystem/Automation/ProofMode/` file has been edited yet — the surviving name pairs must still resolve, which is the point of the reduce-then-delete order.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with the acceptance suite byte-unchanged.
- Per-row `#print axioms` re-measurement on `AxiomAuditTest.lean`'s `plusModal`, `plusModalKeeping` and `plusCases` subjects, naming any row that moved and in which direction. A row that got lighter is recorded here and re-pinned in Phase 15, never silently.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33, C38 and INV PASS; C5 and C16 baseline-unchanged.

#### Measured Verification (Phases 3 and 4, one commit)

As with Phases 1 and 2, Phase 3's commit boundary is not independently green once the generic
rules replace the per-language proofs, so the two phases were executed in plan order and closed
on one commit.

- Full `lake build` exit 0, `lake build BimodalTest` exit 0, 0 `error:` lines in either capture.
  The acceptance suite passes BYTE-UNCHANGED: still zero of the two pre-authorized re-pins
  consumed after four phases.
- `check-module-invariants.sh` per-check: exactly two groups FAIL, both the Recorded Gate
  Baseline's (C5 at its 4 unresolved module paths, C16 at its one `docBlame` entry). C2's fifty
  pinned axiom sets, C23, C38 and INV all PASS.
- `check-metalogic-cycles.sh` exit 0; `check-header-attribution.sh` exit 0, 0 unreviewed pairs.
- `typst-sync-check.sh --counts-only` exit 0 before the commit.
- Three operators, one proof each: `Instances.lean` carries `example`s applying the single
  generic `Modal.scopeIntro` at TM's `□`, TM⁺'s `□` and TM⁺'s `⊡`, plus `rfl` checks that TM's
  `stability` is `none` and TM⁺'s is `some`.
- Per-row `#print axioms` re-measurement, as D5's obligation requires at each family boundary:
  `plusModal`, `plusModalKeeping` and `plusCases` are all `[propext, Quot.sound]`, unchanged.
  `Modal.necKeep` and every other generic Modal rule is `[propext]` alone.

**A row moved the WRONG way, was diagnosed, and was fixed rather than re-pinned.** On first
assembly `plusModalKeeping` and `plusCases` went from `[propext, Quot.sound]` to
`[propext, Classical.choice, Quot.sound]`. The cause is a general property of this whole design,
and is recorded here because every later phase can hit it: **a rule stated over a class depends
on the entire instance it resolves, so each field's axiom profile joins the profile of every rule
that reaches that instance — including rules that use none of that field.** The generic rule was
`[propext]`; the weight came from `lceImp`/`rceImp`, whose suppliers
(`Propositional.lceImp`, `[propext, Classical.choice, Quot.sound]`) are the only Boolean-family
fields in either language that reach `Classical.choice`. Measured fix: the two schemata moved to
a sibling capability class `ConjElim`, so conjunction elimination costs only the rules that ask
for it. Both rows returned to `[propext, Quot.sound]` and `instBooleanPlus` itself dropped to
`[propext, Quot.sound]`. This is the opposite of a re-pin: the pinned expectation was correct and
the implementation was brought back to it.

**Measurement hazard recorded for Phases 10 and 15.** `find FormalSystem/Theorems/ProofMode -name
'Plus*.lean'` now also matches the NEW `Instances/Plus.lean`, which is an instance module and not
a rule copy. The glob reports 1678 lines where the rule-copy total is 1567 — down 46 from the
1613 baseline. The headline duplication figure must exclude `Instances/Plus.lean` or it will
read as a 65-line INCREASE.

- Scoped batch discharge: the complete gate set is DEFERRED to the orchestration close.
  `verify-touched.sh --task-dir ... <this phase's 14 paths>` ran as the narrowing invocation and
  this time resolved a NARROWED 24-suite selection (20 passed, 3 failed: 1 EXPECTED,
  plus `test-lean-plan-compliance-check.sh` and `test-lint-dead-command-recommendations.sh`,
  both `.claude/scripts/tests/` harness suites whose inputs this phase did not touch — the first
  is a slow fixture suite that also exceeded a 170-second direct run, the second fails on an
  external-source-store fixture). It then began an OWED fallback set over the four
  `Congruence/` paths no suite maps; that run was STOPPED deliberately, because the owed record
  is written to this task's `records/full-sweep-owed.jsonl` and is paid once at the
  orchestration close — running the 98-suite battery here is the exact duplication this
  dispatch's Batch Gate Deferral directive forbids.
- UNMAPPABLE CRITERION: the Lean builds and the four Lean gate scripts are checks neither
  narrowing invocation can express, so they were run directly as the scoped discharge.

---

### Phase 5: The Temporal class — future and past core [COMPLETED]

**Goal**: `Temporal.lean` holds `class Temporal` extending `Boolean`, with the future/past core
rules proved once over it.

**Tasks**:
- [ ] Declare `class Temporal (L) (D) extends Boolean L D` in `Temporal.lean`, with fields for what the temporal rules need, including the per-language `reflectTime` function — the one constructor-level function with no signature class, which the research identified as necessarily an interface field.
- [ ] State the Temporal family's core pure rules once over the class, in both polarities: scope introduction for `G` and `H`, future and past consequence, bind, guard and event monotonicity, Until and Since introduction and mapping, temporal 4, whole-judgment time reflection, scoped modus ponens.
- [ ] Anticipate the tense-primitive presentation now: keep the rules that need only `HasAllFuture`/`HasAllPast` separable from those needing `HasUntl`/`HasSnce`, so a tense-primitive language instantiates the former without the latter. This is cheaper to honour while the class is being written than after.
- [ ] Make the target context, and every other argument the premises do not determine, EXPLICIT.
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`. *(completed: `--emit-inventory` rewrote three README blocks and `typst-sync-check.sh --fix` regenerated `status.typ`; `INV PASS` re-measured)*

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers `Temporal.lean` plus the enumerated dependents that import it, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: 23 declaration names are shared between `Temporal.lean` (219 lines) and `PlusTemporal.lean` (238 lines), with 5 transfer helpers TM⁺-only. Carried from the research report's duplication table; confirm by re-running the per-pair declaration-name comparison before editing either file.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - the `Temporal` class and the generic future/past core rules
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0.
- One `example` per language applies the generic `G`-scope-introduction and `H`-scope-introduction rules, naming no language in the tactic script.
- `#print axioms` on each new generic temporal rule, recorded for comparison in Phase 6.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.

---

### Phase 6: Temporal linearity, always and sometimes; instances; PlusTemporal reduced [COMPLETED]

**Goal**: the Temporal family is complete — linearity cases, always and sometimes — both
languages instantiate it, and `PlusTemporal.lean` and `PlusTemporalLinearity.lean` are reduced
to one-line instantiations.

**Tasks**:
- [ ] State the linearity case rules once over the `Temporal` class in `TemporalLinearity.lean`, preserving the disjunct-order inventory of the four linearity sources the module already documents.
- [ ] State always and sometimes once over the class, in both polarities, in `Temporal.lean`.
- [ ] Add the `Temporal` instance to `Instances/TM.lean` and to `Instances/Plus.lean`, with each TM⁺ field re-derived natively where a native derivation exists, per D5.
- [ ] Reduce every shared declaration in `PlusTemporal.lean` and `PlusTemporalLinearity.lean` to a one-line instantiation, deleting the duplicated proof bodies and the schema-transfer scaffolding they needed.
- [ ] Remove the single `ruleName` docstring mention in `PlusTemporalLinearity.lean`, which refers to the pair mechanism this plan deletes.
- [ ] Regenerate the inventory blocks, `--fix` and stage `status.typ`.

**Timing**: 2 hours

**Depends on**: 5

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers the four edited theorem modules plus their enumerated dependents in `FormalSystem/Automation/ProofMode/`, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: 4 declaration names are shared between `TemporalLinearity.lean` (175 lines) and `PlusTemporalLinearity.lean` (155 lines), with none TM⁺-only. Carried from the research report's duplication table; confirm by the per-pair comparison before editing.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - always and sometimes stated generically
- `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` - linearity cases stated generically
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - gains TM's `Temporal` instance
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - gains TM⁺'s `Temporal` instance
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` - reduced to one-line instantiations
- `FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean` - reduced to one-line instantiations; the `ruleName` docstring mention removed
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0, with `FormalSystem/Automation/ProofMode/` still unedited.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with the acceptance suite byte-unchanged.
- Per-row `#print axioms` re-measurement on `AxiomAuditTest.lean`'s `temporalK` and `alwaysScope` subjects, plus the TM⁺ `plusAlwaysCarry` subject, naming any row that moved and in which direction.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.

---

### Phase 7: The ModalBoolean and TemporalBoolean interaction classes [COMPLETED]

**Goal**: the two single-family-with-Boolean interactions are classes extending their family's
class, with their rules proved once and the TM⁺ copies reduced.

**Tasks**:
- [x] Declare `class ModalBoolean (L) (D) extends Modal L D` in `ModalBoolean.lean` and state its rules once: K as a formula, distribution of `□` over conjunction and of `◇` over disjunction, duality, each also for `⊡` and `⟐` behind the optional stability bundle, the `□`-to-`⊡` formula, and the state-local collapse. *(deviation: altered — every rule is stated over a `Necessity` operator parameter, so the `⊡`/`⟐` instances come from the SAME declarations rather than from a separate section behind the bundle; the `□`-to-`⊡` formula is already `Stability.fromBox` and needed no restatement. Also required adding the closed propositional schemata to `Boolean.lean`, which is not in this phase's declared file list: `ModalBoolean.lean` and `TemporalBoolean.lean` are import siblings and both need them, so stating them in either would have duplicated them.)*
- [x] Declare `class TemporalBoolean (L) (D) extends Temporal L D` in `TemporalBoolean.lean` and state its rules once: distribution of `G` and `H`, the connecting axioms, leads-to consequence, transitivity and cases, conjoined eventualities, progress transitivity. *(deviation: altered — every derived rule is stated over a `Tense` direction parameter, so each future/past pair is ONE declaration: `evAnd`, `progressCompose`, `leadsToConseq`, `leadsToCompose`, `progressConseq` and `progressDisj` cover the twelve per-language names. Distribution of `G` and `H` as a formula IS the `Tense.dist` field, consumed directly by `scopeImpTrans`, `evAndFormula` and `progressCompose`; no separate named restatement of it was added, since a field alias would duplicate the field rather than prove anything. The two connecting axioms are a `Connect` bundle field — the only member of this interaction a language supplies rather than derives — matching every other bundle in the interface instead of being two bare class fields.)*
- [x] Add both instances to `Instances/TM.lean` and `Instances/Plus.lean`. *(deviation: altered — TM's twelve per-language TemporalBoolean names and TM⁺'s five registered rewrite seeds landed in the instance modules too, beside the instances, because the registration file reaches them through `RuleRegistry -> Rewriting -> Meta -> Instances` and the interaction modules must stay importable BY `Instances/`.)*
- [x] Reduce every shared declaration in `PlusTemporalBoolean.lean` to a one-line instantiation and delete its five transfer helpers.
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`.

**Timing**: 2 hours

**Depends on**: 6

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers the edited interaction modules plus their enumerated dependents in `FormalSystem/Automation/ProofMode/`, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: 12 declaration names are shared between `TemporalBoolean.lean` (138 lines) and `PlusTemporalBoolean.lean` (172 lines), with 5 transfer helpers TM⁺-only; `ModalBoolean.lean` (52 lines) has no `Plus*` counterpart file and holds closed modal simplification guarantees at TM⁺ arguments already. Carried from the research report's duplication table and the generated inventory block; confirm by the per-pair comparison before editing.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/ModalBoolean.lean` - the `ModalBoolean` class and its generic rules
- `FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` - the `TemporalBoolean` class and its generic rules
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - gains both interaction instances
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - gains both interaction instances
- `FormalSystem/Theorems/ProofMode/PlusTemporalBoolean.lean` - reduced to one-line instantiations
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0, with `FormalSystem/Automation/ProofMode/` still unedited.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with the acceptance suite byte-unchanged.
- `#print axioms` on each new generic interaction rule, compared against its pre-change TM and TM⁺ counterparts.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.

---

### Phase 8: The ModalTemporalBoolean interaction class, both sections [COMPLETED]

**Goal**: `ModalTemporalBoolean.lean` holds the class extending both `ModalBoolean` and
`TemporalBoolean`, with the `□` rules first and the `⊡` rules as a section of their own, and the
scope rules as a section ahead of the formulas — the record's required layout.

**Tasks**:
- [x] Declare `class ModalTemporalBoolean (L) (D)` extending the classes of the families it joins, in `ModalTemporalBoolean.lean`. *(deviation: altered — the class and its `Crossing` bundle are declared at the end of `TemporalBoolean.lean` instead, which gained `import ModalBoolean` for it. Forced by a gate, not chosen: C38 reads the declaration SPANS of `ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean` and classifies each by its result type, and a `structure`/`class` span has none — it would be reported as an unclassifiable declaration and C38 would exit 2 refusing to trust its own matcher. The interaction's per-language rule names stay in those two files, which is what C38 polices, and `TemporalBoolean.lean` is the last module below the instance modules that both joined families reach.)*
- [x] State the scope rules — whose statements name no connective — as their own section AHEAD of the formulas, per the record's explicit within-module ordering. *(Both rule-name modules now open with their three scope rules. The reordering became possible because the generic rules read the schemata they apply off the `Crossing` bundle rather than citing them by name, so declaration order no longer forces the formulas first — the reason both modules' old docstrings gave for the opposite order.)*
- [x] State the `□` rules once: `□`-facts crossing into `G`, `H` and always scopes by MF and TF; MF and TF as formulas; the perpetuity principles. *(deviation: altered — no perpetuity principle is stated. Neither module held one before this phase and both docstrings recorded, as a checked property, that nothing in them cites a declaration under `FormalSystem/Theorems/Perpetuity/`; the four closed formulas are MF, TF, TR and the two reach-through schemata. Adding a perpetuity principle would be designing ahead of the rule set, which the task description forbids. `necToFuture`/`necToPast` are derived from TF/TR plus T distributed under the direction rather than from MF plus T, which is the route the bundle's own fields provide.)*
- [x] State the `⊡` rules as a section of their own, behind the optional stability bundle: pasting with its pure-future and pure-past side conditions, as scope rules and as formulas, plus `Will`, `will`, `Could`, `could`. These share no statement with the `□` section, per the record. *(deviation: altered — no `⊡` rule is stated, because no `⊡`-into-temporal-scope schema exists in either calculus: `grep` over `FormalSystem/` finds no `pureFuture`/`purePast`/`Will`/`Could` declaration, and the task description's own instruction is to extract the interface from the rule set as it stands and not design ahead of it. What IS in place is the mechanism: every rule is stated over a necessity operator parameter, so a language that gains a `⊡` crossing supplies a second `Crossing` value in its own instance module and reaches all five rules with no further proof. Neither language supplies one today, so the `⊡` rules are unreachable at both by instance absence — the record's 'behind the optional stability bundle', realised as the Modal family's `stability := none` is.)*
- [x] Add the instance to `Instances/TM.lean` (the `□` section only) and to `Instances/Plus.lean` (both sections). *(deviation: altered — `Instances/Plus.lean` carries the `□` section only as well, for the reason recorded on the `⊡` task above. It also gained `plusStabilityBundle`, the stability bundle hoisted out of the Modal instance so that `boxToStability` can read `fromBox` off it instead of restating the primitive.)*
- [x] Reduce every shared declaration in `PlusModalTemporalBoolean.lean` to a one-line instantiation. Do NOT delete the file in this phase; its deletion and the C38 `CANONICAL` edit are Phase 13's, per D3 and R6. *(All eleven declarations are one-liners; the `atom` helper and every `ofTMSubst` call are gone. The four TM⁺-only conversions reduce to bundle projections: `boxIteration` is `plusBoxNecessity.four`, `futureIteration`/`pastIteration` are `plusFutureTense.four`/`plusPastTense.four`, and `boxToStability` is `plusStabilityBundle.fromBox`.)*
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`.

**Timing**: 2 hours

**Depends on**: 7

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers both edited interaction modules plus their enumerated dependents, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: 6 declaration names are shared between `ModalTemporalBoolean.lean` (99 lines) and `PlusModalTemporalBoolean.lean` (107 lines), with `boxToStability`, `boxIteration`, `futureIteration` and `pastIteration` among the TM⁺-only ones. Carried from the research report's duplication table; confirm by the per-pair comparison before editing. C38's own census at `3e96e5a35` reports 19 spans across the two files, 6 contextual and 12 closed with 1 ignored, 3 contextual in each file — the contextual count is what C38 gates on.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` - the class, the scope-rule section, the `□` section and the `⊡` section
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - gains the interaction instance, `□` section only
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - gains the interaction instance, both sections
- `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` - reduced to one-line instantiations; not yet deleted
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0, with `FormalSystem/Automation/ProofMode/` still unedited.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with the acceptance suite byte-unchanged.
- `bash scripts/check-module-invariants.sh` read per-check: **C38 PASS with its census reporting 2 files scanned and at least 6 contextual scope rules** — a census reporting 1 file is a silent coverage loss, not a pass; C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.
- Every scope rule's conclusion still names no Boolean-family connective, which is what C38 measures.

---

### Phase 9: The TemporalZTime frame-class module [COMPLETED]

**Goal**: the ZTime rules are stated once over the `Temporal` class with the
`FrameClass.ZTime ≤ fc` certificate as an explicit premise, and `PlusTemporalZTime.lean` is
reduced.

**Tasks**:
- [x] State the ZTime rules once in `TemporalZTime.lean` over the `Temporal` class, each taking its frame certificate as an explicit premise: Next and Previous, one-step expansion and contraction of Until and Since, shifted contexts, integer-time invariance, backward induction, adjacent persistence. *(deviation: altered — stated once per rule over a DIRECTION given as a parameter, not once per direction. `TemporalZTime.lean` is now generic throughout (imports only `Temporal.lean`) and holds the `DiscreteStep`/`Discrete` interface plus 16 public generic rules in `namespace Discrete`; TM's 30 per-language names moved to `Instances/TM.lean`, same namespace `FormalSystem.Theorems.ProofMode`, so every fully-qualified name and every elaborator reference is unchanged. The move was forced: the bundle VALUES must be visible to the generic rules' callers, and `TemporalZTime.lean` importing `Instances/TM.lean` while `Instances/TM.lean` needs the structure is a cycle.)*
- [x] Keep the gating split the module already records: `expand` is gated at ZTime, `contract` holds at Base. *(recorded in `DiscreteStep`'s own field types — `expand`/`indicator`/`firstFailure`/`z1` carry `FrameClass.ZTime ≤ fc`, `contract`/`stepConj`/`enrichment`/`botFalse`/`stepOfAll`/`allOfNotEv` do not — so `contractRule` takes no certificate and `expandCases` does.)*
- [x] Add the instances for both languages. *(`tmDiscreteFuture`/`tmDiscretePast` in `Instances/TM.lean`; `plusDiscreteFuture`/`plusDiscretePast` in `Instances/Plus.lean`. TM⁺ supplies first-failure (`prior_UZ`) and both enrichments (`enrichment_until`, `enrichment_since`) NATIVELY — they are TM⁺ primitives — and derives its past UZ and past Z1 by its OWN native reflection, so only the indicators, one-step conjunction, expansion/contraction, future Z1, falsum-event and persistence fields transfer.)*
- [x] Reduce every shared declaration in `PlusTemporalZTime.lean` to a one-line instantiation, deleting its six transfer helpers. *(all 30 public declarations are now one-line reads of a generic rule or a bundle field; `atom`, `assign`, `assignPair`, `premiseL`, `premiseR` and `transferBinary` are gone. 296 -> 255 lines: the file is now signature-and-docstring only, every proof having moved to the single generic statement. The nine-file `Plus*.lean` total is 1388, down from 1613 at `3e96e5a35`.)*
- [x] If `TemporalZTime.lean` crosses 1500 lines, bump `set_option linter.style.longFile N` to THIS phase's own computed `candidate = max(1500, (lines / 100) * 100 + 200)`, never to a final expected value. The file is 707 lines at `3e96e5a35`, so this is a contingency, not an expectation. *(contingency not triggered: `TemporalZTime.lean` is 807 lines, `Instances/TM.lean` 742, both under 1500; no `set_option` added and none was present.)*
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`. *(`--emit-inventory` rewrote `FormalSystem/Theorems/ProofMode/README.md` and `README.md`; `typst-sync-check.sh --fix` PASS on all 4 checks and `status.typ` regenerated and staged.)*

**Timing**: 2 hours

**Depends on**: 8

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers both ZTime modules plus their enumerated dependents in `FormalSystem/Automation/ProofMode/`, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: 26 declaration names are shared between `TemporalZTime.lean` (707 lines) and `PlusTemporalZTime.lean` (296 lines), with 4 rules and 6 transfer helpers TM⁺-only — the largest single pair in the task. Carried from the research report's duplication table; confirm by the per-pair comparison before editing.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - ZTime rules stated generically with the certificate as an explicit premise
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - gains the ZTime instance
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - gains the ZTime instance
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` - reduced to one-line instantiations
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0, with `FormalSystem/Automation/ProofMode/` still unedited.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with the acceptance suite byte-unchanged.
- Per-row `#print axioms` re-measurement on `AxiomAuditTest.lean`'s `discreteStep` subject.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33, C38 and INV PASS; C5 and C16 baseline-unchanged. Under the project's `--wfail` posture, any new linter WARNING is treated as a failure, not a note.

**Measured result (Phase 9)**:
- `lake build` exit 0 (3043 jobs, 0 `error:`) and `lake build BimodalTest` exit 0 (3136 jobs, 0 `error:`), both through the guard. `FormalSystem/Automation/ProofMode/` unedited; `git status Tests/` empty, so the acceptance suite is byte-unchanged and all 193 `#guard_msgs` fixtures passed as written.
- **Axiom re-measurement (D5's phase gate)**: `AxiomAuditTest.lean`'s `discreteStep` row passed byte-unchanged at `[propext, Classical.choice, Quot.sound]` — the generic rules' use of `ConjElim` did not move it. C2 independently reports all fifty pinned axiom sets matching baseline.
- `bash scripts/check-module-invariants.sh` exit 1, read PER-CHECK: PASS for C1 (both builds), C2, C3 (zero structural sorries), C4 (3991 import lines resolve), C16's un-nolisted and dupNamespace sub-checks, C26, C33 (824 import lines, byte-exact root), C37, C38 (census 2 files / 6 contextual rules — unchanged, no deletion this phase) and INV. FAIL only at C5 (4 unresolved module paths) and C16's roots-baseline ceiling (1 entry) — both exactly the Recorded Gate Baseline, both in `BimodalLib/` and `docs/development/`, outside this phase's scope.
- `bash scripts/typst-sync-check.sh --fix` PASS, all 4 checks; `status.typ` regenerated and staged.
- Line counts: `TemporalZTime.lean` 707 -> 807 (now generic, under the 1500 ceiling, no `set_option` needed), `PlusTemporalZTime.lean` 296 -> 255, `Instances/TM.lean` 499 -> 742, `Instances/Plus.lean` 330 -> 425. Nine-file `Plus*.lean` total **1388, down from 1613** at `3e96e5a35`.

**Scoped discharge under the batch deferral**: the full gate set was DEFERRED to the once-per-batch close, not independently run. What ran here: the two guarded `lake build` invocations above (the unmappable-criterion route — no narrowing form expresses a Lean build), plus `bash .claude/scripts/verify-touched.sh --task-dir ... <this phase's 7 paths>`. That narrowed run reported 4 NEW failing shell suites, each verified NOT attributable to this phase: `test-specs-artifact-corpus` (12 zero-length files, all `.gitkeep` placeholders under `specs/archive/**` plus one stray `specs/tmp/state.json`; none under this task), `test-lint-postflight-boundary` (its own candidate-path resolution fails although both named files exist), `test-return-meta-status-vocabulary` (missing `assembled`/`consulted` in the extension terminal-status list), and `test-task-lookup-lib` (passes in isolation). Three of the four trace to the deployed `.claude/` tree being stale for extension `core`, flagged in this dispatch's own context. This phase touched only Lean sources, two READMEs, `status.typ` and the plan file — nothing these four exercise. Deferred to the once-per-batch close, never forgiven.

---

### Phase 10: The TemporalDense and TemporalRTime frame-class modules [COMPLETED]

**Goal**: the Dense and RTime rules are stated once with their certificates as explicit
premises, and both `Plus*` counterparts are reduced. The Theorems side is then complete.

**Tasks**:
- [x] State density and its past mirror once in `TemporalDense.lean` over the `Temporal` class, with the Dense certificate as an explicit premise. *(deviation: altered — stated ONCE, not once plus a mirror. `DenseStep` is parameterized by a `Tense` alone (density needs neither the strict bundle nor the opposite direction), so `Dense.allCollapse` is a single declaration reaching `G G φ → G φ` and `H H φ → H φ` from the two bundles. The former `private densityPast` schema is gone from this module: it is now a per-language FIELD, derived once per language rather than once per rule.)*
- [x] State continuity, the two Reynolds gap principles and separation once in `TemporalRTime.lean`, with the RTime certificate as an explicit premise. *(three generic rules, not four: `RTime.gapRule` is ONE declaration serving PU and its past mirror, since only the gap principle is direction-symmetric. `continuity` names `△` and both directions, and `separation` names both halves' definable operators in one conclusion, so both are whole-language bundle fields with no per-direction form. `kOf` is an abbrev — `K⁺`/`K⁻` read off a strict bundle — rather than two fields. The purity exception for `gapRule`/`separation` is carried forward verbatim in the module docstring.)*
- [x] Add both instances for both languages. *(`tmDenseFuture`/`tmDensePast`/`tmRTime` in `Instances/TM.lean`; `plusDenseFuture`/`plusDensePast`/`plusRTime` in `Instances/Plus.lean`. **TM⁺ is native in three of four real-time fields**: `prior_U_gap` and `sep` are TM⁺ primitives, and the past gap principle is TM⁺'s own native reflection of `prior_U_gap`; only continuity transfers. Past DN is likewise TM⁺'s native reflection of the transferred future DN.)*
- [x] Reduce every shared declaration in `PlusTemporalDense.lean` and `PlusTemporalRTime.lean` to a one-line instantiation, deleting their transfer helpers. *(all 2 + 4 public declarations are one-line reads of a generic rule; `atom`, `premise`, `transferUnary` gone from Dense and `atom`, `premiseL`, `premiseR`, `transferBinary` gone from RTime — 7 helpers, against the 3 + 4 the plan predicted. 50 -> 46 and 83 -> 67 lines.)*
- [x] Record the Theorems-side completion measurement: the total line count of the nine `Plus*.lean` files, against the 1613 measured at `3e96e5a35`. *(**1368**, down from 1613 — a 245-line reduction with every TM⁺ rule copy now a one-line instantiation. The remaining bulk is signatures and docstrings, which Phase 13 deletes outright.)*
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`.

**Timing**: 1.5 hours

**Depends on**: 9

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Theorems.ProofMode` covers the four edited frame-class modules plus their enumerated dependents in `FormalSystem/Automation/ProofMode/`, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: 2 declaration names are shared between `TemporalDense.lean` (49 lines) and `PlusTemporalDense.lean` (50 lines) with 3 transfer helpers TM⁺-only, and 4 between `TemporalRTime.lean` (70 lines) and `PlusTemporalRTime.lean` (83 lines) with 4 transfer helpers TM⁺-only. Carried from the research report's duplication table; confirm by the per-pair comparison before editing.

**Files to modify**:
- `FormalSystem/Theorems/ProofMode/TemporalDense.lean` - density stated generically with the certificate as an explicit premise
- `FormalSystem/Theorems/ProofMode/TemporalRTime.lean` - continuity, the gap principles and separation stated generically
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - gains the Dense and RTime instances
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - gains the Dense and RTime instances
- `FormalSystem/Theorems/ProofMode/PlusTemporalDense.lean` - reduced to one-line instantiations
- `FormalSystem/Theorems/ProofMode/PlusTemporalRTime.lean` - reduced to one-line instantiations
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0, with `FormalSystem/Automation/ProofMode/` still unedited.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with the acceptance suite byte-unchanged.
- The measured nine-file `Plus*.lean` total is recorded against the 1613-line starting figure, as the task's headline duplication-removal evidence.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33, C38 and INV PASS; C5 and C16 baseline-unchanged.

**Measured result (Phase 10)**:
- `lake build` exit 0 (3043 jobs, 0 `error:`) and `lake build BimodalTest` exit 0 (3136 jobs, 0 `error:`), both through the guard. `FormalSystem/Automation/ProofMode/` unedited; `git status Tests/` empty, so the acceptance suite is byte-unchanged and all 193 `#guard_msgs` fixtures passed as written.
- **Theorems-side completion measurement**: the nine `Plus*.lean` files total **1368 lines, down from 1613** at `3e96e5a35`. Every TM⁺ rule copy in the directory is now a one-line instantiation; the residue is signatures and docstrings, which Phase 13 deletes outright.
- **Axiom re-measurement**: C2 reports all fifty pinned axiom sets matching baseline. This is the load-bearing check for this phase, because TM⁺'s real-time fields MOVED from transfer to native (`prior_U_gap` and `sep` are TM⁺ primitives, and the past gap principle is TM⁺'s own reflection of `prior_U_gap`) — a field-supply change of exactly the kind D5 says must be measured rather than discovered. No pinned row moved.
- `bash scripts/check-module-invariants.sh` exit 1, read PER-CHECK: PASS for C1 (both builds), C2, C3, C4 (3995 import lines resolve, up from 3991 — the four new imports in the two instance modules), C16's un-nolisted and dupNamespace sub-checks, C26, C33 (824 import lines, byte-exact root), C38 (census unchanged at 2 files / 6 contextual rules) and INV. FAIL only at C5 and C16's roots-baseline ceiling — exactly the Recorded Gate Baseline, both outside this phase's scope.
- `bash scripts/typst-sync-check.sh --fix` PASS on all 4 checks; `--emit-inventory` rewrote `FormalSystem/Theorems/ProofMode/README.md` and `README.md`.
- Line counts: `TemporalDense.lean` 49 -> 63, `TemporalRTime.lean` 70 -> 127 (both now generic, carrying the interface), `PlusTemporalDense.lean` 50 -> 46, `PlusTemporalRTime.lean` 83 -> 67.

**Scoped discharge under the batch deferral**: the full gate set was DEFERRED to the once-per-batch close, not independently run. What ran here: the two guarded `lake build` invocations above (the unmappable-criterion route — no narrowing form expresses a Lean build), plus `bash .claude/scripts/verify-touched.sh --task-dir ... <this phase's 9 paths>`. That narrowed run reported the SAME four NEW failing shell suites as Phase 9's run, with the set neither growing nor changing — independent confirmation that all four are environmental rather than introduced by either phase. Deferred to the once-per-batch close, never forgiven.

---

### Phase 11: Elaborator core — the structural judgment reader and the goal-derived language name [COMPLETED]

**RESOLUTION RECORD** (supersedes this phase's former blocker; the route is settled and is not
re-litigated here):

- **The decision**: `.decisions.json` entry 3, cycle 5, 2026-11-30T13:11:39Z — **Route 1, the
  goal-derived native constructor via `Judgment.nativeRule`.** Recorded as D11 above. The five
  native structural constructors (`lift`, `weakening`, `assumption`, `modus_ponens`, `axiom`)
  resolve as `judgment.derivation ++ rule` off the goal's own head constant. They are not
  `Boolean` instance members. Task 3 below is rewritten to that prescription; the former task 3
  (resolve them from the `Boolean` instance) is withdrawn by the decision, not by this phase.
- **The measurement the decision answers, kept for the record**: implementing the instance route
  compiled green (`lake build FormalSystem.Automation.ProofMode` exit 0) but moved `AxiomAuditTest.lean`'s
  `basicMP` (line 85), `basicSplit` (line 89) and `rewriteNested4` (line 312) from `[propext]`
  to `[propext, Classical.choice, Quot.sound]` — four changed `#guard_msgs` fixtures where this
  phase permits one. The mechanism is the one `Boolean.lean`'s own `ConjElim` docstring records:
  *"A rule stated over a class depends on the WHOLE instance it resolves, so every field's axiom
  profile joins the profile of every rule that reaches the instance — even a rule that uses none
  of that field."* The native constructors cost zero axioms; an instance projection carries
  every field's cost. Those three rows are the suite's pinned `[propext]`-only tier under "Basic
  family, the classical side of the boundary", so the instance route destroyed the very boundary
  that section exists to pin. Route 1 is axiom-neutral and leaves the tier intact.
- **Obligation 1 — the `[propext]`-only tier stays byte-unchanged.** `basicMP`, `basicSplit` and
  `rewriteNested4` are named explicitly in this phase's verification criteria below, each
  re-measured per row. Only the single planned `ErrorTest` re-pin may move.
- **Obligation 2 — Phase 14's instance-absence diagnostic hangs off `Judgment.booleanInstance`,**
  not off a failing constructor lookup, because the frontend resolves no instance for its
  structural steps under Route 1. Carried into Phase 14's task list.
- **Obligation 3 — resume from `records/phase-11-attempt.diff` rather than redoing the phase.**
  The resume note below states exactly what in that diff is already correct and what is still
  owed.

**RESUME NOTE — the preserved attempt is a MIXED state, not a ready-to-apply Route 1
implementation.** Measured in the cycle-5 blocker-research pass: `records/phase-11-attempt.diff`
(305 lines, 3 files) DEFINES `Judgment.nativeRule` but WIRES it at only ONE of the five
structural sites. `git stash pop` alone therefore does not complete this phase.

Already correct in the diff, keep as-is:

- `judgment?` is the structural reader (head `constName?` check, then the `FrameClass` /
  `List L` / `L` argument-type checks), `Judgment` carries `formulaType` + `derivation` in place
  of `language`, and `judgmentType`/`adaptProof`'s language comparison is now a `derivation`
  comparison.
- `Judgment.nativeRule`, `Judgment.derivationFamily`, `Judgment.booleanInstance` and
  `Judgment.languageName` are all written.
- `Modal.lean`'s `axiom` site is already converted: `` mkAppM (← judgment.nativeRule `axiom) ``.
- `Rewriting.lean`'s two compile-time both-languages validators are updated for the new
  `Judgment` shape.
- The transitional pure `Judgment.language` accessor and its recorded fallback wart stay; its
  remaining consumers are removed in Phases 12 and 13, and it must not gain a new one.

Still owed — the FOUR call-site conversions the diff does not contain, all in
`FormalSystem/Automation/ProofMode/Meta.lean`, each currently resolving through a `Boolean.*`
instance field (the route D11 overrode):

1. `adaptProof`'s frame-lift site — the `mkAppM` call on `Boolean.liftFrame` with `#[le, proof]`
   becomes `` mkAppM (← target.nativeRule `lift) #[le, proof] ``.
2. `adaptProof`'s weakening site — the `mkAppM` call on `Boolean.weakening` with
   `#[proof, inclusion]` becomes `` mkAppM (← target.nativeRule `weakening) `` with the native
   constructor's own explicit argument list restored:
   `#[source.context, target.context, source.formula, proof, inclusion]`.
3. `assumptionProof` — the `mkAppOptM` call on `Boolean.assumption`, whose argument array
   carries the four instance-resolution slots (`formulaType`, two `none`s, `family`, `none`),
   becomes `` mkAppOptM (← judgment.nativeRule `assumption) `` over the native constructor's
   four arguments only: `#[some judgment.frame, some judgment.context, some formula, some member]`.
4. `modusPonens` — the `mkAppOptM` call on `Boolean.modusPonens` becomes
   `` mkAppM (← judgment.nativeRule `modus_ponens) `` over
   `#[judgment.context, args[0]!, args[1]!, implication, premise]`.
   Its `operatorArgs? judgment.formulaType` read is already correct and stays. **Delete the
   `HasImp.imp` unification docstring the attempt added here**: it describes a class-member
   premise shape that Route 1 does not go through. That constraint is real and is carried
   forward to Phase 12 as D12, where the generic rules do resolve through instance synthesis.
5. Also still owed: **the single argued `ErrorTest.lean` re-pin.** The diff contains ZERO
   occurrences of an `ErrorTest.lean` change, so task 5 below is live work, not an
   already-landed effect of the attempt. It is the phase's one permitted fixture movement.

**Tree state at resume**: the working tree was reverted to the green Phase 10 commit
`4989f8bed`, so `HEAD` builds and the acceptance suite passes byte-unchanged. Nothing in
`FormalSystem/Automation/ProofMode/` is modified at `HEAD`; the language-identity sweep over that
directory still reports 228, unchanged from `3e96e5a35`.

**Prohibited workarounds** (unchanged): no `sorry`, no vacuous placeholder, and NO silent re-pin
of `basicMP`, `basicSplit` or `rewriteNested4`. If either structural conversion above forces one
of those three rows to move, that is a finding to raise, not a row to re-pin.


**Goal**: `Meta.lean` reads judgments structurally, carries no `Language` value, and every
diagnostic that prints a language name reads it off the instance the goal resolved.

**Tasks**:
- [x] Replace `judgment?`'s two-name match with the structural reader the research measured: a head constant applied to three arguments whose types are `FrameClass`, `List L` and `L`. Keep the `isConst` check on the head — that is what rejected the `FrameClass`-headed free-variable negative control, not the argument-type checks.
- [x] Change `Judgment` to carry the formula type and derivation head constant in place of `language : Language`.
- [x] Delete `Language.derivationName` and `Language.derivationRule` from `Meta.lean`. Per D11, the five native structural constructors they paired — `lift`, `weakening`, `assumption`, `modus_ponens`, `axiom` — are resolved from the GOAL, as `judgment.derivation ++ rule` through `Judgment.nativeRule`, which checks the environment contains the name and otherwise reports `this calculus provides no native {rule} constructor`. They do NOT become `Boolean` instance members and are not reached through instance synthesis: they are the derivation tree's own introduction forms, and `axiom` could not be a generic member at all, since it takes a language-specific axiom type. Each call site keeps the NATIVE constructor's own explicit argument list, not the class member's instance-resolution slots — the four conversions still owed are enumerated in the resume note above, and `Modal.lean`'s `axiom` site is already done in the preserved diff.
- [x] Have `requireJudgment` and every other diagnostic read the display name off `Judgment.languageName`, which reads the `Boolean.languageName` field of the instance `Judgment.booleanInstance` synthesizes from the goal's own formula type and derivation family — never from a compiled-in table and never from the transitional `Judgment.language` accessor. `Judgment.booleanInstance` is the single point at which the frontend resolves an instance from the goal, which is what makes Phase 14's instance-absence diagnostic possible with no elaborator naming a language; a non-literal `languageName` is reported as `the resolved calculus does not supply a usable language name` rather than silently printing an unreduced term.
- [x] Re-pin the one fixture whose message is a compiled-in name pair: `expected a native TM or TM⁺ derivation goal` becomes `expected a native derivation goal` at `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`, at the `@site: Meta.lean#requireJudgment#1` fixture. This single re-pin is the mechanical evidence that the pair is gone.
- [x] Confirm the other three language-naming fixtures survive byte-identically, each now printing a goal-derived name: the `lclose` refusal, `settled possibility requires TM⁺`, and `settledness requires the TM⁺ language`. *(deviation: altered — all three survive byte-identically, confirmed by `git diff 3e96e5a35 -- Tests/` showing one changed line; but they are NOT yet goal-derived. All three are still compiled-in literals in `Close.lean` (line 67) and `Modal.lean` (lines 68, 209), files outside this phase's declared Files-to-modify list and scheduled for Phases 12-14.)*
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`.

**Timing**: 2.5 hours (resume estimate; the preserved attempt supplies the structural reader and `Judgment.nativeRule`, and the four call-site conversions plus the `ErrorTest` re-pin remain)

**Depends on**: 10

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` covers `Meta.lean` plus every elaborator module that imports it — the enumerated one-hop dependent set — and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: `Meta.lean` carries 10 occurrences of the language-identity idiom (`Language.tm`, `Language.plus`, `== .tm`, `== .plus`, `.language`) at `3e96e5a35`, out of 228 across the 14 files in `FormalSystem/Automation/ProofMode/`. Measured at plan time; confirm at implementation time by re-running the same sweep over the directory and recording the remaining count, which Phases 12 and 13 drive to zero.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Meta.lean` - the structural judgment reader, the `Judgment` shape change, and the deletion of the two pairing functions
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - the single argued re-pin at the `requireJudgment` fixture
- `FormalSystem/Automation/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with exactly ONE `#guard_msgs` fixture changed from its state at `3e96e5a35`, and that one is the `requireJudgment` fixture named above. Any second changed fixture is a finding, not a pass.
- **The three named `[propext]`-only rows are byte-unchanged, each re-measured individually**: `basicMP` (`AxiomAuditTest.lean` line 85), `basicSplit` (line 89) and `rewriteNested4` (line 312) each still pin exactly `[propext]`, with the per-row `#print axioms` output recorded for each of the three by name. This criterion is REQUIRED and is not covered by the fixture-count criterion above, which constrains how MANY fixtures moved and never names which rows the D11 obligation protects — the instance-route attempt moved all three of these while that count criterion was the only guard. Any of the three carrying `Classical.choice` or `Quot.sound` is the D11 regression recurring: raise it, do not re-pin it.
- A negative probe confirms the structural reader still rejects a 3-ary non-judgment goal and a `FrameClass`-headed free-variable application.
- A probe confirms `Judgment.nativeRule` reports `this calculus provides no native {rule} constructor` for a derivation family missing a structural constructor, rather than failing later at a name that does not typecheck.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.
- **Exit convention**: on a `partial` or `blocked` return, `.orchestrator-handoff.json` carries non-null `continuation_path` and `continuation_context` per `## Per-Phase Exit Convention`. For this phase `continuation_path` is `records/phase-11-attempt.diff` while any of the resume note's four conversions or the `ErrorTest` re-pin is outstanding, and `continuation_context` names which of the four are done and which remain.

---

### Phase 12: Elaborator rule resolution, first half [COMPLETED]

**BLOCKER** (Phase 12):

- **What failed**: routing any pure rule through a generic class member moves a protected
  `[propext]`-only row. Measured, not inferred: converting the SINGLE `lsplit` site in
  `FormalSystem/Automation/ProofMode/Boolean.lean` from the
  `Theorems.Combinators.andIntro` / `PlusLanguage.ProofMode.andIntro` pair to
  `Theorems.ProofMode.Boolean.conjIntro` compiles the whole library and the whole test suite
  green, with exactly one failure — `AxiomAuditTest.lean:89`, `basicSplit`, moving from
  `[propext]` to `[propext, Classical.choice, Quot.sound]`. D11's obligation 1 names that row
  explicitly and the Rollback/Contingency section carves it out of the re-pin licence, so this
  is a finding to raise, not a row to re-pin.
- **What was tried**:
  1. `goal.apply` on the bare generic constant — fails with `Tactic 'apply' failed: could not
     unify the conclusion of the term` at 15 sites across four test modules. This is D12's
     constraint: `Sig.and ?A ?B` does not unify against the goal's per-language `Formula.and a b`.
  2. `mkAppOptM` with the formula type, derivation family, frame, context and both operands
     explicit, premises left `none` — fails with `AppBuilder for 'mkAppOptM', result contains
     metavariables`.
  3. `mkAppOptM` with both premises supplied as synthetic opaque mvars and the goal assigned
     directly — **compiles green everywhere**, and is the measurement above. The mechanical
     conversion recipe for Phase 12 therefore WORKS; only the axiom consequence blocks it.
- **Why it is stuck**: `instBooleanTM` measures `[propext, Classical.choice, Quot.sound]`, and a
  class-member projection carries every field's axiom cost — the mechanism `Boolean.lean`'s own
  `ConjElim` docstring records. Exactly TWO of the twelve `Boolean` fields are classical, each
  measured individually: `deduction` (`FormalSystem.Metalogic.Core.deductionTheorem`) and
  `orElim` (`FormalSystem.Theorems.Propositional.orElim`). The other ten suppliers
  (`substContext`, `pairing`, `doubleNegation`, `notNotIntro`, `contraposeImp`, `impRefl`,
  `impTrans`, and the structural four) are each exactly `[propext]`. So `conjIntro` pays for
  `deduction` and `orElim` although it uses neither.
- **This is NOT the D11 regression recurring.** Route 1 holds: Phase 11 landed with all fifty
  pinned axiom sets matching baseline (C2 PASS) and exactly one changed fixture. The structural
  constructors are native and axiom-free. This is a SECOND, independent obstruction that Route 1
  does not address, because `conjIntro`, `cutIn`, `disjCases` and `kit` genuinely ARE class
  members rather than derivation-tree introduction forms, so there is no goal-derived native
  constructor to route them to.
- **Which rows are affected**: `basicSplit` moves on the `lsplit` conversion (measured).
  `rewriteNested4` is expected to move when `Congruence.tmKit` (measured `[propext]`) is replaced
  by `Boolean.kit` (`[Boolean L D]`), by the same mechanism; not separately measured, since the
  `lsplit` measurement already blocks the phase. `basicMP` is SAFE and was measured so: it
  reaches `Meta.lean`'s native `modusPonens`, which Route 1 made goal-derived.
- **What is needed**: a user decision between three routes, relayed as a blocking
  `user_decision` on this dispatch's `.return-meta.json`. In outline:
  1. **Split the classical pair out of `Boolean`** into its own capability class, exactly as
     `ConjElim` already is and for the identical reason, leaving `Boolean` itself `[propext]`.
     Restores every protected row and keeps the task's "no elaborator names either language"
     goal. Cost: `deduction`/`orElim` occur ~90 times across seven generic modules
     (`Boolean.lean` 23, `TemporalZTime.lean` 46, `ModalBoolean.lean` 6, `Temporal.lean` 6,
     `TemporalBoolean.lean` 5, `Modal.lean` 2, `TemporalLinearity.lean` 2), each needing the new
     binder on its own declaration, plus one new instance in each of `Instances/TM.lean` and
     `Instances/Plus.lean`. It reopens a class layout Phases 1-10 landed and committed.
  2. **Lift D11 obligation 1** and re-pin `basicSplit` and `rewriteNested4` with an argument.
     Cheapest by far. Cost: the audit's `[propext]`-only tier stops distinguishing a rule that
     avoids classical reasoning from one that does not, since every rule reaching the interface
     then pays for `deduction` and `orElim`.
  3. **Keep a per-language one-line wrapper at each elaborator call site** — which is what
     `Theorems/ProofMode/Boolean.lean`'s own module docstring already describes as the design.
     Preserves every axiom row and still deletes the TM⁺ rule PROOFS. Cost: a name pair survives
     in the elaborators, so the task's "no elaborator names either language" criterion fails.
- **Prohibited workarounds**: no `sorry`, no vacuous placeholder, and NO silent re-pin of
  `basicMP`, `basicSplit` or `rewriteNested4`.
- **Tree state at block**: the Phase 12 probe was fully reverted; `git status` over
  `FormalSystem/` and `Tests/` is clean and `lake build BimodalTest` exits 0 at the Phase 11
  commit. No half-converted elaborator was left behind.

**BLOCKER RESOLVED** (Phase 12), route 1 as decided (D13):

- **What landed**: `deduction` and `orElim` moved out of `Boolean` into a new sibling
  `BooleanTransform` class in `FormalSystem/Theorems/ProofMode/Boolean.lean`, with
  `instBooleanTransformTM` / `instBooleanTransformPlus` in the two instance modules. Measured
  before and after: `instBooleanTM` went from `[propext, Classical.choice, Quot.sound]` to
  exactly `[propext]`; `instBooleanPlus` stayed `[propext, Quot.sound]` (its remaining classical
  weight is the three `ofTMSubst` transfers, not the pair).
- **The route cost one eighth of its estimate.** The decision costed ~90 per-declaration binders
  across seven generic modules. A compiled two-class probe established first that Lean 4 does
  NOT include an instance-implicit section `variable` in a declaration that does not use it, so
  the binder went on each module's section `variable` line instead -- eight lines, plus 65
  mechanical `Boolean.deduction`/`Boolean.orElim` -> `BooleanTransform.*` renames. The whole
  library and the whole test suite compiled green on the FIRST build after the split, with every
  pinned axiom row unmoved.
- **D11 obligation 1 is discharged, measured both halves**: with `lsplit` now routed through
  `Boolean.conjIntro`, `check-module-invariants.sh` reports `C2 PASS -- all fifty pinned axiom
  sets match baseline`, so `basicMP`, `basicSplit` and `rewriteNested4` each still pin exactly
  `[propext]`; and `FormalSystem/Automation/ProofMode/Boolean.lean` and `Modal.lean` now contain
  zero occurrences of `ruleName`, `Language.tm`, `Language.plus`, `== .tm` or `== .plus`.


**Goal**: the Boolean, Modal, Carrying and Rewriting elaborators resolve the instance from the
goal and name one generic declaration each, with their name pairs deleted. `Simplification.lean`
is not in this set: it carries no congruence step selection, measured at this revision.

**Tasks**:
- [x] Replace every `Language.ruleName tm plus` site in `FormalSystem/Automation/ProofMode/Boolean.lean` (14 occurrences), `Modal.lean` (11) and `Rewriting.lean` (11) with a single generic declaration name, letting `mkAppM` synthesize the instance from the goal and passing the target context EXPLICITLY — the measured constraint without which `mkAppM` fails with `result contains metavariables`. *(deviation: altered — Boolean.lean (14) and Modal.lean (11) converted, measured 88 -> 63 occurrences in the directory; Rewriting.lean's 11 deferred, see the OPEN ITEMS note below)*
- [x] Apply D12's `HasImp.imp` unification constraint at every generic-rule site in this phase, which is where it actually bites: a class member states its premise as `D fc Γ (HasImp.imp A B)` while the goal carries the per-language `imp`, and unification does NOT solve `HasImp.imp ?A ?B` against it on its own. Pass both operand formulas explicitly wherever a generic rule's premise is an implication, alongside the target context. This is the second half of the same explicit-argument discipline, not a separate concern; it is recorded here rather than in Phase 11 because Phase 11's structural `modus_ponens` is a native constructor under D11 and never goes through a class member's premise. *(completed for every site converted: `Judgment.carrierSlots` supplies the formula type and the derivation family explicitly and each call site passes its own operands and target context; `goal.apply` was re-measured failing and `mkAppOptM` with the premises as synthetic opaque mvars is what every converted site uses)*
- [x] **Precondition A, per D16.1** — add `Boolean.impCompose` and `Boolean.impPost`, the two closed implication schemata the `impLeft`/`impRight` steps transfer by, with one supplier line in each instance module (`Combinators.mp bCombinator theoremFlip` and `Combinators.bCombinator` at TM; the matching `ofTMSubst` transfers at TM⁺). Measure both suppliers per field BEFORE wiring any step to them: `[propext]` at TM and no movement of `instBooleanPlus` past its existing `[propext, Quot.sound]`. On a heavier measurement take D16.1's pre-authorized fallback — a sibling `BooleanCongruence` capability class — and record the measurement that forced it; do NOT raise it as a new blocker.
- [x] **Precondition B, per D16.2** — add the `TemporalDiscrete` capability class beside `TemporalAlways`: the two `StrictTense` bundles in non-optional position, the existing `Discrete` pair over them, and the two `rfl` agreement equations against `Temporal`'s `Option` fields. Instances in both instance modules, over the existing `tmDiscreteFuture`/`tmDiscretePast` and `plusDiscreteFuture`/`plusDiscretePast` suppliers. This one class is the precondition for BOTH the exact-`X`/`Y` congruence positions and `Carrying.lean`'s two `framed` rows.
- [x] **Precondition C, per D14** — add the six generic step declarations: `Tense.toStep`, `StrictTense.guardStep`, `StrictTense.eventStep`, the two Boolean implication steps over Precondition A's schemata, and `DiscreteStep.toStep` over Precondition B's bundle. Each `transfer` is an existing field or the existing generic `Discrete.stepK`; each `demandMono` is the one shared body `Boolean.modusPonens (t.dist _ _) (t.nec _ h)` (or its `s.monoEvent A B ⊥` variant for the exact one-step positions). Six declarations, not thirteen: if a seventh is being written, re-read D14's position map first — `tmNextFuture`/`tmPrevPast` are `eventStep` at guard `⊥` and `stabilityBody` is `Necessity.toStep` at the stability operator.
- [x] Rewrite `Rewriting.lean`'s `primitiveStep` to resolve its step from the goal's instance instead of taking a `(tm, plus)` name pair, and convert the other ten `ruleName` sites to the class-side targets D14's site map names (`Boolean.kit` ×2, `ConjElim.lceImp`/`rceImp` ×2, `Necessity.four`/`Tense.four` ×3, the `ModalTemporalBoolean` perpetuity members ×2, the generic closed pairing ×1). Eleven occurrences, measured; the directory total goes 63 -> 52.
- [x] Remove `Rewriting.lean`'s `if language == .plus` scope-list read in the validation command, per D14's closing paragraph: the walked scopes come from the operators the goal's own instance carries, with the stability scope present exactly when the resolved `Modal` instance has a stability operator. This is a language-identity read that neither the `ruleName` sweep nor the fixture count reports, so it is named as its own task.
- [x] Change `CarryRule.rule` in `Carrying.lean` from `Option Name × Name` to a single `Name`, delete `CarryRule.ruleFor`, and let a row whose capability the goal's calculus lacks refuse through instance ABSENCE rather than through a `none` TM slot. Eleven rows, two of them `framed`: with Precondition B landed all eleven have a resolvable generic rule and bundle, so the single-`Name` shape is reachable and the mixed 9-generic/2-pair table the deferral note rejected does not arise.
- [x] No work is owed on `Simplification.lean`. Measured in this revision: it contains 0 occurrences of `Congruence`, `Kit` and `Step`, so the original item naming it was vacuous rather than deferred. Keep the file out of this phase's declared scope.
- [x] Keep the ten `register_lrewrite` seeds as one-line concrete per-language wrappers over the generic rules, per D6; do not attempt to register a generic declaration, which the existing validator refuses. *(completed vacuously: untouched, as D6 requires)*
- [ ] Delete the `Plus*` modules whose last referent this phase removes, updating `FormalSystem/Theorems/ProofMode.lean` and regenerating the library root in the same phase. *(deviation: deferred to Phase 13 — `PlusModal.lean`'s remaining referents are now import lines only (`Carrying.lean`, `Modal.lean`, the aggregator), so the module is deletable; it is deferred because Phase 13's own checklist already carries the whole deletion set together with the C38 `CANONICAL` edit and the single library-root regeneration, and splitting one module out would edit the aggregator and regenerate the root twice)*
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`.

**Timing**: 4.5 hours (2 hours spent on the landed first half; 2.5 hours re-estimated in this revision for the three preconditions and the three conversions — roughly a quarter of what the deferral note's eleven-proof framing implied)

**Depends on**: 11

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` covers the five edited elaborator modules plus the aggregator's enumerated dependents, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: this phase removes 36 of the 89 `ruleName` occurrences in `FormalSystem/Automation/ProofMode/` — 14 in `Boolean.lean`, 11 in `Modal.lean`, 11 in `Rewriting.lean` — plus the 11-row `carryRules` pair table and the congruence step pairs. Measured at plan time with `grep -o 'ruleName' <file> | wc -l`, which counts occurrences; note that `grep -c` counts LINES and reports 13 for `Boolean.lean`, so the two methods legitimately disagree by one there. Confirm by re-running the occurrence sweep per file before and after.

**Scope re-measurement at this revision** (the first half having landed): the directory total is **63**, with `Rewriting.lean` holding the 11 this phase's remainder removes and the five temporal elaborators holding Phase 13's 52 (`Temporal.lean` 30, `TemporalZTime.lean` 11, `TemporalBoolean.lean` 5, `TemporalRTime.lean` 4, `TemporalDense.lean` 2). So the remainder's own prediction is **63 -> 52**, and Phase 13's 52 -> 0 figure is confirmed unchanged. `Carrying.lean` contributes no `ruleName` occurrence at all — its pair table is `CarryRule.ruleFor`, counted separately — so the row conversion must be confirmed by the 11-row table's own shape, not by the sweep.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Boolean.lean` - name pairs replaced by generic names
- `FormalSystem/Automation/ProofMode/Modal.lean` - name pairs replaced by generic names
- `FormalSystem/Automation/ProofMode/Rewriting.lean` - `primitiveStep` resolves its step from the goal; the other ten `ruleName` sites take D14's class-side targets; the `language == .plus` scope-list read removed
- `FormalSystem/Automation/ProofMode/Carrying.lean` - `CarryRule.rule` becomes a single `Name`; `ruleFor` deleted
- `FormalSystem/Theorems/ProofMode/Boolean.lean` - the two closed implication schemata of D16.1 (or the sibling `BooleanCongruence` class on its measured fallback)
- `FormalSystem/Theorems/ProofMode/Temporal.lean` - the `TemporalDiscrete` capability class beside `TemporalAlways`, plus the three tense step projections of Precondition C
- `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` - `DiscreteStep.toStep` over the existing `Discrete.stepK`
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - the new suppliers and the `TemporalDiscrete` instance
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - the same two additions at TM⁺
- `FormalSystem/Theorems/ProofMode/PlusModal.lean` - deleted once unreferenced
- `FormalSystem/Theorems/ProofMode.lean` - aggregator loses the deleted module
- `FormalSystem.lean` - regenerated library root
- `FormalSystem/Automation/ProofMode/README.md` - regenerated inventory block
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with exactly the three message fixtures named in `## Testing & Validation`'s enumeration — Phase 11's `requireJudgment` re-pin and the two settledness diagnostics — plus whatever axiom rows D15's per-row re-pin gate has moved, each recorded with its measurement. A fixture differing that is not on that list is a finding, not a re-pin.
- `grep -ro 'ruleName' FormalSystem/Automation/ProofMode/ | wc -l` has dropped by the number this phase's Scope Hypothesis predicts, with the actual figure recorded. For the remainder that figure is **63 -> 52**.
- The three named `[propext]`-only rows — `basicMP`, `basicSplit`, `rewriteNested4` — are re-measured per row and still pin exactly `[propext]`. This phase routes the GENERIC rules through instance synthesis, so it is the phase most able to reintroduce the D11 regression by a different door.
- **Precondition A's gate, measured per field before any step is wired to it** (D16.1): `Boolean.impCompose` and `Boolean.impPost` each `[propext]` at TM, and `instBooleanPlus` no heavier than its existing `[propext, Quot.sound]`. A heavier measurement means the sibling-class fallback ran; the criterion is then that the fallback landed and the measurement is recorded, not that the fields are in `Boolean`.
- **Precondition B's gate**: both `TemporalDiscrete` instances synthesize, both agreement equations close by `rfl`, and `Carrying.lean`'s two `framed` rows resolve a bundle from the goal with no `Option` unwrapping at a type position.
- **The `always`-split re-pin gate, per D15 and per row, never at a final build**: every TM temporal row whose `Temporal`-instance route made it classical through `always` alone is re-measured individually and re-pinned with its argument where it has moved strictly lighter (`temporalK` is the named expected case). A row moving HEAVIER is a finding to raise, not a re-pin, and the three protected rows above are outside this licence entirely.
- Six step declarations exist and no seventh: `Tense.toStep`, `StrictTense.guardStep`, `StrictTense.eventStep`, the two Boolean implication steps and `DiscreteStep.toStep`, with `grep` confirming that no per-position `tm*`/`plus*` congruence `Step` pair is reachable from `primitiveStep` any more.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33, C38 and INV PASS; C5 and C16 baseline-unchanged.
- **Exit convention**: on a `partial` or `blocked` return, `.orchestrator-handoff.json` carries non-null `continuation_path` and `continuation_context` per `## Per-Phase Exit Convention`, naming which of this phase's three Preconditions and three conversions are green and which remain — the Precondition/conversion split is the resume boundary a second partial return most needs named, since a conversion landed without its Precondition is the one state that cannot be left in the tree.

**OPEN ITEMS** (Phase 12). Each was measured when the phase first exited partial; each is
re-derived against the working tree at this revision, and the disposition line is what a resuming
dispatch acts on. Items 1-3 are preconditions for the checklist items above, now stated as
Preconditions A-C with their own tasks; item 4 is a gate correction.

1. **The generic congruence `Step` projections — SIX declarations, not eleven proofs.**
   `FormalSystem/Theorems/ProofMode/Congruence/{Boolean,Modal,Temporal}.lean` carry a complete
   `tm*`/`plus*` pair for every position, and `Necessity.toStep` is the only generic projection
   in the tree today. Re-derived per position at this revision: of the thirteen positions
   `onePosition` selects, two are already closed (`boxBody` through `Necessity.toStep`,
   `stabilityBody` through the same projection at the stability operator), eight are pure
   projections over `Tense.dist`/`nec` and `StrictTense.monoGuard`/`monoEvent` that collapse into
   three declarations, and three remaining shapes need the two Boolean schemata and the discrete
   bundle. The deferral note's "each a real `Step` with `transfer` and `demandMono` to prove over
   the bundle" does not hold for the eight: `transfer` is the existing field in each case and
   `demandMono` is one shared body. **Disposition: open, re-costed, planned as Precondition C
   with D14's position map as its guard against writing more declarations than the positions
   need.**
2. **`always` is split; what remains is the per-row re-pin.** The obstruction as recorded —
   `instTemporalTM` classical through its `always` field alone, so a generic `G`/`H` congruence
   step could not keep `rewriteNested4` at `[propext]` — is resolved in the working tree at this
   revision, uncommitted: `TemporalAlways` is a sibling capability class at `Temporal.lean:198`,
   `always` is out of `Temporal`'s field list, and `instTemporalAlwaysTM` is at
   `Instances/TM.lean:216`. The split's own docstring carries a per-supplier measurement stronger
   than the one recorded here: ten of `Always`'s eleven proof fields are classical at TM, so no
   field-level split inside the bundle would have sufficed. **Disposition: resolved as a design
   gap; what is open is D15's per-row re-pin of the TM temporal rows that now measure strictly
   lighter, which is a verification criterion of this phase and not a design decision.**
3. **No interface class holds a `DiscreteStep` bundle.** `Discrete.stepKeep` is already generic
   over one and `tmDiscreteFuture`/`tmDiscretePast` and `plusDiscreteFuture`/`plusDiscretePast`
   exist in the two instance modules, but no class field exposes them, so `Carrying.lean`'s two
   `framed` rows and the exact-`X`/`Y` congruence positions have nothing to resolve from the
   goal. The stated obstruction is real and the reason it is awkward is exactly as recorded:
   `DiscreteStep`'s parameters are the `StrictTense` values `Temporal` holds as `Option`s, so no
   field can be typed by unwrapping them. **Disposition: open, with a shape decided in D16.2 —
   a sibling class that re-supplies the bundles in non-optional position and pins their agreement
   with the `Option` fields by `rfl`, rather than unwrapping an `Option` inside a type. One class
   closes this item and the tail of item 1 together.**
4. **The differing-fixture criterion is an enumeration, not the count "one".** This phase's
   criterion as originally written said "still exactly one". Three message fixtures now differ
   from `3e96e5a35`: Phase 11's `requireJudgment` re-pin, and the `settledness` and
   `settled possibility` diagnostics. The two additional ones are argued, not silent — under
   D4's split reading a message hard-coding `TM⁺` is a compiled-in language name and a
   `judgment.language != .plus` test is dispatch on language identity, so both had to go, and the
   recorded premise that `ModalTest.lean:137` "names a language read off the goal and survives
   byte-identically" was checked against the source and is wrong: that message names the language
   that WOULD have had the operator, which no goal-derived form can produce from a TM goal. Both
   sites now refuse through the ABSENCE of a `stability` bundle on the goal's own instance and
   name the calculus read off it. **Disposition: resolved by replacing the count with the named
   enumeration in `## Testing & Validation`; D15's re-pins extend that enumeration per row as
   they are measured, and a fixture differing that is not on the list is a finding.**

**PHASE 12 CLOSING MEASUREMENTS** (dispatch 13). Every precondition and conversion the revision
named is landed; the figures below are what this phase's own verification criteria asked for, and
they dispose of all four OPEN ITEMS above.

1. **Precondition A's gate, measured per field BEFORE any step was wired to it, and it moved a
   protected row on the first route.** A derivation of the two schemata from
   `BooleanTransform.deduction` was built first and MEASURED FAILING: `rewriteNested4` moved from
   `[propext]` to `[propext, Classical.choice, Quot.sound]`, because the `orLeft` position
   composes the antecedent step with the negation step and both then resolve `BooleanTransform`.
   That measurement is what forced the two schemata into `Boolean` as fields rather than leaving
   them derived. Both TM suppliers measure `[propext]` (`Combinators.bCombinator` and
   `Combinators.theoremFlip`), and `instBooleanPlus` stayed at exactly `[propext, Quot.sound]`,
   `ofTMSubst` being `[propext, Quot.sound]` itself, so the transfers add nothing. D16.1's
   sibling `BooleanCongruence` fallback was therefore NOT taken.
2. **Precondition B landed with both agreement equations `rfl`**, at `instTemporalDiscreteTM` and
   `instTemporalDiscretePlus`, exactly as D16.2 predicted.
3. **Precondition C landed as SIX declarations**, per D14's position map: `Tense.toStep`,
   `StrictTense.guardStep`, `StrictTense.eventStep`, `Boolean.impLeftStep`,
   `Boolean.impRightStep` and `DiscreteStep.toStep`. A seventh (`StrictTense.stepWideStep`, for
   the wide one-step demand) was written and then DELETED on re-reading the map: it is
   `eventStep` at guard `⊥`, as D14 says, and the elaborator now calls it that way.
4. **D15's re-pin gate: NO row moved, and the named expected case did not move either.**
   `check-module-invariants.sh` reports `C2 PASS -- all fifty pinned axiom sets match baseline`,
   and `temporalK` still pins `[propext, Classical.choice, Quot.sound]`. The reason is measured,
   not inferred: `Temporal.scopeIntro`'s binder list includes `[BooleanTransform L D]`, and
   `instBooleanTransformTM` is `[propext, Classical.choice, Quot.sound]`. `temporalK`'s classical
   weight was never the `always` field — it is the deduction theorem the scope rule itself uses.
   The split made `instTemporalTM` `[propext]` (from `[propext, Classical.choice, Quot.sound]`)
   and `instTemporalPlus` `[propext, Quot.sound]` while moving no pinned row at all, so nothing
   was re-pinned under D15 and the fixture enumeration is unchanged.
5. **A field-level split inside `Always` was ruled out by measurement before the bundle split was
   attempted**: ten of the eleven proof suppliers at TM are classical (only
   `alwaysNecessitation` is `[propext]`; `alwaysKDist`, the three `△` projections, the three `▽`
   introductions and `sometimesToOr` are each `[propext, Classical.choice, Quot.sound]`), so no
   subset of fields could have been moved in place of the whole bundle.
6. **`ModalTemporalBoolean` re-declares `always` as its own field, and that is forced.** Removing
   it from `Temporal` broke `boxCrossing`, whose `Crossing` type names `△`. The sibling
   capability class cannot supply it: its `Temporal` parameter would have to unify with the one
   `ModalTemporalBoolean` derives through `TemporalBoolean`, and a parent projection of a
   structure literal is not the separately declared instance. The interaction therefore carries
   the bundle its own crossing uses — the opposite case from the tense rules the split exists to
   keep cheap.
7. **Instance synthesis was verified to pick the split instance, not the interaction's parent
   projection.** A compiled probe reports `inferInstance : Temporal Formula DerivationTree`
   elaborating to `instTemporalTM`, not to `instModalTemporalBooleanTM`'s derived parent — which
   is what makes the split's `[propext]` reading the one the rules actually pay.
8. **Sweeps.** `ruleName` in `FormalSystem/Automation/ProofMode/`: 63 -> 52 (`Rewriting.lean`
   11 -> 0, confirmed by `grep -c`). Language-identity occurrences in that directory: 9 -> 4 —
   `Close.lean:66` (Phase 14), `Temporal.lean:330` (Phase 13), and the two deliberate
   `#[Language.tm, Language.plus]` validator loops in `Rewriting.lean`, whose own docstring
   already records why they must name both. `check-proof-mode-error-coverage.sh` PASS at 194
   sites (131 COVERED, 62 UNREACHABLE, 1 DYNAMIC) with eight new rows: seven instance-absence
   diagnostics plus `Carrying.lean`'s bundle fallthrough.
9. **`CarryingTest.lean`'s audit was restated, not weakened.** The old audit read each row's
   per-language rule type directly; a generic rule's conclusion is over a bundle parameter, so
   the audit now INSTANTIATES each generic rule at the bundle each language's own instance
   supplies (`forallMetaTelescope`, unify the first explicit argument with the bundle) and then
   checks source, target, fact position and frame flag as before. A row whose bundle a language
   does not supply is skipped — the same absence test the elaborator uses.

**Batch-gate note**: the full gate set was deferred to this invocation's once-per-batch close per
the dispatch's Batch Gate Deferral directive; what ran here is the scoped set this phase's own
criteria name (both guarded builds, `check-module-invariants.sh` read per check,
`check-proof-mode-error-coverage.sh`, and the per-row axiom measurements above).


---

### Phase 13: Elaborator rule resolution, second half, and the last deletions [COMPLETED]

**Goal**: no elaborator names a language, `Language.ruleName` is gone, and every reduced `Plus*`
module is deleted with its gate surfaces updated in this same phase.

**Tasks**:
- [x] Replace every remaining `ruleName` site: `Temporal.lean` (30 occurrences), `TemporalZTime.lean` (11), `TemporalBoolean.lean` (5), `TemporalRTime.lean` (4), `TemporalDense.lean` (2). *(completed in dispatch 16; the record of the partial state it resumed from follows: 44 of 52 converted: `TemporalZTime.lean` 11, `TemporalBoolean.lean` 5, `TemporalDense.lean` 2 and 26 of `Temporal.lean`'s 30 are done. The eight left are `Temporal.lean`'s four linearity sites and `TemporalRTime.lean`'s four, each needing a capability class the phase did not anticipate; both classes are now specified as Preconditions D and E below, per D17, and neither is new design)*
- [x] **Precondition E, per D17** — add the `TemporalLinear` capability class beside `TemporalAlways` and `TemporalDiscrete`, copying `TemporalDiscrete`'s shape (`TemporalZTime.lean:825-838`): the two `StrictTense` bundles in non-optional position with their two `rfl` agreement equations, and four fields whose statements are the existing `futureLinearityCases` / `pastLinearityCases` / `untilLinearityCases` / `sinceLinearityCases` signatures generalized over `L` and `D`. Four differently-shaped fields, one per source — do NOT prove `orRotate3`, do not fix a single disjunct order, and do not touch either per-language linearity module's bodies. Each of the eight instance lines cites its existing declaration verbatim. Then convert `Temporal.lean`'s four `linearityRule` sites to the class fields.
- [x] **Precondition D, per OPEN ITEM 1 and D17.5** — add the `TemporalRealTime` capability class the same way: non-optional re-supply of both strict bundles with their `rfl` agreements, `[T : Temporal L D] [TA : @TemporalAlways L _ _ D T]` so `TA.always` indexes the `RTime` field, instances over `tmRTime`/`plusRTime`. Convert `TemporalRTime.lean`'s four sites, and build each premise from the goal's OWN operators with `formulaApp` passed as a synthetic mvar before closing with `finishTemporal` — the `goal.apply` form is MEASURED to break `Tests/BimodalTest/Automation/ProofMode/TemporalDenseTest.lean:45`.
- [x] **Precondition F, per OPEN ITEM 3** — restate this phase's language-identity criterion to exempt `Rewriting.lean:535` and `:565` explicitly, or re-shape the two `run_elab` validators to iterate over (formula type, derivation family) pairs. Do NOT delete the validators to make a sweep read zero. *(the restatement route was taken, and this revision had already written it into the verification criterion below; dispatch 16 measured that it holds — exactly three occurrences remain in the directory, the two validator loops, now at `Rewriting.lean:534` and `:564` after an import deletion shifted them by one line, and `Close.lean:66`, which Phase 14 owns. Neither validator was deleted, and both still pass for `.plus`, which is the live evidence that TM⁺ scope conversion survives the deletion of `PlusModalTemporalBoolean.lean`)*
- [x] Remove the remaining language-identity reads in `Display.lean`, `RuleRegistry.lean` and `Frame.lean`, which now read the formula type and the instance's `languageName` instead. *(completed vacuously: re-measured in this dispatch, all three files already contain zero occurrences of `Language.tm`, `Language.plus`, `== .tm` and `== .plus` — earlier phases removed them. The read this phase DID remove is `Temporal.lean`'s `reflectionPairs` language test, which the task list did not name)*
- [x] Delete `Language.ruleName` from `FormalSystem/Tactic/FormulaSyntax.lean`, and delete the `Language` inductive itself only if no consumer outside proof mode remains *(deviation: altered — the definition is deleted; the `Language` inductive STAYS, because `FormalSystem/Tactic/FormulaPositions.lean` takes it as a parameter at nine declarations, which is the condition this item's own text names)* — the views tier's `FormulaViews.lean` and `FormulaPositions.lean` both import `FormulaSyntax`, so check their use of `Language` first and leave the inductive in place if either needs it.
- [x] Delete the remaining reduced `Plus*` modules: `PlusTemporal.lean`, `PlusTemporalLinearity.lean`, `PlusTemporalBoolean.lean`, `PlusTemporalZTime.lean`, `PlusTemporalDense.lean`, `PlusTemporalRTime.lean`, `PlusModalTemporalBoolean.lean`. Keep `PlusRules.lean`, which is TM⁺'s own calculus plumbing and an instance-field supplier, not a rule copy.
- [x] Update C38's `CANONICAL` file list in `scripts/check-module-invariants.sh` in THIS phase, removing the deleted `PlusModalTemporalBoolean.lean` path. A missing file is silently `continue`d past, so an un-updated list would pass vacuously with half the coverage.
- [x] Update `FormalSystem/Theorems/ProofMode.lean`, regenerate the library root, regenerate the inventory blocks, `--fix` and stage `status.typ`. *(deviation: altered — three surfaces this item did not name also had to move: `FormalSystem/Theorems/ProofMode/Congruence/Temporal.lean` lost `PlusLanguage.ProofMode.nextK`/`prevK` with `PlusTemporalZTime.lean` and now reaches `Discrete.stepK` at TM⁺'s own discrete bundles; `scripts/proof-mode-error-coverage-manifest.txt` needed three new UNREACHABLE rows for the three instance-absence diagnostics the two conversions introduced; and `FormalSystem/Theorems/ProofMode/README.md`'s per-module prose carried a paragraph for each of the seven deleted modules plus three stale claims about where TM⁺ rules live)*

**Timing**: 3.5 hours (2 spent on the landed conversion, 1.5 remaining for Preconditions D-F and the eight sites)

**Depends on**: 12

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` plus `-- build FormalSystem.Theorems.ProofMode` covers every edited and deleted module plus the enumerated dependents of each aggregator, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: this phase removes the remaining 52 of 89 `ruleName` occurrences in `FormalSystem/Automation/ProofMode/` and the definition in `FormalSystem/Tactic/FormulaSyntax.lean`, taking the repo-wide total from 92 to at most 1 (the `README.md` mention, which Phase 15 removes). Measured at plan time; confirm with `grep -ro 'ruleName' FormalSystem/ | wc -l` before and after.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Temporal.lean` - name pairs replaced by generic names
- `FormalSystem/Automation/ProofMode/TemporalZTime.lean` - name pairs replaced by generic names
- `FormalSystem/Automation/ProofMode/TemporalBoolean.lean` - name pairs replaced by generic names
- `FormalSystem/Automation/ProofMode/TemporalRTime.lean` - name pairs replaced by generic names
- `FormalSystem/Automation/ProofMode/TemporalDense.lean` - name pairs replaced by generic names
- `FormalSystem/Automation/ProofMode/Display.lean` - language-identity reads removed
- `FormalSystem/Automation/ProofMode/RuleRegistry.lean` - language-identity read removed
- `FormalSystem/Automation/ProofMode/Frame.lean` - language-identity reads removed
- `FormalSystem/Tactic/FormulaSyntax.lean` - `Language.ruleName` deleted
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` - deleted
- `FormalSystem/Theorems/ProofMode/PlusTemporalLinearity.lean` - deleted
- `FormalSystem/Theorems/ProofMode/PlusTemporalBoolean.lean` - deleted
- `FormalSystem/Theorems/ProofMode/PlusTemporalZTime.lean` - deleted
- `FormalSystem/Theorems/ProofMode/PlusTemporalDense.lean` - deleted
- `FormalSystem/Theorems/ProofMode/PlusTemporalRTime.lean` - deleted
- `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` - deleted
- `scripts/check-module-invariants.sh` - C38's `CANONICAL` list loses the deleted path
- `FormalSystem/Theorems/ProofMode.lean` - aggregator loses every deleted module
- `FormalSystem.lean` - regenerated library root
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `FormalSystem/Automation/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase
- `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean` - the `TemporalLinear` capability class of Precondition E, generalized over `L` and `D`
- `FormalSystem/Theorems/ProofMode/TemporalRTime.lean` - the `TemporalRealTime` capability class of Precondition D
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - `instTemporalLinearTM` and `instTemporalRealTimeTM`, each field citing the existing declaration verbatim
- `FormalSystem/Theorems/ProofMode/Instances/Plus.lean` - the TM⁺ mirrors of both instances
- `FormalSystem/Automation/ProofMode/Meta.lean` - the two `Judgment` accessors for the new classes, in the shape the Phase-12 accessors already have

**Verification**:
- Both guarded builds exit 0.
- Both new capability classes synthesize at both calculi under a compiled `inferInstance` probe, and all four `rfl` agreement equations (two per class) close by `rfl`.
- No new proof is written for any `TemporalLinear` field: each of the eight instance lines names an existing per-language declaration, and neither per-language linearity module's bodies are edited. `git diff --stat` over `TemporalLinearity.lean` and `PlusTemporalLinearity.lean` shows additions to the former only.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0 with exactly the three message fixtures named in `## Testing & Validation`'s enumeration — Phase 11's `requireJudgment` re-pin and the two settledness diagnostics — plus whatever axiom rows D15's per-row re-pin gate has moved, each recorded with its measurement. A fixture differing that is not on that list is a finding, not a re-pin.
- `grep -ro 'ruleName' FormalSystem/ | wc -l` is at most 1, with the one remaining occurrence being the `README.md` mention.
- The language-identity sweep over `FormalSystem/Automation/ProofMode/` reports 0 remaining occurrences of `Language.tm`, `Language.plus`, `== .tm` and `== .plus` **outside the two `run_elab` compile-time validator loops at `Rewriting.lean:535` and `:565`**, which iterate both calculi by design and are exempted here per Precondition F — `Close.lean:66` is Phase 14's and is not exempt. This sweep is deliberately independent of the `ruleName` sweep above, so neither confirms the other.
- `bash scripts/check-module-invariants.sh` read per-check: **C38 PASS with a census reporting 1 file scanned and at least 3 contextual scope rules, matching the updated `CANONICAL` list**; C1, C2, C3, C4, C26, C33 and INV PASS; C5 and C16 baseline-unchanged.
- The three named `[propext]`-only rows — `basicMP`, `basicSplit`, `rewriteNested4` — are re-measured per row and still pin exactly `[propext]`.
- **Exit convention**: on a `partial` or `blocked` return, `.orchestrator-handoff.json` carries non-null `continuation_path` and `continuation_context` per `## Per-Phase Exit Convention`, naming which `ruleName` files are converted, which modules are deleted, and whether the C38 `CANONICAL` edit has landed — a partial deletion set with an un-updated `CANONICAL` list is the state a resumer most needs named.

**OPEN ITEMS** (Phase 13, measured in dispatch 13). The phase's first task reads "replace every
remaining `ruleName` site", which assumed all 52 were mechanical. Eight are not, and each
obstruction is the same KIND the Phase-12 revision met and answered with Preconditions A-C: the
rule the elaborator must reach is generic already, but no interface class holds the bundle it is
projected from. The three items below are therefore stated as Preconditions D-F, with the
measurement that establishes each.

1. **Precondition D — a `TemporalRealTime` capability class.** `TemporalRTime.lean`'s four
   remaining sites reach `RTime.continuityRule`, `RTime.gapRule` (twice) and
   `RTime.separationRule`, each of which is ALREADY generic over an `RTime` bundle; what is
   missing is a class field holding one. `RTime L D f p sf sp a` is indexed by the two `Tense`
   halves, the two `StrictTense` bundles AND the `Always` bundle, so the class must re-supply the
   two strict bundles with their `rfl` agreements exactly as `TemporalDiscrete` does, and must
   additionally take the `TemporalAlways` instance as a parameter alongside `Temporal` —
   `[T : Temporal L D] [TA : @TemporalAlways L _ _ D T]` — so that `TA.always` can index the
   field. Suppliers exist: `tmRTime` and `plusRTime`.
   **A second, measured obligation comes with it.** `applyRealTime` leaves its premises to
   `goal.apply`, which states them over the bundle. That form is MEASURED to break a
   `guard_target =ₛ` fixture: converting `TemporalDense.lean` the same way failed at
   `Tests/BimodalTest/Automation/ProofMode/TemporalDenseTest.lean:45` with the goal printed as
   `Temporal.future.all (Temporal.future.all A)` where the fixture demands
   `A.allFuture.allFuture`. The fix applied there, and owed here, is to build each premise from
   the goal's OWN operators with `formulaApp` and pass it as a synthetic mvar, then close with
   `finishTemporal`. `TemporalZTime.lean`'s `linvariant` was repaired the same way in this
   dispatch even though no fixture caught it.
2. **Precondition E — a `TemporalLinear` capability class, and it IS a mechanical conversion.**
   `Temporal.lean`'s four `linearityRule` sites reach
   `futureLinearityCases`/`pastLinearityCases`/`untilLinearityCases`/`sinceLinearityCases`, and
   unlike every other rule family these have no generic counterpart: both per-language modules
   bottom out in their own axioms (`LinearityDerived.tempLinearityLegacyAt` and
   `tempLinearityPastAt` plus `Axiom.linear_until` and `DerivedAxioms.linearSinceAt` at TM;
   `PlusAxiom.temp_linearity`, `temp_linearity_past`, `linear_until`, `linear_since` at TM⁺).
   The generic eliminators `Temporal.linearCasesR`/`linearCasesL` already exist, and the class
   needs the four closed three-way disjunction schemata as fields.
   **The disjunct-order obstruction this item previously recorded is FALSIFIED BY MEASUREMENT;
   D17 carries the full ruling and this item is now a conversion recipe, not a design question.**
   In short: premise order is free and the tree already exploits it
   (`PlusTemporalLinearity.lean:71-73` consumes BX11's TL order by argument order alone, as that
   module's own docstring states); the four TM/TM⁺ pairs already have identical signatures
   position for position modulo formula type, so each field is satisfiable by the existing
   declaration VERBATIM with no rotation lemma and no permutation reaching any signature; the
   `since` half's left-association is already absorbed inside its existing body's choice of
   `linearCasesL`. The one real sub-obstruction is the `Option` wrapper on
   `Temporal.strictFuture`/`strictPast` for the Until and Since fields — the same obstruction
   D16 met, answered by non-optional re-supply plus two `rfl` agreements, with
   `TemporalDiscrete` (`TemporalZTime.lean:825-838`) as the template to copy. The future and
   past fields need no bundle at all.
3. **Precondition F — `Language.ruleName`'s deletion is gated on D and E landing, and on the
   two validator loops.** `FormalSystem/Tactic/FormulaSyntax.lean`'s definition cannot go while eight
   call sites remain. Separately, the phase's criterion "0 remaining occurrences of `Language.tm`,
   `Language.plus`, `== .tm` and `== .plus`" cannot be met as written: `Rewriting.lean:535` and
   `:565` are `for language in #[Language.tm, Language.plus]` loops inside the two `run_elab`
   compile-time validators, whose own in-source docstring already records that their job is to
   check every adapter in BOTH calculi and that this "is not goal dispatch". They are the only
   remaining occurrences besides `Close.lean:66`, which Phase 14 owns. A resumer should either
   restate the criterion to exempt them explicitly or re-shape the validators to iterate over
   (formula type, derivation family) pairs rather than a `Language` value — and should NOT
   silently delete the validators to make a sweep read zero.

**WHAT LANDED IN THIS DISPATCH** (Phase 13, measured):

- `ruleName` call sites in `FormalSystem/Automation/ProofMode/`: 52 -> 8. Converted:
  `Temporal.lean` 30 -> 4 (linearity only), `TemporalZTime.lean` 11 -> 0,
  `TemporalBoolean.lean` 5 -> 0, `TemporalDense.lean` 2 -> 0. `TemporalRTime.lean` 4 -> 4,
  unconverted. Repo-wide `grep -ro 'ruleName' FormalSystem/ | wc -l`: 14.
- Language-identity occurrences in that directory: 4 -> 3 (`Temporal.lean`'s `reflectionPairs`
  read is gone; `Close.lean:66` and the two validator loops remain).
- New capability class: `TemporalDense` in `Theorems/ProofMode/TemporalDense.lean`, with
  instances in both instance modules, verified present at both calculi by a compiled
  `inferInstance` probe.
- New `Meta.lean` accessors: `Judgment.denseStep?`, and the `Judgment.strictTense?`,
  `Judgment.discreteStep?`, `Judgment.stability?`, `Judgment.boxCrossing`,
  `Judgment.congruenceKit` added for Phase 12 are all reused here.
- `reflectionPairs` now takes a `settled : Bool` read off the goal's own `Modal` instance, and
  the syntactic reflection takes the `Reflection.map` field as an expression instead of the
  `Formula.reflectTime`/`PlusFormula.reflectTime` name pair.
- `check-module-invariants.sh` read per check: C1 (both builds), C2 (all fifty pinned axiom sets
  at baseline), C3, C4, C26, C28 (0 warnings), C33, C38 and INV all PASS. C5 and the C16 roots
  half remain at their pre-existing baseline, unchanged by this phase.
- `check-proof-mode-error-coverage.sh`: PASS, 198 sites (131 COVERED, 66 UNREACHABLE,
  1 DYNAMIC). Five new rows, every one an instance-absence diagnostic reachable only from a
  calculus that does not yet exist.
- `lake build BimodalTest` exits 0 with the fixture enumeration unchanged: the same three
  fixtures differ from `3e96e5a35`, no fourth.
- C38's `CANONICAL` edit has NOT landed, because no module has been deleted yet: the census
  still reports 2 files (`ModalTemporalBoolean.lean` 3, `PlusModalTemporalBoolean.lean` 3) and
  C38 PASSes against the unedited list. A resumer must do the deletion and the `CANONICAL` edit
  in one change, as this phase's own checklist already says.

**Batch-gate note**: the full gate set is deferred to this invocation's once-per-batch close per
the dispatch's Batch Gate Deferral directive; what ran here is the scoped set this phase's own
criteria name.

**WHAT LANDED IN DISPATCH 16** (Phase 13 closed, measured):

- `judgment.language.ruleName` call sites in `FormalSystem/Automation/ProofMode/`: 8 -> 0.
  `TemporalRTime.lean` 4 -> 0 (Precondition D), `Temporal.lean` 4 -> 0 (Precondition E).
  `Language.ruleName` itself is deleted from `FormalSystem/Tactic/FormulaSyntax.lean`; the
  `Language` inductive stays, because `FormulaPositions.lean` parameterizes nine declarations by
  it. Repo-wide `grep -ro 'ruleName' FormalSystem/`: 14 -> 4, which is BELOW the criterion's
  ceiling of 1 plus the README mention, because the README mention went with the
  `PlusTemporalLinearity.lean` paragraph. All four remaining are unrelated `let ruleName :=`
  locals in `Automation/ProofMode/Temporal.lean`, not dispatch of any kind.
- **Precondition D, as written**: `TemporalRealTime` in `Theorems/ProofMode/TemporalRTime.lean`,
  holding the whole `RTime` bundle plus the two strict bundles with `rfl` agreements, and taking
  `[T : Temporal L D] [TA : @TemporalAlways L _ _ D T]` so `TA.always` indexes the field.
  Instances in both instance modules over the existing `tmRTime`/`plusRTime` suppliers. New
  `Meta.lean` accessors `Judgment.rtime?` and `Judgment.rtimeStep?`. All four elaborator sites
  converted, each premise built from the goal's own operators with `formulaApp` and passed as a
  synthetic mvar before `finishTemporal` — the form this item mandates — and
  `TemporalRTimeTest.lean`'s two `guard_target =ₛ` fixtures pass unchanged. Landed green on the
  first build, with no adaptation of the recipe `TemporalDense` established.
- **Precondition E, as written, after one false start that cost real time.** The dispatch began
  from this plan's PRE-REVISION Phase 13 text, which called Precondition E genuinely new design
  and offered a choice between four field shapes and a generic `orRotate3`. The revision carrying
  D17 landed from a sibling dispatch at `revised_at` 1796061515, AFTER this dispatch's
  `dispatch_start_ts` of 1796061254, and the sentinel was not re-checked immediately before the
  first Precondition E write. What landed first was therefore a different design: fields holding
  the closed disjunction SCHEMATA in a single fixed CN order, three generic rules proved over
  them, and a `Boolean.orRotate`/`orRotateImp` pair composed twice in TM⁺'s supplier to reconcile
  BX11's TL order. That built green and passed the whole suite, and it was then **discarded and
  redone to D17's shape**, per `rules/plan-compliance.md`: the plan is the contract.
- **What D17's shape actually is, and why it is better than what it replaced.** The four
  `TemporalLinear` fields ARE the rules, not schemata they are projected from. Two field-shape
  abbreviations serve all four: `EvLinearityRule` at the two `Temporal` direction bundles and
  `StrictLinearityRule` at the two strict bundles. `TemporalLinearity.lean` is now the interface
  ONLY — it no longer imports `Instances.TM` — and each calculus's instance cites its own existing
  declaration verbatim: TM's four moved to `Instances/TM.lean` with their bodies unchanged, TM⁺'s
  four to `Instances/Plus.lean`'s existing `PlusLanguage.ProofMode` block, likewise unchanged,
  with the instance in a second trailing `Theorems.ProofMode` block because it cites them. D17.1
  is the load-bearing measurement and it is correct: an elimination rule's premise list order is
  free, every body already names its premises in CN's order and passes them to its single
  `linearCasesR`/`linearCasesL` application in its own source's order, so no field fixes a
  disjunct order and **no rotation lemma exists anywhere in the tree**. `Boolean.orRotate` and
  `orRotateImp` were removed again. D17.2's second claim holds too: the association difference is
  absorbed inside each body's choice of eliminator, so it never surfaces at a field type and
  `StrictLinearityRule` is ONE shape at both strict operators rather than the two the
  pre-revision reading predicted.
- New accessor `Judgment.linearCases?`, taking the field name. The elaborator's four-arm
  `linearityRule` collapsed to one lookup: the field name and the direction wording are selected
  before it, so the four diagnostic sites the discarded design introduced became one.
- **Deletions: all seven landed**, with C38's `CANONICAL` edit in the same commit.
  `PlusTemporal.lean`, `PlusTemporalLinearity.lean`, `PlusTemporalBoolean.lean`,
  `PlusTemporalZTime.lean`, `PlusTemporalDense.lean`, `PlusTemporalRTime.lean` and
  `PlusModalTemporalBoolean.lean`: 1024 deletions in that commit. `PlusRules.lean` and
  `PlusModal.lean` stay, as the checklist directs. One unanticipated consumer:
  `Congruence/Temporal.lean`'s `plusNext`/`plusPrev` steps reached
  `PlusLanguage.ProofMode.nextK`/`prevK` from `PlusTemporalZTime.lean`, and now reach
  `Discrete.stepK` at `plusDiscreteFuture`/`plusDiscretePast`.
- `bash scripts/check-module-invariants.sh` read per check, on the D17 shape: C1 (both builds
  exit 0), **C2 all fifty pinned axiom sets match baseline** — so the three protected
  `[propext]`-only rows `basicMP`, `basicSplit` and `rewriteNested4` are each unmoved — C3, C4,
  C26, C28 (0 warnings), C33 (`FormalSystem.lean` byte-for-byte the generated root, 817 import
  lines) and **C38 PASS with a census reporting 1 file and 3 contextual scope rules**, matching
  the updated `CANONICAL` list exactly as this phase's criterion demands. C5 (4 unresolved
  markdown module paths, all in `BimodalLib/INDEX.md` and `docs/development/`) and the C16 roots
  half (1 entry above baseline, `BimodalLib.Diagnostics.Emit docBlame`, outside the FormalSystem
  closure) remain at their pre-existing baseline, unchanged by this phase.
- `lake build` and `lake build BimodalTest` each exit 0 with **zero errors and zero warnings**,
  and the fixture enumeration is UNCHANGED: no fixture moved in this dispatch, so the same three
  differ from `3e96e5a35` as before, no fourth.
- `scripts/check-proof-mode-error-coverage.sh`: PASS, 201 sites (131 COVERED, 69 UNREACHABLE,
  1 DYNAMIC). Three new rows, every one an instance-absence diagnostic; a compiled `inferInstance`
  probe reports `TemporalRealTime` and `TemporalLinear` instances at BOTH existing calculi, so
  each refuses only a calculus that does not yet exist. Measured instance axiom profiles on the
  D17 shape: `instTemporalRealTimeTM`/`Plus` and `instTemporalLinearTM`
  `[propext, Classical.choice, Quot.sound]`, `instTemporalLinearPlus` `[propext, Quot.sound]`.
  The linearity profiles are heavier than the discarded design's `[propext]` TM figure, because a
  rule-valued field carries its whole body's cost; C2 is unaffected, since no pinned row reaches
  a linearity rule.
- **Scoped discharge**: `verify-touched.sh --task-dir ...` over this phase's own touched paths
  narrowed the run to 22 suites. This phase's Lean paths have no map row and no class row, so they
  were recorded as OWED in `records/full-sweep-owed.jsonl` and ran the `--cost-class free`
  fallback set — deferred to this invocation's once-per-batch close, never forgiven. That run
  reported 4 NEW failing suites, every one from the fallback set and none from a suite mapped to a
  path this phase touched: `test-return-meta-status-vocabulary` (a missing `assembled consulted`
  enum in the DEPLOYED `.claude/scripts` library — the dispatch's own deploy-freshness note
  records core as stale), `test-lint-postflight-boundary` (`skill-meta/SKILL.md` and
  `commands/task.md` absent from the deployed tree, same cause), `test-specs-artifact-corpus`
  (12 zero-length files, 11 of them pre-existing `.gitkeep` placeholders under `specs/archive/`)
  and `test-task-lookup-lib` (prints no `[FAIL]` standalone, so flaky under the concurrent
  battery). None is attributable to this phase.


---

### Phase 14: The leaf-closer capability class and its instance-absence diagnostic [COMPLETED]

**Goal**: `lclose`'s refusal comes from an absent capability instance rather than from a
language comparison, and the new refusal path has its own negative `#guard_msgs` coverage.

**Tasks**:
- [x] Declare the TM-only leaf-closer capability as its own class, per D7, with an instance in `Instances/TM.lean` only. *(deviation: altered — one file the list did not name had to move. The class is sited in `Boolean.lean` as the list directs, but its field must be the REFLECTIVE transfer `tautologyDerivableFc'`, which is `PropForm`-shaped, and `Boolean.lean` cannot state a field over the `Formula`-specific `PropForm.denote`. A field-free marker class was rejected as `Unit`-shaped under the vacuity prohibition. Resolved by adding a signature-generic `PropForm.denoteSig` plus a `denote_eq_denoteSig` bridge to `FormalSystem/Metalogic/Decidability/Propositional/PropForm.lean`, whose own import closure is a single line, `FormalSystem.Syntax.Formula`, so `Boolean.lean` gains nothing real. That path is outside this task's declared `file_scope` and was committed separately without `--task`)*
- [x] Replace `closeLeaf`'s `judgment.language == Language.tm` guard in `Close.lean` with an instance resolution whose failure is CAUGHT and reported, never leaked as a raw `synthInstance` error. Per D11's obligation 2, that resolution hangs off `Judgment.booleanInstance` — the frontend's single point of goal-derived instance resolution — and NOT off a failing native-constructor lookup: under Route 1 the structural steps resolve no instance at all, so a constructor lookup would never fail for a calculus that merely lacks the leaf-closer capability. This same edit retires the transitional `Judgment.language` accessor's last consumer in `Close.lean`.
- [x] Phrase the refusal so the existing fixture survives byte-identically at TM⁺, with the goal-derived half supplied by the resolved `Boolean` instance's `languageName`: a later language reaches the same arm and names itself correctly with no elaborator edit.
- [x] Add a negative `#guard_msgs` fixture for the new instance-absence path, as the task description requires for every new `throwError`. *(deviation: skipped — measured, no new `throwError` exists to cover. The replacement is one `throwError` at the SAME site and ordinal (`Close.lean#closeLeaf#1`) with a byte-identical rendered message, so `check-proof-mode-error-coverage.sh`'s site census is unchanged at 201 and the existing `ErrorTest.lean:179` fixture now exercises the instance-absence path itself. The manifest row's recorded template was updated from the literal `TM⁺` to the interpolated `{← judgment.languageName}`, and the checker PASSES against it — that re-pin is the mechanical evidence the name is goal-derived. A second fixture asserting the identical message would add no evidence. The fixture's preceding comment was rewritten to describe the new mechanism; the `#guard_msgs` assertion itself is untouched)*
- [x] Preserve the measured abstract-context behaviour: `contextEntries` throws on a context it cannot enumerate, and `closeLeaf` catches that and substitutes the empty array, discharging nothing and taking the plain nil-weakening path — which still closes any leaf whose own conclusion is a tautology. Do not convert that catch into a refusal.
- [x] Regenerate the inventory blocks, `--fix` and stage `status.typ`.

**Timing**: 1.5 hours

**Depends on**: 13

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build FormalSystem.Automation.ProofMode` covers `Close.lean` plus the enumerated dependents of the aggregator that imports it, and `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths covers the bookkeeping surfaces.

**Scope Hypothesis**: `Close.lean` carries 2 occurrences of the language-identity idiom at `3e96e5a35` and exactly one `throwError` reached by the language guard, so exactly one new negative fixture is owed. Confirm by re-reading `closeLeaf` and counting its `throwError` paths before editing.

**Files to modify**:
- `FormalSystem/Automation/ProofMode/Close.lean` - the language guard becomes an instance-absence check with a caught synthesis failure
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean` - gains the leaf-closer capability instance
- `FormalSystem/Theorems/ProofMode/Boolean.lean` - the capability class declaration
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` - a new negative fixture for the instance-absence path
- `FormalSystem/Automation/ProofMode/README.md` - regenerated inventory block
- `FormalSystem/Theorems/ProofMode/README.md` - regenerated inventory block
- `typst/generated/status.typ` - commit-blocking line-count surface; regenerated in this phase

**Verification**:
- Both guarded builds exit 0.
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0; the existing `lclose` refusal fixture passes byte-identically, and the one new negative fixture passes.
- A probe confirms that a goal in a third calculus reaches the instance-absence arm with a reported diagnostic, not a raw `synthInstance` error.
- Both measured abstract-context cases still close: a goal over an abstract context whose conclusion is a tautology, and one with a concrete head over an abstract tail.
- The three named `[propext]`-only rows — `basicMP`, `basicSplit`, `rewriteNested4` — are re-measured per row and still pin exactly `[propext]`. The new capability class is declared in `Boolean.lean`, so this phase touches the file whose instance profile the D11 obligation protects.
- `bash scripts/check-module-invariants.sh` read per-check: C1, C2, C3, C4, C26, C33, C38 and INV PASS; C5 and C16 baseline-unchanged.
- **Exit convention**: on a `partial` or `blocked` return, `.orchestrator-handoff.json` carries non-null `continuation_path` and `continuation_context` per `## Per-Phase Exit Convention`, naming whether the capability class, the instance, the caught-synthesis arm and the new negative fixture are each landed.

**WHAT LANDED IN DISPATCH 16** (Phase 14 closed, measured):

- `PropositionalClosure` declared in `Theorems/ProofMode/Boolean.lean`, carrying ONE field: the
  reflective transfer, `∀ {fc} (p : PropForm) (env : Nat → L), p.isTaut = true → D fc []
  (p.denoteSig env)`. The field is deliberately NOT a marker. `Boolean` already proves every
  classical implication/`⊥` tautology one at a time; what this field asserts is the strictly
  different thing `lclose` actually consumes — a single schema from a kernel-checked `isTaut`
  verdict to a closed derivation of the form's reflection. TM⁺ is refused for lacking that
  transfer, not for lacking propositional completeness, and the docstring says so.
- `noncomputable instance instPropositionalClosureTM` in `Instances/TM.lean`, the only instance of
  the class in the project, from `tautologyDerivableFc'` rewritten through
  `PropForm.denote_eq_denoteSig`. `noncomputable` is forced by `tautologyDerivableFc'` itself and
  is not the prohibited `Decidable`-valued shape: the `isTaut = true` hypothesis is load-bearing,
  passed straight through. Measured profile `[propext, Classical.choice, Quot.sound]`, which is
  the closer's own documented profile.
- `Close.lean`'s `unless judgment.language == Language.tm` is gone, replaced by
  `if (← judgment.propositionalClosure?).isNone`, with the synthesis failure CAUGHT inside the
  new `Meta.lean` accessor so no raw `synthInstance` error can leak. The module's `Language` open
  is removed with its last consumer, and `Close.lean` now carries ZERO occurrences of
  `Language.tm`, `Language.plus`, `== .tm` or `== .plus`.
- The refusal reads `lclose closes TM goals only; this goal is a {← judgment.languageName}
  derivation, which has no propositional closer yet`. `ErrorTest.lean:179` survives
  BYTE-IDENTICALLY, with its `TM⁺` now read off the goal's own `Boolean` instance. The literal
  `TM` in the fixed half is retained deliberately: it names the calculus the reflective kernel in
  `Metalogic.Decidability.Propositional.Kalmar` is stated for, a fact about this closer rather
  than a test on the goal, and a third calculus reaching this arm reads correctly as
  `this goal is a <its own name> derivation`.
- **Language-identity occurrences in `FormalSystem/Automation/ProofMode/`: 3 -> 2**, and both
  remaining are the `run_elab` compile-time validator loops at `Rewriting.lean:534` and `:564`,
  exempted by Precondition F's restated criterion. No elaborator anywhere in the directory
  dispatches on language identity.
- Both measured abstract-context cases still close, and the catch was NOT converted into a
  refusal: `CloseTest.lean:68` (abstract `Γ`, tautologous conclusion) and `:71` (concrete head
  over an abstract tail) both pass inside a green `lake build BimodalTest`.
- `lake build` and `lake build BimodalTest` each exit 0 with **zero errors and zero warnings**.
  `check-module-invariants.sh` per check: C1 (both), **C2 all fifty pinned axiom sets match
  baseline — so `basicMP`, `basicSplit` and `rewriteNested4` each still pin exactly `[propext]`
  although this phase declared a new class in `Boolean.lean`, which is this phase's own D11
  obligation discharged** — C3, C4, C26, C28 (0 warnings), C33 and C38 PASS. C5 and the C16 roots
  half remain at their pre-existing baseline.
- `check-proof-mode-error-coverage.sh`: PASS, 201 sites (131 COVERED, 69 UNREACHABLE,
  1 DYNAMIC) — the census is UNCHANGED from Phase 13's close, which is the measurement behind the
  skipped-fixture annotation above.

---

### Phase 15: The axiom-audit re-pin, the documentation, and the final gate [COMPLETED]

**Goal**: the one moved axiom row is re-pinned with its argument, every guide page and README
describes the interface, every generated surface is reconciled, and the complete gate set is
accounted for.

**Tasks**:
- [x] Re-pin `AxiomAuditTest.lean`'s `plusAlwaysCarry` row to its re-measured profile, with the argument written into the file's own docstring: which field was re-derived natively, what the old and new profiles are, and why a lighter profile is an improvement rather than a regression. The audit file's docstring already anticipates movement here; the re-pin must be explicit and argued, never silent. *(deviation: skipped — measured, no row moved and so nothing is re-pinnable. Re-measured independently of the pins by a compiled `#print axioms` probe over the seven rows: `plusAlwaysCarry` is `[propext, Classical.choice, Quot.sound]`, EXACTLY its pinned value. The cycle-1 decision anticipated a native re-derivation of TM⁺ instance fields that neither Route 1 nor D17 performs — TM⁺'s fields are each the transfer or primitive they already were — so the anticipated lightening never happened. Obligation R2 is discharged by the per-row re-measurement showing there is nothing to argue)*
- [x] Re-measure every other pinned TM⁺ row — `plusModal`, `plusModalKeeping`, `plusCases` — and confirm each is unchanged, recording the measurement. Any further moved row is re-pinned with its own argument in this same phase, EXCEPT the three rows D11's obligation protects (below), which are not re-pinnable here. *(all three unchanged, re-measured per row by the same probe: `plusModal` `[propext, Quot.sound]`, `plusModalKeeping` `[propext, Quot.sound]`, `plusCases` `[propext, Quot.sound]`. No further row moved, so the re-pin licence was never exercised)*
- [x] Re-measure `basicMP`, `basicSplit` and `rewriteNested4` by name as the final discharge of D11's obligation 1, recording each row's `#print axioms` output. Each must still pin exactly `[propext]`. These three are explicitly OUT of the "any further moved row is re-pinned" licence in the task above: a movement here means the interface reached the structural constructors after all, and it is raised as a finding rather than absorbed into a re-pin. *(D11 obligation 1 DISCHARGED, per row: `basicMP` `[propext]`, `basicSplit` `[propext]`, `rewriteNested4` `[propext]`. Re-measured twice — before and after Phase 15's relocation of the leaf-closer class — and identical both times, and `check-module-invariants.sh` C2 reports all fifty pinned axiom sets at baseline alongside it)*
- [x] Update `FormalSystem/Theorems/ProofMode/README.md` and `FormalSystem/Automation/ProofMode/README.md` prose: the interface classes, the per-language instance modules, and the removal of the name-pair mechanism. Remove the remaining `ruleName` mention. *(both updated. The `ruleName` mention went with the deleted `PlusTemporalLinearity.lean` paragraph; `Automation/ProofMode/README.md` lost three further stale claims the task list did not name — the linearity TM⁺ mirror, the `lclose` TM⁺ refusal mechanism, and `Carrying.lean`'s `Option Name × Name` per-language slot, which is now one generic `rule` plus a `bundle` resolved by `Judgment.carryBundle?`)*
- [x] Update the 12 guide pages under `docs/user-guide/proof-mode/` where they describe per-language rules or the name-pair dispatch, and `docs/user-guide/derivation-proof-mode.md`. *(deviation: altered — the Scope Hypothesis is REFUTED, measured. Grepping each of the twelve pages plus `derivation-proof-mode.md` for `ruleName`, `name pair`, a deleted `Plus*` module name or `per-language` returns ZERO hits on all thirteen: the guide never described the name-pair mechanism at all. A second, broader sweep for `TM⁺`/`both languages`/`each language`/`dispatch` found nine pages with hits, of which only FOUR made a claim this task falsified: `temporal-dense.md` and `temporal-rtime.md` ("the judgment's own language selects the rule"), `closing.md` (the `lclose` refusal mechanism) and `derivation-proof-mode.md` (the Foundations paragraph, which now describes the interface). The other five — `modal.md`, `modal-boolean.md`, `modal-temporal-boolean.md`, `temporal.md`, `goal-display.md` — name TM⁺ only as a LANGUAGE with operators TM lacks, which is still true, and are recorded as needing no change rather than edited to look touched, exactly as the hypothesis directs. Four FURTHER files outside the list were corrected: `TemporalTest.lean`, `TemporalZTimeTest.lean`, `TemporalRTimeTest.lean` and `TemporalDenseTest.lean` each carried a section docstring asserting `judgment.language.ruleName` dispatch, which no longer exists; their `#guard_msgs` assertions are untouched)*
- [x] Final regeneration pass: `lake exe mk_all --lib FormalSystem`, `bash scripts/check-module-invariants.sh --emit-inventory`, `bash scripts/typst-sync-check.sh --fix`. *(`lake exe mk_all --lib FormalSystem` reported `No update necessary` — the hand-edited root was already byte-current, which C33 independently confirms at 817 import lines. `--emit-inventory` rewrote the three ProofMode-facing blocks plus the new `Instances/README.md`; `typst-sync-check.sh --fix` PASS on all four checks)*
- [x] Record the headline measurements against the starting commit: the nine-file `Plus*.lean` total against 1613, the repo-wide `ruleName` count against 92, the `Automation/ProofMode/` language-identity count against 228, and the number of `#guard_msgs` fixtures changed against 193 total. *(recorded in the measurement block below)*

**Timing**: 2 hours

**Depends on**: 14

**Verification Tier**: full

**Scope Hypothesis**: twelve guide pages exist under `docs/user-guide/proof-mode/`, and not all twelve necessarily describe per-language rules or the name-pair dispatch — the hypothesis is that every one of them does, and a page that genuinely needs no change is recorded as such rather than edited to look touched. Measured at plan time by listing the directory; confirm by grepping each page for a language name or a rule-pair description before editing it.

**Files to modify**:
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` - the argued re-pin of the one moved row, with the argument in the file's docstring
- `FormalSystem/Theorems/ProofMode/README.md` - prose and regenerated inventory block
- `FormalSystem/Automation/ProofMode/README.md` - prose and regenerated inventory block
- `docs/user-guide/derivation-proof-mode.md` - interface description
- `docs/user-guide/proof-mode/boolean.md` - interface description
- `docs/user-guide/proof-mode/modal.md` - interface description
- `docs/user-guide/proof-mode/modal-boolean.md` - interface description
- `docs/user-guide/proof-mode/modal-temporal-boolean.md` - interface description
- `docs/user-guide/proof-mode/temporal.md` - interface description
- `docs/user-guide/proof-mode/temporal-boolean.md` - interface description
- `docs/user-guide/proof-mode/temporal-boolean-progress.md` - interface description
- `docs/user-guide/proof-mode/temporal-ztime.md` - interface description
- `docs/user-guide/proof-mode/temporal-dense.md` - interface description
- `docs/user-guide/proof-mode/temporal-rtime.md` - interface description
- `docs/user-guide/proof-mode/closing.md` - the leaf-closer capability class and its refusal
- `docs/user-guide/proof-mode/goal-display.md` - the goal-derived language name
- `README.md` - regenerated inventory block, if the whole-tree module counts moved
- `FormalSystem/Metalogic/README.md` - regenerated inventory block, if its counts moved
- `FormalSystem.lean` - final regenerated library root
- `typst/generated/status.typ` - commit-blocking line-count surface; final regeneration

**Verification**:
- `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0 and `-- build BimodalTest` exits 0, both unscoped — the final verification, not a phase-end scoped build.
- `bash scripts/check-module-invariants.sh`, read PER-CHECK against the Recorded Gate Baseline: C1, C2, C3, C4, C9, C14, C15, C21, C23, C26, C33, C36, C38 and INV PASS; C5 baseline-unchanged at its 4 findings in `BimodalLib/INDEX.md` and `docs/development/proof-mode-adequacy-perpetuity.md`; C16 baseline-unchanged at the one `BimodalLib.Diagnostics.Emit` docBlame entry. Never read by this script's exit code, which is 1 at the starting commit and stays 1.
- `bash scripts/typst-sync-check.sh` exits 0, all 4 checks green — an absolute criterion, legitimate because this gate IS green at the starting commit.
- `bash scripts/check-metalogic-cycles.sh` exits 0 — absolute, same reason.
- `bash scripts/check-header-attribution.sh` exits 0 with 0 unreviewed candidate pairs — absolute, same reason.
- `bash scripts/verify-all.sh` exits 0, or every non-zero sub-check is named and shown to be one of the two pre-existing baseline findings.
- The acceptance suite's `#guard_msgs` count is 193 plus the one new negative fixture from Phase 14, with exactly TWO fixtures changed from `3e96e5a35`: the `requireJudgment` message re-pin and the `plusAlwaysCarry` axiom row. Any third changed fixture is a finding.
- `basicMP`, `basicSplit` and `rewriteNested4` each pin exactly `[propext]`, re-measured per row and each named in the recorded measurement. This is stated separately from the fixture-count criterion above on purpose: a count criterion cannot distinguish WHICH rows moved, and the three rows D11 protects are exactly the ones a count-only guard let through once already.
- **Exit convention**: on a `partial` or `blocked` return, `.orchestrator-handoff.json` carries non-null `continuation_path` and `continuation_context` per `## Per-Phase Exit Convention`, naming which of the re-pin, the README prose, the twelve guide pages, the regeneration pass and the measurement record are done. This phase is the likeliest to run long and hand off mid-way, so the fields are least optional here.
- In-dispatch scoped obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this phase's own touched paths, with the complete deploy-tree gate set explicitly DEFERRED to the orchestration close rather than independently re-run here. The Lean gates named above are checks neither narrowing invocation can express, so they are run directly in this phase and recorded as the scoped discharge; they are never waived.


**WHAT LANDED IN DISPATCH 16** (Phase 15 closed, measured):

- **A layering obstruction Phase 14 did not anticipate, found by this phase's own gate and fixed
  here.** `scripts/check-metalogic-cycles.sh` assertion B reported exactly two SURPLUS upward
  edges, both from Phase 14: `Theorems.ProofMode.Boolean -> Metalogic.Decidability.Propositional.PropForm`
  and `Theorems.ProofMode.Instances.TM -> Metalogic.Decidability.Propositional.Kalmar`. The layer
  table in `scripts/measure-refactor-partitions.py` puts `Theorems` at 2 and `Metalogic` at 3, so
  a class in `Theorems/ProofMode/` reaching Metalogic is upward and refused — which is why
  `Close.lean`'s own long-standing import of the same subtree is fine: `Automation` is layer 3,
  BESIDE `Metalogic` rather than above it. The gate offered two remedies; RELOCATION was chosen
  over amending the layer table, because the table's own docstring records that a content
  judgement is deliberately not the rule and that its upward lines are "recorded, not excused".
  `PropositionalClosure`, `instPropositionalClosureTM` and `Judgment.propositionalClosure?` all
  moved into `Automation/ProofMode/Close.lean`, their single consumer, and the class's docstring
  states the measurement and the architectural cost: a further calculus's instance of THIS class
  must be declared at the Automation layer rather than in its own `Instances/` module, unlike
  every other interface class. That cost is intrinsic to a capability whose content is a
  Metalogic theorem. `PropForm.denoteSig` stays in `PropForm.lean`: a Metalogic module consumed
  by an Automation-layer class is intra-layer. After the relocation the gate exits 0 with the
  upward set exactly the recorded 10 lines.
- **HEADLINE MEASUREMENTS against `3e96e5a35`**, each re-derived at that commit from a `git
  archive` checkout rather than carried:
  - `Plus*.lean`: **1613 lines across 9 modules -> 466 lines across 2**, a 71% reduction. The two
    survivors are `PlusRules.lean` (TM⁺'s own calculus plumbing and instance-field supplier) and
    `PlusModal.lean` (its possibility and carrying schemata); neither is a rule copy.
  - `grep -ro 'ruleName' FormalSystem/`: **92 -> 4**, and all four are unrelated `let ruleName :=`
    locals in `Automation/ProofMode/Temporal.lean`. `Language.ruleName` is deleted; the `Language`
    inductive stays, because `FormulaPositions.lean` parameterizes nine declarations by it.
  - Language-identity occurrences in `FormalSystem/Automation/ProofMode/`: **14 -> 4**. The plan's
    recorded baseline of 228 is NOT reproducible with this pattern
    (`grep -rno 'Language\.tm\|Language\.plus\|== \.tm\|== \.plus'`); 14 is the measured
    figure at that commit and is what the 4 should be read against. All four remaining are the two
    `run_elab` compile-time validator loops at `Rewriting.lean:534` and `:564`, two occurrences
    each, exempted by Precondition F's restated criterion. **No elaborator dispatches on language
    identity anywhere in the directory.**
  - `#guard_msgs` in `Tests/BimodalTest/Automation/ProofMode/`: **193 -> 193, unchanged.** Exactly
    THREE pinned expectations differ from `3e96e5a35`, and the plan's Phase 15 criterion naming
    two is wrong on both counts — Phase 13's own enumeration is the accurate one and matches:
    `expected a native TM or TM⁺ derivation goal` -> `expected a native derivation goal`,
    `settled possibility requires TM⁺` -> `settled possibility requires a settledness operator,
    which TM does not have`, and `settledness requires the TM⁺ language` -> `settledness requires
    a settledness operator, which TM does not have`. `plusAlwaysCarry`, which that criterion
    expected to move, did NOT move.
- **Per-row axiom re-measurement**, by a compiled `#print axioms` probe independent of the pins,
  run twice (before and after the relocation) with identical results: `basicMP` `[propext]`,
  `basicSplit` `[propext]`, `rewriteNested4` `[propext]` — D11 obligation 1 discharged —
  `plusAlwaysCarry` `[propext, Classical.choice, Quot.sound]`, `plusModal`, `plusModalKeeping` and
  `plusCases` each `[propext, Quot.sound]`. Every one at its pinned value; nothing re-pinned.
- **Final gate set, read per check.** `lake build` and `lake build BimodalTest` each exit 0 with
  **zero errors and zero warnings**. `check-module-invariants.sh`: C1 (both), C2 (all fifty pinned
  axiom sets at baseline), C3, C4, C9, C14, C15, C21, C23, C26, C28, C33, C36a, C36b, C38 and INV
  all PASS; C5 FAIL at its pre-existing 4 findings in `BimodalLib/INDEX.md` and
  `docs/development/proof-mode-adequacy-perpetuity.md`, and the C16 roots half FAIL at the one
  pre-existing `BimodalLib.Diagnostics.Emit docBlame` entry outside the FormalSystem closure.
  `typst-sync-check.sh` exits 0, all 4 checks green. `check-metalogic-cycles.sh` exits 0.
  `check-header-attribution.sh` exits 0 with **0 unreviewed candidate pairs** — two were cleared
  by appending the contributor to `Congruence/Temporal.lean` and `RuleRegistry.lean`.
  `check-proof-mode-error-coverage.sh` PASS, 201 sites (131 COVERED, 69 UNREACHABLE, 1 DYNAMIC).
- **`verify-all.sh` exits 1 with THREE non-zero sub-checks, which is one more than this phase's
  criterion anticipated; each is named and shown to predate this dispatch.**
  (1) `check-module-invariants.sh` — the two baseline findings above.
  (2) `readme-lint.sh` — 8 new stale dates, every one in a directory last changed 2026-11-26 or
  2026-11-28, before this dispatch, and none in a directory this task touched
  (`Metalogic/Conservativity`, `Metalogic/Expressiveness`, `Metalogic/SoundnessLemmas`,
  `Metalogic/WeakCanonical`, `NomicLanguage`, `SourceLanguage`). This phase CLEARED its own share
  of that gate: the missing `Theorems/ProofMode/Instances/README.md` — debt this task incurred
  when Phase 1-2 created the directory — was written, and 13 stale stamps were refreshed on the
  READMEs whose blocks this dispatch regenerated or whose prose it reviewed, taking the gate from
  1 missing + 21 new stale to 0 missing + 8 new stale. `FormalSystem/README.md` was deliberately
  NOT bumped: its stamp line asserts `readme-lint.sh` exit 0, `check-paper-definitions.sh` exit 0
  and C1-C37 all-green, three claims that do not currently hold, so refreshing it would assert
  something false. Two further READMEs (`Automation/README.md`,
  `Metalogic/Decidability/README.md`) were reviewed against their directories and bumped;
  neither's content was falsified by this task.
  (3) `check-paper-definitions.sh` — 24 recorded definitions drifted against
  `/home/benjamin/Philosophy/Papers/PossibleWorlds/JPL/possible_worlds.tex`, an external working
  tree outside this repository that this task never touched; the measured diffs are `enumerate`
  option formatting (`[wide=0pt, labelsep=.1in, itemsep=.075in]` -> `[named]`).
- **Scoped discharge.** `verify-touched.sh --task-dir ...` was run over this phase's own touched
  paths; it narrowed to 22 suites and ran the `--cost-class free` OWED fallback set for the Lean
  and docs paths that have no map or class row, recording them in
  `records/full-sweep-owed.jsonl` as deferred to this invocation's once-per-batch close. Five NEW
  failing suites across this dispatch's two invocations, every one under `.claude/scripts/tests/`
  and none mapped to a path this task touched: `test-return-meta-status-vocabulary` and
  `test-lint-postflight-boundary` (the DEPLOYED `.claude/` core extension is stale, which the
  dispatch's own deploy-freshness note records — a missing `assembled consulted` enum and two
  absent deployed files), `test-lint-dead-command-recommendations` (an external-source-store lint
  fixture), `test-specs-artifact-corpus` (12 zero-length files, 11 of them pre-existing
  `.gitkeep` placeholders under `specs/archive/`) and `test-task-lookup-lib` (prints no `[FAIL]`
  standalone, so flaky under the concurrent battery). The Lean gates this phase's criterion names
  as inexpressible by either narrowing form were run DIRECTLY and are recorded above.
- A transient `python3: command not found` on all three heredocs of the FIRST
  `check-metalogic-cycles.sh` invocation was a one-off PATH glitch, not a finding: `python3`
  resolves to `/home/benjamin/.nix-profile/bin/python3`, the script sets no `PATH`, and an
  immediate re-run produced the real verdict. Recorded so a future reader does not chase it.

---

## Testing & Validation

- [ ] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build` exits 0.
- [ ] `bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build BimodalTest` exits 0.
- [ ] Every `#guard_msgs` fixture and pinned axiom row differing from its state at `3e96e5a35` is on this enumeration, each argued where it is named; a fixture differing that is not on the list is a finding, not a re-pin. The list is maintained here as rows are measured, rather than frozen at a count — the count "two" was the original criterion and could not express the argued re-pins D4's split reading and D15's `always` split both require:
  1. `ErrorTest.lean`'s `requireJudgment` message (D4; landed in Phase 11).
  2. `ModalTest.lean`'s `settledness requires the TM⁺ language` diagnostic (D4; landed in Phase 12, argued in its OPEN ITEM 4).
  3. `ModalTest.lean`'s `settled possibility` diagnostic (D4; same).
  4. `AxiomAuditTest.lean`'s `plusAlwaysCarry` row (D5; Phase 15).
  5. Each TM temporal row D15's per-row gate measures strictly lighter after the `always` split, `temporalK` being the named expected case — appended with its measurement as it is re-pinned, never in advance.
- [ ] `basicMP`, `basicSplit` and `rewriteNested4` each pin exactly `[propext]`, named and re-measured per row — D11's obligation 1, and a criterion the fixture count above cannot express.
- [ ] Zero occurrences of `Language.ruleName`, `Language.tm`, `Language.plus`, `== .tm` and `== .plus` remain in `FormalSystem/Automation/ProofMode/`.
- [ ] Every one of the nine `Plus*.lean` rule-copy modules is deleted; `PlusRules.lean` remains as TM⁺'s calculus plumbing.
- [ ] Each generic rule has at least one `example` per language that applies it through one code path, naming no language.
- [ ] The leaf-closer refusal and the new instance-absence path each have `#guard_msgs` coverage.
- [ ] `check-module-invariants.sh` read per-check against the Recorded Gate Baseline, with C5 and C16 baseline-unchanged.
- [ ] `typst-sync-check.sh`, `check-metalogic-cycles.sh` and `check-header-attribution.sh` each exit 0.

## Artifacts & Outputs

- `FormalSystem/Theorems/ProofMode/Boolean.lean`, `Modal.lean`, `Temporal.lean`, `TemporalLinearity.lean`, `ModalBoolean.lean`, `TemporalBoolean.lean`, `ModalTemporalBoolean.lean`, `TemporalZTime.lean`, `TemporalDense.lean`, `TemporalRTime.lean` — one class per family and interaction, each pure rule proved once.
- `FormalSystem/Theorems/ProofMode/TMRules.lean` — new; TM's instance-field suppliers, mirroring `PlusRules.lean`.
- The capability classes the axiom audit forced out of the family classes, each sited beside the family it serves and each with its own measured docstring: `BooleanTransform` and `ConjElim` on the Boolean side, `TemporalAlways` and `TemporalDiscrete` on the temporal side, and the leaf-closer class of D7. A capability class is the interface's refusal mechanism as well as its axiom boundary: a calculus lacking the capability supplies no instance, and the elaborator's diagnostic reports instance absence.
- `FormalSystem/Theorems/ProofMode/Instances/TM.lean`, `Instances/Plus.lean`, `Instances.lean` — new; the two languages as instances, sited so a further language adds a module and changes none.
- Nine deleted `Plus*.lean` rule-copy modules, from a measured 1613-line starting total.
- `FormalSystem/Automation/ProofMode/*.lean` — elaborators resolving the instance from the goal, with the structural judgment reader and the goal-derived language name.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`, `AxiomAuditTest.lean` — one re-pinned message, one re-pinned and argued axiom row, one new negative fixture.
- Twelve guide pages, `docs/user-guide/derivation-proof-mode.md`, and both ProofMode READMEs.
- Regenerated: `FormalSystem.lean`, `typst/generated/status.typ`, every generated inventory block.

## Rollback/Contingency

Every phase commits once, green, at its own boundary, so the cheapest contingency is to stop at
the last green phase and leave the task `[PARTIAL]`: D3's reduce-then-delete order means every
intermediate state has both languages working, the acceptance suite passing, and no half-deleted
module. There is no intermediate state in which TM⁺ has lost a rule it still needs.

If a phase must be reverted after its commit, take a durable, non-reverting checkpoint first —
`bash .claude/scripts/git-snapshot.sh 952 --no-revert` — and then revert that phase's commit
alone. A genuine working-tree rollback that would discard uncommitted work uses the
snapshot-then-rollback recipe in `context/contracts/recovery.md`'s rollback rung, with its
out-of-scope override flag where the revert must reach beyond this task's declared file scope;
`scripts/check-module-invariants.sh` and `typst/generated/status.typ` both sit outside the
originally declared two directories, so that flag is likely to be needed.

Two contingencies are branch points rather than reverts. If re-deriving a TM⁺ field natively
moves a pinned row this plan has not pre-authorized, the phase records the measurement and
re-pins with its own argument in that same phase rather than reverting to the transfer route —
the relayed decision chose native re-derivation knowing rows would move. **Three rows are carved
out of that licence**: `basicMP`, `basicSplit` and `rewriteNested4` are protected by D11's
obligation 1 and are never re-pinned under this contingency. A movement in any of the three
means the interface reached the five structural constructors despite D11, which is a design
finding to raise, not a measurement to absorb. If the leaf-closer
capability's byte-identical refusal proves unreachable under the chosen split reading, that
phase is marked `[BLOCKED]` and raised, never resolved by silently re-pinning the fixture.

## Lean Challenge Statements

<!-- lean-challenge-statements:none -->

This plan declares zero Lean goals deliberately. Its deliverables are classes, instances and
derivation-term `def`s, not theorems with pinnable signatures, and the architecture record's
binding instruction is to extract the interface from the rule set as it stands rather than
design it ahead. Pinning a field set or a generic rule signature now would manufacture exactly
the plan-compliance trap the Statement Fidelity rule exists to catch: a recorded statement that
is wrong because it was written before the extraction that determines it, forcing a `[BLOCKED]`
escalation on work that is correct. The equivalent pinning this task does carry is mechanical
and already in the tree — the 193 `#guard_msgs` acceptance fixtures and the pinned `#print
axioms` rows, against which exactly two changes are pre-authorized and argued above. The
`- **Goals**:` block above accordingly names zero identifiers, as the zero-goal marker requires.
