# Research Report: Task #1002

**Task**: 1002 - proof_mode_views_tier_error_coverage
**Started**: 2026-11-28T00:00:00Z
**Completed**: 2026-11-28T00:00:00Z
**Effort**: medium (one implementation phase for the script change plus one for the fixtures; the 15 uncovered sites split into four distinct trigger classes)
**Dependencies**: 954 (`proof_mode_error_message_coverage`, completed), 969 (`proof_mode_views_tier`, completed), 986 (`proof_mode_views_report_swallowed_view_error`, completed) — all three hard dependencies are satisfied on the live tree
**Sources/Inputs**:
- `scripts/check-proof-mode-error-coverage.sh` (940 lines) and `scripts/proof-mode-error-coverage-manifest.txt` (398 lines), read in full in the regions that decide scope, keying, and tier credit
- `FormalSystem/Tactic/FormulaViews.lean`, `FormulaPositions.lean`, `FormulaSyntax.lean`
- `FormalSystem/Automation/ProofMode/Simplification.lean`, `Rewriting.lean` (the only callers of the position/size planner)
- `Tests/BimodalTest/Automation/**` and `Tests/BimodalTest/Syntax/**` `#guard_msgs` corpora
- Compiled probes: the gate itself, run against patched copies in the session scratchpad
**Artifacts**: - `specs/1002_proof_mode_views_tier_error_coverage/reports/01_views-tier-error-coverage.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Every carried figure in the task description is falsified.** The in-scope corpus is **19
  sites, not 15**: `FormulaViews.lean` 10 (not 7), `FormulaPositions.lean` 6 (as stated),
  `FormulaSyntax.lean` 3 (not 2). All 10 `FormulaViews.lean` sites use `throwErrorAt` and **none**
  uses plain `throwError`; the description's "8 sites across the elaborator and views trees use
  throwErrorAt" undercounts and mis-locates. The sibling corpus is **147 sites, not 142**. The
  drift is fully explained: both views-tier dependencies landed after the description was written
  and rewrote `applyView`.
- **The extension works, and it was verified rather than predicted.** A patched copy of the
  sibling's checker covering both source directories, plus 19 candidate manifest rows, reaches
  `RESULT: PASS` at **166 sites (97 COVERED, 68 UNREACHABLE, 1 DYNAMIC)**. Widening the corpus
  produces **zero collateral findings** against the 147 pre-existing rows — measured, not assumed.
- **Two sites are already covered for free; two more are invisible to the checker.**
  `applyView#2` and `applyView#3` take untagged Tier-B credit from
  `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` today (COVERED rose 93 → 95 on the
  probe). `elab_rules#6` and `applyView#1` are already pinned with `#guard_msgs` — but in
  `Tests/BimodalTest/Syntax/FormulaViewsTest.lean`, which the checker's expectation reader never
  walks, so they FAIL as COVERED until the reader's root set is widened.
- **Recommended approach**: generalize `SITE_DIR` to a two-element `SITE_DIRS`, drop
  `FormalSystem/Tactic` from `EXCLUDED_DIRS`, and decouple the expectation-corpus roots from the
  import-closure root (a new `EXPECTATION_ROOTS`). That combination was measured green. Then
  disposition the remaining 15 sites, which fall into four trigger classes of markedly different
  cost.
- **One latent soundness gap found in the inherited design**, not caused by this task but
  concentrated by it: an `UNREACHABLE`/`DYNAMIC` row carries no message template, so the gate
  cannot detect ordinal drift on it. `FormulaViews.lean` has three `elab_rules` blocks sharing one
  ordinal bucket, so a single inserted site silently re-points up to six rows.

## Context & Scope

The task extends an existing, already-landed coverage gate rather than building a second one. The
research question is therefore narrow and mechanical: what are the in-scope sites, what does the
existing gate already credit, what must change in the gate to reach them, and does the change
leave the gate green in both landing orders.

Scope is the three `FormalSystem/Tactic/` modules named in the task's `file_scope`:
`FormulaViews.lean`, `FormulaPositions.lean`, `FormulaSyntax.lean`. `Attr.lean`, `Meta.lean`, and
`TemporalFormulaViews.lean` are in the same directory and carry **zero** `throwError`/
`throwErrorAt` sites (measured), so directory-level scope and the task's file-level scope coincide
today.

`FormalSystem/Automation/Tactics/` stays out of scope and stays in `EXCLUDED_DIRS` — the sibling
record's own comment assigns it to a third coverage record.

### Dependency state, re-derived

| Task | Name | Status | Bearing |
|------|------|--------|---------|
| 954 | `proof_mode_error_message_coverage` | completed | Built `scripts/check-proof-mode-error-coverage.sh` + manifest; the gate this record extends |
| 969 | `proof_mode_views_tier` | completed | Landed `lunfold`/`lfold` and the `(occs := ...)` clause |
| 986 | `proof_mode_views_report_swallowed_view_error` | completed | Rewrote `applyView` so the real cause surfaces; this is why `applyView` now has three sites, not two |

The description's ordering constraint ("the messages must settle first") is satisfied: the
messages this record must assert are the post-986 messages, and they are recorded verbatim below.

## Findings

### Codebase Patterns

#### The in-scope corpus: 19 sites, keyed and templated

Enumerated with the sibling checker's own enumerator (its `SITE_DIR` repointed, its
`EXCLUDED_DIRS` filter lifted), so these keys are exactly what the gate will compute:

| Site key | Form | Message template |
|----------|------|------------------|
| `FormulaPositions.lean#selectOccurrence#1` | `throwError` | `cannot follow path component {name}; no registered positions at {current}` |
| `FormulaPositions.lean#selectOccurrence#2` | `throwError` | `path component {name} is unavailable; available components: {children.map (·.name)}` |
| `FormulaPositions.lean#visitOccurrences#1` | `throwError` | `formula traversal exceeded {maxNodes} nodes` |
| `FormulaPositions.lean#visitOccurrences#2` | `throwError` | `formula traversal exceeded depth {maxDepth}` |
| `FormulaPositions.lean#primitiveSize#1` | `throwError` | `formula size calculation exhausted its node/depth bound` |
| `FormulaPositions.lean#primitiveSize#2` | `throwError` | `formula size calculation exceeded {fuel} constructors` |
| `FormulaSyntax.lean#operatorConst#1` | `throwError` | `operator {operator} is not available at {type}` |
| `FormulaSyntax.lean#operatorProbe?#1` | `throwError` | `operator {operator} takes {arguments.size} arguments, not {arity}` |
| `FormulaSyntax.lean#operatorProbe#1` | `throwError` | `operator {operator} is not available at {type}` |
| `FormulaViews.lean#elab_rules#1` | `throwErrorAt` | `expected a formula equality` |
| `FormulaViews.lean#elab_rules#2` | `throwErrorAt` | `expected a concrete formula type` |
| `FormulaViews.lean#elab_rules#3` | `throwErrorAt` | `expected an equality of Formula or PlusFormula` |
| `FormulaViews.lean#elab_rules#4` | `throwErrorAt` | `a formula view cannot require proof premises` |
| `FormulaViews.lean#elab_rules#5` | `throwErrorAt` | `view already registered for {formulaType}` |
| `FormulaViews.lean#elab_rules#6` | `throwErrorAt` | `no \`_expand\` equation for view {operator} at any formula type` |
| `FormulaViews.lean#applyView#1` | `throwErrorAt` | `unknown formula view {name.getId}` |
| `FormulaViews.lean#applyView#2` | `throwErrorAt` | `view {name.getId} failed to apply:{indentD message}` |
| `FormulaViews.lean#applyView#3` | `throwErrorAt` | `view {name.getId} does not match a formula in this location` |
| `FormulaViews.lean#viewOccsIndices#1` | `throwErrorAt` | `expected an occurrence list` |

All 19 carry a string literal; **zero are DYNAMIC**. The matcher already recognises both forms —
`throwErrorAt` support is inherited from the sibling checker and needs no new work, contrary to the
description's expectation that "a matcher must recognise both forms".

#### What the gate already credits

| Site | Existing `#guard_msgs` `error:` pin | Visible to the gate? |
|------|--------------------------------------|----------------------|
| `applyView#2` | `Automation/ProofMode/BooleanTest.lean:61` (`view reflProbe failed to apply: ...`) | **Yes** — Tier-B eligible, measured injective (fullmatches exactly 1 of 166 sites) |
| `applyView#3` | `Automation/ProofMode/BooleanTest.lean:51` (`view diamond does not match a formula in this location`) | **Yes** — Tier-B eligible, measured injective |
| `elab_rules#6` | `Syntax/FormulaViewsTest.lean:45` | **No** — outside the reader's root |
| `applyView#1` | `Syntax/FormulaViewsTest.lean:49` | **No** — outside the reader's root |
| other 15 | none anywhere in either tree | n/a |

`Tests/BimodalTest/Syntax/FormulaViewsTest.lean`'s own module prose claims "Each `throwError` path
of the views tier is pinned by its message." That claim is false on the live tree: the file pins
2 of 19.

#### Four mechanical facts about the gate that shape the implementation

1. **`EXCLUDED_DIRS` is live, not dead code.** Repointing `SITE_DIR` to `FormalSystem/Tactic`
   *without* lifting the exclusion yields **0 sites and a green PASS** — a gate that measures
   nothing while reporting success. Measured directly. Both edits are required together.
2. **`SITE_DIR` has three consumers**, not one: the enumerator, the bare-declaration-name anchor
   walk (`anchor_resolves`), and the `--list-sites` banner. A tuple-valued `SITE_DIRS` must reach
   all three or `anchor_resolves` raises on a tuple.
3. **Tier-A tags are read from the whole expectation corpus, not from `FIXTURE_FILE`.** The
   `FIXTURE_FILE` constant appears only in diagnostic text. A new
   `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` is therefore picked up for Tier A
   with **no script change** — provided it is added to the `ProofModeTest.lean` aggregator, which
   finding 6 (import closure) independently requires.
4. **A 7-field manifest row is rejected** (`expected 6 |-separated fields, found 7`, measured), so
   any per-row field beyond the existing six needs a reader change, not just a convention.

#### Trigger classes for the 15 uncovered sites

Grouped by what a fixture would cost, since this is what phase sizing turns on:

**Class A — cheap, ordinary negative tests (8 sites).** `elab_rules#1`–`#5` are reached by
`register_lview <view> <equation>` with a deliberately malformed equation declaration (not an
equality; an equality at a non-constant type; an equality at a type other than `Formula`/
`PlusFormula`; a `Prop` premise in the telescope; a second registration of an already-registered
view/type pair). `elab_rules#6` and `applyView#1` already have working fixtures that only need to
become visible. `selectOccurrence#2` is reached by `lrewrite <rule> (path := [bogusComponent])` —
the `(path := [ident,*])` clause at `Rewriting.lean:459` is real user syntax that calls
`selectOccurrence` at `Rewriting.lean:388`.

**Class B — needs an atom-position path (1 site).** `selectOccurrence#1` fires only when
`positionChildren` is empty at the current node, i.e. a path component supplied at a leaf. Same
syntax as Class A, different target formula.

**Class C — needs a large generated formula (4 sites).** `visitOccurrences#1` needs a 512-node
formula; `visitOccurrences#2` a depth-65 one; `primitiveSize#1` fuel exhaustion at recursion depth
4096; `primitiveSize#2` a post-`whnf` primitive size above 4096. **Critically, these bounds are not
user-settable.** `nativeSimp` passes `budget.nodes`/`budget.depth` (defaults 512/64) at
`Simplification.lean:67-68`, but the `lsimp` budget syntax accepts only `maxSteps`, `maxAttempts`,
and `maxScopes` (`Simplification.lean:158-162`) — `nodes`, `depth`, and `visits` have no user
spelling. A smaller-budget shortcut to these messages does not exist. The cheapest real trigger is
`visitOccurrences#2`: 65 nested `.box` applications. `visitOccurrences#1` needs ~1024 nodes at
depth ≤ 64, i.e. a balanced depth-10 conjunction.

There is a **shadowing hypothesis** for `primitiveSize#1`/`#2` worth testing before writing any
fixture: both call sites (`Simplification.lean:72` and `:85`) run *after* the traversal at `:67`,
whose depth bound (64) is 64× tighter than `primitiveSize`'s fuel (4096). If the surface formula
governs both, `visitOccurrences#2` always fires first and the two `primitiveSize` sites are
`UNREACHABLE`. The hypothesis is **not airtight**: `primitiveSize` calls `whnf`, which expands
definitional views, so a shallow surface formula can have a deep expansion the traversal never
measured. The manifest requires an `UNREACHABLE` reason "established by a compiled probe, never by
a reading of the source", so this must be probed, not argued.

**Class D — structural, template-colliding, or caller-bug sites (2 sites).**
`viewOccsIndices#1`'s `match` is over `TSyntax \`\`viewOccs`, and `viewOccs` has exactly one
production (`FormulaViews.lean:205`), so the first arm always matches and anything else is a parse
error that never reaches the elaborator — a textbook `UNREACHABLE`, still owed a compiled probe
showing the parse error surfaces instead. `operatorProbe?#1`'s own docstring records that an arity
mismatch "signals a caller bug rather than an operator genuinely absent", i.e. no user syntax
chooses the arity.

Separately, **`operatorConst#1` and `operatorProbe#1` share an identical template** (`operator
{operator} is not available at {type}`), and they are the only intra-`Tactic` template collision.
Measured consequence: any expectation matching that template fullmatches 2 of 166 sites, so **Tier-B
credit is mechanically impossible for both** and a tagged Tier-A fixture is mandatory if either is
marked COVERED. The gate's own diagnostic for this ("cannot take untagged Tier-B credit ... the
credit is not injective") is what would fire otherwise.

### External Resources

No Mathlib declaration search was required: the task asserts message strings produced by
project-local elaborators and adds no mathematical content. No `lean_leansearch`/`lean_loogle`/
`lean_leanfinder` query was issued, and none would have been informative. The lean-lsp server was
reported reachable in the dispatch's readiness block; the evidence in this report rests on the
project's own compiled gate rather than on LSP index lookups, so no degraded-index caveat applies.

Relevant project documents consulted: the manifest's own 60-line preamble (disposition semantics,
admission bar, row grammar, standing obligation) and the checker's 100-line header (the six
findings, the site key, the tag convention, the exit-code contract). Both are authoritative for
this task and neither needed supplementing.

### Recommendations

- **Extend the existing checker in three coordinated edits rather than adding a second checker:
  generalize `SITE_DIR` to `SITE_DIRS = ("FormalSystem/Automation/ProofMode",
  "FormalSystem/Tactic")` across all three of its consumers, drop `"FormalSystem/Tactic"` from
  `EXCLUDED_DIRS`, and add `EXPECTATION_ROOTS = ("Tests/BimodalTest/Automation",
  "Tests/BimodalTest/Syntax")` consumed by `test_files()` while leaving `TEST_ROOT`,
  `PROOFMODE_TEST_DIR`, `AGGREGATOR`, and `FIXTURE_FILE` pinned to the Automation tree.**
  [VERIFIED: PASS — patched copy of `scripts/check-proof-mode-error-coverage.sh` plus a 19-row
  candidate manifest, run as the real gate: `RESULT: PASS (166 site(s): 97 COVERED, 68 UNREACHABLE,
  1 DYNAMIC)`, `uncovered: 0`, zero findings against the 147 pre-existing rows.]

- **Do not widen `TEST_ROOT` itself to `Tests/BimodalTest` as the way to reach the Syntax-tree
  pins.** [VERIFIED: FAIL — the same patched gate with `TEST_ROOT = "Tests/BimodalTest"` reports
  `FAIL: Tests/BimodalTest/ProofMode does not exist`, because `PROOFMODE_TEST_DIR`, `AGGREGATOR`,
  and `FIXTURE_FILE` are all derived from `TEST_ROOT` by `os.path.join`, so widening it relocates
  the import-closure check to a directory that does not exist; revised to: introduce the separate
  `EXPECTATION_ROOTS` tuple recommended above, which was then measured green.]

- **Mark `FormulaViews.lean#applyView#2` and `#applyView#3` COVERED with
  `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` as the anchor and the post-986 templates
  `view {name.getId} failed to apply:{indentD message}` and `view {name.getId} does not match a
  formula in this location` as the recorded last field — no new fixture needed.** [VERIFIED: PASS —
  both rows earned Tier-B credit on the probe run (COVERED count rose 93 → 95 when exactly these
  two rows were added), and each expectation was measured to fullmatch exactly 1 of the 166 sites,
  satisfying the injectivity condition.]

- **Do not anchor `elab_rules#6` or `applyView#1` at `Tests/BimodalTest/Syntax/FormulaViewsTest.lean`
  until `EXPECTATION_ROOTS` lands; the pins exist but the gate cannot see them.** [VERIFIED: FAIL —
  with both rows marked COVERED against that anchor and the reader unchanged, the gate reports
  `FormulaViews.lean#elab_rules#6 ... is marked COVERED but no #guard_msgs error: expectation in
  Tests/BimodalTest/Syntax/FormulaViewsTest.lean fullmatches its message template`, and the same for
  `applyView#1`; revised to: land the `EXPECTATION_ROOTS` change in the same phase as these two
  rows, after which both were measured to earn credit (COVERED 95 → 97).]

- **Require tagged Tier-A fixtures for `FormulaSyntax.lean#operatorConst#1` and
  `#operatorProbe#1` if either is marked COVERED; untagged Tier-B credit cannot be earned for
  either.** [VERIFIED: PASS — these two are the only intra-`Tactic` template collision; any pinned
  message matching `operator {operator} is not available at {type}` was measured to fullmatch 2 of
  the 166 in-scope sites, which is exactly the condition the gate's injectivity clause refuses.]

- **Place every new fixture in `Tests/BimodalTest/Automation/ProofMode/ViewsErrorTest.lean` (the
  path the task's `file_scope` already declares) and add it to
  `Tests/BimodalTest/Automation/ProofModeTest.lean` in the same change.** [VERIFIED: PASS — Tier-A
  tags are indexed from every `error:` expectation in the walked corpus rather than from
  `FIXTURE_FILE`, so no script change is needed for the new file's tags to count; the import-closure
  finding independently requires the aggregator import, and the probe run's closure check passed
  with the Automation root left pinned.]

- **Probe the `primitiveSize` shadowing hypothesis with a compiled test before dispositioning
  `primitiveSize#1` and `#2`, and expect `visitOccurrences#2` (65 nested `.box`) to be the cheapest
  Class-C fixture.** [No compiled gate applicable — this names no landable artifact; it is a
  sequencing instruction for the plan, and the disposition it feeds is recorded human judgement the
  gate explicitly declines to infer.]

- **Close the ordinal-drift gap on non-COVERED rows as part of this change, by validating the
  message template on `UNREACHABLE` and `DYNAMIC` rows too.** [VERIFIED: FAIL — the obvious
  in-grammar form, appending the template as a 7th field, is rejected: the gate reports `expected 6
  |-separated fields, found 7`; revised to: extend the manifest reader to accept an optional 7th
  template field (or to validate the template against the REASON field's recorded text), which is a
  reader change in the same script this task already edits. See Risks below for why this matters
  most precisely here.]

## Decisions

- **Extend, do not fork.** The task description's instruction to extend the single checker rather
  than add a second one is correct and cheap: the enumerator, keying, `throwErrorAt` support,
  template matcher, anchor resolver, and both credit tiers all work unchanged against the
  `FormalSystem/Tactic` tree. The only genuinely new concept needed is the expectation-root
  decoupling.
- **Keep the manifest's bare-basename first column.** Measured: no basename is shared between the
  two source directories *among files that carry sites*. `Meta.lean` exists in both trees, but
  `FormalSystem/Tactic/Meta.lean` has zero sites, so no key collides today. Switching to
  path-relative keys would rewrite all 147 existing rows for no present benefit; the collision is
  recorded as a risk instead.
- **Treat the task description's figures as superseded by this report's measurements**, per the
  dispatch's Recorded Starting Position obligation. The plan should quote 19/147/166, not 15/142.
- **No sorry, no axiom, no deferral is in play.** This task adds negative tests and a manifest; it
  proves nothing and introduces no proof obligation, so the zero-debt gate is satisfied trivially.

## Risks & Mitigations

- **Risk: the two records land in either order and the gate must stay green both ways.** The
  description requires this explicitly. *Mitigation*: measured — the sibling's 147 rows are
  unaffected by widening the corpus (zero collateral findings), and the two changed expectations
  (`BooleanTest.lean:51` and `:61`) both move from matching **0** sites to matching **1**, which
  strictly improves injectivity rather than endangering it. Cross-tree template collisions between
  the two trees were measured at **0**.
- **Risk: ordinal drift silently re-points a non-COVERED row.** `FormulaViews.lean` has **three**
  `elab_rules` blocks (lines 113, 154, 219) that the declaration indexer collapses into one
  nameless `elab_rules` bucket; ordinals 1–5 live in the first block and ordinal 6 in the second.
  The gate validates a recorded template only on `COVERED` rows, so inserting one new site in the
  first block would shift ordinals and re-point `UNREACHABLE` rows at different sites **without any
  finding**. This is inherited design, not new — `Modal.lean` already has a multi-block
  `elab_rules` bucket — but this task concentrates the exposure, since most of the 15 undispositioned
  sites are `UNREACHABLE` candidates and six of them share one bucket. *Mitigation*: the
  template-validation recommendation above; failing that, prefer `COVERED` with a tagged fixture
  over `UNREACHABLE` wherever a trigger is constructible, because a tag is keyed and checked.
- **Risk: a Class-C fixture is slow or enormous.** A depth-65 or 1024-node formula literal inflates
  test elaboration time, and `primitiveSize`'s 4096 bound may be impractical to reach at all.
  *Mitigation*: write the deep formula with a `macro`/recursive term abbreviation rather than by
  hand; probe the shadowing hypothesis first, since a confirmed shadow turns two of the four
  Class-C sites into `UNREACHABLE` rows with a measured reason and no fixture at all.
- **Risk: a fixture for `elab_rules#5` ("view already registered") mutates the environment.** It
  needs a *successful* prior registration, which persists in the test file's environment and could
  perturb later declarations in the same file. *Mitigation*: register a throwaway view name used by
  nothing else, and place the pair at the end of `ViewsErrorTest.lean`.
- **Risk: `Meta.lean` basename collision becomes real.** If `FormalSystem/Tactic/Meta.lean` ever
  gains a `throwError`, its rows would collide with `FormalSystem/Automation/ProofMode/Meta.lean`'s.
  *Mitigation*: the gate's own "site key is not unique" finding fires loudly in that case (it checks
  `len(group) > 1` per key), so the failure mode is a red gate, not silent mis-crediting. Record the
  hazard in the manifest preamble when the scope sentence there is updated.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This task adds negative `#guard_msgs` tests and a
  manifest extension; it contains no proof goal for `simp`/`omega`/`aesop` or
  `lean_multi_attempt` to act on, and no premise discovery is relevant.

## Context Extension Recommendations

- **Topic**: Reading an in-repo mechanical gate's own scope constants before extending its scope.
- **Gap**: `context/project/lean4/patterns/plan-authoring-gate-collisions.md` covers collisions
  between a plan and an existing gate, but nothing records the failure mode measured here: a
  scope-defining constant paired with a *separate* exclusion list, where editing only the first
  yields a gate that measures zero sites and reports PASS. That is a false-green, and it is
  reachable by exactly the edit a plan would most naturally specify.
- **Recommendation**: add a short subsection to
  `context/project/lean4/patterns/plan-authoring-gate-collisions.md` — "Extending a gate's scope:
  check for a second filter" — stating the rule that a scope widening must be validated by the
  site *count* changing, never by the gate's exit code alone, and citing
  `scripts/check-proof-mode-error-coverage.sh`'s `SITE_DIR`/`EXCLUDED_DIRS` pair as the worked
  instance.

## Appendix

### Compiled probes run (all read-only against the working tree)

| Probe | Result |
|-------|--------|
| `bash scripts/check-proof-mode-error-coverage.sh` (baseline, unmodified) | `PASS (147 sites: 93 COVERED, 53 UNREACHABLE, 1 DYNAMIC)` |
| Enumerator repointed to `FormalSystem/Tactic`, exclusion left in place | 0 sites, green — the false-green trap |
| Enumerator repointed, exclusion lifted, `--list-sites` | 19 sites: 6 / 3 / 10 across the three modules, 10 `throwErrorAt`, 0 dynamic |
| Combined-corpus template collision scan | 0 cross-tree collisions; 1 intra-`Tactic` collision (`operatorConst#1` / `operatorProbe#1`) |
| Match-count delta over existing Automation expectations when `Tactic` is added | 2 expectations change, both 0 → 1 (`BooleanTest.lean:51`, `:61`) |
| Two-directory gate, 19 rows unlisted | `FAIL (19 findings)` — exactly the 19 new sites, no collateral finding |
| Two-directory gate, 19 rows listed, reader unchanged | `FAIL (2 findings)` — `elab_rules#6` and `applyView#1` only |
| `TEST_ROOT` widened to `Tests/BimodalTest` | `FAIL (1 finding)` — `Tests/BimodalTest/ProofMode does not exist` |
| Two-directory gate + `EXPECTATION_ROOTS` | `PASS (166 sites: 97 COVERED, 68 UNREACHABLE, 1 DYNAMIC)`, `uncovered: 0` |
| 7-field manifest row | `FAIL` — `expected 6 |-separated fields, found 7` |

The 68 `UNREACHABLE` in the final PASS run comprises the 53 real sibling rows plus 15
mechanism-probe filler rows written solely to exercise the row grammar and anchor resolver. Those
15 are **not** proposed dispositions; each is the subject of the Class-A–D analysis above and owes
either a fixture or a compiled-probe reason.

### Source references

- Scope constants: `scripts/check-proof-mode-error-coverage.sh:114` (`SITE_DIR`), `:115`
  (`TEST_ROOT`), `:123` (`EXCLUDED_DIRS`)
- Scope consumers: `:370-371` (enumerator), `:623` (anchor bare-name walk), `:676` (banner)
- Expectation reader: `:452-456` (`test_files()` walks `TEST_ROOT`)
- Field-count check: `:549-553`
- Template validation restricted to COVERED: `:775-785`
- Tier-A / Tier-B credit: `:829-881`
- `lsimp` budget keys: `FormalSystem/Automation/ProofMode/Simplification.lean:158-162`
- Traversal bounds and their only callers: `FormalSystem/Tactic/FormulaPositions.lean:119-120,
  127-129, 146, 154`; `Simplification.lean:67-68, 72, 85`; `Rewriting.lean:388, 391`
- `(path := [...])` user syntax: `FormalSystem/Automation/ProofMode/Rewriting.lean:459, 464`
- `viewOccs` single production: `FormalSystem/Tactic/FormulaViews.lean:205`
- `applyView` post-986 shape: `FormalSystem/Tactic/FormulaViews.lean:171-201`
