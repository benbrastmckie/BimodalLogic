# Research Report: Task #1003

**Task**: 1003 - Add a mechanical check that the pure scope rules of the Modal-with-Temporal-with-Boolean interaction contain no implication in any statement
**Started**: 2026-11-28T00:00:00Z
**Completed**: 2026-11-28T00:00:00Z
**Effort**: ~0.5 hours
**Dependencies**: Hard dependency ("the record that fixes the interaction module layout") is
already satisfied on disk — see Findings, "Dependency status".
**Sources/Inputs**: Codebase (`records/proof-mode-architecture.md`,
`FormalSystem/Theorems/ProofMode/{ModalTemporalBoolean,PlusModalTemporalBoolean,ModalBoolean,TemporalBoolean}.lean`,
`scripts/check-module-invariants.sh`, `scripts/lib/{lean_citations,lean_debug_artifacts,live_walk}.py`,
`scripts/verify-all.sh`), git history (`a419f3dbf`, task 1004 artifacts), `specs/TODO.md`.
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The task description's own premise is stale.** It quotes the architecture record's purity
  sentence as "a pure family module contains no implication in any statement ... purity is a
  property of the statement rather than the proof." That exact sentence was superseded by task
  1004's amendment (commit `a419f3dbf`), landed roughly two hours before this task's description
  was recorded. The live record (`records/proof-mode-architecture.md:146-152`) now defines purity
  as **conclusion-keyed**: a pure rule's foreign connectives may appear freely in its premises;
  only its conclusion must name no connective of another family. The check this task designs
  must implement the *current* (conclusion-keyed) criterion, not the quoted-but-superseded
  whole-statement one.
- **The hard dependency is already satisfied.** The "record that fixes the interaction module
  layout" the description names as a blocker is task 1004 (`records/proof-mode-architecture.md`
  amendment) plus the already-landed `ModalTemporalBoolean.lean` / `PlusModalTemporalBoolean.lean`
  module split (tasks 945/960). Both files exist on disk today with a clearly delimited pure
  scope-rule block in each. Nothing blocks starting the plan/implement phases.
- **The section boundary the task worries about has a non-prose, mechanically verifiable
  answer: the context argument, not a comment.** Every declaration in the two target files is
  either a *closed schema* (conclusion typed over the empty context — TM notation `⊢[fc] φ`,
  which is literally `DerivationTree fc [] φ`; TM⁺ `PlusDerivationTree fc [] (...)`) or a
  *contextual rule* (conclusion typed `Γ ⊢[fc] φ` / `PlusDerivationTree fc Γ (...)` over a bound
  `Γ`). This distinction is fixed by two separate Lean `notation` declarations
  (`FormalSystem/ProofSystem/Derivation.lean:346,351`), not by a docstring heading, and it exactly
  separates the current formula declarations (closed) from the current scope rules (contextual)
  in both files — no heading text needs to be trusted or parsed.
- **Scoped to `ModalTemporalBoolean.lean` + `PlusModalTemporalBoolean.lean` only, with grounds.**
  `ModalBoolean.lean` and `TemporalBoolean.lean` — the only other two interaction modules — were
  read in full: every declaration in both is a closed schema (`ModalBoolean.lean`) or explicitly,
  by its own module docstring, "a contextual rule whose conclusion names both a temporal operator
  and a Boolean connective" (`TemporalBoolean.lean`). Neither module contains a single
  connective-free contextual rule today, so there is no pure section to check there; the check's
  scope should track that measured fact, not be widened speculatively.
- **The tree is green today**: exactly 4 declarations currently fall in the pure scope-rule
  class — `boxFutureKeep`/`boxPastKeep` in each of the two files — and none of their conclusions
  names any Boolean connective at all (not just no `.imp`).
- Recommended host style and gate tier: a new numbered check (next free slot is `C38`; the
  script runs `C1`-`C37` today) in `scripts/check-module-invariants.sh`, built on the same
  `decl_spans` / `mask` / embedded-fixture-self-test pattern `C37` already uses, shipped
  **enforced (blocking)** on the same "green the day it lands" precedent as `C34a`/`C35`/`C36`/`C37`.
  `scripts/verify-all.sh` needs no separate edit — it already invokes
  `check-module-invariants.sh` wholesale (line 72).

## Context & Scope

This task adds exactly one mechanical check: that the pure, connective-free scope rules of the
`ModalTemporalBoolean` interaction (and its TM⁺ mirror) stay connective-free as the tree evolves,
closing a gap the task description measured correctly (none of the script's 37 existing checks
tests this). The research below settles the three open design questions the dispatch poses:
(1) how to identify the scope-rule "section" boundary without trusting an unverifiable comment;
(2) whether the check extends to `ModalBoolean`/`TemporalBoolean`; (3) what findings tier it
should ship at. It does not touch any `.lean` source file, and it does not implement the check —
that is plan/implement work.

## Findings

### Dependency status

The description's stated hard dependency — "the record that fixes the interaction module
layout, since the section this check reads is created there" — refers to the work that (a) split
the pure/interaction modules into their current family-named files and (b) settled the purity
criterion precisely enough to classify a declaration's filing. Both are landed:

- `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` (81 lines) and
  `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` (94 lines) exist, each with a
  clearly separated scope-rule block (see next subsection).
- `records/proof-mode-architecture.md`'s purity paragraph was amended by task 1004
  (`specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/`, status
  `[COMPLETED]`, commit `a419f3dbf`), landed the same day as this task's description was
  recorded, ~2 hours earlier.

No further work is blocking; the plan phase can proceed directly.

### The purity criterion that is actually live (not the one the description quotes)

The task description states: "records/proof-mode-architecture.md defines purity as a
module-level invariant: a pure family module contains no implication in any statement, and
purity is a property of the statement rather than the proof." That is a near-verbatim quote of
the **pre-amendment** text, which task 1004 replaced. Confirmed by `git show a419f3dbf --
records/proof-mode-architecture.md`: the removed sentence is "A pure family module contains no
implication in any statement ... Purity is a property of the statement." The current text
(`records/proof-mode-architecture.md:146-152`), confirmed on disk, reads:

> A pure rule is stated at the level of judgments: it derives a formula built from its own
> family's operators, whatever its premises mention. Scope introduction takes a context of
> `□`-facts to a `□`-conclusion; possibility consequence consumes a boxed implication and still
> concludes `◇B`. Both are Modal. **A pure family module derives no formula naming a connective
> of another family: purity is a property of a rule's conclusion, and a foreign connective may
> appear freely in its premises.**

This is a real behavioral difference, not a wording nuance. `FormalSystem/Theorems/ProofMode/Modal.lean:37`
(`diamondConsequence`) is the landed precedent cited by task 1004's own summary: a pure Modal rule
taking a **boxed implication** `Γ ⊢[fc] (A.imp B).box` as a premise. Under the quoted
(superseded) whole-statement criterion this would be impure; under the live, conclusion-keyed
criterion it is fine, because the premise's connective is not the rule's conclusion.

**Consequence for this task's design**: the mechanical check must scan only each pure-section
declaration's *conclusion* formula for a foreign (Boolean) connective, never its hypotheses. On
the current tree this distinction is not yet load-bearing — see below, neither `boxFutureKeep`
nor `boxPastKeep` has any connective anywhere, premise or conclusion — but it determines where a
future scope rule's hypothesis is allowed to carry an implication without tripping the gate, and
it determines what the "deliberately introduced implication" fixture for the RED self-test should
actually inject (into the conclusion — injecting into a hypothesis would be a false expectation
under the live criterion).

### The section boundary: a notation distinction, not a comment convention

The task explicitly requires that the check "must not depend on a comment convention it cannot
verify." The codebase already supplies exactly the mechanically verifiable boundary needed,
independent of any docstring heading:

```
FormalSystem/ProofSystem/Derivation.lean:346: notation:50 Γ " ⊢[" fc "] " φ => DerivationTree fc Γ φ
FormalSystem/ProofSystem/Derivation.lean:351: notation:50 "⊢[" fc "] " φ => DerivationTree fc [] φ
```

These are two distinct Lean `notation` declarations: one parametrized by an explicit context `Γ`
(a *contextual rule*), one hard-wired to the empty context `[]` (a *closed schema*). The TM⁺ side
has the identical distinction without notation sugar: `PlusDerivationTree fc [] (...)` (closed)
versus `PlusDerivationTree fc Γ (...)` for a bound `Γ` (contextual). This is exactly the
layer-test criterion task 1004 already adopted and recorded ("A declaration stated `⊢[fc] A` ...
is a theorem of the calculus ... A declaration stated `Γ ⊢[fc] … → Γ ⊢[fc] …` is a contextual
rule and is proof-mode content" — `records/proof-mode-architecture.md:155-162`).

Reading the two target files against this test, confirmed on disk:

| File | Declaration | Shape | Conclusion |
|---|---|---|---|
| `ModalTemporalBoolean.lean` | `modalFuture`, `temporalPast`, `boxToFuture`, `boxToPast` | closed (`⊢[fc] …`) | each names `.imp` — permitted, formula section |
| `ModalTemporalBoolean.lean` | `boxFutureKeep`, `boxPastKeep` | contextual (`Γ ⊢[fc] …`) | `A.box.allFuture` / `A.box.allPast` — no connective |
| `PlusModalTemporalBoolean.lean` | `temporalFuture`, `temporalPast`, `boxToFuture`, `boxToPast`, `boxIteration`, `futureIteration`, `pastIteration`, `boxToStability` | closed (`PlusDerivationTree fc [] (...)`) | each names `.imp` — permitted |
| `PlusModalTemporalBoolean.lean` | `boxFutureKeep`, `boxPastKeep` | contextual (`PlusDerivationTree fc Γ (...)`) | `P.box.allFuture` / `P.box.allPast` — no connective |

So: **the check does not need to locate a "section" at all.** It can instead, for every
declaration in the two target files, classify by the closed/contextual notation test above
(itself fixed by the two `notation` lines cited, not by prose) and assert the no-foreign-connective
property only of the contextual rules' conclusions. The module docstring headings
(`/-! ### MF, TF and their mirrors as formulas -/`, `/-! ### Carrying a `□` fact into a temporal
scope -/`, `/-! ### Closed scope conversions for the finite scope resolver -/`) happen to agree
with this classification in both files today, but the check's correctness never depends on them
existing, matching, or staying in a particular order.

One drafting note worth flagging to the plan: the architecture record's own prose says "the
scope rules ... are a section of their own **ahead of** the formulas"
(`records/proof-mode-architecture.md:245`, unchanged by the 1004 amendment), but in both actual
files the formula section is written first and the scope-rule section second (confirmed by
reading both files top to bottom). This is a pre-existing, independent discrepancy between the
record's prose and the file layout; it is not this task's concern to fix, and the recommended
check design (above) is unaffected by it either way since it never reads section order.

### Scope: why `ModalBoolean.lean` and `TemporalBoolean.lean` are correctly excluded

Both remaining interaction-module files were read in full (52 and 138 lines respectively):

- `ModalBoolean.lean` (namespace `FormalSystem.PlusLanguage.ProofMode`) holds exactly six
  declarations (`doubleNegationIff`, `conjunctionSelfIff`, `boxConjIff`, `diamondDisjIff`,
  `s5DiamondBox`, plus the module's own `atom`/`assign` helpers), **every one of which is a
  closed schema whose conclusion names `.iff`**. There is no contextual rule in the file at all,
  so there is no pure section to check.
- `TemporalBoolean.lean` states in its own module docstring, confirmed true by reading every
  declaration: "Every rule here is a contextual rule whose conclusion names both a temporal
  operator and a Boolean connective, so each names both families." All twelve declarations
  (`futureAnd`, `pastAnd`, `progressTrans`, `pastProgressTrans`, the four `leadsTo*`/`progress*`
  rules and their four past mirrors) have `.imp` in their stated conclusion.

**Recommendation**: scope the check to exactly `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`
and `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean`. Do not generalize it to a
whole-root walk over every interaction module today — that would currently be a no-op over
`ModalBoolean.lean`/`TemporalBoolean.lean` (zero contextual rules to classify), but it would also
silently start gating *any* future contextual rule added to either file, which is a real behavior
change nobody has asked for and the architecture record does not currently require (per
principle 4, every rule in those two modules is *expected* to name a connective — that is the
entire reason they are filed as interactions). If a future interaction module gains a genuinely
pure contextual-rule subsection — the same situation `ModalTemporalBoolean` is in today — this
check's root list is the one place to extend, and should be extended then, not pre-emptively.

### An open question the plan should settle explicitly: "implication" vs. "any Boolean connective"

The task description's wording is specifically "contain no **implication**", and the measured
gap statement is "none tests **implication-freedom**." Taken literally, this means scanning only
for the `Formula.imp`/`PlusFormula.imp` constructor (written `.imp` at call sites, confirmed
throughout the codebase: `A.box.imp A.allFuture.box`, etc.).

However, `FormalSystem/Syntax/Connectives.lean:114-126` defines every other Boolean connective
*in terms of* `HasImp.imp`: `neg`, `top`, `and`, `or`, `iff` are all `abbrev`s built from
`HasImp.imp` and `HasBot.bot`. The architecture record's Families table lists the Boolean family
as "`⊥`, `→`, and the **defined** `¬`, `∧`, `∨`, `↔`, `⊤`" — i.e. for filing purposes the defined
connectives count as Boolean-family just as much as `→` does. On the current tree this
distinction is not observable either way: `boxFutureKeep`/`boxPastKeep`'s conclusions contain no
Boolean connective of any kind, literal `.imp` or otherwise. It will become observable the moment
a future scope rule's conclusion uses, say, `.and` without ever writing `.imp` directly.

Two readings, either defensible from the text, with different gate behavior on that hypothetical
future case:
1. **Narrow** (literal `.imp`/`Formula.imp` token only) — matches the task description's literal
   wording most closely.
2. **Broad** (any of `.imp`, `.and`, `.or`, `.iff`, `.neg`, plus `HasBot.bot`/`.top` as the
   nullary Boolean constants) — matches the architecture record's family table and principle 4
   ("every interaction includes Boolean," filing is by family, not by individual connective) more
   closely, and is the more conservative choice for a gate meant to protect an invariant.

**Recommendation**: adopt the broad reading, since it is what "purity" means everywhere else in
the record (a family, not a single operator), and record the narrow reading's token set as what
specifically triggers on the current tree's injected fixture. This is a one-line decision for the
plan to state explicitly rather than leave implicit in a regex.

### Implementation substrate already available in the host

`scripts/check-module-invariants.sh`'s `C37` check (lines ~7580-7780) is the closest sibling in
shape and style, and should be the template:

- `scripts/lib/live_walk.py`'s `live_files(base, ext)` — directory walk excluding `Boneyard/`
  (not needed for a two-file check, but worth keeping the convention of listing the exact two
  paths explicitly rather than hand-rolling a walk).
- `scripts/lib/lean_citations.py`'s `decl_spans(lines)` — gives every declaration's name and
  1-indexed `(start, end)` span over a file's lines, already used by C15/C20/C37.
- `scripts/lib/lean_debug_artifacts.py`'s `mask(text)` — blanks comments/docstrings/strings so a
  `.imp` or `↔` mentioned only in prose is not mistaken for a live occurrence; C27 and C37 both
  rely on it.
- **Embedded fixture self-test, not a source-file mutation, for the RED test.** C37 (and the
  `ENFORCE_C34A`/`ENFORCE_C34B` comment block at line ~800) establish the sibling convention: the
  RED case is a short literal Lean snippet embedded directly in the Python heredoc
  (`_FIXTURES = [...]` in C37), asserted against the matcher's own output, and the check exits 2
  — unsuppressed by any `ENFORCE_*` flag — if the matcher misjudges any fixture. This satisfies
  "it is red on a deliberately introduced implication" without ever committing a bad declaration
  to the tracked tree: the fixture *is* the deliberately introduced implication, checked on every
  run, forever.
- `scripts/verify-all.sh:72` invokes `bash scripts/check-module-invariants.sh` wholesale, so a
  new check added to that script is automatically covered by `scripts/verify-all.sh`'s existing
  call; no separate edit to `verify-all.sh` is needed to satisfy that half of DONE WHEN. (`.github/workflows/ci.yml`
  was not independently re-checked for a parallel direct call; `verify-all.sh`'s own header states
  it mirrors ci.yml's twelve-check gate and that the two are intended to agree.)

### Findings tier: blocking, with grounds

Checks `C34a`, `C35`, `C36` and `C37` — the most recently added, and the most similar in shape
(each enforces a structural invariant over a specific subtree, each ships with an embedded
fixture self-test, each is "green on the tree the day it was written") — all shipped **enforced
(blocking)** from day one, with no soft/advisory window. `C37`'s own header text states the
rationale directly: the shape it guards against "was landed and exploited in this tree once... a
certificate condition type-checked for months while certifying nothing" — i.e. the cost of
silence is a real defect that already happened once elsewhere in the tree, and a mechanical gate
is cheap once it exists. The same reasoning transfers directly: the task description's own
measured gap statement — "an implication drifting into that section is invisible" today — is the
identical silent-defect risk. The new check should ship the same way: **enforced from the first
commit**, since the tree is measured green against it today (zero violations across both files),
with the sibling anti-silence convention (exit 2, not suppressed by any `ENFORCE_*=0`, on an
empty scan, zero declarations classified, or a misjudged fixture).

## Recommendations

1. Add a new check (next free number: `C38`) to `scripts/check-module-invariants.sh`, modeled
   directly on `C37`'s structure: `decl_spans` + `mask` over the two named files only
   (`FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`,
   `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean`), classifying each declaration
   as closed or contextual by the notation/application shape documented above (presence of `[]`
   as the context argument vs. a bound `Γ`), and asserting that every contextual declaration's
   conclusion names no Boolean-family connective.
2. Scan only the conclusion, never a hypothesis — required by the live, conclusion-keyed purity
   criterion (see Findings).
3. Settle the narrow-vs-broad connective-set question (recommend broad: `.imp`, `.and`, `.or`,
   `.iff`, `.neg`, plus the nullary `HasBot.bot`/`.top`) explicitly in the plan rather than
   leaving it implicit in a regex literal.
4. Use an embedded fixture self-test (a literal bad snippet checked against the matcher's own
   output, C37-style) as the RED case, rather than editing a tracked source file. Confirm the
   matcher also correctly ignores the file's own closed-schema declarations (no false positive on
   `modalFuture`, `boxToFuture`, etc., all of which legitimately name `.imp`).
5. Ship enforced (blocking) from the first commit, on the `C34a`/`C35`/`C36`/`C37` precedent — the
   tree is measured green today.
6. No edit to `scripts/verify-all.sh` is required; confirm (but do not assume) the same holds for
   `.github/workflows/ci.yml` if the plan phase wants that extra assurance.
7. Do not extend the walk to `ModalBoolean.lean`/`TemporalBoolean.lean` — both are measured to
   contain zero contextual rules today, so there is nothing for the check to protect there; note
   this as a condition to revisit only if either module ever gains a connective-free contextual
   rule.

## Decisions

- **Scope is exactly two files**, not a root walk over all interaction modules — grounded in a
  full read of `ModalBoolean.lean` and `TemporalBoolean.lean` showing zero contextual rules in
  either today.
- **The check tests the conclusion only**, per the live (post-task-1004) purity criterion, not
  the whole statement the task description's own text quotes (which is the superseded wording).
- **The section boundary is the closed/contextual notation distinction**
  (`FormalSystem/ProofSystem/Derivation.lean:346,351`), not any docstring heading — directly
  satisfies the task's explicit "must not depend on a comment convention it cannot verify"
  requirement.
- **Findings tier: blocking**, on the `C34a`/`C35`/`C36`/`C37` precedent, grounded in the
  measured zero-violation baseline and the task description's own silent-defect framing.

## Risks & Mitigations

- **Risk**: a plan or implementation that scans the *whole* declaration signature (hypotheses
  included) for implication, following the task description's literal (but stale) wording, would
  misimplement the currently authoritative purity criterion and could produce false positives the
  moment a future scope rule takes a boxed-implication premise (the `diamondConsequence` shape).
  **Mitigation**: this report states the live criterion and its citation explicitly (Findings,
  "The purity criterion that is actually live"); the plan should cite `records/proof-mode-architecture.md:146-152`
  directly rather than the task description's own paraphrase.
- **Risk**: choosing the narrow (`.imp`-only) connective set could let a future `.and`/`.or`/`.iff`-only
  violation through ungated. **Mitigation**: Recommendation 3 above; the plan should make the
  choice explicit rather than leaving it to whatever a first-draft regex happens to catch.
- **Risk**: a heading-based matcher (scanning for the literal `/-! ### ... -/` text) could pass
  today by coincidence and then silently stop working if a module docstring is ever reworded.
  **Mitigation**: the recommended design never reads section headings at all, only the
  structural closed/contextual distinction.

## Context Extension Recommendations

- **Topic**: the closed-schema vs. contextual-rule classification test (empty-context `[]`
  vs. bound `Γ`) used by both task 1004's accepted layer criterion and this check's recommended
  design.
- **Gap**: this test is documented only in task 1004's own `specs/1004_.../summaries/` and
  `reports/` artifacts and in the architecture record's prose; there is no standing
  `.claude/context/project/lean4/` page a future reader would find without already knowing to
  search git history or `specs/`.
- **Recommendation**: once this task's check lands, consider a short addition to
  `context/project/lean4/domain/` (or a new page) stating the closed/contextual mechanical test
  generically, so a future proof-mode-shaped check does not have to re-derive it from the two
  `notation` lines each time.

## Appendix

- Search queries / commands used: `find`/`grep` over `records/proof-mode-architecture.md`,
  `FormalSystem/Theorems/ProofMode/*.lean`, `scripts/check-module-invariants.sh`,
  `scripts/lib/*.py`, `scripts/verify-all.sh`; `git log --oneline -- <paths>`; `git show
  a419f3dbf -- records/proof-mode-architecture.md`; `jq` probes against `specs/state.json`.
- Enumeration completeness note: the per-file declaration tables above (four closed + two
  contextual declarations in each of the two target files; six closed declarations in
  `ModalBoolean.lean`; twelve contextual-with-connective declarations in `TemporalBoolean.lean`)
  were produced by reading every declaration in all four files in full (not a sampled grep), and
  cross-checked against each file's own line count (81, 94, 52, 138 lines respectively) to confirm
  nothing was truncated by the read.
- Key files read in full: `records/proof-mode-architecture.md` (366 lines, relevant sections
  1-60, 120-260);
  `FormalSystem/Theorems/ProofMode/{ModalTemporalBoolean,PlusModalTemporalBoolean,ModalBoolean,TemporalBoolean}.lean`;
  `FormalSystem/ProofSystem/Derivation.lean` (notation lines 346, 351);
  `FormalSystem/Syntax/Connectives.lean` (lines 72-133);
  `scripts/lib/lean_citations.py`, `scripts/lib/lean_debug_artifacts.py`, `scripts/lib/live_walk.py`;
  `scripts/check-module-invariants.sh` (header comment block, C37 implementation, verify-all.sh
  wiring); `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/summaries/02_purity-criterion-import-direction-summary.md`.
