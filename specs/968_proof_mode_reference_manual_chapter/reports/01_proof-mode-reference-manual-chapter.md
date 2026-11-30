# Research Report: Proof Mode Reference-Manual Chapter

- **Task**: 968 - Proof mode reference manual chapter
- **Started**: 2026-11-30T12:14:00Z
- **Completed**: 2026-11-30T13:10:00Z
- **Effort**: ~1 hour (research only)
- **Dependencies**: Task 948 (`proof_mode_reprove_temporal_slice`), Task 952 (`proof_mode_abstract_frontend_interface`) — both verified `[COMPLETED]` below
- **Sources/Inputs**:
  - `records/proof-mode-architecture.md`, `records/proof-mode.md` (M15)
  - `FormalSystem/Theorems/ProofMode/README.md`, `Congruence/README.md`, `Instances/README.md`
  - `FormalSystem/Theorems/ProofMode/Congruence/Basic.lean` (polarity/`Step` kernel)
  - `docs/user-guide/derivation-proof-mode.md`, `docs/user-guide/formula-views.md`
  - `specs/948_proof_mode_reprove_temporal_slice/summaries/01_gate-two-temporal-sweep-summary.md`
  - `specs/952_proof_mode_abstract_frontend_interface/summaries/01_abstract-frontend-interface-summary.md`
  - `typst/chapters/p4-proof-automation.typ`, `typst/chapters/README.md`, `typst/BimodalReference.typ`
  - `typst/SYNC-MAP.md`, `typst/generated/` listing
  - `.claude/scripts/chapter-quality-check.sh`, `.claude/context/project/typst/standards/chapter-quality.md`, `.claude/context/project/typst/standards/semantic-element-usage.md`
  - `specs/TODO.md` task 968 entry (verbatim description cross-check)
- **Artifacts**: this report
- **Standards**: report-format.md, status-markers.md, artifact-management.md, tasks.md
- **Landing Target**: a new Typst chapter file under `typst/chapters/`, included from `typst/BimodalReference.typ` (Part II: Applications), grounded in declarations under `FormalSystem/Theorems/ProofMode/`

## Executive Summary

- Both hard/sequencing dependencies are confirmed `[COMPLETED]`: task 948 (gate two, the temporal
  sweep) and task 952 (the abstract frontend interface, all 15 phases, full `Plus*.lean`
  reduction). The rule set this chapter must document is stable at the post-M8 (interface)
  state — citing current declaration names is safe.
- `records/proof-mode-architecture.md` fixes the chapter's required structure exactly as the
  dispatch states it, and `FormalSystem/Theorems/ProofMode/README.md`'s "Module inventory"
  section (last verified 2026-11-30, same day as this research) is a ready-made, textually
  precise grounding source for every rule group the chapter must state — it already names the
  declarations per family/interaction/frame-class module in the same order the architecture
  record prescribes.
- The chapter's "duplicated TM⁺ rule copies deleted" framing from the dispatch description needs
  one correction for accuracy: task 952 did not delete *all* `Plus*.lean` files. Seven of nine
  are deleted outright; the two survivors (`PlusModal.lean`, `PlusRules.lean`) are **not** rule
  copies — `PlusRules.lean` is TM⁺'s own calculus plumbing/instance-field supplier and
  `PlusModal.lean` holds the TM⁺-specific possibility/stability schemata those fields read. The
  chapter should state this precisely rather than claim "every TM⁺ copy is gone."
- Logical rewriting (M17) is merged. The polarity table the dispatch asks for already exists as
  code, not prose: `Congruence/Basic.lean`'s `Step` structure carries `flips : Bool` per position,
  and the per-operator/per-step grounding is catalogued in `Congruence/README.md` (`Basic.lean`,
  `Boolean.lean`, `Modal.lean`, `Temporal.lean`).
- The scope-safety guarantee ("a hypothesis keeps its source context in its type") is already
  stated in `docs/user-guide/derivation-proof-mode.md`'s "Selecting what a scope captures"
  section and is mechanically demonstrated by `lstate`'s `(+N)` marking; the chapter can cite
  this prose almost verbatim plus the underlying `context_weaken_head`/`substContext` Boolean
  rules.
- No chapter currently documents `FormalSystem/Theorems/ProofMode/` or
  `FormalSystem/Automation/ProofMode/` under `typst/` — confirmed by grep (zero hits for
  `ProofMode` anywhere under `typst/chapters/`) and by `records/proof-mode.md`'s own "Coverage
  under `typst/`: none" measurement. `p4-proof-automation.typ` explicitly scopes itself to the
  non-ProofMode tactic/search surface of `FormalSystem/Automation/`, so the new chapter is a true
  gap-fill, not a duplicate.
- Recommended registration point: a new file `typst/chapters/p4-proof-mode.typ`, `#include`d in
  `typst/BimodalReference.typ` immediately after `#include "chapters/p4-proof-automation.typ"`
  (line 228) and before `p4-dataset-pipeline.typ` — both because the dispatch says "alongside"
  that file and because Part II's own stated scope ("the proof-automation tactics...") already
  covers this material by subject.
- Mechanical DONE WHEN gates are `typst compile` (sync checked by
  `scripts/typst-sync-check.sh`) and `.claude/scripts/chapter-quality-check.sh`, whose BLOCKING
  rules (path resolution, citation-key resolution, CONFIRM markers, heading-depth ceiling, plus
  the delegated Universal Placement Rule) are all mechanically checkable; the chapter must also
  avoid hand-typed counts (Rule 1.4, BLOCKING/JUDGED) — the module-inventory line counts should
  either be omitted or sourced through a generated data file the way `p4-proof-automation.typ`
  already does (`generated/automation-module-map.typ`), not hand-copied from the README tables.

## Context & Scope

Task 968 (type `typst`, milestone M15 of `records/proof-mode.md`) asks for a reference-manual
chapter documenting the derivation proof mode: the rules the `FormalSystem/Automation/ProofMode/`
tactics implement, grounded in named declarations under `FormalSystem/Theorems/ProofMode/`, with
the scope-safety guarantee and each rule's frame restriction. This research phase gathers the
grounding material and structural guidance the implementation/planning phase needs; it does not
write chapter prose. Scope is bounded to: (1) confirming the dependency state that licenses
citing current declaration names, (2) extracting the chapter's required structure from
`records/proof-mode-architecture.md`, (3) building an accurate, current (post-task-952)
declaration map per family/interaction/frame-class, (4) locating the purity-convention and
scope-safety source language already written in the guide pages, (5) locating the polarity/
congruence grounding for logical rewriting, and (6) identifying where the new chapter file
belongs in the Typst build and what its compile/quality gates mechanically check.

## Findings

### 1. Dependency state — both confirmed COMPLETED

- **Task 948** (`proof_mode_reprove_temporal_slice`, gate two): `[COMPLETED]`
  (`specs/948_proof_mode_reprove_temporal_slice/summaries/01_gate-two-temporal-sweep-summary.md`).
  33 of 38 selected library entries landed as second proofs; 16 missing-rule items are recorded
  with proposed follow-ups in `docs/development/proof-mode-adequacy-temporal.md`. The summary
  explicitly lists this reference-manual chapter as one of "three downstream records" that
  "consume the missing-rule list" — i.e., gate two's own report is itself a citable source for
  what remains outside the mode's current reach, if the chapter chooses to note gaps.
- **Task 952** (`proof_mode_abstract_frontend_interface`, M8): `[COMPLETED]`, all 15 phases,
  across three dispatches (initial, Phase 12 close, Phases 13-15 close). Final measured state:
  five interface classes (`Boolean`, `Modal`, `Temporal`, `ModalBoolean`, `TemporalBoolean`) plus
  `ModalTemporalBoolean` and three frame-class interfaces (`DiscreteStep`/`Discrete`, `DenseStep`,
  `RTimeStep`/`RTime`), with TM and TM⁺ as instances of every one; `Plus*.lean` lines/modules
  dropped from 1613/9 to 466/2; `ruleName` occurrences in `FormalSystem/` dropped from 92 to 4
  (both remaining in compile-time cross-language validators, not in any elaborator); the full
  193-fixture acceptance suite passes with exactly three argued re-pins. This licenses the
  chapter to cite interface-class names (`Boolean`, `Modal`, `Temporal`, `ModalBoolean`,
  `TemporalBoolean`, `ModalTemporalBoolean`, `Discrete`, `DenseStep`/`RTime`) and per-calculus
  instance modules (`Instances/TM.lean`, `Instances/Plus.lean`) as stable, current names.

**Correction to the dispatch's framing**: task 952's own summary is explicit that "the duplicated
TM⁺ rule proofs are deleted or reduced to instance fields" — *seven* of the nine `Plus*.lean`
modules are deleted outright (`PlusTemporal.lean`, `PlusTemporalLinearity.lean`,
`PlusTemporalBoolean.lean`, `PlusModalTemporalBoolean.lean`, `PlusTemporalZTime.lean`,
`PlusTemporalDense.lean`, `PlusTemporalRTime.lean`), and the *two* survivors
(`PlusModal.lean`, `PlusRules.lean`) are reclassified rather than removed: per
`Instances/README.md`'s own disclaimer, "the two remaining `Plus`-prefixed modules are not rule
copies" — `PlusRules.lean` is TM⁺'s calculus plumbing and instance-field supplier (native
deduction, substitution, the `ofTMSubst` transfer vocabulary), and `PlusModal.lean` holds the
TM⁺-only possibility/stability schemata (`⊡`/`⟐`) those fields read. The chapter should state
this precisely — "every duplicated rule proof is gone; two TM⁺-specific plumbing/schema modules
remain by design" — rather than assert a blanket zero.

### 2. Required chapter structure (from `records/proof-mode-architecture.md`)

The dispatch's STRUCTURE instruction is a direct paraphrase of the architecture record and should
be followed in this literal order:

1. **Three tiers**, in order: Views (`lunfold`/`lfold`, defined-operator folding, formula
   equalities — "no axiom, no rule, no context, no frame class"), Derivation (the subject of this
   chapter — scopes, cases, logical rewriting under operators, closing leaves, producing
   `DerivationTree`/`PlusDerivationTree`), and Semantic (truth at a model/history/time — a
   separate mode, out of scope here beyond naming the one-way relation: "nothing semantic stands
   in for a derivation; soundness carries a derivation to truth, never the reverse").
2. **One section per operator family**, each stating only its pure rules — Boolean, Modal,
   Temporal, in that order (the architecture record's own family-listing order; module names
   list Modal, Temporal, Boolean, but the *family descriptions* in `## Operator families` are
   given Boolean, Modal, Temporal).
3. **One section per interaction**, each including Boolean by convention — `ModalBoolean`,
   `TemporalBoolean`, `ModalTemporalBoolean` (the dispatch's rule set: generalized K per universal
   operator falls under Modal; temporal bind/progress and the perpetuity-adjacent reach-through
   schemata fall under `ModalTemporalBoolean`).
4. **Frame-specific rules**, suffixed by frame class — `TemporalZTime` (integer-time invariance,
   backward induction, one-step contraction/expansion — matches the dispatch's "integer-time
   invariance" and "unfolding and induction" items), `TemporalDense` (density, DN), `TemporalRTime`
   (continuity/PU/SEP). `TemporalLinearity` (the dispatch's "linearity cases") is filed as its own
   module within the Temporal family rather than a frame class — it has no `FrameClass ≤ fc`
   certificate — so it is correctly placed in step 2's Temporal section, not step 4.
5. **Purity convention statement**: "A rule's statement names only the operators of its family...
   whatever its premises mention" — this is the architecture record's own exact phrasing
   (`## Operator families`, bolded sentence) and can be quoted or closely paraphrased.
6. **Logical rewriting's congruence step and polarity table** (conditionally required — "if
   logical rewriting has merged"; confirmed merged, M17, `records/proof-mode.md`: "Filed record:
   none; merged"). See Finding 5 below for the concrete grounding.

### 3. Declaration grounding map (current, post-task-952)

`FormalSystem/Theorems/ProofMode/README.md`'s "Module inventory" section (dated "Last verified:
2026-11-30" — the day both dependency tasks closed) is the single most useful source found: it
gives one paragraph per module naming its actual current declarations, already organized by the
architecture's own family/interaction/frame-class scheme. Key per-item groundings for the
dispatch's named rule list:

| Dispatch item | Grounding declaration(s) | Module |
|---|---|---|
| Context substitution | `context_refl`, `context_nil`, `context_cons`, `context_weaken_head`, `substContext`, `nilContextProofs`, `consContextProofs` | `Boolean.lean` |
| Cut | (Boolean cut rule, same module) | `Boolean.lean` |
| Generalized K per universal operator | `Modal` class's K core (`NecessityRules`/`NecessityS5` in `Congruence/Modal.lean`), instantiated at `tmBox`, `plusBox`, `plusStability`; `universalKeep`/`existentialKeep` wrappers | `Modal.lean`, `Congruence/Modal.lean` |
| Temporal bind and progress | Bind rules and `futureMp`/`pastMp` (scope-distributing modus ponens) in `Temporal.lean`; progress/leads-to family in `TemporalBoolean.lean` | `Temporal.lean`, `TemporalBoolean.lean` |
| Integer-time invariance | `forwardInvariantRule` (and `pastInvariantOfInduction`/`forwardInvariantOfInduction` generalizing it) | `TemporalZTime.lean` |
| S5-aware box scopes | `boxKeep`, `diamondKeep` (TM `□`/`◇` temporal-4/5 carrying) via `universalKeep`/`existentialKeep` over `Congruence.NecessityS5` | `Modal.lean` |
| Cross-modal scopes (MF/TF) | `boxFutureKeep`, `boxPastKeep`, `boxAlwaysKeep`; formulas `modalFuture` (MF), `temporalPast` (TR), `boxToFuture`, `boxToPast` | `ModalTemporalBoolean.lean` |
| Always and sometimes | `alwaysPast`/`alwaysPresent`/`alwaysFuture`, `alwaysMp`, `sometimesIntro`/`sometimesPastIntro`/`sometimesFutureIntro`, `sometimesCases` | `Temporal.lean` ("Always and sometimes" section) |
| Linearity cases | `TemporalLinear` class (`futureCases`, `pastCases`, `untilCases`, `sinceCases`); TM/TM⁺ instances in `Instances/TM.lean`/`Instances/Plus.lean` | `TemporalLinearity.lean` |
| Until/Since introduction | Guard/event mapping + introduction rules in `Temporal.lean` | `Temporal.lean` |
| Unfolding and induction | One-step contraction/expansion at `ZTime`; `untilInductionRule`/`sinceInductionRule` and contextual wrappers | `TemporalZTime.lean` |
| Dense rules | `denseAllFuture` (DN), `denseAllPast` | `TemporalDense.lean` |
| RTime rules | `continuity`, `priorUGap`, `priorSGapRule`, `separation` | `TemporalRTime.lean` |

Interface classes (the "one class per family/interaction" the chapter should name when
describing "each rule proved once"): `Boolean`, `BooleanTransform` (sibling capability class for
`deduction`/`orElim`), `ConjElim`, `Modal`, `Temporal`, `TemporalLinear`, `ModalBoolean`,
`TemporalBoolean`, `ModalTemporalBoolean`, `Discrete`/`DiscreteStep`, `DenseStep`,
`RTime`/`RTimeStep`, `PropositionalClosure` (leaf closer, sited at the Automation layer, not
Theorems). Per-calculus instance modules: `FormalSystem/Theorems/ProofMode/Instances/TM.lean`
(941 lines) and `Instances/Plus.lean` (642 lines).

### 4. Scope-safety guarantee — already stated in prose, needs only citation

`docs/user-guide/derivation-proof-mode.md`'s "Selecting what a scope captures" section states the
guarantee in almost the exact words the dispatch asks for: "The source contexts of outer Lean
locals remain in their types: `lexact` and `lapply` reject unavailable assumptions inside a new
scope." It is demonstrated mechanically by `lstate`, which "elid[es] a hypothesis's object
context exactly when it is defeq to the goal's and mark[s] a differing one `(+N)`." The
underlying rule grounding is the Boolean context-handling family (`context_weaken_head`,
`substContext`) plus the fact that every scope-introduction rule is built from `ctxLift`, "the
one context-lifting recursion every scope-introduction rule in every family is built from"
(task 952 summary, `Boolean.lean` module inventory). The chapter can cite
`docs/user-guide/derivation-proof-mode.md` directly for the reader-facing statement and ground it
in `context_weaken_head`/`ctxLift` for the mechanism.

### 5. Logical rewriting's congruence step and polarity table — code-grounded, not prose-only

M17 (logical rewriting) is merged with no filed record (`records/proof-mode.md`: "Filed record:
none; merged"). The polarity table the dispatch asks for is not a separate hand-written
artifact; it is the `Step` structure's `flips : Bool` field in
`FormalSystem/Theorems/ProofMode/Congruence/Basic.lean`:

> "A position inside a formula is described by a `Step`: the constructor context `wrap` it plugs
> into, the scope `demand` under which a rewrite at that position must hold, and whether the
> position is antitone (`flips`)... `Step.comp` composes positions outermost first; the composite
> demand is the nested demand and the composite polarity is the exclusive or of the polarities."

Per-operator congruence steps are catalogued by `Congruence/README.md`'s own module table:
`Basic.lean` (generic kernel/closed implication kit), `Boolean.lean` (implication kits and
Boolean positions), `Modal.lean` (necessity and stability positions, plus the shared `NecessityS5`
4/5 statement with its TM `□`, TM⁺ `□`, TM⁺ `⊡` instances), `Temporal.lean` (strict future/past,
Until/Since, Next/Previous). The user-guide's rewriting section additionally lists the concrete
path vocabulary a chapter could present as a worked polarity example: `impLeft`/`impRight`,
`andLeft`/`andRight`, `orLeft`/`orRight`, `negBody`, `boxBody`, `stabilityBody`,
`possibilityBody`, `settledPossibilityBody`, `futureBody`/`pastBody`, `futureEvent`/`pastEvent`,
`nextBody`/`prevBody`, `untilGuard`/`untilEvent`/`sinceGuard`/`sinceEvent` — each position's
`flips` value is fixed by whether it is an implication antecedent. The chapter should present
this as: "each operator position supplies one `Step` — the scope it wraps, the demand it
requires, and whether it flips polarity (table)," citing `Congruence/Basic.lean`'s `Step`
definition and naming a representative row per family from the path list above.

### 6. No existing chapter covers this; no naming collision

`grep -rn "ProofMode" typst/chapters/` returns zero matches — the paper sources genuinely do not
mention the mode, confirming both the dispatch's own premise and `records/proof-mode.md`'s
measured "Coverage under `typst/`: none." `p4-proof-automation.typ`'s own scope statement (its
`#chapter-header` description) is "The tactic surface, the two proof-search engines behind it,
and a retired Aesop integration, in `FormalSystem/Automation/`" — it explicitly inventories
`FormalSystem/Automation/Tactics/`, `FormalSystem/Automation/ProofSearch/`, and
`SuccessPatterns.lean`, and its own Module Map table has no row for any `ProofMode/` path. There
is therefore no overlap to reconcile; the new chapter is a clean addition.

### 7. Registration point in the Typst build

`typst/BimodalReference.typ` (the compiled two-part reference; `FormalFoundations.typ` is a
separate, not-included document) lists Part II: Applications as three includes:

```
#include "chapters/p4-proof-automation.typ"
#include "chapters/p4-dataset-pipeline.typ"
#include "chapters/p4-dual-verification.typ"
```

Part II's own prose description (line 158) is: "presents the proof-automation tactics, the
dual-signal (proof-trace / countermodel) training-data pipeline, and worked dual-verification
examples drawn directly from the Lean formalization" — the derivation proof mode is squarely
"proof-automation tactics" by subject, so the natural placement is a new
`#include "chapters/p4-proof-mode.typ"` line inserted between the `p4-proof-automation.typ` and
`p4-dataset-pipeline.typ` includes, matching the dispatch's "alongside
`typst/chapters/p4-proof-automation.typ`" instruction and `typst/chapters/README.md`'s existing
inventory convention (which will also need a new row).

### 8. Mechanical DONE WHEN gates

- **Compile**: `typst compile` on `typst/BimodalReference.typ` after the new `#include` is
  added; freshness/name-resolution is independently checked by
  `scripts/typst-sync-check.sh` (per `typst/SYNC-MAP.md`'s current description, now reduced to
  two live checks: backtick Lean-name resolution against `FormalSystem/` and generated-count
  freshness — the historical sync-banner/class system it also describes has since been removed
  from the book and should not be added to the new chapter).
- **Chapter quality**: `.claude/scripts/chapter-quality-check.sh --verbose <file>`. Its BLOCKING
  rules are: 1.2 (every backticked path resolves against the live tree — every declaration name
  in the grounding map above must be spelled exactly as it exists today, e.g.
  `Theorems.ProofMode.Modal.boxKeep`-style qualification or the bare leaf, consistent with the
  three sanctioned citation styles `typst/SYNC-MAP.md` documents), 1.3 (citation keys resolve in
  the bibliography — likely inapplicable unless the chapter cites the possible_worlds.pdf paper
  for frame-class vocabulary), 1.5 (`// CONFIRM:` markers well-formed), 3.2 (heading depth bounded
  at `===`), and the delegated Universal Placement Rule (no semantic element —
  `#definition`/`#theorem`/`#rule-block`/etc. — as the first body content after any heading; every
  section, including each per-family/per-interaction/per-frame-class section the architecture
  structure mandates, needs opening prose stating what it covers before any such element).
  Rule 1.4 (BLOCKING/JUDGED: no hand-typed count/version/hash) is the one most likely to be
  missed given this chapter's module-table material: `p4-proof-automation.typ`'s own pattern
  (importing `generated/automation-module-map.typ`, built by `scripts/typst-module-map.sh`, and
  asserting its row count against a hand-written `roles` dictionary) is the precedent to follow
  if the new chapter wants a similar module/line-count table for `FormalSystem/Theorems/ProofMode/`
  — no such generated file exists yet for that directory (confirmed: `typst/generated/` holds
  only `automation-module-map.typ`, `machine-appendix.{typ,jsonl}`, `status.typ`) and would need
  to be produced by the same script against a new directory argument, or the chapter should avoid
  stating line counts at all and rely on declaration names only.
- ADVISORY-only findings (claim-to-word ratio, hedging-phrase density, paragraph length) never
  block the gate and need not be specially engineered for, per the script's own documented
  severity split.

## Decisions

- **Treat the TM⁺ "duplication removed" claim precisely.** State that seven of nine `Plus*.lean`
  rule-copy modules are deleted and every pure rule is proved once over an interface class; name
  the two surviving `Plus*.lean` modules as TM⁺-specific plumbing/schema modules, not leftover
  copies. This is a factual grounding decision for the eventual chapter text, not a new design
  choice — it follows directly from task 952's own completed-state measurement.
- **File the new chapter as `typst/chapters/p4-proof-mode.typ`**, included in
  `typst/BimodalReference.typ` directly after `p4-proof-automation.typ` (before
  `p4-dataset-pipeline.typ`). This is the literal reading of "alongside
  `typst/chapters/p4-proof-automation.typ`" plus Part II's own stated scope.
- **Follow the architecture record's section order exactly** (tiers; Boolean, Modal, Temporal
  pure families; `ModalBoolean`, `TemporalBoolean`, `ModalTemporalBoolean` interactions;
  `TemporalZTime`, `TemporalDense`, `TemporalRTime` frame-specific rules), filing
  `TemporalLinearity` inside the Temporal family section rather than as a fifth frame-class
  section, since it carries no `FrameClass ≤ fc` certificate.
- **Ground the polarity table in `Congruence/Basic.lean`'s `Step.flips` field and the
  per-module `Congruence/README.md` table**, not as independently invented prose, and present a
  representative row set from the user-guide's path vocabulary rather than an exhaustive
  position-by-position enumeration (which would risk drifting from the live code and failing
  Rule 1.2/1.4).

No decisions outside the chapter's own content were required; this phase surfaced no blocking
ambiguity needing the user's judgment (`user_decision` is not set).

## Recommendations

1. **Plan phase**: produce the chapter plan directly against the per-item grounding table in
   Finding 3 and the section order in Finding 2 — both are already in the form a Typst-writing
   plan needs (dispatch item → declaration name → owning module → architecture-mandated section).
2. **Before writing**, decide whether to build a `generated/proofmode-module-map.typ` file (via
   `scripts/typst-module-map.sh` pointed at `FormalSystem/Theorems/ProofMode/`) if the chapter
   wants any line-count or module-count table; otherwise omit counts entirely to stay clear of
   Rule 1.4. Do not hand-copy the counts already visible in
   `FormalSystem/Theorems/ProofMode/README.md`'s generated table — those are auto-regenerated and
   will drift.
3. **Cite `docs/user-guide/derivation-proof-mode.md` directly** for the scope-safety guarantee's
   reader-facing statement and for the three-tier description's wording, rather than re-deriving
   equivalent prose from the architecture record alone — the guide page is already written at
   the right register for a manual chapter and is itself grounded in the same declarations.
4. **State the frame-restriction table explicitly per rule family**, not only per module: Finding
   3's table already pairs each dispatch item with its frame class implicitly through its owning
   module (`TemporalZTime` ⇒ `ZTime ≤ fc`, `TemporalDense` ⇒ `Dense ≤ fc`, `TemporalRTime` ⇒
   `RTime ≤ fc`; the pure family and interaction modules carry no frame restriction beyond
   `Base`). A short table restating this mapping directly in the chapter would satisfy the
   dispatch's "the frame restriction each rule carries" requirement cleanly.
5. **Verify citation style compliance mid-write**, not only at the end: `typst/SYNC-MAP.md`'s
   three sanctioned backtick styles (fully-qualified name, module-path-plus-leaf, bare leaf) are
   enforced structurally for the fully-qualified style and by whitelist otherwise — pick one
   style consistently per declaration rather than mixing, to minimize whitelist entries.
6. **Run both gates before declaring the chapter done**: `typst compile` +
   `scripts/typst-sync-check.sh` first (cheap, catches path/name drift immediately), then
   `.claude/scripts/chapter-quality-check.sh --verbose` on the new file specifically, reading its
   JUDGED-rule prompts even though they don't block the exit code — rules 1.1 ("every substantive
   claim traces to a cited source") and 2.2 (every section states its reader need) are exactly
   the properties the grounding table in this report is meant to make easy to satisfy.

## Risks & Mitigations

- **Risk**: citing a declaration name that further proof-mode work renames or deletes before the
  chapter lands. **Mitigation**: both grounding dependencies (948, 952) are fully closed and
  task 952's own "no more TM⁺ rule-copy deletions are planned for the remaining two `Plus*`
  modules" framing (they are now load-bearing plumbing, not transitional copies) suggests the
  current names are stable; the chapter-quality gate's Rule 1.2 will catch drift mechanically if
  it occurs before merge.
- **Risk**: the module-inventory READMEs consulted here are themselves generated/maintained
  documents that could be regenerated with different line counts between now and the write
  phase. **Mitigation**: the chapter should cite declaration *names*, which are structural and
  stable, not the README's line-count figures, which are exactly the kind of hand-typed-looking
  count Rule 1.4 is built to catch if copied verbatim.
- **Risk**: placing the new `#include` line requires editing `typst/BimodalReference.typ`, a
  shared file every chapter addition touches. **Mitigation**: this is a one-line insertion with
  no semantic conflict potential; no sibling task in this cycle's territory touches
  `typst/BimodalReference.typ` (confirmed against the dispatch's own Territory block, which lists
  only Lean/docs paths for tasks 953 and 966).

## Appendix

- Full declaration/module cross-reference used to build Finding 3's table:
  `FormalSystem/Theorems/ProofMode/README.md` "Module inventory" section (verbatim module
  paragraphs for `Boolean.lean`, `Modal.lean`, `Temporal.lean`, `TemporalLinearity.lean`,
  `TemporalBoolean.lean`, `TemporalZTime.lean`, `TemporalDense.lean`, `TemporalRTime.lean`,
  `ModalBoolean.lean`, `ModalTemporalBoolean.lean`, `PlusRules.lean`, `PlusModal.lean`,
  `Congruence/`).
- Interface-class inventory: task 952's own summary ("Phase 12, file by file" and "The interface,
  module by module" subsections), cross-checked against `Instances/README.md`.
- Chapter-quality mechanics: `.claude/scripts/chapter-quality-check.sh` header comment (rule
  inventory, severity split) and `.claude/context/project/typst/standards/semantic-element-usage.md`
  (`## Universal Placement Rule`).
- Typst build topology: `typst/BimodalReference.typ` lines 157-236 (Part descriptions and the
  full include list); `typst/chapters/README.md` (chapter inventory table, to be updated with a
  new row alongside the new `#include`).
