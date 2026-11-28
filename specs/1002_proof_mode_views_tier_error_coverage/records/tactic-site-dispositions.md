# Per-site dispositions for the 19 `FormalSystem/Tactic/` diagnostic sites

Every disposition below is established by a COMPILED PROBE, not by a reading of the source: that
is `scripts/proof-mode-error-coverage-manifest.txt`'s own admission bar for a non-COVERED row,
and it is applied here to the COVERED rows too, since each one's fixture IS its probe.

Probe files were written to this dispatch's scratchpad and compiled with

```
lake env lean <probe-file>
```

whose stderr is quoted verbatim below with the scratchpad path elided to the bare filename.

## Measured corpus

`bash scripts/check-proof-mode-error-coverage.sh --list-sites` enumerates **19** sites across the
three in-scope Tactic modules: `FormulaViews.lean` 10, `FormulaPositions.lean` 6,
`FormulaSyntax.lean` 3. Ten of the 19 use `throwErrorAt` rather than `throwError`; the matcher
already recognises both forms, so no matcher work was owed.

## Result: 18 COVERED, 1 UNREACHABLE

This CORRECTS the research report's expectation, which the plan's Phase 4 Scope Hypothesis
recorded as a prediction rather than a measurement: the report expected *most* of the six
judgement-dependent sites to resolve UNREACHABLE. Five of the six are reachable and are now
pinned. The single UNREACHABLE site is the occurrence-list fallback arm.

---

## Probe 1 -- the size-calculation shadowing hypothesis

**The hypothesis**: both size-calculation call sites run after the occurrence traversal, whose
depth bound (64) is 64x tighter than the size calculation's fuel (4096), so the traversal's own
diagnostic may fire first on every reachable path.

**Why it could fail**: `positionChildren` compares head constants WITHOUT unfolding, while
`primitiveSize` reduces to weak head normal form. A `def`-wrapped formula is therefore ONE LEAF
NODE to the traversal and a deep tree to the size calculation. That asymmetry is the whole
reachability argument, and it is what the probe tests.

`probe-size-shadowing.lean`, three experiments: a literal (traversal-visible) nesting, a
`def`-wrapped 4096-long box chain, and a `def`-wrapped implication of two 2050-long box chains.

```
probe-size-shadowing.lean:27:2: error: formula traversal exceeded 512 nodes
probe-size-shadowing.lean:31:2: error: formula size calculation exhausted its node/depth bound
probe-size-shadowing.lean:35:2: error: formula size calculation exceeded 4096 constructors
```

**What the transcript establishes**:

- Experiment 1 (literal nesting) confirms the shadow is REAL for a traversal-visible formula: the
  traversal's own node diagnostic fires and the size calculation is never reached.
- Experiment 2 defeats the shadow and reaches `primitiveSize#1`. A chain of 4096 boxes drives the
  size recursion to fuel 0 before any accumulated size can exceed its own level's remaining fuel,
  so the exhaustion arm fires and the excess arm does not.
- Experiment 3 reaches `primitiveSize#2`. 4103 primitive constructors at only 2051 levels of
  recursion: the fuel is never exhausted, and the accumulated size is what overruns.

**Dispositions**: `FormulaPositions.lean#primitiveSize#1` and `#primitiveSize#2` are both
**COVERED**, each by its own tagged Tier-A fixture. A pure box chain can never reach `#2` (the
exhaustion arm shadows it at every chain length), which is why `#2` needs the branching shape.

---

## Probe 2 -- the view-occurrence-list fallback arm

`probe-occurrence-list.lean`, two experiments: a well-formed `(occs := 1)` clause, and a
malformed `(occs := notANumeral)`.

```
probe-occurrence-list.lean:12:10: error: view diamond does not match a formula in this location
probe-occurrence-list.lean:18:26: error: unexpected identifier; expected numeral
```

**What the transcript establishes**: the well-formed clause produces an error from `applyView`,
DOWNSTREAM of `viewOccsIndices` -- so the single `elab_rules` pattern matched and the fallback arm
was not taken. The malformed clause is a PARSE error at column 26, inside the clause itself, so
the elaborator is never entered at all. The `viewOccs` syntax category has exactly one
production, so there is no third case.

**Disposition**: `FormulaViews.lean#viewOccsIndices#1` is **UNREACHABLE**. This is the task's only
non-COVERED row.

---

## Probe 3 -- operator resolution and the arity site

`probe-operator-resolution.lean`, four experiments: `lunfold` naming a formula-type-absent
operator from surface syntax, then `formulaApp`, `operatorProbe` and `operatorProbe?` driven
through the metaprogramming API.

```
probe-operator-resolution.lean:13:10: error: view dstab does not match a formula in this location
probe-operator-resolution.lean:17:0: error: operator dstab is not available at Formula
probe-operator-resolution.lean:20:0: error: operator dstab is not available at Formula
probe-operator-resolution.lean:24:0: error: operator imp takes 2 arguments, not 1
```

**What the transcript establishes**:

- Experiment 1 settles the surface-syntax question NEGATIVELY: `lunfold dstab` at a `Formula`
  goal is rejected by the views registry (which filters rows by view NAME) before any operator
  resolution happens, so no surface syntax reaches these three sites. The arity is likewise never
  chosen by surface syntax -- every caller passes a literal arity -- which matches
  `operatorProbe?`'s own docstring, recording that a mismatch signals a caller bug.
- Experiments 2-4 reach all three sites through the API and are reproduced as
  `#guard_msgs`-pinned `run_meta` fixtures. A `run_meta` whose action throws surfaces the throw
  as an ordinary elaboration diagnostic, which is exactly what `#guard_msgs` asserts on.

**Dispositions**: `FormulaSyntax.lean#operatorConst#1`, `#operatorProbe#1` and
`#operatorProbe?#1` are all **COVERED**, each by its own tagged Tier-A fixture.

**Why all three must be tagged**: `operatorConst#1` and `operatorProbe#1` share one message
template, `operator {operator} is not available at {type}`. It is the only intra-module template
collision in the whole 170-site corpus, so an expectation matching it fullmatches two in-scope
sites and untagged Tier-B credit is mechanically impossible for BOTH. (Measured: a dry run of the
widened matcher over the 170-site corpus reports 2 matching sites for any message of that shape.)

**A note on the pre-existing `run_meta expectError` assertion.**
`Tests/BimodalTest/Syntax/FormulaSyntaxTest.lean:146` already asserts
`operator dstab is not available at FormalSystem.Syntax.Formula` -- but through its own
`expectError` helper, which compares `error.toMessageData.toString` INSIDE the metaprogram rather
than emitting a diagnostic. The gate reads `#guard_msgs` docstring expectations only, so that
assertion carries no coverage credit, and its fully-qualified spelling of the type differs from
the `#guard_msgs` fixtures' `Formula` precisely because it bypasses the pretty-printer's open
namespaces. Both facts are why the fixtures here are new rather than a re-anchoring of that one.

---

## Credit route, per site

Nineteen sites, nineteen rows, no gaps.

| Site key | Disposition | Credit route |
|----------|-------------|--------------|
| `FormulaViews.lean#elab_rules#1` | COVERED | Tier A, `ViewsErrorTest.lean` (`expected a formula equality`) |
| `FormulaViews.lean#elab_rules#2` | COVERED | Tier A, `ViewsErrorTest.lean` (`expected a concrete formula type`) |
| `FormulaViews.lean#elab_rules#3` | COVERED | Tier A, `ViewsErrorTest.lean` (`expected an equality of Formula or PlusFormula`) |
| `FormulaViews.lean#elab_rules#4` | COVERED | Tier A, `ViewsErrorTest.lean` (`a formula view cannot require proof premises`) |
| `FormulaViews.lean#elab_rules#5` | COVERED | Tier A, `ViewsErrorTest.lean` (`view already registered for ...`) |
| `FormulaViews.lean#elab_rules#6` | COVERED | Tier B, `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` -- measured injective (1 matching site) |
| `FormulaViews.lean#applyView#1` | COVERED | Tier B, `Tests/BimodalTest/Syntax/FormulaViewsTest.lean` -- measured injective |
| `FormulaViews.lean#applyView#2` | COVERED | Tier B, `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` -- measured injective |
| `FormulaViews.lean#applyView#3` | COVERED | Tier B, `Tests/BimodalTest/Automation/ProofMode/BooleanTest.lean` -- measured injective |
| `FormulaViews.lean#viewOccsIndices#1` | UNREACHABLE | Probe 2 |
| `FormulaPositions.lean#selectOccurrence#1` | COVERED | Tier A, `ViewsErrorTest.lean` -- bare formula variable, no registered positions |
| `FormulaPositions.lean#selectOccurrence#2` | COVERED | Tier A, `ViewsErrorTest.lean` -- conjunction with a bogus component |
| `FormulaPositions.lean#visitOccurrences#1` | COVERED | Tier A, `ViewsErrorTest.lean` -- height-10 balanced conjunction (2047 nodes) |
| `FormulaPositions.lean#visitOccurrences#2` | COVERED | Tier A, `ViewsErrorTest.lean` -- 66 negations (depth 66) |
| `FormulaPositions.lean#primitiveSize#1` | COVERED | Tier A, `ViewsErrorTest.lean` -- Probe 1 experiment 2 |
| `FormulaPositions.lean#primitiveSize#2` | COVERED | Tier A, `ViewsErrorTest.lean` -- Probe 1 experiment 3 |
| `FormulaSyntax.lean#operatorConst#1` | COVERED | Tier A (tag REQUIRED -- template collision), Probe 3 experiment 2 |
| `FormulaSyntax.lean#operatorProbe?#1` | COVERED | Tier A, Probe 3 experiment 4 |
| `FormulaSyntax.lean#operatorProbe#1` | COVERED | Tier A (tag REQUIRED -- template collision), Probe 3 experiment 3 |

## Injectivity measurement for the four Tier-B rows

A dry run of the widened matcher over the full 170-site corpus, asking how many site templates
each already-pinned message fullmatches:

```
no `_expand` equation for view notAnOperator at ... -> 1 hit: FormulaViews.lean#elab_rules#6
unknown formula view notAView                      -> 1 hit: FormulaViews.lean#applyView#1
view diamond does not match a formula in this loc. -> 1 hit: FormulaViews.lean#applyView#3
view reflProbe failed to apply: ...                -> 1 hit: FormulaViews.lean#applyView#2
```

All four are injective, so all four take untagged Tier-B credit soundly.

---

## Probe 4 -- the optional seventh field actually fires

The optional seventh field on a non-COVERED row is only worth having if its validation is not
vacuous. Three deliberate corruptions, each reverted from a scratchpad copy of the manifest.

### 4a. A non-COVERED row's recorded template no longer matches the source

`expected an occurrence list` was corrupted to
`expected an occurrence LIST OF SOME SORT` on `FormulaViews.lean | viewOccsIndices | 1`.
`bash scripts/check-proof-mode-error-coverage.sh` -- **exit 1**:

```
  FAIL: scripts/proof-mode-error-coverage-manifest.txt:462: STALE ROW -- FormulaViews.lean#viewOccsIndices#1's recorded message template no longer matches the source. recorded: 'expected an occurrence LIST OF SOME SORT' / source: 'expected an occurrence list'

RESULT: FAIL (1 finding(s)) -- every in-scope diagnostic site needs one reviewed row and, when COVERED, a message-asserting `#guard_msgs` expectation.
```

Restored (byte-identical to the saved copy), `bash scripts/check-proof-mode-error-coverage.sh`
-- **exit 0**:

```
RESULT: PASS (170 site(s): 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC)
```

This is the finding that did not exist before: the same drift on a non-COVERED row was silent.

### 4b. A COVERED row is rejected if it is given a seventh field

A COVERED row's own template is already its sixth field, so a seventh would be validated twice
against the same source -- an invitation to let the two copies disagree. The reader refuses it:

```
  FAIL: scripts/proof-mode-error-coverage-manifest.txt:446: a COVERED row takes 6 fields, not 7 -- its own message template IS its last field, and a second one would be validated twice against the same source
```

### 4c. The field count is still bounded above

An eight-field row is still rejected outright, so the grammar admits exactly 6 or 7:

```
  FAIL: scripts/proof-mode-error-coverage-manifest.txt:454: expected 6 or 7 `|`-separated fields, found 8
```

**Where the grammar is pinned**: in exactly ONE place in the reader (the `len(fields)` guard),
which the Phase 7 Scope Hypothesis predicted and a grep confirmed before editing. The optional
field was therefore one reader change, not several.
