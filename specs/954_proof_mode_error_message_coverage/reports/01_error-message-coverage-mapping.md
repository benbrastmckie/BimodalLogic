# Research Report: Task #954

**Task**: 954 - Proof mode: error-message coverage
**Started**: 2026-11-27T21:39:00Z
**Completed**: 2026-11-27T22:15:00Z
**Effort**: Medium (measurement-heavy; the mapping, not the backfill, was the work)
**Dependencies**: Sequencing only — `proof_mode_split_shared_test_and_guide_files` (test layout). Verified landed: commit `a69c86ab4`. Hard: none.
**Sources/Inputs**:
- Codebase: `FormalSystem/Automation/ProofMode/*.lean`, `Tests/BimodalTest/Automation/**`, `scripts/verify-all.sh`, `.github/workflows/ci.yml`, `scripts/*-allowlist.txt`, `lakefile.toml`
- lean-lsp MCP `lean_run_code` (four compiled probes against the built project)
- Isolated `git worktree --detach HEAD` gate run (`check-copyright-headers.sh`, `check-header-attribution.sh`)
- Mathlib search tools: not used — no Mathlib lemma is at issue in this record
**Artifacts**:
- `specs/954_proof_mode_error_message_coverage/reports/01_error-message-coverage-mapping.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The measured baseline is 32 of 144 in-scope sites covered (22.2%); 112 are uncovered (77.8%).**
  This is the number the record asked for and did not have. It is *not* obtainable by comparing
  the record's two raw counts (144 sites vs. 56 `#guard_msgs` blocks): 16 of those 56 blocks are
  `info:`-kind `#print axioms` rows, 6 of the 40 `error:`-kind blocks pin errors thrown from
  **outside** the in-scope tree, and one covered site is pinned by four separate blocks.
- **The record's scope inventory is stale in its file names, and the totals moved.** `Basic.lean`
  and `Discrete.lean` do not exist: the sequencing dependency (commit `a69c86ab4`) renamed
  `Basic.lean` → `Boolean.lean` and merged `Discrete.lean` into `TemporalZTime.lean`. Measured
  total is **144**, not 142. The in-scope `throwErrorAt` count is **1** (`Simplification.lean:162`),
  not 8 — the other 8 are all in the out-of-scope `FormalSystem/Tactic/FormulaViews.lean`.
- **Message text alone is not a sound site key, and this was measured, not reasoned.** Four
  distinct matcher designs were prototyped against the real corpus; the naive ones produced
  three measured false positives and one measured false negative. The sound design is
  *anchored full-template* matching: brace-aware literal scanning, `---`-split of multi-message
  docstrings, backslash-escape expansion, and `re.fullmatch` of the whole message template
  (interpolations → wildcards) against the whole expected message. Substring matching is wrong.
- **Even the sound matcher is non-injective for 5 sites in 2 classes**, because distinct sites
  throw byte-identical messages. The check therefore cannot infer the site-to-test mapping from
  message text alone; it needs a **declared manifest** (one row per site), with the matcher used
  to *validate* rows rather than to *discover* them.
- **`#guard_msgs` works on these sites and has teeth; `fail_if_success` is message-blind.** Both
  were confirmed by compiled probe, which settles the record's instruction to prefer the former.
- **Wiring the new check costs two counters in two files**, not one: both `scripts/verify-all.sh:34`
  and `.github/workflows/ci.yml:394` hard-code `expected=11` and fail if the reported-outcome
  count disagrees.

## Context & Scope

Researched: how to relate the 144 `throwError`/`throwErrorAt` sites under
`FormalSystem/Automation/ProofMode/` to the message-asserting negative tests under
`Tests/BimodalTest/Automation/`, and what a mechanical regression check over that relation must
do to be sound.

In scope (measured, per-file, `throwError` + `throwErrorAt` occurrences):

| File | Sites | of which `throwErrorAt` | Covered | Uncovered |
|---|---|---|---|---|
| `Rewriting.lean` | 35 | 0 | 2 | 33 |
| `Modal.lean` | 27 | 0 | 6 | 21 |
| `Temporal.lean` | 26 | 0 | 10 | 16 |
| `Boolean.lean` | 14 | 0 | 0 | 14 |
| `Simplification.lean` | 11 | 1 | 1 | 10 |
| `Meta.lean` | 10 | 0 | 1 | 9 |
| `TemporalBoolean.lean` | 9 | 0 | 8 | 1 |
| `Carrying.lean` | 5 | 0 | 2 | 3 |
| `TemporalZTime.lean` | 5 | 0 | 2 | 3 |
| `RuleRegistry.lean` | 2 | 0 | 0 | 2 |
| `ModalBoolean.lean` | 0 | 0 | — | — |
| **TOTAL** | **144** | **1** | **32** | **112** |

Out of scope, confirmed by measurement so the matcher's file filter can be written precisely:

- `FormalSystem/Tactic/` — 16 sites (`FormulaViews.lean` 8, all `throwErrorAt`;
  `FormulaPositions.lean` 6; `FormulaSyntax.lean` 2). Belongs to a separate record.
- `FormalSystem/Automation/Tactics/` — **20 sites** (`Search.lean` 14, `Commands.lean` 3,
  `Deduction.lean` 2, `UserTactics.lean` 1). The record names neither this directory nor its
  count; it is a sibling of the in-scope tree and the matcher must exclude it explicitly, or the
  denominator silently grows by 20.
- `FormalSystem/Automation/{ProofMode,Normalization,SuccessPatterns}.lean` and
  `FormalSystem/Automation/ProofSearch/` — 0 sites each.

## Findings

### Codebase Patterns

**Site inventory drift.** `git show --stat a69c86ab4` ("tactic modules into family names") records
`Basic.lean => Boolean.lean` as a pure rename and `Discrete.lean` (−129 lines) folded into
`TemporalZTime.lean` (+122). `Boolean.lean` carries exactly the 14 sites the record attributes to
"Basic", confirming the identification. Net total moved 142 → 144 (`Modal.lean` 26 → 27,
`Carrying.lean` 4 → 5).

**Test-layout drift, in the task's favour.** The record says
`Tests/BimodalTest/Automation/ProofMode/` "is created by the M0 operator-family layout work this
record sits behind transitively". That directory **now exists** with ten family-named files, so
the prescribed path for `ErrorTest.lean` is correct as written and needs no flattening. The named
old files map as: `ProofModeAxioms` → `ProofMode/AxiomAuditTest.lean` (18 `#guard_msgs`, not 16),
`ProofModeTemporalTest` → `ProofMode/TemporalTest.lean`, `ProofModeBooleanTest` →
`ProofMode/BooleanTest.lean` (6+2, not 4+2), and the record's `ProofModeTest 3+2` has become
`ProofMode/ModalTest.lean` (5+2) — `ProofModeTest.lean` is now an **import-only aggregator** with
zero assertions of its own.

**The wiring point for the new test file is exactly one line.** `Tests/BimodalTest.lean` does not
import the `ProofMode/` files directly; `Tests/BimodalTest/Automation/ProofModeTest.lean` imports
all ten, and `Tests/BimodalTest.lean:70` imports that aggregator. `ErrorTest.lean` must therefore
add `import BimodalTest.Automation.ProofMode.ErrorTest` to `ProofModeTest.lean` (alphabetically
between `CarryingTest` and `ModalBooleanTest`). **Nothing gates this**: `verify-all.sh` check 9
runs `mk_all --lib FormalSystem --check`, which covers the `FormalSystem` root only, and
`readme-lint.sh` is invoked as `readme-lint.sh FormalSystem BimodalTools BimodalLib` — `Tests` is
absent from both. An unimported test file compiles nowhere and asserts nothing, silently.

**The `#guard_msgs` assertion shape in this tree.** `/-- error: <text> -/` immediately preceding
`#guard_msgs in`, with interpolated values appearing **rendered** in the expected text
(`expected 1 body hypothesis names …` pins `Modal.lean:124`'s `expected {formulas.size} …`). A
docstring may hold several messages separated by a `---` line; one such block exists
(`TemporalZTimeTest.lean:69`, pinning `the frame class of the goal is undetermined` plus
`unsolved goals`).

**In-source unreachability reasoning already exists, in the exact register the allow-list wants.**
Two precedents, neither of which the record anticipates:

- `ModalTest.lean:166-177` carries a prose block naming two sites ("`Modal.lean`'s 'expected a
  native derivation', in the guarantee loop of `scopedGuarantees`" and "`Meta.lean`'s … in
  `proofJudgment`"), stating why each has no constructible trigger and recording that both were
  "established by compiled probe, not by reading".
- `Temporal.lean:130-134` argues in-source that its `catch` arm is unreachable ("`FrameClass` has
  exactly four constructors and `Decidable (FrameClass.ZTime ≤ ·)` is synthesizable at every one
  of them … a `maxRecDepth` or an interrupt is not reachable from a test").

The allow-list should **consolidate and cite** these, not restate them in a second place that can
drift from the source.

**The repository's allow-list convention is settled and should be followed.** Twenty
`scripts/*-allowlist.txt` / `*-baseline.txt` files exist. The shape (from
`clause-shape-allowlist.txt` and `debug-artifact-allowlist.txt`): a long explanatory header; one
row per entry; **a `#` reason line directly above each row**; an explicit admission bar; and
**bidirectional** checking — "every hit has a row, every row has a hit (a stale row is a FAIL),
and every row's anchor still resolves on the tree". `clause-shape-allowlist.txt` also states the
discipline this record needs verbatim: the file "does NOT decide … membership: the VERDICT column
is the recorded human judgement, and the check never infers one."

**Aggregator wiring is two counters in two files.** `scripts/verify-all.sh:34` sets `expected=11`
and exits 1 when the reported-outcome count disagrees; the live path has exactly 11 `report`
calls (14 total, 3 of them in the lake-unavailable `else` branch). `.github/workflows/ci.yml:394`
sets its own independent `expected=11`, and `verify-all.sh`'s header states ci.yml "is the source
of record … If the two ever disagree, ci.yml wins and this script is stale." A lake-independent
check 12 placed before the lake block needs a `report` call, both counters bumped to 12, and a
ci.yml step with its own `id:` — and **no** `SKIPPED` mirror in the `else` branch.

**Executable-bit policy, measured.** `verify-all.sh` check 10's sub-check fails on any
`git ls-files -s -- '*.lean'` entry with mode `100755`. It scans `*.lean` only. So
`scripts/check-proof-mode-error-coverage.sh` must be mode `100755` (matching every sibling script)
and `ErrorTest.lean` must not be.

### External Resources

No Mathlib declaration, tactic, or upstream API is at issue in this record: the whole surface is
this repository's own elaborators and its own test corpus. `lean_leansearch` / `lean_loogle` /
`lean_leanfinder` were deliberately not called — there is no lemma to find, and a rate-limited
call with no question to answer is noise. The only external contract consulted is Lean's own
`#guard_msgs` / `fail_if_success` behaviour, which was measured directly rather than looked up
(see Tactic Survey Results).

### Recommendations

- **Use anchored full-template matching, not substring matching, as the check's validator.**
  The matcher must: (a) scan the message literal **brace-aware**, so a quote inside an
  interpolation does not terminate the string; (b) join backslash line-continuations before
  scanning; (c) split each `#guard_msgs` docstring on `---` separator lines into individual
  messages and keep only `error:`-kind ones; (d) expand backslash escapes (`\n`, `\t`) in the
  site literal; (e) replace each `{…}` with a non-greedy wildcard and require `re.fullmatch` of
  the whole template against the whole expected message.
  *[No compiled gate applicable — the check being specified does not yet exist. Measured by
  prototype against the real corpus instead: the four naive variants were run and each defect
  below is a measured count, not an estimate.]*
  - Quote-terminated scanning truncates the literal at **2** sites (`Carrying.lean:110`,
    `Temporal.lean:312`), both of which embed a quoted string inside an interpolation.
  - Substring matching produced **2 measured false positives**: `ModalTest.lean:160`
    (`expected 1 body hypothesis names in the supplied guarantee order`, which exercises
    `Modal.lean:124`) was credited to `Boolean.lean:25`'s `lstart expected {formulas.size}
    hypothesis names`; and `TemporalZTimeTest.lean:69` was credited past its `---` boundary.
    Anchoring removes both.
  - Un-split docstrings produced **1 measured false negative**: `Temporal.lean:120` is genuinely
    pinned by `TemporalZTimeTest.lean:69`'s first message and is lost if the block is matched as
    one blob.
  - Naive escape handling produced **1 further measured false positive**: `Temporal.lean:140`
    (whose message is `:138`'s plus `\n{original}`) matched `:138`'s single-line expectation until
    `\n` was expanded to a real newline. Final count moved 33 → 32 on that one correction alone.
  - A **latent** containment hazard was also measured and is about to become live: the prefix
    `expected a native derivation` (5 sites) is a proper substring of `Meta.lean:160`'s
    `expected a native derivation, not a semantic fact or a validity proof`. No test pins the
    longer message today, so the false positive is dormant — but this task's own backfill will pin
    it, at which point substring matching would silently credit all 5 shorter sites. Anchoring
    forecloses it.

- **Drive the check from a declared per-site manifest; use the matcher only to validate rows.**
  Message text is non-injective even under the sound matcher: **2 classes covering 5 sites**
  remain, measured —
  `TemporalTest.lean:194` fullmatches both `Meta.lean:162` and `Temporal.lean:418` (identical
  `different object languages; supply an explicit derivation embedding`), and
  `TemporalTest.lean:219` fullmatches `Modal.lean:318`, `Temporal.lean:485` **and**
  `TemporalZTime.lean:204` (identical ``expected `future` or `past` ``). A check that infers the
  mapping would declare all three covered on the strength of one test. The manifest must carry one
  row per site with an explicit disposition (`covered <test-file> <test-line-or-anchor>` /
  `unreachable <reason>`), and the check asserts bidirectionality in the established style: every
  site has a row, every row resolves to a real site, and every `covered` row's named test actually
  fullmatches that site's template.
  *[No compiled gate applicable — the manifest format is being introduced by this record.]*

- **Anchor manifest rows on `(file, enclosing declaration, message template, occurrence ordinal)`,
  never on a line number.** Measured: enclosing-declaration attribution resolves for **144/144**
  sites (66 distinct buckets, largest 10). `(file, decl, message)` is unique for **140** sites; **4
  keys collide**, covering 8 sites, so an occurrence ordinal within the bucket is required to close
  it: `Carrying.lean carriedFacts` ×2 (`no carrying rule enters the {…} scope`),
  `Modal.lean possibilityCases` ×2 (`possibility cases require a possibility conclusion`),
  `Modal.lean possibilityCases` ×2 (`expected a native derivation`), and
  `Modal.lean elab_rules` ×2 (``expected `necessity` or `settled` ``).
  *[No compiled gate applicable — anchor scheme introduced by this record; the uniqueness figures
  above are measured over the current tree.]*

- **Place `ErrorTest.lean` at `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` with the
  standard Mathlib-shaped header, and add its one import line to `ProofModeTest.lean`.**
  *[VERIFIED: PASS — a candidate `ErrorTest.lean` (header + one real `#guard_msgs` fixture) plus
  the `ProofModeTest.lean` import line were landed in an isolated `git worktree --detach HEAD` and
  the two existing gates that decide a new `.lean` file's acceptance were run against it:
  `check-copyright-headers.sh --strict FormalSystem Tests BimodalTools BimodalLib` →
  `conforming 1007 / nonconforming 0 / missing 0`, rc 0; and
  `check-header-attribution.sh --strict FormalSystem Tests BimodalTools BimodalLib` →
  `unreviewed candidate pairs: 0`, rc 0. The worktree was removed afterwards. Note for the plan:
  `check-copyright-headers.sh` enumerates with `find`, not `git ls-files`, so an untracked new
  file is already in its denominator.]*

- **Assert with `#guard_msgs`, never a bare `fail_if_success`.**
  *[VERIFIED: PASS — compiled probe via `lean_run_code`. `#guard_msgs` with `/-- error: lintro
  expected an object-language implication -/` on `lstart h; lintro hx` elaborated clean; the same
  fixture with a deliberately wrong pinned message produced `❌️ Docstring on #guard_msgs does not
  match generated message`, so the assertion has teeth. In the same snippet,
  `fail_if_success lintro hx` and `fail_if_success lsplit` **both** succeeded on the same goal,
  confirming that a bare `fail_if_success` discriminates nothing about which of two distinct sites
  fired.]*

- **Bump both `expected=11` counters, and add a `ci.yml` step, when wiring check 12.**
  *[VERIFIED: PASS on the precondition the gate actually asserts — counted 11 `report` calls on
  `verify-all.sh`'s live path (14 total minus the 3 in the lake-unavailable `else` branch), exactly
  matching `scripts/verify-all.sh:34`'s `expected=11`; `.github/workflows/ci.yml:394` carries an
  independent `expected=11`. Both must become 12 in the same change, or the aggregator exits 1 on
  the count mismatch rather than on any real finding. The full-aggregator run itself was NOT
  executed — see Risks.]*

## Decisions

1. **The denominator is 144, and the matcher recognizes both `throwError` and `throwErrorAt`.**
   The record's 142 is superseded by measurement; the file filter is
   `FormalSystem/Automation/ProofMode/*.lean` exactly, excluding `FormalSystem/Automation/Tactics/`
   (20 sites) and `FormalSystem/Tactic/` (16 sites) explicitly rather than by accident of glob.
2. **Coverage means "a `#guard_msgs` block whose expected `error:` message fullmatches the site's
   message template"** — not "a `fail_if_success` exists", and not "some test mentions the tactic".
   Settled by the compiled probe showing `fail_if_success` is message-blind.
3. **The check validates a declared mapping; it does not discover one.** Forced by the measured
   5-site / 2-class residual ambiguity. This follows `clause-shape-allowlist.txt`'s explicit
   precedent that the recorded judgement is human and the check never infers it.
4. **No error message is altered to make it a unique key.** Adding a site code or tag to a message
   would be the obvious way to force injectivity, and it is rejected: the record requires the
   existing acceptance tests to keep passing unchanged, and 32 sites' messages are pinned verbatim
   today. The ordinal anchor in the manifest achieves uniqueness without touching the tactic
   surface.
5. **Unreachable-site reasons are consolidated into the allow-list and cited from source**, rather
   than duplicated, given the two existing in-source precedents.
6. **One site is structurally un-pinnable and needs its own disposition**:
   `Boolean.lean:108`'s `throwError message` re-throws a captured message and has no literal of its
   own. It cannot be matched by any message-template scheme and must be an explicit manifest row.

## Risks & Mitigations

- **`check-module-invariants.sh` was not run against the candidate file.** It is `verify-all.sh`
  check 2, it runs `lake build` internally (C1), and a worktree run would have required a full
  cold build. It has checks that reach `Tests/` (B2 import hygiene, C29 linter-option scope, C30/C31
  docstring and path citations). *Mitigation*: the plan must run it once after `ErrorTest.lean`
  lands and before the phase closes. A prior measurement in this repository (recorded in session
  memory) found that adding one `.lean` file under `FormalSystem/<Lang>/` rewrites **three**
  README/inventory files; `Tests/BimodalTest/Automation/README.md` is by contrast a hand-maintained
  table with one row per test file and carries no generated `inventory dir=` block, so the
  expectation is one hand-added row there — but this should be confirmed by the run, not assumed.
- **The new test file can be silently uncompiled.** Neither `mk_all --check` nor `readme-lint.sh`
  covers the `Tests` root. *Mitigation*: make the coverage check itself assert that every
  `Tests/BimodalTest/Automation/ProofMode/*.lean` file is imported by `ProofModeTest.lean`. This is
  cheap, lake-free, and closes a gap that currently exists for all ten sibling files too.
- **Concurrent records move the numerator and the denominator.** The record names the bimodal scope
  chain and the leaf closer as running alongside, each adding its own negative tests, and task 960
  is live in this very session. A coverage figure measured in one dispatch is unsafe to inherit in
  the next. *Mitigation*: the check must compute both counts at run time and report them; the plan
  must re-measure at its own base commit rather than citing this report's 32/144 as a gate
  constant.
- **The deliberate-uncovered-site acceptance test needs care.** "The check fails on a deliberately
  added uncovered site" is best exercised by adding a throwaway `throwError` to an in-scope file,
  running the check, and reverting — not by editing the manifest, which would only test the
  stale-row direction. Both directions should be exercised.
- **The `---` split and the `info:` filter are load-bearing.** 16 of the 56 `#guard_msgs` blocks in
  the Automation tree are `#print axioms` `info:` rows. A matcher that forgets to filter by
  `error:` will try to fullmatch axiom lists against tactic messages — harmless but it inflates
  the denominator of "expectations that credit nothing", which is the check's own diagnostic.
- **6 of the 40 `error:`-kind Automation expectations credit no in-scope site, and that is
  correct.** They pin `FormalSystem/Automation/Tactics/Deduction.lean` messages (2),
  `FormalSystem/Tactic/FormulaViews.lean` messages, and Lean core errors
  (`Unknown identifier`, `failed to synthesize`). The check must not require every expectation to
  map to an in-scope site, or it will fail on correct tests.

## Tactic Survey Results

The Tactic Discovery Survey Protocol does not apply in its usual sense — this record proves no
goal and closes no proof obligation, so there is no goal state to attack with `simp`/`omega`/
`aesop`. What was surveyed instead, by compiled probe, is the behaviour of the two *assertion*
forms the record's instruction turns on. Recording that here rather than writing "not applicable",
since it is the measured evidence a tactic survey would be asked to produce.

| Goal | Tactic | Result | Premises/Config |
|---|---|---|---|
| Pin `Boolean.lean:36`'s message on `lstart h; lintro hx` | `#guard_msgs` + `/-- error: lintro expected an object-language implication -/` | success (clean elaboration) | `lean_run_code`, `import FormalSystem.Automation.ProofMode` |
| Same fixture, deliberately wrong pinned text | `#guard_msgs` | **fail, as intended** — `❌️ Docstring on #guard_msgs does not match generated message` | confirms the assertion has teeth |
| Discriminate `Boolean.lean:36` from `Boolean.lean:136` | bare `fail_if_success` | **success for both** → asserts nothing about which site fired | `fail_if_success lintro hx` and `fail_if_success lsplit` on the same goal |
| Reach `Modal.lean:102` (`expected a native derivation`) from user syntax | `lmodal_intro necessity using [True.intro]` | **shadowed** — reports `Meta.lean:160`'s longer message instead | independently reproduces the unreachability claim recorded in `ModalTest.lean:166-177`, and demonstrates the compiled-probe method the allow-list's reasons should rest on |

## Context Extension Recommendations

- **Topic**: Soundly matching a compiled diagnostic site to the test that pins its message.
- **Gap**: `context/project/lean4/patterns/` has `dependency-tracing.md` (declaration
  dependencies) and `half-line-test.md` (transport conditions) but nothing on message-level
  coverage. Four of the five defects measured here (brace-aware scanning, `---` multi-message
  docstrings, escape expansion, anchored-vs-substring matching) are properties of Lean's
  `#guard_msgs` and `throwError` surfaces, not of this repository, and will recur in the sibling
  record covering `FormalSystem/Tactic/`'s 16 sites.
- **Recommendation**: create
  `context/project/lean4/patterns/diagnostic-message-coverage.md` recording the five matcher
  properties, the `fail_if_success`-is-message-blind measurement, and the finding that identical
  message text at distinct sites makes a declared manifest mandatory.

## Appendix

### A. Searches and probes run

- `grep -rn 'throwError\b\|throwErrorAt\b'` over `FormalSystem/Automation/ProofMode/`,
  `FormalSystem/Automation/Tactics/`, `FormalSystem/Automation/ProofSearch/`,
  `FormalSystem/Tactic/`, and the three loose `FormalSystem/Automation/*.lean` files.
- `git log --diff-filter=D --name-only` and `git show --stat a69c86ab4` to resolve the
  `Basic.lean` / `Discrete.lean` drift.
- Four successive matcher prototypes over the real corpus (substring-prefix; longest-invariant-
  segment; anchored full-template; anchored + `---`-split + escape-correct), each measured
  against all 144 sites and all `#guard_msgs` blocks under `Tests/BimodalTest/`.
- Enclosing-declaration attribution over all 144 sites, and uniqueness counts for
  `(file, decl, message)`.
- `git worktree add --detach` gate run of `check-copyright-headers.sh --strict` and
  `check-header-attribution.sh --strict` against a candidate `ErrorTest.lean`.
- Two `lean_run_code` snippets (four probes) for the `#guard_msgs` / `fail_if_success` /
  shadowing measurements.
- `lean_local_search` and the rate-limited Mathlib search tools: **not called**, deliberately —
  no Mathlib declaration is at issue. Evidence tier for every claim above is a compiled probe or
  a mechanical sweep, not an LSP index lookup.

### B. Corpus counts, measured

- `#guard_msgs` blocks under `Tests/BimodalTest/` (whole tree): **947**; under
  `Tests/BimodalTest/Automation/**`: **56**, which split into **57** individual expected messages
  (one block carries two, separated by `---`). Of those 57: **41** `error:`-kind, **16**
  `info:`-kind (`#print axioms` rows, all in `AxiomAuditTest.lean`).
- `fail_if_success` under `Tests/BimodalTest/Automation/**`: **21** (matching the record).
- `#guard_msgs` blocks with no immediately preceding docstring: **0**.
- Sites with a literal message: **143**; dynamic (`throwError message`): **1**.
- Sites whose message contains an interpolation: **29**.
- Distinct message literals: **131** across the 143 literal sites.

### C. Uncovered site inventory (112 sites)

Grouped by file and enclosing declaration. Line numbers are as of commit `92964d3d6` and are
**not** stable anchors — see the anchoring recommendation above.

**Boolean.lean** -- 14 uncovered

- `def start` (L25)
  - L25: `lstart expected {formulas.size} hypothesis names`
- `def introduce` (L36, 41)
  - L36: `lintro expected an object-language implication`
  - L41: `unexpected deduction-rule premises`
- `def exactProof` (L53)
  - L53: `the derivation does not prove the current object-language conclusion`
- `def applyDerivationProof` (L74, 83, 86, 101, 108)
  - L74: `lapply expected a derivation-producing theorem`
  - L83: `lapply conclusion does not match the goal`
  - L86: `lapply exceeded the implication-chain limit`
  - L101: `the applied rule produced an incompatible judgment`
  - L108: `<dynamic: rethrows a captured message>`
- `def splitConjunction` (L136)
  - L136: `lsplit expected an object-language conjunction`
- `def haveProof` (L164)
  - L164: `the supplied derivation does not prove the intermediate assertion`
- `def casesProof` (L173, 201)
  - L173: `expected a derivation`
  - L201: `lcases expected an object conjunction or disjunction`
- `def introduceDisjunction` (L207)
  - L207: `expected an object disjunction`

**Carrying.lean** -- 3 uncovered

- `def carriedFacts` (L109, 113, 116)
  - L109: `no carrying rule enters the {operatorSymbol target} scope`
  - L113: `no carrying rule enters the {operatorSymbol target} scope`
  - L116: `carrying {operatorSymbol row.source} facts into the {operatorSymbol target} scope requires FrameClass.ZTime ≤ {judgment.frame}`

**Meta.lean** -- 9 uncovered

- `def _root_.FormalSystem.Tactic.FormulaSyntax.Language.derivationRule` (L58)
  - L58: `unregistered native rule {rule}`
- `def proofJudgment` (L75)
  - L75: `expected a native derivation`
- `def requireJudgment` (L101)
  - L101: `expected a native TM or TM⁺ derivation goal`
- `def contextEntries` (L116)
  - L116: `cannot enumerate this object context; supply an explicit derivation`
- `def membershipProof` (L130)
  - L130: `the required formula is absent from the current object context`
- `def inclusionProof` (L155)
  - L155: `source object context is not available here; supply context correspondence`
- `def adaptProof` (L160, 169)
  - L160: `expected a native derivation, not a semantic fact or a validity proof`
  - L169: `different frame classes; supply an explicitly lifted derivation`
- `def modusPonens` (L195)
  - L195: `expected an object-language implication`

**Modal.lean** -- 21 uncovered

- `def scopedGuarantees` (L102)
  - L102: `expected a native derivation`
- `def introduceScopeFromProofs` (L119, 121, 131)
  - L119: `expected a native derivation`
  - L121: `selected guarantee does not have the requested modality`
  - L131: `contextual introduction produced an incompatible judgment`
- `def modalUse` (L172, 180, 181, 196)
  - L172: `expected a derivation`
  - L180: `lmodal_use expected necessity or settledness`
  - L181: `lmodal_use expected necessity`
  - L196: `modal body does not match the goal; use as name to retain it`
- `def introducePossibility` (L205, 207)
  - L205: `settled possibility requires TM⁺`
  - L207: `possibility introduction expected an object possibility goal`
- `def possibilityCases` (L225, 227, 231, 233, 240, 242, 257, 268)
  - L225: `possibility cases require a possibility conclusion`
  - L227: `possibility cases require a possibility conclusion`
  - L231: `expected a native derivation`
  - L233: `expected a possibility derivation`
  - L240: `expected a native derivation`
  - L242: `selected guarantee must have the matching modal scope`
  - L257: `expected a native implication derivation`
  - L268: `possibility consequence produced an incompatible judgment`
- `elab_rules <anon>` (L305, 311, 326)
  - L305: `possibility introduction takes no scoped hypothesis list`
  - L311: `expected necessity or settled`
  - L326: `expected necessity or settled`

**Rewriting.lean** -- 33 uncovered

- `def onePosition` (L100)
  - L100: `no checked congruence for position {p.name}`
- `def readRewriteEvidence` (L133, 139, 162)
  - L133: `lrewrite requires a native implication or equivalence`
  - L139: `rewrite rule has an undetermined conclusion; supply its formula parameters`
  - L162: `expected an implication or a conjunction of converse implications`
- `def evidenceArrow` (L179)
  - L179: `one-way implication has the wrong direction for this goal/fact and polarity`
- `def liftClosed` (L201, 202)
  - L201: `closed Next/Previous necessitation needs its separate existence premise`
  - L202: `expected a closed derivation`
- `def scopeConvert` (L218, 231, 238)
  - L218: `unsupported boxed scope conversion`
  - L231: `no iteration rule for the requested scope`
  - L238: `missing scoped rewrite evidence: available {source}, required {target}`
- `def rewriteReplacement` (L252, 255)
  - L252: `selected occurrence does not match the rule`
  - L255: `rewrite leaves an undetermined formula parameter; supply its arguments explicitly`
- `def rewriteCertificate` (L283, 290)
  - L283: `missing scoped rewrite evidence: available {e.word}, required {certificate.word}`
  - L290: `scope planner/kernel demand mismatch`
- `def resolveRuleParameters` (L308, 318, 329)
  - L308: `rewrite premise has undetermined parameters; supply the rule arguments`
  - L318: `rewrite has an undetermined data parameter; supply it explicitly`
  - L329: `incompatible concrete frame classes in rewrite rule`
- `def prepareRewriteRule` (L349, 350)
  - L349: `expected a native rewrite rule`
  - L350: `rewrite rule uses another object language`
- `def checkRewriteHoles` (L365)
  - L365: `rewrite contains an unaccounted implicit premise; provide its evidence explicitly`
- `def chooseRewriteOccurrence` (L399, 401, 403)
  - L399: `no matching rewrite occurrence; traversal stopped at {wrappers} (no registered position)`
  - L401: `no matching rewrite occurrence`
  - L403: `ambiguous rewrite ({candidates.size} occurrences); select a path from {candidates.map fun occurrence => occurrence.path.map (·.name)}`
- `def finishRewrite` (L411, 418, 424)
  - L411: `rewrite leaves an undetermined formula parameter; supply the rule arguments`
  - L418: `rewrite certificate does not prove the planned fact`
  - L424: `rewrite certificate does not reconstruct the original goal`
- `def nativeRewrite` (L437, 451)
  - L437: `expected a native fact`
  - L451: `rewrite requires side conditions; supply evidence or use (obligations := expose)`
- `elab_rules <anon>` (L467)
  - L467: `expected obligations := expose`
- `def validateScopeAdapters` (L495)
  - L495: `scope adapter has an incompatible result type: {source} to {target}`
- `def validateRewriteAdapters` (L532, 545, 551)
  - L532: `positional adapter has an incompatible telescope: {position.name}`
  - L545: `closed scope adapter has an incompatible telescope: {scope}`
  - L551: `scoped equivalence projection has an incompatible telescope: {scope}`

**RuleRegistry.lean** -- 2 uncovered

- `def validateRewriteDeclaration` (L41, 43)
  - L41: `rewrite declaration must return a native derivation`
  - L43: `registered rewrite schemas must have an empty logical context`

**Simplification.lean** -- 10 uncovered

- `def nativeSimp` (L51, 71, 86, 91, 102, 103, 109, 116, 121)
  - L51: `expected a native fact`
  - L71: `lsimp visit budget exhausted ({visits}/{budget.visits})`
  - L86: `rule does not decrease instantiated primitive constructor count`
  - L91: `rule requires unavailable side conditions`
  - L102: `lsimp step budget exhausted ({steps}/{budget.steps}); rolling back`
  - L103: `lsimp repeated a state; rolling back`
  - L109: `simp certificate does not prove the planned fact`
  - L116: `simp certificate does not reconstruct the original goal`
  - L121: `lsimp made no decreasing change with the supplied rules`
- `elab_rules <anon>` (L162)
  - L162: `unknown lsimp budget {key.getId}`

**Temporal.lean** -- 16 uncovered

- `def temporalGoal` (L80)
  - L80: `expected a strict future or past eventuality goal`
- `def finishTemporal` (L86)
  - L86: `the temporal rule does not prove the current conclusion`
- `def compositionRule` (L108)
  - L108: `unregistered temporal composition rule {rule}`
- `def integerTimeGate` (L140)
  - L140: `integer-time reasoning requires FrameClass.ZTime ≤ {judgment.frame}\n{original}`
- `def eventualityCases` (L155, 163)
  - L155: `the selected eventuality has the wrong time direction`
  - L163: `selected guarantee must have the matching universal time scope`
- `def temporalUse` (L224, 226, 233, 235)
  - L224: `ltemporal_use requires a universally scoped implication`
  - L226: `ltemporal_use requires an implication inside its time scope`
  - L233: `the goal must have the implication's future or past direction`
  - L235: `the scoped implication's conclusion does not match the temporal goal`
- `def binaryTemporal` (L278, 282, 284, 287)
  - L278: `expected the corresponding Until or Since goal`
  - L282: `monotonicity requires an implication in the matching time scope`
  - L284: `monotonicity requires a scoped implication`
  - L287: `the implication's conclusion does not match the selected operand`
- `def reflectView` (L357)
  - L357: `missing reflected formula view {target}`
- `def reflectedType` (L393)
  - L393: `reflected view does not match the native reflection rule`

**TemporalBoolean.lean** -- 1 uncovered

- `def progressRule` (L37)
  - L37: `unregistered strict leads-to rule {rule}`

**TemporalZTime.lean** -- 3 uncovered

- `def oneStepRule` (L54)
  - L54: `unregistered one-step temporal rule {rule}`
- `def invariant` (L154)
  - L154: `invariance requires the matching universal temporal goal`
- `def induction` (L184)
  - L184: `backward induction does not prove the current conclusion`

