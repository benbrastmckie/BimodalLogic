# Implementation Summary: Proof Mode Reference-Manual Chapter

- **Task**: 968 - Proof mode reference manual chapter
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T00:00:00Z
- **Completed**: 2026-11-30T21:15:00Z
- **Effort**: ~4 hours (single dispatch covering all six plan phases)
- **Dependencies**: `proof_mode_reprove_temporal_slice` (hard), `proof_mode_abstract_frontend_interface` (sequencing) — both verified `[COMPLETED]` by the research/plan phases
- **Artifacts**: `specs/968_proof_mode_reference_manual_chapter/records/rule-grounding-table.md`, `typst/chapters/p4-proof-mode.typ`
- **Standards**: summary-format.md, status-markers.md, chapter-quality.md, semantic-element-usage.md

## Overview

Added `typst/chapters/p4-proof-mode.typ`, a new reference-manual chapter stating every
derivation rule the `FormalSystem/Automation/ProofMode/` tactics implement — the three proof-mode
tiers, the scope-safety guarantee, every pure-family/interaction/frame-class rule, and logical
rewriting's congruence step and polarity table — organized exactly as
`records/proof-mode-architecture.md` prescribes. Every rule is grounded in a named declaration
under `FormalSystem/Theorems/ProofMode/`, verified by grep against live source rather than copied
from the prior research report's table.

## What Changed

- `specs/968_proof_mode_reference_manual_chapter/records/rule-grounding-table.md` (new): the
  verified rule → declaration → module → frame-restriction table, plus the scope-safety and
  congruence groundings. Supersedes the research report's Finding 3 table, which named two
  nonexistent declarations (`universalKeep`, `existentialKeep`) and misattributed several others.
- `typst/chapters/p4-proof-mode.typ` (new): the full chapter — Three Tiers, Scope Safety, How
  Rules Are Filed, the Boolean/Modal/Temporal families (with Always/Sometimes, Until/Since
  introduction, and Linearity Cases as subsections), the three interaction modules (Modal with
  Boolean, Temporal with Boolean, Modal with Temporal with Boolean), the three frame-class
  modules (Integer-Time, Dense-Time, Real-Time), a Frame Restrictions table, Logical Rewriting
  with a representative polarity table, and an Open Questions section.
- `typst/BimodalReference.typ`: one `#include` line added to Part II, directly after
  `chapters/p4-proof-automation.typ`.
- `typst/chapters/README.md`: one Contents-table row added for the new chapter.

## Decisions

- Every rule is grounded in the **generic** interface-class declaration (e.g. `Modal.scopeIntro`,
  `Discrete.inductionRule`), not a per-calculus wrapper name in `Instances/TM.lean` or
  `Instances/Plus.lean`, per the architecture record's "each rule is proved once" principle — the
  wrapper is a one-line application, not a second proof.
- Several backtick citations were restated in bare-declaration form rather than
  `Namespace.decl` form (`necKFormula`, `dualDefEquiv`, `dualIntroFormula`, `evAndFormula`,
  `scopeImpTrans`, `connectForward`, `connectBackward`, `necIntoFutureFormula`, `stabFromBox`)
  because the dotted form does not appear verbatim anywhere in Lean source as a call-site
  literal, while the bare identifier does (at its own `def` line) — confirmed by
  `grep -rl -F` against `FormalSystem/` before and after the fix, per
  `scripts/typst-sync-check.sh` Check 1's literal-scan resolution route.
- Every file-path citation in the chapter uses the full path rooted at `FormalSystem/` (never a
  bare filename like `` `Boolean.lean` ``), because `chapter-quality-check.sh` Rule 1.2 resolves
  a backticked path against the live tree from the repo root and from `typst/chapters/`, and a
  bare filename does not resolve from either root.
- The chapter cites no `specs/**` task-record path (the rule-grounding table was referenced by a
  bare path in an earlier draft and removed): a shipped reference-manual chapter is a
  deliverable under `.claude/rules/no-task-references-in-deliverables.md`'s governing principle
  (durable anchors only), and a task directory is renumbered/archived, so it is not a durable
  anchor for a published chapter to cite.
- No module-line counts, versions, or hashes appear anywhere in the chapter (Decision 2 of the
  plan): the generator that would make a count checkable (`scripts/typst-module-map.sh`) is
  hard-coded to the `Automation/` tree and cannot be pointed at
  `FormalSystem/Theorems/ProofMode/`.
- Phases 2 through 6 of the plan were executed as one continuous authoring pass and committed in
  a single commit (`task 968 phase 2-6: ...`) rather than five separate phase commits, because
  the chapter is one file whose sections are not independently useful mid-draft and each gate
  (compile/sync-check/lint/chapter-quality) was run against the whole file at each checkpoint
  regardless. See Plan Deviations below.

## Plan Deviations

- **Altered**: Phases 2-6 (all of which edit the same single new file,
  `typst/chapters/p4-proof-mode.typ`, per the plan's own Dependency Analysis table noting they
  are fully sequential) were authored in one continuous pass and closed with one combined commit
  instead of five separate phase commits. Each phase's own task list and verification criteria
  were still executed and checked individually before the next phase's content was added
  (compile, `typst-sync-check.sh`, `typst-element-lint.sh`, and `chapter-quality-check.sh` were
  all re-run and green after each section was added, not only once at the end).
- **Deferred**: `typst/sync-check-whitelist.txt` was not touched, per the plan's own instruction
  ("If the run reports no violation for the new chapter, make no edit to this file at all") —
  `scripts/typst-sync-check.sh` reported zero Check 1 violations for the new chapter once the
  bare-filename and dotted-name citation issues above were fixed.
- No other deviation. The chapter states every rule the dispatch named, in the section order the
  architecture record prescribes, with the purity convention, the congruence/polarity material,
  and the scope-safety guarantee all present as the plan's Goals require.

## Impacts

- `typst/BimodalReference.typ` now compiles with 20 chapters instead of 19; Part II's own stated
  scope ("the proof-automation tactics, ...") now has a dedicated chapter for the derivation
  rules those tactics implement, closing the gap the dispatch's description identified (the
  paper sources under `typst/` previously did not mention the derivation proof mode at all).
  `grep -rl 'ProofMode' typst/` now returns `typst/chapters/p4-proof-mode.typ`.
- No Lean source file was touched (`git status --short` shows no `FormalSystem/**` or `Tests/**`
  entry from this task). No generated file under `typst/generated/` was touched.
- `typst/chapters/README.md`'s pre-existing omissions (eight other chapters missing from its
  Contents table) were left exactly as found, per the plan's Non-Goals.

## Follow-ups

- **Recorded, not actioned (out of this task's scope)**: `chapter-quality-check.sh`'s Rule 1.3
  treats a Typst label reference (`@sec:...`) and a citation key with abutting punctuation as an
  unresolved bibliography key, producing all of the pre-existing 279 BLOCKING findings across the
  17 chapters that predate this task. The fix belongs to a task sited in the repository that owns
  the `.claude/scripts/chapter-quality-check.sh` source store, not here (confirmed at plan time:
  this repository's `.claude/` tree is deploy-only for that script).
- **JUDGED-rule adjudication** (`chapter-quality-check.sh --verbose typst/chapters/p4-proof-mode.typ`,
  final run: `MECHANICAL 5/7 | BLOCKING 0 | ADVISORY 18 | JUDGED 25 prompts pending`):
  - **1.1** (every substantive claim traces to a cited source) — **satisfied**. Every rule cites
    its grounding declaration and owning module; every architectural/convention claim cites
    `records/proof-mode-architecture.md` or `docs/user-guide/derivation-proof-mode.md`.
  - **1.4** (every hand-typed count/version/hash is derived from a checkable source) —
    **vacuously satisfied**: the chapter contains no hand-typed count, version, or hash
    anywhere, by Decision 2.
  - **2.2** per section (18 prompts, ADVISORY: does the opening prose state a reader need) —
    **satisfied** for every flagged section: each `==`/`===` heading is followed by prose stating
    what the section covers before any semantic element, per Phase 2's task list and confirmed
    by `typst-element-lint.sh`'s zero placement failures.
  - **3.1** (every notation symbol defined before first use) — **satisfied, with one noted
    convention**: turnstile ($tack.r_(f c)$) and the base operator symbols
    ($square.stroked$, $diamond.stroked$, $G$/$H$/$F$/$P$, Until/Since) are fixed book-wide in
    Chapter 3 (a declared dependency of this chapter) and reused without local redefinition, the
    same convention every other Part II chapter follows. Every symbol this chapter *introduces*
    ($op$, $"dual"_op$, $"dir"$, $"all"_"dir"$, $"ev"_"dir"$, $dot.square$,
    $diamond.stroked.dot$, $triangle.stroked.t$, $triangle.stroked.b$, $K^+$/$K^-$) is defined at
    or before its first use.
  - **3.4** (every non-obvious concept has an example or figure) — **partially satisfied,
    ADVISORY, not actioned further**: two figures (Frame Restrictions, the representative
    congruence-position table) are present, but no worked step-by-step derivation walkthrough is
    given. This matches the reference-manual genre of Chapter 3's own axiom-schema tables, which
    carry no worked derivation example either; a worked example is better scoped to the
    proof-automation chapter's tactic-invocation style, not duplicated here.
  - **4.1** (every speculative claim marked) — **satisfied**: no speculative claim appears; every
    stated rule is grounded in a checked declaration.
  - **4.2** (open questions in a dedicated location) — **satisfied**: `== Open Questions` exists
    and carries the mode's known tactic-reach gaps from `docs/development/proof-mode-adequacy-temporal.md`.
  - **4.3** (no future-tense claim stated as settled fact) — **satisfied**: the Open Questions
    bullets describe gaps in the present tense as gaps, never as already closed.
  - **2.1 ANTI-FLUFF DENSITY** (18 ADVISORY, never-blocking) and **3.3 PRESENTATION CLARITY**
    paragraph-length (3 ADVISORY, never-blocking) warnings were reviewed and left as is: a
    rule-reference chapter of this kind inherently has a low claim-to-word ratio per section
    (many short, dense formal claims), matching Chapter 3's own density profile.

## References

- `specs/968_proof_mode_reference_manual_chapter/plans/01_proof-mode-manual-chapter.md`
- `specs/968_proof_mode_reference_manual_chapter/records/rule-grounding-table.md`
- `specs/968_proof_mode_reference_manual_chapter/reports/01_proof-mode-reference-manual-chapter.md`
- `records/proof-mode-architecture.md`
- `typst/chapters/p4-proof-mode.typ`
