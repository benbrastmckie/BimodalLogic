# Research Report: Task #1000

**Task**: 1000 - Reconcile paper definitions of record
**Started**: 2026-11-26T00:00:00Z
**Completed**: 2026-11-26T00:00:00Z
**Effort**: small (manifest-row-level edit to one record file)
**Dependencies**: None
**Sources/Inputs**: - Codebase (`docs/reference/paper-definitions-of-record.md`,
  `scripts/check-paper-definitions.sh`, `FormalSystem/`, `docs/`, `typst/`, `specs/`), live run of
  the gate against `~/Philosophy/Papers/PossibleWorlds/JPL/possible_worlds.tex`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The task's own framing is confirmed exactly: `lem:uniq` and `thm:s5` drifted because the
  manuscript restated both from the free operator variable `Q` to explicit operator terms `T`
  and `U` (`lem:uniq`) / `T` (`thm:s5`), with the paper's own `% NEW CHANGE:` comment giving the
  reason — a free `Q` lets the hypothesis `Str^OO(Q)` generalize by `I4` to "every operator is
  objective", which the paper's comprehension principle at bottom refutes, so the variable form
  was only vacuously true. The pinned record still carries the old variable-`Q` text for both.
- **Zero files outside `docs/reference/paper-definitions-of-record.md` itself and `specs/**`
  cite either anchor.** `grep -rn "lem:uniq"` / `"thm:s5"` across the whole repository returns
  only the record file and task-management artifacts (two prior tasks' gate-FAIL notes, and
  this task's own description). No `.lean`, `.typ`, or other `docs/**` file depends on the
  superseded variable form. This is the same "zero citing files" bar the record's own 2026-10-15
  "BX/TM demotion wave" entry already used to justify absorbing `def:id`, `thm:exist`, and
  (then) `lem:uniq`/`thm:s5` themselves without a consequence review — the bar is met again.
- **A re-pin of these two anchors is safe and self-contained**: update each anchor's quoted
  `\begin{Lthm}...\end{Lthm}` / `\begin{Tthm}...\end{Tthm}` block and its `sha256:` line in the
  record's prose section, and update the two manifest rows
  (`lem:uniq|env|-|-|<new-hash>`, `thm:s5|env|-|-|<new-hash>`) — no Lean, doc, or Typst file
  needs to change as a consequence.
- **Important finding beyond the task's own framing**: the live gate, run now, reports **26**
  recorded definitions drifted, not 2. The manuscript has moved again since this task was filed
  (consistent with the record's own history of repeated mid-task drift). The other 24 drifted
  anchors are **not** cosmetic-only in the majority, and several (`def:BX`, `def:BL-semantics`,
  `def:BLstar-semantics`, `def:frame`, `def:task-relation`, `cor:tm-completeness`, `def:S5`,
  `def:TMplus`, `app:discrete`, etc.) are each cited by 5-90 files outside `specs/**` — a much
  larger reconciliation than this task's two named anchors. See Findings and Recommendations
  for the scoping decision this creates.

## Context & Scope

Task 1000 asks specifically whether `docs/reference/paper-definitions-of-record.md` should be
re-pinned to the manuscript's operator-term restatement of `lem:uniq` and `thm:s5`, and whether
anything downstream cites the superseded variable form. The paper
(`~/Philosophy/Papers/PossibleWorlds/JPL/possible_worlds.tex`) is present on disk in this
environment, so `scripts/check-paper-definitions.sh` ran against the live working tree rather
than reporting the neutral CI skip. Research covered: (1) re-running the gate and isolating the
`lem:uniq`/`thm:s5` drift detail; (2) a repository-wide citation search for both anchors outside
the record file and `specs/**`; (3) cross-checking two prior tasks' artifacts (961, 977) that
already recorded the same two-anchor FAIL, to confirm this drift is not new noise; (4) reading
the record's own manifest-row and fenced-block format for these two anchors to scope the
mechanical edit; and (5) because the live gate turned out to report drift on 26 anchors rather
than 2, a citation-count sweep of the other 24 to size the residual problem the task description
did not anticipate.

## Findings

### Codebase Patterns

- **Gate mechanics** (`scripts/check-paper-definitions.sh`): a fast path exits 0 (case a) only
  when the *whole-file* checksum of the live paper matches the record's `FILE_CHECKSUM`
  sentinel. Whenever it doesn't, the script always walks every manifest row independently and
  re-hashes each anchor's resolved text against its recorded `expected_hash` — the per-anchor
  check never short-circuits on the whole-file mismatch. Consequence: re-pinning only the two
  manifest rows for `lem:uniq` and `thm:s5` (and leaving the `FILE_CHECKSUM`/`PINNED_COMMIT`
  sentinels untouched) is mechanically sound and will not mask the other anchors' drift — the
  gate will correctly continue to report case (c) FAIL on the remaining 24 until a separate
  correction absorbs them. Bumping the whole-file sentinel now, without reviewing those 24,
  would instead make the fast path report a false case-(a) pass next run and must not be done.
- **Manifest row format** confirmed at `docs/reference/paper-definitions-of-record.md:2443-2444`:
  `lem:uniq|env|-|-|3fe647f782b71327a8cedfae5e80a83e143453fef4b77ef96fd465369b4866b9` and
  `thm:s5|env|-|-|be08911a0adace5f87b4870bf80a22ad92cb5e16303628887d8087a529ed57f8`. Both are
  `kind=env` (whole `\begin{...}...\end{...}` block), no `enclosing`/`locator`. The prose
  sections to update are at lines ~2268-2274 (`lem:uniq`) and ~2315-2328 (`thm:s5`), each a
  fenced ` ```latex ` block immediately followed by a `sha256:` line.
- **Exact drift** (re-derived live, 2026-11-26):
  - `lem:uniq` OLD (sha256 `3fe647f7...66b9`): `If $\vdash \Str^{\OO}(\Q)$ and $\vdash
    \Str^{\OO}(\P)$, then $\vdash \forall p(\Q p \leftrightarrow \P p)$.` NEW (sha256
    `748b000f...41672`): `If $\vdash \Str^{\OO}(T)$ and $\vdash \Str^{\OO}(U)$ for operator
    terms $T$ and $U$, then $\vdash \forall p(T p \leftrightarrow U p)$.` — carries a `% NEW
    CHANGE:` comment: "uniqueness is stated for operator terms T and U rather than operator
    variables, as thm:s5 is."
  - `thm:s5` OLD (sha256 `be08911a...57f8`): `If $\vdash \Str^{\OO}(\Q)$, then $\vdash \forall
    p(\Q p \rightarrow \Q\Q p)$, $\vdash \forall p(p \rightarrow \Q\Dual{\Q}p)$, and $\vdash
    \forall p(\Q p \rightarrow p)$.` NEW (sha256 `2e544814...fcd6d`): same shape with `Q`
    replaced by `T` throughout, plus the `% NEW CHANGE:` comment quoted in the task description
    (the `I4`/comprehension-at-bottom rationale).
  - Both drifted text blocks are captured verbatim above the record's own fenced blocks, so no
    further live-paper access is needed to perform the edit — the new text is already quoted in
    this report and in the gate's own last run output.
- **Precedent for the "zero citing files" bar**: the record's 2026-10-15 "BX/TM demotion wave"
  entry (`docs/reference/paper-definitions-of-record.md` lines ~142-159) already used exactly
  this test — "each has zero citing files under `FormalSystem/` or `docs/` other than this
  record file itself" — to justify absorbing `def:id`, `thm:exist`, and (at that time) the
  then-current text of `lem:uniq`/`thm:s5` on the user's recorded authorization, and separately
  absorbed a *new*, unauthorized `thm:s5` drift on the same measured basis ("`grep -rln thm:s5`
  ... returns this record file alone"). Re-running that same check now for both anchors
  (`grep -rn "lem:uniq\|thm:s5" .` excluding the record and `specs/**`) returns nothing, so the
  bar that already-established precedent used is met again for this drift.
- **Confirmation this drift is not spurious**: two already-completed tasks' artifacts
  independently recorded the same two-anchor gate FAIL while doing unrelated work —
  `specs/961_proof_mode_axiom_audit_and_cost_baseline/summaries/01_axiom-audit-cost-baseline-summary.md`
  ("Paper-anchor drift on `lem:uniq` and `thm:s5` in LaTeX manuscript text") and
  `specs/977_connective_signature_layer_shared_primitives/summaries/02_connective-signature-layer-summary.md`
  ("`scripts/check-paper-definitions.sh` exits 1 on drift ... anchors such as `thm:s5`"). Both
  explicitly note their own phase touched neither the paper nor the record, i.e. this drift was
  already present and already noticed as out-of-scope before task 1000 was filed to carry it.

### External Resources

- None consulted — this is a purely internal reconciliation between a pinned record file and a
  manuscript already present on disk; no external documentation or best-practice research
  applies.

### The residual 24-anchor drift (beyond this task's named scope)

The live gate run (`bash scripts/check-paper-definitions.sh`, exit 1) reports **26** total
drifted anchors, not the 2 the task description names:
`def:task-relation`, `def:frame`, `def:constraints`, `lem:nesting`, `lem:nonempty`,
`lem:constraint`, `lem:admissible`, `def:BL-semantics`, `def:BLplus-language`,
`def:frame-validity`, `def:logical-consequence`, `def:S5`, `def:BX`, `def:BX-z`, `def:BX-d`,
`def:BX-r`, `def:TMplus`, `app:discrete`, `def:frame-properties`, `def:BLstar-semantics`,
`cor:saturation-finite`, `cor:tm-completeness`, `def:id`, `thm:exist`, `lem:uniq`, `thm:s5`.
Two of these (`def:task-relation`, `cor:tm-completeness`) carry only cosmetic LaTeX-macro drift
(an `enumerate` option spelling change, e.g. `[wide=0pt,labelsep=.1in,...]` to `[named]`, and a
`\vspace{...}` to `\listclosegap`/`\listprosegap` macro swap) with no textual change otherwise.
The rest carry real prose/notation changes. A citation sweep of the other 24 (excluding
`lem:uniq`/`thm:s5`, already covered above) found most are heavily cited outside `specs/**`:
`def:frame` (90 files), `def:BLstar-semantics` (41), `def:BX` (33), `def:BL-semantics` (29),
`def:BX-z` / `def:task-relation` (24 each), `cor:tm-completeness` (21), `def:frame-validity`
(17), `def:TMplus` / `def:frame-properties` (15 each), `cor:saturation-finite` (14),
`lem:admissible` (9), `app:discrete` / `def:logical-consequence` / `def:constraints` (8 each),
`lem:constraint` (11), `def:BX-r` (11), `def:BX-d` (7), `def:S5` (5), `def:BLplus-language` (4);
only `lem:nesting` and `lem:nonempty` have zero outside citations. This is a materially larger
reconciliation than task 1000's own description anticipates, and is not addressed by any
concurrent sibling task in this cycle (999, 997, 988 — none touch `docs/reference/paper-
definitions-of-record.md` or the paper). It mirrors the record's own documented history of
"the paper moved three times during the implementation dispatch alone" recurring yet again.

## Recommendations

- Re-pin exactly the two manifest rows and their two prose blocks for `lem:uniq` and `thm:s5` to
  the live text and hashes quoted in Findings above, using `check-paper-definitions.sh
  --resolve "lem:uniq|env|-|-"` and `--resolve "thm:s5|env|-|-"` to re-derive and verify the new
  text/hash pair at implementation time (the paper may have moved again between this research
  pass and implementation — re-resolve rather than trusting this report's quoted hashes
  verbatim). Add a short "Drift correction" narrative entry (matching the file's own established
  style) naming the operator-term restatement and the `I4`/comprehension rationale, citing the
  zero-outside-citations basis for the no-consequence absorption.
- Do **not** touch the `FILE_CHECKSUM` / `PINNED_COMMIT` whole-file sentinels in this task: they
  must stay at their current ("BX/TM demotion wave") values, since the other 24 anchors remain
  genuinely drifted and unreviewed. Bumping the sentinels now would make the gate's fast path
  falsely report case (a) on the next unrelated run.
- Recommend filing a separate, dedicated follow-up task for the residual 24-anchor wave,
  structured like the precedent `specs/archive/801_repin_bx_tm_anchor_wave_post_788_paper_
  revision/` task (its own research/plan/implementation cycle, reviewing each heavily-cited
  anchor's citing files individually) rather than folding it into task 1000's narrowly-filed
  scope. This is a recommendation for the next `/orchestrate` planning or task-creation pass, not
  an action this report takes.
- No Lean, Typst, or other `docs/**` change is needed as a consequence of the `lem:uniq`/`thm:s5`
  re-pin itself — the plan phase for task 1000 can scope purely to the record file.

## Decisions

- **The record should be re-pinned to the operator-term statements for `lem:uniq` and `thm:s5`.**
  Basis: the manuscript is the read-only ground truth the record exists to track; the paper's own
  comment gives a sound mathematical reason for the change (the free-variable form was only
  vacuously true); and the zero-outside-citations check — the same bar the record's own prior
  wave used — confirms no downstream consequence.
- **Nothing downstream cites the superseded variable form.** Verified by direct repository-wide
  grep for both anchor labels; the only hits are the record file itself and `specs/**`
  task-management artifacts recording the gate's prior FAIL state, not usages of the definitions.
- **This task's scope stays bounded to the two named anchors.** The additional 24-anchor drift
  discovered during this research is real and heavily cited, but expanding task 1000 to absorb
  it would exceed what was filed and risks an under-reviewed bulk re-pin of load-bearing,
  Lean-cited definitions; it is better carried by its own dedicated task.

## Risks & Mitigations

- **Risk**: the manuscript moves again between this research pass and the implementation phase
  (the record's own history shows this happening repeatedly, including mid-dispatch). **Mitigation**:
  implementation must re-resolve both anchors via `--resolve` immediately before writing the new
  text/hash, and must re-verify the old block's hash against the manifest before replacing it, per
  the record's own "no placement assumed" discipline documented in its prior drift-correction
  entries.
- **Risk**: an implementer might be tempted to "fix the gate" wholesale by bumping the whole-file
  checksum sentinel to the current live value. **Mitigation**: explicitly called out above as
  prohibited for this task; the gate is expected to keep failing on the other 24 anchors after
  this task's edit, and that is correct, not a regression.
- **Risk**: scope creep into the other 24 anchors during implementation, given how visible they
  are once the gate is run. **Mitigation**: this report documents the residual drift and a
  concrete follow-up recommendation precisely so implementation does not feel pressure to absorb
  it ad hoc; the plan phase should state explicitly that the 24-anchor residue is out of scope and
  expected to remain red.

## Context Extension Recommendations

- none

## Appendix

- Search queries used: `grep -rn "lem:uniq" --include="*.md" --include="*.lean" --include="*.typ"
  .`; same for `thm:s5`; `grep -rln "Uniqueness"` and `"Str"` combinations over `FormalSystem/`;
  `grep -rn "Uniqueness Theorem\|strongest objective modality\|operator variable Q" docs/
  FormalSystem/ typst/ README.md` (ruled out `FormalSystem/Theorems/ModalS5.lean`'s "Modal S5
  Theorems" as an unrelated homonym — that is the Lean axiom-system S5 for the box operator, not
  the paper's `Str^OO` existence/uniqueness/S5-closure theorems); per-anchor outside-citation
  sweep over the 24 residual drifted anchors.
- Commands run: `bash scripts/check-paper-definitions.sh` (live run, exit 1, 26 drifted); manual
  inspection of `docs/reference/paper-definitions-of-record.md` manifest rows (lines 2443-2444)
  and prose blocks (lines ~2260-2328).
- References: `docs/reference/paper-definitions-of-record.md` (the record under reconciliation,
  especially its "Drift correction (2026-10-15): the BX/TM demotion wave" section for the
  citing-file-count precedent); `scripts/check-paper-definitions.sh` (gate mechanics);
  `specs/961_proof_mode_axiom_audit_and_cost_baseline/summaries/01_axiom-audit-cost-baseline-summary.md`
  and `specs/977_connective_signature_layer_shared_primitives/summaries/02_connective-signature-layer-summary.md`
  (independent prior confirmation of the same two-anchor drift); `specs/archive/
  801_repin_bx_tm_anchor_wave_post_788_paper_revision/` (precedent structure for a dedicated
  multi-anchor repin task, recommended for the residual 24-anchor drift).
