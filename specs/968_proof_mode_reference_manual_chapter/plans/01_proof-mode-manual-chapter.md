# Implementation Plan: Proof Mode Reference-Manual Chapter

- **Task**: 968 - Proof mode reference manual chapter
- **Status**: [NOT STARTED]
- **Effort**: 8.25 hours
- **Dependencies**: `proof_mode_reprove_temporal_slice` (hard) and `proof_mode_abstract_frontend_interface` (sequencing) — both verified `[COMPLETED]` by the research phase
- **Research Inputs**: specs/968_proof_mode_reference_manual_chapter/reports/01_proof-mode-reference-manual-chapter.md
- **Artifacts**: plans/01_proof-mode-manual-chapter.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: typst
- **Lean Intent**: false
- **Starting commit**: `27d549607` ("task 968: complete research")

## Overview

Add one new Typst chapter, `typst/chapters/p4-proof-mode.typ`, to the compiled reference
(`typst/BimodalReference.typ`, Part II: Applications), stating the derivation rules the
`FormalSystem/Automation/ProofMode/` tactics implement, the scope-safety guarantee, and the frame
restriction each rule carries — every rule grounded in a named declaration under
`FormalSystem/Theorems/ProofMode/`. The chapter is organized exactly as
`records/proof-mode-architecture.md` prescribes: three tiers first, then one section per pure
operator family, then one per interaction, then the frame-specific rules, with the purity
convention stated explicitly and logical rewriting's congruence step and polarity table included
(logical rewriting is merged). Done when the book compiles, `scripts/typst-sync-check.sh` stays
green, `.claude/scripts/typst-element-lint.sh` reports no placement failure, and
`.claude/scripts/chapter-quality-check.sh` reports zero BLOCKING findings for the new file.

### Research Integration

The research report supplies this plan's section order (its Finding 2, taken from
`records/proof-mode-architecture.md`), its registration point (Finding 7), its gate inventory
(Finding 8), the scope-safety source prose (Finding 4), and the congruence/polarity grounding
(Finding 5). Its Finding 3 grounding table is used as a *starting candidate list only*, not as
fact: Phase 1 re-derives it against live source, because plan-time spot checks found it partly
inaccurate (see `## Premise Re-Validation`). Its Recommendation 2 (build a generated module map
for `FormalSystem/Theorems/ProofMode/` via `scripts/typst-module-map.sh`) is rejected on
measurement, also recorded below.

### Prior Plan Reference

No prior plan. This is the task's first planning round.

### Roadmap Alignment

This dispatch carried no `roadmap_path`, and `specs/ROADMAP.md` was not consulted. The task's own
milestone anchor is M15 ("Reference-manual chapter") in `records/proof-mode.md`, whose stated
"Done when" — a chapter under `typst/` that states the rules the tactics implement and the
scope-safety guarantee, compiles, and passes the chapter-quality check — this plan's final phase
discharges verbatim.

## Premise Re-Validation

The dispatch description's measurable claims were checked against the prior research artifact and
against live state at the starting commit. Results, stated even where they only confirm the
description:

1. **"The paper sources under `typst/` do not mention the derivation proof mode" — CONFIRMED
   independently.** `grep -rl 'ProofMode' typst/` returns zero files (not only zero under
   `typst/chapters/`, which is what the report measured).
2. **"Ground every stated rule in a named declaration under `FormalSystem/Theorems/ProofMode/`"
   — the premise holds, but the research report's specific name mapping does NOT.** Verified by
   grep over live source: `universalKeep` and `existentialKeep` do not exist anywhere in the
   tree; `alwaysPast`, `alwaysMp`, `sometimesCases`, `forwardInvariantRule`,
   `untilInductionRule`, `denseAllFuture`, `priorUGap` and their neighbours exist as `def`s in
   `FormalSystem/Theorems/ProofMode/Instances/TM.lean`, not in the family modules the report
   assigned them to; `boxKeep`/`diamondKeep` exist in `PlusModal.lean` and `Instances/TM.lean`;
   the frame-class interface names are `TemporalDiscrete`, `TemporalDense`, `TemporalRealTime`
   (with `DenseStep` and `RTimeStep` as structures), not the report's `Discrete`/`DenseStep`/
   `RTime`; `TemporalAlways` is a class the report omits; and `TMRules.lean` is a module the
   report's inventory omits entirely. The dispatch's requirement is therefore satisfiable, but
   only against a freshly derived table — which is why Phase 1 exists and why no later phase may
   cite the report's table directly.
3. **"`chapter-quality-check.sh` reports no blocking finding for it" — achievable, but only
   under two authoring constraints, measured at the starting commit.** All 17 existing chapters
   under `typst/chapters/` produce blocking findings (279 in total), and every single one is
   Rule 1.3 (citation-key resolution); zero are Rules 1.2, 1.5 or 3.2. A probe file established
   the exact behaviour: a clean bibliography key (`@gabbay1994`) PASSES, a Typst label
   cross-reference (`@sec:...`) FAILS, and a real key with sentence punctuation abutting it
   (`@kamp1971formalproperties.`) FAILS. The new chapter can reach zero BLOCKING findings by
   avoiding `@`-prefixed cross-references and by never letting punctuation abut a citation key
   (see `## Decisions`). The checker's treatment of `@sec:` references is a defect in a
   source-store-owned script and is explicitly out of this task's scope.
4. **`scripts/typst-module-map.sh` cannot be "pointed at `FormalSystem/Theorems/ProofMode/`".**
   Read at the starting commit: its row globs (`FormalSystem/Automation/Tactics/*.lean`,
   `FormalSystem/Automation/ProofSearch/*.lean`, `FormalSystem/Automation/SuccessPatterns.lean`)
   and its output path (`typst/generated/automation-module-map.typ`) are hard-coded; it accepts
   only `--json` and takes no directory argument. The research report's Recommendation 2
   presupposes an interface that does not exist, so the alternative it offered — state no counts
   at all — is the only available option and is adopted.
5. **Gate baselines at the starting commit** (measured, not assumed): `typst compile --root ..
   BimodalReference.typ` succeeds in ~1.5s; `scripts/typst-sync-check.sh` PASSES all four checks
   (893 backtick candidates, 0 violations); `.claude/scripts/typst-element-lint.sh` on
   `typst/chapters/p4-proof-automation.typ` reports 0 failures and 1 advisory;
   `.claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 .` PASSES. The full shell battery
   is NOT green — see `## Risks & Mitigations` and Phase 6's baseline-relative criterion.

## Goals & Non-Goals

**Goals**:

- One new chapter, `typst/chapters/p4-proof-mode.typ`, included in `typst/BimodalReference.typ`
  immediately after `chapters/p4-proof-automation.typ`.
- Section order exactly as `records/proof-mode-architecture.md` prescribes: three tiers; pure
  families (Boolean, Modal, Temporal); interactions (`ModalBoolean`, `TemporalBoolean`,
  `ModalTemporalBoolean`); frame-specific rules (`TemporalZTime`, `TemporalDense`,
  `TemporalRTime`).
- Every rule named in the dispatch stated with its premises and conclusion, its grounding
  declaration, and its frame restriction: context substitution, cut, generalized K per universal
  operator, temporal bind and progress, integer-time invariance, S5-aware and cross-modal
  scopes, always and sometimes, linearity cases, Until and Since introduction, unfolding and
  induction, and the Dense and RTime rules.
- The purity convention stated as a convention ("a rule's statement names only the operators of
  its family"), plus the one-way relation to semantic truth.
- The scope-safety guarantee (a hypothesis keeps its source context in its type) stated and
  grounded.
- Logical rewriting's per-operator congruence step and the polarity table.
- A discoverable `== Open Questions` section carrying the mode's known reach gaps.
- Zero BLOCKING findings from `.claude/scripts/chapter-quality-check.sh` for the new file, a
  green `typst compile`, a still-green `scripts/typst-sync-check.sh`, and no placement failure
  from `.claude/scripts/typst-element-lint.sh`.

**Non-Goals**:

- No change to any Lean source. This task documents the rule set; it does not alter, add, or
  rename a declaration.
- No change to `typst/chapters/p4-proof-automation.typ`. Its scope statement already excludes
  `ProofMode/`, so there is nothing to reconcile.
- No fix to `chapter-quality-check.sh`'s Rule 1.3 treatment of Typst label references. That
  script is a deployed copy of a source-store file (`.claude/scripts/**`), and a task whose edit
  target is a source-store path must be sited in the repository that holds the source store —
  not here. Recorded as a recommended follow-up in the task's completion summary.
- No generated module/line-count table for `FormalSystem/Theorems/ProofMode/`, and no counts of
  any kind in the chapter (see `## Decisions`).
- No back-reference added from any other chapter to the new one.
- No reconciliation of `typst/chapters/README.md`'s pre-existing gaps (its inventory table is
  already missing eight chapters); the new chapter's own row is added, nothing more.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A cited declaration name does not resolve, failing `typst-sync-check.sh` Check 1 or chapter-quality Rule 1.2 | M | M | Phase 1 derives every name from live source and Phase 1's own verification re-greps each one; every later phase re-runs Check 1 before closing |
| A backticked expository phrase (a turnstile form, a type signature) resolves against nothing and so fails Check 1 | M | M | Check 1 accepts a whitelist entry; Phase 6 adds entries to `typst/sync-check-whitelist.txt` only for genuine exposition, each with the inline comment that file's header requires, never for a declaration name |
| The chapter reads as a flat rule dump rather than a manual chapter, failing the JUDGED presentation rules | M | M | Every `==`/`===` section opens with prose stating its reader need (also required by the placement lint), and rules are stated as `#definition` blocks in the established style of `typst/chapters/03-proof-theory.typ` |
| The full shell battery is red at the starting commit (5 failing suites), so a post-change run cannot be read as an absolute pass | M | H (measured) | Phase 6's criterion is baseline-relative against the recorded measurement below; the complete set is discharged at the orchestration close |
| A sibling task in this cycle lands a conflicting edit | L | L | The two concurrent siblings' declared scopes are Lean and `docs/` paths only; no sibling declares any `typst/**` path. Re-read each file immediately before editing anyway, and stage only this task's own files |
| The report's grounding table is used verbatim by a later phase, re-introducing the names that do not exist | H | M | Phase 1's derived table is the single citation source for Phases 3-5, and the report's table is marked superseded in that record |

## Decisions

1. **File the chapter as `typst/chapters/p4-proof-mode.typ`, included after
   `chapters/p4-proof-automation.typ` and before `chapters/p4-dataset-pipeline.typ`.** This is
   the literal reading of the dispatch's "alongside `typst/chapters/p4-proof-automation.typ`",
   and Part II's own stated scope ("the proof-automation tactics, ...") already covers the
   material by subject.
2. **No counts, versions, or hashes anywhere in the chapter.** Chapter-quality Rule 1.4 is
   BLOCKING/JUDGED, the generator that would make a count checkable cannot be pointed at
   `FormalSystem/Theorems/ProofMode/` (see `## Premise Re-Validation` item 4), and the module
   READMEs' own line counts are regenerated and will drift. The chapter cites declaration
   *names*, which are structural, and says "every" or "both" where a reader would otherwise want
   a number.
3. **No `@`-prefixed references in the chapter, and no punctuation abutting a citation key.**
   Measured: `@sec:...` label references and `@key.` forms both produce BLOCKING Rule 1.3
   findings, and the task's DONE WHEN admits none. Cross-chapter pointers are written in prose
   ("the proof-theory chapter") instead. Defining a `<sec:...>` label on the chapter heading is
   unaffected and is kept, so a later chapter can reference it once the checker is fixed.
4. **`typst/chapters/README.md`'s new row is added in the final phase, not the first.** Measured:
   `suite_selection_select` maps that markdown file to a large real suite set while every `.typ`
   and `specs/**` path in this plan maps to none. Putting the README edit in the final phase
   (which declares `full` and carries no `Tier Justification`) keeps every non-final phase's
   selector output sentinel-only, so each non-final justification can name its covering check
   honestly instead of reproducing a mixed suite list.
5. **State the TM⁺ reduction precisely rather than as a blanket claim.** The chapter says that
   every duplicated TM⁺ rule proof is gone and every pure rule is proved once over an interface
   class, and that two `Plus`-prefixed modules remain by design — `PlusRules.lean` as TM⁺'s
   calculus plumbing and instance-field supplier, `PlusModal.lean` as its stability/possibility
   schemata — rather than asserting that no TM⁺ module remains.
6. **File `TemporalLinearity` inside the Temporal family section, not as a fourth frame-class
   section.** It carries no `FrameClass ≤ fc` certificate, so by the architecture record's own
   frame-class axis it is not frame-specific.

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

Phases within the same wave can execute in parallel. This plan is fully sequential: Phases 2-6
all edit one chapter file, so no two of them may run concurrently.

### Phase 1: Derive the Verified Rule-Grounding Table [NOT STARTED]

**Goal**: Produce a single durable table mapping every rule the dispatch names to a declaration
that exists in live source, its owning module, its interface class, and its frame-class
certificate — superseding the research report's table, which was measured partly inaccurate.

**Tasks**:

- [ ] Read `records/proof-mode-architecture.md`'s `## Three tiers`, `## Operator families`
      (including `### Families`, `### Interactions`, `### Frame class`, `### Logical rewriting`)
      sections in full; these fix the chapter's structure and the purity convention's wording.
- [ ] Read `FormalSystem/Theorems/ProofMode/README.md`, `Congruence/README.md` and
      `Instances/README.md` for the module-by-module inventory, treating declaration *names* as
      the content to extract and ignoring their line-count figures.
- [ ] Extract, mechanically, every class and class field per module: grep the `class`/`structure`
      declarations across `FormalSystem/Theorems/ProofMode/*.lean` and their field lines, and
      every top-level `def`/`theorem` in `Instances/TM.lean` and `Instances/Plus.lean`.
- [ ] For each of the dispatch's named rules — context substitution, cut, generalized K per
      universal operator, temporal bind, temporal progress, integer-time invariance, S5-aware
      scopes, cross-modal scopes, always, sometimes, linearity cases, Until introduction, Since
      introduction, unfolding, induction, the Dense rules, the RTime rules — record: the rule's
      informal statement, the interface class field it is a field of (where it is one), the
      concrete declaration name a reader can grep, the owning module path, and the frame-class
      premise it carries (`Base` where none).
- [ ] Verify each recorded name resolves: for every name in the table, confirm a grep hit in
      live, non-`Boneyard` Lean source, and note which of `typst-sync-check.sh` Check 1's three
      resolution routes will accept it (whitelist / literal scan / namespace-aware dotted name).
- [ ] Record, in the same file, the scope-safety grounding (`ctxLift`, `context_weaken_head`,
      `substContext` and the `docs/user-guide/derivation-proof-mode.md` section that states the
      guarantee in reader-facing prose) and the congruence grounding (`Congruence/Basic.lean`'s
      `Step` structure and its `flips` field, plus the per-family congruence modules).
- [ ] Mark explicitly, at the top of the record, that the research report's Finding 3 table is
      superseded by this one and must not be cited by a later phase.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: The phase's only touched path is a new markdown record under `specs/**`,
which `suite_selection_select` maps to no suite and which the task-reference lint exempts by
design, so the covering check is the `prose` row's diff read-through plus the per-name grep
confirmation the task list already requires.

**Scope Hypothesis**: The dispatch names 17 distinct rule items (counted above) and this phase
asserts that each resolves to at least one live declaration under
`FormalSystem/Theorems/ProofMode/`. Confirm by grepping every recorded name in live source
before closing the phase; if an item resolves to nothing, record it as a gap in the record file
and route it to the chapter's `== Open Questions` section in Phase 5 rather than inventing a
name.

**Files to modify**:

- `specs/968_proof_mode_reference_manual_chapter/records/rule-grounding-table.md` - new durable
  record: the verified rule → declaration → module → interface class → frame-restriction table,
  plus the scope-safety and congruence groundings and the supersession note

**Verification**:

- The record file exists, is non-empty, and has one row per dispatch-named rule item.
- Every declaration name in the table produces a grep hit in live, non-`Boneyard` Lean source
  under `FormalSystem/`.
- No row cites `universalKeep` or `existentialKeep` (measured absent), and no row attributes a
  declaration to a module that does not contain it.

---

### Phase 2: Chapter Scaffold, Registration, and the Opening Sections [NOT STARTED]

**Goal**: Create the chapter with its full heading skeleton and its three opening sections (the
three tiers, scope safety, how rules are filed), register it in the book, and establish that it
compiles.

**Tasks**:

- [ ] Re-read `typst/BimodalReference.typ` immediately before editing (concurrent siblings).
- [ ] Create `typst/chapters/p4-proof-mode.typ` with the house preamble: a header comment naming
      the ground-truth sources, `#import "../template.typ": *`, the `= The Derivation Proof Mode
      <sec:proof-mode>` heading, and a `#chapter-header(description:, dependencies:)` call in the
      style of `typst/chapters/p4-proof-automation.typ`.
- [ ] Lay out the complete `==` heading skeleton in the architecture record's order: The Three
      Tiers; Scope Safety; How Rules Are Filed; The Boolean Family; The Modal Family; The
      Temporal Family; Modal with Boolean; Temporal with Boolean; Modal with Temporal with
      Boolean; Integer-Time Rules; Dense-Time Rules; Real-Time Rules; Frame Restrictions;
      Logical Rewriting; Open Questions. Give each heading one line of opening prose stating
      what it covers and what it lets the reader do, so the placement lint and JUDGED Rule 2.2
      are satisfied from the start.
- [ ] Write `== The Three Tiers` in full: the views tier (`lunfold`/`lfold`, formula equalities,
      no axiom/rule/context/frame class), the derivation tier (this chapter's subject: scopes,
      cases, rewriting under operators, closing leaves, producing `DerivationTree`), the
      semantic tier, and the one-way relation — soundness carries a derivation to truth, never
      the reverse, and nothing semantic stands in for a derivation.
- [ ] Write `== Scope Safety` in full: a hypothesis keeps its source context in its type; a
      hypothesis from an outer context is rejected inside a new scope rather than silently
      weakened; ground it in `ctxLift`, `context_weaken_head` and `substContext`, and cite
      `docs/user-guide/derivation-proof-mode.md` for the reader-facing statement and the `lstate`
      marking that demonstrates it.
- [ ] Write `== How Rules Are Filed` in full: the two axes (operator family / interaction, and
      frame class as a suffix); the purity convention stated as a convention — a rule's
      statement names only the operators of its family, a foreign connective may appear freely in
      its premises, a rule is filed by what it builds; every interaction includes Boolean; each
      family carries both polarities; and the one-rule-proved-once-over-an-interface-class
      arrangement with TM and TM⁺ as instances, stated per Decision 5.
- [ ] Insert `#include "chapters/p4-proof-mode.typ"` into `typst/BimodalReference.typ` directly
      after the `chapters/p4-proof-automation.typ` include and before
      `chapters/p4-dataset-pipeline.typ`.
- [ ] Observe Decisions 2 and 3 throughout: no counts, no `@`-references.

**Timing**: 1.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: Both touched paths are `.typ` sources that `suite_selection_select` maps
to no suite, so the covering check is the single-document build named by the `local` row —
`cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf` — together
with `bash scripts/typst-sync-check.sh` for backtick-name resolution.

**Files to modify**:

- `typst/chapters/p4-proof-mode.typ` - new chapter: preamble, chapter header, full heading
  skeleton with opening prose, and the three opening sections written in full
- `typst/BimodalReference.typ` - one `#include` line added to Part II

**Verification**:

- `cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf` exits 0.
- `bash scripts/typst-sync-check.sh` exits 0 (all four checks green, as at the starting commit).
- `bash .claude/scripts/typst-element-lint.sh --verbose typst/chapters/p4-proof-mode.typ` reports
  zero placement failures.
- `bash .claude/scripts/chapter-quality-check.sh --verbose typst/chapters/p4-proof-mode.typ`
  reports zero BLOCKING findings.
- Every `==` heading listed in the task list is present, in that order, each followed by prose
  rather than by a semantic element.

---

### Phase 3: The Pure Operator Families [NOT STARTED]

**Goal**: State every pure rule of the Boolean, Modal, and Temporal families, each with its
premises and conclusion, its grounding declaration from Phase 1's table, and its frame
restriction.

**Tasks**:

- [ ] Re-read `typst/chapters/p4-proof-mode.typ` immediately before editing.
- [ ] `== The Boolean Family`: assumption and cut; context substitution and the context-handling
      rules (`context_refl`, `context_nil`, `context_cons`, `context_weaken_head`,
      `substContext`); introduction and elimination per connective, naming the `Boolean`,
      `BooleanTransform` and `ConjElim` interface classes and what each supplies.
- [ ] `== The Modal Family`: the generalized K core as scope introduction (from a context of
      `□`-facts to a `□`-conclusion), stated once per universal operator and instantiated at
      TM's `□` and TM⁺'s `□` and `⊡`; the existential duals; T, 4 and 5 for both operators; the
      S5-aware scope rules (`boxKeep`, `diamondKeep`) and the `□`-gives-`⊡` inclusion; name the
      `Modal` interface class and its field structure.
- [ ] `== The Temporal Family`, with `===` subsections: scope introduction for `G` and `H` and
      the existential duals; temporal bind; guard and event monotonicity; whole-judgment time
      reflection; `=== Always and Sometimes` (the always/sometimes rules and their introduction
      and case forms, naming the `TemporalAlways` class); `=== Until and Since Introduction`;
      `=== Linearity Cases` (`futureCases`, `pastCases`, `untilCases`, `sinceCases` and the
      `TemporalLinear` class), stated here rather than as a frame-class section per Decision 6.
- [ ] Present each rule as a `#definition("Rule Name")[ ... ]` block carrying its premise/
      conclusion fraction in the notation of `typst/chapters/03-proof-theory.typ`, the grounding
      declaration in backticks, and the frame-class premise it carries (`Base` where none).
- [ ] Keep each section's opening prose ahead of its first `#definition`, and observe Decisions 2
      and 3.

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: The only touched path is the one `.typ` chapter, which
`suite_selection_select` maps to no suite, so the covering check is the `local` row's
single-document build (`cd typst && typst compile --root .. BimodalReference.typ
build/BimodalReference.pdf`) plus `bash scripts/typst-sync-check.sh` Check 1 over the newly added
backtick names.

**Files to modify**:

- `typst/chapters/p4-proof-mode.typ` - the three pure-family sections written in full

**Verification**:

- `cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf` exits 0.
- `bash scripts/typst-sync-check.sh` exits 0.
- `bash .claude/scripts/typst-element-lint.sh --verbose typst/chapters/p4-proof-mode.typ` reports
  zero placement failures.
- `bash .claude/scripts/chapter-quality-check.sh --verbose typst/chapters/p4-proof-mode.typ`
  reports zero BLOCKING findings.
- Every declaration name newly cited in this phase appears in Phase 1's record file.

---

### Phase 4: Interactions and the Frame-Specific Rules [NOT STARTED]

**Goal**: State the interaction rules and the frame-class-restricted rules, and give the chapter
a single frame-restriction table covering every rule it states.

**Tasks**:

- [ ] Re-read `typst/chapters/p4-proof-mode.typ` immediately before editing.
- [ ] `== Modal with Boolean`: K as a formula, distribution of `□` over `∧` and `◇` over `∨`,
      duality, each also for `⊡` and `⟐`, `□φ → ⊡φ`, and the state-local collapse; name the
      `ModalBoolean` class.
- [ ] `== Temporal with Boolean`: distribution of `G` and `H`, the connecting axioms, temporal
      progress and leads-to consequence, transitivity and cases, `futureMp`/`pastMp`; name the
      `TemporalBoolean` class.
- [ ] `== Modal with Temporal with Boolean`: the cross-modal scope rules first (`boxFutureKeep`,
      `boxPastKeep`, `boxAlwaysKeep` — `□`-facts crossing into `G`, `H` and always scopes by MF
      and TF), then the formulas (`modalFuture`, `temporalPast`, `boxToFuture`, `boxToPast`) and
      the perpetuity principles, keeping the architecture record's ordering (scope rules ahead of
      formulas, `⊡` material in its own subsection); name the `ModalTemporalBoolean` class.
- [ ] `== Integer-Time Rules`: Next and Previous, one-step unfolding of Until and Since,
      integer-time invariance, and backward induction, each with its `FrameClass.ZTime ≤ fc`
      premise; name the `TemporalDiscrete` class.
- [ ] `== Dense-Time Rules`: density (DN) and its past mirror, with the `FrameClass.Dense ≤ fc`
      premise; name the `TemporalDense` class and the `DenseStep` structure.
- [ ] `== Real-Time Rules`: continuity, the prior-Until gap, the prior-Since gap, and separation,
      with the `FrameClass.RTime ≤ fc` premise; name the `TemporalRealTime` class and the
      `RTimeStep` structure.
- [ ] `== Frame Restrictions`: one table whose rows are the chapter's rule groups and whose
      columns are the frame-class certificate each carries, so the dispatch's "the frame
      restriction each rule carries" is answerable at a glance as well as rule by rule.
- [ ] Keep each section's opening prose ahead of its first element, and observe Decisions 2 and 3.

**Timing**: 1.75 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: The only touched path is the one `.typ` chapter, which
`suite_selection_select` maps to no suite, so the covering check is the `local` row's
single-document build (`cd typst && typst compile --root .. BimodalReference.typ
build/BimodalReference.pdf`) plus `bash scripts/typst-sync-check.sh` Check 1 over the newly added
backtick names.

**Files to modify**:

- `typst/chapters/p4-proof-mode.typ` - the three interaction sections, the three frame-class
  sections, and the frame-restriction table

**Verification**:

- `cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf` exits 0.
- `bash scripts/typst-sync-check.sh` exits 0.
- `bash .claude/scripts/typst-element-lint.sh --verbose typst/chapters/p4-proof-mode.typ` reports
  zero placement failures.
- `bash .claude/scripts/chapter-quality-check.sh --verbose typst/chapters/p4-proof-mode.typ`
  reports zero BLOCKING findings.
- Every rule group the chapter states has a row in the frame-restriction table, and every
  declaration name newly cited appears in Phase 1's record file.

---

### Phase 5: Logical Rewriting, the Polarity Table, and Open Questions [NOT STARTED]

**Goal**: State the congruence step each operator supplies with its polarity table, and give the
chapter a discoverable section for its known reach gaps.

**Tasks**:

- [ ] Re-read `typst/chapters/p4-proof-mode.typ` immediately before editing.
- [ ] `== Logical Rewriting`: state that each operator position supplies one congruence step —
      the constructor context it plugs into, the scope under which a rewrite at that position
      must hold, and whether the position flips polarity — grounded in
      `FormalSystem/Theorems/ProofMode/Congruence/Basic.lean`'s `Step` structure and its `flips`
      field; state the composition rule (positions compose outermost first; the composite demand
      is the nested demand and the composite polarity is the exclusive or of the polarities);
      note that a step belongs to its operator's family class and that the seed equivalences a
      simplifier uses are interaction rules living in the interaction's module.
- [ ] Add the polarity table: one row per operator position, giving the position, its demanded
      scope, and its polarity, taken from the per-family congruence modules
      (`Congruence/Boolean.lean`, `Congruence/Modal.lean`, `Congruence/Temporal.lean`) as
      recorded in Phase 1, with a representative row set per family rather than an exhaustive
      position-by-position enumeration.
- [ ] `== Open Questions`: list the mode's known reach gaps in a discoverable place rather than
      inline — the missing-rule items recorded in
      `docs/development/proof-mode-adequacy-temporal.md`, any dispatch-named rule Phase 1 could
      not ground, and the architecture record's own open decisions. Mark every speculative or
      unsettled claim explicitly so JUDGED Rules 4.1 and 4.3 are answerable.
- [ ] Observe Decisions 2 and 3.

**Timing**: 1.25 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: The only touched path is the one `.typ` chapter, which
`suite_selection_select` maps to no suite, so the covering check is the `local` row's
single-document build (`cd typst && typst compile --root .. BimodalReference.typ
build/BimodalReference.pdf`) plus `bash scripts/typst-sync-check.sh` Check 1 over the newly added
backtick names.

**Files to modify**:

- `typst/chapters/p4-proof-mode.typ` - the logical-rewriting section with its polarity table, and
  the open-questions section

**Verification**:

- `cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf` exits 0.
- `bash scripts/typst-sync-check.sh` exits 0.
- `bash .claude/scripts/typst-element-lint.sh --verbose typst/chapters/p4-proof-mode.typ` reports
  zero placement failures.
- `bash .claude/scripts/chapter-quality-check.sh --verbose typst/chapters/p4-proof-mode.typ`
  reports zero BLOCKING findings, and its Rule 4.2 prompt no longer reports a missing
  `== Open Questions` heading.

---

### Phase 6: Whitelist, Inventory Row, and the Chapter-Quality Close [NOT STARTED]

**Goal**: Close the chapter against every gate the task's DONE WHEN names, add the inventory row,
and adjudicate the chapter-quality rules the script can only prompt for.

**Tasks**:

- [ ] Re-read `typst/chapters/README.md` and `typst/chapters/p4-proof-mode.typ` immediately
      before editing.
- [ ] Run `bash scripts/typst-sync-check.sh` and resolve every Check 1 violation attributable to
      the new chapter: a declaration name that fails to resolve is corrected against live source,
      never whitelisted; a genuine expository span (a turnstile illustration, a type signature
      whose spacing will not literal-match) gets a `typst/sync-check-whitelist.txt` entry under
      the right category heading, with the inline comment that file's header requires above any
      entry that suppresses a resolution gap.
- [ ] Add one row for `p4-proof-mode.typ` to `typst/chapters/README.md`'s Contents table,
      describing the chapter. Leave the table's pre-existing omissions alone (Non-Goals).
- [ ] Adjudicate every JUDGED prompt `chapter-quality-check.sh` emits for the new file, in
      writing, in the completion summary: 1.1 (every substantive claim traces to a cited source),
      1.4 (no hand-typed count — expected vacuous under Decision 2), 2.2 (every section states a
      reader need), 3.1 (every notation symbol defined before first use), 3.4, 4.1, 4.2, 4.3.
      Fix the chapter where a prompt is answered unfavourably rather than recording the finding
      and moving on.
- [ ] Run the full chapter gate set and record each verdict: `typst compile`,
      `scripts/typst-sync-check.sh`, `.claude/scripts/typst-element-lint.sh --verbose`,
      `.claude/scripts/chapter-quality-check.sh --verbose`.
- [ ] Run the scoped touched-path check for this dispatch's own obligation and record its verdict
      (see Verification below). Do not run the complete battery as this phase's own criterion —
      under `/orchestrate` the complete gate set is discharged at the orchestration close.
- [ ] Record, in the completion summary, the recommended follow-up that this task cannot perform:
      `chapter-quality-check.sh`'s Rule 1.3 treats a Typst label reference (`@sec:...`) and a
      citation key with abutting punctuation as unresolved bibliography keys, producing all 279
      blocking findings across the 17 pre-existing chapters; the fix belongs to a task sited in
      the repository that owns the source store, not here.

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Scope Hypothesis**: This phase assumes the new chapter needs at most a handful of
`sync-check-whitelist.txt` entries and that `typst/chapters/README.md`'s Contents table needs
exactly one new row. Confirm by running `scripts/typst-sync-check.sh` before adding any entry
(the violation list is the only admissible basis for an addition) and by reading the README table
immediately before editing; if the chapter turns out to need many entries, treat that as evidence
that declaration names are being cited in a form Check 1 cannot resolve and correct the citations
instead of expanding the whitelist.

**Files to modify**:

- `typst/chapters/p4-proof-mode.typ` - corrections arising from the gate runs and the JUDGED
  adjudication
- `typst/sync-check-whitelist.txt` - exists; add only entries the Check 1 violation list
  justifies, each under the matching category heading. If the run reports no violation for the
  new chapter, make no edit to this file at all
- `typst/chapters/README.md` - exists; add one Contents-table row for the new chapter

**Verification**:

- `cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf` exits 0.
- `bash scripts/typst-sync-check.sh` exits 0 (all four checks green, matching the starting
  commit's measured baseline).
- `bash .claude/scripts/typst-element-lint.sh --verbose typst/chapters/p4-proof-mode.typ` exits 0
  with zero placement failures (advisories permitted).
- `bash .claude/scripts/chapter-quality-check.sh --verbose typst/chapters/p4-proof-mode.typ`
  reports `Blocking: 0` for the new file — the task's DONE WHEN criterion — and every JUDGED
  prompt it emits is adjudicated in the completion summary.
- Scoped touched-path check for this dispatch:
  `bash .claude/scripts/verify-deploy.sh --only-gate 4 --skip-unchanged .` exits 0 (gate 4, the
  task-reference lint, is the one real gate a deploy-consumer-tree path selects; it PASSED at the
  starting commit).
- **Baseline-relative criterion for the complete battery.** The full shell battery is NOT green
  at the starting commit `27d549607`. Measured there via
  `bash .claude/scripts/verify-touched.sh typst/chapters/p4-proof-automation.typ
  typst/BimodalReference.typ typst/chapters/README.md` (which escalates to the complete,
  unnarrowed battery because every `.typ` path classifies as unmapped): **84 passed, 5 failed (0
  expected, 5 NEW), 10 skipped, 99 total**, the five failures being
  `test-lint-postflight-boundary.sh`, `test-return-meta-status-vocabulary.sh`,
  `test-specs-artifact-corpus.sh` (failing on 12 zero-length `.gitkeep` files under
  `specs/archive/**`, unrelated to this task), `test-stall-reprompt-wiring.sh`, and
  `test-task-lookup-lib.sh`. The criterion at the orchestration close is therefore: **no suite
  outside that named set of five fails, and the pass count does not drop below 84** — never an
  absolute "battery green" claim, which this baseline cannot support.
- The complete gate set is **deferred to the orchestration close** (`/orchestrate`'s
  once-per-invocation batch gate stage), not run as this phase's own criterion.

## Testing & Validation

- [ ] `cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf`
      exits 0 with the new chapter included.
- [ ] `bash scripts/typst-sync-check.sh` exits 0: every backtick span in the new chapter resolves
      against live Lean source, a namespace-aware dotted name, or a justified whitelist entry.
- [ ] `bash .claude/scripts/typst-element-lint.sh --verbose typst/chapters/p4-proof-mode.typ`
      reports zero placement failures.
- [ ] `bash .claude/scripts/chapter-quality-check.sh --verbose typst/chapters/p4-proof-mode.typ`
      reports zero BLOCKING findings.
- [ ] Every rule the dispatch names is stated in the chapter with a grounding declaration and a
      frame restriction, cross-checked against Phase 1's record file.
- [ ] The purity convention, the three tiers with the one-way relation to semantic truth, the
      scope-safety guarantee, and the congruence/polarity material are each present.
- [ ] `bash .claude/scripts/verify-deploy.sh --only-gate 4 --skip-unchanged .` exits 0.
- [ ] No Lean source file is modified by this task (`git status --short` shows no
      `FormalSystem/**` or `Tests/**` entry).

## Artifacts & Outputs

- `typst/chapters/p4-proof-mode.typ` — the new reference-manual chapter (new file).
- `typst/BimodalReference.typ` — one `#include` line added to Part II.
- `typst/chapters/README.md` — one Contents-table row added.
- `typst/sync-check-whitelist.txt` — zero or more justified expository entries.
- `specs/968_proof_mode_reference_manual_chapter/records/rule-grounding-table.md` — the verified
  rule → declaration → module → frame-restriction record (new file).
- `specs/968_proof_mode_reference_manual_chapter/summaries/01_proof-mode-manual-chapter-summary.md`
  — completion summary, carrying the JUDGED-rule adjudication and the recommended checker
  follow-up.

## Rollback/Contingency

Every change is additive and confined to five files, four of them under `typst/`. To revert, drop
`typst/chapters/p4-proof-mode.typ`, remove the one `#include` line from
`typst/BimodalReference.typ`, remove the README row and any whitelist entries added, and confirm
`cd typst && typst compile --root .. BimodalReference.typ build/BimodalReference.pdf` and
`bash scripts/typst-sync-check.sh` are green again — the state measured at the starting commit.
No Lean source, no generated file under `typst/generated/`, and no `specs/state.json` field is
touched by the chapter work, so nothing outside those five files needs reverting.

If a rollback must discard uncommitted work rather than reverse applied edits, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape
(including its out-of-scope override flag); do not emit a bare reverting snapshot as a
precautionary checkpoint. For an ordinary defensive checkpoint before a large edit, use
`bash .claude/scripts/git-snapshot.sh 968 --no-revert`, which is durable without reverting the
working tree.

If Phase 1 cannot ground a dispatch-named rule in any live declaration, the chapter still lands:
that item moves to `== Open Questions` with the gap stated honestly, and the phase records it
rather than inventing a name. If the chapter-quality gate cannot reach zero BLOCKING findings for
reasons traceable to the checker's Rule 1.3 behaviour rather than to the chapter's content, close
the task `[PARTIAL]` with the measured finding list and the follow-up recommendation, rather than
weakening the chapter to work around a checker defect.
