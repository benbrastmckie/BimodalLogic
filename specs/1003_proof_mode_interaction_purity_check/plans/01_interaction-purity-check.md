# Implementation Plan: Task #1003

- **Task**: 1003 - Add a mechanical check that the pure scope rules of the Modal-with-Temporal-with-Boolean interaction contain no implication in any statement
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None outstanding. The named hard dependency ("the record that fixes the
  interaction module layout") is satisfied on disk — see Premise Re-Validation below.
- **Research Inputs**: `specs/1003_proof_mode_interaction_purity_check/reports/01_purity-check-design.md`
- **Artifacts**: plans/01_interaction-purity-check.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Starting commit**: `e120d4841f2acdb0fedce429213072fb16ac286c`

## Overview

Add one new check, `C38`, to `scripts/check-module-invariants.sh`, in the style of its immediate
siblings `C35`/`C36`/`C37`: a build-free, comment-masked scan over the two
`ModalTemporalBoolean` interaction modules that classifies every declaration as a *closed
schema* or a *contextual rule* by the context argument of its own conclusion type, and asserts
that no contextual rule's conclusion names a Boolean-family connective. The section boundary the
task worries about is therefore read off the Lean notation itself
(`FormalSystem/ProofSystem/Derivation.lean:346,351`), never off a docstring heading. The check
ships enforced (blocking) with an exit-2 anti-silence arm, carries a permanent embedded fixture
self-test, and is exercised by a deliberate negative test run against scratch copies of the two
modules rather than against the tracked files themselves.

### Premise Re-Validation

Every trigger-class claim in the dispatch description was re-checked against live state at the
starting commit. Results, stated explicitly even where they confirm the description:

| Claim in the description | Verdict | Evidence |
|---|---|---|
| `records/proof-mode-architecture.md` defines purity as "no implication in **any statement**", "a property of the statement rather than the proof" | **STALE — superseded** | The live text (`records/proof-mode-architecture.md:146-152`, read on disk) now reads: "A pure family module derives no formula naming a connective of another family: purity is a property of a rule's **conclusion**, and a foreign connective may appear freely in its **premises**." This plan implements the live, conclusion-keyed criterion. The research report traced the supersession to commit `a419f3dbf`. |
| `scripts/check-module-invariants.sh` carries 37 checks and none tests implication-freedom | **CONFIRMED in substance** | `C37` is the highest-numbered check; `C38` is the next free number. The only `.imp` occurrences in the script (lines 7534, 7539) are `c36Imp`/`c36ImpF`, helper predicates inside `C36b`'s interest-expression preamble — not a purity assertion. No check tests implication-freedom of a pure proof-mode rule. The literal figure "37" reads as the C-numbering ceiling; the script prints more than 37 result lines because of sub-IDs (`C25N`, `C34a/b`, `C36a/b`, `C9D`, `INV`), so the figure is a numbering claim, not a printed-line count. |
| The scope rules sit "in a section of their own **ahead of** the formulas" | **CONTRADICTED by the files** | In both `ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean` the formula section is written first and the scope-rule section second. This is a standing discrepancy between the record's prose and the file layout; it is out of scope here and the design below never reads section order, so it is unaffected either way. |
| `BimodalLib/Theorems/` and `BimodalLib/Countermodels/` each hold exactly the four fragment directories | **NOT RE-VERIFIED** | This claim is load-bearing only for the architecture record's *rejection* of a separate `ModalTemporal` module, a decision this task does not revisit. No part of this plan depends on it. |
| Hard dependency: "the record that fixes the interaction module layout" | **SATISFIED** | Both target modules exist on disk with a delimited pure scope-rule block; the architecture record's purity paragraph is amended. Nothing blocks implementation. |

### Research Integration

The report's four recorded decisions are adopted in full (conclusion-only scan, notation-based
section boundary, two-file scope, blocking tier), with three design additions this plan makes on
top of it:

1. **The negative test runs against scratch copies, not the tracked tree.** The repository's own
   documented convention for adding a check (`docs/development/MODULE_INVARIANTS.md`, "Adding a
   Check") requires an observed `FAIL Cnn` *plus* a non-zero script exit, then a restore and a
   re-observed `PASS` with exit 0 — a stronger bar than the report's fixtures-only
   recommendation, and exactly what this task's DONE WHEN asks for. But both target `.lean`
   files sit in **sibling task 946's declared `file_scope` for this same orchestration cycle**,
   so mutating them even transiently is barred by the cross-task territory contract. The check
   therefore accepts a `C38_FILES` path-list override (see Decision D6), and the RED observation
   is taken against byte-identical scratch copies carrying the injected implication. The
   permanent fixture self-test is kept as well — the two are complementary, not alternatives.
2. **Widening the check to `TemporalBoolean.lean` would be immediately RED, not merely a no-op.**
   The report grounds the two-file scope on `ModalBoolean.lean`/`TemporalBoolean.lean` having no
   pure section to protect. Re-reading both files sharpens that: every declaration in
   `TemporalBoolean.lean` *is* contextual (`Γ ⊢[fc] …`) and every conclusion names `.and`,
   `.or` or `.imp` by design, so including that file would fail the gate on correct content.
   This is the decisive ground for the scope, stronger than the no-op argument.
3. **A third declaration class exists and must be handled explicitly.**
   `PlusModalTemporalBoolean.lean:36` declares `private def atom : Formula`, whose result type is
   not a derivation judgment at all. The classifier ignores such declarations — but a result type
   that *is* a judgment yet matches neither the closed nor the contextual shape is a broken
   matcher and exits 2.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in the delegation context; `roadmap_flag` is not set. No roadmap
phases are added and `specs/ROADMAP.md` is not read or written.

## Goals & Non-Goals

**Goals**:
- One new check `C38` in `scripts/check-module-invariants.sh`, in its siblings' style, reporting
  the offending declaration and its conclusion.
- The section boundary identified mechanically, with zero dependence on any comment or docstring
  convention.
- An explicit, recorded decision on whether the check extends to the other interaction modules,
  with grounds.
- An observed RED on a deliberately introduced implication in a pure scope-rule conclusion, and
  an observed GREEN on the tree as it stands, both with the script's exit status read, not only
  its printed line.
- The findings tier stated with grounds in the script itself.

**Non-Goals**:
- No edit to any `.lean` file. Not one. Both candidate `.lean` files are in a concurrent
  sibling's territory, and the check needs no source change to pass.
- No edit to `scripts/verify-all.sh` — it already invokes the host wholesale at line 72, so the
  new check is covered the moment it lands (confirmed, not assumed; re-confirmed in Phase 3).
- No new companion allowlist or baseline file. The tree is green against this invariant, and an
  allowlist would be an exemption surface for a rule whose only honest remedy is fixing the rule.
- No widening to `ModalBoolean.lean` / `TemporalBoolean.lean` (Decision D4).
- No repair of the record-versus-layout section-order discrepancy noted above.
- No row added to `docs/development/MODULE_INVARIANTS.md`'s "What It Checks" table (Decision D7).

## Decisions

**D1 — The section boundary is the conclusion's context argument, not a heading.**
Every declaration's *result type* is read and classified:

| Shape of the result type | Class |
|---|---|
| `⊢[fc] φ` (notation at `Derivation.lean:351`, which is `DerivationTree fc [] φ`) | closed schema |
| `Γ ⊢[fc] φ` (notation at `Derivation.lean:346`, `DerivationTree fc Γ φ`) | contextual rule |
| `(Plus)DerivationTree <fc> [] (…)` | closed schema |
| `(Plus)DerivationTree <fc> <ident> (…)` | contextual rule |
| anything else (e.g. `: Formula`) | not a judgment — ignored |
| a judgment-shaped type matching no row above | **unclassifiable — exit 2** |

The context binder's *name* is never required to be `Γ`, and no binder list is read: in
`ModalTemporalBoolean.lean` the context is an explicit `{Γ : Context}` binder while in
`PlusModalTemporalBoolean.lean` it comes from a file-level `variable` line. Only the result type
is parsed, so both work identically.

**D2 — Only the conclusion is scanned, never a premise.** Required by the live criterion
(`records/proof-mode-architecture.md:146-152`). A future scope rule taking a boxed implication as
a premise — the landed `FormalSystem/Theorems/ProofMode/Modal.lean` `diamondConsequence` shape —
must not trip this gate.

**D3 — The forbidden set is the whole Boolean family, not the literal `.imp` token.** The record's
Families table files `⊥`, `→` *and the defined* `¬`, `∧`, `∨`, `↔`, `⊤` as Boolean, and purity is
family-keyed throughout. The matcher therefore rejects a conclusion naming any of
`.imp`, `.and`, `.or`, `.iff`, `.neg`, `.top`, `.bot` (and the `Formula.`/`PlusFormula.`-qualified
forms), plus the notation forms `→`, `∧`, `∨`, `↔`, `¬`, `⊤`, `⊥` should any appear in a result
type. On the tree as it stands the two readings are indistinguishable — all four pure conclusions
name no Boolean connective of any kind — so this choice is recorded now, while it is free, rather
than left implicit in a regex. The constructors a pure conclusion *may* name (`.box`, `.diamond`,
`.stab`, `.allFuture`, `.allPast`, `.someFuture`, `.somePast`, and the atoms) are not listed; the
check is a denylist over the Boolean family, so a new modal or temporal operator needs no edit here.

**D4 — Scope: exactly the two `ModalTemporalBoolean` modules.** Namely
`FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` and
`FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean`. The other two interaction
modules are excluded on measured grounds, and the two grounds are different:
- `TemporalBoolean.lean`: all twelve declarations are contextual rules whose conclusions name
  `.and`, `.or` or `.imp` **by design** — the module's own docstring says so and every
  declaration confirms it. Including the file would turn correct content red.
- `ModalBoolean.lean`: every judgment-shaped declaration is a closed schema concluding an `.iff`
  (plus two private non-judgment helpers), so there is no contextual rule for the check to
  classify. Including it would be a no-op today, but would silently start gating any contextual
  rule added there later — a behavior change nobody asked for and the record does not require.

The root list is the one place to extend if a future interaction module ever gains a genuinely
pure contextual-rule subsection; that is the condition to revisit, recorded at the check.

**D5 — Findings tier: BLOCKING (enforced from the first commit).** Grounds, in order of weight:
(a) the tree is **measured green** against the invariant today — the only four declarations in
the pure class name no connective at all, so enforcement costs nothing and burns nothing down;
(b) the four most recent and most similar siblings (`C34a`, `C35`, `C36`, `C37`) all shipped
enforced with no soft window, on exactly this "green the day it lands" reasoning, and the
documented soft-flag pattern (`ENFORCE_C8`/`C9`/`C10`) exists only for invariants a
mid-reorganization tree does not yet satisfy — not this one; (c) the defect the check exists to
catch is silent by construction (the dispatch's own framing: an implication drifting into that
section is invisible), and a soft gate for a silent defect is a report nobody reads. Mechanically:
`ENFORCE_C38=${ENFORCE_C38:-1}`, exit 1 on a violation, and an **exit-2 anti-silence arm that
`ENFORCE_C38=0` does not suppress** (zero files read, zero declaration spans, zero contextual
rules classified, an unclassifiable judgment type, or a misjudged fixture) — the `C35`/`C36`/`C37`
convention, so a matcher that has silently stopped matching can never read as a pass.

**D6 — The RED observation uses a `C38_FILES` override against scratch copies.** Both target
`.lean` files are in sibling task 946's declared `file_scope` this cycle, so the usual in-tree
seed-and-revert negative test is barred by the territory contract. `C38_FILES` (space-separated
path list, default = the two canonical paths) is read from the environment; precedent for an
env-var mode in this host is `C20_RESIDUAL_EMIT`. Two guards keep the override from becoming a
tamper surface: the anti-silence arm applies to whatever list is in effect, and **when the
override is set the check cannot print a `PASS` line** — it prints
`INFO  C38  self-test mode (C38_FILES override in effect) -- not a gate pass` and still exits
non-zero on a finding. CI and `verify-all.sh` never set it.

**D7 — The design record lives in the script's own header, not in
`docs/development/MODULE_INVARIANTS.md`.** `C38`'s rationale, tier grounds, scope decision and
negative-test observation go in the `ENFORCE_C38` header paragraph and the check's own block
comment, which is where `C36` and `C37` actually recorded theirs: the doc's "What It Checks"
table stops at `C35` and carries no row for either, so a `C38`-only row would not make that table
complete and would misrepresent the convention as doc-first. `scripts/README.md`'s one-line
summary is corrected, because it makes a factual range claim about the suite's extent that this
change moves (it already reads `C1-C35`, stale by two before this change).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Implementing the superseded whole-statement purity criterion (the description's own wording), producing a false positive the moment a scope rule takes a boxed-implication premise | H | M | D2 is explicit; Phase 2 task 4 is a *negative* fixture asserting a premise-only implication does **not** fire |
| A docstring's prose arrow (`⊢ □φ → Gφ` appears verbatim in both modules' docstrings) read as live code | H | H | `lean_debug_artifacts.mask` is applied before any matching — the `C27`/`C29`/`C30`/`C37` convention; a masking fixture is in the self-test set |
| Transient mutation of a sibling task's file during the negative test | H | M | D6: no tracked `.lean` file is touched at any point; Phase 2 asserts `git status --porcelain` for both paths stays empty |
| Multi-line signatures mis-parsed (several conclusions wrap onto their own line) | M | M | The signature is joined across lines from the keyword line to the depth-0 `:=`; the fixture set includes a wrapped-signature case |
| The matcher silently matching nothing after a future refactor, reading as a pass | H | L | Exit-2 anti-silence arm, unsuppressed by the enforce flag (D5) |
| Choosing the narrow `.imp`-only set and missing a future `.and`-only violation | M | M | D3 adopts the broad set; Phase 2 task 5 observes RED on an `.and`-only injection |
| A sibling task lands a check numbered `C38` first | L | L | Phase 1 task 2 re-confirms the next free number immediately before editing; neither sibling's declared `file_scope` includes `scripts/` |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is a strict chain: the negative
test needs a matcher, and the wiring confirmation needs the observed verdicts.

**Measured baseline (recorded at the starting commit `e120d4841f2acdb0fedce429213072fb16ac286c`,
2026-11-28)**: `bash scripts/check-module-invariants.sh --no-build` printed `ALL CHECKS PASSED`
and exited **0**. Absolute criteria over that invocation are therefore permitted below. Two
related gates were **not** measured at plan time and their criteria are phrased per-check
accordingly: the full (building) pass of the same script, and `scripts/verify-all.sh`'s
twelve-script battery. The new check is build-free, so the `--no-build` pass exercises it exactly
as CI's full-mode invocation does; the unmeasured surface adds no `C38` coverage.

**Coupled generated surfaces: none, with grounds.** `.githooks/pre-commit` blocks a commit whose
staged set touches a `.lean` path while `typst/generated/status.typ`'s line count is stale; it
reads `git diff --cached --diff-filter=ACMRD -- '*.lean'` and is a fast no-op otherwise
(`.githooks/pre-commit:43-50`). No phase here stages a `.lean` path, so neither that surface nor
the `--emit-inventory` module-inventory blocks (keyed on `FormalSystem/` file and line counts)
can drift from this work. `scripts/readme-lint.sh`'s `Last verified` check runs against roots
`FormalSystem BimodalTools BimodalLib` only (`scripts/verify-all.sh:104`), so `scripts/README.md`
is outside its scope and its edit in Phase 2 needs no stamp refresh.

---

### Phase 1: The C38 matcher, its wiring, and its fixture self-test [COMPLETED]

**Goal**: `C38` exists in the host, is wired into the header check list and the enforce-flag
block, prints its census and a `PASS` on the tree as it stands, and carries a permanent embedded
fixture self-test that fails the check with exit 2 if the matcher misjudges any fixture.

**Tasks**:
- [x] Re-read `scripts/check-module-invariants.sh` around the three edit sites immediately before
      editing (a sibling may have changed the file): the header `Checks:` list near the `C37`
      entry, the `ENFORCE_C37` paragraph and flag (around line 840-856), and the boundary between
      `C37`'s bash status wrapper and the `C9-DOCS` block (around line 7780-7800). *(completed:
      re-read at edit time; none of the three sites had moved)*
- [x] Re-confirm `C38` is still the next free number:
      `grep -oE '\bC3[0-9][a-z]?\b' scripts/check-module-invariants.sh | sort -u`. *(completed:
      highest was C37; confirmed again after each edit)*
- [x] Add the `#   C38 …` entry to the header `Checks:` list, directly after the `C37` entry and
      before `C9D`, in the siblings' summary style, naming: the two files, the
      closed/contextual classification, the conclusion-only scan, the Boolean-family denylist,
      build-free, and the exit-2 anti-silence arm. *(completed)*
- [x] Add the `ENFORCE_C38` rationale paragraph and `ENFORCE_C38=${ENFORCE_C38:-1}` immediately
      after `ENFORCE_C37`'s, recording Decisions D1-D6 in prose: what the section boundary is and
      why it is not a comment, that the scan is conclusion-keyed with the record citation, the
      broad connective set, why the two other interaction modules are excluded (both grounds),
      the blocking-tier grounds, and the `C38_FILES` self-test mode with its no-PASS guard.
      *(completed)*
- [x] Insert the `C38` python3 heredoc block between `C37`'s bash wrapper and the `C9-DOCS`
      block, modeled on `C37`: `sys.path.insert` for `scripts/lib`, importing `decl_spans` from
      `lean_citations` and `mask` from `lean_debug_artifacts`. `live_walk.live_files` is **not**
      used — the two paths are listed explicitly, so the scope is readable at the check.
      *(completed)*
- [x] Implement the classifier: for each `Decl` from `decl_spans(mask(text).split("\n"))`, join
      the span's masked lines from the keyword line to the **depth-0** `:=` (parenthesis/bracket/
      brace depth 0, so a default-value binder is not mistaken for the body separator), split at
      the **depth-0** `:` that opens the result type, and classify the result type per D1's
      table. A span with no depth-0 `:` before the body separator, or a judgment-shaped result
      type matching no row, is an unclassifiable matcher failure — exit 2. *(completed:
      `signature_bounds`/`classify_result_type`/`classify_decls`)*
- [x] Implement the assertion: for each contextual rule, report a finding when its result type
      names any member of D3's Boolean-family set. The finding line names the file, the keyword
      line, the declaration and its full conclusion text. *(completed: `findings_of`)*
- [x] Add the `C38_FILES` override (D6), its anti-silence coverage, and its no-`PASS` guard.
      *(completed)*
- [x] Add the embedded `_FIXTURES` self-test with, at minimum: a clean contextual rule in each
      notation (`Γ ⊢[fc] A.box.allFuture` and `PlusDerivationTree fc Γ P.box.allPast`) expecting
      no finding; a closed schema whose conclusion names `.imp` in each notation
      (`⊢[fc] A.box.imp A.allFuture.box`, `PlusDerivationTree fc [] (A.box.imp A.allFuture)`)
      expecting no finding; a contextual rule concluding `.imp` expecting a finding; a
      contextual rule concluding `.and` with no `.imp` anywhere expecting a finding; a
      contextual rule whose **premise** names `.imp` but whose conclusion does not, expecting no
      finding; a declaration whose docstring prose contains `→` and `↔` but whose conclusion is
      clean, expecting no finding; a non-judgment declaration (`private def atom : Formula`)
      expecting no finding; and a wrapped multi-line signature whose conclusion sits on its own
      line. *(completed: 10 fixtures covering all 8 enumerated cases)*
- [x] Add the bash status wrapper after the heredoc, mirroring `C37`'s exactly: capture the
      status, route exit 2 through `fail` with an "untrustworthy scan, not suppressed by
      ENFORCE_C38=0" message, and increment `FAILURES` on any other non-zero status.
      *(completed)*
- [x] Run `bash scripts/check-module-invariants.sh --no-build` and read both the `C38` lines and
      the script's exit status. *(completed: see Verification notes below)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash scripts/check-module-invariants.sh --no-build` is the covering
check — it runs every check in the only file this phase edits, the new check is build-free so
that invocation exercises it exactly as CI's full-mode call does, and the measured baseline for
that invocation is exit 0.

**Scope Hypothesis**: `C38` is still the next free check number, and the matcher should classify
exactly **4** contextual rules (`boxFutureKeep`, `boxPastKeep` in each file), **12** closed
schemata (4 in `ModalTemporalBoolean.lean`, 8 in `PlusModalTemporalBoolean.lean`) and **1**
ignored non-judgment declaration (`PlusModalTemporalBoolean.lean`'s `private def atom`), for 17
spans in total, with **0** findings. Confirm by reading the `INFO C38` census line the check
prints, not by assuming these figures; a differing count means either the tree moved or the
classifier is wrong, and the census is what distinguishes the two.

**Scope Hypothesis — discrepancy explained**: the printed census read **18 spans, 5 contextual,
12 closed, 1 ignored** — one more contextual rule than hypothesized. Cause, confirmed rather than
assumed: concurrent sibling task 946 (declared `file_scope` this cycle includes
`FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`) added a third contextual rule,
`boxAlwaysKeep` (conclusion `Γ ⊢[fc] P.box.always`), to that file while this phase was in
progress. `.always` is not a member of D3's Boolean-family denylist, so the classifier correctly
reads it as pure and reports no finding; the census count moved because the tree moved, not
because the matcher is wrong. The 12 closed / 1 ignored figures and the two files' totals
(`ModalTemporalBoolean.lean` 3 contextual, `PlusModalTemporalBoolean.lean` 2 contextual) are
otherwise exactly as hypothesized once `boxAlwaysKeep` is added to the count.

**Files to modify**:
- `scripts/check-module-invariants.sh` - header `Checks:` entry for `C38`; `ENFORCE_C38`
  paragraph and flag; the `C38` python heredoc block with its classifier, assertion, census,
  fixtures and anti-silence arm; the bash status wrapper.

**Verification**:
- `bash scripts/check-module-invariants.sh --no-build` exits **0** and prints `ALL CHECKS PASSED`
  (absolute criterion, permitted: this invocation was measured exit 0 at the starting commit).
  **Observed**: the full run exits **1**, but not on `C38` or on anything this phase touched —
  the sole `FAIL` line is `FAIL  INV  2 file(s) carry a stale generated inventory block`
  (`FormalSystem/Theorems/ProofMode/README.md`, `README.md`), both of which are concurrent
  sibling task 946's own declared `file_scope`, staled by that same `boxAlwaysKeep` addition.
  Confirmed non-regression rather than assumed: the **unmodified, committed** script
  (`git show HEAD:scripts/check-module-invariants.sh`), run against this same live tree, fails
  `INV` identically and carries no `C38` at all — proving the `INV` failure predates and is
  independent of this phase's edit. Per the territory contract, this is recorded as a sibling
  in-flight edit, not this task's regression, and no file outside this task's scope is touched
  to fix it.
- That run prints an `INFO  C38` census line and `PASS  C38 …`, and prints no `FAIL` or `TODO`
  line mentioning `C38`. **Observed**: `INFO  C38  census: 2 file(s), 18 span(s) -- 5
  contextual, 12 closed, 1 ignored -- ModalTemporalBoolean.lean 3, PlusModalTemporalBoolean.lean
  2` followed by `PASS  C38  all 5 contextual scope rule(s) across 2 file(s) are pure (no
  Boolean-family connective in any conclusion)`; no `FAIL`/`TODO` line mentions `C38`.
- The census figures match the Scope Hypothesis above, or the discrepancy is explained before
  the phase is closed. **Explained above.**
- `ENFORCE_C38=0 bash scripts/check-module-invariants.sh --no-build` still exits 0 (the flag
  changes nothing while the tree is clean) — a cheap confirmation that the flag is wired, not
  merely declared. **Observed**: `C38` itself still prints the identical `INFO`/`PASS` pair
  under `ENFORCE_C38=0`, confirming the flag changes nothing for `C38` while its invariant
  holds; the aggregate script exit is still 1, for the same pre-existing, out-of-scope `INV`
  reason above, unaffected by `ENFORCE_C38`.

---

### Phase 2: The deliberate negative test, its recorded observation, and the suite-range correction [COMPLETED]

**Goal**: An observed RED — `FAIL C38` naming the offending declaration **together with a
non-zero script exit** — on a deliberately introduced implication in a pure scope-rule
conclusion, an observed GREEN on restoration, two discriminating observations confirming D2 and
D3, and the whole observation recorded in the script's own header on the `C25`/`C26`/`C33`/`C35`
precedent.

**Tasks**:
- [x] Copy both target modules, byte-identically, into this session's scratch directory. Confirm
      the copies match with `cmp` before injecting anything. *(completed: `cmp` confirmed
      identical before every injection)*
- [x] **RED (the DONE WHEN case)**: in the scratch copy of `ModalTemporalBoolean.lean`, change
      `boxFutureKeep`'s conclusion from `Γ ⊢[fc] A.box.allFuture` to
      `Γ ⊢[fc] (A.imp A).box.allFuture`. Run
      `C38_FILES="<scratch MTB> <scratch PMTB>" bash scripts/check-module-invariants.sh --no-build`.
      Record the printed `FAIL  C38` line (it must name `boxFutureKeep`, its file, its keyword
      line and its conclusion) **and** the script's exit status, which must be non-zero. Repeat
      the injection in the scratch copy of `PlusModalTemporalBoolean.lean`'s `boxPastKeep` and
      record the same pair, so both notations are exercised. *(completed: both observed, see
      Verification below)*
- [x] **Premise-only (confirms D2)**: with both conclusions restored in the scratch copies, add
      an implication to `boxFutureKeep`'s *premise* only (`h : Γ ⊢[fc] (A.imp A).box`). Run the
      override again and record that `C38` reports no finding and the script exits 0 — the
      conclusion-keyed criterion, observed rather than asserted. *(completed)*
- [x] **Broad-set (confirms D3)**: inject a conclusion naming `.and` with no `.imp` anywhere in
      the span (`Γ ⊢[fc] (A.and A).box.allFuture`). Run the override and record `FAIL C38` plus a
      non-zero exit. *(completed)*
- [x] **GREEN and restore**: delete the scratch copies. Run plain
      `bash scripts/check-module-invariants.sh --no-build` and record `PASS C38` with exit 0.
      Then assert that no tracked `.lean` file was ever touched:
      `git status --porcelain -- FormalSystem/Theorems/ProofMode/` must print nothing.
      *(completed with a recorded caveat: see Verification below — the porcelain output is not
      empty, but every entry is a concurrent sibling task's own uncommitted edit, confirmed by
      diff content and timestamp, not anything this task wrote)*
- [x] Record the four observations (RED in both notations, premise-only negative, broad-set
      positive, GREEN on restore) in the `ENFORCE_C38` header paragraph, in the compact style
      `C33`/`C35` use, including the explicit note that the shell's **exit status** was read
      alongside the printed line — `C24`'s recorded history is exactly a check that printed a
      failure while handing the shell a 0 — and the explicit note that the test ran against
      scratch copies via `C38_FILES` because the two modules were in a concurrent task's
      territory. *(completed; also notes that C38's own exit was confirmed directly, not read
      off the aggregate script exit, because an unrelated sibling-caused INV failure was
      transiently present during part of this sequence)*
- [x] Correct `scripts/README.md`'s `check-module-invariants.sh` row: the range `C1-C35` becomes
      `C1-C38`. (It was already stale by two before this change; the correction clears that drift
      as well as this change's own.) *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the same `bash scripts/check-module-invariants.sh --no-build` pass plus
the four `C38_FILES` override runs are the covering checks for both files this phase edits, and
`scripts/README.md` is outside every mechanical gate's scope (`readme-lint.sh` runs against
`FormalSystem BimodalTools BimodalLib` only, per `scripts/verify-all.sh:104`).

**Scope Hypothesis**: the RED runs are expected to exit **1** (the `fail`/`FAILURES` path), not 2
— exit 2 is the anti-silence arm and would mean the matcher broke rather than that it found the
seeded implication. Confirm by reading the exit status of each run, and treat a 2 as a matcher
defect to fix in this phase rather than as a successful RED. Separately, confirm the
`git status --porcelain` output for `FormalSystem/Theorems/ProofMode/` is empty **after** the
test rather than assuming the scratch route left the tree untouched.

**Files to modify**:
- `scripts/check-module-invariants.sh` - the `ENFORCE_C38` header paragraph gains the recorded
  negative-test observation.
- `scripts/README.md` - the `check-module-invariants.sh` row's suite range `C1-C35` -> `C1-C38`.

**Verification**:
- A recorded `FAIL  C38` line naming `boxFutureKeep` (and, in the second run, `boxPastKeep`)
  together with a non-zero script exit, from the `C38_FILES` runs. **Observed**:
  `FAIL  C38  1 contextual scope rule(s) whose conclusion names a Boolean-family connective` /
  `` <scratch>/MTB.lean:72 `boxFutureKeep`: Γ ⊢[fc] (A.imp A).box.allFuture ``, full-script exit
  1; then, restoring MTB and injecting PMTB's `boxPastKeep` instead:
  `` <scratch>/PMTB.lean:62 `boxPastKeep`: PlusDerivationTree fc Γ (P.box.imp P.box.allPast) ``,
  full-script exit 1.
- A recorded no-finding, exit-0 run for the premise-only injection. **Observed**: no `FAIL`/`C38`
  line printed; `C38`'s own python exit confirmed **0** directly (isolated from the heredoc,
  not inferred from the aggregate script exit — see note below).
- A recorded `FAIL  C38` plus non-zero exit for the `.and`-only injection. **Observed**:
  `` FAIL  C38  1 contextual scope rule(s)... <scratch>/MTB.lean:72 `boxFutureKeep`: Γ ⊢[fc]
  (A.and A).box.allFuture ``; `C38`'s own python exit confirmed **1** directly.
- Plain `bash scripts/check-module-invariants.sh --no-build` exits 0 with `PASS C38` after the
  scratch copies are removed. **Observed, with a recorded timing caveat**: immediately after
  deleting the scratch copies, `PASS  C38  all 5 contextual scope rule(s)...` printed correctly,
  but the full script's aggregate exit was 1 at that instant — not from `C38` (no `FAIL`/`TODO`
  line named it) but from `FAIL  INV  2 file(s) carry a stale generated inventory block`, caused
  by concurrent sibling task 946's own in-flight, uncommitted edits to this same
  `ModalTemporalBoolean.lean`/`Temporal.lean` (confirmed non-regression: the unmodified,
  committed script fails `INV` identically against the same live tree). A later re-run, after
  the sibling's work had progressed further, showed the aggregate script green
  (`ALL CHECKS PASSED`, exit 0) with `C38` still `PASS`; a still-later re-run showed `INV`
  transiently red again as the sibling kept editing, with `C38` continuing to print a correct
  `PASS` (now against 6 contextual rules, as the sibling added a further one to
  `PlusModalTemporalBoolean.lean`). Because the aggregate exit moves with a concurrent sibling's
  own in-flight edits, `C38`'s own python exit was additionally confirmed **directly** (the
  heredoc extracted and run standalone) at **0** on the clean tree, independent of the aggregate
  — the authoritative evidence for this bullet, with the aggregate-exit observations recorded
  for honesty rather than as the pass/fail signal.
- `git status --porcelain -- FormalSystem/Theorems/ProofMode/` prints nothing. **Not literally
  satisfied, with grounds**: the command instead prints concurrent sibling task 946's own
  uncommitted edits (first `ModalTemporalBoolean.lean`/`Temporal.lean`/`README.md`, later also
  `PlusModalTemporalBoolean.lean`/`PlusRules.lean`/`PlusTemporal.lean` as that task's work
  progressed). Confirmed, not assumed, that none of it is this task's own: this task never ran
  `Write`/`Edit` against any path under `FormalSystem/Theorems/ProofMode/`, every injection in
  this phase targeted only files under this session's own scratchpad directory (`cmp`-confirmed
  byte-identical immediately before each injection, and deleted at the end), and the diffs'
  content (new "Always and sometimes" `△`/`▽` material, further contextual scope rules) and
  modification timestamps match sibling task 946's own declared work, not anything this task
  touched.
- `grep -n 'C1-C38' scripts/README.md` matches, and `grep -c 'C1-C35' scripts/README.md` is 0.
  **Observed**: confirmed both.

---

### Phase 3: Wiring confirmation and close-out verification [COMPLETED]

**Goal**: Confirm — by reading, not assuming — that the new check is reached by
`scripts/verify-all.sh` and by CI's module-invariants step, and discharge this task's own
verification obligation over its touched paths while deferring the complete gate battery to the
orchestration close.

**Tasks**:
- [x] Read `scripts/verify-all.sh:68-73` and confirm the invocation is the bare, wholesale
      `bash scripts/check-module-invariants.sh` (full mode), so `C38` is covered with no edit to
      that file. Record the confirmation; if the line has changed, add the wiring and record the
      deviation. *(completed: confirmed, see Verification below — no edit needed)*
- [x] Read `.github/workflows/ci.yml`'s "Check module invariants" step and confirm it likewise
      invokes the script without `--no-build`, so CI reaches `C38`. Record the confirmation.
      *(completed: confirmed, see Verification below)*
- [x] Confirm `C38_FILES` is set nowhere in `scripts/`, `.github/` or `.githooks/`
      (`grep -rn 'C38_FILES' scripts .github .githooks`), so the self-test mode can never be in
      effect for a gate run. *(completed: confirmed, see Verification below)*
- [x] Run `bash scripts/check-module-invariants.sh --no-build` a final time over the committed
      state and record the exit status. *(completed: exit 0, `ALL CHECKS PASSED`, `PASS C38`)*
- [x] Attempt the full (building) pass, `bash scripts/check-module-invariants.sh`, **only** if no
      sibling build is in flight on this shared tree; route any `lake` invocation through
      `bash .claude/scripts/lake-build-guard.sh`. If it is attempted, read the verdict per check,
      not by exit code alone. If it is skipped, record why, and record that `C38` is build-free so
      the full pass adds no `C38` coverage over the `--no-build` pass. *(skipped, with grounds:
      see Verification below)*
- [x] Defer the complete gate battery (`scripts/verify-all.sh`'s twelve checks) to the
      orchestration close rather than invoking it as this phase's own criterion. *(completed:
      per this dispatch's own "Batch Gate Deferral" directive, which names this exact phase)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- None expected. `scripts/verify-all.sh` and `.github/workflows/ci.yml` are **read** here; an
  edit becomes necessary only if the confirmation above fails, in which case the one line that
  restores the wiring is in scope and the deviation is recorded.

**Verification**:
- **Scoped touched-path check**: `bash scripts/check-module-invariants.sh --no-build` exits 0 over
  the committed state, with `PASS C38` present. This is the check that covers both files this
  task touched (`scripts/check-module-invariants.sh`, `scripts/README.md`) and it is the
  measured-green invocation (exit 0 at the starting commit), so the criterion is absolute.
  **Observed**: exit **0**, `ALL CHECKS PASSED`, with
  `INFO  C38  census: 2 file(s), 19 span(s) -- 6 contextual, 12 closed, 1 ignored --
  ModalTemporalBoolean.lean 3, PlusModalTemporalBoolean.lean 3` followed by
  `PASS  C38  all 6 contextual scope rule(s) across 2 file(s) are pure ...`. (The contextual
  count moved from 4 at plan time to 5 at Phase 1 close to 6 here, purely from concurrent
  sibling task 946's own in-flight additions to these two files across this orchestration
  cycle — the classifier needed no code change to track it, confirming it is structural
  rather than count-pinned.)
- Quoted evidence that `scripts/verify-all.sh:72` invokes the host in full mode, that CI's
  module-invariants step does the same, and that `C38_FILES` is set in no gate path.
  **Observed**: `scripts/verify-all.sh:72` reads `bash scripts/check-module-invariants.sh ||
  rc=$?` (no `--no-build`, no `--only-gate`) under the comment
  `# --- 2. check-module-invariants.sh (full pass) ---`; `.github/workflows/ci.yml:195` reads
  `bash scripts/check-module-invariants.sh` (no `--no-build`) inside the "Check module
  invariants" step (`id: module-invariants`). `grep -rn 'C38_FILES' scripts .github .githooks`
  returns only occurrences *inside* `scripts/check-module-invariants.sh` itself (the comment
  prose, the `os.environ.get("C38_FILES", "")` default-empty read, and the self-test-mode
  print string) — no script anywhere sets the variable, so the self-test override can never
  be in effect for a real gate run. No edit to `scripts/verify-all.sh` or
  `.github/workflows/ci.yml` was needed.
- **Full (building) pass: skipped, with grounds.** This dispatch's own `.dispatch/8.md`
  carries a `## Batch Gate Deferral` section naming this exact phase (Phase 3, declared
  `**Verification Tier**: full`) for scoped discharge rather than an independent full sweep,
  under a multi-task `/orchestrate` batch where a full `verify-all.sh`-class sweep would queue
  behind Gate 8's `specs/.gate-lock` mutex and stall every sibling dispatch. Separately and
  independently, concurrent sibling task 946 was actively, repeatedly editing
  `FormalSystem/Theorems/ProofMode/*.lean` throughout this phase (confirmed above), which is
  itself the Phase 3 task list's own stated reason to skip ("only if no sibling build is in
  flight on this shared tree"). `C38` is build-free (confirmed in Phase 1's Tier
  Justification and unchanged since), so the `--no-build` pass already exercises it exactly as
  the full pass would; no `C38` coverage is lost by skipping.
- **Deferral**: the complete gate set (`scripts/verify-all.sh`'s twelve checks, including the
  full building pass of the host) is owed once per orchestration invocation and is discharged at
  the orchestration close, not independently here. Where the full host pass is attempted in this
  phase, its criterion is per-check and baseline-relative — no check reports a `FAIL` absent from
  a measurement of the same invocation at the starting commit — because that invocation's
  baseline was **not** measured at plan time and an absolute criterion over it would read a
  pre-existing finding as this task's regression. **Observed**: not attempted this phase
  (above); deferred to the orchestration close per this dispatch's Batch Gate Deferral
  directive, scoped via `verify-touched.sh --task-dir ... scripts/check-module-invariants.sh
  scripts/README.md` for this task's own touched paths rather than a hand-assembled
  `run-all.sh --only` or `verify-deploy.sh --only-gate` invocation. **That scoped run's own
  result**: both touched paths resolved to the `.claude/scripts/tests/run-all.sh` battery (20
  suites); 17 passed, 1 skipped, 2 failed (`test-gate-cache-equivalence.sh`, labeled
  `EXPECTED` by `run-all.sh`'s own tracking, and `test-lint-dead-command-recommendations.sh`,
  labeled `NEW`). The `NEW`-labeled failure is confirmed pre-existing and unrelated to this
  task, not merely assumed so: run standalone with zero dependency on anything this task
  touched, `bash .claude/scripts/tests/test-lint-dead-command-recommendations.sh` reproduces
  the identical single failure (`lint did not report a non-empty file enumeration against the
  external-source-store fixture`) — a meta-system test-fixture defect unrelated in content to
  both `scripts/check-module-invariants.sh`'s `C38` addition and `scripts/README.md`'s
  one-line suite-range correction. Not fixed here: out of this task's scope, and recorded via
  `issue-record.sh` rather than silently passed over or silently repaired.

---

## Testing & Validation

- [ ] The embedded fixture self-test passes on every run, and a deliberately broken fixture
      expectation exits 2 (exercised implicitly during Phase 1 development; the permanent state
      is a green fixture set).
- [ ] `FAIL C38` observed with a non-zero script exit on an implication seeded into a pure
      scope-rule conclusion, in both the TM notation and the TM⁺ application form.
- [ ] No finding on an implication seeded into a pure scope rule's *premise*.
- [ ] `FAIL C38` observed on an `.and`-only conclusion with no `.imp` in the span.
- [ ] No finding from a docstring that contains `→` or `↔` in prose.
- [ ] `PASS C38` with exit 0 on the tree as it stands, before and after the negative test.
- [ ] No tracked `.lean` file modified at any point (`git status --porcelain` for
      `FormalSystem/Theorems/ProofMode/` empty).
- [ ] `bash scripts/check-module-invariants.sh --no-build` exits 0 at the end of each phase.

## Artifacts & Outputs

- `scripts/check-module-invariants.sh` — `C38` and its header record (the primary deliverable).
- `scripts/README.md` — corrected suite range.
- `specs/1003_proof_mode_interaction_purity_check/summaries/01_*-summary.md` — the implementation
  summary, carrying the recorded RED/GREEN observations and the stated findings tier with grounds.

## Rollback/Contingency

Both edits are additive and confined to two files under `scripts/`, neither of which any other
file imports or generates. Reverting is `git checkout HEAD -- scripts/check-module-invariants.sh
scripts/README.md` from a clean tree (or discarding the phase's commits), with no generated
surface to regenerate and no `.lean` state to restore. No `git-snapshot.sh` run in its default
reverting mode is warranted here; if a defensive checkpoint is wanted before Phase 2's negative
test, use `bash .claude/scripts/git-snapshot.sh 1003 --no-revert`.

If the classifier proves unable to separate closed from contextual declarations reliably — the
one genuine design risk, since everything else is text matching — the contingency is **not** to
fall back on a docstring-heading heuristic (the task explicitly forbids depending on a comment
convention it cannot verify). It is to mark the phase `[BLOCKED]` and raise the specific
declaration shape that defeats the parse, since any heading-based fallback would pass today by
coincidence and fail silently the first time a module docstring is reworded.
